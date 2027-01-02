class_name HoldMenu
extends Control
## What lies over a thing in the satchel while it is held, and stays when it is let go: put it out, give it, read about it,
## throw it away. The rest of the tray is dimmed. Nothing has happened until a button is chosen. A finger that moves while it
## still holds carries the thing off, as before there was any of this, and a touch anywhere else puts the menu away.
## Throwing away asks how many of a stack on a slider, and asks again for what somebody may be sorry about
## (core/letting_go.gd). play/satchel.gd opens it and hands it the touches.

const ROLL := 8.0  ## Points a finger may move before it means something else.
const APART := 82.0  ## From one button to the next.

var game: Node
var key := ""  ## The thing it is about, or "" while it is away.
var state := ""  ## "menu", "many" or "ask".
var n := 1
var of := 1
var tokens := []  ## [{kind, says, faint, at, press}]
var _holds := false  ## The finger that opened it is still down.
var _finger := -1
var _on := -1  ## The button under it, or
var _slides := false  ## the slider.
var _out := 0.0


func _init(main: Node) -> void:
	game = main
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func is_on() -> bool:
	return key != ""


func thing() -> Dictionary:
	for t: Dictionary in game.hud.cloth.things:
		if Satchel._key(t) == key:
			return t
	return {}


func _at() -> int:
	return game.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return Satchel._key(t) == key)


## Whether there is a menu for this. Things to make are carried off at once, as ever.
func has_for(t: Dictionary) -> bool:
	return game.satchel.mode == "" and not game.satchel.planting and not game.together.away.on() and game.sim.seen("made") and (LettingGo.refuses(game.sim, t) != "no" or t.kind in ["potted", "stored"])


func open(t: Dictionary, finger: int) -> void:
	key = Satchel._key(t)
	_finger = finger
	_holds = finger >= 0
	_on = -1
	_out = 0.0
	n = 1
	_lay("menu")
	if finger >= 0:
		game.sim.mark_seen("held_satchel")
		game.buzz(0.2)
		game.sound.effect("tap", 1.2, 0.5)


func close() -> void:
	key = ""
	state = ""
	tokens = []
	_finger = -1
	_slides = false
	_on = -1


func _lay(what: String) -> void:
	state = what
	tokens = []
	var t := thing()
	if what == "menu":
		var does: Dictionary = game.satchel._what_to_do(t)
		if t.kind != "gift" and not does.is_empty() and not does.get("short", false):
			_add({"stored": "put", "keepsake": "put", "seed": "plant", "potted": "plant", "dish": "eat", "material": "craft"}.get(t.kind, "put"), does.says)
		if game.satchel.giving.can_give(t):
			_add("present", game.words.throw.give)
		if game.satchel._has_details(t):
			_add("about", game.words.satchel.details)
		_add("throw", game.words.throw.throw, LettingGo.refuses(game.sim, t) != "")
	elif what == "ask":
		_add("keep", game.words.throw.keep)
		_add("throw", game.words.throw.throw)


func _add(kind: String, says: String, faint := false) -> void:
	tokens.append({"kind": kind, "says": says, "faint": faint, "at": Vector2.ZERO, "press": 0.0})


## Throw away was chosen, here or on its card.
func throw(t: Dictionary) -> void:
	key = Satchel._key(t)
	_out = maxf(_out, 0.01)
	var why := LettingGo.refuses(game.sim, t)
	if why != "":
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(Friends.say(why), 6.0)
		if state == "":
			close()
		return
	of = LettingGo.most(game.sim, t)
	n = 1
	if of > 1:
		_lay("many")
		if t.kind == "material" and not game.sim.ashore and not Carry.place(game.sim).is_empty():  # Most of it isn't in here at all.
			game.hud.say(game.words.throw.whole, 6.0)
	else:
		_sure()


func _sure() -> void:
	var why := LettingGo.asks(game.sim, thing(), n)
	if why == "" or state == "ask":
		var t := thing()
		var many := n
		close()
		game.satchel.give_up(t, many)
		return
	_lay("ask")
	game.hud.say(game.words.throw[why], 12.0)


# --- Touches ------------------------------------------------------------------------------------------------------


func touch(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if _finger >= 0 and _holds and event.index != _finger:
			return
		_holds = false
		_finger = event.index
		_on = _token_at(event.position)
		_slides = state == "many" and _bar().grow(8.0).has_point(event.position) and not _go().has_point(event.position)
		if _slides:
			_slide(event.position.x)
		elif _on < 0 and not (state == "many" and _go().has_point(event.position)):
			_finger = -1
			close()
			game.hud.hush()
			game.satchel.spend_finger()
		return
	if event.index != _finger:
		return
	if event is InputEventScreenDrag:
		if _holds:
			if event.position.distance_to(game.satchel._from) > ROLL:
				var t := thing()
				close()
				game.satchel.carry_off(t)
		elif _slides:
			_slide(event.position.x)
		elif _on >= 0 and _token_at(event.position) != _on:
			_on = -1
		return
	_finger = -1
	if _holds:  # Let go where it lay. Now the buttons can be touched.
		_holds = false
	elif _slides:
		_slides = false
	elif state == "many" and _go().has_point(event.position):
		_sure()
	elif _on >= 0 and _token_at(event.position) == _on:
		var kind: String = tokens[_on].kind
		_on = -1
		_do(kind)
	_on = -1


func _do(kind: String) -> void:
	var t := thing()
	if t.is_empty():
		close()
		return
	if kind != "throw":
		game.sound.effect("tap", 1.1, 0.6)
	match kind:
		"throw":
			if state == "ask":
				_sure()
			else:
				throw(t)
		"keep":
			close()
			game.hud.hush()
		"present":
			close()
			game.satchel.giving.open_thing(t)
		"about":
			close()
			game.satchel.choose(key_of(t))
			game.satchel._open_details(t)
		_:
			close()
			game.satchel.choose(key_of(t))
			game.satchel._do()


static func key_of(t: Dictionary) -> String:
	return Satchel._key(t)


func _slide(x: float) -> void:
	var line := _line()
	var was := n
	n = AmountBar.pick(x, line, 1, of)
	if n != was:
		game.sound.effect("tap", 1.0 + 0.3 * AmountBar.share(n, 1, of), 0.25)


# --- Where it all lies --------------------------------------------------------------------------------------------


func _token_at(p: Vector2) -> int:
	for i in tokens.size():
		if Rect2(tokens[i].at - Vector2(36, 32), Vector2(72, 84)).has_point(p):
			return i
	return -1


func _middle() -> Vector2:
	return game.hud.cloth.middle_of(maxi(0, _at()))


func _high() -> float:
	return maxf(_middle().y - 100.0, game.hud.cloth.position.y + 40.0)


func _place() -> void:
	if tokens.is_empty():
		return
	var wide: float = game.hud.cloth.size.x
	var gap := APART * maxf(1.0, Paper.text)
	if tokens.size() > 1:
		gap = minf(gap, (wide - 100.0) / (tokens.size() - 1))
	var all := gap * (tokens.size() - 1)
	var x := clampf(_middle().x - all * 0.5, 50.0, wide - 50.0 - all)
	for i in tokens.size():
		tokens[i].at = Vector2(x + gap * i, _high())


func _bar() -> Rect2:
	return Rect2(12, _high() - 20.0, game.hud.cloth.size.x - 24.0, 64.0)


func _says() -> String:
	return game.words.throw.many % n


func _go() -> Rect2:
	var bold := Paper.font("Alegreya", 700)
	var wide := bold.get_string_size(game.words.throw.many % of, HORIZONTAL_ALIGNMENT_LEFT, -1, _points()).x + 28.0
	var bar := _bar()
	return Rect2(bar.end.x - wide - 9.0, bar.position.y + 9.0, wide, 46.0)


func _points() -> int:
	return mini(Paper.pt(18), 22)


## The two ends of the slider, from left to right.
func _line() -> Vector2:
	return AmountBar.line_in(_bar().position.x, _go().position.x, of)


func _process(dt: float) -> void:
	if not is_on():
		if visible:
			visible = false
		return
	var cloth: Cloth = game.hud.cloth
	if not cloth.open or _at() < 0 or game.hud.is_open():
		close()
		return
	visible = true
	_out = 1.0 if game.view.still else move_toward(_out, 1.0, dt * 7.0)
	_place()
	for i in tokens.size():
		tokens[i].press = move_toward(tokens[i].press, 1.0 if i == _on else 0.0, dt * 9.0)
	queue_redraw()


func _draw() -> void:
	var at := _at()
	if at < 0:
		return
	var cloth: Cloth = game.hud.cloth
	var t: Dictionary = cloth.things[at]
	var dim := StyleBoxFlat.new()
	dim.bg_color = Color(Color("12333d"), 0.88 * _out)
	dim.corner_radius_top_left = Tray.CORNER
	dim.corner_radius_top_right = Tray.CORNER
	draw_style_box(dim, Rect2(cloth.position + Vector2(2, 3), cloth.size + Vector2(-4, 20)))
	var middle := cloth.middle_of(at)
	var bold := Paper.font("Alegreya", 700)
	var each := Cloth.each()
	var side := Cloth.LOW if cloth.spread else Cloth.PICTURE
	Tray.well(self, Rect2(middle.x - each * 0.5, middle.y - side * 0.5 - 7.0, each, side + 12.0 + 36.0 * Paper.text), true, false, _out)
	if t.picture:
		draw_texture_rect(t.picture, Rect2(middle - Vector2.ONE * (side * 0.5 + 3.0), Vector2.ONE * (side + 6.0)), false, Color(1, 1, 1, _out))
	var called := Cloth.short(t.name)
	draw_string(bold, Vector2(middle.x - each * 0.5, middle.y + side * 0.5 + 13.0 * Paper.text), called, HORIZONTAL_ALIGNMENT_CENTER, each, cloth._fit(bold, called, 16), Color(Cloth.CREAM, _out))
	var small := Paper.font("Nunito", 750)
	draw_string(small, Vector2(middle.x - each * 0.5, middle.y + side * 0.5 + 30.0 * Paper.text), t.under, HORIZONTAL_ALIGNMENT_CENTER, each, cloth._fit(small, t.under, 13), Color(Cloth.SOFT, _out))
	if state == "many":
		_draw_many(bold)
	for token: Dictionary in tokens:
		game.arrange.draw_for(self, [token], [], _out * (0.5 if token.faint else 1.0))


func _draw_many(bold: Font) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Tray.TOP, _out)
	box.border_color = Color(Tray.RIM, _out)
	box.set_border_width_all(2)
	box.set_corner_radius_all(20)
	draw_style_box(box, _bar())
	var go := _go()
	Tray.well(self, go, true, false, _out)
	var points := _points()
	draw_string(bold, Vector2(go.position.x, go.get_center().y + points * 0.33), _says(), HORIZONTAL_ALIGNMENT_CENTER, go.size.x, points, Color(Cloth.CREAM, _out))
	AmountBar.draw(self, bold, _line(), _bar().get_center().y, n, 1, of)
