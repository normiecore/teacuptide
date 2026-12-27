extends SceneTree
## Nothing is lost, doubled or changed on its way from one home to another, whatever happens in between: two homes give each
## other things in every way there is, in any order, and everything is counted after every step.
##   LIVES=200 godot --headless --path game -s res://tests/gifts_kept_test.gd

const NOW := 1798000000.0
const PretendLock := preload("res://tests/pretend_lock.gd")

var content := Content.new()
var fails := 0
var rng := RandomNumberGenerator.new()
var now := NOW
var homes := []
var pals := []  ## Each one's friend, who is the other.
var live := []  ## On its way in a visit: {from, sent, there}. `there` once the other has it and the giver hasn't heard.
var late := []  ## The same once the giver has given up on an answer.
var twice := {}  ## Of these there may be as many more.
var said := []


func check(good: bool, what: String) -> void:
	if not good:
		fails += 1
		if fails < 20:
			printerr("FAILED: " + what)


func _init() -> void:
	Visits.switched_on = true
	the_very_one()
	as_it_was()
	built_on()
	left_as_tall()
	picked_and_wild()
	var lives := int(OS.get_environment("LIVES")) if OS.has_environment("LIVES") else 25
	for n in lives:
		if fails == 0:
			live_through(n)
	print("Gifts kept test %s" % ("passed" if fails == 0 else "failed"))
	quit(int(fails > 0))


func home(who: String) -> Sim:
	var sim := Sim.new(content, hash(who))
	var state := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	state.save_id = "id-" + who
	sim.resume(state, NOW)
	sim.state.friends.name = "n_fern" if who == "ann" else "n_wren"
	Kitchen.ensure(sim)
	MakeSpace.ensure(sim)
	Visits.take_lock(sim, PretendLock.new_lock())
	var grown := int(content.rules.growth_stages)
	var bag: Dictionary = sim.state.bag
	bag.gifts = {"ginger": 4, "pigface": 1, "taro": 1200}
	bag.seeds = {"taro": 12, "banksia": 2, "mango": 1}
	bag.materials.merge({"driftwood": 1057, "stone": 3, "fibre": 0, "glass": 6}, true)
	bag.keepsakes = ["k_spoon", "plate:wave:4", "s_teapot", "k_spoon"]
	bag.potted = []
	for i in 5:
		bag.potted.append({"id": ["taro", "mango"][i % 2], "stage": mini(i, grown), "cared_this_stage": i == 1, "stage_ready_utc": 100.0 * i if i < grown else null, "gift_ready_utc": null if i < grown else 50.0,
			"from_place": "green_pool", "planted_utc": NOW - 1000.0 * i, "memory": null})
	bag.stored_items = []
	for id: String in ["rug", "rug", "bench", "lantern", "hut", "clay_vase", "clay_vase", "clay_plate", "feeder", "patchwork_cushion", "deep_bell", "painting", "clay_nest", "small_sandcastle"]:
		var i: int = bag.stored_items.size()
		bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": ["pigface", "banksia", null][i % 3] if id in ["rug", "bench"] else null, "memory": null, "placed_utc": NOW - i, "placed_at": "long_sand"})
		match id:
			"clay_vase", "clay_plate": bag.stored_items[-1].look = Pottery.tidy({"rings": Pottery.form("plate", "japan"), "glaze": "white", "bands": [[0.1 * i, "white"]]})
			"feeder": bag.stored_items[-1].look = Workshop.tidy({}).merged({"food": ["taro"], "left": ["taro"]}, true)
			"patchwork_cushion": bag.stored_items[-1].merge({"by": ["n_fern", "", "n_wren"], "built_utc": NOW - 5.0, "sewn": "a0b1".repeat(12) + "c2"})
			"small_sandcastle": bag.stored_items[-1].merge({"by": ["n_fern"], "built_utc": NOW - 50.0})
			"clay_nest": bag.stored_items[-1].merge({"egg": true, "look": {}})
			"painting": bag.stored_items[-1].look = {"painting": "p1"}
	sim.state.kitchen.dishes = {"pot_luck": 2}
	return sim


# --- Counting -----------------------------------------------------------------------------------------------------


## One line of a present, or one thing of somebody's own, as what nobody may lose: which, how it looks, how far it has grown.
func put(into: Dictionary, line: Dictionary, times := 1) -> void:
	var own: Dictionary = line.get("item", line)
	var what: String = line.kind + " " + line.id
	if line.kind == "stored":
		what += JSON.stringify([own.get("skin"), Friends.story_of(own), own.get("egg", false), own.get("look", {}).get("painting", "")], "", true)
	elif line.kind == "potted":
		what += JSON.stringify([int(line.plant.stage), line.plant.cared_this_stage, line.plant.from_place, int(line.plant.planted_utc)])
	into[what] = int(into.get(what, 0)) + Presents.many(line) * times


func in_bag(sim: Sim, into := {}, unopened := true) -> Dictionary:
	var bag: Dictionary = sim.state.bag
	for kind: Array in [["gift", bag.gifts], ["seed", bag.seeds], ["material", bag.materials], ["dish", sim.state.kitchen.dishes]]:
		for id: String in kind[1]:
			if int(kind[1][id]) != 0:
				into[kind[0] + " " + id] = int(into.get(kind[0] + " " + id, 0)) + int(kind[1][id])
	for id: String in bag.keepsakes:
		put(into, {"kind": "keepsake", "id": id})
	for plant: Dictionary in bag.potted:
		put(into, {"kind": "potted", "id": plant.id, "plant": plant})
	for item: Dictionary in bag.stored_items:
		if item.id == Friends.PARCEL:
			for line: Dictionary in Presents.lines(item.gift) if unopened else []:
				put(into, line)
		elif item.id != Visits.HALF:
			put(into, {"kind": "stored", "id": item.id, "item": item})
	return into


func everything() -> Dictionary:
	var out := {}
	for sim: Sim in homes:
		in_bag(sim, out)
		for item: Dictionary in Rooms.items(sim):
			if item.id == Friends.PARCEL:
				for line: Dictionary in Presents.lines(item.gift):
					put(out, line)
		for piece: Dictionary in sim.state.friends.get("on_way", []):
			put(out, piece)
	for one: Dictionary in live + late:  # In both homes until the giver hears of it.
		if one.there:
			for line: Dictionary in Presents.lines(one.sent.gift):
				put(out, line, -1)
	for i in 2:
		var d := Visits.of(homes[i])
		var read: Dictionary = Visits.of(homes[1 - i]).door
		var left: Array = d.back.duplicate()
		for pal: Dictionary in d.pals:
			left.append_array(pal.acts.filter(func(a: Dictionary) -> bool: return a.do == "gift").map(func(a: Dictionary) -> Dictionary: return a.merged({"slot": pal.slot})))
		for act: Dictionary in left:
			var place: Dictionary = read.get(str(int(act.slot)), {})
			if place.get("code") != d.code or int(place.n) < int(act.n):  # Otherwise it is found, and the giver hasn't heard.
				for line: Dictionary in Presents.lines(act.gift):
					put(out, line)
	for what: String in out.keys():
		out[what] -= twice.get(what, 0)
		if out[what] == 0:
			out.erase(what)
	return out


func differs(a: Dictionary, b: Dictionary) -> String:
	var out := PackedStringArray()
	for what: String in a.merged(b):
		if a.get(what, 0) != b.get(what, 0):
			out.append("%s: %d, now %d" % [what.left(200), a.get(what, 0), b.get(what, 0)])
	return "; ".join(out)


# --- One of many lives --------------------------------------------------------------------------------------------


func live_through(n: int) -> void:
	rng.seed = n
	now = NOW
	live = []
	late = []
	said = []
	twice = {}
	homes = [home("ann"), home("ben")]
	pals = [{}, {}]
	for i in 2:
		pals[i] = Visits.add_pal(homes[i], Visits.of(homes[1 - i]).code, homes[1 - i].state.friends.name, now)
		pals[i].slot = 0
		Visits.greet(pals[i], now)
	for i in 2:
		carry(i)
	var before := everything()
	for step in 150:
		now += rng.randf_range(1.0, 4000.0)
		var i := rng.randi() % 2
		var what: String = ["send", "send", "arrive", "arrive", "answer", "drop", "late", "open", "open", "leave", "leave", "carry", "carry", "hear", "close", "mend", "let_go", "put_away"][rng.randi() % 18]
		said.append("%s %d" % [what, i])
		call("_" + what, i)
		var after := everything()
		check(after == before, "life %d, after %s: %s" % [n, " ".join(said.slice(-6)), differs(before, after)])
		if fails > 0:
			return


func lines_of(sim: Sim) -> Array:
	var all := Presents.in_satchel(sim).filter(func(l: Dictionary) -> bool: return l.why == "")
	var out := []
	for i in rng.randi_range(1, 13):
		if all.is_empty():
			break
		var of: Dictionary = all.pop_at(rng.randi() % all.size())
		var line := {"kind": of.kind, "id": of.id, "many": [1, of.have, rng.randi_range(1, of.have)][rng.randi() % 3]}
		if of.has("key") and rng.randi() % 4 > 0:
			line.key = of.key
		out.append(line)
	return out


func bundle(lines: Array) -> Dictionary:
	return {"kind": Presents.BUNDLE, "id": Presents.BUNDLE, "holds": lines}


func _send(i: int) -> void:
	var sent := Friends.send_off(homes[i], bundle(lines_of(homes[i])))
	if not sent.is_empty():
		live.append({"from": i, "sent": sent, "there": false})


func _arrive(_i: int) -> void:
	for one: Dictionary in live + late:
		if not one.there and rng.randi() % 2 == 0:
			var to: Sim = homes[1 - one.from]
			one.there = not Friends.leave_parcel(to, JSON.parse_string(JSON.stringify(one.sent.gift)), Vector2i(rng.randi_range(0, 6), rng.randi_range(0, 6)), "n_fern", now).is_empty()
			if one.there and late.has(one):  # They say so, and the giver has it still.
				_give_up(one)
			return


## The giver hears whether it came.
func _answer(_i: int) -> void:
	if not live.is_empty():
		var one: Dictionary = live.pop_at(rng.randi() % live.size())
		Friends.settle(homes[one.from], one.sent, one.there)


## The line drops before that.
func _drop(_i: int) -> void:
	if live.is_empty():
		return
	var one: Dictionary = live.pop_at(rng.randi() % live.size())
	Friends.settle(homes[one.from], one.sent, false)
	late.append(one)
	_late(0)


func _late(_i: int) -> void:
	for one: Dictionary in late.duplicate():
		if one.there:
			_give_up(one)
		elif rng.randi() % 3 == 0:  # It never came.
			late.erase(one)


## What the giver has used or given on in the meantime can't be had back. That is the only way there are ever two of a thing.
func _give_up(one: Dictionary) -> void:
	var had := in_bag(homes[one.from], {}, false)
	Friends.let_go(homes[one.from], one.sent.gift)
	late.erase(one)
	var gone := {}
	for line: Dictionary in Presents.lines(one.sent.gift):
		put(gone, line)
	var has := in_bag(homes[one.from], {}, false)
	for what: String in gone:
		var left: int = had.get(what, 0) - has.get(what, 0)
		check(left == mini(gone[what], had.get(what, 0)), "all of it that is there goes: %s, %d of %d" % [what, left, had.get(what, 0)])
		twice[what] = twice.get(what, 0) + gone[what] - left


func _open(i: int) -> void:
	var there: Array = homes[i].state.home.items.filter(func(t: Dictionary) -> bool: return t.id == Friends.PARCEL)
	if there.is_empty():
		return
	var parcel: Dictionary = there[rng.randi() % there.size()]
	var wanted := range(Presents.lines(parcel.gift).size()).filter(func(_n: int) -> bool: return rng.randi() % 3 > 0)
	Presents.take_out(homes[i], parcel, wanted)
	if rng.randi() % 3 == 0:  # A second touch, before the page has gone.
		Presents.take_out(homes[i], parcel, wanted)


func _leave(i: int) -> void:
	Visits.leave_gift(homes[i], pals[i], bundle(lines_of(homes[i])), Vector2i(2, 4), now, rng.randi() % 2 == 0)


func note(i: int) -> String:
	Visits.claim(homes[i], pals[i], 0)
	return Visits.note(homes[i], pals[i], {"kind": "moss"})


## A note is found, perhaps twice.
func _carry(i: int) -> void:
	if Visits.is_settling(homes[i], Visits.of(homes[1 - i]).code):
		return
	var text := note(i)
	for times in 1 + rng.randi() % 2:
		Visits.read_note(homes[1 - i], 0, text, now)


func carry(i: int) -> void:
	_carry(i)


func gate(whose: int) -> Dictionary:
	return Visits.read_gate(Visits.gate_of(homes[whose]), homes[1 - whose], Visits.of(homes[whose]).code)


func _hear(i: int) -> void:
	Visits.take_read(homes[i], pals[i], gate(1 - i))


## The game is closed and opened again.
func _close(i: int) -> void:
	for one: Dictionary in live.duplicate():
		if one.from == i and one.there:  # Closed before the answer: both have it. That is known, so here the answer comes first.
			live.erase(one)
			Friends.settle(homes[i], one.sent, true)
	live = live.filter(func(one: Dictionary) -> bool: return one.from != i)
	late = late.filter(func(one: Dictionary) -> bool: return one.from != i)
	var again := Sim.new(content, rng.randi())
	var state: Dictionary = SaveFile.decode(SaveFile.encode(Rooms.whole(homes[i])))
	Mend.home(state, content, now)
	again.resume(state, now)
	Friends.bring_all_back(again)
	homes[i] = again
	pals[i] = Visits.pals(again)[0]


func _mend(i: int) -> void:
	var state: Dictionary = homes[i].state.duplicate(true)
	check(Mend.home(state, content, now).is_empty(), "nothing to mend: %s" % [Mend.home(homes[i].state.duplicate(true), content, now)])


## Friends no longer, and then again. What was left there comes back unless it was found.
func _let_go(i: int) -> void:
	var sim: Sim = homes[i]
	Visits.let_go(sim, pals[i])
	if rng.randi() % 2 == 0:
		for b: Dictionary in Visits.of(sim).back.duplicate():
			Visits.bring_back(sim, b, gate(1 - i).read)
	pals[i] = Visits.add_pal(sim, Visits.of(homes[1 - i]).code, "n_wren", now)
	pals[i].slot = 0
	Visits.greet(pals[i], now)


## A parcel into the satchel as it is, as when the house it stands in is emptied, and out again.
func _put_away(i: int) -> void:
	var sim: Sim = homes[i]
	for item: Dictionary in sim.state.home.items.duplicate():
		if item.id == Friends.PARCEL and rng.randi() % 3 == 0:
			sim.put_away(item)
	if sim.stored_count(Friends.PARCEL) > 0:
		var to: Variant = Friends.room_for(sim, Friends.PARCEL, Vector2i(4, 4))
		if to != null:
			sim.place_stored(Friends.PARCEL, to, 0, now)


# --- One thing at a time ------------------------------------------------------------------------------------------


## Whoever hears late that it did arrive gives up that very one, and not another of its kind.
func the_very_one() -> void:
	for line: Dictionary in [{"kind": "stored", "id": "clay_vase"}, {"kind": "stored", "id": "rug"}]:
		for last in 2:
			var sim := home("ann")
			var all: Array = sim.state.bag.stored_items.filter(func(t: Dictionary) -> bool: return t.id == line.id)
			var sent := Friends.send_off(sim, line.merged({"key": Sim.look_key(all[last])}))
			Friends.settle(sim, sent, false)
			sim.state.bag.stored_items.append(sim.state.bag.stored_items.pop_at(sim.state.bag.stored_items.find(all[1 - last])))
			check(Friends.let_go(sim, sent.gift) and sim.state.bag.stored_items.has(all[1 - last]) and not sim.state.bag.stored_items.has(all[last]), "the %s that was given is the one that goes" % line.id)
			check(not Friends.let_go(sim, sent.gift) and sim.state.bag.stored_items.has(all[1 - last]), "and no other instead of it")


## What a friend who was out never found is the giver's again just as it was, with where it came from and what it has seen, also
## after the game was closed. None of that is in the note.
func as_it_was() -> void:
	for sent_before: bool in [false, true]:
		homes = [home("ann"), home("ben")]
		var sim: Sim = homes[0]
		var bench := {"id": "bench", "from_place": "green_pool", "skin": null, "memory": "first_whale", "placed_utc": NOW - 900000.0, "placed_at": "green_pool"}
		sim.state.bag.stored_items = [bench.duplicate()]
		var pal := Visits.add_pal(sim, Visits.of(homes[1]).code, "n_wren", NOW)
		sim.state.bag.stored_items = [bench.duplicate()]
		check(Visits.leave_gift(sim, pal, bundle([{"kind": "stored", "id": "bench"}, {"kind": "seed", "id": "taro", "many": 3}]), Vector2i(2, 4), NOW), "a bench is left")
		if sent_before:
			Visits.claim(sim, pal, 0)
		check(not "whale" in Visits.note(sim, pal, {}) and not "green_pool" in Visits.note(sim, pal, {}), "the note doesn't say where the bench has been")
		var again := Sim.new(content, 3)
		var state: Dictionary = SaveFile.decode(SaveFile.encode(sim.state))
		check(Mend.home(state, content, NOW).is_empty(), "nothing to mend")
		again.resume(state, NOW)
		Visits.let_go(again, Visits.pals(again)[0])
		for b: Dictionary in Visits.of(again).back.duplicate():
			check(Visits.bring_back(again, b, {}), "it wasn't found")
		var back: Array = again.state.bag.stored_items
		check(back.size() == 1 and JSON.stringify(back[0], "", true) == JSON.stringify(JSON.parse_string(JSON.stringify(bench)), "", true) and int(again.state.bag.seeds.taro) == 12, "it is as it was: %s" % [back])


## A cottage somebody has built on is as tall with whoever gets it, with what already went into its next stage, and the giver
## hearing late gives up that one and not a plain one.
func built_on() -> void:
	for built: int in [2, 3, 5]:
		var ann := home("ann")
		var ben := home("ben")
		var given := {} if built == 5 else {"driftwood": 2}
		var tall := _cottage(ann, built, given)
		var sent := Friends.send_off(ann, {"kind": "stored", "id": "cottage", "key": Sim.look_key(tall)})
		Friends.receive(ben, Presents.tidy(content, JSON.parse_string(JSON.stringify(sent.gift))))
		var kept := Sim.new(content, 3)
		kept.resume(SaveFile.decode(SaveFile.encode(Rooms.whole(ben))), NOW)
		var got := _cottages(kept)
		check(got.size() == 1 and Stages.built(got[0]) == built and got[0].get("given", {}).keys() == given.keys(), "a cottage at stage %d arrives as it was: %s" % [built, got])
		check(built == 5 or got.size() == 1 and Stages.given(got[0], "driftwood") == 2, "with what went into the next stage")
		Friends.settle(ann, sent, false)
		check(_cottages(ann).size() == 1 and Stages.built(_cottages(ann)[0]) == built and Loft.has_loft(ann, _cottages(ann)[0]) == (built >= 3), "and it is the giver's again if nobody answered")
		_cottage(ann, 1, {})
		Friends.let_go(ann, sent.gift)
		check(_cottages(ann).map(Stages.built) == [1], "a late answer takes the one that was given: %s" % [_cottages(ann).map(Stages.built)])


## Left for a friend who is out, it comes as tall. Games from before cottages could grow don't read such a note, so that it
## waits at the door until they are brought up to date.
func left_as_tall() -> void:
	homes = [home("ann"), home("ben")]
	pals = [Visits.add_pal(homes[0], Visits.of(homes[1]).code, "n_wren", NOW), Visits.add_pal(homes[1], Visits.of(homes[0]).code, "n_fern", NOW)]
	check(JSON.parse_string(note(0)).v == 1.0, "older games read an ordinary note")
	var tall := _cottage(homes[0], 4, {"copper_crab": 1})
	check(Visits.leave_gift(homes[0], pals[0], {"kind": "stored", "id": "cottage", "key": Sim.look_key(tall)}, Vector2i(2, 4), NOW), "a tall cottage is left")
	var text := note(0)
	check(JSON.parse_string(text).v == 2.0, "but not this one")
	check(Visits.read_note(homes[1], 0, text, NOW).get("gifts") == 1, "this game does")
	var parcel: Dictionary = homes[1].state.home.items.filter(func(t: Dictionary) -> bool: return t.id == Friends.PARCEL).back()
	Friends.open_parcel(homes[1], parcel)
	var got := _cottages(homes[1])
	check(got.size() == 1 and Stages.built(got[0]) == 4 and Stages.given(got[0], "copper_crab") == 1, "and it is as tall: %s" % [got])


func _cottage(sim: Sim, built: int, given: Dictionary) -> Dictionary:
	var out := {"id": "cottage", "from_place": "long_sand", "skin": null, "uid": 900 + built}
	if built > 1:
		out.built = built
	if not given.is_empty():
		out.given = given
	sim.state.bag.stored_items.append(out)
	Rooms.number_of(sim, out)
	Loft.raise(sim, out)
	for n: String in Rooms.all(sim):
		Rooms.all(sim)[n].items = []  # What stands in it would keep it from being given.
	return out


func _cottages(sim: Sim) -> Array:
	return sim.state.bag.stored_items.filter(func(t: Dictionary) -> bool: return t.id == "cottage")


## What was picked, dug up or cleared goes back, once and all of it, or not at all. Whoever does it again and again, uses some
## of it, or opens the home again in between, never has more than one plant and what it bore, and never less.
func picked_and_wild() -> void:
	for n in 40:
		rng.seed = n
		var sim := home("ann")
		var clock := NOW + 10.0
		var place := "long_sand"
		var wild: Array = Patches.AT[place].keys().filter(func(id: String) -> bool: return Wild.kind_of(sim, place, id) not in ["", Wild.GRASS])
		sim.state.places.get_or_add(place, {"refills_utc": 0.0, "spots": [], "visits": 1})
		var plant := MakeSpace.set_down(sim, "taro", Friends.room_for(sim, "stool", Vector2i(3, 3)), clock)
		if plant.is_empty():
			check(false, "a taro is planted")
			return
		plant.merge({"stage": int(content.rules.growth_stages), "stage_ready_utc": null, "gift_ready_utc": clock - 1.0}, true)
		var picks := []
		var steps := []
		var more := {}  # What there is beyond the start: a seed or a flower that can be had for a plant's time.
		for step in 60:
			clock += rng.randf_range(0.0, 200.0)  # Nothing grows again in this time.
			var was := in_bag(sim)
			var plants: int = plants_of(sim, place, wild)
			var what := rng.randi() % 9
			var id: String = wild[rng.randi() % wild.size()]
			var made := 0  ## Plants that may come or go: a cleared one leaves its seed.
			match what:
				0, 1:
					var got := sim.pick(plant, clock)
					if not got.is_empty():
						picks.append(got)
						more.taro = more.get("taro", 0) + 1
						check(more.taro == 1, "life %d: borne once" % n)
				2, 3:
					var gifts: int = sim.state.bag.gifts.get("taro", 0)
					for got: Dictionary in picks.duplicate():
						if Growing.unpick(sim, plant, got):
							more.taro -= 1
							check(more.taro == 0 and sim.has_gift(plant, clock) and int(sim.state.bag.gifts.get("taro", 0)) == gifts - int(got.n), "life %d: back on the plant, once" % n)
							check(not Growing.unpick(sim, plant, got), "life %d: and not again" % n)
							gifts -= int(got.n)
				4:
					var dug := Wild.dig_up(sim, place, id, clock)
					if not dug.is_empty():
						steps.append(dug)
				5:
					var cleared := Wild.clear(sim, place, id, clock)
					if not cleared.is_empty():
						steps.append(cleared)
						made = -int(cleared.got.get("seeds", 0))
				6:
					Wild.put_back(sim, place, id, clock)
				7:
					if not steps.is_empty():  # Only ever the last, as the button goes once something else is done.
						var last: Dictionary = steps.pop_back()
						if Wild.is_gone(sim, place, last.id) and not Wild.is_young(sim, place, last.id) and Wild.undo(sim, last):
							made = int(last.get("got", {}).get("seeds", 0))
							check(not last.has("potted") or not Wild.undo(sim, last), "life %d: not twice" % n)
				8:
					var state: Dictionary = SaveFile.decode(SaveFile.encode(sim.state))
					check(Mend.home(state, content, clock).is_empty(), "life %d: nothing to mend" % n)
					sim = Sim.new(content, 3)
					sim.resume(state, clock)
					plant = sim.by_uid(int(plant.uid))
					steps.clear()  # Whatever could be undone is forgotten with the game.
					picks.clear()
			check(plants_of(sim, place, wild) == plants + made, "life %d, %d: %d plants, then %d" % [n, what, plants, plants_of(sim, place, wild)])
			var has := in_bag(sim)
			for thing: String in was.merged(has):
				if thing.begins_with("stored") or thing.begins_with("keepsake") or thing.begins_with("dish") or thing.begins_with("material"):
					check(was.get(thing, 0) == has.get(thing, 0), "life %d: %s is as it was" % [n, thing])
			if fails > 0:
				return


## Those that stand there and those in the satchel.
func plants_of(sim: Sim, place: String, wild: Array) -> int:
	return sim.state.bag.potted.size() + sim.state.home.plants.size() + wild.filter(func(id: String) -> bool: return not Wild.is_gone(sim, place, id)).size()
