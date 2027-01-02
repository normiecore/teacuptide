class_name YardPage
extends Control
## What a machine is given, or the shelves of the storehouse from close by. It lies over the whole screen while somebody
## stands there. The rules are in core/refine.gd, and play/home/yard.gd opens it.
##
## A machine has a tray: what goes in, what comes of it, and less and more on either side. Then the button that starts it.
## While it is working the same button has everything back.
## The shelves have none. Whatever lies there is touched where it lies, and what is said of it stands low on the screen, out
## of the way. Under that is how much more goes in, then a larger pack and the machine that comes after those already there.
## The first touch on one of those says what it is and takes, and the second makes it.

signal done
signal go(times: int)
signal back
signal no_more  ## More was asked for than it can be filled with.
signal swap  ## To the other thing that it takes.
signal make(id: String)
signal make_pack
signal take(kind: String, n: int)  ## So much of it is to come along.

const CREAM := Tray.RIM
const LACKS := Tray.LACKS
const SLIP := 12.0
const SWAP := 44.0  ## How high the button is that changes what goes in.

var id := ""  ## The machine, or the storehouse.
var said := {}  ## The lines in data/home/yard.json.
var counts := {}  ## What there is of every material.
var picture := Callable()  ## A material or a thing to its picture.
var help := ""
var closing := false
# A machine.
var times := 1
var could := 0
var of := ""  ## What goes in instead of the usual, or "".
var other := ""  ## What could go in instead of that, or "". It has a button of its own.
var inside := 0  ## Times over it is filled already.
# The storehouse.
var kinds := []
var about := Callable()  ## A material to what is said of it.
var chosen := ""
var pile_at := Callable()  ## Which material lies under a point on the screen, or "". 
var is_on := Callable()  ## Whether a point on the screen is on the shelves. A touch beside a pile isn't meant to close them.
var place_of := Callable()  ## A material to where it lies on the screen, or INF.
var full := {}  ## How full it is, for Tray.gauge: part and says. Nothing for the pile, which holds any amount.
var next := {}  ## {id, name, line, known} of what comes after, or nothing.
var pack := {}  ## {id, name, line, can} of something larger to carry things in (core/carry.gd), or nothing. With `now` the first touch does it.
var packs := Callable()  ## Whether a material can be chosen to come along, or nothing where nothing can.
var along := {}  ## What is in the satchel of every material.
var sack := {}  ## How full that is, for Tray.gauge, with the next size there is.
var took := false  ## Something was chosen here.
var _asked := false  ## It has been touched and has said what it is and takes. The next touch makes it.

var _down := false
var _from := Vector2.ZERO
var _slid := 0.0
var _on := ""
var _shown := 0.0
var _safe := Vector2.ZERO
var _font := Paper.font("Alegreya", 700)


func _init(for_id: String, words: Dictionary, safe: Vector2) -> void:
	id = for_id
	said = words
	_safe = safe
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func is_machine() -> bool:
	return Refine.is_machine(id)


## "a plank", "4 planks".
static func amount(words: Dictionary, material: String, n: int) -> String:
	return words.get("one_" + material, "") if n == 1 and words.has("one_" + material) else (words["many_" + material] as String).format({"n": n})


# --- Where things are ---------------------------------------------------------------------------------------------


func _grown() -> float:
	return maxf(1.0, Paper.text)


## Whether this is the shelves themselves, with no tray over them.
func is_open_shelf() -> bool:
	return pile_at.is_valid()


## Whether the slider for how much comes along is there, in place of what could be made.
func is_packing() -> bool:
	return is_open_shelf() and chosen != "" and packs.is_valid() and packs.call(chosen) and int(counts.get(chosen, 0)) > 0


func slider_box() -> Rect2:
	return low_box() if is_packing() else Rect2()


func _slider() -> Vector2:
	return AmountBar.line_in(slider_box().position.x, slider_box().end.x, int(counts.get(chosen, 0)))


## The button of a machine, or what comes after in the storehouse. With a pack to be made as well, each has half.
func button_box() -> Rect2:
	var low := low_box()
	return Rect2() if is_packing() else low if pack.is_empty() else Rect2(low.position.x + low.size.x * 0.5 + 3.0, low.position.y, low.size.x * 0.5 - 3.0, low.size.y) if not next.is_empty() else Rect2()


func pack_box() -> Rect2:
	var low := low_box()
	return Rect2() if pack.is_empty() or is_packing() else low if next.is_empty() else Rect2(low.position, Vector2(low.size.x * 0.5 - 3.0, low.size.y))


## The lowest thing on the tray, or beside the button that closes the shelves.
func low_box() -> Rect2:
	if is_open_shelf():
		var tall := maxf(Tray.CLOSER * 2.0, 50.0 * _grown())
		var wide := size.x - Tray.PAD * 2.0 - Tray.CLOSER * 2.0 - 8.0
		return Rect2(size.x - Tray.PAD - wide if Tray.left else Tray.PAD, size.y - _safe.y - 10.0 - tall, wide, tall if is_packing() or not next.is_empty() or not pack.is_empty() else 0.0)
	var high := 54.0 * _grown()
	return Rect2(Tray.PAD, size.y - _safe.y - 12.0 - high, size.x - Tray.PAD * 2.0, high)


## The button to the other thing that goes in, between those two.
func swap_box() -> Rect2:
	if not is_machine() or other == "" or inside > 0:
		return Rect2()
	var wide := minf(190.0 * _grown(), size.x - Tray.PAD * 2.0)
	return Rect2(size.x * 0.5 - wide * 0.5, low_box().position.y - 10.0 - SWAP, wide, SWAP)


func row_box() -> Rect2:
	var high := 86.0 * _grown()
	return Rect2(Tray.PAD, low_box().position.y - 10.0 - high - (SWAP + 8.0 if swap_box().size.y > 0.0 else 0.0), size.x - Tray.PAD * 2.0, high)


func _cell() -> float:
	return 48.0 + 10.0 * _grown()


func less_box() -> Rect2:
	return Rect2(row_box().position + Vector2(0, (row_box().size.y - 60.0) * 0.5), Vector2(56, 60))


func more_box() -> Rect2:
	return Rect2(Vector2(row_box().end.x - 56.0, less_box().position.y), Vector2(56, 60))


## Where one of `kinds` lies on a tray that has them (play/stage_page.gd).
func cell_box(_i: int) -> Rect2:
	return Rect2()


func tray_top() -> float:
	return row_box().position.y - Tray.LIP - 6.0


func closer() -> Vector2:
	if is_open_shelf():
		return Vector2(Tray.closer_at(size.x, 0.0).x, size.y - _safe.y - 10.0 - maxf(Tray.CLOSER * 2.0, 50.0 * _grown()) * 0.5)
	return Tray.closer_at(size.x, tray_top())


# --- Touch --------------------------------------------------------------------------------------------------------


## Only the mouse that Godot makes out of the first finger: a touch arrives both ways.
func _gui_input(event: InputEvent) -> void:
	if closing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = true
			_from = event.position
			_slid = 0.0
			_on = _at(event.position)
			if _on == "slider":
				_slide(event.position.x)
		elif event.canceled:
			_down = false
		elif _down:
			_down = false
			if _slid < SLIP:
				_do(_on)
	elif event is InputEventMouseMotion and _down:
		_slid = maxf(_slid, event.position.distance_to(_from))
		if _on == "slider":
			_slide(event.position.x)
			return
		var way: Vector2 = event.position - _from
		if not is_open_shelf() and _from.y > tray_top() and way.y > Tray.PULLED and way.y > absf(way.x):
			_down = false
			done.emit()


func _slide(x: float) -> void:
	took = true
	take.emit(chosen, AmountBar.pick(x, _slider(), 0, int(counts.get(chosen, 0))))


func _at(at: Vector2) -> String:
	if at.distance_to(closer()) < Tray.CLOSER + 6.0:
		return "away"
	if not is_open_shelf() and at.y < tray_top():
		return "away"
	if is_packing() and slider_box().grow(6.0).has_point(at):
		return "slider"
	if pack_box().size.y > 0.0 and pack_box().has_point(at):
		return "pack"
	if button_box().size.y > 0.0 and button_box().grow(4).has_point(at):
		return "button"
	if is_machine():
		if inside > 0:
			return ""
		if swap_box().size.y > 0.0 and swap_box().has_point(at):
			return "swap"
		return "less" if less_box().grow(8).has_point(at) else "more" if more_box().grow(8).has_point(at) else ""
	if is_open_shelf():
		var under: String = pile_at.call(at)
		return "kind:" + under if under != "" else "" if is_on.call(at) or at.y > low_box().position.y - 60.0 else "away"
	for i in kinds.size():
		if cell_box(i).grow(2.5).has_point(at):
			return "kind:" + kinds[i]
	return ""


func _do(what: String) -> void:
	var asked := _asked
	_asked = what == "pack"
	match what:
		"pack":
			if pack.get("now", false) or asked and pack.can:
				make_pack.emit()
			else:
				chosen = ""
				help = pack.line
		"away": done.emit()
		"slider": pass
		"swap": swap.emit()
		"less": times = maxi(1, times - 1)
		"more":
			if times < could:
				times += 1
			else:
				no_more.emit()
		"button":
			if not is_machine():
				if next.get("known", false):
					make.emit(next.id)
				else:
					chosen = ""
					help = next.line
			elif inside > 0:
				back.emit()
			else:
				go.emit(times)
		_:
			if what.begins_with("kind:"):
				chosen = what.trim_prefix("kind:")
				help = about.call(chosen)


func _process(dt: float) -> void:
	_shown = move_toward(_shown, float(not closing), dt * 4.0)
	modulate.a = _shown
	queue_redraw()


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw() -> void:
	if is_open_shelf():
		_draw_open_shelf()
		return
	Tray.lay(self, Rect2(0, tray_top(), size.x, size.y - tray_top()))
	if is_machine():
		_draw_machine()
	else:
		_draw_shelves()
	Glyphs.closer(self, closer(), "down", _down and _on == "away" and _from.y > tray_top() - 60.0)
	_say(tray_top() - 14.0, size.x - 40.0 - Tray.CLOSER * 2.0 - 10.0, 20.0 if not Tray.left else 30.0 + Tray.CLOSER * 2.0)


## The words that go with it, their last line ending at `foot`.
func _say(foot: float, wide: float, left: float) -> void:
	if help == "":
		return
	var points := Paper.pt(20)
	var high := _font.get_multiline_string_size(help, HORIZONTAL_ALIGNMENT_CENTER, wide, points).y
	var from := Vector2(left, foot - high + _font.get_ascent(points))
	draw_multiline_string_outline(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, 7, Color(Potting.NIGHT, 0.8))
	draw_multiline_string(_font, from, help, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, CREAM)


## Where the words end, over the gauge and the buttons.
func words_foot() -> float:
	return low_box().position.y - 10.0 - (Tray.gauge_high() + 10.0 if not _bar().is_empty() else 0.0)


## The satchel while something is being packed, and the shelves otherwise.
func _bar() -> Dictionary:
	return sack if is_packing() else full


func _draw_open_shelf() -> void:
	Glyphs.closer(self, closer(), "down", _down and _on == "away" and _from.distance_to(closer()) < Tray.CLOSER + 6.0)
	if not pack.is_empty():
		var makes: bool = _asked and pack.can
		_offer(pack_box(), pack.id, said.pack_make if makes else pack.name, true, pack.can and (_asked or pack.get("now", false)), "pack")
	if not next.is_empty():
		_offer(button_box(), next.id, said.next.format({"name": next.name}), next.known, next.known, "button")
	if is_packing():
		Tray.well(self, slider_box(), false)
		AmountBar.draw(self, _font, _slider(), slider_box().get_center().y, int(along.get(chosen, 0)), 0, int(counts.get(chosen, 0)))
	var bar := _bar()
	if not bar.is_empty():
		var box := Rect2(Tray.PAD - 4.0, low_box().position.y - 14.0 - Tray.gauge_high(), size.x - Tray.PAD * 2.0 + 8.0, Tray.gauge_high() + 8.0)
		Tray.well(self, box, false, true)
		Tray.gauge(self, _font, box.position + Vector2(8.0, 5.0), box.size.x - 16.0, bar.part, bar.says, bar.get("then", ""))
	_say(words_foot(), size.x - 40.0, 20.0)
	var at: Vector2 = place_of.call(chosen) if chosen != "" else Vector2.INF
	if at != Vector2.INF:
		var many := str(int(counts.get(chosen, 0))) if int(along.get(chosen, 0)) < 1 or not is_packing() else (said.yours as String).format({"n": int(along[chosen]), "have": int(counts.get(chosen, 0))})
		var points := Paper.pt(18)
		var wide := maxf(30.0 * _grown(), _font.get_string_size(many, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + 18.0)
		var tag := Rect2(at - Vector2(wide * 0.5, 34.0 + 15.0 * _grown()), Vector2(wide, 30.0 * _grown()))
		Tray.well(self, tag, true)
		_middle(many, tag, 18, CREAM)


func _draw_machine() -> void:
	var one: Dictionary = Refine.MACHINES[id]
	var n := inside if inside > 0 else times
	var box := row_box()
	var middle := box.get_center()
	var apart := minf(76.0, box.size.x * 0.5 - 56.0 - 44.0)
	var takes := Refine.way(id, of)
	var goes_in := n * int(takes.takes)
	var there := int(counts.get(takes.from, 0))
	var enough := inside > 0 or there >= goes_in
	_stuff(takes.from, middle - Vector2(apart, 0), str(goes_in) if inside > 0 else (said.yours as String).format({"n": goes_in, "have": there}) if enough else "%d of %d" % [there, goes_in], enough)
	_stuff(one.to, middle + Vector2(apart, 0), str(n * int(one.gives)), true)
	var tip := middle + Vector2(13, -9)
	draw_line(tip - Vector2(26, 0), tip, CREAM, 3.0, true)
	draw_polyline([tip - Vector2(9, 8), tip, tip - Vector2(9, -8)], CREAM, 3.0, true)
	if inside == 0:
		_sign(less_box(), false, times > 1, "less")
		_sign(more_box(), true, times < could, "more")
	if swap_box().size.y > 0.0:
		Tray.well(self, swap_box(), false, _down and _on == "swap")
		_middle(said["swap_" + other], swap_box(), 17, CREAM)
	var lit := inside > 0 or enough
	Tray.well(self, button_box(), lit, _down and _on == "button")
	var text: String = said.take_back if inside > 0 else said["go_" + one.to].format({"what": amount(said, one.to, n * int(one.gives))}) if enough else said.needs.format({"n": goes_in - there})
	_middle(text, button_box(), 21, CREAM if lit else LACKS)


func _stuff(material: String, at: Vector2, words: String, enough: bool) -> void:
	var side := 66.0 * _grown()
	var shown: Texture2D = picture.call(material)
	if shown:
		var tall := side * Tray.size_of(material)
		draw_texture_rect(shown, Rect2(at - Vector2(tall * 0.5, tall * 0.5 + 11.0), Vector2.ONE * tall), false)
	var under := Rect2(at.x - 50.0, at.y + side * 0.5 - 15.0, 100.0, 24.0)
	_middle(words, under, 18, CREAM if enough else LACKS)
	if not enough:
		draw_line(Vector2(at.x - 24.0, under.end.y - 1.0), Vector2(at.x + 24.0, under.end.y - 1.0), LACKS, 1.6)


func _sign(box: Rect2, plus: bool, can: bool, what: String) -> void:
	Tray.well(self, box, false, can and _down and _on == what, 1.0 if can else 0.45)
	var ink := Color(CREAM, 1.0 if can else 0.35)
	var at := box.get_center()
	draw_line(at - Vector2(9, 0), at + Vector2(9, 0), ink, 3.0, true)
	if plus:
		draw_line(at - Vector2(0, 9), at + Vector2(0, 9), ink, 3.0, true)


## What a page laid out like this one has on its tray (play/stage_page.gd).
func _draw_shelves() -> void:
	pass


## A picture and what it is called. The line about it is said over the buttons once it is touched, where there is room.
func _offer(box: Rect2, of: String, title: String, known: bool, lit: bool, what: String) -> void:
	Tray.well(self, box, lit, _down and _on == what)
	var side := minf(box.size.y - 8.0, 46.0)
	var shown: Texture2D = picture.call(of)
	if shown:  # Only a sketch of it, until it can be made.
		draw_texture_rect(shown, Rect2(Vector2(box.position.x + 5.0, box.get_center().y - side * 0.5), Vector2.ONE * side), false, Color.WHITE if known else Color(0.30, 0.52, 0.58, 0.75))
	var left := box.position.x + side + 9.0
	var wide := box.end.x - 7.0 - left
	var large := Paper.pt(16)
	while large > Paper.LEAST and _font.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, wide, large).y > box.size.y - 6.0:
		large -= 1
	var high := _font.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, wide, large).y
	draw_multiline_string(_font, Vector2(left, box.get_center().y - high * 0.5 + _font.get_ascent(large)), title, HORIZONTAL_ALIGNMENT_LEFT, wide, large, -1, CREAM)


func _middle(text: String, box: Rect2, large: int, color: Color) -> void:
	var points := Paper.pt(large)
	while points > Paper.LEAST and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box.size.x - 6.0:
		points -= 1
	draw_string(_font, Vector2(box.position.x, box.get_center().y + points * 0.32), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
