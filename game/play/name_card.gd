class_name NameCard
extends RefCounted
## What opens from the "?" beside an idea: what a plant, a thing or an animal is, and where to find it. What nobody has come
## across yet is an outline and a hint. What there is to tell comes from core/names.gd. A touch anywhere else closes it.

const Garden := preload("res://look/models/home/garden.gd")
const PICTURE := 92.0
const SMALL := 54.0
const SKIN := {"tree_frog": "tree_frog", "hawk_moths": "hawk_moth", "gull": "gull", "water_dragon": "water_dragon", "honeyeater": "honeyeater", "flying_fox": "flying_fox", "penguin": "little_penguin"}

var game: Node
var _trail := []  ## The cards this one was opened through, the first one first.
var _to_make := false  ## Whether the first of them is about something the player was asked to make.
var _ways := []  ## [[what it says, what it does]]: what else can be done with the thing of the first card.
var _before := Callable()  ## What lies behind the first card, such as the satchel it was opened from. Nothing if that was the world.
var _needs := {}  ## How many a thing takes of a material whose card was opened from it.
var _leave := Callable()  ## Gets up from the work the first card lies over. Until then a touch beside the card goes back to it.
var _stuff: StuffWay


func _init(main: Node) -> void:
	game = main
	_stuff = StuffWay.new(main)


## The card of something. `back` is one that this was opened from, such as an animal's, and `before` opens what lay there before
## any card did. With `to_make` it leads on to where that is made. `ways` are buttons for what else can be done with it.
## `need` is how many are wanted of a material, and `leave` gets up from the work that the card lies over.
func open(id: String, back := "", before := Callable(), to_make := false, ways := [], need := 0, leave := Callable()) -> void:
	_needs = {id: need}
	_leave = leave
	_ways = ways
	_to_make = to_make
	_trail = [back] if back != "" else []
	_before = before
	_lay(id)


## From one card to another, and Back is to this one.
func _on_to(id: String, from: String) -> void:
	_trail.append(from)
	_lay(id)


func _back() -> void:
	if not _trail.is_empty():
		_lay(_trail.pop_back())
		return
	game.sound.play("tap")
	game.hud.close()
	_before.call()


func _lay(id: String) -> void:
	var said: Dictionary = game.words.cards
	var card := Names.card(game.sim, game.words, id, game.where_from, _needs.get(id, 0))
	if card.is_empty():
		return
	game.sound.effect("page", 1.1, 0.6)
	game.hud.hush()
	# The picture beside the words, so that the garden still shows.
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 14)
	top.add_child(_plate(_picture(id, PICTURE, card.known), Tray.LIT if card.known else Tray.WELL))
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 1)
	for line: Label in [game.hud._line(card.name, 25)] + ([game.hud._line(card.have, 18, Cloth.THREAD)] if card.have != "" else []) + [game.hud._line(card.about, 18)] + card.lines.map(func(l: String) -> Label: return game.hud._line(l, 16, Cloth.THREAD)):
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(line)
	top.add_child(words)
	var parts := [top]
	for want: Dictionary in card.wants:
		parts.append(_want(want, id))
	if not card.takes.is_empty():
		parts.append(_title(said.takes))
		for part: Dictionary in card.takes:
			parts.append(_want(part, id))
	if not card.opens.is_empty():
		parts.append(_title(game.words.opens.title))
		for each: Array in card.opens:
			parts.append(_step(each))
	if not card.makes.is_empty():
		parts.append(_goes_into(card.makes, id))
	if card.kind == "plant" and card.known:
		var signs := UsesOf.signs(game.sim, id)
		if not signs.is_empty():
			parts.append(_good_for(signs))
		else:
			var line: Label = game.hud._line(game.words.signs.none if UsesOf.has_had(game.sim, id) else game.words.signs.young, 16, Cloth.THREAD)
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			parts.append(line)
	if not _ways.is_empty() and _trail.is_empty():
		parts.append(game.hud._side_by_side(_ways.map(func(way: Array) -> Button: return game.hud._answer(way[0], way[1])), mini(_ways.size(), 2)))
	var answers := []
	if card.uid >= 0 and game.mode == game.Mode.HOME and not game.rooms.on():
		answers.append(game.hud._answer(said.show, _show.bind(card.uid)))
	elif _to_make and _trail.is_empty() and _can_be_made(card):
		answers.append(game.hud._answer(game.words.quest.make, _make.bind(id)))
	elif card.kind == "stuff":
		var way := _stuff.to(id)
		if not way.is_empty():
			answers.append(game.hud._answer(way.says, _go.bind(way.go)))
	answers.append(game.hud._answer(said.back, _back) if not _trail.is_empty() or _before.is_valid() else game.hud._answer(said.close, _close))
	parts.append(game.hud._side_by_side(answers, answers.size()))
	game.hud.open_parts(parts, _close)


func _close() -> void:
	game.sound.play("tap")
	game.hud.close()
	if _leave.is_valid():
		_before.call()


## Away from whatever the card lay over, and off.
func _go(there: Callable) -> void:
	game.sound.play("tap")
	game.hud.close()
	if _leave.is_valid():
		_leave.call()
	there.call()


## Whether it lies among what can be made here, short of something or not.
func _can_be_made(card: Dictionary) -> bool:
	return card.kind == "object" and game.mode == game.Mode.HOME and not game.rooms.on() and not game.together.away.on() and card.id in game.satchel._known()


func _make(id: String) -> void:
	game.hud.close()
	game.satchel.open("making", id)


func _show(uid: int) -> void:
	game.hud.close()
	if not game.showing.thing(uid):
		game.nipper.point_out(uid)


## One thing an animal comes for, with how many are here. The whole line opens the card of it.
func _want(want: Dictionary, animal: String) -> Control:
	var said: Dictionary = game.words.cards
	var known := Names.known(game.sim, want.id)
	var called: String = said.wants[want.tag] if want.tag != "" else (said.stuff.get(want.id, game.content.name_of(want.id)) if known else said.not_found.trim_suffix("."))
	_needs[want.id] = int(want.need)
	var whole := row_of(_picture(want.id, SMALL, known), called, "%d of %d" % [want.have, want.need], _on_to.bind(want.id, animal))
	whole.set_meta("want", want.id)
	return whole


## A picture, a name and a word at the end, to touch.
func row_of(picture: Control, called: String, aside: String, then: Callable) -> MarginContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	row.add_child(picture)
	var name: Label = game.hud._line(called, 19)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name)
	var count: Label = game.hud._line(aside, 17, Cloth.THREAD)
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	count.size_flags_horizontal = Control.SIZE_SHRINK_END
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(count)
	var whole := MarginContainer.new()
	whole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	whole.add_child(game.hud._answer("", then))
	whole.add_child(row)
	return whole


func _title(text: String) -> Label:
	var title: Label = game.hud._line(text, 16, Cloth.THREAD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return title


## One thing that a part of the game waits for, with a tick once it has come.
func _step(each: Array) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	row.set_meta("step", each[0])
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(22, 22)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(func() -> void:
		var c := mark.size * 0.5
		if each[1]:
			mark.draw_circle(c, 10.0, Cloth.THREAD, true, -1.0, true)
			mark.draw_polyline(PackedVector2Array([c + Vector2(-4.5, 0.5), c + Vector2(-1.2, 4.0), c + Vector2(5.0, -4.0)]), Tray.WELL, 2.4, true)
		else:
			mark.draw_arc(c, 9.0, 0.0, TAU, 24, Color(Cloth.CREAM, 0.6), 1.8, true))
	row.add_child(mark)
	var words: Label = game.hud._line(Sayings.capital(game.words.opens[each[0]]), 18, Color(Cloth.CREAM, 0.72) if each[1] else Cloth.CREAM)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(words)
	return row


## What a material goes into, as small pictures with a name under each. A touch on one opens its own card.
func _goes_into(ids: Array, material: String) -> Control:
	var all := VBoxContainer.new()
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_theme_constant_override("separation", 2)
	all.add_child(_title(game.words.cards.makes))
	var row := HBoxContainer.new()  # In one row that slides, or the card would cover the world at large words.
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 6)
	for id: String in ids:
		var one := VBoxContainer.new()
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
		one.add_theme_constant_override("separation", 0)
		one.custom_minimum_size.x = SMALL + 44.0
		one.add_child(_picture(id, SMALL, true))
		var called: String = game.content.objects[id].get("short", game.content.name_of(id))
		one.add_child(game.hud._line(Satchel.SHORT_NAMES.get(called, called), 14))
		var whole := MarginContainer.new()
		whole.mouse_filter = Control.MOUSE_FILTER_IGNORE
		whole.set_meta("into", id)
		var touch: Button = game.hud._answer("", _on_to.bind(id, material))
		touch.mouse_filter = Control.MOUSE_FILTER_PASS
		whole.add_child(touch)
		whole.add_child(one)
		row.add_child(whole)
	var slides := ScrollContainer.new()
	slides.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	slides.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	slides.scroll_deadzone = 12
	slides.add_child(row)
	all.add_child(slides)
	return all


## What the plant is good for, as small pictures with a word under each, as many to a row as there is room for.
func _good_for(signs: Array) -> Control:
	var said: Dictionary = game.words.signs
	var all := VBoxContainer.new()
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_theme_constant_override("separation", 2)
	var title: Label = game.hud._line(said["for"], 16, Cloth.THREAD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	all.add_child(title)
	var row := HFlowContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("h_separation", 14)
	row.add_theme_constant_override("v_separation", 4)
	for each: Array in signs:
		var one := VBoxContainer.new()
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
		one.add_theme_constant_override("separation", 0)
		one.set_meta("use", each[0])
		one.add_child(_picture(each[1], SMALL, true))
		var name: Label = game.hud._line(said.get(each[0], each[0]), 15)
		name.autowrap_mode = TextServer.AUTOWRAP_OFF
		one.add_child(name)
		row.add_child(one)
	all.add_child(row)
	return all


# --- Pictures -------------------------------------------------------------------------------------------------------


## For a row: one that is painted already, or else the one its card has.
func picture_for(id: String, side: float, painted: Texture2D) -> TextureRect:
	if painted == null:
		return _picture(id, side, true)
	var out := _frame(side)
	out.texture = painted
	return out


func _frame(side: float) -> TextureRect:
	var out := TextureRect.new()
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	out.custom_minimum_size = Vector2(side, side)
	out.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out


func _picture(id: String, side: float, known: bool) -> TextureRect:
	var out := _frame(side)
	if not known:
		out.material = CrabBook.as_outline()
	_paint(out, id)
	return out


## A glazed plate behind the large one, or an animal would seem to stand in the garden behind the words.
func _plate(picture: TextureRect, glaze: Color) -> Control:
	var plate := Control.new()
	plate.custom_minimum_size = Vector2.ONE * (PICTURE + 24.0)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.draw.connect(func() -> void:
		var r := (PICTURE + 20.0) * 0.5
		var c := plate.size * 0.5
		plate.draw_circle(c + Vector2(0, 3), r + 1.0, Color(0.02, 0.06, 0.10, 0.28), true, -1.0, true)
		plate.draw_circle(c, r, Cloth.CREAM, true, -1.0, true)
		plate.draw_circle(c, r - 3.0, glaze, true, -1.0, true)
		plate.draw_arc(c, r - 9.0, PI * 1.12, PI * 1.42, 24, Color(1, 1, 1, 0.35), 2.4, true))
	picture.position = Vector2.ONE * 12.0
	picture.size = Vector2.ONE * PICTURE
	plate.add_child(picture)
	return plate


## Painted the first time it is wanted, and kept with the satchel's pictures.
func _paint(on: TextureRect, id: String) -> void:
	var pictures: Dictionary = game.hud.thumbs
	var key := id
	match Names.kind_of(game.content, id):
		"plant":
			key = "plant:" + id
			await Thumbs.add_plant(pictures, game.look, game, id)
		"animal":
			key = "animal:" + id
			await Thumbs.add_animal(pictures, game.look, game, key, SKIN.get(id, ""))
		"object":
			await Thumbs.add(pictures, game.look, game, id, Thumbs.thing_job(game.content, id), null)
		_:
			if id == "bee":
				await Thumbs.add(pictures, game.look, game, id, [[Garden.bee()], 0.12, 0.0], null)
	for i in 10:  # It may be half painted already, for a card that was closed again at once.
		if pictures.get(key) != null or not is_instance_valid(on) or not on.is_inside_tree():
			break
		await game.get_tree().process_frame
	if is_instance_valid(on):
		on.texture = pictures.get(key)
