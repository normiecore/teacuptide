extends "res://tests/work_views.gd"
## Every closer view at home, beside a house and among plants, from both sides: it is seen from where the player is or from its
## own front, never from inside or behind anything, whoever works isn't in the way, and afterwards everything is as it was.

const BY_HAND := ["make", "find", "flowers", "wheel"]  ## Seen from where they stand or sit.
const NOT_THEM := BY_HAND + ["loom", "shelf", "cabinet", "table", "tiles", "chest"]  ## They aren't in these pictures.


func play() -> void:
	ready_up()
	for scene_: String in ["walled", "open"]:
		scene = scene_
		for what: String in WHAT:
			for side: int in ([0] if scene == "open" or what in ["tray", "knit"] else [0, 1]):
				lay_out(what)
				await look(what, side)


func look(what: String, side: int) -> void:
	var called := "%s, %s from side %d" % [what, scene, side]
	var it := thing(STANDS[what])
	main.walker.enter(main.free_tile_near(Vector2i(2, 3 if side == 0 else 1)), main.home.tile_middle, main.open_at_home)
	main.view.recentre()
	main.view.cut()
	await wait(0.5)
	var there := seen()
	begin(what, it)
	await until(func() -> bool: return main.view.shot == "framed" and not main.view.is_leaving() and main.view.held <= 0.0, "%s: the view has come" % called)
	await wait(1.0)
	var eye: Vector3 = main.view.global_position
	var at: Vector3 = main.close.node.global_position + main.close._middle if main.close.has_view() else (main.pastimes.now.look_from.at as Callable).call()
	check(main.close.is_at_work() == (what in BY_HAND + ["loom"]), "%s: by the one rule for work" % called)
	if what in BY_HAND:
		var a: Vector3 = eye - at
		var b: Vector3 = main.person.global_position - at
		var off_ := absf(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z)))
		check(off_ < 0.95, "%s: from where they are, and not %d degrees off" % [called, roundi(rad_to_deg(off_))])
	if what in NOT_THEM:
		check(not main.person.visible, "%s: they aren't in the picture" % called)
	clear(called, int(it.uid), eye, at)
	await end()
	await until(func() -> bool: return main.view.shot == "home" and not main.view.is_leaving() and main.view.held <= 0.0, "%s: the view goes back" % called)
	await wait(0.5)
	check(main.person.visible, "%s: they are there again" % called)
	check(seen() == there, "%s: and so is all the rest" % called)
	check(absf(main.view.zoom - 1.0) < 0.02 and absf(wrapf(main.view.turn, -PI, PI)) < 0.02 and main.view.slide.length() < 0.05, "%s: seen as before" % called)


## Which things and houses are in the picture.
func seen() -> Dictionary:
	var out := {}
	for uid: int in main.home.things:
		out[uid] = main.home.things[uid].visible
	for g: Dictionary in main.home.houses._groups.values():
		out["house %s" % [g.tiles[0]]] = g.node.visible
	return out


## Nothing is round the eye, and nothing between it and the work.
func clear(called: String, mine: int, eye: Vector3, at: Vector3) -> void:
	for uid: int in main.home.things:
		var node: Node3D = main.home.things[uid]
		if uid == mine or not node.visible:
			continue
		var room := CloseUp.room_of(node)
		check(room.size.y <= ClearWay.LOW or not room.has_point(eye) and not room.intersects_segment(eye, eye.lerp(at, 0.9)), "%s: %s is in the way" % [called, sim.by_uid(uid).id])
	for g: Dictionary in main.home.houses._groups.values():
		if not g.node.visible:
			continue
		for t: Vector2i in g.tiles:
			var middle: Vector3 = main.home.tile_middle(t)
			var room: AABB = main.home.global_transform * AABB(Vector3(middle.x - 0.5, g.top, middle.z - 0.5), Vector3(1, HouseView.STOREY, 1))
			check(not room.has_point(eye) and not room.intersects_segment(eye, eye.lerp(at, 0.9)), "%s: a house is in the way" % called)
