extends "res://tests/housemates_test.gd"
## Company for tea by touch: an empty chair is touched, somebody is chosen, comes, sits down, drinks, has the cup filled
## again and is thanked for coming. In the garden and in a cottage, with an animal who lives here, one with a name, and a person.
## godot --headless --path game --fixed-fps 160 -s res://tests/tea_guests_test.gd

const PLACES := {"dining_table": Vector2i(2, 2)}


## What play/tea_table.gd does, as far as guests need it.
class Pot extends Node:
	signal poured(table: Dictionary, blend: String)
	var on := {}
	var what := ""
	var cups := {}
	var topped := 0

	func pour(table: Dictionary, blend_: String) -> void:
		on = table
		what = blend_
		for i in Holds.ROOM[table.id]:
			cups[i] = 4
		poured.emit(table, what)

	func table() -> Dictionary: return on
	func blend() -> String: return what
	func is_on(t: Dictionary) -> bool: return not on.is_empty() and int(t.uid) == int(on.uid)
	func cup_at(place: int) -> bool: return cups.has(place)
	func sip(place: int) -> bool:
		if int(cups.get(place, 0)) < 1:
			return false
		cups[place] -= 1
		return true
	func top_up(place: int) -> void:
		cups[place] = 4
		topped += 1
	func clear() -> void:
		on = {}
		cups = {}


var pot: Pot


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["in_the_garden", "a_person_and_a_story", "what_was_cooked_for_them", "in_a_cottage", "going_out", "the_pot_itself"]))


func lay_table(at: Vector2i) -> Dictionary:
	pot = Pot.new()
	main.add_child(pot)
	main.tea_guests._tea = pot
	pot.poured.connect(main.tea_guests._on_poured)
	var table := {}
	for each: Array in [["dining_table", at, 0], ["dining_chair", at + Vector2i(0, 1), 2], ["dining_chair", at + Vector2i(1, 1), 2]]:
		sim.state.bag.stored_items.append({"id": each[0], "from_place": "long_sand", "skin": null})
		var item := sim.place_stored(each[0], each[1], each[2], main.clock.now())
		check(not item.is_empty(), "%s fits" % each[0])
		if each[0] == "dining_table":
			table = item
	main.home.refresh()
	return table


func guests() -> Array:
	return main.tea_guests.guests


func chair(table: Dictionary, place: int) -> Dictionary:
	return Meals.chair_at(sim, table, place)


func touch_chair(table: Dictionary, place: int) -> void:
	await tap_at(on_screen(main.home.things[int(chair(table, place).uid)].global_position + Vector3(0, 0.45, 0)))


func choose(id: String) -> void:
	var cloth: Cloth = main.hud.cloth
	await until(func() -> bool: return cloth.open and cloth.out > 0.95, "who could come is laid out")
	var i := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == "guest" and t.id == id)
	check(i >= 0, "%s is among them: %s" % [id, cloth.things.map(func(t: Dictionary) -> String: return t.id)])
	for n in 12:
		var x := cloth.middle_of(i).x
		if i < 0 or x > 50.0 and x < 340.0:
			break
		var by := clampf(195.0 - x, -250.0, 250.0)
		await drag(Vector2(195 - by * 0.5, cloth.middle_of(i).y), Vector2(195 + by * 0.5, cloth.middle_of(i).y))
		await until(func() -> bool: return cloth.glide == 0.0, "the cloth stops sliding")
	if i >= 0:
		await tap_at(cloth.middle_of(i))


func sits(id: String) -> void:
	await until(func() -> bool: return guests().any(func(g: Variant) -> bool: return g.id == id and g.there), "%s comes and sits down" % id, 30.0)


func case_in_the_garden() -> void:
	await quiet_home([])
	company()
	await wait(2.0)
	var table := lay_table(Vector2i(1, 2))
	check(main.tea_guests.offers(table).is_empty(), "nobody is offered without tea")
	pot.pour(table, "ginger")
	var uid := str(int(Kin.about(sim)[0].uid))
	var was: Node3D = main.kin._one_of(int(uid)).node
	await touch_chair(table, 0)
	await choose(uid)
	await sits(uid)
	if guests().is_empty():
		return
	var g: Variant = guests()[0]
	check(g.node == was, "it is the one who lives here, and no other")
	check(main.kin._one_of(int(uid)) == null, "who isn't also in the garden")
	await until(func() -> bool: return g.sips > 0, "it drinks", 60.0)
	await wait(1.0)
	await touch_chair(table, 0)
	check(pot.topped == 1, "a touch fills the cup again")
	await wait(120.0)
	check(main.tea_guests.has(uid), "it stays as long as you like")
	main.tea_guests.thank(uid)
	await until(func() -> bool: return guests().is_empty(), "thanked, it goes", 30.0)
	var back: Variant = main.kin._one_of(int(uid))
	check(back != null and back.node == was, "and is about in the garden again")
	await wait(20.0)
	check(is_instance_valid(was) and main.kin.out.ones.size() == Kin.about(sim).size(), "one of it, as before")


func case_a_person_and_a_story() -> void:
	await quiet_home([])
	for id: String in Named.all():
		for c: Dictionary in Named.chapters(id):
			Named._kept(sim, id).told[c.id] = main.clock.now() - 90000.0
	var table := lay_table(Vector2i(1, 2))
	pot.pour(table, "ginger+taro")
	await touch_chair(table, 1)
	await choose("walter")
	await sits("walter")
	var walter: Variant = guests()[0]
	await until(func() -> bool: return walter.sips > 0, "he drinks", 60.0)
	var spoke := [false]
	var watch := func() -> void: spoke[0] = spoke[0] or main.close.is_on()
	process_frame.connect(watch)
	await wait(14.0)
	process_frame.disconnect(watch)
	check(not spoke[0] and not TeaParty.is_told(sim, "walter"), "while the player stands about, nobody begins a story")
	check(main.tea_guests.about()[0].new, "but there is a mark over him")
	main.tea_guests.touch_guest(walter)
	await until(func() -> bool: return main.close.is_on(), "touched, he tells it")
	await hear_out()
	check(TeaParty.is_told(sim, "walter"), "and it is remembered")
	Tea.of(sim).told.erase("story:walter")
	pot.pour(table, "ginger+taro")
	main.uses.sit(chair(table, 0), Callable())
	await until(func() -> bool: return main.close.is_on(), "to somebody at the table he speaks up after a sip", 60.0)
	await hear_out()
	check(TeaParty.is_told(sim, "walter"), "and it is remembered again")
	main.walker.get_up()
	check(main.tea_guests.invite({"kind": "folk", "id": "nell", "name": "Nell"}), "a person comes too")
	await sits("nell")
	var nell: Variant = guests()[-1]
	await until(func() -> bool: return nell.id == "nell" and nell.node.action == "sit", "and sits on the chair")
	check(main.tea_guests._free(table).is_empty(), "now every chair is taken")
	pot.clear()
	await until(func() -> bool: return guests().is_empty(), "with the table cleared they go", 40.0)


## Touches until the talk is over.
func case_what_was_cooked_for_them() -> void:
	await quiet_home([])
	for c: Dictionary in Named.chapters("walter"):
		Named._kept(sim, "walter").told[c.id] = main.clock.now() - 90000.0
	var table := lay_table(Vector2i(1, 2))
	var id: String = Kitchen.dishes().keys().filter(func(d: String) -> bool: return d != "pot_luck")[0]
	Kitchen.give_bowl(sim, id)
	check(Holds.put(sim, table, "dish", id, main.clock.now(), 1) == 1, "a dish stands on the table")
	pot.pour(table, "ginger")
	await wait(5.0)
	check(guests().is_empty(), "a dish nobody was cooked brings nobody")
	Calm.part(sim, "supper").likes = {"walter": [id]}
	await sits("walter")
	main.tea_guests.thank("walter")
	await until(func() -> bool: return guests().is_empty(), "thanked, he goes", 30.0)
	await wait(6.0)
	check(guests().is_empty(), "and doesn't come twice in a day")


func hear_out() -> void:
	for i in 30:
		if not main.close.is_on():
			break
		await wait(0.6)
		await tap_at(Vector2(195, 300))
	await wait(1.0)


func case_in_a_cottage() -> void:
	await quiet_home([["cottage", 1, 1]])
	company()
	await go_in("cottage")
	sim.state.home.items = []
	var r := Content.rect_of(main.rooms.room.level).position
	var table := lay_table(r + Vector2i(1, 1))
	pot.pour(table, "taro")
	var uid := str(int(Kin.about(sim)[0].uid))
	check(main.tea_guests.invite({"kind": "kin", "id": uid, "name": "Pocket"}), "it is asked in")
	await sits(uid)
	check(main.tea_guests.invite({"kind": "named", "id": "doris", "name": "Doris"}), "and a neighbour")
	await sits("doris")
	await wait(60.0)
	check(not mates().any(func(o: Critters.One) -> bool: return str(int(o.own.uid)) == uid), "nobody is there twice")
	await go_out()
	check(guests().is_empty(), "going out ends it")
	check(main.kin._one_of(int(uid)) != null, "and it is in the garden")


func case_going_out() -> void:
	await quiet_home([])
	company()
	await wait(2.0)
	var table := lay_table(Vector2i(1, 2))
	pot.pour(table, "taro")
	var uid := str(int(Kin.about(sim)[0].uid))
	main.tea_guests.invite({"kind": "kin", "id": uid, "name": "Pocket"})
	await wait(0.5)
	main.tea_guests.part()
	await wait(5.0)
	check(main.kin._one_of(int(uid)) != null and guests().is_empty(), "nobody is lost on the way to the chair")
	sim.put_away(chair(table, 0))
	main.home.refresh()
	main.tea_guests.invite({"kind": "folk", "id": "nell", "name": "Nell"})
	await sits("nell")
	sim.put_away(chair(table, 1))
	main.home.refresh()
	await until(func() -> bool: return guests().is_empty(), "without a chair nobody hangs in the air", 40.0)


## With the pot of play/tea_table.gd.
func case_the_pot_itself() -> void:
	if main.get("tea") == null:
		return
	await quiet_home([])
	company()
	await wait(2.0)
	var table := lay_table(Vector2i(1, 2))
	main.tea_guests._tea = main.get("tea")
	main.get("tea").fill(table, [{"id": "ginger", "dry": false}])
	await wait(6.0)
	check(main.tea_guests.offers(table).size() == 1, "somebody can be asked once it is poured")
	var uid := str(int(Kin.about(sim)[0].uid))
	await touch_chair(table, 0)
	await choose(uid)
	await sits(uid)
	main.tea_guests.invite({"kind": "folk", "id": "nell", "name": "Nell"})
	await sits("nell")
	for g: Variant in guests():
		await until(func() -> bool: return g.sips > 0, "%s drinks" % g.id, 60.0)
	await wait(200.0)
	check(guests().size() == 2, "and they stay when the cups are empty")
	main.get("tea").clear()
	await until(func() -> bool: return guests().is_empty(), "until the table is cleared", 40.0)
