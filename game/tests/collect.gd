extends SceneTree
## Collects every mesh the game makes, for tools/bake.py. Run with PLAIN=1 and -- OUT_FILE


func _initialize() -> void:
	var kit: Variant = load("res://look/mesh_kit.gd")
	kit.seen = []
	_furniture(kit)
	var shots: Variant = load("res://tests/shot.gd")
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://collect.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	shots.furnish(main)
	main.home.refresh()
	main.home.show_animals()
	for id: String in main.sim.content.objects:
		ObjectModels.get_mesh(id)
	for id: String in main.sim.content.plants:
		for stage in 3:
			PlantModels.body(id, stage)
			PlantModels.body(id, stage, true)
		PlantModels.gift(id)
	for id: String in ["driftwood", "stone", "fibre", "seed"]:
		Scenery.pickup(id).mesh()
	# Any file in look/models with a static make_all() or make_all(look) is asked for everything it can make.
	for file: String in ResourceLoader.list_directory("res://look/models"):
		if file.ends_with(".gd"):
			var models := load("res://look/models/" + file) as GDScript
			for m: Dictionary in models.get_script_method_list():
				if m.name == "make_all":
					Callable(models, "make_all").callv([main.look] if m.args.size() else [])
	for id: String in Kitchen.dishes():
		FoodModels.bowl(id)
	for id: String in FoodModels.FORMS:
		FoodModels.form(id)
	for id: String in Berg.KEEPSAKES + FoodModels.FINDS:
		FoodModels.keepsake(id)
	for id: String in ["lantern_off", "fire_ring_lit", "lantern_string_off", "small_lantern_string_off"]:
		ObjectModels.get_mesh(id)
	main.home.show_frost(true)
	Iceberg.new().build(main.look)
	main.home.open_terrace("terrace_2")
	main.home.open_terrace("terrace_3")
	for id: String in Grown.GROUND:
		main.home.open_terrace(id)
	main.sim.state.shell.nth = 2  # And the ground of the shell it moves to, which is of other sizes.
	main.sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"] + Grown.GROUND + Grown.LATER
	main._build_home()
	main.home.refresh()
	for id: String in ["nipper"]:
		Callable(CreatureModels, id).call(main.look).queue_free()
	for place: String in ["long_sand", "river_mouth", "washing_cove", "grass_shoulder", "sounding_caves"]:
		if not Shore.LAYOUTS.has(place):
			continue
		var shore := Shore.new()
		root.add_child(shore)
		shore.build(main.look, place)
		shore.show_life(main.sim)
		for part: Shore in shore.parts():
			part.show_revive(main.sim, 0.0)
			if part.place == Swamp.PLACE:  # And with the creek let in, in both its looks.
				for look: int in [1, 2]:
					SwampView.show(part, look)
		if place == "long_sand":  # Only on some mornings, by the dice of the home, so not in every run without this.
			HoardModels.tracks(PackedVector2Array(Strand.WAY_UP), shore.floor_at).mesh()
		await process_frame
	var out := []
	var known := {}
	for m: Dictionary in kit.seen:
		var key := hash([m.points, m.colors, m.indices])
		if not known.has(key):
			known[key] = true
			out.append(m)
	print("%d meshes, %d different" % [kit.seen.size(), out.size()])
	write(OS.get_cmdline_user_args()[0], out)
	quit()


## Everything that can be built, before anything else is drawn. Each of its meshes is told how many triangles it may have,
## its share of what tests/furniture_test.gd allows the whole thing, because rounder edges soon add up. A house may have more:
## with as few as a bench, the tiles on its roof had gaps between them.
func _furniture(kit: Variant) -> void:
	var content := Content.new()
	for id: String in content.objects:
		var size := content.size_of(id, 0)
		var most := 1900.0 if size.x * size.y == 1 else 3800.0 if size.x * size.y < 9 else 10000.0
		var ways := [id]
		if most > 3800.0 and PartBuilt.has(id):  # Smaller ones are drawn stage by stage with what each stage needs.
			ways = range(1, PartBuilt.many[id] + 1).map(func(n: int) -> String: return PartBuilt.shown(id, n))
		for way: String in ways:
			var from: int = kit.seen.size()
			ObjectModels.whole(way)
			var all := 0
			for i in range(from, kit.seen.size()):
				all += kit.seen[i].indices.size() / 3
			for i in range(from, kit.seen.size()):
				kit.seen[i].most = maxi(12, int(most * kit.seen[i].indices.size() / 3 / maxi(all, 1)))


## The other side of tools/mesh_file.py. Every packed array in a model goes along under its own name.
static func write(path: String, models: Array) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer("MODELS2\n".to_ascii_buffer())
	f.store_32(models.size())
	for m: Dictionary in models:
		var names := m.keys().filter(func(n: String) -> bool: return not (m[n] is Object) and not (typeof(m[n]) >= TYPE_PACKED_BYTE_ARRAY and m[n].is_empty()))
		f.store_32(names.size())
		for n: String in names:
			f.store_8(n.length())
			f.store_buffer(n.to_ascii_buffer())
			var across: int = {TYPE_PACKED_VECTOR3_ARRAY: 3, TYPE_PACKED_COLOR_ARRAY: 4, TYPE_PACKED_VECTOR2_ARRAY: 2, TYPE_PACKED_VECTOR4_ARRAY: 4, TYPE_PACKED_FLOAT32_ARRAY: 1, TYPE_PACKED_INT32_ARRAY: 1}.get(typeof(m[n]), 0)
			var bytes: PackedByteArray = m[n].to_byte_array() if across else JSON.stringify(m[n]).to_utf8_buffer()
			f.store_8((("i" if m[n] is PackedInt32Array else "f") if across else "j").unicode_at(0))
			f.store_32(across)
			f.store_32(bytes.size() / (4 * across) if across else bytes.size())
			f.store_buffer(bytes)
