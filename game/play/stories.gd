class_name Stories
extends Node
## The small stories: Nell and her boat, Ines and the caves, the old shell, the odd sock, going indoors, and the rare
## sights. What can happen is in core/tales.gd. How the places look is in world/headland.gd and world/cove.gd.

const HUM_EVERY := 7.5
const WORTH_KEEPING := 8  ## Things and plants, before Nipper says that the home is kept.
const SHIVER := 2.6
const CHIME := [0, 4, 7, 12, 9, 7]  ## The tune the shell chime plays, in semitones.
const CHOICES := {
	"c_boat": {"place": "washing_cove", "options": ["leave", "move"]},
	"c_garden": {"place": "grass_shoulder", "options": ["clear", "wild"]},
	"c_stone": {"place": "sounding_caves", "options": ["push", "keep"]},
}

var game: Node
var sea_glow := Vector3.ZERO  ## Something in deep water, answering: x, z and strength.
var inside := -1  ## The hut or cottage the player has gone into.
var _pane: MeshInstance3D
var _puff := 0.0
var _hum := 3.0
var _shiver := 0.0  ## Seconds the stone that hums with the cave still trembles.
var _glow: MeshInstance3D
var _ring := {}  ## Stones still trembling, and for how long.
var _sock: MeshInstance3D
var _socks := -1
var _doorstep: MeshInstance3D
var _step_found := false
var _sail: MeshInstance3D
var _lights: MultiMeshInstance3D
var _light_t := -1.0
var _light_at := []  ## Which plant each is over, and how far from it.
var _other: MeshInstance3D
var _other_t := -1.0
var _other_from := 0.0
var _gull_told := false
var _bench := false
var _run := 0  ## Goes up with each new visit or home, so that a sight from before knows to stop.

func _init(main: Node) -> void:
	game = main


func build() -> void:
	game.close.said.connect(_night_goes_on)
	game.close.said.connect(func(line: String) -> void:
		if GivenBack.is_rung_in(line):
			_ting())
	game.sim.happened.connect(func(kind: String, id: String) -> void:
		if kind == "peg":
			game.hud.say(str(Named.about(id).things.peg_gone).trim_prefix(Sayings.TOLD), 5.0)
		elif kind == "fruit":
			var line: String = game.words.fruits.first if Fruits.own(game.sim).size() == 1 else game.words.fruits.same
			game.nipper.later(line.format({"tree": game.content.name_of(id).to_lower()})))
	var m := MeshKit.new(90)
	Scenery.boat(m, Vector3.ZERO, 0.0, Color("3d7f8c"))
	m.stick(Vector3(0, 0.2, 0.15), Vector3(0, 3.3, 0.15), 0.05, Color("8a6a52"), 7)
	for t: Array in [[0.08, -1.45, Color("f7f1e4")], [0.24, 1.35, Color("d9694a")]]:
		m.surf(6, 8, func(u: float, v: float) -> Vector3:
			return Vector3(0.22 * sin(u * PI) * sin(v * PI * 0.9), lerpf(0.75, 3.1, v), t[0] + t[1] * u * (1.0 - v * 0.95)), t[2], false, false)
	_sail = game.look.put(m, game, Vector3.ZERO, false)
	_sail.scale = Vector3.ONE * 1.5
	_sail.visible = false


func say(what: String, seconds := 0.0) -> void:
	var line: Variant = game.words.tales[what]
	game.hud.say(line if line is String else line[randi() % line.size()], seconds)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func step(dt: float) -> void:
	_go_with(dt)
	_at_the_line()
	_at_the_step()
	_indoors(dt)
	_shine(dt)
	_pass_by(dt)
	if not _gull_told and game.mode == game.Mode.HOME:
		_gull_told = true
		var news := Tales.gull_news(game.sim)
		if not news.is_empty():
			var left: String = game.words.tales.odd[news.left]
			game.nipper.sometime(game.words.tales.gull % [game.content.plants[news.took].gift, left])
		var sim: Sim = game.sim  # A home that dug up the teapot before Nipper had thought about it.
		if "s_teapot" in sim.state.secrets and not sim.seen("told:question") and not sim.seen("below") and int(sim.state.visit.number) > 1:
			sim.mark_seen("told:question")
			game.nipper.sometime(game.words.nipper.question_late)
		_home_is_kept()
	if game.shore:
		_ashore(dt)
	elif _bench:
		_bench = false


## Once there is something here to lose, Nipper has it among his small news that nothing is lost, and another time, where
## it can be done and hasn't been, that the home can come along to a new phone. Each once in a home.
func _home_is_kept() -> void:
	var sim: Sim = game.sim
	if int(sim.state.visit.number) < 2 or game.together.away.on() or sim.state.home.items.size() + sim.state.home.plants.size() < WORTH_KEEPING:
		return
	if not sim.seen("told:home_kept"):
		sim.mark_seen("told:home_kept")
		game.nipper.sometime(game.words.nipper.home_kept)
	elif game.backup.can() and not game.backup.on and int(sim.state.visit.number) > 3 and not sim.seen("told:home_copies"):
		sim.mark_seen("told:home_copies")
		game.nipper.sometime(game.words.nipper.home_copies)


func begin() -> void:
	_gull_told = false
	_socks = -1
	_step_found = false
	inside = -1
	game.person.visible = true  # They may have been indoors.
	_run += 1
	_light_t = -1.0
	_other_t = -1.0
	sea_glow = Vector3.ZERO
	for node: Variant in [_lights, _other]:
		if is_instance_valid(node):
			node.queue_free()


# --- On foot ----------------------------------------------------------------------------------------------------------


func _ashore(dt: float) -> void:
	var shore: Shore = game.shore
	see_in(dt)
	if game.mode != game.Mode.SHORE:
		return
	if _bench and not game.close.has_view() and (game.walker.is_walking() or game.person.action == ""):
		_bench = false
		game.view.reframe(game.ashore.shot())
	if shore.place == "sounding_caves":
		_hum -= dt
		if _hum <= 0.0:
			_hum = HUM_EVERY
			_note(Headland.STONES[Headland.HUM][0], 0.30 + 0.25 * float(game.walker.tile.y < 8), true)
			if "s_marks" not in game.sim.state.secrets:  # Its own stone shivers with it, for whoever can't hear it.
				_shiver = SHIVER
				if game.walker.tile.y < 8:
					game.buzz(0.15)
		_show_shiver(shore, dt)
	for id: String in _ring.keys():
		_ring[id] -= dt
		var stone: Node3D = shore.extras.get(id)
		if stone == null or _ring[id] <= 0.0:
			_ring.erase(id)
		if stone:
			stone.rotation.z = 0.05 * maxf(0.0, _ring.get(id, 0.0)) * sin(game.time() * 46.0)


## Rock that stands before them is out of the way, and in the caves the view comes in with them. At a friend's too.
func see_in(dt: float) -> void:
	var shore: Shore = game.shore
	Headland.hold_roof(shore, game.view.global_position, game.person.global_position, dt)
	Headland.hold_walls(shore, game.view.global_position)
	if shore.place == "sounding_caves" and game.mode in [game.Mode.SHORE, game.Mode.VISITING] and not game.close.has_view():
		game.view.reframe("cave" if game.walker.tile.y < 8 and game.walker.tile.x > 1 else "cliff")


## The stone that hums with the cave trembles for as long as it does, with light running out from its foot.
func _show_shiver(shore: Shore, dt: float) -> void:
	_shiver = maxf(0.0, _shiver - dt)
	if is_instance_valid(_glow) and _glow.get_parent() != shore:
		_glow.queue_free()
		_glow = null
	if _shiver <= 0.0:
		if is_instance_valid(_glow):
			_glow.visible = false
		return
	if not is_instance_valid(_glow):
		_glow = MeshInstance3D.new()
		var card := PlaneMesh.new()
		card.size = Vector2.ONE * 3.2
		_glow.mesh = card
		_glow.material_override = ShaderMaterial.new()
		_glow.material_override.shader = load("res://look/shaders/shiver.gdshader")
		_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glow.set_meta("no_shadow", true)
		shore.add_child(_glow)
		_glow.position = shore.at(shore.spot(Headland.HUM)) + Vector3(0, 0.05, 0)
	var k := 1.0 - _shiver / SHIVER
	_glow.visible = true
	_glow.material_override.set_shader_parameter("k", k)
	var stone: Node3D = shore.extras.get(Headland.HUM)
	if stone and not _ring.has(Headland.HUM):
		stone.rotation.z = 0.0 if _shiver <= dt else 0.022 * sin(k * PI) * sin(game.time() * 52.0)


## A stone's note, or the same one from the caves: longer, lower and from everywhere.
func _note(semitones: int, loud: float, cave := false) -> void:
	var deeper: int = 7 if cave and game.sim.state.choices.get("c_stone") == "push" else 0
	if cave:
		game.sound.effect("pad", pow(2.0, (semitones - deeper) / 12.0), loud * 1.3)
		game.sound.effect("pad", pow(2.0, (semitones - 12 - deeper) / 12.0), loud)
	else:
		game.sound.effect("note", pow(2.0, semitones / 12.0), loud)
		game.sound.effect("knock", 1.7, 0.25)


## What there is to touch in these places, as [name, point in the world, tile to walk to].
func points(shore: Shore) -> Array:
	var out := []
	var add := func(id: String, at: Vector3, tile: Vector2i) -> void: out.append([id, shore.global_transform * at, tile])
	match shore.place:
		"grass_shoulder":
			if "s_old_shell" in game.sim.state.secrets:
				if game.sim.state.choices.get("c_garden", "") == "clear":
					add.call("bench", shore.at(shore.spot("bench")) + Vector3(0, 0.5, 0), shore.spot("bench"))
				add.call("shell", Headland.SHELL_MIDDLE + Vector3(0, 2.2, 3.6), Vector2i(11, 8))
		"sounding_caves":
			for id: String in Headland.STONES:
				add.call(id, shore.at(shore.spot(id)) + Vector3(0, 0.6, 0), shore.spot(id))
			var pushed: bool = game.sim.state.choices.get("c_stone") == "push"
			add.call("boulder", Headland.boulder_at(pushed), Vector2i(2, 9) if pushed else shore.spot("boulder"))
			add.call("marks", shore.at(shore.spot("marks")) + Headland.OUT + Vector3(0.2, 0.9, 0.1), shore.spot("marks") + Vector2i(-1, 1))
		"washing_cove":
			for at in Cove.sock_places(shore, game.sim):  # Each answers, and whoever is playing walks to the one they touched.
				for down: float in [0.15, 0.02, 0.28]:  # All of it, or the boat behind would take a touch on its toe.
					add.call("socks", at - Vector3(0, down, 0), Vector2i(clampi(Shore.tile_under(at.x, at.z).x, 5, 7), shore.spot("socks").y))
			add.call("nest", shore.extras.nest.position + Vector3(0, 0.3, 0), Vector2i(6, 12) if game.sim.state.choices.get("c_boat") == "move" else Vector2i(12, 12))
	for what: String in Strand.WHOSE:
		if shore.extras.has(what) and not Strand.words(game.sim, what).is_empty():
			add.callv([what] + Strand.where(shore, what))
	for id: String in GivenBack.about(shore, game.sim, game.walker.tile):
		add.callv([id] + GivenBack.where(shore, id))
	return out


## The one a touch is on and how far it is from it, or [[], INF].
func _under(at: Vector2) -> Array:
	var best := [[], game.REACH * 1.15]
	for p: Array in points(game.shore) if game.ashore.walked_in() != Burrows.PLACE else []:
		var gap: float = game.screen_gap(p[1], at)
		if p[0] == "socks":  # Small, and with a boat and a pool right behind, which a touch on the sock itself isn't for. Beside it, it is for them.
			gap = maxf(0.0, gap - 12.0) if gap < 22.0 else INF
		if gap < best[1]:
			best = [p, gap]
	return best if best[0] else [[], INF]


func gap_ashore(at: Vector2) -> float:
	return _under(at)[1]


func tap_ashore(at: Vector2) -> bool:
	var found: Array = _under(at)[0]
	if found.is_empty():
		return false
	_go(found, game.shore)
	return true


## Walks to one of them by name, as if it had been touched.
func go_to(id: String) -> void:
	for p: Array in points(game.shore):
		if p[0] == id:
			_go(p, game.shore)


func _go(to: Array, shore: Shore) -> void:
	var tile: Vector2i = to[2]
	var id: String = to[0]
	game.walker.go([tile] as Array[Vector2i], not shore.can_walk(tile), func() -> void:
		if game.shore == shore:
			_touch(id, shore))


func _touch(id: String, shore: Shore) -> void:
	match id:
		"row", "tracks":
			_look_over(id, shore)
		"stone_1", "stone_2", "stone_3":
			_ring_stone(id, shore)
		"washed_bell", "washed_trumpet", "washed_board", "washed_lamp":
			_look_at_theirs(id, shore)
		"marks":
			if "s_marks" not in game.sim.state.secrets:
				say("slab", 5.0)
			elif game.together.in_company():
				say("company", 4.0)
			else:
				game.together.alone_again()
				game.pastimes.named("chamber").enter(shore)
		"boulder":
			if game.sim.state.choices.has("c_stone"):
				say("boulder_" + game.sim.state.choices.c_stone, 4.5)
			else:
				ask("c_stone")
		"bench":
			var b := shore.at(shore.spot("bench"))
			game.walker.take_seat(Transform3D(Basis(), b + Vector3(0, 0.05, 0.10)), "sit")
			await _wait(0.7)
			if game.shore == shore and game.person.action == "sit":
				_bench = true
				game.view.reframe("vista")
				say("bench", 5.0)
		"shell":
			if not game.sim.state.choices.has("c_garden"):
				ask("c_garden")
			else:
				say("shell_" + game.sim.state.choices.c_garden, 4.5)
		"nest":
			say("nest_" + game.sim.state.choices.get("c_boat", "eggs"), 4.5)
			game.sound.play("chirp")
		"socks":
			if Tales.take_sock(game.sim):
				game.person.action = "pick"
				await _wait(0.4)
				if game.person.action == "pick":
					game.person.action = ""
				if game.shore != shore:
					return
				Cove._socks(shore, game.sim)
				game.sound.play("cloth")
				say("sock_taken", 6.0)
			else:
				say("socks", 4.5)


## The night along the sand goes on with what is said.
func _night_goes_on(line: String) -> void:
	var night := _night()
	if night:
		night.step_on(Named.chapters(StrandNight.TELLS).filter(func(c: Dictionary) -> bool: return c.id == StrandNight.CHAPTER)[0].says.find(line))


## Whether there is more to see just now than whoever is being talked to.
func looks_on() -> bool:
	var night := _night()
	return night != null and night.stage >= 0 and game.neighbours.talking_to == StrandNight.TELLS


func _night() -> StrandNight:
	return game.shore.extras.get("night") if game.shore else null


## What somebody has left about: one thing about it at a time, and another for each touch on it.
func _look_over(what: String, shore: Shore) -> void:
	game.sound.play("tap")  # Whoever stands beside it already takes no step to be heard.
	var all := Strand.words(game.sim, what)
	var next := [0]
	var more := func() -> String:
		next[0] += 1
		return all[next[0]] if next[0] < all.size() else ""
	game.close.talk(shore.extras[what], Named.about(Strand.WHOSE[what]).name, [all[0]], Callable(), {"again": more, "view": false})


## Something that somebody has back. The bell rings and swings, there is the cave in the trumpet, and the rest is looked at.
func _look_at_theirs(id: String, shore: Shore) -> void:
	game.person.look_at_point(shore.global_transform * GivenBack.where(shore, id)[0], 2.0)
	match id:
		"washed_bell":
			_ting()
			game.buzz(0.15)
			GivenBack.swing(shore, game.view.still)
		"washed_trumpet":
			_note(Headland.STONES[Headland.HUM][0], 0.45, true)
			game.hud.say(SeaFinds.all()[id].carry + ".", 4.0)
		_:
			game.sound.play("tap")
			game.hud.say(SeaFinds.all()[id].carry + ".", 4.0)


func _ting() -> void:
	game.sound.effect("bell", 1.9, 0.6)


func _ring_stone(id: String, shore: Shore) -> void:
	game.person.action = "pat"
	game.person.strike = 1.0
	_ring[id] = 1.0
	_note(Headland.STONES[id][0], 0.9)
	var listened: bool = game.story_play.rang(Headland.STONES[id][0], "stones")
	await _wait(0.45)
	if game.person.action == "pat":
		game.person.action = ""
	if listened:  # Somebody goes by the tune, and the cave keeps its answer for another time.
		return
	if "s_marks" in game.sim.state.secrets or game.shore != shore:
		return
	if id != Headland.HUM:
		say("wrong_note", 3.6)
		_hum = 1.0  # Again, for comparison.
		return
	_hum = HUM_EVERY + 5.0
	_note(Headland.STONES[id][0], 0.9, true)
	_note(Headland.STONES[id][0] + 7, 0.6, true)
	await open_slab(shore)


## The stone at the side of the cave rolls back, and the steps behind it are found.
func open_slab(shore: Shore) -> void:
	game.shake(1.6)
	game.sound.play("rumble")
	var slab: Node3D = shore.extras.slab
	game.turn_towards(shore.to_global(shore.at(shore.spot("marks"))))
	shore.extras.way_light.visible = true
	create_tween().tween_property(slab, "position", Headland.slab_at(shore, true), 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await _wait(1.8)
	if game.shore == shore and game.mode == game.Mode.SHORE:  # Or on the way home already, and it keeps until next time.
		game.ashore._found("s_marks", shore)


## Called when the words about a find have been read.
func after(id: String) -> void:
	if id == "s_old_shell" and not game.sim.state.choices.has("c_garden") and game.shore:
		ask("c_garden")


# --- Choices ----------------------------------------------------------------------------------------------------------


func ask(id: String) -> void:
	var said: Dictionary = game.words.choices[id]
	var options := []
	for i in 2:
		options.append([said.options[i], _choose.bind(id, CHOICES[id].options[i])])
	options.append(["Decide another day", game.hud.close])
	game.hud.open_choice(said.ask, options)


func _choose(id: String, option: String) -> void:
	game.hud.close()
	game.sim.choose(id, option, game.clock.now())
	game.save()
	var shore: Shore = game.shore
	if shore == null or shore.place != CHOICES[id].place:
		return
	if id == "c_stone" and option == "push":
		await _roll(shore)
		if game.shore != shore:
			return
	if id == "c_garden" and not shore.can_walk(game.walker.tile):
		game.walker.enter(Vector2i(11, 8), shore.at, shore.can_walk)
	shore.show_life(game.sim)
	game.sound.play("grow")
	game.hud.say(game.words.choices[id].results[CHOICES[id].options.find(option)], 6.5)


## The crab hums one very low note, and the stone thinks better of it.
func _roll(shore: Shore) -> void:
	game.hud.say(game.words.tales.rolling % game.sentence_name(), 3.4)
	game.crab.happy = 3.0
	game.sound.effect("crab", 0.55, 1.0)
	game.sound.effect("pad", 0.35, 1.0)
	await _wait(1.0)
	if game.shore == shore and game.mode == game.Mode.SHORE and game._touches.is_empty():  # Everybody turns to see it go.
		var middle: Vector3 = shore.to_global((Headland.boulder_at(false) + Headland.boulder_at(true)) * 0.5)
		var size: Vector2 = game.get_viewport().get_visible_rect().size
		if game.view.is_position_behind(middle) or not Rect2(30, 90, size.x - 60, size.y - 330).has_point(game.view.unproject_position(middle)):
			game.turn_towards(middle)
		game.person.look_at_point(middle, 5.0)
	game.shake(3.4)
	game.sound.play("rumble")
	await _wait(0.7)
	if not is_instance_valid(shore.extras.boulder):
		return
	# Anyone standing where it is going to roll steps out of the way.
	if game.shore == shore and game.walker.tile.x < 6 and game.walker.tile.y in range(6, 12):
		if game.mode == game.Mode.SHORE:  # Or on the way to the claw already.
			game.walker.go([Vector2i(7, 9)] as Array[Vector2i], false)
		await _wait(1.0)
	var t := create_tween()
	t.tween_property(shore.extras.boulder, "position", Headland.boulder_at(true), 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(shore.extras.boulder, "rotation:z", 2.4, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	game.knock(0.9)
	game.hands.puff(shore.global_transform * (Headland.boulder_at(true) + Vector3(0, -1.0, 0)), 1.6)
	await _wait(0.5)


# --- At home ----------------------------------------------------------------------------------------------------------


## The washing line here that the sock is on, once it stands there to be seen.
func _line() -> Dictionary:
	var line := Tales.line_of(game.sim)
	return line if game.home.things.has(int(line.get("uid", -1))) else {}


## The sock from Washing Cove, at the far end of the line, and then the other one.
func _at_the_line() -> void:
	var count := Tales.socks_at_home(game.sim)
	var line := _line() if count > 0 else {}
	if line.is_empty():
		count = 0
	if count != _socks or count > 0 and (not is_instance_valid(_sock) or _sock.get_parent() != game.home):
		_socks = count
		if is_instance_valid(_sock):
			_sock.queue_free()
		_sock = null
		if count == 0:
			return
		var m := MeshKit.new(91)
		for i in count:
			Cove.sock(m, Vector3(1.20 - i * 0.13, 1.60, 0.0), Cove.SOCKS[0], 0.8)
		_sock = game.look.put(m, game.home)
	if _sock:
		var node: Node3D = game.home.things[int(line.uid)]
		_sock.transform = node.transform
		_sock.visible = node.visible


## The old doorstep at the back of the third terrace, under crust until somebody brushes it off.
func _at_the_step() -> void:
	var open: bool = "terrace_3" in game.sim.state.home.terraces
	var found: bool = "s_doorway" in game.sim.state.secrets
	if not open or is_instance_valid(_doorstep) and _step_found == found and _doorstep.position.is_equal_approx(step_at()):
		return
	if is_instance_valid(_doorstep):
		_doorstep.queue_free()
	_step_found = found
	var m := MeshKit.new(92)
	if found:
		m.surf(16, 5, func(u: float, v: float) -> Vector3:
			return Vector3((u - 0.5) * 1.30, 0.10 - 0.055 * exp(-pow((u - 0.5) * 5.0, 2.0)) * sin(v * PI), (v - 0.5) * 0.34), Color("c9c2b2"), false, false)
		m.box(Vector3(0, 0.02, 0), Vector3(1.34, 0.10, 0.36), Color("b3ab9b"))
		for x: float in [-0.74, 0.74]:
			m.box(Vector3(x, 0.24, -0.02), Vector3(0.15, 0.48, 0.20), Color("8a7462"), Vector3(0, 0, 0.05 * signf(x)))
	else:
		m.box(Vector3(0, 0.03, 0.02), Vector3(1.32, 0.09, 0.30), Color("cfc6b4"))
		for i in 13:
			m.ball(Vector3(-0.72 + i * 0.12, 0.09 + 0.02 * sin(i * 2.0), 0.05 * sin(i * 3.0) - 0.03), Vector3(0.12, 0.07, 0.13), m.vary(Color("dcc3a0").lerp(Color("bd7f68"), 0.5 * float(i % 3 == 0)), 0.04), 9, 6, 0.1)
	_doorstep = game.look.put(m, game.home, step_at())


func step_at() -> Vector3:
	var r: Rect2i = Content.TERRACE_RECTS.terrace_3
	var behind: bool = Grown.FIRST in game.sim.state.home.terraces or Ledge.at(game.sim.state) == Grown.FIRST  # Its bank stands where the step would be.
	return Home.at(Vector2i(r.position.x + 3, r.position.y), game.home.height_of("terrace_3")) + Vector3(-0.5, 0.0, -0.25 if behind else -0.70)


## Touches at home that belong to a story. Returns whether this was one.
func tap_home(at: Vector2) -> bool:
	if inside >= 0:
		come_out()
		return true
	var step_: Vector3 = game.home.global_transform * (step_at() + Vector3(0, 0.1, 0))
	if is_instance_valid(_doorstep) and game.screen_gap(step_, at) < minf(game.REACH, game.hands.gap_to_thing) and not game.hands.hides(step_):
		game.walker.go([Vector2i(0, -10), Vector2i(1, -10)] as Array[Vector2i], false, _brush)
		return true
	return tap_sock(at)


## The sock on the line, in the garden or in a room.
func tap_sock(at: Vector2) -> bool:
	if is_instance_valid(_sock) and _sock.visible and game.screen_gap(_sock.global_transform * Vector3(1.14, 1.42, 0), at) < 20.0:
		game.walker.go([Sim.tile_of(_line()) + Vector2i(2, 0)] as Array[Vector2i], true, func() -> void:
			if Tales.find_pair(game.sim, game.clock.now()):
				_told("s_sock")
			elif Tales.wear_pair(game.sim, game.clock.now()):
				_at_the_line()
				game.sound.effect("peg", 1.0, 0.6)
				game.buzz(0.2)
				game.dressing.show_off()
				say("sock_pair", 4.0)
			elif Tales.of(game.sim).sock == "hung":
				say("sock_alone", 4.0))
		return true
	return false


func _brush() -> void:
	if "s_doorway" in game.sim.state.secrets:
		say("doorstep", 5.0)
		return
	game.person.rotation.y = PI
	game.person.action = "dig"
	game.sound.play("dig")
	var here: int = game.homes
	await _wait(1.6)
	if here != game.homes:
		return
	if game.person.action == "dig":
		game.person.action = ""
	while here == game.homes and (game.hud.is_open() or game.hud.cloth.open or game.hands.busy()):  # It waits until they are done.
		await get_tree().process_frame
	if here == game.homes and game.mode == game.Mode.HOME and game.sim.find_secret("s_doorway", game.clock.now()):
		_told("s_doorway")


func _told(id: String) -> void:
	game.sound.play("grow")
	game.hud.open_talk("", game.words.secrets[id], func() -> void:
		game.hud.close()
		game.hud.bump()
		game.nipper.later(game.words.nipper[id]))


## A touch on the washing line with the sock in hand hangs it up.
func hang(line: Dictionary) -> bool:
	if Tales.of(game.sim).sock != "held":
		return false
	game.walker.go([Sim.tile_of(line) + Vector2i(2, 0)] as Array[Vector2i], true, func() -> void:
		if Tales.hang_sock(game.sim, int(line.uid)):
			game.sound.play("cloth")
			game.home.pop(int(line.uid), 0.05, false)
			say("sock_hung", 5.0))
	return true


# --- Indoors ----------------------------------------------------------------------------------------------------------


## The tile in front of its door.
func doorstep(house: Dictionary) -> Vector2i:
	var at: Vector3 = game.home.rest_of(house) * (BuildModels.DOORS[house.id] + Vector3(0, 0, 0.8))
	return Vector2i(roundi(at.x + 2.8), roundi(at.z + 5.5 - Home.FRONT))


## The free tile nearest to a doorstep where something stands or the garden ends, so that nobody is ever kept out of their
## house. On its own terrace if there is one, or else wherever the player is.
func _beside(house: Dictionary, step: Vector2i) -> Vector2i:
	var best: Vector2i = game.walker.tile
	var near := INF
	for tile: Vector2i in game.sim.tiles_of(game.sim.terrace_of(Sim.tile_of(house))):
		var far := Vector2(tile - step).length()
		if far < near and game.open_at_home(tile):
			near = far
			best = tile
	return best


## Whether the player is in a drawn room that has a door into this house.
func is_beside_door(sim: Sim, house: Dictionary) -> bool:
	var line: Array = House.plan(sim).joins.get(int(house.uid), [])
	return not line.is_empty() and line[2] == House.INTO[0] and House.plan(sim).rooms.any(func(r: Array) -> bool: return line[0] in r and game.walker.tile in r)


## The house that a touch goes into by the door from a drawn room, from inside that room, or {}. A friend's home has rules of
## its own.
func house_through(at: Vector2, sim: Sim, home: Home) -> Dictionary:
	for uid: int in House.plan(sim).joins:
		var house: Dictionary = sim.by_uid(uid)
		if house.is_empty() or not is_beside_door(sim, house):
			continue
		var line: Array = House.plan(sim).joins[uid]
		var side: Vector2i = Rims.SIDES[line[1]]
		var foot: Vector3 = home.tile_middle(line[0]) + Vector3(side.x, 0, side.y) * 0.5
		if [0.4, 0.9, 1.4].any(func(y: float) -> bool: return game.screen_gap(home.to_global(foot + Vector3(0, y, 0)), at) < minf(28.0, game.hands.gap_to_thing)):
			return house
	return {}


func tap_between(at: Vector2) -> bool:
	var house := house_through(at, game.sim, game.home)
	if not house.is_empty():
		go_in(house)
	return not house.is_empty()


## Through the door, into the room behind it (play/indoors.gd). Without one, a light comes on.
func go_in(house: Dictionary) -> void:
	var turned := Basis(Vector3.UP, -int(house.turn) * PI * 0.5)
	var tile := doorstep(house)
	var by_side := is_beside_door(game.sim, house)
	if by_side:
		tile = House.plan(game.sim).joins[int(house.uid)][0]
	elif game.sim.terrace_of(tile) != game.sim.terrace_of(Sim.tile_of(house)) or not game.open_at_home(tile):
		tile = _beside(house, tile)
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if not game.home.things.has(int(house.uid)):
			return
		game.sound.play("knock")
		game.home.pop(int(house.uid), 0.03, false)
		if game.rooms.enter(house, by_side):
			return
		game.person.rotation.y = turned.get_euler().y + PI
		game.person.visible = false
		inside = int(house.uid)
		_puff = 1.0
		_pane = game.look.put_mesh(BuildModels.light(house), game.home)
		_pane.transform = game.home.rest_of(house)
		say("inside_full" if Rooms.LEVELS.has(house.id) and not Rooms.has_room(house) else "inside", 6.0)
		await _wait(1.8)
		if inside == int(house.uid) and not game.hud.is_open() and not game.hud.cloth.open and not game.hands.busy():
			game.hud.open_choice(game.words.tales.quiet, game.sleeping.ways(come_out) + [["Come out", _out]]))


func _out() -> void:
	game.hud.close()
	come_out()


func come_out() -> void:
	inside = -1
	game.person.visible = true
	game.sound.play("knock")


func _indoors(dt: float) -> void:
	if inside >= 0 and (game.mode != game.Mode.HOME or game.walker.is_walking() or not game.home.things.has(inside) or game.hands.holds(inside)):
		inside = -1
		game.person.visible = true
	if inside < 0:
		if is_instance_valid(_pane):
			_pane.queue_free()
			_pane = null
		return
	_puff -= dt
	if _puff <= 0.0:
		_puff = 2.4
		var house: Dictionary = game.sim.by_uid(inside)
		game.hands.puff(game.home.global_transform * (game.home.rest_of(house) * BuildModels.chimney(house)), 0.5)


## The chime's tune. Honeyeaters who live here have learnt it, nearly.
func chime(thing: Dictionary) -> void:
	game.crabs.tune(CHIME.map(func(n: int) -> int: return n + 12), 0.17, 0.5)
	game.home.pop(int(thing.uid), 0.06, false)
	if game.sim.creature_step("honeyeater") == "settled" and game.light_now() in ["dawn", "day"]:
		await _wait(1.5)
		for i in CHIME.size():
			game.sound.effect("chirp", pow(2.0, (CHIME[i] - (1 if i == 4 else 0)) / 12.0) * 0.749, 0.8)
			await _wait(0.17)
		say("chime_birds", 3.6)
	else:
		say("chime", 3.6)


func whistle(post: Dictionary) -> void:
	game.sound.effect("chirp", 0.6, 1.0)
	game.home.pop(int(post.uid), 0.05, false)
	say("perch_gull" if game.sim.creature_step("gull") == "settled" else "perch", 3.8)


# --- Rare sights ------------------------------------------------------------------------------------------------------


## Whether one of these is to be seen now.
func is_showing() -> bool:
	return _light_t >= 0.0 or _other_t >= 0.0


func sight(id: String) -> void:
	match id:
		"answering_lights": _answer()
		"cave_song": _sing()
		"other_shell": _look_out()


func _answer() -> void:
	_light_at.clear()
	for plant: Dictionary in game.sim.state.home.plants:
		if plant.id == "moonflower" and game.sim.is_grown(plant) and game.home.things.has(int(plant.uid)):
			for i in 5:
				var a := i * 2.4 + int(plant.uid)
				_light_at.append([int(plant.uid), Vector3(cos(a) * 0.20, 0.42 + i * 0.15, sin(a) * 0.20)])
	var dot := SphereMesh.new()
	dot.radius = 0.075
	dot.height = 0.15
	dot.radial_segments = 10
	dot.rings = 5
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = dot
	many.instance_count = _light_at.size()
	if is_instance_valid(_lights):
		_lights.queue_free()
	_lights = MultiMeshInstance3D.new()
	_lights.multimesh = many
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("a9f0ff")
	_lights.material_override = paint
	_lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.home.add_child(_lights)
	_light_t = 0.0
	game.sound.shimmer(30.0)
	say("flowers", 6.0)
	game.nipper.later(game.words.nipper.answering_lights)


const BEATS := [0.0, 1.1, 1.6, 3.2]  ## When the flowers brighten in each round. The sea does the same, half a round later.


static func _beat(t: float) -> float:
	var bright := 0.0
	for b: float in BEATS:
		var d := fposmod(t, 9.0) - b
		if d > 0.0:
			bright = maxf(bright, smoothstep(0.0, 0.25, d) * smoothstep(1.3, 0.3, d))
	return bright


## Where one of the lights over the moonflowers is, or INF once its flower has been put away.
func light_place(i: int) -> Vector3:
	var plant: Node3D = game.home.things.get(_light_at[i][0])
	return plant.position + _light_at[i][1] if plant else Vector3.INF


func _shine(_dt: float) -> void:
	if _light_t < 0.0:
		return
	_light_t += _dt
	var on := _beat(_light_t) * smoothstep(38.0, 34.0, _light_t)
	if is_instance_valid(_lights):
		for i in _light_at.size():
			var at := light_place(i)
			_lights.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * maxf(0.01, on)), at) if at != Vector3.INF else Transform3D(Basis().scaled(Vector3.ONE * 0.01), Vector3.ZERO))
	var yaw: float = game.crab.yaw()
	var out: Vector3 = game.crab.position + Vector3(sin(yaw - 0.5), 0, cos(yaw - 0.5)) * 34.0
	sea_glow = Vector3(out.x, out.z, 2.6 * _beat(_light_t - 4.6) * float(_light_t > 4.6))
	if _light_t > 42.0:
		_light_t = -1.0
		sea_glow = Vector3.ZERO
		if is_instance_valid(_lights):
			_lights.queue_free()


func _sing() -> void:
	var run := _run
	await _wait(1.0)
	if run == _run:
		say("song", 6.0)
	for round_ in 2:
		if run != _run:
			return
		game.crabs.tune(CHIME.map(func(n: int) -> int: return n + 12), 0.42, 0.45)
		await _wait(2.8)
		if run != _run:
			return
		for i in CHIME.size():
			_note(CHIME[i], 0.45, true)
			if i % 2 == 0:  # The low part, badly.
				game.sound.effect("crab", pow(2.0, (CHIME[i] - 7 + [0, 1, -1][i / 2]) / 12.0), 0.8)
				game.crab.happy = 1.5
			await _wait(0.42)
			if run != _run:
				return
		await _wait(1.0)
	if run == _run:
		game.nipper.later(game.words.nipper.cave_song)


## Far out, another one, going the other way, with somebody's window lit.
func _look_out() -> void:
	if is_instance_valid(_other):
		_other.queue_free()
	_other = far_home(game.look, game)
	_other_t = 0.0
	_other_from = atan2(game.crab.position.x, game.crab.position.z)
	_pass_by(0.0)
	game.sound.effect("whale", 0.72, 0.5)
	game.nipper.say(game.words.nipper.other_shell)
	if game.mode == game.Mode.HOME:
		game.turn_towards(_other.position)
		game.view.ease_to({"tilt": View.LIMITS.home[2] - View.SHOTS.home.pitch}, 1.4)
	var run := _run
	await _wait(7.0)
	if run == _run:
		say("other", 6.0)


## Another giant crab with a house on it and its windows lit, as it looks from a long way off.
static func far_home(look: Look, parent: Node) -> MeshInstance3D:
	var m := MeshKit.new(93)
	var far := Color("7f86a0")
	m.ball(Vector3(0, 3.0, 5.0), Vector3(4.2, 2.6, 3.4), far, 16, 10)
	m.surf(24, 16, func(u: float, v: float) -> Vector3:
		var r := lerpf(5.6, 0.4, pow(v, 1.4)) + 0.35 * sin(v * 26.0)
		return Vector3(cos(u * TAU) * r, 3.4 + sin(u * TAU) * r * 0.86 + 1.6 * v, 2.5 - v * 11.0), far.lerp(Color("b98a86"), 0.45), true)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 1.0, 4.8, 7.4), Vector3(s * 1.3, 7.4, 7.9), 0.24, far, 6)
		m.ball(Vector3(s * 1.3, 7.8, 7.9), 0.62, far.lightened(0.2), 9, 7)
		for i in 3:
			m.tube([Vector3(s * 3.4, 2.6, 3.6 - i * 2.2), Vector3(s * 8.6, 5.4, 4.6 - i * 3.6), Vector3(s * 10.4, -3.0, 5.2 - i * 4.4)], [0.62, 0.52, 0.30], far, 7, 8)
	m.box(Vector3(0, 7.2, -0.8), Vector3(5.6, 0.7, 5.0), Color("7f9a86"))
	m.box(Vector3(0, 8.0, -0.6), Vector3(2.8, 2.0, 2.4), far.darkened(0.12))
	Scenery.gable(m, Vector3(0, 9.0, -0.6), 2.8, 2.4, 1.3, far.darkened(0.25), far.darkened(0.12))
	m.glow = 1.0
	for x: float in [-1.42, 1.42]:
		m.box(Vector3(x, 8.1, -0.6), Vector3(0.08, 0.8, 0.8), Color(1.6, 1.28, 0.55), Vector3.ZERO, 0.0)
	for z: float in [-1.83, 0.63]:
		m.box(Vector3(0.1, 8.1, z), Vector3(0.8, 0.8, 0.08), Color(1.6, 1.28, 0.55), Vector3.ZERO, 0.0)
	m.glow = 0.0
	var node := look.put(m, parent, Vector3.ZERO, false)
	look.set_far(node)
	return node


func _pass_by(dt: float) -> void:
	if _other_t < 0.0 or not is_instance_valid(_other):
		return
	_other_t += dt
	var a := _other_from + 0.10 - _other_t * 0.0022
	_other.position = Vector3(sin(a), 0, cos(a)) * 268.0 + Vector3(0, -7.5 * (1.0 - smoothstep(0.0, 5.0, _other_t) * smoothstep(60.0, 50.0, _other_t)), 0)
	_other.position.y += 0.5 * absf(sin(_other_t * 0.9))
	_other.rotation.y = a - PI * 0.5
	if _other_t > 60.0:
		_other.queue_free()
		_other_t = -1.0


## Nell keeps up with the crab on some of its walks, once she has her boat back.
func _go_with(_dt: float) -> void:
	var sim: Sim = game.sim
	var on: bool = sim.is_walking() and sim.state.choices.get("c_boat", "") == "move" and int(sim.state.crab.walks) % 2 == 0
	if on != _sail.visible:
		_sail.visible = on
		if on:
			game.nipper.later(game.words.nipper.sail)
	if not on:
		return
	var yaw: float = game.crab.yaw()
	var t: float = sim.walk_progress(game.clock.now())
	var out := Basis(Vector3.UP, yaw) * Vector3(-19.0, 0, lerpf(-26.0, 26.0, t) + 3.0 * sin(game.time() * 0.2))
	if Vector3(game.crab.position.x + out.x, 0, game.crab.position.z + out.z).length() < game.crab.position.length():  # Always on the side of the sea.
		out = Basis(Vector3.UP, yaw) * Vector3(19.0, 0, lerpf(-26.0, 26.0, t) + 3.0 * sin(game.time() * 0.2))
	_sail.position = Vector3(game.crab.position.x + out.x, 0.12 * sin(game.time() * 1.3), game.crab.position.z + out.z)
	_sail.rotation = Vector3(0.05 * sin(game.time() * 1.1), yaw, 0.09 * sin(game.time() * 0.8))


## Lamps in these places after dark: the glow worms, and the water in the cave.
func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if game.shore and game.shore.place == "sounding_caves":
		var p: Vector3 = game.shore.global_transform * Vector3(3.85, 1.15, 1.75)  # The lantern at Ines's feet.
		out.append(Vector4(p.x, p.y, p.z, 0.9))
	return out
