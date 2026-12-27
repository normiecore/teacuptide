class_name Pottery
extends RefCounted
## The rules of the potter's wheel. A pot is RINGS rings of clay, each [how high, how wide] in metres on the wheel, the foot
## first. Whatever is done to it, settle() leaves something that could stand on a shelf: no sharp steps, no needle of a foot,
## no hair-thin neck. A pot is saved as {rings, glaze, bands} in the look of the thing: `glaze` is the plant whose colour it
## has, WHITE, or "" for bare clay, and each band is [how high up it, from 0 to 1, colour]. Since there are kinds of pottery
## (core/wares.gd) it may have a `ware`, and then no bands. A plate is saved as tall as any pot, and drawn FLAT.

const RINGS := 8
const NARROW := 0.070
const WIDE := 0.245
const FOOT := [0.090, 0.205]  ## Narrowest and widest.
const LOW := 0.130  ## Lowest and tallest a whole pot gets.
const TALL := 0.470
const GAP := [0.017, 0.082]  ## Least and most clay between two rings.
const WALL := 0.017
const BANDS := 2
const BAND_AT := [0.13, 0.93]  ## As low and as high as a band goes.
const WHITE := "white"
const GROWS := 1.42  ## How much larger it stands in the garden than on the wheel.
const PLANTER := 0.150  ## Half the width of the smallest top a plant fits in, on the wheel.
const CLAY := Color("c9714f")
const COST := {"stone": 1}
const MAKES := {"pot": "", "bowl": "clay_bowl", "plate": "clay_plate", "nest": "clay_nest"}  ## What the clay can be for. A pot is one to plant in or a vase, whichever its shape is.
const NEST_COST := {"stone": 1, "fibre": 2}  ## With something soft in it.
const LOW_RIM := 0.205  ## As high as a bowl or a nest gets, or nobody small could reach in.
const NEST_GROWS := 1.80
const FLAT := 0.38  ## How much lower a plate is drawn than its rings say.
const PLATE_HIGH := 0.175  ## The deepest a plate gets, before that.
const PLATE_FOOT := 0.62  ## Least width of its foot, as a part of the rim, so that there is room on it for a meal.


## A fresh lump, centred and waiting.
static func lump() -> Array:
	return settle([[0.0, 0.135], [0.026, 0.155], [0.052, 0.166], [0.078, 0.170], [0.104, 0.170], [0.130, 0.166], [0.156, 0.158], [0.180, 0.150]])


## What the clay is drawn into when somebody says what it is for: a jar with round shoulders, an open bowl on a small foot,
## something wide and low to lie in, or a plate. A kind of pottery may have a shape of its own. A thumb goes on from there.
static func form(makes: String, kind := "") -> Array:
	var own: Variant = Wares.kind(kind).get("forms", {}).get(makes)
	if own != null:
		return fit(settle(own), makes)
	match makes:
		"plate": return flat(settle([[0.0, 0.158], [0.020, 0.172], [0.040, 0.186], [0.060, 0.199], [0.080, 0.211], [0.100, 0.222], [0.120, 0.232], [0.140, 0.240]]))
		"bowl": return low(settle([[0.0, 0.098], [0.017, 0.110], [0.036, 0.141], [0.058, 0.168], [0.082, 0.188], [0.107, 0.201], [0.132, 0.209], [0.156, 0.213]]))
		"nest": return low(settle([[0.0, 0.175], [0.017, 0.196], [0.035, 0.213], [0.053, 0.225], [0.072, 0.233], [0.091, 0.238], [0.111, 0.241], [0.130, 0.243]]))
	return settle([[0.0, 0.104], [0.042, 0.132], [0.090, 0.164], [0.142, 0.190], [0.196, 0.203], [0.246, 0.196], [0.288, 0.172], [0.318, 0.153]])


## Whether nobody has shaped it: it is still a lump, or just as some kind of pottery begins.
static func is_unworked(rings: Array, makes: String) -> bool:
	return alike(rings, lump()) or ([{"id": ""}] + Wares.kinds()).any(func(k: Dictionary) -> bool: return alike(rings, form(makes, k.id)))


## Whether two shapes can't be told apart. Settling one again, as opening the game does, moves it by a hair.
static func alike(one: Array, other: Array) -> bool:
	one = tidy({"rings": one}).rings
	other = tidy({"rings": other}).rings
	return range(RINGS).all(func(i: int) -> bool: return absf(one[i][0] - other[i][0]) < 0.002 and absf(one[i][1] - other[i][1]) < 0.002)


## Part of the way from one shape to another.
static func between(from: Array, to: Array, part: float) -> Array:
	return range(RINGS).map(func(i: int) -> Array: return [lerpf(from[i][0], to[i][0], part), lerpf(from[i][1], to[i][1], part)])


## The shapes put by on a wheel for each thing the clay could be, whatever was saved there.
static func shapes(from: Variant) -> Dictionary:
	var out := {}
	for what: String in MAKES:
		if from is Dictionary and from.get(what) is Array:
			out[what] = tidy({"rings": from[what]}).rings
	return out


static func height(rings: Array) -> float:
	return rings[-1][0]


static func widest(rings: Array) -> float:
	return rings.reduce(func(most: float, ring: Array) -> float: return maxf(most, ring[1]), 0.0)


## Which ring a height is at, with the part of the way to the next.
static func ring_at(rings: Array, y: float) -> float:
	for i in RINGS - 1:
		if y < rings[i + 1][0]:
			return i + clampf((y - rings[i][0]) / maxf(rings[i + 1][0] - rings[i][0], 0.001), 0.0, 1.0)
	return RINGS - 1.0


## A finger at ring `at` moves the clay there `up` and `out`, in metres. What is above rides along, and what is near gives.
static func push(rings: Array, at: float, up: float, out: float) -> Array:
	var gaps := []
	for i in RINGS - 1:
		gaps.append(rings[i + 1][0] - rings[i][0])
	var under := clampi(roundi(at), 1, RINGS - 1)  # Only clay under the finger stretches, most of all just under it.
	var left := up
	for again in 4:  # What can't give passes it on.
		var share := []
		for i in under:
			var gives: bool = gaps[i] > GAP[0] + 0.0005 if left < 0.0 else gaps[i] < GAP[1] - 0.0005
			share.append(0.02 + exp(-pow((i + 1.0 - at) / 1.5, 2.0)) if gives else 0.0)
		var sum: float = share.reduce(func(so_far: float, s: float) -> float: return so_far + s, 0.0)
		if absf(left) < 0.0001 or sum == 0.0:
			break
		var asked := left
		for i in under:
			var to := clampf(gaps[i] + asked * share[i] / sum, GAP[0], GAP[1])
			left -= to - gaps[i]
			gaps[i] = to
	var next := []
	var y := 0.0
	for i in RINGS:
		next.append([y, rings[i][1] + out * exp(-pow((i - at) / 1.25, 2.0))])
		y += gaps[i] if i < gaps.size() else 0.0
	return settle(next)


## Makes sure of a good pot. Doing it twice changes nothing more to speak of.
static func settle(rings: Array) -> Array:
	var gaps: Array[float] = []
	var wide: Array[float] = []
	for i in RINGS:
		wide.append(clampf(rings[i][1], NARROW, WIDE))
		if i:
			gaps.append(clampf(rings[i][0] - rings[i - 1][0], GAP[0], GAP[1]))
	for again in 4:  # Clay next to stretched clay is stretched a little, too.
		for i in RINGS - 2:
			for pair: Vector2i in [Vector2i(i, i + 1), Vector2i(i + 1, i)]:
				gaps[pair.y] = maxf(gaps[pair.y], gaps[pair.x] * 0.42)
	var tall: float = gaps.reduce(func(sum: float, gap: float) -> float: return sum + gap, 0.0)
	var fit := clampf(tall, LOW, TALL) / tall
	for i in gaps.size():
		gaps[i] *= fit
	for again in 10:
		for i in range(1, RINGS - 1):  # No kinks: a ring keeps near the line between its neighbours.
			var off := wide[i] - (wide[i - 1] + wide[i + 1]) * 0.5
			var over := off - clampf(off, -0.017, 0.017)
			wide[i] -= over * 0.5
			wide[i - 1] += over * 0.25
			wide[i + 1] += over * 0.25
		for i in RINGS - 1:  # No shelves: it can only go out or in so fast.
			var most := gaps[i] * 1.15 + 0.006
			var step := wide[i + 1] - wide[i]
			var over := step - clampf(step, -most, most)
			wide[i] += over * 0.5
			wide[i + 1] -= over * 0.5
		var belly: float = wide.max()
		wide[0] = clampf(wide[0], maxf(FOOT[0], belly * 0.46), FOOT[1])
		for i in RINGS:
			wide[i] = clampf(wide[i], NARROW, WIDE)
	var out := [[0.0, wide[0]]]
	for i in gaps.size():
		out.append([out[-1][0] + gaps[i], wide[i + 1]])
	return out


## The smooth outside of it at `steps` + 1 places from the foot to the rim: x is how wide, y how high.
static func outline(rings: Array, steps: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in steps + 1:
		var t := float(k) / steps * (RINGS - 1)
		var i := mini(int(t), RINGS - 2)
		var p := []
		for j: int in [i - 1, i, i + 1, i + 2]:
			p.append(Vector2(rings[clampi(j, 0, RINGS - 1)][1], rings[clampi(j, 0, RINGS - 1)][0]))
		if i == 0:
			p[0] = p[1] * 2.0 - p[2]
		if i == RINGS - 2:
			p[3] = p[2] * 2.0 - p[1]
		out.append(p[1].cubic_interpolate(p[2], p[0], p[3], t - i))
	return out


## How wide a line is at a height.
static func wide_at(line: PackedVector2Array, y: float) -> float:
	for i in line.size() - 1:
		if y < line[i + 1].y:
			return lerpf(line[i].x, line[i + 1].x, clampf((y - line[i].y) / maxf(line[i + 1].y - line[i].y, 0.0001), 0.0, 1.0))
	return line[-1].x


# --- Colours ----------------------------------------------------------------------------------------------------------


## The colours there are to glaze with: bare clay, white, and every flower that has ever been grown or picked here.
static func colours(sim: Sim) -> Array:
	var grown := Deeds._dates(sim, "grown")
	var known := Colours.known(sim)
	return ["", WHITE] + Wardrobe.dyes().keys().filter(func(id: String) -> bool: return grown.has(id) or known.has(id) or sim.state.bag.gifts.has(id))


static func colour(id: String) -> Color:
	if id == WHITE:
		return Color("fffaf0")
	return Color(Wardrobe.dyes()[id]) if Wardrobe.dyes().has(id) else CLAY


## What a flower's picture stands out from, inside a ring of its own colour: a lighter one, and a deeper one where the colour is pale.
static func behind_flower(id: String) -> Color:
	var its := colour(id)
	return its.darkened(0.42) if its.get_luminance() > 0.72 else its.lerp(Color("fff8ea"), 0.52)


# --- Keeping it -------------------------------------------------------------------------------------------------------


## A pot ready to be saved, whatever it was made from: only what belongs in it, in order and rounded.
static func tidy(look: Variant) -> Dictionary:
	var from: Dictionary = look if look is Dictionary else {}
	var rings: Variant = from.get("rings")
	var good: bool = rings is Array and rings.size() == RINGS and rings.all(func(r: Variant) -> bool:
		return r is Array and r.size() == 2 and (r[0] is float or r[0] is int) and (r[1] is float or r[1] is int) and is_finite(r[0]) and is_finite(r[1]))
	var bands := []
	for band: Variant in from.get("bands") if from.get("bands") is Array else []:
		if band is Array and band.size() == 2 and (band[0] is float or band[0] is int) and band[1] is String and bands.size() < BANDS:
			bands.append([snappedf(clampf(band[0], BAND_AT[0], BAND_AT[1]), 0.001), _known(band[1])])
	var out := {"rings": settle(rings if good else lump()).map(func(r: Array) -> Array: return [snappedf(r[0], 0.0001), snappedf(r[1], 0.0001)]),
		"glaze": _known(from.get("glaze")), "bands": bands}
	if Wares.is_one(from.get("ware")) and not (from.ware == Wares.PLAIN and out.glaze == ""):  # Only pots made since there were any have one.
		out.ware = from.ware
		out.bands = []
	return out


static func _known(id: Variant) -> String:
	return id if id is String and (id == WHITE or Wardrobe.dyes().has(id)) else ""


static func cost_of(makes: String) -> Dictionary:
	return NEST_COST if makes == "nest" else COST


## What this home pays: a lump of real clay does as well as a stone, once the stones are gone.
static func price(sim: Sim, makes: String) -> Dictionary:
	var cost := cost_of(makes).duplicate()
	var bag: Dictionary = sim.state.bag.materials
	if int(bag.get("stone", 0)) < int(cost.stone) and int(bag.get("clay", 0)) >= int(cost.stone):
		cost.clay = cost.stone
		cost.erase("stone")
	return cost


static func can_pay(sim: Sim, makes := "pot") -> bool:
	var cost := price(sim, makes)
	return cost.keys().all(func(m: String) -> bool: return int(sim.state.bag.materials.get(m, 0)) >= int(cost[m]))


## The same pot as a bowl: no higher than somebody small can reach, and open enough for a nose. So there is no wrong one.
static func low(rings: Array) -> Array:
	var by := minf(1.0, LOW_RIM / height(rings))
	var out := rings.map(func(r: Array) -> Array: return [r[0] * by, r[1]])
	for again in 6:
		if out[-1][1] >= PLANTER - 0.0005 and height(out) <= LOW_RIM + 0.0005:
			break
		for i in range(RINGS - 3, RINGS):
			out[i][1] = maxf(out[i][1], PLANTER + 0.012 * (i - RINGS + 2))
		out = settle(out)
		by = minf(1.0, LOW_RIM / height(out))
		out = out.map(func(r: Array) -> Array: return [r[0] * by, r[1]])
	return out


## The same pot as a plate: low, widest at the rim, and with a foot as wide as a meal.
static func flat(rings: Array) -> Array:
	var out := settle(rings)
	for again in 8:
		var by := clampf(height(out), LOW, PLATE_HIGH) / height(out)
		out = out.map(func(r: Array) -> Array: return [r[0] * by, r[1]])
		out[-1][1] = maxf(out[-1][1], 0.200)
		out[0][1] = maxf(out[0][1], (PLATE_FOOT + 0.01) * widest(out))
		for i in range(1, RINGS):
			out[i][1] = maxf(out[i][1], out[i - 1][1])
		out = settle(out)
		if height(out) <= PLATE_HIGH + 0.0005 and out[0][1] >= PLATE_FOOT * widest(out) and out[-1][1] >= widest(out) - 0.002:
			break
	return out


## The clay as it has to be for what it is made into. So there is no wrong one.
static func fit(rings: Array, makes: String) -> Array:
	return rings if makes == "pot" else flat(rings) if makes == "plate" else low(rings)


## What a pot is once it is fired: something to plant in, or something for one flower.
static func becomes(look: Dictionary) -> String:
	return "clay_pot" if look.rings[-1][1] >= PLANTER else "clay_vase"


## Takes the clay for it and puts the finished pot in the satchel. Returns it, or nothing without clay.
static func fire(sim: Sim, look: Dictionary, makes := "pot") -> Dictionary:
	if not can_pay(sim, makes):
		return {}
	var cost := price(sim, makes)
	for m: String in cost:
		sim.state.bag.materials[m] = int(sim.state.bag.materials[m]) - int(cost[m])
	var pot := tidy(look)
	if makes != "pot":
		pot = tidy(pot.merged({"rings": fit(pot.rings, makes)}, true))
	var item := {"id": becomes(pot) if makes == "pot" else MAKES[makes], "from_place": sim.state.bag.material_sources.get("clay" if cost.has("clay") else "stone", sim.state.crab.place), "skin": null, "look": pot}
	sim.state.bag.stored_items.append(item)
	if Wares.kind_of(pot.get("ware", "")) != "":
		sim.mark_seen("ware_" + Wares.kind_of(pot.ware))
	sim.dirty = true
	return item


## Where the earth is in one that stands in the garden, and how large a plant fits, from 0 to 1.
static func room(look: Variant) -> Vector2:
	var rings: Array = tidy(look).rings
	var inside: float = (rings[-1][1] - WALL) * GROWS
	return Vector2((height(rings) - 0.020) * GROWS, clampf(inside / 0.375, 0.4, 1.0))
