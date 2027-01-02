class_name Thumbs
extends RefCounted
## Paints a small picture of each thing for the satchel, using the real models in daylight.

const PIXELS := 176
const AT_ONCE := 12  ## Painted together. Each holds over a megabyte of the graphics chip's memory until it is done, and there are hundreds.
const FILE := "user://small_pictures"  ## Kept from one start to the next, for the same build only.


static func make(look: Look, content: Content, parent: Node) -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return {}  # Nothing is ever drawn there.
	var build: String = parent.version_text() if parent.has_method("version_text") else ""
	var kept := _kept(build)
	if not kept.is_empty():
		return kept
	var jobs := {}
	for id: String in content.objects:
		if not content.objects[id].has("set") and not Sites.is_site(id):  # The rest are painted when they are first wanted.
			jobs[id] = thing_job(content, id)
			await Cover.breath()
	for id: String in content.plants:
		jobs["seed:" + id] = seed_job(id)
		jobs["gift:" + id] = _gift_job(id)
		await Cover.breath()
	for kind: String in Materials.PLAIN:
		jobs[kind] = [[Scenery.pickup(kind).mesh()], 1.0, 0.25]
	for kind: String in Materials.FOUND:
		jobs[kind] = [[PatchModels.gift(kind)], 0.95, 0.30]
	for kind: String in ["fibre", "reeds"]:  # They are tall, and the tips would be cut off.
		var tall: float = jobs[kind][0][0].get_aabb().end.y
		jobs[kind] = [jobs[kind][0], maxf(jobs[kind][1], tall * 1.2), tall * 1.15]
	for kind: String in Materials.DRIED:
		jobs[kind] = [[PatchModels.gift(kind)], 0.62, 0.16]
	for kind: String in Materials.SEA:
		jobs[kind] = [[PatchModels.gift(kind)], 0.80, 0.20]
	for kind: String in Materials.SPECIAL:  # Whatever shape it has, all of it is in the picture.
		var high := PatchModels.gift(kind).get_aabb().end.y
		jobs[kind] = [[PatchModels.gift(kind)], maxf(1.0, high * 1.25), high]
	for kind: String in Materials.MADE:
		jobs[kind] = [[FurnitureModels.SETS.yard.pile(kind)], 0.95, 0.26]
	for full in 3:
		jobs[satchel_key(full)] = [[_satchel_mesh(full)], 1.0, 0.8]
	jobs.settings = [[_cog_mesh()], 0.92, 0.72]
	for id: String in ["s_teapot", "s_steps", "s_hook"] + FoodModels.FINDS + Berg.KEEPSAKES:
		jobs[id] = [[FoodModels.keepsake(id)], 0.95 if id in ["s_teapot", "s_steps", "s_hook"] else 0.55, {"s_teapot": 0.5, "s_steps": 0.3, "s_hook": 0.7}.get(id, 0.42)]
	for id: String in Wardrobe.garments().keys().filter(func(g: String) -> bool: return not Knitted.is_knitted(g)):  # Those have pictures of their own (ui/garment_shape.gd).
		jobs[wear_key(id, "")] = _hung_job(id, "")
		await Cover.breath()
	jobs.looks = [[_mirror_mesh()], 0.92, 0.78]
	jobs.make = [[_mallet_mesh()], 0.92, 0.70]
	jobs.postcard = [[_camera_mesh()], 0.92, 0.62]
	jobs.friends = [[_friends_mesh()], 0.92, 0.72]
	jobs.swap = [[_swap_mesh()], 0.92, 0.72]
	jobs.hopes = SignModels.job("mind")
	jobs.build = SignModels.job("build")
	for kind: String in SignModels.KINDS:
		jobs["sign:" + kind] = [[_mallet_mesh()], 0.86, 0.72] if kind == "make" else SignModels.job(kind)
	jobs.book = [[_book_mesh()], 0.85, 0.35]
	jobs.neighbours = SignModels.job("meet")
	jobs.rod = [[FishingModels.together()], 1.62, 1.2]
	jobs.rod_pail = [[FishingModels.together(true)], 1.62, 1.2]
	jobs.lump = [[LumpModels.ashore()], 0.62, 0.40]
	jobs.tides = [[TideModels.find("bottle")], 0.62, 0.40]
	jobs.recipes = [[FoodModels.bowl("green_soup")], 0.50, 0.24]
	jobs.glazes = [[GlazeTiles.plain()], 0.36, 0.36]
	jobs.guests = [[SharedModels.book_alone()], 0.56, 0.40]
	jobs.animals = [[Skins.mesh("quokka", 0)], 0.86, 0.60]
	jobs.carry = [[Islanders.parcel().mesh()], 0.55, 0.1]
	for id: String in Favours.all():
		if Favours.is_lost(id):
			var high := PatchModels.gift(id).get_aabb().end.y
			jobs["carry:" + id] = [[PatchModels.gift(id)], maxf(0.5, high * 1.3) if Favours.is_washed(id) else 0.75, high if Favours.is_washed(id) else 0.35]
	var out := {}
	var pictures := {}
	var keys := jobs.keys()
	RenderingServer.global_shader_parameter_set("g_wind", 0.0)  # Or a gust catches a coat on its peg with its hem in the air.
	for from in range(0, keys.size(), AT_ONCE):
		var views := {}
		for key: String in keys.slice(from, from + AT_ONCE):
			views[key] = _stage(look, parent, jobs[key][0], jobs[key][1], jobs[key][2])
			if jobs[key].size() > 3:
				views[key].get_child(0).add_child(jobs[key][3].call(look))
		await parent.get_tree().process_frame
		await RenderingServer.frame_post_draw
		for key: String in views:
			var picture: Image = views[key].get_texture().get_image()
			if picture:
				out[key] = ImageTexture.create_from_image(picture)
				picture.convert(Image.FORMAT_RGBA8)
				pictures[key] = picture.get_data()
			views[key].queue_free()
	RenderingServer.global_shader_parameter_set("g_wind", 1.0)
	if pictures.size() == jobs.size() and not build.contains("dev"):  # While making the game, models change without a new build.
		var f := FileAccess.open_compressed(FILE, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		if f:
			f.store_var([build, Image.FORMAT_RGBA8, pictures])
	return out


## The first picture painted on glass (see-through, with finer edges than the world has) makes the graphics chip prepare
## for it, which held an iPhone up for most of a second as the crab book opened. This paints one of each sort while the
## game loads, because the satchel's own pictures are only painted on the first start of each version.
static func prepare(look: Look, parent: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var views := [_stage(look, parent, [_mallet_mesh()], 0.92, 0.70), _stage(look, parent, [], 1.0, 0.5)]
	views[1].get_child(0).add_child(CreatureModels.nipper(look))
	var card := SubViewport.new()  # The papers of the cards.
	card.size = Vector2i(PIXELS, PIXELS)
	card.disable_3d = true
	card.msaa_2d = Viewport.MSAA_4X
	card.render_target_update_mode = SubViewport.UPDATE_ONCE
	card.add_child(Postcard.new())
	parent.add_child(card)
	views.append(card)
	var outline := TextureRect.new()  # Those not met yet in the books. It lies under the loading picture.
	outline.texture = views[0].get_texture()
	outline.material = CrabBook.as_outline()
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.hud._root.add_child(outline)
	for i in 2:
		await parent.get_tree().process_frame
	await RenderingServer.frame_post_draw
	for each: Node in views + [outline]:
		each.queue_free()


static func _kept(build: String) -> Dictionary:
	if build == "" or build.contains("dev") or not FileAccess.file_exists(FILE):
		return {}
	var f := FileAccess.open_compressed(FILE, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var kept: Variant = f.get_var() if f else null
	if not kept is Array or kept.size() != 3 or kept[0] != build or not kept[2] is Dictionary:
		return {}
	var out := {}
	for key: String in kept[2]:
		if not kept[2][key] is PackedByteArray or kept[2][key].size() != PIXELS * PIXELS * 4:
			return {}  # Cut short, perhaps. They are painted again.
		out[key] = ImageTexture.create_from_image(Image.create_from_data(PIXELS, PIXELS, false, kept[1], kept[2][key]))
	return out


## A seed is a paper packet with the grown plant on the front, one shape for them all, so that nobody takes it for a plant.
## A cutting off a tree is no seed, and is the twig it is.
static func seed_job(id: String) -> Array:
	if Cuttings.is_one(id):
		return [[PlantModels.body(id, 0)], 0.8, 0.3]
	return [[], 0.98, Vector3(0, 0.44, 0), _packet.bind(id)]


static func _packet(look: Look, id: String) -> Node3D:
	var out := Node3D.new()
	look.put_mesh(_packet_mesh(), out)
	var on := Node3D.new()  # Pressed flat, as if it were printed there.
	out.add_child(on)
	var whole := AABB()
	for mesh: Mesh in [PlantModels.body(id, 2), PlantModels.gift(id)]:
		look.put_mesh(mesh, on)
		whole = mesh.get_aabb() if whole.size == Vector3.ZERO else whole.merge(mesh.get_aabb())
	var k := minf(0.58 / maxf(whole.size.x, 0.01), 0.54 / maxf(whole.size.y, 0.01))
	on.scale = Vector3(k, k, k * 0.10)
	on.position = Vector3(-whole.get_center().x * k, 0.355 - whole.get_center().y * k, 0.052 - whole.position.z * k * 0.10)
	out.rotation = Vector3(-0.42, 0.30, 0)  # Nearly towards whoever looks, and leaning back into the light.
	return out


## Cream paper, folded over at the top, with a band of glaze along the fold and the foot.
static func _packet_mesh() -> ArrayMesh:
	var m := MeshKit.new(5)
	m.stuff = "smooth"
	m.box(Vector3(0, 0.40, 0), Vector3(0.62, 0.80, 0.07), Color("fff6e0"))
	m.box(Vector3(0, 0.80, 0.010), Vector3(0.64, 0.17, 0.10), Color("d9694a"))
	m.box(Vector3(0, 0.715, 0.046), Vector3(0.62, 0.02, 0.035), Color("f0d9a6"))
	m.box(Vector3(0, 0.04, 0.004), Vector3(0.63, 0.07, 0.078), Color("2f6f78"))
	return m.mesh()


## A plant out of the ground, half grown, as it lies in the satchel. Grown it is add_plant().
static func young_job(id: String) -> Array:
	var body := PlantModels.body(id, 1)
	var high := body.get_aabb().end.y
	return [[body], maxf(0.7, maxf(high, body.get_aabb().size.x) * 1.15), high]


## What a plant bears, as large as it can be. On a tall one it hangs in one corner, and a coconut was a dot.
static func _gift_job(id: String) -> Array:
	var gift := PlantModels.gift(id)
	var box := gift.get_aabb()
	return [[gift], maxf(0.4, box.size.length() * 0.85), box.get_center()]


static func thing_job(content: Content, id: String, dye := "") -> Array:
	if dye.begins_with("~") and id in Arranging.HOLD:  # What stands in it is as tall as it likes.
		var whole := ObjectModels.whole(id, dye)
		var box := whole.get_aabb()
		return [[whole], maxf(0.62, box.size.length() * 0.80), box.get_center()]
	var size := content.size_of(id, 0)
	return [[ObjectModels.whole(id, dye)], maxf(maxf(size.x, size.y) * 1.0, ObjectModels.height(id) * 1.1), ObjectModels.height(id)]


## The key a garment's picture is kept under.
static func wear_key(id: String, dye: String) -> String:
	return "wear:%s:%s" % [id, dye]


## Garments hang down from their peg, so the camera looks at what is under it.
static func _hung_job(id: String, dye: String) -> Array:
	var hat: bool = Wardrobe.about(id).slot == "head"
	var mesh := ClothesModels.hung(id, dye)
	if hat:  # A wide brim lay over the hat's own name.
		return [[mesh], maxf(0.82, mesh.get_aabb().size.y * 1.15), Vector3(0, minf(-0.32, mesh.get_aabb().get_center().y), 0)]
	return [[mesh], 0.92, -0.86]


## Paints a dyed garment the first time it is needed. The plain one stands in until then.
static func add_garment(into: Dictionary, look: Look, parent: Node, id: String, dye: String) -> void:
	await add(into, look, parent, wear_key(id, dye), _hung_job(id, dye), into.get(wear_key(id, "")))


## Paints a dish the first time it is needed. There are too many to paint them all while the game opens.
static func add_dish(into: Dictionary, look: Look, parent: Node, id: String) -> void:
	await add(into, look, parent, "dish:" + id, [[FoodModels.bowl(id)], 0.50, 0.24], into.get("fire_ring"))


## A pot of one ware, for the potter's wheel.
static func add_ware(into: Dictionary, look: Look, parent: Node, id: String) -> void:
	if into.has("ware:" + id) or DisplayServer.get_name() == "headless":
		return
	var form := Pottery.form("pot", Wares.kind_of(id))
	await add(into, look, parent, "ware:" + id, [[PotteryModels.pot({"rings": form, "glaze": Pottery.WHITE, "ware": id})], 0.64, Pottery.height(form) * Pottery.GROWS * 1.15], null)


## What a lump can become at the potter's wheel, in bare clay.
static func add_shape(into: Dictionary, look: Look, parent: Node, what: String) -> void:
	if into.has("shape:" + what) or DisplayServer.get_name() == "headless":
		return
	var mesh := PotteryModels.made("clay_pot" if what == "pot" else Pottery.MAKES[what], Pottery.tidy({"rings": Pottery.form(what)}))
	var box := mesh.get_aabb()
	await add(into, look, parent, "shape:" + what, [[mesh], maxf(box.size.x, box.size.y) * 1.15, box.get_center()], null)


## Paints a piece of a room in one of its looks.
static func add_room(into: Dictionary, look: Look, parent: Node, style: String) -> void:
	await add(into, look, parent, "room:" + style, [[RoomModels.sample(style)], 2.5, 2.3], into.get("hut"))


## A plant as it stands when it is grown, with what it bears.
static func add_plant(into: Dictionary, look: Look, parent: Node, id: String) -> void:
	var high := PlantModels.height(id, 2)
	await add(into, look, parent, "plant:" + id, [[PlantModels.body(id, 2), PlantModels.gift(id)], maxf(0.8, high * 1.1), high], null)


## An animal at rest, or a crablet where `skin` is "".
static func add_animal(into: Dictionary, look: Look, parent: Node, key: String, skin: String) -> void:
	if into.has(key) or DisplayServer.get_name() == "headless":
		return
	var holder := Node3D.new()
	var box := AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.3, 0.4))
	if skin == "" or Animal.kinds("crablet").any(func(k: Dictionary) -> bool: return k.id == skin):
		holder.add_child(CreatureModels.crablet(look, skin))
	else:
		var a := Animal.make(look, skin, 0)
		a.clock = 1.0
		a.play("fly" if a.about.get("only_flies", false) else "rest")
		a.step(0.6)
		holder.add_child(a)
		box = a.box_now()
	await add(into, look, parent, key, [[], maxf(box.size.length() * 0.72, 0.05), box.get_center().y / 0.42, holder], null)


static func add(into: Dictionary, look: Look, parent: Node, key: String, job: Array, meanwhile: Variant) -> void:
	if into.has(key) or DisplayServer.get_name() == "headless":
		return
	into[key] = meanwhile
	await parent.get_tree().process_frame  # Asked for while a page is being drawn, it was painted before its camera had been put in place.
	var view := _stage(look, parent, job[0], job[1], job[2], job[4]) if job.size() > 4 else _stage(look, parent, job[0], job[1], job[2])
	if job.size() > 3:
		view.get_child(0).add_child(job[3])
	await parent.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = view.get_texture().get_image()
	if picture:
		if look.night > 0.0:  # The light of the garden falls on these as well, and at night they would hardly show on a tray.
			picture.convert(Image.FORMAT_RGBA8)
			picture.adjust_bcs(1.0 + 0.8 * look.night, 1.0, 1.0 + 0.2 * look.night)
		into[key] = ImageTexture.create_from_image(picture)
	view.queue_free()


## `full` is what Carry.looks() says, and `pack` what Carry.on_back() does. A pack is painted when it is first wanted.
static func satchel_key(full: int, pack := "") -> String:
	return "satchel" + ("" if pack == "" else ":" + pack) + ["", "_half", "_full"][full]


static func pack_job(full: int, pack: String) -> Array:
	return [[PackModels.shown(pack, full)], 1.0, 0.8]


static func _satchel_mesh(full := 0) -> ArrayMesh:
	var m := MeshKit.new(8)
	var hide := Color("b8763f")
	m.ball(Vector3(0, 0.30, 0), Vector3(0.42, 0.31, 0.20), func(_u: float, _v: float, p: Vector3) -> Color:
		return hide.darkened(0.25).lerp(hide, smoothstep(0.02, 0.4, p.y)), 18, 12)
	m.surf(16, 8, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		var a := lerpf(-0.5, 1.75, v)
		return Vector3(x * 0.41 * (1.0 - 0.18 * v * absf(x)), 0.36 + cos(a) * 0.26 - 0.05 * x * x * v, sin(a) * 0.235 + 0.015),
		func(u: float, v: float, _p: Vector3) -> Color:
			return Color("f0d9a6") if absf(u - 0.5) > 0.47 or v > 0.95 else Color("d08c4c"), false, false)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * 0.17, 0.25, 0.235), Vector3(0.07, 0.17, 0.035), Color("7a4a30"))
		m.ball(Vector3(s * 0.17, 0.19, 0.26), 0.035, Color("f3d078"), 8, 6)
	m.tube([Vector3(-0.38, 0.42, 0), Vector3(-0.34, 0.78, -0.02), Vector3(0, 0.93, -0.04), Vector3(0.34, 0.78, -0.02), Vector3(0.38, 0.42, 0)], [0.035, 0.035, 0.035, 0.035, 0.035], Color("7a4a30"), 6, 18)
	m.blade(Vector3(0.24, 0.52, -0.05), Vector3(0.16, 0.42, 0.0), 0.13, Color("5f9d4c"), Color("c3d873"), 0.3, 0.0)
	m.blade(Vector3(0.2, 0.52, -0.05), Vector3(0.02, 0.46, 0.0), 0.12, Color("4f8a45"), Color("b3ca74"), 0.3, 0.0)
	var wood := Color("b99a74")
	for i: int in [0, 2, 5][full]:  # Driftwood out of the top, a sheaf of grass and stones under the flap.
		var x := -0.27 + i * 0.125
		var end := Vector3(x * 1.25, 0.73 + 0.045 * (i * 3 % 4), -0.13 + 0.04 * (i % 2))
		m.stick(Vector3(x, 0.40, -0.08), end, 0.047, m.vary(wood, 0.10), 8)
		m.ball(end, 0.047, Color("ecd6ae"), 8, 5)
	if full == 2:
		for k in 5:
			m.tube([Vector3(0.30, 0.45, -0.02), Vector3(0.36 + k * 0.012, 0.66, 0.02), Vector3(0.36 + k * 0.045, 0.86 - 0.02 * k, 0.05)], [0.022, 0.020, 0.008], m.vary(Color("dfb95e"), 0.08), 6, 6)
		for k in 3:
			m.ball([Vector3(-0.30, 0.60, 0.07), Vector3(-0.13, 0.645, 0.08), Vector3(0.06, 0.635, 0.09)][k], [Vector3(0.10, 0.075, 0.09), Vector3(0.115, 0.085, 0.09), Vector3(0.10, 0.07, 0.09)][k], m.vary(HomeKit.STONE, 0.06), 10, 7, 0.04)
	return m.mesh()


## The settings: a brass cog standing up, because that is the shape people look for.
static func _cog_mesh() -> ArrayMesh:
	var m := MeshKit.new(3)
	var brass := Color("e0a94e")
	var ring := []
	var thick := []
	for i in 19:  # Past its own beginning, with narrower ends, so no gap shows where they meet.
		var a := i * TAU / 16.0
		ring.append(Vector3(cos(a) * 0.21, 0.36 + sin(a) * 0.21, 0))
		thick.append(0.095 if i in range(1, 18) else 0.080)
	m.tube(ring, thick, brass, 9, 36)
	for i in 8:
		var a := i * TAU / 8.0
		m.box(Vector3(cos(a) * 0.33, 0.36 + sin(a) * 0.33, 0), Vector3(0.13, 0.14, 0.14), brass.lightened(0.12), Vector3(0, 0, a))
	return m.mesh()


## A hand mirror in a coral frame, for how you look.
static func _mirror_mesh() -> ArrayMesh:
	var m := MeshKit.new(3)
	var coral := Color("d9694a")
	m.ball(Vector3(0, 0.50, -0.01), Vector3(0.27, 0.30, 0.055), coral, 20, 8)
	m.ball(Vector3(0, 0.50, 0.035), Vector3(0.20, 0.23, 0.030), Color("bfe0e2"), 18, 6)
	m.stick(Vector3(-0.09, 0.47, 0.066), Vector3(0.03, 0.62, 0.066), 0.016, Color("f4fbfa"), 6)
	m.tube([Vector3(0, 0.24, 0), Vector3(0, 0.10, 0), Vector3(0, -0.04, 0)], [0.050, 0.042, 0.058], coral, 10, 5)
	m.ball(Vector3(0, -0.05, 0), 0.062, Color("f0a078"), 10, 6)
	return m.mesh()


## Making things: a mallet leaning on a peg.
static func _mallet_mesh() -> ArrayMesh:
	var m := MeshKit.new(3)
	m.tube([Vector3(-0.24, 0.02, 0), Vector3(0.14, 0.50, 0)], [0.045, 0.040], Color("c4a77f"), 9, 1)
	var along := Vector3(0.785, -0.620, 0)
	m.tube([Vector3(0.14, 0.50, 0) - along * 0.24, Vector3(0.14, 0.50, 0) - along * 0.20, Vector3(0.14, 0.50, 0) + along * 0.20, Vector3(0.14, 0.50, 0) + along * 0.24], [0.115, 0.135, 0.135, 0.115], Color("8a5a3c"), 14, 3)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(0.14, 0.50, 0) + along * s * 0.15, Vector3(0.14, 0.50, 0) + along * s * 0.115], [0.145, 0.145], Color("e0a94e"), 14, 1)
	m.stick(Vector3(0.28, 0.0, 0.10), Vector3(0.28, 0.26, 0.10), 0.055, Color("a98a66"), 9)
	return m.mesh()


## The crab book: sea green, with a shell on the front.
static func _book_mesh() -> ArrayMesh:
	var m := MeshKit.new(3)
	m.box(Vector3(0, 0.03, 0), Vector3(0.56, 0.03, 0.66), Color("2f6f78"))
	m.box(Vector3(0.01, 0.12, 0), Vector3(0.52, 0.16, 0.62), Color("f3e6c8"))
	m.box(Vector3(0, 0.22, 0), Vector3(0.56, 0.03, 0.66), Color("3f8790"))
	m.ball(Vector3(0, 0.24, 0.02), Vector3(0.16, 0.05, 0.14), Color("f2b8a0"), 12, 5)
	m.ball(Vector3(0.03, 0.28, -0.02), Vector3(0.08, 0.04, 0.07), Color("d98a6e"), 9, 4)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.06, 0.26, 0.17), 0.03, Color("2b2430"), 6, 4)
	return m.mesh()


## Two small people side by side, in two different hats.
static func _friends_mesh() -> ArrayMesh:
	var m := MeshKit.new(3)
	for s: float in [-1.0, 1.0]:
		var coat := Color("e0a52e") if s < 0.0 else Color("3f8790")
		var hat := Color("d9694a") if s < 0.0 else Color("f0d9a6")
		var x := s * 0.19
		m.tube([Vector3(x, 0.02, 0), Vector3(x, 0.34, 0)], [0.17, 0.10], coat, 12, 2)
		m.ball(Vector3(x, 0.45, 0), Vector3(0.135, 0.125, 0.125), Color("d9a07a"), 12, 8)
		m.ball(Vector3(x, 0.545, 0), Vector3(0.20, 0.03, 0.20), hat, 14, 4)
		m.ball(Vector3(x, 0.575, 0), Vector3(0.12, 0.085, 0.12), hat, 12, 6)
	return m.mesh()


## Two arrows that pass each other, one going and one coming.
static func _swap_mesh() -> ArrayMesh:
	var m := MeshKit.new(3)
	for s: float in [-1.0, 1.0]:
		var color := Color("d9694a") if s > 0.0 else Color("f0d9a6")
		var y := 0.32 + s * 0.15
		m.tube([Vector3(-s * 0.32, y, 0), Vector3(s * 0.10, y, 0)], [0.062, 0.062], color, 10, 2)
		m.tube([Vector3(s * 0.08, y, 0), Vector3(s * 0.10, y, 0), Vector3(s * 0.36, y, 0)], [0.05, 0.155, 0.012], color, 12, 2)
	return m.mesh()


## A small camera of driftwood and glazed clay, with a cream rim round its glass.
static func _camera_mesh() -> ArrayMesh:
	var m := MeshKit.new(3)
	m.box(Vector3(0, 0.30, 0), Vector3(0.74, 0.46, 0.26), Color("2f7f86"), Vector3.ZERO, 0.02)
	m.box(Vector3(0, 0.10, 0), Vector3(0.78, 0.09, 0.30), Color("b98a56"))
	m.box(Vector3(0, 0.51, 0), Vector3(0.78, 0.08, 0.30), Color("b98a56"))
	m.box(Vector3(-0.02, 0.60, 0), Vector3(0.24, 0.13, 0.22), Color("2f7f86"), Vector3.ZERO, 0.02)
	m.ball(Vector3(-0.27, 0.57, 0.02), Vector3(0.07, 0.05, 0.07), Color("d9694a"), 12, 6)
	m.ball(Vector3(-0.02, 0.30, 0.13), Vector3(0.215, 0.215, 0.09), Color("fdf6e6"), 22, 10)
	m.ball(Vector3(-0.02, 0.30, 0.18), Vector3(0.165, 0.165, 0.08), Color("1c3b48"), 22, 10)
	m.ball(Vector3(-0.08, 0.36, 0.25), Vector3(0.045, 0.045, 0.02), Color("dff0f2"), 10, 6)
	m.ball(Vector3(0.28, 0.41, 0.13), Vector3(0.05, 0.05, 0.03), Color("f0d9a6"), 10, 6)
	return m.mesh()


static func teapot(m: MeshKit) -> void:
	var glaze := Color("7fa9b0")
	m.ball(Vector3(0, 0.24, 0), Vector3(0.28, 0.23, 0.28), glaze, 16, 10)
	m.ball(Vector3(0, 0.46, 0), Vector3(0.15, 0.05, 0.15), glaze.lightened(0.15), 12, 5)
	m.ball(Vector3(0, 0.53, 0), 0.04, Color("d9694a"), 7, 5)
	m.tube([Vector3(0.22, 0.22, 0), Vector3(0.38, 0.30, 0), Vector3(0.46, 0.44, 0)], [0.07, 0.05, 0.035], glaze, 7, 6)
	m.tube([Vector3(-0.22, 0.36, 0), Vector3(-0.42, 0.34, 0), Vector3(-0.40, 0.16, 0), Vector3(-0.24, 0.12, 0)], [0.03, 0.03, 0.03, 0.03], glaze.darkened(0.1), 6, 10)


## A worn stone tile with a small crab and its house scratched into it.
static func worn_tile(m: MeshKit) -> void:
	var mark := Color("4f5a5a")
	m.box(Vector3(0, 0.09, 0), Vector3(0.78, 0.14, 0.62), Color("b9b6a4"), Vector3.ZERO, 0.03)
	m.ball(Vector3(0, 0.155, 0.08), Vector3(0.20, 0.02, 0.11), mark, 14, 4)
	m.box(Vector3(0, 0.162, -0.08), Vector3(0.17, 0.02, 0.13), mark)
	m.tube([Vector3(-0.14, 0.17, -0.13), Vector3(0, 0.17, -0.25), Vector3(0.14, 0.17, -0.13)], [0.02, 0.02, 0.02], mark, 5, 2)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.17, 0.165, 0.06), Vector3(s * 0.29, 0.165, 0.0), Vector3(s * 0.26, 0.165, -0.10)], [0.02, 0.02, 0.028], mark, 5, 6)
		for i in 2:
			m.stick(Vector3(s * (0.09 + 0.07 * i), 0.165, 0.15), Vector3(s * (0.13 + 0.09 * i), 0.165, 0.24), 0.014, mark, 4)


## One pane from an old lamp.
static func lamp_glass(m: MeshKit) -> void:
	var lead := Color("4b4a4a")
	m.box(Vector3(0, 0.36, 0), Vector3(0.44, 0.60, 0.03), Color("f2b45e"))
	m.box(Vector3(-0.10, 0.44, 0.018), Vector3(0.05, 0.34, 0.01), Color("ffe6b0"), Vector3(0, 0, -0.3))
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * 0.23, 0.36, 0), Vector3(0.05, 0.68, 0.07), lead)
		m.box(Vector3(0, 0.36 + s * 0.32, 0), Vector3(0.50, 0.05, 0.07), lead)


## `at` is how high the thing is, or the point to look at if it isn't in the middle.
static func _stage(look: Look, parent: Node, meshes: Array, width: float, at: Variant, from := Vector3(3.0, 3.4, 6.0)) -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(PIXELS, PIXELS)
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.msaa_3d = Viewport.MSAA_4X
	parent.add_child(view)
	var root := Node3D.new()
	view.add_child(root)
	for mesh: Mesh in meshes:
		look.put_mesh(mesh, root)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.look_at_from_position(Vector3(-2, 4, 3), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = width * 1.12
	camera.near = 0.1
	root.add_child(camera)
	var middle: Vector3 = at if at is Vector3 else Vector3(0, at * 0.42, 0)
	camera.look_at_from_position(middle + from, middle)
	var plain := Look.environment()
	plain.background_mode = Environment.BG_CLEAR_COLOR
	camera.environment = plain
	return view
