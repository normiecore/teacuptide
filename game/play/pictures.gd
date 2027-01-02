class_name Pictures
extends Node
## Every picture the player has taken, on this phone, until the player deletes it. The game itself never deletes one.
## They belong to the phone and not to one home, so that a new home doesn't lose them. ui/pictures_page.gd shows them and
## play/postcards.gd takes them.
##
## Each is three files beside the home: ID.jpg as it was taken, ID_small.jpg for the page, and ID.json with what is known of it:
##   {t, place, under, lines, with, home, moment, again, drawn, who}
## `place` is where in the game, `under` the line for beneath it, `lines` what a card made from it can say, `with` the names of
## friends in it, `who` the animals that can be made out in it (Spotting.seen), `home` whose home it was if it was a friend's, and `moment` the card in the album it is also on, if it is.
## `again` is a line from which it can be drawn once more (play/drawn_again.gd). One that came to this phone as only that line
## has no pictures of its own until somebody looks at it. Then it is drawn, and `drawn` says that this was how.
## One from the tripod (play/lapse.gd) has ID_film.mov, a day in eight seconds. That is never in any copy the game makes.
## A place that has come back has ID_before.jpg too: the same view as it was found.
##
## A card the player made is one of them as well. ID.jpg is the card, `card` how it was made (core/card_design.gd), `changed`
## when it was last changed, and ID_from.jpg the picture it was made of, its own copy, or ID_from.png for a crab that was cut
## out. A card is on this phone only: it has no `again`, so no copy takes it along. `draft` is a card that was begun from a
## picture, or changes to one, and not kept yet. `of_again` is the line of the picture it was made of, for giving it to a friend.
##
## One that a friend gave has `by`, their name. It came as `again` and, for a card, `card`, and this phone draws both. It can't be
## changed. The player's own copies take it along, unlike a card of their own.
##
## The folder is in the game's own documents, which the phone's own backup takes along. They are too large for iCloud copies of a home.

const GOOD := 0.92
const SMALL := Vector2i(237, 285)
const ENDS := [".jpg", "_small.jpg", "_before.jpg", "_from.jpg", "_from.png", "_film.mov", ".json"]
const LINES := 6
const LONGEST := 200  ## Letters in any one line of it.
const MOST_LINES := 200  ## So many of the newest are in a copy, as lines.
const LARGEST := 4000000  ## Letters in those, unpacked. Only a guard against nonsense.

var game: Node
var _all := []  ## The newest first. Read from the phone once.
var _read := false
var _run := 0
var changed := false  ## Since the lines were last copied. See backup/backup.gd.
var _queue: Array = []  ## To be drawn again: [picture, whom to tell].
var _drawing := false
var _gone := {}  ## The last one deleted, until something else happens. See undo().


func _init(main: Node) -> void:
	game = main


## Over whatever is there. `to_camera` leads back to the camera, `first` is one to open at, and `from_page` leads back from that
## one to the page it was touched on.
func open_page(to_camera := Callable(), first := {}, from_page := Callable()) -> void:
	game.hud.close()
	game.hud.hush()
	game.sound.effect("page", 1.0, 0.8)
	var page := PicturesPage.new(game.crabs, game.hud._safe, to_camera, first, from_page)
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
				elif file.ends_with(".json") and file.get_basename().is_valid_int() and not FileAccess.file_exists(_file(file.get_basename(), ".jpg")):
					var p := _about(file.get_basename())
					if p.again != "":
						_all.append(p)
		_all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t > b.t if a.t != b.t else a.id > b.id)
	return _all


## Those with a friend in them, or taken at a friend's.
func with_friends() -> Array:
	return all().filter(func(p: Dictionary) -> bool: return not p.with.is_empty() or p.home != "" or p.by != "")


static func is_card(p: Dictionary) -> bool:
	return p.get("card") is Dictionary


func cards() -> Array:
	return all().filter(is_card)


func by_id(id: String) -> Dictionary:
	for p: Dictionary in all():
		if p.id == id:
			return p
	return {}


## Keeps one. `about` has what is known of it. Gives {} when the phone has no room for it, and then nothing of it is left.
func keep(image: Image, about: Dictionary, before: Image = null) -> Dictionary:
	if image == null:
		return {}
	all()
	DirAccess.make_dir_recursive_absolute(folder())
	var t := float(about.get("t", game.clock.now()))
	var id := str(int(t * 1000.0))
	while FileAccess.file_exists(_file(id, ".jpg")) or FileAccess.file_exists(_file(id, ".json")):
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
	changed = true
	return p


## A day from the tripod, with the picture that stands for it. There has to be room for both.
func keep_film(image: Image, film: PackedByteArray, about: Dictionary) -> Dictionary:
	var p := keep(image, about)
	if not p.is_empty() and not _put(film, _file(p.id, "_film.mov")):
		_erase(p.id)
		_all.erase(p)
		return {}
	return p


func film_of(p: Dictionary) -> String:
	return _file(p.id, "_film.mov")


func has_film(p: Dictionary) -> bool:
	return FileAccess.file_exists(film_of(p))


## What a friend gave: a line and the design of a card, or {} for a plain picture. It is drawn when somebody looks at it.
func keep_given(again: String, design: Dictionary, by: String) -> Dictionary:
	all()
	DirAccess.make_dir_recursive_absolute(folder())
	var t: float = game.clock.now()
	var id := str(int(t * 1000.0))
	while FileAccess.file_exists(_file(id, ".jpg")) or FileAccess.file_exists(_file(id, ".json")):
		id = str(int(id) + 1)
	var about := {"again": again, "by": by, "under": "From %s, %s" % [by, Postcards._date(t)]}
	if not design.is_empty():
		about.card = design
	var p := _tidy(about, id, t)
	if not _write_words(p):
		_erase(id)
		return {}
	_all.push_front(p)
	_all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t > b.t if a.t != b.t else a.id > b.id)
	changed = true
	return p


## The same view as it was found, for one that has just been kept.
func keep_before(p: Dictionary, before: Image) -> void:
	if before and FileAccess.file_exists(_file(p.id, ".jpg")):
		before.convert(Image.FORMAT_RGB8)
		_write(before, _file(p.id, "_before.jpg"))


## Keeps a card, or puts it in the place of `was`, the same card as it was before. It is made of `source`, a kept picture, or
## of `image_from`, one that isn't kept. Gives {} when there is no room, and then the old one is still as it was.
func keep_card(image: Image, design: Dictionary, about: Dictionary, was := {}, source := {}, image_from: Image = null, cut_out := false) -> Dictionary:
	var p := was
	if was.is_empty():
		p = keep(image, about.merged({"card": design, "changed": game.clock.now()}))
		if p.is_empty():
			return {}
		var well := true
		if not source.is_empty():
			for end: String in ["_from.jpg", "_from.png", "_before.jpg"]:
				var there := _file(source.id, ".jpg" if end == "_from.jpg" and not is_card(source) else end)
				if FileAccess.file_exists(there):
					well = _put(FileAccess.get_file_as_bytes(there), _file(p.id, end)) and well
		elif image_from:
			var from: Image = image_from.duplicate()
			if not cut_out:
				from.convert(Image.FORMAT_RGB8)
			well = _put(from.save_png_to_buffer(), _file(p.id, "_from.png")) if cut_out else _write(from, _file(p.id, "_from.jpg"))
		if not well:
			_all.erase(p)
			_erase(p.id)
			return {}
		return p
	var whole: Image = image.duplicate()
	whole.convert(Image.FORMAT_RGB8)
	if not _write(whole, _file(p.id, ".jpg")):
		return {}
	_write(_smaller(whole), _file(p.id, "_small.jpg"))
	p.card = design
	p.changed = game.clock.now()
	p.erase("draft")
	_write_words(p)
	changed = true
	PhotoModels.forget(p.id)
	return p


## A card that was begun from this picture, or {} for none.
func set_draft(p: Dictionary, design: Dictionary) -> void:
	if design.is_empty() and not p.has("draft") or p not in _all:
		return
	if design.is_empty():
		p.erase("draft")
	else:
		p.draft = design.duplicate(true)
	_write_words(p)


## What a card was made of.
func from(p: Dictionary) -> Texture2D:
	return _load(_file(p.id, "_from.png" if is_cut_out(p) else "_from.jpg"))


func is_cut_out(p: Dictionary) -> bool:
	return FileAccess.file_exists(_file(p.id, "_from.png"))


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
	changed = true
	PhotoModels.forget(p.id)


func undo() -> void:
	if _gone.is_empty():
		return
	for end: String in ENDS:
		if FileAccess.file_exists(_file(_gone.id, end) + ".gone"):
			DirAccess.rename_absolute(_file(_gone.id, end) + ".gone", _file(_gone.id, end))
	PhotoModels.forget(_gone.id)
	_gone = {}
	_read = false
	changed = true


func forget_gone() -> void:
	if not _gone.is_empty() and _gone.again != "":  # Its line may still be in a copy, and it is not to come back from there.
		_note(_brought().merged({"line_" + _gone.id: true}))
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


# --- Drawn again --------------------------------------------------------------------------------------------------------


## Whether it is on this phone as a picture, and not only as a line.
func is_here(p: Dictionary) -> bool:
	return FileAccess.file_exists(_file(p.id, ".jpg"))


## Has one drawn from its line, and says whether it is there now. One at a time, and only while the page of pictures covers
## the screen and no finger is on it. Those that are still waiting when it closes are asked for again the next time.
func want(p: Dictionary, then: Callable) -> void:
	_queue.append([p, then])
	if _drawing:
		return
	_drawing = true
	while not _queue.is_empty():
		for i in 4:
			await get_tree().process_frame
		if not (is_instance_valid(game.crabs.book) and (game.crabs.book is PicturesPage or game.crabs.book is AnimalBook)):
			break
		if game.fingers_down() > 0:
			continue
		var next: Array = _queue.pop_front()
		var one: Dictionary = next[0]
		if not is_here(one) and one in _all:
			await _keep_drawn(one, await DrawnAgain.draw(game, one.again))
		if (next[1] as Callable).is_valid():
			next[1].call(is_here(one))
	_queue.clear()
	_drawing = false


func _keep_drawn(p: Dictionary, image: Image) -> void:
	if image == null or p not in _all:
		return
	image.convert(Image.FORMAT_RGB8)
	if is_card(p):
		var on: Image = await game.postcards.paint(p.card, ImageTexture.create_from_image(image))
		if on == null or p not in _all or not _write(image, _file(p.id, "_from.jpg")):
			return
		image = on
	if not _write(image, _file(p.id, ".jpg")):
		return
	_write(_smaller(image), _file(p.id, "_small.jpg"))
	p.drawn = true
	_write_words(p)


## What a new phone needs to draw the newest of them again, as text for a copy, or "" if there is nothing. The oldest go until
## it is no longer than `most` letters.
func as_lines(most: int) -> String:
	var some := all().filter(func(p: Dictionary) -> bool: return p.again != "").slice(0, MOST_LINES)
	while not some.is_empty():
		var bytes := JSON.stringify({"pictures": some.map(_as_line)}).to_utf8_buffer()
		var out := "%d:%s" % [bytes.size(), Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_GZIP))]
		if out.length() <= most:
			return out
		some = some.slice(0, int(some.size() * 0.85))
	return ""


static func _as_line(p: Dictionary) -> Dictionary:
	var out := {}
	for key: String in ["id", "t", "place", "under", "lines", "with", "home", "moment", "again"] + (["by", "card"] if p.by != "" else []):
		if p.has(key):
			out[key] = p[key]
	return out


static func _unpacked(text: String) -> Dictionary:
	var size := text.get_slice(":", 0).to_int()
	if size <= 0 or size > LARGEST:
		return {}
	var bytes := Marshalls.base64_to_raw(text.get_slice(":", 1)) if text.get_slice(":", 1).length() % 4 == 0 else PackedByteArray()
	if bytes.size() < 20 or bytes.decode_u32(bytes.size() - 4) != size:  # A packed text ends with how long it was, so half of one is found out here.
		return {}
	var json := _read_line(bytes.decompress(size, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	return json if Friends.is_shallow(json) else {}


## Those of a copy that this phone doesn't have and never had.
func bring_lines(text: String) -> void:
	var had := {}
	for p: Dictionary in all():
		had[p.id] = true
	if not _gone.is_empty():
		had[_gone.id] = true
	var done := _brought()
	var fresh := false
	for from: Variant in Friends._list(_unpacked(text).get("pictures")).slice(0, MOST_LINES):
		if not from is Dictionary or not from.get("id") is String or not (from.id as String).is_valid_int() or (from.id as String).length() > 20 or not Mend.is_number(from.get("t")):
			continue
		if had.has(from.id) or done.has("line_" + from.id) or DrawnAgain.read(str(from.get("again", ""))).is_empty():
			continue
		var p := _tidy(from, from.id, float(from.t))
		p.erase("drawn")
		DirAccess.make_dir_recursive_absolute(folder())
		if not _write_words(p):
			break
		had[p.id] = true
		if p.moment != "":  # The album has it too, and would bring it in a second time.
			done[p.moment] = true
		fresh = true
	if fresh:
		_note(_brought().merged(done))
		_read = false
		changed = true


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
	out.again = from.again if from.get("again") is String and from.again.length() <= DrawnAgain.LONGEST else ""
	out.of_again = from.of_again if from.get("of_again") is String and from.of_again.length() <= DrawnAgain.LONGEST else ""
	if out.of_again == "":
		out.erase("of_again")
	if from.has("card") and from.get("by") is String and from.by != "":
		out.card = CardDesign.tidy(from.card)
		if out.card.is_empty():
			out.erase("card")
	for key: String in ["place", "under", "home", "moment", "by"]:
		out[key] = (from[key] as String).left(LONGEST) if from.get(key) is String else ""
	for key: String in ["lines", "with"]:
		out[key] = (from[key] as Array).filter(func(l: Variant) -> bool: return l is String and l != "").slice(0, LINES) if from.get(key) is Array else []
	if from.has("who"):
		out.who = (from.who as Array).filter(func(one: Variant) -> bool: return one is Array and one.size() == 5 and one[0] is String and one[1] is String and one.slice(2).all(Mend.is_number)).slice(0, Spotting.MOST) if from.who is Array else []
	if out.under == "":
		out.under = Postcards._date(t)
	return out


static func _smaller(image: Image) -> Image:
	var out: Image = image.duplicate()
	var by := Vector2(SMALL) / Vector2(image.get_size())
	if absf(by.x / by.y - 1.0) > 0.03:  # A card has a shape of its own.
		by = Vector2.ONE * minf(by.x, by.y)
	out.resize(maxi(1, roundi(image.get_width() * by.x)), maxi(1, roundi(image.get_height() * by.y)), Image.INTERPOLATE_LANCZOS)
	return out


static func _load(file: String) -> Texture2D:
	var image := Image.load_from_file(file) if FileAccess.file_exists(file) else null
	return ImageTexture.create_from_image(image) if image else null
