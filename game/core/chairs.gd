class_name Chairs
extends RefCounted
## Who is sure to be on a beach while the story is on, for the two on the deck at the far end of Long Sand (core/deck.gd), and the
## seat somebody leaves there. What they say is in data/story/beside_1.json, what is done by hand in jobs_beside_1.json, and
## play/story/beside_1.gd does it. Nobody is ever looked for: once the deck is laid one of them is on it, and the other near it.
## Saved in state.story.chairs as {"seat": {"id", "skin", "at": [x, z] from the middle of the one chair, in metres}}.

const SITS := "holiday"
const DRAWS := "mapmaker"
const NEARER := "story:seat_nearer"
const BESIDE := Vector2(1.05, 0.10)  ## Where the seat ends up, from the middle of the one chair.
const HAND := 0.22  ## Metres it has moved by the next look.
const NOT := ["arbour", "low_wall", "hanging_chair", "rope_swing", "swing_bench", "potters_wheel"]  ## One can sit on these, but nobody leaves one lying about.
const WIDEST := 2  ## Tiles. Anything longer doesn't fit on the deck.

static var chosen := ""  ## Which seat is about to be left there, and its colour.
static var chosen_skin: Variant = null
static var chosen_at := Vector2(1.05, 0.9)


static func is_on(sim: Sim) -> bool:
	return Story.on and Deck.is_up(sim)


## Who is always on this beach now.
static func here(sim: Sim, place: String) -> Array:
	if not is_on(sim):
		return []
	var on_hill := is_on_hill(sim)
	match place:
		"long_sand":
			return ([SITS] if Folk.may_come(sim, SITS) else []) + ([DRAWS] if not on_hill and Folk.may_come(sim, DRAWS) else [])
		"grass_shoulder":
			return [DRAWS] if on_hill else []
	return []


## And who isn't anywhere but there.
static func is_elsewhere(sim: Sim, who: String, place: String) -> bool:
	return is_on(sim) and (who == SITS and place != "long_sand" or who == DRAWS and is_on_hill(sim) and place != "grass_shoulder")


static func is_on_hill(sim: Sim) -> bool:
	return Favours.is_told(sim, "m_chairs_two") and not Favours.is_told(sim, "m_chairs_hill")


## Whether both of them sit there.
static func sits_too(sim: Sim) -> bool:
	return Story.on and Favours.is_told(sim, "m_chairs_two") and not is_on_hill(sim)


# --- The seat -----------------------------------------------------------------------------------------------------------


static func fits(content: Content, id: String) -> bool:
	if id in NOT or not ObjectModels.is_seat(id) or ObjectModels.seat(id)[2] != "sit" or not content.objects.has(id):
		return false
	var size := content.size_of(id, 0)
	return size.x <= WIDEST and size.y == 1


## The sorts of seat in the satchel: [id, skin], each once.
static func in_bag(sim: Sim) -> Array:
	var out := []
	for item: Dictionary in sim.state.bag.stored_items:
		if fits(sim.content, item.id) and not out.any(func(had: Array) -> bool: return had[0] == item.id):
			out.append([item.id, item.get("skin")])
	return out


## The one that was chosen goes from the satchel onto the deck.
static func leave_seat(sim: Sim) -> void:
	var bag: Array = sim.state.bag.stored_items
	var at := bag.find_custom(func(i: Dictionary) -> bool: return i.id == chosen)
	if at < 0:
		at = bag.find_custom(func(i: Dictionary) -> bool: return fits(sim.content, i.id))
	if at < 0:
		return
	var item: Dictionary = bag.pop_at(at)
	Story.of(sim).chairs = {"seat": {"id": item.id, "skin": item.get("skin"), "at": [chosen_at.x, chosen_at.y]}}
	chosen = ""
	sim.dirty = true


## {} where nobody has left one: in a home that was further on before there was any of this, the second is a folding chair.
static func seat(sim: Sim) -> Dictionary:
	var it: Variant = Story.of(sim).get("chairs", {}).get("seat", {})
	return it if it is Dictionary and sim.content.objects.has(it.get("id", "")) else {}


static func seat_at(sim: Sim) -> Vector2:
	var at: Array = seat(sim).get("at", [BESIDE.x, BESIDE.y])
	return BESIDE if Favours.is_told(sim, "m_chairs_two") else Vector2(at[0], at[1])


## Somebody has looked away. It stands a hand nearer.
static func moves(sim: Sim) -> void:
	if seat(sim).is_empty() or Favours.is_told(sim, "m_chairs_two"):
		return
	var to := seat_at(sim).move_toward(BESIDE, HAND)
	seat(sim).at = [to.x, to.y]
	sim.mark_seen(NEARER)
	sim.dirty = true


static func mend(story: Dictionary, said: PackedStringArray) -> void:
	if not story.has("chairs"):
		return
	var it: Variant = story.chairs.get("seat") if story.chairs is Dictionary else null
	if not it is Dictionary or not it.get("id") is String:
		said.append("story.chairs")
		story.erase("chairs")
	elif not (it.get("at") is Array and it.at.size() == 2 and it.at.all(Mend.is_number)):
		said.append("story.chairs.seat.at")
		it.at = [BESIDE.x, BESIDE.y]
