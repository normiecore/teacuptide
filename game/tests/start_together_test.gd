extends "res://tests/together_test.gd"
## Beginning something together, with something made up for the test in the garden and on the beach: everybody walks there,
## touches it and says they're in, it begins on all phones at once, and nobody is stuck when somebody backs out, leaves or
## loses their line.
##   godot --headless --path game -s res://tests/start_together_test.gd

var events := {}  ## Who to what their phone was told: [[what, ...]]


func _initialize() -> void:
	await set_up(["ann", "ben", "cat"])
	await play([start_visit, by_itself, one_waits, backs_out, all_in, talking, one_leaves, finishing, fewer, talks_first, taken_back, seats, line_lost, ashore, nonsense, host_goes])
	finish("Start together test")


func st(who: String) -> SharedStart:
	return phones[who].main.together.start


func note(who: String, what: Array) -> void:
	events[who].append(what)


func has(who: String, what: String) -> bool:
	return events[who].any(func(e: Array) -> bool: return e[0] == what)


func last(who: String, what: String) -> Array:
	var all: Array = events[who].filter(func(e: Array) -> bool: return e[0] == what)
	return all[-1] if not all.is_empty() else []


func forget() -> void:
	for who: String in phones:
		events[who] = []


func entry(who: String, id: String, more := {}) -> Dictionary:
	var main: Node = phones[who].main
	var out := {"id": id, "place": "home", "name": "the old stone", "says": "Join in", "least": 2, "most": 4,
		"at": func() -> Vector3: return main.here_home().global_transform * (main.here_home().tile_middle(Vector2i(2, 5)) + Vector3(0, 0.3, 0)),
		"begin": func(all: Array, seed_: int, state: Dictionary) -> void: note(who, ["begin", all, seed_, state]),
		"left": func(id_: String) -> void: note(who, ["left", id_]), "away": func(id_: String) -> void: note(who, ["away", id_]), "back": func(id_: String) -> void: note(who, ["back", id_]),
		"heard": func(id_: String, what: String, with: Dictionary) -> void: note(who, ["heard", id_, what, with]), "streamed": func(id_: String, v: Array) -> void: note(who, ["streamed", id_, v]),
		"again": func(state: Dictionary) -> void: note(who, ["again", state]), "ended": func(why: String) -> void: note(who, ["ended", why])}
	return out.merged(more, true)


func start_visit() -> void:
	forget()
	await gather(["ben", "cat"])
	for who: String in phones:
		st(who).offer(entry(who, "stone"))


func touch_it(who: String, id: String) -> void:
	var main: Node = phones[who].main
	main.hud.close()
	main.hud.hush()
	st(who)._walk_to(id)
	await until(func() -> bool: return st(who)._step.has("do") and st(who)._button.modulate.a > 0.9, who + " stands by it, and the button is there")


func press_it(who: String, bar := "_button") -> void:
	var b: Control = st(who).get(bar)
	check(st(who).tap(b.position + b.size * 0.5), who + " presses " + str(b.get_meta("step", {}).get("say", "nothing")))


func far_off(who: String, from: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in 12:
		for y in 9:
			if maxi(absi(x - from.x), absi(y - from.y)) > 3 and company(who).can_stand(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


func touch_again(who: String) -> void:
	st(who)._walk_to("stone")
	await wait(0.5)


## Nobody has said a word about the stone. Whoever stops beside it sees that it can be done together, and whoever doesn't stop
## there sees nothing.
func by_itself() -> void:
	var main: Node = phones.cat.main
	main.hud.close()
	main.hud.hush()
	var beside: Array[Vector2i] = st("cat")._tiles(st("cat")._offers.stone)
	var far := far_off("cat", Vector2i(2, 5))
	main.walker.go(far, false)
	await until(func() -> bool: return main.walker.tile in far and not main.walker.is_walking(), "Cat stands far off")
	await wait(1.0)
	check(st("cat")._step.is_empty(), "and no button is there")
	main.walker.go(beside, false)
	await until(func() -> bool: return st("cat")._step.get("say", "") == "Join in", "beside the stone it comes by itself")
	main.walker.go(far, false)
	await until(func() -> bool: return st("cat")._step.is_empty(), "and goes again when she walks on")


## Somebody to talk to can be talked to all the same.
func talks_first() -> void:
	forget()
	var stone: Dictionary = st("ben")._offers.stone
	var at: Vector2 = phones.ben.main.view.unproject_position(stone.at.call())
	st("ben")._by = ""
	check(st("ben").tap(at), "a touch on the stone walks to it")
	stone.talk = true
	check(not st("ben").tap(at), "a touch on somebody to talk to is left for the talk")
	stone.erase("talk")


## What was offered isn't there any more, while somebody waits by it and while it goes on.
func taken_back() -> void:
	forget()
	await get_in("ben")
	await until(func() -> bool: return st("ann")._in.has("ben") and st("cat")._in.has("ben"), "Ben waits")
	st("ben").withdraw("stone")
	await until(func() -> bool: return st("ann")._in.is_empty() and st("cat")._in.is_empty(), "his phone takes it back, and nobody waits")
	check(st("ben")._step.is_empty(), "with nothing on his screen")
	st("ben").offer(entry("ben", "stone"))
	await get_in("cat")
	await get_in("ben")
	await until(func() -> bool: return st("cat")._step.get("say", "") == "Start now", "Cat can say go")
	press_it("cat")
	await until(func() -> bool: return st("ben").is_on() and st("cat").is_on(), "it goes on")
	st("ann").withdraw("stone")
	await until(func() -> bool: return has("ben", "ended") and has("cat", "ended"), "the host's phone takes it back, and it is over")
	st("ann").offer(entry("ann", "stone"))


func get_in(who: String, id := "stone") -> void:
	await touch_it(who, id)
	press_it(who)
	await until(func() -> bool: return st(who)._in.has("me") or st(who).is_on(), who + " is in")


func one_waits() -> void:
	var before: Vector2i = phones.ben.main.walker.tile
	await touch_it("ben", "stone")
	check(st("ben")._step.say == "Join in", "the button says what it does")
	await picture("ben", "start_button")
	press_it("ben")
	await until(func() -> bool: return st("ann")._in.has("ben") and st("cat")._in.has("ben") and st("ben")._in.has("me"), "everybody knows that Ben is in")
	check(phones.ann.main.hud.toast_text().contains("the old stone"), "Ann reads where he waits: " + phones.ann.main.hud.toast_text())
	await until(func() -> bool: return phones.cat.main.together.answers.words().begins_with("Go to"), "Cat is offered to go there: " + phones.cat.main.together.answers.words())
	check(st("ben")._step.get("say", "").begins_with("Waiting for") and not st("ben")._step.has("do"), "Ben sees whom he waits for: %s" % [st("ben")._step.get("say")])
	check(st("ben")._way_out.get("say") == "Stop waiting", "and how to get out")
	await wait(0.5)
	await picture("ben", "start_waiting")
	await picture("ann", "start_sees")
	check(events.ben.is_empty(), "nothing has begun")


func backs_out() -> void:
	press_it("ben", "_other")
	await until(func() -> bool: return not st("ann")._in.has("ben") and not st("ben")._in.has("me"), "he changes his mind")
	await until(func() -> bool: return phones.cat.main.together.answers.words() == "", "and nobody is asked to go there any more")
	await get_in("ben")
	var main: Node = phones.ben.main
	main.walker.go(far_off("ben", main.walker.tile), false)
	await until(func() -> bool: return not st("ann")._in.has("ben"), "walking off is backing out too")


func all_in() -> void:
	forget()
	await get_in("ben")
	await until(func() -> bool: return phones.cat.main.together.answers.words().begins_with("Go to"), "Cat is offered to go")
	phones.cat.main.together.answers._pill.do.call()
	await until(func() -> bool: return st("cat")._step.has("do") and st("cat")._button.modulate.a > 0.9, "one touch takes her there")
	press_it("cat")
	await until(func() -> bool: return st("ben")._step.get("say", "") == "Start now", "two could start without Ann")
	await picture("cat", "start_go")
	check(events.ann.is_empty(), "but nobody has said so")
	await get_in("ann")
	await until(func() -> bool: return ["ann", "ben", "cat"].all(func(w: String) -> bool: return has(w, "begin")), "it begins for all three")
	check(last("ann", "begin")[1] == ["ben", "cat", "me"], "Ann has them in order: %s" % [last("ann", "begin")[1]])
	check(last("ben", "begin")[1] == ["me", "cat", "ann"] and last("cat", "begin")[1] == ["ben", "me", "ann"], "and so have the others: %s %s" % [last("ben", "begin")[1], last("cat", "begin")[1]])
	check(last("ann", "begin")[2] == last("ben", "begin")[2] and last("ben", "begin")[2] == last("cat", "begin")[2], "chance is the same for all")
	check(st("ben").leads() and not st("ann").leads(), "Ben leads")
	check(st("ann").is_on() and st("ann")._in.is_empty(), "and nobody waits any more")


func talking() -> void:
	st("cat").tell("splash", {"big": 2})
	await until(func() -> bool: return has("ann", "heard") and has("ben", "heard"), "what Cat says arrives")
	check(last("ben", "heard")[1] == "cat" and last("ben", "heard")[2] == "splash", "from her")
	for i in 20:
		st("ben").stream([float(i), 1.5])
		await wait(0.1)
	check(has("ann", "streamed") and last("ann", "streamed")[1] == "ben", "and some of what Ben streams")
	var came: Array = events.cat.filter(func(e: Array) -> bool: return e[0] == "streamed").map(func(e: Array) -> float: return e[2][0])
	var sorted := came.duplicate()
	sorted.sort()
	check(came == sorted, "never an older one after a newer: %s" % [came])


func one_leaves() -> void:
	st("cat").leave()
	await until(func() -> bool: return has("ann", "left") and has("ben", "left"), "Cat gets out, and the others hear it")
	check(last("cat", "ended")[1] == "left" and st("ann").is_on() and st("ben").is_on(), "they go on without her")
	check(st("ann").who() == ["ben", "me"], "%s" % [st("ann").who()])
	await wait(0.5)
	await touch_again("cat")
	await until(func() -> bool: return st("cat")._step.get("say", "") == Friends.say_in("start", "begun"), "beside it she reads that they have started")
	check(not st("cat")._step.has("do"), "and isn't asked in while it goes on")


func finishing() -> void:
	st("ann").finish()
	await wait(1.0)
	check(st("ben").is_on(), "only the lead can finish it")
	st("ben").finish(Vector2i(8, 2))
	await until(func() -> bool: return has("ann", "ended") and has("ben", "ended"), "it is over for both")
	check(last("ann", "ended")[1] == "done", "and done")
	await wait(1.0)
	var a: Vector2i = phones.ann.main.walker.tile
	var b: Vector2i = phones.ben.main.walker.tile
	check(a != b and maxi(absi(a.x - 8), absi(a.y - 2)) <= 5 and maxi(absi(b.x - 8), absi(b.y - 2)) <= 5, "they stand side by side where it ended: %s %s" % [a, b])


## Ann has something else to do, and the other two begin.
func fewer() -> void:
	forget()
	await get_in("cat")
	await get_in("ben")
	await until(func() -> bool: return st("cat")._step.get("say", "") == "Start now", "Cat can say go")
	press_it("cat")
	await until(func() -> bool: return has("ben", "begin") and has("cat", "begin"), "two begin")
	check(events.ann.is_empty() and st("cat").leads(), "without Ann")
	st("cat").finish()
	await until(func() -> bool: return has("ben", "ended") and has("cat", "ended"), "and end it")
	check(events.ann.is_empty(), "Ann hears nothing of it")


func seats() -> void:
	forget()
	for who: String in phones:
		var main: Node = phones[who].main
		var at := func(x: int) -> Vector3: return main.here_home().global_transform * (main.here_home().tile_middle(Vector2i(x, 5)) + Vector3(0, 0.6, 0))
		st(who).offer(entry(who, "stone", {"most": 2, "seats": [{"id": "front", "says": "the front seat", "at": at.bind(1)}, {"id": "back", "says": "the back seat", "at": at.bind(3)}]}))
	await get_in("ben")
	var first: String = st("ben")._in.me.seat
	check(first in ["front", "back"], "Ben has a seat: " + first)
	var other := "back" if first == "front" else "front"
	st("ben")._ask_in("stone", other)
	await until(func() -> bool: return st("ann")._in.get("ben", {}).get("seat", "") == other, "and can take the other")
	await picture("ben", "start_seats")
	await get_in("cat")
	await until(func() -> bool: return has("ben", "begin") and has("cat", "begin"), "with two seats taken it begins by itself")
	check(last("ben", "begin")[3].seats == {"me": other, "cat": first} and last("cat", "begin")[3].seats == {"ben": other, "me": first}, "each in their own: %s" % [last("ben", "begin")[3]])


func line_lost() -> void:
	st("ben").keep({"far": 12})
	await wait(1.0)
	wire.cut["cat"] = true
	await until(func() -> bool: return has("ben", "away"), "Cat's line is gone", 40.0)
	check(st("ben").is_on() and st("ben").who() == ["me", "cat"], "her place is kept")
	wire.cut.erase("cat")
	await until(func() -> bool: return has("ben", "back"), "and she is back", 60.0)
	st("ann").tell_to("cat")
	await until(func() -> bool: return has("cat", "again"), "she hears how it stands")
	check(int(last("cat", "again")[1].get("far", 0)) == 12, "%s" % [last("cat", "again")])
	wire.cut["cat"] = true
	await until(func() -> bool: return has("ben", "left"), "the next time she doesn't come back", 120.0)
	check(st("ben").is_on(), "and Ben goes on")
	await until(func() -> bool: return has("cat", "ended"), "for her it has ended", 120.0)
	wire.cut.erase("cat")
	st("ben").finish()
	await until(func() -> bool: return not st("ben").is_on(), "Ben ends it")
	forget()


## Down on the beach: Ann is there, and Ben comes from the garden.
func ashore() -> void:
	for who: String in ["ann", "ben"]:
		var main: Node = phones[who].main
		var place: String = phones.ann.sim.state.crab.place
		st(who).offer(entry(who, "post", {"place": place, "name": "the post", "most": 2,
			"at": func() -> Vector3: return main.shore.global_transform * (main.shore.at(main.shore.spot("entry")) + Vector3(0.0, 0.4, -1.0)) if main.shore else Vector3.INF}))
	phones.ann.main.hud.close()
	phones.ann.main.ashore.go_down()
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.SHORE, "Ann goes down", 40.0)
	await wait(2.0)
	await get_in("ann", "post")
	await until(func() -> bool: return phones.ben.main.together.answers.words().begins_with("Go to"), "Ben is asked from up in the garden")
	check(phones.ben.main.hud.toast_text().contains("on the beach"), "and reads where: " + phones.ben.main.hud.toast_text())
	phones.ben.main.together.answers._pill.do.call()
	await until(func() -> bool: return phones.ben.main.shore != null and st("ben")._step.has("do") and st("ben")._button.modulate.a > 0.9, "one touch takes him all the way", 60.0)
	await picture("ben", "start_ashore")
	press_it("ben")
	await until(func() -> bool: return has("ann", "begin") and has("ben", "begin"), "and it begins")


## Whatever another phone may say.
func nonsense() -> void:
	var n := {"n": st("ann")._run.n}
	for bad: Array in [["st_in", {}], ["st_in", {"i": 3}], ["st_in", {"i": "nothing"}], ["st_go", {"i": []}], ["st_keep", n.merged({"state": 4})], ["st_done", {"n": -1}], ["st_done", {"at": "x"}], ["st_tell", n], ["st_tell", n.merged({"w": 2, "with": []})],
			["st_s", n.merged({"c": 9999, "v": ["a"]})], ["st_who", {"l": [[1, 2, 3], null]}], ["st_begin", {"i": "post", "who": ["you"]}], ["st_over", n], ["st_left", n.merged({"who": 5})]]:
		st("ann").told("ben", bad[0], bad[1])
		check(st("ann").is_on(), "nothing comes of %s" % [bad])
	check(st("ann")._in.is_empty(), "and nobody is in")
	for bad: Array in [["st_who", {"l": [[1, 2, 3], null, ["you", "nothing", ""]]}], ["st_begin", {}], ["st_begin", {"i": "post", "who": "x"}], ["st_left", {}], ["st_over", {"n": "x"}]]:
		st("ben").told("ann", bad[0], bad[1])
		check(st("ben").is_on(), "nor of %s from the host" % [bad])


func host_goes() -> void:
	phones.ann.main.together.goodnight()
	await until(func() -> bool: return has("ben", "ended") and has("ann", "ended"), "Ann closes her home, and it is over for both")
	check(last("ben", "ended")[1] == "gone", "%s" % [last("ben", "ended")])
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "Ben is home", 60.0)
	check(phones.ben.main.person.get_parent() == phones.ben.main.home and phones.ben.main.person.visible, "and stands in his own garden")
