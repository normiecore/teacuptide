extends "res://tests/alongside_test.gd"
## Friends who cook supper together at the penguins' cafe. Ann lives here, Ben and Cat are over and on the beach with her.
##   godot --headless --path game -s res://tests/supper_together_test.gd


func _initialize() -> void:
	OS.set_environment("PLACE", "river_mouth")
	await set_up(["ann", "ben", "cat"])
	await play([start, down_there, comes_along, half_each, work_shared, rubbish, a_third, lead_goes, at_once, host_out])
	finish("Supper together test")


func supper(who: String) -> Pastime:
	return pastime(who, "supper")


func s(who: String) -> Dictionary:
	return supper(who).state


func agree(of: Array, what: String) -> void:
	await until(func() -> bool: return of.all(func(w: String) -> bool: return s(w) == s(of[0])), "%s: %s" % [what, of.map(s)], 12.0)


func comes_along() -> void:
	light("day", 12.0)
	for who in ["bartle", "nell", "ines"]:
		phones.ann.sim.state.people[who] = {"talks": 2}
	Calm.part(phones.ann.sim, "supper").n = 1
	hush("ann")
	hush("ben")
	supper("ann").go_to()
	await until(func() -> bool: return supper("ann").on, "Ann goes in")
	check(s("ann").cooks == [supper("ann")._lot, Supper.KEITH], "Keith has the other half")
	await until(func() -> bool: return phones.ben.main.together.answers.is_up(), "Ben is offered to help")
	hush("ben")
	supper("ben").go_to()
	await until(func() -> bool: return supper("ben").on and s("ann").lots.size() == 2, "he comes in", 30.0)
	await agree(["ann", "ben"], "both see the same evening")
	check(s("ben").who == s("ann").who, "with whoever Ann knows")
	check(Supper.KEITH not in s("ann").cooks, "Keith has given up his half")


## One thing each, held up first.
func half_each() -> void:
	var needs: Array = Supper.wish(s("ann")).needs
	var pick := {}
	for who in ["ann", "ben"]:
		pick[who] = Supper.shelf(s(who), supper(who)._half()).filter(func(x: String) -> bool: return needs.any(func(t: String) -> bool: return Supper.has_taste(x, t)))[0]
	supper("ann")._hold(pick.ann)
	await until(func() -> bool: return s("ben").up[s("ben").cooks.find(supper("ann")._lot)] == pick.ann, "Ben sees what Ann holds up")
	await wait(1.0)
	await picture("ben", "t_holds")
	supper("ben")._touch_other()
	await until(func() -> bool: return phones.ann.main.hud.toast_text().contains("hold up something else"), "Ann is asked for something else: " + phones.ann.main.hud.toast_text())
	supper("ben")._hold(pick.ben)
	await agree(["ann", "ben"], "both are held up")
	await wait(0.6)
	await picture("ann", "t_both")
	supper("ann").next_step().do.call()
	await agree(["ann", "ben"], "Ann's is in")
	check(supper("ann").also().say == Supper.data.words.out, "and could come out again")
	supper("ben").next_step().do.call()
	await until(func() -> bool: return s("ann").p == Supper.READY and s("ben").p == Supper.READY, "both are in")


func work_shared() -> void:
	check(supper("ann").next_step().say == Supper.data.words.stir and supper("ben").next_step().say == Supper.data.words.lay, "one stirs and the other lays the table")
	for i in 3:
		supper("ann")._work("stir")
		supper("ben")._work("lay")
		await wait(0.3)
	await until(func() -> bool: return supper("ben").next_step().get("say", "") == Supper.data.words.carry, "it can be carried")
	supper("ben").next_step().do.call()
	supper("ann")._act("take")  # In the same moment.
	await until(func() -> bool: return s("ann").p >= Supper.CARRY and s("ben").p >= Supper.CARRY, "it is on its way")
	await wait(1.5)
	await picture("ann", "t_carry")
	await until(func() -> bool: return s("ann").p == Supper.TOLD and s("ben").p == Supper.TOLD, "it is eaten", 20.0)
	await agree(["ann", "ben"], "and both heard the same")
	check(Supper.missing(s("ann")) == "", "it was right")
	for who in ["ann", "ben"]:
		check(phones[who].sim.state.kitchen.recipes_utc.has(Supper.dish(s(who))), "%s has the recipe" % who)
	await picture("ben", "t_told")
	check(phones.ann.main.view.is_position_in_frustum(phones.ann.main.together.company.people.ben.person.face()) or s("ann").by == supper("ann")._lot, "whoever carried it is in the picture")


func rubbish() -> void:
	var lot: int = supper("ben")._lot
	for bad: Variant in NONSENSE:
		for key: String in ["r", "a", "x", "k", "s", "other"]:
			supper("ann").heard("ben", {"w": "supper", "r": lot, "a": "hold", "x": "taro", key: bad})
			supper("ben").heard("ann", {"w": "supper", "r": supper("ann")._lot, key: bad})
		for key: String in s("ann"):
			supper("ben").heard("ann", {"w": "supper", "r": supper("ann")._lot, "s": s("ann").merged({key: bad}, true)})
		await process_frame
	check(supper("ann").on and supper("ben").on, "nonsense from another phone does nothing")
	await wait(4.0)
	await agree(["ann", "ben"], "and they agree again")


func a_third() -> void:
	away("cat").go_down()
	await until(func() -> bool: return phones.cat.main.shore != null and phones.cat.main.mode == phones.cat.main.Mode.VISITING, "Cat comes down", 40.0)
	hush("cat")
	supper("cat").start()
	await until(func() -> bool: return s("ann").lots.size() == 3 and s("cat").lots.size() == 3, "Cat comes too", 20.0)
	await agree(["ann", "ben", "cat"], "all three see the same")
	check(supper("cat").next_step().has("do") or s("cat").p != Supper.TOLD, "she can go on with them")
	supper("ben")._act("next")
	await agree(["ann", "ben", "cat"], "the next one sits down")
	check(s("ann").p == Supper.COOK and supper("cat")._lot in s("ann").cooks, "and Cat cooks")
	await wait(2.0)
	await picture("ann", "t_three")


## Ann, who has led, goes out. The others go on.
func lead_goes() -> void:
	supper("ann").back()
	await until(func() -> bool: return not supper("ann").on and s("ben").lots.size() == 2 and s("cat").lots.size() == 2, "Ann goes out, and they are two", 20.0)
	await agree(["ben", "cat"], "who agree")
	check(supper("ben")._leads() != supper("cat")._leads(), "and one of them leads")
	for who in ["ben", "cat"]:
		supper(who)._hold(Supper.shelf(s(who), supper(who)._half())[0])
		supper(who)._act("put")
	await until(func() -> bool: return s("ben").p == Supper.READY and s("cat").p == Supper.READY, "they cook without her")
	for i in 3:
		supper("ben")._work("stir")
		supper("cat")._work("lay")
		await wait(0.3)
	await until(func() -> bool: return supper("cat").next_step().get("say", "") == Supper.data.words.carry, "and lay the table")
	supper("cat").next_step().do.call()
	await until(func() -> bool: return s("ben").p == Supper.TOLD and s("cat").p == Supper.TOLD, "and it is eaten", 20.0)
	s("ben").i = 2
	s("cat").i = 2
	supper("ben")._act("next")
	await until(func() -> bool: return s("ben").p == Supper.SITS and s("cat").p == Supper.SITS, "then they all sit down")
	await wait(1.5)
	await picture("cat", "t_sits")
	check(Outings.pages(phones.ben.sim)[-1].with.size() == 1 and Outings.pages(phones.cat.sim).size() == 1, "each has a page of it")
	check(Supper.evenings(phones.ben.sim) == 1 and Supper.evenings(phones.ann.sim) == 1, "and it is theirs, and not Ann's")


## Two who each begin in the same moment.
func at_once() -> void:
	supper("ben").leave()
	supper("cat").leave()
	await wait(2.0)
	supper("ben").start()
	supper("cat").start()
	await until(func() -> bool: return s("ben").lots.size() == 2 and s("cat").lots.size() == 2, "two evenings become one", 20.0)
	await agree(["ben", "cat"], "the same one")


func host_out() -> void:
	phones.ben.main.together.stop()
	await wait(4.0)
	check(not supper("ben").on and phones.ben.main.person.visible, "he is home, and on his feet")
