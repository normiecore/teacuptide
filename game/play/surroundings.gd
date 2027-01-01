class_name Surroundings
extends Node
## What there is to hear of where the player is: which place, what lies beyond it, how much lives at home, the rain on the
## roof, and the ground under their feet. What each of these sounds like is up to audio/.

const FEET := [0.85, 0.6]  ## How loud the left and the right foot are. Nobody walks like a clock.
const LAID := {"boards": "step_wood", "grass": "step_grass", "sand": "step_sand", "water": "step_water", "stone": "step_stone", "moss": "step_grass", "soil": "step_earth"}  ## Groundwork.what_is.
const OF := {"wood": "step_wood", "stone": "step_stone", "cloth": "step_rug", "metal": "step_stone"}  ## Hands.matter of what lies there.
const SAND := {"long_sand": 99, "far_sand": 4, "bay": 99, "bay_far": 99, "dunes": 99, "river_mouth": 1, "grass_shoulder": 1, "far_shoulder": 1, "terraces": 0, "sounding_caves": 1, "washing_cove": 1}  ## Up to which level a place is sand,
static var ABOVE := Places.with("step", {"far_sand": "step_grass", "middle": "step_grass", "burrows": "step_earth", "river_mouth": "step_grass", "green_pool": "step_earth", "grass_shoulder": "step_grass", "far_shoulder": "step_grass", "terraces": "step_grass", "sounding_caves": "step_stone", "washing_cove": "step_grass"})  ## and what comes after.
const NEAR_ICE := 0.35  ## How much of the ice is heard from the beach it lies at.
const SWAMP := {"frogs_far": 1.0, "insects_dusk": 0.9, "insects_night": 0.9}  ## What the swamp in the dunes adds: everybody in it at once, as the light goes.
const UNDER := 1.7  ## In a hut or a cottage the roof is the nearest thing there is to hear, but the walls turn everything down.
const GREEN := 2  ## The step from which grass has covered the floor of the dunes.

var game: Node
var _look := 0.0


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	game.person.footfall.connect(_on_footfall)


## Every frame. `place` is a landing, what lies behind one, or "sea" for the crab's back.
func step(dt: float, place: String, light: String, moving: bool) -> void:
	var sound: Sound = game.sound
	_look -= dt
	if _look <= 0.0:
		_look = 1.0
		var sim: Sim = game.here_sim()
		sound.nature.alive = living(sim) if place == "sea" else {"ice": NEAR_ICE} if game.shore and game.shore.berg else SWAMP if place == Swamp.PLACE and Swamp.is_up(sim) else {}
		sound.nature.also = "swamp" if place == Swamp.PLACE and Swamp.is_up(sim) else ""
		sound.nature.beyond = sim.state.crab.place if place == "sea" and not moving else ""
	sound.small.ground = under_foot()
	sound.set_scene(place, light, moving, game.chill.on_ice())
	if game.weather.rain > 0.05 and is_covered():
		sound.keep("rain_roof", game.weather.rain * (UNDER if game.together.my_place() > 0 else 1.0))


func _on_footfall(left: bool) -> void:
	game.sound.small.foot(FEET[int(not left)])


## Whether there is a roof over the player that rain falls on.
func is_covered() -> bool:
	return game.together.my_place() > 0 or game.shore == null and not House.at(game.here_sim(), game.walker.tile).is_empty() and not House.at(game.here_sim(), game.walker.tile).get("roof", "") == ""


# --- Home ---------------------------------------------------------------------------------------------------------------


## The sounds that a home has because of what lives there, {bed: how loud}. A bare one has only the sea.
static func living(sim: Sim) -> Dictionary:
	var garden: Dictionary = Rooms.garden(sim)
	var trees := 0
	for plant: Dictionary in garden.plants:
		if sim.content.plants.has(plant.id) and "tree" in sim.content.plants[plant.id].tags and sim.is_grown(plant):
			trees += 1
	var water := 0
	for item: Dictionary in garden.items:
		water += 1 if item.id == Groundwork.WATER else 3 if item.id == "small_pond" else 0
	return {
		"leaves": minf(0.6, 0.12 * trees),
		"birds_far": minf(0.45, 0.09 * trees),
		"bees": minf(0.7, 0.2 * Links.bee_pairs(sim).size()),
		"frogs_far": minf(0.6, 0.12 * water),
		"insects_dusk": minf(0.4, 0.03 * garden.plants.size()),
		"insects_night": minf(0.45, 0.03 * garden.plants.size()),
	}


# --- Under foot ---------------------------------------------------------------------------------------------------------


func under_foot() -> String:
	var tile: Vector2i = game.walker.tile
	if game.shore == null:
		return at_home(game.here_sim(), tile, game.together.my_place() > 0)
	if game.shore.berg and Iceberg.has(tile):
		return "step_snow"
	if Shore.part_under(game.shore.place, tile) == FarSand.PLACE and FarSand.is_under(tile, Wildlife.tide(game.clock.now())):
		return "step_water"
	return ashore(game.shore.place, tile, Revive.step(game.sim, Dunes.PLACE) >= GREEN)


static func at_home(sim: Sim, tile: Vector2i, inside: bool) -> String:
	var lies := sim.item_at(tile, true)
	if not lies.is_empty() and OF.has(Hands.matter(lies.id)):
		return OF[Hands.matter(lies.id)]
	if inside or not House.at(sim, tile).is_empty():
		return "step_wood"
	return LAID.get("boards" if House.is_bare(sim, tile) else Groundwork.what_is(sim, tile), "step_shell")


static func ashore(place: String, tile: Vector2i, green: bool) -> String:
	place = Shore.part_under(place, tile)
	var own: Vector2i = tile - Shore.ORIGIN.get(place, Vector2i.ZERO)
	var c := _drawn(place, own)
	if c == "=":
		return "step_wood"
	if c == "" or c == "~":  # Stones and the like, put into the water.
		return "step_stone"
	if place == Dunes.PLACE and green:
		return "step_grass"
	if Shore.level_of(c) > SAND.get(place, 0):
		return ABOVE[place]
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if place != Dunes.PLACE and _drawn(place, own + way) == "~":
			return "step_wet"
	return "step_sand"


static func _drawn(place: String, own: Vector2i) -> String:
	return Shore.LAYOUTS[place][own.y][own.x] if Rect2i(0, 0, Shore.SIZE, Shore.SIZE).has_point(own) else ""
