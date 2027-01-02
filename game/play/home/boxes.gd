extends HomeSet
## Sea salt in a bowl (core/salt.gd), soap (core/soap.gd), the tune box (core/tune_box.gd), the tea box (core/tea_box.gd) and the
## island of tiles that came home from the table (core/table_games.gd).

const Models := preload("res://look/models/home/boxes.gd")
const LOOK := 1.0  ## Seconds between looks at what is drying.
const BEAT := 0.34

var _look_in := 0.0
var _for := {}  ## What the tray is laid out for: {kind: "soap" or "blend", uid}.
var _song := {}  ## A box that plays: {uid, notes: [[when, pitch, loud]], at, until, node, lid, drum}.


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match thing.id:
		"soap": _soap(thing)
		"tune_box": go_to(thing, _wind.bind(int(thing.uid)))
		"tea_box": go_to(thing, _open_tea.bind(int(thing.uid)))
		TableGames.ISLE: go_to(thing, _next_isle.bind(int(thing.uid)))
		_: return false
	return true


## The next of the islands that were finished, and who it was laid with.
func _next_isle(uid: int) -> void:
	var thing: Dictionary = game.sim.by_uid(uid)
	var to := TableGames.next_isle(game.sim, TableGames.isle_of(thing))
	if thing.is_empty() or to.is_empty():
		say("isle_none")
		return
	if to.isle != TableGames.isle_of(thing):
		if not thing.get("look") is Dictionary:
			thing.look = {}
		thing.look.isle = to.isle
		game.sim.dirty = true
		game.home.refresh(true)
		game.home.pop(uid, 0.05, false)
		game.sound.effect("place_clay", 1.3, 0.5)
	var all := TableGames.isles(game.sim)
	if not to.with.is_empty():
		say("isle_with", 4.0, {"who": Content.listed(to.with)})
	elif all.size() == 1:
		say("isle_one")


## For play/arrange.gd: what lies beside a thing, whichever set it is from.
func offers(thing: Dictionary) -> Array:
	if game.together.away.on():
		return []
	var uid := int(thing.uid)
	match thing.id:
		Salt.BOWL:
			if Salt.can_fill(game.sim, thing):
				return [["sea", _pour.bind(uid)]]
		TuneBox.ID:
			if TuneBox.could_learn(game.sim, thing):
				return [["this_tune", _teach.bind(uid)]]
		TeaBox.ID:
			return [["blend", _ask_blend.bind(uid)]]
	if thing.id in Laundry.TUBS and game.wash_day.can_wash(thing) and not Soap.to_hand(game.sim).is_empty():
		return [["soap", _with_soap.bind(uid)]]
	return []


func step(dt: float) -> void:
	if not _song.is_empty():
		_play_on(dt)
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = LOOK
	var sim: Sim = game.sim
	if Salt.step(sim, game.clock.now()) and game.shore == null:
		game.home.refresh(true)
	if HomeTune.has(sim) and not sim.seen("tune"):
		sim.mark_seen("tune")
	if int(Tea.of(sim).n) > 0 and not sim.seen("poured"):
		sim.mark_seen("poured")
	if Unfold.knows(sim, Soap.PART) and not sim.seen("told:soap"):
		sim.mark_seen("told:soap")
		game.nipper.sometime(line("soap_idea"))


func new_home() -> void:
	SitAshore.of(game)  # There from the start, like every other thing to do.
	_song = {}
	_for = {}


func finish() -> void:
	_stop()


func put_away(thing: Dictionary) -> void:
	if int(_song.get("uid", -1)) == int(thing.get("uid", -2)):
		_stop()
	if thing.id == TeaBox.ID and thing.get("look") is Dictionary:  # It is shut for the way.
		thing.look.erase("open")


# --- Salt ---------------------------------------------------------------------------------------------------------


## Sea water goes in, out of the sea that the crab is walking in.
func _pour(uid: int) -> void:
	var bowl: Dictionary = game.sim.by_uid(uid)
	if bowl.is_empty():
		return
	go_to(bowl, func() -> void:
		if not Salt.fill(game.sim, still(bowl), game.clock.now()):
			return
		_wet(uid)
		say("sea_in")
		game.save(), false)


## A touch on a bowl with sea water in it. Returns whether it was one.
func touch_brine(thing: Dictionary) -> bool:
	if not Salt.is_in(thing) or game.together.away.on():
		return false
	var uid := int(thing.uid)
	go_to(thing, func() -> void:
		var bowl := still(thing)
		if Salt.collect(game.sim, bowl, game.clock.now()) == 0:
			_wet(uid)
			say("sea_wait" if game.sim.is_walking() else "sea_wait_still")
			return
		used(bowl)
		gesture("pick", 0.5)
		game.sound.effect("pick", 1.2, 0.7)
		var from: Vector3 = node_of(bowl).global_position + Vector3(0, 0.25, 0)
		game.home.refresh()
		game.home.pop(uid, 0.08, false)
		for i in Salt.GIVES:
			var flying := Node3D.new()
			game.add_child(flying)
			flying.global_position = from + Vector3(0.08 * (i * 2 - 1), 0, 0)
			game.look.put_mesh(PatchModels.gift(Salt.ID), flying).scale = Vector3.ONE * 0.7
			game.into_satchel(flying, flying.queue_free)
		if not game.sim.seen("told:salt"):
			game.sim.mark_seen("told:salt")
			game.hud.say(line("salt") + " " + game.words.home.stuff[Salt.ID], 6.0)
		else:
			say("salt")
		game.save(), false)
	return true


func _wet(uid: int) -> void:
	gesture("splash", 1.0)
	game.sound.play("water")
	game.drip(game.home.things[uid].global_position + Vector3(0, 0.25, 0))
	game.home.refresh()
	game.home.pop(uid, 0.08, false)


# --- Soap ---------------------------------------------------------------------------------------------------------


## A bar that lies at home is for the nearest tub with something to wash.
func _soap(bar: Dictionary) -> void:
	used(bar)
	for id: String in Laundry.TUBS:
		for tub: Dictionary in game.sim.state.home.items:
			if tub.id == id:
				if game.wash_day.can_wash(tub):
					game.wash_day.go(tub, [], bar)
				else:
					say("soap_clean")
				return
	say("soap_none")


## Beside a tub. With more than one scent to hand, they choose.
func _with_soap(uid: int) -> void:
	var bars := Soap.to_hand(game.sim)
	var tub: Dictionary = game.sim.by_uid(uid)
	if tub.is_empty() or bars.is_empty():
		return
	if bars.size() == 1:
		game.wash_day.go(tub, [], bars[0])
		return
	_for = {"kind": "soap", "uid": uid}
	lay_out()
	say("soap_which")


# --- The tray -----------------------------------------------------------------------------------------------------


func fill(cloth: Cloth) -> void:
	cloth.piles = []
	match _for.get("kind"):
		"soap":
			var bars := Soap.to_hand(game.sim)
			for i in bars.size():
				var it := Soap.tidy(bars[i].get("look"))
				cloth.things.append({"kind": "soap", "id": str(i), "picture": game.satchel.picture_of("soap", FurnitureModels.dye_of(bars[i])), "paint": "soap:" + FurnitureModels.dye_of(bars[i]), "under": "%d washes" % it.left if it.left > 1 else "one wash",
					"name": "Plain" if it.scent == "" else game.content.name_of(it.scent)})
		"blend":
			for blend: String in TeaBox.blends(game.sim):
				cloth.things.append({"kind": "blend", "id": blend, "picture": game.hud.thumbs.get("gift:" + Tea.parts(blend)[-1]), "under": Content.listed(Tea.parts(blend).map(Tea.word)) if Tea.is_named(blend) else "", "name": Tea.name_of(blend)})


func act(choice: Dictionary) -> void:
	game.hud.cloth.open = false
	var thing: Dictionary = game.sim.by_uid(int(_for.get("uid", -1)))
	if thing.is_empty():
		return
	match choice.kind:
		"soap":
			var bars := Soap.to_hand(game.sim)
			if int(choice.id) < bars.size():
				game.wash_day.go(thing, [], bars[int(choice.id)])
		"blend":
			go_to(thing, func() -> void:
				var box := still(thing)
				TeaBox.fill(game.sim, box, choice.id)
				keep(box, "open", true)
				gesture("tie", 0.6)
				game.sound.effect("page", 0.9, 0.6)
				game.hud.say(line("tea_in").format({"tea": Tea.name_of(choice.id)}) + ("" if game.sim.seen("told:tea_box") else " " + line("tea_take")), 5.0)
				game.sim.mark_seen("told:tea_box")
				game.save())


# --- Tune box -----------------------------------------------------------------------------------------------------


func _teach(uid: int) -> void:
	var box: Dictionary = game.sim.by_uid(uid)
	if box.is_empty():
		return
	go_to(box, func() -> void:
		_stop()
		TuneBox.learn(game.sim, still(box))
		game.home.refresh()  # Drawn again for that, so before its lid goes up.
		_wind(uid)
		say("tune_new", 3.0)
		game.save())


## Wound up, it opens and plays. Another touch begins it again.
func _wind(uid: int) -> void:
	var box: Dictionary = game.sim.by_uid(uid)
	_stop()
	gesture("tie", 0.6)
	for i in 4:
		game.sound.effect("tap", 1.7 + i * 0.1, 0.35)
	var tune := TuneBox.notes(box)
	if TuneBox.could_learn(game.sim, box):  # So that This tune lies beside it.
		game.hands.keep_warm(uid)
	if tune.is_empty():
		game.home.pop(uid, 0.05, false)
		say("tune_none", 5.0)
		return
	var voice := "pluck" if game.sound.has("pluck") else "note"
	var notes := []
	for again in 2:
		for n: Array in HomeTune.sung(tune):
			var at: float = 0.75 + (again * (HomeTune.STEPS + 1) + n[0]) * BEAT
			notes.append([at, pow(2.0, (HomeTune.SCALE[n[1]] + 12) / 12.0), 0.50 if again == 0 else 0.42, voice])
			if n[2] > 2:  # A long note rings twice, like a comb of steel.
				notes.append([at + BEAT, pow(2.0, HomeTune.SCALE[n[1]] / 12.0), 0.22, voice])
	notes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if game.furniture.sets.play.playing() >= 0:  # One at a time.
		game.furniture.sets.play._stop_song()
	_song = {"uid": uid, "notes": notes, "at": 0.0, "until": notes[-1][0] + 1.4, "tune": tune}
	_lift(uid, tune)
	game.sound.stop_tune()
	if not game.sim.seen("told:tune_box"):
		game.sim.mark_seen("told:tune_box")
		say("tune", 3.0)


## The lid and the drum are there by themselves only while it plays. At rest the box is one drawing.
func _lift(uid: int, tune: Array) -> void:
	var node: Node3D = game.home.things.get(uid)
	if node == null:
		return
	game.home.wake(uid)
	(node.get_child(0) as MeshInstance3D).mesh = Models.tune_case()
	_song.node = node
	_song.lid = Node3D.new()
	_song.lid.position = Models.LID
	node.add_child(_song.lid)
	game.look.put_mesh(Models.tune_lid(), _song.lid)
	_song.drum = Node3D.new()
	_song.drum.position = Models.DRUM
	node.add_child(_song.drum)
	game.look.put_mesh(Models.tune_drum(tune), _song.drum, Vector3.ZERO, false)


func _play_on(dt: float) -> void:
	_song.at += dt
	while not _song.notes.is_empty() and _song.notes[0][0] <= _song.at:
		var n: Array = _song.notes.pop_front()
		game.sound.effect(n[3], n[1], n[2])
	if not is_instance_valid(_song.get("node")) or _song.node.is_queued_for_deletion():
		_lift(int(_song.uid), _song.tune)  # Drawn anew meanwhile.
	if is_instance_valid(_song.get("lid")):
		var open: float = smoothstep(0.35, 0.95, _song.at) * (1.0 - smoothstep(_song.until - 0.5, _song.until, _song.at))
		_song.lid.rotation.x = -1.75 * open
		_song.drum.rotation.x += dt * TAU / (BEAT * (HomeTune.STEPS + 1)) * float(_song.at > 0.6)
		game.home.wake(int(_song.uid))
	if _song.at >= _song.until or not game.home.things.has(int(_song.uid)) or game.furniture.sets.play.playing() >= 0:
		_stop()


func is_playing(uid: int) -> bool:
	return int(_song.get("uid", -1)) == uid


func _stop() -> void:
	if _song.is_empty():
		return
	var was := _song
	_song = {}
	for part: String in ["lid", "drum"]:
		if is_instance_valid(was.get(part)):
			was[part].queue_free()
	if is_instance_valid(was.get("node")) and not was.node.is_queued_for_deletion() and was.node.get_child_count() > 0:
		(was.node.get_child(0) as MeshInstance3D).mesh = ObjectModels.get_mesh(TuneBox.ID)
		game.home.wake(int(was.uid))


# --- Tea box ------------------------------------------------------------------------------------------------------


func _open_tea(uid: int) -> void:
	var box: Dictionary = game.sim.by_uid(uid)
	var open := not bool(own(box, "open", false))
	gesture("tie", 0.5)
	game.sound.effect("knock", 1.25 if open else 0.95, 0.5)
	keep(box, "open", open)
	if open:  # So that its tea lies beside it.
		game.hands.keep_warm(uid)
	if open and TeaBox.blend(box) == "":
		say("tea_empty" if not TeaBox.blends(game.sim).is_empty() else "tea_no_blend", 5.0)
	elif open:
		game.hud.say(Tea.name_of(TeaBox.blend(box)) + "." + ("" if game.sim.seen("told:tea_box") else " " + line("tea_take")), 4.0)
		game.sim.mark_seen("told:tea_box")


func _ask_blend(uid: int) -> void:
	if TeaBox.blends(game.sim).is_empty():
		say("tea_no_blend", 4.0)
		return
	_for = {"kind": "blend", "uid": uid}
	lay_out()
	say("tea_which")


## On a beach, from the satchel: the player sits down on the sand, and the box stands open with both cups beside it.
func ashore(box: Dictionary) -> void:
	var blend := TeaBox.blend(box)
	if blend == "":
		if TeaBox.blends(game.sim).is_empty():
			say("tea_no_blend", 4.0)
			return
		blend = TeaBox.blends(game.sim)[0]  # Down here nobody wants to be sent home for it.
		TeaBox.fill(game.sim, box, blend)
	var out := Node3D.new()
	var shown := box.duplicate(true)
	shown.look.open = true
	var parts := Layered.parts(box)
	shown.parts = []
	game.look.put_mesh(Models.own_mesh(TeaBox.ID, Layered.own_look(shown)), out, Vector3(0.62, 0, 0.52)).rotation.y = -0.95
	var cups := []
	for i in 2:
		var part: Variant = parts[i] if i < parts.size() else null
		var mesh := Models.cup_of(part, true)
		var size := 0.17 / maxf(mesh.get_aabb().size.x, 0.01)
		var cup: MeshInstance3D = game.look.put_mesh(mesh, out, Vector3(-0.10 + 0.12 * i, -mesh.get_aabb().position.y * size, 0.10 - 0.30 * i))
		cup.scale = Vector3.ONE * size
		cups.append(cup)
	var sits := SitAshore.of(game)
	var sips := [0]
	var steps: Dictionary = game.words.what_next.sit_ashore
	sits.begin(out, {"step": steps.drink, "do": func() -> void: _drink_ashore(sits, cups, sips), "out": steps.out, "nobody": line("tea_alone"), "joined": line("tea_joined")}, func() -> void:
		game.sim.mark_seen("used:" + TeaBox.ID)
		game.save())
	if not sits.on:
		say("tea_not_here", 4.0)
		return
	game.hud.say(Tea.name_of(blend) + ".", 3.0, "", true)


## The cup never runs dry. The first sip warms, and with company there is something to listen to.
func _drink_ashore(sits: SitAshore, cups: Array, sips: Array) -> void:
	sips[0] += 1
	if is_instance_valid(cups[0]):
		cups[0].visible = false
	game.person.cup = true
	game.person.set("_sip", 0.0)  # A sip now, and then one now and then.
	sits.sound("cup", 0.5)
	sits.guest_sips()
	if sits.guest != "" and is_instance_valid(cups[1]) and sits._who.kind == "folk":
		cups[1].visible = false
	if sips[0] == 1:
		Kitchen.drunk(game.sim, game.clock.now(), false)
	if sits.guest != "" and sits.talk():
		return
	if sips[0] == 1:
		sits.say(line("tea_warm"), 4.0)
