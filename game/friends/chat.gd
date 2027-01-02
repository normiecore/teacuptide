class_name Chat
extends VisitPart
## Friends who are here together write to each other. What somebody writes stands over their head for a while, as a phrase
## does, and is forgotten when the visit is over: it is never saved, and never left for anybody who is out.
## Nobody can write or be written to before they have turned it on themselves, and Apple may forbid it on a phone: for a
## child's account, or where the phone's owner has. What may be said is asked on both phones, of core/fit_name.gd.
## Switched off for players until `shellbound/chat` is on.
## Said between phones: writes {on, a}, whether I write and read, and with `a` that I'd like to know the same of you.
## line {t}, something written, to each one who reads it.
## Saved in state.friends: `writes` is true once the player has turned it on, `agreed` the number of the rules they said
## yes to before (raise RULES when the rules change, not for plainer words, and everybody is asked again; the radio asks for them too), `unread` are those whose words they don't
## want, never by name.

const RULES := 1
const MOST_LINES := 30  ## Of this visit, to read again and to report.
const MOST_UNREAD := 60
const LISTED := 12  ## Lines on the page of what was said.
const REST := 0.6  ## Seconds between two lines of mine.
const LIFTS := 3.4  ## Metres the garden is held up over the keyboard.
const ACROSS := 5  ## Emotes in a row.
const WATCHED := 2.4  ## Seconds somebody sees themselves do it at most, before the keyboard is back.
const SMALL := 62.0  ## Points the buttons beside the line are wide.
const HIGH := 52.0
const KEYS := 291.0  ## Points a phone's keyboard is high, until this one's has been seen.
const FADES := 8.0  ## Seconds a friend's line stays over the field.
const FOLDED := 4  ## Lines of what was said that unfold over the field.

static var switched_on: Variant = null  ## A test sets this. Otherwise it is `shellbound/chat` in project.godot.
static var _unread := {}  ## Of every home opened since the game was, as reported names are.

var draft := ""  ## What was being written when the line was put away.
var lines := []  ## {id, name, text}. An `id` of "me" is the player.
var _reads := {}  ## Who has it turned on.
var _said_ready := {}  ## Whom the player has been told about.
var _open := ""  ## "line", "emotes" or "phrases" while that lies there.
var _field: LineEdit
var _note: Label
var _keys := KEYS  ## How high the keyboard was when last seen, so that what takes its place is as high.
var _unfolded := false  ## Whether the last lines lie open over the field.
var _heard_at := -INF
var _heard_shown := false  ## A friend's line lies over the field, until it is FADES old.
var _back_at := INF  ## When the keyboard comes back after an emote.
var _next := 0.0
var _began := 0.0


static func on() -> bool:
	var is_on: bool = ProjectSettings.get_setting("shellbound/chat", false)  # In steps on purpose: see works() in friends/apple.gd.
	if switched_on != null:
		is_on = switched_on
	return is_on and Friends.on()


# --- Who may ------------------------------------------------------------------------------------------------------


## Whether this phone lets the player write to others at all.
func is_allowed() -> bool:
	return on() and Sixteen.may() and visit.door.may_write


func is_turned_on() -> bool:
	return is_allowed() and is_same(game.sim.state.friends.get("writes"), true) and has_agreed(game.sim)


## Whether the player has said yes to the rules as they are now. JSON may bring the number back as a float.
static func has_agreed(sim: Sim) -> bool:
	var to: Variant = sim.state.friends.get("agreed", 0)
	return (to is int or to is float) and int(to) >= RULES


func agree() -> void:
	game.sim.state.friends.agreed = RULES
	game.sim.dirty = true
	game.save()


## The rules, for whoever hasn't read them. `then` follows a yes, and nothing is on before it.
func with_rules(then: Callable, no: Callable = game.hud.close) -> void:
	if has_agreed(game.sim):
		then.call()
		return
	game.hud.open_note("%s\n\n%s\n\n%s" % [words("rules_first"), words("rules"), words("rules_else")], [[words("agree"), func() -> void:
		agree()
		then.call()], [words("disagree"), no]])


func open_rules() -> void:
	game.hud.open_note(words("rules"), [["Close", game.hud.close]])


## Those here who have it turned on, also if they are away for a moment.
func writers() -> Array:
	return visit.others().filter(func(id: String) -> bool: return _reads.get(id, false) and not is_unread(id))


## Those who would see it now. What is sent to a phone that was put away would come in one heap, minutes later.
func readers() -> Array:
	return writers().filter(func(id: String) -> bool: return not visit.party.is_away(id) and not visit.party.has_slipped(id))


## Whether the line to write in is what the speech button opens.
func can_write() -> bool:
	return is_turned_on() and visit.is_together() and not writers().is_empty()


## Nothing that says who it is, in case the home is ever looked at elsewhere.
static func _mark(id: String) -> String:
	return ("chat " + id).sha256_text().left(16)


func is_unread(id: String) -> bool:
	return is_same(visit.radio.pal_of(id).get("mute"), true) or _unread.has(_mark(id)) or _mark(id) in Friends._list(game.sim.state.friends.get("unread"))


func set_unread(id: String, yes: bool) -> void:
	var list: Array = Friends._list(game.sim.state.friends.get("unread")).filter(func(m: Variant) -> bool: return m is String and m != _mark(id))
	_unread.erase(_mark(id))
	if yes:
		list = (list + [_mark(id)]).slice(-MOST_UNREAD)
		_unread[_mark(id)] = true
	game.sim.state.friends.unread = list
	var pal := visit.radio.pal_of(id)
	if not pal.is_empty():  # Nor on the radio.
		visit.radio.set_mute(pal, yes)
	game.sim.dirty = true
	game.save()
	_tell(id)


func turn(yes: bool) -> void:
	if yes:
		visit.door.about_to_write()
	game.sim.state.friends.writes = yes
	game.sim.dirty = true
	game.save()
	if not yes:
		draft = ""
		visit.radio.hang_up()
	visit.neighbours.soon(Radio.SOON)
	for id: String in visit.others():
		_tell(id)


# --- The visit ----------------------------------------------------------------------------------------------------


func began() -> void:
	ended()
	_began = visit._time
	for mark: Variant in Friends._list(game.sim.state.friends.get("unread")):
		_unread[mark] = true
	if visit.party:
		for id: String in visit.others():
			_tell(id, true)


func ended() -> void:
	lines.clear()
	_unfolded = false
	_heard_at = -INF
	_reads.clear()
	_said_ready.clear()
	draft = ""
	if _open != "" and is_open():
		game.hud.close()
	_open = ""


func came(id: String) -> void:
	_tell(id, true)


func went(id: String) -> void:
	_reads.erase(id)
	_said_ready.erase(id)


## Whoever isn't read hears the same as from somebody who hasn't turned it on.
func _tell(id: String, asks := false) -> void:
	if on() and visit.party and visit.party.people.has(id):
		visit.party.tell("writes", {"on": is_turned_on() and not is_unread(id), "a": asks}, id)


func told(id: String, what: String, with: Dictionary) -> bool:
	if what == "hi" and visit.party and visit.party.people.has(id):  # They, or the line, had lost something.
		_tell(id, true)
		return false
	if what == "writes":
		if on() and visit.party.may(id, "writes", 12.0, 0.5):
			_reads[id] = Friends.yes(with.get("on"))
			if Friends.yes(with.get("a")):
				_tell(id)
			_say_ready(id)
			_look_again()
		return true
	if what == "line":
		if is_turned_on() and not is_unread(id) and visit.party.may(id, "line", 6.0, 0.7):
			_heard(id, with.get("t"))
		return true
	return false


## Once for each friend in a visit, and only if there is something the player could do with it.
func _say_ready(id: String) -> void:
	if not _reads[id] or _said_ready.has(id) or not is_allowed() or is_unread(id):
		return
	_said_ready[id] = true
	if not is_turned_on():
		game.hud.say(words("would_like", {"name": visit.called(id)}), 6.0)


func _heard(id: String, text: Variant) -> void:
	var said := FitName.tidy_line(text)
	if not FitName.can_be_said(said):
		return
	_keep(id, said)
	_heard_at = visit._time
	visit.company.speak(id, said)
	game.sound.effect("tap", 1.3, 0.35)
	if is_open():
		_look_again()
	elif visit._is_out_of_sight(id):
		game.hud.say(said, visit.company.reads_for(said), visit._start_name(visit.called(id)))
	visit.answers.offer(id, Friends.say_in("answers", "write", {"name": visit.called(id)}), open)


func _keep(id: String, text: String) -> void:
	lines.append({"id": id, "name": "" if id == "me" else visit.called(id), "text": text})
	while lines.size() > MOST_LINES:
		lines.pop_front()


## Says it to everybody who reads. Returns why it can't be, or "".
func write(text: String) -> String:
	var said := FitName.tidy_line(text)
	if said == "" or visit._time < _next:
		return "nothing"
	if not FitName.can_be_said(said):
		return "unfit"
	var to := readers() if can_write() else []
	if to.is_empty():
		return "nobody"
	_next = visit._time + REST
	for id: String in to:
		visit.party.tell("line", {"t": said}, id)
	_keep("me", said)
	visit.company.speak("me", said)
	return ""


## Seconds since I opened my home, or came to theirs.
func lasted() -> float:
	return visit._time - _began


# --- What lies on the tray ----------------------------------------------------------------------------------------


func words(what: String, fill := {}) -> String:
	return visit._start_name(Friends.say_in("chat", what, fill))


func is_open() -> bool:
	return _open != "" and is_instance_valid(_note) and _note.is_visible_in_tree()


## What the speech button does.
func open() -> void:
	if can_write():
		open_line()
	else:
		visit.pages.open_words()


## The line to write in, over the keyboard, with things to do beside it. Whoever is typing has no need of phrases, so those
## lie one touch further.
func open_line() -> void:
	visit.door.about_to_write()
	var hud: Hud = game.hud
	_field = new_field(words("hint"), draft)
	_field.text_changed.connect(func(t: String) -> void:
		draft = t
		_look_again())
	_field.text_submitted.connect(func(_t: String) -> void: _send())
	var say: Button = hud._answer(words("say"), _send, 19)
	_make_small(say)
	_lay("line", [_small("emotes", open_emotes), _field, say], [])
	hud._sheet.set_meta("naming", true)  # Nobody's errand shuts it.
	hud._sheet.set_meta("lifts", LIFTS)
	_field.grab_focus()
	_field.caret_column = draft.length()


## One to write a line in.
static func new_field(hint: String, begun: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.max_length = FitName.LINE
	field.keep_editing_on_text_submit = true
	field.custom_minimum_size.y = HIGH
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_override("font", Paper.font("Alegreya", 700))
	field.add_theme_font_size_override("font_size", mini(Paper.pt(20), 26))
	field.add_theme_color_override("font_placeholder_color", Color(Paper.INK, 0.62))
	field.text = begun
	return field


## Everything to do and to say without writing, in the place of the keyboard and as high as it, so that the garden stays
## where it is: all the emotes as pictures, and under them the phrases, which slide. For somebody who writes, the keyboard
## comes back by itself once an emote is done, with what was begun. visit.pages.open_words() leads here too.
func open_emotes() -> void:
	_put_keyboard_away()
	var hud: Hud = game.hud
	var writes := can_write()
	var rows := ceili(Friends.gestures().size() / float(ACROSS))
	var left := _keys - hud._safe.y - rows * 65.0 + (0.0 if writes else HIGH + 7.0)
	_lay("emotes", [_small("keyboard", open_line), _to_line()] if writes else [], [hud._side_by_side(Friends.gestures().map(_emote), ACROSS), hud.many(visit.pages.to_say() + choices(), 1, maxf(110.0, left))])
	hud._sheet.set_meta("naming", true)
	hud._sheet.set_meta("lifts", LIFTS)  # As over the keyboard.


func _emote(g: Array) -> Button:
	var b: Button = game.hud._answer("", func() -> void:
		visit.pages.perform(g[0])
		if can_write():
			_back_at = visit._time + minf(WATCHED, PersonModel.GESTURE_FOR[g[0]])
		else:
			game.hud.close(), 19)
	b.set_meta("says", g[1])
	b.custom_minimum_size = Vector2(44, 58)
	b.draw.connect(func() -> void: EmoteIcons.draw(b, g[0], b.size * 0.5, 1.2, Hud.CREAM, Hud.THREAD, Tray.WELL))
	b.ready.connect(func() -> void: Tray.dress(b))
	return b


func step(_dt: float) -> void:
	if _open == "line" and is_open() and game.hud.keyboard.call() > 120.0:
		_keys = game.hud.keyboard.call()
	if _heard_shown and visit._time - _heard_at >= FADES:
		_look_again()
	if visit._time >= _back_at:
		_back_at = INF
		if _open == "emotes" and is_open():
			open_line()


## The line as it lies there without the keyboard, with what was begun.
func _to_line() -> Button:
	var line: Button = game.hud._answer(words("hint") if draft == "" else draft, open_line, 19)
	line.alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.clip_text = true
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return line


func _lay(what: String, row: Array, under: Array) -> void:
	_note = game.hud._line("", 17)
	_note.mouse_filter = Control.MOUSE_FILTER_STOP
	_note.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not lines.is_empty():
			_fold(not _unfolded))
	game.hud.open_parts(_said_here() + [_note] + ([Paper.row(row, 7)] if not row.is_empty() else []) + under, _shut)
	_open = what
	_back_at = INF
	_look_again()


## The last few lines of this visit, open over the field. A touch on the line over the field folds them away again.
func _said_here() -> Array:
	if not _unfolded or lines.is_empty():
		return []
	var hud: Hud = game.hud
	var rows := lines.slice(-FOLDED).map(func(l: Dictionary) -> Control:
		if l.id == "me":
			var mine := hud._line(words("mine", {"text": l.text}), 16, Hud.THREAD)
			mine.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			return mine
		var b: Button = hud._answer("%s: %s" % [visit._start_name(l.name), l.text], _about_line.bind(l), 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.y = 44.0
		b.add_theme_color_override("font_color", Hud.CREAM)
		return b)
	return [hud._side_by_side(rows, 1)]


func _fold(open_: bool) -> void:
	_unfolded = open_
	if _open == "line":
		open_line()
	elif _open == "emotes":
		open_emotes()


func _shut() -> void:
	_put_keyboard_away()
	_open = ""
	game.hud.close()


func _put_keyboard_away() -> void:
	if is_instance_valid(_field) and _field.has_focus():
		_field.release_focus()
		DisplayServer.virtual_keyboard_hide()


func _send() -> void:
	var why := write(_field.text)
	if why == "":
		draft = ""
		_field.text = ""
	_look_again("" if why in ["", "nothing"] else why)


## The one line over it: what is wrong, who won't see it, or what somebody out of sight has just said.
func _look_again(wrong := "") -> void:
	if not is_open():
		return
	var text := ""
	_heard_shown = false
	if wrong != "" and wrong != "nobody":
		text = words(wrong)
	else:
		var there := visit.others()
		var now := readers() if can_write() else []
		var last: Dictionary = lines[-1] if not lines.is_empty() else {}
		var call_ := func(id: String) -> String: return visit.called(id)
		if now.is_empty():
			text = words("nobody_now")
		elif _unfolded:
			text = words("fold")
		elif not last.is_empty() and last.id != "me" and visit._time - _heard_at < FADES:
			text = "%s: %s" % [visit._start_name(last.name), last.text]
			_heard_shown = true
		elif now.size() < there.size():
			text = words("only", {"names": Friends.listed(now.map(call_))})
	_note.text = text
	_note.visible_ratio = 1.0
	_note.custom_minimum_size.y = 0.0
	if text == "" and not lines.is_empty():
		text = words("said")
	_note.text = text
	_note.modulate.a = 0.0 if text == "" else 0.62 if text in [words("said"), words("fold")] else 1.0
	_note.add_theme_font_size_override("font_size", Paper.pt(17) if text != "" else 1)
	game.hud._place_sheet.call_deferred()


func _small(what: String, do: Callable) -> Button:
	var b: Button = game.hud._answer("", do, 19)
	b.set_meta("says", words(what))
	b.tooltip_text = ""
	_make_small(b)
	var points := maxi(11, mini(Paper.pt(13), 17))
	var font := Paper.font("Alegreya", 700)
	b.custom_minimum_size.x = maxf(SMALL, font.get_string_size(words(what), HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + 12.0)
	b.draw.connect(func() -> void: _draw_small(b, what, font, points))
	b.ready.connect(func() -> void: Tray.dress(b))  # The tray dresses only what has words.
	return b


func _make_small(b: Button) -> void:
	b.custom_minimum_size = Vector2(SMALL, HIGH)
	b.size_flags_horizontal = Control.SIZE_FILL


## Somebody with their arms up, a bubble with words, or keys, and the word under it.
func _draw_small(b: Button, what: String, font: Font, points: int) -> void:
	var c := Vector2(b.size.x * 0.5, 18.0)
	if what == "emotes":
		b.draw_circle(c + Vector2(0, -6.5), 4.2, Hud.CREAM, true, -1.0, true)
		for limb: Array in [[Vector2(-10, -9), Vector2(-3.5, 0.5), Vector2(3.5, 0.5), Vector2(10, -9)], [Vector2(-5, 11), Vector2(-1.2, 4), Vector2(-1.2, 1)], [Vector2(5, 11), Vector2(1.2, 4), Vector2(1.2, 1)]]:
			b.draw_polyline(PackedVector2Array(limb.map(func(p: Vector2) -> Vector2: return c + p)), Hud.CREAM, 3.6, true)
	elif what == "phrases":
		b.draw_style_box(Paper.box(Hud.CREAM, 6), Rect2(c - Vector2(14, 10), Vector2(28, 16)))
		b.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 5), c + Vector2(1, 5), c + Vector2(-7, 11)]), Hud.CREAM)
		for y in 2:
			b.draw_rect(Rect2(c + Vector2(-9, -5.5 + y * 5.0), Vector2(18 - y * 6, 2.4)), Tray.WELL)
	else:
		b.draw_style_box(Paper.box(Hud.CREAM, 4), Rect2(c - Vector2(14, 9), Vector2(28, 18)))
		for y in 2:
			for x in 5:
				b.draw_rect(Rect2(c + Vector2(-10.5 + x * 4.5, -5.5 + y * 4.5), Vector2(3, 3)), Tray.WELL)
		b.draw_rect(Rect2(c + Vector2(-6, 4), Vector2(12, 2.5)), Tray.WELL)
	var wide := font.get_string_size(words(what), HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	b.draw_string(font, Vector2((b.size.x - wide) * 0.5, b.size.y - 7.0), words(what), HORIZONTAL_ALIGNMENT_LEFT, -1, points, Hud.CREAM)


# --- Turning it on, and what was said -----------------------------------------------------------------------------


## What the page of all phrases ends with.
func choices() -> Array:
	var hud: Hud = game.hud
	if not is_allowed():
		return []
	if not is_turned_on():
		return [hud._answer(words("ask"), ask)]
	var out := []
	if not lines.is_empty():
		out.append(hud._answer(words("said"), open_said, 18))
	for id: String in visit.others().filter(is_unread):
		out.append(hud._answer(words("read_again", {"name": visit.called(id)}), func() -> void:
			set_unread(id, false)
			hud.close(), 18))
	out.append(hud._answer(words("see_rules"), open_rules, 18))
	out.append(hud._answer(words("turn_off"), func() -> void:
		turn(false)
		hud.close()
		hud.say(words("is_off"), 4.0), 18))
	return out


## Before the first line, the player reads who will see it.
func ask() -> void:
	game.hud.open_choice(words("about"), [[words("turn_on"), with_rules.bind(_begin)], ["Not now", game.hud.close]])


func _begin() -> void:
	turn(true)
	game.hud.close()
	if can_write():
		open_line()
	else:
		game.hud.say(words("waits" if visit.others().size() == 1 else "waits_more", {"names": Friends.listed(visit.others().map(visit.called))}), 6.0)


func open_said() -> void:
	var hud: Hud = game.hud
	var rows := lines.slice(-LISTED).map(func(l: Dictionary) -> Control:
		if l.id == "me":
			return hud._line(words("mine", {"text": l.text}), 18)
		var b: Button = hud._answer("%s: %s" % [visit._start_name(l.name), l.text], _about_line.bind(l), 18)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return b)
	hud.open_parts([hud._line(words("said_about"), 17, Hud.THREAD), hud.many(rows, 1, 300.0), hud._answer("Close", hud.close, 18)], hud.close)


static func mail_about(name: String, text: String) -> void:
	OS.shell_open("mailto:%s?subject=%s&body=%s" % [Friends._data.report_to, "Something written in the game".uri_encode(), ("%s wrote: %s" % [name, text]).uri_encode()])


## The player writes to us from their own mail, and doesn't read them again unless they choose to.
func _about_line(l: Dictionary) -> void:
	var stop := func() -> void:
		set_unread(l.id, true)  # Also somebody who has left since.
		game.hud.say(words("stopped", {"name": l.name}), 5.0)
	game.hud.open_choice(words("report", {"name": l.name}), [["Write the email", func() -> void:
		mail_about(l.name, l.text)
		game.hud.close()
		stop.call()], [words("stop", {"name": l.name}), func() -> void:
		game.hud.close()
		stop.call()], ["Back", open_said if not _unfolded else open]])
