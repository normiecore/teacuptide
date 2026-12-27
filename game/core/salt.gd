class_name Salt
extends RefCounted
## Sea salt. A bowl the player made, standing in the garden, can be filled with sea water. It dries by itself like whatever is
## in a machine (core/refine.gd): done when the giant crab next gets where it is going, or after as long as a walk takes. Then
## a touch takes the salt out, and until then nothing waits for anybody.
##
## The bowl keeps {walks, done_utc, s} in look.brine: how many walks the crab had made by then, when it is done at the
## latest, and how it looks now, WATER, RIM or DRY. A bowl that some animal here drinks from is never offered it.

const ID := "salt"
const BOWL := "clay_bowl"
const KEY := "brine"
const GIVES := 2
const WATER := 1
const RIM := 2  ## Half gone, with a white rim.
const DRY := 3


static func in_bowl(bowl: Dictionary) -> Dictionary:
	var look: Variant = bowl.get("look")
	return look[KEY] if bowl.get("id") == BOWL and look is Dictionary and look.get(KEY) is Dictionary else {}


static func is_in(bowl: Dictionary) -> bool:
	return not in_bowl(bowl).is_empty()


static func _bowls(sim: Sim) -> Array:
	return Rooms.garden(sim).items.filter(func(i: Dictionary) -> bool: return i.id == BOWL)


## Bowls an animal can drink from, as play/kin.gd looks for them. It takes the last of them.
static func _to_drink(sim: Sim) -> Array:
	return _bowls(sim).filter(func(i: Dictionary) -> bool: return i.get("look") is Dictionary and not is_in(i) and not Arranging.holds_any(i) and not House.is_up(Sim.tile_of(i)))


## Whether somebody who lives here would go without if this one were filled with sea water: it is the only one, or the one
## they use.
static func is_somebodys(sim: Sim, bowl: Dictionary) -> bool:
	var here := _to_drink(sim)
	if here.is_empty() or not is_same(here[-1], bowl):
		return false
	return Kin.mine(sim).any(func(c: Dictionary) -> bool: return c.from != "settled" and (c.made.has("bowl") or Kin.wish(sim, c) == "bowl"))


static func can_fill(sim: Sim, bowl: Dictionary) -> bool:
	return bowl.get("id") == BOWL and bowl.get("look") is Dictionary and not is_in(bowl) and not Arranging.holds_any(bowl) and bowl.look.get("flower") == null \
			and _bowls(sim).any(func(i: Dictionary) -> bool: return is_same(i, bowl)) and not Rooms.is_inside(sim) and not is_somebodys(sim, bowl)


static func fill(sim: Sim, bowl: Dictionary, now: float) -> bool:
	if not can_fill(sim, bowl):
		return false
	bowl.look.erase("full")
	bowl.look[KEY] = {"walks": int(sim.state.crab.walks), "done_utc": now + sim.walk_seconds(), "s": WATER}
	sim.dirty = true
	return true


static func stage(sim: Sim, bowl: Dictionary, now: float) -> int:
	var it := in_bowl(bowl)
	if it.is_empty():
		return 0
	if Mend.is_number(it.get("walks")) and int(sim.state.crab.walks) > int(it.walks) or not Mend.is_number(it.get("done_utc")) or float(it.done_utc) <= now:
		return DRY
	return RIM if float(it.done_utc) - now < sim.walk_seconds() * 0.5 else WATER


static func is_dry(sim: Sim, bowl: Dictionary, now: float) -> bool:
	return stage(sim, bowl, now) == DRY


## Time goes by. Returns whether any bowl looks different.
static func step(sim: Sim, now: float) -> bool:
	var changed := false
	for bowl: Dictionary in _bowls(sim):
		if is_in(bowl) and int(in_bowl(bowl).get("s", 0)) != stage(sim, bowl, now):
			in_bowl(bowl).s = stage(sim, bowl, now)
			changed = true
	sim.dirty = sim.dirty or changed
	return changed


## Takes the salt. Returns how much, which is none before it is dry.
static func collect(sim: Sim, bowl: Dictionary, now: float) -> int:
	if not is_dry(sim, bowl, now):
		return 0
	bowl.look.erase(KEY)
	sim.state.bag.materials[ID] = int(sim.state.bag.materials.get(ID, 0)) + GIVES
	sim.state.bag.material_sources.get_or_add(ID, sim.state.crab.place)
	sim.dirty = true
	return GIVES


## The bowl goes into the satchel. Salt goes along, and sea water goes back where it came from.
static func clear(sim: Sim, bowl: Dictionary) -> void:
	if is_in(bowl) and collect(sim, bowl, float(sim.state.last_seen_utc)) == 0:
		bowl.look.erase(KEY)


static func shift(sim: Sim, by: float) -> void:
	for bowl: Dictionary in Rooms.items(sim):
		if is_in(bowl) and Mend.is_number(in_bowl(bowl).get("done_utc")):
			in_bowl(bowl).done_utc = float(in_bowl(bowl).done_utc) + by


## Without knowing when, it is dry now, so that nothing in it is lost.
static func mend(item: Dictionary, said: PackedStringArray) -> void:
	if item.get("id") != BOWL or not item.get("look") is Dictionary or not item.look.has(KEY):
		return
	if not item.look[KEY] is Dictionary:
		said.append("%s.look.%s" % [item.id, KEY])
		item.look[KEY] = {"s": DRY}
	for key: String in ["walks", "done_utc", "s"]:
		if item.look[KEY].has(key) and not Mend.is_number(item.look[KEY][key]):
			said.append("%s.look.%s.%s" % [item.id, KEY, key])
			item.look[KEY].erase(key)
	if item.look[KEY].is_empty():
		item.look[KEY] = {"s": DRY}


## What friends see of it: how it looks now.
static func tidy(brine: Variant) -> Dictionary:
	return {"s": clampi(Friends.whole(brine.get("s"), WATER), WATER, DRY)} if brine is Dictionary else {}


## Where to get some, as Sim.where_is() has it.
static func where_is(sim: Sim, now: float) -> Dictionary:
	var bowls := _bowls(sim)
	var how := "salt_make"
	if bowls.any(func(b: Dictionary) -> bool: return is_dry(sim, b, now)):
		how = "salt_ready"
	elif bowls.any(is_in):
		how = "salt_drying"
	elif bowls.any(func(b: Dictionary) -> bool: return b.get("look") is Dictionary and not Arranging.holds_any(b) and not is_somebodys(sim, b)):
		how = "salt_fill"
	return {"how": how, "place": sim.state.crab.place, "when": ""}
