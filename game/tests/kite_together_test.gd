extends "res://tests/alongside_test.gd"
## Up with the kite with friends: two to a swing, a second kite behind for the third, off together, and down whenever anybody
## likes. Ann lives here, Ben and Cat are over.
##   godot --headless --path game -s res://tests/kite_together_test.gd


func _initialize() -> void:
	OS.set_environment("PLACE", "grass_shoulder")
	await set_up(["ann", "ben", "cat"])
	await play([start, down_there, sit_down, off_together, writing, a_third, seeds, one_down, rubbish])
	finish("Kite together test")


func kite(who: String) -> Pastime:
	return pastime(who, "kite")


func stand(who: String, at: Vector2i) -> void:
	var main: Node = phones[who].main
	main.walker.enter(at, main.shore.at, main.shore.can_walk)
	hush(who)


func to(who: String, t: float) -> void:  # Nobody waits a minute and a half in a test.
	kite(who).t = t
	kite(who)._tell()


func sit_down() -> void:
	light("day", 15.0)
	for id in ["sea_eagle", "kangaroo"]:
		Wildlife.of(phones.ann.sim).met_utc[id] = 1.0
	stand("ann", Vector2i(7, 12))
	stand("ben", Vector2i(8, 12))
	await wait(1.0)
	hush("ann")
	hush("ben")
	kite("ann").start()
	await until(func() -> bool: return phones.ben.main.together.answers.is_up(), "Ben is asked along")
	hush("ben")
	kite("ben").go_to()
	await until(func() -> bool: return kite("ben").on and kite("ann")._up() == ["me", "ben"], "he sits down beside her", 30.0)
	check(kite("ann")._place("ben") == ["me", 0, 1] and kite("ben")._place("me") == ["ann", 0, 1], "on the same swing")
	check(kite("ann")._mate == null and kite("ann")._pal == null, "and nobody else is on it")
	await until(func() -> bool: return kite("ben")._roo != null and kite("ben")._eagle != null, "Ben sees the kangaroo Ann knows")
	await wait(1.5)
	await picture("ann", "e_swing")
	var him: PersonModel = phones.ann.main.together.company.people.ben.person
	check(absf(him.global_position.distance_to(phones.ann.main.person.global_position) - 0.84) < 0.1, "side by side: %.2f" % him.global_position.distance_to(phones.ann.main.person.global_position))


func off_together() -> void:
	kite("ben").next_step().do.call()
	await until(func() -> bool: return kite("ann").stage == kite("ann").FLY and kite("ben").stage == kite("ben").FLY, "Ben sets off, and Ann with him")
	await wait(3.0)
	await picture("ann", "e_pulled")
	await wait(4.0)
	check(absf(kite("ann").t - kite("ben").t) < 0.7, "at the same moment of it: %.2f" % (kite("ann").t - kite("ben").t))
	to("ann", 30.0)
	await until(func() -> bool: return kite("ben").t > 29.0, "and if one is far off, they meet again")
	await wait(2.0)
	await picture("ben", "e_up")


func writing() -> void:
	var t: Together = phones.ben.main.together
	t.door.may_write = true
	phones.ann.main.together.door.may_write = true
	await until(func() -> bool: return t._button.visible and t._button.modulate.a > 0.9, "the speech button is there")
	await tap_at("ben", t._button.position + t._button.size * 0.5)
	await until(func() -> bool: return phones.ben.main.hud.is_open(), "it opens the line")
	check(kite("ben").on, "and the kite goes on")
	hush("ben")
	t.company.speak("ann", "Is that your roof?")
	phones.ann.main.together.company.speak("ben", "The green bit, yes")
	await wait(0.6)
	await picture("ann", "e_said")


func a_third() -> void:
	away("cat").go_down()
	await until(func() -> bool: return phones.cat.main.shore != null and phones.cat.main.mode == phones.cat.main.Mode.VISITING, "Cat comes ashore", 30.0)
	hush("cat")
	kite("cat").start()
	await until(func() -> bool: return kite("cat").on and kite("ann")._up().size() == 3, "Cat comes up too")
	check(kite("cat").stage == kite("cat").FLY, "straight to where they are")
	check(kite("ann")._place("cat") == ["cat", 1, 0], "on a kite behind: %s" % [kite("ann")._place("cat")])
	await wait(2.0)
	var apart: float = kite("ann")._swing_at("me").distance_to(kite("ann")._swing_at("cat"))
	check(apart > 6.0, "clear of the first: %.1f" % apart)
	to("ann", 90.0)
	await wait(6.0)
	for who: String in ["ann", "cat"]:  # Everybody has everybody in view.
		for other: String in phones:
			if other != who:
				var face: Vector3 = phones[who].main.together.company.people[other].person.global_position + Vector3(0, 0.9, 0)
				var on_it: Vector2 = phones[who].main.view.unproject_position(face) / Vector2(phones[who].view.size)
				check(Rect2(0.03, 0.05, 0.94, 0.8).has_point(on_it), "%s sees %s: %s" % [who, other, on_it])
	check(phones.ben.main.pastimes.named("string").white.get_shader_parameter("lit") != null, "the cloud over the beach is white for a guest too")
	await picture("ann", "e_three")
	await picture("cat", "e_three_cat")


## A seed head needs two, and everybody has what is in the basket.
func seeds() -> void:
	check(kite("ann").seeds != null and kite("ann")._which == kite("ben")._which and kite("cat")._which == kite("ann")._which, "the same seeds come by for everybody")
	var head := 75  # The sixteenth is a head.
	check(KiteSeeds.is_head(head), "which is a head")
	to("ann", kite("ann").seeds._born(15) + 5.0)
	await until(func() -> bool: return absf(kite("ben").t - kite("ann").t) < 0.5 and head in kite("ben").seeds.about(kite("ben").t) and head in kite("ann").seeds.about(kite("ann").t), "it drifts past")
	await wait(0.3)
	var gap: float = kite("ann").seeds.at(head, kite("ann").t).distance_to(kite("ben").seeds.at(head, kite("ben").t))
	check(gap < 0.8, "in the same place for both: %.2f" % gap)
	touch_seed("ann", head)
	await until(func() -> bool: return kite("ben").seeds.holder(head) == "ann", "Ann holds it, and Ben sees that")
	touch_seed("ann", head)
	check(not kite("ann").seeds._shaken.has(head), "she can't shake it as well")
	await wait(1.6)
	await picture("ben", "e_head")
	touch_seed("ben", head)
	await until(func() -> bool: return kite("ann").seeds._shaken.has(head), "Ben does, and it flies apart")
	await wait(1.5)
	await picture("ann", "e_four")
	var had: int = kite("ann").seeds.basket.size()
	touch_seed("ann", head + 2)
	touch_seed("ben", head + 3)
	await until(func() -> bool: return ["ann", "ben", "cat"].all(func(who: String) -> bool: return kite(who).seeds.basket.size() == had + 2), "what each catches is in everybody's basket")
	await wait(1.0)
	await picture("ann", "e_caught")
	hush("ann")
	hush("ben")
	for who: String in phones:
		kite(who)._up_for = 60.0


func touch_seed(who: String, n: int) -> void:
	var k := kite(who)
	var main: Node = phones[who].main
	var at: Vector2 = main.view.unproject_position(k._root.to_global(k.seeds.at(n, k.t)))
	check(k._seed_at(at) == n, "%s can touch number %d at %s: %d" % [who, n, at, k._seed_at(at)])
	k._touch_seed(at)


func one_down() -> void:
	kite("ben").next_step().do.call()
	await until(func() -> bool: return kite("ann")._friends.ben.g == kite("ann").DOWN, "Ben goes down by himself")
	check(kite("ann").stage == kite("ann").FLY, "and Ann stays up")
	await wait(1.0)
	check(kite("ann")._place("cat")[0] == "me", "with Cat beside her now")
	await until(func() -> bool: return not kite("ben").on, "Ben is down", 40.0)
	await until(func() -> bool: return not kite("ann")._friends.has("ben"), "Ann knows")
	await wait(1.0)
	check(phones.ben.main.person.global_position.y < 8.0, "he stands on the beach")
	var page: Dictionary = Outings.pages(phones.ben.sim)[-1]
	check(int(phones.ben.sim.state.bag.seeds.get(page.seeds[0], 0)) >= 1, "and the seeds are in his satchel: %s" % [page.seeds])
	check(page.id == "kite" and page.with.size() == 2 and "kangaroo" in page.saw and "sea_eagle" in page.saw, "with a page of who was up there: %s" % [page])
	check(absf(phones.ann.main.together.company.people.ben.person.scale.x - 0.95) < 0.02, "the right way up")
	kite("ann").leave()
	kite("cat").leave()
	await wait(1.5)
	check(not is_instance_valid(kite("ben")._root) and not is_instance_valid(kite("ann")._root), "nothing is left in the sky")


func rubbish() -> void:
	stand("ann", Vector2i(7, 12))
	stand("ben", Vector2i(8, 12))
	kite("ann").start()
	kite("ben").start()
	await wait(1.0)
	for bad: Variant in NONSENSE:
		for key: String in ["g", "l", "t", "a", "s", "all", "c", "h", "b"]:
			kite("ann").heard("ben", {"w": "kite", "g": 2, "l": 1, key: bad})
			await process_frame
	check(kite("ann").on, "nonsense from another phone does nothing")
	kite("ann").leave()
	kite("ben").leave()
	await wait(0.5)
