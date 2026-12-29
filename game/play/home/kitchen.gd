extends HomeShelves
## Tea, baking, and somewhere to put the dishes.

const Models := preload("res://look/models/home/kitchen.gd")
const POURS := 0.75  ## Seconds the pot is tipped.
const SIPS := 2.4
const SLICE := Color("cddc7a")  ## Of lime, on a glass of cold tea.
const BACK := ["pantry", "kitchen_counter"]
const ONLY_TEA := {"tea_tree": Color("c9b45e")}  ## Good in a pot of tea and in nothing else, with the colour it makes.
const NUMBERS := ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight"]
## What a blend with no line of its own is called after: the first of these that most of it is.
const TASTES := {"flower": ["beach_hibiscus"], "sharp": ["finger_lime", "tea_tree", "quince"], "warm": ["ginger", "coast_rosemary"], "green": ["sea_spinach", "taro"], "sweet": ["lilly_pilly", "pandanus", "coconut", "banana", "mango", "fig", "lychee", "starfruit", "papaya"]}
const LEAVES := ["coast_rosemary", "sea_spinach", "ginger", "lilly_pilly", "finger_lime"]  ## What goes in a pot of tea first.

var _tea := {}  ## The tea being made or drunk: {left, color, line, uid}. The line is the words themselves.
var _pot := []  ## What has been put in and not poured yet, as in core/tea.gd: [{id, dry}].
var _cold := false  ## Whether it is to be poured cold.
var _bunches: BunchesPlay
var _sipping := false
var _smoke: Array[MeshInstance3D] = []
var _ovens := []  ## The lit ones.
var _look_again := 0.0
var _time := 0.0


func _ready() -> void:
	_bunches = BunchesPlay.new(game)


func new_home() -> void:
	_bunches.new_home()
	_tea = {}
	_pot = []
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
		"drying_rack": return {"choose": "rack_choose", "none": "rack_none", "full": "rack_full", "no": "rack_wont"}
		"bunch_hook": return {"choose": "hook_choose", "none": "hook_none", "full": "hook_full", "no": "rack_no", "rest": "hook_rest"}
		"pantry": return {"choose": "pantry_choose", "none": "pantry_none", "full": "pantry_full", "no": "pantry_no", "rest": "pantry_rest"}
		"plate_rack": return {"choose": "plates_choose", "none": "plates_none", "full": "plates_full", "no": "plates_no", "rest": "plate"}
	return {"choose": "counter_choose", "none": "counter_none", "full": "counter_full", "no": "counter_no", "rest": "counter_choose"}


func touch(thing: Dictionary, at: Vector2) -> bool:
	match thing.id:
		"tea_tray": open_pot(thing)
		"bread_oven":
			game.cooking.touch_fire(thing)
			_look_again = 0.5
		"kitchen_counter":
			if _on_sink(thing, at):
				_wash(thing)
			else:
				touch_places(thing, at)
		"drying_rack", "bunch_hook", "pantry", "plate_rack": touch_places(thing, at)
		_: return false
	return true


func was_put(thing: Dictionary, _kind: String, _id: String) -> void:
	if thing.id == "drying_rack" and Holds.count(thing) == 1:
		say("rack_up")
	if thing.id == Bunches.ID and Bunches.is_whole(thing):
		var does := Bunches.does(thing)
		say("bunch_" + (does if does != "" else "mixed"), 6.0)


func take(thing: Dictionary, i: int) -> void:
	if thing.id == "drying_rack":
		var was := at_place(thing, i)
		say("rack_wet" if not Holds.is_dry(was, game.clock.now()) else "rack_fruit" if Dried.is_fruit(str(was.get("id"))) else "rack_dry", 3.0)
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
	if is_pot(thing):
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
		"tea", "dried": put_in(choice.id, choice.kind == "dried")
		"kept": put_again(choice.id)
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
	return ONLY_TEA.keys().filter(func(id: String) -> bool: return int(game.sim.state.bag.gifts.get(id, 0)) > 0) + LEAVES.filter(func(id: String) -> bool: return id in have) + have.filter(func(id: String) -> bool: return id not in LEAVES)


## Whether tea can be poured from it: the tray, or a table with a pot on it.
func is_pot(thing: Dictionary) -> bool:
	return thing.get("id", "") == "tea_tray" or thing.get("id", "") in Meals.TABLES


## Goes to a tray, or a table with a pot on it, and lays out what could go in. With nothing to put in there is hot water.
func open_pot(thing: Dictionary) -> void:
	var then := func() -> void:
		if not _tea.is_empty() or game.cooking.mouth_full():
			return
		_for = int(thing.uid)
		_pot = []
		_cold = false
		if Tea.larder(game.sim, game.clock.now()).is_empty():
			pour_blend(thing, [])
			return
		game.hud.cloth.brew.begin()
		lay_out()
		say("tea_choose", 2.4)
	# From where they sit, if they can reach it.
	if game.person.action in PersonModel.SITS and game.person.position.distance_to(node_of(thing).position) < (2.0 if thing.id == "tea_tray" else 2.6) and not game.walker.is_walking():
		then.call()
	else:
		go_to(thing, then, false)


## The ones they keep, then what is picked, then what has dried. Everything stays where it lies while they try things out,
## so what is in the pot is lit up and not taken away.
func _fill_tea(cloth: Cloth) -> void:
	var now: float = game.clock.now()
	var have := Tea.larder(game.sim, now)
	_pot = _pot.filter(func(l: Dictionary) -> bool: return _find(have, l) >= 0)
	for blend: String in Tea.of(game.sim).kept:
		if Tea.is_blend(blend):
			var kept := {"kind": "kept", "id": blend, "picture": _cup_picture(blend), "name": Tea.name_of(blend) if Tea.is_named(blend) or Tea.parts(blend).size() == 1 else line("tea_yours"), "under": " + ".join(Tea.parts(blend).map(Tea.word))}
			var missing := Tea.parts(blend).filter(func(id: String) -> bool: return not have.any(func(l: Dictionary) -> bool: return l.id == id))
			if not missing.is_empty():
				kept.short = Content.listed(missing.map(Tea.word))
			kept["in"] = not _pot.is_empty() and Tea.blend(_pot) == blend
			cloth.things.append(kept)
	for dry: bool in [false, true]:
		for leaf: Dictionary in have.filter(func(l: Dictionary) -> bool: return l.dry == dry):
			cloth.things.append({"kind": "dried" if dry else "tea", "id": leaf.id, "dry": dry, "picture": game.satchel.face_of("gift", leaf.id)[0], "name": Sayings.capital(Tea.word(leaf.id)), "under": "dried, %d" % leaf.many if dry else "%d picked" % leaf.many, "in": _find(_pot, leaf) >= 0})
	var brew := cloth.brew
	cloth.piles = []
	brew.on = true
	brew.called = Tea.name_of(Tea.blend(_pot), _cold)
	brew.color = Tea.color(_pot, _cold)
	brew.room = Tea.room(game.sim)
	brew.next = _next()
	brew.holds = _pot.map(func(l: Dictionary) -> Dictionary: return {"picture": game.satchel.face_of("gift", l.id)[0], "dry": l.dry})


static func _find(among: Array, leaf: Dictionary) -> int:
	return among.find_custom(func(l: Dictionary) -> bool: return l.id == leaf.id and l.dry == leaf.dry)


## What opens next, or "" when there is nothing more to come.
func _next() -> String:
	var next := Tea.next(game.sim)
	if next.is_empty() or next[0] not in Tea.BUILT:
		return ""
	return line("tea_next_" + next[0]).format({"more": "%s more %s of tea" % [NUMBERS[next[1]], "kind" if next[1] == 1 else "kinds"]})


## Puts one in the pot, or takes it out again if it is in there. Fresh and dried of the same are one thing, and change places.
func put_in(id: String, dry: bool) -> void:
	var there := _pot.find_custom(func(l: Dictionary) -> bool: return l.id == id)
	if there >= 0 and _pot[there].dry == dry:
		take_out(there)
		return
	var leaf := {"id": id, "dry": dry}
	if there >= 0:
		_pot[there] = leaf
	elif _pot.size() >= Tea.room(game.sim):
		game.hud.cloth.refuse(game.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == id and t.get("dry", false) == dry))
		game.sound.effect("tap", 0.7, 0.7)
		say("tea_full_%d" % Tea.room(game.sim))
		return
	else:
		_pot.append(leaf)
	_stirred(1.0 + 0.12 * _pot.size())


func take_out(i: int) -> void:
	if i < _pot.size():
		_pot.remove_at(i)
		_stirred(0.85)


## One that they keep, all of it with one touch.
func put_again(blend: String) -> void:
	_pot = Tea.again(game.sim, blend, game.clock.now())
	_stirred(1.3)


func _stirred(pitch: float) -> void:
	sound("splash", "water", 1.2 * pitch, 0.25)
	game.hud.hush()  # What was said about it before is over.
	game.satchel.fill()


## The button over the tray, and the small ones beside it: to keep a tea that has been poured before, and to pour it cold.
func offer() -> Dictionary:
	if not is_pot(game.sim.by_uid(_for)):
		return {}
	return {"says": line("tea_pour" if not _pot.is_empty() else "tea_pour_water")}


func offer_more() -> Dictionary:
	var blend := Tea.blend(_pot)
	var out := {}
	if blend == "" or not is_pot(game.sim.by_uid(_for)):
		return out
	if Tea.opened(game.sim, "keep") and Tea.of(game.sim).blends.has(blend):
		out["keep"] = line("tea_let_go" if blend in Tea.of(game.sim).kept else "tea_keep")
	if Tea.opened(game.sim, "cold"):
		out["cold"] = line("tea_hot" if _cold else "tea_cold")
	return out


## Cold instead of hot, and hot again.
func press_cold() -> void:
	_cold = not _cold
	_stirred(1.5 if _cold else 1.0)


func press_keep() -> void:
	var kept: Array = Tea.of(game.sim).kept
	var blend := Tea.blend(_pot)
	var had := blend in kept
	if not Tea.keep(game.sim, blend) and not had:
		say("tea_kept_full")
		return
	game.sound.effect("tap", 1.2 if not had else 0.9, 0.7)
	say("tea_gone" if had else "tea_kept")
	game.satchel.fill()


func press() -> void:
	var thing: Dictionary = game.sim.by_uid(_for)
	var leaves := _pot
	_pot = []
	game.hud.cloth.open = false
	if is_pot(thing):
		pour_blend(thing, leaves, _cold)


## Makes a cup out of one picked thing, or of nothing but hot water, and drinks it where they are. Anybody may call this
## for somebody who is near the tray, sitting or standing.
func pour(thing: Dictionary, plant_id: String) -> void:
	pour_blend(thing, [{"id": plant_id, "dry": false}] if plant_id != "" else [])


## Pours what these make, and only now are they used up. At a table every place gets a cup. From a tray they drink it
## where they are.
func pour_blend(thing: Dictionary, leaves: Array, cold := false) -> void:
	if not _tea.is_empty() or game.cooking._bites > 0.0 or node_of(thing) == null:
		return
	var now: float = game.clock.now()
	if not leaves.is_empty() and not Tea.use(game.sim, leaves, now):
		leaves = []
	var blend := Tea.blend(leaves)
	Tea.poured(game.sim, blend, now)
	Tea.leave(game.sim, leaves)
	cold = cold and blend != ""
	if not leaves.is_empty() and Tea.to_heap(game.sim):
		game.home.refresh()
	if leaves.any(func(l: Dictionary) -> bool: return l.dry):  # It has gone from the rack.
		game.home.refresh()
	var table: Object = game.get("tea")
	if thing.id in Meals.TABLES and table != null:
		table.fill(thing, leaves, cold)
		game.hud.say(_about(blend, cold), 3.6)
		get_tree().create_timer(4.2).timeout.connect(_tell_opened)
		return
	_tea = {"left": POURS, "color": Tea.color(leaves, cold), "line": _about(blend, cold), "uid": int(thing.uid), "cold": cold}
	used(thing)
	_tip(thing, _tea.color)


## What there is to say about a cup of it: a plant by itself has its own line, some blends do, and the others go by what
## there is most of.
func _about(blend: String, cold := false) -> String:
	if cold:
		return line("tea_is_cold").format({"tea": Tea.name_of(blend, true)})
	if blend == "":
		return line("tea_none")
	if line("tea_" + blend) != "":
		return line("tea_" + blend)
	var best := ""
	var most := 0
	for taste: String in TASTES:
		var many: int = Tea.parts(blend).filter(func(id: String) -> bool: return id in TASTES[taste]).size()
		if many > most:
			most = many
			best = taste
	return line("tea_blend_" + (best if best != "" else "sweet")).format({"tea": Tea.name_of(blend)})


## Says what has opened, once in a home, when the cup is empty.
func _tell_opened() -> void:
	var told: Dictionary = Tea.of(game.sim).told
	var newest := ""
	for what: String in Tea.BUILT:
		if Tea.opened(game.sim, what) and not told.has(what):
			told[what] = true
			newest = what
	if newest != "":
		game.sim.dirty = true
		say("tea_opens_" + newest, 5.0)


## A cup of it, painted the first time it is laid out.
func _cup_picture(blend: String) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	var key := "tea:" + blend
	if not pictures.has(key) and not pictures.is_empty():
		_paint_cup(blend, key)
	return pictures.get(key)


func _paint_cup(blend: String, key: String) -> void:
	await Thumbs.add(game.hud.thumbs, game.look, self, key, [[_cup_of(Tea.color(Tea.parts(blend).map(func(id: String) -> Dictionary: return {"id": id})))], 0.29, 0.10], null)
	if game.hud.cloth.open and game.satchel.mode == "home:kitchen":
		game.satchel.fill()


## Cold, it is a tall one with a straw.
static func _cup_of(color: Color, cold := false) -> Mesh:
	return FoodModels._painted(FoodModels.form("drink" if cold else "tea"), color, SLICE if cold else color.lightened(0.3))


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
	game.person.hold_bowl(game.look, _cup_of(_tea.color, _tea.get("cold", false)))
	_sip(true)
	if _tea.line != "":
		game.hud.say(_tea.line, 3.6)


## Drinks a cup that was poured at a table, just as one from the tray. Returns whether there was a hand free for it.
func drink(uid: int, color: Color, cold := false) -> bool:
	if not _tea.is_empty() or game.cooking._bites > 0.0:
		return false
	_tea = {"left": SIPS, "color": color, "line": "", "uid": uid, "cold": cold}
	_take_cup()
	return true


func _sip(on: bool) -> void:
	game.person.sipping = on


func _drunk() -> void:
	var cold: bool = _tea.get("cold", false)
	_tea = {}
	_sipping = false
	_sip(false)
	if game.cooking._bites > 0.0:  # They have begun on a dish, and hold that now.
		game.person.eating = 1.0
		return
	game.person.hold_bowl(game.look, null)
	Kitchen.drunk(game.sim, game.clock.now(), cold)
	game.crabs.tune([4, 7], 0.16, 0.3)
	_tell_opened()


# --- Every frame ------------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_bunches.step(dt)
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
