class_name Scarves
extends RefCounted
## The scarves that have been knitted for the crab: the one on the needles, those that lie in the basket, and which of them
## it wears. Kept in state.quiet.knitting. The one on the needles is in there by itself, as it always was, so that older
## builds still find it: {runs: [[wool, rows]...] oldest first, stitches, on: whether the crab wears any}. Beside it:
## {id, goal: the rows it is to have, 0 for no end, done, wears: the id of the one that is worn, more: the others, each as
## {id, runs, stitches, goal, done, what, counted}}. Those last two are for core/knitted.gd: the pattern, which is
## "" for a scarf, and how many of its rows have been counted. A piece with more than RUNS stripes has its oldest ones drawn as
## one, and `under` says what that one is really of: {wool: rows}. So every row comes back as the wool it was. A home from before there were several has one, without an end, and wears that.

const RUNS := 60  ## Stripes in one scarf.
const MOST := 12  ## Scarves in the basket, beside the one on the needles. They are saved, so there is an end to them.
const PACE := 4.4  ## Stitches in a second.
## How long one can be: how often it goes round, just short of the row where the crab would wear it another way (CrabScarf.STAGES).
const SIZES := [["short", 55], ["middle", 140], ["long", 260], ["longest", 460]]
const FIRST := 55  ## The first one is short, so that a few minutes are enough to see it on the crab.
const PIECE := {"id": 1, "runs": [], "stitches": 0, "goal": 0, "done": false, "what": "", "counted": 0, "under": {}}


static func rows(piece: Dictionary) -> int:
	var all := 0
	for run: Array in piece.get("runs", []):
		all += int(run[1])
	return all


static func goal(piece: Dictionary) -> int:
	return int(piece.get("goal", 0))


## Rows until it is as long as it was meant to be, or -1 if it has no end.
static func left(piece: Dictionary) -> int:
	return maxi(0, goal(piece) - rows(piece)) if goal(piece) > 0 else -1


static func is_full(piece: Dictionary) -> bool:
	return left(piece) == 0


static func minutes(many: int) -> int:
	return maxi(1, roundi(many * KnittingModels.ACROSS / PACE / 60.0))


static func id_of(piece: Dictionary) -> int:
	return int(piece.get("id", 1))


static func is_scarf(piece: Dictionary) -> bool:
	return piece.get("what", "") == ""


## Every piece there is, the one on the needles first.
static func all(k: Dictionary) -> Array:
	return ([k] if is_begun(k) else []) + k.get("more", []).filter(is_begun)


## A garment is there from its first stitch, because of what was spun for it.
static func is_begun(piece: Dictionary) -> bool:
	return rows(piece) > 0 or not is_scarf(piece)


static func by_id(k: Dictionary, id: int) -> Dictionary:
	for piece: Dictionary in all(k):
		if id_of(piece) == id:
			return piece
	return {}


# --- What the crab wears ----------------------------------------------------------------------------------------------


## The one the crab wears, or {}.
static func worn(k: Dictionary) -> Dictionary:
	var one := by_id(k, int(k.get("wears", id_of(k)))) if k.get("on", true) else {}
	return one if not one.is_empty() and is_scarf(one) else {}


static func is_worn(k: Dictionary, piece: Dictionary) -> bool:
	var on := worn(k)
	return not on.is_empty() and id_of(on) == id_of(piece)


static func wear(k: Dictionary, id: int) -> void:
	k.wears = id
	k.on = true


static func take_off(k: Dictionary) -> void:
	k.on = false


# --- The needles ------------------------------------------------------------------------------------------------------


static func has_room(k: Dictionary) -> bool:
	return not is_begun(k) or k.get("more", []).size() < MOST


## Nothing on the needles, for one of `rows_` rows. What was on them goes into the basket as it is, and the crab keeps on
## what it wears. Returns whether there was room for that.
static func begin_new(k: Dictionary, rows_: int) -> bool:
	if not has_room(k):
		return false
	if is_begun(k):
		_lay_by(k)
		clear_needles(k)
	k.goal = rows_
	k.done = false
	return true


## Nothing on them, and a number for the next piece that nothing else has.
static func clear_needles(k: Dictionary) -> void:
	var last := maxi(id_of(k), int(k.get("wears", 0)))
	for piece: Dictionary in k.get("more", []):
		last = maxi(last, id_of(piece))
	_put_on_needles(k, {"id": last + 1, "runs": []})


## This one goes on the needles, and what was on them into the basket.
static func take_up(k: Dictionary, id: int) -> void:
	if is_begun(k) and id == id_of(k):
		return
	var piece := by_id(k, id)
	if piece.is_empty():
		return
	k.more.erase(piece)
	if is_begun(k):
		_lay_by(k)
	_put_on_needles(k, piece)


static func _lay_by(k: Dictionary) -> void:
	k.wears = int(k.get("wears", id_of(k)))  # From now on it matters which.
	var piece := {}
	for part: String in PIECE:
		piece[part] = k.get(part, _fresh(part))
	k.get_or_add("more", []).append(piece)


## What a part of a piece is before anything is knitted. A list of its own each time: a constant one can't be added to.
static func _fresh(part: String) -> Variant:
	return PIECE[part].duplicate() if PIECE[part] is Array or PIECE[part] is Dictionary else PIECE[part]


static func _put_on_needles(k: Dictionary, piece: Dictionary) -> void:
	k.wears = int(k.get("wears", id_of(k)))
	for part: String in PIECE:
		k[part] = piece.get(part, _fresh(part))


## Gone for good, back to wool.
static func unravel(k: Dictionary, id: int) -> void:
	if not worn(k).is_empty() and id_of(worn(k)) == id:
		take_off(k)
	if id == id_of(k) and is_begun(k):
		for part: String in PIECE:
			if part != "id":
				k[part] = _fresh(part)
	else:
		k.more = k.get("more", []).filter(func(p: Dictionary) -> bool: return id_of(p) != id)


# --- Row by row -------------------------------------------------------------------------------------------------------


## Whether what is under the oldest stripe is known, and fits it. An older build may have changed the one and not the other.
static func has_under(piece: Dictionary) -> bool:
	var runs: Array = piece.get("runs", [])
	var all := 0
	for of: String in piece.get("under", {}):
		all += int(piece.under[of])
	return all > 0 and not runs.is_empty() and all == int(runs[0][1])


## The rows of each wool it was knitted with: {wool: rows}.
static func made_of(piece: Dictionary) -> Dictionary:
	var out: Dictionary = piece.under.duplicate() if has_under(piece) else {}
	for run: Array in (piece.get("runs", []) as Array).slice(int(has_under(piece))):
		out[run[0]] = int(out.get(run[0], 0)) + int(run[1])
	return out


## One more row at the young end. When there are many stripes the two oldest become one, and `piece` remembers what of.
static func add_row(runs: Array, of: String, piece := {}) -> void:
	if not runs.is_empty() and runs[-1][0] == of:
		if runs.size() == 1 and has_under(piece):
			piece.under[of] = int(piece.under.get(of, 0)) + 1
		runs[-1][1] = int(runs[-1][1]) + 1
		return
	runs.append([of, 1])
	while runs.size() > RUNS:
		var under := made_of({"runs": runs.slice(0, 2), "under": piece.get("under", {})})
		var first: Array = runs.pop_front()
		runs[0] = [runs[0][0] if int(runs[0][1]) >= int(first[1]) else first[0], int(runs[0][1]) + int(first[1])]
		piece.under = under


## The youngest row off again. Returns the wool it was made of, or "" if there was none.
static func take_row(runs: Array, piece := {}) -> String:
	if runs.is_empty():
		return ""
	var of: String = runs[-1][0]
	if runs.size() == 1 and has_under(piece):
		if int(piece.under.get(of, 0)) <= 0:
			of = piece.under.keys().filter(func(w: String) -> bool: return int(piece.under[w]) > 0)[0]
		piece.under[of] = int(piece.under[of]) - 1
	runs[-1][1] = int(runs[-1][1]) - 1
	if runs[-1][1] <= 0:
		runs.pop_back()
	return of


## The wools it is made of, the one there is most of first.
static func wools(piece: Dictionary) -> Array:
	var much := {}
	for run: Array in piece.get("runs", []):
		much[run[0]] = int(much.get(run[0], 0)) + int(run[1])
	var out := much.keys()
	out.sort_custom(func(a: String, b: String) -> bool: return much[a] > much[b] if much[a] != much[b] else a < b)
	return out


# --- A damaged home ---------------------------------------------------------------------------------------------------


static func mend(k: Dictionary, said: PackedStringArray) -> void:
	_mend_piece(k, "quiet.knitting", said)
	Knitted.mend(k, said)
	for part: String in ["on", "shown", "told"]:
		if k.has(part) and not k[part] is bool:
			said.append("quiet.knitting." + part)
			k.erase(part)
	if k.has("wears") and not Mend.is_number(k.wears):
		said.append("quiet.knitting.wears")
		k.erase("wears")
	if k.has("wool") and not k.wool is String:
		said.append("quiet.knitting.wool")
		k.erase("wool")
	if k.has("more") and not k.more is Array:
		said.append("quiet.knitting.more")
		k.erase("more")
	if k.has("more"):
		var whole: Array = k.more.filter(func(p: Variant) -> bool: return p is Dictionary)
		if whole.size() < k.more.size():
			said.append("quiet.knitting.more")
			k.more = whole
		var used := [id_of(k)]
		for piece: Dictionary in k.more:
			if not Mend.is_number(piece.get("id")) or int(piece.id) in used:  # Two of one number. Neither is lost for that.
				said.append("quiet.knitting.more.id")
				piece.id = used.max() + 1
				while k.more.any(func(p: Dictionary) -> bool: return not is_same(p, piece) and Mend.is_number(p.get("id")) and int(p.id) == piece.id):
					piece.id += 1
			used.append(int(piece.id))
			_mend_piece(piece, "quiet.knitting.more.%d" % id_of(piece), said)


static func _mend_piece(piece: Dictionary, called: String, said: PackedStringArray) -> void:
	for part: String in ["what"]:
		if piece.has(part) and not piece[part] is String:
			said.append("%s.%s" % [called, part])
			piece.erase(part)
	for part: String in ["id", "goal", "stitches", "counted", "total"]:
		if piece.has(part) and not Mend.is_number(piece[part]):
			said.append("%s.%s" % [called, part])
			piece.erase(part)
	if piece.has("done") and not piece.done is bool:
		said.append(called + ".done")
		piece.erase("done")
	if piece.has("runs") or piece.get("what", "") != "":
		piece.get_or_add("runs", [])
		mend_runs(piece, called, said)
	if piece.get("what", "") != "" and int(piece.get("goal", 0)) <= 0:  # A garment always has an end.
		said.append(called + ".goal")
		piece.goal = Knitted.rows_of(piece.what)


static func mend_runs(piece: Dictionary, called: String, said: PackedStringArray) -> void:
	if not piece.runs is Array:
		said.append(called + ".runs")
		piece.runs = []
	var whole: Array = piece.runs.filter(func(r: Variant) -> bool: return r is Array and r.size() == 2 and r[0] is String and Mend.is_number(r[1]) and int(r[1]) > 0)
	if whole.size() < piece.runs.size():
		said.append(called + ".runs")
		piece.runs = whole
	if piece.has("under") and (not piece.under is Dictionary or piece.under.keys().any(func(w: Variant) -> bool: return not w is String or not Mend.is_number(piece.under[w]) or int(piece.under[w]) < 0)):
		said.append(called + ".under")
		piece.erase("under")
