extends "res://tests/together_test.gd"
## A touch on any kind of ground at a friend's walks there, as it does at home (case_every_ground_is_walked in hold_ground_test.gd). Nothing hops, nothing shows its edges and nobody
## reads a name: laid grass and boards, what was drawn with Build, paths, rugs and edging.
##   scripts/test.py ground_taps

const SPOT := Vector2i(3, 2)
const PAST := Vector2i(6, 2)  ## Past the edge of the first terrace, where boards are laid.

var laid := {}  ## What is being touched: {id, tile, uid}.


func _initialize() -> void:
	await set_up(["ann", "ben"])
	var sim: Sim = phones.ann.sim
	for item: Dictionary in sim.state.home.items.duplicate():
		if not Groundwork.is_drawn(item):
			sim.put_away(item)
	sim.state.home.plants = []
	for id: String in sim.content.objects:
		sim.mark_seen("named:" + id)
	phones.ann.main.home.refresh()
	await gather(["ben"])
	phones.ann.main.walker.go([Vector2i(0, 1)] as Array[Vector2i], true)
	var kinds := grounds()
	for each: Array in kinds:
		lay(each[0], each[1], each[2])
		await until(func() -> bool: return away("ben").home.things.has(int(laid.uid)), "%s is there for Ben" % each[0])
		await wait(1.0)
		await walks("ben")
		if main_layer(each[0]) == Content.LAND and each[2] == "by hand":
			await held_quiet()
		take_up()
	print("%d kinds of ground were touched at a friend's" % kinds.size())
	finish("Ground taps test")


## [id, tile, how it is laid]. Every kind there is, so that a new one is touched here too.
func grounds() -> Array:
	var out := [[Land.BOARDS, PAST, "by hand"], [Land.LAWN, PAST, "by hand"], [Land.BOARDS, PAST, "drawn"], [Land.LAWN, PAST, "drawn"]]
	for surface: String in Groundwork.COST:
		if surface not in ["boards", "grass", "water"]:  # Those are above, and nobody walks into a pond.
			out.append([Groundwork.id_of(surface), SPOT, "drawn"])
	var content: Content = phones.ann.sim.content
	for id: String in content.objects:
		if content.layer_of(id) == Content.GROUND and not ObjectModels.is_seat(id) and id != Friends.BLANKET or content.layer_of(id) == Content.RIM and not Inner.is_wall(id):
			out.append([id, SPOT, "by hand"])
	return out


func lay(id: String, tile: Vector2i, how: String) -> void:
	var sim: Sim = phones.ann.sim
	laid = {"id": id, "uid": int(sim.state.home.next_uid), "tile": [tile.x, tile.y], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": phones.ann.main.clock.now() - 9000.0, "placed_at": "long_sand", "memory": null}
	if how == "drawn":
		laid.back = {"fibre": 1}
	sim.state.home.next_uid = int(sim.state.home.next_uid) + 1
	sim.state.home.items.append(laid)
	sim.dirty = true
	phones.ann.main.home.refresh()


func take_up() -> void:
	phones.ann.sim.state.home.items.erase(laid)
	Land.forget()
	phones.ann.main.home.refresh()


## The ground itself, or for edging the edge: that is what is thin, and was touched by mistake.
func middle(who: String) -> Vector2:
	var main: Node = phones[who].main
	var home: Home = main.here_home()
	var at := home.to_global(home.tile_middle(Sim.tile_of(laid)))
	if main.content.layer_of(laid.id) == Content.RIM:
		at = home.things[int(laid.uid)].global_transform * (ObjectModels.touch_points(laid.id)[0] as Vector3)
	return on_screen(who, at)


func walks(who: String) -> void:
	var main: Node = phones[who].main
	var called := "%s (%s), touched by %s" % [laid.id, "drawn" if laid.has("back") else "by hand", who]
	var tile := Sim.tile_of(laid)
	main.walker.go([tile - Vector2i(1, 2)] as Array[Vector2i], false)
	await until(func() -> bool: return not main.walker.is_walking(), "they stand a little way off")
	main.hud.say("", 0.0)
	main.nipper.body.visible = false
	away(who).pals.pals.clear()  # Whoever stands in front is what a touch is for.
	main.here_home().animals.values().map(func(a: Node3D) -> void: a.visible = false)
	send_off(who, tile)
	var before: Vector2i = main.walker.tile
	var node: Node3D = main.here_home().things[int(laid.uid)]
	await calm(who)
	# Turned until nobody stands in front of it.
	await tap_clear(who, middle.bind(who))
	var hopped := false
	for i in 20:
		await process_frame
		hopped = hopped or is_instance_valid(node) and not node.scale.is_equal_approx(Vector3.ONE)
	check(not hopped, "nothing hops: " + called)
	check(main.hud.toast_text() == "", "and nothing is said: %s: \"%s\"" % [called, main.hud.toast_text()])
	await wait(0.3)
	await until(func() -> bool: return not main.walker.is_walking(), "the walk ends")
	var off: int = (main.walker.tile - tile).length_squared()
	check(main.walker.tile != before and off <= (1 if main.content.layer_of(laid.id) == Content.RIM else 0), "they walk there: %s, from %s to %s, for %s" % [called, before, main.walker.tile, tile])


## The four small ones march about by themselves, and may stop on what is to be touched. They stand as far off as they can.
func send_off(who: String, tile: Vector2i) -> void:
	var line: Crablets = phones[who].main.here_home().crablets()
	if line:
		var all: Array = line.home.sim.tiles_of(line.home.sim.terrace_of(line.middle))
		all.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - tile).length_squared() > (b - tile).length_squared())
		line.settle(all[0])
		line._next = 999.0


func main_layer(id: String) -> int:
	return phones.ann.sim.content.layer_of(id)


## Holding it is for whoever lives there. A guest gets no buttons and lifts nothing.
func held_quiet() -> void:
	var main: Node = phones.ben.main
	main.walker.go([Vector2i(2, 0)] as Array[Vector2i], false)
	await wait(2.0)
	touch("ben", middle("ben"), true)
	await wait(1.0)
	check(main.arrange.tokens.is_empty() and not main.hands.busy(), "%s held by a guest brings up nothing" % laid.id)
	touch("ben", middle("ben"), false)
	await wait(0.5)
	main.hud.say("", 0.0)
