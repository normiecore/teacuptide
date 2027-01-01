extends "res://tests/garden_cost.gd"
## What a grown crab costs to draw (core/grown.gd), and pictures of it.
##   grown_cost.gd OUT [clean] [shell2] [shell3] [open3] [open4] [open5] [empty] [bare] [budget] [large] [both] [hillside] [split] [pictures] [who] [VIEW...]
## "open4" opens only the first four terraces, and all eight are open without it.
## "shell3" is the home on that shell (core/shell.gd), with its own ground lived on too.
## "large" puts everything that is built in stages there too, whole, in place of what stood where it goes.
## The old ground is as in garden_cost.gd with "tall": every square laid and planted, and two houses. The new ground is what
## somebody would make of it: a house, beds, paths, somewhere to sit, trees and open lawn.

const VIEWS := {  # Where the player stands, turn, zoom, and the scene.
	"home": [Vector2i(2, 4), 0.0, 1.0, "home"],
	"home_far": [Vector2i(2, 4), 0.0, 1.7, "home"],
	"new_left": [Vector2i(-3, -8), 0.35, 0.6, "home"],
	"new_back": [Vector2i(2, -12), 0.0, 0.8, "home"],
	"meadow": [Vector2i(4, -18), 0.2, 0.8, "home"],
	"near": [Vector2i(3, -2), 5.03, 0.34, "home"],
	"close": [Vector2i(4, 3), 0.25, 0.42, "home"],
	"close_new": [Vector2i(-4, -8), 0.5, 0.42, "home"],
	"over_back": [Vector2i(3, -13), PI, 1.0, "home"],
	"widest": [Vector2i(4, 3), -0.9, 1.7, "home"],
	"side": [Vector2i(2, 4), 1.2, 1.7, "home"],
	"other_side": [Vector2i(2, 4), -0.9, 1.7, "home"],
	"crab": [Vector2i(2, 4), 0.0, 1.0, "crab"],
	"look": [Vector2i(2, 4), 0.0, 1.0, "look"],
	"whole_left": [Vector2i(4, -2), 0.0, 1.0, {"yaw": -1.05, "pitch": 0.30, "distance": 74.0, "fov": 40.0, "lift": 0.0}],
	"whole": [Vector2i(3, -8), 0.0, 1.0, {"yaw": -0.62, "pitch": 0.36, "distance": 108.0, "fov": 40.0, "lift": -5.0}, 1.0],
	"whole_right": [Vector2i(4, -2), 0.0, 1.0, {"yaw": 0.85, "pitch": 0.34, "distance": 74.0, "fov": 40.0, "lift": 0.0}],
	"plan": [Vector2i(3, -8), 0.0, 1.0, {"yaw": 0.45, "pitch": 0.62, "distance": 62.0, "fov": 40.0, "lift": -3.0}],  # As the shells were drawn when they were planned.
	"above": [Vector2i(3, -8), 0.0, 1.0, {"yaw": 0.0, "pitch": 1.25, "distance": 56.0, "fov": 40.0, "lift": -3.0}],
	"behind": [Vector2i(0, -20), 0.0, 1.0, {"yaw": 2.6, "pitch": 0.30, "distance": 90.0, "fov": 40.0, "lift": -2.0}],
	"hills": [Vector2i(1, -21), 0.35, 0.9, "home"],
	"hills_far": [Vector2i(1, -21), 0.0, 1.7, "home"],
	"over": [Vector2i(3, -6), 0.0, 1.0, {"yaw": 0.75, "pitch": 0.55, "distance": 82.0, "fov": 40.0, "lift": -3.0}],
	"whole_above": [Vector2i(4, -2), 0.0, 1.0, {"yaw": -0.3, "pitch": 0.95, "distance": 74.0, "fov": 40.0, "lift": 0.0}],
}
## Letters on the ground of each new terrace, a row for each row of tiles, the back one first.
## h house, b bed with something growing, t tree, p path, f fence, s seat, l lamp, w pond, k table, . lawn.
const PLANS := {
	"terrace_4": ["ftb.tb..btbf", ".b.b.pl.bhhh", "s..k.p...hhh", ".b.b.ppppphh"],
	"terrace_5": ["tb.bt", "b...b", "pppp.", "bs.p.", "bb.pb", "tl.pb"],
	"terrace_6": ["bt.bt", ".hhhb", ".hhhb", "pp..b", ".p.bb", "bpl.t"],
	"terrace_7": ["p..b", "p.bb", "ps.t", "pw.b", "plbb", "bbtb"],
	"terrace_8": ["b..pb", "bk.pb", "bs.p.", "tblpb"],
	"terrace_9": ["tb.b", "b..b", ".s.b", "p.bt"],
	"terrace_10": ["bt.t", "b..b", "b.s.", "tb.p"],
	"hill_1": ["tb..p.bb..t", "b...plbb.b.", "..k.p....s.", "tb..p.bb..b"],
	"hill_2": ["t.bbp..t", "..bbp.hh", "b...pphh", "b.s.p.hh", "..k.pl.b", "tb..p.bt"],
	"hill_6": ["bb.t", "b..b", "p.s.", "p..b", "pl.b", "p..t", "p.k.", "p..b", "b..b", "tb.t"],
	"hill_8": ["t.bb", "b..b", ".hhp", ".hhp", "b.lp", "b..p", ".s.p", "b..p", "bb..", "t.bt"],
	"hill_3": ["t.b.t", "b..sb", "..pl.", "tb..p"],
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var open := 8
	for n in range(3, 8):
		if "open%d" % n in args:
			open = n
	var main: Node = await _open(open - 3, "empty" in args)
	if "bare" in args:  # Nothing on it but grass.
		main.sim.state.home.items = []
		main.sim.state.home.plants = []
	for n in range(2, 7):
		if "shell%d" % n in args:
			Moving._across(main.sim, main.clock.now(), n)
			main._build_home()
			for id: String in Shell.heights(main.sim.state):
				if id in PLANS and id not in Grown.GROUND:
					_live_in(main, id)
	if "large" in args:
		_large(main)
	if "hillside" in args:  # No steps between the gardens (core/slope.gd).
		main.sim.state.shell.slopes = {"all": "one"}
	main.home.refresh()
	main.home.join_now()
	for i in 60:
		await process_frame
	for i in 2:  # The first look at anything still settles.
		await _see(main, VIEWS.home, false)
		for k in 20:
			await process_frame
	if "moving" in args:
		await _moving(main, args)
		quit()
		return
	for name: String in VIEWS:
		if args.size() > 1 and VIEWS.keys().any(func(v: String) -> bool: return v in args) and name not in args:
			continue
		var v: Array = VIEWS[name]
		if main.sim.terrace_of(v[0]) == "":
			if name not in ["plan", "above"]:
				continue
			v = v.duplicate()  # The whole shell is looked at, so any square near there will do.
			v[0] = main.free_tile_near(v[0])
		await _see(main, v, "budget" in args)
		main.process_mode = Node.PROCESS_MODE_DISABLED  # Or something at home moves, and is drawn by itself.
		var c := await _cost()
		print("VIEW %-10s %4d %7d  off: %.1f" % [name, c.y, c.x, main.look.stage.mesh_lod_threshold])
		if "debug" in args:
			for at: Variant in main.home._batch._groups:
				var g: Dictionary = main.home._batch._groups[at]
				print("VIEW group ", at, " done ", g.done, " shown ", g.piece.visible, " mesh ", g.piece.mesh != null, " parts ", g.parts.size(), " ", g.piece.mesh.surface_get_array_index_len(0) / 3 if g.piece.mesh and g.piece.mesh.get_surface_count() > 0 else -1)
			for plant: Dictionary in main.sim.state.home.plants:
				if Sim.tile_of(plant).y in [4, 5]:
					var n: Node3D = main.home.things[int(plant.uid)]
					print("VIEW plant ", plant.id, plant.tile, " stage ", plant.stage, " in ", main.home._batch._in.get(int(plant.uid)), " vis ", n.visible, " layers ", n.get_children().map(func(c: Node) -> Variant: return c.get("layers")))
		if "passes" in args:
			await _passes(main)
		if "split" in args:
			await _split(main, name, c)
		if "both" in args:  # And again with the budget on.
			main.process_mode = Node.PROCESS_MODE_INHERIT
			await _see(main, v, true)
			main.process_mode = Node.PROCESS_MODE_DISABLED
			c = await _cost()
			print("VIEW %-10s %4d %7d  off: %.1f  with the budget on" % [name, c.y, c.x, main.look.stage.mesh_lod_threshold])
			if "pictures" in args:
				root.get_texture().get_image().save_png("%s/%d_%s_budget.png" % [args[0], open, name])
		if "pictures" in args:
			if "clean" in args:  # Nothing over the view.
				main.hud.visible = false
				await _cost()
			root.get_texture().get_image().save_png("%s/%d_%s.png" % [args[0], open, name])
		if "who" in args:
			await _who(main)
		main.process_mode = Node.PROCESS_MODE_INHERIT
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	quit()


## The game with a full garden, and so many of the new terraces open and lived on.
func _open(new: int, empty := false) -> Node:
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://places.json")
	main.save_file.write(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json")))
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await _set_up(main, "full_day")
	lay_all(main)
	var now: float = main.clock.now() - 9000.0
	_plenty(main.sim)
	var glazed := "large" in OS.get_cmdline_user_args()
	for room: Array in [[Rect2i(0, 0, 3, 2), "wall_glazed_jun+tile" if glazed else "wall_stone+tile"], [Rect2i(1, -4, 3, 2), "wall_glazed_kashan+shingle" if glazed else "wall_timber+shingle"], [Rect2i(100, 0, 2, 2), "wall_lime+shell"], [Rect2i(102, 0, 1, 2), "wall_open"], [Rect2i(101, -4, 3, 2), "wall_reed+thatch"]]:
		for x in range(room[0].position.x, room[0].end.x):
			for y in range(room[0].position.y, room[0].end.y):
				Groundwork.change(main.sim, room[1], Vector2i(x, y), now)
	main.sim.state.home.terraces = main.sim.state.home.terraces.filter(func(id: String) -> bool: return id not in Grown.GROUND)
	main._build_home()
	for id: String in Grown.GROUND.slice(0, new):
		if id not in main.sim.state.home.terraces:
			main.sim.state.home.terraces.append(id)
			main.home.open_terrace(id)
		if not empty:
			_live_in(main, id)
	var tiles := 0
	for id: String in main.sim.state.home.terraces:
		tiles += main.sim.tiles_of(id).size()
	print("OPEN %d: %d squares, %d things, %d plants" % [new + 3, tiles, main.sim.state.home.items.size(), main.sim.state.home.plants.size()])
	return main


## Where the most room for it is made by taking the least away.
func _large(main: Node) -> void:
	var sim: Sim = main.sim
	var now: float = main.clock.now() - 9000.0
	var stand := {}
	for id: String in ["cottage"] + sim.content.objects.keys().filter(func(o: String) -> bool: return Stages.has(sim.content, o)):
		if stand.has(id):
			continue
		var best: Array = []
		for level: String in sim.state.home.terraces:
			for tile: Vector2i in sim.tiles_of(level):
				var cells := sim.cells(id, tile, 0)
				if cells.any(func(t: Vector2i) -> bool: return sim.terrace_of(t) != level or stand.values().any(func(on: Array) -> bool: return t in on)):
					continue
				var less: int = sim.state.home.items.filter(func(item: Dictionary) -> bool: return item.has("tile") and Sim.tile_of(item) in cells).size()
				if (best.is_empty() or less < best[0]) and MakeSpace.would_fit(sim, id, tile, 0):
					best = [less, tile, cells]
		if best.is_empty():
			print("LARGE no ground for ", id)
			continue
		MakeSpace.clear(sim, id, best[1], 0, now)
		sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null, "built": Stages.of(sim.content, id).size()})
		var thing: Dictionary = sim.place_stored(id, best[1], 0, now)
		print("LARGE %s at %s: %s" % [id, best[1], "stands" if not thing.is_empty() else "NOT"])
		stand[id] = best[2]
	main._build_home()


func _plenty(sim: Sim) -> void:
	sim.state.bag.materials = {"driftwood": 9999, "stone": 9999, "fibre": 9999, "shells": 9999, "clay": 9999, "glass": 9999, "copper": 9999, "bricks": 9999, "planks": 9999}


## The view draws back from close by until all of home is in it, in two seconds, and rests. What each picture costs meanwhile.
func _moving(main: Node, args: PackedStringArray) -> void:
	Melt.off = "hard" in args
	await _see(main, VIEWS.close, true)
	main.look.budget._wait = 0
	var over := 0
	var most := Vector2i.ZERO
	for i in 180:
		var k := smoothstep(0.0, 60.0, i)
		main.view.zoom = lerpf(0.42, 1.7, k)
		main.view.turn = lerpf(0.25, -0.9, k)
		if Melt.off:
			main.look.budget.now = Budget.STEPS[main.look.budget.at]
		await process_frame
		var c := await _cost()
		most = Vector2i(maxi(most.x, c.x), maxi(most.y, c.y))
		over += int(c.x > 260000 or c.y > 180)
		if i % 6 == 0 or c.x > 255000:
			print("MOVE %3d %4d %7d  dial %.1f to %.1f  melting %d" % [i, c.y, c.x, main.look.stage.mesh_lod_threshold, main.look.budget.goal(), Melt.drawn])
	if "who" in args:
		await _who(main)
	print("MOVE most %d draws, %d triangles, over in %d of 180 pictures" % [most.y, most.x, over])


func _see(main: Node, v: Array, budget: bool) -> void:
	main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	main.walker.enter(v[0], main.home.tile_middle, main.open_at_home)
	main.hud.hush()
	main._close_for = 0.0
	main.set_mode(main.Mode.HOME)
	main.view.recentre()
	main.view.shot = v[3] if v[3] is String else "framed"
	main.view.framed = {} if v[3] is String else v[3]
	main.view.turn = v[1]
	main.view.zoom = v[2]
	if v.size() > 4:  # So many metres further back along the shell.
		main.view.slide = main.home.global_basis.z.normalized() * -v[4]
	main.view.cut()
	await process_frame
	main.view.shot = v[3] if v[3] is String else "framed"
	main.view.framed = {} if v[3] is String else v[3]
	main.view.cut()
	main.home.join_now()
	main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	main.look.budget.at = 0
	main.look.budget.now = 1.0
	main.look.budget._wait = 0 if budget else 100000
	for k in 150 if budget else 3:
		await process_frame
		if main.look.budget._wait < -4:
			break
	for k in 20:
		var batch: Batch = main.home._batch
		if batch.is_joined():
			break
		main.home.join_now()
		await process_frame
	main.process_mode = Node.PROCESS_MODE_DISABLED  # Or something at home moves again, and its patch is drawn in pieces.
	main.home.join_now()
	main.home._batch.settle()
	main.process_mode = Node.PROCESS_MODE_INHERIT


## What the picture costs without the things at home, without its ground as well, and without the shell.
func _split(main: Node, name: String, whole: Vector2i) -> void:
	main.process_mode = Node.PROCESS_MODE_DISABLED
	whole = await _cost()
	var ground := []
	var things: Array = [main.home.houses]
	for at: Variant in main.home._batch._groups:
		(things if at is Vector2i else ground).append_array([main.home._batch._groups[at].piece, main.home._batch._groups[at].shade])
	ground.append_array(main.home._crusts.values())
	var out := []
	var was := main.crab._body.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and n != main.crab._face) as Array
	for set_: Array in [["ground", ground], ["shell", was], ["things and houses", things]]:
		var seen: Array = set_[1].filter(func(n: Node3D) -> bool: return n.visible)
		for node: Node3D in seen:
			node.visible = false
		var less := whole - await _cost()
		for node: Node3D in seen:
			node.visible = true
		out.append("%s %d %d" % [set_[0], less.y, less.x])
	print("SPLIT %-10s %d %d = " % [name, whole.y, whole.x], ", ".join(out))
	main.process_mode = Node.PROCESS_MODE_INHERIT


## Makes something of a new terrace, as its plan says.
func _live_in(main: Node, id: String) -> void:
	var sim: Sim = main.sim
	var now: float = main.clock.now() - 4000000.0
	var r: Rect2i = Content.TERRACE_RECTS[id]
	var beds := ["taro", "pigface", "sea_spinach", "moonflower"]
	var flowers: Array = sim.content.plants.keys().filter(func(k: String) -> bool: return "tree" not in sim.content.plants[k].get("tags", []))
	var trees: Array = sim.content.plants.keys().filter(func(k: String) -> bool: return "tree" in sim.content.plants[k].get("tags", []))
	flowers.sort()
	trees.sort()
	for y in r.size.y:
		for x in r.size.x:
			var tile := r.position + Vector2i(x, y)
			var what: String = PLANS[id][y][x]
			var at := x * 3 + y * 5 + hash(id) % 7
			match what:
				"h":
					var said := Groundwork.change(sim, {"terrace_4": "wall_lime+tile", "terrace_6": "wall_stone+shingle"}.get(id, "wall_timber+thatch"), tile, now)
					if said not in ["", "same"]:
						print("no room for a house: ", said, tile)
				"b", "t":
					if what == "b":
						Groundwork.change(sim, "soil", tile, now)
					var kind: String = trees[at % trees.size()] if what == "t" else flowers[(x / 2 + y / 2 + hash(id) % 5) % flowers.size()]
					sim.state.bag.seeds[kind] = 1
					sim.plant_seed(kind, tile, now)
				"p":
					Groundwork.change(sim, "stone", tile, now)
				"w":
					Groundwork.change(sim, "water", tile, now)
				"f", "s", "l", "k":
					var thing: String = {"f": "picket_fence", "s": "rocking_chair", "l": "stone_lantern", "k": "table"}[what]
					sim.state.bag.stored_items.append({"id": thing, "from_place": "long_sand", "skin": null})
					if sim.place_stored(thing, tile, 0, now).is_empty():
						print("no room for ", thing, tile)
	sim.tick(main.clock.now())


## Which picture the draws belong to, and whether to it or to its shadows.
func _passes(main: Node) -> void:
	for k in 4:
		await _cost()
		var out := []
		for view: Viewport in [root, main.look.stage]:
			for type: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS]:
				out.append("%d/%d" % [RenderingServer.viewport_get_render_info(view.get_viewport_rid(), type, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(view.get_viewport_rid(), type, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)])
		print("VIEW passes: screen seen %s shadow %s flat %s, world seen %s shadow %s flat %s" % out)
