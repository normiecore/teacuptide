class_name SatchelFinder
extends RefCounted
## The looking glass in the corner of the satchel: one line to write in, and under it whatever fits among what they have,
## what stands at home, what they can make, and the materials and plants they know. A touch opens the satchel on it, or its card.

const ROWS := 2.6  ## As many as show over the keyboard. The next one shows a little, so it can be seen that there are more.
const HIGH := 54.0

var game: Node
var _field: LineEdit
var _room: Control  ## Where the rows lie.
var _all := []
var _was := Callable()  ## Lays the satchel out again as it was.
var _written := ""


func _init(main: Node) -> void:
	game = main


func open() -> void:
	var cloth: Cloth = game.hud.cloth
	_was = game.satchel.as_it_is(cloth.things[cloth.chosen] if cloth.chosen >= 0 else {})
	_written = ""
	_all = everything()
	_lay()


func _lay() -> void:
	var said: Dictionary = game.words.find
	var hud: Hud = game.hud
	hud.cloth.open = false
	game.sound.effect("page", 1.1, 0.6)
	_field = hud.name_field(said.hint)
	_field.max_length = 24
	_field.keep_editing_on_text_submit = false  # Done on the keyboard puts it away, and the rows stay.
	_field.text = _written
	_field.text_changed.connect(look)
	_room = Control.new()
	_room.custom_minimum_size.y = (HIGH * maxf(1.0, Paper.text) + 4.0) * ROWS
	_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.open_parts([_field, _room, hud._answer(game.words.cards.back, _back)], _touched_beside)
	hud._sheet.set_meta("naming", true)  # Nobody's errand shuts it.
	look(_written)
	_field.grab_focus()
	_field.caret_column = _written.length()


## Lays out what fits what has been written so far.
func look(text: String) -> void:
	_written = text
	for old in _room.get_children():
		_room.remove_child(old)
		old.queue_free()
	var found := SatchelFind.among(_all, text, game.words.find.also)
	if found.is_empty():
		if text.strip_edges() != "":
			var line: Label = game.hud._line(game.words.find.nothing, 17)
			_room.add_child(line)
			line.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		return
	var rows := found.map(func(one: Dictionary) -> Control: return _row(one))
	var list: ScrollContainer = game.hud.many(rows, 1, _room.custom_minimum_size.y)
	for b: Button in list.find_children("*", "Button", true, false):
		b.mouse_filter = Control.MOUSE_FILTER_PASS
	_room.add_child(list)
	list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _row(one: Dictionary) -> Control:
	var row: Control = game.cards.row_of(game.cards.picture_for(one.id, 44.0, one.get("picture")), one.name, one.says, _take.bind(one))
	row.custom_minimum_size.y = HIGH
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.set_meta("find", one.id)
	return row


func _take(one: Dictionary) -> void:
	_put_keyboard_away()
	game.sound.play("tap")
	game.hud.close()
	match one.way:
		"have": game.satchel.open("", one.key)
		"make": game.satchel.open("making", one.id)
		_: game.cards.open(one.id, "", _lay)


func _back() -> void:
	_put_keyboard_away()
	game.sound.play("tap")
	game.hud.close()
	_was.call()


## The first touch on the world only puts the keyboard away.
func _touched_beside() -> void:
	if is_instance_valid(_field) and _field.has_focus():
		_put_keyboard_away()
		return
	game.sound.play("tap")
	game.hud.close()


func _put_keyboard_away() -> void:
	if is_instance_valid(_field) and _field.has_focus():
		_field.release_focus()
		DisplayServer.virtual_keyboard_hide()


## All there is to find: [{id, name, says, way, key, tags, picture}], each thing once.
func everything() -> Array:
	var said: Dictionary = game.words.find
	var content: Content = game.content
	var out := []
	var has := {}
	var add := func(id: String, name: String, says: String, way: String, more := {}) -> void:
		has[id] = true
		out.append({"id": id, "name": name, "says": says, "way": way, "tags": content.objects.get(id, {}).get("tags", [])}.merged(more))
	for m: String in game.satchel.known_stuff():
		var n := Carry.at_hand(game.sim, m)
		add.call(m, Satchel.STUFF.get(m, game.words.cards.stuff[m]), said.count.format({"n": n}) if n > 0 else said.none, "card")
	for thing: Dictionary in game.satchel.all_of_it():
		if thing.kind != "material" and not (has.has(thing.id) and thing.kind == "stored"):
			add.call(thing.id, thing.name, said.have, "have", {"key": Satchel._key(thing), "picture": thing.picture})
	if game.mode == game.Mode.HOME:
		for id: String in game.satchel.can_be_made():
			if not has.has(id):
				add.call(id, content.name_of(id), said.make, "make")
	for thing: Dictionary in game.sim.state.home.items + game.sim.state.home.plants:
		if not has.has(thing.id) and Names.kind_of(content, thing.id) != "":
			add.call(thing.id, content.name_of(thing.id), said.home, "card")
	for id: String in content.plants:
		if not has.has(id) and Names.known(game.sim, id):
			add.call(id, content.name_of(id), said.none, "card")
	return out
