extends HomeSet
## What the storehouse and the machines do when they are touched, and the things made of planks and bricks. The rules are in
## core/refine.gd, and the tray that is open while somebody stands there is play/yard_page.gd.

const Models := preload("res://look/models/home/yard.gd")
const USUAL := 4  ## How many times over a machine is filled, unless more or less is chosen.
const SEEN_FROM := [[5.2, 0.16, 2.1], [5.4, 0.14, 3.0], [6.9, 0.12, 4.4]]  ## The storehouse with each floor: how much of the world is seen from top to bottom, how far down it looks, and how tall it is.
const PILE_FROM := [3.0, 0.5, 0.5]  ## The same for the pile.
const LOW := 0.42  ## How far down the screen its middle is, to leave room for the words.
const NEAR_PILE := 44.0  ## Points from a pile that a touch is still for it.
const SWINGS := 2.6  ## How fast the saw goes, in turns of a clock's weight.
const SEEN := 2.0  ## Seconds what is done lies at the machine for all to see, before it goes to the rest by itself.
const FETCHED := 40.0  ## The same, while there is an animal about that likes to carry it.

var _anchor: Node3D  ## Stands where the storehouse does while it is looked at, because that is made afresh whenever something comes or goes.
var page: YardPage
var _of := {}  ## What the page is about.
var _busy := []  ## Machines at work in the garden or room that is shown, as numbers.
var _was := ""  ## How they all stood when last looked at.
var _done := {}  ## Machines with something done in them, as numbers, and for how many seconds.
var _look_again := 0.0
var _time := 0.0
var _smoke: Array[MeshInstance3D] = []


func new_home() -> void:
	_close()
	_busy = []
	_was = ""
	_done.clear()
	_smoke.clear()


func finish() -> void:
	_close()


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match thing.id:
		"storehouse", Carry.PILE: go_to(thing, _put_down.bind(thing), false)
		"saw_bench", "kiln", "rope_walk": go_to(thing, _at_machine.bind(thing), false)
		"water_wheel": go_to(thing, _at_wheel.bind(thing))
		"brick_arch":
			game.sound.effect("lamp_on" if game.sim.switch(thing) else "lamp_off", 1.0, 0.9)
			game.buzz(0.15)
			game.home.refresh()
			used(thing)
		"pergola", "awning", "net_bed", "hanging_bridge": sit(thing)
		"tiled_pool":
			if is_on(thing):
				_splash(thing)
			else:
				sit(thing, _splash.bind(thing))
		_: return false
	return true


## With a full satchel a touch empties it, so whoever wants to look along the shelves first holds them.
func offers(thing: Dictionary) -> Array:
	if thing.id not in [Carry.STORE, Carry.PILE]:
		return []
	var out := [["look" if thing.id == Carry.STORE else "closer", func() -> void: go_to(thing, _shelves.bind(thing), false)]]
	if Carry.is_chosen(game.sim):
		out.append(["unload", func() -> void: go_to(thing, _empty.bind(thing), false)])
	return out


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
	if game.furniture.sets.craft.fires.touch(machine):  # Pots that are done come out before anybody thinks of bricks.
		return
	var now: float = game.clock.now()
	if Refine.is_done(game.sim, machine, now):
		_collect(machine)
		return
	var about: Dictionary = Refine.MACHINES[machine.id]
	var it := _open(machine)
	if it == null:
		return
	_goes_in("")
	it.swap.connect(func() -> void: _goes_in(Refine.MACHINES[machine.id]["or"].from if it.of == "" else ""))
	it.inside = Refine.load_of(machine)
	if it.inside > 0:
		it.of = str(machine.look.get("of", ""))
		it.help = line("in_still_" + about.to).format(_what(about.to, Refine.comes_of(machine)))
	it.go.connect(_fill)
	it.no_more.connect(_no_more)
	it.back.connect(_take_back)


## The page is for filling it with this, or with the usual when `of` is "". The other way is only offered to somebody who has some.
func _goes_in(of: String) -> void:
	var machine := still(_of)
	if page == null or machine.is_empty():
		return
	var other: String = Refine.MACHINES[machine.id].get("or", {}).get("from", "")
	page.of = of
	page.other = Refine.MACHINES[machine.id].from if of != "" else other if other != "" and Refine.has(game.sim, other) > 0 else ""
	page.counts = game.sim.state.bag.materials.merged({other: Refine.has(game.sim, other)}) if other != "" else game.sim.state.bag.materials
	page.could = Refine.could_take(game.sim, machine.id, Stages.built(machine), of)
	page.times = clampi(USUAL, 1, maxi(1, page.could))
	var to: String = Refine.MACHINES[machine.id].to
	var has_some := Refine.has(game.sim, Refine.way(machine.id, of).from) > 0
	page.help = _what_fits(machine) if has_some and game.sim.seen("made:" + to) else line("how_" + to + ("" if of == "" else "_" + of))


## How much goes in at once, and how much there is when that is less. Somebody with two pieces of wood would take it for a
## saw that cuts one plank at a time.
func _what_fits(machine: Dictionary) -> String:
	var goes_in := Refine.way(machine.id, page.of)
	var there := Refine.has(game.sim, goes_in.from)
	var stages := Stages.built(machine)
	var room := Refine.room(machine.id, stages)
	var full := room * int(goes_in.takes)
	var said: Dictionary = game.content.said.yard
	var key := "room" if page.could < room else "full" if Refine.room(machine.id, stages + 1) == room else "full_for_now"
	return line(key).format({"have": YardPage.amount(said, goes_in.from, there), "Machine": line("the_" + machine.id), "n": full, "full": YardPage.amount(said, goes_in.from, full)})


## More than it can be filled with now: it is full, or there is no more to put in.
func _no_more() -> void:
	var machine := still(_of)
	if page == null or machine.is_empty():
		return
	var from: String = Refine.way(machine.id, page.of).from
	page.help = _what_fits(machine) if Refine.has(game.sim, from) > 0 or page.of != "" else game.where_from(from)
	game.sound.effect("tap", 0.8, 0.5)


func _fill(times: int) -> void:
	var machine := still(_of)
	if machine.is_empty():
		_close()
		return
	var about: Dictionary = Refine.MACHINES[machine.id]
	if Refine.fill(game.sim, machine, times, game.clock.now(), page.of) == 0:
		page.help = game.where_from(about.from) if page.of == "" else page.help
		game.sound.effect("tap", 0.8, 0.5)
		return
	used(machine)
	_close()
	gesture("pick", 0.6)
	goes_in(machine)
	game.buzz(0.3)
	game.home.refresh()
	say("in_" + about.to, 5.0, _what(about.to, Refine.comes_of(machine)))
	game.kin.saw("carry")
	game.save()


func _take_back() -> void:
	var machine := still(_of)
	_close()
	if machine.is_empty() or Refine.load_of(machine) == 0:
		return
	if Refine.is_done(game.sim, machine, game.clock.now()):  # It was done while they were deciding.
		_collect(machine)
		return
	var of: String = Refine.inside(machine).from
	gesture("pick", 0.7)
	_fly(machine, of, Refine.take_back(game.sim, machine))
	say("back_" + str(Refine.MACHINES[machine.id].to) + ("" if of in Materials.ALL else "_" + of))
	game.home.refresh()
	game.save()


## By a touch, or by itself: then it goes over to the storehouse or the pile, and only the first ever is spoken of.
func _collect(machine: Dictionary, by_itself := false) -> void:
	var made: String = Refine.MACHINES[machine.id].to
	var n := Refine.collect(game.sim, machine, game.clock.now())
	var to := Carry.place(game.sim)
	if not by_itself:
		gesture("pick", 0.7)
	if to.is_empty() or node_of(to) == null:
		_fly(machine, made, n)
	else:
		game.sound.effect("place_clay" if made == "bricks" else "place", 1.1, 0.5)
		_move_over(_some_of({made: n}), node_of(machine).global_position + Vector3(0, 0.75, 0), to)
	if game.sim.seen("made:" + made):
		if not by_itself:
			say("got_" + made, 4.0, _what(made, n))
	else:
		game.sim.mark_seen("made:" + made)
		say("first_" + made, 6.0)
	if not by_itself:
		game.stages.touched(machine)  # The first of what it makes may have opened its next stage.
	game.kin.saw("carry")
	game.home.refresh()
	game.save()


## What is done anywhere at home goes to the rest. Nobody has to come for it, and an animal that carries may be quicker.
func _bring_over(here: Array, now: float) -> void:
	for machine: Dictionary in Rooms.items(game.sim):
		var uid := int(machine.uid)
		if not Refine.is_done(game.sim, machine, now) or is_at(uid):
			_done.erase(uid)
			continue
		_done[uid] = float(_done.get(uid, 0.0)) + 1.0
		if game.sim.by_uid(uid).is_empty() or here.all(func(i: Dictionary) -> bool: return int(i.uid) != uid):  # Behind a door.
			if game.sim.seen("made:" + str(Refine.MACHINES[machine.id].to)):  # The first is worth seeing.
				Refine.collect(game.sim, machine, now)
				game.save()
		elif node_of(machine) != null and _done[uid] >= (FETCHED if game.kin.fetches(uid) else SEEN) and not game.hands.busy():
			_done.erase(uid)
			_collect(machine, true)


## Some of it goes into the satchel, one piece after another. Never more than five, however much it is.
func _fly(machine: Dictionary, material: String, n: int) -> void:
	var wooden := material in ["planks", "driftwood"]
	game.sound.effect("place" if wooden else "place_clay", 1.1, 0.7)
	var from := node_of(machine).global_position + Vector3(0, 0.75, 0)
	var mesh := mesh_of(material)
	for i in clampi(n, 1, 5):
		var flying := Node3D.new()
		game.add_child(flying)
		game.look.put_mesh(mesh, flying).scale = Vector3.ONE * 0.55
		flying.global_position = from
		var t := flying.create_tween()
		t.tween_property(flying, "global_position", from + Vector3(0.16 * (i - 2), 0.25, 0), 0.25 + 0.08 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_callback(func() -> void: game.into_satchel(flying, flying.queue_free))


# --- The water wheel ----------------------------------------------------------------------------------------------


## A push sends it round, and it says once what it does, or what it could do if there were anything for it to do it to.
func _at_wheel(wheel: Dictionary) -> void:
	wheel = still(wheel)
	gesture("pat", 0.5)
	game.home.lines.push()
	game.hands.keep_warm(int(wheel.uid))  # They had to walk here first, and its belt lies beside it from now.
	game.sound.effect("splash", 0.9, 0.8)
	game.sound.effect("creak", 0.8, 0.5)
	game.buzz(0.3)
	var built := Stages.built(wheel)
	var goes := Wheel.landings(game.sim)
	if built >= Wheel.TERRACES and Wheel.is_covered(game.sim, wheel):
		say("wheel_roof", 6.0)
	elif game.rooms.on():
		say("wheel_indoors", 5.0)
	elif built >= Wheel.TERRACES and goes.is_empty():
		say("wheel_nowhere" if built < Wheel.POTS else "wheel_no_pots", 6.0)
	elif Wheel.has_belt(wheel) and Wheel.is_belt_on(wheel) and Wheel.saw(game.sim).is_empty():
		say("wheel_no_saw", 5.0)
	else:
		_once("wheel_%d" % mini(built, Wheel.BELT))
	game.stages.touched(wheel)


func _once(key: String) -> void:
	if not game.sim.seen(key):
		game.sim.mark_seen(key)
		say(key, 6.0)


## The belt goes on, or comes off so that the wood stays wood.
func turn_belt(wheel: Dictionary) -> void:
	Wheel.turn_belt(game.sim, wheel)
	game.sound.effect("rope", 0.9, 0.8)
	game.buzz(0.2)
	game.home.refresh()
	say("belt_on" if Wheel.is_belt_on(wheel) else "belt_off", 4.0)
	game.save()


## The saw on the belt sees to itself, but not while somebody stands at it.
func _work_saw() -> void:
	if page != null or game.mode == game.Mode.VISITING or game.rooms.on():
		return
	var bench := Wheel.saw(game.sim)
	if bench.is_empty():
		return
	var n := Wheel.work_saw(game.sim, game.clock.now())
	if n > 0:
		game.sim.mark_seen("made:planks")
		_once("belt_first")
		if game.home.things.has(int(bench.uid)):
			game.home.pop(int(bench.uid), 0.03, false)


## Whether the player has this one open.
func is_at(uid: int) -> bool:
	return page != null and not _of.is_empty() and int(_of.uid) == uid


## What it sounds and looks like when something goes in, whoever puts it there.
func goes_in(machine: Dictionary) -> void:
	var heard: String = {"saw_bench": "saw", "kiln": "match"}.get(machine.id, "rope")
	game.sound.effect(heard, 1.0, 0.9)
	game.home.pop(int(machine.uid), 0.06, false)
	game.hands.puff(node_of(machine).global_position + Vector3(0, 0.1, 0), 0.5)


## As it looks on somebody's head: wood is tied in a bundle, or it might be taken for antlers.
static func load_of(material: String) -> Mesh:
	return Models.pile(material) if material == "driftwood" else mesh_of(material)


static func mesh_of(material: String) -> Mesh:
	return Models.pile(material) if material in Materials.MADE else Scenery.pickup(material).mesh() if material in Materials.PLAIN else PatchModels.gift(material) if material in Materials.ALL else PlantModels.gift(material)


# --- What was carried home ----------------------------------------------------------------------------------------


const PIECES := 6  ## No more than this many are seen flying, however much it is.


## They are home, at `tile`. What they have along stays in the satchel until they put it down, and there is somewhere to.
func arrive(tile: Vector2i) -> void:
	_begin_pile(tile + Vector2i(2, 0), tile)
	if Carry.place(game.sim).is_empty() and Carry.is_heavy(game.sim):  # The garden is full. Nobody stays slow for that.
		Carry.unload(game.sim)
	game.fill_satchel()


func _begin_pile(near: Vector2i, stood: Vector2i) -> void:
	if not Carry.wants_pile(game.sim):
		return
	var store := Carry.where(game.sim, Carry.STORE)
	if Carry.begin_pile(game.sim, game.clock.now(), near if store.is_empty() else Sim.tile_of(store), _ways(stood)).is_empty():
		return
	game.home.refresh()
	_explain("pile_beside" if not store.is_empty() else "pile_new")


## Nipper says something about it, one time.
func _explain(key: String) -> void:
	if not game.sim.seen(key):
		game.sim.mark_seen(key)
		game.nipper.later(line(key))


## One touch, and everything in the satchel goes to where the rest is, and nothing else happens. With
## nothing in the satchel for it, or only what was chosen here for the next time ashore, the same touch goes up close.
func _put_down(to: Dictionary) -> void:
	if Carry.is_chosen(game.sim) or Carry.pack(game.sim).is_empty():
		_shelves(to)
	else:
		_empty(to)


func _empty(to: Dictionary) -> void:
	var put := Carry.unload(game.sim)
	if put.is_empty():
		return
	gesture("pick", 0.7)
	var corner: Vector2 = game.hud.satchel.position + game.hud.satchel.size * 0.5
	var from: Vector3 = game.view.project_ray_origin(corner) + game.view.project_ray_normal(corner) * game.view.focus_distance * 0.6
	game.fill_satchel()
	game.hud.bump()
	_move_over(_some_of(put), from, to)
	if to.id == Carry.STORE:
		_begin_pile(Sim.tile_of(to), game.walker.tile)
	_explain("into_store" if to.id == Carry.STORE else "into_pile")
	game.save()


## Where a pile would be in the way: where the player stands, beside a house, and wherever people could no longer get past.
func _ways(tile: Vector2i) -> Dictionary:
	var out := {tile: true}
	for house: Dictionary in game.sim.state.home.items:
		if Rooms.LEVELS.has(house.id):
			for cell: Vector2i in game.sim.cells(house.id, Sim.tile_of(house), int(house.turn)):
				for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					out[cell + side] = true
	const ROUND: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0)]
	var known := {}  # Each tile is asked about by all its neighbours.
	var is_open := func(t: Vector2i) -> bool:
		if not known.has(t):
			known[t] = game.open_at_home(t)
		return known[t]
	for level: String in game.sim.state.home.terraces:
		for t: Vector2i in game.sim.tiles_of(level):
			var gaps := 0  # How often open ground begins, going once round it. More than once, and it joins two parts.
			for i in 8:
				gaps += int(is_open.call(t + ROUND[i]) and not is_open.call(t + ROUND[i - 1]))
			if gaps > 1:
				out[t] = true
	return out


## A few pieces that stand for all of it, some of every kind.
func _some_of(amounts: Dictionary) -> Array:
	var out := []
	for i in PIECES:
		for of: String in amounts:
			if int(amounts[of]) > i and out.size() < PIECES:
				out.append(of)
	return out


func _move_over(pieces: Array, from: Vector3, to: Dictionary) -> void:
	var top := maxf(0.3, ObjectModels.height(to.id) * 0.45)
	var end: Vector3 = node_of(to).to_global(Vector3(0, top, 0.1))
	for i in pieces.size():
		var hard: bool = pieces[i] in ["stone", "clay", "bricks", "copper", "sandstone"]
		var flying := Node3D.new()
		game.add_child(flying)
		game.look.put_mesh(mesh_of(pieces[i]), flying)
		flying.scale = Vector3.ONE * 0.45
		flying.global_position = from
		var t := flying.create_tween()
		t.tween_interval(0.13 * i)
		t.tween_method(func(k: float) -> void:
			flying.global_position = from.lerp(end, k) + Vector3(0, 1.1 * sin(k * PI), 0)
			flying.rotation.y = k * 3.0, 0.0, 1.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.parallel().tween_property(flying, "scale", Vector3.ONE * 0.95, 0.85)
		t.tween_callback(func() -> void:
			flying.queue_free()
			game.sound.effect("place_clay" if hard else "place", 1.0 + 0.05 * i, 0.5)
			game.buzz(0.1)
			if not still(to).is_empty():
				game.home.pop(int(to.uid), 0.04, false))


## There is room in a storehouse for what lay on the pile, and it goes in.
func _clear_pile() -> void:
	var node := node_of(Carry.where(game.sim, Carry.PILE))
	var from := node.global_position + Vector3(0, 0.3, 0) if node else Vector3.ZERO
	if Carry.end_pile(game.sim).is_empty():
		return
	_close()
	game.home.refresh()
	var store := Carry.where(game.sim, Carry.STORE)
	if node and node_of(store):
		_move_over(_some_of(game.sim.state.bag.materials), from, store)
	game.save()


# --- The storehouse -----------------------------------------------------------------------------------------------


## Seen from in front, close enough to see what lies there. `of` is what is chosen from the start.
func _shelves(store: Dictionary, of := "") -> void:
	var it := _open(store)
	if it == null:
		return
	used(store)
	_see_shelves(store)
	it.kinds = Materials.shown(game.sim).filter(func(of: String) -> bool: return int(it.counts.get(of, 0)) > 0)
	it.about = _about
	it.help = line("none_yet" if it.kinds.is_empty() else "shelves")
	it.along = Carry.pack(game.sim)
	it.packs = Carry.counts
	it.take.connect(_take_along)
	_weigh(it)
	_think_ahead()
	it.make.connect(func(id: String) -> void:
		_close()
		game.satchel.open("making", id))
	it.make_pack.connect(_make_pack)
	it.pile_at = _pile_at
	it.is_on = _is_on
	it.place_of = _place_of
	if store.id == Carry.STORE:
		var on := Carry.weight(game.sim.state.bag.materials) - Carry.weight(Carry.pack(game.sim))
		var room := Carry.store_room(game.sim)
		it.full = {"part": minf(1.0, on / float(room)), "says": line("shelf_room").format({"n": (room - on) / int(Carry.WEIGHT.get("driftwood", 2))}) if on < room else line("shelf_full" if on > room else "shelf_just_full")}
	if of != "":
		it.chosen = of
		it.help = it.about.call(of)
	it.pack = _larger()
	if Carry.wants(game.sim):
		var cost: Dictionary = game.sim.state.along.cost
		it.help = line("along_what").format({"cost": Satchel.list(cost).replace(", ", " and "), "what": Guide._packed_for(game.sim)})
		it.pack = {"id": cost.keys()[0], "name": line("along"), "line": it.help, "can": true, "now": true}
	var id := Refine.next(game.sim)
	if id == "":
		return
	var known := Patterns.knows(game.sim, id)
	var waits := Refine.waits_for(game.sim, id).filter(func(w: Array) -> bool: return not w[1])
	it.next = {"id": id, "name": game.content.name_of(id), "known": known, "line": line("known" if known else "wait_turn" if waits.is_empty() else waits[0][0])}


## What it is for, or who ashore is waiting for some.
func _about(of: String) -> String:
	var wanted := Carry.asked(game.sim, of)
	if not wanted.is_empty():
		return line("pack_asked").format({"who": Sayings.capital(Folk.called(wanted.who, game.sim)), "n": wanted.n})
	return "%s %s" % [game.words.home.stuff[of], game.where_from(of)]


## So much of it comes along now. Nothing is used up and nothing is asked: the slider takes it back.
func _take_along(of: String, n: int) -> void:
	var was := int(Carry.pack(game.sim).get(of, 0))
	Carry.choose(game.sim, of, n)
	if was == int(Carry.pack(game.sim).get(of, 0)):
		return
	page.along = Carry.pack(game.sim)
	game.sound.effect("tap", 1.0 + 0.3 * minf(1.0, Carry.part(game.sim)), 0.3)
	_weigh(page)


## The bar for the satchel, beside the slider.
func _weigh(it: YardPage) -> void:
	var left := (Carry.pack_room(game.sim) - Carry.weight(Carry.pack(game.sim))) / int(Carry.WEIGHT.get("driftwood", 2))
	var part := Carry.part(game.sim)
	var says: Dictionary = game.words.satchel.room
	it.sack = {"part": part, "says": line("pack_over") if part > 1.0 else says.full if left < 1 else says.one if left == 1 else says.left.format({"n": left}), "then": Satchel.next_size(game)}


## What somebody ashore has asked for is packed with one touch before they go, if there is enough of it.
func _think_ahead() -> void:
	if Carry.wants(game.sim):
		return
	for job: Dictionary in StoryJobs.open(game.sim):
		if job.place != "home" and job.has("called") and StoryJobs.of(game.sim, job.id).get("asked", false):
			var cost := {}
			for kind: String in job.get("takes", {}):
				if Carry.counts(kind):
					cost[kind] = int(job.takes[kind]) * (StoryJobs.need(job) - StoryJobs.count(game.sim, job.id))
			if cost.values().any(func(n: int) -> bool: return n > 0):
				var was: Dictionary = game.sim.state.along
				game.sim.state.along = {"cost": cost, "what": job.called}
				if Carry.wants(game.sim):
					return
				game.sim.state.along = was


func _see_shelves(store: Dictionary) -> void:
	var node := node_of(store)
	var built := clampi(Stages.built(store), 1, SEEN_FROM.size())
	var shed: bool = store.id == Carry.STORE
	var frame: Array = SEEN_FROM[built - 1] if shed else PILE_FROM
	if is_instance_valid(_anchor):
		_anchor.queue_free()
	_anchor = Node3D.new()
	node.get_parent().add_child(_anchor)
	_anchor.global_transform = node.global_transform.orthonormalized()
	var front := _anchor.global_basis.z
	game.close.look_at_thing(_anchor, Vector3(1.9, frame[2], 1.0), {"front": atan2(front.x, front.z) if shed else INF, "pitch": frame[1], "high": frame[0], "low": LOW, "keeps": [int(store.uid)], "first": true,
		"all": Models.spots(store, game.sim).map(func(spot: Array) -> Vector3: return node.to_global(spot[1]))}, func() -> bool: return page != null and is_at(int(store.uid)))


## The pile nearest a finger, among those that can be seen there.
func _pile_at(at: Vector2) -> String:
	var node := node_of(_of)
	if node == null or game.view.is_leaving():
		return ""
	var best := ""
	var near := NEAR_PILE
	for spot: Array in Models.spots(_of, game.sim):
		var gap: float = game.screen_gap(node.to_global(spot[1]), at)
		if gap < near:
			near = gap
			best = spot[0]
	return best


## Whether a finger is on the shelves or the pile at all.
func _is_on(at: Vector2) -> bool:
	var node := node_of(_of) if not _of.is_empty() else null
	if node == null:
		return false
	var high: float = SEEN_FROM[clampi(Stages.built(_of), 1, SEEN_FROM.size()) - 1][2] if _of.id == Carry.STORE else 0.7
	var box := Rect2(game.view.unproject_position(node.to_global(Vector3(0, high * 0.5, 0))), Vector2.ZERO)
	for x: float in [-1.0, 1.0]:
		for y: float in [0.0, high]:
			box = box.expand(game.view.unproject_position(node.to_global(Vector3(x, y, 0.8))))
	return box.has_point(at)


## Where on the screen the first pile of something is, or INF.
func _place_of(of: String) -> Vector2:
	var node := node_of(_of) if not _of.is_empty() else null  # It is on its way out.
	for spot: Array in Models.spots(_of, game.sim) if node else []:
		if spot[0] == of:
			return game.view.unproject_position(node.to_global(spot[1]))
	return Vector2.INF


## The next larger thing to carry it all in, as the page shows it.
func _larger() -> Dictionary:
	var id := Carry.next(game.sim)
	if id == "":
		return {}
	var short := Carry.needs(game.sim, id)
	var words := {"about": line("pack_about_" + id).format({"n": Carry.holds(game.sim, id) / int(Carry.WEIGHT.get("driftwood", 2))}), "cost": Satchel.list(game.content.rules.gathering.packs[id].cost).replace(", ", " and "), "what": Satchel.list(short).replace(", ", " and "), "where": game.where_from(short.keys()[0]) if not short.is_empty() else ""}
	return {"id": Thumbs.satchel_key(0, id), "name": line("pack_" + id), "line": line("pack_takes" if short.is_empty() else "pack_lacks").format(words), "can": short.is_empty()}


## It is on their back at once, and they turn round to show it.
func _make_pack() -> void:
	if Carry.wants(game.sim):
		var from := still(_of)
		var put := Carry.pack_wanted(game.sim)
		_close()
		gesture("pick", 0.7)
		for of: String in put:
			_fly(from, of, put[of])
		say("along_done", 4.0)
		game.save()
		return
	var id := Carry.next(game.sim)
	if not Carry.make(game.sim, id):
		return
	_close()
	game.sound.effect("make", 1.0, 0.8)
	game.buzz(0.3)
	game.dressing.refresh()
	game.fill_satchel()
	game.hud.bump()
	if not game.view.still:
		game.person.play("twirl")
	game.person.be_glad(2.0)
	say("pack_made_" + id, 6.0)
	game.home.refresh()
	game.save()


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
	if game.content.plants.has(id):
		return pictures.get("gift:" + id)
	if not pictures.has(id) and game.content.objects.has(id):
		pictures[id] = null
		_paint(id)
	elif not pictures.has(id) and ":" in id:
		Thumbs.add(pictures, game.look, game, id, Thumbs.pack_job(0, id.get_slice(":", 1)), null)
	return pictures.get(id)


func _paint(id: String) -> void:
	game.hud.thumbs.erase(id)
	await Thumbs.add(game.hud.thumbs, game.look, game, id, Thumbs.thing_job(game.content, id), null)


func _close() -> void:
	var was := page
	page = null
	if is_instance_valid(was) and not still(_of).is_empty():
		game.stages.touched(still(_of))
	_of = {}
	if not is_instance_valid(was):
		return
	was.closing = true
	if was.took:
		game.fill_satchel()
		game.hud.bump()
		_explain("pack_kept")
		game.save()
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
	_time += dt
	var smokes: Node3D = null
	for uid: int in _busy:
		var node: Node3D = game.home.things.get(uid)
		if node == null or not node.visible:
			continue
		var saw: Node3D = game.home.part_of(uid, "saw")
		var wheel: Node3D = game.home.part_of(uid, "wheel")
		if wheel:
			wheel.rotation.x += dt * 2.6
		if saw:
			saw.rotation.x = sin(_time * SWINGS) * 0.34
		elif game.sim.by_uid(uid).get("id", "") == "kiln":
			smokes = node
	_step_smoke(smokes)


## Which of them are at work, and whether anything has changed on them, or on the shelves, that has to be drawn anew.
func _look_round() -> void:
	game.fill_satchel()
	if game.mode == game.Mode.HOME and not game.rooms.on() and Carry.stands(game.sim, Carry.PILE) and Carry.fits(game.sim):
		_clear_pile()
	if game.mode == game.Mode.HOME:
		_work_saw()
	var now: float = game.clock.now()
	var here: Array = game.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id in [Carry.STORE, Carry.PILE] or Refine.is_machine(i.id)) if game.mode in [game.Mode.HOME, game.Mode.PROW, game.Mode.LOOKING] else []
	if game.mode == game.Mode.HOME:
		_bring_over(here, now)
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
