extends "res://tests/tea_guests_test.gd"
## Takes the App Store's pictures: the real game, at the size Apple asks for. store/pictures.sh runs all of them and
## store/captions.py puts the words on. One case for each picture; ONLY=crab,river takes just those. SMALL=1 keeps them
## phone-sized, for choosing. store_visit.gd takes the one with friends, in the home that "write" saves.
## Most are the game's own view with its own buttons. "tea" and "knits" are framed by hand, without the buttons.

const LARGE := Vector2i(1320, 2868)

var out := ""


## Runs after everything else in a frame, so that the game can't take the camera back.
class Hold extends Node:
	var what: Callable
	func _process(_dt: float) -> void: what.call()


func _init() -> void:
	ProjectSettings.set_setting("shellbound/test_version", false)  # No frame count in the corner.
	out = OS.get_cmdline_user_args()[0]


# --- The home in the pictures -------------------------------------------------------------------------------------


func begin() -> void:
	await until(func() -> bool: return main.mode == main.Mode.WAKING, "the game opens", 90.0)
	sim = main.sim
	main.ideas_on = false  # As with Settings > Ideas off, so that no picture is about one small job.
	sim.mark_seen("hopes")
	main.weather.show_now("clear")


## Nobody has news, or a bubble with dots would stand over somebody's head.
func no_news() -> void:
	main.beckon.process_mode = Node.PROCESS_MODE_DISABLED
	main.beckon.marks.visible = false
	sim.state.options = {"ideas": false}
	main.ideas_on = false
	main.hud.set_goal("")
	main.nipper.body.visible = false


func light(which: String) -> void:
	main.light_override = OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else which
	main.weather.show_now("clear")


func add(id: String, x: int, y: int, turn := 0, more := {}) -> Dictionary:
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null}.merged(more))
	var it := sim.place_stored(id, Vector2i(x, y), turn, main.clock.now())
	if it.is_empty():
		print("NO ROOM ", id, " ", x, ",", y)
		sim.state.bag.stored_items.pop_back()
	return it


func grow(id: String, x: int, y: int) -> void:
	if not sim.can_plant(Vector2i(x, y)):
		print("NO GROUND ", id, " ", x, ",", y)
		return
	sim.state.home.plants.append({"id": id, "uid": sim._uid(), "tile": [x, y], "stage": 3, "from_place": "long_sand", "planted_utc": 0.0, "cared_this_stage": true, "stage_ready_utc": null, "gift_ready_utc": main.clock.now() - 1.0})


func rooms(list: Array) -> void:
	sim.state.bag.materials = {"driftwood": 900, "stone": 900, "fibre": 900, "shells": 900, "clay": 900, "glass": 900, "copper": 900, "bricks": 900}
	for r: Array in list:
		for y in range(r[1].position.y, r[1].end.y):
			for x in range(r[1].position.x, r[1].end.x):
				var why := Groundwork.change(sim, r[0], Vector2i(x, y), main.clock.now() - 9000.0)
				if why != "":
					print(r[0], Vector2i(x, y), why)


## Some weeks in: three terraces, houses somebody drew, a garden in flower and small crabs about.
func grand() -> void:
	await begin()
	await quiet_home([])
	for t: String in ["terrace_2", "terrace_3"]:
		if t not in sim.state.home.terraces:
			sim.state.home.terraces.append(t)
			main.home.open_terrace(t)
	company()
	main.ideas_on = false
	sim.state.home.items = []
	rooms([["wall_glazed_longquan+tile", Rect2i(0, -4, 3, 2)], ["wall_glazed_jun+shingle", Rect2i(4, -4, 3, 2)], ["wall_glazed_kashan+tile", Rect2i(3, 0, 3, 2)], ["wall_glazed_nagashi+copper", Rect2i(103, 0, 2, 2)]])
	for a: Array in [["hut", -2, -9], ["lantern", 1, 3], ["bench", 2, 5], ["small_pond", 0, 0], ["lighthouse", 2, -10], ["beehive", 3, -2], ["fire_ring", 4, 3], ["bird_bath", 2, 2], ["windmill", 9, 9]]:
		if main.content.objects.has(a[0]):
			add(a[0], a[1], a[2])
	for p: Array in [["pigface", 0, 5], ["pigface", 1, 5], ["sea_daisy", 0, 4], ["ginger", 0, 3], ["moonflower", 5, 5], ["paper_daisy", 5, 4], ["coral_daisy", 5, 3], ["beach_hibiscus", 0, 2], ["boronia", 2, 0], ["banksia", -2, -6], ["mango", 0, -6], ["tree_fern", 1, -8], ["sky_daisy", 0, -2], ["plum_ginger", 1, -2], ["lagoon_daisy", 2, -2], ["coral_daisy", 4, -2], ["pigface", 5, -2], ["silver_grass", 6, -2], ["coconut", 1, -6], ["blue_glory", 2, -6], ["starfruit", 3, -7]]:
		grow(p[0], p[1], p[2])
	main.home.refresh()
	main.home.show_animals()
	sim.crabs.data.mine = []
	load("res://tests/crab_film.gd").fill(main, ["teacup", "garden", "berry"], ["grown"])
	main.crabs._show_home()
	main.nipper.body.visible = false


func be_at(x: int, y: int, turned := 0.0) -> void:
	main.walker.enter(Vector2i(x, y), main.home.tile_middle, main.open_at_home)
	main.person.rotation.y = turned


func crab_looks_at(to: Vector3) -> void:
	main.travel.busy = true
	main.crab.look_at_point(to, 60.0)


# --- Taking one ---------------------------------------------------------------------------------------------------


## The game's own view, turned and drawn near as a player can with two fingers. VIEWS=t30z80,t60z95 tries others.
func own(name: String, turn: float, zoom: float) -> void:
	no_news()
	var tries := [[name, turn, zoom]]
	if OS.has_environment("VIEWS"):
		tries = Array(OS.get_environment("VIEWS").split(",")).map(func(v: String) -> Array: return [name + "_" + v, v.get_slice("z", 0).trim_prefix("t").to_float(), v.get_slice("z", 1).to_float()])
	for t: Array in tries:
		main.view.turn = deg_to_rad(t[1])
		main.view.zoom = t[2] / 100.0
		main.view.cut()
		crab_looks_at(main.view.global_position)
		await wait(2.5)
		await wait(4.0 if t == tries[0] else 0.0)  # Whatever was being said is over.
		main.hud.hush()
		if main.shore and main.shore.inland:
			main.shore.inland._rain_left = 0.0
		await wait(0.6)
		await keep(t[0])


func keep(name: String) -> void:
	if not OS.has_environment("SMALL"):  # Everything is set up small: only the last frames are drawn large.
		root.size = LARGE
	var was := Engine.time_scale
	Engine.time_scale = 0.05
	for i in 5:
		main.crab._blink = 2.0  # Eyes open.
		if not OS.has_environment("SMALL"):  # A slow computer draws the world coarser, as a slow phone would.
			main.look.stage.size = LARGE
			main.look.stage.msaa_3d = Viewport.MSAA_4X
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)  # Apple refuses a see-through layer.
	picture.save_png(out.path_join(name + ".png"))
	print("KEPT ", name, " ", picture.get_size())
	Engine.time_scale = was
	root.size = Vector2i(390, 844)


## Framed by hand, without the buttons.
func framed(name: String, at: Vector3, from: Vector3, fov: float, each := Callable()) -> void:
	main.hud.visible = false
	var h := Hold.new()
	h.what = func() -> void:
		if each.is_valid():
			each.call()
		main.view.keep_aspect = Camera3D.KEEP_WIDTH
		main.view.global_position = from
		main.view.look_at(at)
		main.view.fov = fov
		main.look._sky.visible = true
	h.process_priority = 100000
	root.add_child(h)
	await keep(name)
	h.queue_free()
	main.hud.visible = true


# --- The pictures -------------------------------------------------------------------------------------------------


func case_crab() -> void:
	await grand()
	light("day")
	be_at(3, 4, 0.4)
	main.set_mode(main.Mode.LOOKING)
	await wait(3.0)
	await own("crab", 60, 64)


func case_village() -> void:
	await grand()
	light("day")
	be_at(3, 3, 0.4)
	await wait(3.0)
	await own("village", 42, 92)


func case_supper() -> void:
	await grand()
	light("dusk")
	var fire: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "fire_ring")[0]
	fire.on = true
	sim.state.home.plants = sim.state.home.plants.filter(func(p: Dictionary) -> bool: return p.tile not in [[5, 3], [5, 4], [5, 5], [0, 3]])
	for p: Array in [["taro", 5, 3], ["sea_spinach", 5, 4], ["taro", 5, 5], ["banana", 0, 3]]:
		grow(p[0], p[1], p[2])
	main.home.refresh()
	sim.state.bag.gifts = {"taro": 3, "sea_spinach": 2, "lilly_pilly": 4}
	sim.state.kitchen.recipes_utc = {"shore_stew": 1.0}
	be_at(4, 4, PI)
	main.cooking._fire = int(fire.uid)
	main.cooking.pot.assign(["taro", "sea_spinach"])
	main.cooking.start()
	main.cooking._left = 90.0
	await wait(4.0)
	await own("supper", 150, 38)


func case_tea() -> void:
	await begin()
	await quiet_home([])
	company()
	main.ideas_on = false
	light("dawn")  # By day the shine beside the wombat's eye looks like a tear.
	for id: String in Named.all():
		for c: Dictionary in Named.chapters(id):
			Named._kept(sim, id).told[c.id] = main.clock.now() - 90000.0
	var table := add("dining_table", 2, 2)
	for each: Array in [[2, 3, 2], [2, 1, 0], [3, 1, 0]]:
		add("dining_chair", each[0], each[1], each[2])
	add("clay_teapot", 5, 3, 0, {"look": {"rings": Pottery.form("teapot"), "glaze": "cobalt"}})
	Tea.put_pot(sim, table, sim.state.home.items[-1])
	for p: Array in [["coast_rosemary", 5, 0], ["ginger", 5, 1], ["pigface", 5, 5], ["sea_daisy", 0, 0], ["beach_hibiscus", 1, 0], ["boronia", 0, 2], ["coral_daisy", 0, 4], ["sky_daisy", 1, 5], ["lagoon_daisy", 3, 5], ["pigface", 0, 5], ["plum_ginger", 3, 0], ["moonflower", 5, 4]]:
		grow(p[0], p[1], p[2])
	main.home.refresh()
	main.tea_guests._tea = main.tea
	if not main.tea.poured.is_connected(main.tea_guests._on_poured):
		main.tea.poured.connect(main.tea_guests._on_poured)
	main.furniture.sets.dining.touch(Meals.chair_at(sim, table, 3), Vector2.ZERO)
	await wait(6.0)
	main.tea.fill(table, [{"id": "ginger", "dry": true}, {"id": "coast_rosemary", "dry": false}])
	await wait(7.0)
	for who: Array in [["kin", str(int(Kin.about(sim)[0].uid)), "Pocket"], ["named", "doris", "Doris"]]:
		main.tea_guests.invite({"kind": who[0], "id": who[1], "name": who[2]})
		await sits(who[1])
	await wait(3.0)
	main.nipper.body.visible = false
	var m: Vector3 = main.home.things[int(table.uid)].global_position + Vector3(0, 0.8, 0)
	await framed("tea", m + Vector3(0, 0.3, 0), m + Vector3(4.6, 2.9, 1.5), 25.0)


func case_knits() -> void:
	await begin()
	await quiet_home([])
	light("day")
	sim.state.kin = {"mine": [], "next_uid": 1, "news": [], "came": true}
	for id: String in ["quokka", "wombat", "little_penguin", "tree_frog"]:
		Kin._new(sim, id, "born", main.clock.now(), {"creature": id, "age": "grown", "name": "Pocket", "met": true, "day": Crabs.day_of(main.clock.now()), "made": {"bowl": {}, "nest": {}}})
	sim.crabs.data.mine = []
	main.crabs._show_home()
	for p: Array in [["pigface", 0, 0], ["sea_daisy", 1, 0], ["boronia", 2, 0], ["sky_daisy", 3, 0], ["coral_daisy", 4, 0], ["ginger", 5, 0], ["lagoon_daisy", 0, 1], ["plum_ginger", 1, 1], ["pigface", 0, 2], ["coral_daisy", 1, 3], ["sea_daisy", 0, 4], ["ginger", 0, 3], ["pigface", 0, 5]]:
		grow(p[0], p[1], p[2])
	main.home.refresh()
	main.home.show_animals()
	main.kin.begin()
	await wait(2.0)
	var worn := [["knit_hat", "knit_jumper"], ["knit_ears", "scarf"], ["knit_bobble", "knit_cowl"], ["knit_flat_cap", "knit_collar"]]
	var dyes := ["pigface", "ginger", "moonflower", "beach_glory"]
	for i in Kin.about(sim).size():
		for g: String in worn[i]:
			Wardrobe.lend_to(sim, int(_knitted(g, dyes, i).uid), Kin.key(Kin.about(sim)[i]))
	for g: String in ["knit_bobble", "knit_patterned"]:
		Wardrobe.wear(sim, int(Wardrobe._add(sim, g, 0.0).uid), 1.0)
	main.dressing.refresh()
	be_at(2, 3, 1.4)
	await wait(8.0)
	main.nipper.body.visible = false
	var ones: Array = main.kin.out.ones
	var base: Vector3 = main.home.to_global(main.home.tile_middle(Vector2i(3, 3)))
	var from := base + Vector3(4.4, 1.7, 0.4)
	var row := func() -> void:  # Side by side for the camera, with the player behind.
		var all: Array = ones.map(func(o: Critters.One) -> Node3D: return o.node)
		for i in all.size():
			all[i].global_position = base + Vector3([0.1, 0.3, 0.75, 0.7][i], 0, [-0.62, 0.62, 0.12, -0.2][i])
			all[i].look_at(all[i].global_position * 2.0 - Vector3(from.x, all[i].global_position.y, from.z), Vector3.UP)
		main.person.global_position = base + Vector3(-0.55, 0, 0.05)
		main.person.rotation.y = atan2(from.x - main.person.global_position.x, from.z - main.person.global_position.z) - (main.person.get_parent() as Node3D).global_rotation.y
	await framed("knits", base + Vector3(-0.2, 0.98, 0.0), from, 24.0, row)


func _knitted(g: String, dyes: Array, i: int) -> Dictionary:
	var it := Wardrobe.find(sim, g, main.clock.now())
	it.runs = [[dyes[i], 24], ["moonflower", 6], [dyes[(i + 1) % 4], 12], ["moonflower", 6], [dyes[i], 40]]
	return it


func case_cup() -> void:
	await grand()
	light("day")
	var cup: Pastime = main.pastimes.named("cup")
	cup.kept().at = "stone"
	cup.kept().scene = "hermit"  # An everyday one: the rare ones are for finding.
	cup.kept().told = true
	cup.begin()
	cup.start()
	await until(func() -> bool: return cup.scene != null and cup.scene.time > 5.0, "somebody is in the cup", 60.0)
	main.hud.hush()
	await wait(1.0)
	main.person.visible = false  # From above there would be a coat and shoes, and no head.
	await keep("cup")


func _to_beach(place: String) -> void:
	await grand()
	light("day")
	sim.state.crab.place = place
	var pose: Array = main.crab_pose()
	main.crab.jump_to(pose[0], pose[1])
	await process_frame
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "down on the beach", 60.0)


func case_river() -> void:
	await _to_beach("river_mouth")
	for id: String in ["wombat", "platypus", "water_dragon", "kookaburra"]:
		Wildlife.meet(sim, id, 0, main.clock.now())
	var k: Pastime = main.pastimes.named("kayak")
	main.walker.enter(k._part().spot("rope") + Vector2i(1, 0), main.shore.at, main.shore.can_walk)
	await until(func() -> bool: return sim.here() == "green_pool", "at the pool")
	for i in 3:
		Named.do(sim, "monty", "rope", 0.0)
	await wait(1.0)
	k.start()
	await wait(1.5)
	k._go_up()
	await until(func() -> bool: return k.stage == k.LANDING, "up there", 60.0)
	await wait(1.6)
	k._push_off()
	await wait(0.5)
	k.boat.put(128.0, River.clear(128.0))
	light("day")
	Engine.time_scale = 1.0
	await until(func() -> bool: return k.stage == k.FALL, "over the edge", 60.0)
	main.hud.hush()
	main.shore.inland._rain_left = 0.0  # So near the camera its drops look like hail.
	await wait(0.3)
	await keep("river")


func case_book() -> void:
	await begin()
	load("res://tests/crab_film.gd").fill(main, ["biscuit", "pebble", "dapple", "reed", "moss", "straw", "barnacle", "bottle", "fernlet", "bell", "ember", "frost", "stargazer"], ["grown"])
	await wait(9.0)  # The game's name, behind the page, has gone by then.
	main.crabs.open_book("kinds")
	await wait(3.0)
	await keep("book")


## The town at the top of the hill, on the way in.
func case_town() -> void:
	await _to_beach("washing_cove")
	sim.mark_seen(Hill.TAKEN)
	sim.state.places.washing_cove.visits = maxi(1, int(sim.state.places.washing_cove.visits))
	for one: Shore in main.shore.parts():
		if one.place == "hill_town":
			main.walker.enter(one._origin + Vector2i(9, 11), main.shore.at, main.shore.can_walk)
	await until(func() -> bool: return sim.here() == "hill_town", "in the town")
	await wait(6.0)
	main.person.rotation.y = 0.5
	await own("town", 25, 75)


## By the stove in the evening.
func case_indoors() -> void:
	await begin()
	await quiet_home([["cottage", 1, 1]])
	company()
	light("dusk")
	await go_in("cottage")
	main.rooms.dress(1)
	var r := Content.rect_of(main.rooms.room.level).position
	furnish([["stove", r.x + 1, r.y], ["round_rug", r.x + 2, r.y + 2], ["armchair", r.x + 3, r.y], ["floor_cushion", r.x + 1, r.y + 2], ["canopy_bed", r.x + 4, r.y], ["floor_lamp", r.x, r.y + 1], ["bookcase", r.x + 2, r.y]])
	sim.switch(thing("stove"))
	main.home.refresh()
	await until(func() -> bool:
		main.housemates._next = 0.0
		return mates().size() >= 1, "company indoors", 25.0)
	InsideView.off = false  # Most tests look at a room from further off. Players see it like this.
	for spot: String in OS.get_environment("SPOTS").split(",") if OS.has_environment("SPOTS") else PackedStringArray(["2x3x155"]):
		var at := spot.split("x")
		main.walker.enter(r + Vector2i(int(at[0]), int(at[1])), main.home.tile_middle, main.open_at_home)
		main.person.rotation.y = deg_to_rad(float(at[2]))
		main.inside.begin()
		main.view.cut()
		no_news()
		main.hud.hush()
		for i in 240:
			main.person.rotation.y = deg_to_rad(float(at[2]))
			await process_frame
		await keep("indoors" if not OS.has_environment("SPOTS") else "indoors_" + spot)


func case_pool() -> void:
	await _to_beach("river_mouth")
	main.walker.enter(Vector2i(6, -4), main.shore.at, main.shore.can_walk)
	await until(func() -> bool: return sim.here() == "green_pool", "at the pool")
	await wait(6.0)
	await own("pool", 0, 80)


## Keeps the home for store_visit.gd.
func case_write() -> void:
	await grand()
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id not in ["bench", "guest_book"])
	sim.state.home.plants = sim.state.home.plants.filter(func(p: Dictionary) -> bool: return p.tile != [1, 5])
	FileAccess.open(out.path_join("home.json"), FileAccess.WRITE).store_string(SaveFile.encode(sim.state))
