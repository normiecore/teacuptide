class_name GlazePage
extends CrabBook
## The glaze book: a page for each fire, with ash along the top and what the shore gave down the side. What has come out of
## that fire here is a tile in its own colours. The rest are bare clay, and those are the ones still to try. It never says
## what they will be. Laid out like the crab book, whose pictures and buttons it uses. The rules are in core/glazes.gd.

const SIDE := 60.0  ## Room for the names down the side.
const FACES := Vector3(-0.30, 0.16, 0.0)  ## A tile leans back a little, to where it is looked at from.

var _fire := "ring"
var _to_wheel := Callable()  ## Where Back leads from the first page, if it was opened at the wheel.


func _init(from: CrabPlay, safe: Vector2, to_wheel := Callable()) -> void:
	_to_wheel = to_wheel
	if Firing.there(from.game.sim) == ["kiln"]:
		_fire = "kiln"
	super(from, "kinds", safe)


func _said() -> Dictionary:
	return play.game.words.glaze_book


## The names of the fires and of what a glaze is made of, which the potter's wheel says too.
func _stuff(key: String) -> String:
	return play.game.content.said.craft[key]


## The line with what a glaze is made of in it.
func _mix(line: String, about: Dictionary) -> String:
	return Sayings.capital(line.format({"ash": _stuff("of_" + about.ash).trim_suffix("s"), "shore": _stuff("of_" + about.shore), "fire": _stuff("short_" + about.fire).to_lower()}))


func _heading(here: String) -> void:
	var tabs := HBoxContainer.new()
	for fire: String in Glazes.fires():
		var b := _answer(_stuff("short_" + fire), _turn_to.bind(fire), 23 if Paper.text < 1.3 else 20)
		if fire == here:
			Tray.dress(b, true)
		tabs.add_child(b)
	_column.add_child(tabs)


func _turn_to(fire: String) -> void:
	_fire = fire
	show_kinds()


## A tile by the id of its glaze, a bare one for "", or [id] for a pot with that glaze on it.
func _set_out(holder: Node3D, job: Variant) -> void:
	if job is Array:
		var rings := Pottery.form("pot")
		var pot := _look.put_mesh(PotteryModels.clay({"rings": rings, "glaze": "", "ware": job[0]}), holder)
		pot.scale = Vector3.ONE * 0.80 / maxf(Pottery.height(rings), Pottery.widest(rings) * 2.0)
		return
	var tile := _look.put_mesh(GlazeTiles.of(job), holder)
	tile.basis = Basis.from_euler(FACES).scaled(Vector3.ONE * 0.82 / GlazeTiles.TALL)


func show_kinds() -> void:
	_clear()
	_heading(_fire)
	var sim: Sim = play.game.sim
	var its := Glazes.all().values().filter(func(g: Dictionary) -> bool: return g.fire == _fire)
	var known := its.filter(func(g: Dictionary) -> bool: return Glazes.knows(sim, g.id))
	var list := _scroll()
	var about := _words(_said().none if Glazes.known(sim).is_empty() else _said().all if known.size() == its.size() else _said().about, 17, Color(CREAM, 0.85))
	list.add_child(about)
	var missing := no_fire(_fire)
	if missing != "":
		list.add_child(_words(missing, 17, THREAD))
	var pictures := _paint([""] + known.map(func(g: Dictionary) -> String: return g.id))
	var picture_of := {}
	for i in known.size():
		picture_of[known[i].id] = pictures[i + 1]
	# With large words the names down the side lie over their rows, and leave the tiles the whole width.
	var beside := Paper.text < 1.1
	var each := floorf((354.0 - (SIDE if beside else 0.0)) / Glazes.ashes().size())
	var along := _row_of()
	if beside:
		along.add_child(_gap(SIDE))
	for ash: String in Glazes.ashes():
		along.add_child(_named(ash, each))
	list.add_child(along)
	for shore: String in Glazes.shores():
		var row := _row_of()
		var high := 0.0
		if beside:
			row.add_child(_named(shore, SIDE))
		else:
			list.add_child(_over(shore))
		for ash: String in Glazes.ashes():
			var id := Glazes.of(ash, shore, _fire)
			row.add_child(_tile(id, picture_of.get(id, pictures[0]), picture_of.has(id), each))
			high = maxf(high, row.get_child(-1).get_meta("high"))
		for one: Node in row.get_children():  # A row is as high as its longest name needs, and all its tiles start together.
			if one.has_meta("high"):
				one.custom_minimum_size.y = high
		list.add_child(row)
	if not beside:  # Or it would push them off the screen.
		list.move_child(about, -1)
	_foot("kinds:" + _fire, _to_wheel)


func _row_of() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 0)
	return row


func _gap(wide: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.x = wide
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


## One thing a glaze is made of: its picture from the satchel, with the name under it.
func _named(stuff: String, wide: float) -> Control:
	var out := VBoxContainer.new()
	out.custom_minimum_size.x = wide
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL if wide != SIDE else Control.SIZE_FILL
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.mouse_filter = Control.MOUSE_FILTER_PASS
	out.add_theme_constant_override("separation", -4)
	out.add_child(_picture(play.game.hud.thumbs.get(stuff), 38))
	var l := _fitted(_stuff("of_" + stuff), 14, wide)
	l.add_theme_color_override("font_color", THREAD)
	out.add_child(l)
	return out


func _over(stuff: String) -> Control:
	var out := _row_of()
	out.add_theme_constant_override("separation", 6)
	out.add_child(_picture(play.game.hud.thumbs.get(stuff), 40))
	var l := _words(Sayings.capital(_stuff("of_" + stuff)), 16, THREAD, false)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	out.add_child(l)
	out.get_child(0).size_flags_horizontal = Control.SIZE_FILL
	return out


## Words in letters small enough that none of them has to break to lie so wide.
func _fitted(text: String, size: int, wide: float) -> Label:
	var l := _words(text, size)
	var points := Paper.pt(size)
	while points > Paper.LEAST and Array(text.split(" ")).any(func(w: String) -> bool: return l.get_theme_font("font").get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > wide - 6.0):
		points -= 1
	l.add_theme_font_size_override("font_size", points)
	return l


func _tile(id: String, texture: Texture2D, known: bool, wide: float) -> Control:
	var b := _answer("", show_one.bind(id))
	var l := _fitted(Glazes.all()[id].name if known else "", 14, wide)
	var words := l.get_theme_font("font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, wide - 2.0, l.get_theme_font_size("font_size")).y
	b.custom_minimum_size.x = wide
	b.set_meta("high", 62.0 + words)
	var inside := VBoxContainer.new()
	inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_theme_constant_override("separation", -7)
	b.add_child(inside)
	var p := _picture(texture, 62)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.modulate.a = 1.0 if known else 0.62  # So that what is still to try can be told at a glance.
	inside.add_child(p)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_constant_override("line_spacing", -3)
	inside.add_child(l)
	return b


func show_one(id: String) -> void:
	_clear()
	var sim: Sim = play.game.sim
	var about: Dictionary = Glazes.all()[id]
	var body := _body()
	if Glazes.knows(sim, id):
		body.add_child(_large([id], 300))
		body.add_child(_words(about.name, 30))
		body.add_child(_words(_mix(_said().made, about), 19))
		var t := float(sim.state.pottery.book[id].get("t", 0.0))
		if t > 0.0:  # A mended book has lost the day.
			body.add_child(_words(_said().first % _date(t), 16, Color(CREAM, 0.8)))
	else:
		body.add_child(_large("", 260))
		_turning = null  # A tile seen from the side is only a line.
		body.add_child(_words(_said().bare, 28))
		body.add_child(_words(_mix(_said().untried, about), 19))
		var other: Array = Glazes.fires().filter(func(f: String) -> bool: return f != about.fire and Glazes.knows(sim, Glazes.of(about.ash, about.shore, f)))
		body.add_child(_words(_mix(_said().other if not other.is_empty() else _said().guess, about), 17, Color(CREAM, 0.88)))
		var missing := no_fire(about.fire)
		if missing != "":
			body.add_child(_words(missing, 17, THREAD))
		for m: String in [about.ash, about.shore]:  # Where to find one of them, if there is none.
			if int(sim.state.bag.materials.get(m, 0)) == 0 and play.game.where_from(m) != "":
				body.add_child(_words(play.game.where_from(m), 17, Color(CREAM, 0.88)))
				break
	_foot("one:" + id, show_kinds)


## What to say of a fire that isn't at home, and how to come by one. Nothing when there is one.
func no_fire(fire: String) -> String:
	var sim: Sim = play.game.sim
	if fire in Firing.there(sim):
		return ""
	var says: Dictionary = _said()["no_" + fire]
	var thing: String = Firing.FIRES[fire]
	if sim.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id == thing):
		return says.stored
	if Patterns.knows(sim, thing):
		return says.build.format({"cost": Satchel.list(play.game.content.objects[thing].cost)})
	for want: Dictionary in play.game.content.objects[thing].get("after", []):  # Only the next thing it waits for.
		if not Deeds.holds(sim, want):
			return says.get(want.values()[0], says.soon)
	return says.soon
