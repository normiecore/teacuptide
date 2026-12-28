class_name QuestPage
extends CrabBook
## The page of one quest: whose trouble it is, why anybody would go, what has been found out so far, and which part of the
## story this is, as a number. Never what the later parts are. Help comes a little at a time and only when it is asked for:
## first a hint, then exactly how, and with that the way there. What makes an idea a quest is in core/quests.gd, and what its
## large button does in play/hopes.gd (way_of).

const SIGN := 64.0

var idea := {}
var _back := Callable()


func _init(from: CrabPlay, safe: Vector2, of: Dictionary, back := Callable()) -> void:
	idea = of
	_back = back
	super(from, "kinds", safe)


func show_kinds() -> void:
	_clear()
	var game: Node = play.game
	var said: Dictionary = game.words.quest
	var lines := Quests.about(game.words, idea.id)
	var help: int = game.nipper.help_with(idea.id)
	var body := _scroll()
	var sign := Control.new()
	sign.custom_minimum_size = Vector2(SIGN, SIGN + 8.0)
	sign.mouse_filter = Control.MOUSE_FILTER_PASS
	sign.draw.connect(func() -> void: Glyphs.button(sign, IdeaKinds.of(idea), sign.size * 0.5, SIGN * 0.5))
	body.add_child(sign)
	body.add_child(_words(game.nipper._fill(lines.goal, idea), 28))
	var story := Tasks.story_of(game.sim, idea.id)
	var under := PackedStringArray([lines.get("from", "")] if lines.get("from", "") != "" else [])
	if int(story.get("of", 1)) > 1:
		under.append(said.part.format(story))
	for line in under:
		body.add_child(_words(line, 17, THREAD))
	body.add_child(_words(game.nipper._fill(lines.why, idea), 20))
	if help >= Quests.Help.HINT:
		_add_help(body, said.stuck, lines.stuck)
	if help == Quests.Help.TOLD:
		_add_help(body, said.plain, lines.plain)
	var names: Dictionary = game.nipper._names_in(idea)
	for id: String in names.values().filter(func(i: String) -> bool: return not Names.card(game.sim, game.words, i, game.where_from).is_empty()):
		body.add_child(_answer(game.content.name_of(id) if Names.known(game.sim, id) else game.words.cards.not_found.trim_suffix("."), _open_card.bind(id), 18))
	if not story.get("did", []).is_empty():
		body.add_child(_title(said.so_far))
		for line: String in story.did:
			body.add_child(_done(line))
	var way: Dictionary = game.hopes.way_of(idea)
	if help < Quests.Help.TOLD:
		_column.add_child(_answer(said.hint if help == Quests.Help.NONE else said.how, _ask))
	if way.answer != "":
		var go := _answer(way.answer, way.go)
		Tray.dress(go, true)
		_column.add_child(go)
	_foot("quest", _back)


func _ask() -> void:
	var nipper: Nipper = play.game.nipper
	nipper.help(idea.id, Quests.Help.HINT if nipper.help_with(idea.id) == Quests.Help.NONE else Quests.Help.TOLD)
	show_kinds()


func _title(text: String) -> Label:
	var l := _words(text, 16, THREAD)
	l.custom_minimum_size.y = 34
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l


## Set apart from the rest in a well of its own, so that what has just been asked for is seen at once.
func _add_help(body: Control, title: String, line: String) -> void:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var glaze := Paper.box(Tray.WELL, 14, 0, 12)
	box.add_theme_stylebox_override("panel", glaze)
	var both := VBoxContainer.new()
	both.mouse_filter = Control.MOUSE_FILTER_PASS
	both.add_theme_constant_override("separation", 0)
	both.add_child(_words(title, 16, THREAD))
	both.add_child(_words(play.game.nipper._fill(line, idea), 20))
	box.add_child(both)
	body.add_child(box)


func _done(text: String) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 10)
	var tick := Control.new()
	tick.custom_minimum_size = Vector2(22, 22)
	tick.mouse_filter = Control.MOUSE_FILTER_PASS
	tick.draw.connect(func() -> void:
		Glyphs.put(tick, "dot", tick.size * 0.5, 0.5, THREAD)
		Glyphs.mark(tick, "tick", tick.size * 0.5, 6.5, PAGE, THREAD))
	row.add_child(tick)
	row.add_child(_words(text, 18, Color(CREAM, 0.85), false))
	return row


## What a name in it is, over this page, which waits underneath.
func _open_card(id: String) -> void:
	visible = false
	play.game.cards.open(id)
