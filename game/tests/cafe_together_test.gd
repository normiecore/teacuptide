extends "res://tests/alongside_test.gd"
## Friends at one table in the penguins' cafe. Ann lives here, Ben and Cat are over and on the beach with her.
##   godot --headless --path game -s res://tests/cafe_together_test.gd


func _initialize() -> void:
	OS.set_environment("PLACE", "river_mouth")
	await set_up(["ann", "ben", "cat"])
	await play([start, down_there, comes_along, served, same_chair, rubbish, leaves, host_out])
	finish("Cafe together test")


func cafe(who: String) -> Pastime:
	return pastime(who, "cafe")


func seat_of(eyes: String, friend: String) -> int:
	return cafe(eyes)._friends.get(friend, {"s": -9}).s


func comes_along() -> void:
	light("day", 12.0)
	for who in ["postie", "holiday"]:
		phones.ann.sim.state.people[who] = {"talks": 2}
	hush("ann")
	hush("ben")
	cafe("ann").go_to()
	await until(func() -> bool: return cafe("ann").on, "Ann goes in")
	await until(func() -> bool: return with("ben").who.get("ann", "") == "cafe", "Ben knows where she is")
	await until(func() -> bool: return phones.ben.main.together.answers.is_up(), "and is offered to come")
	await until(func() -> bool: return not phones.ben.main.together.company.people.ann.person.visible, "from the beach she is not to be seen")
	hush("ben")
	cafe("ben").go_to()
	await until(func() -> bool: return cafe("ben").on and cafe("ann")._friends.has("ben"), "he comes in", 30.0)
	await until(func() -> bool: return cafe("ben")._people.size() == cafe("ann")._people.size(), "the same people are in, whoever's phone it is")
	check(cafe("ben")._people.keys() == cafe("ann")._people.keys(), "the very same")
	await until(func() -> bool: return phones.ann.main.together.company.people.ben.person.visible, "Ann sees him by the counter")
	await picture("ann", "c_stands")


func served() -> void:
	cafe("ann")._order("cafe_coffee")
	await until(func() -> bool: return cafe("ann").seat == 0 and seat_of("ben", "ann") == 0, "Ann sits by the window")
	cafe("ben")._order("cafe_matcha")
	await until(func() -> bool: return cafe("ben").seat == 1 and seat_of("ann", "ben") == 1, "and Ben across from her")
	await until(func() -> bool: return cafe("ann")._served and cafe("ben")._served, "both are served")
	await until(func() -> bool: return cafe("ann")._cups.has(1) and cafe("ben")._cups.has(0), "each sees the other's cup")
	var ben: Node3D = phones.ann.main.together.company.people.ben.person
	check(ben.global_position.distance_to(cafe("ann")._root.global_transform * CafeModels.chair(1)) < 0.7, "he sits on his chair")
	check(phones.ann.main.view.is_position_in_frustum(ben.face()), "and Ann has his face before her")
	await wait(1.0)
	await picture("ann", "c_ann")
	await picture("ben", "c_ben")
	check(cafe("ann").also().get("say", "") == Cafe.data.words.cheers, "they can clink")
	cafe("ann").also().do.call()
	await wait(0.5)
	await picture("ben", "c_clink")
	cafe("ben").next_step().do.call()
	await until(func() -> bool: return cafe("ann")._in_hand.has("ben"), "Ann sees him drink")
	await picture("ann", "c_drinks")
	for i in cafe("ann").SIPS:
		await until(func() -> bool: return cafe("ann").next_step().has("do"), "Ann can drink")
		cafe("ann").next_step().do.call()
	await until(func() -> bool: return cafe("ann").drink == "", "her cup is empty")
	check(phones.ann.sim.state.kitchen.recipes_utc.has("cafe_coffee"), "and she has the recipe, for having had it with a friend")
	check(not phones.ben.sim.state.kitchen.recipes_utc.has("cafe_coffee"), "which is hers")
	await until(func() -> bool: return not cafe("ben")._cups.has(0), "and Ben sees it gone")


## Two who sit down in the same moment.
func same_chair() -> void:
	cafe("ben").leave()
	cafe("ann").leave()
	await wait(1.5)
	cafe("ann").start()
	cafe("ben").start()
	await wait(1.5)
	cafe("ann")._order("cafe_coffee")
	cafe("ben")._order("cafe_coffee")
	await wait(3.0)
	await until(func() -> bool: return cafe("ann").seat >= 0 and cafe("ben").seat >= 0 and cafe("ann").seat != cafe("ben").seat, "each has a chair: %d %d" % [cafe("ann").seat, cafe("ben").seat])
	await until(func() -> bool: return seat_of("ann", "ben") == cafe("ben").seat and seat_of("ben", "ann") == cafe("ann").seat, "and both agree")
	await until(func() -> bool: return cafe("ann")._served and cafe("ben")._served, "and both are served", 30.0)


func rubbish() -> void:
	for bad: Variant in NONSENSE:
		for key: String in ["s", "r", "d", "l", "in", "clink"]:
			cafe("ann").heard("ben", {"w": "cafe", "s": 2, "d": "cafe_matcha", "l": 2, key: bad})
			cafe("ben").heard("ann", {"w": "cafe", "s": 2, "d": "cafe_matcha", "l": 2, key: bad})
			await process_frame
	check(cafe("ann").on and cafe("ben").on and cafe("ben")._people.size() <= Cafe.MOST_IN, "nonsense from another phone does nothing")
	await wait(4.0)


func leaves() -> void:
	cafe("ben").leave()
	await until(func() -> bool: return not cafe("ann")._friends.has("ben"), "Ann sees him go")
	await until(func() -> bool: return cafe("ann")._cups.keys().all(func(c: int) -> bool: return c == cafe("ann").seat or c < 0), "and his cup with him")
	await wait(1.0)
	var ben: Company.Guest = phones.ann.main.together.company.people.ben
	check(ben.person.global_position.y < 20.0, "he is out on the beach, and she in here")
	check(phones.ben.main.person.visible, "on his own phone he stands there")
	cafe("ann").leave()
	await until(func() -> bool: return phones.ann.main.together.company.people.ben.person.visible and phones.ben.main.together.company.people.ann.person.visible, "outside they see each other again")


## The visit ends while a guest sits in there.
func host_out() -> void:
	cafe("ben").start()
	await wait(1.0)
	cafe("ben")._order("cafe_coffee")
	await wait(2.0)
	phones.ben.main.together.stop()
	await wait(4.0)
	check(not cafe("ben").on and phones.ben.main.person.visible, "he is home, and on his feet")
