class_name Laundry
extends RefCounted
## The rules for washing clothes. A garment (core/wardrobe.gd) can have three more things, each only while it is so:
##   marks: "earth" or "sand", one light layer that never gets worse and stays until it is washed
##   wet: seconds of sunshine it still wants, and wet_utc: when that was last reckoned
##   scent: the flower that was in the water, and aired: dried on a line or a rail, so warm to put on
##   whose: the key of the animal it was taken off to be washed, until somebody has it on again (core/wardrobe.gd)
## Marked or wet, it can be worn and lent like any other. Nobody minds, and nothing is lost by leaving it.

const DRY := 240.0  ## Seconds in the sun.
const SLOW := 0.4  ## How fast it goes under cloud, after dark, worn, in the basket, and while nobody is there.
const AWAY := 90.0  ## A gap longer than this was spent away, and nobody knows what the weather did.
const MOST := 4  ## In one wash, as many as there are pegs on a line.
const TUBS := ["ferry_bucket", "bath_tub", "tin_bath", "rain_barrel"]
const LINES := ["washing_line", "short_washing_line", "long_washing_line", "towel_rail"]  ## What washing hangs on.
const FIRES := ["stove", "fire_ring", "fire_bowl"]
const NEAR := 6  ## Squares from a fire at which a rail is warmed by it.
const CATCHES := ["body", "feet"]  ## What gets earth and sand on it.
const DIRT := ["earth", "sand"]


## Whether there is something at home to wash in. Until then nothing gets marked.
static func has_tub(sim: Sim) -> bool:
	return Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id in TUBS)


static func is_marked(item: Dictionary) -> bool:
	return item.has("marks")


static func is_wet(item: Dictionary) -> bool:
	return float(item.get("wet", 0.0)) > 0.0


## How wet it looks: 3 is dripping, 0 is dry.
static func stage(item: Dictionary) -> int:
	return clampi(ceili(float(item.get("wet", 0.0)) / DRY * 3.0), 0, 3)


## The day leaves something on what they have on. Returns whether it is new.
static func mark(sim: Sim, what: String) -> bool:
	if not has_tub(sim):
		return false
	var fresh := false
	for item: Dictionary in Wardrobe.worn(sim).values():
		if Wardrobe.about(item.id).slot in CATCHES and not is_marked(item):
			item.marks = what
			fresh = true
	sim.dirty = sim.dirty or fresh
	return fresh


## What goes in the water: whatever is marked, worn before put by, then what is off a bed, or else what they have on. Uids.
static func to_wash(sim: Sim) -> Array:
	var out := []
	for at: String in ["worn", "basket"]:
		for item: Dictionary in Wardrobe.items(sim):
			if item.at == at and is_marked(item):
				out.append(int(item.uid))
	for item: Dictionary in Wardrobe.items(sim):
		if Linen.waits(item):
			out.append(int(item.uid))
	if out.is_empty():
		for slot: String in ["body", "neck", "feet", "head"]:
			var item: Dictionary = Wardrobe.worn(sim).get(slot, {})
			if not item.is_empty() and not is_wet(item):
				return [int(item.uid)]
	return out.slice(0, MOST)


## Takes these off, and puts something clean on instead if there is any. What an animal had on is kept in mind as its own.
static func undress(sim: Sim, uids: Array, now: float) -> void:
	for uid: int in uids:
		var item := Wardrobe.by_uid(sim, uid)
		if item.is_empty() or item.at == "basket":
			continue
		var bare: bool = item.at == "worn" and Wardrobe.about(item.id).slot == "body"
		var from: Variant = item.who if item.at == "friend" else null
		Wardrobe.take_off(sim, uid)
		if from != null:
			item.whose = from
		if bare:
			for other: Dictionary in Wardrobe.in_basket(sim):
				if Wardrobe.about(other.id).slot == "body" and int(other.uid) not in uids and not is_marked(other) and not is_wet(other):
					Wardrobe.wear(sim, int(other.uid), now)
					break


## Clean, and dripping. `scent` is the flower that was in the water, or "".
static func wash(sim: Sim, uids: Array, now: float, scent := "") -> void:
	for uid: int in uids:
		var item := Wardrobe.by_uid(sim, uid)
		if item.is_empty():
			continue
		for old: String in ["marks", "scent", "aired"]:
			item.erase(old)
		item.sunny = null
		item.wet = DRY
		item.wet_utc = now
		if scent != "":
			item.scent = scent
	sim.dirty = true


## How many pieces hang on the lines in the garden, where anybody can see them.
static func hung(sim: Sim) -> int:
	var lines := _in_the_garden(sim)
	return Wardrobe.items(sim).filter(func(i: Dictionary) -> bool: return i.at == "line" and int(i.line_uid) in lines).size()


static func _in_the_garden(sim: Sim) -> Array:
	return Rooms.garden(sim).items.filter(func(i: Dictionary) -> bool: return Sizes.kind(i.id) == "washing_line").map(func(i: Dictionary) -> int: return int(i.uid))


## What came out of the wash and hangs nowhere yet.
static func to_hang(sim: Sim) -> Array:
	return Wardrobe.in_basket(sim).filter(is_wet)


## A shower on the lines in the garden. It only has to dry again. Returns whether anything got wetter to look at.
static func rain(sim: Sim, now: float) -> bool:
	var lines := _in_the_garden(sim)
	var changed := false
	for item: Dictionary in Wardrobe.items(sim):
		if item.at == "line" and int(item.line_uid) in lines:
			changed = changed or stage(item) < 3
			item.wet = DRY
			item.wet_utc = now
			item.erase("aired")
	sim.dirty = sim.dirty or changed
	return changed


## Time goes by. `sky` is how fast things dry on a line in the garden just now. Returns whether anything looks drier.
static func dry(sim: Sim, now: float, sky: float) -> bool:
	var changed := false
	for item: Dictionary in Wardrobe.items(sim).duplicate():
		if not is_wet(item):
			continue
		var before := stage(item)
		var gone := maxf(0.0, now - float(item.get("wet_utc", now)))
		item.wet = float(item.wet) - gone * (SLOW if gone > AWAY else speed(sim, item, sky))
		item.wet_utc = now
		if item.wet <= 0.0:
			item.erase("wet")
			item.erase("wet_utc")
			if item.at == "line":
				item.aired = true
			elif Linen.is_linen(item):
				Linen.put_back(sim, item)
				changed = true
		changed = changed or stage(item) != before
	sim.dirty = sim.dirty or changed
	return changed


static func speed(sim: Sim, item: Dictionary, sky: float) -> float:
	if item.at != "line":
		return SLOW
	for home: Dictionary in [Rooms.garden(sim)] + Rooms.all(sim).values():
		for on: Dictionary in home.items:
			if int(on.uid) == int(item.line_uid) and on.id in LINES:
				return sky if Sizes.kind(on.id) == "washing_line" else (1.0 if _by_a_fire(sim, home, on) else SLOW)
	return SLOW


static func _by_a_fire(sim: Sim, home: Dictionary, rail: Dictionary) -> bool:
	return home.items.any(func(i: Dictionary) -> bool:
		if i.id not in FIRES or not sim.is_on(i):
			return false
		var off := (Sim.tile_of(i) - Sim.tile_of(rail)).abs()
		return maxi(off.x, off.y) <= NEAR)


## The flower whose scent goes along with them today, or "".
static func scent(sim: Sim) -> String:
	for item: Dictionary in Wardrobe.worn(sim).values():
		if item.get("sunny") != null and int(item.sunny) == int(sim.state.visit.number) and Wardrobe.dyes().has(item.get("scent")):
			return item.scent
	return ""


## Whatever makes no sense in a home that is being read is left out. For Mend.
static func mend(item: Dictionary, said: PackedStringArray) -> void:
	for key: String in ["wet", "wet_utc"]:
		if item.has(key) and not Mend.is_number(item[key]):
			said.append("wardrobe.items.%s.%s" % [item.id, key])
			item.erase(key)
	if item.has("wet") != item.has("wet_utc"):
		item.erase("wet")
		item.erase("wet_utc")
	if item.has("wet"):
		item.wet = clampf(float(item.wet), 0.0, DRY)
	for key: String in ["marks", "scent", "whose"]:
		if item.has(key) and not item[key] is String:
			said.append("wardrobe.items.%s.%s" % [item.id, key])
			item.erase(key)
	if item.has("of") and not Mend.is_number(item.of):
		said.append("wardrobe.items.%s.of" % item.id)
		item.erase("of")
	if item.has("aired") and not item.aired is bool:
		said.append("wardrobe.items.%s.aired" % item.id)
		item.erase("aired")
