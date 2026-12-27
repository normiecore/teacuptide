extends HomeSet
## What the storehouse and the machines do when they are touched, and the things made of planks and bricks. The rules are in
## core/refine.gd, and the tray that is open while somebody stands there is play/yard_page.gd.

const Models := preload("res://look/models/home/yard.gd")
const USUAL := 4  ## How many times over a machine is filled, unless more or less is chosen.
const SWINGS := 2.6  ## How fast the saw goes, in turns of a clock's weight.

var page: YardPage
var _of := {}  ## What the page is about.
var _busy := []  ## Machines at work in the garden or room that is shown, as numbers.
var _was := ""  ## How they all stood when last looked at.
var _look_again := 0.0
var _time := 0.0
var _smoke: Array[MeshInstance3D] = []


func new_home() -> void:
	_close()
	_busy = []
	_was = ""
	_smoke.clear()


func finish() -> void:
	_close()


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match thing.id:
		"storehouse": go_to(thing, _shelves.bind(thing))
		"saw_bench", "kiln": go_to(thing, _at_machine.bind(thing), false)
		"brick_arch":
			game.sound.effect("lamp_on" if game.sim.switch(thing) else "lamp_off", 1.0, 0.9)
			game.buzz(0.15)
			game.home.refresh()
			used(thing)
		"pergola": sit(thing)
		"tiled_pool":
			if is_on(thing):
				_splash(thing)
			else:
				sit(thing, _splash.bind(thing))
		_: return false
	return true


func _splash(pool: Dictionary) -> void:
	game.sound.play("water")
	game.drip(node_of(pool).to_global(Vector3(0, 0.34, 0)))
	game.home.pop(int(pool.uid), 0.03, false)
	if not game.sim.seen("pool_feet"):
		game.sim.mark_seen("pool_feet")
		say("feet")


func put_away(thing: Dictionary) -> void:
	if not _of.is_empty() and int(_of.uid) == int(thing.uid):
		_close()


# --- A machine ----------------------------------------------------------------------------------------------------


func _what(material: String, n: int, about := {}) -> Dictionary:
	var words := YardPage.amount(game.content.said.yard, material, n)
	return about.merged({"what": words, "What": Sayings.capital(words), "crab": game.crab_name(), "Crab": game.sentence_name()})


func _at_machine(machine: Dictionary) -> void:
	machine = still(machine)
	var now: float = game.clock.now()
	if Refine.is_done(game.sim, machine, now):
		_collect(machine)
		return
	var about: Dictionary = Refine.MACHINES[machine.id]
	var it := _open(machine)
	if it == null:
		return
	it.could = Refine.could_take(game.sim, machine.id)
	it.times = clampi(USUAL, 1, maxi(1, it.could))
	it.inside = Refine.load_of(machine)
	it.help = line("in_still_" + about.to).format(_what(about.to, Refine.comes_of(machine))) if it.inside > 0 else line("how_" + about.to)
	it.go.connect(_fill)
	it.back.connect(_take_back)


func _fill(times: int) -> void:
	var machine := still(_of)
	if machine.is_empty():
		_close()
		return
	var about: Dictionary = Refine.MACHINES[machine.id]
	if Refine.fill(game.sim, machine, times, game.clock.now()) == 0:
		page.help = game.where_from(about.from)
		game.sound.effect("tap", 0.8, 0.5)
		return
	used(machine)
	_close()
	gesture("pick", 0.6)
	game.sound.effect("saw" if machine.id == "saw_bench" else "match", 1.0, 0.9)
	game.home.pop(int(machine.uid), 0.06, false)
	game.hands.puff(node_of(machine).global_position + Vector3(0, 0.1, 0), 0.5)
	game.buzz(0.3)
	game.home.refresh()
	say("in_" + about.to, 5.0, _what(about.to, Refine.comes_of(machine)))
	game.save()


func _take_back() -> void:
	var machine := still(_of)
	_close()
	if machine.is_empty() or Refine.load_of(machine) == 0:
		return
	if Refine.is_done(game.sim, machine, game.clock.now()):  # It was done while they were deciding.
		_collect(machine)
		return
	var of: String = Refine.MACHINES[machine.id].from
	_fly(machine, of, Refine.take_back(game.sim, machine))
	say("back_" + str(Refine.MACHINES[machine.id].to))
	game.home.refresh()
	game.save()


func _collect(machine: Dictionary) -> void:
	var made: String = Refine.MACHINES[machine.id].to
	var n := Refine.collect(game.sim, machine, game.clock.now())
	_fly(machine, made, n)
	if game.sim.seen("made:" + made):
		say("got_" + made, 4.0, _what(made, n))
	else:
		game.sim.mark_seen("made:" + made)
		say("first_" + made, 6.0)
	game.home.refresh()
	game.save()


## Some of it goes into the satchel, one piece after another. Never more than five, however much it is.
func _fly(machine: Dictionary, material: String, n: int) -> void:
	gesture("pick", 0.7)
	var wooden := material in ["planks", "driftwood"]
	game.sound.effect("place" if wooden else "place_clay", 1.1, 0.7)
	var from := node_of(machine).global_position + Vector3(0, 0.75, 0)
	var mesh: Mesh = Models.pile(material) if material in Materials.MADE else Scenery.pickup(material).mesh() if material in Materials.PLAIN else PatchModels.gift(material)
	for i in clampi(n, 1, 5):
		var flying := Node3D.new()
		game.add_child(flying)
		game.look.put_mesh(mesh, flying).scale = Vector3.ONE * 0.55
		flying.global_position = from
		var t := flying.create_tween()
		t.tween_property(flying, "global_position", from + Vector3(0.16 * (i - 2), 0.25, 0), 0.25 + 0.08 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_callback(func() -> void: game.into_satchel(flying, flying.queue_free))


# --- The storehouse -----------------------------------------------------------------------------------------------


func _shelves(store: Dictionary) -> void:
	var it := _open(store)
	if it == null:
		return
	it.kinds = Materials.shown(game.sim)
	it.about = func(of: String) -> String: return "%s %s" % [game.words.home.stuff[of], game.where_from(of)]
	it.help = line("shelves" if it.kinds.any(func(of: String) -> bool: return int(it.counts.get(of, 0)) > 0) else "none_yet")
	it.make.connect(func(id: String) -> void:
		_close()
		game.satchel.open("making", id))
	var id := Refine.next(game.sim)
	if id == "":
		return
	var known := Patterns.knows(game.sim, id)
	var waits := Refine.waits_for(game.sim, id).filter(func(w: Array) -> bool: return not w[1])
	it.next = {"id": id, "name": game.content.name_of(id), "known": known, "line": line("known" if known or waits.is_empty() else waits[0][0])}


# --- The page -----------------------------------------------------------------------------------------------------


func _open(thing: Dictionary) -> YardPage:
	if page != null or game.hud.is_open() or game.hud.cloth.open:
		return null
	_of = thing
	page = YardPage.new(thing.id, game.content.said.yard, game.hud._safe)
	page.counts = game.sim.state.bag.materials
	page.picture = _picture
	page.done.connect(_close)
	game.hud.hush()
	game.hud.framing = true
	game.hud.show_dial(false)
	game.hud.show_page(page)
	return page


## Things of a set are painted when they are first wanted.
func _picture(id: String) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	if not pictures.has(id) and game.content.objects.has(id):
		pictures[id] = null
		_paint(id)
	return pictures.get(id)


func _paint(id: String) -> void:
	game.hud.thumbs.erase(id)
	await Thumbs.add(game.hud.thumbs, game.look, game, id, Thumbs.thing_job(game.content, id), null)


func _close() -> void:
	var was := page
	page = null
	_of = {}
	if not is_instance_valid(was):
		return
	was.closing = true
	was.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.hud.show_page(null)
	was.create_tween().tween_callback(was.queue_free).set_delay(0.3)
	game.hud.framing = false
	game.hud.show_dial(game.mode != game.Mode.VISITING)


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if page != null and (still(_of).is_empty() or node_of(_of) == null or game.walker.is_walking() or game.mode != game.Mode.HOME):
		_close()
	_look_again -= dt
	if _look_again <= 0.0:
		_look_again = 1.0
		_look_round()
	if _busy.is_empty():
		return
	_time += dt * (1.0 if game.sim.is_walking() else 0.55)
	var smokes: Node3D = null
	for uid: int in _busy:
		var node: Node3D = game.home.things.get(uid)
		if node == null or not node.visible:
			continue
		var saw: Node3D = game.home.part_of(uid, "saw")
		if saw:
			saw.rotation.x = sin(_time * SWINGS) * (0.34 if game.sim.is_walking() else 0.10)
		elif game.sim.by_uid(uid).get("id", "") == "kiln":
			smokes = node
	_step_smoke(smokes)


## Which of them are at work, and whether anything has changed on them, or on the shelves, that has to be drawn anew.
func _look_round() -> void:
	var now: float = game.clock.now()
	var here: Array = game.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "storehouse" or Refine.is_machine(i.id)) if game.mode in [game.Mode.HOME, game.Mode.PROW, game.Mode.LOOKING] else []
	_busy = here.filter(func(i: Dictionary) -> bool: return Refine.is_working(game.sim, i, now)).map(func(i: Dictionary) -> int: return int(i.uid))
	if _busy.is_empty():
		for puff: Variant in _smoke:
			if is_instance_valid(puff):
				puff.visible = false
	var is_now := " ".join(here.map(func(i: Dictionary) -> String: return "%d%s" % [i.uid, Models.state(i, game.sim)]))
	if is_now != _was and not here.is_empty():
		_was = is_now
		game.home.refresh()


## Three slow puffs out of the neck of a kiln that is baking.
func _step_smoke(kiln: Node3D) -> void:
	if not _smoke.is_empty() and (not is_instance_valid(_smoke[0]) or _smoke[0].get_parent() != game.home):  # It stayed on the other side of a door.
		for puff: Variant in _smoke:
			if is_instance_valid(puff):
				puff.queue_free()
		_smoke.clear()
	if kiln == null and _smoke.is_empty():
		return
	while _smoke.size() < 3:
		var m := MeshKit.new(_smoke.size())
		m.ball(Vector3.ZERO, 0.085, Color("e9e4da"), 7, 5, 0.1)
		_smoke.append(game.look.put(m, game.home, Vector3.ZERO, false))
	for i in 3:
		_smoke[i].visible = kiln != null
		if kiln:
			var t := fposmod(_time * 0.30 + i / 3.0, 1.0)
			_smoke[i].global_position = kiln.global_transform * Models.TOP + Vector3(0.10 * sin(t * 5.0 + i) + 0.24 * t, 0.95 * t, 0)
			_smoke[i].scale = Vector3.ONE * maxf(0.01, sin(t * PI) * (0.55 + 0.75 * t))
