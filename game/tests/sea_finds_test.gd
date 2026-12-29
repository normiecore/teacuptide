extends "res://tests/home_base.gd"
## What the sea brings in a lump: the rules (core/sea_finds.gd).
## godot --headless --path game --fixed-fps 160 -s res://tests/sea_finds_test.gd

const Finds := preload("res://look/models/home/finds.gd")
const T0 := 1782000000.0


func play() -> void:
	arriving()
	rubbing_and_mending()
	in_order()
	in_both_arms()
	from_a_save()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.bag.materials = {"driftwood": 20, "stone": 0, "fibre": 9}
	return s


func with_lump() -> Sim:
	var s := fresh()
	Unfold.met_alone(s, SeaFinds.PART, T0)
	SeaFinds.step(s, T0)
	SeaFinds.take(s)
	return s


func arriving() -> void:
	var s := fresh()
	SeaFinds.step(s, T0)
	check(SeaFinds.lump(s).is_empty(), "nothing comes before its turn")
	Unfold.met_alone(s, SeaFinds.PART, T0)
	SeaFinds.step(s, T0)
	check(SeaFinds.is_ashore(s) and SeaFinds.lump(s).id == "washed_bottle", "the first lies at the water's edge")
	SeaFinds.step(s, T0 + 90.0 * 86400.0)
	check(SeaFinds.is_ashore(s), "and waits for ever")
	check(SeaFinds.rub(s, [1, 2]).off.is_empty() and SeaFinds.how_clean(SeaFinds.lump(s)) == 0.0, "it isn't rubbed on the beach")
	check(SeaFinds.take(s) and SeaFinds.in_bag(s) and not SeaFinds.take(s), "it goes into the satchel once")


func rubbing_and_mending() -> void:
	var s := with_lump()
	var it := SeaFinds.lump(s)
	var bit: Dictionary = SeaFinds.bits(it)[0]
	check(SeaFinds.bits(it) == SeaFinds.bits(it.duplicate(true)), "the barnacles stay where they were")
	check(SeaFinds.rub(s, [bit.cell]).off == [0] and SeaFinds.rub(s, [bit.cell]).off.is_empty(), "a barnacle comes off once")
	SeaFinds.choose(s, "stopper", "fibre")
	check(not SeaFinds.can_mend(s), "nothing is mended under a crust")
	var had := int(s.state.bag.materials.fibre)
	var last := {}
	for c in SeaFinds.ACROSS * SeaFinds.DOWN:
		if not SeaFinds.is_clean(it):
			last = SeaFinds.rub(s, [c])
	check(last.clean and SeaFinds.is_clean(it), "the last of it falls off by itself")
	check(int(s.state.bag.materials.shells) == 2 and int(s.state.bag.materials.fibre) == had + 1, "and leaves shells and long grass")
	check(SeaFinds.choices(s, SeaFinds.parts(it.id)[0]) == ["fibre"], "only what has been found is offered")
	SeaFinds.choose(s, "stopper", "gold")
	check(it.look.stopper == "fibre" and SeaFinds.can_mend(s), "and nothing else can be chosen")
	s.state.bag.materials.fibre = 0
	check(not SeaFinds.can_mend(s) and SeaFinds.lacks(s, it.id, it.look) == {"fibre": 1}, "it says what is missing")
	s.state.bag.materials.fibre = 1
	var thing := SeaFinds.mend_it(s, T0)
	check(thing.id == "washed_bottle" and thing.look == {"stopper": "fibre"} and int(s.state.bag.materials.fibre) == 0, "mending takes the material and gives the find")
	check(thing in s.state.bag.stored_items and SeaFinds.whole(s) == 1 and SeaFinds.lump(s).is_empty(), "into the satchel, and it is counted")
	for id: String in Shelf.FINDS + ["ship_anchor", "figurehead"]:  # Polished ones of the second half were drawn without most of themselves.
		var plain := Finds.own_mesh(id, Finds.own_look({"id": id, "look": {}}))
		var bright := Finds.own_mesh(id, Finds.own_look({"id": id, "look": {"polish": "wax"}}))
		check(bright.get_aabb().size.distance_to(plain.get_aabb().size) < 0.05 and bright.get_faces().size() > 3000, "%s has all of its parts when it is polished: %s and %s" % [id, bright.get_aabb().size, plain.get_aabb().size])
	for id: String in SeaFinds.all():
		check(main.content.objects.has(id) != (SeaFinds.is_owned(id) or SeaFinds.all()[id].has("opens")), "%s can stand at home, belongs to somebody, or is opened" % id)
		for p: Dictionary in SeaFinds.parts(id):
			check(p.of.keys()[-1] in Materials.PLAIN + ["shells"] and p.of.keys().all(func(m: String) -> bool: return m in Materials.ALL), "%s: anybody can make the %s" % [id, p.name])


## Plays everything that comes, as fast as it comes, and as somebody who looks in twice a day.
func in_order() -> void:
	for every: float in [60.0, 43200.0]:
		var s := fresh()
		Unfold.met_alone(s, SeaFinds.PART, T0)
		s.state.bag.materials = {"driftwood": 999, "fibre": 999, "shells": 999}
		var now := T0
		var came := []
		while SeaFinds.next_special(s) != "" and now < T0 + 60.0 * 86400.0:
			now += every
			SeaFinds.step(s, now)
			if SeaFinds.take(s):
				var it := SeaFinds.lump(s)
				check(not SeaFinds.is_big(it.id) or SeaFinds.whole(s) >= SeaFinds.BIG_AT and SeaFinds.in_arms(s), "%s comes late, and takes both arms" % it.id)
				SeaFinds.put_down(s)
				came.append(it.id)
				SeaFinds.rub(s, range(SeaFinds.ACROSS * SeaFinds.DOWN))
				for p: Dictionary in SeaFinds.parts(it.id):
					SeaFinds.choose(s, p.part, p.of.keys()[-1])
				check(not SeaFinds.mend_it(s, now).is_empty(), "%s is mended" % it.id)
				if not SeaFinds.carried(s).is_empty():
					SeaFinds.give_back(s, SeaFinds.carried(s).to, now)
		check(came.slice(0, 2) == ["washed_bottle", "diver_helmet"], "a small one first, then something to show")
		check(SeaFinds.all().keys().all(func(id: String) -> bool: return SeaFinds.is_owned(id) or SeaFinds.all()[id].has("opens") or id == SeaFinds.RADIO and id not in came or came.count(id) == 1 or SeaFinds.all()[id].kind == "everyday" and came.count(id) > 0), "every special one comes once: %s" % [came])
		print("  all of them in %.1f days, %d lumps" % [(now - T0) / 86400.0, came.size()])


## A big one is carried, and never together with a fish that takes both arms as well.
func in_both_arms() -> void:
	var s := with_lump()
	SeaFinds.lump(s).merge({"id": "ship_anchor", "in": "sea"}, true)
	var fish := {"id": "mulloway", "cm": 128.0, "place": "long_sand", "light": "dusk", "t": T0}
	check(Fishing.carry(s, fish, T0), "a long fish is in their arms")
	check(not SeaFinds.take(s) and SeaFinds.is_ashore(s), "so the lump waits")
	Fishing.put_giant_back(s)
	check(SeaFinds.take(s) and SeaFinds.in_arms(s) and not SeaFinds.in_bag(s), "then it is in their arms")
	check(not Fishing.can_carry(s, fish) and not Fishing.carry(s, fish, T0), "and the fish waits")
	check(SeaFinds.rub(s, [3]).off.is_empty() and "1" not in SeaFinds.lump(s).rubbed, "nothing is rubbed on the way")
	var state := SaveFile.decode(SaveFile.encode(s.state))
	check(Mend.home(state, main.content, T0).is_empty() and state.sea_finds.lump["in"] == "arms", "closing the game keeps it there")
	for wrong: Variant in ["roof", 7, null]:
		state.sea_finds.lump["in"] = wrong
		Mend.home(state, main.content, T0)
		check(state.sea_finds.lump["in"] == "bag", "%s is mended" % [wrong])
	state.sea_finds.lump["in"] = "arms"
	state.fishing.giant = fish.duplicate()
	Mend.home(state, main.content, T0)
	check(state.sea_finds.lump["in"] == "bag" and state.fishing.giant.id == "mulloway", "both at once keep the fish, and the lump is at home")
	check(SeaFinds.put_down(s) and SeaFinds.in_bag(s) and not SeaFinds.put_down(s), "at home it is put down once")


func from_a_save() -> void:
	var s := with_lump()
	SeaFinds.rub(s, [3, 4])
	var state := SaveFile.decode(SaveFile.encode(s.state))
	var said := Mend.home(state, main.content, T0)
	check(said.is_empty() and state.sea_finds.lump.rubbed == SeaFinds.lump(s).rubbed, "half cleaned stays half cleaned")
	state.sea_finds.lump = {"id": "from_later", "n": 0, "in": "sea", "rubbed": "0".repeat(96), "look": {}}
	Mend.home(state, main.content, T0)
	s.resume(state, T0 + 60.0)
	SeaFinds.step(s, T0 + 9e6)
	check(state.sea_finds.lump.id == "from_later" and SeaFinds.lump(s).is_empty(), "a lump from a newer build is left alone")
