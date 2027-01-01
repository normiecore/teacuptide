class_name Furniture
extends Node
## Hands each touch on the newer furniture to the set it belongs to. The sets are files in play/home, see HomeSet.

const SETS := {
	"rest": preload("res://play/home/rest.gd"),
	"light": preload("res://play/home/light.gd"),
	"kitchen": preload("res://play/home/kitchen.gd"),
	"dining": preload("res://play/home/dining.gd"),
	"craft": preload("res://play/home/craft.gd"),
	"garden": preload("res://play/home/garden.gd"),
	"ground": preload("res://play/home/ground.gd"),
	"play": preload("res://play/home/play.gd"),
	"show": preload("res://play/home/show.gd"),
	"indoors": preload("res://play/home/indoors.gd"),
	"island": preload("res://play/home/island.gd"),
	"workshop": preload("res://play/home/workshop.gd"),
	"walls": preload("res://play/home/walls.gd"),
	"inner": preload("res://play/home/inner.gd"),
	"parlour": preload("res://play/home/parlour.gd"),
	"dug": preload("res://play/home/dug.gd"),
	"yard": preload("res://play/home/yard.gd"),
	"glass": preload("res://play/home/glass.gd"),
	"bath": preload("res://play/home/bath.gd"),
	"boat": preload("res://play/home/boat.gd"),
	"finds": preload("res://play/home/finds.gd"),
	"inlay": preload("res://play/home/inlay.gd"),
	"glow": preload("res://play/home/glow.gd"),
	"hung": preload("res://play/home/hung.gd"),
	"boxes": preload("res://play/home/boxes.gd"),
	"lantern": preload("res://play/home/lantern.gd"),
	"hamper": preload("res://play/home/hamper.gd"),
	"ropes": preload("res://play/home/ropes.gd"),
}

## Things that are used just as those of another set are: that set has every touch on them.
const LIKE := {"tiled_table": "dining"}

var game: Node
var sets := {}
var _homes := 0  ## Which home it was, counted as in main.gd.


func _init(main: Node) -> void:
	game = main
	for id: String in SETS:
		var one: HomeSet = SETS[id].new()
		one.game = main
		one.set_name = id
		sets[id] = one
		add_child(one)


func _set_of(thing: Dictionary) -> HomeSet:
	return sets.get(LIKE.get(thing.get("id", ""), game.content.objects.get(thing.get("id", ""), {}).get("set", "")))


func touch(thing: Dictionary, at: Vector2) -> bool:
	var one := _set_of(thing)
	return one != null and one.touch(thing, at)


func touch_ground(thing: Dictionary, tile: Vector2i, at: Vector2) -> bool:
	var one := _set_of(thing)
	return one != null and game.content.is_ground(thing.id) and one.touch_ground(thing, tile, at)


## What else can be done with a thing, for the round buttons beside it: [[kind, what it does]].
func offers(thing: Dictionary) -> Array:
	var one: HomeSet = sets.get(game.content.objects.get(thing.get("id", ""), {}).get("set", ""))
	return one.offers(thing) if one != null else []


func takes(thing: Dictionary, how: String, id: String) -> bool:
	var one := _set_of(thing)
	return one != null and one.takes(thing, how, id)


func given(thing: Dictionary, how: String, id: String) -> bool:
	var one := _set_of(thing)
	return one != null and one.given(thing, how, id)


## Whether a touch is for something that lies on a thing of one of the sets.
func is_on_it(thing: Dictionary, at: Vector2) -> bool:
	var one := _set_of(thing) as HomeShelves
	return one != null and HomeShelves.room(thing) > 0 and game.home.things.has(int(thing.uid)) and not HomeShelves.at_place(thing, one.place_at(thing, at)).is_empty()


func put_away(thing: Dictionary) -> void:
	if Rooms.has_room(thing):
		sets.indoors.say("kept")
	var one := _set_of(thing)
	if one != null:
		one.put_away(thing)


func step(dt: float) -> void:
	if game.home == null:
		return
	if _homes != game.homes:
		_homes = game.homes
		for id: String in sets:
			sets[id].new_home()
	for id: String in sets:
		sets[id].step(dt)


func finish() -> void:
	for id: String in sets:
		sets[id].finish()


func keep_work() -> void:
	for id: String in sets:
		sets[id].keep_work()


## For a cloth opened with HomeSet.lay_out(), whose mode is "home:" and the set.
func fill(mode: String, cloth: Cloth) -> void:
	sets[mode.trim_prefix("home:")].fill(cloth)


func act(mode: String, choice: Dictionary) -> void:
	sets[mode.trim_prefix("home:")].act(choice)
