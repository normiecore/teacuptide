class_name WalksAlong
extends RefCounted
## One of the people ashore who goes somewhere with the player for a while, or ahead of them and waits. Who it is and what comes of it
## is for whoever made it: `step` it each frame, and `part` when it is over. While it lasts nobody else moves them (Shore.led).
##
##   var gus := WalksAlong.new(game, "roofer")
##   gus.follow()
##   gus.ahead(tile, func() -> void: ...)     `tile` on the grid of the landing

const LAG := 2  ## Tiles that somebody stays behind.
const LOST := 3.5  ## Metres from which they hurry.

var game: Node
var who := ""
var person: PersonModel
var walker: Walker
var pace := 0.8
var follows := false
var _shore: Shore
var _look_in := 0.0
var _from := Vector2i.ZERO


func _init(main: Node, id: String) -> void:
	game = main
	who = id
	_shore = game.shore
	person = _shore.people[id]
	_from = _shore.spot(id)
	walker = Walker.new(person)
	var turned := person.rotation.y
	walker.enter(_from, _shore.at, _is_open)
	person.rotation.y = turned
	_shore.led[id] = true


## Nobody stands where the player does or is about to. Their own place is theirs until they are further on.
func _is_open(t: Vector2i) -> bool:
	return is_instance_valid(_shore) and (t == walker.tile or t == _shore.spot(who) or _shore.can_walk(t)) and t != game.walker.next_tile()


## Whether they can still be walked with: the player is ashore there, and they are themselves.
func is_here() -> bool:
	return is_instance_valid(_shore) and game.shore == _shore and is_instance_valid(person) and _shore.people.get(who) == person


func follow() -> void:
	follows = true


func ahead(to: Vector2i, then := Callable()) -> void:
	follows = false
	person.action = ""
	walker.pace = pace
	walker.go([to] as Array[Vector2i], false, then)


func is_walking() -> bool:
	return walker.is_walking()


func step(dt: float) -> void:
	if not is_here():
		return
	_look_in -= dt
	if follows and _look_in <= 0.0:
		_look_in = 0.5
		var off: Vector2i = game.walker.tile - walker.tile
		if maxi(absi(off.x), absi(off.y)) >= LAG:
			walker.pace = pace if person.global_position.distance_to(game.person.global_position) < LOST else 1.3
			walker.go([game.walker.tile] as Array[Vector2i], true)
	walker.step(dt)
	_shore.stands[who] = walker.tile - _shore._origin
	if not walker.is_walking() and not walker.is_seated():
		var way: Vector3 = game.person.global_position - person.global_position
		if Vector2(way.x, way.z).length() < 6.0:
			person.look_at_point(game.person.global_position + Vector3(0, 1.1, 0), 0.3)
			person.global_rotation.y = lerp_angle(person.global_rotation.y, atan2(way.x, way.z), 1.0 - exp(-dt * 4.0))


## They stay where they are from now on, or go to `to` first if it is given and then see to themselves.
func part() -> void:
	if is_here():
		person.laden = false
		_shore.led.erase(who)
