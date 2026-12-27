class_name Paintings
extends RefCounted
## Small pictures of the world, kept as a few hundred dabs of colour. They are made from a picture of the view, and any
## frame, easel or line can show one by its id. Saved in state.paintings as {id, w, h, dabs}, the oldest first, where
## `dabs` is two bytes of colour for each dab, a row at a time from the top left, as base64: about a kilobyte each.
## A thing that shows one keeps its id in its own look (HomeSet.keep), and no painting that something shows is ever let go.

const WIDE := 24
const HIGH := 18
const MOST := 24  ## Unless more than this are hung up or put by.


static func ensure(sim: Sim) -> void:
	if not sim.state.has("paintings"):
		sim.state.paintings = []
		sim.state.paintings_made = 0


static func all(sim: Sim) -> Array:
	return sim.state.get("paintings", [])


static func ids(sim: Sim) -> Array:
	return all(sim).map(func(p: Dictionary) -> String: return p.id)


## One painting, or {} if there is none by that id.
static func by_id(sim: Sim, id: String) -> Dictionary:
	for p: Dictionary in all(sim):
		if p.id == id:
			return p
	return {}


## What the player sees now, without any words or pictures on top. Something to go on with where nothing is drawn.
static func sight(look: Look) -> Image:
	if DisplayServer.get_name() != "headless":
		var seen := look.stage.get_texture().get_image()
		if seen != null and not seen.is_empty():
			return seen
	return picture({"w": WIDE, "h": HIGH, "dabs": PaintingModels.first_dabs()})


## Paints a picture and keeps it. Returns its id.
static func add(sim: Sim, image: Image, _now := 0.0) -> String:
	ensure(sim)
	sim.state.paintings_made = int(sim.state.paintings_made) + 1
	var id := "p%d" % int(sim.state.paintings_made)
	var list: Array = sim.state.paintings
	list.append({"id": id, "w": WIDE, "h": HIGH, "dabs": dabs_of(image)})
	while list.size() > MOST:
		var spare := list.slice(0, -1).filter(func(p: Dictionary) -> bool: return not is_shown(sim, p.id))
		if spare.is_empty():
			break
		list.erase(spare[0])
	sim.dirty = true
	return id


static func remove(sim: Sim, id: String) -> void:
	all(sim).erase(by_id(sim, id))
	sim.dirty = true


## Whether anything at home or in the satchel shows it. `but` is the uid of a thing that doesn't count.
static func is_shown(sim: Sim, id: String, but := -2) -> bool:
	for item: Dictionary in Rooms.items(sim) + sim.state.bag.stored_items:
		if Layered.parts(item).any(func(p: Variant) -> bool: return p is Dictionary and int(item.get("uid", -1)) != but and of_thing(p) == id):  # Framed.
			return true
		if item.get("look") is Dictionary and int(item.get("uid", -1)) != but:
			for value: Variant in item.look.values():
				if value is String and value == id or value is Array and value.any(func(v: Variant) -> bool: return v is String and (v == id or v.ends_with(":" + id))):
					return true
	return false


## The player's own picture on this thing or on what it is made of, as its id, or "".
static func of_thing(item: Dictionary) -> String:
	var look: Variant = item.get("look")
	if item.get("id") == "painting" and look is Dictionary and look.get("painting") is String:
		return look.painting
	for part: Variant in Layered.parts(item):
		if part is Dictionary and of_thing(part) != "":
			return of_thing(part)
	return ""


## The middle of a picture as dabs. Pale or dark ones are stretched, so that every painting has some of each.
static func dabs_of(image: Image, w := WIDE, h := HIGH) -> String:
	var small := image.duplicate() as Image
	if small.is_compressed():
		small.decompress()
	small.convert(Image.FORMAT_RGB8)
	var size := small.get_size()
	var across := mini(size.x, roundi(size.y * float(w) / h))
	var down := mini(size.y, roundi(size.x * float(h) / w))
	small = small.get_region(Rect2i((size - Vector2i(across, down)) / 2, Vector2i(across, down)))
	if across > w * 2:
		small.generate_mipmaps()
	small.resize(w, h, Image.INTERPOLATE_TRILINEAR if small.has_mipmaps() else Image.INTERPOLATE_BILINEAR)
	var light := []
	for y in h:
		for x in w:
			light.append(small.get_pixel(x, y).get_luminance())
	light.sort()
	var low: float = light[int(light.size() * 0.04)]
	var high: float = maxf(light[int(light.size() * 0.96)], low + 0.25)
	var bytes := PackedByteArray()
	for y in h:
		for x in w:
			var c := small.get_pixel(x, y)
			var was := c.get_luminance()
			var to := lerpf(was, clampf(remap(was, low, high, 0.14, 0.94), 0.0, 1.0), 0.7)
			var k := to / maxf(was, 0.02)
			c = Color(to + (c.r * k - to) * 1.15, to + (c.g * k - to) * 1.15, to + (c.b * k - to) * 1.15).clamp()
			var n := roundi(c.r * 31.0) << 11 | roundi(c.g * 63.0) << 5 | roundi(c.b * 31.0)
			bytes.append(n >> 8)
			bytes.append(n & 255)
	return Marshalls.raw_to_base64(bytes)


## The colours in a painting. One that has been damaged comes out as far as it goes, and grey after that.
static func colours(painting: Dictionary) -> PackedColorArray:
	var out := PackedColorArray()
	var bytes := Marshalls.base64_to_raw(str(painting.get("dabs", "")))
	for i in int(painting.get("w", WIDE)) * int(painting.get("h", HIGH)):
		var n := bytes[i * 2] << 8 | bytes[i * 2 + 1] if i * 2 + 1 < bytes.size() else 0x8c51
		out.append(Color((n >> 11) / 31.0, (n >> 5 & 63) / 63.0, (n & 31) / 31.0))
	return out


## As a picture, for the cloth.
static func picture(painting: Dictionary) -> Image:
	var w := int(painting.w)
	var image := Image.create_empty(w, int(painting.h), false, Image.FORMAT_RGB8)
	var from := colours(painting)
	for i in from.size():
		image.set_pixel(i % w, i / w, from[i])
	return image


## A painting to hang up: facing +z about its middle, `width` by `height` metres. An unknown id gives the one every frame
## comes with.
static func mesh(sim: Sim, id: String, width: float, height: float) -> ArrayMesh:
	return PaintingModels.mesh(by_id(sim, id), width, height)
