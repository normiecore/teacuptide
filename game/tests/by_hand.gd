extends SceneTree
## Plays the game from the command line, one touch at a time, to try it the way someone with only the screen would.
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 -s res://tests/by_hand.gd -- FOLDER
## Reads commands from FOLDER/in (made if missing), one per line, answers in FOLDER/out and saves pictures in FOLDER.
##   tap X Y | hold X Y X2 Y2 (carry) | drag X Y X2 Y2 | pinch in|out | slide X Y (two fingers) | wait S | shot NAME
##   look NAME (a picture, and the words on it) | text (what is written on screen) | see (what can be touched, and where)
##   gather N (touch the nearest N things lying about) | where (what stands where on screen)
##   leave HOURS (close, come back later) | evening HOUR (come back when it is next that time)
##   away MINUTES (another app for a while, with the game still open)
##   down (to the beach) | up (home again) | front (to the seat) | go X Y S (walk to a tile, and wait S seconds)
##   sweep COLS ROWS (touches the whole picture and keeps one of every touch that met nothing)
##   gaps (every stretch of the visit so far in which nothing new was met) | why X Y (what a touch there would meet) | quit
## The home is kept in user://by_hand.json. NEW=1 starts afresh, HOUR=19.5 moves the clock on to that time, HOME_FILE=x.json
## begins with a copy of that home and AWAY=336 comes back to it that many hours after it was last open.
## The game stands still between commands, so time is only what was played. After each touch it says what answered. With
## READ=1 time also passes for reading what is new on the screen, as it would for a person.
## FOLDER/story keeps everything said, heard, met and done with the time it happened.

const MODES := ["loading", "waking", "naming", "home", "seat", "whole crab", "ashore", "moving", "visiting", "busy with something small"]


## Only moves on while the game is being played.
class HandClock extends GameClock:
	var at := Time.get_unix_time_from_system()

	func now() -> float:
		return at + skipped


## Remembers what was heard.
class HandSound extends Sound:
	var played: Array[String] = []

	func play(what: String) -> void:
		played.append(what)
		super(what)

	func effect(what: String, pitch := 1.0, loud := 1.0) -> void:
		played.append(what)
		super(what, pitch, loud)

	func creature(id: String, loud := 1.0, pitch := 1.0) -> void:
		played.append(id)
		super(id, loud, pitch)


var main: Node
var folder := ""
var _read := 0
var _ahead := 0.0
var _heard := ""
var _log: FileAccess
var _story: FileAccess
var _clock := HandClock.new()
var _played := 0.0  ## Seconds of play since this was started.
var _came := 0.0  ## When this visit began.
var _was := {}
var _met := {}  ## Everything this home has ever met.
var _new := []  ## When something new was met in this visit: [second, what].
var _look_in := 0.0
var _answers: Array[String] = []
var _unread := 0


func _initialize() -> void:
	folder = OS.get_cmdline_user_args()[0]
	_log = FileAccess.open(folder + "/out", FileAccess.WRITE)
	_story = FileAccess.open(folder + "/story", FileAccess.READ_WRITE if FileAccess.file_exists(folder + "/story") else FileAccess.WRITE)
	_story.seek_end()
	if FileAccess.file_exists(folder + "/in"):
		_read = FileAccess.get_file_as_string(folder + "/in").count("\n")
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.max_fps = 0
	if OS.has_environment("HOME_FILE"):
		var kept := SaveFile.decode(FileAccess.get_file_as_string(OS.get_environment("HOME_FILE")))
		SaveFile.new("user://by_hand.json").write(kept)
		_ahead = float(kept.last_seen_utc) + float(OS.get_environment("AWAY")) * 3600.0 - _clock.at
	if OS.has_environment("HOUR"):
		_clock.skipped = _ahead
		_ahead += fposmod(float(OS.get_environment("HOUR")) - _clock.local_hour(), 24.0) * 3600.0
	await open(OS.has_environment("NEW"))
	tell("ready")
	while true:
		var lines := FileAccess.get_file_as_string(folder + "/in").split("\n") if FileAccess.file_exists(folder + "/in") else PackedStringArray()
		while _read < lines.size() - 1:
			var line := lines[_read].strip_edges()
			_read += 1
			if line == "quit":
				main.save()
				tell("bye")
				quit()
				return
			if line != "":
				_answers.clear()
				await obey(line.split(" ", false))
				tell("> %s   [%s]" % [line, stamp()])
		OS.delay_msec(20)  # Nothing moves until there is something to do.


func open(fresh := false) -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://by_hand.json")
	main.clock = _clock
	main.sound.free()
	main.sound = HandSound.new()
	if fresh:
		main.save_file.erase()
	else:
		var kept: Dictionary = main.save_file.read()
		if not kept.is_empty() and _ahead != 0.0:
			kept.test_skip_seconds = _ahead
			main.save_file.write(kept)
	root.add_child(main)
	while main.mode == main.Mode.LOADING or main._page > 0.05:
		await process_frame
	_was = {"mode": main.mode, "goal": "", "steps": main.sim.state.steps_seen.size(), "open": false, "cloth": false}
	_met = known(main.sim)
	_new.clear()
	_came = _played
	_heard = ""
	main.sim.happened.connect(func(kind: String, id: String) -> void: note("happens: %s %s" % [kind, id]))
	note("--- opened: visit %d, %02d:%02d by the clock, %s" % [int(main.sim.state.visit.number), int(_clock.local_hour()), int(fposmod(_clock.local_hour(), 1.0) * 60.0), main.sim.state.crab.place])
	await quiet(1.0)


func stamp() -> String:
	var t := int(_played - _came)
	return "%d:%02d" % [t / 60, t % 60]


## Something for the story of this visit.
func note(what: String, aloud := false) -> void:
	_story.store_line("[%s] %s" % [stamp(), what])
	_story.flush()
	if aloud:
		tell("   [%s] %s" % [stamp(), what])


func obey(w: PackedStringArray) -> void:
	var n: Array = Array(w.slice(1)).map(func(s: String) -> float: return float(s))
	match w[0]:
		"tap":
			note("touch %s" % " ".join(w.slice(1)))
			var from := _looks()
			touch(Vector2(n[0], n[1]), true)
			await process_frame
			_pass_frame()
			touch(Vector2(n[0], n[1]), false)
			await quiet(0.7)
			_answered(from)
		"hold", "drag":
			note("%s %s" % [w[0], " ".join(w.slice(1))])
			var from := _looks()
			var a := Vector2(n[0], n[1])
			var b := Vector2(n[2], n[3])
			touch(a, true)
			if w[0] == "hold":
				await quiet(0.8)
			for i in 14:
				await quiet(0.04)
				slide_to(a.lerp(b, (i + 1) / 14.0), a.lerp(b, i / 14.0))
			if w[0] == "hold":
				await quiet(0.6)
				if w.size() > 5:
					await shot(w[5])
			touch(b, false)
			await quiet(0.7)
			_answered(from)
		"pinch", "slide":
			var a := Vector2(150, 420)
			var b := Vector2(240, 420)
			var c := Vector2(80, 420)
			var d := Vector2(310, 420)
			if w[0] == "slide":
				c = a + Vector2(n[0], n[1])
				d = b + Vector2(n[0], n[1])
			elif w[1] == "in":  # Fingers together: further away.
				var keep := [a, b]
				a = c
				b = d
				c = keep[0]
				d = keep[1]
			touch(a, true, 0)
			await quiet(0.04)
			touch(b, true, 1)
			for i in 12:
				await quiet(0.04)
				slide_to(a.lerp(c, (i + 1) / 12.0), a.lerp(c, i / 12.0), 0)
				slide_to(b.lerp(d, (i + 1) / 12.0), b.lerp(d, i / 12.0), 1)
			touch(d, false, 1)
			await process_frame
			_pass_frame()
			touch(c, false, 0)
			await quiet(0.5)
		"wait":
			await quiet(n[0])
		"shot":
			await shot(w[1])
		"look":
			await shot(w[1])
			tell(text())
		"text":
			tell(text())
		"see":
			tell(see())
		"where":
			tell(where())
		"gaps":
			tell(gaps())
		"why":
			tell(why(Vector2(n[0], n[1])))
		"down":
			main.ashore.go_down()
			await quiet(9.0)
		"up":
			main.ashore.go_up()
			await quiet(8.0)
		"go":
			main.walker.go([Vector2i(int(n[0]), int(n[1]))] as Array[Vector2i], true)
			await quiet(n[2])
		"front":
			main.travel.go()
			await quiet(6.0)
		"sweep":
			await sweep(int(n[0]), int(n[1]))
		"gather":
			for i in int(n[0]):
				await gather()
		"away":
			main.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
			main.clock.skipped += n[0] * 60.0
			main.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
			await quiet(2.0)
		"leave", "evening":
			note(gaps())
			_ahead = main.clock.skipped + 3600.0 * (n[0] if w[0] == "leave" else fposmod(n[0] - main.clock.local_hour(), 24.0))
			main.save()
			main.free()
			await open()
	if OS.has_environment("READ") and w[0] in ["tap", "hold", "wait", "drag"] and _unread > 0:
		var for_words := 0.5 + _unread * 0.28
		_unread = 0
		await quiet(for_words)
	_unread = 0


## Lets time pass without drawing.
func quiet(seconds: float) -> void:
	RenderingServer.render_loop_enabled = false
	var left := seconds
	while left > 0.0:
		await process_frame
		left -= _pass_frame()
		if main:
			_watch()
	RenderingServer.render_loop_enabled = true


func _pass_frame() -> float:
	var dt := minf(root.get_process_delta_time(), 0.1)
	_clock.at += dt
	_played += dt
	return dt


## Notes whatever is new since the last frame.
func _watch() -> void:
	var said: String = main.hud.toast_text()
	if said != "" and said != _heard:
		note(("%s: " % main.hud._who.text if main.hud._who.text != "" else "words: ") + said, true)
		_unread += said.count(" ") + 1
	_heard = said if said != "" or main.hud._said_left < -4.0 else _heard
	if main.hud._goal_want != _was.goal:
		_was.goal = main.hud._goal_want
		note("line at the top: \"%s\"" % _was.goal, true)
	if main.mode != _was.mode:
		_was.mode = main.mode
		note("now: " + MODES[main.mode], true)
	if main.hud.is_open() != _was.open:
		_was.open = main.hud.is_open()
		note("words open" if _was.open else "words closed")
		_unread += 8 if _was.open else 0
	if main.hud.cloth.open != _was.cloth:
		_was.cloth = main.hud.cloth.open
		note("satchel open" if _was.cloth else "satchel closed")
	var steps: Array = main.sim.state.steps_seen
	if steps.size() > int(_was.steps):
		note("first time: " + ", ".join(steps.slice(int(_was.steps))))
	_was.steps = steps.size()
	for file: String in main.sound.played:
		_answers.append(file)
	main.sound.played.clear()
	_look_in -= 0.033
	if _look_in <= 0.0:
		_look_in = 0.5
		var now := known(main.sim)
		for what: String in now:
			if not _met.has(what):
				_new.append([_played - _came, what])
				note("NEW: " + what, true)
		_met = now


## What a touch can change, to tell whether it changed anything.
func _looks() -> Dictionary:
	_answers.clear()
	var view: View = main.view
	var talk := ""
	if main.hud._sheet:
		for l in main.hud._sheet.get_children():
			talk += l.text if l is Label or l is Button else ""
	return {"talk": talk, "turn": view.turn, "zoom": view.zoom, "shot": view.shot, "mode": main.mode, "open": main.hud.is_open(), "cloth": main.hud.cloth.open, "light": main.light_override,
		"words": main.hud.toast_text(), "at": main.walker.tile, "act": main.person.action, "carry": main.hands.busy(), "errand": main.walker.errand,
		"line": main.hud._goal_want, "things": hash(main.sim.state.home.items), "bag": hash(main.sim.state.bag)}


## Touches the whole picture, a grid of points in a mixed order, and keeps a picture of every touch that met nothing.
## Whatever opens is closed again, and a touch that leads somewhere else starts over from where it began.
func sweep(cols: int, rows: int) -> void:
	var points: Array[Vector2] = []
	for i in cols * rows:
		points.append(Vector2(390.0 * (i % cols + 0.5) / cols, 60.0 + 770.0 * (i / cols + 0.5) / rows))
	points.shuffle()
	var start: int = main.mode
	main.save()
	var kept: Dictionary = main.save_file.read().duplicate(true)
	var led := {}
	var silent := 0
	var tried := 0
	for at: Vector2 in points:
		await quiet(0.6)
		var from := _looks()
		touch(at, true)
		await process_frame
		_pass_frame()
		touch(at, false)
		await quiet(0.7)
		tried += 1
		var says := _answered(from, false)
		if says == "NOTHING ANSWERED" or says.begins_with("only a sound"):
			silent += 1
			await shot("silent_%d" % silent)
			var picture := Image.load_from_file("%s/silent_%d.png" % [folder, silent])
			picture.fill_rect(Rect2i(Vector2i(at) - Vector2i(6, 6), Vector2i(12, 12)), Color.MAGENTA)
			picture.save_png("%s/silent_%d.png" % [folder, silent])
			tell("   silent_%d at %d,%d: %s\n%s" % [silent, at.x, at.y, says, why(at)])
		await quiet(2.0)
		for i in 4:
			if main.hud.is_open():  # The last thing to touch always means "not now" or "close".
				var ways: Array = main.hud.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree())
				if ways.is_empty():
					touch(Vector2(195, 120), true)
					await process_frame
					_pass_frame()
					touch(Vector2(195, 120), false)
				else:
					ways[-1].pressed.emit()
			if main.hud.cloth.open:
				main.hud.cloth.open = false
			await quiet(0.5)
		if main.mode != start:
			led[MODES[main.mode]] = led.get(MODES[main.mode], 0) + 1
			main.save_file.write(kept.duplicate(true))
			main.free()
			await open()
			await quiet(2.0)
			if start == main.Mode.SHORE:
				main.ashore.go_down()
			elif start == main.Mode.PROW:
				main.travel.go()
			await quiet(9.0)
			if main.mode != start:
				tell("   could not get back")
				break
	tell("   %d of %d touches met nothing. The rest that led elsewhere: %s" % [silent, tried, led])


func _answered(was: Dictionary, aloud := true) -> String:
	var now := {}
	var heard := _answers.duplicate()
	now = _looks()
	var out: Array[String] = []
	for what: String in was:
		var changed: bool = absf(was[what] - now[what]) > 0.02 if was[what] is float else was[what] != now[what]
		if changed:
			if what == "talk" and was.open != now.open:
				continue
			out.append({"talk": "the next words", "turn": "the view turned", "zoom": "the view zoomed", "shot": "the view changed", "mode": "went " + MODES[main.mode], "open": "a page or talk %s" % ("opened" if now.open else "closed"),
				"cloth": "the satchel %s" % ("opened" if now.cloth else "closed"), "light": "the light changed", "words": "words", "at": "walking", "act": "doing \"%s\"" % now.act,
				"carry": "in the hand" if now.carry else "let go", "errand": "set off", "line": "the line at the top", "things": "something at home changed", "bag": "the satchel's contents changed"}[what])
	if not heard.is_empty():
		out.append("sounds: " + " ".join(heard))
	var says := "NOTHING ANSWERED" if out.is_empty() else ("only a sound: " + " ".join(heard) if out.size() == 1 and not heard.is_empty() else ", ".join(out))
	if aloud:
		tell("   " + says)
	_story.store_line("        " + says)
	return says


func shot(what: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await process_frame
		_pass_frame()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, what])


func text() -> String:
	var out := []
	for node in main.hud.find_children("*", "Control", true, false):
		if node.is_visible_in_tree() and (node is Label or node is Button) and node.text != "" and node != main.hud._fps:
			var faint := 1.0
			var up: Node = node
			while up is CanvasItem:
				faint *= up.modulate.a
				up = up.get_parent()
			if faint > 0.1:
				var r: Rect2 = node.get_global_rect()
				out.append("   %s \"%s\" at %d,%d" % ["button" if node is Button else "words", node.text, r.get_center().x, r.get_center().y])
	return "\n".join(out)


## What can be touched and is in the picture, with where it is. For aiming, once it is clear from the picture what to touch.
func see() -> String:
	var out := []
	var add := func(what: String, at: Vector3) -> void:
		if not main.view.is_position_behind(at):
			var p: Vector2 = main.view.unproject_position(at)
			if Rect2(0, 0, 390, 844).has_point(p):
				out.append("   %s at %d,%d" % [what, p.x, p.y])
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	add.call("yourself", main.person.global_position + Vector3(0, 0.8, 0))
	if main.nipper.body.visible:
		add.call("Nipper", main.nipper.head())
	if main.shore == null:
		for thing: Dictionary in sim.state.home.items:
			if main.home.things.has(int(thing.uid)):
				add.call(main.content.name_of(thing.id), main.home.things[int(thing.uid)].global_position + Vector3(0, 0.3, 0))
		for plant: Dictionary in sim.state.home.plants:
			var state := "ready to pick" if sim.has_gift(plant, now) else "dry" if sim.can_care(plant) else "grown" if sim.is_grown(plant) else "growing"
			if main.home.things.has(int(plant.uid)):
				add.call("%s (%s)" % [main.content.name_of(plant.id), state], main.home.things[int(plant.uid)].global_position + Vector3(0, 0.3, 0))
		for id: String in main.home.animals:
			add.call(main.content.name_of(id), main.home.animal_middle(id))
		for i in 2:
			add.call("the giant crab's eye", main.crab.eye(i))
		if main.ashore.can_go():
			add.call("the beach", main.ashore.beach_middle())
	else:
		var area: Shore = main.ashore.part()
		var spots: Array = sim.state.places[area.place].spots
		for i in spots.size():
			if not spots[i].taken:
				add.call(spots[i].kind.replace("seed:", "seedling of "), area.pickup_nodes[i].global_position + Vector3(0, 0.15, 0))
		for part: Shore in main.shore.parts():
			for who: String in part.people:
				add.call(who.capitalize(), part.people[who].global_position + Vector3(0, 0.8, 0))
			for id: String in part.animals:
				add.call(main.content.name_of(id), part.animal_middle(id))
		if main.crabs.shell and is_instance_valid(main.crabs.shell):
			add.call("a small shell that rocks", main.crabs.shell.global_position)
		if main.crabs.spare and is_instance_valid(main.crabs.spare):
			add.call("a bigger empty shell", main.crabs.spare.global_position)
		add.call("the giant crab", main.crab.position + Vector3(0, 5, 0))
	return "\n".join(out)


## What a touch there would meet, in the order the game asks.
func why(at: Vector2) -> String:
	var from: Vector3 = main.view.project_ray_origin(at)
	var ray: Vector3 = main.view.project_ray_normal(at)
	var out := ["   label \"%s\"  mode %s" % [main.hud.label_at(at), MODES[main.mode]]]
	if main.mode == main.Mode.HOME:
		var thing: Dictionary = main.hands.thing_at(at)
		out.append("   thing %s, %.0f away; tile %s; nipper %s; eye %.0f" % [thing.get("id", "none"), main.hands.gap_to_thing, main.home.tile_under(from, ray), main.nipper.touched_by(at, thing), main.travel.eye_gap(at)])
		out.append("   you %.0f away, doing \"%s\"; beach %s, coast %s, place \"%s\", crab along the way %.1f" % [main.screen_gap(main.person.global_position + Vector3(0, 0.9, 0), at), main.person.action, main.ashore.beach_under(from, ray), main.ashore.coast_under(from, ray), main.travel.place_at(at), main.ashore.crab_along(from, ray)])
	return "\n".join(out)


## Every stretch of this visit with nothing new in it, longest first.
func gaps() -> String:
	var at := 0.0
	var out := []
	for each: Array in _new + [[_played - _came, "now"]]:
		if each[0] - at > 20.0:
			out.append([each[0] - at, at, each[1]])
		at = each[0]
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return "nothing new for: " + ", ".join(out.map(func(g: Array) -> String: return "%d s from %d:%02d (until %s)" % [g[0], int(g[1]) / 60, int(g[1]) % 60, g[2]]))


## Everything a home has ever met, as one flat list of names.
static func known(sim: Sim) -> Dictionary:
	var s: Dictionary = sim.state
	var out := {}
	for id: String in s.places:
		if int(s.places[id].visits) > 0:
			out["place " + id] = true
	for list: Array in [["person", s.people], ["wonder", s.wonders], ["choice", s.choices], ["dish", s.kitchen.recipes_utc], ["tide", s.tides.seen_utc]]:
		for id: String in list[1]:
			out["%s %s" % [list[0], id]] = true
	for i in int(s.tides.letters):
		out["letter %d" % i] = true
	for id: String in s.secrets + s.bag.keepsakes:
		out["kept " + id] = true
	for id: String in s.home.terraces:
		out["room " + id] = true
	for id: String in s.creatures:
		out["animal %s %s" % [id, s.creatures[id].step]] = true
	for item: Dictionary in Wardrobe.items(sim):
		out["clothes " + item.id] = true
	for p: Dictionary in s.home.plants:
		out["plant %s %s" % [p.id, "grown" if sim.is_grown(p) else "sown"]] = true
	for i: Dictionary in s.home.items:
		out["thing " + i.id] = true
	for id: String in s.crabs.book:
		out["crab " + id] = true
		for mark: String in s.crabs.book[id].stamps:
			if mark != "little":
				out["crab %s %s" % [id, mark]] = true
	for step: String in s.steps_seen:
		out["did " + step] = true
	for m: String in s.bag.materials:
		if int(s.bag.materials[m]) > 0:
			out["found " + m] = true
	for id: String in s.bag.seeds:
		out["seed " + id] = true
	for id: String in s.bag.gifts:
		out["picked " + id] = true
	if s.berg.place != null:
		out["iceberg"] = true
	return out


## Touches the nearest thing lying about, sliding the view to it first when it is out of sight.
func gather() -> void:
	if main.shore == null:
		return
	var area: Shore = main.ashore.part()
	var spots: Array = main.sim.state.places[area.place].spots
	var best := -1
	var near := INF
	for i in spots.size():
		var gap := Vector2(area.pickup_tile(i) - main.walker.tile).length()
		if not spots[i].taken and gap < near:
			near = gap
			best = i
	if best < 0:
		tell("   nothing left")
		return
	var at := func() -> Vector2: return main.view.unproject_position(area.pickup_nodes[best].global_position)
	if not Rect2(20, 90, 350, 620).has_point(at.call()):
		main.turn_towards(area.pickup_nodes[best].global_position)
		await quiet(1.5)
	var kind: String = spots[best].kind
	await obey(PackedStringArray(["tap", str(at.call().x), str(at.call().y)]))
	await quiet(4.0)
	tell("   %s at %s: %s" % [kind, at.call().round(), "got it" if spots[best].taken else "NOT TAKEN"])


func where() -> String:
	var out := []
	for uid: int in main.home.things:
		var thing: Dictionary = main.sim.by_uid(uid)
		if not thing.is_empty():
			out.append("   %s %s" % [thing.id, main.view.unproject_position(main.home.things[uid].global_position + Vector3(0, 0.3, 0)).round()])
	return "\n".join(out)


func tell(what: String) -> void:
	_log.store_line(what)
	_log.flush()


func touch(at: Vector2, down: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger + 5
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func slide_to(at: Vector2, from: Vector2, finger := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger + 5
	e.position = root.get_final_transform() * at
	e.relative = root.get_final_transform().basis_xform(at - from)
	Input.parse_input_event(e)
	Input.flush_buffered_events()
