class_name RadioPages
extends Node
## What there is to see and touch of the radio (friends/radio.gd): the friends on it, the page of one of them, a call, and
## somebody ringing. While a call goes on or somebody rings and no page is open, a round button lies where the speech
## button does on a visit.

const SEEN := 3  ## Lines of a call over the one that is being written. The world stays in view.
const TALLEST := 0.30  ## Of the screen, for the lines on a page. More of them slide.
const ROW := 44.0
const LIT := Color("ffd27a")

var radio: Radio
var _sheet: Control
var _shows := ""  ## "list", "friend", "call" or "ring" while that is `_sheet`.
var _pal := {}  ## Whose page it is.
var _ring := ""  ## Who is ringing on it.
var _area: VBoxContainer  ## The lines on it. They change under the writing hand, and the rest stays.
var _note: Label
var _said := ""  ## What the friend's page has just said, such as that a line is left. It stays when the friends are looked at again meanwhile.
var _field: LineEdit
var _draft := ""
var _button := Control.new()
var _told_goes_on := false
var _asks_over := {}  ## A friend who asks me over, once no other page is open.
var game: Node:
	get: return radio.game
var hud: Hud:
	get: return radio.game.hud


func _init(of: Radio) -> void:
	radio = of


func build() -> void:
	_button.size = Vector2.ONE * Together.BUTTON
	_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button.modulate.a = 0.0
	_button.draw.connect(_draw_button)
	game.hud.add_over(_button)


func words(what: String, fill := {}) -> String:
	return radio.words(what, fill)


func is_up(what := "") -> bool:
	return is_instance_valid(_sheet) and _sheet == hud._sheet and (what == "" or what == _shows)


func is_with(pal: Dictionary) -> bool:
	return is_up("friend") and is_same(pal, _pal)


## On the page of a call with nothing begun, so that something else may be asked there.
func is_idle() -> bool:
	return is_up("call") and is_instance_valid(_field) and _field.text == ""


func _lay(what: String, parts: Array, writes := false) -> void:
	hud.open_parts(parts, _shut)
	_sheet = hud._sheet
	_shows = what
	if writes:
		_sheet.set_meta("naming", true)  # Nobody's errand shuts it.


func _shut() -> void:
	var was := _shows
	_put_keyboard_away()
	hud.close()
	if was == "call" and radio.is_on_call() and not _told_goes_on:
		_told_goes_on = true
		hud.say(words("goes_on"), 4.0)


func _put_keyboard_away() -> void:
	if is_instance_valid(_field) and _field.has_focus():
		_field.release_focus()
		DisplayServer.virtual_keyboard_hide()


# --- Turning it on ------------------------------------------------------------------------------------------------


## Whether the player may use it. If not, they are told or asked, and `then` follows a yes.
func _may(then: Callable) -> bool:
	if radio.is_turned_on():
		return true
	if radio.is_allowed():
		hud.open_note(words("about"), [[words("turn_on"), radio.together.chat.with_rules.bind(func() -> void:
			hud.close()
			radio.turn_on()
			radio.together.neighbours.bells.ask_radio(then))], ["Not now", hud.close]])
	else:
		if Sixteen.may():
			radio.together.door.ask_again()
		hud.open_choice(words("not_allowed" if radio.together.door.may_know() else "no_sign_in"), [["Close", hud.close]])
	return false


## The radio itself has been touched, or its name on the Friends page.
func open() -> void:
	if not Sixteen.may():
		radio.together.sixteen.open_page(open)
		return
	if radio.is_on_call() or not radio.calling.is_empty():
		open_call()
		return
	if not radio.ringing.is_empty():
		open_ring(radio.ringing.keys()[0])
		return
	var near: Neighbours = radio.together.neighbours
	if not near.is_open() or Visits.friends(game.sim).is_empty():
		hud.open_choice(words("no_friends"), [["Add a friend", near.open_page], ["Close", hud.close]])
		return
	if not _may(open):
		return
	near.look_soon()
	var now: float = game.clock.now()
	var pals := Visits.in_order(game.sim, now).filter(func(p: Dictionary) -> bool: return not p.has("wait"))
	var first := pals.filter(func(p: Dictionary) -> bool: return not radio.unread(p).is_empty())
	pals = first + pals.filter(func(p: Dictionary) -> bool: return p not in first)
	var rows := pals.map(func(p: Dictionary) -> Dictionary:
		return near._row(radio.called(p), _how_is(p), p, open_friend.bind(p), p in first))
	var title := hud._line(words("name"), 21)
	_lay("list", [title, FriendList.new(rows, hud._root.get_viewport_rect().size.y), hud._side_by_side([hud._answer(words("turn_off"), _turn_off, 18), hud._answer(radio.together.chat.words("see_rules"), radio.together.chat.open_rules, 18), hud._answer("Close", hud.close, 18)], 3)])


func _how_is(pal: Dictionary) -> String:
	if not radio.unread(pal).is_empty():
		return words("row_left")
	if is_same(pal.get("mute"), true):
		return words("row_mute")
	return radio.together.neighbours._how_is(pal, game.clock.now())


func _turn_off() -> void:
	hud.open_choice(words("ask_off"), [[words("turn_off"), func() -> void:
		game.sim.state.friends.airs = false
		RadioLines.take_words_back(game.sim)
		game.sim.dirty = true
		game.save()
		radio.together.neighbours.soon(1.0)
		hud.close()
		hud.say(words("is_off"), 4.0)], ["Back", open]])


# --- One friend ---------------------------------------------------------------------------------------------------


func open_friend(pal: Dictionary) -> void:
	if radio.is_on_call() or not radio.calling.is_empty():
		open_call()
		return
	if not Visits.knows(game.sim, pal):
		open()
		return
	if not _may(open_friend.bind(pal)):
		return
	_pal = pal
	_said = ""
	_area = VBoxContainer.new()
	_note = hud._line("", 17, Hud.THREAD)
	var parts := [hud._line(radio.together._start_name(radio.called(pal)), 21), _area, _note]
	if is_same(pal.get("mute"), true):
		parts.append(hud._answer(words("reads_again", {"name": radio.called(pal)}), func() -> void:
			radio.set_mute(pal, false)
			open_friend(pal), 19))
	else:
		if RadioLines.can_leave(pal):
			parts.append(_writing(words("leave"), _leave))
		if pal.get("key", "") != "":
			parts.append(hud._answer(words("call"), _call.bind(pal)))
	parts.append(hud._side_by_side([hud._answer("Back", open, 18), hud._answer("Close", hud.close, 18)], 2))
	_lay("friend", parts, true)
	look_again()


func _writing(does: String, do: Callable) -> Control:
	radio.together.door.about_to_write()
	_field = Chat.new_field(words("hint"), _draft)
	_field.text_changed.connect(func(t: String) -> void: _draft = t)
	_field.text_submitted.connect(func(_t: String) -> void: do.call())
	var b := hud._answer(does, do, 19)
	b.custom_minimum_size = Vector2(maxf(Chat.SMALL, _wide(does, 19)), Chat.HIGH)
	b.size_flags_horizontal = Control.SIZE_FILL
	return Paper.row([_field, b], 7)


static func _wide(text: String, size: int) -> float:
	return Paper.font("Alegreya", 700).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(size)).x + 22.0


func _leave() -> void:
	var pal := _pal
	var why := await radio.leave(pal, _field.text)
	if why == "":
		_draft = ""
		if is_with(pal):
			open_friend(pal)
			look_again(words("left", {"name": radio.called(pal)}))
	elif why != "nothing" and is_with(pal):
		look_again(radio.together.chat.words("unfit") if why == "unfit" else words("not_now"))


func _call(pal: Dictionary) -> void:
	var why := radio.why_not()
	if why != "":
		look_again(words(why))
		return
	_draft = ""
	radio.call_friend(pal)


## The lines as they are now. `says` stands under them, or else what the player may want to know.
func look_again(says := "") -> void:
	if not is_up() or _shows not in ["friend", "call"]:
		return
	for old in _area.get_children():
		_area.remove_child(old)
		old.queue_free()
	var rows := []
	var first := 0  ## Which of them to begin with. On a call, the newest.
	if _shows == "call":
		rows = radio.lines.slice(-SEEN).map(func(l: Dictionary) -> Control: return _line_of(l.name, l.text, l) if l.id != "me" else _my_line(words("mine", {"text": l.text})))
		first = rows.size()
		_note.text = says if says != "" else _how_call()
	else:
		var name := radio.called(_pal)
		for l: Dictionary in _pal.get("lines", []):
			var text: String = radio.mine.get(int(l.n), "")
			var row := _my_line(words("mine", {"text": text}) if text != "" else words("mine_before", {"day": radio.together.neighbours._day(float(l.at_utc))}))
			var back := hud._answer(words("take_back"), func() -> void:
				radio.take_back(_pal, int(l.n))
				open_friend(_pal), 16)
			back.size_flags_horizontal = Control.SIZE_FILL
			back.custom_minimum_size = Vector2(_wide(words("take_back"), 16), ROW)
			rows.append(Paper.row([row, back], 7))
		for c: Dictionary in GivenCards.waiting(_pal):
			var row := _my_line(words("card_waits", {"day": radio.together.neighbours._day(float(c.at_utc))}))
			var back := hud._answer(words("take_back"), func() -> void:
				radio.cards.take_back(_pal, int(c.n))
				open_friend(_pal), 16)
			back.size_flags_horizontal = Control.SIZE_FILL
			back.custom_minimum_size = Vector2(_wide(words("take_back"), 16), ROW)
			rows.append(Paper.row([row, back], 7))
		first = rows.size()
		for l: Dictionary in radio.waiting.get(int(_pal.uid), []) if radio.is_turned_on() else []:
			rows.append(_line_of(name, l.text, {"id": "", "name": name, "text": l.text, "pal": _pal}))
		radio.mark_read(_pal)
		if says != "":
			_said = says
		_note.text = _said if _said != "" else _about_friend(name)
	for row: Control in rows:
		_area.add_child(row)
	_area.visible = not rows.is_empty()
	_note.visible = _note.text != ""
	hud._place_sheet.call_deferred()
	_keep_low(rows, first)


## Once it is known how many lines the words take, those that need more room slide: from `first` on, what a friend
## wrote, or else with the newest in view.
func _keep_low(rows: Array, first: int) -> void:
	var sheet := _sheet
	var area := _area
	await get_tree().process_frame
	var most := hud._root.get_viewport_rect().size.y * TALLEST
	if not is_instance_valid(sheet) or not is_up() or sheet != _sheet or area != _area or rows.any(func(r: Variant) -> bool: return not is_instance_valid(r) or r.get_parent() != area) or area.size.y <= most:
		return
	for row: Control in rows:
		area.remove_child(row)
	var slides := hud.many(rows, 1, most)
	area.add_child(slides)
	for b: Button in slides.find_children("*", "Button", true, false):
		b.mouse_filter = Control.MOUSE_FILTER_PASS
	hud._place_sheet()
	await get_tree().process_frame
	if is_instance_valid(slides):
		var last := int(slides.get_v_scroll_bar().max_value)
		var from: Control = rows[first] if first < rows.size() else null
		slides.scroll_vertical = last if from == null else mini(last, int(from.global_position.y - slides.global_position.y))


func _about_friend(name: String) -> String:
	if is_same(_pal.get("mute"), true):
		return words("is_mute", {"name": name})
	if not RadioLines.can_write(_pal):
		return words("cannot_leave", {"name": name})
	if not RadioLines.can_leave(_pal):
		return words("full_up", {"name": name})
	return words("which", {"name": name}) if _pal.get("key", "") != "" else ""


func _my_line(text: String) -> Label:
	var l := hud._line(text, 17, Hud.THREAD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


## A touch on what somebody wrote is for reporting it.
func _line_of(name: String, text: String, about: Dictionary) -> Button:
	var b := hud._answer("%s: %s" % [radio.together._start_name(name), text], _about_line.bind(about, _shows), 17)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.y = ROW
	return b


func _about_line(l: Dictionary, from: String) -> void:
	_put_keyboard_away()
	var chat: Chat = radio.together.chat
	var stop := func() -> void:
		if not l.pal.is_empty():
			radio.set_mute(l.pal, true)
		elif radio.party and radio.party.people.has(l.id):
			chat.set_unread(l.id, true)
		hud.say(words("stopped", {"name": l.name}), 5.0)
	var back := open_call if from == "call" else open_friend.bind(_pal)
	hud.open_choice(chat.words("report", {"name": l.name}), [["Write the email", func() -> void:
		Chat.mail_about(l.name, l.text)
		hud.close()
		stop.call()], [chat.words("stop", {"name": l.name}), func() -> void:
		hud.close()
		stop.call()], ["Back", back]])


# --- A call -------------------------------------------------------------------------------------------------------


func open_call() -> void:
	if radio.others().is_empty():
		_open_calling()
		return
	_area = VBoxContainer.new()
	_note = hud._line("", 17, Hud.THREAD)
	var under := []
	if not radio.can_come().is_empty():
		under.append(hud._answer(words("over"), radio.ask_over, 18))
	under.append(hud._answer(words("hang_up"), radio.hang_up, 18))
	_lay("call", [_note, _area, _writing(radio.together.chat.words("say"), _say), hud._side_by_side(under, under.size())], true)
	_sheet.set_meta("lifts", Chat.LIFTS)
	look_again()
	_field.grab_focus()
	_field.caret_column = _field.text.length()


func _how_call() -> String:
	return words("with", {"names": Friends.listed(radio.others().map(radio.name_of))})


func _say() -> void:
	var why := radio.write(_field.text)
	if why == "":
		_draft = ""
		_field.text = ""
	look_again("" if why in ["", "nothing"] else radio.together.chat.words("unfit") if why == "unfit" else words("nobody"))


func heard(line: Dictionary) -> void:
	if is_up("call"):
		look_again()
	else:
		hud.say(line.text, radio.together.company.reads_for(line.text), radio.together._start_name(line.name), true)  # Also to somebody who rests: they are waiting for it.


## While it rings somewhere. The player can put the page away and go on.
func _open_calling() -> void:
	if radio.calling.is_empty():
		return
	var pal := radio.calling
	_note = hud._line(_how_calling())
	_area = null
	var parts := [_note]
	if RadioLines.can_leave(pal):
		parts.append(hud._answer(words("instead"), func() -> void:
			radio.stop_calling()
			open_friend(pal)))
	parts.append(hud._answer(words("stop"), func() -> void:
		radio.stop_calling()
		hud.close()))
	_lay("calling", parts)


func _how_calling() -> String:
	return words("ringing" if radio.is_heard() else "calling", {"name": radio.called(radio.calling)})


## Nobody has answered. `why` is "" when the player has changed their mind.
func call_ended(pal: Dictionary, why: String) -> void:
	if why == "":
		return
	var says := words(why, {"name": radio.called(pal)})
	if is_up("calling"):
		hud.open_choice(says, ([[words("leave_line"), open_friend.bind(pal)]] if RadioLines.can_leave(pal) else []) + [["Close", hud.close]])
	else:
		hud.say(says, 5.0)


func over(says: String) -> void:
	_told_goes_on = false
	_asks_over = {}
	if is_up("call") or is_up("calling"):
		_put_keyboard_away()
		hud.close()
	_draft = ""
	if says != "":
		hud.say(says, 4.0)


# --- Somebody rings -----------------------------------------------------------------------------------------------


func open_ring(id: String) -> void:
	if not radio.ringing.has(id):
		return
	_ring = id
	_put_keyboard_away()
	var name := radio.called(radio.ringing[id])
	var no := [words("not_now_ring"), func() -> void:
		hud.close()
		radio.turn_away(id)
		if radio.is_on_call():
			open_call()]
	var yes := func() -> void:
		hud.close()
		radio.answer(id)
	if radio.is_turned_on():
		hud.open_choice(words("ring_too" if radio.is_on_call() else "ring", {"name": name}), [[words("answer"), yes], no])
	else:
		hud.open_note(words("ring_new", {"name": name}) + words("about").trim_prefix(words("about").get_slice("\n", 0)), [[words("answer_new"), func() -> void:
			radio.together.chat.with_rules(func() -> void:
				radio.turn_on()
				yes.call(), no[1])
			if is_instance_valid(hud._sheet) and radio.ringing.has(id):  # The rules go too, once it stops ringing.
				_sheet = hud._sheet
				_shows = "ring"], no])
	_sheet = hud._sheet
	_shows = "ring"


func stopped_ringing(id: String, name: String) -> void:
	if is_up("ring") and _ring == id:
		hud.close()
	if radio.party == null:
		hud.say(words("rang", {"name": name}), 4.0)


func asked_over(pal: Dictionary) -> void:
	_asks_over = pal


# --- The button ---------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if is_up("calling") and not radio.calling.is_empty():
		_note.text = _how_calling()
	if not _asks_over.is_empty() and hud.visible and (is_idle() or not hud.is_open()):
		var pal := _asks_over
		_asks_over = {}
		_put_keyboard_away()
		hud.open_choice(words("come", {"name": radio.called(pal)}), [[words("go_over"), radio.go_over.bind(pal)], ["Not now", open_call]])
	var on: bool = (radio.is_on_call() or not radio.calling.is_empty() or not radio.ringing.is_empty()) and game.mode in [game.Mode.HOME, game.Mode.SHORE] \
			and not hud.is_open() and not hud.cloth.open and not hud.framing and not game.build.on and not radio.together.is_together()
	_button.modulate.a = move_toward(_button.modulate.a, float(on), dt * 5.0)
	_button.visible = _button.modulate.a > 0.0
	if _button.visible:
		_button.position = radio.together._button.position
		_button.position.y = hud.note.clear_of(_button.position.y, Together.BUTTON)
		_button.queue_redraw()


func button_has(at: Vector2) -> bool:
	return _button.modulate.a > 0.4 and Rect2(_button.position, _button.size).grow(10).has_point(at)


func tap(at: Vector2) -> bool:
	if not button_has(at):
		return false
	game.sound.effect("tap", 1.0, 0.5)
	open()
	return true


## The radio on the same round of cloth as the speech button. Its light breathes while somebody rings.
func _draw_button() -> void:
	var c := Vector2.ONE * Together.BUTTON * 0.5
	_button.draw_circle(c + Vector2(0, 2), Together.BUTTON * 0.5 + 1.0, Color(0.02, 0.06, 0.10, 0.28), true, -1.0, true)
	_button.draw_circle(c, Together.BUTTON * 0.5, Hud.CREAM, true, -1.0, true)
	_button.draw_circle(c, Together.BUTTON * 0.5 - 2.0, Cloth.DYE, true, -1.0, true)
	_button.draw_line(c + Vector2(9, -7), c + Vector2(14, -18), Hud.CREAM, 2.4, true)
	_button.draw_style_box(Paper.box(Hud.CREAM, 5), Rect2(c + Vector2(-15, -8), Vector2(30, 21)))
	_button.draw_circle(c + Vector2(-5, 2.5), 6.2, Cloth.DYE, true, -1.0, true)
	_button.draw_circle(c + Vector2(-5, 2.5), 2.2, Hud.CREAM, true, -1.0, true)
	var glow := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.005) if not radio.ringing.is_empty() and not hud.still else 1.0
	_button.draw_circle(c + Vector2(8.5, -2), 2.8, Cloth.DYE.lerp(LIT, glow), true, -1.0, true)
	_button.draw_line(c + Vector2(5, 6), c + Vector2(12, 6), Cloth.DYE, 2.0, true)
