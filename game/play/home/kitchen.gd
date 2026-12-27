extends HomeShelves
## Tea, baking, and somewhere to put the dishes.

const Models := preload("res://look/models/home/kitchen.gd")
const POURS := 0.75  ## Seconds the pot is tipped.
const SIPS := 2.4
const BACK := ["pantry", "kitchen_counter"]
const LEAVES := ["coast_rosemary", "sea_spinach", "ginger", "lilly_pilly", "finger_lime"]  ## What goes in a pot of tea first.

var _tea := {}  ## The tea being made or drunk: {left, color, line, uid}.
var _sipping := false
var _smoke: Array[MeshInstance3D] = []
var _ovens := []  ## The lit ones.
var _look_again := 0.0
var _time := 0.0


func new_home() -> void:
	_tea = {}
	if _sipping:
		_sipping = false
		_sip(false)
	_smoke.clear()  # They were in the home that has gone.
	_ovens = []
	_look_again = 0.0


func slots_of(id: String) -> Array:
	return Models.SLOTS.get(id, [])


func words_for(id: String) -> Dictionary:
	match id:
		"drying_rack": return {"choose": "rack_choose", "none": "rack_none", "full": "rack_full", "no": "rack_no"}
		"pantry": return {"choose": "pantry_choose", "none": "pantry_none", "full": "pantry_full", "no": "pantry_no", "rest": "pantry_rest"}
		"plate_rack": return {"choose": "plates_choose", "none": "plates_none", "full": "plates_full", "no": "plates_no", "rest": "plate"}
	return {"choose": "counter_choose", "none": "counter_none", "full": "counter_full", "no": "counter_no", "rest": "counter_choose"}


func touch(thing: Dictionary, at: Vector2) -> bool:
	match thing.id:
		"tea_tray": _touch_tray(thing)
		"bread_oven":
			game.cooking.touch_fire(thing)
			_look_again = 0.5
		"kitchen_counter":
			if _on_sink(thing, at):
				_wash(thing)
			else:
				touch_places(thing, at)
		"drying_rack", "pantry", "plate_rack": touch_places(thing, at)
		_: return false
	return true


func was_put(thing: Dictionary, _kind: String, _id: String) -> void:
	if thing.id == "drying_rack" and Holds.count(thing) == 1:
		say("rack_up")


func take(thing: Dictionary, i: int) -> void:
	if thing.id == "drying_rack":
		say("rack_dry" if Holds.is_dry(at_place(thing, i), game.clock.now()) else "rack_wet", 3.0)
	super(thing, i)


# --- What is in a pantry or on a counter can all come back at once ----------------------------------------------------------


func choose(thing: Dictionary) -> void:
	if thing.is_empty() or thing.id not in BACK or how_many(thing) == 0:
		super(thing)
		return
	_for = int(thing.uid)
	lay_out()
	say(words_for(thing.id)["choose" if how_many(thing) < room(thing) else "full"])


## The rack takes a mended plate straight off the mending tray too.
func _choices(thing: Dictionary) -> Array:
	return game.furniture.sets.dining.ware_choices(false) if thing.id == "plate_rack" else super(thing)


func fill(cloth: Cloth) -> void:
	var thing: Dictionary = game.sim.by_uid(_for)
	if thing.get("id") == "plate_rack":
		game.furniture.sets.dining.add_ware(cloth, _choices(thing))
		return
	if thing.get("id") == "tea_tray":
		_fill_tea(cloth)
		return
	if thing.get("id") not in BACK or how_many(thing) < room(thing):
		super(cloth)
	if thing.get("id") in BACK:
		offer_back(cloth, thing)


func act(choice: Dictionary) -> void:
	var thing: Dictionary = game.sim.by_uid(_for)
	match choice.kind:
		"mended":
			game.furniture.sets.dining.put_ware(thing, choice)
			if how_many(thing) >= room(thing) or _choices(thing).is_empty():
				game.hud.cloth.open = false
			else:
				game.satchel.fill()
		"back":
			if thing.is_empty():
				game.hud.cloth.open = false
			else:
				give_back(thing)
		"tea":
			game.hud.cloth.open = false
			if not thing.is_empty():
				pour(thing, choice.id)
		_: super(choice)


# --- The sink ---------------------------------------------------------------------------------------------------------------


func _on_sink(thing: Dictionary, at: Vector2) -> bool:
	var t: Transform3D = node_of(thing).global_transform
	var gap: float = minf(game.screen_gap(t * Vector3(-0.56, 0.82, 0.03), at), game.screen_gap(t * Vector3(-0.56, 1.1, -0.2), at))
	return slots_of(thing.id).all(func(p: Vector3) -> bool: return game.screen_gap(t * (p + Vector3(0, 0.12, 0)), at) > gap)


func _wash(thing: Dictionary) -> void:
	go_to(thing, func() -> void:
		game.sound.play("water")
		game.drip(node_of(thing).global_transform * Vector3(-0.56, 0.95, 0.03))
		game.home.pop(int(thing.uid), 0.03, false)
		say("wash", 2.0)
		gesture("splash", 0.9))


# --- Tea --------------------------------------------------------------------------------------------------------------------


## Everything picked that could go in a teapot, leaves and berries first.
func leaves() -> Array:
	var have := Kitchen.larder(game.sim)
	return LEAVES.filter(func(id: String) -> bool: return id in have) + have.filter(func(id: String) -> bool: return id not in LEAVES)


func _touch_tray(thing: Dictionary) -> void:
	var then := func() -> void:
		if not _tea.is_empty() or game.cooking.mouth_full():
			return
		_for = int(thing.uid)
		if leaves().is_empty():
			pour(thing, "")
		else:
			lay_out()
			say("tea_choose", 2.4)
	# From where they sit, if they can reach it.
	if game.person.action in PersonModel.SITS and game.person.position.distance_to(node_of(thing).position) < 2.0 and not game.walker.is_walking():
		then.call()
	else:
		go_to(thing, then, false)


func _fill_tea(cloth: Cloth) -> void:
	for id: String in leaves():
		game.satchel.add_gift(id)
		cloth.things[-1].kind = "tea"
	cloth.things.append({"kind": "tea", "id": "", "picture": game.satchel.picture_of("tea_tray"), "paint": "tea_tray", "under": "no leaves", "name": "Hot water"})


## Makes a cup out of one picked thing, or of nothing but hot water, and drinks it where they are. Anybody may call this
## for somebody who is near the tray, sitting or standing.
func pour(thing: Dictionary, plant_id: String) -> void:
	if not _tea.is_empty() or game.cooking._bites > 0.0 or node_of(thing) == null:
		return
	if plant_id != "" and (not Kitchen.is_edible(game.content, plant_id) or not game.sim.give_away(plant_id)):
		plant_id = ""
	var color := Color("dfeeee")
	if plant_id != "":
		color = Color("b9793a").lerp(Color(Kitchen.about(Kitchen.dish_from([plant_id])).color), 0.55)
	_tea = {"left": POURS, "color": color, "line": "tea_" + (plant_id if plant_id != "" else "none"), "uid": int(thing.uid)}
	used(thing)
	_tip(thing, color)


func _tip(thing: Dictionary, color: Color) -> void:
	var pot := part_of(thing, "pot")
	game.home.pop(int(thing.uid), 0.03, false)
	if pot == null:
		return
	var rest: Vector3 = Models.MOVES.tea_tray.pot
	var t := pot.create_tween()
	t.tween_property(pot, "position", rest + Vector3(-0.06, 0.20, 0.09), 0.18).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(pot, "rotation:z", -0.62, 0.22).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		sound("pour", "water", 1.5, 0.8)
		var cup: Vector3 = Models.CUPS[0]
		var stream: MeshInstance3D = game.look.put_mesh(Models.stream(pot.transform * Models.SPOUT, cup + Vector3(0, 0.07, 0), color), pot.get_parent())
		var s := stream.create_tween()
		s.tween_interval(0.34)
		s.tween_callback(stream.queue_free))
	t.tween_interval(0.34)
	t.tween_property(pot, "position", rest, 0.16)
	t.parallel().tween_property(pot, "rotation:z", 0.0, 0.16)


func _take_cup() -> void:
	_sipping = true
	_tea.left = SIPS
	game.person.hold_bowl(game.look, FoodModels._painted(FoodModels.form("tea"), _tea.color, (_tea.color as Color).lightened(0.3)))
	_sip(true)
	say(_tea.line, 3.6)


func _sip(on: bool) -> void:
	game.person.sipping = on


func _drunk() -> void:
	_tea = {}
	_sipping = false
	_sip(false)
	if game.cooking._bites > 0.0:  # They have begun on a dish, and hold that now.
		game.person.eating = 1.0
		return
	game.person.hold_bowl(game.look, null)
	var until: Variant = game.sim.state.kitchen.hot_until_utc
	var warm: float = game.clock.now() + Kitchen.HOT
	game.sim.state.kitchen.hot_until_utc = warm if until == null else maxf(warm, float(until))
	game.sim.dirty = true
	game.crabs.tune([4, 7], 0.16, 0.3)


# --- Every frame ------------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not _smoke.is_empty() and (not is_instance_valid(_smoke[0]) or _smoke[0].get_parent() != game.home):  # It stayed on the other side of a door.
		for puff: Variant in _smoke:
			if is_instance_valid(puff):
				puff.queue_free()
		_smoke.clear()
	if not _tea.is_empty():
		_tea.left -= dt
		if _tea.left <= 0.0:
			if _sipping:
				_drunk()
			elif game.cooking._bites <= 0.0:  # Not out of the hands of whoever has begun on a dish.
				_take_cup()
	_look_again -= dt
	if _look_again <= 0.0:
		_look_again = 1.0
		_ovens = game.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "bread_oven" and game.sim.is_on(i)).map(func(i: Dictionary) -> int: return int(i.uid)) if game.mode in [game.Mode.HOME, game.Mode.PROW] else []
		for puff in _smoke:
			puff.visible = false
	if not _ovens.is_empty():
		_step_smoke(dt)


## Three slow puffs from the chimney of a lit oven, unless something is baking and there is more to see.
func _step_smoke(dt: float) -> void:
	_time += dt
	while _smoke.size() < 3:
		var m := MeshKit.new(_smoke.size())
		m.ball(Vector3.ZERO, 0.075, Color("e9e4da"), 7, 5, 0.1)
		_smoke.append(game.look.put(m, game.home, Vector3.ZERO, false))
	var node: Node3D = game.home.things.get(_ovens[0])
	var on: bool = node != null and node.visible and not game.cooking.busy()
	for i in 3:
		_smoke[i].visible = on
		if on:
			var t := fposmod(_time * 0.22 + i / 3.0, 1.0)
			_smoke[i].global_position = node.global_transform * Models.CHIMNEY + Vector3(0.10 * sin(t * 5.0 + i) + 0.22 * t, 0.85 * t, 0)
			_smoke[i].scale = Vector3.ONE * maxf(0.01, sin(t * PI) * (0.55 + 0.7 * t))
