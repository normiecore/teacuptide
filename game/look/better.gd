class_name Better
extends RefCounted
## Improved copies of the models, one file each in look/better/, made by scripts/improve-meshes.sh: rounder, with stored
## soft light in the colour's alpha, and with simpler copies that are drawn when the model is small on the screen. Each is
## read when it is first needed. A model made in code is known by its size and a few numbers, one from Blender by its name.

const FOLDER := "res://look/better"
const SHADES := "res://look/shades"  ## Rough copies of the same names, to throw their shadows with. See tests/store_shades.gd.
const SPARES := "res://look/spares"  ## Much simpler copies, for views with too much in them. See tools/spares.py.

static var _files := {}  ## Points and corners to the files that might be it: [path, tag].
static var _listed := false


## The improved copy of a mesh made in code, or null.
static func of(points: PackedVector3Array, colors: PackedColorArray, corners: int) -> ArrayMesh:
	_list()
	var some: Array = _files.get(Vector2i(points.size(), corners), [])
	if some.is_empty():
		return null
	var mine := signature(points, colors)
	var tag := tag_of(mine)
	for each: Array in some:
		if not _alike(each[1], tag):
			continue
		var kept := load(each[0]) as Resource
		var theirs: PackedFloat32Array = kept.get_meta("sign")
		var off := 0.0
		for i in mine.size():
			off = maxf(off, absf(mine[i] - theirs[i]))
		if off < 0.002:
			return _mesh(kept)
	return null


## A model that was not made in code.
static func named(id: String) -> ArrayMesh:
	return _mesh(load("%s/%s.res" % [FOLDER, id]))


## The arrays of a mesh and its simpler copies: [arrays, {how far off: corners}], and for some large ones the corners that
## throw its shadow. Those of an improved copy come from its file, because asking the graphics chip holds up the picture.
static func parts_of(mesh: Mesh) -> Array:
	if mesh.has_meta("from"):
		var kept := read(mesh.get_meta("from"))
		if mesh.has_meta("colors"):
			kept[0][Mesh.ARRAY_COLOR] = mesh.get_meta("colors")
		if mesh.has_meta("extras"):
			kept[0][Mesh.ARRAY_TEX_UV2] = mesh.get_meta("extras")
		return kept
	if mesh.has_meta("parts"):
		return mesh.get_meta("parts").duplicate(true)
	var parts := [mesh.surface_get_arrays(0), mesh.get_meta("simpler", {})]
	if mesh.has_meta("outline"):
		parts.append(mesh.get_meta("outline"))
	return parts


## The same mesh in other colours, still with its simpler copies.
static func repainted(mesh: Mesh, paint: Callable) -> ArrayMesh:
	var parts := parts_of(mesh)
	var colors: PackedColorArray = parts[0][Mesh.ARRAY_COLOR]
	paint.call(colors)
	parts[0][Mesh.ARRAY_COLOR] = colors
	var out := build(parts[0], parts[1])
	if mesh.has_meta("from"):
		out.set_meta("from", mesh.get_meta("from"))
		out.set_meta("colors", colors)
		if mesh.has_meta("extras"):
			out.set_meta("extras", mesh.get_meta("extras"))
	return out


## The same mesh, giving way to the wind otherwise: `sways` takes a point and says how much, as MeshKit.sway does.
static func swaying(mesh: Mesh, sways: Callable) -> ArrayMesh:
	var parts := parts_of(mesh)
	var at: PackedVector3Array = parts[0][Mesh.ARRAY_VERTEX]
	var extras: PackedVector2Array = parts[0][Mesh.ARRAY_TEX_UV2]
	for i in extras.size():
		extras[i].x = sways.call(at[i])
	parts[0][Mesh.ARRAY_TEX_UV2] = extras
	var out := build(parts[0], parts[1])
	if mesh.has_meta("from"):
		out.set_meta("from", mesh.get_meta("from"))
		out.set_meta("extras", extras)
		if mesh.has_meta("colors"):
			out.set_meta("colors", mesh.get_meta("colors"))
	return out


## The same mesh with some of its points elsewhere: `move` gets the points and the colours, and changes the points. It keeps
## its simpler copies, but it is another shape now, so nothing reads it from the file of the old one.
static func moved(mesh: Mesh, move: Callable) -> ArrayMesh:
	var parts := parts_of(mesh)
	var at: PackedVector3Array = parts[0][Mesh.ARRAY_VERTEX]
	move.call(at, parts[0][Mesh.ARRAY_COLOR])
	parts[0][Mesh.ARRAY_VERTEX] = at
	var out := build(parts[0], parts[1])
	out.set_meta("parts", parts)  # So that nobody has to ask the graphics chip for them.
	return out


static func build(arrays: Array, simpler: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	var flags := 0
	for slot: Array in [[Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT], [Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT]]:
		if arrays[slot[0]] != null:
			flags |= Mesh.ARRAY_CUSTOM_RG_FLOAT << slot[1]
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], simpler, flags)
	return m


## A mesh made while the game runs, with simpler copies of its own for when it is small on the screen. What is baked has
## better ones already. It takes a few thousandths of a second, so keep what comes back.
static func thinned(mesh: ArrayMesh) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var plain := []
	plain.resize(Mesh.ARRAY_MAX)
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
		plain[slot] = arrays[slot]
	var maker := ImporterMesh.new()
	maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, plain)
	maker.generate_lods(60.0, 25.0, [])
	if maker.get_surface_arrays(0)[Mesh.ARRAY_VERTEX].size() != plain[Mesh.ARRAY_VERTEX].size():
		return mesh  # It put in points of its own, which the rest knows nothing of.
	var simpler := {}
	for k in maker.get_surface_lod_count(0):
		simpler[maker.get_surface_lod_size(0, k)] = maker.get_surface_lod_indices(0, k)
	var out := build(arrays, simpler)
	out.set_meta("simpler", simpler)
	return out


## The corners to throw a shadow with: made for that by tools/bake.py, or the roughest copy that is no further off than
## Look.SHADOW_OFF, or everything. `parts` is what parts_of gives.
static func shade_of(parts: Array, off := Look.SHADOW_OFF) -> PackedInt32Array:
	if parts.size() > 2:
		return parts[2]
	var best := -1.0
	for each: float in parts[1]:
		if each <= off:
			best = maxf(best, each)
	return parts[1][best] if best >= 0.0 else parts[0][Mesh.ARRAY_INDEX]


## These corners as a mesh of its own, with only what a shadow needs.
static func rough(from: Array, corners: PackedInt32Array) -> ArrayMesh:
	return build(rough_arrays(from, corners), {})


## The arrays for that, which can be made beside the game.
static func rough_arrays(from: Array, corners: PackedInt32Array) -> Array:
	corners = corners.duplicate()
	var now := PackedInt32Array()  # Where each point went. Those that it doesn't use are left out.
	now.resize(from[Mesh.ARRAY_VERTEX].size())
	now.fill(-1)
	var used := PackedInt32Array()
	for i in corners.size():
		var p := corners[i]
		if now[p] < 0:
			now[p] = used.size()
			used.append(p)
		corners[i] = now[p]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		if from[slot] == null:
			continue
		var each: int = from[slot].size() / now.size()
		var all: Variant = from[slot].duplicate()
		all.resize(used.size() * each)
		for i in used.size():
			for k in each:
				all[i * each + k] = from[slot][used[i] * each + k]
		out[slot] = all
	out[Mesh.ARRAY_INDEX] = corners
	return out


# --- The files --------------------------------------------------------------------------------------------------------


static func keep(file: String, arrays: Array, simpler: Dictionary, sign: PackedFloat32Array, shade := PackedInt32Array()) -> void:
	var whole := var_to_bytes([arrays, simpler] if shade.is_empty() else [arrays, simpler, shade])
	var out := Resource.new()
	out.set_meta("sign", sign)
	out.set_meta("size", whole.size())
	out.set_meta("data", whole.compress(FileAccess.COMPRESSION_ZSTD))
	ResourceSaver.save(out, "%s/%s.res" % [FOLDER, file])


static func read(kept: Resource, spares := true) -> Array:
	var parts: Array = bytes_to_var((kept.get_meta("data") as PackedByteArray).decompress(kept.get_meta("size"), FileAccess.COMPRESSION_ZSTD))
	if kept.has_meta("shade"):
		parts.resize(3)
		parts[2] = kept.get_meta("shade")
	if spares and kept.has_meta("spares"):
		var more: Dictionary = kept.get_meta("spares")
		for off: float in more:
			for other: float in parts[1].keys():
				if other > off and parts[1][other].size() >= more[off].size():  # Further off, and yet no simpler.
					parts[1].erase(other)
			parts[1][off] = more[off]
	return parts


## The mesh holds on to its file, still packed small. Reading it again on another thread would leave something behind in
## Godot 4.8 each time.
static func _mesh(kept: Resource) -> ArrayMesh:
	var shade := SHADES.path_join(kept.resource_path.get_file())
	if ResourceLoader.exists(shade) and load(shade).get_meta("size") == kept.get_meta("size"):  # Or the model has changed since.
		kept.set_meta("shade", load(shade).get_meta("corners"))
	var spare := SPARES.path_join(kept.resource_path.get_file())
	if ResourceLoader.exists(spare) and load(spare).get_meta("size") == kept.get_meta("size"):
		kept.set_meta("spares", load(spare).get_meta("copies"))
	var parts := read(kept)
	var m := build(parts[0], parts[1])
	m.set_meta("from", kept)
	return m


static func _list() -> void:
	if _listed:
		return
	_listed = true
	if OS.has_environment("PLAIN"):  # For tests/collect.gd.
		return
	for file in ResourceLoader.list_directory(FOLDER):
		var p := file.get_basename().split("_")
		if p.size() == 4 and p[0].is_valid_int() and p[1].is_valid_int():
			_files.get_or_add(Vector2i(p[0].to_int(), p[1].to_int()), []).append([FOLDER.path_join(file), p[2]])


## A few numbers that tell one mesh from another, compared loosely because phones round sines differently.
static func signature(p: PackedVector3Array, c: PackedColorArray) -> PackedFloat32Array:
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var low := Vector3.INF
	var high := -Vector3.INF
	for i in p.size():
		a += p[i]
		b += Vector3(c[i].r, c[i].g, c[i].b)
		low = low.min(p[i])
		high = high.max(p[i])
	a /= p.size()
	b /= p.size()
	return PackedFloat32Array([a.x, a.y, a.z, b.x, b.y, b.z, low.x, low.y, low.z, high.x, high.y, high.z])


## The first six of those numbers in short, for the file's name: which files are worth opening.
static func tag_of(sign: PackedFloat32Array) -> String:
	var out := ""
	for i in 6:
		out += "%02x" % (roundi(sign[i] * (50.0 if i < 3 else 200.0)) & 255)
	return out


static func _alike(a: String, b: String) -> bool:
	for i in range(0, 12, 2):
		var off := absi(a.substr(i, 2).hex_to_int() - b.substr(i, 2).hex_to_int())
		if mini(off, 256 - off) > 1:
			return false
	return true
