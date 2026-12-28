class_name HomeSet
extends Node
## What one set of furniture does when it is touched. Each set has a file of its own in play/home that extends this, and
## Furniture hands it every touch on a thing from its data file. Nothing here may cost anything while nobody touches it.

var game: Node
var set_name := ""


## The person walks over and does something with `thing`. Returns whether the touch did anything. If not, the thing only
## has its one line to say. `at` is where on the screen it was touched.
func touch(_thing: Dictionary, _at: Vector2) -> bool:
	return false


## A touch on something that lies on the ground, before anybody walks or sits there. Returns whether that was all it was.
func touch_ground(_thing: Dictionary, _tile: Vector2i, _at: Vector2) -> bool:
	return false


## Every frame while the home is there. Give work back as soon as there is none: see `moving` in Furniture.
func step(_dt: float) -> void:
	pass


## Lays out the cloth, when this set has opened it with lay_out().
func fill(_cloth: Cloth) -> void:
	pass


## A touch on something on that cloth.
func act(_choice: Dictionary) -> void:
	pass


## Something small out of the satchel was let go over this thing: `how` is gift, dish or keepsake. Returns whether it was
## taken. Whoever says yes takes it out of the satchel.
func given(_thing: Dictionary, _how: String, _id: String) -> bool:
	return false


## Whether it would take that if it were let go there now. What is refused elsewhere is sent to whoever says yes, so
## whatever `given` takes is said here too. tests/explains_itself_test.gd compares the two.
func takes(_thing: Dictionary, _how: String, _id: String) -> bool:
	return false


## What else can be done with it, for the round buttons beside it (play/arrange.gd): [[kind, what it does]].
func offers(_thing: Dictionary) -> Array:
	return []


## Something is about to be put in the satchel, so anything lying in it goes back first.
func put_away(_thing: Dictionary) -> void:
	pass


## Another home has been opened. Nothing that was going on in the last one goes along, and its nodes are gone already.
func new_home() -> void:
	pass


## The phone is being put away, and may close the game without another word. Whatever is only half done is written down.
func keep_work() -> void:
	pass


## They are going through a door. Whatever moves by itself out here is over at once, because nothing goes on behind them.
func finish() -> void:
	pass


# --- For the sets to use -------------------------------------------------------------------------------------------


func line(key: String) -> String:
	return game.content.said[set_name].get(key, "")


func say(key: String, seconds := 4.0, about := {}) -> void:
	game.hud.say(line(key).format(about), seconds)


## The thing as it stands now, or {} if it has been taken away since.
func still(thing: Dictionary) -> Dictionary:
	return game.together.lent.thing if int(thing.uid) == Lent.NUMBER else game.sim.by_uid(int(thing.uid))


func node_of(thing: Dictionary) -> Node3D:
	return game.together.lent.node() if int(thing.uid) == Lent.NUMBER else game.home.things.get(int(thing.uid))


func part_of(thing: Dictionary, name: String) -> Node3D:
	return game.together.lent.part(name) if int(thing.uid) == Lent.NUMBER else game.home.part_of(int(thing.uid), name)


## Whether somebody can go on working where they are: at home, or at something a friend has lent them (friends/lent.gd).
func may_go_on() -> bool:
	return game.mode == game.Mode.HOME or game.mode == game.Mode.VISITING and game.together.lent.on()


## Walks up to a thing, faces it, and then does something, unless it has gone by then. With `marks` false it has not been
## used yet, and used() is called once something has come of it.
func go_to(thing: Dictionary, then: Callable, marks := true) -> void:
	var there := func() -> void:
		if not still(thing).is_empty() and node_of(thing):
			if marks:
				used(thing)
			then.call()
	if Hanging.is_on_wall(game.sim, thing):
		game.on_walls.go(thing, there)
	else:
		game.walker.go(game.sim.cells(thing.id, Sim.tile_of(thing), int(thing.turn)), true, there)


## Sits or lies down on a thing, and then does something.
func sit(thing: Dictionary, then := Callable()) -> void:
	used(thing)
	game.uses.sit(thing, then)


## Whether the player is on this thing now.
func is_on(thing: Dictionary) -> bool:
	var node := node_of(thing)
	return node != null and game.person.action in PersonModel.SEATS and game.person.position.distance_to(node.position) < 1.4 and not game.walker.is_walking()


## It has done what it is for, so Nipper need not suggest it any more.
func used(thing: Dictionary) -> void:
	game.sim.mark_seen("used:" + Sizes.kind(Hanging.of(thing.id)))


## Lets the hands do something for a moment: water, pick, dig, pat, tie, stir, hammer, point or splash.
func gesture(action: String, seconds: float) -> void:
	game.person.action = action
	await get_tree().create_timer(seconds).timeout
	if is_inside_tree() and game.person.action == action:
		game.person.action = ""


## Opens the cloth with whatever this set's fill() puts on it.
func lay_out() -> void:
	game.satchel.open("home:" + set_name)


## Something of a thing's own that is saved with it, such as the shape of a pot. Change it only through keep().
static func own(thing: Dictionary, key: String, usual: Variant = null) -> Variant:
	var look: Variant = thing.get("look")
	return usual if look == null else look.get(key, usual)


func keep(thing: Dictionary, key: String, value: Variant) -> void:
	if thing.get("look") == null:
		thing.look = {}
	thing.look[key] = value
	game.sim.dirty = true
	game.home.refresh()
