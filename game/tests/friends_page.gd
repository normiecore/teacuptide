extends SceneTree
## Opens the friends test page from Settings with a pretend Apple and three pretend friends, uses every button, goes back
## to the game, and checks the player's own home is untouched.
##   godot --headless --path game -s res://tests/friends_page.gd
## Add `-- FOLDER` (and a real display) for pictures.

var failures := PackedStringArray()
var pictures := ""


class Pretend extends Node:
	signal happened(event: Dictionary)
	var friends := {}  ## ID to Party.
	var gates := {}  ## ID to Gate.
	var asked := []
	var kept := {}
	static var online := {}
	var host_side := true
	var silent := false  ## Apple never answers, as on a phone with Game Center off.
	var _later := []

	func ask(what: String, with := {}) -> bool:
		asked.append(what)
		match what:
			"start":
				if silent:
					_soon({"e": "sign_in_failed", "why": "Game Center did not answer.", "silent": true})
					return true
				_soon({"e": "signed_in", "id": "me", "name": "Ann", "most": 4, "allowed": true})
			"invite", "code":
				_soon({"e": "match"})
				for id: String in friends:
					_soon({"e": "joined", "id": id, "name": id.capitalize()})
			"send":
				var to: String = with.to
				for id: String in friends:
					if to == "" or to == id:
						hear(id, "me", with.text)
			"publish":
				online[with.id] = with.text
				_soon({"e": "published", "id": with.id})
			"visit":
				_soon({"e": "visited", "id": with.id, "found": online.has(with.id), "text": online.get(with.id, ""), "saved": 1766400000.0})
			"keep":
				kept[with.key] = with.text
				_soon({"e": "keeping", "ok": true})
			"kept":
				_soon({"e": "kept", "key": with.key, "found": kept.has(with.key), "text": kept.get(with.key, ""), "ok": true})
		return true

	func _soon(e: Dictionary) -> void:
		_later.append(e)

	func friend(id: String) -> Party:
		var p := Party.new()
		p.post = func(to: String, _sure: bool, text: String) -> void:
			if to in ["", "me"]:
				_soon({"e": "heard", "from": id, "text": text})
			for other: String in friends:
				if other != id and to in ["", other] and not Gate.is_for_me(text):
					friends[other].hear(id, text)
		friends[id] = p
		var gate := Gate.new()
		gate.post = p.post
		gate.let_in.connect(func(_who: String, name: String) -> void: p.met("me", name))
		gates[id] = gate
		return p

	func hear(id: String, from: String, text: String) -> void:
		if Gate.is_for_me(text):
			gates[id].hear(from, text)
		else:
			friends[id].hear(from, text)

	func _process(dt: float) -> void:
		var now := _later
		_later = []
		for e: Dictionary in now:
			happened.emit(e)
		for p: Party in friends.values():
			p.step(dt)


func check(good: bool, what: String) -> void:
	print(("ok      " if good else "FAILED  ") + what)
	if not good:
		failures.append(what)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	await process_frame
	root.size = Vector2i(390, 844)
	var before := FileAccess.get_file_as_string("res://tests/home_20261222.json")
	var path := "user://friends_page_%d.json" % OS.get_process_id()
	FileAccess.open(path, FileAccess.WRITE).store_string(before)
	# Hosting.
	var page := await _open(path)
	var apple: Pretend = page.apple
	await _picture("menu")
	for id: String in ["sam", "kim", "lee"]:
		apple.friend(id)
	await _press(page, "Save to iCloud")
	await _press(page, "Read it back")
	check(_notes(page).contains("It opens correctly"), "iCloud gives back the same home")
	apple.silent = true
	await _press(page, "Open my home to friends")
	await _picture("no_sign_in")
	apple.silent = false
	await _press(page, "Try again")
	await _until(func() -> bool: return page.home_is_up and page.party != null, "the home is open")
	var things: int = page.home.sim.state.home.items.size()
	await _press(page, "Invite")
	for id: String in apple.friends:
		apple.gates[id].begin(false, "")
		apple.gates[id].met("me", "Ann")
	await _until(func() -> bool: return page.gate.people.keys().filter(page.gate.is_waiting).size() == 3, "all three wait at the door")
	await _picture("knock")
	for id: String in ["Sam", "Kim", "Lee"]:
		await _press(page, "Let %s in" % id)
	await _until(func() -> bool: return page.guests.size() == 3, "three friends are here")
	check(apple.friends.sam.home.home.items.size() == things, "a friend has the home")
	check(apple.friends.sam.home.crab.name == "", "without the typed name")
	apple.friends.sam.walk(Vector2i(1, 4))
	apple.friends.kim.walk(Vector2i(4, 4))
	apple.friends.lee.walk(Vector2i(2, 2))
	apple.friends.kim.give("lantern", Vector2i(4, 4))
	await _press(page, "Give a pot")
	await _wait(3.0)
	apple.friends.sam.say(1)
	apple.friends.kim.act("point")
	await _press(page, "Wave")
	await _wait(0.6)
	check(page.home.sim.state.home.items.size() == things + 2, "both gifts stand in the home")
	check(apple.friends.lee.home.home.items.size() == things + 2, "and friends have them")
	check(page.guests.sam.walker.tile == Vector2i(1, 4), "Sam walked where Sam meant to")
	await _picture("hosting")
	await _press(page, "Say goodnight")
	check(Pretend.online.size() == 1 and Party.unpack(Pretend.online.values()[0]).home.items.size() == things + 2, "a copy with the gifts is online for friends")
	check(apple.friends.sam.is_over(), "goodnight reaches friends")
	check(FileAccess.get_file_as_string(path) == before, "the player's own home is untouched")
	page.queue_free()
	await _wait(0.2)
	# Visiting.
	page = await _open(path)
	apple = page.apple
	var host := apple.friend("sam")
	host.key = "home-sam"
	host.open_home(SaveFile.decode(before))
	host.place = func(_id: String, _t: Vector2i) -> Dictionary: return {}
	apple.gates.sam.knocked.connect(func(id: String, _name: String) -> void: apple.gates.sam.open(id))
	apple.gates.sam.begin(true, "K7QF2MW2")
	page._code = "K7QF2MW2"
	await _press(page, "Wait for an invite")
	await _until(func() -> bool: return "code" in apple.asked, "the code is looked for")
	apple.gates.sam.met("me", "Ann")
	await _until(func() -> bool: return page.home_is_up and page.guests.has("sam"), "we are in Sam's home")
	await _picture("visiting")
	host.leave()
	await _until(func() -> bool: return page.party.is_over(), "Sam says goodnight")
	check(page.home_is_up, "and the copy is still there to look at")
	await _press(page, "Go home")
	await _press(page, "See the last home I visited")
	await _until(func() -> bool: return page.home_is_up and page.guests.is_empty(), "the copy opens with nobody there")
	await _press(page, "Go home")
	var later := SaveFile.decode(before)
	later.home.items.append({"id": "pot", "uid": 900, "tile": [4, 4], "turn": 0, "placed_utc": 1766400000.0})
	Pretend.online["home-sam"] = Party.pack(later)
	await _press(page, "See the last home I visited")
	await _until(func() -> bool: return page.home.sim.state.home.items.size() == later.home.items.size(), "Sam's home shows what Sam did since")
	check(FileAccess.get_file_as_string(path) == before, "the player's own home is still untouched")
	page.queue_free()
	await _wait(0.2)
	DirAccess.remove_absolute(path)
	for f in failures:
		printerr("FAILED: " + f)
	quit(0 if failures.is_empty() else 1)


func _open(path: String) -> Node:
	var page: Node = (load("res://friends/friends_test.tscn") as PackedScene).instantiate()
	page.apple.free()
	page.apple = Pretend.new()
	page.save_file = SaveFile.new(path)
	root.add_child(page)
	await _wait(0.2)
	return page


func _notes(page: Node) -> String:
	return "\n".join(page._log)


func _press(page: Node, text: String) -> void:
	for b: Button in page._panel.find_children("*", "Button", true, false):
		if b.text == text or (b.text == "" and b.get_meta("says", "") == text):
			b.pressed.emit()
			await _wait(0.3)
			return
	check(false, "there is a button called " + text)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _until(done: Callable, what: String) -> void:
	for i in 600:
		if done.call():
			check(true, what)
			return
		await create_timer(0.05).timeout
	check(false, what)


func _picture(title: String) -> void:
	if pictures == "":
		return
	await _wait(1.5)
	root.get_texture().get_image().save_png("%s/%s.png" % [pictures, title])
