class_name VisitPages
extends RefCounted
## The pages of a visit: words to say, who is here, and the code to come in with. friends/together.gd holds it.

var together: Together
var _at_door := false  ## A guest whose friend has been asked, and hasn't said yet.
var _asked_about := ""
var game: Node:
	get: return together.game


func _init(of: Together) -> void:
	together = of


const FEW := ["lovely", "look_at", "grew", "sit", "next", "go_soon"]  ## Six that fit most moments.
const JUST_CAME := 90.0  ## Seconds in which a hello is still the first thing to say.


## A few things to say and do, low on the screen, so that whoever they are for stays in view.
func open_words() -> void:
	game.hud.open_parts(few() + together.chat.first_choice(), game.hud.close)


func few() -> Array:
	var hud: Hud = game.hud
	var ids := FEW.duplicate()
	if together.chat.lasted() < JUST_CAME:
		ids[5] = "hello"
		ids.push_front(ids.pop_back())
	elif game.clock.local_hour() >= 20.0 or game.clock.local_hour() < 4.0:
		ids[5] = "goodnight"
	return [hud._side_by_side(ids.map(_to_say), 2 if Paper.text < 1.4 else 1), hud._side_by_side([_to_do("wave"), _to_do("dance"), hud._answer("More", open_all, 19)], 3)]


func _to_say(id: String) -> Button:
	var b: Button = game.hud._answer(Friends.phrase(id), _speak.bind(id), 19)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _to_do(id: String) -> Button:
	return game.hud._answer(Friends._find(Friends.gestures(), id), _do.bind(id), 19)


## Everything there is to do and to say.
func open_all() -> void:
	var hud: Hud = game.hud
	var wide := 3 if Paper.text < 1.2 else 2
	var acts := Friends.gestures().map(func(g: Array) -> Control: return _to_do(g[0]))
	var says := Friends.phrases().map(func(p: Array) -> Control: return _to_say(p[0]))
	for b: Button in acts:
		b.add_theme_color_override("font_color", Hud.CREAM)
	hud.open_parts([hud.many(([hud._answer(together.outing.pages.words("go_somewhere"), together.outing.pages.open)] if together.outing.pages.is_ready() else []) + together.portrait.answers() + [hud._side_by_side(acts, wide), hud._side_by_side(says, 2 if Paper.text < 1.2 else 1)] + together.chat.choices(), 1, 400.0), hud._side_by_side([hud._answer("Back", together.chat.back, 18), hud._answer("Close", hud.close, 18)], 2)], hud.close)


## `with` is somebody this answers, or "".
func _do(what: String, with := "") -> void:
	game.hud.close()
	perform(what, with)


func perform(what: String, with := "") -> void:
	game.person.play(what)
	if together.party:
		if with == "":
			together.party.tell("gesture", {"id": what})
		else:
			for id: String in together.others():  # Nobody knows their own id, so to them it is "you".
				together.party.tell("gesture", {"id": what, "with": "you" if id == with else with}, id)
		for part in together.parts:
			part.moved("me", what, with)


func _speak(what: String) -> void:
	game.hud.close()
	together.company.speak("me", Friends.phrase(what))
	if together.party:
		together.party.tell("say", {"id": what})
		for part in together.parts:
			part.spoke("me", what)


func open_page() -> void:
	game.sim.mark_seen("friends_page")  # Whoever has looked isn't asked again: not everybody has somebody to ask.
	var hud: Hud = game.hud
	if not Sixteen.may():
		together.sixteen.open_page(open_page)
		return
	if Friends.shown(game.sim) == "":
		_choose_name(open_page)
		return
	var names := together.others().map(together.called)
	if together.hosting() and together.meeting.is_on():  # They came by themselves, so they are on the one page for all friends.
		together.neighbours.open_page()
	elif together.hosting():
		together._page_waits = false
		together.door.page_gone()
		var parts := [hud._line(together._start_name(Friends.say("with", {"names": Friends.listed(names) + (" is" if names.size() == 1 else " are")})) if not names.is_empty() else Friends.say("unheard" if together.door.is_unheard() else "alone"))]
		if names.size() < Party.MOST - 1:
			parts.append(hud._answer("Invite a friend", together.door.invite))
			parts.append(hud._answer("Share your code, " + together.door.code_text(), together.door.share))
		if not names.is_empty() and together.site.is_empty() and game.mode == game.Mode.HOME and together.my_place() == 0:
			parts.append(hud._answer("Build something together", _choose_build))
		if not typed_names().is_empty():
			parts.append(hud._answer("Report a name", report.bind(typed_names(), open_page), 18))
		if not names.is_empty():
			parts.append(hud._answer("Send somebody home", _choose_who_goes, 18))
		parts.append(hud._answer("Say goodnight", _ask_goodnight if not names.is_empty() else func() -> void:
			hud.close()
			together.goodnight()))
		parts.append(hud._answer("Close", hud.close, 18))
		together._home_page = parts[0]
		hud.open_parts(parts, hud.close)
	elif not together.away.pal.is_empty():
		var options := _ways() + [["Stay a while", hud.close], ["Walk home", together.go_home]]
		if together.guests.can_write():
			options.insert(options.size() - 1, [Friends.say_in("guest_book", "door"), together.guests.ask])
		hud.open_choice(Friends.say("host_differs", {"name": together.host_name()}) if together.meeting.is_apart_by_version() else Friends.say("visiting_copy", {"host": together.host_name()}), options)
	elif together.away.on():
		hud.open_choice(Friends.say("visiting", {"host": together.called(together.party.host)}), _ways() + [["Stay a while", hud.close]] + ([[Friends.say_in("guest_book", "door"), together.guests.ask]] if together.guests.can_write() else []) + [["Walk home", together.go_home]] + ([["Report a name", report.bind(typed_names(), open_page)]] if not typed_names().is_empty() else []))
	elif together.party:
		_wait_page()
	elif Visits.on():  # One page for friends who are in and friends who are out.
		together.neighbours.open_page()
	else:
		hud.open_parts([hud._line(Friends.say("open"), 19), hud._answer("Open my home", _host_now), hud._answer("Visit a friend", func() -> void: _ask_code("code", Gate.written(together._last_code) if together._last_code != "" else "")),
			hud._answer("I'm called " + Friends.name_of(Friends.shown(game.sim)), _choose_name.bind(open_page)), hud._answer("Close", hud.close, 18)], hud.close)


## Up or down the friend's crab, and where everybody is.
func _ways() -> Array:
	var out := []
	if game.shore:
		out.append(["Back up to the garden", together.away.go_up])
	elif together.away.has_beach() and not together.away.indoors.on():
		out.append(["Down to the beach", together.away.go_down])
	if game.travel.can_map():
		out.append([game.words.steps.map.open, game.travel.open_map])
	return out


func _host_now() -> void:
	game.hud.close()
	game.hud.say(Friends.say("signing_in"), 8.0)
	together.door.open_home()


func _choose_who_goes() -> void:
	if together.others().size() == 1:
		_ask_to_go(together.others()[0])
		return
	game.hud.open_choice(Friends.say("send_home_who"), together.others().map(func(id: String) -> Array: return [together.called(id), _ask_to_go.bind(id)]) + [["Back", open_page]])


func _ask_to_go(id: String) -> void:
	if not together.others().has(id):  # They have gone meanwhile.
		open_page()
		return
	game.hud.open_choice(Friends.say("send_home_hour" if together.meeting.is_on() else "send_home", {"name": together.called(id)}), [["Send them home", func() -> void:
		game.hud.close()
		send_home(id)], ["Back", open_page]])


## They hear that the visit is over, as after a goodnight, and can't come back until the home is opened another time.
func send_home(id: String, out_for := Meeting.OUT_FOR) -> void:
	if together.hosting() and together.party.people.has(id):
		together.party.send_home(id)
		together.door.gate.send_home(id)
		together.meeting.sent_home(id, out_for)


func _ask_goodnight() -> void:
	game.hud.open_choice(Friends.say("goodnight"), [["Goodnight", func() -> void:
		game.hud.close()
		together.goodnight()], ["Not yet", game.hud.close]])


func _wait_page() -> void:
	var hud: Hud = game.hud
	_at_door = together.door.gate.is_expected()
	together._wait_line = hud._line(Friends.say("at_door" if _at_door else "looking" if together._looking_for < Together.LONG_LOOK else "looking_long"))
	hud.open_parts([together._wait_line, hud._answer("Stop looking", func() -> void:
		hud.close()
		together.stop())])


## Apple says nothing when a home is closed, or has as many people in it as there can be. So after a while we do.
func _keep_looking(dt: float) -> void:
	if together.hosting() or together.party.host != "" or together.door.code == "":
		return
	var before := together._looking_for
	together._looking_for = together._looking_for + dt if not together.door.gate.is_expected() else 0.0
	if (together.door.gate.is_expected() != _at_door or before < Together.LONG_LOOK and together._looking_for >= Together.LONG_LOOK) and is_instance_valid(together._wait_line) and together._wait_line.is_visible_in_tree():
		_wait_page()


## Somebody has the code, which may have been passed on, or came by Apple's invite, which doesn't tell us whom it was for.
## So the host has a look. The question waits while something else is open, apart from the page the invite was sent from.
func _answer_door() -> void:
	if together.meeting.is_on():
		return  # Those are let in already: see meeting.gd.
	together._knocks = together._knocks.filter(func(k: String) -> bool: return together.hosting() and together.door.gate.is_waiting(k))
	var asking := is_instance_valid(together._question) and together._question.is_visible_in_tree()
	if asking and not _asked_about in together._knocks:
		game.hud.close()  # They have gone again.
		return
	if asking or together._knocks.is_empty() or not game.hud.visible or game.mode == game.Mode.MOVING or game.hud.is_open() and not (is_instance_valid(together._home_page) and together._home_page.is_visible_in_tree()):
		return
	var id: String = together._knocks[0]
	var hud: Hud = game.hud
	var name := str(together.door.gate.people[id].name).replace("\n", " ").left(24)
	together._question = hud._line(Friends.say("knock", {"name": name}))
	_asked_about = id
	hud.open_parts([together._question, hud._answer("Let them in", func() -> void:
		hud.close()
		together.door.gate.open(id)), hud._answer("Not now", func() -> void:
		hud.close()
		together.door.gate.turn_away(id))])


## Before the first friend, the player hears who sees their name, also if Nipper has asked for it already.
func _choose_name(then: Callable, asks := "who") -> void:
	game.ask_you(Friends.say(asks), func(chosen: String) -> void:
		if not FitName.is_fit(Friends.tidy_call(chosen)):
			_choose_name(then, "who_not")
			return
		Friends.call_me(game.sim, chosen)
		game.sim.state.friends.shown = true
		tell_name()
		game.save()
		then.call())


## Friends hear of another name, those who are here and those who are out.
func tell_name() -> void:
	together.neighbours.tell_name()
	if together.party:
		together.party.change_me(together._me())


## Names that were typed, by those who are here.
func typed_names() -> Array:
	var out := []
	for id: String in together.others():
		var name: String = together._card(id).name
		if Friends.is_typed(name) and name not in out:
			out.append(name)
	return out


## A name nobody should have to read. The player writes to us from their own mail, and sees another in its place.
func report(names: Array, back: Callable) -> void:
	var hud: Hud = game.hud
	if names.size() > 1:
		hud.open_choice(Friends.say("report_which"), names.map(func(n: String) -> Array: return [Friends.name_of(n), report.bind([n], back)]) + [["Back", back]])
		return
	var name: String = names[0]
	hud.open_choice(Friends.say("report", {"name": Friends.name_of(name)}), [["Write the email", func() -> void:
		OS.shell_open("mailto:%s?subject=%s&body=%s" % [Friends._data.report_to, "A name in the game".uri_encode(), ("The name: " + Friends.name_of(name)).uri_encode()])
		Friends.hide(game.sim, name)
		game.save()
		back.call()], ["Only hide it", func() -> void:
		Friends.hide(game.sim, name)
		game.save()
		back.call()], ["Back", back]])


func _choose_build() -> void:
	var options := Friends.builds().map(func(b: Dictionary) -> Array: return [game.content.name_of(b.id), together.start_building.bind(b.id)])
	options.append([game.content.name_of(Friends.BLANKET), together.sewing.set_out])
	game.hud.open_choice(Friends.say("build_what"), options + [["Not now", game.hud.close]])


func _ask_code(words := "code", typed := "") -> void:
	var hud: Hud = game.hud
	var field := LineEdit.new()
	field.placeholder_text = "8 letters and numbers"
	field.max_length = 12
	field.select_all_on_focus = true
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.custom_minimum_size.y = 54
	field.add_theme_font_override("font", Paper.font("Alegreya", 700))
	field.add_theme_font_size_override("font_size", mini(Paper.pt(26), 32))  # Larger, and the hint is cut off.
	field.add_theme_color_override("font_placeholder_color", Color(Paper.INK, 0.62))
	var go := hud._answer("Go", func() -> void:
		var code := Gate.read_code(field.text)
		if code != "":
			DisplayServer.virtual_keyboard_hide()
			together.visit(code)
		else:
			_ask_code("code_not_quite", field.text))
	field.text = typed
	hud.open_parts([hud._line(Friends.say(words)), field, go, hud._answer("Back", open_page, 18)], hud.close)
