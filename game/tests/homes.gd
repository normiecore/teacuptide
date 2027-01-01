extends RefCounted
## Homes for tests to start in, each as it would be saved. They are made by the rules from whatever the data files hold,
## so new things and places are in them without anyone adding them here.

const HOUR := 3600.0
const DAY := 86400.0


## As the app left it on the very first morning.
static func new_home(content: Content) -> Dictionary:
	var sim := Sim.new(content, 7)
	sim.start_new(GameClock.time())
	return sim.state


## A few evenings in: saved by the first build that went to testers' phones, before clothes, cooking or small crabs.
static func early() -> Dictionary:
	return know_the_four(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json")))


## The four crablets have said who they are, as they have in any home after its first days. Until then they wave and take
## a touch before what they stand beside, which is what residents_test.gd is about.
static func know_the_four(state: Dictionary) -> Dictionary:
	var known: Dictionary = state.get_or_add("neighbours", {})
	for id: String in Residents.LINE:
		known[id] = Named.NEW.duplicate(true)
		known[id].told.met = GameClock.time()  # Today, so that nobody has more to tell yet.
		known[id].days = 1
	return state


static var _seen := []


## What somebody has seen who has seen everything. A full home takes seconds to fill, so it is asked for once.
static func seen_all(content: Content) -> Array:
	if _seen.is_empty():
		_seen = full(content).steps_seen
	return _seen.duplicate()


## Three months in, with everything there is: every terrace full, one of each thing (what doesn't fit is in the satchel),
## every plant, every animal settled, every place seen, every story told, every garment, dish and small crab.
## `levels` leaves some of the terraces out.
static func full(content: Content, seed_value := 7, levels: Array = Shell.FIRST.keys()) -> Dictionary:
	var now := GameClock.time()
	var sim := Sim.new(content, seed_value)
	sim.start_new(now - 90.0 * DAY)
	var s := sim.state
	s.crab.name = "Biscuit"
	s.visit = {"started_utc": now - 5.0 * HOUR, "number": 80, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.steps_seen = ["water", "nipper", "turned", "sky", "dressed", "unpacked", "packed", "shore", "made", "planted", "picked", "nudged", "met", "met_crab", "lifted",
		"satchel", "sewed", "cooked", "ate", "dyed", "hung", "turned_one", "helped", "built", "sown", "postcard", "hook"]
	s.home.terraces = levels.duplicate()
	s.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40}
	for id: String in content.objects:
		if id == Friends.PARCEL or Sizes.kind(id) != id or s.home.items.any(func(i: Dictionary) -> bool: return i.id == id):
			continue
		s.bag.stored_items.append({"id": Hanging.of(id), "from_place": "river_mouth", "skin": null})
		var at: Variant = Friends.room_for(sim, id, Vector2i(sim.rng.randi_range(-2, 6), sim.rng.randi_range(-10, 5)))
		if at != null:
			sim.place_stored(id, at, 0, now - 40.0 * DAY)
	for id: String in content.plants:
		s.bag.seeds[id] = 1
		s.bag.gifts[id] = 3
		s.bag.seed_sources[id] = "river_mouth"
		for level: String in s.home.terraces:
			var r: Rect2i = Content.TERRACE_RECTS[level]
			for i in 60:
				var tile := Vector2i(sim.rng.randi_range(r.position.x, r.end.x - 1), sim.rng.randi_range(r.position.y, r.end.y - 1))
				if sim.can_plant(tile) and not GardenBed.refuses(content, sim.item_at(tile), id):  # Mangroves are for other tests.
					var plant := sim._add_plant(id, tile, "river_mouth", now - 30.0 * DAY)
					plant.stage = int(content.rules.growth_stages)
					plant.stage_ready_utc = null
					plant.gift_ready_utc = now - HOUR if sim.rng.randf() < 0.5 else now + 5.0 * HOUR
					break
			if s.home.plants.any(func(p: Dictionary) -> bool: return p.id == id):
				break
	_build_on(sim, now - 6.0 * DAY)
	for id: String in content.objects:  # The other sizes of a thing take what room is left, so that a new one moves nothing else.
		if Sizes.kind(id) != id and content.layer_of(id) != Content.WALL:
			s.bag.stored_items.append({"id": Hanging.of(id), "from_place": "river_mouth", "skin": null})
			var left: Variant = Friends.room_for(sim, id, Vector2i(2, -2))
			if left != null:
				sim.place_stored(id, left, 0, now - 40.0 * DAY)
	s.bag.potted = [{"id": "taro", "planted_utc": now - 30.0 * DAY, "from_place": "river_mouth", "stage": 1, "stage_ready_utc": 900.0, "cared_this_stage": false, "gift_ready_utc": null},
			{"id": "pigface", "planted_utc": now - 30.0 * DAY, "from_place": "long_sand", "stage": int(content.rules.growth_stages), "stage_ready_utc": null, "cared_this_stage": true, "gift_ready_utc": 0.0}]
	for id: String in content.creatures:
		s.creatures[id] = {"step": "settled", "since_utc": now - 20.0 * DAY, "home_uid": null}
	for id: String in content.places:
		sim.pickups(id, now - 3.0 * HOUR)
		s.places[id].visits = 9
	for id: String in content.people:
		s.people[id] = {"talks": 5}
	for id: String in content.choices:
		s.choices[id] = content.choices[id][["a", "b"][s.choices.size() % 2]].id
	for id: String in content.secrets:
		s.secrets.append(id)
		s.bag.keepsakes.append(id)
	s.bag.keepsakes.append_array(Berg.KEEPSAKES + Tales.ODD)
	for id: String in content.wonders:
		s.wonders[id] = now - 10.0 * DAY
	for id: String in Wardrobe.garments():
		if not Wardrobe.has(sim, id):
			_found(sim, id, now - 9.0 * DAY)
	for id: String in Kitchen.dishes():
		s.kitchen.recipes_utc[id] = now - 9.0 * DAY
	for id: String in Kitchen.dishes().keys().slice(0, 9):
		s.kitchen.dishes[id] = 2
	for id: String in sim.crabs.kinds:
		var age: String = ["little", "grown", "grand"][sim.rng.randi() % 3]
		var c := {"uid": int(sim.crabs.data.next_uid), "kind": id, "glaze": sim.rng.randi() % int(sim.crabs.rules.glazes_per_kind), "name": "", "met_utc": now - 50.0 * DAY,
			"met_at": "long_sand", "age": age, "shell": "smooth" if age == "grand" else "", "shared": sim.rng.randi_range(1, 60), "last_day": "", "extra_day": "",
			"out": sim.crabs.out().size() < int(sim.crabs.rules.out_at_home_max), "ready_utc": null, "for_uid": -1}
		sim.crabs.data.next_uid = int(c.uid) + 1
		sim.crabs.data.mine.append(c)
		sim.crabs._stamp(c)
	Kin.step(sim, now)
	var friends: Array = sim.crabs.out().map(func(c: Dictionary) -> String: return "crab:%d" % int(c.uid)) + Kin.mine(sim).map(func(c: Dictionary) -> String: return Kin.key(c))
	for i in friends.size():  # Everybody at home is dressed, which is the most there can be to draw.
		for slot: String in Wardrobe.FITS_ANYONE:
			var fits := Wardrobe.garments().keys().filter(func(id: String) -> bool: return Wardrobe.about(id).slot == slot)
			Wardrobe.lend_to(sim, int(_found(sim, fits[i % fits.size()], now).uid), friends[i])
	for id: String in Tides.all():
		s.tides.seen_utc[id] = now - 20.0 * DAY
		s.tides.last_utc[id] = now - 12.0 * DAY
		s.tides.times[id] = 2
	s.tides.letters = 6
	s.crab.merge({"arrived_utc": now - 4.0 * HOUR, "leaves_utc": now + 20.0 * HOUR, "rest_until_utc": now - HOUR, "walks": 60, "gifts": 30, "scratches": 12}, true)
	s.last_seen_utc = now - 5.0 * HOUR
	return know_the_four(s)


## Everything the Build tray draws, beside the last terrace, where nothing else stands: every ground, a pond, and a house
## with a floor above, a balcony, a door that was chosen and a lantern upstairs.
static func _build_on(sim: Sim, when: float) -> void:
	var s := sim.state
	var had: Dictionary = s.bag.materials
	s.bag.materials = {"driftwood": 999, "stone": 999, "fibre": 999}
	var ground := Groundwork.SURFACES.filter(func(id: String) -> bool: return id != "water")
	for i in 15:
		Groundwork.change(sim, ground[i % ground.size()], Vector2i(4 + i % 3, -5 - i / 3), when)
	for i in 4:
		Groundwork.change(sim, "water", Vector2i(4 + i % 2, -5 - i / 2), when)
	for i in 6:
		var tile := Vector2i(4 + i % 2, -7 - i / 2)
		Groundwork.change(sim, "wall_%s+%s" % [House.WALLS[i % House.WALLS.size()], House.ROOFS[i % House.ROOFS.size()]], tile, when)
	for i in 6:
		var tile := House.up(Vector2i(4 + i % 2, -7 - i / 2))
		Groundwork.change(sim, House.BALCONY if i < 2 else "wall_lime+shell", tile, when)
	House.settle(sim)
	House.set_side(sim, Vector2i(5, -8), 1, "door")
	for tile: Vector2i in House.floors(sim):
		if sim.can_place("lantern", tile, 0):
			s.bag.stored_items.append({"id": "lantern", "from_place": "river_mouth", "skin": null})
			sim.place_stored("lantern", tile, 0, when)
			break
	s.bag.materials = had
	s.home.items = Mend._ground_first(s.home.items, sim.content, func(_i: Dictionary) -> bool: return true, s.home.terraces)  # As a home that is opened puts them.


## The same home without any of that, for what is about a garden with no room left.
static func undrawn(state: Dictionary) -> Dictionary:
	state.home.items = state.home.items.filter(func(i: Dictionary) -> bool: return not Groundwork.is_drawn(i) and not House.is_up(Sim.tile_of(i)))
	return state


## Something to wear, with rows on it if it is knitted.
static func _found(sim: Sim, id: String, now: float) -> Dictionary:
	var item := Wardrobe.find(sim, id, now)
	if Knitted.is_knitted(id):
		var half := Knitted.rows_of(id) / 2
		item.runs = [["ginger", half], ["cotton.moonflower", Knitted.rows_of(id) - half]]
	return item
