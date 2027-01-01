class_name WashDay
extends Node
## Washing clothes, round the rules in core/laundry.gd: the day leaving its marks, going to the water with them, hanging them
## up wet, the sky drying them, and the butterflies that follow a scent. The washing itself is play/pastimes/suds.gd.

const ENOUGH := 4  ## Times of digging before it shows.
const LOOK := 1.0  ## Seconds between looks at how dry things are.
const DRIP := 0.9
const SANDY := ["long_sand", "washing_cove"]
const FLIES := 3
const HOP := 1.5  ## Seconds somebody may be on the way over the rim of a bath.

var game: Node
var _dug := 0
var _was := ""  ## What the hands were doing.
var _look_in := 0.0
var _drip_in := 0.0
var _next_drip := 0
var _flies: Node3D
var _petals: Node3D
var _petals_in := ""
var _said_hang := false
var _bath := {}  ## The one they sit in with something off.
var _hop := 0.0


func _init(main: Node) -> void:
	game = main


func step(dt: float) -> void:
	if game.mode == game.Mode.LOADING:
		return
	_watch_hands()
	_dress_again(dt)
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = LOOK
		_go_on()
		_show_petals()
	_drip(dt)
	_flutter(dt)


# --- What the day leaves ------------------------------------------------------------------------------------------------


## Earth after a few times of digging at home, sand on a beach. It is counted from what the hands do, so whatever digs counts.
func _watch_hands() -> void:
	var now: String = game.person.action
	if now == "dig" and _was != "dig":
		_dug += 1
		if _dug >= ENOUGH:
			_dug = 0
			mark("sand" if game.shore != null and game.shore.place in SANDY else "earth")
	_was = now


func mark(what: String) -> void:
	if game.together.away.on() or not Laundry.mark(game.sim, what):
		return
	game.dressing.refresh()
	if not game.sim.seen("clothes_marked"):
		game.sim.mark_seen("clothes_marked")
		var tubs: Array = Rooms.items(game.sim).filter(func(i: Dictionary) -> bool: return i.id in Laundry.TUBS)
		tubs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Laundry.TUBS.find(a.id) < Laundry.TUBS.find(b.id))
		game.nipper.sometime((game.words.laundry.first[what] as String).format({"tub": game.content.name_of(tubs[0].id).to_lower()}))


# --- To the water -------------------------------------------------------------------------------------------------------


## Whether the button for it lies beside this thing.
func can_wash(thing: Dictionary) -> bool:
	return thing.get("id") in Laundry.TUBS and not game.together.away.on() and not Laundry.to_wash(game.sim).is_empty()


func go(tub: Dictionary, uids := [], soap := {}) -> void:
	game.walker.go(game.sim.cells(tub.id, Sim.tile_of(tub), int(tub.get("turn", 0))), true, func() -> void:
		if game.mode != game.Mode.HOME or game.hud.is_open() or game.sim.by_uid(int(tub.uid)).is_empty() or not game.home.things.has(int(tub.uid)):
			return
		var suds: Pastime = game.pastimes.named("suds")
		suds.prepare(tub, uids if not uids.is_empty() else Laundry.to_wash(game.sim), soap)
		suds.start())


## The tub something was let go over, or {}.
func tub_under(at: Vector2, finger: Vector2) -> Dictionary:
	if game.mode != game.Mode.HOME or game.together.away.on():
		return {}
	for where: Vector2 in [at, finger]:
		var under: Dictionary = game.hands.thing_at(where)
		if under.get("id") in Laundry.TUBS:
			return under
	return {}


## A flower let go over the water lies in it until the next wash. Returns whether it was taken.
func flower(dye: String, at: Vector2, finger: Vector2) -> bool:
	var plant := Tea.plant_of(dye)
	if not Wardrobe.dyes().has(plant):
		return false
	var tub := tub_under(at, finger)
	if tub.is_empty():
		return false
	if in_water(int(tub.uid)) == plant:
		game.hud.say(game.words.laundry.same_flower, 3.0)
		return true
	if not Tea.use_dye(game.sim, dye):
		return false
	var before := in_water(int(tub.uid))
	if before != "":  # Whole again, as nothing has been washed with it.
		game.sim.state.bag.gifts[before] = int(game.sim.state.bag.gifts.get(before, 0)) + 1
	_part().merge({"flower": plant, "uid": int(tub.uid)}, true)
	game.sim.dirty = true
	game.sound.effect("plop", 1.2, 0.5)
	game.hud.say(game.words.laundry.flower, 4.0)
	_show_petals()
	return true


func _part() -> Dictionary:
	return Calm.part(game.sim, "suds")


## The flower that lies in this tub, or "".
func in_water(uid: int) -> String:
	var kept := _part()
	return kept.flower if kept.get("flower") is String and Wardrobe.dyes().has(kept.flower) and Mend.is_number(kept.get("uid")) and int(kept.uid) == uid else ""


func use_flower(uid: int) -> String:
	var plant := in_water(uid)
	if plant != "":
		_part().erase("flower")
		_part().erase("uid")
		_show_petals()
	return plant


func _show_petals() -> void:
	var uid := int(_part().get("uid", -1)) if Mend.is_number(_part().get("uid")) else -1
	var node: Node3D = game.home.things.get(uid)
	var plant := in_water(uid) if node != null else ""
	var key := "%d %s" % [uid, plant]
	if is_instance_valid(_petals) and not _petals.is_queued_for_deletion() and _petals.get_parent() == node and _petals_in == key:
		return
	if is_instance_valid(_petals):
		_petals.queue_free()
	_petals = null
	_petals_in = key
	if plant == "" or not Suds.WATER.has(game.sim.by_uid(uid).get("id")):
		return
	var water: Array = Suds.WATER[game.sim.by_uid(uid).id]
	_petals = Node3D.new()
	node.add_child(_petals)
	var m := MeshKit.new(6)
	for i in 7:
		var a := i * 2.4
		var r := 0.75 * sqrt((i + 0.5) / 7.0)
		m.ball(Vector3(cos(a) * r * water[1], water[0] + 0.012, sin(a) * r * water[2]), Vector3(0.055, 0.010, 0.036), Color(Wardrobe.dyes()[plant]).lightened(0.12 * (i % 3)), 8, 4)
	game.look.put(m, _petals, Vector3.ZERO, false)


# --- A quilt, a picnic's cloth, a towel ---------------------------------------------------------------------------------


## Whether what lies on this can be taken off for the wash now. A bath's towel goes by itself, once it has been used.
func can_strip(thing: Dictionary) -> bool:
	return Linen.FROM.has(thing.get("id")) and thing.id not in Laundry.TUBS and not game.together.away.on() and Laundry.has_tub(game.sim) \
		and Linen.off(game.sim, thing).is_empty() and not game.furniture.sets.rest.is_on(thing) and HomeSet.own(thing, "dishes", []).is_empty()


func can_make(thing: Dictionary) -> bool:
	return not game.together.away.on() and not Linen.off(game.sim, thing).is_empty()


## Off it comes, and to the water if there is some in this part of the home. Otherwise it waits in the basket.
func strip(thing: Dictionary) -> void:
	_at_it(thing, func(it: Dictionary) -> void:
		var item := Linen.take(game.sim, it, game.clock.now())
		if item.is_empty():
			return
		game.home.refresh()
		for id: String in Laundry.TUBS:
			for tub: Dictionary in game.sim.state.home.items:
				if tub.id == id:
					go(tub, [int(item.uid)])
					return
		game.hud.say(game.words.laundry.off, 5.0))


## It goes back as it is, from wherever it hangs or lies.
func make(thing: Dictionary) -> void:
	_at_it(thing, func(it: Dictionary) -> void:
		var item := Linen.off(game.sim, it)
		if not item.is_empty():
			Linen.put_back(game.sim, item)
			game.home.refresh())


func _at_it(thing: Dictionary, then: Callable) -> void:
	game.walker.go(game.sim.cells(thing.id, Sim.tile_of(thing), int(thing.get("turn", 0))), true, func() -> void:
		var it: Dictionary = game.sim.by_uid(int(thing.uid))
		if it.is_empty() or not game.home.things.has(int(thing.uid)):
			return
		game.sound.effect("cloth", 0.9, 0.9)
		then.call(it)
		game.home.pop(int(thing.uid), 0.05, false))


## Somebody lies or sits down on it. Fresh from the line, it is warm.
func enjoy(thing: Dictionary) -> void:
	if game.together.away.on():
		return
	var fresh := Linen.enjoy(game.sim, game.sim.by_uid(int(thing.uid)))
	if fresh == "":
		return
	Kitchen.warm_up(game.sim, game.clock.now(), Purpose.LONGER)
	game.hud.say((game.words.laundry.fresh as String).format({"flower": "the sun" if fresh == "sun" else str(game.content.plants[fresh].name).to_lower()}), 4.0)


## They have got out of the bath, and dried themselves.
func out_of_bath(uid: int) -> void:
	if game.mode != game.Mode.HOME or game.together.away.on():
		return
	var item := Linen.take(game.sim, game.sim.by_uid(uid), game.clock.now())
	if item.is_empty():
		return
	Laundry.wash(game.sim, [int(item.uid)], game.clock.now())
	game.home.refresh()
	if not game.sim.seen("towel_wet"):
		game.sim.mark_seen("towel_wet")
		game.hud.say(game.words.laundry.towel, 5.0)


# --- Undressing for the bath ----------------------------------------------------------------------------------------------


## What is marked stays beside the bath, and goes back on afterwards as it was. Only how they are drawn changes, so nobody
## comes back to a closed game in something else.
func bathing(bath: Dictionary) -> void:
	var marked: Array = Wardrobe.worn(game.sim).values().filter(Laundry.is_marked).map(func(i: Dictionary) -> int: return int(i.uid))
	if marked.is_empty() or game.together.away.on():
		return
	game.dressing.off = marked
	game.dressing.refresh()
	_bath = bath
	_hop = HOP
	if not game.sim.seen("bath_clothes"):
		game.sim.mark_seen("bath_clothes")
		game.hud.say(game.words.laundry.bath, 4.0)


func _dress_again(dt: float) -> void:
	if _bath.is_empty():
		return
	_hop = HOP if game.home != null and game.furniture.sets.rest.is_on(_bath) else _hop - dt
	if _hop <= 0.0 or game.person.action not in PersonModel.SEATS and _hop < HOP * 0.5 or game.sim.by_uid(int(_bath.uid)).is_empty():
		_bath = {}
		game.dressing.off = []
		game.dressing.refresh()


# --- Up on the line ---------------------------------------------------------------------------------------------------------


## Where washing could hang from here: a line in the garden with a peg free, or an empty rail in this room. Or {}.
func somewhere() -> Dictionary:
	for id: String in Laundry.LINES:
		for item: Dictionary in game.sim.state.home.items:
			if item.id == id and Wardrobe.on_line(game.sim, int(item.uid)).size() < Wardrobe.PEGS[id]:
				return item
	return {}


## Walks there with it and hangs the first piece. The rest go up with a touch each.
func hang_up() -> void:
	var on := somewhere()
	if on.is_empty():
		return
	if on.id == "towel_rail":
		game.furniture.sets.parlour.touch(on, Vector2.ZERO)
	else:
		game.dressing.go_to_peg(on, game.dressing._bare_peg(int(on.uid), 0))


## One wet piece goes up at this peg. Returns it, or {} if there is none.
func hang_wet(line_uid: int, peg: int) -> Dictionary:
	var wet := Laundry.to_hang(game.sim)
	if wet.is_empty():
		return {}
	var item := Wardrobe.put_up(game.sim, int(wet[0].uid), line_uid, peg, game.clock.now())
	if not item.is_empty() and wet.size() > 1 and not _said_hang:
		_said_hang = true
		game.hud.say(game.words.laundry.next, 4.0)
	return item


# --- The sky dries them ------------------------------------------------------------------------------------------------------


## How fast washing dries out there now.
func sky() -> float:
	var weather: Weather = game.weather
	if weather.is_raining():
		return 0.0
	if game.light_now() == "night" or weather.cover > 0.5 or weather.kind == "mist":
		return Laundry.SLOW
	return 1.6 if weather.kind == "breeze" else 1.0


func _go_on() -> void:
	var now: float = game.clock.now()
	var changed := Laundry.dry(game.sim, now, sky())
	if game.weather.rain > 0.5 and not game.together.away.on():
		changed = Laundry.rain(game.sim, now) or changed
	if game.home.calm != game.view.still:
		game.home.calm = game.view.still
		changed = true
	changed = Linen.tidy(game.sim) or changed
	if changed and game.mode != game.Mode.LOADING:
		game.home.refresh(true)
		game.dressing.refresh()


## A drop now and then from whatever is wettest.
func _drip(dt: float) -> void:
	_drip_in -= dt
	if _drip_in > 0.0 or game.shore != null or game._drop_t < 1.0:
		return
	_drip_in = DRIP
	var wet: Array = Wardrobe.items(game.sim).filter(func(i: Dictionary) -> bool: return i.at == "line" and Laundry.stage(i) >= 2 and game.home.things.has(int(i.line_uid)))
	if wet.is_empty():
		return
	_next_drip += 1
	var item: Dictionary = wet[_next_drip % wet.size()]
	var node: Node3D = game.home.things[int(item.line_uid)]
	var on: String = game.sim.by_uid(int(item.line_uid)).get("id", "")
	if node.visible:
		_fall(node, (ObjectModels.peg(int(item.peg), on) if ObjectModels.LINES.has(on) else Home.RAIL) + Vector3(0.09 * (_next_drip % 3 - 1), -0.55, 0.02))


func _fall(node: Node3D, from: Vector3) -> void:
	var m := MeshKit.new(4)
	m.ball(Vector3.ZERO, Vector3(0.016, 0.026, 0.016), Color("a8dcee"), 6, 5)
	var drop: Node3D = game.look.put(m, node, from, false)
	var t := drop.create_tween()
	t.tween_property(drop, "position:y", 0.02, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(drop.queue_free)


# --- A scent ------------------------------------------------------------------------------------------------------------------


## Butterflies go along with whoever wears something that dried with a flower's scent in it. Not after dark, in the rain or indoors.
func _flutter(dt: float) -> void:
	var on: bool = game.mode in [game.Mode.HOME, game.Mode.SHORE] and not game.rooms.on() and game.light_now() != "night" and not game.weather.is_raining() and Laundry.scent(game.sim) != ""
	if not on:
		if is_instance_valid(_flies):
			_flies.queue_free()
		_flies = null
		return
	var room: Node = game.person.get_parent()
	if not is_instance_valid(_flies) or _flies.get_parent() != room:
		if is_instance_valid(_flies):
			_flies.queue_free()
		_flies = Node3D.new()
		room.add_child(_flies)
		_flies.position = game.person.position
		for i in FLIES:
			var one := Node3D.new()
			_flies.add_child(one)
			for s in 2:
				var wing: Node3D = game.look.put_mesh(TideModels.other("wing"), one, Vector3.ZERO, false)
				wing.name = ["wing_r", "wing_l"][s]
				wing.scale = Vector3(1.0 - 2.0 * s, 1, 1)
	_flies.position = _flies.position.lerp(game.person.position, 1.0 - exp(-dt * 2.2))
	var time: float = game.time()
	for i in FLIES:
		var one: Node3D = _flies.get_child(i)
		var a := time * (0.5 + 0.13 * i) + i * TAU / FLIES
		one.position = Vector3(cos(a) * (0.55 + 0.12 * i), 1.15 + 0.28 * sin(time * 1.1 + i * 2.0), sin(a) * (0.55 + 0.12 * i))
		one.rotation.y = -a
		var open := 1.0 * absf(sin(time * (0.0 if game.view.still else 11.0) + i + 0.7))
		one.get_node("wing_r").rotation.z = open
		one.get_node("wing_l").rotation.z = -open
