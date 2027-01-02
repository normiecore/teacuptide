class_name Cloth
extends Control
## What the satchel holds, laid out on the tray. Slide sideways to look along it, pull a thing up to lift it out.
## When there is more than fits in one row, the tray can be pulled up. Then everything lies in rows that slide up and down,
## and a full satchel has the kinds of things along the top (core/shelves.gd).

const DYE := Color("1f4a55")
const DYE_DARK := Color("173a45")
const THREAD := Color("efd49c")
const CREAM := Color("fff4dc")
const SOFT := Color("b4d3ce")
const PICTURE := 74.0
const LOW := 62.0  ## A picture where there are many rows.
const HELP := 30.0  ## The question mark. More than that answers a touch.
const HIGHEST := 0.70  ## Of the screen, pulled up. The world can still be seen above it, and touched to close the tray.

var open := false
var out := 0.0  ## 0 is rolled up, 1 is laid out.
var slide := 0.0
var glide := 0.0  ## How fast it is still sliding after a flick, so the far end of a full satchel is one or two flicks away.
var things := []  ## Dictionaries: kind, id, picture, under, name and, for what can't be made yet, short.
var piles := []  ## [picture, count, id] for each material.
var stuff := {}  ## Pictures of wood, stone and so on, for what things cost.
var purse_of := {}  ## How much there is of each.
var note := ""  ## What it says when nothing lies on it.
var held := -1
var chosen := -1  ## What was touched last, which the button is about.
var act := {}  ## The one button over the rim, in the middle: says, and short if it can't be done yet. Empty if there is nothing to do.
var act_held := false
var more := {}  ## Small buttons beside it: "see" and "many", with what each says.
var more_held := ""
var pages := []  ## The same, for the books and Settings. They keep their place along the top while everything else slides.
var page_held := -1
var page_slide := 0.0  ## How far the pages are slid along, when there are more of them than fit.
var chips := Chips.new()  ## The kinds of things there are, in place of the counts of wood and stone.
var brew := Brew.new()  ## What is in the teapot, in their place while tea is made.
var pull := Pull.new()  ## How high it is pulled up. The player can leave it at any number of rows.
var spread: bool:  ## Pulled up, with everything in rows.
	get: return pull.up
var still := false
var touched := false  ## A finger is on it. Once it is gone, the rows come to rest with none cut in half.
var down := 0.0  ## How far the rows are slid.
var most := 0  ## How many things there are of all kinds, so that it stays as high while one kind is looked at.
var puller_held := false
var help := ""  ## What the question mark at the top says, on a tray that has one.
var help_held := false
var finds := false  ## Whether a looking glass lies there instead, to look for something by its name.
var lifted := false  ## The thing that is held has come loose, and goes along with the finger.
var screen := 844.0
var foot: float:  ## What is kept clear under the things: how full the satchel is, and the home bar.
	get: return edge + load_high()
var edge := 10.0  ## For the home bar alone.
var full := {}  ## How full the satchel is: part, from 0 to 1 and over, and says. Empty on a tray that is laid out for a job.
var _lap := Control.new()  ## What the things are drawn on, so that rows end under the counts.
var _names := Control.new()  ## And the kinds of things.
var _bold: Font
var _small: Font
var _nudge := 0.0
var _nudged := -1


## Room for one thing along the cloth. It grows with the words.
static func each() -> float:
	return maxf(75.0, 88.0 * Paper.text)  # Letters stop at 11 points, so with small words their room doesn't shrink any further.


## What something is called where there is only room for a word or two.
static func short(name_: String) -> String:
	var out: String = Satchel.SHORT_NAMES.get(name_, Sayings.capital(name_.trim_prefix("The ")))
	while " " in out and Paper.font("Alegreya", 700).get_string_size(out, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.LEAST).x > each():  # Such as a scarf of two kinds of cotton. Never half a letter.
		out = out.trim_suffix("\u2026").rstrip(" &,").get_slice(" ", 0) if out.count(" ") == 1 else out.trim_suffix("\u2026").left(out.trim_suffix("\u2026").rfind(" ")).rstrip(" &,") + "\u2026"
	return out


## Height of a cloth without its row of pages.
func tall() -> float:
	return purse() + PICTURE + 24.0 + 37.0 * Paper.text


## Height of the row of pages. A cloth laid out for a job has none.
func row() -> float:
	return Tray.LIP + 48.0 + 16.0 * Paper.text if not pages.is_empty() else Tray.LIP


## Height of the counts of wood, stone and grass, or of the kinds of things in their place.
func purse() -> float:
	if brew.on:
		return brew.high()
	return 14.0 + 16.0 * Paper.text if chips.all.is_empty() else Chips.high()


func height() -> float:
	return _sized().high + load_high()


## Height of the bar that says how much still fits, with its words.
func load_high() -> float:
	return Tray.gauge_high() if not full.is_empty() else 0.0


## Height with one row of things.
func low() -> float:
	return tall() + row() + load_high()


## It holds more things or larger words than a moment ago, so this is asked each time.
func _sized() -> Pull:
	pull.fit(_head(), cell().y, ceili(maxi(most, things.size()) / float(columns())), tall() + row(), screen * HIGHEST - foot)
	return pull


## Follows a finger, up is more than 0.
func drag(points: float) -> void:
	var was := spread
	_sized().drag(points)
	if spread != was:
		_turn()
	down = clampf(down, 0.0, widest_down())


## The finger has let go of its height.
func settle(speed := 0.0) -> void:
	var was := spread
	_sized().let_go(speed)
	if spread != was:
		_turn()


## With this many rows from the start.
func begin(rows: int) -> void:
	_sized().begin(rows if can_spread() else 0)
	down = 0.0


func _head() -> float:
	return row() + purse() + 5.0


func columns() -> int:
	return maxi(3, floori((size.x - 12.0) / each()))


## Room for one thing in the rows.
func cell() -> Vector2:
	return Vector2((size.x - 12.0) / columns(), LOW + 16.0 + 35.0 * Paper.text)


func widest_down() -> float:
	return _sized().widest(ceili(things.size() / float(columns())))


## Whether there is more than one row shows.
func can_spread() -> bool:
	return spread or not chips.all.is_empty() or widest() > 0.0


func pull_up(yes: bool) -> void:
	_sized().go(yes and can_spread())
	_turn()


## From one row to many, or back.
func _turn() -> void:
	down = 0.0
	glide = 0.0
	if not spread and chosen >= 0:  # What was chosen is still in sight.
		slide = clampf((chosen - 1) * each(), 0.0, widest())


## The button at the end of the counts, on the side of the thumb.
func puller() -> Rect2:
	if not can_spread():
		return Rect2()
	return Rect2(Tray.PAD - 4.0 if Tray.left else size.x - Tray.PAD + 4.0 - Pull.MARK, row() + (brew.row() if brew.on else purse() * 0.5) - 15.0, Pull.MARK, 34.0)


func puller_has(p: Vector2) -> bool:
	return can_spread() and Rect2(puller().position.x - 4.0, row(), Pull.MARK + 12.0, maxf(44.0, purse() + 5.0)).has_point(p - position)


## Beside that button, or in its place.
func help_at() -> Vector2:
	var x := Tray.PAD - 2.0 + (Pull.MARK + 2.0 if can_spread() else 0.0) + HELP * 0.5
	return Vector2(x if Tray.left else size.x - x, row() + purse() * 0.5 + 2.0)


func help_has(p: Vector2) -> bool:
	return (help != "" or finds) and Rect2(help_at() - Vector2(22.0, 24.0), Vector2(HELP * 0.5 + 24.0, 46.0)).has_point(p - position)


## The width the counts or the kinds have, and where they begin.
func _band() -> Vector2:
	var takes := (Pull.MARK + 2.0 if can_spread() else 0.0) + (HELP + 6.0 if help != "" or finds else 0.0)
	return Vector2(Tray.PAD + (takes if Tray.left else 0.0), size.x - Tray.PAD * 2.0 - takes)


## The kind of things under a finger, or -1.
func chip_at(p: Vector2) -> int:
	_lay_chips()
	return chips.at(p - position - _names.position)


func middle_of_chip(id: String) -> Vector2:
	_lay_chips()
	return position + _names.position + chips.box_of(chips.all.find_custom(func(c: Dictionary) -> bool: return c.id == id)).get_center()


func _lay_brew() -> void:
	brew.box = Rect2(Tray.PAD, row() + 2.0, size.x - Tray.PAD * 2.0, purse())
	brew.left = Tray.left
	brew.edge = Pull.MARK + 2.0 if can_spread() else 0.0


## Which of the things in the teapot is under a finger, or -1.
func brew_at(p: Vector2) -> int:
	_lay_brew()
	return brew.at(p - position)


func middle_of_brew(i: int) -> Vector2:
	_lay_brew()
	return position + brew.box_of(i).get_center()


func _lay_chips() -> void:
	_names.position = Vector2(_band().x, row() + 2.0)
	_names.size = Vector2(_band().y, purse())
	chips.box = Rect2(Vector2.ZERO, _names.size)


## Slides the rows so that one thing can be seen.
func show_thing(i: int) -> void:
	down = clampf((floori(i / float(columns())) - 1) * cell().y, 0.0, widest_down())


## Slides the kinds so that the chosen one can be seen.
func show_chip() -> void:
	_lay_chips()
	chips.show()


## Whether a touch is on the things, and not on what lies above them.
func on_things(p: Vector2) -> bool:
	return p.y - position.y >= _head()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_bold = Paper.font("Alegreya", 700)
	_small = Paper.font("Nunito", 750)
	for child: Control in [_lap, _names]:
		child.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(child)
	_names.clip_contents = true
	_lap.draw.connect(_draw_things)
	_names.draw.connect(func() -> void: chips.draw(_names, -_names.position.y))


func widest() -> float:
	return maxf(0.0, things.size() * each() + 20.0 - size.x)


func at_point(p: Vector2) -> int:
	var q := p - position
	if q.y < row() + purse() + 6.0:
		return -1
	if spread:
		var across := floori((q.x - 6.0) / cell().x)
		var at := floori((q.y - _head() + down) / cell().y) * columns() + across
		return at if across >= 0 and across < columns() and at < things.size() else -1
	var i := floori((q.x + slide - 10.0) / each())
	return i if i >= 0 and i < things.size() else -1


## The material in the price of a thing that is under a finger, as [what it is, how many it takes], or [].
func price_at(p: Vector2) -> Array:
	var i := at_point(p)
	if i < 0 or not things[i].has("cost") or things[i].cost.is_empty():
		return []
	var line := middle_of(i) + Vector2(0, (LOW if spread else PICTURE) * 0.5 - 1.0 + 25.5 * Paper.text)
	if absf(p.y - line.y) > 11.0 * maxf(1.0, Paper.text):
		return []
	var m := Tray.cost_at(_small, each() - 11.0, things[i].cost, p.x - line.x)
	return [m, int(things[i].cost[m])] if m in Materials.ALL else []


## Middle of one thing on the cloth, on the screen.
func middle_of(i: int) -> Vector2:
	if spread:
		return position + _corner(i) + Vector2(cell().x * 0.5, LOW * 0.5 + 6.0)
	return position + Vector2(10.0 + (i + 0.5) * each() - slide, row() + purse() + 6.0 + PICTURE * 0.5)


func _corner(i: int) -> Vector2:
	return Vector2(6.0 + i % columns() * cell().x, _head() + floorf(i / float(columns())) * cell().y - down)


## Which of the counts of wood, stone and grass is under a touch, or -1.
func pile_at(p: Vector2) -> int:
	var q := p - position
	var i := floori((q.x - _band().x) / pile_room())
	return i if q.y >= row() - 4.0 and q.y < row() + purse() + 6.0 and i >= 0 and i < piles.size() else -1


## The room one count has. They move together once other materials have been found.
func pile_room() -> float:
	return minf(38.0 + 24.0 * Paper.text, _band().y / maxi(1, piles.size()))


## The room one page has. They share the width until they would be too narrow to read, and slide from there on. The five of
## the satchel fit the narrowest phone with the largest words.
func page_room() -> float:
	return maxf((size.x - 12.0) / maxi(1, pages.size()), maxf(46.0, (50.0 if pages.size() <= 5 else 56.0) * Paper.text))


func widest_pages() -> float:
	return maxf(0.0, page_room() * pages.size() + 12.0 - size.x)


func page_at(p: Vector2) -> int:
	var q := p - position
	if pages.is_empty() or q.y < -4.0 or q.y >= row() - 4.0:  # The counts begin there. See pile_at().
		return -1
	return clampi(floori((q.x - 6.0 + page_slide) / page_room()), 0, pages.size() - 1)


func middle_of_page(i: int) -> Vector2:
	return position + Vector2(6.0 + page_room() * (i + 0.5) - page_slide, 4.0 + row() * 0.5)


## Where the buttons for what has been chosen stand: {"act" or one of `more`: box}. They lie over the rim, always in the
## same place, beside the one that closes the tray. What doesn't fit there stands in a second row above.
func _buttons() -> Dictionary:
	var out := {}
	if act.is_empty() and more.is_empty():
		return out
	var high := Tray.CLOSER * 2.0
	var edge := Tray.PAD + high + 10.0
	var from := edge if Tray.left else Tray.PAD
	var to := size.x - Tray.PAD if Tray.left else size.x - edge
	var lines := [[]]
	var used := 0.0
	for what: String in ["see", "act", "many"] + more.keys().filter(func(m: String) -> bool: return m not in ["see", "many"]):
		if what == "act" and act.is_empty() or what != "act" and not more.has(what):
			continue
		var wide := maxf(118.0, _bold.get_string_size(act.says, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(19)).x + 40.0) if what == "act" else maxf(high, _bold.get_string_size(more[what], HORIZONTAL_ALIGNMENT_LEFT, -1, more_points()).x + 22.0)
		if used > 0.0 and used + wide > to - from:
			lines.append([])
			used = 0.0
		lines[-1].append([what, minf(wide, to - from)])
		used += wide + 8.0
	for i in lines.size():
		var all: float = lines[i].reduce(func(sum: float, one: Array) -> float: return sum + one[1] + 8.0, -8.0)
		var x := (from + to - all) * 0.5
		for one: Array in lines[i]:
			out[one[0]] = Rect2(x, -10.0 - high - i * (high + 8.0), one[1], high)
			x += one[1] + 8.0
	return out


## How many rows of buttons lie over the tray.
func rows() -> int:
	var at := {}
	for box: Rect2 in _buttons().values():
		at[box.position.y] = true
	return at.size()


## The button that does what is most wanted with it.
func act_box() -> Rect2:
	return _buttons().get("act", Rect2())


## The small ones beside it: how many, to see a thing at home first, and what else can be done with it.
func more_box(what: String) -> Rect2:
	return _buttons().get(what, Rect2())


## How much higher they reach than the button that closes the tray. Words are said above them.
func over() -> float:
	var top := 0.0
	for box: Rect2 in _buttons().values():
		top = maxf(top, -box.position.y - 10.0 - Tray.CLOSER * 2.0)
	return top


func more_points() -> int:
	return mini(Paper.pt(16), 21)


func more_at(p: Vector2) -> String:
	for what: String in more:
		if more_box(what).grow(4.0).has_point(p - position):
			return what
	return ""


func act_has(p: Vector2) -> bool:
	return not act.is_empty() and act_box().grow(6.0).has_point(p - position)


## Slides the pages so that one of them can be seen.
func show_page(i: int) -> void:
	page_slide = clampf(page_room() * (i + 0.5) - size.x * 0.5, 0.0, widest_pages())


## A small shake for something that can't be lifted out yet.
func refuse(i: int) -> void:
	_nudged = i
	_nudge = 1.0


func _process(dt: float) -> void:
	_nudge = move_toward(_nudge, 0.0, dt * 2.5)
	if absf(glide) > 10.0:
		if spread:
			down = clampf(down - glide * dt, 0.0, widest_down())
		else:
			slide = clampf(slide - glide * dt, 0.0, widest())
		glide *= exp(-dt * 2.6)
	else:
		glide = 0.0
		if spread and not touched:
			down = Pull.rest(down, cell().y, widest_down(), dt, still)
	_sized().step(dt, still or not open)
	if brew.on:
		brew.step(dt, still)
	if visible:
		queue_redraw()
		_lap.queue_redraw()
		_names.queue_redraw()


func _draw() -> void:
	var w := size.x
	Tray.lay(self, Rect2(0, 0, w, size.y))
	page_slide = clampf(page_slide, 0.0, widest_pages())
	for i in pages.size():
		_draw_page(pages[i], 6.0 + page_room() * (i + 0.5) - page_slide, page_room(), page_held == i)
	if not pages.is_empty():
		Tray.fade(self, 0.0, Tray.LIP + 4.0, row() - 2.0, w, page_slide > 1.0, page_slide < widest_pages() - 1.0)
		Tray.line(self, row() + 1.0, w)
	if not act.is_empty():
		var box := act_box()
		var ready: bool = not act.get("short", false)
		Tray.well(self, box, ready, act_held)
		var points := _fit(_bold, act.says, 19, box.size.x - 20.0)
		draw_string(_bold, Vector2(box.position.x, box.get_center().y + points * 0.33), act.says, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, CREAM if ready else Tray.LACKS)
	for what: String in more:
		var box := more_box(what)
		Tray.well(self, box, false, more_held == what)
		draw_string(_bold, Vector2(box.position.x, box.get_center().y + more_points() * 0.33), more[what], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, more_points(), CREAM)
	_lay_chips()
	_lap.clip_contents = spread  # In one row, a thing that is held stands out over the counts.
	_lap.position = Vector2(0, _head()) if spread else Vector2.ZERO
	_lap.size = Vector2(w, size.y - _lap.position.y - (foot if spread else 0.0))  # Whole rows end above the home bar.
	_names.visible = not chips.all.is_empty()
	if can_spread():
		Pull.mark(self, puller(), puller_held, spread and pull.want > 0.9)
	if finds:
		Tray.well(self, Rect2(help_at() - Vector2.ONE * HELP * 0.5, Vector2.ONE * HELP), false, help_held)
		Glyphs.mark(self, "find", help_at(), 9.0, CREAM, Tray.WELL)
	elif help != "":
		Tray.well(self, Rect2(help_at() - Vector2.ONE * HELP * 0.5, Vector2.ONE * HELP), false, help_held)
		var points := mini(Paper.pt(19), 22)
		draw_string(_bold, help_at() + Vector2(-HELP * 0.5, points * 0.33), "?", HORIZONTAL_ALIGNMENT_CENTER, HELP, points, CREAM)
	if brew.on:
		_lay_brew()
		brew.draw(self)
	elif chips.all.is_empty():
		var px := _band().x - 3.0
		var side := minf(34.0, pile_room() * 0.55)
		var y := row() + purse() * 0.5 + 3.0
		for pile: Array in piles:
			var high := side * (Tray.size_of("fibre") if pile[0] == stuff.get("fibre") else 1.0)
			if pile[0]:
				draw_texture_rect(pile[0], Rect2(px + (side - high) * 0.5, y - high * 0.5, high, high), false)
			var points := _fit(_small, str(pile[1]), 15, pile_room() - side)
			draw_string(_small, Vector2(px + side + 1.0, y + points * 0.35), str(pile[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, points, CREAM)
			px += pile_room()
	if spread and down > 1.0:
		Tray.line(self, _head() - 1.0, w)
	if not full.is_empty():
		Tray.gauge(self, _bold, Vector2(Tray.PAD, size.y - foot + 2.0), size.x - Tray.PAD * 2.0, full.part, full.says, full.get("then", ""))
	if spread and widest_down() > 1.0:  # No row is cut in half, so this is what tells that there are more.
		var room := size.y - _head() - foot - 12.0
		var long := room * room / (room + widest_down())
		draw_rect(Rect2(w - 5.0, _head() + 4.0 + (room - long) * down / widest_down(), 3.0, long), SOFT)


## What lies on the tray. First everything they stand on, then the pictures, then the words: the phone draws many of the same
## sort together, and a full satchel would cost twice as much the other way round.
func _draw_things() -> void:
	var w := size.x
	var shake := 6.0 * sin(_nudge * 18.0) * _nudge
	var seen := []  # [thing, middle, top, how far it is lifted]
	if spread:
		down = clampf(down, 0.0, widest_down())
	for i in things.size():
		var room := cell() if spread else Vector2(each(), tall() - purse())
		var corner := _corner(i) - Vector2(0, _head()) if spread else Vector2(10.0 + i * each() - slide, row() + purse() + 1.0)
		if corner.y <= -room.y or corner.y >= _lap.size.y or corner.x <= -room.x or corner.x >= w:
			continue
		if i == chosen or things[i].get("in", false):
			Tray.well(_lap, Rect2(corner + Vector2(2, 0), room - Vector2(4, 4)), true)
		seen.append([things[i], corner.x + room.x * 0.5 + (shake if i == _nudged else 0.0), corner.y + 5.0, 10.0 if held == i and (lifted or not spread) else 0.0])
	var high := LOW if spread else PICTURE
	_draw_under(seen, high)
	var sizes := {}
	for one: Array in seen:
		sizes[one] = _fit(_bold, short(one[0].name), 16)
	var by_size := seen.duplicate()
	by_size.sort_custom(func(a: Array, b: Array) -> bool: return sizes[a] < sizes[b])
	for layer: Callable in [_draw_picture, _draw_name, _draw_about]:
		for one: Array in (by_size if layer == _draw_name else seen):
			layer.call(one[0], one[1], one[2], high, one[3])
	if not spread:
		Tray.fade(_lap, 0.0, row() + purse() + 2.0, size.y - (foot if not full.is_empty() else 0.0), w, slide > 1.0, slide < widest() - 1.0)
	if things.is_empty() and note != "":
		_lap.draw_string(_bold, Vector2(12.0, row() + purse() + PICTURE * 0.6 - _lap.position.y), note, HORIZONTAL_ALIGNMENT_CENTER, w - 24.0, _fit(_bold, note, 18, w - 24.0), CREAM)


## The largest size, up to the one asked for, at which these words fit in one thing's room, clear of its rim.
func _fit(font: Font, words: String, wanted: float, room := minf(each(), cell().x)) -> int:
	var points := Paper.pt(wanted)
	while points > 11 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room - 9.0:
		points -= 1
	return points


func _draw_page(t: Dictionary, cx: float, room: float, down: bool) -> void:
	var s := 44.0 if down else 40.0
	var wide := minf(room - 6.0, 92.0 * Paper.text)
	if t.get("on", false):  # The pocket that is laid out below.
		Tray.well(self, Rect2(cx - wide * 0.5, Tray.LIP + 2.0, wide, row() - Tray.LIP - 5.0), true)
	if t.kind == "back":
		Glyphs.mark(self, "left", Vector2(cx, Tray.LIP + 24.0), 10.0, CREAM, Tray.TOP)
	elif t.picture:
		draw_texture_rect(t.picture, Rect2(cx - s * 0.5, Tray.LIP + 24.0 - s * 0.5, s, s), false)
	if t.get("new", false):
		daisy(self, Vector2(cx + 18.0, Tray.LIP + 10.0))
	draw_string(_bold, Vector2(cx - room * 0.5, Tray.LIP + 43.0 + 13.0 * Paper.text), t.name, HORIZONTAL_ALIGNMENT_CENTER, room, _fit(_bold, t.name, 15, room - 6.0), CREAM)


static func _faint(t: Dictionary) -> float:
	return 0.45 if t.get("short", "") != "" or t.get("none", false) else 1.0


## The shade that things stand on, all in one piece, because each round by itself costs as much as a picture.
func _draw_under(seen: Array, high: float) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var corners := PackedInt32Array()
	for one: Array in seen:
		var color := Color(Tray.WELL, 0.75 * _faint(one[0]))
		var first := points.size()
		points.append(Vector2(one[1], one[2] + high - 5.0))
		colors.append(color)
		for i in 24:
			var way := Vector2.from_angle(i * TAU / 24.0) * Vector2(1.0, 0.26)
			points.append_array([points[first] + way * (30.0 - one[3] * 0.5), points[first] + way * (34.0 - one[3] * 0.5)])
			colors.append_array([color, Color(color, 0.0)])
			var a := first + 1 + i * 2
			var b := first + 1 + (i + 1) % 24 * 2
			corners.append_array([first, a, b, a, a + 1, b + 1, a, b + 1, b])
	if not points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(_lap.get_canvas_item(), corners, points, colors)


func _draw_picture(t: Dictionary, cx: float, top: float, high: float, up: float) -> void:
	var s := high + up
	if t.picture:
		Brew.picture(_lap, t.picture, Rect2(cx - s * 0.5, top - up * 1.9, s, s), t.get("dry", false), _faint(t))
	if t.get("new", false):
		daisy(_lap, Vector2(cx + 30.0, top + 8.0))


func _draw_name(t: Dictionary, cx: float, top: float, high: float, _up: float) -> void:
	var line := top + high + 13.0 * Paper.text
	_lap.draw_string(_bold, Vector2(cx - each() * 0.5, line), short(t.name), HORIZONTAL_ALIGNMENT_CENTER, each(), _fit(_bold, short(t.name), 16), Color(CREAM, lerpf(0.6, 1.0, _faint(t))))


func _draw_about(t: Dictionary, cx: float, top: float, high: float, _up: float) -> void:
	var line := top + high + 30.0 * Paper.text
	if t.has("cost"):
		Tray.cost(_lap, _small, Vector2(cx, line - 4.5 * Paper.text), each() - 11.0, t.cost, stuff, purse_of)
		return
	var lines := [t.under]
	var size_ := _fit(_small, t.under, 13)
	if _small.get_string_size(t.under, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > each() - 1.0:  # Three kinds of things take two lines.
		for between: String in [", ", " + "]:
			var cut: int = t.under.rfind(between)
			if cut > 0:
				lines = [t.under.left(cut + between.length()).strip_edges(), t.under.substr(cut + between.length())]
				size_ = mini(_fit(_small, lines[0], 13), _fit(_small, lines[1], 13))
				break
	for i in lines.size():
		_lap.draw_string(_small, Vector2(cx - each() * 0.5, line + i * (size_ + 1)), lines[i], HORIZONTAL_ALIGNMENT_CENTER, each(), size_, SOFT)


## A small daisy pinned to whatever has only just been learnt.
static func daisy(on: CanvasItem, at: Vector2) -> void:
	for i in 7:
		var a := i * TAU / 7.0 + 0.3
		on.draw_circle(at + Vector2(cos(a), sin(a)) * 6.0, 4.2, CREAM)
	on.draw_circle(at, 4.4, Color("f0b03e"))
