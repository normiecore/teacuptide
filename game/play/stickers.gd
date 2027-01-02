class_name Stickers
extends Node
## Stickers for cards: whatever this home has made, grown, found and met, painted from the real models and cut out with a
## white edge. A flower is pressed and has none. An id says all that is needed to paint one again, so a card can be
## changed on another day: "made:hammock", "crab:stargazer grown 1", "folk:olive".

signal painted(id: String)

const PIXELS := 320
const SMALL := 112  ## For the tray.
const RIM := 8.0  ## Pixels of white round one.
const KINDS := ["shapes", "made", "grown", "found", "met"]

static var _shader: Shader

var game: Node
var _large := {}
var _small := {}
var _queue := []  ## [id, whether the large one is wanted]
var _painting := false


func _init(main: Node) -> void:
	game = main


# --- Which there are ----------------------------------------------------------------------------------------------


## Every sticker this home has, by kind. The newest comes first where the home knows when.
func all() -> Dictionary:
	var sim: Sim = game.sim
	var out := {"made": [], "grown": [], "found": [], "met": []}
	var made := {}
	_add(made, "made:", Deeds._dates(sim, "made"), func(id: String) -> bool: return sim.content.objects.has(id))
	_add(made, "wear:", Deeds._dates(sim, "sewed"), func(id: String) -> bool: return Wardrobe.garments().has(id) and not Knitted.is_knitted(id))
	_add(made, "dish:", Deeds._dates(sim, "cooked"), func(id: String) -> bool: return Kitchen.dishes().has(id))
	out.made = _newest(made)
	var grown := {}
	_add(grown, "grown:", Deeds._dates(sim, "grown"), func(id: String) -> bool: return sim.content.plants.has(id))
	out.grown = _newest(grown)
	var found := {}
	_add(found, "found:", Deeds._dates(sim, "found"), func(id: String) -> bool: return _is_find(id))
	for id: String in Materials.shown(sim):
		found["stuff:" + id] = 0.0
	out.found = _newest(found)
	var met := {"me": INF, "nipper": INF}
	for c: Dictionary in sim.crabs.mine():
		if SmallCrabModels.has(c.kind):
			met["crab:%s %s %d" % [c.kind, Crabs.form_of(c), int(c.glaze)]] = float(c.met_utc)
	for id: String in sim.crabs.data.book:
		if SmallCrabModels.has(id) and not met.keys().any(func(m: String) -> bool: return m.begins_with("crab:%s " % id)):
			met["crab:%s little %d" % [id, int(sim.crabs.data.book[id].glazes[0]) if not sim.crabs.data.book[id].glazes.is_empty() else 0]] = float(sim.crabs.data.book[id].met_utc)
	for who: String in Folk.people():
		if Folk.is_known(sim, who):
			met["folk:" + who] = 0.0
	for id: String in Named.all():
		if Named.is_met(sim, id):
			met["named:" + id] = float(Named.of(sim)[id].told.values().max()) if not Named.of(sim)[id].told.is_empty() else 0.0
	for id: String in Wildlife.met(sim):
		if Animal.exists(id):
			for kind: String in Wildlife.kinds_met(sim, id):
				met["animal:%s %s" % [id, kind]] = float(Wildlife.of(sim).met_utc[id])
	out.met = _newest(met)
	return out


func _is_find(id: String) -> bool:
	return game.words.keepsakes.has(id) or Plates.is_one(id)


static func _add(to: Dictionary, before: String, dates: Dictionary, is_one: Callable) -> void:
	for id: String in dates:
		if is_one.call(id):
			to[before + id] = float(dates[id])


static func _newest(dates: Dictionary) -> Array:
	var ids := dates.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return dates[a] > dates[b] if dates[a] != dates[b] else a < b)
	return ids


# --- Their pictures -----------------------------------------------------------------------------------------------


## As it goes on a card, or null until it has been painted. `painted` says when.
func large(id: String) -> Texture2D:
	if not _large.has(id):
		_want(id, true)
	return _large.get(id)


## As it lies on the tray.
func small(id: String) -> Texture2D:
	if not _small.has(id):
		_want(id, false)
	return _small.get(id)


## Until everything on a card has been painted, or can't be.
func ready_for(design: Dictionary) -> void:
	for item: Dictionary in design.items:
		if item.k == "sticker":
			large(item.id)
	while _queue.any(func(q: Array) -> bool: return q[1]) or _painting and not _queue.is_empty():
		await get_tree().process_frame


## The large ones are let go with the card they were on.
func rest() -> void:
	_queue.clear()
	_large.clear()


func _want(id: String, whole: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var i := _queue.find_custom(func(q: Array) -> bool: return q[0] == id)
	if i >= 0:
		_queue[i][1] = _queue[i][1] or whole
	elif whole:
		_queue.push_front([id, true])
	else:
		_queue.append([id, false])
	if not _painting:
		_paint()


func _paint() -> void:
	_painting = true
	while not _queue.is_empty():
		var next: Array = _queue[0]
		var image := await _picture(next[0])
		_queue.erase(next)
		if image == null:
			image = Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)  # Nothing to see, and it isn't asked for again.
		if next[1]:
			var whole: Image = image.duplicate()
			whole.generate_mipmaps()
			_large[next[0]] = ImageTexture.create_from_image(whole)
		image.resize(SMALL, SMALL, Image.INTERPOLATE_LANCZOS)
		_small[next[0]] = ImageTexture.create_from_image(image)
		painted.emit(next[0])
	_painting = false


func _picture(id: String) -> Image:
	var job := job_of(id)
	if job.is_empty():
		return null
	var stage := Thumbs._stage(game.look, self, job[0], job[1] * 1.08, job[2], job[4] if job.size() > 4 else Vector3(3.0, 3.4, 6.0))
	stage.size = Vector2i.ONE * PIXELS
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if job.size() > 3 and job[3]:
		stage.get_child(0).add_child(job[3])
	var cut := SubViewport.new()
	cut.size = Vector2i.ONE * PIXELS
	cut.transparent_bg = true
	cut.disable_3d = true
	cut.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(cut)
	var on := TextureRect.new()
	on.texture = stage.get_texture()
	on.size = Vector2.ONE * PIXELS
	on.material = _scissors(0.0 if id.begins_with("grown:") else RIM)
	cut.add_child(on)
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := cut.get_texture().get_image()
	stage.queue_free()
	cut.queue_free()
	if out:
		out.convert(Image.FORMAT_RGBA8)
	return out


## Cuts it out. The picture comes mixed with the black behind it, so its colour is taken as it is and white is put under it.
static func _scissors(rim: float) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """shader_type canvas_item;
render_mode blend_disabled;
uniform float rim;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float near = c.a;
	if (rim > 0.0) {
		for (int i = 0; i < 24; i++) {
			float a = float(i) * TAU / 24.0;
			vec2 way = vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE * rim;
			near = max(near, max(texture(TEXTURE, UV + way).a, texture(TEXTURE, UV + way * 0.55).a));
		}
		COLOR = vec4((c.rgb + vec3(0.995, 0.985, 0.955) * (near - c.a)) / max(near, 0.004), near);
	} else {
		COLOR = vec4(c.rgb / max(c.a, 0.004), c.a);
	}
}"""
	var out := ShaderMaterial.new()
	out.shader = _shader
	out.set_shader_parameter("rim", rim)
	return out


## What to paint, as Thumbs has it, or [] for something this build doesn't know.
func job_of(id: String) -> Array:
	var kind := id.get_slice(":", 0)
	var what := id.trim_prefix(kind + ":")
	match kind:
		"made":
			return Thumbs.thing_job(game.content, what) if game.content.objects.has(what) else []
		"wear":
			return Thumbs._hung_job(what, "") if Wardrobe.garments().has(what) and not Knitted.is_knitted(what) else []
		"dish":
			return [[FoodModels.bowl(what)], 0.50, 0.24] if Kitchen.dishes().has(what) else []
		"grown":
			return Thumbs._gift_job(what) if game.content.plants.has(what) else []
		"found":
			return _whole(FoodModels.keepsake(what)) if _is_find(what) else []
		"stuff":
			return _whole(Scenery.pickup(what).mesh() if what in Materials.PLAIN else PatchModels.gift(what)) if what in Materials.ALL else []
	var holder := Node3D.new()
	match kind:
		"me":
			var who: Variant = JSON.parse_string(what) if id != "me" else {"looks": game.sim.state.get("looks"), "on": DrawnAgain._worn(game.sim)}
			who = who if who is Dictionary else {}  # With more after the "me" it is a friend, on a card they gave (core/given_cards.gd).
			var p := PersonModel.new()
			holder.add_child(p)
			p.looks = HeadModels.tidy(who.get("looks"))
			p.build(game.look)
			p.dress(AlbumView._worn(who), true)
			p.step(0.4, false)
			return _person(holder)
		"folk":
			if what in FolkModels.ALL:
				var p := FolkModels.make(game.look, what)
				holder.add_child(p)
				p.step(0.1, false)
				return _person(holder)
		"nipper":
			holder.add_child(CreatureModels.nipper(game.look))
			return [[], 1.0, Vector3(0, 0.36, 0), holder, Faces.FROM]
		"crab":
			var parts := what.split(" ")
			if parts.size() == 3 and SmallCrabModels.has(parts[0]):
				var age := parts[1].get_slice("_", 0)
				holder.free()
				return _whole(SmallCrabModels.get_mesh(parts[0], age, parts[1].get_slice("_", 1) if age == "grand" else "", int(parts[2]), "all", game.crabs._flower()))
		"named":
			if Named.all().has(what):
				holder.free()
				return Faces._job(game, id)
		"animal":
			var one := what.get_slice(" ", 0)
			if Animal.exists(one) and Wildlife.all().has(one):
				var of: Array = Wildlife.all()[one].kinds
				var job := Faces._of_animal(holder, Animal.make(game.look, one, maxi(0, of.find_custom(func(k: Dictionary) -> bool: return k.id == what.get_slice(" ", 1)))))
				if what.get_slice(" ", 2) == "side":  # A fish on a playing card (play/table/fish_look.gd).
					var middle: Vector3 = holder.basis.inverse() * (job[2] as Vector3)
					holder.rotation.y = 1.35
					job[2] = holder.basis * middle
				return job
	holder.free()
	return []


static func _person(holder: Node3D) -> Array:
	holder.rotation.y = 0.25
	return [[], 2.1, Vector3(0, 0.98, 0), holder, Faces.FROM]


static func _whole(mesh: Mesh) -> Array:
	var box := mesh.get_aabb()
	return [[mesh], maxf(box.size.length() * 0.82, 0.05), box.get_center()]
