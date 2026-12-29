extends "res://tests/faults.gd"
## "Show me" on the card of a plant or a thing, and on In mind: the page goes, and the view glides in to the very thing.
##   scripts/test.py look_in        scripts/test.py showing with a folder after -- takes pictures


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


func _full(houses := true) -> void:
	var state := Homes.full(main.content)
	if not houses:  # Whether the view ends up under a roof in a home as full as this is chance.
		state.home.items = state.home.items.filter(func(i: Dictionary) -> bool: return not Groundwork.is_drawn(i) and not main.content.objects[i.id].has("set") and i.id not in ["hut", "cottage"])
	await open_home(state)
	if Names.at_home(sim, "banana").is_empty():  # Which plants find room is chance.
		var other: Dictionary = sim.state.home.plants.filter(func(p: Dictionary) -> bool: return Sim.tile_of(p).y < -2)[0]
		var tile := Sim.tile_of(other)
		sim.state.home.plants.erase(other)
		sim._add_plant("banana", tile, "river_mouth", main.clock.now()).stage = 2
		main.home.refresh()
	main.light_override = "day"
	main.ideas_on = false
	await wait(1.0)


## Opens the card and presses the button.
func _show_me(id: String) -> Dictionary:
	var there: Dictionary = Names.at_home(sim, id)
	main.cards.open(id)
	await wait(0.6)
	await press(main.words.cards.show)
	return there


func _middle(of: Dictionary) -> Vector3:
	var node: Variant = main.home.things.get(int(of.uid))
	return node.global_position + Vector3(0, 0.3, 0) if node else main.home.to_global(main.home.tile_middle(Sim.tile_of(of)))


func _how_far(of: Dictionary) -> float:
	return main.view.global_position.distance_to(_middle(of))


func _is_as_before(was: Dictionary) -> bool:
	return absf(main.view.zoom - float(was.zoom)) < 0.02 and absf(wrapf(main.view.turn - was.turn, -PI, PI)) < 0.02 and main.view.slide.length() < 0.05


## A tester's banana stood in plain sight, the view hardly turned, and "it doesn't do anything though".
func case_a_plant_in_plain_sight_fills_the_picture() -> void:
	await _full()
	var was: Dictionary = main.view.kept()
	await picture("before")
	var fastest := 0.0
	var tree := await _show_me("banana")
	check(not tree.is_empty(), "there is a banana at home")
	check(not main.hud.is_open(), "the page has gone")
	var far := _how_far(tree)
	for i in 60:
		await wait(0.05)
		var now := _how_far(tree)
		fastest = maxf(fastest, (far - now) / far / 0.05)
		far = now
		if i == 14:
			await picture("on_the_way")
	check(far < 9.0, "it is close: %.1f m" % far)
	check(main.view._melt > 0.0 and fastest < 2.5, "and came there gently: %.2f of the way a second" % fastest)
	check(root.get_visible_rect().grow_individual(-60, -200, -60, -200).has_point(on_screen(_middle(tree))), "it is in the middle of the picture, at %s" % on_screen(_middle(tree)))
	check(main._called_at().has(main.content.name_of("banana")), "with its name over it")
	await picture("banana")
	await until(func() -> bool: return not main.showing.is_on(), "it is only shown for a while", 12.0)
	await wait(2.5)
	check(_is_as_before(was), "and then the view is as it was: %s, %s" % [was, main.view.kept()])
	await picture("after")


func case_everything_at_home_can_be_shown() -> void:
	await _full()
	var seen := {}
	var bad := []
	for of: Dictionary in sim.state.home.plants + sim.state.home.items:
		if seen.has(of.id) or main.content.layer_of(of.id) in [Content.GROUND, Content.RIM]:
			continue
		seen[of.id] = true
		main.travel.touched()  # Or it settles into the quiet view meanwhile.
		check(main.showing.thing(int(of.uid)), "%s can be shown" % of.id)
		main.view.still = true
		main.showing._glide(main.showing._aim, 1.0)  # At once, or it takes minutes.
		await wait(0.8)
		var at := on_screen(_middle(of))
		if not in_view(at) or _how_far(of) > 16.0:
			bad.append("%s at %s, %.1f m off" % [of.id, at, _how_far(of)])
		if of.id in ["cottage", "hut", "washing_line", "sea_spinach", "lantern", "taro"]:
			await picture(of.id)
		main.view.still = false
	check(seen.size() > 30 and bad.is_empty(), "of %d kinds these can't be seen: %s" % [seen.size(), bad])
	main.showing.end()
	await wait(2.5)


func case_a_touch_beside_it_goes_back_and_one_on_it_stays() -> void:
	await _full(false)
	var was: Dictionary = main.view.kept()
	var tree := await _show_me("banana")
	await wait(2.6)
	main.showing.tapped(on_screen(_middle(tree)))
	var found: Dictionary = main.hands.thing_at(on_screen(_middle(tree)))
	check(found.get("uid", -1) == tree.uid and main.showing.is_on(), "a touch on it leaves it close: %s" % [found])
	await drag(Vector2(195, 600), Vector2(260, 600))
	await wait(0.3)
	check(main.showing.is_on() and _how_far(tree) < 9.0, "it can be looked at from another side")
	var turned: float = main.view.turn
	await tap_at(Vector2(30, 420))
	check(not main.showing.is_on(), "a touch on anything else ends it")
	await until(func() -> bool: return absf(main.view.zoom - float(was.zoom)) < 0.02, "back out", 5.0)
	check(absf(main.view.turn - turned) < 0.02, "and what they turned stays turned")


func case_with_less_movement_it_melts() -> void:
	await _full()
	main.view.still = true
	var tree := await _show_me("banana")
	await wait(0.1)
	check(main.view.is_leaving() or main.view.held > 0.0, "the old picture melts into the new one")
	await wait(1.2)
	check(_how_far(tree) < 9.0, "which is close")
	main.showing.end()
	await wait(1.2)
	check(_how_far(tree) > 9.0, "and back")
	main.view.still = false


## Whatever takes the view meanwhile gives it back as it was before.
func case_what_comes_between_gives_the_view_back() -> void:
	await _full()
	var was: Dictionary = main.view.kept()
	await _show_me("banana")
	await wait(1.0)
	main.set_mode(main.Mode.LOOKING)
	await wait(1.0)
	main.set_mode(main.Mode.HOME)
	await wait(2.5)
	check(not main.showing.is_on() and absf(main.view.zoom - 1.0) < 0.02 and main.showing._much == 0.0, "looked at the whole crab")
	await _show_me("banana")
	await wait(1.0)
	main.view.frame({"yaw": 0.0, "pitch": 0.4, "distance": 5.0, "fov": 40.0, "lift": 0.0})
	check(absf(main.view.kept().zoom - 1.0) < 0.02 and main.view.borrowed.zoom == main.view.kept().zoom, "whoever comes in close is told how it was")
	await wait(1.0)
	check(main.view.zoom == 1.0 and not main.showing.is_on(), "and has the view alone")
	main.view.unframe("home", was)
	await wait(1.0)


## The same from In mind, for something that stands in the garden.
func case_in_mind_goes_in_close_too() -> void:
	await quiet_home([["potters_wheel", 3, 5]])
	var little := Kin.arrive(sim, main.clock.now())
	Kin.meet(sim, little, main.clock.now())
	little.merge({"name": "Tilly", "made": ["bowl", "nest"], "want": "stroke", "pleased": false}, true)
	await wait(1.0)
	main.nipper._rethink()
	main.hopes.open_page()
	await wait(0.5)
	main.hopes._show({"steps": [{"text": "", "done": false, "idea": "kin_stroke"}]})
	await wait(2.6)
	check(main.showing.is_on() and main.view.zoom < 0.5, "the view is close to whoever has come: %s, %.2f" % [main.nipper.idea.get("id"), main.view.zoom])
	var one: Critters.One = main.kin.out.ones[0]
	check(in_view(on_screen(one.node.global_position)), "and there they are")
	await picture("in_mind")
	# The view goes along with an animal that walks on. It used to go from tile to tile, a whole step at a time.
	var most := 0.0
	var walked := 0.0
	var was: Vector3 = one.node.global_position
	var pointed: Vector3 = main.showing.last()
	for i in 30:
		if one.path.is_empty():
			# It stands in a new place each time, so one way can be shut by the wheel or by somebody. Then it takes another.
			for to: Vector2i in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2)]:
				if main.kin.out._go(one, one.tile + to):
					break
		await wait(0.1)
		if not main.showing.is_on():
			break
		walked += was.distance_to(one.node.global_position)
		was = one.node.global_position
		most = maxf(most, pointed.distance_to(main.showing.last()))
		pointed = main.showing.last()
		check(in_view(on_screen(was)), "and there they stay: %s" % on_screen(was))
	check(walked > 1.0 and most < 0.6, "it walked %.1f m, and the view moved %.1f m at once at most" % [walked, most])
	await until(func() -> bool: return not main.showing.is_on(), "for a while", 12.0)
	await wait(2.5)
