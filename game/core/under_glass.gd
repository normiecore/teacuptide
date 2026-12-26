class_name UnderGlass
extends RefCounted
## The large glasshouse: two rows of beds with a walk between them, built a stage at a time (core/stages.gd), and each
## stage does something as soon as it stands.
##   1  the beds: eight, to plant in like any other
##   2  the frame, with gutters of copper: what grows in it is watered by itself, as beside a channel
##   3  the glass: everything takes half as long, as in the small glasshouse (core/workshop.gd)
##   4  the round window: butterflies stay in it by day, and every plant gives one more when it is picked
## It stands in the garden only. Nothing about it is saved but how far it is built.

const ID := "large_glasshouse"
const HANGING := "hanging_garden"  ## Three pots in ropes. Things like it have the tag "hung", and are walked under everywhere.
const FRAME := 2
const GLASS := 3
const WINDOW := 4


static func built(house: Dictionary) -> int:
	return Stages.built(house) if house.get("id", "") == ID else 0


## Whether one of the tiles a thing stands on has earth in it. Some have a walk down the middle.
static func is_bed(sim: Sim, item: Dictionary, tile: Vector2i) -> bool:
	return sim.content.is_planter(item.get("id", "")) and (hangs(sim.content, item) or not Placing.goes_under(sim, item, tile))


## Whether its pots hang over people's heads, so that every tile under it is a way as well as a bed.
static func hangs(content: Content, item: Dictionary) -> bool:
	return "hung" in content.objects.get(item.get("id", ""), {}).get("tags", [])


## Whether what grows on this tile grows over people's heads, and not in the ground there.
static func is_overhead(sim: Sim, tile: Vector2i) -> bool:
	return hangs(sim.content, sim.item_at(tile))


## Whether a plant gets too tall, or too heavy with fruit, for a pot that hangs.
static func too_tall(content: Content, id: String) -> bool:
	return content.plants.get(id, {}).get("tags", []).any(func(tag: String) -> bool: return tag in ["tree", "tall", "fruit"])


## The corners of its tiles where its posts stand, which nobody cuts across: {tile and the way across it, see Home.can_cross: true}.
static func posts(sim: Sim) -> Dictionary:
	var out := {}
	for item: Dictionary in sim.state.home.items:
		if not hangs(sim.content, item):
			continue
		var there := sim.cells(item.id, Sim.tile_of(item), int(item.turn))
		for x: int in [there[0].x * 2 - 1, there[-1].x * 2 + 1]:
			for y: int in [there[0].y * 2 - 1, there[-1].y * 2 + 1]:
				out[Vector2i(x, y)] = true
	return out


## The tiles of a pot, a trough or a glasshouse that something can grow in.
static func beds(sim: Sim, item: Dictionary) -> Array:
	return sim.cells(item.id, Sim.tile_of(item), int(item.turn)).filter(func(t: Vector2i) -> bool: return is_bed(sim, item, t))


static func standing(sim: Sim, least := 1) -> Array:
	return Rooms.garden(sim).items.filter(func(i: Dictionary) -> bool: return built(i) >= least)


## The large glasshouse this grows in, built at least so far, or {}.
static func over(sim: Sim, plant: Dictionary, least := 1) -> Dictionary:
	for house: Dictionary in standing(sim, least):
		if Sim.tile_of(plant) in beds(sim, house) and Rooms.garden(sim).plants.any(func(p: Dictionary) -> bool: return is_same(p, plant)):
			return house
	return {}


## The tiles its gutters water: {tile: true}.
static func watered(sim: Sim) -> Dictionary:
	var out := {}
	if not Rooms.is_inside(sim):
		for house: Dictionary in standing(sim, FRAME):
			for tile: Vector2i in beds(sim, house):
				out[tile] = true
	return out


## How many more a plant gives there.
static func more(sim: Sim, plant: Dictionary) -> int:
	return int(not over(sim, plant, WINDOW).is_empty())
