extends "res://tests/story_beside.gd"
## Norris and Ingrid, and Ines, in the real game: a queue, a scarf, a pile of presents, a flag that won't stay up, a cake on the ice, and
## owning up, both ways. Then Ines's pages and the gap in her book. Each case starts just before what it plays.
##   scripts/test.py story_beside_3      With a folder: a picture of each.


func case_a_queue_and_a_scarf() -> void:
	check(StoryJobs.fault(main.content) == "", "every job can be done: " + StoryJobs.fault(main.content))
	await _at(CAVES, ["norris:met"])
	check(_steps("own_wedding").has("Everybody is making something for Norris and Ingrid"), "it is in the list: %s" % [_steps("own_wedding")])
	await _at(CAVES, ["norris:met"], [], Callable(), 2)
	await _stand(Vector2i(6, 13))
	check(Named.ready(sim, "norris", main.clock.now()).is_empty(), "before the third part he has no more to say")
	await _talk("norris", "Stand behind him")
	await _finished("n3_queue")
	await picture("n3_queue")
	await _through()
	await _at(CAVES, ["norris:met"], ["n3_queue"])
	await _stand(Vector2i(6, 13))
	check(Named.ready(sim, "norris", main.clock.now()).get("id", "") == "wants", "then there is a wedding")
	await _talk("norris")
	check(Named.is_told(sim, "norris", "wants"), "he says so")
	var k := Knitted.part(sim)
	k.merge({"runs": [], "more": []}, true)
	# Nell is elsewhere. What she says is done with her in the next case.
	_has_done("n3_wool", main.clock.now())
	main.story_play.parts.beside_3.did("n3_wool")
	check(Scarves.rows(k) == 5 and Scarves.goal(k) == 55, "the first rows are on the needles: %s" % [k])
	await _talk("norris")
	check(StoryJobs.short(sim, StoryJobs.by_id("n3_scarf")) == {"knit:scarf": 1}, "five rows are no scarf")
	k.runs = [["moonflower", 5], ["ginger", 50]]
	check(StoryJobs.short(sim, StoryJobs.by_id("n3_scarf")).is_empty(), "fifty-five are")
	await _talk("norris", "Give it to him")
	await _finished("n3_scarf")
	await wait(1.0)
	check(Scarves.all(k).is_empty() and _did("norris:bright") == 1, "he has it, and it isn't grey")
	check(_did("norris:knitted") == 1 and _did("norris:pile") == 1, "it is the first of the pile")
	await _through()
	check(Named.ready(sim, "norris", main.clock.now()).get("id", "") == "presents", "and the others are coming")


func case_nell_and_the_pile() -> void:
	await _at("washing_cove", ["norris:met", "norris:wants"])
	await _talk("nell")
	check(StoryJobs.is_done(sim, "n3_wool") and Unfold.knows(sim, "knitting"), "Nell starts them off")
	_has_done("n3_scarf", main.clock.now())
	Named._kept(sim, "norris").told.presents = main.clock.now()
	await _talk("nell", "Take the blanket")
	await _finished("n3_blanket")
	await _at(CAVES, TO_ICE, ["n3_wool", "n3_scarf", "n3_blanket"], _hetty_comes)
	await _stand(Vector2i(8, 12))
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != "fire_ring")
	await _talk("baker")
	check("fire ring" in main.hud.toast_text() or StoryJobs.is_ready(sim, StoryJobs.by_id("n3_cake")), "she needs something to bake on: " + main.hud.toast_text())
	Favours.of(sim).told.r_hetty = 5.0
	await _talk("baker", "Hold the bag")
	await _finished("n3_cake")
	await _through()
	var job := StoryJobs.by_id("n3_put_blanket")
	main.story_play._go_to(job, 0, main.shore)
	await _finished("n3_put_blanket")
	main.story_play._go_to(StoryJobs.by_id("n3_put_cake"), 0, main.shore)
	await _finished("n3_put_cake")
	check(_did("norris:pile") == 3, "three are in one pile")
	await wait(1.0)
	await picture("n3_pile")
	check(_steps("own_wedding") == ["The flag won't stay up"], "and now the flag: %s" % [_steps("own_wedding")])


func case_the_flag() -> void:
	await _at(CAVES, TO_ICE, PILED)
	await _stand(Vector2i(6, 13))
	var s: NeighbourSpots = main.whereabouts.spots[CAVES]
	await until(func() -> bool: return s.has("norris") and s.ones.norris.tile == Vector2i(4, 13), "he is by the flag", 20.0)
	for i in 2:
		Berg.ask(sim)
		await until(func() -> bool: return not Berg.calls(sim), "he takes it down", 14.0)
		await until(func() -> bool: return "damp" in main.hud.toast_text() or "suit" in main.hud.toast_text(), "and has a reason", 4.0)
		if i == 0:
			await picture("n3_flag")
	Berg.ask(sim)
	await until(func() -> bool: return _did("norris:flag") == 1, "the third time he leaves it", 14.0)
	check(Berg.calls(sim), "it is up")
	check(_steps("own_wedding") == ["There's a cake for Ingrid"], "the cake is next: %s" % [_steps("own_wedding")])


func _ice_is_here() -> void:
	Berg.arrive(sim, main.clock.now(), CAVES)


func case_is_that_a_cake() -> void:
	await _at(CAVES, TO_ICE, PILED, func() -> void:
		Named.do(sim, "norris", "flag", main.clock.now())
		_ice_is_here())
	main.chill.place()
	await _stand(Vector2i(-2, 14))
	await until(func() -> bool: return main.scene_view.is_on() or main.hud.is_open(), "she sees the cake", 8.0)
	if not main.scene_view.is_on():
		await _through()
	check(Named.is_told(sim, "norris", "ice"), "it counts")
	await _watched()
	await _through()
	for i in 2:
		await _talk("ingrid")
	check(Named.is_told(sim, "ingrid", "met"), "she has been met")
	await _talk("ingrid", "Show her")
	await _finished("n3_show")
	await _through()
	check(Named.ready(sim, "norris", main.clock.now()).get("id", "") == "low", "he wants a word")


func _chose(what: String) -> void:
	Named._kept(sim, "norris").told.low = main.clock.now() - 80000.0
	Named._kept(sim, "norris").choice.right = what


func case_he_gives_them_back() -> void:
	await _at(CAVES, TO_LOW, PILED + ["n3_show"], func() -> void:
		_chose("back")
		_hetty_comes())
	await _stand(Vector2i(8, 13))
	check(main.story_play.node_of("norris") != null, "he has come along")
	await picture("n3_doors")
	check(_steps("own_wedding") == ["Nobody knows yet, except you"], "one line for it: %s" % [_steps("own_wedding")])
	await _talk("baker", "Hand back the cake")
	await _finished("n3_door_hetty")
	await _through()
	await _talk("norris", "Keep it.")
	await _finished("n3_door_you")
	await _through()
	check(_did("norris:doors") == 2 and not Named.is_told(sim, "norris", "told"), "Nell is last")
	await _at("washing_cove", TO_LOW, PILED + ["n3_show", "n3_door_hetty", "n3_door_you"], _chose.bind("back"))
	await _stand(Vector2i(8, 12))
	check(main.story_play.node_of("norris") != null, "he is beside Nell")
	await picture("n3_nell")
	await _talk("nell", "Stand by him")
	await until(func() -> bool: return Named.is_told(sim, "norris", "told"), "he has owned up", 10.0)
	await _watched()
	await _through()
	check(not NorrisWay.goes_round(sim), "and goes home")


func case_he_has_the_party() -> void:
	await _at(CAVES, TO_LOW, PILED + ["n3_show"], _chose.bind("party"))
	await _stand(Vector2i(12, 13))
	main.story_play._go_to(StoryJobs.by_id("n3_table"), 0, main.shore)
	await _finished("n3_table")
	await wait(1.0)
	main.story_play._go_to(StoryJobs.by_id("n3_cut"), 0, main.shore)
	await _finished("n3_cut")
	var s: NeighbourSpots = main.whereabouts.spots[CAVES]
	await until(func() -> bool: return s.has("norris") and s.ones.norris.tile == NorrisWay.BY_TABLE, "he comes to the table", 25.0)
	await wait(1.0)
	await picture("n3_party")
	await _talk("norris", "Hold the chair")
	await until(func() -> bool: return Named.is_told(sim, "norris", "told"), "he has owned up", 10.0)
	await _watched()
	await _through()


func case_thursdays() -> void:
	await _at(CAVES, TO_LOW + ["norris:told"], PILED, _chose.bind("back"))
	StoryJobs._kept(sim, "n3_scarf").look = {"wool": "ginger"}
	_ice_is_here()
	main.chill.place()
	await _stand(Vector2i(-2, 14))
	check(Named.ready(sim, "ingrid", main.clock.now()).get("id", "") == "chair", "somebody is waving")
	await _talk("ingrid")
	await _stand(Vector2i(6, 13))
	await _talk("norris", "Tell him Thursday")
	await _finished("n3_thursday")
	await _through()
	check(Wardrobe.items_on(sim, "named:ingrid").any(func(i: Dictionary) -> bool: return i.id == "scarf" and i.dye == "ginger"), "she has the scarf that was knitted for him")
	check(Named.ready(sim, "norris", main.clock.now()).is_empty(), "they haven't played yet")
	StoryJobs._kept(sim, "n3_thursday").left = true
	check(Named.ready(sim, "norris", main.clock.now()).get("id", "") == "after", "then they have")
	await _talk("norris")
	check(NorrisWay.has_cards_waiting(sim) and Berg.has_norris(sim, main.clock.now()), "and the first game is at once, whatever day it is")
	await _stand(Vector2i(-2, 14))
	check(main.story_play.node_of("norris") != null, "he is over there")
	await _talk("ingrid")
	check(Named.is_told(sim, "ingrid", "thursday"), "she waved, that first time")
	await _talk("ingrid", "Sit in")
	await _finished("n3_cards")
	await picture("n3_cards")
	await _through()
	check(_steps("own_wedding").is_empty(), "that is all of it")


func case_volume_nine() -> void:
	await _at(CAVES, ["m_below"], [], Callable(), 4)
	await _stand(Vector2i(11, 11))
	check(Folk.moments().m_late.soon, "she has something to say soon")
	await _talk("ines")
	check(Favours.is_told(sim, "m_late"), "what she thinks it is")
	check(_steps("own_book").has("Ines wonders if the caves listen as well"), "%s" % [_steps("own_book")])
	main.islanders.talk("ines")
	await _through("Turn the pages")
	for i in 3:
		await _through("Turn the page")
	await _finished("ines_pages")
	await wait(0.5)
	await _talk("ines")
	check(Favours.is_told(sim, "m_page"), "page two hundred and six")
	check(not Folk.moments().m_page.say.any(func(l: String) -> bool: return l.begins_with("nipper")), "and Nipper isn't there")
	sim.mark_seen("told:cup")
	await _talk("ines", "Write Nell")
	await _finished("ines_name")
	await _through()
	check(not Favours.is_told(sim, "m_ines_name"), "the name isn't told before the last part")
	check(not "ines" in Named.all(), "she is no animal")


func case_it_is_kept() -> void:
	await _at(CAVES, TO_LOW, PILED, _chose.bind("back"))
	StoryJobs._kept(sim, "n3_scarf").look = {"wool": "ginger"}
	Named.do(sim, "ines", "pages", main.clock.now())
	var home: Dictionary = JSON.parse_string(JSON.stringify(sim.state))
	check(Mend.home(home, sim.content, GameClock.time()).is_empty(), "nothing in it has to be mended")
	check(home.story.jobs.n3_scarf.look.wool == "ginger" and home.neighbours.ines.did.pages.size() == 1, "and all of it is there")


## Scene 29 has only those in it who have been met, and Bartle says why he laughs only to somebody who knows already.
func case_who_is_in_the_scene() -> void:
	await _at(CAVES, TO_LOW, PILED, _chose.bind("party"))
	for id: String in ["norris_says_so", "norris_says_so_doors"]:
		for knows: Array in [[], ["baker"], ["bartle"], ["bartle", "r_bartle", "choir_low", "baker"]]:
			for who: String in ["baker", "bartle", "choir_low"]:
				sim.state.people.erase(who)
				if who in knows:
					sim.state.people[who] = {"talks": 2}
			Favours.of(sim).told.erase("r_bartle")
			if "r_bartle" in knows:
				Favours.of(sim).told.r_bartle = 5.0
			var s: Dictionary = main.scene_view._for_this_home(SceneView.by_id(id))
			check(s.shots.size() == 5, "%s has five shots with %s: %d" % [id, knows, s.shots.size()])
			check(s.cast.has("bartle") == ("bartle" in knows) and s.cast.has("nell"), "%s: %s" % [id, s.cast.keys()])
			var says: Array = s.shots.filter(func(shot: Dictionary) -> bool: return shot.has("says")).map(func(shot: Dictionary) -> String: return shot.who)
			check(says == (["norris"] if knows == ["bartle"] else ["norris", "bartle"] if "bartle" in knows else ["norris", "nell"]), "%s, %s: %s" % [id, knows, says])
			check(main.scene_view.begin(id), id + " begins")
			for i in 5:
				await until(func() -> bool: return main.scene_view.shot == i, "shot %d" % i, 30.0)
				if not main.view.is_leaving():
					check(main.view.position.distance_to(main.scene_view._eye) < 0.01, "the view is there as soon as they are")
			main.scene_view.skip()
			await until(func() -> bool: return not main.scene_view.is_on(), "it is over")
