class_name Away
extends Node
## Being at somebody else's home. The player's own home waits, saved and out of sight, and nothing here can change
## it. What is shown is a copy that the host's phone keeps up to date. Touches here only ask: see together.gd.

var game: Node
var sim: Sim  ## Holds the copy, for looking things up. It never runs. Null while at home.
var home: Home  ## The place the player is in: their garden, or a room in one of their houses.
var garden: Home  ## Always the garden.
var rooms := {}  ## What is in the friend's houses, as last heard: number to {house: its uid, home: as in core/rooms.gd}.
var indoors: AwayRoom
var pals: SmallCrabs
var locals: LocalsAway  ## Whoever else lives there.
var pals_told := []  ## The host's small crabs, as last heard.
var pal := {}  ## The friend, when they are out and this is the kept copy of their home. See neighbours.gd.
var tide := []  ## The kinds of crab their beach sees more of.
var last_tile := Vector2i(2, 4)  ## Where the player last stood in the garden.
var walked_in := ""  ## Which place further in from their beach the player is in, or "".
var hour := 12.0
var _hour_to := 12.0
var _ahead := 0.0  ## The host's clock less this one.
var _second := 0.0
var _set_out := -1  ## How large the shell was when it last stood still.


func _init(main: Node) -> void:
	game = main
	locals = LocalsAway.new(main)
	add_child(locals)
	indoors = AwayRoom.new(main, self)
	add_child(indoors)


func on() -> bool:
	return sim != null


## Which of their rooms the player is in. 0 is the garden.
func room_number() -> int:
	return indoors.number


## Does something at once with the garden for the home, also while the player is in a room. Nothing in it may wait.
func as_if_out(f: Callable) -> Variant:
	if not on() or not Rooms.is_inside(sim):
		return f.call()
	var room := Rooms.step_out(sim)
	var node := home
	home = garden
	var out: Variant = f.call()
	home = node
	Rooms.step_in(sim, room)
	return out


## What is in one of their rooms, or what has changed there. See Mirror.
func hear_inside(with: Dictionary) -> void:
	if not on() or not pal.is_empty():
		return
	var news: Dictionary = Friends.tidy_inside(with, sim.content)
	if news.is_empty():
		return
	var n := int(news.n)
	if news.get("gone_room", false):
		rooms.erase(n)  # Whoever is in there is out at the next frame.
		return
	if not rooms.has(n):
		rooms[n] = {"house": news.house, "home": {"items": [], "plants": [], "terraces": [news.level], "next_uid": 1}}
	rooms[n].house = news.house
	var inside: Dictionary = rooms[n].home  # The same one all along, because the player may be standing in it.
	inside.merge(news.look, true)
	var goes: Array = news.get("gone", [])
	for part: String in ["items", "plants"]:
		var list: Array = inside[part]
		for i in range(list.size() - 1, -1, -1):
			if news.get("all", false) or int(list[i].uid) in goes:
				list.remove_at(i)
	for thing: Dictionary in news.get("put", []):
		var list: Array = inside.plants if thing.has("stage") else inside.items
		var at := list.find_custom(func(t: Dictionary) -> bool: return int(t.uid) == int(thing.uid))
		if at >= 0:
			list[at] = thing
		elif inside.items.size() + inside.plants.size() < Friends.MOST_THINGS:
			list.append(thing)
	House.forget()
	if n == room_number():
		indoors._second = minf(indoors._second, 0.05)  # More of it may be on the way in the same moment.


func now() -> float:
	return game.clock.now() + _ahead


func set_clock(theirs: float, their_hour: float) -> void:
	_ahead = theirs - game.clock.now()
	_hour_to = fposmod(their_hour, 24.0)


# --- Coming and going ---------------------------------------------------------------------------------------------


## Puts up the friend's home in place of the player's own. Called while the page is turned.
func open(state: Dictionary) -> void:
	game.rooms.out_now()
	sim = Sim.new(game.content)
	_set_out = -1
	sim.state = state
	Fruits.saw(game.sim, state.home.plants)
	Fruits.note(game.sim, pal, state.home.plants)
	sim.crabs.data  # An empty book, because small crabs are looked up there.
	hour = _hour_to
	if game.nipper.body.get_parent() != game.home:  # He keeps an eye on things while we are out.
		game.nipper.body.reparent(game.home, false)
	game.home.visible = false
	game.wildlife.going_by.end()  # Whoever is passing would hang there until we are back.
	game._end_whale()
	home = Home.new()
	garden = home
	rooms.clear()
	game.crab.back.add_child(home)
	home.build(game.look, sim)
	_show_animals_soon()
	game.person.reparent(home, false)
	game.walker.enter(game.free_tile_near(Vector2i(5, 5)), home.tile_middle, game.open_at_home)
	pals = SmallCrabs.new()
	pals.follows = true
	home.add_child(pals)
	pals.build(game.look, sim.crabs, home.tile_middle, game.open_at_home, game.walker.find_path, home)
	locals.began(home)
	show_pals()
	var pose := crab_pose()
	game.crab.jump_to(pose[0], pose[1])
	game.moods.stop()
	game.hud.set_goal("")  # What there is to do at home waits there.
	game._light_yaw = pose[1]
	game._close_for = 0.0
	game.view.cut()
	if not pal.is_empty():
		sim.shells_glow = true  # We are both here, in a way.
		home.refresh()
	last_tile = game.walker.tile
	_dress_beach()


## In a frame of their own. Making them takes as long as all the rest, and nobody can see yet.
func _show_animals_soon() -> void:
	var there := garden
	await get_tree().process_frame
	if is_instance_valid(there) and there == garden:
		garden.show_animals()


## Takes it down again and puts the player back at home.
func close() -> void:
	if not on():
		return
	game.pastimes.leave()
	game.together.lent.put_down()
	indoors.out_now()
	rooms.clear()
	_leave_beach()
	beach().show_pickups([])
	game.ashore._dressed = ""
	_dressed = ""
	locals.ended()
	sim = null
	pal = {}
	game.wildlife.step_ashore(0.0)
	game.person.holding = null
	if game.person.get_parent() != game.home:
		game.person.reparent(game.home, false)
	game.person.scale = Vector3.ONE * 0.95
	game.home.visible = true
	garden.queue_free()
	home = null
	garden = null
	pals = null
	pals_told = []
	game.walker.enter(game.free_tile_near(Vector2i(5, 5)), game.home.tile_middle, game.open_at_home)
	game.nipper.life.glad()


## The friend is at home too, so what stood here as they last left it gives way to what stands there now. Their phone says
## from now on where everybody is.
func join(state: Dictionary) -> void:
	indoors.out_now()
	rooms.clear()
	var was_on: Shore = game.shore
	pal = {}
	locals.forget()
	renew(state)
	_dressed = ""
	if game.shore and (not has_beach() or beach() != was_on):  # Their crab is elsewhere by now.
		_leave_beach()
		_step_onto(home, game.free_tile_near(last_tile), home.tile_middle, game.open_at_home)
	_dress_beach()
	var pose := crab_pose()
	game.crab.jump_to(pose[0], pose[1])
	if game.shore == null and not game.can_stand_at_home(game.walker.tile):
		game.walker.enter(game.free_tile_near(game.walker.tile), home.tile_middle, game.open_at_home)


## They have gone, and this is a kept copy from here on. `copy` is the last one that was kept, which knows about their
## beach. Small crabs that came with somebody have gone with them.
func keep(whose: Dictionary, copy: Dictionary) -> void:
	indoors.out_now()  # Only the garden is kept.
	rooms.clear()
	pal = whose
	for part: String in ["choices", "secrets", "places"]:
		if copy.get("state", {}).has(part):
			sim.state[part] = copy.state[part].duplicate(true)
	if not copy.is_empty():
		tide = copy.tide
	sim.shells_glow = true
	pals_told = pals_told.filter(func(c: Dictionary) -> bool: return not c.has("by"))
	show_pals()
	locals.forget()
	home.refresh()
	if game.shore == null:
		last_tile = game.walker.tile
	_dressed = ""
	if game.shore and not has_beach():
		_leave_beach()
		_step_onto(home, game.free_tile_near(last_tile), home.tile_middle, game.open_at_home)
	_dress_beach()
	if game.shore:
		_find_crabs()


## Something at the friend's home is different now.
func change(with: Dictionary) -> void:
	as_if_out(func() -> void:
		var had: Array = sim.state.home.terraces.duplicate()
		_show_change(had, "creatures" in Mirror.apply(sim.state, Friends.tidy_news(with, sim.content))))


## The whole of it has come again, because something was lost on the way.
func renew(state: Dictionary) -> void:
	as_if_out(func() -> void:
		var had: Array = sim.state.home.terraces
		sim.state = state
		_show_change(had, true))
	if indoors.on():  # The new one knows nothing of rooms. The one the player is in goes on, until word of it comes.
		sim.state.get_or_add("rooms", {})[str(room_number())] = sim.state.home


func _show_change(had: Array, animals: bool) -> void:
	if home == null:
		return
	for id: String in sim.state.home.terraces if home.is_on_its_shell() else []:
		if id not in had and sim.content.terraces.has(id):
			home.open_terrace(id)
	home.refresh()
	if animals:
		home.show_animals()


## What is put down here on this phone alone needs a number that nothing here has. A home that is sent or kept doesn't say
## how far its own numbers go, and two things with one number would be drawn as one.
func count_on() -> void:
	var most := 0
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		most = maxi(most, int(thing.uid))
	sim.state.home.next_uid = most + 1


func show_pals() -> void:
	if pals == null:
		return
	as_if_out(_show_pals)


func _show_pals() -> void:
	pals.show_these(pals_told, Vector2i(3, 4))
	for c: Dictionary in pals_told:
		var p := pals.find_pal(int(c.uid))
		if p and not c.get("placed", false):
			c.placed = true
			pals.put_down(p)
			p.tile = Sim.tile_of(c) if c.has("tile") else pals.free_near(Vector2i(3, 4), p)
			p.node.position = garden.tile_middle(p.tile)


## One that was held up on this phone, or whose walk went unheard, goes where the host's phone has it.
func _gather_pals() -> void:
	for p in pals.pals:
		var on := int(p.c.get("on", -1))
		if not p.path.is_empty() or not p.hop.is_empty() or int(p.perch.get("uid", -1)) == on and on >= 0 or not p.c.has("tile"):
			continue
		var to := Sim.tile_of(p.c)
		if not p.perch.is_empty():
			pals.get_down(p)
		elif home.things.has(on) and (to == p.tile or not game.open_at_home(to)):
			p.tile = to
			p.next = {"on": on}
			pals._arrive(p)
		elif to != p.tile and game.open_at_home(to) and not pals.go(p, to, p.c.get("next", {})):
			p.tile = to
			p.next = p.c.get("next", {})  # What it went there to do.
			pals.hop_to(p, home.tile_middle(to), 0.35)


# --- Every frame --------------------------------------------------------------------------------------------------


func crab_pose() -> Array:
	var c: Dictionary = sim.state.crab
	if _set_out < 0 or not sim.is_walking():  # As in main.gd: one that grows on the way goes on as it set out.
		_set_out = Grown.of(sim.state.home.terraces, sim.state)
	if game.pastimes.now and game.pastimes.now.has_method("crab_at"):  # It walks along with them.
		var beside: Array = game.pastimes.now.crab_at()
		if not beside.is_empty():
			return beside
	return Island.crab_pose(c.place, c.next_place if sim.is_walking() else "", sim.walk_progress(now()), _set_out)


func light() -> String:
	return GameClock.light_at(hour)


func step(dt: float) -> void:
	var to: float = game.pastimes.named("campfire").hour_there(_hour_to)
	hour = fposmod(hour + wrapf(to - hour, -12.0, 12.0) * (1.0 - exp(-dt * 1.5)), 24.0)
	if indoors.on():
		indoors.step(dt)
		return
	_second -= dt
	if _second <= 0.0:
		_second = 1.0
		sim.state.last_seen_utc = now()
		home.refresh()
		game.dressing.refresh()
		if pal.is_empty():
			_gather_pals()
		else:
			_hour_to = game.clock.light_hour()  # Nobody there tells us what time it is.
	var crab: CrabModel = game.crab
	var pose := crab_pose()
	game._light_yaw = lerp_angle(game._light_yaw, pose[1], 1.0 - exp(-dt * 3.0))
	crab.sit = 0.0
	crab.lean = game.together.portrait.lean
	crab.drowsy = false
	game.fit_shell(sim, home, now())
	crab.step(dt, pose[0], pose[1])
	var look: Look = game.look
	look.water.set_shader_parameter("feet", crab.feet())
	look.water.set_shader_parameter("crab", Vector2(crab.position.x, crab.position.z))
	game.walker.step(dt)
	game.travel.untouched += dt
	game.close.step(dt)
	game._aim_view(dt)
	game._leave_out_hidden()
	game._cut_shadows()
	crab.leave_out_unseen(game.view)
	game.look.leave_out_sky(game.view)
	game._look_into_houses(game.shore == null)
	game.hands._animate_dust(dt)
	game.cooking.step(dt)
	game.postcards.step(dt)
	game.build.step(dt)
	for id: String in game.ashore.shores:
		game.ashore.shores[id].visible = Island.landing(id).origin.distance_to(crab.position) < (Ashore.BAY_FROM if id == Bay.PLACE else Ashore.SEEN_FROM) or game.ashore.shores[id] == game.shore  # As in play/ashore.gd.
	game.wildlife.step_ashore(dt)
	if game.shore:
		game.crabs.step(dt)
		game.shore.animate(game.time(), dt, game.person.position)
		game.stories.see_in(dt)
	else:
		last_tile = game.walker.tile
		game.crabs._play_notes(dt)
		game.crabs._animate_stars(dt)
	var walker: Walker = game.walker
	_look_after_beach()
	game.pastimes.step_away(dt)
	game.quiet.step_away(dt)
	var down: bool = game.shore != null
	pals.step(game.time(), dt, {"person": game.person.position if not down else Vector3(99, 0, 99), "tile": walker.tile if not down else Vector2i(-99, 0), "ahead": walker.way_ahead() if not down else {}, "walking": walker.is_walking(),
		"action": game.person.action, "seated": game.person.action in Company.SITS, "light": light(), "crab_moving": sim.is_walking(),
		"drowsy": false, "music": false, "taken": {}, "roam": not pal.is_empty() and not down})
	look.light_scene(hour, game.view, game.view.focus_distance, game._light_yaw - 0.95)
	look.set_veil(game.view.veil, game.view.held)
	var lamps: Array[Vector4] = home.lamps() + game.shore_lamps(sim) + game.pastimes.named("sailing").lights()
	look.water.set_shader_parameter("glow_at", game.pastimes.named("sailing").sea_glow)
	lamps.append_array(game.pastimes.named("campfire").lights())
	game.pastimes.named("hearth").flicker(lamps)
	look.set_lamps(lamps, game.view.middle())
	game.hud.dark = look.night
	home.animate(game.time(), dt, game.person.position if not down else Vector3(99, 0, 99), light() in ["dusk", "night"], sim.is_walking())
	locals.step(dt)
	game._animate_drops(dt)
	game.hud.show_labels(_labels())
	game.hud.way_home.says = game.words.steps.climb_up if game.shore else game.words.steps.go_home
	game.hud.way_home.mark = "home"
	game.surroundings.step(dt, game.ashore.part().place if game.shore else "sea", light(), sim.is_walking())


# --- Their beach --------------------------------------------------------------------------------------------------


func beach() -> Shore:
	return game.ashore.shores[sim.state.crab.place]


func has_beach() -> bool:
	return on() and not sim.is_walking()


## Nothing lies about here to be taken. In a kept copy the people are elsewhere, and otherwise the friend's phone says where
## they are (shore_folk.gd). Whoever waits in a shell is there for anyone.
func _dress_beach() -> void:
	if not has_beach():
		return
	_dressed = _is_how()
	beach().show_pickups([])
	beach().show_life(sim)
	for part: Shore in beach().grounds():
		game.wild.outdoors.take_in(part)
	for who: Node3D in beach().people.values():
		who.visible = false
	beach().set_far(game.shore == null)
	game.whereabouts.hide()
	if is_instance_valid(game.tides._find):  # What the tide brought is on the player's own beach.
		game.tides._find.visible = false


## What a beach looks like comes of this. When it changes, it is laid out again.
func _is_how() -> String:
	return "%s %s" % [sim.state.crab.place, [sim.state.choices, sim.state.secrets, sim.state.places].hash()]


## The giant crab may set out, or come to another beach, while somebody is down here. Nobody is left behind.
func _look_after_beach() -> void:
	if game.pastimes.is_on() and game.pastimes.now.id not in ["stars", "cup", "sailing"] and (not has_beach() or beach() != game.shore):  # Fishing there.
		game.pastimes.leave()
	if game.shore and game.mode == game.Mode.VISITING:
		if not has_beach():
			game.together.say("crab_leaves", {"host": game.together.host_name()}, 5.0)
			go_up()
			return
		if beach() != game.shore:
			_come_along()
			return
		game.ashore._keep_place()
	game.ashore._roof_over()
	if has_beach() and _dressed != _is_how() and game.mode == game.Mode.VISITING:
		_dress_beach()


## Through a hill with the host, to where the crab is now.
func _come_along() -> void:
	game.hud.close()
	game.crabs.cancel()
	game.set_mode(game.Mode.MOVING)
	await game._turn_page(func() -> void:
		if on():
			_leave_beach()
			_stand_on_beach(true))
	if on():
		_is_down()


func go_down() -> void:
	if not has_beach() or game.shore:
		return
	if indoors.on():
		indoors.leave()
		return
	game.hud.close()
	game.hud.hush()
	last_tile = game.walker.tile
	game.set_mode(game.Mode.MOVING)
	await game._turn_page(_stand_on_beach)
	if not on():
		return
	_is_down()
	if not _said_beach and game.shore:
		_said_beach = true
		game.hud.say(Friends.say("their_beach", {"host": game.together.host_name()}), 5.0)


## From the map (ui/map_view.gd). A guest can go down to the beach the crab is at and on from there, and whose crab it is asks
## it to go anywhere else.
func go_to_place(to: String) -> void:
	if not has_beach():
		game.together.say("crab_walks", {}, 4.0)
		return
	if game.content.landing_of(to) != beach().place:
		game.together.say("crab_theirs", {"host": game.together.host_name()}, 5.0)
		return
	if indoors.on():
		await indoors.leave()
	if game.shore == null:
		await go_down()
	if game.shore == null or Shore.part_at(beach().place, game.walker.tile.y) == to:
		return
	var tiles: Array[Vector2i] = game.hopes._tiles_of(to)
	if not tiles.is_empty():
		game.walker.go(tiles, false)


## Where the claw comes down, or with `by_host` beside the host, if they are ashore.
func _stand_on_beach(by_host := false) -> void:
	if not has_beach():
		return
	_dress_beach()
	var at := beach().spot("entry")
	var party: Party = game.together.party
	if by_host and party and game.together.place_of(party.host) == Together.BEACH and beach().can_walk(game.together.company.people[party.host].goal):
		at = game.together.company.people[party.host].goal
	_find_crabs()
	game.crabs._leave_beach()
	_step_onto(beach(), _beside_the_others(at), beach().at, beach().can_walk)
	game.shore = beach()
	beach().set_far(false)
	walked_in = Shore.part_at(beach().place, at.y)
	walked_in = "" if walked_in == beach().place else walked_in


## The nearest tile to one where nobody stands yet.
func _beside_the_others(at: Vector2i) -> Vector2i:
	var there: Array = game.together.company.people.values().filter(func(g: Company.Guest) -> bool: return g.place == Together.BEACH).map(func(g: Company.Guest) -> Vector2i: return g.goal)
	for r in 4:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var tile := at + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and tile not in there and beach().can_walk(tile):
					return tile
	return at


func _is_down() -> void:
	game.set_mode(game.Mode.VISITING)
	game.view.shot = game.ashore.shot() if game.shore else "home"
	game.view.cut()


## Whoever waits in a shell here is kept under the friend's number, never among the player's own. With somebody who isn't a
## friend yet there is no number, and nobody waits.
func _find_crabs() -> void:
	var whose: Dictionary = pal if not pal.is_empty() else game.together.meeting.pal
	game.sim.crabs.abroad = {"key": Visits.BEACH + str(int(whose.get("uid", 0))), "place": beach().place, "tide": tide if not whose.is_empty() else []}


var _said_beach := false
var _dressed := ""


func go_up() -> void:
	if indoors.on():
		indoors.leave()
		return
	game.hud.close()
	if game.shore == null:
		return
	game.pastimes.leave()
	game.crabs.cancel()
	game.set_mode(game.Mode.MOVING)
	await game._turn_page(func() -> void:
		if on():
			_leave_beach()
			_step_onto(home, game.free_tile_near(last_tile), home.tile_middle, game.open_at_home))
	if not on():
		return
	game.set_mode(game.Mode.VISITING)
	game.view.cut()


func _step_onto(ground: Node3D, tile: Vector2i, middle: Callable, open_tile: Callable) -> void:
	game.walker.stop()
	game.person.reparent(ground, false)
	game.person.scale = Vector3.ONE * 0.95
	game.walker.enter(tile, middle, open_tile)


func _leave_beach() -> void:
	game.sim.crabs.abroad = {}
	if game.shore == null:
		return
	game.crabs._leave_beach()
	game.shore.set_far(true)
	walked_in = ""
	game.ashore._roof_over()
	game.shore = null


func _tap_beach(at: Vector2, origin: Vector3, ray: Vector3) -> void:
	if game.together.shore_folk.touch(at) or game.crabs.tap_ashore(at) or game.wildlife.tap_ashore(at):
		return
	if game.pastimes.tap_away(at, origin, ray):
		return
	var hit: Array = game.ashore._tile_under(origin, ray)
	if game.screen_gap(game.person.global_position + Vector3(0, 0.8, 0), at) < 26.0:
		game.view.recentre()
	elif game.ashore.on_crab(origin, ray, hit[1]):
		go_up()
	elif hit[0] == null and game.ashore.land_under(origin, ray) == null:
		game.ashore.look_for_crab()
	elif hit[0] == null or game.shore.is_cut_off(hit[0]):
		game.ashore._walk_towards(at)
	else:
		game.sound.play("step")
		game.walker.go([hit[0]] as Array[Vector2i], not game.shore.can_walk(hit[0]), game.ashore._sit_on_log.bind(hit[0]))


func _labels() -> Dictionary:
	var to: Vector3 = game.ashore.beach_middle()
	if not game.calling.names_the_way_down() or game.shore or not has_beach() or game.view.is_position_behind(to):
		return {}
	return {"Go ashore": game.view.unproject_position(to)}


# --- Touch --------------------------------------------------------------------------------------------------------


func tap(at: Vector2, origin: Vector3, ray: Vector3) -> void:
	if game.shore:
		_tap_beach(at, origin, ray)
		return
	if indoors.on():
		indoors.tap(at, origin, ray)
		return
	var thing: Dictionary = game.hands.thing_at(at)
	if is_underfoot(thing):
		thing = {}
	if game.inside.tap_door(at, game.hands.gap_to_thing if not thing.is_empty() else INF):
		return
	var tile: Variant = home.tile_under(origin, ray)
	if game.inside.walls_in() and (tile == null or not game.inside.reaches(tile)):  # Nothing out there is touched through a wall.
		tile = null
	for plant: Dictionary in (sim.plants_at(tile) if tile != null and not UnderGlass.is_overhead(sim, tile) else []) + [thing]:
		if plant.has("stage") and game.content.plants.has(plant.id) and sim.can_care(plant):
			_water(plant)
			return
	var beside: Dictionary = game.stories.house_through(at, sim, home)
	if not beside.is_empty():
		indoors.go_to(beside)
		return
	if thing.is_empty() and game.together.is_together() and game.pastimes.tap_there(at, origin, ray):
		return
	if thing.is_empty() and tile != null and game._go_in(tile):  # Whoever is under the roof can't be meant.
		return
	var near := 30.0
	var pal: SmallCrabs.Pal = null
	for p in pals.pals:
		var gap: float = game.screen_gap(p.middle(), at)
		if gap < minf(near, game.hands.gap_to_thing):
			near = gap
			pal = p
	if locals.tap(at, minf(near, game.hands.gap_to_thing - 6.0)):
		return
	if pal:
		_pet(pal)
		return
	if game.together.touches.tap_animal(at):
		return
	if game.screen_gap(game.person.global_position + Vector3(0, 0.9, 0), at) < minf(24.0, game.hands.gap_to_thing) and game.person.action == "":
		game.view.recentre()
		return
	if not thing.is_empty() and game.content.is_ground(thing.id) and thing.id != Friends.BLANKET and (Sizes.kind(thing.id) != "rug" or game.walker.tile != tile):
		thing = {}
	if not thing.is_empty():
		_use(thing)
	elif tile != null and game._climb(tile):
		pass
	elif tile != null:
		game.sound.play("step")
		game.walker.go([tile] as Array[Vector2i], false)
	elif game.inside.walls_in():
		game.sound.play("tap")
	elif has_beach() and _is_way_down(at, origin, ray):
		game.sound.play("tap")
		go_down()
	elif _is_way_down(at, origin, ray):
		game.together.say("crab_walks", {}, 4.0)


## Laid grass and boards are the ground of their garden, and edging lies along it. A touch there walks, as it does at home.
func is_underfoot(thing: Dictionary) -> bool:
	return game.content.layer_of(thing.get("id", "")) in [Content.LAND, Content.RIM] and not Rims.stands(thing.id)


func _is_way_down(at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	return game.ashore.beach_under(origin, ray) or game.ashore.coast_under(origin, ray) or game.screen_gap(home.global_transform * (Home.LADDER + Vector3(0, 0.3, 0.4)), at) < game.REACH


func _use(thing: Dictionary) -> void:
	if game.together.use(thing):
		return
	home.pop(int(thing.uid), 0.10, false)
	game.hands.touched(thing.id)
	var host: String = game.together.host_name()
	match thing.id:
		_ when thing.id in RopePosts.IDS or thing.id == Ladders.ID:
			game.furniture.sets.ropes.touch(thing, game.hands.finger)
		_ when Rooms.LEVELS.has(thing.id):
			indoors.go_to(thing)
		_ when ObjectModels.is_seat(thing.id):
			game.uses.sit(thing)
			if thing.has("by"):
				game.together.tell_builders(thing)
		"fire_ring": game.together.open_pot(thing)
		Friends.PARCEL: game.hud.say(Friends.say("parcel_host", {"host": host}), 3.5)
		_ when thing.has("stage") and not sim.is_grown(thing):  # A guest may water, so they hear why not now.
			game.hud.say(Friends.say("not_thirsty", {"plant": sim.content.name_of(thing.id)}), 4.0)
		_:
			if thing.has("by"):
				game.together.tell_builders(thing)
			elif not _said_whose:
				_said_whose = true
				game.hud.say(Friends.say("host_only", {"host": host}), 4.5)
			elif thing.id == Visits.HALF:
				game.hud.say(Friends.say("shell_theirs", {"host": host}), 4.0)
			else:
				game.hud.say(game.together.showing.about(thing), 4.0)


var _said_whose := false


func _water(plant: Dictionary) -> void:
	var uid := int(plant.uid)
	game.walker.go([Sim.tile_of(plant)] as Array[Vector2i], true, func() -> void:
		if not on() or not home.things.has(uid):
			return
		var now := sim.by_uid(uid)
		if Sim.tile_of(now) != Sim.tile_of(plant):  # It has been moved since. Go after it.
			_water(now)
			return
		game.person.action = "water"
		game.sound.play("water")
		game.drip(home.things[uid].global_position)
		await get_tree().create_timer(1.1).timeout
		if game.person.action == "water":
			game.person.action = ""
		if on():
			game.together.ask_host("water", {"uid": uid})
			game.sound.play("grow"))


func _pet(p: SmallCrabs.Pal) -> void:
	p.squash = 1.0
	p.joy = maxf(p.joy, 0.8)
	pals.face(p, game.person.position)
	game.buzz(0.2)
	game.sound.effect("chirp", 0.85 + 0.5 * fposmod(hash(p.c.kind) * 0.618, 1.0), 0.8)
	var kind: Dictionary = sim.crabs.kinds[p.c.kind]
	var by: String = p.c.get("by", "")
	if int(p.c.uid) == game.together.settle.mine:
		game.hud.say(Friends.say_in("settle", "yours", {"crab": kind.name.to_lower()}), 4.0)
		game.together.ask_host("pet", {"uid": int(p.c.uid)})
		return
	game.hud.say(Friends.say("crab_with", {"crab": kind.name, "name": by}) if by != "" else "%s. %s" % [kind.name.trim_suffix("."), kind.habit], 4.0)
	game.together.ask_host("pet", {"uid": int(p.c.uid)})
