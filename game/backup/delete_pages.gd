class_name DeletePages
extends RefCounted
## Deleting a home, from Settings, Your homes: the page that says what goes and asks for its name, and Recently deleted. What
## happens to the files is in backup/home_bin.gd.

const EASY := "^[\\p{L}\\p{M}\\p{N} .,'-]+$"  ## Whatever a keyboard has on its first pages. With any other sign in a name, a word is asked for.

var game: Node


func _init(main: Node) -> void:
	game = main


## What has to be typed: the home's name, or "delete" if it has none or one that is hard to type.
static func to_type(crab: String, word: String) -> String:
	var plain := _plain(crab)
	return crab.strip_edges() if plain != "" and RegEx.create_from_string(EASY).search(plain) else word


static func is_typed(typed: String, wanted: String) -> bool:
	return _plain(typed) != "" and _plain(typed) == _plain(wanted)


## A keyboard puts a capital at the start, a space at the end and a curl in an apostrophe.
static func _plain(text: String) -> String:
	return text.strip_edges().to_lower().replace("’", "'").replace("‘", "'")


## The one page before a home is deleted. `copy` is the home, or {} for the one that is open.
func ask(copy: Dictionary) -> void:
	var words: Dictionary = game.words.backup
	var backup: Node = game.backup
	var is_open := copy.is_empty()
	var this: Dictionary = backup._this() if is_open else copy
	var home := str(game.sim.state.get("save_id", "")) if is_open else HomeBin.name_of(copy)
	var next := _next() if is_open else {}
	var goes: Array = [words.goes, words.in_recent]
	if backup.can() and (backup.on or backup.copies.all.values().any(func(c: Dictionary) -> bool: return HomeBin.name_of(c) == home.validate_filename())):
		goes.append(words.cloud_goes)
	var stays: Array = []
	if is_open:
		stays.append(words.opens_next % backup._title(next) if not next.is_empty() else words.begins_next)
	stays.append(words.stay_with_you)
	if _has_presents(Rooms.whole(game.sim) if is_open else HomeCopies.open(copy)):
		stays.append(words.presents_come)
	if is_open and game.together.neighbours.is_open():
		stays.append(words.server_stays)
	var wanted := to_type(str(this.get("crab", "")), words.delete_word)
	var go: Button = game.hud._answer(words.delete_go, _delete.bind(copy, next), 17)
	var field: LineEdit = game.hud.name_field(wanted)
	field.max_length = 40
	var look := func(typed: String) -> void:
		go.disabled = not is_typed(typed, wanted)
		go.modulate.a = 0.45 if go.disabled else 1.0
	field.text_changed.connect(look)
	field.text_submitted.connect(func(_t: String) -> void: field.release_focus())
	look.call("")
	var back: Callable = backup.open_days.bind("", 0) if is_open else backup._confirm.bind(copy, backup.open_page.bind(false))
	var under: String = words.here if is_open else words.last_played % Backup._date(int(copy.at))
	game.hud.open_homes(words.delete_ask % backup._title(this, false), " ".join(goes) + "\n" + " ".join(stays), func(fold: HomesFold) -> void:
		fold.add_here(backup._title(this), under, backup.faces.of(home), Callable())
		fold.add_child(game.hud._line(words.type_this % wanted, 16))  # Still there while it is being typed.
		fold.add_child(field)
		go.custom_minimum_size.y = 48
		fold.add_child(go), [[[words.back, back]]], func() -> void:
			if field.has_focus():  # A touch beside it puts the keyboard away first.
				field.release_focus()
			else:
				game.hud.close())


func _has_presents(state: Dictionary) -> bool:
	return Friends._list(Friends._group(state.get("home")).get("items")).any(func(i: Variant) -> bool: return i is Dictionary and i.get("id") == Friends.PARCEL)


## The home that opens in place of the one that is open: the one played last before it that does open.
func _next() -> Dictionary:
	for days: Array in game.backup.by_home():
		if not game.backup._is_here(days[0]) and not HomeCopies.open(days[0]).is_empty():
			return days[0]
	return {}


func _delete(copy: Dictionary, next: Dictionary) -> void:
	var backup: Node = game.backup
	if backup._is_out():
		return
	var words: Dictionary = game.words.backup
	var home := HomeBin.name_of(copy) if not copy.is_empty() else str(game.sim.state.get("save_id", "")).validate_filename()
	var title: String = backup._title(copy if not copy.is_empty() else backup._this())
	if copy.is_empty():  # Another is opened first, and if that doesn't work nothing has changed.
		if next.is_empty():
			game.start_again()
		elif not backup.take(next):
			return
		if SaveFile.decode(FileAccess.get_file_as_string(game.save_file.path)).get("save_id", home) == home:
			return
	var days: Array = backup.by_home().filter(func(all: Array) -> bool: return HomeBin.name_of(all[0]) == home)
	var from_cloud: Array = backup.copies.all.values().filter(func(c: Dictionary) -> bool: return HomeBin.name_of(c) == home)
	if days.is_empty() or not backup.bin.put_in(days[0], from_cloud):
		game.hud.say(words.no_room)
		return
	backup._forget_deleted()
	if not copy.is_empty():
		backup.open_page(false)
	if game.sim.seen("water"):  # A new home begins with a scene of its own.
		game.hud.say(words.is_deleted % title, 6.0)


# --- Recently deleted -------------------------------------------------------------------------------------------------


func open_recent() -> void:
	var words: Dictionary = game.words.backup
	var bin: HomeBin = game.backup.bin
	var all := bin.all()
	if all.is_empty():
		game.backup.open_page(false)
		return
	game.hud.open_homes(words.recent, "", func(fold: HomesFold) -> void:
		for one: Dictionary in all:
			var copy := bin.copy_of(one)
			if not copy.is_empty():
				fold.add_home(game.backup._title(copy), _left(one), game.backup.faces.of(one.home), _open_one.bind(one, copy)),
		[[[words.back, game.backup.open_page.bind(false)]]])


func _left(one: Dictionary) -> String:
	var days: int = game.backup.bin.days_left(one)
	return game.words.backup.last_day if days == 1 else game.words.backup.days_left % days


func _open_one(one: Dictionary, copy: Dictionary) -> void:
	var words: Dictionary = game.words.backup
	var title: String = game.backup._title(copy)
	game.hud.open_rows(title, words.deleted_on % [Backup._date(one.at), _left(one)], [], [
		[[words.bring_back, func() -> void:
			if game.backup.bin.bring_back(one):
				game.backup.open_page(false)
				game.hud.say(words.is_back % title, 5.0)
			else:
				game.hud.close()
				game.hud.say(words.no_room)]],
		[[words.delete_now, _ask_for_good.bind(one, copy)], [words.back, open_recent]]])


func _ask_for_good(one: Dictionary, copy: Dictionary) -> void:
	var words: Dictionary = game.words.backup
	game.hud.open_rows(words.for_good % game.backup._title(copy, false), words.for_good_note, [], [
		[[words.delete_for_good, func() -> void:
			game.backup.bin.remove(one)
			open_recent()], [words.back, _open_one.bind(one, copy)]]])
