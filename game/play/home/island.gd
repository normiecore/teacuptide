extends HomeShelves
## What people of the island have given: signs to read, a tune, letters, a map, and a notebook that remembers.

const Models := preload("res://look/models/home/island.gd")
## A slow tune in C, a phrase to each page, in semitones.
const TUNE := [[0, 4, 7, 9, 7], [5, 9, 12, 9, 7], [4, 7, 12, 11, 9], [7, 5, 4, 2, 2], [0, 4, 7, 9, 12], [14, 12, 9, 7, 9], [5, 4, 2, 7, 4], [2, 4, 2, -1, 0]]
const BEAT := 0.30
const ASKS := 9.0  ## Seconds after hearing where the crab is in which a touch on a place asks it to go there.

var _page := {}  ## The page each music stand is on, by uid.
var _told := {}  ## {uid, until}: whose map has just been read.
var _cases := []  ## The suitcases standing open.
var _look_again := 0.0


func slots_of(id: String) -> Array:
	return Models.SLOTS.get(id, [])


func words_for(id: String) -> Dictionary:
	var which := "case" if id == "old_case" else "boots"
	return {"choose": which + "_choose", "none": which + "_none", "full": which + "_full", "no": which + "_no", "rest": "case_rest" if id == "old_case" else "boots_rest"}


func touch(thing: Dictionary, at: Vector2) -> bool:
	match thing.id:
		"teacup_sign": go_to(thing, say.bind("teacup"))
		"somebody_sign": go_to(thing, _read_somebody)
		"music_stand": go_to(thing, _play.bind(thing))
		"postbox": go_to(thing, _open_post.bind(thing))
		"old_case": _touch_case(thing, at)
		"map_table": _touch_map(thing, at)
		"peg_basket": go_to(thing, _open_pegs.bind(thing))
		"writing_box": go_to(thing, _write.bind(thing))
		"flower_boots": touch_places(thing, at)
		_: return false
	return true


func _read_somebody() -> void:
	say("somebody")
	if not game.crab_is_moving():
		game.crab.look_at_point(game.person.global_position + Vector3(0, 1.6, 0), 2.6)
		game.crab.happy = 1.5
		game.sound.effect("crab", 1.1, 0.6)


# --- Music ------------------------------------------------------------------------------------------------------------------


func _play(thing: Dictionary) -> void:
	var uid := int(thing.uid)
	var i: int = (_page.get(uid, -1) + 1) % TUNE.size()
	_page[uid] = i
	game.crabs.tune(TUNE[i], BEAT, 0.6)
	if i == 0:
		say("music", 2.6)
	elif i == TUNE.size() - 1:
		say("music_end", 3.4)
	var page := part_of(thing, "page")
	if page == null or i == 0:
		return
	var fold := Basis(Vector3.RIGHT, -Models.PAGE_TILT) * Vector3.UP
	var t := page.create_tween()
	t.tween_method(func(k: float) -> void: page.basis = Basis(fold, -PI * k), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: page.basis = Basis.IDENTITY)  # It lies on the left now, and the next one is on the right.


# --- Letters ----------------------------------------------------------------------------------------------------------------


func _open_post(thing: Dictionary) -> void:
	var sim: Sim = game.sim
	var rows := _post_rows(thing)
	var letters := int(Tides.of(sim).letters)
	var friends: bool = not Visits.friends(sim).is_empty()
	if rows.is_empty():
		game.sound.effect("knock", 1.1, 0.6)
		say("post_none_friends" if friends else "post_none")
		return
	if rows.size() == 1 and letters > 0 and not friends:
		_open_letters(thing)
		return
	game.sound.effect("creak", 1.3, 0.5)
	var hud: Hud = game.hud
	var last := [hud._answer("Close", hud.close, 18)]
	if friends:
		last.push_front(hud._answer(line("post_friends"), game.together.neighbours.open_page, 18))
	hud.open_parts([hud._line(line("post_title"), 21), FriendList.new(rows, hud._root.get_viewport_rect().size.y), hud._side_by_side(last, last.size())], hud.close)


## A row for each thing that has come, whatever is new first. Parcels stay until they are opened, and letters in bottles for good.
func _post_rows(thing: Dictionary) -> Array:
	var sim: Sim = game.sim
	var radio: Radio = game.together.radio
	var rows := []
	for pal: Dictionary in Visits.friends(sim):
		if not radio.unread(pal).is_empty():
			rows.append(_post_row(radio.called(pal), line("post_line"), radio.pages.open_friend.bind(pal)))
	for card: Dictionary in Post.cards(sim).duplicate():
		var at: int = game.pictures.all().find_custom(func(p: Dictionary) -> bool: return p.id == card.p)
		if at < 0:  # Deleted, or it came to the player's other phone.
			Post.card_seen(sim, card.p)
			continue
		var p: Dictionary = game.pictures.all()[at]
		rows.append(_post_row(card.by, line("post_card" if Pictures.is_card(p) else "post_picture"), game.pictures.open_page.bind(Callable(), p)))
	for parcel: Dictionary in Post.parcels(sim):
		rows.append(_post_row(Friends.name_of(str(parcel.get("from", ""))), line("post_parcel"), func() -> void:
			game.hud.close()
			game.together.open_parcel(parcel)))
	var letters := int(Tides.of(sim).letters)
	if letters > 0:
		var is_new := Post.has_new_letter(sim, thing)
		var row := _post_row(line("post_letters"), line("post_letters_new") if is_new else line("post_letter" if letters == 1 else "post_letters_n").format({"n": letters}), _open_letters.bind(thing))
		row.lit = is_new
		rows.append(row)
	return rows


func _post_row(from: String, says: String, open: Callable) -> Dictionary:
	return {"name": game.together._start_name(from), "says": says, "lit": true, "dye": "", "open": open}


func _open_letters(thing: Dictionary) -> void:
	keep(thing, "read", int(Tides.of(game.sim).letters))
	game.tides.open_page()
	game.tides.page.show_mine()


## Brings the box when it is time, and keeps its flag right. Once a second.
func _see_to_post() -> void:
	var sim: Sim = game.sim
	if game.together.away.on():
		return
	if Post.bring(sim):
		game.nipper.later(line("post_came"))
	sim.lines_wait = Visits.friends(sim).any(func(p: Dictionary) -> bool: return not game.together.radio.unread(p).is_empty())
	var box := Post.standing(sim)
	if box.is_empty():
		return
	var flag := part_of(box, "flag")
	if flag and (flag.rotation.x < 0.8) != Post.has_news(sim, box):
		game.home.refresh()


# --- The suitcase: a seat until somebody asks for more ------------------------------------------------------------------------


func _touch_case(thing: Dictionary, at: Vector2) -> void:
	if own(thing, "open", false):
		var place := place_at(thing, at)
		go_to(thing, func() -> void:
			if not at_place(thing, place).is_empty():
				take(thing, place)
			elif how_many(thing) < room(thing) and not _choices(thing).is_empty():
				choose(thing)
			else:
				_shut(thing))
		return
	if not is_on(thing):
		sit(thing, func() -> void:
			if not game.sim.seen("case_sat"):
				game.sim.mark_seen("case_sat")
				say("case_sat"))
		return
	go_to(thing, func() -> void:
		_set_lid(thing, true)
		choose(thing))


func _shut(thing: Dictionary) -> void:
	if not still(thing).is_empty() and own(thing, "open", false):
		_set_lid(thing, false)


func _set_lid(thing: Dictionary, open: bool) -> void:
	if own(thing, "open", false) == open:
		return
	if open:
		keep(thing, "open", true)
	else:
		_forget_open(thing)
		game.home.refresh()
	_look_again = 1.0
	if open and int(thing.uid) not in _cases:
		_cases.append(int(thing.uid))
	sound("creak", "knock", 1.2 if open else 0.9, 0.7, 1.1 if open else 0.9)
	var lid := part_of(thing, "lid")
	if lid:
		lid.rotation.x = 0.0 if open else Models.LID_OPEN
		lid.create_tween().tween_property(lid, "rotation:x", Models.LID_OPEN if open else 0.0, 0.4).set_trans(Tween.TRANS_BACK if open else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if open else Tween.EASE_IN)


## Shut, it is a suitcase like any other.
func _forget_open(thing: Dictionary) -> void:
	if thing.get("look") == null:
		return
	thing.look.erase("open")
	if thing.look.is_empty():
		thing.erase("look")
	game.sim.dirty = true


func was_put(thing: Dictionary, _kind: String, _id: String) -> void:
	if thing.id == "old_case":
		_set_lid(thing, true)


func put_away(thing: Dictionary) -> void:
	if thing.id == "old_case":
		_forget_open(thing)


func step(dt: float) -> void:
	_look_again -= dt
	if _look_again > 0.0:
		return
	_look_again = 1.0
	if game.mode != game.Mode.HOME or game.hud.cloth.open:
		return
	_see_to_post()
	_cases = game.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "old_case" and own(i, "open", false))
	for thing: Dictionary in _cases:  # It shuts by itself when they have gone.
		var node := node_of(thing)
		if node and node.position.distance_to(game.person.position) > 2.4 and not game.hands.busy():
			_shut(thing)


# --- The map ----------------------------------------------------------------------------------------------------------------


func _place_on_map(thing: Dictionary, at: Vector2) -> String:
	var t: Transform3D = node_of(thing).global_transform
	var best := ""
	var near: float = game.screen_gap(t * (Models.crab_on_map(game.sim)[0] + Vector3(0, 0.04, 0)), at)
	for place: String in Models.PLACES:
		var gap: float = game.screen_gap(t * (Models.PLACES[place] + Vector3(0, 0.05, 0)), at)
		if gap < near:
			near = gap
			best = place
	return best


## Says where the crab is. A touch on a place while they are still looking asks the crab to go there.
func _touch_map(thing: Dictionary, at: Vector2) -> void:
	var place := _place_on_map(thing, at)
	var told: bool = _told.get("uid") == int(thing.uid) and _told.until > game.clock.now()
	go_to(thing, func() -> void:
		var about := {"crab": game.sentence_name(), "place": game.content.place_in(game.travel.place()), "next": game.content.place_in(game.travel.wish()) if game.travel.wish() != "" else ""}
		_told = {"uid": int(thing.uid), "until": game.clock.now() + ASKS}
		var node := part_of(thing, "crab")
		if node:
			var t := node.create_tween()
			t.tween_property(node, "scale", Vector3.ONE * 1.45, 0.14)
			t.tween_property(node, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if game.travel.can_map():  # A map of the island is the map of the island, on a table too.
			game.travel.open_map()
		elif game.crab_is_moving():
			say("map_going" if about.next != "" else "map_stays", 4.0, about)
		elif told and place != "" and place != game.travel.place():
			if place in game.sim.can_go():
				_told = {}
				game.travel.go_and_show(place)
			elif game.content.places[place].has("walk_in_from") and game.content.places[place].walk_in_from != null:
				say("map_pool")
			else:
				about.place = game.content.name_of(place)
				say("map_far", 5.0, about)
		else:
			say("map_at" if about.next != "" else "map_stays", 6.0, about))


# --- Clothes ----------------------------------------------------------------------------------------------------------------


func _open_pegs(thing: Dictionary) -> void:
	_for = int(thing.uid)
	game.home.pop(int(thing.uid), 0.08, false)
	lay_out()
	if game.hud.cloth.things.is_empty():
		game.hud.cloth.open = false
		say("pegs_none")


func fill(cloth: Cloth) -> void:
	if game.sim.by_uid(_for).get("id") != "peg_basket":
		super(cloth)
		return
	game.dressing.fill(cloth)
	cloth.things = cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "garment")


func act(choice: Dictionary) -> void:
	if choice.kind == "garment":
		game.dressing.act(choice)
	else:
		super(choice)


# --- The notebook -----------------------------------------------------------------------------------------------------------


func _write(thing: Dictionary) -> void:
	game.sound.effect("page", 1.2, 0.6)
	gesture("stir", 1.2)  # One hand going to and fro, until there is a pose for writing.
	var lines := remembered(3)
	if lines.is_empty():
		say("write_none")
	else:
		game.hud.say("\n".join(lines), 7.0)
	game.home.pop(int(thing.uid), 0.03, false)


## The last few things the home remembers, the newest first, each as a line in a notebook.
func remembered(most: int) -> Array:
	var out := []
	var events: Array = game.sim.state.events
	for i in range(events.size() - 1, -1, -1):
		var text := _in_words(events[i])
		if text != "" and text not in out:
			out.append(text)
		if out.size() == most:
			break
	return out


func _in_words(event: Dictionary) -> String:
	var id := str(event.get("id", ""))
	var said := line("note_" + str(event.get("type", "")))
	if said == "":
		return ""
	var content: Content = game.content
	var called := ""
	match event.type:
		"made", "built_together": called = content.objects[id].name if content.objects.has(id) else ""
		"grown": called = content.plants[id].name if content.plants.has(id) else ""
		"cooked": called = Kitchen.about(id).name if Kitchen.dishes().has(id) else ""
		"sewed": called = Wardrobe.about(id).name if Wardrobe.garments().has(id) else ""
		"place": called = content.place_in(id) if content.places.has(id) else ""
		"tide": called = Tides.all()[id].name if Tides.all().has(id) else ""
		"wonder": called = content.wonders[id].name if content.wonders.has(id) else ""
		"creature_passing", "creature_visiting", "creature_settled": called = content.creatures[id].name if content.creatures.has(id) else ""
		_: called = "-"
	return "" if called == "" else "%s %s" % [_day_of(float(event.t)), said.format({"thing": called})]


func _day_of(t: float) -> String:
	var zone: float = GameClock.zone()
	var days := int(floor((game.clock.now() + zone) / 86400.0) - floor((t + zone) / 86400.0))
	if days < 2:
		return "Today." if days < 1 else "Yesterday."
	if days < 7:
		return ["Sunday.", "Monday.", "Tuesday.", "Wednesday.", "Thursday.", "Friday.", "Saturday."][Time.get_datetime_dict_from_unix_time(int(t + zone)).weekday]
	return "A while ago."
