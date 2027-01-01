class_name HomeFaces
extends RefCounted
## A small picture of each home, for the page where the player picks one. It is taken when that page opens, of the home that is
## open, so each home is there as it looked when it was last left. They stay on this phone: a home that came from iCloud has none
## until it has been open here.

const SIDE := 288
const GOOD := 0.85

var game: Node


func _init(main: Node) -> void:
	game = main


## The picture of this home, or null.
func of(home: String) -> Texture2D:
	var image := Image.load_from_file(file_of(home)) if home != "" and FileAccess.file_exists(file_of(home)) else null
	return ImageTexture.create_from_image(image) if image else null


func file_of(home: String) -> String:
	return "%s/%s.jpg" % [_folder(), home.validate_filename()]


func remove(home: String) -> void:
	if FileAccess.file_exists(file_of(home)):
		DirAccess.remove_absolute(file_of(home))


func _folder() -> String:
	return game.save_file.path.get_basename() + "_faces"


## Whether there is a new one. On a beach or at a friend's there is no home to see, and a room stands for it only until there is
## one of the garden.
func take() -> bool:
	var home := str(game.sim.state.get("save_id", ""))
	if game.mode != game.Mode.HOME or game.shore != null or game.together.away.on() or game.cover.visible or not game.sim.seen("water") \
			or game.rooms.on() and FileAccess.file_exists(file_of(home)):
		return false
	var which: int = game.homes
	var shown: Vector2 = game.get_viewport().get_visible_rect().size
	var side := minf(shown.x, shown.y)
	var picture: Image = await game.postcards.photograph(game.postcards.lens_of(Rect2((shown.x - side) * 0.5, (shown.y - side) * 0.42, side, side)), Vector2i(SIDE, SIDE))
	if picture == null or which != game.homes:
		return false
	picture.convert(Image.FORMAT_RGB8)
	DirAccess.make_dir_recursive_absolute(_folder())
	if picture.save_jpg(file_of(home) + ".new", GOOD) != OK:
		return false
	return DirAccess.rename_absolute(file_of(home) + ".new", file_of(home)) == OK
