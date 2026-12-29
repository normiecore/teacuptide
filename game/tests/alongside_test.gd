extends "res://tests/together_test.gd"
## The small quiet things, with friends: skimming stones, drawing in the sand, joining stars, the cup of sea and twigs in the
## fire. Ann lives here, Ben and Cat are over.
##   godot --headless --path game -s res://tests/alongside_test.gd

const NONSENSE := [null, 7, -1, "x", [], {}, [1, "a"], ["a", 2, 3], {"a": 1}, 1e30, NAN, INF, true]

var fire := {}


func _initialize() -> void:
	await set_up(["ann", "ben", "cat"])
	await play([start, twigs, stars, the_cup, down_there, stones, sand, a_wave, nonsense, home_again])
	finish("Alongside test")


func pastime(who: String, id: String) -> Pastime:
	return phones[who].main.pastimes.named(id)


func with(who: String) -> Alongside:
	return phones[who].main.together.alongside


func light(which: String, hour: float) -> void:
	for who: String in phones:
		phones[who].main.light_override = which
		if away(who).on():
			away(who).hour = hour
			away(who)._hour_to = hour


func stroke(who: String, points: Array, seconds: float) -> void:
	touch(who, points[0], true)
	await process_frame
	var t := 0.0
	var at: Vector2 = points[0]
	while t < seconds:
		t += root.get_process_delta_time()
		var way := clampf(t / seconds, 0.0, 1.0) * (points.size() - 1)
		var i := mini(int(way), points.size() - 2)
		var to: Vector2 = points[i].lerp(points[i + 1], way - i)
		slide(who, at, to)
		at = to
		await process_frame
	touch(who, at, false)
	await process_frame


func hush(who: String) -> void:
	phones[who].main.hud.close()
	phones[who].main.hud.hush()


func start() -> void:
	for who: String in phones:
		doorman.phones[who].main.together.door.may_write = true
	phones.ann.sim.mark_seen("shore")
	fire = put("fire_ring")
	phones.ann.sim.switch(fire)
	check(phones.ann.sim.is_on(fire), "the fire is lit")
	Calm.part(phones.ann.sim, "stars").lines = [[0, 1]]
	pastime("ann", "stars").begin()
	await gather(["ben", "cat"])
	await until(func() -> bool: return away("ben").home.things.has(int(fire.uid)), "Ben sees the fire")


## Nobody rests with friends about. They sit by the fire, and a button puts a twig on.
func twigs() -> void:
	light("dusk", 18.4)
	var at: Vector3 = phones.ann.main.home.things[int(fire.uid)].position
	for who: String in ["ann", "ben"]:
		var main: Node = phones[who].main
		var side := 1.0 if who == "ann" else -1.0
		var seat := Transform3D(Basis.looking_at(Vector3(-side, 0, 0.3).normalized(), Vector3.UP, true), at + Vector3(side * 1.4, 0.02, -0.4))
		main.walker.take_seat(seat, "floor")
	await until(func() -> bool: return pastime("ben", "hearth")._uid == int(fire.uid) and pastime("ann", "hearth")._uid == int(fire.uid), "both have the fire before them")
	await until(func() -> bool: return pastime("cat", "hearth")._uid == int(fire.uid), "and Cat sees that they do")
	await until(func() -> bool: return with("ben")._button.visible and with("ben")._button.modulate.a > 0.9, "Ben can put a twig on")
	check(not with("cat")._button.visible, "Cat stands, and can't")
	await picture("ben", "twig_button")
	await tap_at("ben", with("ben")._button.position + with("ben")._button.size * 0.5)
	await wait(0.1)
	check(pastime("ben", "hearth")._twig.size() == 2, "one is on its way: %s" % [pastime("ben", "hearth")._twig])
	await until(func() -> bool: return not pastime("ann", "hearth")._last.is_empty(), "Ann sees it fly")
	check(pastime("ann", "hearth")._last.by == "ben", "from Ben")
	await wait(3.0)
	pastime("ben", "hearth").toss()
	pastime("ann", "hearth").toss()
	await until(func() -> bool: return pastime("ann", "hearth")._salt_for > 0.0 and pastime("ben", "hearth")._salt_for > 0.0 and pastime("cat", "hearth")._salt_for > 0.0, "two at once burn blue and green for everybody")
	await wait(0.5)
	await picture("ann", "blue_fire")
	await picture("cat", "blue_fire_seen")
	for i in 12:
		if pastime("ben", "hearth").may_toss():
			pastime("ben", "hearth").toss()
		await wait(0.5)
	check(pastime("ann", "hearth")._twig.size() <= pastime("ann", "hearth").TWIGS + 1, "it is full after a few: %d" % pastime("ann", "hearth")._twig.size())
	for who: String in ["ann", "ben"]:
		phones[who].main.walker.stop()
	await until(func() -> bool: return pastime("ann", "hearth")._uid < 0 and pastime("cat", "hearth")._uid < 0, "nobody sits there, and it is only a fire")
	check(not with("ben")._button.visible or not pastime("ben", "hearth").may_toss(), "with no button")


func stars() -> void:
	light("night", 23.0)
	var hers: Pastime = pastime("ann", "stars")
	var his: Pastime = pastime("ben", "stars")
	check(his.lines == [[0, 1]], "Ben sees what is over Ann's garden: %s" % [his.lines])
	check(not phones.ben.sim.state.get("quiet", {}).get("stars", {}).get("lines", []) == [[0, 1]], "and it isn't in his own home")
	hush("ben")
	hers.start()
	await until(func() -> bool: return hers.on and with("ben").who.get("ann", "") == "stars", "Ann looks up")
	await until(func() -> bool: return phones.ben.main.together.answers.is_up(), "Ben is offered to do so too")
	await wait(0.6)
	await picture("ben", "offer")
	his.go_to()
	await until(func() -> bool: return his.on and phones.ben.main.mode == phones.ben.main.Mode.PASTIME, "he does")
	await wait(4.0)
	his._join(4, 5)
	await until(func() -> bool: return hers.lines.size() == 2, "what he joins is over Ann's garden")
	check(Calm.part(phones.ann.sim, "stars").lines.size() == 2, "and kept with her home")
	check(his.may_wipe([4, 5]) and not his.may_wipe([0, 1]), "he can take down what is from tonight, and not what was there")
	# Two threads held out to each other.
	his._from = 7
	his._down = true
	his._slid = 60.0
	hers._from = 9
	hers._down = true
	hers._slid = 60.0
	his._thumb = phones.ben.view.size * 0.5
	hers._thumb = phones.ann.view.size * 0.5
	await until(func() -> bool: return hers._holds.get("ben", {}).get("star", -1) == 7 and his._holds.get("ann", {}).get("star", -1) == 9, "each sees the other's thread")
	await wait(0.4)
	await picture("ann", "stars_two")
	await until(func() -> bool:
		hers._holds.ben.to = hers._ray(hers._thumb)  # Again each time: what Ben's phone says of his thumb takes its place.
		return hers.lines.any(func(p: Array) -> bool: return 7 in p and 9 in p) and his.lines.any(func(p: Array) -> bool: return 7 in p and 9 in p), "where they meet, the two stars are joined")
	check(hers.lines.size() == 3 and his.lines.size() == 3, "once: %d %d" % [hers.lines.size(), his.lines.size()])
	for one: Pastime in [his, hers]:
		one._down = false
		one._from = -1
	await until(func() -> bool: return hers._holds.get("ben", {}).get("star", -1) == -1, "they let go")
	hers._wipe(hers.lines[0], 0.5)
	await until(func() -> bool: return his.lines.size() == 2, "Ann may take down anything of hers")
	with("ben").tell("stars", {"u": [4, 5], "at": 0.5})
	with("cat").tell("stars", {"u": [0, 1], "at": 0.5})
	await until(func() -> bool: return hers.lines.size() == 1, "and Ben what he made")
	phones.ben.main.pastimes.leave()
	phones.ann.main.pastimes.leave()
	await until(func() -> bool: return with("ann").who.is_empty() and with("cat").who.is_empty(), "nobody is at it")
	check(phones.ben.main.mode == phones.ben.main.Mode.VISITING, "Ben is in Ann's garden again")


func the_cup() -> void:
	light("day", 13.0)
	var hers: Pastime = pastime("ann", "cup")
	var his: Pastime = pastime("ben", "cup")
	await until(func() -> bool: return is_instance_valid(his._root) and his._root.is_visible_in_tree() and his._root.get_parent() == away("ben").home, "Ben sees Ann's cup")
	hush("ben")
	hush("ann")
	his.go_to()
	await until(func() -> bool: return his.on and phones.ben.main.walker.is_seated(), "Ben sits down by it", 30.0)
	await until(func() -> bool: return company("ann").people.ben.seated, "Ann sees him there")
	hers.go_to()
	await until(func() -> bool: return hers.on and phones.ann.main.walker.is_seated(), "and sits down too", 30.0)
	check(phones.ann.main.person.position.distance_to(phones.ben.main.person.position) > 0.6, "beside him")
	await wait(3.0)
	await picture("ann", "cup_two")
	await picture("ben", "cup_two_too")
	his._sends(true)
	await until(func() -> bool: return hers.low == 1.0 and his.low == 1.0, "Ben lets it down, on both phones", 30.0)
	await until(func() -> bool: return his._bite.stage == Bite.PULLING, "somebody pulls, for Ben too", 60.0)
	check(hers._bite.stage in [Bite.PULLING, Bite.LEAVING], "at the same time as for Ann")
	await picture("ben", "cup_down")
	his._sends(false)
	await until(func() -> bool: return hers.stage == hers.OPEN and his.stage == his.OPEN, "he draws it up", 30.0)
	check(hers.inside != "" and his.inside == hers.inside, "and both look at %s: %s" % [hers.inside, his.inside])
	check(phones.ben.sim.state.get("quiet", {}).get("cup", {}).get("scene", "") == "", "which isn't in Ben's own cup")
	await wait(2.0)
	await picture("ann", "cup_in")
	await picture("ben", "cup_in_too")
	var marks: int = hers._marks.size()
	with("ben").tell("cup", {"f": [0.3, 0.2]})
	await until(func() -> bool: return hers._marks.size() > marks or hers._marks.any(func(m: Vector4) -> bool: return m.z < 0.5), "Ann sees Ben's finger in the water")
	phones.ann.main.pastimes.leave()
	await wait(0.5)
	check(hers.stage == hers.OPEN and his.stage == his.OPEN, "Ann goes, and it stays for Ben")
	his._tips_out()
	await until(func() -> bool: return hers.stage == hers.ROD and his.stage == his.ROD and his.inside == "" and hers.inside == "", "he tips it", 30.0)
	his._sends(true)
	await until(func() -> bool: return hers.low == 1.0, "and lets it down again", 30.0)
	phones.ben.main.pastimes.leave()
	await wait(1.0)
	check(Calm.part(phones.ann.sim, "cup").at == "water", "it hangs there when he has gone")
	hers._send(false)
	await until(func() -> bool: return hers.low == 0.0 and his.low == 0.0, "until somebody draws it up", 30.0)
	Calm.part(phones.ann.sim, "cup").at = "rod"


func down_there() -> void:
	var crab: Dictionary = phones.ann.sim.state.crab
	crab.place = OS.get_environment("PLACE") if OS.has_environment("PLACE") else "long_sand"
	crab.next_place = ""
	phones.ann.sim.dirty = true
	await wait(6.0)
	phones.ann.main.ashore.go_down()
	await until(func() -> bool: return phones.ann.main.mode == phones.ann.main.Mode.SHORE, "Ann goes down", 40.0)
	away("ben").go_down()
	await until(func() -> bool: return phones.ben.main.shore != null and phones.ben.main.mode == phones.ben.main.Mode.VISITING, "and Ben", 40.0)
	await wait(2.0)


func stones() -> void:
	var hers: Pastime = pastime("ann", "stones")
	var his: Pastime = pastime("ben", "stones")
	hush("ann")
	hush("ben")
	hers.go_to()
	await until(func() -> bool: return hers.on, "Ann skims stones", 40.0)
	await until(func() -> bool: return his.may_join() and phones.ben.main.together.answers.is_up(), "Ben is offered to")
	his.go_to()
	await until(func() -> bool: return his.on, "and does", 40.0)
	check(phones.ann.main.person.position.distance_to(phones.ben.main.person.position) > 1.0, "a little way off")
	await wait(2.5)
	await stroke("ben", [Vector2(200, 700), Vector2(210, 420)], 0.12)
	await until(func() -> bool: return hers._flying.any(func(s: Dictionary) -> bool: return s.get("by", "me") == "ben"), "Ann sees Ben's stone go")
	await wait(0.4)
	await picture("ann", "stones_two")
	await stroke("ann", [Vector2(200, 700), Vector2(190, 420)], 0.12)
	await stroke("ben", [Vector2(200, 700), Vector2(200, 420)], 0.12)
	await wait(1.2)
	await picture("ben", "stones_two_too")
	await wait(4.0)
	phones.ann.main.pastimes.leave()
	phones.ben.main.pastimes.leave()
	await until(func() -> bool: return with("ann").who.is_empty(), "both have had enough")
	check(phones.ben.main.mode == phones.ben.main.Mode.VISITING and phones.ann.main.mode == phones.ann.main.Mode.SHORE, "and stand on the beach")


func sand_at(who: String, x: float, y: float) -> Vector2:
	var sand_: Pastime = pastime(who, "sand")
	return on_screen(who, sand_._sheets[sand_._place].global_transform * sand_._on_sand(Vector2((1.0 - x) * SandModels.SIZE.x, y * SandModels.SIZE.y), 0.0))


func sand() -> void:
	var hers: Pastime = pastime("ann", "sand")
	var his: Pastime = pastime("ben", "sand")
	hush("ann")
	hush("ben")
	hers.go_to()
	await until(func() -> bool: return hers.on and phones.ann.main.walker.is_seated(), "Ann draws in the sand", 40.0)
	await wait(3.0)
	await stroke("ann", [sand_at("ann", 0.2, 0.3), sand_at("ann", 0.4, 0.5)], 0.5)
	await until(func() -> bool: return his.kept().get("lines", []).size() == hers.kept().get("lines", []).size() and not his.kept().lines.is_empty(), "Ben has her line")
	his.go_to()
	await until(func() -> bool: return his.on and phones.ben.main.walker.is_seated(), "and sits down to draw, too", 40.0)
	await wait(1.5)
	check(phones.ann.main.person.position.distance_to(phones.ben.main.person.position) > 0.7, "beside her: %s %s %s" % [phones.ann.main.person.position, phones.ben.main.person.position, company("ben").people.ann.stance])
	await wait(4.0)
	var before: int = hers.kept().lines.size()
	var from := sand_at("ben", 0.55, 0.3)
	touch("ben", from, true)
	await process_frame
	var last := from
	for i in 60:
		var to := from.lerp(sand_at("ben", 0.8, 0.6), i / 60.0)
		slide("ben", last, to)
		last = to
		await process_frame
	await wait(0.4)
	check(hers.kept().lines.size() == before and hers._others.has("ben") and not hers._others.ben.line.is_empty(), "Ann sees his line while he draws it")
	check(hers._others.ben.stick.visible, "and his stick")
	await picture("ann", "sand_two")
	await stroke("ann", [sand_at("ann", 0.8, 0.3), sand_at("ann", 0.6, 0.6)], 0.4)  # Across his, before he is done.
	touch("ben", last, false)
	await until(func() -> bool: return hers.kept().lines.size() == before + 2 and his.kept().lines.size() == before + 2, "then both lines are kept: %d" % hers.kept().lines.size())
	await wait(1.0)
	var off := 0.0
	for i in hers.relief._now.size():
		off = maxf(off, absf(hers.relief._now[i] - his.relief._now[i]))
	check(off < 6.0, "it looks much the same on both phones: %.1f" % off)
	check(phones.ben.sim.state.get("quiet", {}).get("sand", {}).get("lines", []).is_empty(), "and nothing of it is in Ben's own home")
	await picture("ben", "sand_two_too")


func a_wave() -> void:
	var hers: Pastime = pastime("ann", "sand")
	var his: Pastime = pastime("ben", "sand")
	check(his._may_wash(), "with Ann there Ben may let the sea have it")
	phones.ann.main.pastimes.leave()
	await until(func() -> bool: return with("ben").at("sand").is_empty(), "Ann gets up")
	his._before = true
	check(not his._may_wash() and his.next_step().is_empty(), "what was there before he came waits for her")
	his._ask_wave()
	check(his._wave < 0.0, "and no wave comes")
	his._before = false
	his._ask_wave()
	await until(func() -> bool: return hers.kept().lines.is_empty() and his.kept().lines.is_empty(), "what they drew together it may have", 30.0)
	await until(func() -> bool: return his._wave < 0.0, "it goes back out", 30.0)
	phones.ben.main.pastimes.leave()
	await wait(1.0)


## Whatever comes, nothing breaks.
func nonsense() -> void:
	for id: String in Alongside.SHARED:
		var one: Pastime = pastime("ann", id)
		var other: Pastime = pastime("ben", id)
		for key: String in ["k", "a", "p", "f", "s", "at", "w", "m", "j", "u", "h", "v", "all", "l", "t", "things", "b", "do", "new", "n", "q"]:
			for value: Variant in NONSENSE:
				for with_: Dictionary in [{key: value}, {key: value, "at": [1, 2, 3], "h": 3, "t": 1, "all": {}, "p": [1, 2, 3]}.merged({key: value}, true)]:
					one.heard("ben", with_)
					one.heard("nobody", with_)
					other.heard("ann", with_)
	for value: Variant in NONSENSE:
		with("ann").told("ben", "quiet", {"w": value})
		with("ann").told("ben", "quiet_do", {"w": value})
	with("ann").told("ben", "quiet", {"w": ""})
	await wait(3.0)
	for who: String in ["ann", "ben"]:
		for id: String in Alongside.SHARED:
			pastime(who, id).step(0.016)
	check(JSON.parse_string(JSON.stringify(phones.ann.sim.state)) != null, "her home can still be saved")


## Ann says goodnight with Ben at her cup, and his own cup is his own again.
func home_again() -> void:
	away("cat")
	pastime("cat", "cup").go_to()
	await until(func() -> bool: return pastime("cat", "cup").on, "Cat sits by the cup", 30.0)
	phones.ann.main.together.goodnight()
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.HOME and phones.ben.main.mode == phones.ben.main.Mode.HOME, "Ann says goodnight, and they are home", 60.0)
	await wait(1.0)
	for who: String in ["ben", "cat"]:
		var cup: Pastime = pastime(who, "cup")
		check(not phones[who].main.pastimes.is_on() and is_instance_valid(cup._root) and cup._root.get_parent() == phones[who].main.home, who + " has a cup of their own again")
		check(pastime(who, "stars").lines == pastime(who, "stars").kept().get("lines", []), who + "'s own sky")
		check(not pastime(who, "stars").lines.any(func(p: Array) -> bool: return 7 in p and 9 in p), "with nothing of Ann's in it")
		check(with(who).who.is_empty(), "and nobody is at anything")
