class_name SceneCrab
extends Node3D
## A small crab in a scene that takes the view (play/scene_view.gd), of any size: today's four, and the giant one when it was no
## bigger than a button. What it lives in can be any of ViewThings, such as a teacup, and then that is its shell. In the cast "seat", [x, y, z]
## in metres, and "tilt", in degrees, say how that sits on it where it isn't as a teacup does, and "wide" how large it is.

var figure := SmallCrabFigure.new()
var mood := ""
var gaze := Vector3.INF
var talking := 0.0
var _home: Node3D
var _seat := Transform3D.IDENTITY
var _time := 0.0


func _init(look: Look, how: Dictionary) -> void:
	add_child(figure)
	figure.dress(look, how.get("kind", "pebble"), how.get("age", "little"), "smooth", int(how.get("glaze", 0)), Color.WHITE)
	var shell: String = how.get("shell", "")
	figure.bare = shell == "bare" or ViewThings.has(shell)
	var seat: Array = how.get("seat", [0.0, -0.10, -0.10])
	_seat = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(how.get("tilt", -12.6)))).scaled(Vector3.ONE * float(how.get("wide", 1.0))), SmallCrabModels.SEAT + Vector3(seat[0], seat[1], seat[2]))
	if ViewThings.has(shell):
		_home = Node3D.new()
		figure.add_child(_home)
		look.put_mesh(ViewThings.mesh(shell), _home)


func play(what: String) -> void:
	if SmallCrabFigure.LASTS.has(what):
		figure.play(what)
		return
	figure.pose = {"rest": "", "go": ""}.get(what, what)
	figure.tucked = 1.0 if what == "hide" else -1.0
	figure.since = 0.0


func step(dt: float, gone: float) -> void:
	_time += dt
	figure.mood = mood
	figure.talking = talking
	figure.walking = gone > 0.0005
	figure.gaze = get_parent().to_local(gaze) / scale.x if gaze != Vector3.INF else Vector3.INF
	figure.step(dt, _time, position / scale.x, rotation.y)
	if _home:
		# It sits back a little as any shell does, and its bottom is behind.
		var on := figure.of(SmallCrabFigure.BODY) * _seat
		_home.transform = on


## All of it where it should be at once.
func settle() -> void:
	figure.settle(position / scale.x, rotation.y)
