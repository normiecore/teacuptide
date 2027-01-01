class_name FilmFile
extends RefCounted
## A film as one file that phones and computers can play: a QuickTime movie in which every frame is a JPEG picture of its own.
## Made and read here, with nothing from outside, so it can also be played in the game without the phone's own player.

const MOST := 400  ## Frames that are read, whatever a file says.


## The file, from frames as JPEG, all `size` large.
static func written(frames: Array, size: Vector2i, a_second: int) -> PackedByteArray:
	if frames.is_empty():
		return PackedByteArray()
	var head := _atom("ftyp", "qt  ".to_ascii_buffer() + _n([0x200]) + "qt  ".to_ascii_buffer())
	var inside := PackedByteArray()
	var sizes := []
	for f: PackedByteArray in frames:
		inside.append_array(f)
		sizes.append(f.size())
	var one: int = 600 / a_second  # How long one is shown, in six hundredths of a second.
	var all := one * frames.size()
	var flat := _n([0x10000, 0, 0, 0, 0x10000, 0, 0, 0, 0x40000000])  # Neither turned nor moved.
	var looks := _n([size.x * 65536, size.y * 65536])
	var picture := _n([0]) + _h([0, 1, 0, 0]) + _n([0, 0, 512]) + _h([size.x, size.y]) + _n([72 * 65536, 72 * 65536, 0]) + _h([1]) + _name("Photo - JPEG", 32) + _h([24, -1])
	var table := _atom("stsd", _n([0, 1]) + _atom("jpeg", picture)) \
			+ _atom("stts", _n([0, 1, frames.size(), one])) \
			+ _atom("stsc", _n([0, 1, 1, frames.size(), 1])) \
			+ _atom("stsz", _n([0, 0, frames.size()] + sizes)) \
			+ _atom("stco", _n([0, 1, head.size() + 8]))
	var here := _atom("dinf", _atom("dref", _n([0, 1]) + _atom("url ", _n([1]))))
	var media := _atom("mdhd", _n([0, 0, 0, 600, all]) + _h([0, 0])) \
			+ _atom("hdlr", _n([0]) + "mhlrvide".to_ascii_buffer() + _n([0, 0, 0]) + PackedByteArray([0])) \
			+ _atom("minf", _atom("vmhd", _n([1]) + _h([0, 0, 0, 0])) + _atom("hdlr", _n([0]) + "dhlrurl ".to_ascii_buffer() + _n([0, 0, 0]) + PackedByteArray([0])) + here + _atom("stbl", table))
	var track := _atom("tkhd", _n([7, 0, 0, 1, 0, all, 0, 0]) + _h([0, 0, 0, 0]) + flat + looks) + _atom("mdia", media)
	var movie := _atom("mvhd", _n([0, 0, 0, 600, all, 0x10000]) + _h([256, 0]) + _n([0, 0]) + flat + _n([0, 0, 0, 0, 0, 0, 2])) + _atom("trak", track)
	return head + _atom("mdat", inside) + _atom("moov", movie)


## Its frames as JPEG, in order, or [] for a file that isn't one of these.
static func frames(file: PackedByteArray) -> Array:
	var movie := _find(file, 0, file.size(), ["moov", "trak", "mdia", "minf", "stbl"])
	var sizes := _find(file, movie.x, movie.y, ["stsz"])
	var starts := _find(file, movie.x, movie.y, ["stco"])
	if sizes.y - sizes.x < 12 or starts.y - starts.x < 12:
		return []
	var many := _read(file, sizes.x + 8)
	var at := _read(file, starts.x + 8)
	var out := []
	for i in mini(many, MOST):
		if sizes.x + 16 + i * 4 > sizes.y:
			break
		var long := _read(file, sizes.x + 12 + i * 4)
		if long <= 0 or at < 0 or at + long > file.size():
			break
		out.append(file.slice(at, at + long))
		at += long
	return out


## From where to where the inside of an atom lies, by the names of those round it, or (0, 0).
static func _find(file: PackedByteArray, from: int, to: int, names: Array) -> Vector2i:
	for called: String in names:
		var at := from
		var found := false
		while at + 8 <= to:
			var long := _read(file, at)
			if long < 8 or at + long > to:
				break
			if file.slice(at + 4, at + 8).get_string_from_ascii() == called:
				from = at + 8
				to = at + long
				found = true
				break
			at += long
		if not found:
			return Vector2i.ZERO
	return Vector2i(from, to)


static func _atom(called: String, inside: PackedByteArray) -> PackedByteArray:
	return _n([inside.size() + 8]) + called.to_ascii_buffer() + inside


## Whole numbers of four bytes, the largest part first.
static func _n(numbers: Array) -> PackedByteArray:
	var out := PackedByteArray()
	for n: int in numbers:
		out.append_array([n >> 24 & 255, n >> 16 & 255, n >> 8 & 255, n & 255])
	return out


## The same of two bytes.
static func _h(numbers: Array) -> PackedByteArray:
	var out := PackedByteArray()
	for n: int in numbers:
		out.append_array([n >> 8 & 255, n & 255])
	return out


static func _name(text: String, room: int) -> PackedByteArray:
	var out := PackedByteArray([text.length()]) + text.to_ascii_buffer()
	out.resize(room)
	return out


static func _read(file: PackedByteArray, at: int) -> int:
	return file[at] << 24 | file[at + 1] << 16 | file[at + 2] << 8 | file[at + 3]
