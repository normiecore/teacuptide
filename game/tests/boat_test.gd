extends "res://tests/home_base.gd"
## The sailing boat: its rules, then built and taken out by touch, by day, at dusk and by night.
## godot --headless --path game --fixed-fps 160 -s res://tests/boat_test.gd

const T0 := 1782000000.0


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func play() -> void:
	rules()
	broken()
	await built_by_hand()
	await rowed()
	await sailed()
	await by_night()
	await not_alone()
	await no_going_now()
	await kept_through_everything()


func boat() -> Pastime:
	return main.pastimes.named("sailing")


func says(key: String) -> String:
	return main.content.said.boat[key]


func light(which: String) -> void:
	main.set_light(which)


func rules() -> void:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	var after: Array = main.content.objects.sail_boat.after
	s.mark_seen("planks_used")
	s.mark_seen("made:rope")
	Fishing.of(s).n = 7
	check(not Deeds.met(s, after), "seven fish are not enough")
	Fishing.of(s).n = 8
	check(Deeds.met(s, after) and Deeds.is_lasting(after), "after the eighth anybody could think of a boat, and that stays so")
	for hour: String in ["dawn", "day", "dusk", "night"]:
		var who := Fishing.all().filter(func(id: String) -> bool: return Fishing.fits(id, Fishing.DEEP, hour))
		check(who.size() >= 1, "somebody lives in the deep: %s %s" % [hour, who])
	var ours := ["pearl_perch", "southern_bluefin_tuna", "nannygai", "lanternfish"]
	check(Fishing.all().filter(func(id: String) -> bool: return ["dawn", "day", "dusk", "night"].any(func(h: String) -> bool: return Fishing.fits(id, Fishing.DEEP, h))).size() == ours.size(), "and nobody else")
	for id: String in ours:
		check(["long_sand", "washing_cove", "sea"].all(func(p: String) -> bool: return not Fishing.fits(id, p, "day") and not Fishing.fits(id, p, "night")), "%s only there" % id)
	check(not Fishing.is_giant({"id": "southern_bluefin_tuna", "cm": 180.0, "place": Fishing.DEEP}), "nobody that long is carried home from a boat")
	var stages := Stages.of(main.content, "sail_boat")
	check(stages.size() == 3 and ("cloth" in Materials.ALL) == stages[1].cost.has("cloth"), "the sail is of cloth as soon as there is any: %s" % [stages[1].cost])
	check(stages[2].cost.has("paper_lantern"), "and the lantern of paper")
	for level: String in Content.ROOM_RECTS:
		s.state.home.terraces = [level]
		check(not s.can_place("sail_boat", Content.ROOM_RECTS[level].position, 0), "it doesn't go into a %s" % level)
	var b := {"id": "sail_boat", "built": 2}
	check(SailBoat.stops(b, "night", false) == "dark" and SailBoat.stops(b.merged({"built": 3}, true), "night", false) == "", "after dark it takes a lantern")
	check(SailBoat.stops(b, "day", true) == "walking" and SailBoat.stops(b, "dusk", false) == "", "and what else stops it")


## Whatever a damaged home says of it, it can be drawn and taken out.
func broken() -> void:
	for look: Variant in [null, {}, {"sail": 5}, {"sail": []}, {"sail": ["red", 4, null]}, {"sail": "f6ead0"}, 7, "x"]:
		check(SailBoat.sail({"id": "sail_boat", "look": look}) == SailBoat.USUAL, "%s is drawn with the usual sail" % [look])
	var b := {"id": "sail_boat", "built": 2, "look": {"sail": ["3f8f98", "zz", "f2e4c6", "e9b44c", "8a5a78"]}}
	check(SailBoat.sail(b) == ["3f8f98", "f2e4c6", "e9b44c"], "three colours at most, and only colours")
	var file: Variant = FurnitureModels.script_for("sail_boat")
	check(file.own_look(b) != "" and ObjectModels.get_mesh("sail_boat~2", FurnitureModels.dye_of(b)).get_surface_count() == 1, "its own sail is drawn in one piece with it")
	check(FurnitureModels.dye_of({"id": "sail_boat", "built": 1, "look": b.look}) == "", "without a sail there is nothing to colour")
	var usual: Variant = sim.state.get("cloth")
	b.look = null
	sim.state.cloth = ["ginger"]
	SailBoat.weave(sim, b, {"planks": 3})
	check(b.look == null, "without cloth the sail stays as it is")
	SailBoat.weave(sim, b, {"cloth": 1})
	check(b.look.woven == ["ginger"] and SailBoat.sail(b)[0] == Pottery.colour("ginger").to_html(false) and SailBoat.sail(b).size() == 2, "cloth of one colour gives a sail of that and a paler one: %s" % [b.look])
	sim.state.cloth = ["pigface", "ginger"]
	SailBoat.weave(sim, b, {"cloth": 2})
	check(b.look.woven == ["ginger", "pigface"] and SailBoat.sail(b).size() == 2, "what goes in later adds its own colours: %s" % [b.look])
	check(Friends._tidy_look(b).get("sail") == b.look.sail, "friends see it")
	b.parts = [{"id": "paper_lantern", "parts": [{"id": "gift:pigface"}, {"id": "gift:ginger"}]}]
	SailBoat.hang(sim, b)
	b.built = 3
	check(SailBoat.light(b).size() == 2 and Friends._tidy_look(b).get("light") == b.look.light and file.own_look(b).count("|") == 2, "its lantern has the colours of its flowers: %s" % [b.look])
	check(ObjectModels.get_mesh("sail_boat", FurnitureModels.dye_of(b)).get_surface_count() == 1, "and is drawn in one piece with the rest")
	Mend._thing({"id": "sail_boat", "look": {"sail": 4, "woven": [2]}}, PackedStringArray())
	sim.state.cloth = usual if usual != null else []


func token(kind: String) -> int:
	return main.arrange.tokens.find_custom(func(t: Dictionary) -> bool: return t.kind == kind)


func built_by_hand() -> void:
	light("day")
	sim.mark_seen("planks_used")
	sim.mark_seen("tokens")
	Unfold.came(sim, 0.0)
	sim.state.unfold.known.fishing = {"t": 0.0}
	for place: String in ["sounding_caves", "washing_cove", "grass_shoulder"]:
		sim.state.places.get_or_add(place, {"spots": [], "refills_utc": 0.0}).visits = 1
	put("site_sail_boat", Vector2i(1, 1))
	sim.state.bag.materials.merge({"planks": 8, "rope": 3}, true)
	await wait(0.6)
	await tap_thing("site_sail_boat", Vector3(0, 0.2, 0))
	await until(func() -> bool: return sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "sail_boat"), "the hull is built")
	await wait(2.5)
	await picture("stage_1")
	for n: int in [2, 3]:
		main.hands.keep_warm(int(thing("sail_boat").uid))
		var cost: Dictionary = Stages.next(main.content, thing("sail_boat")).cost
		for m: String in cost:
			if Stages.is_part(m):
				for i in int(cost[m]):
					sim.state.bag.stored_items.append({"id": m, "from_place": "long_sand", "skin": null}.merged({"parts": [{"id": "gift:pigface"}, {"id": "gift:ginger"}]} if m == "paper_lantern" else {}))
			else:
				sim.state.bag.materials[m] = int(cost[m])
		await until(func() -> bool: return token("build") >= 0 and main.arrange.token_at(main.arrange.tokens[token("build")].at) >= 0, "Build on lies beside it")
		await wait(0.3)
		await tap_at(main.arrange.tokens[token("build")].at)
		await until(func() -> bool: return main.stages.page != null, "it opens the tray")
		await wait(1.0)
		await tap_at(main.stages.page.button_box().get_center())
		await until(func() -> bool: return Stages.built(thing("sail_boat")) == n, "stage %d is built" % n)
		await wait(2.5)
		await picture("stage_%d" % n)
		main.hud.close()


## Touches the boat in the garden and waits until it is on the water.
func launch() -> void:
	await wait(0.4)
	await tap_thing("sail_boat", Vector3(0.0, 0.6, 0.45))
	await until(func() -> bool: return boat().on, "the boat goes out", 20.0)
	await wait(1.5)


func home_again() -> void:
	await tap_at(main.pastimes._middle())
	await until(func() -> bool: return main.mode == main.Mode.HOME, "they are home")
	await wait(1.2)
	var it := thing("sail_boat")
	check(main.home.things[int(it.uid)].visible and main.walker._open.call(main.walker.tile) and main.person.position.distance_to(main.home.tile_middle(main.walker.tile)) < 0.6, "the boat is on its cradle, and they stand beside it")


func press(what: String) -> void:
	await until(func() -> bool: return boat().next_step().get("say", "") == what and main.pastimes._next.modulate.a > 0.9 and main.pastimes._step.get("say", "") == what, "'%s' is on the button, not '%s'" % [what, boat().next_step().get("say", "")], 40.0)
	await tap_at(main.pastimes._next.position + main.pastimes._next.size * 0.5)


func rowed() -> void:
	thing("sail_boat").built = 1
	main.home.refresh()
	await launch()
	check(not main.home.things[int(thing("sail_boat").uid)].visible and main.person.global_position.y < 1.0, "it is on the water, and not in the garden")
	await wait(3.0)
	await picture("row_day")
	var was: Vector3 = boat().here()
	var at: float = boat()._a
	await press(says("row"))
	await until(func() -> bool: return absf(boat()._a - at) > 0.2, "it is rowed round the crab", 60.0)
	await picture("row_round")
	await tap_at(Vector2(90, 640))
	await wait(6.0)
	check(boat().here().distance_to(was) > 1.0 and boat()._r <= boat()._furthest() + 0.01 and boat()._r >= boat()._nearest() - 0.01, "a touch on the water sends it there")
	check(Vector2(boat().here().x, boat().here().z).length() > Island.OUT_AT_SEA, "and never onto the land")
	check(not boat()._can_fish(), "there is nothing deep so near")
	var r: float = boat()._r
	await wait(12.0)
	check(boat().on and absf(boat()._r - r) < 8.0, "left alone, it lies there")
	await home_again()


func catch_one(id: String, name: String) -> void:
	var b := boat()
	await press(says("cast"))
	await until(func() -> bool: return b.stage == b.OUT, "the float is out")
	await wait(1.2)
	await picture("line_" + name)
	b._who = {"id": id, "cm": float(Wildlife.all()[id].caught.cm[1]) - 4.0}
	await until(func() -> bool: return b._hooked, "somebody pulls", 60.0)
	b._bite._since = 9.0
	await tap_at(Vector2(200, 300))
	await until(func() -> bool: return b.stage == b.HELD, "%s is up" % id, 10.0)
	await wait(1.6)
	await picture("fish_" + id)
	check(Wildlife.has_met(sim, id) and Fishing.of(sim).best[id].place == Fishing.DEEP, "%s is in the book" % id)


func sailed() -> void:
	thing("sail_boat").built = 2
	thing("sail_boat").look = {"sail": ["f6ead0", "3f8f98"]}
	main.home.refresh()
	await wait(0.5)
	await launch()
	await wait(3.0)
	await picture("sail_day_near")
	var b := boat()
	await press(says("out"))
	await until(func() -> bool: return b.is_deep(), "it gets to the deep water", 60.0)
	await wait(4.0)
	await picture("sail_day")
	await catch_one("pearl_perch", "day")
	await press(says("keep"))
	await wait(0.6)
	check(SeaLife.who(sim).has("pearl_perch") and b.stage == b.FREE, "it lives in the shell now")
	await catch_one("southern_bluefin_tuna", "day_2")
	await press(main.words.what_next.sailing.free)
	await wait(0.6)
	check(not SeaLife.who(sim).has("southern_bluefin_tuna"), "nobody that long goes in")
	light("dusk")
	await wait(3.0)
	await picture("sail_dusk")
	await catch_one("nannygai", "dusk")
	b.leave()  # With somebody in their hands.
	await wait(1.0)
	check(SeaLife.who(sim).has("nannygai") and main.mode == main.Mode.HOME, "called home, nobody is lost")
	thing("sail_boat").look = null


func by_night() -> void:
	light("night")
	thing("sail_boat").built = 2
	main.home.refresh()
	await wait(0.4)
	await tap_thing("sail_boat", Vector3(0.0, 0.6, 0.45))
	await wait(4.0)
	check(not boat().on, "without a lantern it stays at home after dark")
	thing("sail_boat").built = 3
	main.home.refresh()
	await wait(0.5)
	await picture("stands_night")
	await launch()
	await wait(3.0)
	await picture("sail_night_near")
	var b := boat()
	check(b.lights().size() == 1 and b.sea_glow != Vector3.ZERO, "its lantern is lit and the water shines")
	await press(says("out"))
	await until(func() -> bool: return b.is_deep(), "it gets out there", 60.0)
	await wait(4.0)
	await picture("sail_night")
	await catch_one("lanternfish", "night")
	await press(says("keep"))
	await wait(0.6)
	check(SeaLife.who(sim).has("lanternfish"), "a small light in the shell")
	await home_again()
	check(b.sea_glow == Vector3.ZERO and b.lights().is_empty(), "and at home it is dark again")
	light("day")


## Whoever goes alone has somebody from the island with them, or a small crab. Left alone it drifts, and somebody comes up.
func not_alone() -> void:
	light("dusk")
	var b := boat()
	sim.state.people.get_or_add("nell", {})["talks"] = 1
	sim.state.quiet.erase("outings")
	Outings.did(sim, "sailing", 1.0)
	await launch()
	check(b._mate_id == "nell" and b._mate.global_position.distance_to(b.here()) < 1.6, "Nell comes along: '%s'" % b._mate_id)
	b._out_for = b.SAYS[0]
	await wait(1.0)
	check(main.hud._said.text in BoatVisitors.data.aboard.nell, "and says something: %s" % main.hud._said.text)
	await picture("with_nell")
	_floats(b)
	b._quiet = 60.0
	b._idle = 60.0
	b.visitors._next = 999.0
	b.finds._next = 999.0
	var was: float = b._a
	await wait(5.0)
	check(b._drifting and absf(b._a - was) * b._r > 0.6 and absf(b._a - was) * b._r < 4.5, "left alone it drifts a little: %.2f m" % (absf(b._a - was) * b._r))
	check(BoatVisitors.could(Sim.new(main.content, 3), 50.0, "dusk").keys() == ["whale"], "nobody comes up whom this home hasn't met, but the whale")
	check(BoatVisitors.could(sim, 20.0, "dusk").keys().all(func(id: String) -> bool: return id != "whale"), "and it only far out")
	b.visitors.come("whale", -1.0)
	await wait(9.0)
	check(not b._drifting and main.view.further_off > 3.0, "the boat lies still for the whale, and the view draws back")
	await picture("whale")
	b._out_for = 100.0
	await home_again()
	check(Outings.times(sim, "sailing") == 2 and main.view.further_off == 0.0, "it was an outing")
	var c: Dictionary = sim.crabs.out()[0] if not sim.crabs.out().is_empty() else {}
	if not c.is_empty():
		sim.crabs.data.walking_uid = int(c.uid)
		await launch()
		check(b._pal != null and b._mate == null, "the next time a small crab comes")
		await wait(2.0)
		await picture("with_crab")
		await home_again()
	light("day")


## Something floats past by itself, and whoever came along pulls at the other end of a net.
func _floats(b: Pastime) -> void:
	b.finds._next = 0.0
	b.finds.look_out(0.1)
	check(not b.finds.all().is_empty(), "something floats past")
	b.finds.comes(301, 4, b._a + 0.02, b._r + 2.5)
	b.finds.comes(302, 1, b._a - 0.05, b._r + 2.5)
	var had: int = b.finds.got.size()
	b._scoop(301)
	check(b.finds.holder(301) == "me", "one touch takes hold of a net")
	for i in 30:
		b._find(0.1)
	check(b.finds.got.size() == had + 3, "and Nell pulls: %s" % [b.finds.got])
	b._scoop(302)
	check(b.finds.got.size() == had + 4, "a glass float comes aboard at one touch")
	for i in 30:
		b.finds._bring("shells", b.here(), 0)
	check(b.finds.got.size() == BoatFinds.MOST, "no more than the boat holds")


func no_going_now() -> void:
	var b := boat()
	sim.state.crab.leaves_utc = main.clock.now() - 1.0
	await launch_is_refused("walking")
	await until(func() -> bool: return not main.crab_is_moving(), "the crab gets there", 90.0)
	await launch()
	sim.state.crab.leaves_utc = main.clock.now() - 1.0
	await until(func() -> bool: return main.crab_is_moving(), "the crab sets off", 60.0)
	await wait(6.0)
	check(b.on and b.here().distance_to(main.crab.position * Vector3(1, 0, 1)) < 34.0, "on its rope, the boat comes along")
	await picture("along")
	sim.state.crab.walk_started_utc = 0.0
	await until(func() -> bool: return not main.crab_is_moving(), "and gets there too", 90.0)
	sim.state.crab.leaves_utc = main.clock.now() + 9e6
	await home_again()


func launch_is_refused(_why: String) -> void:
	await until(func() -> bool: return main.crab_is_moving(), "the crab sets off", 60.0)
	await tap_thing("sail_boat", Vector3(0.0, 0.6, 0.45))
	await wait(4.0)
	check(not boat().on, "it can't go out while the crab walks")
	sim.state.crab.walk_started_utc = 0.0


func kept_through_everything() -> void:
	light("day")
	main.view.still = true
	await launch()
	await press(says("out"))
	await until(func() -> bool: return boat().is_deep(), "with less movement it is there at once", 8.0)
	await wait(1.0)
	var file := SaveFile.new("user://boat_%d.json" % OS.get_process_id())
	main.save(false)
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), main.clock.now() + 60.0)
	var it: Dictionary = again.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "sail_boat")[0]
	check(Stages.built(it) == 3, "closed in the middle of a trip, the boat is at home and whole")
	file.erase()
	await home_again()
	main.view.still = false
	it = thing("sail_boat")
	it.look = {"sail": ["e9b44c", "8a5a78", "f6ead0"]}
	sim.put_away(it)
	main.home.refresh()
	check(sim.state.bag.stored_items[-1].built == 3 and SailBoat.sail(sim.state.bag.stored_items[-1]).size() == 3, "put away, it keeps its stages and its sail")
	var back := sim.place_stored("sail_boat", Vector2i(1, 1), 0, main.clock.now())
	main.home.refresh()
	await wait(1.0)
	check(Stages.built(back) == 3 and SailBoat.sail(back).size() == 3, "and has them when it is back")
	await picture("own_sail")
