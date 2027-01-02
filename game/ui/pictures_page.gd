class_name PicturesPage
extends CrabBook
## Every picture on this phone, the newest first, and on a side of their own those with friends in them, by the day they were
## together, and the cards the player made. One of them large can be sent as it is, made into a card or deleted. A card can be
## changed, and any that can be drawn again can be given to a friend in the game (friends/card_post.gd). play/pictures.gd keeps them. Laid out like the
## crab book, whose buttons and ways out it uses.

const ACROSS := 3
const GAP := 6.0
const AT_ONCE := 24
const FAR_ENOUGH := 48.0  ## Points a finger goes across a large picture before the next one comes.

static var side := "all"  ## "all", "friends" or "cards".

var from_camera := Callable()  ## Back to the camera, if that is where this was opened.
var _from_page := Callable()  ## Back to another page, which one picture was opened from.
var _list: VBoxContainer
var _left := []  ## Those that aren't on the page yet.
var _day := ""
var _grid: GridContainer
var _slid := 0.0


func _init(from: CrabPlay, safe: Vector2, to_camera := Callable(), first := {}, from_page := Callable()) -> void:
	from_camera = to_camera
	_from_page = from_page
	super(from, "kinds", safe)
	if not first.is_empty():
		show_one(first)


func _said() -> Dictionary:
	return play.game.words.pictures


func _kept() -> Pictures:
	return play.game.pictures


func _heading(here: String) -> void:
	var tabs := HBoxContainer.new()
	for t: String in _sides():
		var b := _answer(_said()["tab_" + t], func() -> void:
			side = t
			show_kinds(), 21 if Paper.text < 1.3 else 18)
		if t == here:
			Tray.dress(b, true)
		tabs.add_child(b)
	_column.add_child(tabs)


## The sides there is something to see on. The one with friends is there before there is anything on it, and says how.
func _sides() -> Array:
	return ["all"] + (["friends"] if Friends.on() or Visits.on() else []) + (["cards"] if not _kept().cards().is_empty() else [])


func show_kinds() -> void:
	_clear()
	if side not in _sides():
		side = "all"
	if _sides().size() > 1:
		_heading(side)
	_list = _scroll()
	_left = _those().duplicate()
	_day = ""
	if _left.is_empty():
		_list.add_child(_words(_said().none if side == "all" else _said().none_friends, 19))
	_more()
	var bar := _slides.get_v_scroll_bar()
	bar.value_changed.connect(func(at: float) -> void:
		if at + bar.page > bar.max_value - 800.0:
			_more())
	_foot("pictures:" + side, from_camera)


## The next of them, each day under its date. On the friends' side the date says who was there.
func _more() -> void:
	var many := mini(AT_ONCE, _left.size())
	for i in many:
		var p: Dictionary = _left.pop_front()
		var day := _date(p.t)
		if day != _day:
			_day = day
			_list.add_child(_words(day if side != "friends" else _with(p, day), 17, THREAD, false))
			_grid = GridContainer.new()
			_grid.columns = ACROSS
			_grid.mouse_filter = Control.MOUSE_FILTER_PASS
			_grid.add_theme_constant_override("h_separation", int(GAP))
			_grid.add_theme_constant_override("v_separation", int(GAP))
			_list.add_child(_grid)
		_grid.add_child(_small(p))


## The day, with everybody who is in a picture of it.
func _with(of: Dictionary, day: String) -> String:
	var names := {}
	for p: Dictionary in _kept().with_friends():
		if _date(p.t) == _date(of.t):
			for name: String in p.with + ([p.home] if p.home != "" else []):
				names[name] = true
	return _said().day_with.format({"day": day, "who": Friends.listed(names.keys())}) if not names.is_empty() else day


func _small(p: Dictionary) -> Button:
	var wide := floorf((354.0 - GAP * (ACROSS - 1)) / ACROSS)
	var b := _answer("", show_one.bind(p))
	b.custom_minimum_size = Vector2(wide, roundf(wide * Pictures.SMALL.y / Pictures.SMALL.x))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.set_meta("picture", p.id)
	var on := TextureRect.new()
	if _kept().is_here(p):
		on.texture = _kept().small(p)
	else:
		_kept().want(p, func(there: bool) -> void:
			if there and is_instance_valid(on):
				on.texture = _kept().small(p))
	on.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	on.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if Pictures.is_card(p) else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	on.set_anchors_preset(Control.PRESET_FULL_RECT)
	on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(on)
	if _kept().has_film(p):
		on.draw.connect(func() -> void: FilmView.mark(on, on.size * 0.5, 15.0))
	return b


## One of them, as large as it goes. A finger across it, or an arrow, brings the next.
func show_one(p: Dictionary) -> void:
	Post.card_seen(play.game.sim, p.id)
	_clear()
	var body := _body()
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var large := _picture(_kept().large(p), 425)
	large.custom_minimum_size.x = 354.0
	large.set_meta("side", 425.0)
	large.mouse_filter = Control.MOUSE_FILTER_STOP
	large.gui_input.connect(_swipe.bind(p))
	var films: bool = _kept().has_film(p)
	if films:
		var film := FilmView.new(FileAccess.get_file_as_bytes(_kept().film_of(p)), large.texture, play.game.less_motion())
		film.set_anchors_preset(Control.PRESET_FULL_RECT)
		large.add_child(film)
		large.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT and absf(_slid) < FAR_ENOUGH and not film.is_playing():
				film.play())
	body.add_child(large)
	var here := _kept().is_here(p)
	if not here:
		_kept().want(p, func(there: bool) -> void:
			if not is_instance_valid(large):
				return
			if there:
				show_one(p)
			else:
				large.add_sibling(_words(_said().not_yet, 17)))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(_arrow("left", p, -1))
	var under := _words("" if Pictures.is_card(p) and p.by == "" else p.under, 17)  # A card says it itself.
	under.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	under.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(under)
	row.add_child(_arrow("right", p, 1))
	body.add_child(row)
	if Friends.yes(p.get("drawn")):
		body.add_child(_words(_said().drawn, 15))
	var send := _answer(_said().send, func() -> void: play.game.postcards.send_plain(p, _tell))
	Tray.dress(send, true)
	if here and p.by == "" and not films and _post().can_offer():
		var ways := HBoxContainer.new()
		ways.add_theme_constant_override("separation", 8)
		ways.add_child(send)
		ways.add_child(_answer(_said().give, show_friends.bind(p)))
		_column.add_child(ways)
	elif here:
		_column.add_child(send)
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 8)
	if p.by != "" and _text_of(p) != "":
		both.add_child(_answer(_said().report, _report.bind(p)))
	if here and p.by == "":
		var again := func() -> void:  # It may have been changed, and there may be a new card.
			visible = true
			show_one(p)
		both.add_child(_answer(_said().change if Pictures.is_card(p) else _said().card, func() -> void:
			visible = false
			if Pictures.is_card(p):
				play.game.postcards.change_card(p, again)
			else:
				play.game.postcards.show_card(p, again)))
	both.add_child(_answer(_said().delete, _delete.bind(p)))
	_column.add_child(both)
	_foot("picture:" + p.id, _from_page if _from_page.is_valid() else show_kinds)


func _post() -> CardPost:
	return play.game.together.radio.cards


# --- Giving one to a friend -------------------------------------------------------------------------------------------


## Whom to give it to. Whoever can't have it has the reason under their name.
func show_friends(p: Dictionary, says := "") -> void:
	_clear()
	var game: Node = play.game
	var why := GivenCards.why_not(p)
	if why == "" and not game.together.radio.is_turned_on():
		why = "off"
	var list := _about(p)
	list.add_child(_words(_said().give_to if why == "" else _said()["give_" + why], 21))
	if says != "":
		list.add_child(_words(says, 18, THREAD))
	if why == "":
		var pals := Visits.in_order(game.sim, game.clock.now()).filter(func(pal: Dictionary) -> bool: return not pal.has("wait"))
		if pals.any(func(pal: Dictionary) -> bool: return GivenCards.can_give(game.sim, pal) == "full_all"):
			list.add_child(_words(_said().give_no_full_all, 17))
			pals.clear()
		for pal: Dictionary in pals:
			var name: String = Visits.called(game.sim, pal)
			var no := GivenCards.can_give(game.sim, pal)
			if no == "":
				list.add_child(_answer(Sayings.capital(name), _give.bind(p, pal)))
			else:
				list.add_child(_words(_said()["give_no_" + no].format({"name": Sayings.capital(name)}), 17))
	elif why == "off":
		_column.add_child(_answer(_said().give_turn_on, func() -> void:
			play.close_book()
			game.together.radio.pages.open()))
	_foot("give:" + p.id, show_one.bind(p))


## A page about one of them, with it at the top.
func _about(p: Dictionary) -> VBoxContainer:
	var list := _scroll()
	list.add_child(_picture(_kept().large(p), 260))
	return list


func _give(p: Dictionary, pal: Dictionary) -> void:
	var name: String = Visits.called(play.game.sim, pal)
	_clear()
	_about(p).add_child(_words(_said().giving.format({"name": name}), 21))
	_foot("giving", show_one.bind(p))
	var here := _slides
	var why := await _post().give(pal, p)
	if not is_inside_tree() or here != _slides:
		if why != "":
			play.game.nipper.later(_said().give_failed.format({"name": name}))
		return
	if why != "":  # What trying again can't mend is said as it is.
		show_friends(p, _said().give_undrawable if why == "undrawable" else _said().give_failed.format({"name": name}))
		return
	play.game.sound.effect("page", 1.1, 0.8)
	_clear()
	_about(p).add_child(_words(_said().given.format({"name": name}), 21))
	_foot("given", show_one.bind(p))


## The words on a card.
static func _text_of(p: Dictionary) -> String:
	return " / ".join(p.card.items.filter(func(i: Dictionary) -> bool: return i.k == "words").map(func(i: Dictionary) -> String: return i.text)) if Pictures.is_card(p) else ""


## As for a line on the radio: an email that the player sends, and not hearing from them any more.
func _report(p: Dictionary) -> void:
	_clear()
	var game: Node = play.game
	_about(p).add_child(_words(_said().report_card.format({"name": p.by}), 19))
	var stop := func() -> void:
		for pal: Dictionary in Visits.friends(game.sim):
			if Visits.called(game.sim, pal) == p.by:
				game.together.radio.set_mute(pal, true)
		show_one(p)
	_column.add_child(_answer(_said().write_email, func() -> void:
		Chat.mail_about(p.by, _text_of(p))
		stop.call()))
	_column.add_child(_answer(_said().stop.format({"name": p.by}), stop))
	_foot("report:" + p.id, show_one.bind(p))


func _those() -> Array:
	return _kept().all() if side == "all" else _kept().cards() if side == "cards" else _kept().with_friends()


## Nothing where there is no more that way, but its room stays, so that the words don't move.
func _arrow(what: String, p: Dictionary, by: int) -> Control:
	var next := _beside(p, by)
	var b := _answer("", func() -> void:
		if not next.is_empty():
			show_one(next))
	b.name = what
	b.custom_minimum_size = Vector2(48, 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.disabled = next.is_empty()
	b.draw.connect(func() -> void:
		if not next.is_empty():
			Glyphs.mark(b, what, b.size * 0.5, 9.0, THREAD, PAGE))
	return b


func _beside(p: Dictionary, by: int) -> Dictionary:
	var all := _those()
	var i := all.find(p) + by
	return all[i] if all.has(p) and i >= 0 and i < all.size() else {}


func _swipe(event: InputEvent, p: Dictionary) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed and absf(_slid) > FAR_ENOUGH:
			var next := _beside(p, -1 if _slid > 0.0 else 1)
			if not next.is_empty():
				play.game.sound.effect("page", 1.1, 0.6)
				show_one.call_deferred(next)
		_slid = 0.0
	elif event is InputEventScreenDrag:
		_slid += event.relative.x


func _delete(p: Dictionary) -> void:
	_kept().remove(p)
	play.game.sound.effect("page", 0.9, 0.7)
	_clear()
	_body().add_child(_words(_said().deleted, 26))
	if p.moment != "" and Album.cards(play.game.sim).any(func(c: Dictionary) -> bool: return Pictures.key_of(play.game.sim, c) == p.moment):
		_slides.get_child(0).add_child(_words(_said().still_on_page, 18))
	_column.add_child(_answer(_said().undo, func() -> void:
		_kept().undo()
		for back: Dictionary in _kept().all():
			if back.id == p.id:
				show_one(back)
				return
		show_kinds()))
	_foot("deleted", show_kinds)
