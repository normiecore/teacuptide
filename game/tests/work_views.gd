extends "res://tests/home_base.gd"
## Pictures of the closer view of everything that is worked at or looked into at home, wherever it stands and whichever side
## the player comes from. One line and one picture for each.
##   xvfb-run -a -s "-screen 0 390x844x24" godot --path game --rendering-driver vulkan --rendering-method mobile
##     --audio-driver Dummy --resolution 390x844 --fixed-fps 30 -s res://tests/work_views.gd -- OUT SCENE[,SCENE] [WHAT,WHAT]
## SCENE is open, walled (a house close to one side of it and high plants on the others) or room (indoors).

const WHAT := ["make", "find", "flowers", "plate", "wheel", "loom", "knit", "wash", "shelf", "cabinet", "table", "tiles", "chest"]
const STANDS := {"make": "workbench", "find": "workbench", "flowers": "workbench", "plate": "workbench", "wheel": "potters_wheel", "loom": "loom", "knit": "knitting_basket", "wash": "bath_tub",
	"shelf": "keepsake_shelf", "cabinet": "cabinet", "table": "table", "tiles": "tiled_table", "chest": "captains_chest"}

var scene := ""


func play() -> void:
	var args := OS.get_cmdline_user_args()
	var wanted: PackedStringArray = args[2].split(",") if args.size() > 2 else PackedStringArray(WHAT)
	RenderingServer.render_loop_enabled = false  # Only what is kept is drawn.
	ready_up()
	for s: String in args[1].split(","):
		scene = s
		for what: String in wanted:
			for side: int in ([0] if what in ["knit"] else [0, 1]):
				lay_out(what)
				await one(what, side)


## Everything there is to work with.
func ready_up() -> void:
	main.light_override = "day"
	Unfold.met_alone(sim, SeaFinds.PART, main.clock.now())
	sim.state.unfold.known.flowers = {"t": main.clock.now()}
	sim.state.unfold.known.clay = {"t": main.clock.now()}
	sim.state.bag.keepsakes = ["k_key", "k_button", "k_glass_float"]


func lay_out(what: String) -> void:
	sim.state.bag.materials = {"driftwood": 400, "stone": 400, "fibre": 400, "clay": 400, "planks": 200, "bricks": 200, "wax": 9, "reeds": 20, "bark": 9}
	sim.state.home.items = []
	sim.state.home.plants = []
	House.forget()
	put(STANDS[what], Vector2i(2, 2))
	if what in ["find"]:
		SeaFinds.of(sim).lump = {"id": "washed_bottle", "n": 0, "in": "bag", "rubbed": "0".repeat(SeaFinds.ACROSS * SeaFinds.DOWN), "look": {}}
	else:
		SeaFinds.of(sim).lump = null
	if scene == "walled":
		for x in range(1, 5):
			for y in [4, 5]:
				var why := Groundwork.change(sim, "wall_lime+tile", Vector2i(x, y), main.clock.now() - 9000.0)
				check(why == "", "a wall at %d,%d: %s" % [x, y, why])
		for x in range(0, 5):
			plant(["tree_fern", "banksia", "taro", "banksia", "tree_fern"][x], Vector2i(x, 0))
		put("folding_screen", Vector2i(0, 2), 1)
		plant("banksia", Vector2i(5, 2))
	main.home.refresh()


func one(what: String, side: int) -> void:
	var it := thing(STANDS[what])
	var at: Vector3 = main.home.things[int(it.uid)].global_position
	var stand := main.free_tile_near(Vector2i(2, 3 if side == 0 else 1)) as Vector2i
	main.walker.enter(stand, main.home.tile_middle, main.open_at_home)
	main.view.recentre()
	main.view.cut()
	await wait(0.6)
	begin(what, it)
	await wait(5.0)
	var called := "%s_%s_%d" % [scene, what, side]
	print("WORK %s from %s, seen %d degrees off where they are, %.1f m away" % [called, stand, off(at), main.view.global_position.distance_to(at)])
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [pictures, called], 0.88)
	var world: RID = main.look.stage.get_viewport_rid()
	var drawn := []
	for type: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		drawn.append(RenderingServer.viewport_get_render_info(world, type, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
	print("DRAWN %s %d of the world, %d for shadows, %d with the page over it, %d triangles" % [called, drawn[0], drawn[1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	RenderingServer.render_loop_enabled = false
	await end()


func off(at: Vector3) -> int:
	var a: Vector3 = main.view.global_position - at
	var b: Vector3 = main.person.global_position - at
	return roundi(rad_to_deg(absf(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z)))))


func begin(what: String, it: Dictionary) -> void:
	var craft: Node = main.furniture.sets.craft
	match what:
		"flowers":
			craft.flowers.open(it)
		"plate":
			craft.touch(it, Vector2.ZERO)
			await until(func() -> bool: return craft.picking != null, "the bench opens")
			craft._to_job("plate")
		"make", "find":
			craft.touch(it, Vector2.ZERO)
			await until(func() -> bool: return craft.picking != null or craft.cleaning != null, "the bench opens")
			if craft.picking:
				craft._to_job("feeder" if what == "make" else "find")
		"wheel", "loom":
			craft.touch(it, Vector2.ZERO)
		"knit":
			main.pastimes.named("knitting").sit_down(it)
		"wash":
			var suds: Pastime = main.pastimes.named("suds")
			suds.prepare(it, sim.state.wardrobe.items.slice(0, 2).map(func(g: Dictionary) -> int: return int(g.uid)))
			main.pastimes.start(suds)
		"tiles":
			main.furniture.sets.inlay.lay_pattern(it)
		_:
			main.shelf.open(it)


func end() -> void:
	var craft: Node = main.furniture.sets.craft
	if main.pastimes.is_on():
		main.pastimes.leave()
	if craft.potting:
		craft._leave()
	if craft.picking or craft.making or craft.cleaning:
		craft._leave_bench()
	if craft.flowers.page:
		craft.flowers.leave()
	if main.furniture.sets.has("inlay"):
		main.furniture.sets.inlay._stop()
	main.hud.cloth.open = false
	main.hud.close()
	main.walker.stop()
	await wait(2.0)
