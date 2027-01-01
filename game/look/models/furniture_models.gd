class_name FurnitureModels
extends RefCounted
## The furniture that came later, kept a set to a file in look/models/home. The rest of the game asks ObjectModels, which
## asks here. A set file draws thing `x` with `static func _x(m: MeshKit)`, about the middle of its tiles and facing +z,
## and says what else there is to know about it in constants, each a dictionary by thing. Only HEIGHT is needed:
##   HEIGHT  how tall every drawing is, also `x_off` for something that can be switched off
##   SEATS   [[where, facing, "sit" | "floor" | "lie"], ...]: each place somebody can take, the best one first
##   LAMPS   [where the light is, how strong]: 1.0 is a lantern, 0.55 a window
##   UNDER   its shade on the ground: [half width, half depth, how dark], or a list of [x, z, half width, half depth, how dark]
##   TOUCH   [points] by which it is known to be touched, for something wide or with a hole in its middle
##   PAINT   the colour in it that a flower can change
##   MOVES   {part: pivot}: parts that move. `static func _x__part(m)` draws each where it belongs on the thing
##   SOIL    how high up a plant stands in it
##   CEILING how tall a plant can grow in it before it meets a roof
##   WATER   how high the water in it is, for whoever sits in it
##   STEP    how far off a friend can step into it from, where that is more than a stride
##   MATTER  wood, stone or cloth, for how it lands
##   STARTS_OFF  true for something that isn't lit until somebody lights it
## and, where what it looks like depends on more than that:
##   static func state(thing, sim) -> String     changes whenever it has to be drawn again
##   static func drawn(thing, sim) -> String     which drawing it is now: `x~rings` is drawn by _x_rings()
##   static func dress(node, thing, look, sim)   adds whatever else is on it
##   static func own_look(thing) -> String      for something no two of which are alike, what is its own as text, or "".
##   static func own_mesh(id, own) -> ArrayMesh  draws it from that. It is used in the garden, the hand and the satchel.
##   static func room(thing) -> Vector2          for a planter: how high its earth is, and how large a plant is in it
##   static func rooms(thing) -> Array           the same for each of its tiles, along x first, or [] where they are all alike

const SETS := {
	"rest": preload("res://look/models/home/rest.gd"),
	"light": preload("res://look/models/home/light.gd"),
	"kitchen": preload("res://look/models/home/kitchen.gd"),
	"dining": preload("res://look/models/home/dining.gd"),
	"craft": preload("res://look/models/home/craft.gd"),
	"garden": preload("res://look/models/home/garden.gd"),
	"ground": preload("res://look/models/home/ground.gd"),
	"play": preload("res://look/models/home/play.gd"),
	"show": preload("res://look/models/home/show.gd"),
	"indoors": preload("res://look/models/home/indoors.gd"),
	"island": preload("res://look/models/home/island.gd"),
	"workshop": preload("res://look/models/home/workshop.gd"),
	"walls": preload("res://look/models/home/walls.gd"),
	"inner": preload("res://look/models/home/inner.gd"),
	"parlour": preload("res://look/models/home/parlour.gd"),
	"yard": preload("res://look/models/home/yard.gd"),
	"glass": preload("res://look/models/home/glass.gd"),
	"bath": preload("res://look/models/home/bath.gd"),
	"boat": preload("res://look/models/home/boat.gd"),
	"finds": preload("res://look/models/home/finds.gd"),
	"inlay": preload("res://look/models/home/inlay.gd"),
	"glow": preload("res://look/models/home/glow.gd"),
	"hung": preload("res://look/models/home/hung.gd"),
	"boxes": preload("res://look/models/home/boxes.gd"),
	"lantern": preload("res://look/models/home/lantern.gd"),
	"hamper": preload("res://look/models/home/hamper.gd"),
	"dug": preload("res://look/models/home/dug.gd"),
	"ropes": preload("res://look/models/home/ropes.gd"),
	"finds_kept": preload("res://look/models/home/finds_kept.gd"),
}

static var _with_state := {}  ## Which of them have a state(), and a drawn(): asked for everything in the garden, every time it is looked over.
static var _with_drawn := {}
static var _script_of := {}  ## Drawing to the file it is in. Above _facts, which fills it.
static var _facts := _gather()
static var _whole := {}


static func _gather() -> Dictionary:
	var out := {}
	for set_name: String in SETS:
		var constants: Dictionary = SETS[set_name].get_script_constant_map()
		for kind: String in constants:
			if constants[kind] is Dictionary:
				out.get_or_add(kind, {}).merge(constants[kind])
		for id: String in constants.get("HEIGHT", {}):
			_script_of[id] = SETS[set_name]
			_with_state[id] = SETS[set_name].has_method("state")
			_with_drawn[id] = SETS[set_name].has_method("drawn")
	return out


## One thing known about a drawing or a thing, or null.
static func fact(kind: String, id: String) -> Variant:
	return _facts.get(kind, {}).get(id)


static func has(id: String) -> bool:
	return _facts.get("HEIGHT", {}).has(id)


static func drawing(id: String) -> Callable:
	return Callable(_script_of[id], "_" + id)


static func moves(id: String) -> Dictionary:
	return _facts.get("MOVES", {}).get(id, {})


## One moving part, drawn where it belongs on the thing.
static func part(id: String, name: String, dye := "") -> ArrayMesh:
	return ObjectModels.get_mesh(id + "__" + name, dye)


## The whole of a thing in one mesh, for its picture and for the hand.
static func whole(id: String, dye := "") -> ArrayMesh:
	var key := id + ":" + dye
	if not _whole.has(key):
		var of := id.get_slice("~", 0) if PartBuilt.draws(id) else id
		_whole[key] = ClothesModels.joined([ObjectModels.get_mesh(id, dye)] + moves(of).keys().map(func(name: String) -> Mesh: return ObjectModels.get_mesh(PartBuilt.part_of(id, name), dye)))
	return _whole[key]


## A moving part no longer than this, in metres, throws no shadow. Nobody would see the shadow of a clock's hand, and it
## costs a phone as much as a tree's.
const SMALL := 0.35


## Hangs the moving parts on a thing, and whatever else its file wants to put there. A part is a Node3D named after it
## that turns about its pivot, and is found again with Home.part_of().
static func furnish(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	var shown := ObjectModels.shown_as(thing.id, sim.is_on(thing))
	var pivots := moves(thing.id)
	for name: String in pivots:
		var holder := Node3D.new()
		holder.name = name
		holder.position = pivots[name]
		holder.set_meta("stays", true)
		node.add_child(holder)
		var drawn := shown + "__" + name if not PartBuilt.has(thing.id) else PartBuilt.part(thing.id, Stages.built(thing), name)
		var part_ := ObjectModels.get_mesh(drawn if drawing_exists(drawn) or PartBuilt.has(thing.id) else thing.id + "__" + name, dye_of(thing))
		look.put_mesh(part_, holder, -pivots[name], part_.get_aabb().get_longest_axis_size() > SMALL)
	if _script_of.has(thing.id) and _script_of[thing.id].has_method("dress"):
		_script_of[thing.id].dress(node, thing, look, sim)
	if thing.id in Shelf.FINDS:
		SETS.finds_kept.dress(node, thing, look, sim)


static func state(thing: Dictionary, sim: Sim) -> String:
	if _with_state.get(thing.id, false):
		return _script_of[thing.id].state(thing, sim)
	return ""


## What to draw for a thing that has more than one look: `usual`, unless its file says otherwise.
static func drawn(thing: Dictionary, sim: Sim, usual: String) -> String:
	return _script_of[thing.id].drawn(thing, sim) if _with_drawn.get(thing.id, false) else usual


## What is of sandstone when the second price was paid for it (core/either.gd). The others look right as they are: there
## were always shells on the shell lamp.
const OF_SANDSTONE := ["low_wall", "steps", "stone_planter", "stone_lantern", "bread_oven"]
const SANDSTONE := "=sandstone"
## What is of planks has the warm wood of the saw instead of driftwood, and what is of bricks is the colour of the kiln.
const OF_PLANKS := ["table", "dining_table", "dining_chair", "bench", "dresser", "bookcase", "pantry", "dish_cupboard", "kitchen_counter", "keepsake_shelf", "rocking_chair", "low_table", "flower_stand", "trough", "trellis", "arbour", "rope_swing", "barrow", "beehive", "harbour_clock", "bath_tub"]
const PLANKS := "=planks"
const OF_BRICKS := ["fire_ring", "stove"]
const BRICKS := "=bricks"
## What is of cloth has the colours of the cloth: in bands along this way of it, or in the pattern it was drawn with.
const WOVEN := {"curtains": Vector3.UP, "kite": Vector3.UP, "bunting": Vector3.RIGHT, "sofa": null, "long_sofa": null, "bed": null, "wide_bed": null, "deck_chair": null, "parasol": null, "hammock": null, "armchair": null,
	"floor_cushion": null, "hanging_chair": null, "picnic_blanket": null, "flag": null, "tarp_shelter": null}
const BANDS := "=woven:"


## The flower whose colour a thing has, or "~" and whatever makes this one different from every other.
static func dye_of(thing: Dictionary) -> String:
	var file: Variant = _script_of.get(thing.get("id", ""))
	if file != null and file.has_method("own_look") and file.own_look(thing) != "":
		return "~" + file.own_look(thing)
	if thing.get("skin") != null:
		return str(thing.skin)
	if not thing.get("other", false):
		return ""
	if WOVEN.has(thing.id) and not thing.get("woven", []).is_empty():
		return BANDS + ",".join(thing.woven)
	var kind := Sizes.kind(thing.id)
	return SANDSTONE if thing.id in OF_SANDSTONE else PLANKS if kind in OF_PLANKS else BRICKS if kind in OF_BRICKS else ""


## How high the earth is in a planter, and how large a plant is in it.
static func room(thing: Dictionary) -> Vector2:
	var file: Variant = _script_of.get(thing.get("id", ""))
	return file.room(thing) if file != null and file.has_method("room") else Vector2(ObjectModels.soil(thing.get("id", "")), 1.0)


## The same for each of its tiles, along x first, where they aren't all alike. Otherwise empty.
static func rooms(thing: Dictionary) -> Array:
	var file: Variant = _script_of.get(thing.get("id", ""))
	return file.rooms(thing) if file != null and file.has_method("rooms") else []


static func script_for(drawn: String) -> Variant:
	drawn = drawn.get_slice("~", 0)  # One of the ways a thing can look is in the file of the thing.
	return _script_of.get(drawn, _script_of.get(drawn.get_slice("__", 0), _script_of.get(drawn.get_slice("__", 0).trim_suffix("_off"))))


static func drawing_exists(drawn: String) -> bool:
	var from: Variant = script_for(drawn)
	return from != null and from.has_method("_" + drawn)


## Everything there is to draw, for tools/improve_meshes.py.
static func make_all() -> void:
	for id: String in _facts.get("HEIGHT", {}):
		ObjectModels.get_mesh(id)
		for name: String in moves(id):
			part(id, name)
			if drawing_exists(id + "_off__" + name):
				ObjectModels.get_mesh(id + "_off__" + name)
	for set_name: String in SETS:
		if SETS[set_name].has_method("make_more"):
			SETS[set_name].make_more()
