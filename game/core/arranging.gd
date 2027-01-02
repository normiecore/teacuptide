class_name Arranging
extends RefCounted
## Arranging flowers at the workbench. A pot, a vase or a bowl of the player's own holds stems, each put where they like it,
## and saved with it as look.stems: [{id, turn, lean, long, bend}, ...], the first one first.
##   turn  which way it leans, in radians round the pot
##   lean  how far, 0 is straight up
##   long  how much of it is over the rim, in metres in the garden
##   bend  how far the end of it nods. Below 0 it reaches up again.
## A flower in a pot never wilts, and every one of them can be had back. All that changes what stands in a pot goes through
## set_stems(), which takes from the satchel and gives back to it, so nothing can be lost or doubled halfway.
##
## Kept in state.flowers:
##   stems  how many stems have gone into finished arrangements. It never goes down, and it opens the next thing.
##   back   {id: how many} have come out of one again. Put into another they don't count a second time, so that nobody has to
##          take one vase apart all evening, and nobody can.
## A vase from before any of this has look.flower, one alone. It is drawn as it was, and becomes a stem once it is arranged.

const PART := "flowers"  ## In Unfold.PARTS.
const READY := "flowers_ready"  ## Seen once there are a bench, a pot and some flowers.
const BENCH := "workbench"
const INTO := ["clay_vase", "clay_pot", "clay_bowl"]
const HOLD := INTO + [Bouquets.ID]  ## Whatever has stems of its own.
const LIMIT := 15  ## Never more than this in one, whatever a home or a friend's phone says.

const GREEN := "green"
const PAPER := "paper"  ## Bouquets, see core/bouquets.gd.
const NINE := "nine"
const SHORE := "shore"
## What opens after how many stems, the nearest first. What comes after these isn't built yet, so nobody is told of it.
## Cutting stems and bending them is there from the first: it is what makes one arrangement unlike another.
const LADDER := [{"id": GREEN, "opens": 6}, {"id": PAPER, "opens": 15}, {"id": NINE, "opens": 30}, {"id": SHORE, "opens": 45}]

const FLOWERS := ["pigface", "sea_daisy", "fan_flower", "paper_daisy", "beach_glory", "moonflower", "ginger", "banksia", "coast_rosemary", "lilly_pilly", "grass_tree", "beach_hibiscus", "tea_tree", "boronia", "white_boronia",
	"coral_daisy", "blue_glory", "blush_moonflower", "plum_ginger", "sky_daisy", "lagoon_daisy", "midnight_glory"]
const GREENS := ["nest_fern", "tree_fern", "sea_spinach", "silver_grass"]
const STUFF := ["driftwood", "shells"]  ## These two are materials,
const FINDS := ["k_blue_feather"]  ## and this lies among the keepsakes.

const TALL := [0.17, 0.62]  ## The least and the most a stem stands over the rim, as it is picked.
const SHORT := [0.03, 0.20]  ## And once it is cut.
const LEAN := 1.7
const NODS := {"nest_fern": 0.6, "tree_fern": 0.7, "silver_grass": 0.5, "sea_spinach": 0.4, "ginger": 0.05, "banksia": 0.1, "grass_tree": 0.0, "k_blue_feather": 0.35, "driftwood": 0.0, "shells": 0.1}  ## How far each nods by itself. The rest a little.
const NOD := 0.2


static func ensure(sim: Sim) -> void:
	if sim.state.get("flowers") is Dictionary:
		return
	var n := 0
	for item: Dictionary in Rooms.items(sim) + sim.state.bag.stored_items:
		n += int(item.get("look") is Dictionary and item.look.get("flower") is String and item.id == "clay_vase")
	sim.state.flowers = {"stems": n, "back": {}}


static func count(sim: Sim) -> int:
	return int(sim.state.get("flowers", {}).get("stems", 0))


## Whether this can be done here. Whatever isn't in LADDER always could be.
static func knows(sim: Sim, id: String) -> bool:
	if id == PAPER and Story.on and Named.is_told(sim, "button", "leaf"):  # Opening night needs one.
		return true
	return LADDER.all(func(s: Dictionary) -> bool: return s.id != id or count(sim) >= int(s.opens))


## After how many stems this opens, and whether so many are enough for it.
static func opens(id: String) -> int:
	return int(LADDER.filter(func(s: Dictionary) -> bool: return s.id == id)[0].opens)


static func at_least(stems_: int, id: String) -> bool:
	return stems_ >= opens(id)


## The next time that one holds more: {holds, left}, or nothing once it holds all it ever will.
static func until_more(stems_: int) -> Dictionary:
	for step: Array in [[GREEN, 5], [NINE, 9]]:
		if not at_least(stems_, step[0]):
			return {"holds": step[1], "left": opens(step[0]) - stems_}
	return {}


## The next few things to come, the nearest first.
static func ahead(sim: Sim, most := 2) -> Array:
	return LADDER.filter(func(s: Dictionary) -> bool: return not knows(sim, s.id)).slice(0, most)


## How many stems one holds now.
static func most(sim: Sim) -> int:
	return 9 if knows(sim, NINE) else 5 if knows(sim, GREEN) else 3


# --- The way in -------------------------------------------------------------------------------------------------------


## Whether the player has met it, and there is a bench to do it at.
static func can(sim: Sim) -> bool:
	return Unfold.knows(sim, PART) and Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id == BENCH)


## Notes that there is all it takes, so that it can have its turn. See Unfold.PARTS.
static func notice(sim: Sim) -> void:
	if sim.seen(READY):
		return
	var here: Array = Rooms.items(sim)
	if here.any(func(i: Dictionary) -> bool: return i.id == BENCH) and (here + sim.state.bag.stored_items).any(is_pot) \
			and FLOWERS.reduce(func(n: int, id: String) -> int: return n + have(sim, id), 0) >= 3:
		sim.mark_seen(READY)


static func is_pot(item: Dictionary) -> bool:
	return item.get("id") in INTO


## Whether this holds stems, or could: a pot, or a bouquet.
static func is_holder(item: Dictionary) -> bool:
	return item.get("id") in HOLD


## Those in the satchel, one of each look, the last one in first.
static func pots(sim: Sim) -> Array:
	var seen := {}
	var out := []
	var all: Array = sim.state.bag.stored_items.filter(is_pot)
	all.reverse()
	for item: Dictionary in all:
		if not seen.has(Sim.look_key(item)):
			seen[Sim.look_key(item)] = true
			out.append(item)
	return out


## What may go in here now, in the order it lies in the tray.
static func offered(sim: Sim) -> Array:
	return FLOWERS + (GREENS if knows(sim, GREEN) else []) + (STUFF + FINDS if knows(sim, SHORE) else [])


# --- The stems --------------------------------------------------------------------------------------------------------


static func is_known(id: Variant) -> bool:
	return id is String and (id in FLOWERS or id in GREENS or id in STUFF or id in FINDS)


## What stands in it, as it is saved.
static func stems(item: Dictionary) -> Array:
	var look: Variant = item.get("look")
	return look.stems if look is Dictionary and look.get("stems") is Array else []


static func holds_any(item: Dictionary) -> bool:
	return not stems(item).is_empty()


## The one flower of an old vase as a stem among others, standing where it stood.
static func open_up(item: Dictionary) -> void:
	if not item.get("look") is Dictionary or not item.look.get("flower") is String:
		return
	var id: String = item.look.flower
	item.look.erase("flower")
	item.look.stems = [stem(id, 0.1, 0.35, 0.34, nod_of(id))] + stems(item)


static func stem(id: String, turn: float, lean: float, long: float, bend: float) -> Dictionary:
	return {"id": id, "turn": snappedf(fposmod(turn, TAU), 0.01), "lean": snappedf(clampf(lean, 0.0, LEAN), 0.01), "long": snappedf(clampf(long, SHORT[0], TALL[1]), 0.005), "bend": snappedf(clampf(bend, -1.0, 1.0), 0.01)}


static func nod_of(id: String) -> float:
	return NODS.get(id, NOD)


## Only what can be drawn, from wherever it came: known stems, numbers in range, and no more than there can be.
static func tidy(from: Variant) -> Array:
	var out := []
	for s: Variant in from if from is Array else []:
		if out.size() >= LIMIT:
			break
		if s is Dictionary and is_known(s.get("id")):
			var n := func(key: String, usual: float) -> float: return float(s[key]) if Mend.is_number(s.get(key)) else usual
			out.append(stem(s.id, n.call("turn", 0.0), n.call("lean", 0.3), n.call("long", 0.3), n.call("bend", 0.0)))
	return out


# --- In and out of the satchel ----------------------------------------------------------------------------------------


static func have(sim: Sim, id: String) -> int:
	if id in STUFF:
		return int(sim.state.bag.materials.get(id, 0))
	return sim.state.bag.keepsakes.count(id) if id in FINDS else int(sim.state.bag.gifts.get(id, 0))


static func _move(sim: Sim, id: String, n: int) -> void:
	if id in STUFF:
		sim.state.bag.materials[id] = have(sim, id) + n
	elif id in FINDS:
		for i in absi(n):
			if n > 0:
				sim.state.bag.keepsakes.append(id)
			else:
				sim.state.bag.keepsakes.erase(id)
	else:
		sim.state.bag.gifts[id] = have(sim, id) + n
		if sim.state.bag.gifts[id] <= 0:
			sim.state.bag.gifts.erase(id)


## How many more of each there are in one than in the other, {id: n}. Less than none for what there is less of.
static func _more(than: Array, now: Array) -> Dictionary:
	var out := {}
	for s: Dictionary in now:
		out[s.id] = int(out.get(s.id, 0)) + 1
	for s: Dictionary in than:
		out[s.id] = int(out.get(s.id, 0)) - 1
	return out


## From now on these stand in it. What is new among them comes out of the satchel and what is gone goes back. Returns false,
## and changes nothing, if the satchel hasn't got it.
static func set_stems(sim: Sim, item: Dictionary, now: Array) -> bool:
	var more := _more(stems(item), now)
	for id: String in more:
		if more[id] > have(sim, id) or now.size() > maxi(LIMIT, stems(item).size()):
			return false
	for id: String in more:
		if more[id] != 0:
			_move(sim, id, -more[id])
	if not item.get("look") is Dictionary:
		item.look = {}
	item.look.stems = now.duplicate(true)
	if now.is_empty():
		item.look.erase("stems")
	sim.dirty = true
	return true


## An arrangement is as they want it. `before` is what stood in it when they began. Only a stem that has never stood in one
## counts. Returns what has opened with it, as in LADDER.
static func finish(sim: Sim, item: Dictionary, before: Array) -> Array:
	var had := LADDER.filter(func(s: Dictionary) -> bool: return knows(sim, s.id))
	var more := _more(before, stems(item))
	var back: Dictionary = sim.state.flowers.back
	for id: String in more:
		var used := mini(int(back.get(id, 0)), have(sim, id) + maxi(0, more[id]))  # Some may have been cooked or given away since.
		if more[id] < 0:
			used = mini(have(sim, id), int(back.get(id, 0)) - more[id])
		else:
			var again := mini(used, more[id])
			used -= again
			sim.state.flowers.stems = count(sim) + more[id] - again
		back[id] = used
		if used <= 0:
			back.erase(id)
	sim.dirty = true
	return LADDER.filter(func(s: Dictionary) -> bool: return knows(sim, s.id) and s not in had)


## All of it back into the satchel. Returns the ids.
static func empty(sim: Sim, item: Dictionary) -> Array:
	open_up(item)
	var before := stems(item).duplicate(true)
	var ours := before.filter(func(s: Dictionary) -> bool: return is_known(s.id))  # What a newer game put in stays for it.
	set_stems(sim, item, before.filter(func(s: Dictionary) -> bool: return s not in ours))
	finish(sim, item, before)
	return ours.map(func(s: Dictionary) -> String: return s.id)


## Something is about to be planted in the pot that stands here, if one does. What was arranged in it goes back first.
static func make_way(sim: Sim, tile: Vector2i) -> void:
	var pot := sim.item_at(tile)
	if is_pot(pot) and holds_any(pot):
		empty(sim, pot)


## Whether one of these is in something at home, ashore or in the satchel, so that it isn't looked for again.
static func holds(sim: Sim, id: String) -> bool:
	var has := func(item: Dictionary) -> bool: return stems(item).any(func(s: Variant) -> bool: return s is Dictionary and s.get("id") == id)
	return (Rooms.items(sim) + Outdoors.all(sim) + sim.state.bag.stored_items).any(func(i: Dictionary) -> bool:
		return has.call(i) or Shelf.pots(i).values().any(has))


# --- Where a stem goes ------------------------------------------------------------------------------------------------


## The rim of a pot as it stands in the garden: how high it is, and half as wide as its mouth.
static func mouth(id: String, look: Variant) -> Vector2:
	if id == Bouquets.ID:
		return Bouquets.RIM
	var rings: Array = Pottery.tidy(look).rings
	return Vector2(Pottery.height(rings) * (Pottery.FLAT if id == "clay_plate" else 1.0), rings[-1][1] - Pottery.WALL) * Pottery.GROWS


## The way a stem goes, from down in the pot to its head: four points.
static func path(rim: Vector2, s: Dictionary) -> Array:
	var out := Vector3(cos(s.turn), 0, sin(s.turn))
	var foot := -out * rim.y * 0.35 * minf(s.lean, 1.0) + Vector3(0, rim.x * 0.35, 0)
	var over := out * rim.y * 0.8 * minf(s.lean, 1.0) + Vector3(0, rim.x, 0)
	var way: Vector3 = (out * s.lean * 0.9 + Vector3.UP).normalized()
	var nods: Vector3 = (out * 0.35 - Vector3.UP * 0.45) * s.long * s.bend
	return [foot, over, over + way * s.long * 0.55 + nods * 0.2, over + way * s.long + nods]


## Which way its head looks.
static func faces(s: Dictionary) -> Vector3:
	var out := Vector3(cos(s.turn), 0, sin(s.turn))
	return ((out * s.lean * 0.9 + Vector3.UP).normalized() + (out * 0.7 - Vector3.UP * 0.4) * s.bend).normalized()


## The stem whose head is at a point, or as near it as a stem of that length goes. `turn` is for one that stands upright.
static func to_reach(rim: Vector2, id: String, head: Vector3, room := TALL, bend := NAN, turn := 0.0) -> Dictionary:
	var off := Vector2(head.x, head.z)
	if off.length() > 0.02:
		turn = atan2(head.z, head.x)
	bend = nod_of(id) if is_nan(bend) else bend
	var want := Vector2(off.length(), maxf(head.y - rim.x, 0.02))
	var aim := want
	var s := {}
	for again in 7:  # The nod moves the head, so it is aimed a little past it.
		var up := maxf(aim.y, 0.02)
		var lean := maxf(aim.x, 0.0) / (rim.y * 0.8 + up * 0.9)
		if lean > 1.0:
			lean = (aim.x - rim.y * 0.8) / (up * 0.9)
		lean = clampf(lean, 0.0, LEAN)
		s = {"id": id, "turn": turn, "lean": lean, "long": clampf(up * sqrt(1.0 + 0.81 * lean * lean), room[0], room[1]), "bend": bend}
		var end: Vector3 = path(rim, s)[3]
		aim += want - Vector2(end.x * cos(turn) + end.z * sin(turn), end.y - rim.x)
	return stem(id, turn, s.lean, s.long, bend)


## The same stem with its end bent so that the head comes as near a point as it can.
static func bent_to(rim: Vector2, s: Dictionary, head: Vector3) -> Dictionary:
	var best := s
	var near := INF
	for i in 21:
		var one: Dictionary = s.merged({"bend": snappedf(lerpf(-1.0, 1.0, i / 20.0), 0.01)}, true)
		var gap := (path(rim, one)[3] as Vector3).distance_to(head)
		if gap < near:
			near = gap
			best = one
	return best


## A good place for one more, for somebody who only touches a flower: each a third of the way round from the last, the first
## tall and upright.
static func next_place(all: Array, id: String, cut: bool) -> Dictionary:
	var i := all.size()
	return stem(id, 0.6 + i * 2.4, 0.12 if i == 0 else 0.45 + 0.12 * (i % 3), 0.12 if cut else 0.40 - 0.05 * (i % 4), nod_of(id))


# --- Mending ----------------------------------------------------------------------------------------------------------


static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.flowers
	if not Mend.is_number(it.get("stems")) or int(it.stems) < 0:
		said.append("flowers.stems")
		it.stems = 0
	if not it.get("back") is Dictionary:
		said.append("flowers.back")
		it.back = {}
	for id: String in it.back.keys():
		if not Mend.is_number(it.back[id]) or int(it.back[id]) < 1:
			said.append("flowers.back." + id)
			it.back.erase(id)


## What stands in one thing. A stem this build doesn't know, and whatever else is written on one, comes from a newer one and
## stays as it is.
static func mend_look(look: Dictionary, called: String, said: PackedStringArray) -> void:
	if not look.has("stems"):
		return
	if not look.stems is Array:
		said.append(called + ".look.stems")
		look.erase("stems")
		return
	for i in range(look.stems.size() - 1, -1, -1):
		var s: Variant = look.stems[i]
		if not s is Dictionary or not s.get("id") is String:
			said.append("%s.look.stems[%d]" % [called, i])
			look.stems.remove_at(i)
			continue
		for part: Array in [["turn", 0.0], ["lean", 0.3], ["long", 0.3], ["bend", 0.0]]:
			if not Mend.is_number(s.get(part[0])):
				said.append("%s.look.stems[%d].%s" % [called, i, part[0]])
				s[part[0]] = part[1]
