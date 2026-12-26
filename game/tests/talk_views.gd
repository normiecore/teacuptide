extends "res://tests/faults.gd"
## Everybody who speaks, at every spot where they may stand, with the player on three sides of them and the view turned three ways: how the closer view
## sees them. One line for each, and a picture.
##   ... -s res://tests/talk_views.gd -- FOLDER PLACE[,PLACE...] [WHO,WHO]
## PLACE is home, ice, or a beach, which brings the places behind it. ZOOM=1 is for the view that flies.
## Each line: VIEW name, degrees they look past the view, percent of them that can be seen, percent of the upper two thirds of
## the picture that something nearer than them fills, degrees the view turned, and whether the player is in the picture.

const LINE := "I knew a rock once that was better company than some."
const SIDES := 3
## Who else stands where, besides what the scripts in world/neighbours say for the hour: {place: {id: [where]}}.
const Norris := preload("res://world/neighbours/norris.gd")
const Keith := preload("res://world/neighbours/keith.gd")
const Sid := preload("res://world/neighbours/sid.gd")
const Quokkas := preload("res://world/neighbours/quokkas.gd")
const Doris := preload("res://world/neighbours/doris.gd")

var out := ""
var who := PackedStringArray()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	who = args[2].split(",") if args.size() > 2 else PackedStringArray()
	OS.add_logger(ear)
	seed(7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.max_fps = 0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	main.save_file.erase()
	root.add_child(main)
	sim = main.sim
	while main.mode == main.Mode.LOADING:
		await process_frame
	RenderingServer.render_loop_enabled = false  # Only what is kept is drawn. See drawn().
	await until(func() -> bool: return main.mode == main.Mode.WAKING, "the game opens")
	for place: String in args[1].split(","):
		match place:
			"home":
				await at_home()
			"ice":
				await everything_open(Berg.STOP)
				Berg.arrive(sim, main.clock.now(), Berg.STOP)
				main.chill.place()
				await wait(2.0)
				await named_ones(Berg.STOP, {"ingrid": [Iceberg.INGRID], "norris": [Iceberg.BESIDE_INGRID, Iceberg.at(Iceberg.CHAIR) + Vector3(0, Iceberg.SEAT, 0.03)]}, "ice")
			_:
				await everything_open(place)
				await people(place)
				for part: Shore in main.shore.parts():
					await named_ones(part.place, stands(part.place))
	for f in failures:
		printerr("FAILED: " + f)
	for line in ear.all():
		printerr("ERROR: " + line)
	quit()


func stands(place: String) -> Dictionary:
	var o: Vector2i = Shore.ORIGIN.get(place, Vector2i.ZERO)
	var it := {}
	match place:
		"long_sand":
			it = {"doris": [Doris.SANDS], "agnes": [Strand.NEST_TILE]}
		"river_mouth":
			it = {"sid": [Strand.POST, Vector3(Strand.ROW.x, main.shore.floor_at(Strand.ROW.x, Strand.ROW.z - Sid.BEHIND), Strand.ROW.z - Sid.BEHIND)], "keith": Keith.PLACES}
		"green_pool":
			it = {"walter": [PoolDays.IN_WATER], "pearl": [PoolDays.ON_EDGE], "button": [PoolDays.UNDER_FIG, PoolDays.FROM_THERE, PoolDays.IN_BED, PoolDays.OTHER_EDGE]}
		"sounding_caves":
			it = {"norris": [Norris.BURROW, Norris.POST, Norris.BY_INES], "walter": [PearlPlace.STAND + Vector2i(-1, 0)], "pearl": [PearlPlace.SEAT]}
		"washing_cove":
			it = {"sid": [Strand.STEP_TILE, Sid.JETTY], "norris": [Norris.BESIDE_WREN, Norris.NEARLY]}
		"dunes":
			for id: String in Quokkas.DAYS:
				it[id] = Quokkas.DAYS[id].values().map(func(d: Array) -> Vector2i: return d[0] + o)
		"middle":
			it = {"doris": [Doris._in("middle", Shore.SPOTS.middle.doris)]}
		"burrows":
			it = {"doris": Doris.ROOMS.values().map(func(d: Array) -> Vector2i: return d[0] + o) + Doris.BESIDE.map(func(t: Vector2i) -> Vector2i: return t + o), "sid": [Doris._in("burrows", Shore.SPOTS.burrows.ninth)]}
	for light: String in ["dawn", "day", "dusk", "night"]:  # And wherever this home has them.
		for s: GDScript in Whereabouts.HERE:
			var now: Dictionary = s.here(sim, place, light)
			for id: String in now:
				var all: Array = it.get_or_add(id, [])
				if not all.any(func(a: Variant) -> bool: return is_same(a, now[id].at)):
					it[id] = all + [now[id].at]
	return it


func named_ones(place: String, all: Dictionary, called := "") -> void:
	var spots: NeighbourSpots = main.whereabouts.spots.get(place)
	if spots == null:
		print("nobody can stand in ", place)
		return
	for id: String in all:
		if not wanted(id):
			continue
		for i: int in all[id].size():
			var at: Variant = all[id][i]
			for side in SIDES:
				for other: String in spots.ones.keys():  # Two of them never stand on one spot.
					spots.ones[other].node.visible = other == id
				var one := spots.put(id, at, 0.4)
				one.manner = "talks"
				await stand_by(one.node, side)
				main.neighbours.answers[id] = [LINE]
				if main.whereabouts.talk(id):
					await look("%s_%s%d_%d" % [called if called else place, id, i, side], one.node)
				else:
					print("not a word from ", id)
		if not all[id].is_empty():
			spots.take_away(id)
	main.whereabouts.begin()


func people(place: String) -> void:
	for id: String in Folk.people():
		var a := Folk.about(id)
		if not wanted(id) or not (a.get("at", "") == place or place in a.get("roams", []) or place == "river_mouth" and a.get("at", "") == "green_pool" or place == "washing_cove" and Passers.HOME.has(id)):
			continue
		if a.get("at", "") != place:
			Folk.of(sim).about[place] = [id]
			Passers.life(main.shore, sim)
			await wait(0.2)
		var p: Variant = main.shore.people.get(id)
		if not is_instance_valid(p):
			print("%s is not in %s" % [id, place])
			continue
		for side in SIDES:
			await stand_by(p, side)
			var to: Vector3 = main.person.position - p.position
			p.rotation.y = atan2(to.x, to.z)
			main.islanders.talks_to(id, p, Folk.name_of(id, sim), [LINE], func() -> void: pass)
			await look("%s_%s_%d" % [place, id, side], p)


func at_home() -> void:
	for full: bool in ([true] if OS.has_environment("FULL") else [false, true]):
		await open_home(Homes.full(main.content) if full else {})
		if not full:
			main.save_file.erase()
			(load("res://tests/shot.gd") as Script).furnish(main)
			main.set_mode(main.Mode.HOME)
			main.home.refresh()
			main.home.show_animals()
		main.light_override = "day"
		main.ideas_on = false
		await wait(2.0)
		var kind := "full" if full else "home"
		var bartle: PersonModel = FolkModels.make(main.look, "bartle")
		main.home.add_child(bartle)
		bartle.position = Islanders.SEATS[0]
		bartle.action = "edge"
		var all := {"nipper": main.nipper.body, "bartle": bartle}
		for called: String in ["penguin", "gull"]:
			if main.home.animals.has(called) and main.home.animals[called].visible:
				all[called] = main.home.animals[called].get_child(0)
		for id: String in all:
			for side in SIDES:
				if wanted(id):
					await stand_by(all[id], side)
					while id == "nipper" and not main.nipper._path.is_empty():  # He comes along.
						await wait(0.2)
					main.close.talk(all[id], id, [LINE])
					await look("%s_%s_%d" % [kind, id, side], all[id])
		var spots: NeighbourSpots = main.whereabouts.spots.home
		var here := {}
		for i in 2:
			here[["walter", "pearl"][i]] = [PoolDays._at_home(sim, i, []).get("at")]
		await named_ones("home", here, kind)
		main.home.bring_crablets()
		await wait(1.0)
		var line: Crablets = main.residents.line()
		if line and wanted("pim"):
			for id: String in Residents.LINE:
				await stand_by(line.one(id), 0)
				main.residents._say(id, [LINE], func() -> void: pass)
				await look("%s_%s_0" % [kind, id], line.one(id))


func wanted(id: String) -> bool:
	return who.is_empty() or id in who


## The player comes up to them from another side each time, and stops as far off as they do in the game.
func stand_by(node: Node3D, side: int) -> void:
	main.hud.hush()
	while main.hud.is_open():
		main.hud.close()
		await wait(0.2)
	main.close.finish()
	if not is_instance_valid(node):  # At home they can be put up afresh meanwhile.
		return
	main.nipper._queue.clear()
	main.view.recentre()
	var inside: Node3D = main.shore if main.shore else main.home
	var at := inside.to_local(node.global_position)
	var middle: Callable = main.shore.at if main.shore else main.home.tile_middle
	var open: Callable = main.shore.can_walk if main.shore else main.open_at_home
	var foot: Vector2i = Shore.tile_under(at.x, at.z) if main.shore else main.free_tile_near(Vector2i(2, 2))
	var best := foot
	var least := INF
	for x in range(-12, 13):
		for y in range(-12, 13):
			var t := foot + Vector2i(x, y)
			if not open.call(t):
				continue
			var p: Vector3 = middle.call(t)
			var off := Vector2(p.x - at.x, p.z - at.z)
			var cost := 2.0 * absf(off.length() - 2.2) + absf(wrapf(off.angle_to(Vector2.DOWN.rotated(side * TAU / SIDES)), -PI, PI))
			if cost < least:
				least = cost
				best = t
	main.walker.enter(best, middle, open)
	await wait(0.3)
	main.view.turn = wrapf(side * TAU / SIDES, -PI, PI)  # And has turned the view as well.
	main.view.cut()
	await wait(0.3)


func look(called: String, node: Node3D) -> void:
	var was: float = main.view.global_rotation.y
	await wait(1.9)
	if not main.close.has_view():
		printerr("VIEW %s has no view of its own" % called)
		return
	Engine.time_scale = 0.0
	var plain := await drawn()
	plain.save_jpg("%s/%s.jpg" % [out, called], 0.9)
	main.hud.visible = false
	var parts := [node] + node.find_children("*", "MeshInstance3D", true, false)
	plain = await drawn()
	var near: float = main.view.near
	var middle: Vector3 = node.global_position + main.close._middle
	main.view.near = maxf(near, -(main.view.global_transform.affine_inverse() * middle).z - main.close._wide * 0.5 - 0.35)
	var clipped := await drawn()
	main.view.near = near
	var before := {}
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(1, 0, 1)
	for part: Node in parts:
		if part is MeshInstance3D:
			before[part] = part.material_override
			part.material_override = paint
	var seen := changed(plain, await drawn(), 1.0)
	paint.no_depth_test = true
	paint.render_priority = 100
	var whole := changed(plain, await drawn(), 1.0)
	for part: MeshInstance3D in before:
		part.material_override = before[part]
	main.hud.visible = true
	Engine.time_scale = 1.0
	var front := node.global_basis.z
	if node is Animal and node.has_method("looks_along"):
		front = node.looks_along()
	var to: Vector3 = main.view.global_position - middle
	var off := absf(wrapf(atan2(front.x, front.z) - atan2(to.x, to.z), -PI, PI))
	var me: Vector3 = main.person.global_position + Vector3(0, 0.8, 0)
	printerr("VIEW %s off %d seen %d front %d turned %d tilt %d you %s size %d, out %s" % [called, rad_to_deg(off), 100 * seen / maxi(whole, 1), 100 * changed(plain, clipped, 0.6) / (390 * 844 * 6 / 10),
		rad_to_deg(absf(wrapf(main.view.global_rotation.y - was, -PI, PI))), rad_to_deg(-main.view.global_rotation.x), "in" if main.person.visible and main.view.is_position_in_frustum(me) else "out", whole * 100 / (390 * 844), main.close._things_out.map(func(uid: int) -> String: return sim.by_uid(uid).id)])


func drawn() -> Image:
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


## Points that differ plainly, in the upper `part` of the picture.
func changed(a: Image, b: Image, part: float) -> int:
	var one := a.get_data()
	var two := b.get_data()
	var many := 0
	for i in range(0, int(one.size() * part) / 3 * 3, 12):
		if absi(one[i] - two[i]) + absi(one[i + 1] - two[i + 1]) + absi(one[i + 2] - two[i + 2]) > 36:
			many += 4
	return many
