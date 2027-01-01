extends "res://tests/story_kit.gd"
## The side stories of Agnes, Maud and Wren (data/story/beside_4.json).
##   scripts/test.py story_beside_4      With a folder: a picture of each.


## Whoever is out on the beaches today is brought to where the player is.
func brings(who: String) -> void:
	Folk.of(sim).about["washing_cove"] = [who]
	main.shore.show_life(sim)
	await wait(1.0)
	check(main.shore.people.has(who), who + " is here")


func case_a_cutting_and_three_boots() -> void:
	await begins()
	check(Folk.may_come(sim, "gardener"), "she is about from the third part on")
	await brings("gardener")
	main.islanders.talk("gardener")
	await through()
	check(Folk.is_known(sim, "gardener"), "she has said hello")
	var it: Array = Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "own_cutting")
	check(it.size() == 1 and Patterns.knows(sim, "glasshouse") and Patterns.knows(sim, "large_glasshouse"), "what she needs is in the list, and can be made")
	check(main.story_play.talk("gardener", main.shore.people.gardener), "she has a cutting")
	await through()
	check(not StoryJobs.is_done(sim, "maud_cutting"), "and nowhere with glass to put it")
	sim.state.home.items.append({"id": "glasshouse", "uid": 91000, "tile": [3, 3], "turn": 0})
	check(main.story_play.waits("gardener"), "once there is, she waits with it")
	main.story_play.talk("gardener", main.shore.people.gardener)
	await through()
	await job("maud_cutting")
	check(int(sim.state.bag.seeds.get("white_boronia", 0)) >= 1, "it is handed over")
	sim.state.home.items.pop_back()
	Favours.finish(sim, "f_boots", main.clock.now())
	await starts("gardener", "maud_boots")
	await job("maud_boots")
	check(sim.stored_count("flower_boots") == 1, "three boots to take home")
