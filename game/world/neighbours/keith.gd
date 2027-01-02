extends RefCounted
## Keith, a little penguin at River Mouth, on the far bank. He has never taken to the player. There is no reason, nothing will
## change it, and nobody needs to do anything about it: he turns his back, moves along a bit, and looks at something else.

const WHO := "keith"
const PLACES := [Vector2i(13, 12), Vector2i(12, 10), Vector2i(13, 11)]  ## Beside the café, and never in front of its door.
const YAW := [0.5, -0.4, 0.1]  ## Out over the water.
const STAYS := 38.0  ## Seconds.
const ACTS := [["stand", 14.0], ["ignore", 11.0], ["", 6.0], ["stand", 9.0]]


static func here(_sim: Sim, place: String, light: String) -> Dictionary:
	if place != "river_mouth" or not Named.all().has(WHO):
		return {}
	return {WHO: {"at": PLACES[0], "yaw": YAW[0], "live": _move_along.bind(light == "night")}}


static func _move_along(spots: NeighbourSpots, one: NeighbourSpots.One, dt: float, person: Vector3, night: bool) -> void:
	var m := one.minds
	if not m.has("left"):
		m.left = STAYS
		m.stop = 0
	if one.is_busy():
		return
	one.act = "sleep" if night else ""
	one.acts = [] if night else ACTS
	if night:
		return
	one.yaw = YAW[m.stop]
	m.left = float(m.left) - dt * (3.0 if person.distance_to(one.node.position) < NeighbourSpots.SEES else 1.0)  # Sooner with somebody about.
	if m.left <= 0.0:
		m.left = STAYS
		m.stop = (int(m.stop) + 1) % PLACES.size()
		spots.go(one.id, PLACES[m.stop])
