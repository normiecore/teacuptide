class_name FilmView
extends TextureRect
## Plays a film that the tripod made, once, and again at a touch. With less movement it waits for that touch the first time too.

var _frames: Array
var _plays := false
var _t := 0.0
var _at := -1


func _init(file: PackedByteArray, first: Texture2D, waits: bool) -> void:
	_frames = FilmFile.frames(file)
	texture = first
	_plays = not waits
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = MOUSE_FILTER_IGNORE


func is_playing() -> bool:
	return _plays


func play() -> void:
	_plays = not _frames.is_empty()
	_t = 0.0
	_at = -1


func _process(dt: float) -> void:
	if _plays:
		_t += dt
		var now := int(_t * Lapse.A_SECOND)
		if now >= _frames.size():
			_plays = false
		elif now != _at:
			_at = now
			var image := Image.new()
			if image.load_jpg_from_buffer(_frames[now]) == OK:
				texture = ImageTexture.create_from_image(image)
	queue_redraw()


## A mark to play it, while it stands still.
func _draw() -> void:
	if _plays or _frames.is_empty():
		return
	mark(self, size * 0.5, 30.0)


static func mark(on: CanvasItem, middle: Vector2, r: float) -> void:
	on.draw_circle(middle, r, Color(CameraPage.NIGHT, 0.6), true, -1.0, true)
	on.draw_colored_polygon(PackedVector2Array([middle + Vector2(-0.3, -0.45) * r, middle + Vector2(0.5, 0.0) * r, middle + Vector2(-0.3, 0.45) * r]), Color.WHITE)
