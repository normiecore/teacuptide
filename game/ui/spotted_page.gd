class_name SpottedPage
extends AnimalBook
## The page of somebody who was touched while the camera was up. Back leads to the camera, still on them, and not to everybody.

var _id := ""
var _kind := 0
var _to_camera := Callable()


func _init(from: CrabPlay, safe: Vector2, id: String, kind: int, to_camera: Callable) -> void:
	_id = id
	_kind = kind
	_to_camera = to_camera
	super(from, safe)


func show_kinds() -> void:
	show_kind(_id, _kind)


func _foot(here: String, _back := Callable(), says := "Back") -> void:
	super(here, _to_camera, says)
