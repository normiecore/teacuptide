class_name Lapse
extends Node
## The tripod: a film of a whole day, from before dawn until it is dark, in eight seconds. While it is made the day goes by on the
## screen too, as after a touch on the sky dial: the light, the lamps, and whoever is about at that hour. Nothing grows or is told
## by it, and afterwards it is the hour that it was. The film stays on this phone with the picture it belongs to (play/pictures.gd).

const FRAMES := 80
const A_SECOND := 10
const FROM := 4.4  ## The hours it goes through.
const TO := 21.8
const STILL := 0.79  ## How far on the picture for the page is taken, with the sun low.
const SIZE := Vector2i(474, 570)
const GOOD := 0.8

var game: Node
var done := 0.0  ## How much of it there is, 0 to 1.
var _hour := -1.0
var _stop := false


func _init(main: Node) -> void:
	game = main


func is_on() -> bool:
	return _hour >= 0.0


func hour() -> float:
	return _hour


func stop() -> void:
	_stop = true


## Makes one of what this lens sees. Gives {film, picture}, or {} if it was stopped or there is nowhere to stand it.
func make(lens: Dictionary) -> Dictionary:
	if is_on():
		return {}
	var was: String = game.light_override
	var shows := DisplayServer.get_name() != "headless"
	var shot: SubViewport = game.postcards.film_view(lens, SIZE) if shows else null
	var frames := []
	var picture: Image = null
	var still_at := roundi(FRAMES * STILL)
	_stop = false
	for i in FRAMES:
		done = i / float(FRAMES)
		_hour = lerpf(FROM, TO, i / float(FRAMES - 1))
		_light(GameClock.light_at(_hour))
		var from := Time.get_ticks_msec()
		await get_tree().process_frame
		if _is_over():
			break
		if i == still_at:
			picture = await game.postcards.photograph(lens)
		var image: Image = null
		if shows:
			shot.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			if _is_over():
				break
			image = shot.get_texture().get_image()
		if image == null:
			image = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
		image.convert(Image.FORMAT_RGB8)
		frames.append(image.save_jpg_to_buffer(GOOD))
		while shows and Time.get_ticks_msec() - from < 1000 / A_SECOND and not _is_over():
			await get_tree().process_frame
	if shot:
		shot.queue_free()
	_hour = -1.0
	done = 0.0
	game.light_override = was
	game.home.show_animals()
	return {"film": FilmFile.written(frames, SIZE, A_SECOND), "picture": picture} if frames.size() == FRAMES and picture else {}


## Put away, or the world has moved on without it.
func _is_over() -> bool:
	return _stop or game.postcards.camera == null or not game.postcards.framing


func _light(now: String) -> void:
	if game.light_override != now:
		game.light_override = now
		game.home.show_animals()
