class_name Fields
extends RefCounted
## Three fields out on the island, each in a climate of its own. What belongs to a climate grows and bears twice as fast
## there, and everything else as it does at home: nothing dies, and nothing is turned away. Rows are ploughed by hand, one
## after another. Each field also has something of its own that spares the player work:
##   Long Sand       every tide leaves weed. Raked into a row, that row bears twice the next time.
##   The dunes       a creek can be let in to the circle there, once there is shelter. From then on it waters every bed, and
##                   what likes wet ground grows fast. The six oldest beds of the circle are kept by core/revive.gd,
##                   and go by the same rules. Once the circle thrives every bed in it gives two.
##   Grass Shoulder  the wind carries seed from what is grown to an empty bed beside it. It is also the largest by far: when
##                   the level ground is ploughed the plough goes on up the terraces behind, a row at a time.
## Kept in state.fields as {"plough": mended or not, "at": {place: {"rows": ploughed, "beds": {bed: {"id", "t", "from",
## "cared", "gift_utc", "rich"}}, "weed_utc": when there is weed again, "wind_utc": when the wind last sowed, "creek": whether it runs}}}.
## A bed is "ROW_COLUMN", counted from the way in.

const CLIMATE := {"long_sand": "beach", "dunes": "forest", "grass_shoulder": "headland"}
## How many beds each row has. A row may be added at the end, but none is ever moved or made shorter: homes keep beds by these numbers.
const ROWS := {"long_sand": [6, 6, 6, 6], "dunes": [6, 6, 6], "grass_shoulder": [8, 8, 8, 8, 8, 8, 14, 14, 14, 14, 12, 12]}
const DUG := {"dunes": 1}  ## Rows that lie open from the start, for whoever has no plough yet.
## Which tile each bed is on, row after row, counted as in Shore.LAYOUTS of that place. Two rows lie side by side with a gap
## between them, and behind and before them is room to walk.
const TILES := {
	"long_sand": [[16, 5], [17, 5], [18, 5], [19, 5], [20, 5], [21, 5], [23, 5], [24, 5], [25, 5], [26, 5], [27, 5], [28, 5],
		[16, 4], [17, 4], [18, 4], [19, 4], [20, 4], [21, 4], [23, 4], [24, 4], [25, 4], [26, 4], [27, 4], [28, 4]],
	"dunes": [[4, 7], [12, 7], [2, 8], [13, 10], [8, 11], [8, 7],
		[5, 6], [10, 5], [13, 6], [2, 6], [12, 4], [10, 3],
		[4, 5], [9, 13], [4, 14], [14, 8], [14, 4], [0, 6]],
	"grass_shoulder": [[19, 9], [20, 9], [21, 9], [22, 9], [23, 9], [24, 9], [25, 9], [26, 9],
		[19, 8], [20, 8], [21, 8], [22, 8], [23, 8], [24, 8], [25, 8], [26, 8],
		[19, 6], [20, 6], [21, 6], [22, 6], [23, 6], [24, 6], [25, 6], [26, 6],
		[19, 5], [20, 5], [21, 5], [22, 5], [23, 5], [24, 5], [25, 5], [26, 5],
		[19, 3], [20, 3], [21, 3], [22, 3], [23, 3], [24, 3], [25, 3], [26, 3],
		[19, 2], [20, 2], [21, 2], [22, 2], [23, 2], [24, 2], [25, 2], [26, 2],
		# The terraces behind, two rows on each and the cart track between their halves.
		[17, -2], [18, -2], [19, -2], [20, -2], [21, -2], [22, -2], [23, -2], [25, -2], [26, -2], [27, -2], [28, -2], [29, -2], [30, -2], [31, -2],
		[17, -3], [18, -3], [19, -3], [20, -3], [21, -3], [22, -3], [23, -3], [25, -3], [26, -3], [27, -3], [28, -3], [29, -3], [30, -3], [31, -3],
		[17, -7], [18, -7], [19, -7], [20, -7], [21, -7], [22, -7], [23, -7], [25, -7], [26, -7], [27, -7], [28, -7], [29, -7], [30, -7], [31, -7],
		[17, -8], [18, -8], [19, -8], [20, -8], [21, -8], [22, -8], [23, -8], [25, -8], [26, -8], [27, -8], [28, -8], [29, -8], [30, -8], [31, -8],
		[18, -12], [19, -12], [20, -12], [21, -12], [22, -12], [23, -12], [25, -12], [26, -12], [27, -12], [28, -12], [29, -12], [30, -12],
		[18, -13], [19, -13], [20, -13], [21, -13], [22, -13], [23, -13], [25, -13], [26, -13], [27, -13], [28, -13], [29, -13], [30, -13]],
}
const FASTER := 2.0
const PLOUGH := {"driftwood": 4, "stone": 2}  ## To mend the old one. One does for all three.
const WATERED := 0.25  ## Of what is left of a stage, as at home.
const WIND := 6.0 * 3600.0  ## Between two gusts that carry seed.
const CARRIES := 2.5  ## Tiles: over a path or the cart track, but not up to the next terrace.
const GUSTS := 3  ## No more than these are caught up on after a time away, so nobody comes back to a field they didn't plant.


static func ensure(sim: Sim) -> void:
	if not sim.state.get("fields") is Dictionary:
		sim.state.fields = {"plough": false, "at": {}}


static func has_plough(sim: Sim) -> bool:
	return bool(sim.state.get("fields", {}).get("plough", false))


static func can_mend_plough(sim: Sim) -> bool:
	return not has_plough(sim) and PLOUGH.keys().all(func(m: String) -> bool: return Carry.at_hand(sim, m) >= PLOUGH[m])


static func mend_plough(sim: Sim) -> bool:
	if not can_mend_plough(sim):
		return false
	for m: String in PLOUGH:
		sim.state.bag.materials[m] = int(sim.state.bag.materials[m]) - int(PLOUGH[m])
	ensure(sim)
	sim.state.fields.plough = true
	sim.dirty = true
	return true


static func _at(sim: Sim, place: String) -> Dictionary:
	return sim.state.get("fields", {}).get("at", {}).get(place, {})


static func beds(sim: Sim, place: String) -> Dictionary:
	return _at(sim, place).get("beds", {})


# --- The ground -------------------------------------------------------------------------------------------------------


static func rows(sim: Sim, place: String) -> int:
	return clampi(int(_at(sim, place).get("rows", 0)), DUG.get(place, 0), ROWS[place].size()) if ROWS.has(place) else 0


static func can_plough(sim: Sim, place: String) -> bool:
	return ROWS.has(place) and has_plough(sim) and rows(sim, place) < ROWS[place].size()


static func _open(sim: Sim, place: String) -> Dictionary:
	ensure(sim)
	if place == "dunes":
		Revive.ensure(sim, place)  # What grows there counts towards it.
	return sim.state.fields.at.get_or_add(place, {"rows": int(DUG.get(place, 0)), "beds": {}})


## The next row along. Returns which, or -1.
static func plough(sim: Sim, place: String) -> int:
	if not can_plough(sim, place):
		return -1
	var row := rows(sim, place)
	_open(sim, place).rows = row + 1
	sim.dirty = true
	return row


static func bed(row: int, column: int) -> String:
	return "%d_%d" % [row, column]


static func tile_of(place: String, id: String) -> Vector2i:
	var before: int = ROWS[place].slice(0, row_of(id)).reduce(func(n: int, wide: int) -> int: return n + wide, 0)
	var t: Array = TILES[place][before + int(id.get_slice("_", 1))]
	return Vector2i(t[0], t[1])


## Whether a point, in tiles from the corner of the place, is nearer than this to a bed. Nothing wild is put there.
static func is_near(place: String, at: Vector2, off := 0.7) -> bool:
	return TILES[place].any(func(t: Array) -> bool: return at.distance_to(Vector2(t[0], t[1])) < off)


static func row_of(id: String) -> int:
	return int(id.get_slice("_", 0))


## Every bed that has been ploughed, from the way in.
static func ploughed(sim: Sim, place: String) -> PackedStringArray:
	var out := PackedStringArray()
	for row in rows(sim, place):
		for column: int in ROWS[place][row]:
			out.append(bed(row, column))
	return out


static func empty_beds(sim: Sim, place: String) -> PackedStringArray:
	var taken := beds(sim, place)
	return PackedStringArray(Array(ploughed(sim, place)).filter(func(b: String) -> bool: return not taken.has(b)))


# --- What grows -------------------------------------------------------------------------------------------------------


static func is_at_home(sim: Sim, place: String, id: String) -> bool:
	return sim.content.plants.get(id, {}).get("area", "") == CLIMATE.get(place, "-")


static func pace(sim: Sim, place: String, id: String) -> float:
	return FASTER if is_at_home(sim, place, id) and (place != "dunes" or has_creek(sim)) else 1.0


## In the dunes only what stands the wind takes, until there is shelter. Anywhere else everything does.
static func suits(sim: Sim, place: String, id: String) -> bool:
	return sim.content.plants.has(id) and id not in Cuttings.IN_WATER and (place != "dunes" or Revive.suits(sim, place, id))


## Seconds in each of its two stages here.
static func _half(sim: Sim, place: String, id: String) -> float:
	return float(sim.content.plants[id].grow_hours) * 1800.0 / pace(sim, place, id)


## What stands in a bed, if this build knows it. A newer one may have put in more, and that is left alone.
static func _in(sim: Sim, place: String, b: String) -> Dictionary:
	var p: Dictionary = beds(sim, place).get(b, {})
	return p if sim.content.plants.has(p.get("id", "")) else {}


## 0 seedling, 1 young, 2 grown, and -1 for an empty bed.
static func stage(sim: Sim, place: String, b: String, now: float) -> int:
	var p := _in(sim, place, b)
	return -1 if p.is_empty() else clampi(floori((now - float(p.t)) / _half(sim, place, p.id)), 0, 2)


## All that is grown, for whoever counts how far the place has come.
static func grown(sim: Sim, place: String, now: float) -> Array:
	return beds(sim, place).keys().filter(func(b: String) -> bool: return stage(sim, place, b, now) == 2).map(func(b: String) -> Dictionary: return beds(sim, place)[b])


## Puts in a seed, or a plant that was dug up and is in the satchel.
static func put_in(sim: Sim, place: String, b: String, kind: String, id: String, now: float) -> bool:
	if b not in empty_beds(sim, place) or not suits(sim, place, id):
		return false
	var bag: Dictionary = sim.state.bag
	if kind == "seed":
		if int(bag.seeds.get(id, 0)) < 1:
			return false
		bag.seeds[id] = int(bag.seeds[id]) - 1
		if bag.seeds[id] == 0:
			bag.seeds.erase(id)
		_open(sim, place).beds[b] = {"id": id, "t": now, "from": bag.seed_sources.get(id, place)}
		_is_sown(sim, place, b)
		return true
	var was := MakeSpace.next_potted(sim, id)
	if was.is_empty():
		return false
	bag.potted.remove_at(bag.potted.find_custom(func(p: Dictionary) -> bool: return is_same(p, was)))
	var half := _half(sim, place, id)
	var at := mini(int(was.stage), 2)
	var left: float = half if was.get("stage_ready_utc") == null else clampf(float(was.stage_ready_utc) / pace(sim, place, id), 0.0, half)
	var here := {"id": id, "t": now - half * at - (half - left if at < 2 else 0.0), "from": was.get("from_place", place)}
	if was.get("cared_this_stage", false):
		here.cared = at
	if was.get("gift_ready_utc") != null:
		here.gift_utc = now + float(was.gift_ready_utc) / pace(sim, place, id)
	_open(sim, place).beds[b] = here
	_is_sown(sim, place, b)
	return true


## A row with something in every bed is the last step of the field's task. See core/tasks.gd.
static func _is_sown(sim: Sim, place: String, b: String) -> void:
	sim.dirty = true
	if place == "long_sand" and Array(empty_beds(sim, place)).all(func(each: String) -> bool: return row_of(each) != row_of(b)):
		sim.mark_seen("sown_row")


## The same seed all along a row, as far as it lasts. Returns the beds it went into.
static func sow_row(sim: Sim, place: String, row: int, id: String, now: float) -> PackedStringArray:
	var out := PackedStringArray()
	for b: String in empty_beds(sim, place):
		if row_of(b) == row and put_in(sim, place, b, "seed", id, now):
			out.append(b)
	if not out.is_empty() and place == "long_sand":
		sim.mark_seen("sown_row")  # Somebody with few seeds has done it too.
	return out


static func can_water(sim: Sim, place: String, b: String, now: float) -> bool:
	var at := stage(sim, place, b, now)
	return at >= 0 and at < 2 and int(_in(sim, place, b).get("cared", -1)) < at


## Seconds until what stands there is bigger, or bears again.
static func waits(sim: Sim, place: String, b: String, now: float) -> float:
	var p := _in(sim, place, b)
	var at := stage(sim, place, b, now)
	return float(p.get("gift_utc", now)) - now if at == 2 else _half(sim, place, p.id) * (at + 1) - (now - float(p.t))


## Works once in each stage.
static func water(sim: Sim, place: String, b: String, now: float) -> bool:
	if not can_water(sim, place, b, now):
		return false
	var p := _in(sim, place, b)
	var at := stage(sim, place, b, now)
	p.t = float(p.t) - WATERED * maxf(0.0, _half(sim, place, p.id) * (at + 1) - (now - float(p.t)))
	p.cared = at
	sim.dirty = true
	return true


static func has_gift(sim: Sim, place: String, b: String, now: float) -> bool:
	return stage(sim, place, b, now) == 2 and now >= float(_in(sim, place, b).get("gift_utc", 0.0))


## Picks what a grown one offers. Returns {gift, seed, n} or nothing.
static func pick(sim: Sim, place: String, b: String, now: float) -> Dictionary:
	if not has_gift(sim, place, b, now):
		return {}
	var p := _in(sim, place, b)
	var bag: Dictionary = sim.state.bag
	var n := 2 if p.get("rich", false) or Revive.yields(sim, place) > 1 else 1
	p.erase("rich")
	bag.gifts[p.id] = int(bag.gifts.get(p.id, 0)) + n
	var with_seed: bool = int(bag.seeds.get(p.id, 0)) < sim.content.rules.harvest_seed_only_if_holding_fewer_than
	if with_seed:
		bag.seeds[p.id] = int(bag.seeds.get(p.id, 0)) + 1
		bag.seed_sources[p.id] = place
	Colours.learn(sim, p.id)
	p.gift_utc = now + float(sim.content.plants[p.id].bear_hours) * 3600.0 / pace(sim, place, p.id)
	sim.dirty = true
	return {"gift": p.id, "seed": with_seed, "n": n}


## Everything ripe in a row: a field is worked by the row and not bed by bed. Returns {bed: what `pick` gave}.
static func pick_row(sim: Sim, place: String, row: int, now: float) -> Dictionary:
	var out := {}
	for b: String in beds(sim, place).keys():
		if row_of(b) == row:
			var got := pick(sim, place, b, now)
			if not got.is_empty():
				out[b] = got
	return out


## Back into the satchel as it is.
static func dig_up(sim: Sim, place: String, b: String, now: float) -> String:
	var p := _in(sim, place, b)
	if p.is_empty():
		return ""
	var at := stage(sim, place, b, now)
	var slower := pace(sim, place, p.id)
	sim.state.bag.potted.append({"id": p.id, "planted_utc": float(p.t), "from_place": p.get("from", place), "stage": at, "cared_this_stage": int(p.get("cared", -1)) >= at,
		"stage_ready_utc": null if at >= 2 else roundf(maxf(0.0, _half(sim, place, p.id) * (at + 1) - (now - float(p.t))) * slower),
		"gift_ready_utc": roundf(maxf(0.0, float(p.get("gift_utc", 0.0)) - now) * slower) if at >= 2 else null})
	beds(sim, place).erase(b)
	sim.dirty = true
	return p.id


## Puts back what was just dug up, as if it had never been, unless the bed is taken or the plant has gone elsewhere since.
## `beds_` is where the bed is kept, here or in core/revive.gd, `was` what stood in it and `potted` what is in the satchel.
static func undo_dig(sim: Sim, beds_: Dictionary, b: String, was: Dictionary, potted: Dictionary) -> bool:
	var at: int = sim.state.bag.potted.find_custom(func(p: Dictionary) -> bool: return is_same(p, potted))
	if at < 0 or beds_.has(b):
		return false
	sim.state.bag.potted.remove_at(at)
	beds_[b] = was
	sim.dirty = true
	return true


# --- What each climate does for the player -----------------------------------------------------------------------------


static func has_weed(sim: Sim, now: float) -> bool:
	return rows(sim, "long_sand") > 0 and now >= float(_at(sim, "long_sand").get("weed_utc", 0.0))


## Rakes what the tide left into a row: everything in it bears twice the next time. Returns how many that was for.
static func rake_in(sim: Sim, row: int, now: float) -> int:
	if not has_weed(sim, now):
		return 0
	var n := 0
	for b: String in beds(sim, "long_sand"):
		var p := _in(sim, "long_sand", b)
		if row_of(b) == row and not p.is_empty() and not p.get("rich", false):
			p.rich = true
			n += 1
	if n > 0:
		_at(sim, "long_sand").weed_utc = Wildlife.next_tide(now)
		sim.dirty = true
	return n


static func has_creek(sim: Sim) -> bool:
	return bool(_at(sim, "dunes").get("creek", false))


static func can_let_in(sim: Sim) -> bool:
	return not has_creek(sim) and Revive.step(sim, "dunes") >= Revive.SHELTER


## Opens the little gate at the top of the circle. What stands there grows on from how far it is, faster.
static func let_in(sim: Sim, now: float) -> bool:
	if not can_let_in(sim):
		return false
	_set_creek(sim, true, now)
	sim.mark_seen("creek_in")  # Whoever shuts it again isn't asked to open it.
	return true


## And shuts it. Nothing is lost: what stands there grows on at its usual pace.
static func shut_out(sim: Sim, now: float) -> bool:
	if not has_creek(sim):
		return false
	_set_creek(sim, false, now)
	return true


static func _set_creek(sim: Sim, on: bool, now: float) -> void:
	var before := {}
	for b: String in beds(sim, "dunes"):
		var p := _in(sim, "dunes", b)
		if not p.is_empty():
			before[b] = (now - float(p.t)) / _half(sim, "dunes", p.id)
	var oldest := {}
	var old := Revive.planted(sim, "dunes")
	for spot: String in old:
		if sim.content.plants.has(old[spot].id):
			oldest[spot] = (now - float(old[spot].t)) / _half(sim, "dunes", old[spot].id)
	_open(sim, "dunes").creek = on
	for b: String in before:
		var p := _in(sim, "dunes", b)
		p.t = now - before[b] * _half(sim, "dunes", p.id)
	for spot: String in oldest:
		var p: Dictionary = Revive.planted(sim, "dunes")[spot]
		p.t = now - oldest[spot] * _half(sim, "dunes", p.id)
	sim.dirty = true


## The wind at Grass Shoulder: from something grown to an empty bed next to it, one a gust. Only what is at home up there.
static func _blow(sim: Sim, now: float) -> void:
	var here := _at(sim, "grass_shoulder")
	if here.is_empty() or here.get("beds", {}).is_empty():
		return
	var last := float(here.get_or_add("wind_utc", now))
	var gusts := mini(floori((now - last) / WIND), GUSTS)
	if gusts <= 0:
		return
	here.wind_utc = now
	sim.dirty = true
	for i in gusts:
		var when := now - WIND * (gusts - 1 - i)
		var empty := empty_beds(sim, "grass_shoulder")
		for b: String in here.beds.keys():
			if row_of(b) >= ROWS.grass_shoulder.size() or stage(sim, "grass_shoulder", b, when) != 2 or not is_at_home(sim, "grass_shoulder", here.beds[b].id):
				continue
			var row := row_of(b)
			var column := int(b.get_slice("_", 1))
			var from := tile_of("grass_shoulder", b)
			var near := [bed(row, column + 1), bed(row + 1, column), bed(row, column - 1), bed(row - 1, column)].filter(func(to: String) -> bool:
				return to in empty and Vector2(tile_of("grass_shoulder", to) - from).length() < CARRIES)
			if not near.is_empty():
				here.beds[near[0]] = {"id": here.beds[b].id, "t": when, "from": "grass_shoulder", "blown": true}
				break


## Call about once a second, and when somebody comes back.
static func look_after(sim: Sim, now: float) -> void:
	if not sim.state.has("fields"):
		return
	_blow(sim, now)
	if has_creek(sim):
		for b: String in beds(sim, "dunes"):
			water(sim, "dunes", b, now)
		for spot: String in Revive.planted(sim, "dunes"):  # The six oldest beds stand among the others.
			Revive.water(sim, "dunes", spot, now)
	var up := {}
	for place: String in ROWS:
		for b: String in beds(sim, place):
			if stage(sim, place, b, now) == 2:
				up[beds(sim, place)[b].id] = true
	if up.is_empty():
		return
	for e: Dictionary in sim.state.events:  # Written down the first time, under the name core/revive.gd uses.
		if e.type in ["grown", "grown_out"]:
			up.erase(e.id)
	for id: String in up:
		sim._event("grown_out", id, now)


## The phone's clock went backwards.
static func shift(sim: Sim, by: float) -> void:
	for here: Dictionary in sim.state.get("fields", {}).get("at", {}).values():
		for key: String in ["weed_utc", "wind_utc"]:
			if here.has(key):
				here[key] += by
		for p: Dictionary in here.beds.values():
			p.t += by
			if p.has("gift_utc"):
				p.gift_utc += by


# --- Mending ------------------------------------------------------------------------------------------------------------


## Fills in what is missing and takes out what can't be read. Fields, beds and plants from a newer build stay.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.fields
	if not it.get("plough") is bool:
		said.append("fields.plough")
		it.plough = it.get("at") is Dictionary and not it.at.is_empty()
	if not it.get("at") is Dictionary:
		said.append("fields.at")
		it.at = {}
	for place: String in it.at.keys():
		var here: Variant = it.at[place]
		if not here is Dictionary:
			said.append("fields." + place)
			it.at.erase(place)
			continue
		if not here.get("beds") is Dictionary:
			said.append("fields.%s.beds" % place)
			here.beds = {}
		for b: String in here.beds.keys():
			var p: Variant = here.beds[b]
			if not (p is Dictionary and p.get("id") is String and Mend.is_number(p.get("t"))):
				said.append("fields.%s.%s" % [place, b])
				here.beds.erase(b)
				continue
			for key: String in ["gift_utc", "cared"]:
				if p.has(key) and not Mend.is_number(p[key]):
					said.append("fields.%s.%s.%s" % [place, b, key])
					p.erase(key)
			for each: Array in [["rich", TYPE_BOOL], ["blown", TYPE_BOOL], ["from", TYPE_STRING]]:
				if p.has(each[0]) and typeof(p[each[0]]) != each[1]:
					said.append("fields.%s.%s.%s" % [place, b, each[0]])
					p.erase(each[0])
		if not Mend.is_number(here.get("rows")) or here.rows < 0:  # As many as anything stands in.
			said.append("fields.%s.rows" % place)
			here.rows = here.beds.keys().reduce(func(most: int, b: String) -> int: return maxi(most, row_of(b) + 1), 0)
		for key: String in ["weed_utc", "wind_utc"]:
			if here.has(key) and not Mend.is_number(here[key]):
				said.append("fields.%s.%s" % [place, key])
				here.erase(key)
		if here.has("creek") and not here.creek is bool:
			said.append("fields.%s.creek" % place)
			here.erase("creek")
