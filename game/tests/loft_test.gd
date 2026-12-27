extends "res://tests/home_base.gd"
## Raises a cottage to a second storey stage by stage, goes up its stairs and down again by touch, furnishes the room
## upstairs, moves the stairs, and checks that nothing is lost whatever is done with the house or wrong with the save.
## godot --headless --path game --fixed-fps 160 -s res://tests/loft_test.gd


func play() -> void:
	put("cottage", Vector2i(1, 1))
	await as_it_was()
	stairs_need_room()
	await each_stage()
	await up_and_down()
	await a_thing_upstairs()
	await stairs_move()
	await out_from_upstairs()
	carried_about()
	given()
	kept_layouts()
	opened_again()
	damaged()
	emptied()


func house() -> Dictionary:
	for item: Dictionary in Rooms.garden(sim).items + sim.state.bag.stored_items:
		if item.id == "cottage":
			return item
	return {}


func go_in() -> void:
	main.uses.touch(house(), Vector2(195, 400))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "through the door", 40.0)
	await wait(0.5)


## Finishes the next stage with what is in the satchel.
func build_on() -> void:
	var asks: Dictionary = Stages.next(sim.content, house()).cost
	for m: String in asks:
		sim.state.bag.materials[m] = int(asks[m]) + 1
	Stages.put_in(sim, house(), main.clock.now())
	check(int(sim.state.bag.materials[asks.keys()[0]]) == 1, "it takes what it says, and no more")
	main.home.refresh()


## A corner of a room, counted from the one at the back on the left.
func spot(level: String, x: int, y: int) -> Vector2i:
	return Content.rect_of(level).position + Vector2i(x, y)


func as_it_was() -> void:
	check(Loft.built(house()) == 1 and SaveFile.version_of(sim.state) < 5, "a cottage is a cottage, and older builds can still read the home")
	await go_in()
	check(Loft.stair(sim.state.home) == null and main.home.stair_points().is_empty(), "there are no stairs in it")
	await main.rooms.leave()
	await wait(0.5)


func stairs_need_room() -> void:
	house().built = Loft.POSTS
	check(Loft.stops(sim, house()) == "", "there is room for stairs")
	var room: Dictionary = Rooms.all(sim)[str(int(house().room))]
	var had: Array = room.items
	var r := Content.rect_of("room_cottage")
	room.items = []
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			if Vector2i(x, y) != Room.door_of("room_cottage"):
				room.items.append({"id": "table", "from_place": "long_sand", "skin": null, "uid": 7000 + room.items.size(), "tile": [x, y], "turn": 0})
	check(Loft.stops(sim, house()) == "stairs", "in a full room there is none, and it is said before anything is used up")
	room.items.pop_back()
	check(Loft.stops(sim, house()) == "", "a square beside the door is enough")
	room.items.append(room.items.pop_front().merged({"tile": [r.end.x - 1, r.end.y - 1]}, true))
	check(Loft.stops(sim, house()) == "stairs", "one that nobody can walk to is not")
	room.items = had
	house().erase("built")


func each_stage() -> void:
	check(not Stages.is_open(sim, house()), "nobody hears of a second storey before its turn")
	sim.mark_seen("planks_used")
	sim.state.unfold = {"walks": 0, "last_utc": null, "known": {"loft": {"t": main.clock.now()}}}
	check(Stages.is_open(sim, house()), "and then it can be built")
	var look := {}
	sim.mark_seen("made")
	sim.state.places.grass_shoulder = {"spots": [], "refills_utc": main.clock.now() + 9e6, "visits": 1}
	for n in range(1, Loft.ROOF + 1):
		if n > 1:
			check((Stages.lying(sim, "grass_shoulder") == {"patch_grass": "copper_crab"}) == (n == Loft.ROOF), "the copper crab lies in the long grass while the roof wants it, and not before")
			build_on()
		check(Loft.built(house()) == n, "the cottage is at stage %d" % n)
		check(Loft.has_loft(sim, house()) == (n >= Loft.FLOOR), "there is a room upstairs from the floor on")
		var box := AABB()
		for part: Node in main.home.things[int(house().uid)].get_children():
			if part is MeshInstance3D:
				box = box.merge(part.get_aabb())
		look[n] = box.end.y
		await wait(0.2)
	check(look[2] > look[1] and look[5] > look[1] + 1.5, "it grows taller: %s" % [look])
	check(Stages.lying(sim, "grass_shoulder").is_empty(), "there is no second copper crab")
	check(get_nodes_in_group("wind_vanes").size() == 1, "and a vane turns on its roof")
	check(SaveFile.version_of(sim.state) == 6, "older builds leave this home alone")
	check(ObjectModels.height_of(house()) > ObjectModels.height("cottage") + 1.0, "its name stands over the new roof")


func up_and_down() -> void:
	await go_in()
	check(main.rooms.number() == int(house_room()), "the door opens downstairs")
	await climb_by_touch()
	check(main.rooms.is_upstairs() and main.home.level == Loft.LEVEL, "a touch on the stairs goes up")
	check(sim.terrace_of(main.walker.tile) == Loft.LEVEL, "and the player stands there")
	await climb_by_touch()
	check(main.rooms.on() and not main.rooms.is_upstairs(), "and another comes down again")
	var stair: Vector2i = Loft.stair(sim.state.home)
	check((main.walker.tile - stair).length() < 1.5, "beside the stairs, at %s and they at %s" % [main.walker.tile, stair])


func house_room() -> int:
	return int(Rooms.garden(sim).items.filter(func(i: Dictionary) -> bool: return i.id == "cottage")[0].room)


func climb_by_touch() -> void:
	var was: int = main.rooms.number()
	await recentre()
	await wait(0.5)
	var points: Array = main.home.door_points() if main.rooms.is_upstairs() else main.home.stair_points()
	check(not points.is_empty(), "there are stairs to touch")
	await tap_at(on_screen(main.home.to_global(points[0])))
	await until(func() -> bool: return main.rooms.number() != was and main.mode == main.Mode.HOME and main._page <= 0.05, "the stairs are climbed", 20.0)
	await wait(0.5)


func a_thing_upstairs() -> void:
	sim.state.bag.materials = {"driftwood": 40, "stone": 40, "fibre": 40}
	await climb_by_touch()
	var stair: Vector2i = Loft.stair(sim.state.home)
	check(not sim.can_place("armchair", stair, 0) and not sim.can_plant(stair), "nothing stands on the stairs")
	var made := await make_by_hand("armchair")
	check(made.get("id") == "armchair" and sim.terrace_of(Sim.tile_of(made)) == Loft.LEVEL, "something is made and set down upstairs")
	check(Rooms.garden(sim).items.size() == 1, "and not in the garden")
	await tap_thing("armchair", Vector3(0, 0.45, 0))
	await until(func() -> bool: return main.person.action == "sit", "and it is sat in")
	main.person.action = ""
	main.save()
	var kept: Dictionary = main.save_file.read()
	check(kept.home.items.size() == 1 and kept.rooms[str(Loft.above(house_room()))].items.size() == 1, "what is saved has the garden for its home, and the chair upstairs")


func stairs_move() -> void:
	var was: Vector2i = Loft.stair(sim.state.home)
	var chair := Sim.tile_of(thing("armchair"))
	main.rooms._move_stairs(chair)
	check(Loft.stair(sim.state.home) == was, "they don't move onto a chair")
	var to := Vector2i.MAX
	var r := Content.rect_of(Loft.LEVEL)
	for x in range(r.position.x, r.end.x):
		if Vector2i(x, r.end.y - 1) != chair and Vector2i(x, r.end.y - 1) != was:
			to = Vector2i(x, r.end.y - 1)
			break
	main.satchel.open("home:indoors")
	await wait(0.6)
	await tap_on_cloth("stairs", "stairs")
	check(main.rooms.moving_stairs, "the walls page has the stairs on it")
	await wait(0.8)
	await recentre()
	await tap_at(on_screen(main.home.to_global(main.home.tile_middle(to))))
	await wait(0.5)
	check(Loft.stair(sim.state.home) == to, "a touch on the floor says where they go: %s, not %s" % [to, Loft.stair(sim.state.home)])
	await climb_by_touch()
	check(Loft.stair(sim.state.home) == Loft.other_floor(Rooms.all(sim)[str(Loft.above(house_room()))], to), "and they start just below")
	await climb_by_touch()


func out_from_upstairs() -> void:
	main.rooms.leave()
	await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "out again from upstairs", 20.0)
	check(sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "cottage"), "into the garden")


func carried_about() -> void:
	var before := JSON.stringify(Rooms.all(sim))
	sim.put_away(house())
	Rooms.sweep(sim)
	check(int(house().get("built", 1)) == Loft.ROOF, "in the satchel it is as tall as it was")
	check(JSON.stringify(Rooms.all(sim)) == before, "with everything in it")
	var back := sim.place_stored("cottage", Vector2i(1, 1), 1, main.clock.now())
	check(int(back.get("built", 1)) == Loft.ROOF and Loft.has_loft(sim, back), "and out again")
	main.home.refresh()


## One that a friend built and gave has no rooms yet. The first step inside makes both, and the stairs.
func given() -> void:
	for far in range(1, Loft.ROOF + 1):
		var fresh := Sim.new(sim.content, 3)
		fresh.start_new(main.clock.now())
		var one := {"id": "cottage", "from_place": "long_sand", "skin": null, "uid": 9001, "tile": [4, 4], "turn": 0}
		if far > 1:
			one.built = far
		fresh.state.home.items.append(one)
		var n := Rooms.number_of(fresh, one)
		check(n > 0, "a given cottage has a room")
		check(Loft.has_loft(fresh, one) == (far >= Loft.FLOOR), "and a room upstairs from its floor on (stage %d)" % far)
		check((Loft.stair(Rooms.all(fresh)[str(n)]) != null) == (far >= Loft.FLOOR), "with stairs up to it (stage %d)" % far)
		check(not Loft.raise(fresh, one), "and nothing left to make (stage %d)" % far)


func kept_layouts() -> void:
	var n := Loft.above(house_room())
	Rooms.enter(sim, n)
	var line := Layouts.line(sim)
	check("armchair" in line and Layouts.here(sim) == str(n), "a layout of the room upstairs is its own: %s" % line)
	Rooms.leave(sim)


func opened_again() -> void:
	var again := Sim.new(sim.content, 3)
	again.resume(SaveFile.decode(SaveFile.encode(Rooms.whole(sim))), main.clock.now())
	var there: Dictionary = again.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "cottage")[0]
	check(Loft.built(there) == Loft.ROOF and Loft.has_loft(again, there), "opened again, it is as it was")
	var loft: Dictionary = Rooms.all(again)[str(Loft.above(int(there.room)))]
	check(loft.items.size() == 1 and Loft.stair(loft) != null and not Loft.is_deck(loft), "chair, stairs and roof")


## However a room is damaged, the chair is still somewhere and both floors have stairs.
func damaged() -> void:
	var whole := SaveFile.encode(Rooms.whole(sim))
	var low := str(house_room())
	var top := str(Loft.above(house_room()))
	var bad: Array = [null, "what", -1, 1e9, 0.5, [], {}, ["a", "b"], [21, 1], true]
	for value: Variant in bad:
		for where: Array in [[low, "stair"], [top, "stair"], [top, "built"], [top, "terraces"], [low, "terraces"]]:
			var s := SaveFile.decode(whole)
			s.rooms[where[0]][where[1]] = value
			_opens(s, "%s %s = %s" % [where[0], where[1], value])
		var other := SaveFile.decode(whole)
		other.home.items[0].built = value
		_opens(other, "built = %s" % [value], false)
	var gone := SaveFile.decode(whole)
	gone.rooms.erase(low)
	_opens(gone, "no room below")
	var bare := SaveFile.decode(whole)
	bare.rooms.erase(top)
	Mend.home(bare, sim.content, main.clock.now())
	var rules := Sim.new(sim.content, 5)
	rules.resume(bare, main.clock.now())
	check(Loft.has_loft(rules, rules.state.home.items[0]), "a room upstairs that is missing is made again")


func _opens(s: Dictionary, how: String, tall := true) -> void:
	Mend.home(s, sim.content, main.clock.now())
	var rules := Sim.new(sim.content, 5)
	rules.resume(s, main.clock.now())
	var chairs := 0
	for list: Array in [rules.state.bag.stored_items, rules.state.home.items] + Rooms.all(rules).values().map(func(r: Dictionary) -> Array: return r.items):
		chairs += list.filter(func(i: Dictionary) -> bool: return i.id == "armchair").size()
	check(chairs == 1, "there are %d chairs with %s" % [chairs, how])
	var there: Dictionary = rules.state.home.items[0]
	if not tall:
		return
	check(Loft.has_loft(rules, there), "there is an upstairs with %s" % how)
	if Loft.has_loft(rules, there):
		var below: Variant = Loft.stair(Rooms.all(rules)[str(int(there.room))])
		var above: Dictionary = Rooms.all(rules)[str(Loft.above(int(there.room)))]
		check(below != null and Loft.stair(above) == Loft.other_floor(Rooms.all(rules)[str(int(there.room))], below), "the stairs meet with %s" % how)
		check(not Loft.is_deck(above), "it has its walls with %s" % how)


func emptied() -> void:
	sim.put_away(house())
	check(Rooms.holds_any(sim, house()), "something is upstairs, so it can be emptied")
	Rooms.empty(sim, house(), main.clock.now())
	check(sim.stored_count("armchair") == 1 and not Rooms.holds_any(sim, house()), "and what was there is in the satchel")
	check(Loft.has_loft(sim, house()), "the room stays")
