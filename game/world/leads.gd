class_name Leads
extends RefCounted
## The way out of a landing looks a little like where it goes: beside the path along the coast stand a few plants and
## stones of the next place, more of them the further on. They stand on the hill, past where anybody walks.

## Nothing long: a log on the slope stood out of it level, and looked like a bird in the air.
## What goes with each place: what is tall, what is a stone, and what is low, by their names in Nature, with sizes.
const SIGNS := {
	"long_sand": {"tall": [["palm_lean", 0.85], ["palm_tall", 0.8]], "stone": [["rock_mid_c", 0.6], ["rock_mid_a", 0.55]], "low": [["turf_0", 1.3], ["turf_2", 1.2]]},
	"river_mouth": {"tall": [["tree_fern", 1.0], ["broadleaf", 0.8]], "stone": [["rock_mid_b", 0.7], ["rock_mid_c", 0.6]], "low": [["fern_a", 1.1], ["fern_b", 1.0]]},
	"grass_shoulder": {"tall": [["wind_tree_0", 0.9], ["wind_tree_1", 0.8]], "stone": [["lichen_stone_0", 1.0], ["lichen_stone_2", 0.8]], "low": [["long_grass_0", 1.1], ["long_grass_1", 1.0]]},
	"sounding_caves": {"tall": [["banksia", 0.8], ["banksia", 0.95]], "stone": [["rock_mid_a", 0.9], ["rock_mid_c", 0.8]], "low": [["long_grass_2", 0.8], ["turf_1", 1.1]]},
	"washing_cove": {"tall": [["palm_tall", 0.8], ["broadleaf", 0.75]], "stone": [["rock_mid_a", 0.7], ["rock_mid_b", 0.6]], "low": [["wind_daisies", 1.3], ["wind_daisies", 1.1]]},
}
const TINTS := {"long_sand": Color(1.16, 1.10, 0.96), "sounding_caves": Color(1.05, 0.62, 0.46), "washing_cove": Color(1.12, 1.10, 1.06)}  ## Stones have the colour of the rock there.
## How far down the board the path runs, 0, 4, 8 and 12 metres past the edge.
const PATHS := {"long_sand": [0.8, 0.0, -2.6, -6.2], "river_mouth": [0.4, 0.0, -2.4, -5.6], "grass_shoulder": [0.6, -0.4, -3.0, -7.2],
	"sounding_caves": [4.0, 2.8, -1.0, -6.6], "washing_cove": [1.4, 0.2, -2.2, -5.4]}
## What stands there: how far past the edge, how far from the path (up the hill is less than 0), what, and which of them.
const STANDING := [[5.0, -2.6, "tall", 0], [8.6, 2.5, "tall", 1], [3.0, 1.9, "stone", 0], [6.3, 1.7, "stone", 1],
	[1.7, -1.6, "low", 0], [3.8, -1.9, "low", 1], [5.2, 1.6, "low", 0], [6.0, -2.9, "low", 1], [7.4, 1.8, "low", 1], [7.8, -2.2, "low", 0], [9.4, -1.9, "low", 1]]


static func neighbour(place: String, way: int) -> String:
	return Island.ORDER[posmod(Island.ORDER.find(place) + way, Island.ORDER.size())]


## Everything that stands along the ways out of a place: where, its name in Nature, how big, how it is drawn, and its colour.
static func places(place: String) -> Array:
	var landing: String = Shore.BESIDE.get(place, place)
	var out := []
	if not PATHS.has(landing):
		return out
	for way: int in [-1, 1]:
		if Shore.ASIDE.has(place) and way == 1 or Shore.BESIDE.has(place) and way == -1:
			continue  # The rest of the same place lies there.
		var to := neighbour(landing, way)
		for each: Array in STANDING:
			var past: float = each[0]
			var x := way * (8.0 + past) + float(Shore.ORIGIN.get(place, Vector2i.ZERO).x)
			var z: float = path_at(landing, past) + each[1]
			var w := Island.landing(place) * Vector3(x, 0, z)
			var ground := Island.ground(w.x, w.z)
			if ground < 0.35:
				continue
			var what: Array = SIGNS[to][each[2]][each[3]]
			out.append([Vector3(x, ground - 0.03, z), what[0], what[1], {"tall": Nature.SINKS, "stone": Nature.STANDS, "low": Nature.SMALL}[each[2]],
				TINTS.get(to, Color.WHITE) if each[2] == "stone" else Color.WHITE])
	return out


static func dress(shore: Shore, nature: Nature) -> void:
	ShoulderModels.learn()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(shore.place)
	for each: Array in places(shore.place):
		nature.put(each[1], each[0], rng.randf() * TAU, each[2] * rng.randf_range(0.9, 1.1), each[3], each[4])


static func path_at(landing: String, past: float) -> float:
	var line: Array = PATHS[landing]
	var i := clampi(int(past / 4.0), 0, 2)
	return lerpf(line[i], line[i + 1], past / 4.0 - i)
