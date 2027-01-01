extends "res://tests/home_base.gd"
## The giant crab's growths by touch (play/growth_play.gd), one after the other, as somebody at home would have them.
##   scripts/test.py growths_play          With pictures, and a display: see tests/home_base.gd.

const CREW := ["olive", "nell", "gardener"]


func play() -> void:
	Story.switch(true)
	Story.ensure(sim)
	sim.mark_seen("met_crab")
	main.nipper.body.visible = true
	sim.state.story.ended.clear()
	sim.state.home.terraces = ["terrace_1"]
	sim.state.ledge = Ledge.fresh(0)
	for who: String in CREW:
		sim.state.people.get_or_add(who, {}).merge({"talks": 1}, true)
	main._build_home()
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	await crust()
	await first_side()
	await lifted()
	await cut_short()
	await held_back()
	await top()
	for n: int in Shell.NEWER:
		await whole(n)
	Story.switch(false)


func over(upto: int) -> void:
	for n in upto + 1:
		sim.state.story.began[str(n)] = main.clock.now()
		sim.state.story.ended[str(n)] = main.clock.now()


func ray_at(id: String) -> void:
	var middle: Vector3 = main.ledge.middle(id)
	var from: Vector3 = middle + Vector3(3, 14, 3)
	check(main._touch_crust(from, (middle - from).normalized()), "a touch meets %s" % id)


func crust() -> void:
	await wait(12.0)
	check(not sim.seen(Growths.TOLD + "0"), "nothing is said before the first hour is over")
	ray_at("terrace_2")
	check(main.nipper.text() != "" if main.nipper.has_method("text") else true, "a touch says why it holds")
	check(sim.state.home.terraces.size() == 1, "and it holds")
	over(0)
	await until(func() -> bool: return sim.seen(Growths.TOLD + "0"), "then somebody says that it is loose", 60.0)
	await picture("crust_loose")
	ray_at("terrace_2")
	await until(func() -> bool: return sim.state.home.terraces.size() == 3, "one touch takes both off", 60.0)
	await scene_is_shown(LedgePlay.CRUST_SCENE, "the old crust")
	await until(func() -> bool: return main.home.ground._comes.is_empty(), "and the ground comes up")
	await wait(3.0)
	var joined: Dictionary = main.home._batch._groups.terrace_2
	await until(func() -> bool: return joined.done, "the new ground is joined into one piece", 60.0)
	var high: float = joined.piece.mesh.get_aabb().end.y
	main.growth.show_plates(0.0)
	check(not joined.done, "sunk, it is in pieces again, or it would still be seen where it was")
	check(main.home.ground._plates.size() == 2 and main.home._grounds.terrace_2.position.y < -0.1, "a scene can show both where they lay")
	await picture("plates_0")
	await wait(20.0)  # A scene stays on it, and what lies still is joined.
	main.growth.show_plates(0.5)
	await picture("plates_half")
	main.growth.show_plates(1.0)
	await wait(1.0)
	await until(func() -> bool: return joined.done, "joined once more", 60.0)
	check(absf(joined.piece.mesh.get_aabb().end.y - high) < 0.01, "as high as it was: %.2f, not %.2f" % [high, joined.piece.mesh.get_aabb().end.y])
	check(main.home.ground._plates.is_empty() and absf(main.home._grounds.terrace_2.position.y) < 0.01, "and leaves the garden as it was")
	check(not main.home._crusts.has("terrace_2") and not main.home._crusts.has("terrace_3"), "no crust is left")
	await picture("crust_off")


func buds(n: int) -> void:
	over(n)
	await until(func() -> bool: return main.crab.sit > 0.5, "growth %d: the crab settles" % n, 90.0)
	check(not Ledge.is_budding(sim.state), "and nothing has budded before it is down")
	await wait(2.0)
	await picture("down_%d" % n)
	await until(func() -> bool: return Ledge.is_budding(sim.state), "then shell buds", 30.0)
	await until(func() -> bool: return main.crab.sit < 0.1, "and it gets up again", 30.0)
	await picture("up_%d" % n)
	await until(func() -> bool: return main.growth._sinks < 0.0, "and is done", 30.0)


## A scene that shows the growth, once what it changes is saved. Skipped, it leaves everything as it is when it has been.
func scene_is_shown(id: String, what: String) -> void:
	await until(func() -> bool: return main.scene_view.is_on(), "%s: a scene shows it" % what, 10.0)
	check(main.scene_view.now.get("id") == id, "and the right one: %s" % main.scene_view.now.get("id"))
	await wait(2.0)
	main.scene_view.skip()
	await until(func() -> bool: return not main.scene_view.is_on(), "and it can be skipped", 10.0)


func first_side() -> void:
	over(1)
	await until(func() -> bool: return Ledge.is_budding(sim.state), "growth 1: shell buds", 90.0)
	check(main.crab.sit < 0.1, "the crab stays up, because the scene has it lie low")
	var id: String = Grown.FIRST
	main.walker.enter(Vector2i(2, -8), main.home.tile_middle, main.open_at_home)
	await wait(0.5)
	ray_at(id)
	check(main.arrange._away.get("kind") == "here", "a side can be chosen")
	main.arrange._bring_out()
	check(Ledge.at(sim.state) == id, "it begins to grow: %s" % [sim.state.ledge])
	await scene_is_shown(LedgePlay.LEDGE_SCENE, "the first side")
	await wait(0.3)
	check(main.home.ground._ledge.extent == 1.0, "and it is all there after it")
	main.growth.show_side(0.5)
	await wait(0.3)
	check(absf(main.home.ground._ledge.extent - 0.5) < 0.01, "a scene can show it half way")
	main.growth.hide_side()
	check(not main.home.ground._ledge.node.visible and main.growth.way_of_side() != 0, "or as if it weren't there yet")
	main.growth.hide_side(false)
	check(main.home.ground._ledge.node.visible, "and back")
	main.growth.show_side(1.0)
	await wait(0.3)
	check(main.home.ground._ledge.extent == 1.0, "and then it is all there")
	await wait(1.0)
	await picture("bare")
	ray_at(id)
	check(main.arrange._away.get("kind") == "rake", "bare, it is there to be raked over: %s" % [main.arrange._away])
	check(not main.hud.toast_text().contains("{"), "in whole words: %s" % main.hud.toast_text())
	var wood: int = sim.state.bag.materials.driftwood
	main.arrange._bring_out()
	await until(func() -> bool: return id in sim.state.home.terraces, "and then it is garden", 60.0)
	check(int(sim.state.bag.materials.driftwood) == wood, "for nothing")
	await until(func() -> bool: return main.growth._looked == id, "those who live here go and look", 90.0)


func lifted() -> void:
	await buds(2)
	check(main.growth.is_lifted(), "friends come for the second")
	var id: String = Ledge.sides(sim)[0]
	var before: Dictionary = sim.state.ledge.duplicate(true)
	ray_at(id)
	main.arrange._bring_out()
	check(id in sim.state.home.terraces, "it is garden before the scene begins")
	check(sim.seen(LedgePlay.LIFTED), "and the story knows of it")
	await scene_is_shown(LedgePlay.LIFT_SCENE, "the lift")
	check(main.growth._who.is_empty() and main.growth.side == "" and Ledge.at(sim.state) == "", "and nobody lifts it a second time")
	sim.state.home.terraces.erase(id)
	sim.state.ledge = before
	main._build_home()
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	await wait(0.5)
	main.growth.lift(id)  # As it is where the scene can't be shown.
	check(main.growth.side == id and Ledge.is_budding(sim.state), "nothing grows before they are there")
	check(main.growth._who.size() == CREW.size(), "three are coming: %d" % main.growth._who.size())
	await until(func() -> bool: return main.growth._phase == "lift", "they come up and take hold", 120.0)
	check(main.growth._who.all(func(one: GrowthPlay.Helper) -> bool: return one.is_there), "all of them got there")
	check(main.person.action == "haul", "and so does the player: '%s'" % main.person.action)
	var spots := {}
	for one: GrowthPlay.Helper in main.growth._who:
		spots[one.at] = true
		check(one.person.action == "haul" and one.at != main.walker.tile, "%s pulls, in a place of their own" % one.id)
	check(spots.size() == CREW.size(), "nobody stands inside another")
	await wait(4.0)
	await picture("lift")
	sim.state.ledge.since_utc -= Ledge.GROWS  # Its clock doesn't go faster with the test.
	await until(func() -> bool: return main.growth._phase == "rake", "up it comes", 60.0)
	await picture("lift_raked")
	await until(func() -> bool: return id in sim.state.home.terraces, "and is raked over", 30.0)
	check(main.person.action == "", "the player has their hands back")
	await until(func() -> bool: return main.growth._who.is_empty(), "the others go home", 120.0)


func cut_short() -> void:
	await buds(3)
	var id: String = Ledge.sides(sim)[0]
	main.growth.lift(id)
	await wait(3.0)
	main.growth._finish()
	check(Ledge.at(sim.state) == id and main.growth._who.is_empty() and main.growth.side == "", "called away, they leave it growing all the same")
	Ledge.give(sim, main.clock.now())
	await wait(1.0)
	check(id in sim.state.home.terraces, "and it can be raked over later")
	main.person.action = ""
	await on_the_slope(id)


## Up to the highest square, a seat there and a plant beside it.
func on_the_slope(id: String) -> void:
	await until(func() -> bool: return main.home.ground._comes.is_empty(), "the slope comes up")
	var tiles: Array = sim.tiles_of(id)
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Slope.rise(sim, a) > Slope.rise(sim, b))
	var top: Vector2i = tiles[0]
	check(Slope.rise(sim, top) > 0.2 and Growths.lies_on(sim, top, Growths.SLOPE), "%s goes up to %s: %.2f m" % [id, top, Slope.rise(sim, top)])
	main.walker.go([top] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == top and not main.walker.is_walking(), "somebody walks up there", 60.0)
	check(absf(main.person.position.y - main.home.tile_middle(top).y) < 0.05, "and stands on the ground: %.2f, not %.2f" % [main.person.position.y, main.home.tile_middle(top).y])
	await picture("slope_top")
	var seat: Vector2i = tiles[2]
	put("log_stool", seat)
	plant("pigface", tiles[4])
	await wait(1.5)
	check(absf(main.home.things[int(thing("log_stool").uid)].position.y - main.home.tile_middle(seat).y) < 0.05, "a seat stands on it")


func held_back() -> void:
	main.growth.hold()
	over(5)
	await wait(12.0)
	check(not Ledge.is_budding(sim.state) and main.crab.sit < 0.1, "nothing begins while a scene has it")
	check(main.growth.begin(), "the scene begins it")
	await until(func() -> bool: return Ledge.is_budding(sim.state), "and it comes", 30.0)
	main.growth.hold(false)
	await until(func() -> bool: return main.growth._sinks < 0.0, "and is done", 30.0)


func top() -> void:
	sim.state.story.ended.erase("5")
	sim.state.ledge = Ledge.fresh(0)
	sim.state.created_utc = Time.get_unix_time_from_datetime_string("2027-02-01T00:00:00")
	sim.mark_seen(Moving.FOUND)  # As somebody who had found it before there was a story.
	check(Moving.move(sim, main.clock.now()), "into the other shell")
	main._build_home()
	main.home.refresh()
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	await wait(1.0)
	check(main.home._crusts.has(Growths.SUMMIT), "its top lies under crust: %s" % [main.home._crusts.keys()])
	await picture("top_waits")
	over(5)
	await until(func() -> bool: return sim.seen(Growths.TOLD + "5"), "the last part is over, and it cracks", 60.0)
	ray_at(Growths.SUMMIT)
	await until(func() -> bool: return Growths.SUMMIT in sim.state.home.terraces, "one touch has it off", 90.0)
	await until(func() -> bool: return main.home.ground._comes.is_empty(), "and it comes up")
	check(not main.home._crusts.has(Growths.SUMMIT), "no crust is left")
	await picture("top_off")


## One of the newer shells has its last growth at home, with everything where it was.
func whole(n: int) -> void:
	var name_: String = Shell.NEWER[n].name
	sim.state.story.ended.erase("5")
	Moving._across(sim, main.clock.now(), n, Shell.SIZES.size() - 1)
	main._build_home()
	main.home.refresh()
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	await wait(6.0)
	check(main.crab.sit < 0.1 and not Growths.has_come(sim, Growths.TOP), "%s: nothing before the last part is over" % name_)
	await picture("whole_%d_before" % n)
	var stood: Vector2i = main.walker.tile
	over(5)
	await until(func() -> bool: return main.crab.sit > 0.5, "%s: the crab settles" % name_, 90.0)
	await until(func() -> bool: return Growths.has_come(sim, Growths.TOP), "%s: and has grown" % name_, 30.0)
	var came := Growths.last_gardens(sim)
	await until(func() -> bool: return main.crab.sit < 0.1 and main.growth._sinks < 0.0, "%s: it gets up" % name_, 30.0)
	await until(func() -> bool: return main.home.ground._comes.is_empty(), "%s: the gardens come up" % name_)
	check(came.all(func(id: String) -> bool: return main.home._grounds.has(id) and absf(main.home._grounds[id].position.y - main.home.ground._lies(id).y) < 0.01), "%s: and lie where they belong: %s" % [name_, came])
	check(main.walker.tile == stood and absf(main.person.position.y - main.home.tile_middle(stood).y) < 0.3, "%s: whoever stood there still does" % name_)
	await picture("whole_%d" % n)
