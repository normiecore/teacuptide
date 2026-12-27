class_name EmoteIcons
extends RefCounted
## A small person for each thing a player can do on a visit, drawn like a brush mark: no word stands under them, so each has
## its own outline. Each is drawn round `at`, 34 points high at a `scale` of 1. The ids are those of `gestures` in
## data/friends.json.

const STROKE := 3.6
const HEAD := 4.4
## `head` is its middle. `limbs` are lines of the body and `marks` thinner ones, for what moves.
const POSES := {
	"wave": {"head": [-2, -10], "limbs": [[-2, -3, -2, 5], [-2, 5, -5, 15], [-2, 5, 1, 15], [-2, -2, -8, 5], [-2, -2, 5, -4, 7, -12]],
		"marks": [[11, -15, 12.5, -11.5, 11.5, -8], [2.8, -16, 3.6, -13.4]]},
	"bow": {"head": [10, -3], "limbs": [[-5, 2, -5, 15], [-5, 2, -2, -4, 5, -5], [3, -4, 4, 5]],
		"marks": [[3, -14, 9, -13, 14, -9]]},
	"clap": {"head": [-4, -10], "limbs": [[-4, -3, -4, 5], [-4, 5, -7, 15], [-4, 5, -1, 15], [-4, -2, 2, 2, 8, -3], [-4, -2, 3, -5, 8, -4]],
		"marks": [[9, -9, 10, -13], [12, -6, 15.5, -8], [12, -2, 15.5, -0.5]]},
	"cheer": {"head": [0, -7], "limbs": [[0, 0, 0, 6], [0, 6, -6, 14], [0, 6, 6, 14], [0, 1, -7, -4, -10, -12], [0, 1, 7, -4, 10, -12]],
		"marks": [[0, -14, 0, -17], [-5, -14, -6, -16.5], [5, -14, 6, -16.5]]},
	"dance": {"head": [-3, -10], "limbs": [[-3, -3, -1, 5], [-1, 5, -3, 15], [-1, 5, 6, 7, 8, 13], [-3, -2, -9, -5, -10, -12], [-3, -2, 3, 1, 7, -3]],
		"marks": [[9, -7, 9, -15, 14, -13.5]], "dots": [[7.4, -6.6, 2.2]]},
	"twirl": {"head": [0, -9], "limbs": [[0, -2, 0, 4], [0, 9, 0, 14], [0, -1, -7, -4, -9, -12], [0, -1, 7, 0, 12, -4]],
		"skirt": [-2, 1, 2, 1, 10, 9, -10, 9], "marks": [[-13, 9, -12, 12.5, -8, 14.8, -4, 15.6], [13, 9, 12, 12.5, 8, 14.8, 4, 15.6]]},
	"point": {"head": [-6, -10], "limbs": [[-6, -3, -6, 5], [-6, 5, -9, 15], [-6, 5, -3, 15], [-6, -2, -11, 5], [-6, -2, 6, -4]],
		"marks": [[10, -4.5, 16, -5], [13, -8, 16.4, -5, 13.4, -1.6]]},
	"laugh": {"face": 12.5, "marks": [[-8, -2, -5.5, -5, -3, -2], [3, -2, 5.5, -5, 8, -2]], "mouth": [-7, 2.5, 7, 2.5, 5, 7, 0, 9, -5, 7],
		"limbs": []},
	"stretch": {"head": [0, -5], "limbs": [[0, 2, 0, 8], [0, 8, -2.2, 16], [0, 8, 2.2, 16], [0, 3, -9.5, -5, -2, -16], [0, 3, 9.5, -5, 2, -16]],
		"marks": [[-13, -9, -13, -15], [-15, -13, -13, -15.5, -11, -13], [13, -9, 13, -15], [11, -13, 13, -15.5, 15, -13]]},
	"shrug": {"head": [0, -9], "limbs": [[0, -2, 0, 6], [0, 6, -3, 15], [0, 6, 3, 15], [0, -2, -5, -2, -7, 4, -13, 1], [0, -2, 5, -2, 7, 4, 13, 1]],
		"marks": [[8.5, -13, 10, -15.5, 12.5, -15.5, 13.6, -13, 11.2, -10.4, 11.2, -8.6]], "dots": [[11.2, -5.4, 1.3]]},
}


static func draw(on: CanvasItem, what: String, at: Vector2, scale: float, ink: Color, light: Color, ground: Color) -> void:
	var pose: Dictionary = POSES[what]
	if pose.has("face"):
		on.draw_circle(at, pose.face * scale, ink, true, -1.0, true)
		on.draw_colored_polygon(_points(pose.mouth, at, scale), ground)
		for line: Array in pose.marks:
			_line(on, _points(line, at, scale), 2.2 * scale, ground)
		return
	if pose.has("skirt"):
		on.draw_colored_polygon(_points(pose.skirt, at, scale), ink)
	for line: Array in pose.limbs:
		_line(on, _points(line, at, scale), STROKE * scale, ink)
	on.draw_circle(at + Vector2(pose.head[0], pose.head[1]) * scale, HEAD * scale, ink, true, -1.0, true)
	for line: Array in pose.marks:
		_line(on, _points(line, at, scale), 2.0 * scale, light)
	for dot: Array in pose.get("dots", []):
		on.draw_circle(at + Vector2(dot[0], dot[1]) * scale, dot[2] * scale, light, true, -1.0, true)


static func _points(flat: Array, at: Vector2, scale: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(at + Vector2(flat[i], flat[i + 1]) * scale)
	return out


## With round ends and bends.
static func _line(on: CanvasItem, points: PackedVector2Array, wide: float, color: Color) -> void:
	on.draw_polyline(points, color, wide, true)
	for p in points:
		on.draw_circle(p, wide * 0.5, color, true, -1.0, true)
