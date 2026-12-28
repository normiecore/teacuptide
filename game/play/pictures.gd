class_name Pictures
extends Node
## Every picture the player has taken, on this phone, until the player deletes it. The game itself never deletes one.
## They belong to the phone and not to one home, so that a new home doesn't lose them. ui/pictures_page.gd shows them and
## play/postcards.gd takes them. Later things made from pictures, such as cards of the player's own, start from all().
##
## Each is three files beside the home: ID.jpg as it was taken, ID_small.jpg for the page, and ID.json with what is known of it:
##   {t, place, under, lines, with, home, moment}
## `place` is where in the game, `under` the line for beneath it, `lines` what a card made from it can say, `with` the names of
## friends in it, `home` whose home it was if it was a friend's, and `moment` the card in the album it is also on, if it is.
## A place that has come back has ID_before.jpg too: the same view as it was found.
##
## The folder is in the game's own documents, which the phone's own backup takes along. They are too large for iCloud copies of a home.

const GOOD := 0.92
const SMALL := Vector2i(237, 285)
const ENDS := [".jpg", "_small.jpg", "_before.jpg", ".json"]
const LINES := 6
const LONGEST := 200  ## Letters in any one line of it.

var game: Node
var _all := []  ## The newest first. Read from the phone once.
var _read := false
var _run := 0
var _gone := {}  ## The last one deleted, until something else happens. See undo().


func _init(main: Node) -> void:
	game = main


## Over whatever is there. `to_camera` leads back to the camera, and `first` is one to open at.
func open_page(to_camera := Callable(), first := {}) -> void:
	game.hud.close()
	game.hud.hush()
	game.sound.effect("page", 1.0, 0.8)
	var page := PicturesPage.new(game.crabs, game.hud._safe, to_camera, first)
	game.crabs.book = page
	game.hud.show_page(page)


func folder() -> String:
	return game.save_file.path.get_basename() + "_pictures"


func all() -> Array:
	if not _read:
		_read = true
		_all = []
		if DirAccess.dir_exists_absolute(folder()):
			for file in DirAccess.get_files_at(folder()):
				if file.ends_with(".jpg") and "_" not in file:
					_all.append(_about(file.get_basename()))
		_all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t > b.t if a.t != b.t else a.id > b.id)
	return _all


## Those with a friend in them, or taken at a friend's.
func with_friends() -> Array:
	return all().filter(func(p: Dictionary) -> bool: return not p.with.is_empty() or p.home != "")


## Keeps one. `about` has what is known of it. Gives {} when the phone has no room for it, and then nothing of it is left.
func keep(image: Image, about: Dictionary, before: Image = null) -> Dictionary:
	if image == null:
		return {}
	all()
	DirAccess.make_dir_recursive_absolute(folder())
	var t := float(about.get("t", game.clock.now()))
	var id := str(int(t * 1000.0))
	while FileAccess.file_exists(_file(id, ".jpg")):
		id = str(int(id) + 1)
	var p := _tidy(about, id, t)
	var whole: Image = image.duplicate()
	whole.convert(Image.FORMAT_RGB8)
	if not _write(whole, _file(id, ".jpg")) or not _write_words(p):
		_erase(id)
		return {}
	_write(_smaller(whole), _file(id, "_small.jpg"))  # Made again from the large one if it is missing.
	if before:
		var was: Image = before.duplicate()
		was.convert(Image.FORMAT_RGB8)
		_write(was, _file(id, "_before.jpg"))
	_all.append(p)
	_all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t > b.t if a.t != b.t else a.id > b.id)
	return p


## The same view as it was found, for one that has just been kept.
func keep_before(p: Dictionary, before: Image) -> void:
	if before and FileAccess.file_exists(_file(p.id, ".jpg")):
		before.convert(Image.FORMAT_RGB8)
		_write(before, _file(p.id, "_before.jpg"))


func large(p: Dictionary) -> Texture2D:
	return _load(_file(p.id, ".jpg"))


func before(p: Dictionary) -> Texture2D:
	return _load(_file(p.id, "_before.jpg"))


func small(p: Dictionary) -> Texture2D:
	var there := _load(_file(p.id, "_small.jpg"))
	if there:
		return there
	var whole := Image.load_from_file(_file(p.id, ".jpg")) if FileAccess.file_exists(_file(p.id, ".jpg")) else null
	if whole == null:
		return null
	var out := _smaller(whole)
	_write(out, _file(p.id, "_small.jpg"))
	return ImageTexture.create_from_image(out)


func path_of(p: Dictionary) -> String:
	return ProjectSettings.globalize_path(_file(p.id, ".jpg"))


## It can be had back until the next one is deleted, or the game closes.
func remove(p: Dictionary) -> void:
	forget_gone()
	for end: String in ENDS:
		if FileAccess.file_exists(_file(p.id, end)):
			DirAccess.rename_absolute(_file(p.id, end), _file(p.id, end) + ".gone")
	_all.erase(p)
	_gone = p


func undo() -> void:
	if _gone.is_empty():
		return
	for end: String in ENDS:
		if FileAccess.file_exists(_file(_gone.id, end) + ".gone"):
			DirAccess.rename_absolute(_file(_gone.id, end) + ".gone", _file(_gone.id, end))
	_gone = {}
	_read = false


func forget_gone() -> void:
	_gone = {}
	if DirAccess.dir_exists_absolute(folder()):
		for file in DirAccess.get_files_at(folder()):
			if file.ends_with(".gone"):
				DirAccess.remove_absolute(folder() + "/" + file)


## Another home, or the start of a visit. Pictures of funny moments from before there was a place for all of them come in,
## a few at a time so that nothing waits for them. Each comes in once, so a deleted one doesn't come back.
func begin() -> void:
	forget_gone()
	_run += 1
	_bring(_run)


func _bring(run: int) -> void:
	var done := _brought()
	var fresh := false
	for card: Dictionary in Album.cards(game.sim).duplicate():
		var key := key_of(game.sim, card)
		if done.has(key) or not FileAccess.file_exists(game.album.file_of(card)):
			continue
		await get_tree().process_frame
		if run != _run:
			break
		var image := Image.load_from_file(game.album.file_of(card))
		if image == null:
			continue
		var under := "%s, %s" % ["At home" if card.place == "home" else game.content.name_of(card.place), Postcards._date(card.t)]
		if keep(image, {"t": card.t, "place": card.place, "under": under, "lines": [card.words], "moment": key}).is_empty():
			break  # No room. It is tried again the next time.
		done[key] = true
		fresh = true
	if fresh:
		_note(_brought().merged(done))


## One that has just been put in the album is here already.
func has_moment(card: Dictionary) -> void:
	var done := _brought()
	done[key_of(game.sim, card)] = true
	_note(done)


## Which card of an album, whichever home it is in.
static func key_of(sim: Sim, card: Dictionary) -> String:
	return "%s_%d_%d" % [sim.state.save_id, int(card.uid), int(card.t)]


func _brought() -> Dictionary:
	var text := FileAccess.get_file_as_string(folder() + "/brought.json") if FileAccess.file_exists(folder() + "/brought.json") else ""
	return _read_line(text)


func _note(done: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(folder())
	var file := FileAccess.open(folder() + "/brought.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(done))


# --- On the phone -------------------------------------------------------------------------------------------------


func _file(id: String, end: String) -> String:
	return folder() + "/" + id + end


## Whole, or not there at all. A phone with no room left can say that it has written a file and have cut it short.
static func _write(image: Image, file: String) -> bool:
	var bytes := image.save_jpg_to_buffer(GOOD)
	return _put(bytes, file)


static func _put(bytes: PackedByteArray, file: String) -> bool:
	var out := FileAccess.open(file + ".new", FileAccess.WRITE)
	if out == null:
		return false
	var well := out.store_buffer(bytes)
	out.close()
	if well:
		var back := FileAccess.open(file + ".new", FileAccess.READ)
		well = back != null and back.get_length() == bytes.size()
	if well and DirAccess.rename_absolute(file + ".new", file) == OK:
		return true
	DirAccess.remove_absolute(file + ".new")
	return false


func _write_words(p: Dictionary) -> bool:
	var it := p.duplicate()
	it.erase("id")
	return _put(JSON.stringify(it).to_utf8_buffer(), _file(p.id, ".json"))


func _erase(id: String) -> void:
	for end: String in ENDS:
		if FileAccess.file_exists(_file(id, end)):
			DirAccess.remove_absolute(_file(id, end))


## One whose words can't be read is still a picture, and is kept with what its name says: when it was taken.
func _about(id: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(_file(id, ".json")) if FileAccess.file_exists(_file(id, ".json")) else ""
	var t := float(id) / 1000.0
	var known := _read_line(text)
	return _tidy(known, id, float(known.t) if Mend.is_number(known.get("t")) else t)


## {} for one that is cut short or isn't ours.
static func _read_line(text: String) -> Dictionary:
	var json := JSON.new()
	return json.data if text != "" and json.parse(text) == OK and json.data is Dictionary else {}


static func _tidy(from: Dictionary, id: String, t: float) -> Dictionary:
	var out := from.duplicate(true)  # What a newer build wrote stays in it.
	out.id = id
	out.t = t
	for key: String in ["place", "under", "home", "moment"]:
		out[key] = (from[key] as String).left(LONGEST) if from.get(key) is String else ""
	for key: String in ["lines", "with"]:
		out[key] = (from[key] as Array).filter(func(l: Variant) -> bool: return l is String and l != "").slice(0, LINES) if from.get(key) is Array else []
	if out.under == "":
		out.under = Postcards._date(t)
	return out


static func _smaller(image: Image) -> Image:
	var out: Image = image.duplicate()
	out.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_LANCZOS)
	return out


static func _load(file: String) -> Texture2D:
	var image := Image.load_from_file(file) if FileAccess.file_exists(file) else null
	return ImageTexture.create_from_image(image) if image else null
