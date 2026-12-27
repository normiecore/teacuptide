extends "res://tests/together_test.gd"
## Ann's home has one of everything there is, drawn ground, water and rooms, with a floor above. Ben visits, and every single
## thing must look on his phone as it does on hers. Then he touches a good many of them. Whatever is new in the game is in
## that home by itself, so a thing that friends can't see properly fails here.
##   godot --headless --path game -s res://tests/visit_full_test.gd
## Takes the same extras as together_test.gd.

const Homes := preload("res://tests/homes.gd")
const OWN := ["painting", "easel", "mending_tray", "name_sign", "postbox"]  ## What a player has on the easel or the tray stays on their own phone, and so do their name for the crab and their post.
const TURNS := ["pinwheel", "shell_mobile"]  ## These go round in the wind, on each phone by itself.


func _initialize() -> void:
	await set_up(["ann", "ben"])
	build_up()
	await play([over_there, looks_the_same, stays_the_same, touches_all, on_foot, from_the_satchel, home_again])
	finish("Visit full test")


func home_for(who: String) -> Dictionary:
	return Homes.full(Content.new()) if who == "ann" else super(who)


## Ground, water and rooms from the Build tray, wherever there is room.
func build_up() -> void:
	var main: Node = phones.ann.main
	var sim: Sim = main.sim
	for id: String in ["driftwood", "stone", "fibre", "shells", "clay", "glass", "copper"]:
		sim.state.bag.materials[id] = 900
	var now: float = main.clock.now()
	var brushes := ["moss", "sand", "water", "boards", "stone", "wall_timber+shingle", "wall_glass+copper", "wall_reed+thatch"]
	var n := 0
	var said := {}
	for level: String in sim.state.home.terraces:
		for tile: Vector2i in sim.tiles_of(level):
			n += 1
			var answer := Groundwork.change(sim, brushes[(n / 2) % brushes.size()], tile, now - 9000.0)
			said[answer] = int(said.get(answer, 0)) + 1
			if n % 2:
				Groundwork.change(sim, "wall_lime+tile", House.up(tile), now - 9000.0)
	print("Built: %s, with %d squares of house" % [said, House.map(sim).size()])
	main.home.refresh()


func over_there() -> void:
	var data := Party.pack(Friends.for_friends(phones.ann.sim.state))
	print("The home is %d letters packed, and %d unpacked" % [data.length(), data.get_slice(":", 0).to_int()])
	check(data.get_slice(":", 0).to_int() < Party.MOST_UNPACKED * 0.6, "there is room to spare for the largest home")
	await gather(["ben"])
	var drawn := {}
	for thing: Dictionary in phones.ann.sim.state.home.items:
		if Groundwork.is_surface(thing.id):
			drawn[thing.id] = true
	check(House.map(phones.ann.sim).size() > 6 and drawn.size() > 3, "there are rooms and drawn ground: %s" % [drawn.keys()])


## Everything a thing is made of.
func looks(home: Home, uid: int) -> Array:
	var out := []
	var node: Node3D = home.things[uid]
	for part: Node in [node] + node.find_children("*", "MeshInstance3D", true, false):
		if part is MeshInstance3D and part.mesh:
			out.append([part.mesh.get_aabb().size, part.mesh.get_surface_count(), node.global_transform.affine_inverse() * part.global_position if part.is_inside_tree() else Vector3.ZERO])
	return out


## The same parts within a centimetre or two, in any order.
func alike(a: Array, b: Array) -> bool:
	var left := b.duplicate()
	for part: Array in a:
		var i := left.find_custom(func(o: Array) -> bool: return part[1] == o[1] and part[0].distance_to(o[0]) < 0.02 and part[2].distance_to(o[2]) < 0.02)
		if i < 0:
			return false
		left.remove_at(i)
	return left.is_empty()


func looks_the_same() -> void:
	await wait(3.0)
	var ann: Node = phones.ann.main
	var ben: Node = phones.ben.main
	var theirs: Sim = away("ben").sim
	var all: Array = ann.sim.state.home.items + ann.sim.state.home.plants
	check(theirs.state.home.items.size() + theirs.state.home.plants.size() == all.size(), "all %d things are there" % all.size())
	var other := {}
	for thing: Dictionary in all:
		var seen := theirs.by_uid(int(thing.uid))
		if seen.is_empty() or seen.id != thing.id:
			other[thing.id] = "missing"
		elif thing.id not in OWN + TURNS and ann.home.things.has(int(thing.uid)) and ben.here_home().things.has(int(thing.uid)) and not alike(looks(ann.home, int(thing.uid)), looks(ben.here_home(), int(thing.uid))):
			other[thing.id] = "%s, and at Ben's %s" % [looks(ann.home, int(thing.uid)), looks(ben.here_home(), int(thing.uid))]
	check(ben.crab.grown == ann.crab.grown and ben.crab.grown > 1.0, "the shell is as large on both: %s and %s" % [ann.crab.grown, ben.crab.grown])
	check(other.is_empty(), "looks the same on both phones: %s" % [other])
	check(ann.home.houses._groups.size() == ben.here_home().houses._groups.size(), "and so do the rooms")
	check(ann.home.animals.keys() == ben.here_home().animals.keys(), "and the same animals live there: %s %s" % [ann.home.animals.keys(), ben.here_home().animals.keys()])


## Nothing is told again and again while nothing changes.
func stays_the_same() -> void:
	await wait(3.0)
	wire.log.clear()
	await wait(6.0)
	var told := {}
	var letters := 0
	for text: String in wire.log:
		letters += text.length()
		var m: Variant = JSON.parse_string(text)
		var what := "%s %s" % [m.get("k", ""), m.get("x", "")] if m is Dictionary else "?"
		told[what] = int(told.get(what, 0)) + 1
	print("In 6 quiet seconds: %d letters, %s" % [letters, told])
	check(letters < 20000, "a quiet garden is quiet on the line")


func touches_all() -> void:
	var main: Node = phones.ben.main
	var before := phones.ann.sim.state.home.items.size() as int
	for thing: Dictionary in away("ben").sim.state.home.items.duplicate():
		if House.is_house(thing) or thing.id == "parcel":
			continue
		main.together.away._use(thing)
		await process_frame
		if main.hud.is_open():
			main.hud.close()
	main.walker.stop()
	await wait(2.0)
	main.hud.close()
	check(main.mode == main.Mode.VISITING, "Ben is still there")
	check(phones.ann.sim.state.home.items.size() == before, "and has moved nothing")


## Through the garden and up onto every floor he can get to.
func on_foot() -> void:
	var main: Node = phones.ben.main
	var been := 0
	for foot: Vector2i in House.plan(away("ben").sim).stairs.keys():
		if House.is_up(foot) or not main._climb(foot):
			continue
		await until(func() -> bool: return not main.walker.is_walking(), "Ben has got there")
		been += int(House.is_up(main.walker.tile))
		if been >= 2:
			break
	print("%d floors walked on" % been)
	await picture("ben", "full")
	await picture("ann", "full")


## Of two rugs in the satchel the one under the finger is wrapped. A plant goes with its earth.
func from_the_satchel() -> void:
	var ben: Node = phones.ben.main
	var bag: Dictionary = ben.sim.state.bag
	bag.stored_items = [{"id": "rug", "from_place": "long_sand", "skin": "pigface"}, {"id": "rug", "from_place": "long_sand", "skin": "banksia"}]
	bag.potted = [{"id": "taro", "stage": 2, "cared_this_stage": false, "stage_ready_utc": 100.0, "gift_ready_utc": null, "from_place": "long_sand", "planted_utc": 0.0}]
	bag.gifts = {}
	bag.seeds = {"pigface": 1, "ginger": 1, "taro": 1, "banana": 1, "lime": 1, "moonflower": 1}
	await open_satchel("ben")
	var middle := func() -> Vector2: return Vector2(195, 400)
	await carry("ben", "potted", "taro", middle)
	await until(func() -> bool: return ben.together._giving.is_empty(), "the taro is left as a present, roots and all")
	var plant: Dictionary = phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).back().gift
	check(MakeSpace.potted(ben.sim, "taro") == 0 and plant.kind == "potted" and int(plant.plant.stage) == 2, "as far along as it was: %s" % [plant])
	await open_satchel("ben")
	var kinds: Array = ben.hud.cloth.chips.all.map(func(c: Dictionary) -> String: return c.id)
	check(kinds.has("plants") and kinds[0] == Shelves.ALL, "the kinds of things lie along the top: %s" % [kinds])
	if kinds.has("plants"):
		await tap_at("ben", ben.hud.cloth.middle_of_chip("plants"))
		await wait(0.4)
		check(ben.hud.cloth.things.all(func(t: Dictionary) -> bool: return t.kind in ["seed", "potted"]), "one kind lies there by itself")
		await tap_at("ben", ben.hud.cloth.middle_of_chip(Shelves.ALL))
		await wait(0.4)
	check(ben.hud.cloth.things.any(func(t: Dictionary) -> bool: return t.kind == "stored"), "to all of it")
	var pink: int = ben.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.get("key", "") == "rug:pigface")
	var first: int = ben.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == "rug")
	check(pink == first, "the older rug is the first of the two")
	await carry("ben", "stored", "rug", middle)
	await until(func() -> bool: return ben.sim.stored_count("rug") == 1 and ben.together._giving.is_empty(), "one rug is left as a present")
	check(ben.sim.next_stored("rug").get("skin") == "banksia", "it is the one that was pulled out: %s stays" % ben.sim.next_stored("rug").get("skin"))
	var parcel: Dictionary = phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).back()
	check("pigface" in str(parcel), "and the one in the parcel: %s" % parcel)


func home_again() -> void:
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "Ben walks home")
	check(phones.ben.sim.state.crab.name == "Secret ben", "to his own")
	await wait(0.5)
	check(phones.ben.main.crab.grown == 0.0, "which is as small as it was: %s" % phones.ben.main.crab.grown)
