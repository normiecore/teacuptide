extends SceneTree
## Looks for things going through each other: the person in every seat, beside every thing and plant, and at work, and
## anything that sticks out over its own tiles into the next. ALL=1 prints everything it measures.
## godot --headless --path game -s res://tests/fit.gd
## Also run with: HALF=2

const EPS := 0.035  ## Cloth, cushions and soles may give this much.

var main: Node
var person: PersonModel
var bad := 0
var _solid := {}
var _hats := {}
var _drawn: Mesh
var _belongs := {}

const PARTS := {
	"body": [PersonModel.HIPS, PersonModel.CHEST],
	"head": [PersonModel.HEAD, PersonModel.TOP, PersonModel.TAIL, PersonModel.EYES, PersonModel.BROWS, PersonModel.SMILE],
	"hat": [PersonModel.HAT],
	"arm a": [PersonModel.ARM_A, PersonModel.FORE_A], "arm b": [PersonModel.ARM_B, PersonModel.FORE_B],
	"leg a": [PersonModel.LEG_A, PersonModel.SHIN_A, PersonModel.FOOT_A], "leg b": [PersonModel.LEG_B, PersonModel.SHIN_B, PersonModel.FOOT_B],
}


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://fit%s.json" % OS.get_environment("HALF"))
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	main.set_process(false)
	person = main.person
	person.reparent(root, false)
	person.scale = Vector3.ONE * 0.95
	folk()
	if OS.has_environment("FOLK"):  # Only those.
		quit(int(bad > 0))
		return
	if OS.get_environment("HALF") == "2":  # The seats take as long as all the rest, and together it is more than a slow machine is given.
		seats()
	else:
		await at_home()
		ashore()
	print("Fit test: %s" % ("nothing goes through anything" if bad == 0 else "%d places where things go through each other" % bad))
	quit(int(bad > 0))


func at_home() -> void:
	overhang()
	beside()
	small_crabs()
	hair()
	# A lived-in home with every terrace and all the company, then every beach.
	person.reparent(main.home, false)
	around(main.home, "first home", main.home.tile_middle, main.open_at_home, main.home.things.values())
	var shot: Object = (load("res://tests/shot.gd") as GDScript)
	shot.furnish(main)
	main.sim.state.home.terraces = ["terrace_1", "terrace_2"]
	if main.home._crusts.has("terrace_2"):
		main.home._crusts.terrace_2.free()
		main.home._crusts.erase("terrace_2")
		main.home._show_terrace("terrace_2")
	main.sim.state.bag.stored_items.append({"id": "flat_stone", "from_place": "long_sand", "skin": null})
	main.sim.place_stored("flat_stone", Vector2i(4, 4) if main.sim.can_place("flat_stone", Vector2i(4, 4), 0) else Vector2i(2, 4), 0, main.clock.now())
	for id: String in ["water_dragon", "flying_fox"]:
		main.sim.state.creatures[id] = {"step": "settled", "since_utc": main.clock.now(), "home_uid": null}
	main.home.refresh()
	main.home.show_animals()
	await process_frame
	main.home.animate(0.0, 0.0, Vector3(99, 0, 99), false, false)
	around(main.home, "home", main.home.tile_middle, main.open_at_home, main.home.things.values())
	# The same home with everything from the headland and the cove, on all three terraces.
	for layout: String in ["built", "garden"]:
		main.sim.mark_seen("water")
		shot._build(main, PackedStringArray([layout]))
		person.reparent(main.home, false)
		await process_frame
		for time: float in [0.0, 1.3]:
			main.home.animate(time, 0.0, Vector3(99, 0, 99), time > 1.0, false)
		around(main.home, "home, " + layout, main.home.tile_middle, main.open_at_home, main.home.things.values())


func ashore() -> void:
	Shore.bare = true
	for place: String in ["long_sand", "river_mouth", "washing_cove", "grass_shoulder", "sounding_caves"]:
		var shore := Shore.new()
		main.add_child(shore)
		shore.build(main.look, place)
		person.reparent(shore, false)
		shore.show_life(main.sim)
		if place == "long_sand":  # The dunes with all that ever grows there.
			Revive.set_step(main.sim, "dunes", Revive.LAST, 0.0)
			for id: String in Dunes.PLOTS:
				Revive.plant(main.sim, "dunes", id, "banksia", -9e9)
			main.sim.state.swamp.look = 2
			shore.inland.show_revive(main.sim, 0.0)
		shore.animate(0.0, 0.0, Vector3(99, 0, 99))
		for part: Shore in shore.parts().filter(func(s: Shore) -> bool: return s.place == Hill.PATH):  # Its gate stands open.
			Hill.open_gate(part, true)
			shore._find_cut_off()
		var reach := Walker.new(person)
		reach.enter(shore.spot("entry"), shore.at, shore.can_walk)
		for part: Shore in shore.parts():  # What lies further in is walked to as well.
			for i in Shore.SPOTS[part.place].pickups.size():
				var t := part.pickup_tile(i)
				if not shore.can_walk(t) or t != reach.tile and reach.find_path(reach.tile, {t: true}).is_empty():
					bad += 1
					print("  %s: cannot walk to what lies at %s" % [part.place, t])
		for spot: Array in Passers.HOME.values() if place == "washing_cove" else [Passers.SPOT[place]] + (Passers.FAR.values() if place == FarSand.BESIDE else []):
			if not shore.can_walk(spot[0]):
				bad += 1
				print("  %s: something is where somebody stands at %s" % [place, spot[0]])
		shore.berg = Iceberg.new()  # Every beach can have an iceberg aground at its left end.
		shore.add_child(shore.berg)
		shore.berg.build(main.look)
		reach.enter(shore.spot("entry"), shore.at, shore.can_walk)
		onto_the_ice(shore, reach, place)
		if place == "sounding_caves":  # The great stone comes to lie near the ice.
			main.sim.state.choices.c_stone = "push"
			shore.show_life(main.sim)
			onto_the_ice(shore, reach, place + " with the stone pushed")
			main.sim.state.choices.erase("c_stone")
			shore.show_life(main.sim)
		# Not where something is planted: people only pass there, beside it, and its leaves lean away from them. The same as at home.
		var stands := func(t: Vector2i) -> bool: return shore.can_walk(t) and not shore.growing.has(t) and (place != "grass_shoulder" or t.y >= -1)
		around(shore, place, shore.at, stands, [])
		for part: Shore in shore.drawn():  # The rooms in the hill, as they are seen by whoever is in there.
			if part.place == Burrows.PLACE:
				Burrows.cover(part, false)
				Burrows.open_door(part, true)
				Burrows.show_dug(part, Burrows.DIGS.size(), false)
				shore.show_outside(false)
				around(shore, part.place, shore.at, func(t: Vector2i) -> bool: return t.y < 0 and shore.can_walk(t), [])
		person.reparent(root, false)
		shore.free()


func onto_the_ice(shore: Shore, reach: Walker, where: String) -> void:
	for t: Vector2i in Iceberg.FINDS + [Iceberg.BESIDE_SEAL]:
		if reach.find_path(reach.tile, {t: true}).is_empty():
			bad += 1
			print("  %s: cannot walk to %s on the ice" % [where, t])


func solid(mesh: Mesh) -> TriangleMesh:
	if not _solid.has(mesh):
		_solid[mesh] = mesh.generate_triangle_mesh()
	return _solid[mesh]


## The parts of the person as they are bent right now, as [name, the corners of its triangles in the person's own space].
func parts(arms := true, only := "") -> Array:
	var rig := person.rig
	if _drawn != rig.mesh:
		_drawn = rig.mesh
		_belongs = {}
		for name: String in PARTS:
			_belongs[name] = rig.triangles(PARTS[name])
	var points := rig.points()
	var out := []
	for name: String in PARTS:
		if (only != "" and name != only) or not arms and name.begins_with("arm") or _belongs[name].is_empty():
			continue
		var tri := PackedVector3Array()
		tri.resize(_belongs[name].size())
		for i in tri.size():
			tri[i] = points[_belongs[name][i]]
		out.append([name, tri])
	return out


## The hat as it is drawn, for hands to run into, and how far an arm goes into it now.
func into_hat() -> AABB:
	var rig := person.rig
	if not _hats.has(rig.mesh):
		var a := rig.mesh.surface_get_arrays(0)
		var faces := PackedVector3Array()
		for i in rig.triangles(PARTS.hat):
			faces.append(a[Mesh.ARRAY_VERTEX][i])
		_hats[rig.mesh] = TriangleMesh.new()
		(_hats[rig.mesh] as TriangleMesh).create_from_faces(faces)
	var out := AABB()
	for arm: String in ["arm a", "arm b"]:
		var box := crossing_of(parts(true, arm)[0][1], rig.of(PersonModel.HAT).affine_inverse(), _hats[rig.mesh])
		if box.size.length() > out.size.length():
			out = box
	return out


## How far one thing goes into another: the box round every place where an edge of `what` crosses a face of `into`.
func crossing(what: MeshInstance3D, into: Mesh, at: Transform3D) -> AABB:
	return crossing_of(what.mesh.get_faces(), at.affine_inverse() * what.global_transform, solid(into))


func crossing_of(tri: PackedVector3Array, to: Transform3D, mesh: TriangleMesh) -> AABB:
	var box := AABB()
	var any := false
	for i in range(0, tri.size(), 3):
		for k in 2:
			var a := to * tri[i + k]
			var b := to * tri[i + k + 1]
			var hit := mesh.intersect_segment(a, b)
			if not hit.is_empty():
				if any:
					box = box.expand(hit.position)
				else:
					box = AABB(hit.position, Vector3.ZERO)
					any = true
	return box


func check(where: String, into: Mesh, at: Transform3D, arms := true, only := "") -> void:
	for p: Array in parts(arms, only):
		var box := crossing_of(p[1], at.affine_inverse() * person.rig.global_transform, solid(into))
		var deep: Vector3 = box.size
		var sides := [deep.x, deep.y, deep.z]
		sides.sort()
		if sides[1] > EPS and sides[0] > EPS * 0.5 or sides[2] > 0.25:
			bad += 1
			print("  %s: %s, from %.2v to %.2v" % [where, p[0], box.position, box.end])
		elif OS.has_environment("ALL") and sides[2] > 0.0:
			print("  (fine) %s: %s, %.2v" % [where, p[0], deep])


## `glance` is where the person looks about to, so that luck does not choose it here.
func pose(action: String, seconds := 1.2, glance := Vector2.ZERO) -> void:
	person.action = action
	person._glance = glance
	person._glance_t = 1e9
	person._time = float(OS.get_environment("BREATH"))  # The same breath every time, however long loading took.
	for i in int(seconds / 0.05):
		person.step(0.05, false)
	person.force_update_transform()


func objects() -> Array:
	return main.content.objects.keys().filter(func(id: String) -> bool: return main.content.objects[id].phase == "first")


func plants() -> Array:
	return main.content.plants.keys().filter(func(id: String) -> bool: return PlantModels.drawing(id).is_valid())


## Nothing hard may reach over the edge of its own tiles, or two things side by side would share the same space.
func overhang() -> void:
	for id: String in objects():
		if main.content.layer_of(id) == Content.RIM:  # It lies on the line itself, half on either side.
			continue
		var size := Vector2(main.content.size_of(id, 0)) * 0.5
		var box := ObjectModels.get_mesh(id).get_aabb()
		var out := maxf(maxf(-box.position.x, box.end.x) - size.x, maxf(-box.position.z, box.end.z) - size.y)
		if out > 0.01:
			bad += 1
			print("  %s sticks out %.2f over its tiles" % [id, out])
	for id: String in plants():
		var box := PlantModels.body(id, 2).get_aabb().merge(PlantModels.gift(id).get_aabb())
		print("  %s reaches %.2f from its middle, %.2f high" % [id, maxf(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z)), box.end.y])


## The person, and Nipper, on every tile they can walk on. Whatever is ankle deep, such as sand and grass, is let through.
## Then the animals against all the furniture.
func around(land: Node3D, place: String, middle: Callable, open: Callable, things: Array) -> void:
	var meshes := []
	for node: MeshInstance3D in land.find_children("*", "MeshInstance3D", true, false):
		if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:  # A rough copy that is never seen.
			continue
		if not node is Gather and node.is_visible_in_tree() and not person.is_ancestor_of(node) and not main.nipper.body.is_ancestor_of(node) and node.mesh and not node.name.begins_with("ground") and not (node.material_override is ShaderMaterial and node.get_aabb().size.y < 0.02):
			meshes.append(node)
	person.rotation = Vector3.ZERO
	person._time = 0.0  # The same breath and the same look every time, however many poses came before.
	person.look_at_point(person.global_transform * Vector3(0, 1.22, 9), 9.0)
	pose("", 0.6)
	var found := {}
	var here := parts(false).filter(func(p: Array) -> bool: return not p[0].begins_with("leg"))
	var size := AABB(here[0][1][0], Vector3.ZERO)
	for p: Array in here:
		for at: Vector3 in p[1]:
			size = size.expand(at)
	for x in range(-12, 24):
		for y in range(-Shore.SIZE * 3, 24):
			var t := Vector2i(x, y)
			if not open.call(t):
				continue
			person.position = middle.call(t)
			person.force_update_transform()
			if land is Shore and land.animals.has(Residents.CRABLETS):  # They step aside.
				(land.animals[Residents.CRABLETS] as Crablets).step(0.0, 1.0, person.position)
			elif land is Home and land.crablets():
				land.crablets().step(0.0, 0.0, person.position)
			var body := person.rig.global_transform * size
			body.position.y += 0.1
			for node: MeshInstance3D in meshes:
				if node.get_aabb().size.y < 0.02 or not body.intersects(node.global_transform * node.get_aabb()):
					continue
				for p: Array in here:
					var box := crossing_of(p[1], node.global_transform.affine_inverse() * person.rig.global_transform, solid(node.mesh))
					if box.size.length() > 0.08 and box.size.y > 0.02:
						bad += 1
						print("  %s, standing on %s: %s goes into %s, me at %.2v, %s" % [place, t, p[0], _name_of(node), middle.call(t), box])
	if things.is_empty():
		return
	for thing: Node3D in things:
		for crust: MeshInstance3D in main.home._crusts.values() + main.home._grounds.values():
			if thing is MeshInstance3D or thing.find_children("*", "MeshInstance3D", true, false).size() > 0:
				for part: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false) + ([thing] if thing is MeshInstance3D else []):
					var box := crossing(part, crust.mesh, crust.global_transform)
					if box.size.length() > 0.08 and box.size.y > {"small_pond": 0.14, "tarp_shelter": 0.16}.get(_name_of(part), 0.12):  # Grass comes up between the stones of a pond, and round a blanket.
						bad += 1
						print("  %s: %s goes into the shell, %s" % [place, _name_of(part), box])
	for id: String in main.home.animals:
		for part: MeshInstance3D in main.home.animals[id].find_children("*", "MeshInstance3D", true, false):
			if part is Gather:
				continue
			for thing: Node3D in things:
				for node: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false) + ([thing] if thing is MeshInstance3D else []):
					if (part.global_transform * part.get_aabb()).intersects(node.global_transform * node.get_aabb()):
						var box := crossing(part, node.mesh, node.global_transform)
						if box.size.length() > 0.06 and id != "hawk_moths" and not (id == "tree_frog" and _name_of(node) == "water_bowl") and not (id == "penguin" and _name_of(node) == "burrow_box") and not (id == "water_dragon" and _name_of(node) == "flat_stone"):
							bad += 1
							print("  %s: %s go into something, %.2v" % [place, id, box.size])


func _name_of(node: Node) -> String:
	for uid: int in main.home.things:
		if main.home.things[uid] == node or main.home.things[uid].is_ancestor_of(node):
			return main.sim.by_uid(uid).id
	for id: String in main.home.animals:
		if main.home.animals[id].is_ancestor_of(node):
			return id
	return "%s of %s %s%s" % [node.name, node.get_parent().name, node.get_aabb(), " (going)" if node.is_queued_for_deletion() else ""]


## Every seat, and every place on it when there is company.
func seat_list() -> Array:
	var out := []
	for id: String in ObjectModels.SEATS.keys() + BuildModels.SEATS.keys() + SharedModels.SEATS.keys() + FurnitureModels._facts.get("SEATS", {}).keys():
		out.append([id, ObjectModels.seat(id)])
		if ":" not in id:
			for s: Array in ObjectModels.seats(id):
				if s != ObjectModels.seat(id):
					out.append([id, s])
	return out


static var _dry := {}


## A thing without its water, for whoever is meant to sit in that up to the chest.
func dry(id: String) -> Mesh:
	var high: Variant = FurnitureModels.fact("WATER", id)
	if high == null or ObjectModels.seat(id)[0].y > 0.0:
		return ObjectModels.whole(id)
	if not _dry.has(id):
		var a := ObjectModels.whole(id).surface_get_arrays(0)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var left := PackedInt32Array()
		for i in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
			var three: Array = range(3).map(func(k: int) -> int: return a[Mesh.ARRAY_INDEX][i + k])
			if not three.all(func(k: int) -> bool: return absf(at[k].y - float(high)) < 0.012):
				left.append_array(three)
		var only := []
		only.resize(Mesh.ARRAY_MAX)
		only[Mesh.ARRAY_VERTEX] = at
		only[Mesh.ARRAY_INDEX] = left
		_dry[id] = ArrayMesh.new()
		_dry[id].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, only)
	return _dry[id]


func seats() -> void:
	for place: Array in seat_list():
		var id: String = place[0]
		var seat: Array = place[1]
		person.rotation = Vector3(0, seat[1], 0)
		person.position = seat[0]
		person.low_roof = ObjectModels.roofed(id.get_slice(":", 0))
		pose(seat[2])
		# In every garment there is, because a hem or a brim may reach where a coat does not.
		for id_worn: String in Wardrobe.garments():
			var worn := {"head": {"id": "rain_hat", "dye": ""}, "body": {"id": "yellow_coat", "dye": ""}}
			worn[Wardrobe.about(id_worn).slot] = {"id": id_worn, "dye": ""}
			person.dress(worn)
			check("in the %s, in the %s" % [id, id_worn], dry(id.get_slice(":", 0)), Transform3D.IDENTITY)
			# A brim swings as they look about: as far as a glance goes, to each side, up and down.
			if Wardrobe.about(id_worn).slot == "head":
				for glance: Vector2 in [Vector2(-0.7, -0.10), Vector2(0.7, -0.10), Vector2(0, -0.10), Vector2(0, 0.08), Vector2(-0.7, 0.08), Vector2(0.7, 0.08)]:
					pose(seat[2], 1.0, glance)
					check("in the %s, in the %s, looking %.2v" % [id, id_worn, glance], dry(id.get_slice(":", 0)), Transform3D.IDENTITY)
				pose(seat[2], 1.0)
		under(id, seat)
		person.dress({"head": {"id": "rain_hat", "dye": ""}, "body": {"id": "yellow_coat", "dye": ""}})
		pose("", 1.0)
	person.low_roof = false
	# Waving, a hand goes up beside the hat and must stay clear of every brim.
	for id_worn: String in Wardrobe.garments():
		var worn := {"head": {"id": "rain_hat", "dye": ""}, "body": {"id": "yellow_coat", "dye": ""}}
		worn[Wardrobe.about(id_worn).slot] = {"id": id_worn, "dye": ""}
		person.dress(worn)
		for i in 5:
			pose("wave", 1.2 if i == 0 else 0.15)
			var into := into_hat()
			if into.size.length() > EPS:
				bad += 1
				print("  waving in the %s: hand in the hat, from %.2v to %.2v" % [id_worn, into.position, into.end])
		person.action = ""
		for g: String in PersonModel.GESTURE_FOR:
			person.play(g)
			var worst := AABB()
			while person.gesture != "":
				person.step(0.1, false)
				person.force_update_transform()
				var into := into_hat()
				if into.size.length() > worst.size.length():
					worst = into
			if worst.size.length() > EPS:
				bad += 1
				print("  %s in the %s: hand in the hat, from %.2v to %.2v" % [g, id_worn, worst.position, worst.end])
	person.dress({"head": {"id": "rain_hat", "dye": ""}, "body": {"id": "yellow_coat", "dye": ""}})
	pose("", 1.0)
	hats_at_work()


## In every seat and every hat, looking as far as the head goes, and through each small habit and gesture people make there.
func under(id: String, seat: Array) -> void:
	var thing := ObjectModels.get_mesh(id.get_slice(":", 0))
	var roof := thing.get_aabb().end.y
	if seat[0].y + 0.9 > roof or seat[2] == "lie":
		return  # Nothing above the shoulders to run into.
	for hat: String in ["", "rain_hat", "straw_hat", "woolly_hat", "flower_crown", "shell_hat"]:
		var worn := {"body": {"id": "yellow_coat", "dye": ""}}
		if hat != "":
			worn.head = {"id": hat, "dye": ""}
		person.dress(worn)
		var where := "in the %s, %s, " % [id, hat if hat != "" else "no hat"]
		for way: Vector3 in [Vector3(0, 9, 5), Vector3(0, -3, 5), Vector3(9, 6, 3), Vector3(-9, 6, 3), Vector3(9, -3, 3), Vector3(-9, -3, 3)]:
			pose(seat[2], 0.05)
			person.look_at_point(person.global_transform * way, 9.0)
			pose(seat[2], 0.9)
			head_and_hat(where + "looking %.0v" % way, thing)
		person.look_at_point(Vector3.ZERO, 0.0)
		if hat not in ["straw_hat", "shell_hat"]:  # The widest and the highest.
			continue
		for what: String in PersonModel.HABITS.keys().slice(-3) + ["nod"]:
			person._habit = what
			person._habit_t = 0.0
			person._doing_for = 9.0
			person._habit_next = 99.0
			while person._habit != "":
				pose(seat[2], 0.3)
				head_and_hat(where + what, thing)
		for g: String in PersonModel.GESTURE_FOR:
			person.play(g)
			while person.gesture != "":
				pose(seat[2], 0.25)
				head_and_hat(where + g, thing)


func head_and_hat(where: String, thing: Mesh) -> void:
	for p: Array in parts(false, "head") + parts(false, "hat"):
		if crossing_of(p[1], person.rig.global_transform, solid(thing)).size.length() > 0.02:
			bad += 1
			print("  %s: %s" % [where, p[0]])


## Every kind of work and every small habit, under the widest brim.
func hats_at_work() -> void:
	for what: String in ["swing", "recline", "paint", "sit:pat", "mend", "sit:knit", "haul", "hold", "throw", "give", "take", "draw", "stir", "tie", "hug"] + PersonModel.HABITS.keys() + ["nod"]:
		var habit: bool = what == "nod" or PersonModel.HABITS.has(what)
		person.cup = what in ["sky", "nod"]
		person._sip = 0.0
		pose("sit" if what == "nod" else "" if habit else what, 0.05)
		if habit:
			person._doing_for = 9.0
			person._habit = what
			person._habit_t = 0.0
		var worst := AABB()
		for i in 24:
			person.sway = sin(i * 0.5)
			person.step(0.1, false)
			var into := into_hat()
			if into.size.length() > worst.size.length():
				worst = into
		if worst.size.length() > EPS:
			bad += 1
			print("  %s: hand in the hat, from %.2v to %.2v" % [what, worst.position, worst.end])
	person.cup = false
	pose("", 1.0)


## Everybody met ashore, in all they do: standing, at each of their habits, greeting, eating and sitting. Hands stay out of
## their clothes and hats, legs under their hems, and what they carry clear of all of them and of the seat.
func folk() -> void:
	var on := {}
	for place: Array in seat_list():
		if place[1][2] in ["sit", "floor"] and not on.has(place[1][2]) and not ObjectModels.roofed(place[0].get_slice(":", 0)):
			on[place[1][2]] = place
	for id: String in FolkModels.ALL:
		var p: FolkPerson = FolkModels.make(main.look, id)
		root.add_child(p)
		var groups := _groups(p)
		var poses := [["", ""], ["", "wave"], ["sit", ""], ["sit", "wave"], ["floor", ""], ["floor", "wave"], ["eat", ""]]
		for what: Array in FolkHabits.ROUNDS[id]:
			if ["habit " + what[0], ""] not in poses:
				poses.append(["habit " + what[0], ""])
		poses.append(["habit " + FolkHabits.HELLO[id][1], FolkHabits.HELLO[id][0]])
		for g: String in PersonModel.GESTURE_FOR:
			poses.append(["", g])
		if p.keeps.is_empty():
			for h: String in PersonModel.HABITS:
				poses.append(["", "idle " + h])
		for what: Array in poses:
			var seat: Array = on.get(what[0], [])
			p.transform = Transform3D.IDENTITY if seat.is_empty() else Transform3D(Basis(Vector3.UP, seat[1][1]), seat[1][0])
			p.action = what[0] if what[0] in ["sit", "floor"] else ""
			p.habit = (what[0] as String).trim_prefix("habit ") if what[0].begins_with("habit") else ""
			p.eating = float(what[0] == "eat")
			for i in 30:
				p.step(0.05, false)
			var worst := {}
			for i in 9:
				if what[1].begins_with("idle") and i == 0:
					p._doing_for = 9.0
					p._habit = what[1].trim_prefix("idle ")
					p._habit_t = 0.0
				elif what[1] != "" and p.gesture == "" and i % 5 == 0 and not what[1].begins_with("idle"):
					p.play(what[1])
				for k in 7:
					p.step(0.05, false)
				p.force_update_transform()
				_inside(p, groups, seat, worst)
			for pair: String in worst:
				var box: AABB = worst[pair]
				var sides := [box.size.x, box.size.y, box.size.z]
				sides.sort()
				if sides[1] > EPS and sides[0] > EPS * 0.5 or sides[2] > 0.25:
					bad += 1
					print("  %s, %s: %s, from %.2v to %.2v" % [id, " ".join(what), pair, box.position, box.end])
				elif OS.has_environment("ALL"):
					print("  (fine) %s, %s: %s, %.2v" % [id, " ".join(what), pair, box.size])
		p.free()


## Which corners belong to the hands, the lower legs, each thing they carry and so on.
func _groups(p: FolkPerson) -> Dictionary:
	var rig := p.rig
	var out := {"body": rig.triangles([PersonModel.HIPS, PersonModel.CHEST]), "head": rig.triangles([PersonModel.HEAD, PersonModel.TOP, PersonModel.TAIL]), "hat": rig.triangles([PersonModel.HAT])}
	var rest: PackedVector3Array = rig.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ends := [["hand a", PersonModel.FORE_A, 0.52], ["hand b", PersonModel.FORE_B, 0.52], ["leg a", PersonModel.SHIN_A, 0.30], ["leg b", PersonModel.SHIN_B, 0.30]]
	for part: Array in ends:
		var all := rig.triangles([part[1]] if part[0].begins_with("hand") else [part[1], part[1] + 1])
		var few := PackedInt32Array()
		for i in range(0, all.size(), 3):
			if maxf(rest[all[i]].y, maxf(rest[all[i + 1]].y, rest[all[i + 2]].y)) < part[2] * p._tall:
				few.append_array([all[i], all[i + 1], all[i + 2]])
		out[part[0]] = few
	for keep: Dictionary in p.keeps:
		out["the " + keep.thing] = rig.triangles([rig.names[keep.thing]])
	return out


func _inside(p: FolkPerson, groups: Dictionary, seat: Array, worst: Dictionary) -> void:
	var points := p.rig.points()
	var tri := {}
	for name: String in groups:
		var t := PackedVector3Array()
		for i: int in groups[name]:
			t.append(points[i])
		tri[name] = t
	for into: String in ["body", "head", "hat"] + (["seat"] if not seat.is_empty() else []):
		var mesh: TriangleMesh
		if into == "seat":
			mesh = solid(ObjectModels.get_mesh(seat[0].get_slice(":", 0)))
		elif tri[into].is_empty():
			continue
		else:
			mesh = TriangleMesh.new()
			mesh.create_from_faces(tri[into])
		for name: String in tri:
			if name in ["body", "head", "hat"] and into != "seat" or name == "the glasses" or name == "the pencil" and into == "head":
				continue
			if name.begins_with("leg") and into in ["head", "hat"]:
				continue
			var box := crossing_of(tri[name], p.rig.global_transform if into == "seat" else Transform3D.IDENTITY, mesh)
			var pair := name + " in " + into
			if name.begins_with("leg") and into == "body" and box.end.y < 0.62:  # Sitting, they come out from under the hem.
				continue
			if box.size.length() > (worst[pair].size.length() if worst.has(pair) else 0.0):
				worst[pair] = box


## Every way of wearing hair: under every hat, against every garment as the head turns and tips, beside lifted arms, and in
## every seat with and without a hat.
func hair() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)  # They glance about.
	var clothes := {}
	for id: String in Wardrobe.garments():
		match Wardrobe.about(id).slot:
			"body": clothes[id] = ClothesModels.torso(id)
			"neck": clothes[id] = ClothesModels.neck(id)
	person.position = Vector3.ZERO
	person.rotation = Vector3.ZERO
	for style: String in HeadModels.STYLES:
		person.looks = {"hair": style}
		person.dress({"body": {"id": "yellow_coat", "dye": ""}})
		pose("", 1.0)
		var whole := person.rig.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3 as int
		if whole > 5000:
			bad += 1
			print("  %s: somebody of %d triangles" % [style, whole])
		_under_hats(style)
		_as_it_turns(style, clothes)
		_beside_arms(style)
		for hat: String in ["", "rain_hat"]:
			person.dress({"body": {"id": "yellow_coat", "dye": ""}}.merged({"head": {"id": hat, "dye": ""}} if hat != "" else {}))
			for place: Array in seat_list():
				person.rotation = Vector3(0, place[1][1], 0)
				person.position = place[1][0]
				pose(place[1][2], 0.8)
				check("%s in the %s, %s" % [style, place[0], hat], ObjectModels.get_mesh((place[0] as String).get_slice(":", 0)), Transform3D.IDENTITY, false, "head")
			person.position = Vector3.ZERO
			person.rotation = Vector3.ZERO
			pose("", 1.0)
	person.looks = {}
	person.dress({"head": {"id": "rain_hat", "dye": ""}, "body": {"id": "yellow_coat", "dye": ""}})


## The corners of the triangles of the hair at rest, by joint. `top` is what a hat hides. What is close round the chin, where the
## head itself sinks into any collar, is left out.
func _strands(style: String, top: bool) -> Dictionary:
	var out := {}
	var parts_of := HeadModels.parts({"hair": style})
	for part: Array in parts_of:
		if part[1] == "tail" or part[1] == "top" and top or part == parts_of[1]:  # The first is the face.
			var all := (part[0] as Mesh).get_faces()
			out[part[1]] = PackedVector3Array()
			for i in range(0, all.size(), 3):
				if all[i].y > 1.10 or ((all[i] - HeadModels.MIDDLE) / Vector3(0.315, 0.30, 0.29)).length() > 1.26:
					out[part[1]].append_array([all[i], all[i + 1], all[i + 2]])
	return out


## Seen from above, a hat is over all of the hair that is under it. A crown of flowers is not sunk in it.
func _under_hats(style: String) -> void:
	for id: String in Wardrobe.garments():
		if Wardrobe.about(id).slot != "head":
			continue
		var worst := 0.0
		var where := Vector3.ZERO
		var strands := _strands(style, false)
		for joint: String in strands:
			for p: Vector3 in strands[joint]:
				var at := p - PersonModel.HAT_ON
				if at.y < -0.12:
					continue
				var hit := solid(ClothesModels.hat(id)).intersect_segment(Vector3(at.x, 1.0, at.z), Vector3(at.x, -0.6, at.z))
				if not hit.is_empty() and at.y - (hit.position as Vector3).y > worst:
					worst = at.y - (hit.position as Vector3).y
					where = p
		if worst > (0.045 if id == "flower_crown" else 0.0):
			bad += 1
			print("  %s comes %.3f through the %s at %.2v" % [style, worst, id, where])


func _as_it_turns(style: String, clothes: Dictionary) -> void:
	var strands := _strands(style, true)
	var arms := {}
	for arm: String in ["arm a", "arm b"]:
		arms[arm] = TriangleMesh.new()
		(arms[arm] as TriangleMesh).create_from_faces(parts(true, arm)[0][1])
	for yaw: float in [0.0, -1.05, 1.05]:
		for tip: Vector2 in [Vector2.ZERO, Vector2(0.35, 0), Vector2(-0.35, 0), Vector2(0, 0.18), Vector2(0, -0.18)]:
			person._gaze = Vector2.ZERO
			person._nod = Vector3(tip.x, yaw, tip.y)
			person._bend()
			person.rig.show_pose()
			for joint: String in strands:
				var low := PackedVector3Array()
				var to := person.rig.of(person.rig.names[joint])
				for i in range(0, strands[joint].size(), 3):
					var three := PackedVector3Array([to * strands[joint][i], to * strands[joint][i + 1], to * strands[joint][i + 2]])
					if minf(three[0].y, minf(three[1].y, three[2].y)) < 1.06:
						low.append_array(three)
				for id: String in clothes.keys() + arms.keys():
					var box := crossing_of(low, Transform3D.IDENTITY, arms[id] if arms.has(id) else solid(clothes[id]))
					if box.size.y > 0.025 and box.size.length() > 0.05:  # Wool and collars give this much.
						bad += 1
						print("  %s turned %.1f, tipped %.2v: %s goes into the %s, from %.2v to %.2v" % [style, yaw, tip, joint, id, box.position, box.end])
	person._nod = Vector3.ZERO


## Hands lifted in a gesture stay clear of a full head of hair.
func _beside_arms(style: String) -> void:
	var strands := _strands(style, true)
	for g: String in PersonModel.GESTURE_FOR:
		person.play(g)
		var worst := AABB()
		while person.gesture != "":
			person.step(0.2, false)
			for arm: String in ["arm a", "arm b"]:
				var tri: PackedVector3Array = parts(true, arm)[0][1]
				for joint: String in strands:
					var key := "%s %s" % [style, joint]
					if not _solid.has(key):
						_solid[key] = TriangleMesh.new()
						(_solid[key] as TriangleMesh).create_from_faces(strands[joint])
					var box := crossing_of(tri, person.rig.of(person.rig.names[joint]).affine_inverse(), _solid[key])
					if box.size.length() > worst.size.length():
						worst = box
		if worst.size.y > 0.05:  # Soft ends may lie on a lifted arm.
			bad += 1
			print("  %s, %s: an arm goes into the hair, from %.2v to %.2v" % [style, g, worst.position, worst.end])


func beside() -> void:
	for id: String in objects():
		if main.content.layer_of(id) != Content.SOLID or id == "flat_stone":
			continue
		var half := Vector2(main.content.size_of(id, 0)) * 0.5
		for x in range(-1, int(half.x * 2) + 1):
			for z in range(-1, int(half.y * 2) + 1):
				if x >= 0 and x < half.x * 2 and z >= 0 and z < half.y * 2:
					continue
				person.position = Vector3(x + 0.5 - half.x, 0, z + 0.5 - half.y)
				person.rotation = Vector3(0, atan2(-person.position.x, -person.position.z), 0)
				pose("", 0.5)
				check("beside the %s at %d,%d" % [id, x, z], ObjectModels.get_mesh(id), Transform3D.IDENTITY)
				var works := {}
				for piece: Dictionary in ObjectModels.pieces(id):
					works[Chores.action_for(piece.how)] = true
				for work: String in works:
					pose(work, 0.6)
					person.strike = 1.0
					person.step(0.02, false)
					check("making the %s at %d,%d (%s)" % [id, x, z, work], ObjectModels.get_mesh(id), Transform3D.IDENTITY, false)
				pose("", 0.5)
	for id: String in plants():
		for stage in 3:
			for d: Vector2 in [Vector2(0, 1), Vector2(1, 1)]:
				person.position = Vector3(d.x, 0, d.y)
				person.rotation = Vector3(0, atan2(-d.x, -d.y), 0)
				for work: String in ["", "water", "pick", "dig"]:
					pose(work, 0.6)
					check("beside %s, stage %d (%s)" % [id, stage, work], PlantModels.body(id, stage), Transform3D.IDENTITY, false)


## Every small crab, at every age and in both big shells: it keeps to its own tile, clear of a person standing on the
## next one or stepping onto it as it moves aside, and does not sink into what it climbs.
func small_crabs() -> void:
	var group := SmallCrabs.new()
	root.add_child(group)
	group.build(main.look, main.sim.crabs, func(t: Vector2i) -> Vector3: return Vector3(t.x, 0, t.y), func(_t: Vector2i) -> bool: return true, Callable())
	var forms := [["little", ""], ["grown", ""], ["grand", "smooth"], ["grand", "ridged"]]
	person.rotation = Vector3.ZERO
	pose("", 0.6)
	var tops := []
	for id: String in objects():
		if not SmallCrabs.HABITS.values().any(func(h: Dictionary) -> bool: return h.where == "on" and id in h.of):
			continue
		main.sim.state.home.items.append({"uid": 9000, "id": id})
		var stand := Node3D.new()
		var top := group.top_of(stand, 9000)
		stand.free()
		main.sim.state.home.items.pop_back()
		if top != Vector3.INF:
			tops.append([id, top])
	for kind: String in main.sim.crabs.kinds:
		for form: Array in forms:
			var p := group.add({"uid": 1, "kind": kind, "age": form[0], "shell": form[1], "glaze": 0, "name": ""}, Vector2i.ZERO)
			var where := "%s %s %s" % [kind, form[0], form[1]]
			for turn in 4:
				p.node.position = Vector3.ZERO
				p.node.rotation.y = turn * PI / 4.0
				p.node.force_update_transform()
				var at := p.whole.global_transform
				var box := at * p.whole.mesh.get_aabb()
				var reach := maxf(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z))
				if turn == 0 and (reach > 0.64 or box.position.y < -0.08):
					bad += 1
					print("  %s crab reaches %.2f from its middle, %.2f down" % [where, reach, box.position.y])
				person.position = Vector3(1, 0, 0)
				person.force_update_transform()
				check("next to a %s crab" % where, p.whole.mesh, at)
			for top: Array in tops:
				if SmallCrabs.HABITS[kind].where != "on" or top[0] not in SmallCrabs.HABITS[kind].of:
					continue
				p.node.position = top[1]
				p.node.rotation.y = 0.0
				p.node.force_update_transform()
				p.whole.pose = SmallCrabs.HABITS[kind].pose
				p.whole.snug = true
				for i in 40:
					p.whole.step(0.05, i * 0.05, p.node.position, 0.0)
				var posed := p.whole.points()
				var tri := PackedVector3Array()
				for i: int in p.whole.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]:
					tri.append(posed[i])
				var box := crossing_of(tri, p.whole.global_transform, solid(ObjectModels.get_mesh(top[0])))
				if box.size.y > 0.12 * p.size() + 0.04:
					bad += 1
					print("  a %s crab sinks %.2f into the %s, %.2v in %s" % [where, box.size.y, top[0], top[1], box])
			group.remove(p)
	group.queue_free()
	person.position = Vector3.ZERO
