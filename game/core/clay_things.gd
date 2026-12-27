class_name ClayThings
extends RefCounted
## What cups, jugs, jars, teapots, tiles, great jars and fountains from the potter's wheel can do at home. The touches are in
## play/clay_touches.gd. Saved on the thing itself:
##   look.full   there is tea in a cup
##   look.open   false while a fountain's water is off
##   stood_day   the day of play on which a jar was first stood somewhere, counted as in Patterns.days_played
##   lodger      the kind of the very small crab that has moved into a jar. It goes wherever the jar goes and is never given
##               away with it. One home has one such jar.

const CUP := "clay_cup"
const JUG := "clay_jug"
const JAR := "clay_jar"
const TEAPOT := "clay_teapot"
const TILE := "clay_tile"
const GREAT_JAR := "clay_great_jar"
const FOUNTAIN := "clay_fountain"
const ON_TABLES := [CUP, JUG, JAR, TEAPOT]  ## A touch right on one of these does what it is for, also where it stands on a table.
const NEAR := 1.6  ## Metres from a teapot on the ground to a cup it still pours into.
const MOST_CUPS := 6
const REACH := 1  ## Tiles from a jug to the plants it waters.
const QUIET_DAYS := 2  ## Days of play a jar stands before somebody small moves in.
const LODGERS := ["biscuit", "dapple", "button", "moss", "straw", "berry"]


## The piece itself in place `place` of a table, or {}.
static func on_table(table: Dictionary, place: int) -> Dictionary:
	var there := Shelf.at(table, place) if place >= 0 else {}
	return there.thing if there.get("kind") == "stored" and there.thing.id in ON_TABLES else {}


## The cups on a table, by place.
static func cups_on(table: Dictionary) -> Dictionary:
	var out := {}
	for place in Shelf.places(table).size():
		var there := on_table(table, place)
		if there.get("id") == CUP:
			out[place] = there
	return out


static func is_full(cup: Dictionary) -> bool:
	return cup.get("look") is Dictionary and is_same(cup.look.get("full"), true)


static func fill(sim: Sim, cup: Dictionary, full: bool) -> void:
	if not cup.get("look") is Dictionary:
		cup.look = Pottery.tidy({"rings": Pottery.form("cup")})
	if full:
		cup.look.full = true
	else:
		cup.look.erase("full")
	sim.dirty = true


## The same cup as it lies in the satchel, where nobody carries tea. Anything else is as it is.
static func emptied(thing: Dictionary) -> Dictionary:
	if thing.get("id") != CUP or not is_full(thing):
		return thing
	var out := thing.duplicate(true)
	out.look.erase("full")
	return out


static func runs(fountain: Dictionary) -> bool:
	return not (fountain.get("look") is Dictionary and is_same(fountain.look.get("open"), false))


## The plants right beside these tiles that would like some water.
static func thirsty(sim: Sim, cells: Array) -> Array:
	return sim.state.home.plants.filter(func(p: Dictionary) -> bool:
		var at := Sim.tile_of(p)
		return sim.can_care(p) and cells.any(func(c: Vector2i) -> bool: return maxi(absi(c.x - at.x), absi(c.y - at.y)) <= REACH and sim.terrace_of(c) == sim.terrace_of(at)))


# --- Whoever lives in a jar -------------------------------------------------------------------------------------------


static func lodger(jar: Dictionary) -> String:
	return jar.lodger if jar.get("id") == JAR and jar.get("lodger") is String else ""


## A jar has been stood somewhere. The first time counts.
static func stands(sim: Sim, thing: Dictionary) -> void:
	if thing.get("id") == JAR and not thing.has("stood_day"):
		thing.stood_day = Patterns.days_played(sim)


## Every jar this home has, wherever it is: in the garden, in a room, on a table or a shelf, and in the satchel.
static func jars(sim: Sim) -> Array:
	var out := []
	for item: Dictionary in Rooms.items(sim) + sim.state.bag.stored_items:
		if item.id == JAR:
			out.append(item)
		for pot: Variant in item.get("pots") if item.get("pots") is Array else []:
			if pot is Dictionary and pot.get("thing") is Dictionary and pot.thing.get("id") == JAR:
				out.append(pot.thing)
	return out


## Somebody moves into this jar if it has stood long enough and nobody lives in another. Returns whether somebody does now.
static func moves_in(sim: Sim, jar: Dictionary) -> bool:
	if lodger(jar) != "" or jar.get("id") != JAR or not jar.has("stood_day"):
		return lodger(jar) != ""
	if Patterns.days_played(sim) - int(jar.stood_day) < QUIET_DAYS or jars(sim).any(func(j: Dictionary) -> bool: return lodger(j) != ""):
		return false
	jar.lodger = LODGERS[posmod(int(jar.stood_day) + int(sim.state.get("created_utc", 0.0)), LODGERS.size())]
	sim.dirty = true
	return true


static func mend(item: Dictionary, said: PackedStringArray) -> void:
	if item.get("id") != JAR:
		return
	if item.has("lodger") and not item.lodger is String:
		said.append("clay_jar.lodger")
		item.lodger = LODGERS[0]  # Somebody did live there.
	if item.has("stood_day") and not Mend.is_number(item.stood_day):
		said.append("clay_jar.stood_day")
		item.erase("stood_day")
