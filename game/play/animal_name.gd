class_name AnimalName
extends RefCounted
## A touch on an animal at home that has no story of its own: it looks up and answers, and its name lies over it for a moment.
## The view and the player stay where they are, and there is nothing to close. The name has dots under it, because a touch on
## it opens the page about that kind. What the animal has to say is for a finger that is held (Wildlife.held_at).
## Only the animal itself is touched like this. Whatever can be used under the finger comes first, and while something is
## planted, placed or carried nobody is touched at all.

const STAYS := 2.6  ## Seconds the name is there. Longer with larger words,
const LEARNS := 4.0  ## and while there is a line under it that says to hold.
const ROUND := 9.0  ## Points round an animal that still count as on it.
const LEAST := 20.0  ## And half of what a small one takes up at least, or no thumb would find it.

const ASIDE := 0.7  ## Radians it stays turned from the view.

var game: Node
var _who := {}  ## {id, kind, name, node, one, high}: whose name it is.


func _init(main: Node) -> void:
	game = main


## Whether a finger is on it, and not only near it.
func is_on(node: Node3D, at: Vector2) -> bool:
	var rect := _rect(node, _room(node))
	if rect.size == Vector2.ZERO:
		return false
	var more := Vector2(maxf(ROUND, LEAST - rect.size.x * 0.5), maxf(ROUND, LEAST - rect.size.y * 0.5))
	return rect.grow_individual(more.x, more.y, more.x, more.y).has_point(at)


## Something is being done for which a touch is meant for the ground.
func is_in_the_way() -> bool:
	return not game.holding.lies_open() or game.arrange.is_waiting()


## One that looks in was touched.
func touch(one: Critters.One, where: Critters) -> void:
	_let_go()
	one.noted = true
	if one.spot not in ["air", "flit"] and one.flight.is_empty():
		where.hold(one, _to_view(one.node, where))
		one.node.mood = "curious"
	_show({"id": one.id, "kind": one.kind, "name": Wildlife.called(one.id, one.kind), "node": one.node, "one": one})


## One with a place of its own, such as a frog in a bowl. `called` is what data/creatures.json calls it.
func touch_regular(called: String, node: Node3D) -> void:
	_let_go()
	var id: String = Regulars.IDS.get(called, "")
	_show({"id": id, "kind": 0, "name": Wildlife.called(id, 0) if id != "" else game.content.creatures[called].name, "node": node})


func _show(who: Dictionary) -> void:
	_who = who
	_who.high = _room(who.node).end.y
	if who.id != "":
		Wildlife.meet(game.sim, who.id, who.kind, game.clock.now())
		game.sound.answer(who.id)
	game.buzz(0.15)
	var new: bool = not game.sim.seen("held_animal")
	game._called = {"uid": -1, "name": who.name, "left": (LEARNS if new else STAYS) * maxf(1.0, Paper.text / Paper.NORMAL), "at": _over, "tells": who.id != ""}
	if new:
		game._called.does = game.words.hints.hold_animal


## A touch on a name. True if it was this one's.
func tap_name(label: String) -> bool:
	if label == "" or _who.is_empty() or label != _who.name or not game._called.get("tells", false) or not game._called_at().has(label):
		return false
	var who := _who
	game._called = {}
	_let_go()
	game.wildlife.open_page_of(who.id, who.kind)
	return true


func step(dt: float) -> void:
	if not _who.is_empty() and (game._called.get("name") != _who.name or game._called.left <= 0.0 or not is_instance_valid(_who.node)):
		_let_go()
	elif not _who.is_empty():  # A tail goes up, and the name makes way for it.
		_who.high = maxf(_who.high, lerpf(_who.high, _room(_who.node).end.y, 1.0 - exp(-dt * 9.0)))


## It looks up at whoever is holding the phone, a little from the side, because that is how one knows a bird.
func _to_view(node: Node3D, where: Node3D) -> float:
	var off: Vector3 = game.view.global_position - node.global_position
	return atan2(off.x, off.z) + ASIDE - where.global_rotation.y


## It goes on with its day.
func _let_go() -> void:
	if _who.has("one") and is_instance_valid(_who.node):
		_who.one.held = false
		if _who.node.mood == "curious":
			_who.node.mood = ""
	_who = {}


## The middle of its back or head, over which the name lies. It goes along with one that flies.
func _over() -> Variant:
	if _who.is_empty() or not is_instance_valid(_who.node) or not _who.node.is_visible_in_tree():
		return null
	return _who.node.global_position + Vector3(0, _who.high + 0.06, 0)


static func _room(node: Node3D) -> AABB:
	var room := CloseUp.room_of(node)
	room.position -= node.global_position
	return room


func _rect(node: Node3D, room: AABB) -> Rect2:
	return game.arrange._box_on_screen(node, room)
