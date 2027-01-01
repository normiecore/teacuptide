extends SceneTree
## Carries the improved models out to tools/spares.py, and the spare copies it makes of them back into look/spares/.
## scripts/improve-meshes.sh runs it last. Run with -- out FILE [all], then with -- in FILE.
## With -- mend it goes over those that are stored, and puts back what should never have been left out.

const WIDEST := 100.0  ## Metres. Land and sky do without.
const PANE := 0.04  ## Square metres, both sides together. Something flat and this large, such as a pane of glass, is always put back.
const LOST := 0.15  ## The part of its surface that a copy may be without. What tools/spares.py left out beyond that goes back.
const MOST_BACK := 300  ## With no more triangles than this.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(Better.SPARES)
	if args[0] == "out":
		_out(args[1], "all" in args)
	elif args[0] == "mend":
		_mend_all()
	else:
		_in(args[1])
	quit()


func _out(to: String, all: bool) -> void:
	var wanted := {}
	for file in ResourceLoader.list_directory(Better.FOLDER):
		wanted[file] = true
	for file in ResourceLoader.list_directory(Better.SPARES):
		if not wanted.has(file) or all or load(Better.SPARES.path_join(file)).get_meta("size") != load(Better.FOLDER.path_join(file)).get_meta("size"):
			DirAccess.remove_absolute(Better.SPARES.path_join(file))
	var models := []
	for file: String in wanted:
		if FileAccess.file_exists(Better.SPARES.path_join(file)):
			continue
		var kept := load(Better.FOLDER.path_join(file)) as Resource
		var parts := Better.read(kept, false)
		var box := AABB(parts[0][Mesh.ARRAY_VERTEX][0], Vector3.ZERO)
		for at: Vector3 in parts[0][Mesh.ARRAY_VERTEX]:
			box = box.expand(at)
		if box.get_longest_axis_size() <= WIDEST:
			models.append([file, kept.get_meta("size"), parts])
	var f := FileAccess.open(to, FileAccess.WRITE)
	f.store_buffer("MODELS2\n".to_ascii_buffer())
	f.store_32(models.size())
	for each: Array in models:
		var a: Array = each[2][0]
		var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var rows := {"vertex": [3, a[Mesh.ARRAY_VERTEX]], "normal": [3, a[Mesh.ARRAY_NORMAL]], "color": [4, colors], "uv2": [2, a[Mesh.ARRAY_TEX_UV2]]}
		for more: Array in [["uv", 2, Mesh.ARRAY_TEX_UV], ["custom0", 2, Mesh.ARRAY_CUSTOM0], ["custom1", 2, Mesh.ARRAY_CUSTOM1]]:
			if a[more[2]] != null:
				rows[more[0]] = [more[1], a[more[2]]]
		var whole := {"index": a[Mesh.ARRAY_INDEX]}
		for off: float in each[2][1]:
			whole["simpler %f" % off] = each[2][1][off]
		var facts := {"file": each[0], "size": each[1]}
		f.store_32(rows.size() + whole.size() + facts.size())
		for name: String in rows:
			_head(f, name, "f", rows[name][0], colors.size(), rows[name][1].to_byte_array())
		for name: String in whole:
			_head(f, name, "i", 1, whole[name].size(), whole[name].to_byte_array())
		for name: String in facts:
			var text := JSON.stringify(facts[name]).to_utf8_buffer()
			_head(f, name, "j", 0, text.size(), text)
	print("%d models have no spare copies" % models.size())


func _head(f: FileAccess, name: String, kind: String, across: int, rows: int, bytes: PackedByteArray) -> void:
	f.store_8(name.length())
	f.store_buffer(name.to_ascii_buffer())
	f.store_8(kind.unicode_at(0))
	f.store_32(across)
	f.store_32(rows)
	f.store_buffer(bytes)


func _in(from: String) -> void:
	var f := FileAccess.open(from, FileAccess.READ)
	f.get_buffer(8)
	var count := f.get_32()
	for i in count:
		var out := Resource.new()
		var copies := {}
		var file := ""
		for n in f.get_32():
			var named := f.get_buffer(f.get_8()).get_string_from_ascii()
			var kind := char(f.get_8())
			var across := f.get_32()
			var rows := f.get_32()
			var bytes := f.get_buffer(rows if kind == "j" else rows * across * 4)
			if named == "file":
				file = JSON.parse_string(bytes.get_string_from_utf8())
			elif named == "size":
				out.set_meta("size", int(JSON.parse_string(bytes.get_string_from_utf8())))
			else:
				copies[named.to_float()] = bytes.to_int32_array()
		if not file.begins_with("plant_"):  # There are hundreds, and nobody misses a leaf from that far.
			put_back(Better.read(load(Better.FOLDER.path_join(file)), false), copies)
		out.set_meta("copies", copies)  # Without any, it still says that there are none to be had.
		ResourceSaver.save(out, Better.SPARES.path_join(file), ResourceSaver.FLAG_COMPRESS)
	print("%d models have spare copies stored" % count)


func _mend_all() -> void:
	var mended := 0
	var more := 0
	for file in ResourceLoader.list_directory(Better.SPARES):
		var kept := load(Better.SPARES.path_join(file)) as Resource
		var whole := load(Better.FOLDER.path_join(file)) as Resource
		if file.begins_with("plant_") or whole == null or kept.get_meta("size") != whole.get_meta("size"):
			continue
		var copies: Dictionary = kept.get_meta("copies").duplicate()
		var added := put_back(Better.read(whole, false), copies)
		if added > 0:
			mended += 1
			more += added
			kept.set_meta("copies", copies)
			ResourceSaver.save(kept, Better.SPARES.path_join(file), ResourceSaver.FLAG_COMPRESS)
	print("%d models have something put back, %d triangles in all" % [mended, more])


## Which piece each point belongs to, where a piece is whatever hangs together.
static func pieces(points: PackedVector3Array, corners: PackedInt32Array) -> PackedInt32Array:
	var spots := {}
	var spot := PackedInt32Array()
	spot.resize(points.size())
	for i in points.size():
		spot[i] = spots.get_or_add(Vector3i((points[i] * 2000.0).round()), spots.size())
	var up := PackedInt32Array(range(spots.size()))
	for t in range(0, corners.size(), 3):
		for e: int in [1, 2]:
			up[_top(up, spot[corners[t]])] = _top(up, spot[corners[t + e]])
	for i in points.size():
		spot[i] = _top(up, spot[i])
	return spot


static func _top(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		i = up[i]
	return i


## {piece: [surface, whether it is flat, first corner]}
static func sizes(points: PackedVector3Array, corners: PackedInt32Array, piece: PackedInt32Array) -> Dictionary:
	var out := {}
	for t in range(0, corners.size(), 3):
		var across := (points[corners[t + 1]] - points[corners[t]]).cross(points[corners[t + 2]] - points[corners[t]])
		var of: Array = out.get_or_add(piece[corners[t]], [0.0, true, across.normalized()])
		of[0] += across.length() * 0.5
		if across.length() > 0.00001 and absf(across.normalized().dot(of[2])) < 0.98:
			of[1] = false
	return out


## What a copy is without: {piece: [surface, flat, ...]}.
static func missing(all: Dictionary, piece: PackedInt32Array, corners: PackedInt32Array) -> Dictionary:
	var out := all.duplicate()
	for i in corners:
		out.erase(piece[i])
	return out


## A spare copy may be rough, but a roof keeps its glass and a frame its posts. Returns how many triangles that took.
static func put_back(parts: Array, copies: Dictionary) -> int:
	var points: PackedVector3Array = parts[0][Mesh.ARRAY_VERTEX]
	var corners: PackedInt32Array = parts[0][Mesh.ARRAY_INDEX]
	var piece := pieces(points, corners)
	var all := sizes(points, corners, piece)
	var surface := 0.0
	for each: Array in all.values():
		surface += each[0]
	var added := 0
	for off: float in copies:
		var copy: PackedInt32Array = copies[off].duplicate()
		var gone := missing(all, piece, copy)
		if gone.is_empty():
			continue
		var best := {}  # Each as the roughest of the better copies has it.
		for from: PackedInt32Array in [corners] + parts[1].values():
			var has := {}
			for t in range(0, from.size(), 3):
				if gone.has(piece[from[t]]):
					(has.get_or_add(piece[from[t]], []) as Array).append_array([from[t], from[t + 1], from[t + 2]])
			for each: int in has:
				if not best.has(each) or has[each].size() < best[each].size():
					best[each] = has[each]
		var lost := 0.0
		for each: int in gone:
			lost += gone[each][0]
		var order := best.keys()  # What shows most for its triangles.
		order.sort_custom(func(a: int, b: int) -> bool: return gone[a][0] * best[b].size() > gone[b][0] * best[a].size())
		var left := MOST_BACK
		for each: int in order:
			var flat: bool = gone[each][1] and gone[each][0] >= PANE
			if flat or lost > surface * LOST and best[each].size() / 3 <= left:
				lost -= gone[each][0]
				if not flat:
					left -= best[each].size() / 3
			else:
				best.erase(each)
		for each: int in best:
			copy.append_array(PackedInt32Array(best[each]))
			added += best[each].size() / 3
		copies[off] = copy
	return added
