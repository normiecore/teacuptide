extends "res://tests/home_base.gd"
## Garden beds: two plants on a tile, any shape, and nothing that grows is lost when the shape changes.

const SHAPES := {"small_garden_bed": 4, "garden_bed": 8, "long_garden_bed": 8, "corner_garden_bed": 6, "large_garden_bed": 16}


func play() -> void:
	room()
	reshaped()
	moved()
	everything_fits()
	crossed()
	kept()
	await by_touch()


func bare() -> void:
	sim.state.home.items.clear()
	sim.state.home.plants.clear()
	sim.state.bag.potted.clear()
	sim.state.bag.materials.driftwood = 40


func fill_up(item: Dictionary, kinds := ["pigface", "taro", "sea_daisy", "sea_spinach"]) -> int:
	var n := 0
	for i in GardenBed.EACH:
		for tile: Vector2i in UnderGlass.beds(sim, item):
			if sim.can_plant(tile, -1, kinds[n % kinds.size()]):
				plant(kinds[n % kinds.size()], tile)
				n += 1
	GardenBed.settle(sim)
	return n


## Every plant in it has a place of its own.
func each_has_its_own(item: Dictionary, when: String) -> void:
	var had := {}
	for p: Dictionary in GardenBed.plants_on(sim, item):
		had[[Sim.tile_of(p), p.get("spot", -1)]] = true
	check(had.size() == GardenBed.plants_on(sim, item).size() and had.keys().all(func(at: Array) -> bool: return at[1] in [0, 1]), "%s, every plant has a place of its own: %s" % [when, had.keys()])


func room() -> void:
	for id: String in SHAPES:
		bare()
		var item := put(id, Vector2i(0, 1))
		check(GardenBed.has_room(sim, item) and not sim.can_plant(Vector2i(0, 1), -1, "mango"), "%s takes plants and no trees" % id)
		check(fill_up(item) == SHAPES[id] and not GardenBed.has_room(sim, item), "%s has room for %d" % [id, SHAPES[id]])
		each_has_its_own(item, "in %s" % id)
	bare()
	var item := put("corner_garden_bed", Vector2i(0, 1))
	check(not sim.can_plant(Vector2i(1, 2)), "nothing grows in the open corner")
	check(sim.can_plant(Vector2i(4, 4)) and not plant("taro", Vector2i(4, 4)).has("spot"), "on open ground there is one to a tile")
	check(not sim.can_plant(Vector2i(4, 4)), "as ever")
	check(item.id == "corner_garden_bed", "")


func reshaped() -> void:
	bare()
	var item := put("garden_bed", Vector2i(1, 1))
	fill_up(item)
	var before := places()
	var was := Sizes.change(sim, item, "large_garden_bed")
	check(item.id == "large_garden_bed" and was.dug.is_empty() and GardenBed.plants_on(sim, item).size() == 8, "made larger, all of it stays: %s" % [was])
	check(places() == before, "each where it stood")
	fill_up(item)
	check(GardenBed.plants_on(sim, item).size() == 16, "and there is room for eight more")
	was = Sizes.change(sim, item, "small_garden_bed")
	check(was.dug.size() == 12 and sim.state.bag.potted.size() == 12 and GardenBed.plants_on(sim, item).size() == 4, "made small, twelve wait in the satchel")
	each_has_its_own(item, "made small")
	check(Sizes.undo(sim, item, was) and GardenBed.plants_on(sim, item).size() == 16 and sim.state.bag.potted.is_empty(), "Undo puts all of them back")
	each_has_its_own(item, "after Undo")
	bare()
	item = put("garden_bed", Vector2i(1, 1))
	fill_up(item)
	for id: String in ["long_garden_bed", "corner_garden_bed", "garden_bed"]:
		check(not Sizes.change(sim, item, id).is_empty(), "it can become %s" % id)
		each_has_its_own(item, id)
	check(sim.state.home.plants.size() + sim.state.bag.potted.size() == 8, "nothing is lost on the way")


func places() -> Dictionary:
	var out := {}
	for p: Dictionary in sim.state.home.plants:
		out[int(p.uid)] = [p.tile, p.get("spot")]
	return out.duplicate(true)


func moved() -> void:
	bare()
	var item := put("small_garden_bed", Vector2i(1, 1))
	fill_up(item)
	check(sim.move_thing(item, Vector2i(3, 3), 1) and GardenBed.plants_on(sim, item).size() == 4, "what grows in it goes along")
	each_has_its_own(item, "moved")
	var one: Dictionary = GardenBed.plants_on(sim, item)[0]
	check(sim.move_thing(one, Vector2i(0, 0), 0) and not one.has("spot"), "one that is moved out of it stands by itself")
	check(sim.move_thing(one, Sim.tile_of(item), 0) and one.has("spot"), "and has a place again back in it")
	each_has_its_own(item, "with that one back")
	sim.put_away(item)
	check(sim.state.home.plants.size() == 4 - sim.state.bag.potted.size() and sim.state.home.plants.all(func(p: Dictionary) -> bool: return not p.has("spot")), "without the bed, each stands on ground of its own or waits in the satchel")


## Few squares hold every plant an animal, a cross or anything else could ask for.
func everything_fits() -> void:
	bare()
	var kinds := sim.content.plants.keys().filter(func(id: String) -> bool: return "tree" not in sim.content.plants[id].tags)
	var beds := [put("large_garden_bed", Vector2i(0, 0)), put("garden_bed", Vector2i(0, 3))]
	for item: Dictionary in beds:
		for i in GardenBed.EACH:
			for tile: Vector2i in UnderGlass.beds(sim, item):
				if not kinds.is_empty() and sim.can_plant(tile, -1, kinds[0]):
					plant(kinds.pop_front(), tile)
	check(kinds.is_empty(), "one of every kind that is no tree fits on twelve squares: %s" % [kinds])
	for creature: Dictionary in sim.content.creatures.values():
		for need: Dictionary in creature.needs:
			if need.has("plant") or need.tag in ["damp", "nectar", "fruit", "grass"]:
				var n: int = sim.state.home.plants.filter(func(p: Dictionary) -> bool: return p.id == need.get("plant", "") or need.get("tag", "") in sim.content.plants[p.id].tags).size()
				check(n >= 1, "%s finds what it wants of %s there" % [creature.id, need])


func crossed() -> void:
	bare()
	var item := put("small_garden_bed", Vector2i(1, 1))
	var pair: Array = Crosses.ALL.values()[0].of
	for id: String in pair:
		plant(id, Vector2i(1, 1))
	GardenBed.settle(sim)
	sim.state.crosses.clear()
	Crosses.step(sim, main.clock.now())
	check(item.id != "" and sim.state.crosses.has(Crosses.ALL.keys()[0]), "two on one square touch: %s" % [pair])


## Saved and read again, sent to a friend, and spoilt.
func kept() -> void:
	bare()
	var item := put("garden_bed", Vector2i(1, 1))
	fill_up(item)
	check(SaveFile.version_of(sim.state) == 9, "older builds leave such a home alone")
	var state: Dictionary = SaveFile.decode(SaveFile.encode(sim.state))
	check(not state.is_empty() and state.home.plants.size() == 8, "it can be read again")
	Mend.home(state, sim.content, sim.state.last_seen_utc)
	check(state.home.plants.size() == 8 and state.home.plants.all(func(p: Dictionary) -> bool: return p.has("spot")), "and nothing in it needs mending")
	for p: Dictionary in state.home.plants:
		p.spot = "x"
	Mend.home(state, sim.content, sim.state.last_seen_utc)
	check(state.home.plants.all(func(p: Dictionary) -> bool: return p.spot is int), "a spoilt place is mended")
	var told := Friends.tidy_thing(sim.state.home.plants[-1], sim.content)
	check(told.get("spot") == sim.state.home.plants[-1].spot, "friends see where it stands")
	sim.state.home.items.clear()
	sim.state.home.plants.clear()


func by_touch() -> void:
	bare()
	put("garden_bed", Vector2i(2, 2))
	sim.state.bag.seeds = {"pigface": 3, "taro": 3}
	main.home.refresh()
	await tap_thing("garden_bed", Vector3(-0.5, 0.16, 0.94))
	await until(func() -> bool: return main.hud.cloth.open, "a touch on the bed offers seeds")
	await close_cloth()
	fill_up(thing("garden_bed"), ["pigface", "taro", "sea_daisy", "moonflower", "ginger", "boronia"])
	main.home.refresh()
	await wait(1.0)
	await picture("bed")
	for p: Dictionary in sim.state.home.plants:
		var node: Node3D = main.home.things[int(p.uid)]
		check(node.position.distance_to(main.home.tile_middle(Sim.tile_of(p))) > 0.3, "each is drawn in its own half of the tile")
	main.arrange.clear()
