extends "res://tests/home_base.gd"
## What the workbench makes from the island's further places: shelters, a wax lamp, a bell and a glasshouse. The rules, then by touch.
## godot --headless --path game --fixed-fps 160 -s res://tests/shelters_test.gd

const T0 := 1782000000.0
const H := 3600.0


func play() -> void:
	the_rules()
	who_moves_in()
	await by_hand()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.items = []
	s.state.home.plants = []
	s.state.bag.materials = {"driftwood": 20, "stone": 0, "fibre": 0}
	return s


func lay(s: Sim, id: String, x: int, y: int) -> Dictionary:
	var item := {"id": id, "from_place": "long_sand", "skin": null, "uid": 5000 + s.state.home.items.size(), "tile": [x, y], "turn": 0}
	s.state.home.items.append(item)
	return item


func grown(s: Sim, id: String, x: int, y: int) -> Dictionary:
	var p := s._add_plant(id, Vector2i(x, y), "river_mouth", T0)
	p.stage = 2
	p.stage_ready_utc = null
	p.gift_ready_utc = T0
	return p


func the_rules() -> void:
	for kind: String in Materials.FOUND:
		check(Materials.home_of(kind) != "", "%s is found somewhere" % kind)
	for job: String in Workshop.JOBS:
		for of: String in Workshop.SUITS[job]:
			var id := Workshop.thing_of(job, of)
			check(main.content.objects.has(id) and main.content.said.workshop.has("of_%s_%s" % [of, job]), "a %s of %s is a thing with something to say" % [job, of])
	var s := fresh()
	check(Workshop.jobs(s) == ["feeder", "channel"], "what can't be made yet isn't shown")
	s.state.bag.materials.merge({"reeds": 8, "glass": 11})
	check(Workshop.jobs(s) == ["feeder", "channel", "shelter", "glasshouse"], "it is once there is something to make it of")
	check(Workshop.make(s, "glasshouse", {"of": "glass"}).is_empty() and int(s.state.bag.materials.glass) == 11, "nothing is taken when there is too little")
	var got := Workshop.make(s, "shelter", {"of": "reeds", "paint": "pigface"})
	check(got.size() == 1 and got[0].id == "reed_nest" and got[0].skin == "pigface" and int(s.state.bag.materials.reeds) == 0, "a nest is made, in the colour chosen: %s" % [got])
	var night := grown(s, "moonflower", 1, 1)
	var day := grown(s, "sea_daisy", 1, 4)
	var lamp := lay(s, "wax_lamp", 2, 2)
	check(Links.by_a_lamp(s) == [night], "moths go to the night flower and not to the daisy")
	Links.step(s, T0)
	check(Links.has(s, "moths"), "which is written down")
	check(int(s.pick(night, T0).n) == int(s.pick(day, T0).n) + 1, "and there is one more to pick")
	lamp.on = false
	check(Links.by_a_lamp(s).is_empty(), "nobody comes to a lamp that is out")
	lay(s, "glasshouse", 4, 4)
	var inside := s._add_plant("ginger", Vector2i(5, 5), "river_mouth", T0)
	var outside := s._add_plant("ginger", Vector2i(8, 5), "river_mouth", T0)
	check(absf((inside.stage_ready_utc - T0) * 2.0 - (outside.stage_ready_utc - T0)) < 1.0, "it takes half as long under glass")
	s._advance_plants(T0 + 500.0 * H)
	check(s.pick(inside, T0 + 500.0 * H).size() > 0 and s.pick(outside, T0 + 500.0 * H).size() > 0 and inside.gift_ready_utc < outside.gift_ready_utc, "and to bear again")


func who_moves_in() -> void:
	for each: Array in [["nest_door", "day", ["fairy_wren"]], ["hollow_door", "night", ["glider", "owl"]], ["bank_door", "day", ["bee_eater", "kingfisher"]]]:
		var s := fresh()
		for id: String in Wildlife.all():
			Wildlife.of(s).met_utc[id] = T0
		var here := Wildlife.about(s, "home", each[1], "clear", {each[0]: 1}, 2)
		check(here.any(func(a: Dictionary) -> bool: return a.id in each[2] and a.spot == each[0]), "somebody lives behind a %s: %s" % [each[0], here])
	var early := fresh()
	check(Wildlife.is_held_back(early, "glider"), "a glider is one of the later ones")
	var first := Wildlife.about(early, "home", "night", "clear", {"hollow_door": 1}, 2)
	check(first.size() == 1 and first[0].spot == "hollow_door" or Wildlife.has_news(early, "home"), "but a hollow of its own is an invitation: %s" % [first])


func making() -> Making:
	return main.furniture.sets.craft.making


func by_hand() -> void:
	sim.state.bag.materials.merge({"clay": 9, "copper": 20, "glass": 30, "wax": 9, "reeds": 9, "bark": 9, "sandstone": 9}, true)
	put("workbench", Vector2i(2, 2))
	await tap_thing("workbench", Vector3(-0.5, 0.8, 0))
	await until(func() -> bool: return making() != null, "a touch on the bench begins")
	await wait(1.5)
	check(making().jobs.filter(func(job: String) -> bool: return job != making().row.shadow).size() == 6, "there is more to make: %s" % [making().jobs])
	for job: String in ["shelter", "lamp", "bell", "glasshouse"]:
		var i := making().jobs.find(job)
		for n in 4:
			if making().job_box(i).end.x < making().size.x:
				break
			await drag(making().jobs_box().get_center() + Vector2(90, 0), making().jobs_box().get_center() - Vector2(90, 0))
		await tap_at(making().job_box(i).get_center())
		check(making().job == job, "%s is chosen" % job)
		for of in making().materials.size():
			await tap_at(making().of_middle(of))
			await wait(0.6)
			await picture("bench_%s_%s" % [job, making().look.of])
			await tap_at(making().make_box().get_center())
			await wait(0.2)
	for id: String in ["reed_nest", "bark_hollow", "sandstone_bank", "wax_lamp", "copper_bell", "glasshouse"]:
		check(sim.stored_count(id) == 1, "%s is in the satchel" % id)
	await tap_at(Vector2(195, 80))
	await until(func() -> bool: return making() == null and not main.hud.framing, "a touch beside it steps back")
	var at := {"reed_nest": Vector2i(0, 4), "bark_hollow": Vector2i(2, 5), "sandstone_bank": Vector2i(4, 4), "wax_lamp": Vector2i(1, 5), "copper_bell": Vector2i(5, 2), "glasshouse": Vector2i(0, 0)}
	sim.state.home.terraces = ["terrace_1", "terrace_2"]
	for id: String in at:
		check(not sim.place_stored(id, at[id], 0, main.clock.now()).is_empty(), "%s finds a place" % id)
	for p: Array in [["ginger", Vector2i(0, 0)], ["pigface", Vector2i(1, 0)], ["moonflower", Vector2i(0, 1)], ["sea_daisy", Vector2i(1, 1)]]:
		var plant := sim._add_plant(p[0], p[1], "long_sand", main.clock.now() - 90000.0)
		plant.stage = 2
		plant.gift_ready_utc = main.clock.now()
	main.home.refresh()
	await wait(1.5)
	await picture("garden")
	var animal := Kin.mine(sim)
	await tap_thing("copper_bell", Vector3(0, 0.85, 0))
	await until(func() -> bool: return sim.seen("used:copper_bell"), "the bell is rung")
	await wait(0.6)
	check(main.hud.toast_text() == main.content.said.workshop["rung" if sim.seen("rung") else "nobody" if animal.is_empty() else "resting"], "and somebody says who heard: %s %d" % [main.hud.toast_text(), animal.size()])
	await wait(4.0)
	var lamp: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "wax_lamp")[0]
	await tap_thing("wax_lamp", Vector3(0, 0.4, 0))
	await until(func() -> bool: return not sim.is_on(lamp), "the lamp goes out")
	await tap_thing("bark_hollow", Vector3(0, 0.95, 0))
	await until(func() -> bool: return sim.seen("used:bark_hollow"), "a look into the hollow")
	await guests()


## Whoever a shelter is for sits at its door, by day and by night.
func guests() -> void:
	sim.state.visit.number = 9
	for id: String in Wildlife.all():
		Wildlife.of(sim).met_utc[id] = main.clock.now()
	sim.switch(sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "wax_lamp")[0])
	for when: Array in [["day", ["nest_door", "bank_door"]], ["night", ["hollow_door"]]]:
		main.light_override = when[0]
		main.wildlife._drawn.clear()
		await wait(4.0)
		var there: Array = main.wildlife.at_home.ones.filter(func(o: Critters.One) -> bool: return o.spot in when[1])
		check(not there.is_empty(), "somebody is at the door by %s: %s" % [when[0], main.wildlife.at_home.ones.map(func(o: Critters.One) -> String: return o.id + ":" + o.spot)])
		main.view.zoom = 0.45
		for one: Critters.One in there:
			main.view.slide = one.node.global_position - main.view._focus
			await wait(1.0)
			await picture("guest_%s" % one.id)
		if when[0] == "night":
			main.view.slide = main.home.things[int(sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "wax_lamp")[0].uid)].global_position - main.view._focus
			await wait(1.0)
			await picture("lamp")
	main.light_override = "day"
	await wait(2.0)
	main.view.zoom = 0.45
	main.view.slide = main.home.things[int(sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "glasshouse")[0].uid)].global_position - main.view._focus
	await wait(1.0)
	await picture("glasshouse")
