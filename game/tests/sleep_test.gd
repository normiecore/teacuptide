extends "res://tests/pastime_kit.gd"
## Sleeps until morning in the hammock, rests until evening, and checks that the parts of the story that needed a night go on, that
## the garden doesn't, and that nobody sleeps the time away with company.

const DAY := 86400.0


func _init() -> void:
	Story.switch(false)  # The old beginning. With the story: story_hour_test.gd and story_test.gd.


func play() -> void:
	if wants("rules"):
		rules()
	if wants("morning"):
		await morning()
	if wants("nights"):
		await nights()
	if wants("evening"):
		await evening()
	if wants("dark"):
		await dark()
	if wants("company"):
		await company()


func rules() -> void:
	var s := Sim.new(sim.content, 7)
	var now := 1000000.0
	check(Sleep.between(s, 0.0, now * 2.0) == 0, "nobody has slept yet")
	var before := Named.nights(s, now - 60.0, now)
	Sleep.through(s, now, 3)
	check(Named.nights(s, now - 60.0, now) == before + 3, "three nights slept through are three nights for the story")
	check(Named.nights(s, now + 60.0, now + 120.0) == 0, "and none for what is heard afterwards")
	for i in 60:
		Sleep.through(s, now + i, 1)
	check(s.state.sleep.nights_utc.size() == Sleep.KEPT and int(s.state.sleep.n) == 63, "only the last are kept, and the count goes on")


func lies() -> void:
	main.uses.touch(sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "hammock")[0], Vector2(195, 400))
	await until(func() -> bool: return main.person.action == "lie" and main.hud.is_open(), "lying in the hammock", 40.0)


func hammock() -> void:
	if not sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "hammock"):
		sim.state.home.items = []
		sim.state.home.plants = []
		put("hammock", Vector2i(0, 1))
		main.walker.enter(Vector2i(2, 3), main.home.tile_middle, main.open_at_home)


func morning() -> void:
	light("day")
	hammock()
	await lies()
	await picture("asks")
	check(button("After one nights") == null and button("Just lie here") != null, "one night isn't offered twice")
	var garden := JSON.stringify(sim.state.home.items)
	film("morning")
	await press("In the morning")
	check(main.sleeping.is_on() and not main.hud.is_open(), "the sky begins to turn")
	var hours := {}
	for i in 60:
		await wait(0.05)
		hours[int(main.hud.dial.hour)] = true
		if not main.sleeping.is_on():
			break
	check(hours.keys().any(func(h: int) -> bool: return h >= 22 or h < 4), "it goes through the night: %s" % [hours.keys()])
	await until(func() -> bool: return not main.sleeping.is_on(), "morning", 20.0)
	await wait(2.5)
	cut()
	check(main.light_now() == "dawn" and not sim.by_night and not sim.by_dusk, "it is first light")
	check(int(sim.state.sleep.n) == 1, "one night has gone by")
	check(JSON.stringify(sim.state.home.items) == garden, "nothing in the garden has moved on")
	check(main.view.shot != "framed", "the view is back")
	await picture("morning")
	main.save()
	check(int(main.save_file.read().sleep.n) == 1, "and it is saved")


## Somebody with a part that takes three nights: the question says so, and offers them.
func nights() -> void:
	light("day")
	var kept := Named._kept(sim, "walter")
	for c: Dictionary in Named.chapters("walter"):
		if c.id == "after":
			break
		kept.told[c.id] = main.clock.now()
	Named._kept(sim, "pearl").told.met = main.clock.now()
	hammock()
	await lies()
	var next := Sleep.soonest(sim, main.clock.now())
	check(next.get("who") == "walter" and int(next.nights) == 3, "his next part is three nights away: %s" % next)
	await picture("asks_nights")
	check(button("Just lie here") == null, "the tray stays low")
	var n := int(sim.state.sleep.n)
	await press("After three nights")
	check(main.sleeping.is_on(), "three nights begin")
	touch(Vector2(195, 300), true)
	await process_frame
	touch(Vector2(195, 300), false)
	check(main.sleeping._quick > 1.0, "a touch hurries them")
	await until(func() -> bool: return not main.sleeping.is_on(), "the third morning", 20.0)
	check(int(sim.state.sleep.n) == n + 3 and Named.ready(sim, "walter", main.clock.now()).get("id") == "after", "and he has something to tell")


func evening() -> void:
	light("day")
	hammock()
	var n := int(sim.state.get("sleep", {}).get("n", 0))
	await lies()
	await press("This evening")
	await until(func() -> bool: return not main.sleeping.is_on(), "evening", 20.0)
	await wait(1.0)
	check(main.light_now() == "dusk" and sim.by_dusk and int(sim.state.get("sleep", {}).get("n", 0)) == n, "it is evening, for the story too, and no night went by")
	await picture("evening")
	light("day")
	await wait(0.3)
	check(sim.by_dusk, "a look at another light on the dial doesn't change that")


## Somebody whose part is told in the dark: that is what is offered, and it is dark for the story then.
func dark() -> void:
	light("day")
	main._rested = ""
	await wait(0.3)
	var next := {"nights": 0, "evening": true}
	check(main.sleeping._in_the_dark(next) and not main.sleeping._in_the_dark({}), "only waiting for tonight")
	main.sleeping.until("night", 0)
	await until(func() -> bool: return not main.sleeping.is_on(), "after dark", 20.0)
	await wait(0.3)
	check(sim.by_night and not sim.by_dusk, "it is night, for the story too")


func company() -> void:
	main.together.party = Party.new()
	check(main.sleeping.ways().is_empty(), "with friends about there is no sleeping the time away")
	main.together.party = null
