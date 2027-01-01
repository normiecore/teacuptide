class_name SceneCrab
extends Node3D
## A small crab in a scene that takes the view (play/scene_view.gd), of any size: today's four, and the giant one when it was no
## bigger than a button. What it lives in can be a teacup or a teapot, and then that is its shell.

const SHELLS := {"cup": 1.0, "teapot": 1.0}

var figure := SmallCrabFigure.new()
var mood := ""
var gaze := Vector3.INF
var talking := 0.0
var _home: Node3D
var _time := 0.0


func _init(look: Look, how: Dictionary) -> void:
	add_child(figure)
	figure.dress(look, how.get("kind", "pebble"), how.get("age", "little"), "smooth", int(how.get("glaze", 0)), Color.WHITE)
	var shell: String = how.get("shell", "")
	figure.bare = shell == "bare" or SHELLS.has(shell)
	if SHELLS.has(shell):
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
		var on := figure.of(SmallCrabFigure.BODY) * Transform3D(Basis(Vector3.RIGHT, -0.22), SmallCrabModels.SEAT + Vector3(0, -0.10, -0.10))
		_home.transform = on


## All of it where it should be at once.
func settle() -> void:
	figure.settle(position / scale.x, rotation.y)
