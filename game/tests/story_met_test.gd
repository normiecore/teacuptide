extends "res://tests/faults.gd"
## The first time somebody of the main story is met (play/introduces.gd): the view goes to them, they do one thing, and their
## name comes up with where they are. Once for each, and a touch goes on.
##   scripts/test.py story_met      With a folder: a picture of each.


func _init() -> void:
	Story.switch(true)
	knows_them = false
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func at(place: String, tile: Vector2i, edit := Callable()) -> void:
	var landing := Shore.landing_of(place)
	await home_at(landing, func(s: Dictionary) -> void:
		s.visit.number = 9
		s.steps_seen = s.steps_seen.filter(func(what: String) -> bool: return not what.begins_with("story"))
		s.people = {}
		s.neighbours = {}
		if edit.is_valid():
			edit.call(s))
	main.light_override = "day"
	RenderingServer.render_loop_enabled = pictures == ""  # Only the pictures are drawn, which needs --fixed-fps.
	await down()
	main.arrivals.know_all()
	if place == "dunes":
		Revive.set_step(sim, "dunes", 2, main.clock.now())
		Named.do(sim, "marram", "way", main.clock.now())
	for part: Shore in main.shore.parts():
		if part.place == place:
			main.walker.enter(tile + part._origin, main.shore.at, main.shore.can_walk)
	main.whereabouts.begin()
	await wait(1.5)


func meets(who: String) -> void:
	var node: Node3D = main.shore.people.get(who) if main.shore.people.has(who) else main.neighbours.node_of(who)
	check(node != null, who + " is there")
	if node == null:
		return
	main.person.position = node.position + Vector3(0.5, 0, 1.7)
	await wait(0.8)
	var it: Introduces = main.story_play.introduces
	var after := [false]
	it.first(who, node, func() -> void: after[0] = true)
	check(it.is_on() and main.close.node == node and not after[0], who + " is shown, before anything is said")
	await until(func() -> bool: return it._t > 4.4, "the name comes up", 12.0)
	check(it._plate._lines.modulate.a == 1.0, "and can be read")
	RenderingServer.render_loop_enabled = true
	await picture("met_" + who)
	RenderingServer.render_loop_enabled = pictures == ""
	await until(func() -> bool: return after[0], "then the talk begins", 12.0)
	check(not it.is_on() and sim.seen(Introduces.SEEN + who), "once")
	after[0] = false
	it.first(who, node, func() -> void: after[0] = true)
	check(after[0], "and never again")
	await until(func() -> bool: return not main.close.is_on(), "the view goes back", 12.0)


func case_the_cove() -> void:
	await at("washing_cove", Vector2i(10, 9))
	await meets("nell")


func case_the_dunes() -> void:
	await at("dunes", Vector2i(8, 10))
	await meets("marram")
	await meets("nettle")


func case_the_pool() -> void:
	await at("green_pool", Vector2i(10, 12))
	for who: String in ["olive", "button", "walter"]:
		await meets(who)


func case_the_caves() -> void:
	await at("sounding_caves", Vector2i(8, 10), func(s: Dictionary) -> void: s.neighbours = {"walter": {"told": {"met": 1.0, "bath": 1.0}}})
	await meets("pearl")


func case_the_mouth() -> void:
	await at("river_mouth", Vector2i(8, 10), func(s: Dictionary) -> void: s.neighbours = {"button": {"told": {"met": 1.0, "wants": 1.0}}})
	await meets("bartle")
	await meets("sid")


func case_the_sand() -> void:
	await at("long_sand", Vector2i(8, 10), func(s: Dictionary) -> void: s.neighbours = {"sid": {"told": {"met": 1.0}}})
	await meets("doris")


## Somebody is touched as in the game, and a touch goes on at once.
func case_a_touch_goes_on() -> void:
	await at("washing_cove", Vector2i(10, 9))
	main.person.position = main.shore.people.nell.position + Vector3(0.5, 0, 1.7)
	main.islanders.talk("nell")
	var it: Introduces = main.story_play.introduces
	check(it.is_on(), "she is shown first")
	await until(func() -> bool: return it._t > 1.0, "the view is there", 8.0)
	await tap_at(Vector2(195, 600))
	await wait(0.3)
	check(not it.is_on() and main.hud.has_bubble() and main.close.has_view(), "and she talks, in the same view")
	check(not main.shore.people.nell.minds.has("shows"), "and is herself again")
