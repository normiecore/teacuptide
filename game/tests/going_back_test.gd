extends "res://tests/look_over.gd"
## Android's own Back (play/going_back.gd). Every page that tests/look_over.gd knows is opened, and going back leads out of
## it to the world, never out of the game with something still open. A new page that can't be left this way fails here.
## In two halves, for time.
## Also run with: HALF=2

const MOST_PAGES := 8  ## Nothing lies deeper than this.
## The first two are opened here with nothing that ends them, unlike anywhere in the game. Somebody who rings is never sent away
## by a stray swipe: that is asked, and the ringing ends by itself.
const ANSWERED := ["told", "pal_remove", "radio_ring", "radio_ring_new"]

var failures := PackedStringArray()
var _left := 0


func check(yes: bool, what: String) -> void:
	if not yes:
		failures.append(what)


func _initialize() -> void:
	seed(7)
	Engine.time_scale = 3.0
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://going_back_test.json")
	main.save_file.erase()
	root.add_child(main)
	await _loaded()
	root.size = Vector2i(390, 844)
	main.going_back.put_away = func() -> void: _left += 1
	check(not quit_on_go_back, "Back doesn't end the game by itself")
	_edges()
	var all := PAGES.keys()
	var second := OS.get_environment("HALF") == "2"
	for i in all.size():
		if (i % 2 == 1) == second and all[i] not in NO_PAGE:
			await _goes_back(all[i])
	if second:
		await _in_the_world()
	main.save_file.erase()
	for f in failures:
		printerr("FAILED: " + f)
	print("Going back test %s" % ("passed" if failures.is_empty() else "failed"))
	quit(1 if failures.size() else 0)


func _open_now() -> bool:
	return main.hud.is_open() or main.hud.cloth.open or main.build.on or main.trying.id != "" or main.postcards.is_open() \
			or is_instance_valid(main.crabs.book) and not main.crabs.book.is_queued_for_deletion() or is_instance_valid(main.hud._reading)


func _goes_back(page: String) -> void:
	await _turn_to(page)
	for i in 80:
		await process_frame
	if not _open_now():  # Words over the world, which go by themselves.
		return
	_left = 0
	var did := []
	for i in MOST_PAGES:
		did.append(main.going_back.press())
		for j in 60:
			await process_frame
		if not _open_now():
			break
	if page in ANSWERED:
		check(did.all(func(d: String) -> bool: return d == GoingBack.WAITS), "%s waits for an answer: %s" % [page, did])
		return
	check(not _open_now(), "%s can't be left by going back: %s" % [page, did])
	check(_left == 0, "going back from %s left the game with something open" % page)


## With nothing open the game is put away, and stays as it was.
func _in_the_world() -> void:
	await _turn_to("settings")
	main.hud.close()
	await _still()
	_left = 0
	check(main.going_back.press() == GoingBack.AWAY and _left == 1, "with nothing open the game is put away")
	check(main.mode == main.Mode.HOME, "and home is still there")
	main.set_mode(main.Mode.LOOKING)
	await _still()
	check(main.going_back.press() == GoingBack.OUT and main.mode == main.Mode.HOME, "from the view of the whole crab it goes back to the garden")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	main.going_back.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(_left == 2, "the phone's own message does the same, once (%d)" % _left)


func _still() -> void:
	for i in 200:
		await process_frame


## What the phone says is clear, in its own dots, and what the game keeps clear of it, in points.
func _edges() -> void:
	var screen := Vector2(1200, 2670)
	check(Hud.edges(Rect2i(), screen, 868.0) == Vector2(8, 10), "a phone that hasn't said anything yet takes no room")
	check(Hud.edges(Rect2i(0, 0, 1200, 2670), screen, 868.0) == Vector2(8, 10), "without a hole in the screen there is the usual margin")
	var hole := Hud.edges(Rect2i(0, 120, 1200, 2550), screen, 868.0)
	check(absf(hole.x - 39.0) < 0.1 and hole.y == 10.0, "it stays clear of the camera (%s)" % hole)
