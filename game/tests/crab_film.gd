extends "res://tests/film.gd"
## Films and pictures of the small crabs. Run as film.gd is, with one of: meet, house, garden, or a picture of the book:
## book, kind, unmet, card, mine, one. KINDS=a,b,c says which crabs are at home, KIND which one is met.


## Puts these kinds at home. Ages go round little, grown and grand.
static func fill(main: Node, kinds: Array, ages := ["little", "grown", "grand"]) -> void:
	var rules: Crabs = main.sim.crabs
	var now: float = main.clock.now()
	var usual := rules.rules
	rules.rules = usual.merged({"live_at_home_max": 99}, true)  # However many there are.
	rules.data.waiting.long_sand = {"kind": "", "glaze": 0, "from_utc": now, "met": true, "shell": ""}
	for i in kinds.size():
		rules.data.waiting.long_sand = {"kind": kinds[i], "glaze": i % 3, "from_utc": now, "met": false, "shell": ""}
		rules.meet("long_sand", now)
		var c := rules.bring_home("long_sand", now)
		c.age = ages[i % ages.size()]
		c.shell = ["smooth", "ridged"][i % 2] if c.age == "grand" else ""
		c.shared = {"little": 1, "grown": 5, "grand": 12}[c.age]
		rules._stamp(c)
	rules.rules = usual


func kinds() -> Array:
	return Array(OS.get_environment("KINDS").split(",")) if OS.has_environment("KINDS") else ["biscuit", "teacup", "garden", "reed", "stargazer", "berry"]


func garden() -> void:
	_on = false
	fill(main, kinds())
	main.view.zoom = float(OS.get_environment("ZOOM")) if OS.has_environment("ZOOM") else 0.75
	if OS.has_environment("LIGHT"):
		main.light_override = OS.get_environment("LIGHT")
	await wait(3.0)
	_on = true
	_every = float(OS.get_environment("EVERY")) if OS.has_environment("EVERY") else 1.5
	await wait(_every * 19.9)
	for p in main.crabs.at_home.pals:
		print(p.c.kind, " ", p.tile, " ", p.pose, " ", p.perch)


func meet() -> void:
	_on = false
	var kind := OS.get_environment("KIND") if OS.has_environment("KIND") else "stargazer"
	main.sim.crabs.data.waiting.long_sand = {"kind": kind, "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": "shell_ridged"}
	main.ashore.go_down()
	await wait(9.0)
	main.hud.hush()
	main.turn_towards(main.crabs.shell.global_position)
	await wait(1.5)
	_on = true
	_every = 0.3
	await tap(on_screen(main.crabs.shell.global_position + Vector3(0, 0.15, 0)))
	await wait(9.0)
	if main.hud._sheet == null:
		print("no choice came up")
		return
	for b: Button in main.hud._sheet.find_children("*", "Button", true, false):
		if b.text == "Bring it home":
			b.pressed.emit()
	await wait(5.0)


func house() -> void:
	_on = false
	fill(main, kinds().slice(0, int(OS.get_environment("N")) if OS.has_environment("N") else 3), ["grown", "little", "little"])
	var rules: Crabs = main.sim.crabs
	for c: Dictionary in rules.mine():
		c.shared = 20
	main.sim.put_away(main.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "bench")[0])
	main.sim.state.bag.stored_items.append({"id": "shell_smooth", "from_place": "long_sand", "skin": null})
	var item: Dictionary = main.sim.place_stored("shell_smooth", Vector2i(3, 4), 0, main.clock.now())
	if item.is_empty():
		print("no room for the shell")
	main.home.refresh()
	await wait(3.0)
	for c: Dictionary in rules.mine():
		c.ready_utc = main.clock.now() - 1.0
	_on = true
	_every = 0.3
	await wait(12.0)


func _page(what: String, id := "") -> void:
	_on = false
	fill(main, ["biscuit", "teacup", "garden", "reed", "stargazer", "berry", "musicbox", "pebble"])
	main.crabs.open_book("mine" if what == "mine" else "kinds")
	await wait(0.3)
	match what:
		"kind": main.crabs.book.show_kind(id)
		"card": main.crabs.book.show_card(id)
		"one": main.crabs.book.show_crab(2)
	await wait(0.5)
	_on = true
	_every = 0.1
	_next = 0.0
	await wait(0.1)


func book() -> void:
	await _page("")


func kind() -> void:
	await _page("kind", "garden")


func unmet() -> void:
	await _page("kind", "ember")


func card() -> void:
	await _page("card", "stargazer")


func mine() -> void:
	await _page("mine")


func one() -> void:
	await _page("one")


## The nook and both big shells, close to.
func nook() -> void:
	_on = false
	fill(main, ["berry", "bell"])
	for l: Array in [["bench", "crab_nook"], ["pot", "shell_smooth"], ["flat_stone", "shell_ridged"]]:
		for item: Dictionary in main.sim.state.home.items.duplicate():
			if item.id == l[0]:
				var tile := Sim.tile_of(item)
				main.sim.put_away(item)
				main.sim.state.bag.stored_items.append({"id": l[1], "from_place": "long_sand", "skin": null})
				main.sim.place_stored(l[1], tile, 0, main.clock.now())
				break
	main.home.refresh()
	main.view.zoom = 0.45
	await wait(2.0)
	_on = true
	_every = 0.8
	await wait(2.0)


## A crab beside the player is patted: first as a stranger, then as an old friend. DAYS says how many days they have shared.
func patted() -> void:
	_on = false
	fill(main, kinds().slice(0, 2), ["grown", "little"])
	for c: Dictionary in main.sim.crabs.mine():
		c.shared = int(OS.get_environment("DAYS")) if OS.has_environment("DAYS") else 9
	await wait(2.5)
	var group: SmallCrabs = main.crabs.at_home
	var p: SmallCrabs.Pal = group.pals[0]
	var by := Vector2i(1, 5)
	for y in range(-2, 7):
		for x in range(0, 6):
			var t := Vector2i(x, y)
			if group.is_free(t, p) and group.is_free(t + Vector2i(0, 1), p) and main.sim.terrace_of(t) == main.sim.terrace_of(t + Vector2i(0, 1)):
				by = t
	p.tile = by + Vector2i(0, 1)
	p.node.position = main.home.tile_middle(p.tile)
	main.walker.enter(by, main.home.tile_middle, main.open_at_home)
	await wait(0.2)
	group.come(p, {"for": 30.0})
	closely(func() -> Vector3: return p.node.position)
	await wait(2.5)
	closely(func() -> Vector3: return p.node.position)
	await wait(1.5)
	_on = true
	_every = 0.5
	if OS.has_environment("FOOT"):
		group.come(p, {"pose": "foot", "for": 30.0})
	else:
		main.crabs.pet(p)
	await wait(4.0)
	main.crabs.fed("pigface", on_screen(p.middle()), on_screen(p.middle())) if OS.has_environment("FEED") else null
	await wait(5.0)


## The camera on a place at home, near enough to judge how a crab moves.
func closely(where: Callable) -> void:
	main._close_for = 999.0
	main._close_on = (where.call() as Vector3) + Vector3(0, 0.3, 0)
	main.view.zoom = float(OS.get_environment("ZOOM")) if OS.has_environment("ZOOM") else 0.7
	main.view.tilt = 0.2


## Whatever they are asked to play together, from start to end: tag, follow, hats, climb, heap, dance, noses or berry.
func together() -> void:
	_on = false
	fill(main, kinds())
	main.view.zoom = 0.9
	await wait(3.0)
	var group: SmallCrabs = main.crabs.at_home
	if OS.has_environment("LIGHT"):
		main.light_override = OS.get_environment("LIGHT")
	print("begins: ", group.games.begin(OS.get_environment("PLAY")))
	await wait(float(OS.get_environment("AFTER")) if OS.has_environment("AFTER") else 1.0)
	closely(func() -> Vector3: return group.games.middle())
	_on = true
	_every = float(OS.get_environment("EVERY")) if OS.has_environment("EVERY") else 0.5
	for i in 20:
		await wait(_every)
		if group.games.game != "":
			closely(func() -> Vector3: return group.games.middle())
	print("now: ", group.games.game, " ", group.pals.map(func(p: SmallCrabs.Pal) -> String: return "%s %s" % [p.c.kind, p.pose]))


## One crab's way goes past another that is fast asleep. AGES=grown,grown says how big they are, LEAP=1 has no stop on top.
func over() -> void:
	_on = false
	fill(main, kinds().slice(0, 2), Array(OS.get_environment("AGES").split(",")) if OS.has_environment("AGES") else ["grown", "little"])
	await wait(2.0)
	var group: SmallCrabs = main.crabs.at_home
	for item: Dictionary in main.sim.state.home.items.duplicate():
		main.sim.put_away(item)
	main.home.refresh()
	group._climb_in = 99.0 if OS.has_environment("LEAP") else 0.0
	main.walker.enter(Vector2i(3, 0), main.home.tile_middle, main.open_at_home)
	main.nipper._place(Vector2i(0, 5))
	group._open = func(t: Vector2i) -> bool: return t.y == 2 and t.x >= 0 and t.x < 6  # A narrow way, so there is no going round.
	group._find = func(from: Vector2i, ends: Dictionary, avoid: Dictionary) -> Array[Vector2i]:
		var way: Array[Vector2i] = []
		for x in range(from.x + 1, 6):
			if avoid.has(Vector2i(x, 2)):
				break
			way.append(Vector2i(x, 2))
			if ends.has(Vector2i(x, 2)):
				return way
		return [] as Array[Vector2i]
	for i in 2:
		var p := group.pals[i]
		p.path.clear()
		p.hop = {}
		p.tile = Vector2i(3 if i == 0 else 1, 2)
		p.node.position = main.home.tile_middle(p.tile)
		group.set_pose(p, "nap" if i == 0 else "", 60.0)
	closely(func() -> Vector3: return group.pals[0].node.position)
	await wait(1.0)
	_on = true
	_every = float(OS.get_environment("EVERY")) if OS.has_environment("EVERY") else 0.25
	group.go(group.pals[1], Vector2i(5, 2), {"for": 9.0})
	await wait(_every * 29.9)


## Not one tile is left free, and everybody has to be somewhere.
func packed() -> void:
	_on = false
	fill(main, kinds())
	await wait(2.0)
	main.crabs.at_home._open = func(_t: Vector2i) -> bool: return false
	main.view.zoom = float(OS.get_environment("ZOOM")) if OS.has_environment("ZOOM") else 0.75
	await wait(4.0)
	_on = true
	_every = 2.0
	await wait(19.9)
