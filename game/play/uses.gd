class_name Uses
extends Node
## What each thing in the garden does when it is touched. If it looks usable, it is used here.

const DRINKING := 14.0  ## Seconds small animals stay round a bowl that has just been splashed in.

var game: Node
var _rung := -99.0
var _hums := 0  ## Goes up with each touch on the humming shell, so that a second one begins again.
var _answers := 0
var _knocks := 0
var _dips := 0
var _knew := -99.0
var _waves := 0


func _init(main: Node) -> void:
	game = main


## Returns whether the touch did something. If not, the thing only has something to say.
func touch(thing: Dictionary, at: Vector2) -> bool:
	if game.together.use(thing):
		return true
	if game.cooking.is_on(thing):
		return game.cooking.hurry()
	if game.pastimes.use(thing):
		return true
	if Sites.is_site(thing.id):
		game.sites.touch(thing)
		return true
	match Hanging.of(thing.id):
		"washing_line", "short_washing_line", "long_washing_line":
			if not game.stories.hang(thing):
				game.dressing.touch_line(thing, at)
		"sewing_basket": game.dressing.touch_basket(thing)
		"fire_ring":
			if not game.furniture.sets.craft.fires.touch(thing):  # Pots that are done come out first.
				game.cooking.touch_fire(thing)
		"lantern", "door_lamp": _lantern(thing)
		"water_bowl", "small_pond": _splash(thing)
		"table", "long_table": _table(thing, at)
		"bench", "short_bench", "long_bench", "tarp_shelter", "flat_stone", "little_boat", "low_wall": sit(thing)
		"arbour": game.furniture.sets.rest.ride(thing)
		"hut", "cottage": game.stories.go_in(thing)
		"shell_chime": game.stories.chime(thing)
		"perch_post": game.stories.whistle(thing)
		"deep_bell": _bell(thing)
		"humming_shell": _humming(thing)
		"first_cup": _first_cup(thing)
		"tin_bath": _tin_bath(thing)
		"big_teapot": _big_teapot(thing)
		"keepsake_shelf", "low_shelf", "tall_shelf", "wide_shelf", "one_wall_shelf", "three_wall_shelf": _shelf(thing)
		Cups.DRESSER: game.cups.open_page()
		Bond.SHELL: game.bond.take(thing)
		"burrow_box": return _burrow(thing)
		"hammock": game._lie_down(thing)
		"pot": return _pot(thing)
		"feast_table":
			sit(thing)
			game.together.tell_builders(thing)
		"lantern_string":
			_lantern(thing)
			game.together.tell_builders(thing)
		"small_lantern_string":
			_lantern(thing)
			game.together.tell_builders(thing)
		"sandcastle", "driftwood_arch", "small_sandcastle", "small_driftwood_arch", "small_feast_table": game.together.tell_builders(thing)
		Visits.HALF: game.together.neighbours.touch_shell()
		Friends.PARCEL: game.together.open_parcel(thing)
		_: return game.furniture.touch(thing, at) or game.content.is_planter(thing.id) and _pot(thing)
	return true


func _lantern(lantern: Dictionary) -> void:
	game.sound.effect("lamp_on" if game.sim.switch(lantern) else "lamp_off", 1.0, 0.9)
	game.buzz(0.15)
	game.home.refresh()


## The crab knows this one. It answers, not always at once, and everybody small looks up.
func _bell(bell: Dictionary) -> void:
	game.sound.effect("bell", 0.55, 0.9)
	game.sound.effect("note", 0.375, 0.4)
	game.home.pop(int(bell.uid), 0.07, false)
	game.buzz(0.3)
	var here: int = game.homes
	if game.time() - _rung < 9.0:
		return
	_rung = game.time()
	await get_tree().create_timer(1.6).timeout
	if here != game.homes or game.mode != game.Mode.HOME or game.hud.is_open():
		return
	game.crab.happy = 3.0
	game.sound.effect("crab", 0.5, 0.9)
	game.sound.effect("pad", 0.375, 0.6)
	var lines: Array = game.words.chamber.home
	game.hud.say((lines[_answers % lines.size()] as String) % game.sentence_name(), 4.5)
	_answers += 1


## It hums a few notes for each room of the tall shell that has been found, and leans with each of them, for whoever can't hear it.
func _humming(shell: Dictionary) -> void:
	_hums += 1
	var mine := _hums
	var uid := int(shell.uid)
	var here: int = game.homes
	var heard := ShellRooms.heard(game.sim)
	var told: int = int(shell.get("heard", 0))
	game.sound.play("tap")
	for id: String in heard:
		for semitones: int in ShellRooms.HUMS[id]:
			if mine != _hums or here != game.homes or not game.home.things.has(uid):
				return
			game.sound.effect("note", pow(2.0, (semitones - 12) / 12.0), 0.3)
			game.home.pop(uid, 0.05, false)
			await get_tree().create_timer(0.32).timeout
		await get_tree().create_timer(0.3).timeout
	if mine != _hums or here != game.homes or heard.size() <= told or game.mode != game.Mode.HOME or game.hud.is_open():
		return
	shell.heard = heard.size()
	game.sim.dirty = true
	game.hud.say(game.words.tall_shell.first if told == 0 else game.words.tall_shell.more, 4.5)


## The crab knows it at once, and says so with the claw that can be seen from here.
func _first_cup(cup: Dictionary) -> void:
	game.sound.effect("cup", 1.1, 0.7)
	game.home.pop(int(cup.uid), 0.05, false)
	game.buzz(0.15)
	if game.time() - _knew < 6.0 or game.crab_is_moving():
		return
	_knew = game.time()
	var here: int = game.homes
	await get_tree().create_timer(0.5).timeout
	if here != game.homes or game.mode != game.Mode.HOME or game.hud.is_open():
		return
	var crab: CrabModel = game.crab
	crab.happy = 3.0
	crab.tap_side = 1
	var wave := create_tween().set_trans(Tween.TRANS_SINE)
	wave.tween_property(crab, "tap_claw", 1.0, 0.8)
	for i in 2:
		wave.tween_property(crab, "tap_claw", 0.88, 0.3)
		wave.tween_property(crab, "tap_claw", 1.0, 0.3)
	wave.tween_property(crab, "tap_claw", 0.0, 0.8)
	game.sound.effect("crab_yes", 1.0, 0.6)
	var lines: Array = game.words.cupboard.home
	game.hud.say((lines[_waves % lines.size()] as String) % game.sentence_name(), 4.5)
	_waves += 1


## A hand in the water, and whoever is small or has wings takes it for an invitation.
func _tin_bath(bath: Dictionary) -> void:
	_splash(bath)
	var here: int = game.homes
	await get_tree().create_timer(1.8).timeout
	if here != game.homes or game.mode != game.Mode.HOME or not game.home.things.has(int(bath.uid)):
		return
	game.furniture.sets.garden.birds_to(bath)
	if game.hud.is_open() or _dips > 2:
		return
	game.hud.say(game.words.bath.home[_dips], 4.5)
	_dips += 1


## A knock on the side, and whoever is in there looks up.
func _big_teapot(pot: Dictionary) -> void:
	game.sound.effect("place_clay", 1.35, 0.6)
	game.home.pop(int(pot.uid), 0.06, false)
	game.buzz(0.15)
	var taken: bool = game.crabs.at_home != null and game.crabs.at_home.is_taken(int(pot.uid))
	var lines: Array = game.words.hut.home_taken if taken else game.words.hut.home
	if taken:
		game.sound.effect("scuttle", 1.2, 0.5)
	game.hud.say(lines[_knocks % lines.size()], 4.5)
	_knocks += 1


## An empty pot wants a seed. One with a plant in it is touched as a plant, so it never gets here.
## Whether a pot or a bed still has room for something to grow.
func has_soil(pot: Dictionary) -> bool:
	return game.content.is_planter(pot.id) and GardenBed.has_room(game.sim, pot)


## Whether the satchel has a seed, or a plant that was dug up. With a pot or a bed, one that would grow in it.
func has_to_plant(pot := {}) -> bool:
	var bag: Dictionary = game.sim.state.bag
	if not pot.is_empty():
		var beds := UnderGlass.beds(game.sim, pot)
		var ids: Array = bag.seeds.keys().filter(func(id: String) -> bool: return int(bag.seeds[id]) > 0) + bag.get("potted", []).map(func(p: Dictionary) -> String: return p.id)
		return ids.any(func(id: String) -> bool: return game.content.plants.has(id) and beds.any(func(t: Vector2i) -> bool: return game.sim.can_plant(t, -1, id)))
	return not bag.get("potted", []).is_empty() or bag.seeds.values().any(func(n: Variant) -> bool: return int(n) > 0)


func _pot(pot: Dictionary) -> bool:
	if not has_soil(pot) or not has_to_plant(pot):
		return false
	game.satchel.open_to_plant(int(pot.uid))
	game.hud.say(game.words.home.pot, 4.0)
	return true


# --- Sitting ----------------------------------------------------------------------------------------------------------


## The tiles of a rug or a flat stone that nothing stands on, nearest `near` first.
func _free_cells(item: Dictionary, near: Vector2i) -> Array:
	if item.is_empty():
		return []
	var taken: Dictionary = game.together.company.tiles()
	var free: Array = game.here_sim().cells(item.id, Sim.tile_of(item), int(item.turn)).filter(func(t: Vector2i) -> bool: return game.open_at_home(t) and not taken.has(t))
	free.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - near).length_squared() < (b - near).length_squared())
	return free


## Whether it is sat on a tile at a time, like a rug.
func _by_tile(id: String) -> bool:
	return id == "flat_stone" or game.content.is_ground(id)


func can_sit(item: Dictionary) -> bool:
	return not (_free_cells(item, game.walker.tile) if _by_tile(item.id) else game.together.free_seat(item, true)).is_empty()


## Goes to a seat, sits, then does `then`. On a rug it is the tile `on`, or the nearest free one.
func sit(item: Dictionary, then := Callable(), on: Variant = null) -> void:
	if not _by_tile(item.id):
		game._use(item, then)
		return
	var free := _free_cells(item, on if on != null else game.walker.tile)
	if free.is_empty():
		if game.together.party:
			game.together.say_taken()
		return
	var tile: Vector2i = free[0]
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if tile not in _free_cells(game.here_sim().by_uid(int(item.uid)), tile):  # It has been moved, or somebody was quicker.
			return
		var seat: Array = ObjectModels.SEATS["rug:sit"] if Sizes.kind(item.id) == "rug" else ObjectModels.seat(item.id)
		# Facing out, away from the shell, unless they came in on the other side.
		game.walker.take_seat(Transform3D(Basis(Vector3.UP, seat[1]), game.here_home().tile_middle(tile) + seat[0]), seat[2])
		game.together.sat_on(item)
		game.here_home().pop(int(item.uid), 0.03, false)
		if then.is_valid():
			then.call())


## Down on the grass or the sand, right where they are, facing `yaw`.
func sit_here(yaw: float, then := Callable()) -> void:
	game.walker.take_seat(Transform3D(Basis(Vector3.UP, yaw), game.person.position + ObjectModels.SEATS["rug:sit"][0]), "floor")
	if then.is_valid():
		then.call()


# --- Water ------------------------------------------------------------------------------------------------------------


func _splash(bowl: Dictionary) -> void:
	game.walker.go(game.sim.cells(bowl.id, Sim.tile_of(bowl), int(bowl.turn)), true, func() -> void:
		if not game.home.things.has(int(bowl.uid)):
			return
		game.person.action = "splash"
		game.sound.play("water")
		game.drip(game.home.things[int(bowl.uid)].global_position + Vector3(0, 0.25, 0))
		game.home.pop(int(bowl.uid), 0.08, false)
		game.home.call_to_drink(Sim.tile_of(bowl), DRINKING)
		await get_tree().create_timer(1.1).timeout
		if game.person.action == "splash":
			game.person.action = "")


# --- The shelf and the burrow -----------------------------------------------------------------------------------------


func _shelf(shelf: Dictionary) -> void:
	game.furniture.sets.show.go_to(shelf, func() -> void:
		if not holds_any(shelf) and game.sim.state.bag.keepsakes.is_empty() and Plates.at_tray(game.sim).is_empty() and Shelf.pots_in_satchel(game.sim).is_empty():
			game.stories.say("shelf", 4.0)
		else:
			game.shelf.open(shelf))


# --- What lies on a table or a shelf ----------------------------------------------------------------------------------


## Whether a touch is for something that lies on a thing, and not for the thing.
func is_on_it(thing: Dictionary, at: Vector2) -> bool:
	return game.shelf.place_at(thing, at, ShelfView.FAR_REACH, true) >= 0 or game.furniture.is_on_it(thing, at)


func holds_any(thing: Dictionary) -> bool:
	return range(Shelf.places(thing).size()).any(func(i: int) -> bool: return not Shelf.at(thing, i).is_empty())


## The last of what is there goes back into the satchel.
func take_off(thing: Dictionary) -> void:
	for i in range(Shelf.places(thing).size() - 1, -1, -1):
		if not Shelf.at(thing, i).is_empty():
			game.shelf.take(thing, i)
			return


## A finger rests right on something that lies on a table: that comes into the hand, and the table stays. A shelf or a
## cabinet always comes along whole, however full it is. Its finds are taken by touch, from close by.
func pick_up(thing: Dictionary, at: Vector2) -> bool:
	if thing.get("id") not in Shelf.TABLES:
		return false
	var got := Shelf.take_at(game.sim, thing, game.shelf.place_at(thing, at, ShelfView.HOLD_REACH, true))
	if got.is_empty():
		return false
	game.home.refresh()
	return game.hands.take_out(got.kind, got.id)


## A find or a dish was let go over it. Returns whether that was all there is to say about it.
func given(thing: Dictionary, how: String, id: String) -> bool:
	if how not in ["keepsake", "dish"]:
		return false
	var why := ""
	if thing.get("id") in Shelf.CHOSEN and (thing.id in Shelf.TABLES or how == "keepsake"):
		if lay(thing, how, id):
			return true
		why = game.words.home.table_full if thing.id in Shelf.TABLES else game.words.home.shelf_full
	elif thing.get("id") == Cups.DRESSER and how == "keepsake":
		why = game.words.cups.not_here
	else:
		return false
	game.hud.say(why, 5.0)
	game.hud.bump()  # Back into the satchel it goes.
	return true


## Whether something let go over this would stay there now.
func takes(thing: Dictionary, how: String, id: String) -> bool:
	if thing.get("id") in Shelf.CHOSEN:
		return Shelf.first_free(thing, how) >= 0
	return game.furniture.takes(thing, how, id)


## What to say when something small was let go over what has no use for it: the two nearest things at home that would have
## it, and the crab, who would always, except from inside a room, where its face can't be reached.
func not_there(how: String, id: String, at: Vector2) -> String:
	var said: Dictionary = game.words.home
	var others: Array = game.sim.state.home.items.filter(func(item: Dictionary) -> bool: return _is_seen(item) and takes(item, how, id))
	var gap := func(item: Dictionary) -> float: return game.screen_gap(game.home.things[int(item.uid)].global_position, at)
	others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return gap.call(a) < gap.call(b))
	var where: Array[String] = []
	for item: Dictionary in others:
		var called := "the " + (game.content.name_of(item.id) as String).to_lower()
		if called not in where and where.size() < 2:
			where.append(called)
	if not game.rooms.on():
		where.append((said.the_face as String).format({"crab": game.crab_name()}))
	if where.is_empty():
		return said.not_in_here_dish if how == "dish" else said.not_in_here
	return (said.not_there_dish if how == "dish" else said.not_there).format({"where": Content.listed(where, "or")})


func _burrow(_box: Dictionary) -> bool:
	if game.sim.creature_step("penguin") == "":
		return false
	game.stories.say("burrow_night" if game.light_now() in ["dusk", "night"] else "burrow_day", 4.0)
	game.sound.effect("chirp", 0.5, 1.0)
	return true


# --- The table --------------------------------------------------------------------------------------------------------


## A dish on it can be eaten or taken off. Anything else is seen from close by, with what could go beside it.
func _table(table: Dictionary, at: Vector2) -> void:
	if on_clay(table, at):
		return
	var on: Dictionary = Shelf.at(table, 0)
	if on.get("kind") == "dish" and game.shelf.place_at(table, at, ShelfView.FAR_REACH, true) == 0:
		var then := func(eats: bool) -> void:
			game.walker.go([Sim.tile_of(table)] as Array[Vector2i], true, func() -> void:
				if game.sim.by_uid(int(table.uid)).is_empty() or on != Shelf.at(table, 0) or eats and game.cooking.mouth_full():
					return
				game.shelf.take(table, 0)
				if eats:
					game.cooking.eat(on.id))
		game.arrange.ask(table, [["eat", then.bind(true)], ["take", then.bind(false)], ["add", _look_at_table.bind(table)]])
		return
	_look_at_table(table)


## A cup, a jug, a jar or a teapot that stands on a table does what it is for, and what else can be done lies beside it.
func on_clay(table: Dictionary, at: Vector2) -> bool:
	var place: int = game.shelf.place_at(table, at, ShelfView.FAR_REACH, true)
	var thing := ClayThings.on_table(table, place)
	if thing.is_empty() or not game.furniture.sets.craft.clay.touch_on(table, place):
		return false
	var take := func() -> void:
		game.walker.go([Sim.tile_of(table)] as Array[Vector2i], true, func() -> void:
			if not game.sim.by_uid(int(table.uid)).is_empty() and is_same(ClayThings.on_table(table, place), thing):
				game.shelf.take(table, place))
	game.arrange.ask(table, [["take", take], ["add", _look_at_table.bind(table)]])
	return true


func _look_at_table(table: Dictionary) -> void:
	game.walker.go([Sim.tile_of(table)] as Array[Vector2i], true, func() -> void:
		if game.sim.by_uid(int(table.uid)).is_empty():
			return
		var bag: Dictionary = game.sim.state.bag
		if holds_any(table) or not Shelf.pots_in_satchel(game.sim).is_empty() or not bag.keepsakes.is_empty() or not Plates.at_tray(game.sim).is_empty() or not game.sim.state.kitchen.dishes.is_empty() or bag.gifts.values().any(func(n: Variant) -> bool: return int(n) > 0):
			game.shelf.open(table)
		else:
			game.hud.say(game.words.home.table, 3.6))


## Puts one thing on a table, a shelf or a cabinet, in the first place that is free. Returns whether it is there now.
func lay(on: Dictionary, kind: String, id: String) -> bool:
	if on.is_empty() or not Shelf.set_at(game.sim, on, Shelf.first_free(on, kind), kind, id):
		return false
	game.home.refresh()
	game.hands.thud(on.id, 0.7)
	if kind == "keepsake":
		_say_how()
	return true


## The first few times, how to have it back.
func _say_how() -> void:
	for time: String in ["laid", "laid_again"]:
		if not game.sim.seen(time):
			game.sim.mark_seen(time)
			game.hud.say(game.words.home.take_back, 4.0)
			return


## The table nearest to a point on the screen that has room for one of these, or nothing. Not one on a floor that is out of sight.
func table_at(at: Vector2, how: String) -> Dictionary:
	var best := {}
	var near := 44.0
	for item: Dictionary in game.sim.state.home.items:
		if item.id in Shelf.TABLES and Shelf.first_free(item, how) >= 0 and _is_seen(item):
			var gap: float = game.screen_gap(game.home.things[int(item.uid)].global_transform * ObjectModels.plate(item.id), at)
			if gap < near:
				near = gap
				best = item
	return best


func _is_seen(item: Dictionary) -> bool:
	return game.home.things.has(int(item.uid)) and game.home.things[int(item.uid)].visible
