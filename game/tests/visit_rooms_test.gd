extends "res://tests/together_test.gd"
## People going in and out of a cottage during a visit, each on their own phone, and everything done there. After every
## step the host's home is looked over: the garden is the garden, the room is the room, nothing is doubled or lost, what is
## saved is the same, and nobody else's home has changed.
##   godot --headless --path game --fixed-fps 160 -s res://tests/visit_rooms_test.gd
## Takes the same extras as together_test.gd. ONLY=soak SEED=5 STEPS=60 plays at random for longer.
## In five parts, because one of all would take longer than a test may.
## Also run with: HALF=2
## Also run with: HALF=3
## Also run with: HALF=4
## Also run with: HALF=5

const ROOM := Rect2i(28, 0, 6, 5)
const GINGER := 12

var old := {}  ## Whose game is from before anybody could go indoors on a visit.
var house := 0  ## The uid of Ann's cottage.
var n := 0  ## The number of its room.
var bench := 0
var lamp := 0
var plant := 0
var garden_lamp := 0
var garden_plant := 0
var things := 0  ## How many things Ann has, wherever they are.
var at_home := {}  ## Each guest's own home, as it was when they set out.
var step_name := ""
var _checked := 0


## Carries word to an older game, too. It has never heard of rooms, so it can't tell what is said about them.
class Filter extends "res://tests/together_test.gd".Wire:
	var old := {}

	func carry(from: String, to: String, text: String, sure: bool) -> void:
		if old.has(to) or old.has(from):
			var said: Variant = JSON.parse_string(text) if text.begins_with("{") else null
			var m: Dictionary = said if said is Dictionary else {}
			if m.get("k") == "x" and m.x == "inside":
				m.x = "never_heard_of"
				m.w = {}
			elif m.get("k") == "x" and m.x == "down":
				m.w.erase("in")
			text = JSON.stringify(m) if said is Dictionary else text
		super.carry(from, to, text, sure)


func _init() -> void:
	wire = Filter.new()


func _initialize() -> void:
	(wire as Filter).old = old
	await set_up(["ann", "ben", "cat"])
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	furnish()
	await gather(["ben", "cat"])
	for who: String in ["ben", "cat"]:
		at_home[who] = own_home(who)
	things = count_things()
	await sound("to begin with")
	var all := [host_in, arrange, together_in, arrive_while_in, bring_down, old_guest, beside, upstairs, hand_in_hand, parted, soak]
	if not OS.has_environment("ONLY"):
		all = {"2": [arrive_while_in, old_guest, beside, upstairs], "3": [bring_down], "4": [soak], "5": [hand_in_hand, parted]}.get(OS.get_environment("HALF"), [host_in, arrange, together_in])
	await play(all)
	print("the home was looked over %d times" % _checked)
	finish("Rooms on a visit test")


## A cottage in Ann's garden with a bench, a lantern and a plant in a pot inside, and a lantern and a plant outside.
func furnish() -> void:
	var main: Node = phones.ann.main
	var sim: Sim = main.sim
	for item: Dictionary in sim.state.home.items.duplicate():
		if not Groundwork.is_drawn(item):
			sim.put_away(item)
	sim.state.home.plants = []
	var now: float = main.clock.now()
	house = int(_stand("cottage", Vector2i(1, 1)).uid)
	garden_lamp = int(_stand("lantern", Vector2i(5, 4)).uid)
	n = Rooms.number_of(sim, sim.by_uid(house))
	garden_plant = int(_thirsty("pigface", Vector2i(4, 5)).uid)
	Rooms.enter(sim, n)
	for item: Dictionary in sim.state.home.items.duplicate():  # The bed-roll that comes with it.
		sim.put_away(item)
	bench = int(_stand("bench", ROOM.position).uid)
	lamp = int(_stand("lantern", Vector2i(31, 0)).uid)
	_stand("pot", Vector2i(32, 1))
	plant = int(_thirsty("pigface", Vector2i(32, 1)).uid)
	Rooms.leave(sim)
	for who: String in ["ben", "cat"]:
		phones[who].sim.state.bag.gifts["ginger"] = GINGER / 2
	phones.ann.sim.state.bag.gifts["ginger"] = 0
	for who: String in phones:
		phones[who].sim.mark_seen("told:walls")
	main.home.refresh()
	sim.tick(now)


func _stand(id: String, tile: Vector2i) -> Dictionary:
	var sim: Sim = phones.ann.sim
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	var item := sim.place_stored(id, tile, 0, phones.ann.main.clock.now())
	if item.is_empty() and not Rooms.is_inside(sim):
		var free: Variant = Friends.room_for(sim, id, tile)
		if free != null:
			item = sim.place_stored(id, free, 0, phones.ann.main.clock.now())
	check(not item.is_empty(), "there is room for a %s at %s" % [id, tile])
	return item


func _thirsty(id: String, tile: Vector2i) -> Dictionary:
	var sim: Sim = phones.ann.sim
	sim.state.bag.seeds[id] = 1
	if not sim.can_plant(tile):
		for t: Vector2i in sim.tiles_of(sim.terrace_of(tile)):
			if sim.can_plant(t) and t.y > 3:
				tile = t
	var out := sim.plant_seed(id, tile, phones.ann.main.clock.now())
	check(not out.is_empty(), "a plant can stand at %s" % tile)
	return out


# --- Looking the home over ----------------------------------------------------------------------------------------


func count_things() -> int:
	var sim: Sim = phones.ann.sim
	return (Rooms.items(sim) + sim.state.bag.stored_items).filter(func(i: Dictionary) -> bool: return i.id not in [Friends.PARCEL, GuestBook.BOOK]).size()


## Ginger in every satchel and in Ann's parcels. What is on its way is nowhere, so there may be less for a moment, and never more.
func count_ginger() -> int:
	var out := 0
	for who: String in phones:
		out += int(phones[who].sim.state.bag.gifts.get("ginger", 0))
	for item: Dictionary in Rooms.items(phones.ann.sim) + phones.ann.sim.state.bag.stored_items:
		if item.id == Friends.PARCEL:
			for line: Dictionary in Presents.lines(item.get("gift")):
				out += Presents.many(line) if line.id == "ginger" else 0
	return out


func own_home(who: String) -> String:
	return JSON.stringify([phones[who].sim.state.home, phones[who].sim.state.get("rooms", {})])


func bad(what: String) -> void:
	check(false, "after \"%s\": %s" % [step_name, what])


## Everything that must be true of all three homes at any moment.
func sound(after_what: String) -> void:
	step_name = after_what
	_checked += 1
	await process_frame
	var main: Node = phones.ann.main
	var sim: Sim = main.sim
	var whole := Rooms.whole(sim)
	if "terrace_1" not in whole.home.terraces:
		bad("Ann's garden is not a garden: %s" % [whole.home.terraces])
		return
	if sim.outdoors.is_empty() == main.rooms.on():
		bad("Ann is %s, and her rules say otherwise" % ("indoors" if main.rooms.on() else "outside"))
	if (main.home is Room) != main.rooms.on():
		bad("the home Ann sees is not where she is")
	var seen := {}
	for part: String in ["items", "plants"]:
		for thing: Dictionary in whole.home[part]:
			_once(seen, thing, "the garden")
			if Content.ROOM_RECTS.values().any(func(r: Rect2i) -> bool: return r.has_point(Sim.tile_of(thing))):
				bad("a %s from a room stands in the garden at %s" % [thing.id, thing.tile])
		for key: String in whole.rooms:
			for thing: Dictionary in whole.rooms[key][part]:
				_once(seen, thing, "room " + key)
				if not Content.ROOM_RECTS[whole.rooms[key].terraces[0]].has_point(Sim.tile_of(thing)):
					bad("a %s from the garden stands in room %s at %s" % [thing.id, key, thing.tile])
	if not whole.home.items.any(func(i: Dictionary) -> bool: return int(i.uid) == house and int(i.get("room", 0)) == n) \
			and not sim.state.bag.stored_items.any(func(i: Dictionary) -> bool: return int(i.get("room", 0)) == n):
		bad("the cottage is gone")
	if int(whole.home.next_uid) <= seen.keys().max():
		bad("the next number, %d, is one that is taken" % int(whole.home.next_uid))
	if count_things() != things:
		bad("Ann had %d things and has %d" % [things, count_things()])
		things = count_things()
	if count_ginger() > GINGER:
		bad("there is more ginger than there was: %d" % count_ginger())
	if main.mode != main.Mode.LOADING and main.process_mode != Node.PROCESS_MODE_DISABLED:
		main.save()
	elif main.process_mode == Node.PROCESS_MODE_DISABLED:
		pass  # Saved as it went to sleep.
	var kept := SaveFile.new(phones.ann.path).read()
	var now := SaveFile.decode(SaveFile.encode(whole))
	for part: String in ["home", "rooms", "bag"]:
		if JSON.stringify(kept.get(part)) != JSON.stringify(now.get(part)):
			bad("what is saved of her %s is something else" % part)
	for who: String in ["ben", "cat"]:
		_look_over_guest(who)


func _once(seen: Dictionary, thing: Dictionary, where: String) -> void:
	if seen.has(int(thing.uid)):
		bad("number %d is a %s in %s and also %s" % [int(thing.uid), thing.id, where, seen[int(thing.uid)]])
	seen[int(thing.uid)] = "a %s in %s" % [thing.id, where]


func _look_over_guest(who: String) -> void:
	var p: Phone = phones[who]
	if not p.sim.outdoors.is_empty():
		bad(who + "'s own rules think they are in a room")
	if own_home(who) != at_home[who] and away(who).on():
		bad(who + "'s own home has changed")
		at_home[who] = own_home(who)
	var kept := SaveFile.new(p.path).read()
	if "terrace_1" not in kept.home.terraces or kept.crab.name != "Secret " + who:
		bad(who + "'s saved home is not theirs")
	if not away(who).on():
		at_home[who] = own_home(who)  # Time goes on there while they are in it.
		return
	var there := away(who).sim
	if (away(who).room_number() > 0) == there.outdoors.is_empty():
		bad(who + " is in one place and their copy in another")
	if "terrace_1" not in Rooms.garden(there).terraces:
		bad(who + "'s copy of the garden is not a garden")
	if not away(who).garden or away(who).garden is Room or (away(who).home is Room) != (away(who).room_number() > 0):
		bad(who + " sees the wrong place")
	for thing: Dictionary in Rooms.garden(there).items + Rooms.garden(there).plants:
		if ROOM.has_point(Sim.tile_of(thing)):
			bad("a %s from the room stands in the garden as %s sees it" % [thing.id, who])


func _list(home: Dictionary) -> Dictionary:
	var out := {}
	for thing: Dictionary in home.items + home.plants:
		out[int(thing.uid)] = [thing.id, Sim.tile_of(thing), int(thing.get("turn", 0)), int(thing.get("stage", -1)), thing.get("on")]
	return out


## A room as a guest's phone has it.
func room_at(who: String) -> Dictionary:
	if away(who).room_number() == n:
		return away(who).sim.state.home
	return away(who).rooms[n].home if away(who).rooms.has(n) else {"items": [], "plants": []}


## Every guest sees the garden and the room as Ann has them.
func alike(what: String) -> void:
	var sim: Sim = phones.ann.sim
	var guests := ["ben", "cat"].filter(func(who: String) -> bool: return is_there(who))
	await until(func() -> bool: return guests.all(func(who: String) -> bool: return _list(Rooms.garden(away(who).sim)) == _list(Rooms.garden(sim))), what + ": the garden is the same on every phone")
	await until(func() -> bool: return guests.all(func(who: String) -> bool: return old.has(who) or _list(room_at(who)) == _list(sim.state.rooms[str(n)])), what + ": and so is the room")


# --- Getting about ------------------------------------------------------------------------------------------------


func together(who: String) -> Together:
	return phones[who].main.together


func is_there(who: String) -> bool:
	return away(who).on() and together(who).party != null and phones[who].main.mode == phones[who].main.Mode.VISITING and company("ann").people.has(who)


func is_in(who: String) -> bool:
	return phones[who].main.rooms.on() if who == "ann" else away(who).on() and away(who).room_number() > 0


func settled(who: String) -> bool:
	var main: Node = phones[who].main
	return main.mode in [main.Mode.HOME, main.Mode.VISITING] and main._page <= 0.05 and not main.walker.is_walking()


func go_in(who: String) -> void:
	await tap_thing(who, house)
	await until(func() -> bool: return is_in(who) and settled(who), who + " is through the door of the cottage", 30.0)
	await wait(0.6)


func go_out(who: String) -> void:
	var main: Node = phones[who].main
	await calm(who)
	main.view.recentre()
	await wait(0.6)
	for go in 6:  # One of the animals may be sitting in front of it.
		for point: Vector3 in main.here_home().door_points() if main.here_home() is Room else []:
			var at := on_screen(who, main.here_home().to_global(point))
			if Rect2(20, 120, 350, 590).has_point(at) and company(who).at(at) == "":
				await tap_at(who, at)
				break
		await wait(3.0)
		if not is_in(who):
			break
	await until(func() -> bool: return not is_in(who) and settled(who), who + " is outside again", 30.0)
	await wait(0.6)


## Touches a thing in the room, from wherever nobody is in the way.
func tap_inside(who: String, uid: int) -> void:
	await calm(who)
	var main: Node = phones[who].main
	var id: String = main.here_sim().by_uid(uid).get("id", "")
	for i in 14:
		for point: Vector3 in ObjectModels.touch_points(id) + [Vector3(0, 0.15, 0), Vector3(0, 0.3, 0), Vector3(0, 0.5, 0)]:
			var at := on_screen(who, main.here_home().things[uid].global_transform * point) if main.here_home().things.has(uid) else Vector2.ZERO
			if Rect2(20, 120, 350, 590).has_point(at) and int(main.hands.thing_at(at).get("uid", -1)) == uid and company(who).at(at) == "" \
					and main.screen_gap(main.person.global_position + Vector3(0, 0.9, 0), at) > 26.0 and not main.together.button_has(at) and not main.hud.satchel_has(at):
				await tap_at(who, at)
				return
		main.view.turn += 0.45
		await wait(0.5)
	check(false, "%s can touch the %s in the room" % [who, id])


func walk_inside(who: String, tile: Vector2i) -> void:
	var main: Node = phones[who].main
	await calm(who)
	for i in 14:
		var at := ground(who, tile)
		if Rect2(20, 120, 350, 590).has_point(at) and main.hands.thing_at(at).is_empty() and company(who).at(at) == "" and main.screen_gap(main.person.global_position + Vector3(0, 0.9, 0), at) > 26.0 \
				and not main.together.button_has(at) and not main.hud.satchel_has(at):
			await tap_at(who, at)
			await wait(3.0)
			if main.walker.tile == tile:  # Otherwise it was for one of the animals.
				break
		main.view.turn += 0.45
		await wait(0.5)
	await until(func() -> bool: return main.walker.tile == tile and not main.walker.is_walking(), "%s walks to %s" % [who, tile])


## Whether one person sees another, standing where they say they are.
func sees(who: String, other: String) -> bool:
	if not company(who).people.has(other):
		return false
	var g: Company.Guest = company(who).people[other]
	return not g.down and g.person.is_visible_in_tree() and g.person.global_position.distance_to(phones[who].main.here_home().to_global(phones[other].main.person.position)) < 0.3


func does_not_see(who: String, other: String) -> bool:
	return company(who).people.has(other) and company(who).people[other].down and not company(who).people[other].person.is_visible_in_tree()


## By hand, as a finger does it.
func drag(who: String, uid: int, to: Vector2i) -> void:
	await calm(who)
	var main: Node = phones[who].main
	main.view.recentre()
	await wait(0.6)
	var from := on_screen(who, main.home.things[uid].global_position + Vector3(0, 0.3, 0))
	touch(who, from, true)
	await until(func() -> bool: return main.hands.busy(), "holding it lifts it", 6.0)
	var last := from
	for i in 16:
		var next := from.lerp(ground(who, to) + Vector2(0, 60), minf((i + 1) / 12.0, 1.0))
		slide(who, last, next)
		last = next
		await wait(0.05)
	touch(who, last, false)
	await wait(0.8)


func refresh_ann() -> void:
	phones.ann.main.home.refresh()


## Everybody comes again, whoever is still there or not.
func again() -> void:
	wire.cut.clear()
	wire.asleep.clear()
	for who: String in ["ben", "cat"]:
		await until(func() -> bool: return is_there(who) or not away(who).on() and settled(who), who + " is somewhere", 60.0)
	if not together("ann").hosting():
		await until(func() -> bool: return settled("ann"), "Ann is somewhere")
		together("ann")._host_now()
		await until(func() -> bool: return together("ann").hosting(), "Ann's home is open")
		together("ann").door.share()
	phones.ann.main.hud.close()
	for who: String in ["ben", "cat"]:
		if not is_there(who):
			phones[who].main.hud.close()
			together(who).visit(together("ann").door.code)
			await until(func() -> bool: return is_there(who), who + " is at Ann's again", 50.0)
	await until(func() -> bool: return ["ann", "ben", "cat"].all(func(w: String) -> bool: return company(w).people.size() == 2), "everybody has everybody", 40.0)
	await wait(1.0)


## Everybody out in the garden, as each part begins.
func all_out() -> void:
	await again()
	for who: String in ["ann", "ben", "cat"]:
		if is_in(who):
			if who == "ann":
				phones.ann.main.rooms.leave()
			else:
				away(who).indoors.leave()
			await until(func() -> bool: return not is_in(who) and settled(who), who + " comes out")
	await sound("everybody is outside")


func ginger_is_all_there() -> void:
	await until(func() -> bool: return count_ginger() == GINGER, "all the ginger is somewhere: %d of %d" % [count_ginger(), GINGER])


# --- What happens -------------------------------------------------------------------------------------------------


func host_in() -> void:
	await all_out()
	var before := _list(Rooms.garden(phones.ann.sim))
	await go_in("ann")
	await sound("Ann goes in")
	check(int(phones.ann.main.rooms.number()) == n, "it is her own room")
	await until(func() -> bool: return ["ben", "cat"].all(func(w: String) -> bool: return does_not_see(w, "ann")), "her friends don't see her in the garden any more")
	var said: String = phones.ben.main.hud.toast_text()
	check(said != "" and not said.contains("beach"), "and hear where she has gone: \"%s\"" % said)
	check(["ben", "cat"].all(func(w: String) -> bool: return does_not_see("ann", w)), "nor does she see them through the wall")
	await alike("with Ann indoors")
	check(_list(Rooms.garden(away("ben").sim)) == before, "nothing in the garden has moved for that")
	check(away("ben").room_number() == 0 and away("ben").home.visible, "Ben stays in the garden")
	await wait(3.0)
	check(is_there("ben") and is_there("cat") and is_in("ann"), "it can go on like that")
	var to: Vector2i = phones.ben.main.free_tile_near(Vector2i(2, 5))
	phones.ben.main.walker.go([to] as Array[Vector2i], false)
	await until(func() -> bool: return company("cat").people.ben.walker.tile == phones.ben.main.walker.tile and phones.ben.main.walker.tile == to, "Cat sees Ben walk, with Ann indoors")
	await sound("Ben walks about")
	await picture("ann", "indoors")
	await picture("ben", "ann_is_in")
	await go_out("ann")
	await sound("Ann comes out")
	await until(func() -> bool: return sees("ben", "ann") and sees("cat", "ann"), "they see her again, on the doorstep")
	check(sees("ann", "ben") and sees("ann", "cat"), "and she sees them where they are")
	await alike("with Ann out again")


func arrange() -> void:
	await all_out()
	await go_in("ann")
	var ann: Sim = phones.ann.sim
	var before := _list(Rooms.garden(ann))
	await drag("ann", bench, Vector2i(29, 3))
	check(Sim.tile_of(ann.by_uid(bench)) != ROOM.position, "Ann moves the bench by hand")
	await sound("Ann moves the bench")
	ann.state.bag.stored_items.append({"id": "stool", "from_place": "long_sand", "skin": null} if phones.ann.main.content.objects.has("stool") else {"id": "flat_stone", "from_place": "long_sand", "skin": null})
	things += 1
	var added := {}
	for t: Vector2i in ann.tiles_of("room_cottage"):
		if added.is_empty() and phones.ann.main.open_at_home(t) and t != phones.ann.main.walker.tile:
			added = ann.place_stored(ann.state.bag.stored_items[-1].id, t, 0, phones.ann.main.clock.now())
	check(not added.is_empty(), "and sets something out")
	refresh_ann()
	await sound("Ann sets something out indoors")
	check(ann.can_care(Rooms.garden(ann).plants[0]), "something in the garden wants water")
	await tap_thing("ben", garden_plant)
	await until(func() -> bool: return not ann.can_care(_in_garden(garden_plant)), "Ben waters it while Ann is in")
	await sound("Ben waters a plant outside")
	var on: bool = ann.is_on(_in_garden(garden_lamp))
	await tap_thing("cat", garden_lamp)
	await until(func() -> bool: return ann.is_on(_in_garden(garden_lamp)) != on, "Cat switches the lamp in the garden")
	await sound("Cat switches a lamp outside")
	var parcels: int = Rooms.garden(ann).items.size()
	var in_room: int = ann.state.home.items.size()
	await pull_out("ben", "gift", "ginger")
	await until(func() -> bool: return Rooms.garden(ann).items.size() == parcels + 1, "Ben's present stands in the garden")
	await ginger_is_all_there()
	await sound("Ben leaves a present")
	await wait(4.0)
	check(Rooms.garden(ann).items.size() == parcels + 1 and ann.state.home.items.size() == in_room, "once, and not in the room")
	phones.ann.main.arrange.put_away([ann.by_uid(int(added.uid))])
	await sound("Ann puts it away again")
	await alike("after all that")
	var now := _list(Rooms.garden(ann))
	for uid: int in before:
		check(now.has(uid) and now[uid].slice(0, 2) == before[uid].slice(0, 2), "nothing has moved in the garden: %s" % [before[uid]])
	phones.ann.main.rooms.dress(1)
	await until(func() -> bool: return away("ben").rooms.has(n) and int(room_at("ben").get("style", 0)) == 1, "Ben's phone hears of new walls")
	await go_out("ann")
	await sound("Ann comes out")
	var parcel: Array = ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL)
	check(parcel.size() == 1 and phones.ann.main.home.things.has(int(parcel[0].uid)), "she finds one parcel")
	await tap_thing("ann", int(parcel[0].uid))
	await until(func() -> bool: return button("ann", "Take it") != null, "and opens it")
	await press("ann", "Take it")
	await ginger_is_all_there()
	await sound("Ann takes the present")


func _in_garden(uid: int) -> Dictionary:
	for thing: Dictionary in Rooms.garden(phones.ann.sim).items + Rooms.garden(phones.ann.sim).plants:
		if int(thing.uid) == uid:
			return thing
	return {}


func _in_room(uid: int) -> Dictionary:
	var room: Dictionary = phones.ann.sim.state.rooms[str(n)]
	for thing: Dictionary in room.items + room.plants:
		if int(thing.uid) == uid:
			return thing
	return {}


func together_in() -> void:
	await all_out()
	var ann: Sim = phones.ann.sim
	await go_in("ann")
	await go_in("ben")
	await sound("Ben goes in after Ann")
	await picture("ann", "both_in")
	await picture("ben", "both_in")
	await picture("cat", "left_outside")
	check(away("ben").home is Room, "Ben is in the room")
	await until(func() -> bool: return sees("ann", "ben") and sees("ben", "ann"), "they see each other in there")
	check(does_not_see("cat", "ann") and does_not_see("cat", "ben") and does_not_see("ann", "cat") and does_not_see("ben", "cat"), "and Cat, in the garden, sees neither")
	await picture("ben", "in_the_room")
	await picture("ann", "in_the_room")
	for pair: Array in [["ben", "ann"], ["ann", "ben"]]:
		var main: Node = phones[pair[0]].main
		var to := Vector2i(-1, -1)
		for t: Vector2i in ann.tiles_of("room_cottage"):
			if main.open_at_home(t) and not company(pair[0]).tiles(pair[0]).has(t) and t != main.walker.tile and t != main.here_home().door_tile() and t.y >= 2:
				to = t
		await walk_inside(pair[0], to)
		await until(func() -> bool: return sees(pair[1], pair[0]), "%s sees %s walk" % [pair[1], pair[0]])
		await sound(pair[0] + " walks in the room")
	await tap_inside("ben", bench)
	await until(func() -> bool: return phones.ben.main.person.action == "sit", "Ben sits down on the bench")
	await until(func() -> bool: return company("ann").people.ben.person.action == "sit" and sees("ann", "ben"), "as Ann sees")
	await tap_inside("ann", bench)
	await until(func() -> bool: return phones.ann.main.person.action == "sit" and company("ben").people.ann.person.action == "sit", "and Ann beside him")
	check(phones.ann.main.person.position.distance_to(phones.ben.main.person.position) > 0.5, "not on his knee")
	await picture("ann", "on_the_bench")
	await sound("both sit down")
	await picture("ben", "both_sit")
	phones.ann.main.walker.stop()
	phones.ben.main.walker.stop()
	await wait(1.0)
	var uid := lamp
	for t: Vector2i in ann.tiles_of("room_cottage"):
		if phones.ann.main.open_at_home(t) and not company("ann").tiles("").has(t) and ann.move_thing(ann.by_uid(uid), t, 0):
			break
	refresh_ann()
	await until(func() -> bool: return Sim.tile_of(away("ben").sim.by_uid(uid)) == Sim.tile_of(ann.by_uid(uid)), "Ben sees Ann move the lamp")
	await wait(1.0)
	check(away("ben").home.things.has(uid) and away("ben").home.things[uid].position.distance_to(phones.ann.main.home.things[uid].position) < 0.1, "to where it stands now")
	await sound("Ann moves the lamp in company")
	var on: bool = ann.is_on(ann.by_uid(lamp))
	await tap_inside("ben", lamp)
	await until(func() -> bool: return ann.is_on(ann.by_uid(lamp)) != on, "Ben switches it")
	await until(func() -> bool: return away("ben").sim.is_on(away("ben").sim.by_uid(lamp)) != on, "and sees that it is")
	await sound("Ben switches the lamp in the room")
	check(ann.can_care(_in_room(plant)), "the plant in the pot wants water")
	await _touch_plant("ben")
	await until(func() -> bool: return not ann.can_care(_in_room(plant)), "Ben waters the plant in the pot")
	await sound("Ben waters the plant in the room")
	await go_out("ann")
	await sound("Ann goes out and Ben stays")
	check(is_in("ben"), "Ben stays in the room")
	await until(func() -> bool: return sees("ann", "cat") and does_not_see("ann", "ben") and does_not_see("ben", "ann"), "Ann is with Cat now, and Ben by himself")
	on = ann.is_on(_in_room(lamp))
	await wait(1.0)
	await tap_inside("ben", lamp)
	await until(func() -> bool: return ann.is_on(_in_room(lamp)) != on, "the lamp answers Ben with Ann outside")
	await sound("Ben switches the lamp alone")
	await go_in("cat")
	await until(func() -> bool: return sees("ben", "cat") and sees("cat", "ben") and does_not_see("ann", "cat"), "two guests are in the room without Ann")
	await sound("Cat goes in to Ben")
	var parcels: int = Rooms.garden(ann).items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).size()
	await pull_out("ben", "gift", "ginger")
	await ginger_is_all_there()
	await until(func() -> bool: return Rooms.items(ann).filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).size() == parcels + 1, "a present left in the room stands somewhere, once")
	await sound("Ben leaves a present in the room")
	await go_out("ben")
	await until(func() -> bool: return sees("ann", "ben") and sees("ben", "ann") and does_not_see("ben", "cat"), "Ben comes out to Ann")
	await sound("Ben comes out")
	await go_out("cat")
	await until(func() -> bool: return ["ann", "ben", "cat"].all(func(w: String) -> bool: return ["ann", "ben", "cat"].all(func(o: String) -> bool: return o == w or sees(w, o))), "everybody sees everybody again")
	await alike("at the end")
	await sound("everybody is out again")


func _touch_plant(who: String) -> void:
	await calm(who)
	var main: Node = phones[who].main
	for i in 14:
		for high: float in [0.2, 0.35, 0.5]:
			var at := on_screen(who, main.here_home().things[plant].global_position + Vector3(0, high, 0))
			if Rect2(20, 120, 350, 590).has_point(at) and int(main.hands.thing_at(at).get("uid", -1)) == plant and company(who).at(at) == "":
				await tap_at(who, at)
				return
		main.view.turn += 0.45
		await wait(0.5)
	check(false, who + " can touch the plant in the pot")


## Somebody comes, or is lost and found, while Ann is in the room.
func arrive_while_in() -> void:
	await all_out()
	together("cat").go_home()
	await until(func() -> bool: return not away("cat").on() and settled("cat"), "Cat goes home")
	at_home.cat = own_home("cat")
	await go_in("ann")
	await sound("Ann is in and Cat at home")
	together("cat").visit(together("ann").door.code)
	await until(func() -> bool: return is_there("cat"), "Cat comes while Ann is in her room", 50.0)
	await wait(1.0)
	check(is_in("ann"), "Ann isn't thrown out for it")
	check(away("cat").room_number() == 0 and not away("cat").home is Room, "Cat stands in the garden")
	await until(func() -> bool: return does_not_see("cat", "ann") and sees("cat", "ben") and does_not_see("ann", "cat"), "and sees who is there")
	await alike("Cat has come")
	await sound("Cat comes while Ann is in")
	for who: String in ["ben", "ann"]:
		if who == "ann":
			await go_in("ben")
		await out_of_reach(who, func() -> void: await wait(3.0))
		await sound(who + " was out of reach")
		await until(func() -> bool: return is_there("ben") and is_there("cat"), "both are still there after %s was lost" % who, 40.0)
		check(is_in("ann"), "Ann is still in after %s was lost" % who)
		await alike(who + " is found again")
	check(is_in("ben"), "Ben is still in the room")
	await until(func() -> bool: return sees("ann", "ben") and sees("ben", "ann"), "with Ann, and they see each other")
	wire.stall = 1.5  # A slow line, with a door in the middle of it.
	await go_out("ann")
	await go_in("ann")
	wire.stall = 0.0
	await until(func() -> bool: return sees("ann", "ben") and sees("ben", "ann") and does_not_see("cat", "ann"), "quickly in and out on a slow line, and all is right in the end")
	await alike("after a slow line")
	await sound("a slow line")


func two_inside() -> void:
	await all_out()
	await go_in("ann")
	await go_in("ben")
	await until(func() -> bool: return sees("ann", "ben"), "Ann and Ben are in")


## Through the door from a room that is drawn against the cottage during the visit, and back.
func beside() -> void:
	await all_out()
	var ann: Node = phones.ann.main
	for what: String in ["driftwood", "stone"]:
		phones.ann.sim.state.bag.materials[what] = 50
	for y in [1, 2, 3]:
		var said := Groundwork.change(phones.ann.sim, "wall_timber+tile", Vector2i(5, y), ann.clock.now())
		check(said == "", "Ann draws a room at %d: %s" % [y, said])
	things = count_things()
	ann.home.refresh()
	await alike("a room is drawn")
	var ben: Node = phones.ben.main
	var there := away("ben").sim
	var line: Array = House.plan(there).joins.get(house, [])
	check(not line.is_empty() and line[2] == "house", "Ben's phone knows of the door: %s" % [line])
	if line.is_empty():
		return
	await calm("ben")
	ben.walker.enter(line[0], away("ben").garden.tile_middle, ben.open_at_home)
	await wait(1.0)
	var side: Vector2i = Rims.SIDES[line[1]]
	var foot: Vector3 = away("ben").garden.tile_middle(line[0]) + Vector3(side.x, 0, side.y) * 0.5
	for i in 14:
		var at := on_screen("ben", away("ben").garden.to_global(foot + Vector3(0, 0.9, 0)))
		if Rect2(20, 120, 350, 590).has_point(at) and ben.stories.house_through(at, there, away("ben").garden).get("uid") == house and company("ben").at(at) == "":
			await tap_at("ben", at)
			await wait(1.0)
			if ben.mode == ben.Mode.MOVING or is_in("ben"):
				break
		ben.view.turn += 0.45
		await wait(0.5)
	await until(func() -> bool: return is_in("ben") and settled("ben"), "Ben goes in by it", 30.0)
	var tile: Variant = away("ben").home.side_tile()
	check(tile != null and (ben.walker.tile - tile).length_squared() <= 8, "and stands inside the second door")
	check(tile == House.side_door(phones.ann.sim, phones.ann.sim.by_uid(house)), "which is where Ann has it")
	await sound("Ben goes in by the second door")
	await picture("ben", "second_door")
	for i in 14:
		var gone := false
		for point: Vector3 in away("ben").home.side_points() if is_in("ben") else []:
			var at := on_screen("ben", away("ben").home.to_global(point))
			if Rect2(20, 120, 350, 590).has_point(at) and company("ben").at(at) == "":
				await tap_at("ben", at)
				await wait(3.0)
				gone = not is_in("ben")
				break
		if gone:
			break
		ben.view.turn += 0.45
		await wait(0.5)
	await until(func() -> bool: return not is_in("ben") and settled("ben"), "Ben goes back out by it", 30.0)
	check(ben.walker.tile in House.plan(there).rooms[0], "and is in the drawn room")
	check(there.side_door.is_empty(), "and it is forgotten")
	await sound("Ben is out again by the second door")
	ann.walker.enter(line[0], ann.home.tile_middle, ann.open_at_home)
	await take_hand("ann", "ben")
	await until(func() -> bool: return ben.walker.tile in House.plan(there).rooms[0] and settled("ben"), "Ben is by her in the drawn room")
	ann.stories.go_in(phones.ann.sim.by_uid(house))
	await both_at("ann", "ben", n, "through the second door together")
	check((ben.walker.tile - away("ben").home.side_tile()).length_squared() <= 18, "Ben has come in by it, too: %s" % ben.walker.tile)
	ann.rooms.leave(true)
	await both_at("ann", "ben", 0, "and back the same way")
	check(ben.walker.tile in House.plan(there).rooms[0], "Ben is in the drawn room and not at the front door: %s" % ben.walker.tile)
	together("ben")._let_go()
	await sound("the second door, hand in hand")


## Up the stairs of a cottage that is finished during the visit, and down again.
func upstairs() -> void:
	await all_out()
	var sim: Sim = phones.ann.sim
	sim.by_uid(house).built = Loft.ROOF
	check(Loft.raise(sim, sim.by_uid(house)), "Ann's cottage has a room upstairs")
	phones.ann.main.home.refresh()
	var top := Loft.above(n)
	await until(func() -> bool: return away("ben").rooms.has(top) and away("ben").rooms[n].home.get("stair") == sim.state.rooms[str(n)].stair, "Ben's phone hears of it")
	await go_in("ben")
	check(away("ben").room_number() == n, "the door leads into the room below")
	await climb("ben", top)
	await sound("Ben goes up")
	check(away("ben").home.level == Loft.LEVEL, "he is upstairs, with nobody at home below")
	await go_in("ann")
	await sound("Ann goes in below him")
	check(does_not_see("ann", "ben") and does_not_see("ben", "ann"), "they don't see each other through the floor")
	await climb("ann", top)
	await sound("Ann goes up")
	await until(func() -> bool: return sees("ann", "ben") and sees("ben", "ann"), "upstairs they do")
	await picture("ann", "upstairs")
	await picture("ben", "upstairs")
	await climb("ben", n)
	await sound("Ben goes down")
	await until(func() -> bool: return does_not_see("ann", "ben") and does_not_see("ben", "ann"), "and not any more")
	await picture("ben", "below_the_stairs")
	await climb("ann", n)
	await until(func() -> bool: return sees("ann", "ben") and sees("ben", "ann"), "down here they are together again")
	await climb("ben", top)
	phones.ann.main.together.stop()
	await until(func() -> bool: return not away("ben").on(), "Ben gets home from upstairs", 40.0)
	await sound("the visit ends with Ben upstairs")


## Touches the stairs, or the hole they come up through.
func climb(who: String, to: int) -> void:
	var main: Node = phones[who].main
	var place := func() -> int: return together(who).my_place()
	for go in 5:
		await calm(who)
		main.view.recentre()
		main.view.turn += go * 0.7  # Somebody may stand in front of them.
		await wait(0.6)
		var points: Array = main.here_home().door_points() if Loft.is_above(place.call()) else main.here_home().stair_points()
		for point: Vector3 in points:
			var at := on_screen(who, main.here_home().to_global(point))
			if Rect2(20, 120, 350, 590).has_point(at) and company(who).at(at) == "":
				await tap_at(who, at)
				break
		await wait(3.0)
		if place.call() == to:
			break
	await until(func() -> bool: return place.call() == to and settled(who), "%s takes the stairs to room %d" % [who, to], 30.0)
	await wait(0.6)


# --- Hand in hand -------------------------------------------------------------------------------------------------


func holding(leader: String, led: String) -> bool:
	return company(leader).hands.get(led, "") == "me" and company(led).hands.get("me", "") == leader


## One of them holds out a hand and the other takes it. Whoever offered leads.
func take_hand(leader: String, led: String) -> void:
	for go in 4:
		await until(func() -> bool: return settled(leader) and settled(led) and sees(led, leader), "%s and %s are in one place" % [leader, led])
		if not together(led)._offers.has(leader):
			together(leader)._touch(led)
		await wait(2.5)
		if together(led)._offers.has(leader):
			break
	together(led)._touch(leader)
	await until(func() -> bool: return holding(leader, led), "%s takes %s by the hand" % [leader, led])
	await wait(1.0)


func both_at(leader: String, led: String, place: int, why: String) -> void:
	await until(func() -> bool: return together(leader).my_place() == place and together(led).my_place() == place and settled(leader) and settled(led), why, 30.0)
	await until(func() -> bool: return sees(leader, led) and sees(led, leader), why + ": they see each other")
	check(holding(leader, led), why + ": still hand in hand")
	await wait(1.5)
	check(together(leader).my_place() == place and together(led).my_place() == place, why + ": and there they stay")
	var gap: Vector2i = company(led).tile_of("me") - company(leader).tile_of("me")
	check(maxi(absi(gap.x), absi(gap.y)) <= 2, why + ": side by side, %s apart" % gap)
	await sound(why)


## Whoever goes through a door brings whoever holds their hand, whichever of them leads, and whoever's home it is.
func hand_in_hand() -> void:
	await all_out()
	var sim: Sim = phones.ann.sim
	if not Loft.has_loft(sim, sim.by_uid(house)):
		sim.by_uid(house).built = Loft.ROOF
		check(Loft.raise(sim, sim.by_uid(house)), "Ann's cottage has a room upstairs")
		phones.ann.main.home.refresh()
	var top := Loft.above(n)
	await until(func() -> bool: return ["ben", "cat"].all(func(who: String) -> bool: return away(who).rooms.has(top)), "everybody's phone hears of it")
	await take_hand("ann", "ben")
	await go_in("ann")
	await both_at("ann", "ben", n, "Ann takes Ben inside")
	check(does_not_see("cat", "ben") and company("cat").hands.get("ben", "") == "ann", "Cat knows, and sees neither")
	await picture("ann", "hand_in_hand")
	await picture("ben", "hand_in_hand")
	await climb("ann", top)
	await both_at("ann", "ben", top, "and up the stairs")
	phones.ann.main.rooms.leave()
	await both_at("ann", "ben", 0, "and straight out from up there")
	await go_in("ben")
	await both_at("ann", "ben", n, "Ben, who is led, goes in and Ann comes along")
	await climb("ben", top)
	await both_at("ann", "ben", top, "Ben goes up and Ann comes along")
	await climb("ben", n)
	await both_at("ann", "ben", n, "and down")
	await go_out("ben")
	await both_at("ann", "ben", 0, "and out")
	together("ben")._let_go()
	await until(func() -> bool: return company("ann").hands.is_empty() and company("cat").hands.is_empty(), "they let go")
	await take_hand("ben", "ann")
	await go_in("ben")
	await both_at("ben", "ann", n, "Ben leads Ann into her own house")
	# Three in a line, and the last goes first.
	phones.ann.main.rooms.leave()
	await both_at("ben", "ann", 0, "and she brings him out")
	await take_hand("cat", "ben")
	await go_in("ann")
	await both_at("ben", "ann", n, "three in a line")
	await both_at("cat", "ben", n, "and the one in front comes, too")
	await go_out("cat")
	await both_at("cat", "ben", 0, "Cat leads them out")
	await both_at("ben", "ann", 0, "all three of them")
	# Both through a door in the same moment, each by another.
	together("cat")._let_go("ben")
	await go_in("ben")
	await both_at("ben", "ann", n, "in once more")
	away("ben").indoors.leave()
	phones.ann.main.rooms.climb()
	await wait(4.0)
	await both_at("ben", "ann", 0, "when both go different ways, the one who leads decides")
	together("ben")._let_go()
	await wait(1.0)
	await go_in("ann")
	await wait(3.0)
	check(not is_in("ben") and not is_in("cat"), "nobody comes along whose hand isn't held")


## What parts them, and that nobody is left stuck or taken along against their will.
func parted() -> void:
	await all_out()
	var ann: Node = phones.ann.main
	var ben: Node = phones.ben.main
	await take_hand("ann", "ben")
	ann.stories.go_in(phones.ann.sim.by_uid(house))
	await until(func() -> bool: return ann.mode == ann.Mode.MOVING, "Ann is on her way through the door")
	together("ben")._let_go()
	await until(func() -> bool: return is_in("ann") and settled("ann"), "she is inside")
	await wait(4.0)
	check(not is_in("ben") and company("ann").hands.is_empty() and company("ben").hands.is_empty(), "Ben let go in time and stays outside")
	await sound("let go half way")
	await all_out()
	await take_hand("ann", "ben")
	ben.hud.open_choice("A page", [["Close", ben.hud.close]])
	await go_in("ann")
	await wait(4.0)
	check(not is_in("ben") and holding("ann", "ben"), "Ben reads a page to the end first")
	ben.hud.close()
	await both_at("ann", "ben", n, "and then he comes")
	ben.hud.open_choice("A page", [["Close", ben.hud.close]])
	await go_out("ann")
	await until(func() -> bool: return company("ann").hands.is_empty() and company("ben").hands.is_empty(), "with a page open for long they let go", HandInHand.PATIENCE + 10.0)
	check(is_in("ben") and not is_in("ann"), "each where they were")
	check(ann.hud.toast_text().contains("couldn't come along"), "Ann reads why: %s" % ann.hud.toast_text())
	ben.hud.close()
	await all_out()
	await take_hand("ann", "ben")
	var room: Dictionary = away("ben").rooms[n]
	away("ben").rooms.erase(n)
	await go_in("ann")
	await until(func() -> bool: return company("ben").hands.is_empty() and company("ann").hands.is_empty(), "a room that never came to Ben's phone parts them", 15.0)
	check(not is_in("ben") and settled("ben") and ben.hud.toast_text().contains("couldn't stay"), "and he reads why: %s" % ben.hud.toast_text())
	away("ben").rooms[n] = room
	await all_out()
	await take_hand("ann", "ben")
	ann.stories.go_in(phones.ann.sim.by_uid(house))
	await until(func() -> bool: return ann.mode == ann.Mode.MOVING, "Ann is on her way in again")
	wire.drop("ben")
	await until(func() -> bool: return is_in("ann") and settled("ann"), "she is in, and Ben's line has gone")
	await again()
	await until(func() -> bool: return settled("ben") and (holding("ann", "ben") and is_in("ben") or company("ann").hands.is_empty() and company("ben").hands.is_empty()), "he is back, and has either come after her or let go")
	await wait(2.0)
	check(holding("ann", "ben") == (company("ben").hands.get("me", "") == "ann"), "and both phones say the same")
	await sound("the line drops half way in")
	await all_out()
	await take_hand("ben", "ann")
	away("ben").indoors.go_to(away("ben").sim.by_uid(house))
	await until(func() -> bool: return is_in("ben"), "Ben leads the way in")
	sleep("ben", true)
	await wait(6.0)
	sleep("ben", false)
	await again()
	await wait(3.0)
	check(settled("ann") and settled("ben"), "his phone was put away for a moment, and nobody is stuck")
	check(not holding("ben", "ann") or together("ann").my_place() == together("ben").my_place(), "and nobody holds a hand through a wall")
	await sound("the one who leads puts their phone away")
	together("ann").stop()
	await until(func() -> bool: return not away("ben").on() and not away("cat").on(), "everybody goes home", 40.0)
	await sound("the visit ends")


## However a visit ends, everybody is where they belong and nothing is lost.
func bring_down() -> void:
	var ann: Node = phones.ann.main
	await two_inside()
	together("ann").goodnight()
	await _both_home("goodnight")
	check(is_in("ann") and settled("ann"), "Ann stays in her room after goodnight")
	check(company("ann").people.is_empty() and ann.sim.state.home.terraces == ["room_cottage"], "alone in it")
	await tap_inside("ann", lamp)
	await sound("Ann switches her lamp once they have gone")
	await wait(3.0)
	check(is_in("ann") and ann.home is Room, "and it is a room like on any other day")
	await go_out("ann")
	await sound("Ann comes out after goodnight")

	await two_inside()
	together("ben").go_home()
	await until(func() -> bool: return not away("ben").on() and settled("ben"), "Ben walks home from the room")
	at_home.ben = own_home("ben")
	_is_well("ben")
	await until(func() -> bool: return not company("ann").people.has("ben") and is_in("ann"), "Ann stays in it")
	await sound("Ben walks home")

	await two_inside()
	wire.cut["ben"] = true
	wire.drop("ben")
	await wait(2.0)
	await sound("Ben is cut off")
	await until(func() -> bool: return not away("ben").on() and settled("ben"), "Ben is home after a while", Party.HOLD + 20.0)
	_is_well("ben")
	at_home.ben = own_home("ben")
	await sound("Ben has lost the line")

	await two_inside()
	together("ann").pages.send_home("ben")
	await until(func() -> bool: return not away("ben").on() and settled("ben"), "Ben is sent home")
	_is_well("ben")
	at_home.ben = own_home("ben")
	await sound("Ben is sent home")
	together("ann").goodnight()  # Whoever was sent home may not come back in by the same door.
	await _both_home("a second goodnight")

	await two_inside()
	for who: String in ["ann", "ben"]:
		sleep(who, true)
		wire.drop(who)
		await wait(6.0)
		var kept := SaveFile.new(phones.ann.path).read()
		check("terrace_1" in kept.home.terraces and kept.rooms[str(n)].terraces == ["room_cottage"], "what is saved as %s puts the phone away is whole" % who)
		sleep(who, false)
		await until(func() -> bool: return is_there("ben") and is_there("cat") and wire.are_together("ann", "ben"), "a short nap of %s's ends nothing" % who, 50.0)
		await wait(2.0)
		check(is_in("ann") and is_in("ben"), "nor does it move anybody")
		await sound(who + " wakes up")
	sleep("ann", true)
	wire.drop("ann")
	await until(func() -> bool: return not away("ben").on() and not away("cat").on() and settled("ben") and settled("cat"), "after a long one they go home", Party.HOLD + 60.0)
	_is_well("ben")
	sleep("ann", false)
	await wait(2.0)
	for who: String in ["ben", "cat"]:
		at_home[who] = own_home(who)
	await sound("a long nap")

	await again()
	if is_in("ann"):
		await go_out("ann")
	await go_in("ben")
	var inside := JSON.stringify(ann.sim.state.rooms[str(n)].items)
	ann.arrange.put_away([ann.sim.by_uid(house)])
	await until(func() -> bool: return not is_in("ben") and settled("ben"), "Ben is outside once the house is put away")
	check(is_there("ben") and phones.ben.main.person.is_visible_in_tree(), "still at Ann's, and seen")
	check(away("ben").sim.terrace_of(phones.ben.main.walker.tile) == "terrace_1", "on the grass")
	await sound("the house is put away with Ben in it")
	ann.arrange._bring_out()
	await until(func() -> bool: return away("ben").garden.things.has(house), "it comes back")
	check(JSON.stringify(ann.sim.state.rooms[str(n)].items) == inside, "with all that was in it")
	await sound("the house is back")
	await alike("the house is back")
	await go_in("ben")
	await go_in("ann")
	await until(func() -> bool: return sees("ann", "ben"), "and both can go in again")
	ann._come_back(ann.clock.now() + 4000.0)
	await wait(2.0)
	await sound("Ann's game opens after some hours")
	var again_sim := Sim.new(ann.content)
	again_sim.resume(SaveFile.new(phones.ann.path).read(), ann.clock.now() + 60.0)
	check(Rooms.items(again_sim).size() == Rooms.items(ann.sim).size() and again_sim.state.rooms[str(n)].items.size() == ann.sim.state.rooms[str(n)].items.size(), "her home opens again with everything in it")


func _both_home(why: String) -> void:
	for who: String in ["ben", "cat"]:
		await until(func() -> bool: return not away(who).on() and settled(who), "%s is home after %s" % [who, why], 40.0)
		_is_well(who)
		at_home[who] = own_home(who)
	await sound(why)


func _is_well(who: String) -> void:
	var main: Node = phones[who].main
	check(main.home.visible and main.person.get_parent() == main.home and main.person.is_visible_in_tree() and not main.home is Room and main.crab.visible, who + " stands in their own garden")
	check(company(who).people.is_empty(), who + " is alone")
	check(main.sim.terrace_of(main.walker.tile) != "" and not ROOM.has_point(main.walker.tile), "%s has ground under their feet: %s" % [who, main.walker.tile])


## Ben has a game from before this. To him Ann is somewhere else for a while, and that is all.
func old_guest() -> void:
	await all_out()
	together("ben").go_home()
	await until(func() -> bool: return not away("ben").on() and settled("ben"), "Ben goes home")
	at_home.ben = own_home("ben")
	old["ben"] = true
	await again()
	await go_in("ann")
	await until(func() -> bool: return does_not_see("ben", "ann"), "Ben doesn't see Ann any more")
	await sound("Ann goes in, seen by an old game")
	check(away("ben").rooms.is_empty(), "his phone knows of no rooms")
	await alike("with an old game")
	phones.ann.main.rooms.dress(2)
	var free: Vector2i = phones.ann.main.free_tile_near(Vector2i(31, 3))
	phones.ann.sim.move_thing(phones.ann.sim.by_uid(lamp), free, 0)
	refresh_ann()
	await wait(2.0)
	await alike("Ann arranges things")
	await go_in("cat")
	await until(func() -> bool: return sees("ann", "cat") and sees("cat", "ann") and does_not_see("ben", "cat"), "Cat goes in, and Ben is by himself out there")
	await pull_out("ben", "gift", "ginger")
	await ginger_is_all_there()
	await sound("an old game leaves a present")
	await tap_thing("ben", house)
	await wait(3.0)
	check(not is_in("ben") and is_there("ben"), "he can't go in, and nothing breaks")
	phones.ben.main.hud.close()
	await go_out("ann")
	await until(func() -> bool: return sees("ben", "ann"), "and sees her come out")
	await sound("Ann comes out to an old game")
	old.clear()
	together("ben").go_home()
	await until(func() -> bool: return not away("ben").on() and settled("ben"), "Ben goes home and gets the new one")
	at_home.ben = own_home("ben")


# --- At random ----------------------------------------------------------------------------------------------------


func soak() -> void:
	await all_out()
	var steps := int(OS.get_environment("STEPS")) if OS.has_environment("STEPS") else 40
	var chance := RandomNumberGenerator.new()
	chance.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7
	for i in steps:
		var who: String = ["ann", "ben", "cat"][chance.randi() % 3]
		var what: String = ["door", "door", "door", "move", "give", "walk", "lamp", "water", "drop", "store", "nap", "slow", "hand", "hand"][chance.randi() % 14]
		if who != "ann" and not is_there(who):
			continue
		var before := failures.size()
		await _at_random(who, what, chance)
		if chance.randf() < 0.6:  # Or the next thing begins in the middle of this one.
			await wait(chance.randf_range(0.2, 4.0))
		await sound("step %d, %s: %s" % [i, who, what])
		if failures.size() > before + 3 or failures.size() > 8:
			return
	wire.stall = 0.0
	await again()
	await wait(5.0)
	await ginger_is_all_there()
	await alike("after %d steps" % steps)
	for who: String in ["ann", "ben", "cat"]:
		for other: String in ["ann", "ben", "cat"]:
			if who != other:
				var same := is_in(who) == is_in(other)
				await until(func() -> bool: return sees(who, other) if same else does_not_see(who, other), "%s %s %s" % [who, "sees" if same else "doesn't see", other])
	await sound("the end of it")


func _at_random(who: String, what: String, chance: RandomNumberGenerator) -> void:
	var main: Node = phones[who].main
	var ann: Node = phones.ann.main
	var can: bool = main.mode in [main.Mode.HOME, main.Mode.VISITING] and main.process_mode != Node.PROCESS_MODE_DISABLED
	match what:
		"door":
			if not can:
				return
			main.hud.close()
			if is_in(who):
				if who == "ann":
					main.rooms.leave()
				else:
					away(who).indoors.leave()
			elif who == "ann" and main.home.things.has(house):
				main.stories.go_in(main.sim.by_uid(house))
			elif who != "ann" and away(who).garden.things.has(house):
				away(who)._use(away(who).sim.by_uid(house))
			if chance.randf() < 0.7:
				await until(func() -> bool: return settled(who) or not away(who).on(), who + " gets through the door", 30.0)
		"move":
			var things_here: Array = ann.sim.state.home.items.filter(func(t: Dictionary) -> bool: return t.id not in ["cottage", Friends.PARCEL, GuestBook.BOOK])
			if things_here.is_empty() or ann.mode != ann.Mode.HOME:
				return
			var tiles: Array = ann.sim.tiles_of(ann.sim.state.home.terraces[0])
			ann.sim.move_thing(things_here[chance.randi() % things_here.size()], tiles[chance.randi() % tiles.size()], chance.randi() % 4)
			ann.home.refresh()
		"store":
			var things_here: Array = ann.sim.state.home.items.filter(func(t: Dictionary) -> bool: return t.id == "lantern")
			if ann.mode != ann.Mode.HOME:
				return
			if not things_here.is_empty():
				ann.sim.put_away(things_here[0])
			elif ann.sim.stored_count("lantern") > 0:
				ann.sim.place_stored("lantern", ann.free_tile_near(ann.walker.tile + Vector2i(1, 1)), 0, ann.clock.now())
			ann.home.refresh()
		"give":
			if who != "ann" and can and together(who).party and not together(who).party.is_over() and int(main.sim.state.bag.gifts.get("ginger", 0)) > 0:
				together(who).giving.give_to("ann", {"kind": "gift", "id": "ginger"})
		"walk":
			if can and not main.walker.is_walking():
				main.walker.go([main.free_tile_near(main.walker.tile + Vector2i(chance.randi_range(-3, 3), chance.randi_range(-3, 3)))] as Array[Vector2i], false)
		"lamp", "water":
			if who == "ann" or not can or together(who).party == null:
				return
			var at := away(who)
			var here: Array = at.sim.state.home.items.filter(func(t: Dictionary) -> bool: return t.id == "lantern") if what == "lamp" else at.sim.state.home.plants
			if here.is_empty() or not at.home.things.has(int(here[0].uid)):
				return
			if what == "lamp":
				at._use(here[0])
			else:
				at._water(here[0])
		"hand":
			var others: Array = company(who).people.keys().filter(func(id: String) -> bool: return not company(who).people[id].down)
			if can and together(who).party and not others.is_empty():
				var other: String = others[chance.randi() % others.size()]
				together(who)._touch(other)
				await wait(1.5)
				if company(other).people.has(who) and together(other)._offers.has(who) and not company(other).people[who].down:
					together(other)._touch(who)
		"drop":
			wire.drop(who)
		"nap":
			sleep(who, true)
			await wait(chance.randf_range(0.5, 5.0))
			sleep(who, false)
		"slow":
			wire.stall = 0.0 if wire.stall > 0.0 else chance.randf_range(0.3, 2.0)
