extends Node3D
## The page testers open from Settings to try playing together and iCloud. It is a scene of its own, so the game is
## closed while it is open. It only ever reads the player's home. Guests walk about in a copy, and nothing is kept.

const COATS := ["beach_glory", "lilly_pilly", "sea_spinach", "pigface"]  ## Dyes, so that nobody is mistaken for anybody else.
const PHRASES := ["Hello!", "I love this", "Come and look", "Shall we sit?", "Thank you", "Goodnight"]
const LAST_VISIT := "user://friends_last_visit.txt"
const KEY := "user://friends_key.txt"  ## The long random name of this home's copy online.
const BACKUP := "test_home"  ## Not the name the real backup will use.
const GAME := "res://main.tscn"

var apple: Node = Apple.new()  ## A test puts something else here first.
var save_file := SaveFile.new()
var party: Party
var me := ""
var me_name := ""
var home_is_up := false
var home: Home
var walker: Walker
var guests := {}  ## ID to {person, walker, label, said, until}
var _content := Content.new()
var _sim: Sim
var _look: Look
var _view: View
var _crab: CrabModel
var _me: PersonModel
var _ui := CanvasLayer.new()
var _panel := PanelContainer.new()
var _box := VBoxContainer.new()
var _top := Label.new()
var _log := PackedStringArray()
var _log_label := Label.new()
var _names := Control.new()
var _my_words := {"line": -1, "until": 0.0}
var _want := ""  ## What to do once signed in: "host", "guest" or nothing.
var _code := ""
var gate := Gate.new()  ## Who may come in. The notes say what it finds, apart from what Apple does.
var _hostless := 0.0  ## Seconds connected to people none of whom is the host.
var _time := 0.0
var _touches := {}
var _slid := 0.0
var _silent_since := {}  ## ID to when they were last heard.


func _ready() -> void:
	add_child(apple)
	apple.happened.connect(_on_apple)
	_set_up_gate()
	add_child(_ui)
	var root := Control.new()
	root.theme = Paper.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)
	_names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_names)
	var safe := _safe()
	_top.position = Vector2(18, safe.x + 6)
	_top.size = Vector2(354, 60)
	_top.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_top.add_theme_font_size_override("font_size", 15)
	_top.add_theme_color_override("font_outline_color", Paper.PAGE)
	_top.add_theme_constant_override("outline_size", 6)
	root.add_child(_top)
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = 10
	_panel.offset_right = -10
	_panel.offset_bottom = -safe.y - 6
	root.add_child(_panel)
	_box.add_theme_constant_override("separation", 7)
	_panel.add_child(_box)
	RenderingServer.set_default_clear_color(Color("bfd9d6"))
	_menu()


func _safe() -> Vector2:
	if not OS.has_feature("ios"):
		return Vector2(8, 10)
	var screen := Vector2(DisplayServer.window_get_size())
	var size := get_viewport().get_visible_rect().size
	var safe := DisplayServer.get_display_safe_area()
	return Vector2(maxf(8, safe.position.y / screen.y * size.y), maxf(10, (screen.y - safe.end.y) / screen.y * size.y))


# --- Pages ------------------------------------------------------------------------------------------------------


func _show(parts: Array) -> void:
	for old in _box.get_children():
		_box.remove_child(old)
		if old != _log_label:
			old.queue_free()
	for part: Control in parts:
		_box.add_child(part)
	_log_label.add_theme_font_size_override("font_size", 12)
	_log_label.add_theme_color_override("font_color", Paper.SOFT_INK)
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(_log_label)


func _menu() -> void:
	_show([Paper.title("Friends and iCloud test"),
		Paper.label("Your own home is only read here, never changed.", 14, Paper.SOFT_INK),
		Paper.button("Open my home to friends", _begin.bind("host"), true),
		Paper.button("Visit a friend with a code", _ask_code),
		Paper.button("Wait for an invite", _begin.bind("guest")),
		Paper.button("See the last home I visited", _visit_copy),
		Paper.row([Paper.button("Save to iCloud", _back_up), Paper.button("Read it back", _read_back)]),
		Paper.row([Paper.button("Send the notes", _send_notes), Paper.button("Back to the game", _leave_page)])])


func _ask_code() -> void:
	var field := LineEdit.new()
	field.placeholder_text = "8 letters and numbers"
	field.max_length = 12
	field.custom_minimum_size.y = 50
	_show([Paper.label("The code your friend sent"), field,
		Paper.button("Go", func() -> void:
			if Gate.read_code(field.text) == "":
				note("That isn't quite a code. It has eight letters and numbers")
				return
			_code = Gate.read_code(field.text)
			DisplayServer.virtual_keyboard_hide()
			_begin("guest"), true),
		Paper.button("Back", _menu)])


func _visiting_page() -> void:
	var parts := []
	if party and party.hosting:
		parts.append(Paper.row([Paper.button("Invite", func() -> void: apple.ask("invite", {"max": Party.MOST}), true),
			Paper.button("Share code " + Gate.written(_code), _share_code)]))
		for id: String in gate.people:
			if gate.is_waiting(id):
				parts.append(Paper.row([Paper.button("Let %s in" % str(gate.people[id].name).left(16), gate.open.bind(id), true),
					Paper.button("Not now", func() -> void:
						gate.turn_away(id)
						_visiting_page())]))
	var words: Array = []
	for i in PHRASES.size():
		words.append(Paper.button(PHRASES[i], _say.bind(i)))
	var grid := GridContainer.new()
	grid.columns = 3
	for w: Control in words:
		grid.add_child(w)
		w.add_theme_font_size_override("font_size", 14)
	if party:
		parts.append(grid)
		parts.append(Paper.row([Paper.button("Wave", _wave), Paper.button("Give a lantern", _give.bind("lantern")), Paper.button("Give a pot", _give.bind("pot"))]))
		for b: Button in parts[-1].get_children():
			b.add_theme_font_size_override("font_size", 14)
	parts.append(Paper.button("Say goodnight" if party and party.hosting else "Go home", _go_home))
	_show(parts)


func note(text: String) -> void:
	print("friends: ", text)
	_log.append("%s  %s" % [Time.get_time_string_from_system(), text])
	_log_label.text = "\n".join(_log.slice(-4))


func _send_notes() -> void:
	var info := "%s friends test, %s, iOS %s" % [GameName.text(), OS.get_model_name(), OS.get_version()]
	if not apple.ask("share", {"text": info + "\n" + "\n".join(_log)}):
		DisplayServer.clipboard_set(info + "\n" + "\n".join(_log))
		note("Notes copied")


func _leave_page() -> void:
	if party:
		party.leave()
	apple.ask("leave")
	get_tree().change_scene_to_file(GAME)


# --- Signing in and finding each other ----------------------------------------------------------------------------


func _begin(what: String) -> void:
	_want = what
	if not apple.ask("start"):
		note("Game Center is not in this build")
		return
	note("Signing in to Game Center")
	_show([Paper.label("Signing in to Game Center..."), Paper.button("Back", _back_to_menu)])


func _no_sign_in(what: String) -> void:
	_want = ""
	_show([Paper.label("Game Center did not sign you in."),
		Paper.label("Open Apple's Games app and sign in, then come back here. If you have no Games app, look in the iPhone's Settings for Game Center. If you are signed in already, restart the phone and try once more.", 14, Paper.SOFT_INK),
		Paper.button("Try again", _begin.bind(what), true),
		Paper.row([Paper.button("Send the notes", _send_notes), Paper.button("Back", _back_to_menu)])])


func _signed_in(e: Dictionary) -> void:
	me = e.id
	me_name = e.name
	note("Signed in as %s. Apple allows %d together%s" % [e.name, int(e.most), "" if e.get("allowed", true) else ". Playing with others is switched off on this phone"])
	match _want:
		"host":
			_host()
		"guest":
			gate.begin(false, _code)
			if _code != "":
				_look_for()
				note("Looking for home " + Gate.written(_code))
			_show([Paper.label("Looking for your friend's home..." if _code != "" else "Ready. Accept your friend's invite when it arrives."), Paper.button("Stop", _back_to_menu)])
	_want = ""


func _back_to_menu() -> void:
	_want = ""
	_code = ""
	if party:
		party.leave()
		party = null
	apple.ask("leave")
	gate.left()
	_menu()


func _host() -> void:
	var mine := save_file.read()
	if mine.is_empty():
		note("There is no home to open yet. Play for a minute first")
		_menu()
		return
	_code = Gate.new_code()
	gate.begin(true, _code)
	_new_party()
	party.key = _my_key()
	party.open_home(mine)
	party.place = _place_gift
	await _put_up_home(mine)
	_visiting_page()
	note("Your home is open")
	_publish()


func _new_party() -> void:
	party = Party.new()
	party.post = func(to: String, sure: bool, text: String) -> void: apple.ask("send", {"to": to, "sure": sure, "text": text})
	party.home_came.connect(func(state: Dictionary) -> void:
		note("Their home arrived, %d KB so far" % (party.got / 1024))
		_keep_copy(state, party.key)
		await _put_up_home(state)
		party.walk(walker.tile)
		_visiting_page())
	party.person_came.connect(func(id: String) -> void:
		note("%s is here" % party.people[id].name)
		_add_guest(id))
	party.person_went.connect(_guest_went)
	party.person_moved.connect(_guest_moved)
	party.person_did.connect(func(id: String, what: String) -> void:
		if guests.has(id):
			guests[id].person.action = what
			guests[id].still_at = _time + 1.8)
	party.person_said.connect(func(id: String, line: int) -> void:
		if guests.has(id):
			guests[id].line = line
			guests[id].until = _time + 4.0)
	party.thing_came.connect(func(thing: Dictionary, _from: String) -> void:
		if home_is_up:
			home.refresh()
			home.pop(int(thing.uid)))
	party.gift_kept.connect(func(_n: int) -> void: note("The gift is in the home"))
	party.over.connect(func(why: String) -> void:
		note({"left": "Your friend has said goodnight", "dropped": "Your friend's phone is out of reach", "full": "That home already has four people",
			"version": "Your friend has a different version of the game"}.get(why, "The visit is over: " + why))
		apple.ask("leave")
		if home_is_up:
			_show([Paper.label("The visit is over. You can stay and look round this copy."), Paper.button("Go home", _go_home, true)])
		else:
			_menu())


func _look_for() -> void:
	apple.ask("code", {"group": Gate.group_of(_code), "max": Party.MOST})


func _set_up_gate() -> void:
	gate.post = func(to: String, sure: bool, text: String) -> void: apple.ask("send", {"to": to, "sure": sure, "text": text})
	gate.is_full = func() -> bool: return guests.size() >= Party.MOST - 1
	gate.let_in.connect(func(id: String, name: String) -> void:
		note("%s is let in" % name if gate.hosting else "%s knows the code" % name)
		if party == null:
			_new_party()
		party.met(id, name)
		if gate.hosting and home_is_up:
			_visiting_page())
	gate.knocked.connect(func(_id: String, name: String) -> void:
		note("%s waits to be let in" % name)
		_visiting_page())
	gate.refused.connect(func(why: String) -> void:
		note("Not let in: " + {"full": "that home already has four people", "no": "your friend said not now", "version": "your friend has a different version of the game",
			"not_found": "that was another home. Looking again"}.get(why, why))
		if why == "not_found" and _code != "":
			_leave_and_look()
		else:
			_back_to_menu())


func _leave_and_look() -> void:
	if party:
		party.leave()
		party = null
	apple.ask("leave")
	gate.left()
	await get_tree().create_timer(randf_range(0.5, 4.0)).timeout
	if _code != "" and party == null:
		_look_for()


func _share_code() -> void:
	_look_for()
	note("Anyone can knock with code " + Gate.written(_code))
	apple.ask("share", {"text": "Come and see my home in %s. In the friends test, my code is %s." % [GameName.text(), Gate.written(_code)]})


func _on_apple(e: Dictionary) -> void:
	match e.e:
		"signed_in":
			_signed_in(e)
		"sign_in_failed":
			note("Game Center did not sign in: %s (%s %d)" % [e.get("why", ""), e.get("domain", ""), int(e.get("code", 0))])
			if _want != "":
				_no_sign_in(_want)
		"sign_in_page":
			note("Apple opened its sign-in page")
		"accepted":
			note("Invite from %s accepted" % e.name)
			_code = ""
			gate.begin(false, "")
		"match":
			note("Connected through Game Center")
			if party and not party.hosting:
				party.leave()  # A new invite takes the place of the visit before it.
				party = null
			if party == null:
				_new_party()
		"joined":
			note("%s is on the line. Checking the code" % e.name)
			gate.met(e.id, e.name)
		"left":
			var known := gate.knows(e.id)
			gate.gone(e.id)
			if party and known:
				party.lost(e.id)
		"heard":
			if Gate.is_for_me(e.text) or not gate.knows(e.from):
				gate.hear(e.from, e.text)
			elif party:
				party.hear(e.from, e.text)
		"looking_failed", "failed":
			note("Apple said: %s (%s %d)" % [e.get("why", ""), e.get("domain", ""), int(e.get("code", 0))])
			if party == null:
				_code = ""
				_menu()
		"published":
			note("Friends can visit a copy while you are away")
		"visited":
			_online_copy(e)
		"cloud_failed":
			note("iCloud could not %s: %s (%d)" % [e.about, e.why, int(e.code)])
			if e.about == "visit":
				_local_copy()
		"kept":
			_compare_backup(e)
		"keeping":
			note("Handed to iCloud" if e.ok else "iCloud refused. Is this phone signed in to iCloud?")
		"kept_changed":
			note("iCloud: %s" % {"first": "first copy arrived from the network", "full": "out of room", "account": "a different account"}.get(e.why, "a newer copy arrived from another device"))


# --- iCloud -------------------------------------------------------------------------------------------------------


func _back_up() -> void:
	var mine := save_file.read()
	if mine.is_empty():
		note("There is no home to save yet")
		return
	var text := JSON.stringify({"from": OS.get_model_name(), "at": Time.get_datetime_string_from_system(true), "home": Party.pack(mine)})
	note("Saving %.1f KB. Apple allows 1,024 KB" % (text.length() / 1024.0))
	if not apple.ask("keep", {"key": BACKUP, "text": text}):
		note("iCloud is not in this build")


func _read_back() -> void:
	if not apple.ask("kept", {"key": BACKUP}):
		note("iCloud is not in this build")


func _compare_backup(e: Dictionary) -> void:
	if not e.found:
		note("Nothing in iCloud yet" if e.ok else "iCloud is not reachable")
		return
	var kept: Variant = JSON.parse_string(e.text)
	var state := Party.unpack(kept.home) if kept is Dictionary else {}
	if state.is_empty():
		note("The iCloud copy cannot be read")
		return
	note("iCloud has a home with %d things, saved %s from %s. It opens correctly" % [state.home.items.size() + state.home.plants.size(), kept.at, kept.from])


## The home as it was on the last visit, so it can be seen again when the friend is away.
func _keep_copy(state: Dictionary, key: String) -> void:
	var file := FileAccess.open(LAST_VISIT, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"key": key, "home": Party.pack(state)}))


func _my_key() -> String:
	if not FileAccess.file_exists(KEY):
		FileAccess.open(KEY, FileAccess.WRITE).store_string("home-" + Crypto.new().generate_random_bytes(16).hex_encode())
	return FileAccess.get_file_as_string(KEY)


## Puts a copy of the home as it is now where friends can find it.
func _publish() -> void:
	if not apple.ask("publish", {"id": party.key, "text": Party.pack(Party.for_friends(party.home))}):
		note("Copies online are not in this build yet")


func _last_visit() -> Dictionary:
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(LAST_VISIT)) if FileAccess.file_exists(LAST_VISIT) else null
	return kept if kept is Dictionary else {}


func _visit_copy() -> void:
	var last := _last_visit()
	if last.is_empty():
		note("You have not visited anyone yet")
	elif last.key != "" and apple.ask("visit", {"id": last.key}):
		note("Asking iCloud for their home as it is now")
	else:
		_local_copy()


func _online_copy(e: Dictionary) -> void:
	var state := Party.unpack(e.text) if e.found else {}
	if state.is_empty():
		note("There is no copy of their home online")
		_local_copy()
		return
	_look_round(state, "Your friend's home as they left it at %s UTC." % Time.get_datetime_string_from_unix_time(int(e.saved), true))


func _local_copy() -> void:
	_look_round(Party.unpack(str(_last_visit().get("home", ""))), "A copy kept from your last visit.")


func _look_round(state: Dictionary, words: String) -> void:
	if state.is_empty():
		note("The copy cannot be read")
		return
	await _put_up_home(state)
	_show([Paper.label(words + " Your friend doesn't need to be here."), Paper.button("Go home", _go_home, true)])


# --- The home -----------------------------------------------------------------------------------------------------


func _put_up_home(state: Dictionary) -> void:
	if _look == null:
		_show([Paper.label("Building the home...")])
		await get_tree().process_frame
		await get_tree().process_frame
		_look = Look.new()
		_view = View.new()
		add_child(_look)
		_look.stage.add_child(_view)
		_view.environment = Look.environment()
		_view.near = 0.5
		_view.far = 1200.0
		_look.light_scene(12.0, _view, 30.0, 0.0)
		var island := Island.new()
		add_child(island)
		island.build(_look)
		_crab = CrabModel.new()
		add_child(_crab)
		_crab.build(_look)
		_me = PersonModel.new()
		_me.build(_look)
		_me.scale = Vector3.ONE * 0.95
		walker = Walker.new(_me)
	home_is_up = false
	for id: String in guests.keys():
		_remove_guest(id)
	if _me.get_parent():
		_me.get_parent().remove_child(_me)
	for old in _crab.back.get_children():
		old.free()
	_sim = Sim.new(_content)
	_sim.state = state
	var place: String = state.crab.place if state.crab.place in Island.ORDER else "long_sand"
	var pose := Island.crab_pose(place, "", 0.0)
	_crab.jump_to(pose[0], pose[1])
	home = Home.new()
	_crab.back.add_child(home)
	home.build(_look, _sim)
	home.show_animals()
	home.add_child(_me)
	var spot := Vector2i(5, 5) if party == null or party.hosting else Vector2i(1, 5)
	walker.enter(_free_near(spot), home.tile_middle, _open)
	if party:
		party.my_tile = walker.tile
	_view.shot = "home"
	_view.v_offset = -4.6  # Above the panel.
	_view.recentre()
	_view.cut()
	_look.set_page(0.0)
	home_is_up = true
	if party:
		for id: String in party.people:
			if party.people[id].greeted:
				_add_guest(id)


func _open(tile: Vector2i) -> bool:
	if _sim.terrace_of(tile) == "":
		return false
	var item := _sim.item_at(tile)
	return (item.is_empty() or item.id == "flat_stone") and _sim.plant_at(tile).is_empty()


func _free_near(tile: Vector2i) -> Vector2i:
	for r in 7:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				if _open(tile + Vector2i(x, y)):
					return tile + Vector2i(x, y)
	return tile


## Host only: a gift finds the nearest free place that nobody stands on.
func _place_gift(id: String, tile: Vector2i) -> Dictionary:
	if id not in ["lantern", "pot"]:
		return {}
	var taken := {walker.tile: true}
	for g: Dictionary in guests.values():
		taken[g.walker.tile] = true
	for r in range(1, 6):
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var at := tile + Vector2i(x, y)
				if not taken.has(at) and _sim.can_place(id, at, 0):
					var now := Time.get_unix_time_from_system()
					var thing := {"id": id, "from_place": _sim.state.crab.place, "skin": null, "uid": _sim._uid(), "tile": [at.x, at.y], "turn": 0,
						"placed_utc": now, "placed_at": _sim.state.crab.place, "memory": null}
					_sim.state.home.items.append(thing)
					return thing
	return {}


func _add_guest(id: String) -> void:
	if not home_is_up or guests.has(id):
		return
	var person := PersonModel.new()
	home.add_child(person)
	person.build(_look)
	var dye: String = COATS[guests.size() % COATS.size()]
	person.dress({"head": {"id": "rain_hat", "dye": dye}, "body": {"id": "yellow_coat", "dye": dye}})
	person.scale = Vector3.ONE * 0.95
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_outline_color", Paper.PAGE)
	label.add_theme_constant_override("outline_size", 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_names.add_child(label)
	var w := Walker.new(person)
	var tile: Vector2i = party.people[id].tile
	w.enter(tile if _open(tile) else _free_near(Vector2i(2, 4)), home.tile_middle, _open)
	guests[id] = {"person": person, "walker": w, "label": label, "line": -1, "until": 0.0, "still_at": 0.0, "to": tile}


func _remove_guest(id: String) -> void:
	if guests.has(id):
		guests[id].person.queue_free()
		guests[id].label.queue_free()
		guests.erase(id)


func _guest_went(id: String, why: String) -> void:
	note("Someone %s" % ("went home" if why == "left" else "dropped out"))
	_remove_guest(id)


func _guest_moved(id: String, tile: Vector2i, _jump: bool) -> void:
	if not guests.has(id):
		return
	guests[id].to = tile
	if guests[id].walker.tile != tile:
		guests[id].walker.go([tile] as Array[Vector2i], false)


func _wave() -> void:
	_me.action = "point"
	_my_words.still_at = _time + 1.8
	party.act("point")


func _say(line: int) -> void:
	party.say(line)
	_my_words = {"line": line, "until": _time + 4.0}


func _give(id: String) -> void:
	party.give(id, walker.tile)


func _go_home() -> void:
	if party and party.hosting:
		_publish()
	_back_to_menu()
	for id: String in guests.keys():
		_remove_guest(id)


# --- Every frame --------------------------------------------------------------------------------------------------


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_time += dt
	gate.step(dt)
	if party:
		party.step(dt)
		_look_again(dt)
	_tell_state()
	if not home_is_up:
		return
	walker.step(dt)
	if _me.action != "" and _time > _my_words.get("still_at", 0.0):
		_me.action = ""
	for g: Dictionary in guests.values():
		if g.person.action != "" and _time > g.still_at:
			g.person.action = ""
		g.walker.step(dt)
	var at := _crab.position
	_crab.step(dt, at, _crab.yaw())
	var middle := home.to_global((home.tile_middle(Vector2i(0, 0)) + home.tile_middle(Vector2i(5, 5))) * 0.5)
	_view.follow(dt, _crab.yaw(), middle.lerp(_me.global_position, 0.5) + Vector3(0, 0.4, 0))
	var clock := Time.get_time_dict_from_system()
	_look.light_scene(clock.hour + clock.minute / 60.0, _view, _view.focus_distance, _crab.yaw() - 0.95)
	_look.set_lamps(home.lamps(), Vector3.ZERO)
	home.animate(_time, dt, _me.position, _look.night, false)
	_show_names()


## Two guests with the same code can be put together without the host. Then both let go and try again.
func _look_again(dt: float) -> void:
	if party.hosting or party.host != "" or party.is_over() or gate.is_alone() or gate.is_expected():
		_hostless = 0.0
		return
	_hostless += dt
	if _hostless > 10.0 and _code != "":
		note("Met other guests but not the host. Looking again")
		_hostless = 0.0
		_leave_and_look()


func _show_names() -> void:
	for id: String in guests:
		var g: Dictionary = guests[id]
		var words: String = party.people[id].name if party and party.people.has(id) else ""
		if _time < g.until and g.line in range(PHRASES.size()):
			words = PHRASES[g.line]
		if party and party.is_quiet(id):
			words += " (far away)"
		_put_label(g.label, words, g.person)


func _put_label(label: Label, words: String, person: Node3D) -> void:
	label.text = words
	label.reset_size()
	var over := person.global_position + Vector3(0, 1.9, 0)
	label.visible = not _view.is_position_behind(over)
	label.position = _view.unproject_position(over) - Vector2(label.size.x * 0.5, label.size.y)


func _tell_state() -> void:
	if party == null or party.people.is_empty():
		_top.text = ""
		return
	var parts := PackedStringArray()
	for id: String in party.people:
		var p: Dictionary = party.people[id]
		if p.quiet and not _silent_since.has(id):
			_silent_since[id] = _time
			note("%s has gone quiet" % p.name)
		elif not p.quiet and _silent_since.has(id):
			note("%s is back after %d seconds" % [p.name, int(_time - _silent_since[id])])
			_silent_since.erase(id)
		parts.append("%s %s" % [p.name, "quiet" if p.quiet else ("%d ms" % p.trip if p.trip >= 0 else "...")])
	_top.text = "%s\nSent %.1f KB, received %.1f KB" % [", ".join(parts), party.sent / 1024.0, party.got / 1024.0]


func _notification(what: int) -> void:
	if party == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		note("Game put away")
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		party.woke()
		note("Game opened again")


# --- Touch --------------------------------------------------------------------------------------------------------


func _unhandled_input(event: InputEvent) -> void:
	if not home_is_up:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			if _touches.size() == 1:
				_slid = 0.0
		else:
			if _touches.size() == 1 and _slid < 14.0:
				_tap(event.position)
			_touches.erase(event.index)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		if _touches.size() == 1:
			_view.spin(event.relative)
		elif _touches.size() == 2:
			var before: Array = _touches.values()
			_touches[event.index] = event.position
			var after: Array = _touches.values()
			_view.pinch(before[0].distance_to(before[1]) / maxf(after[0].distance_to(after[1]), 1.0))
		_touches[event.index] = event.position
		_slid += event.relative.length()


func _tap(at: Vector2) -> void:
	var tile: Variant = home.tile_under(_view.project_ray_origin(at), _view.project_ray_normal(at))
	if tile == null:
		return
	var to := _free_near(tile)
	walker.go([to] as Array[Vector2i], false)
	if party:
		party.walk(to)
