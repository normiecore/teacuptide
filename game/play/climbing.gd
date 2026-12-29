class_name Climbing
extends RefCounted
## One person going up or down the ladder at the front of the garden, rung by rung. Whoever sends them calls step() every frame
## until it says that they have got there. The hands and feet are the "climb" of look/models/person_model.gd, which holds on
## to the rungs by how high they are, so nothing slides however fast they go.
##   var c := Climbing.down(person)        from wherever they stand in the garden, down to the giant crab's leg
##   var c := Climbing.up(person)          from the leg to the edge of the garden, facing in
##   if c.step(dt): ...

const RUNG := 0.45  ## From one rung to the next, as world/home_ground.gd builds them.
const EDGE := Vector3(3.02, 9.7, 4.12)  ## On the grass, right behind the ladder.
const OUT := 1.20  ## How far in front of Home.LADDER somebody on it is.
const TOP := 9.18
const FOOT := 4.62
const LEG := Vector3(3.9, 4.35, 6.1)  ## Where a leg of the giant crab passes the last rung.
const SPEED := 1.25  ## Metres in a second, on the ladder.
const WALKS := 1.7

var person: PersonModel
var _way := []  ## What is still to come: {to, speed, yaw, action, walks}.


func _init(who: PersonModel) -> void:
	person = who


static func down(who: PersonModel) -> Climbing:
	var c := Climbing.new(who)
	c._way = [
		{"to": EDGE, "speed": WALKS, "walks": true},
		{"to": EDGE + Vector3(0.03, 0, 0.05), "speed": 0.12, "yaw": PI},
		{"to": _on(TOP), "speed": 0.95, "yaw": PI, "action": "climb"},
		{"to": _on(FOOT), "speed": SPEED, "yaw": PI, "action": "climb"},
		{"to": LEG, "speed": 1.2, "yaw": 0.9},
	]
	return c


## Whoever comes up is on the leg first, so do it when nobody is looking at that.
static func up(who: PersonModel) -> Climbing:
	var c := Climbing.new(who)
	who.position = LEG
	who.rotation.y = -2.4
	c._way = [
		{"to": _on(FOOT), "speed": 1.2, "yaw": PI, "action": "climb"},
		{"to": _on(TOP), "speed": SPEED, "yaw": PI, "action": "climb"},
		{"to": EDGE, "speed": 0.95, "yaw": PI, "action": "climb"},
	]
	return c


static func _on(high: float) -> Vector3:
	return Vector3(Home.LADDER.x, high, Home.LADDER.z + OUT)


## True once they are there, or gone.
func step(dt: float) -> bool:
	if not is_instance_valid(person):
		return true
	if _way.is_empty():
		return true
	var now: Dictionary = _way[0]
	var to: Vector3 = now.to
	var gap := to - person.position
	person.action = now.get("action", "")
	var yaw: float = now.get("yaw", atan2(gap.x, gap.z))
	person.rotation.y = lerp_angle(person.rotation.y, yaw, 1.0 - exp(-dt * 9.0))
	person.position = person.position.move_toward(to, dt * float(now.speed))
	person.step(dt, now.get("walks", false))
	if person.position.is_equal_approx(to):
		_way.pop_front()
		if _way.is_empty():
			person.action = ""
			return true
	return false
