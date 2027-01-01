extends "res://tests/faults.gd"
## Everybody who can be gone to from their page in Who's who (play/seeking.gd), from the garden and then along the beach, at
## each landing: each way that is offered ends in a talk with that very one, and whoever has none says why.
##   scripts/test.py reach


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func _everybody_at(place: String) -> Dictionary:
	var then := GameClock.time() - 3600.0
	var made := Sim.new(sim.content, 7)
	made.start_new(then - 90.0 * 86400.0)
	var s := made.state
	s.crab.name = "Biscuit"
	s.steps_seen = Homes.seen_all(sim.content) + ["told:cup"]
	s.visit = {"started_utc": then - 600.0, "number": 90, "creature_stepped": true, "wonder_rolled": true, "flowers_rolled": true}
	s.last_seen_utc = then
	s.crab.merge({"place": place, "next_place": "long_sand" if place != "long_sand" else "river_mouth", "arrived_utc": then, "leaves_utc": then + 720000.0, "walks": 60}, true)
	for p: String in sim.content.places:
		s.places[p] = {"refills_utc": then + 7200.0, "visits": 2, "spots": []}
	for who: String in Folk.people():
		s.people[who] = {"talks": 2}
	s.creatures.crablets = {"step": "settled", "since_utc": then - 80.0 * 86400.0, "home_uid": null}
	s.creatures.gull = {"step": "settled", "since_utc": then - 80.0 * 86400.0, "home_uid": null}
	s.neighbours = {}
	for id: String in Named.all():
		var n := 0
		for c: Dictionary in Named.chapters(id):
			n += 1
			Named._kept(made, id).told[c.id] = then - (60.0 - n) * 86400.0
			if c.has("choice"):
				Named._kept(made, id).choice[c.choice.id] = c.choice.options[0].id
	return s


func _all_at(place: String, light: String) -> void:
	main.light_override = light
	await open_home(_everybody_at(place))
	main.light_override = light
	await wait(2.0)
	var seek: Seeking = main.known.seek
	var ways := {}
	for one: Dictionary in Known.all(sim, main.words):
		var way := seek.way_to(one)
		check(way.answer != "" or way.says != "", "%s has a way or a why" % one.id)
		ways[one.id] = way.how if way.how != "" else way.says
	for up: bool in [true, false]:
		for one: Dictionary in Known.all(sim, main.words):
			var way := seek.way_to(one)
			if way.how != "here" and (way.how != "down" or not up):
				continue
			if way.how == "down" and main.shore == null and ways.get("went", false):
				continue
			ways.went = ways.get("went", false) or way.how == "down"
			seek.go_to(one)
			var t := 0.0
			while not main.close.is_on() and t < 45.0:
				await wait(0.25)
				t += 0.25
			var called: String = main.neighbours.talking_to if one.kind == "named" and one.id not in Residents.LINE else one.id
			check(main.close.is_on() and called == one.id, "%s %s: %s by %s, %.1f s, %s" % [place, light, one.id, way.how, t, main.hud.toast_text()])
			main.close.finish()
			main.hud.close()
			await wait(0.4)


func case_long_sand() -> void:
	await _all_at("long_sand", "dusk")


func case_river_mouth() -> void:
	await _all_at("river_mouth", "day")


func case_washing_cove() -> void:
	await _all_at("washing_cove", "day")


func case_grass_shoulder() -> void:
	await _all_at("grass_shoulder", "day")


func case_sounding_caves() -> void:
	await _all_at("sounding_caves", "night")
