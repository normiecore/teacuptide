extends "res://tests/explains_itself_test.gd"
## Somebody who has never seen the game, in five experiments, by touch only. Too slow for every pull request, so it is
## run before a build, and after anything that changes what can be touched:
##   scripts/test.py --stranger             all of it, about four minutes on four cores
##   scripts/test.py --stranger corridor    one of the five. ID=lantern,pot in front tries only those
## toddler   touches everything there is, and each must say what it is.
## undo      lets go of small things over everything that takes them, and gets them back; packs away whatever stands.
## corridor  stands around everything there is to pick up and everybody there is to talk to, touches it, and must get that
##           and nothing else, also with a small shell beside it.
## crowd     stands all over every place, with everything in it open, and touches the middle of whatever there is: finds,
##           plants, people, animals, story spots, quiet things. Each must answer for itself. Finds are only picked by code.
## hearing   touches the same things and listens: nothing may stay silent. SAY=1 prints what each of them sounds like.
## everything  lets go of each kind of thing over each thing, plant, animal and person at home: something happens, or something is
##           said. SAY=1 prints every answer, to be read for what is wrong or silly.
## hasty     touches the picture again and again while scenes, zooms, words and walks go on: each ends sooner, and nothing is
##           picked, moved or opened by it.
## Quick rules about the same are in explains_itself_test.gd, which runs on every pull request.

## What isn't given back, and why.
const KEEPS := {
	"trellis": "the flower grows there, and another takes its place",
	"feeder": "the food is for whoever drops in",
	"leaf_heap": "it turns into soil, and Undo beside it gives the last handful back",
	"glass_garden": "it grows there, and Replant beside it hands it back",
	"picnic_blanket": "a meal is eaten off it",
}
const NOT_HERE := ["parcel", "doorstep_shell"]  ## Only there for a moment, when somebody leaves one.

var tried := 0  ## Errands at this place.


func part(all: Array) -> Array:
	if OS.has_environment("ID"):
		var only := OS.get_environment("ID").split(",")
		return all.filter(func(id: String) -> bool: return id in only)
	if not OS.has_environment("PART"):
		return all
	var of := OS.get_environment("PART").split("/")
	return range(all.size()).filter(func(i: int) -> bool: return i % int(of[1]) == int(of[0]) - 1).map(func(i: int) -> String: return all[i])


func solids() -> Array:
	return part(main.content.objects.keys().filter(func(id: String) -> bool: return main.content.layer_of(id) == Content.SOLID and id not in NOT_HERE))


## What lies on the ground or along a bed. It is walked on, so it is easily forgotten. An inner wall stands only in a house: inner_walls_test.gd touches it there.
func flat() -> Array:
	return part(main.content.objects.keys().filter(func(id: String) -> bool: return main.content.layer_of(id) in [Content.GROUND, Content.RIM] and not Rims.stands(id)))


func alone_with(id: String) -> void:
	await quiet_home([[id, 2, 2]])
	main.nipper.body.visible = false
	main.ideas_on = false


func calm() -> void:
	main.hud.close()
	main.hud.cloth.open = false
	main.hud.hush()
	main.walker.stop()
	main.person.action = ""
	main.hands._warm_for = 0.0


## A shelf or a table was opened by a touch, and is seen from close by: what stands there is touched next.
func from_close_by(id: String, how: String, what: String, had: int) -> bool:
	await until(func() -> bool: return main.close.has_view() and main.view.held == 0.0 and main.hud.cloth.out > 0.95, "%s is seen from close by" % id)
	for place in Shelf.places(thing(id)).size():
		if not Shelf.at(thing(id), place).is_empty():
			await tap_at(on_screen(main.home.things[int(thing(id).uid)].global_transform * (Shelf.places(thing(id))[place] + Vector3(0, 0.1, 0))))
			await wait(0.5)
	main.hud.cloth.open = false
	await until(func() -> bool: return not main.close.has_view() and main.view.held == 0.0, "and the view goes back from %s" % id)
	return has(how, what) >= had


# --- Toddler -------------------------------------------------------------------------------------------------------------


func case_toddler() -> void:
	for id: String in solids() + flat():
		await alone_with(id)
		check(not thing(id).is_empty(), "%s can stand in a garden" % id)
		if thing(id).is_empty():
			continue
		var turn: int = thing(id).turn
		main.hands.keep_warm(int(thing(id).uid))  # As if it had just been put down.
		await tap_at(on_it(id))
		await wait(0.1)
		check(id == "mosaic" or thing(id).is_empty() or int(thing(id).turn) == turn, "a touch uses the %s, and doesn't turn it" % id)
		var answered := false
		for i in 15:
			await wait(0.2)
			answered = answered or named(id) or main.hud.is_open() or main.hud.cloth.open or main.mode != main.Mode.HOME or main.rooms.on() or thing(id).is_empty()
		check(answered, "a touched %s says what it is" % id)


# --- Undo ----------------------------------------------------------------------------------------------------------------


func case_undo() -> void:
	var dish: String = Kitchen.dishes().keys()[0]
	for id: String in solids() + flat():
		await alone_with(id)
		if thing(id).is_empty():
			continue
		for each: Array in SMALL + [["dish", dish]]:
			fill_satchel(dish)
			if KEEPS.has(id) or thing(id).is_empty() or not main.uses.takes(thing(id), each[0], each[1]):
				continue
			var had := has(each[0], each[1])
			await drop_on(id, each[0], each[1])
			await wait(1.0)
			check(has(each[0], each[1]) < had, "%s takes %s that is let go over it" % [id, each[1]])
			check(has(each[0], each[1]) >= had or await comes_back(id, each[0], each[1], had), "%s gives %s back when it is touched" % [id, each[1]])
			calm()
		calm()
		await wait(0.3)
		if not thing(id).is_empty() and not Sites.is_site(id):
			var at := on_it(id)
			touch(at, true)
			await until(func() -> bool: return main.hands.busy(), "%s can be lifted" % id, 3.0)
			await put_in_satchel(at)
			await wait(0.5)
			check(thing(id).is_empty(), "%s can be packed away again" % id)


## Touches it here and there, as somebody would who wants it back. A meal may be eaten instead, which is also an end to it.
func comes_back(id: String, how: String, what: String, had: int) -> bool:
	var full := hash(thing(id))
	var node: Node3D = main.home.things[int(thing(id).uid)]
	var up := ObjectModels.height(id)
	var one: Node = main.furniture._set_of(thing(id))
	var places: Array = one.slots_of(id) if one is HomeShelves else one.Models.JARS if id == "flower_stand" else []
	var middle: Vector3 = ObjectModels.touch_points(id)[0]
	for spot: Vector3 in ([middle, middle] if id == "old_case" else []) + places + [middle, Vector3(0, up, 0), Vector3(0, up * 0.75, 0), Vector3(-0.3, up * 0.8, 0), Vector3(0.3, up * 0.8, 0), Vector3(0, up * 0.4, 0)]:
		main.hud.close()  # What they sat down on stays sat on: a case opens for who sits on it.
		main.hud.cloth.open = false
		await wait(0.3)
		await tap_at(on_screen(node.global_transform * spot))
		for i in 15:
			await wait(0.2)
			if main.shelf.is_on():
				return await from_close_by(id, how, what, had)
			if has(how, what) >= had or how == "dish" and hash(thing(id)) != full:
				return true
			if button_spot("take") != Vector2.INF:  # It asks first.
				await touch_button("take")
		if thing(id).is_empty():
			return false
		node = main.home.things[int(thing(id).uid)]
	return false


# --- Corridor --------------------------------------------------------------------------------------------------------------


## Every place, first without company and then with a small shell on the nearest spot where one may lie.
func case_corridor() -> void:
	for place: String in part(Shore.SPOTS.keys().filter(func(id: String) -> bool: return main.content.places.has(id) and main.content.places[id].get("walk_in_from") == null)):
		await quiet_home([], [], place)
		main.ideas_on = false
		await down()
		await wait(1.0)
		tried = 0
		for shell: bool in [false, true]:
			for each: Dictionary in goals():
				for from: Vector2 in [Vector2(0, 2), Vector2(2, 1), Vector2(-2, 1), Vector2(0, 4)]:
					await errand(place, each, from, shell)
		print("  %s: %d errands" % [place, tried])
		check(tried > (4 if place in SPARSE else 20), "%s was walked through" % place)


## What somebody might be after: {what, area, tile, at, got, again}.
func goals() -> Array:
	var out := []
	for area: Shore in main.shore.parts():
		var kept: Dictionary = sim.state.places[area.place]
		for i in area.pickup_nodes.size():
			out.append({"what": "%s lying about" % kept.spots[i].kind, "area": area, "tile": area.pickup_tile(i), "at": func() -> Vector3: return area.pickup_nodes[i].global_position + Vector3(0, 0.15, 0),
				"got": func() -> bool: return kept.spots[i].taken, "again": func() -> void:
					kept.spots[i].taken = false
					main.ashore.dress()})
		for id: String in area.patches:
			out.append({"what": id, "area": area, "tile": area.spot(id), "at": func() -> Vector3: return area.patch_middle(id),
				"got": func() -> bool: return kept.get("picked", {}).has(id) or main.wild._id == id and not main.wild._bed and "pick" in main.wild.tokens.map(func(t: Dictionary) -> String: return t.kind), "again": func() -> void:
					kept.get("picked", {}).erase(id)
					area.set_patch(id, true)})
		for who: String in area.people:
			if area.people[who].visible:
				out.append({"what": who, "area": area, "tile": area.spot(who), "at": func() -> Vector3: return area.people[who].global_position + Vector3(0, 0.8, 0),
					"got": func() -> bool: return main.hud._who.text == main.content.name_of(who) or main.hud.is_open(), "again": Callable()})
	return out


func errand(place: String, each: Dictionary, from: Vector2, shell: bool) -> void:
	calm()
	main.wild._forget()  # The buttons of the errand before this one are not in the way.
	if main.mode != main.Mode.SHORE:
		await down()
	if each.again.is_valid():
		each.again.call()
	if not stand(each.tile, from):
		return
	if shell:
		put_shell_by(each.area, each.tile)
	await wait(1.0)
	var at := on_screen(each.at.call())
	if main.view.is_position_behind(each.at.call()) or not Rect2(20, 110, 350, 600).has_point(at):
		return
	if each.got.call():
		return
	main.hud.hush()
	await wait(0.2)
	tried += 1
	await tap_at(on_screen(each.at.call()))
	var got := false
	var heard := ""
	for i in 45:
		await wait(0.2)
		heard = main.hud.toast_text() if heard == "" else heard
		got = got or each.got.call()
		if got or main.crabs._scene or i > 12 and not main.walker.is_walking() and main.person.action == "":
			break
	check(got, "%s, %s from %s%s: %s" % [place, each.what, from, ", a shell beside it" if shell else "", "a small crab was met instead" if main.crabs._scene else "\"%s\"" % heard])
	main.crabs.cancel()


func stand(near: Vector2i, want: Vector2) -> bool:
	var best := Vector2i(-99, 0)
	var least := 1.6
	for x in range(-5, 6):
		for y in range(-5, 6):
			var gap := Vector2(x, y).distance_to(want)
			if gap < least and Vector2i(x, y) != Vector2i.ZERO and main.shore.can_walk(near + Vector2i(x, y)):
				least = gap
				best = near + Vector2i(x, y)
	if best.x == -99:
		return false
	main.walker.enter(best, main.shore.at, main.shore.can_walk)
	main.view.recentre()
	return true


## Where the game itself could have laid one, as near as can be.
func put_shell_by(area: Shore, tile: Vector2i) -> void:
	var free := CrabPlay.free_spots(area)
	var spots: Array = free[0] + free[1]
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - tile).length_squared() < (b - tile).length_squared())
	main.crabs._turn_to(area)
	if main.crabs.shell and is_instance_valid(main.crabs.shell):
		main.crabs.shell.queue_free()
		main.crabs.shell = null
	if spots.is_empty() or spots[0] == main.walker.tile:
		return
	main.crabs._here = {"kind": main.crabs.rules.kinds.keys()[0], "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": ""}
	main.crabs._put_shell(spots[0])


# --- Crowd -------------------------------------------------------------------------------------------------------------------

const STANCES := 24  ## In each place.
const SAME := 14.0  ## Points between two things that lie so close together in the picture that either may answer.


func case_crowd() -> void:
	for place: String in part(Shore.SPOTS.keys().filter(func(id: String) -> bool: return main.content.places.has(id) and main.content.places[id].get("walk_in_from") == null)):
		await everything_open(place)
		for area: Shore in main.shore.parts():
			await _among(area)


func _among(area: Shore) -> void:
	var tiles := []
	for x in Shore.SIZE:
		for y in Shore.SIZE:
			if main.shore.can_walk(Vector2i(x, y) + area._origin):
				tiles.append(Vector2i(x, y) + area._origin)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var touched := 0
	var wrong := {}
	for n in STANCES:
		_nothing_on()
		var tile: Vector2i = tiles[r.randi() % tiles.size()]
		main.walker.enter(tile, main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(1.5)
		if n % 2:
			main.view.turn = r.randf_range(-PI, PI)
			await wait(1.5)
		_nothing_on()
		check(main.nipper.body.is_visible_in_tree() and main.nipper._all.any(func(i: Dictionary) -> bool: return i.id in ["back", "climb", "bare", "bare_up", "full", "full_up"]), "%s: Nipper is there, and knows the way home" % main.sim.here())
		var all := _all_about()
		for each: Array in all:
			await process_frame
			var at: Vector2 = each[1].call()
			if not Rect2(20, 110, 350, 600).has_point(at) or all.any(func(o: Array) -> bool: return o != each and o[0] != each[0] and (o[1].call() as Vector2).distance_to(at) < SAME) \
					or main.nipper.touched_by(at) or main.crabs.gap_ashore(at) < SAME:
				continue
			var first: Callable = main.ashore._under_finger(at, main.view.project_ray_origin(at), main.view.project_ray_normal(at))[0][2]
			touched += 1
			if first.get_method() == "_go_to_standing" and main.ashore.is_in_leaves(at, main.ashore._fruit_under(at)):
				continue  # Hidden by the leaves of the tree that answers.
			if not each[2].call(first):
				wrong[each[0]] = [wrong.get(each[0], [0])[0] + 1, tile, "%s %s" % [first.get_method(), first.get_bound_arguments()]]
	print("  %s: %d touches" % [area.place, touched])
	check(touched > (8 if area.place in SPARSE else 25), "%s: there was enough to touch, not %d" % [area.place, touched])
	for what: String in wrong:
		check(false, "%s: %s didn't answer %d times, as from %s: %s" % [area.place, what, wrong[what][0], wrong[what][1], wrong[what][2]])


func _nothing_on() -> void:
	main.pastimes.leave()
	main.close.finish()
	calm()
	main.crabs.cancel()


## Whatever can be meant from here: [name, where on the screen it is now, whether this is what answers it].
func _all_about() -> Array:
	var out := []
	var add := func(what: String, at: Callable, answers: Callable) -> void:
		out.append([what, func() -> Vector2:
			var there: Vector3 = at.call()
			return Vector2.INF if main.view.is_position_behind(there) or there.distance_to(main.person.global_position) > CloseUp.FAR else on_screen(there), answers])
	var by := func(who: Object) -> Callable: return func(first: Callable) -> bool: return first.get_object() == who
	var goes := func(tile: Vector2i) -> Callable: return func(first: Callable) -> bool: return first.get_method() == "_go_and" and first.get_bound_arguments()[0] == tile
	var shore: Shore = main.shore
	var under: bool = main.sim.walked_in == Burrows.PLACE
	for area: Shore in [main.ashore.part()] if under else shore.parts():
		for i in area.pickup_nodes.size():
			if area.pickup_nodes[i].is_visible_in_tree():
				add.call("%s lying about" % sim.state.places[area.place].spots[i].kind, func() -> Vector3: return area.pickup_nodes[i].global_position + Vector3(0, 0.15, 0), goes.call(area.pickup_tile(i)))
		for id: String in area.patches:
			if area.patches[id].gift.visible:
				add.call(id, area.patch_middle.bind(id), func(first: Callable) -> bool: return first.get_object() == main.wild and first.get_bound_arguments()[1] == id if main.content.plants.has(area.patches[id].kind) else goes.call(area.spot(id)).call(first))
		for id: String in area.animals:
			if area.animals[id].is_visible_in_tree():
				add.call(id, area.animal_middle.bind(id), func(first: Callable) -> bool: return first.get_method() == "_look_at_animal" and first.get_bound_arguments()[1] == id)
	if not under:
		for who: String in shore.people:
			if shore.people[who].visible:
				add.call(who, func() -> Vector3: return shore.people[who].global_position + Vector3(0, 0.8, 0), func(first: Callable) -> bool: return first.get_method() == "_talk_to" and first.get_bound_arguments()[0] == who)
		for p: Array in main.stories.points(shore):
			add.call(p[0], func() -> Vector3: return p[1], by.call(main.stories))
	for place: String in main.whereabouts.spots:
		var s: NeighbourSpots = main.whereabouts.spots[place]
		if place != "home" and is_instance_valid(s) and s.is_visible_in_tree():
			for id: String in s.ones:
				if s.has(id) and s.ones[id].node.is_visible_in_tree():
					add.call(id, main.whereabouts._high.bind(place, id), by.call(main.whereabouts))
	for where: Critters in main.wildlife.ashore.values():
		for one in where.ones:
			if one.node.is_visible_in_tree():
				add.call(one.id, one.middle, by.call(main.wildlife))
	if main.beds._is_here():
		for spot: String in Dunes.PLOTS:
			add.call(spot, func() -> Vector3: return main.beds._middle(spot) if main.beds._is_here() else Vector3.ONE * 9999.0, by.call(main.beds))
	for p: Pastime in main.pastimes.all:  # Those only say how near a touch is, so their middles are looked for.
		var middles: Array[Vector2] = []
		for y in range(110, 710, 10):
			for x in range(20, 370, 10):
				var at := Vector2(x, y)
				if p.gap_ashore(at) < 10.0 and middles.all(func(m: Vector2) -> bool: return m.distance_to(at) > 40.0):
					middles.append(at)
					out.append([p.id, func() -> Vector2: return at if p.gap_ashore(at) < 10.0 else Vector2.INF, by.call(main.pastimes)])
	return out


# --- Hearing -----------------------------------------------------------------------------------------------------------------

## What says nothing on purpose, and why.
const SILENT := {
}
var _heard := []  ## What hands and creatures made sound since the last touch.


func case_hearing() -> void:
	for id: String in solids() + flat():
		await alone_with(id)
		if thing(id).is_empty():
			continue
		main.walker.enter(main.free_tile_near(Vector2i(4, 4)), main.home.tile_middle, main.open_at_home)
		await _listen(id, on_it(id))
	for place: String in part(Shore.SPOTS.keys().filter(func(id: String) -> bool: return main.content.places.has(id) and main.content.places[id].get("walk_in_from") == null)):
		await everything_open(place)
		for area: Shore in main.shore.parts():
			await _hear_about(area)


## Each sort of thing in a place once, from wherever it can first be seen well.
func _hear_about(area: Shore) -> void:
	var tiles := []
	for x in Shore.SIZE:
		for y in Shore.SIZE:
			if main.shore.can_walk(Vector2i(x, y) + area._origin):
				tiles.append(Vector2i(x, y) + area._origin)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var done := {}
	for n in 14:
		_nothing_on()
		main.walker.enter(tiles[r.randi() % tiles.size()], main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(1.2)
		var stood: Array = main.shore.parts()
		for each: Array in _all_about():
			if done.has(each[0]) or main.shore == null or main.shore.parts() != stood:
				continue
			var at: Vector2 = each[1].call()
			if not Rect2(20, 110, 350, 600).has_point(at) or main.nipper.touched_by(at) or main.mode != main.Mode.SHORE \
					or not each[2].call(main.ashore._under_finger(at, main.view.project_ray_origin(at), main.view.project_ray_normal(at))[0][2]):
				continue
			done[each[0]] = true
			await _listen("%s: %s" % [area.place, each[0]], at)
			_nothing_on()
			await wait(1.0)  # A touch while a talk is still closing belongs to the talk.
			if main.mode != main.Mode.SHORE or main.sim.here() != area.place:
				await wait(1.0)
				if main.mode != main.Mode.SHORE:
					await down()


func _listen(what: String, at: Vector2) -> void:
	var small: SmallSounds = main.sound.small
	var note := func(name: String, _file: String, _pitch: float, _db: float) -> void: _heard.append(name)
	_heard.clear()
	small.started.connect(note)
	await tap_at(at)
	for i in 20:
		await wait(0.2)
		if i > 9 and not main.walker.is_walking():
			break
	small.started.disconnect(note)
	var all := {}
	for name: String in _heard:
		all[name] = true
	if OS.has_environment("SAY"):
		print("  %s: %s" % [what, ", ".join(all.keys())])
	check(not all.is_empty() or SILENT.has(what), "a touch on %s can be heard" % what)


# --- Somebody in a hurry -------------------------------------------------------------------------------------------------

## Five touches a second in the middle of the picture, for this long. What is carried and what stands at home stays the same.
func _hurries_for(seconds: float) -> void:
	var had := [sim.state.bag.duplicate(true), sim.state.home.items.map(func(i: Dictionary) -> Array: return [i.id, i.tile])]
	for i in int(seconds * 5.0):
		await tap_at(Vector2(150 + 45 * (i % 3), 330 + 30 * (i % 2)))
		await wait(0.2)
	check(str(had) == str([sim.state.bag, sim.state.home.items.map(func(i: Dictionary) -> Array: return [i.id, i.tile])]), "nothing was picked or moved by hurrying")


func case_hasty() -> void:
	# The opening, and what follows it.
	main._wake_up()
	await wait(1.0)
	for i in 60:
		if not main.scene_view.is_on():
			break
		await tap_at(Vector2(195, 420))
		await wait(0.2)
	check(not main.scene_view.is_on(), "touches bring the first scene to its end")
	# Words, with nobody and nothing under the finger.
	await alone_with("stool")
	main.hud.say("One line for somebody in a hurry.", 9.0)
	await _hurries_for(3.0)
	check(main.mode == main.Mode.HOME, "and it is still home")
	# Landing, with everything lying about.
	await home_at("long_sand")
	main.ashore.go_down()
	for i in 40:
		if main.mode == main.Mode.SHORE:
			break
		await tap_at(Vector2(195, 120))
		await wait(0.2)
	check(main.mode == main.Mode.SHORE, "going ashore still gets there")


# --- Everything on everything --------------------------------------------------------------------------------------------


const COMPANY := ["giant crab", "player", "Nipper", "small crab", "quokka that lives here", "water dragon", "passing wombat"]
const SPARSE := ["bay"]  ## Sand and four empty shells, and little else to touch.
const IN_HAND := [["gift", "pigface"], ["gift", "lilly_pilly"], ["dish", ""], ["keepsake", "k_key"], ["dye", "pigface"], ["seed", "taro"], ["stored", "clay_pot"], ["stored", "lantern"], ["garment", ""]]  ## Clothes last: over a tub they start the wash.


func case_everything() -> void:
	for id: String in solids() + flat():
		await alone_with(id)
		if not thing(id).is_empty():
			await each_in_hand("the " + id, on_it.bind(id))
	for id: String in part(main.content.plants.keys().filter(func(id: String) -> bool: return PlantModels.drawing(id).is_valid())):
		await quiet_home([], [[id, 2, 2, 2]])
		main.nipper.body.visible = false
		if not sim.state.home.plants.is_empty():
			var uid := int(sim.state.home.plants[0].uid)
			await each_in_hand("the plant " + id, func() -> Vector2: return on_screen(main.home.things[uid].global_position + Vector3(0, 0.3, 0)))
	for who: String in part(COMPANY):
		await with_company()
		await each_in_hand("the " + who, _company_at.bind(who))


func with_company() -> void:
	await quiet_home([["flat_stone", 4, 1]])
	sim.state.kin = {"mine": [], "next_uid": 1, "news": [], "came": true}
	Kin.arrive(sim, main.clock.now()).merge({"met": true, "name": "Pocket", "age": "young", "cared": 8, "shared": 8, "made": {"bowl": {}, "nest": {}}, "want": "", "favourite": "banana"}, true)
	sim.crabs.data.mine = Homes.full(main.content).crabs.mine.filter(func(k: Dictionary) -> bool: return k.out).slice(0, 1)
	sim.state.creatures.water_dragon = {"step": "settled", "since_utc": main.clock.now(), "home_uid": null}
	main.home.refresh()
	main.home.show_animals()
	main.kin.begin()
	main.crabs._show_home()
	main.light_override = "day"
	main.ideas_on = false
	await wait(2.0)


## Where on the screen they are now, or INF if they can't be seen.
func _company_at(who: String) -> Vector2:
	match who:
		"giant crab":
			return on_screen(main.crab.face())
		"player":
			return on_screen(main.person.global_position + Vector3(0, 1.0, 0))
		"Nipper":
			return on_screen(main.nipper.head())
		"small crab":
			return on_screen(main.crabs.at_home.pals[0].node.global_position + Vector3(0, 0.15, 0)) if not main.crabs.at_home.pals.is_empty() else Vector2.INF
		"quokka that lives here":
			return on_screen(main.kin.out.ones[0].middle()) if is_instance_valid(main.kin.out) and not main.kin.out.ones.is_empty() else Vector2.INF
		"water dragon":
			return on_screen(main.home.animal_middle("water_dragon")) if main.home.animals.has("water_dragon") and main.home.animals.water_dragon.visible else Vector2.INF
	var there: Critters = main.wildlife.at_home
	if not is_instance_valid(there):
		return Vector2.INF
	for one in there.ones:
		if one.id == "wombat":
			return on_screen(one.middle())
	var one := there._one({"id": "wombat", "kind": 0, "spot": "ground", "count": 1}, 0, "day", true)
	one.tile = main.free_tile_near(Vector2i(1, 1))
	one.size = float(Animal.code("wombat").ABOUT.size)
	one.node = Animal.make(main.look, "wombat", 0)
	there.add_child(one.node)
	there._settle(one)
	one.range_ = {one.tile: true}
	one.wait = 999.0
	there.ones.append(one)
	return on_screen(one.middle())


func _all_that_may_change() -> int:
	return hash([sim.state.home.items, sim.state.home.plants, sim.state.bag, sim.state.kitchen, sim.state.wardrobe, sim.state.get("kin"), sim.crabs.data.mine, sim.state.crab.get("gifts")])


func each_in_hand(over: String, at: Callable) -> void:
	var dish: String = Kitchen.dishes().keys()[0]
	var kept: String = JSON.stringify(sim.state.home)
	for each: Array in IN_HAND:
		calm()
		await wait(0.3)
		var how: String = each[0]
		var what: String = each[1]
		fill_satchel(dish)
		sim.state.bag.gifts.lilly_pilly = 3
		sim.state.bag.stored_items = [{"id": "clay_pot", "from_place": "long_sand", "skin": null}, {"id": "lantern", "from_place": "long_sand", "skin": null}]
		sim.state.bag.seeds["taro"] = 3
		if how == "dish":
			what = dish
		elif how == "garment":
			var spare: Array = sim.state.wardrobe.items
			if spare.is_empty():
				continue
			what = str(spare[0].get("uid", 0))
			Wardrobe.take_off(sim, int(what))  # What is worn and let go over its wearer stays on, without a word.
		if at.call() == Vector2.INF:
			check(false, "%s can be seen" % over)
			return
		main.hud.hush()
		if not main.hands.take_out(how, what):
			check(false, "%s comes out of the satchel" % what)
			continue
		var above := 0.6 if how in Hands.SMALL else 1.0
		for i in 12:
			main.hands.finger = at.call() + Vector2(0, Hands.ABOVE * above)
			await wait(0.1)
		if main.hud.satchel_has(main.hands.finger):  # Then it only goes back in.
			main.hands.lay_down()
			continue
		var was := _all_that_may_change()
		main.hands.let_go()
		var said := ""
		var changed := false
		var opened := false
		for i in 8:
			await wait(0.15)
			said = said if said != "" else main.hud.toast_text()
			changed = changed or _all_that_may_change() != was
			opened = opened or main.hud.is_open() or main.hud.cloth.open or main.walker.is_walking()  # Clothes over a tub: they walk to it first.
		if OS.has_environment("SAY"):
			print("SAY\t%s %s\t%s\t%s%s\t%s" % [how, each[1], over, "changed " if changed else "", "opened" if opened else "", said.replace("\n", " / ")])
		check(said != "" or changed or opened, "%s %s let go over %s: something happens or is said" % [how, what, over])
		if JSON.stringify(sim.state.home) != kept:
			sim.state.home = JSON.parse_string(kept)
			main.home.refresh()
