class_name Places
extends RefCounted
## Places that are written down in one file each, data/places/ID.json, instead of in the tables of many scripts. What such a
## file holds (all but the first three may be left out):
##   behind     the place it is walked to from; "origin" is where its tiles begin on the landing's grid. Without it, it is a landing
##   layout     16 rows of 16, as in Shore.LAYOUTS, and "base": how many steps of 0.35 m higher all of it lies. Letters go on to z
##   spots      as in Shore.SPOTS; also "out_of_sight", "standing", "solid" (tiles that something stands on) and "patches"
##   place      its entry as the places in content.json have one. "later" there keeps it shut
##   view, limits   the angle it is seen from, as in View.SHOTS and View.LIMITS
##   music      whose pieces are played there; "drift" what floats in the air; "step" what its ground sounds like
##   beds, swells   what is heard, as in audio/nature_more.json
##   far, gauge     what other pages call it
##   ways, look     for tools/make_ground.py: where feet have worn the ground, and its colours
##   around     instead of "layout", for a landing out at sea: all of its ground, larger than what can be walked on. "corner" is its
##              first tile, as the landing counts. Two boards are cut out of it, the landing and the rest of it (Shore.ASIDE)
## What only stands there is in world/dress/ID.gd, and what is said about it in data/words.json.

const ALL := ["hill_path", "hill_terraces", "hill_town", "bay"]  ## The hill in the order they are walked through.
const TILES := ["origin", "standing"]  ## Kept as numbers in the file, and used as tiles.

static var _files := {}


static func of(id: String) -> Dictionary:
	if id not in ALL:
		return {}
	if not _files.has(id):
		_files[id] = _cut(_whole(JSON.parse_string(FileAccess.get_file_as_string("res://data/places/%s.json" % id))))
	return _files[id]


## A table with one entry for each place, and in it what the files say under `key`.
static func with(key: String, table: Dictionary) -> Dictionary:
	var out := table.duplicate()
	for id: String in ALL:
		var here := of(id)
		if here.has(key):
			out[id] = _tiles(here[key]) if key in TILES else here[key]
	return out


## The next place further in, for each that has one.
static func inland(table: Dictionary) -> Dictionary:
	var out := table.duplicate()
	for id: String in ALL:
		if of(id).has("behind"):
			out[of(id).behind] = id
	return out


## The two boards of a landing that is drawn with everything round it.
static func _cut(file: Dictionary) -> Dictionary:
	if file.has("around"):
		file.layout = board(file, 0)
		file.layout_far = board(file, 16)
	return file


static func board(file: Dictionary, from: int) -> Array:
	return range(16).map(func(y: int) -> String: return (file.around[y - 8 - int(file.corner[1])] as String).substr(from - 8 - int(file.corner[0]), 16))


## Counts are read as 3.0, and tiles are looked up by 3.
static func _whole(of_: Variant) -> Variant:
	if of_ is Dictionary:
		for key: String in of_:
			of_[key] = _whole(of_[key])
	elif of_ is Array:
		return of_.map(_whole)
	elif of_ is float and of_ == roundf(of_):
		return int(of_)
	return of_


static func _tiles(of_: Array) -> Variant:
	return of_.map(_tiles) if of_[0] is Array else Vector2i(of_[0], of_[1])
