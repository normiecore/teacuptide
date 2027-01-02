extends "res://tests/evening_kit.gd"
## The crab cart beside Long Sand (core/cart_run.gd, play/pastimes/carts.gd): how the load lies, a whole run there and back alone,
## and what is kept.
##   godot --headless --path game -s res://tests/carts_test.gd [-- FOLDER]

const LOOP := 142.0


func cart() -> Pastime:
	return pastime("carts")


## Only what is kept is drawn.
func picture(what: String) -> void:
	if pictures == "":
		return
	RenderingServer.render_loop_enabled = true
	await super(what)
	print("PICTURE %s: %d draws, %d triangles" % [what, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	RenderingServer.render_loop_enabled = false


## One trip by the rules alone. `plays` gives [lean, push, hold, touched].
func trip(load_: String, back: bool, n: int, plays: Callable) -> CartRun.Ride:
	var long := CartLoop.long()
	var ride := CartRun.Ride.new(load_, back, CartLoop.STALL if back else CartLoop.START, CartLoop.START + long if back else CartLoop.STALL, n, CartLoop.bend)
	var quickest := 0.0
	for i in 60 * 240:
		if ride.is_there():
			break
		var now: Array = plays.call(ride)
		ride.step(1.0 / 60.0, now[0], now[1], now[2], now[3])
		quickest = maxf(quickest, rad_to_deg(absf(CartLoop.bend(ride.s)) * ride.v))
	check(ride.is_there(), "%s gets there, back %s, trip %d" % [load_, back, n])
	check(quickest < CartRun.TURNS + 8.0, "no bend turns the view quickly: %.1f degrees a second" % quickest)
	return ride


func case_how_the_load_lies() -> void:
	await quiet_home([], [], "long_sand")
	CartLoop.read(main.island)
	var alone := [0, 0]
	var mate := [0, 0]
	var both := [0, 0]
	var against := 0
	var nobody := 0
	for one: Dictionary in CartRun.data.loads:
		for back: bool in [false, true]:
			for n in [0, 1, 2, 3, 4, 9]:
				var all: int = (one.back if back else one.there).size()
				var idle := trip(one.id, back, n, func(r: CartRun.Ride) -> Array: return [0.0, CartRun.answer(r) * 0.8, clampf(absf(r.sway) * 3.5, 0.0, 0.8), false])
				check(idle.on == all, "%s: nothing falls while nobody touches it, back %s, trip %d: %d of %d" % [one.id, back, n, idle.on, all])
				var left := trip(one.id, back, n, func(_r: CartRun.Ride) -> Array: return [0.0, 0.0, 0.0, false])
				nobody += all - left.on
				var calm := trip(one.id, back, n, func(r: CartRun.Ride) -> Array: return [0.0, CartRun.answer(r) * 0.8, clampf(absf(r.sway) * 3.5, 0.0, 0.8), true])
				mate[0] += calm.on
				mate[1] += all
				var good := trip(one.id, back, n, func(r: CartRun.Ride) -> Array: return [CartRun.answer(r) * 0.85, CartRun.answer(r) * 0.8, 0.8, true])
				both[0] += good.on
				if good.on < all:
					print("LOST by two who do it well: %s back %s trip %d %s" % [one.id, back, n, good.plan])
				both[1] += all
				var bad := trip(one.id, back, n, func(r: CartRun.Ride) -> Array: return [signf(r.sway + 0.01), 0.0, 0.0, true])
				against += all - bad.on
				var one_only := trip(one.id, back, n, func(r: CartRun.Ride) -> Array: return [0.0, 0.0, 0.0, true])
				alone[0] += one_only.on
				alone[1] += all
	print("CART kept: nobody at all lost %d, mate only %s, both %s, thumb down and nothing done %s, leaning the wrong way lost %d" % [nobody, mate, both, alone, against])
	check(both[0] == both[1], "two who do it well keep everything: %s" % [both])
	check(mate[0] >= mate[1] * 0.85, "one who does it well keeps nearly all: %s" % [mate])
	check(alone[0] < alone[1], "it isn't done by itself: %s" % [alone])
	check(against > 20, "leaning the wrong way costs something: %d" % against)
	for n in 30:
		check(CartRun.planned(false, 53.0, 123.0, n) == CartRun.planned(false, 53.0, 123.0, n), "the same for every phone")
		for f: Dictionary in CartRun.finds(false, 53.0, 123.0, n):
			check(f.kind in ["driftwood", "fibre", "shells"], "a find is a material")


## An iceberg can come to lie at the left end of any beach.
func case_clear_of_the_ice() -> void:
	var away := Vector2(CartLoop.STANDS.x - Iceberg.MIDDLE.x, CartLoop.STANDS.z - Iceberg.MIDDLE.z).abs()
	check(away.x > Iceberg.HALF.x + 1.9 or away.y > Iceberg.HALF.y + 1.9, "the cart stands beside it")
	check(Shore.LAYOUTS.long_sand[Shore.SPOTS.long_sand.carts[1]][Shore.SPOTS.long_sand.carts[0]] == "1", "and is got onto from the flat sand")


func case_what_is_kept() -> void:
	await quiet_home([], [], "long_sand")
	for one: Dictionary in Outings.all():
		check(pastime(Outings.part_of(one.id)).talks or one.id == "kayak", "friends can write while they are at %s" % one.id)  # Both hands are on a paddle.
	check(CartRun.next_load(sim) == "fruit" and CartRun.drinks(sim).is_empty() and CartRun.paints(sim) == ["red"], "at first there's fruit, one colour, and no new drink")
	check("cafe_juice" not in Cafe.menu(0.0, sim), "nor on the menu")
	check(CartRun.deliver(sim, "fruit", true) == {"drink": "cafe_juice", "paint": "teal"}, "the first load opens a drink and a colour")
	check("cafe_juice" in Cafe.menu(0.0, sim) and "cafe_juice" in Cafe.drinks(), "and it can be had")
	check(CartRun.next_load(sim) == "cups" and CartRun.paint_next(sim) == "teal" and CartRun.paint_next(sim) == "red", "then come the cups")
	var seen := {}
	for i in 20:
		var which := CartRun.next_load(sim)
		seen[which] = true
		CartRun.deliver(sim, which, false)
	check(seen.size() == CartRun.data.loads.size(), "every load has its turn: %s" % [seen.keys()])
	for one: Dictionary in CartRun.data.loads:
		for what: String in one.there + one.back:
			check(CartRun.data.things.has(what) and CartRun.data.called.has(what), "%s has a height and a name" % what)
		check(not one.has("drink") or not Kitchen.about(one.drink).is_empty() and one.drink in Cafe.data.by_cart, "%s can be made" % one.get("drink", ""))
	for bad: Variant in [null, 3, "x", [], {}, [null, 3, {"w": "x", "s": 1, "u": 1}, {"w": "cups", "s": "x", "u": 1}, {"w": "cups", "s": NAN, "u": 1}, {"w": "cups", "s": 1e30, "u": -1e30}]]:
		sim.state.quiet.carts = {"n": bad, "had": bad, "paint": bad, "lying": bad, "whole": bad}
		check(CartRun.brought(sim) >= 0 and CartRun.paint(sim) == "red" and CartRun.lying(sim, LOOP).size() <= 1 and CartRun.next_load(sim) == ("fruit" if not Friends.is_number(bad) else CartRun.next_load(sim)), "a damaged one is read: %s" % [bad])
		CartRun.deliver(sim, "fruit", true)
	sim.state.quiet.erase("carts")


## A thumb that does well what the seat is for.
func steers(seconds: float, done: Callable, name_ := "") -> void:
	var it := cart()
	await until(func() -> bool:
		if it.stage == it.GO:
			it._down = true
			it._x = CartRun.answer(it.ride)
			if it.ride.what() == "galah" and it.ride.since > 2.5:
				it._shoo()
		return done.call(), name_, seconds)
	it._down = false
	it._x = 0.0


func open_it() -> void:
	sim.state.quiet.outings = {}
	Outings.did(sim, "cafe", main.clock.now(), [])


func case_there_and_back() -> void:
	RenderingServer.render_loop_enabled = pictures == ""  # Needs --fixed-fps.
	await quiet_home([], [], "long_sand")
	await go_ashore()
	var it := cart()
	check(it.can_go() != "", "first a drink in the cafe")
	await picture("beach_shut")
	open_it()
	check(it.can_go() == "", "then it's open")
	check(main.screen_gap(it.to_see(), Vector2.ZERO) > 0.0 and it.to_see().is_finite(), "the cart stands on the beach")
	it.go_to()
	await until(func() -> bool: return it.on, "they walk there and get on", 40.0)
	await wait(1.5)
	check(is_instance_valid(it._mate) and it.seat == 0 and it._for_mate() == 1, "somebody from the cafe takes the load")
	await picture("start")
	it._swap()
	check(it.seat == 1 and it._for_mate() == 0, "or leans, if they swap")
	it._swap()
	it.next_step().do.call()
	check(it.stage == it.GO, "off it goes")
	await wait(4.0)
	await picture("go")
	var got := []
	for i in 3:
		await until(func() -> bool: return it.ride.now == i or it.stage != it.GO, "the %d. thing happens" % i, 60.0)
		got.append(it.ride.what())
		for k in 3:
			await steers(4.0, _after(1.4))
			await picture("%d_%s_%d" % [i, got[-1], k])
	check(got == ["gust", "birds", "bump"], "the first time it's the gentle ones: %s" % [got])
	await steers(90.0, func() -> bool: return it.stage == it.STALL, "it gets to the stall")
	check(CartRun.brought(sim) == 1 and CartRun.drinks(sim) == ["cafe_juice"] and Outings.times(sim, "carts") == 1, "and it counts")
	await wait(3.5)
	await picture("stall")
	await until(func() -> bool: return it.next_step().has("do"), "then they can go back")
	# Something lies beside the track on the way.
	it.next_step().do.call()
	await until(func() -> bool: return it._busy <= 0.0, "the other load is on")
	check(it.ride.on == it.ride.things.size() and it._load.size() == it.ride.on, "all of it: %d" % it._load.size())
	await wait(2.0)
	it._lying.clear()
	it.ride.on = it.ride.things.size()
	it._fill_cart()
	it.ride.lose()
	await wait(0.8)
	check(it._lying.size() == 1 and it._load.size() == it.ride.on, "what falls lies beside the track")
	await picture("fell")
	it._lying[0].s = fposmod(it.ride.s + 8.0, CartLoop.long())
	it._lying[0].node.transform = it._in_sand(it._lying[0])
	await wait(0.5)
	var at: Vector2 = main.view.unproject_position(it._lying[0].node.position + Vector3(0, 0.2, 0))
	await tap_at(at)
	check(it._lying.is_empty() and it.ride.on == it.ride.things.size(), "a touch on the way past brings it back: %s" % at)
	var had := 0
	for kind: String in CartRun.FINDS:
		had += int(sim.state.bag.materials.get(kind, 0))
	it._find(0)
	var has := 0
	for kind: String in CartRun.FINDS:
		has += int(sim.state.bag.materials.get(kind, 0))
	check(has == had + 1, "what lies about can be taken")
	await steers(120.0, func() -> bool: return it.stage == it.START, "and home again")
	await until(func() -> bool: return it.ride.load_ == "cups" and it._busy <= 0.0, "the next load is the cups", 20.0)
	await picture("home")
	it._paint_it()
	check(CartRun.paint(sim) == "teal", "and the cart can be painted")
	await picture("teal")
	it.back()
	await wait(1.0)
	check(not it.on and not is_instance_valid(it._root), "they get down")
	check(main.person.action == "" and main.person.grip.is_empty() and absf(main.person.basis.y.normalized().y - 1.0) < 0.01, "and stand on their own feet")
	check(it._beach().get_node("crab_cart").get_meta("painted", "") == "teal", "it stands on the beach in its new colour")
	await picture("after")


func _after(seconds: float) -> Callable:
	var ends: float = cart()._clock + seconds
	return func() -> bool: return cart()._clock >= ends


## Somebody who writes or looks away, all the way there.
func case_nobody_touches_it() -> void:
	RenderingServer.render_loop_enabled = pictures == ""  # Needs --fixed-fps.
	await quiet_home([], [], "long_sand")
	await go_ashore()
	open_it()
	var it := cart()
	it.start()
	await wait(1.0)
	it.next_step().do.call()
	main.hud.keyboard = func() -> float: return 300.0
	await wait(6.0)
	await picture("writes")
	await until(func() -> bool: return it.stage == it.STALL, "it gets there by itself", 120.0)
	check(it._lying.is_empty() and it.ride.on == it.ride.things.size(), "and nothing fell")
	main.hud.keyboard = main.hud._keyboard_now
	it.back()
	# With less movement the view stands still.
	main.view.still = true
	await wait(1.0)
	it.start()
	await wait(1.0)
	it.next_step().do.call()
	await wait(4.0)
	var at: Vector3 = main.view.position
	await wait(1.0)
	check(at.distance_to(main.view.position) < 0.05 or it.ride.s - it.ride.from > it.SIGHTS, "the view stands still: %s" % at)
	await picture("still")
	main.view.still = false
	it.back()
