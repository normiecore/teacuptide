extends "res://tests/alongside_test.gd"
## The crab cart with friends. Ann lives here, Ben and Cat are over and on the beach with her.
##   godot --headless --path game -s res://tests/carts_together_test.gd


func _initialize() -> void:
	OS.set_environment("PLACE", "long_sand")
	await set_up(["ann", "ben", "cat"])
	await play([start, down_there, climb_up, off_they_go, something_falls, at_the_stall, one_joins_late, swaps, rubbish, leader_leaves])
	finish("Carts together test")


func cart(who: String) -> Pastime:
	return pastime(who, "carts")


func climb_up() -> void:
	light("day", 12.0)
	Outings.did(phones.ann.sim, "cafe", 1000.0, [])
	hush("ann")
	hush("ben")
	cart("ann").start()
	await until(func() -> bool: return cart("ann").on, "Ann gets on")
	check(cart("ann")._mate != null, "somebody from the cafe is with her")
	await until(func() -> bool: return with("ben").who.get("ann", "") == "carts", "Ben knows where she is")
	await until(func() -> bool: return phones.ben.main.together.answers.is_up(), "and is offered to come")
	check(cart("ben").may_join(), "though he has never had a coffee there")
	hush("ben")
	cart("ben").go_to()
	await until(func() -> bool: return cart("ben").on, "he gets on", 40.0)
	await until(func() -> bool: return cart("ann")._friends.get("ben", {}).get("n", -1) == cart("ben").seat and cart("ben")._friends.get("ann", {}).get("n", -1) == cart("ann").seat, "each knows where the other sits")
	check(cart("ann").seat != cart("ben").seat and cart("ann").leans(cart("ann").seat) != cart("ben").leans(cart("ben").seat), "one leans and one holds the load")
	check(not is_instance_valid(cart("ann")._mate) and not is_instance_valid(cart("ben")._mate), "nobody else is needed")
	check(cart("ann")._leads() and not cart("ben")._leads(), "Ann's phone works it out")


func drive(who: String, x := INF) -> void:
	var it := cart(who)
	it._down = true
	it._x = CartRun.answer(it.ride) if x == INF else x


func off_they_go() -> void:
	cart("ben").next_step().do.call()
	await until(func() -> bool: return cart("ann").stage == cart("ann").GO and cart("ben").stage == cart("ben").GO, "Ben sets off, and both go")
	var worst := [0.0, 0.0]
	await until(func() -> bool:
		drive("ann")
		drive("ben")
		worst[0] = maxf(worst[0], absf(cart("ann").ride.s - cart("ben").ride.s))
		worst[1] = maxf(worst[1], absf(cart("ann").ride.sway - cart("ben").ride.sway))
		return cart("ann").ride.s > CartLoop.START + 24.0, "along the track", 60.0)
	check(worst[0] < 3.0, "they are at the same place: %.2f m apart at most" % worst[0])
	check(cart("ann")._friends.ben.h and cart("ben")._friends.ann.h, "and see that the other has a thumb down")
	check(cart("ann").ride.on == 4 and cart("ben").ride.on == 4, "everything is still on")
	var guest: Company.Guest = phones.ann.main.together.company.people.ben
	check(guest.person.visible and guest.person.global_position.distance_to(cart("ann")._cart.global_position) < 2.5, "Ann sees Ben on the cart")
	check(not phones.cat.main.together.company.people.ben.person.visible, "and Cat on the beach sees nobody")


func something_falls() -> void:
	cart("ann").ride.lose()
	await until(func() -> bool: return cart("ben")._lying.size() == 1 and cart("ben")._load.size() == 3, "what falls, falls for both")
	check(cart("ann")._lying.size() == 1 and cart("ann")._lying[0].w == cart("ben")._lying[0].w, "the same thing")
	await wait(1.5)
	cart("ben")._grab(cart("ben")._lying[0])
	await until(func() -> bool: return cart("ann")._lying.is_empty() and cart("ann").ride.on == 4, "Ben grabs it, and it is back for Ann")
	await wait(1.5)
	check(cart("ben").ride.on == 4 and cart("ben")._load.size() == 4, "and for him")
	var was: int = CartRun.FINDS.reduce(func(n: int, k: String) -> int: return n + int(phones.ann.sim.state.bag.materials.get(k, 0)), 0)
	cart("ben")._find(0)
	await until(func() -> bool: return CartRun.FINDS.reduce(func(n: int, k: String) -> int: return n + int(phones.ann.sim.state.bag.materials.get(k, 0)), 0) == was + 1, "what one picks up, both have")
	# Ben writes. The cart goes on.
	cart("ben")._down = false
	cart("ben")._x = 0.0
	var t: Together = phones.ben.main.together
	t.door.may_write = true
	phones.ann.main.together.door.may_write = true
	await until(func() -> bool: return t._button.visible and t._button.modulate.a > 0.9, "the speech button is there")
	await picture("ben", "carts_button")
	await tap_at("ben", t._button.position + t._button.size * 0.5)
	await until(func() -> bool: return phones.ben.main.hud.is_open(), "it opens the line")
	check(cart("ben").on and not cart("ben")._down, "and doesn't lean the cart")
	hush("ben")


func at_the_stall() -> void:
	await until(func() -> bool:
		drive("ann")
		return cart("ann").stage == cart("ann").STALL and cart("ben").stage == cart("ben").STALL, "both get to the stall", 90.0)
	cart("ann")._down = false
	for who: String in ["ann", "ben"]:
		check(CartRun.brought(phones[who].sim) == 1 and Outings.times(phones[who].sim, "carts") == 1, "it counts for %s" % who)
	check("cafe_juice" in CartRun.drinks(phones.ben.sim), "and opens the drink at Ben's own cafe")
	check(not phones.ben.sim.state.quiet.carts.has("lying"), "but what lies about at Ann's isn't kept at his home")


func one_joins_late() -> void:
	away("cat").go_down()
	await until(func() -> bool: return phones.cat.main.shore != null and phones.cat.main.mode == phones.cat.main.Mode.VISITING, "Cat goes down to the beach", 40.0)
	hush("cat")
	check(cart("cat").may_join(), "Cat may")
	cart("cat").go_to()
	await until(func() -> bool: return cart("cat").on and cart("cat").stage == cart("cat").STALL, "Cat gets on at the stall, where they are", 40.0)
	await until(func() -> bool: return cart("cat").seat == 2 and cart("ann")._friends.get("cat", {}).get("n", -1) == 2, "in the back")
	check(CartRun.brought(phones.cat.sim) == 0, "but didn't bring it")
	await until(func() -> bool: return cart("ann").next_step().has("do"), "they can go back")
	cart("ann").next_step().do.call()
	await until(func() -> bool: return ["ann", "ben", "cat"].all(func(w: String) -> bool: return cart(w).stage == cart(w).GO and cart(w).ride.back), "and all three do")
	await until(func() -> bool:
		drive("ann")
		return cart("ann").stage == cart("ann").START and cart("ben").stage == cart("ben").START and cart("cat").stage == cart("cat").START, "home again", 120.0)
	cart("ann")._down = false
	await until(func() -> bool: return ["ann", "ben", "cat"].all(func(w: String) -> bool: return cart(w).ride.load_ == "cups" and cart(w)._busy <= 0.0 and cart(w)._load.size() == 4), "the same new load for everybody", 20.0)


func swaps() -> void:
	var was: int = cart("ben").seat
	cart("ann")._swap()
	await until(func() -> bool: return cart("ann").seat == 1 and cart("ben").seat == 0, "Ann and Ben change seats")
	await wait(1.5)
	check(was == 1 and cart("cat")._friends.ann.n == 1 and cart("cat")._friends.ben.n == 0, "and Cat sees it")


func rubbish() -> void:
	for bad: Variant in NONSENSE:
		for key: String in ["n", "r", "o", "x", "h", "g", "b", "d", "q", "z", "c", "s", "v", "y", "f", "m", "go", "fell", "got", "find", "shoo", "swap"]:
			with("ben").tell("carts", {"n": 1, "r": 5, "o": 99999, "g": 1, "d": "cups", "s": 60}.merged({key: bad}, true))
			with("cat").tell("carts", {key: bad})
	await wait(1.5)
	check(cart("ann").on and cart("ben").on and is_finite(cart("ann").ride.s) and is_finite(cart("ann").ride.sway), "nonsense is passed over")
	for who: String in ["ann", "ben", "cat"]:
		cart(who)._tell_all()
	await wait(2.0)


func leader_leaves() -> void:
	cart("ann").back()
	await until(func() -> bool: return not cart("ben")._friends.has("ann") and not cart("cat")._friends.has("ann"), "the others see Ann get down")
	check(cart("ben")._leads() != cart("cat")._leads(), "one of the two works it out now")
	check(phones.ann.main.person.action == "", "and she is on her feet")
	if cart("ben").stage == cart("ben").START:
		cart("ben")._set_off()
	await until(func() -> bool: return cart("ben").stage == cart("ben").GO and cart("cat").stage == cart("cat").GO, "and they go on")
	await wait(3.0)
	check(absf(cart("ben").ride.s - cart("cat").ride.s) < 3.0, "side by side")
	for who: String in ["ben", "cat"]:
		cart(who).back()
	await wait(1.0)
	check(not cart("ben").on and not cart("cat").on, "all are down")
