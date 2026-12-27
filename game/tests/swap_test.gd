extends SceneTree
## The rules of exchanging things (core/swap.gd), without phones: two satchels, late and broken messages, and nonsense.
##   godot --headless --path game -s res://tests/swap_test.gd

const Hostile := preload("res://tests/hard_hostile_test.gd")

var ears := Hostile.Ears.new()
var failures := PackedStringArray()
var content := Content.new()
var now := 1766700000.0


func _initialize() -> void:
	OS.add_logger(ears)
	for test: String in ["agree", "change_takes_it_back", "late_words", "too_much", "deal_twice", "not_what_was_said", "gone_meanwhile", "put_right_later", "the_very_one", "built_on", "many_in_doubt", "nonsense", "a_full_satchel", "mended"]:
		var before := failures.size()
		call("test_" + test)
		check(ears.mistakes.is_empty(), "the game stumbles: " + ", ".join(ears.mistakes))
		ears.mistakes.clear()
		print(("ok      " if failures.size() == before else "FAILED  ") + test)
	for f in failures:
		printerr("FAILED: " + f)
	quit(0 if failures.is_empty() else 1)


func check(good: bool, what: String) -> void:
	if not good:
		failures.append(what)


func home(gifts: Dictionary, materials := {}, things := []) -> Sim:
	var sim := Sim.new(content, 3)
	sim.resume(preload("res://tests/homes.gd").early(), now)
	var bag: Dictionary = sim.state.bag
	bag.gifts = gifts
	bag.seeds = {}
	bag.materials = materials
	bag.keepsakes = []
	bag.potted = []
	bag.stored_items = things.map(func(id: String) -> Dictionary: return {"id": id, "from_place": "long_sand", "skin": null})
	return sim


## Across the air and back, as the other phone gets it.
func air(what: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(what))


func meet(a: Sim, b: Sim) -> Array:
	var out := [Swap.new(a), Swap.new(b)]
	for i in 2:
		for piece: Dictionary in out[i].bag(content):
			out[1 - i].hear_bag(content, air(piece))
	return out


func tell(from: Swap, to: Swap) -> bool:
	return to.hear(air(from.words()))


func test_agree() -> void:
	var a := home({"ginger": 3})
	var b := home({}, {"glass": 5})
	var s := meet(a, b)
	check(s[0].has_their_bag() and s[1].has_their_bag() and s[1].theirs.size() == 1 and s[0].theirs[0].id == "glass", "each has the other's list")
	check(not s[0].is_anything(), "nothing lies there")
	s[0].be_happy(true)
	check(not s[0].am_happy(), "and nobody can be happy with nothing")
	s[0].set_give(a, 0, 2)
	tell(s[0], s[1])
	s[1].set_give(b, 0, 4)
	tell(s[1], s[0])
	s[0].be_happy(true)
	tell(s[0], s[1])
	check(s[1].are_they_happy() and not s[1].is_agreed(), "one is not enough")
	s[1].be_happy(true)
	tell(s[1], s[0])
	check(s[0].is_agreed() and s[1].is_agreed(), "two are")
	var off: Dictionary = s[0].set_off(a, now)
	check(Presents.held(a, {"kind": "gift", "id": "ginger"}) == 1, "it has left his satchel")
	check(s[1].close_deal(b, air(off.words), now), "it is done")
	var back: Variant = Swap.settle(a, air({"id": off.id}.merged(Swap.gift_for(b, off.id))), off.sent)
	check(back != null and int(a.state.bag.materials.glass) == 4 and int(b.state.bag.gifts.ginger) == 2 and int(b.state.bag.materials.glass) == 1, "both have theirs")
	check(a.state.swaps.waiting.is_empty() and not a.state.friends.has("on_way"), "and nothing is open")


func ready(a: Sim, b: Sim) -> Array:
	var s := meet(a, b)
	s[0].set_give(a, 0, 1)
	s[1].set_give(b, 0, 1)
	tell(s[0], s[1])
	tell(s[1], s[0])
	s[0].be_happy(true)
	s[1].be_happy(true)
	tell(s[0], s[1])
	tell(s[1], s[0])
	return s


func test_change_takes_it_back() -> void:
	var a := home({"ginger": 3})
	var b := home({}, {"glass": 5})
	var s := ready(a, b)
	check(s[0].is_agreed(), "agreed")
	s[1].set_give(b, 0, 2)
	check(not s[1].am_happy() and not s[1].are_they_happy(), "a change takes back both on the phone it is made on")
	check(tell(s[1], s[0]) and not s[0].is_agreed(), "and on the other")
	check(not s[1].close_deal(b, air(s[0].set_off(a, now).words), now), "a deal about how it was is refused")
	s[0].set_ask(0, true)
	check(s[0].ask == [0], "asking")


func test_late_words() -> void:
	var a := home({"ginger": 3})
	var b := home({}, {"glass": 5})
	var s := meet(a, b)
	s[0].set_give(a, 0, 3)
	var old: Dictionary = air(s[0].words())
	s[0].set_give(a, 0, 1)
	tell(s[0], s[1])
	s[1].hear(old)
	check(s[1].get_back == {0: 1}, "older words change nothing")


func test_too_much() -> void:
	var a := home({"ginger": 3}, {"glass": 5, "stone": 1})
	var s := Swap.new(a)
	check(s.set_give(a, 0, 50) and s.give[0] == 3, "no more than there is")
	check(not s.set_give(a, 77, 1) and not s.set_give(a, -1, 1), "and nothing that isn't there")


func test_deal_twice() -> void:
	var a := home({"ginger": 3})
	var b := home({}, {"glass": 5})
	var s := ready(a, b)
	var off: Dictionary = s[0].set_off(a, now)
	check(s[1].close_deal(b, air(off.words), now), "once")
	var had := int(b.state.bag.gifts.ginger)
	check(not Swap.gift_for(b, off.id).is_empty(), "it is remembered, so asking again only gives the same answer")
	check(int(b.state.bag.gifts.ginger) == had, "and moves nothing")
	Swap.settle(a, air({"id": off.id}.merged(Swap.gift_for(b, off.id))), off.sent)
	check(Swap.settle(a, air({"id": off.id}.merged(Swap.gift_for(b, off.id))), {}) == null and int(a.state.bag.materials.glass) == 1, "nor does hearing the answer twice")
	Swap.forget(b, off.id)
	check(Swap.gift_for(b, off.id).is_empty(), "and it can be forgotten")


func test_not_what_was_said() -> void:
	var a := home({"ginger": 3})
	var b := home({}, {"glass": 5})
	var s := ready(a, b)
	var words: Dictionary = air(s[0].set_off(a, now).words)
	for gift: Variant in [{}, {"kind": "gift", "id": "ginger", "many": 3}, {"kind": "seed", "id": "ginger"}, {"kind": "material", "id": "glass"}, "ginger", null]:
		var other := words.duplicate(true)
		other.gift = gift
		check(not s[1].close_deal(b, other, now), "%s isn't what lay there" % [gift])
	check(int(b.state.bag.materials.glass) == 5, "and nothing has moved")


func test_gone_meanwhile() -> void:
	var a := home({"ginger": 3})
	var b := home({}, {"glass": 5})
	var s := ready(a, b)
	b.state.bag.materials.glass = 0
	check(not s[1].close_deal(b, air(s[0].set_off(a, now).words), now) and not b.state.bag.gifts.has("ginger"), "what has gone can't be given, and then nothing comes either")
	a = home({"ginger": 3})
	b = home({}, {"glass": 5})
	s = ready(a, b)
	a.state.bag.gifts.clear()
	check(s[0].set_off(a, now).is_empty() and a.state.swaps.waiting.is_empty(), "on either side")


## The answer was lost, and his things went back into his satchel. He hears of it another day.
func test_put_right_later() -> void:
	var a := home({"ginger": 1})
	var b := home({}, {"glass": 5})
	var s := ready(a, b)
	var off: Dictionary = s[0].set_off(a, now)
	s[1].close_deal(b, air(off.words), now)
	Friends.settle(a, off.sent, false)
	check(int(a.state.bag.gifts.ginger) == 1, "he has it back")
	var kept := Sim.new(content, 4)
	kept.resume(SaveFile.decode(SaveFile.encode(a.state)), now + 86400.0)
	check(Swap.settle(kept, air({"id": off.id}.merged(Swap.gift_for(b, off.id))), {}) != null and not kept.state.bag.gifts.has("ginger") and int(kept.state.bag.materials.glass) == 1, "and it is put right after a day and a restart")
	# He has eaten it meanwhile. Then he has what he was given all the same: nobody is asked for what they haven't got.
	var gone := home({})
	gone.state.swaps = a.state.swaps.duplicate(true)
	check(Swap.settle(gone, air({"id": off.id}.merged(Swap.gift_for(b, off.id))), {}) != null and int(gone.state.bag.materials.glass) == 1, "even if it is gone")


## A cottage somebody has built on is seen and swapped as tall as it is.
func test_built_on() -> void:
	var a := home({}, {}, ["cottage"])
	var b := home({}, {"glass": 5})
	a.state.bag.stored_items[0].merge({"built": 4, "given": {"copper_crab": 1}})
	var s := ready(a, b)
	check(int(s[1].theirs[0].get("built", 1)) == 4, "the other one sees how tall it is")
	var off: Dictionary = s[0].set_off(a, now)
	check(s[1].close_deal(b, air(off.words), now), "it is swapped")
	var got: Array = b.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == "cottage")
	check(got.size() == 1 and Stages.built(got[0]) == 4 and Stages.given(got[0], "copper_crab") == 1, "and as tall with whoever has it now: %s" % [got])


## While a swap is in doubt he makes another pot, and somebody gives him another arch. Those aren't what he swapped away.
func test_the_very_one() -> void:
	var pot := func(up: float) -> Dictionary: return {"id": "clay_pot", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.push(Pottery.lump(), 0.5, 0.0, up)})}
	var arch := func(by: String) -> Dictionary: return {"id": "small_driftwood_arch", "from_place": "long_sand", "skin": null, "by": [by], "built_utc": 77.0}
	for of: Callable in [pot, arch]:
		var one: Dictionary = of.call(0.03 if of == pot else "n_fern")
		var other: Dictionary = of.call(-0.03 if of == pot else "n_hazel")
		var a := home({}, {}, [])
		var b := home({}, {"glass": 5})
		a.state.bag.stored_items = [one.duplicate(true)]
		var s := ready(a, b)
		var off: Dictionary = s[0].set_off(a, now)
		s[1].close_deal(b, air(off.words), now)
		Friends.settle(a, off.sent, false)
		a.state.bag.stored_items.append(other.duplicate(true))
		var kept := Sim.new(content, 4)
		kept.resume(SaveFile.decode(SaveFile.encode(a.state)), now + 86400.0)
		Swap.settle(kept, air({"id": off.id}.merged(Swap.gift_for(b, off.id))), {})
		var left: Array = kept.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == one.id)
		check(left.size() == 1 and Friends.story_of(left[0]) == Friends.story_of(other), "the other %s stays, and only that: %s" % [one.id, left])
		# He has put the first one out by now. Nothing else goes in its place.
		var out := home({}, {}, [])
		out.state.bag.stored_items = [other.duplicate(true)]
		Presents.let_go(out, off.sent.gift)
		check(out.stored_count(one.id) == 1, "another %s isn't taken for it" % one.id)


## The line is bad for a whole evening. Whatever a keeper has let go is still remembered.
func test_many_in_doubt() -> void:
	var a := home({}, {"glass": 8})
	var b := home({"ginger": 8})
	var ids := []
	for i in 8:
		var s := ready(a, b)
		var off: Dictionary = s[0].set_off(a, now + i)
		s[1].close_deal(b, air(off.words), now + i)
		Friends.settle(a, off.sent, false)
		ids.append(off.id)
	for id: String in ids:
		Swap.settle(a, air({"id": id}.merged(Swap.gift_for(b, id))), {})
	check(int(a.state.bag.gifts.get("ginger", 0)) == 8 and int(b.state.bag.materials.glass) == 8 and int(a.state.bag.materials.glass) == 0, "all eight are put right: %s" % [a.state.bag.gifts])


func test_nonsense() -> void:
	var a := home({"ginger": 3}, {"glass": 2})
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var odd := [null, true, -1, 3.7, 1e300, "x", [], {}, [[]], [[0, 1, 2]], [[0, -5]], [["a", "b"]], {"kind": 3}, [{"kind": "bundle", "id": "bundle", "holds": []}], [{"kind": "gift", "id": "ginger", "have": -7}], [null, 4, "z"], INF, "00ab00ab00ab00ab"]
	for round_ in 400:
		var s := Swap.new(a)
		for step in 6:
			var with := {}
			for key: String in ["at", "of", "lines", "c", "t", "give", "ask", "yes", "has", "odd", "id", "gift"]:
				if rng.randf() < 0.7:
					with[key] = odd[rng.randi() % odd.size()]
			if rng.randf() < 0.5:
				with.merge({"at": 0, "of": 1, "lines": [{"kind": "gift", "id": "ginger", "have": 4}]}, true)
			s.hear_bag(content, with)
			s.hear(with)
			s.close_deal(a, with, now)
			Swap.settle(a, with, {})
			Swap.gift_for(a, with.get("id"))
			Swap.forget(a, with.get("id"))
	check(int(a.state.bag.gifts.ginger) == 3 and int(a.state.bag.materials.glass) == 2, "nothing was given for nonsense")


## Every kind of thing there is, many times over: the list still goes across in pieces a guest may send.
func test_a_full_satchel() -> void:
	var a := home({}, {"glass": 999})
	for id: String in content.plants:
		a.state.bag.gifts[id] = 20
		a.state.bag.seeds[id] = 20
	a.state.bag.stored_items = content.objects.keys().filter(func(id: String) -> bool: return id not in [Friends.PARCEL, Bond.SHELL]).map(func(id: String) -> Dictionary: return {"id": id, "from_place": "long_sand", "skin": null})
	var s := Swap.new(a)
	var other := Swap.new(home({}))
	var pieces := s.bag(content)
	for piece: Dictionary in pieces:
		check(JSON.stringify(piece).length() < Party.LONG - 300, "a piece is small enough: %d" % JSON.stringify(piece).length())
		other.hear_bag(content, air(piece))
	check(other.has_their_bag() and other.theirs.size() == s.mine.size() and pieces.size() > 1, "%d things came in %d pieces" % [other.theirs.size(), pieces.size()])
	var n := 0
	while n < s.mine.size() and s.set_give(a, n, 999):
		n += 1
	check(n >= 5 and Presents.fits(Presents.preview(a, s.lines_given())), "and what is given stays within one present: %d" % n)
	check(JSON.stringify(s.words()).length() < 2000, "as does what is said about it")


func test_mended() -> void:
	for bad: Variant in [null, 3, [], {"waiting": 3, "done": {}}, {"waiting": [3, {"id": "x"}], "done": [{"id": "00ab00ab00ab00ab", "t_utc": "a"}]}]:
		var state := {"swaps": bad}
		Swap.mend(state, PackedStringArray())
		check(state.swaps == {"waiting": [], "done": []}, "%s is mended: %s" % [bad, state.swaps])
