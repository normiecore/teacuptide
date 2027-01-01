extends "res://tests/months.gd"
## Several homes whose players are friends, living side by side for weeks on one clock. Each plays its days as months.gd
## does. In between they visit: presents in company, presents left while the other is out (by the rules in core/visits.gd and
## a pretend iCloud), presents given back, swaps, fruit from each other's islands in the ground and in the pot. The line
## drops, answers are lost, the game is closed at bad moments, and people stay away for weeks. Not one of the tests, because
## it takes minutes; friends_weeks_test.gd is the short one of these. Draws nothing. Run with:
##   HOMES=3 SEED=1 DAYS=70 godot --headless --path game -s res://tests/friends_months.gd
## SEEDS=n plays so many times over, FROM=a.json,b.json starts the first homes in saved ones (OLD=n: in all of tests/homes from the n-th on, two at a
## time), ROUGH=1 lets three times as many swaps go wrong, LOG=1 prints what they do with each other. Ends with 1 if there was a fault.
##
## Some things are marked: a pot with a shape of its own, or a thing with names and a moment of its own on it. Each has to be in
## exactly one place, as good as new, every day. Twice is right only while a swap or a note is still in doubt, or where the
## games say so: when the line dropped and the game was closed before it was known, the giver has it too.

const PretendLock := preload("res://tests/pretend_lock.gd")
const MARKED := ["small_sandcastle", "small_driftwood_arch", "small_lantern_string", "small_feast_table", "patchwork", "patchwork_cushion"]
const NAMES := ["n_fern", "n_hazel", "n_pip", "n_robin", "n_poppy", "n_teal"]


class Somebody:
	var sim: Sim
	var id := ""
	var r := RandomNumberGenerator.new()
	var kind := {}
	var n := 0
	var back_on := 0  ## The day they play again.
	var at_gate := {}  ## uid of a friend: whether their gate was seen since the game was opened.
	var sent_after := {}
	var kept := 0  ## When this home was last kept in iCloud.
	var gone := false  ## Whether nothing is kept since the game was opened.
	var other := {}  ## Another home of theirs, as it was left: {sim, kind}. Only the first of them has two, with HOPS=1.


var rough := OS.has_environment("ROUGH")
var hops := OS.has_environment("HOPS")  ## The first of them goes back and forth between two homes, and friends come along.
var people: Array[Somebody] = []
var luck := RandomNumberGenerator.new()
var cloud := {}  ## What is in iCloud: {id: {text, saved, whose}}.
var marks := {}  ## {mark: how it was made}
var copied := {}  ## Marks that are there twice for a reason: {mark: why}.
var happened := {}  ## What happened, and how often.
var today := 0
var most_size := {}


func _initialize() -> void:
	OS.add_logger(ear)
	Visits.switched_on = true
	Friends.switched_on = true
	var first := int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1
	var seeds := int(OS.get_environment("SEEDS")) if OS.has_environment("SEEDS") else 1
	var homes := int(OS.get_environment("HOMES")) if OS.has_environment("HOMES") else 3
	var days := int(OS.get_environment("DAYS")) if OS.has_environment("DAYS") else 70
	var from := Array(OS.get_environment("FROM").split(",", false))
	if OS.has_environment("OLD"):
		from = saved_homes().slice(int(OS.get_environment("OLD")))
		for i in range(0, from.size(), 2):
			together(first + i, homes, days, from.slice(i, i + 2))
	else:
		for i in seeds:
			together(first + i, homes, days, from)
	finish()


func finish() -> void:
	for what: String in faults:
		printerr("FAILED: %s (%d times, first %s)" % [what, faults[what][0], faults[what][1]])
	print("Friends for months: %d faults" % faults.size())
	quit(1 if faults.size() else 0)


func note(what: String, more := "") -> void:
	happened[what] = int(happened.get(what, 0)) + 1
	if OS.has_environment("LOG"):
		print("  day %d: %s %s" % [today, what, more])


# --- Whose turn it is -----------------------------------------------------------------------------------------------------


## From here on this one plays. What the game remembers of the last garden it looked at is forgotten.
func be(one: Somebody) -> Sim:
	sim = one.sim
	r = one.r
	kind = one.kind
	Land.forget()
	House.forget()
	Groundwork._known_of = []
	return sim


## Closed and opened again, from what is on the disk.
func reopen_home(one: Somebody, how: String) -> void:
	be(one)
	var when := "%s, day %d, %s" % [one.id, today, how]
	look_over(when)
	var had := ledger()
	var text := SaveFile.encode(Rooms.whole(sim))
	one.sim = Sim.new(content, luck.randi())
	be(one)
	sim.by_night = light_at(t) == "night"
	sim.by_dusk = light_at(t) == "dusk"
	sim.resume(SaveFile.decode(text), t)
	still_there(had, "while away", when)
	Friends.bring_all_back(sim)
	one.at_gate = {}
	one.sent_after = {}
	one.kept = 0
	if luck.randf() < 0.3:  # As after another home was open here.
		for pal: Dictionary in Visits.pals(sim):
			pal.sent = -1


# --- Some weeks -----------------------------------------------------------------------------------------------------------


func together(seed_value: int, homes: int, days: int, from: Array) -> void:
	var began_at := Time.get_ticks_msec()
	luck.seed = hash(["friends", seed_value])
	seed(seed_value)  # Swaps are numbered with it.
	people = []
	cloud = {}
	marks = {}
	copied = {}
	doubt = {}
	happened = {}
	most_size = {}
	var began := START - fposmod(START + GameClock.zone(), DAY) + 17.0 * H
	t = began
	for i in homes:
		var one := Somebody.new()
		one.id = "home %d of seed %d%s" % [i, seed_value, ", " + str(from[i]).get_file() if i < from.size() else ""]
		one.r.seed = hash(["friends", seed_value, i])
		one.kind = KINDS[["daily", "daily", "glance", "decorate"][i % 4]].duplicate()
		one.sim = Sim.new(content, seed_value * 10 + i)
		be(one)
		if i < from.size():
			sim.state = SaveFile.decode(FileAccess.get_file_as_string(from[i]))
			Mend.home(sim.state, content, began)
			sim.resume(sim.state, began)
		else:
			sim.start_new(began)
			sim.mark_seen("water")
			sim.care(sim.state.home.plants[0], began)
		sim.state.save_id = "friend-%d-%d" % [seed_value, i]
		sim.state.friends.name = NAMES[i]
		var open := Marshalls.raw_to_base64(str([seed_value, i]).sha256_buffer())
		Visits.take_lock(sim, {"open": open, "shut": PretendLock._shut(open)})
		people.append(one)
	for a: Somebody in people:
		round_for(a, false)
	for i in people.size():
		for j in i:  # The later one types the code of the one before.
			be(people[i])
			var gate := Visits.read_gate(cloud[Visits.home_record(Visits.of(people[j].sim).code)].text, sim, Visits.of(people[j].sim).code)
			Visits.knock(sim, Visits.of(people[j].sim).code, gate, t)
	for go in 3:
		for a: Somebody in people:
			round_for(a, false)
			for k: Dictionary in Visits.knocks(sim).duplicate():
				Visits.let_in(sim, k.code, t)
	for a: Somebody in people:
		if people.any(func(b: Somebody) -> bool: return b != a and not Visits.friends(a.sim).any(func(p: Dictionary) -> bool: return p.code == Visits.of(b.sim).code)):
			fault("not everybody is friends", a.id)
	if hops:
		begin_another(people[0], seed_value)
	var was := sizes()
	for day in days:
		today = day
		for i in people.size():
			var one: Somebody = people[i]
			t = began + day * DAY + i * 1200.0 + luck.randf() * 600.0
			if day < one.back_on:
				continue
			if luck.randf() < 0.015:
				one.back_on = day + luck.randi_range(8, 24)
				note("away for weeks", one.id)
				continue
			a_day(one)
		t = began + day * DAY + 5.0 * H
		for i in people.size():
			for j in people.size():
				if i != j and day >= people[i].back_on and day >= people[j].back_on and luck.randf() < 0.5 / people.size():
					in_company(people[i], people[j])
		for one: Somebody in people:
			if day >= one.back_on and luck.randf() < 0.8:
				t += 60.0
				round_for(one)
		follow_marks("day %d of seed %d" % [day, seed_value])
	put_right()
	follow_marks("the end of seed %d" % seed_value, true)
	for one: Somebody in people:
		be(one)
		look_over(one.id + ", at the end")
		if not Unfold.knows(sim, Fruits.PART) and days >= 60:
			fault("no fruit of their own after %d days" % days, one.id)
		turn_out(one.id)
	print("seed %d: %d homes, %d days, %d marked things, %.0f s" % [seed_value, homes, days, marks.size(), (Time.get_ticks_msec() - began_at) / 1000.0])
	print("  what happened: %s" % [happened])
	print("  fruit: %s" % [people.map(func(p: Somebody) -> String: return "%s has %s, grew %s, cooked %s" % [p.id.get_slice(" of", 0), Fruits.own(p.sim), p.kind.get("grew", {}).keys(), p.kind.get("ate", {}).keys()])])
	print("  letters at the start: %s\n  at the end: %s\n  most: %s" % [was, sizes(), most_size])


## How long each part that has to do with friends is, as text.
func sizes() -> Array:
	return people.map(func(p: Somebody) -> Dictionary:
		var out := {}
		var f: Dictionary = p.sim.state.friends
		var away: Dictionary = f.get("away", {})
		for part: String in away:
			if away[part] is Array:
				out[part] = [away[part].size(), JSON.stringify(away[part]).length()]
		for pal: Dictionary in away.get("pals", []):
			out.acts = maxi(out.get("acts", 0), pal.acts.size())
		for part: String in ["waiting", "done"]:
			out[part] = [p.sim.state.swaps[part].size(), JSON.stringify(p.sim.state.swaps[part]).length()]
		out.guests = JSON.stringify(p.sim.state.get("guests", {})).length()
		out.friends = JSON.stringify(f).length()
		out.whole = SaveFile.encode(p.sim.state).length()
		for key: String in out:
			var n: int = out[key][0] if out[key] is Array else out[key]
			most_size[key] = maxi(int(most_size.get(key, 0)), n)
		return out)


# --- Two homes of one player ------------------------------------------------------------------------------------------------


func begin_another(one: Somebody, seed_value: int) -> void:
	be(one)
	var next := Sim.new(content, seed_value * 10 + 7)
	next.start_new(t)
	next.mark_seen("water")
	next.care(next.state.home.plants[0], t)
	next.state.save_id = one.sim.state.save_id + "-b"
	PlayerId.same_player(one.sim.state, next.state)
	one.other = {"sim": next, "kind": KINDS.daily.duplicate()}


## Leaves the home that is open for the other, by way of the disk, as backup.gd and main.gd do.
func hop(one: Somebody) -> void:
	be(one)
	var friends := Visits.pals(sim).map(func(p: Dictionary) -> Array: return [p.code, int(p.uid), p.acts.size()])
	var had := ledger()
	sim.tick(t)
	var left := SaveFile.decode(SaveFile.encode(Rooms.whole(sim)))
	var next := Sim.new(content, luck.randi())
	var to := SaveFile.decode(SaveFile.encode(Rooms.whole(one.other.sim)))
	Along.hand_on(left, to, content)
	var said := Mend.home(to, content, t)
	if not said.is_empty():
		fault("friends came along damaged: %s" % [said], one.id)
	var rest := Sim.new(content, luck.randi())
	rest.state = left
	var other := {"sim": rest, "kind": one.kind}
	one.sim = next
	one.kind = one.other.kind
	one.other = other
	be(one)
	sim.by_night = light_at(t) == "night"
	sim.by_dusk = light_at(t) == "dusk"
	sim.resume(to, t)
	if Visits.pals(sim).map(func(p: Dictionary) -> Array: return [p.code, int(p.uid), p.acts.size()]) != friends:
		fault("not everybody came along", "%s, day %d" % [one.id, today])
	one.at_gate = {}
	one.sent_after = {}
	one.kept = 0
	for pal: Dictionary in Visits.pals(sim):
		pal.sent = -1
	note("gone to their other home", "%s, with %d things" % [one.id, had.size()])


# --- One day --------------------------------------------------------------------------------------------------------------


func a_day(one: Somebody) -> void:
	reopen_home(one, "opened")
	if not one.other.is_empty() and luck.randf() < 0.7:
		hop(one)
	one.n += 1
	if luck.randf() < 0.8:
		round_for(one)
	var when := "%s, day %d" % [one.id, today]
	if not Fruits.own(sim).is_empty() and luck.randf() < 0.02:  # The last of it goes: given, eaten and dug up.
		for id: String in Fruits.own(sim):
			sim.state.bag.seeds.erase(id)
			sim.state.bag.potted = sim.state.bag.potted.filter(func(p: Dictionary) -> bool: return p.id != id)
			for plant: Dictionary in sim.state.home.plants.duplicate():
				if plant.id == id:
					sim.state.home.plants.erase(plant)
		note("their own fruit is lost", one.id)
	sim.tick(t)
	for id: String in Fruits.own(sim):
		if not Fruits._is_anywhere(sim, id) and int(sim.state.fruits.visit) < int(sim.state.visit.number):
			fault("a fruit of their own that was lost did not come back: " + id, when)
	var began := t
	day_of(light_at(t), one.n)
	fruit(one)
	parcels(one)
	t += 5.0
	sim.tick(t)
	if one.n % 5 == 2:
		make_marked(one)
	look_over(when)
	t = maxf(began, minf(t, began + 1100.0))
	sizes()


## The fruits a friend brought go in the ground, are looked after with the rest, and go in the pot together.
func fruit(one: Somebody) -> void:
	for id: String in Fruits.ALL:
		if int(sim.state.bag.seeds.get(id, 0)) > 0 and grown_count(sim, id) == 0:
			if sim.state.home.plants.size() >= BEDS + 6:
				MakeSpace.lift_out(sim, sim.state.home.plants.filter(func(p: Dictionary) -> bool: return not Fruits.is_one(p.id))[0], t)
			plant(sim, id, t, r)
	for p: Dictionary in sim.state.home.plants:
		if Fruits.is_one(p.id) and int(p.stage) >= int(content.rules.growth_stages):
			one.kind.get_or_add("grew", {})[p.id] = true
	var have := Kitchen.larder(sim).filter(Fruits.is_one)
	if have.is_empty() or luck.randf() < 0.5:
		return
	var mix: Array = have.slice(0, luck.randi_range(1, mini(3, have.size())))
	var had := ledger()
	var dish := Kitchen.cook(sim, mix, t, false)
	if dish == "" or dish == "pot_luck" or Kitchen.bowls(sim, dish) < 1:
		fault("nothing good came of %s: '%s'" % [mix, dish], one.id)
	else:
		one.kind.get_or_add("ate", {})[dish] = true
		still_there(had, "in the pot", one.id, ["gift"])
		if not Kitchen.take_bowl(sim, dish):
			fault("no bowl of " + dish, one.id)
		Kitchen.eaten(sim, t)


## Some of what stands about in paper is opened: all of it, some, or none.
func parcels(one: Somebody) -> void:
	for item: Dictionary in sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL):
		if luck.randf() < 0.35:
			continue
		var before := all_of(one)
		var lines := Presents.lines(item.gift)
		var how := luck.randi() % 3
		var want := [] if how == 0 else range(lines.size()) if how == 1 else range(lines.size()).filter(func(_i: int) -> bool: return luck.randf() < 0.5)
		var got := Presents.take_out(sim, item, want)
		if got.size() != want.size():
			fault("asked for %d things of a parcel and got %d" % [want.size(), got.size()], one.id)
		same(before, all_of(one), "a parcel opened, %d of %d" % [want.size(), lines.size()])
		note("parcel, " + ["none", "all", "some"][how])
		var giver := who(str(item.get("from", "")))
		if giver and giver != one and luck.randf() < 0.5:  # Something back, by way of iCloud.
			leave_present(one, giver, true)


func who(name: String) -> Somebody:
	for one: Somebody in people:
		if Friends.shown(one.sim) == name or one.sim.state.friends.name == name:
			return one
	return null


# --- Things that are the only one of their kind ---------------------------------------------------------------------------------


func make_marked(one: Somebody) -> void:
	sim.state.bag.stored_items.append(marked(one, "clay_pot" if luck.randf() < 0.5 else MARKED[luck.randi() % MARKED.size()]))


func marked(one: Somebody, id: String) -> Dictionary:
	var item := {"id": id, "from_place": sim.state.crab.place, "skin": null}
	if id in MARKED:
		item.merge({"by": [NAMES[luck.randi() % 6], NAMES[luck.randi() % 6]], "built_utc": floorf(t) + marks.size()})
		if id in [Friends.BLANKET, Friends.CUSHION]:
			item.sewn = ""
			for i in Friends.PATCHES:
				item.sewn += "abcdefgh"[luck.randi() % 8] + "018"[luck.randi() % 3]
	else:
		var rings := Pottery.lump()
		for go in 4:
			rings = Pottery.push(rings, luck.randf(), luck.randf_range(-0.1, 0.1), luck.randf_range(-0.1, 0.1))
		item.look = Pottery.tidy({"rings": rings, "glaze": Wardrobe.dyes().keys()[luck.randi() % Wardrobe.dyes().size()]})
		item.id = Pottery.becomes(item.look)
	marks[mark_of(item)] = "%s by %s on day %d" % [item.id, one.id, today]
	return item


## What makes it the only one, or "": all that has to stay with it. So whatever is damaged is another thing, and the first is gone.
func mark_of(item: Dictionary) -> String:
	var look: Dictionary = item.look if item.get("look") is Dictionary else {}
	if look.has("rings"):
		return JSON.stringify([item.id, Pottery.tidy(look).rings.map(func(p: Array) -> Array: return ["%.4f" % p[0], "%.4f" % p[1]]), look.get("glaze")])
	if item.get("id") in MARKED and item.has("built_utc") and item.has("by"):
		return JSON.stringify([item.id, item.by, "%.0f" % float(item.built_utc), item.get("sewn", "")])
	return ""


## Where each marked thing of one home is: {mark: [where]}. Something still under way to a friend is the giver's until they find it.
func marked_in(one: Somebody) -> Dictionary:
	var out := _marked_in(one, one.sim)
	if not one.other.is_empty():
		var there := _marked_in(one, one.other.sim, false)
		for mark: String in there:
			out.get_or_add(mark, []).append_array(there[mark].map(func(w: String) -> String: return w + ", in the other home"))
	return out


## What friends are told in a home that isn't open counts for nothing.
func _marked_in(one: Somebody, s: Sim, is_open := true) -> Dictionary:
	var out := {}
	var add := func(item: Dictionary, where: String) -> void:
		var mark := mark_of(item)
		if marks.has(mark):
			out.get_or_add(mark, []).append(where)
	for item: Dictionary in Rooms.items(s):
		add.call(item, "stands with " + one.id)
		for part: Dictionary in Layered.parts(item):
			add.call(part, "built into something of " + one.id)
		for held: Variant in Holds.on(item):
			if held is Dictionary and held.get("item") is Dictionary:
				add.call(held.item, "in a cupboard of " + one.id)
		if item.id == Friends.PARCEL:
			for line: Dictionary in Presents.lines(item.gift):
				for i in Presents.many(line):
					add.call(line, "in a parcel of " + one.id)
	for item: Dictionary in s.state.bag.stored_items:
		add.call(item, "in the satchel of " + one.id)
		for part: Dictionary in Layered.parts(item):
			add.call(part, "built into something in the satchel of " + one.id)
	for piece: Dictionary in s.state.friends.get("on_way", []):
		add.call(piece.get("item", {}), "on its way from " + one.id)
	for pal: Dictionary in Visits.pals(s) if is_open else []:
		for act: Dictionary in pal.acts:
			if act.do == "gift" and not is_found(one, pal, int(act.n)):
				for line: Dictionary in Presents.lines(act.gift):
					for i in Presents.many(line):
						add.call(line, "in a note of " + one.id)
	return out


## Whether the friend's home has already read this far.
func is_found(one: Somebody, pal: Dictionary, n: int) -> bool:
	for other: Somebody in people:
		if Visits.of(other.sim).code == pal.code:
			for place: Dictionary in Visits.of(other.sim).door.values():
				if place.code == Visits.of(one.sim).code and int(place.n) >= n:
					return true
	return false


## To see what became of one: all of that sort, with where it is written down.
func everything_like(what: Variant, id: String, at := "") -> Array:
	if what is Somebody:
		var state: Dictionary = what.sim.state.duplicate()
		state.erase("home_snapshots")
		state.erase("events")
		return everything_like(state, id)
	var out := []
	if what is Dictionary and what.get("id") is String and what.id == id:
		out.append([at, what])
	for key: Variant in what.keys() if what is Dictionary else range(what.size()) if what is Array else []:
		out.append_array(everything_like(what[key], id, "%s/%s" % [at, key]))
	return out


func _twice(piece: Dictionary, why: String) -> void:
	var mark := mark_of(piece.get("item", {}))
	if marks.has(mark):
		copied[mark] = why


## Every marked thing is somewhere, once.
func follow_marks(when: String, at_the_end := false) -> void:
	var all := {}
	for one: Somebody in people:
		var here := marked_in(one)
		for mark: String in here:
			all.get_or_add(mark, []).append_array(here[mark])
	for mark: String in marks:
		var places: Array = all.get(mark, [])
		if places.is_empty() and doubt.has(mark):
			continue
		if places.is_empty():
			fault("gone: %s, last %s" % [marks[mark], last_seen.get(mark)], when)
			if OS.has_environment("LOG"):
				print("    %s\n    is not among: %s" % [mark, JSON.stringify(people.map(func(p: Somebody) -> Array: return everything_like(p, JSON.parse_string(mark)[0])))])
			marks.erase(mark)
			continue
		if OS.has_environment("LOG") and str(last_seen.get(mark)) != str(places):
			print("    %s: %s %s" % [marks[mark], places, copied.get(mark, "")])
		last_seen[mark] = places
		if places.size() > 1 and not copied.has(mark):
			fault("there %d times: %s, %s" % [places.size(), marks[mark], places], when)
			copied[mark] = "already said"
		elif places.size() == 1 and copied.has(mark) and not doubt.has(mark):
			copied.erase(mark)
	if at_the_end:
		var why := {}
		for mark: String in copied:
			why[copied[mark]] = int(why.get(copied[mark], 0)) + 1
		print("  there twice at the end, and why: %s" % [why])


## Everything somebody has, with what is in paper.
func all_of(one: Somebody) -> Dictionary:
	be(one)
	var out := ledger()
	for item: Dictionary in Rooms.items(sim):
		if item.id == Friends.PARCEL:
			add_lines(out, Presents.lines(item.gift))
	for item: Dictionary in Rooms.items(sim) + sim.state.bag.stored_items:  # Which ledger() passes over, as they are grown into or half built.
		if item.id in Crabs.SHELLS or Sites.is_site(item.id):
			out["thing " + item.id] = int(out.get("thing " + item.id, 0)) + 1
	add_lines(out, sim.state.friends.get("on_way", []))
	return out


## After opening a home there can be more, because somebody may have left something.
func no_less(had: Dictionary, has: Dictionary, how: String) -> void:
	for name: String in had:
		if int(has.get(name, 0)) < int(had[name]):
			fault("%s: %d of %s, and it was %d" % [how, int(has.get(name, 0)), name, int(had[name])], "day %d" % today)


func add_lines(to: Dictionary, lines: Array) -> void:
	for l: Dictionary in lines:
		if l.kind == "stored" and l.id == Land.LAWN:  # As ledger() counts it.
			for id: String in [Land.BOARDS, Land.SEED]:
				to["thing " + id] = int(to.get("thing " + id, 0)) + Presents.many(l)
			continue
		var name := "%s %s" % [{"stored": "thing", "gift": "gift", "dish": "bowl", "seed": "seed", "material": "stuff", "keepsake": "find", "potted": "plant"}[l.kind], l.id]
		to[name] = int(to.get(name, 0)) + Presents.many(l)
		for held: Variant in Holds.on(l.get("item", l)) if l.kind == "stored" else []:  # What lies in a cupboard goes with it.
			if held != null and not held.has("done"):
				var inside := "%s %s" % [{"keepsake": "find", "dish": "bowl", "gift": "gift", "thing": "thing"}[held.kind], held.id]
				to[inside] = int(to.get(inside, 0)) + Presents.many(l)
		if l.kind == "stored":  # And what it was made of.
			_ledger_parts(l.get("item", l), func(kind: String, id: Variant, n := 1) -> void:
				var part := "%s %s" % [kind, id]
				to[part] = int(to.get(part, 0)) + n * Presents.many(l))


func both(a: Somebody, b: Somebody) -> Dictionary:
	var out := all_of(a)
	var more := all_of(b)
	for name: String in more:
		out[name] = int(out.get(name, 0)) + int(more[name])
	return out


## Something to give: one thing or several, and rather one that is the only one of its kind, or fruit.
func something(one: Somebody) -> Dictionary:
	be(one)
	var can := Presents.in_satchel(sim).filter(func(l: Dictionary) -> bool: return l.why == "")
	if can.is_empty():
		return {}
	var out := []
	for go in [1, 1, 2, 4, 9, 12][luck.randi() % 6]:
		var rare := can.filter(func(l: Dictionary) -> bool: return mark_of(l.get("item", {})) in marks or Fruits.is_one(l.id))
		var l: Dictionary = rare[luck.randi() % rare.size()] if not rare.is_empty() and luck.randf() < 0.5 else can[luck.randi() % can.size()]
		can.erase(l)
		var line := {"kind": l.kind, "id": l.id}
		if l.has("key"):
			line.key = l.key
		if luck.randf() < 0.4:
			line.many = luck.randi_range(1, l.have)
		out.append(line)
		if can.is_empty():
			break
	return Presents.as_one(out) if out.size() > 1 or not out[0].has("many") else {"kind": "bundle", "id": "bundle", "holds": out}


func air(what: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(what))


# --- In company ------------------------------------------------------------------------------------------------------------


## `guest` is with `host` for a while.
func in_company(guest: Somebody, host: Somebody) -> void:
	t += 300.0
	if luck.randf() < 0.3:  # One of them has only just opened the game.
		reopen_home([guest, host][luck.randi() % 2], "to have company")
	see_garden(guest, host)
	if luck.randf() < 0.8 or not rough:  # Or the line drops before they have asked.
		ask_how(guest, host)
		ask_how(host, guest)
	for go in luck.randi_range(1, 3):
		if luck.randf() < 0.5:
			present(guest, host)
		else:
			present(host, guest)
	if luck.randf() < 0.7:
		if luck.randf() < 0.8:
			swap(guest, host)
		else:
			swap(host, guest)
	be(guest)
	sim.tick(t)
	be(host)
	sim.tick(t)


func see_garden(guest: Somebody, host: Somebody) -> void:
	var plants := Rooms.plants(host.sim)
	be(guest)
	var second := Fruits.saw(sim, plants)
	if second != "":
		note("the same fruit, so another turns up", second)
	Fruits.note(sim, Visits.find_pal(sim, Visits.of(host.sim).code), plants)


## As friends/giving.gd does it: put by, sent, wrapped at the other end, and put right with the answer.
func present(from: Somebody, to: Somebody) -> void:
	var gift := something(from)
	if gift.is_empty():
		return
	var before := both(from, to)
	be(from)
	var sent := Friends.send_off(sim, gift)
	if sent.is_empty():
		note("too much for one present")
		same(before, both(from, to), "too much for one present")
		return
	Fruits.sent(sim, Presents.lines(gift))
	var says: Dictionary = air(sent.gift)
	var dice := luck.randf()
	if dice < 0.06:  # It never got there.
		be(from)
		Friends.settle(sim, sent, false)
		same(before, both(from, to), "a present that never got there")
		note("present, lost on the way")
		return
	if dice < 0.1:  # The game is closed with it on its way, and it never got there.
		reopen_home(from, "with a present on its way")
		no_less(before, both(from, to), "closed with a present on its way")
		note("present, closed before it went")
		return
	be(to)
	var parcel := {}
	if not Friends.can_be_given(sim.content, says):
		fault("they don't take %s" % [says], from.id)
	else:
		parcel = Friends.leave_parcel(sim, says, Vector2i(4, 4), Friends.shown(from.sim), t)
	be(from)
	if parcel.is_empty():
		Friends.settle(sim, sent, false)
		same(before, both(from, to), "no room for a present")
		note("present, no room")
		return
	if dice < 0.16:  # The answer was lost, and comes after all while the game is still open.
		Friends.settle(sim, sent, false)
		for piece: Dictionary in sent.pieces:  # Meanwhile there may be another of the sort, that isn't the same.
			if piece.kind == "stored" and mark_of(piece.item) in marks:
				sim.state.bag.stored_items.append(marked(from, piece.id))
				var more: String = "thing " + sim.state.bag.stored_items[-1].id
				before[more] = int(before.get(more, 0)) + 1
				break
		if not Friends.let_go(sim, sent.gift):
			fault("what arrived after all isn't let go", from.id)
		same(before, both(from, to), "a present that arrived after all")
		note("present, arrived after all")
	elif dice < 0.18:  # The game was closed before the answer. Nobody can know, so both have it.
		for piece: Dictionary in sent.pieces:
			_twice(piece, "closed before the answer to a present")
		reopen_home(from, "with a present on its way")
		note("present, closed before the answer")
	else:
		Friends.settle(sim, sent, true)
		same(before, both(from, to), "a present given")
		note("present given", from.id)


# --- Swapping -------------------------------------------------------------------------------------------------------------


## `a` lets go first, and it happens at `b`'s: friends/swapping.gd.
func swap(a: Somebody, b: Somebody) -> void:
	var before := both(a, b)
	be(a)
	var at := Swap.new(sim)
	be(b)
	var bt := Swap.new(sim)
	for piece: Dictionary in at.bag(content):
		bt.hear_bag(content, air(piece))
	for piece: Dictionary in bt.bag(content):
		at.hear_bag(content, air(piece))
	if not at.has_their_bag() or not bt.has_their_bag():
		fault("a satchel doesn't get across", a.id)
		return
	at.hear(air(bt.words()))
	bt.hear(air(at.words()))
	for side: Array in [[a, at], [b, bt]]:
		for go in luck.randi_range(0, 4):
			var mine: Array = side[1].mine
			if mine.is_empty():
				break
			var rare := range(mine.size()).filter(func(i: int) -> bool: return mark_of(mine[i].get("item", {})) in marks or Fruits.is_one(mine[i].id))
			var i: int = rare[luck.randi() % rare.size()] if not rare.is_empty() and luck.randf() < 0.6 else luck.randi() % mine.size()
			be(side[0])
			side[1].set_give(sim, i, luck.randi_range(1, mine[i].have) if luck.randf() < 0.3 else 1)
	at.hear(air(bt.words()))
	bt.hear(air(at.words()))
	at.be_happy(true)
	bt.be_happy(true)
	at.hear(air(bt.words()))
	bt.hear(air(at.words()))
	if not at.is_anything():
		note("swap, nothing put down")
		return
	if not at.is_agreed() or not bt.is_agreed():
		fault("they can't agree", "%s and %s, day %d" % [a.id, b.id, today])
		return
	be(a)
	var off := at.set_off(sim, t)
	if off.is_empty():
		fault("what lies there can't be sent", a.id)
		return
	var dice := luck.randf() * (0.35 if rough else 1.0)
	if dice < 0.08:  # The line drops, or the game is closed, before the keeper hears of it.
		give_up_on(a, off)
		no_less(before, both(a, b), "a swap that never happened")
		note("swap, dropped before it happened")
		return
	be(b)
	if not bt.close_deal(sim, air(off.words), t):
		fault("the keeper refuses what was agreed", "%s and %s" % [a.id, b.id])
		return
	var done: Dictionary = air({"id": off.id}.merged(Swap.gift_for(sim, off.id)))
	Fruits.sent(sim, bt.lines_given())
	if dice < 0.2:  # The keeper has done it, and the answer is lost.
		for piece: Dictionary in off.sent.pieces:
			_twice(piece, "a swap in doubt")
		for line: Dictionary in Presents.lines(done.gift):  # Nobody has these meanwhile, but the note of the swap.
			var mark := mark_of(line)
			if marks.has(mark):
				doubt[mark] = off.id
		give_up_on(a, off)
		note("swap, answer lost", a.id)
		return
	be(a)
	if Swap.settle(sim, done, off.sent) == null:
		fault("what came of a swap isn't taken", a.id)
	Fruits.sent(sim, at.lines_given())
	be(b)
	if dice < 0.25:  # They have it, and the keeper never hears that.
		note("swap, the last word lost")
	else:
		Swap.forget(sim, off.id)
	same(before, both(a, b), "a swap")
	note("swap done")


var last_seen := {}  ## {mark: where it was the day before}
var doubt := {}  ## Marked things that a keeper has let go and the other hasn't got yet: {mark: swap}.


func give_up_on(a: Somebody, off: Dictionary) -> void:
	be(a)
	if luck.randf() < 0.5:
		Friends.settle(sim, off.sent, false)
	else:
		reopen_home(a, "in the middle of a swap")


## They meet, and whatever swap is in doubt is asked about.
func ask_how(a: Somebody, b: Somebody) -> void:
	be(a)
	for each: Dictionary in a.sim.state.swaps.waiting.duplicate():
		be(b)
		var gift := Swap.gift_for(sim, each.id)
		if gift.is_empty():
			continue
		be(a)
		var held := {}
		for item: Dictionary in sim.state.bag.stored_items:
			held[mark_of(item)] = true
		if Swap.settle(sim, air({"id": each.id}.merged(gift)), {}) == null:
			fault("a swap can't be put right", a.id)
			continue
		var gave_marks := {}
		for item: Dictionary in sim.state.bag.stored_items:
			gave_marks[mark_of(item)] = true
		for mark: String in copied:  # What went is gone from this satchel, if it was still in it.
			if copied[mark] == "a swap in doubt" and held.has(mark) and gave_marks.has(mark) and each.gave.any(func(l: Dictionary) -> bool: return l.id == JSON.parse_string(mark)[0]) and not marked_in(b).get(mark, []).is_empty():
				fault("swapped away, put right later, and still in both satchels: " + marks[mark], a.id)
			elif copied[mark] == "a swap in doubt" and not gave_marks.has(mark):
				if marked_in(a).has(mark):
					copied[mark] = "put out or passed on while a swap was in doubt"
		for mark: String in doubt.keys():
			if doubt[mark] == each.id:
				doubt.erase(mark)
		be(b)
		Swap.forget(sim, each.id)
		note("swap, put right later")


## At the end everybody meets everybody once more, and all notes are read.
func put_right() -> void:
	for go in 6 if hops else 3:
		if hops and go == 3:
			hop(people[0])
		for a: Somebody in people:
			t += 60.0
			for b: Somebody in people:
				if a != b:
					ask_how(a, b)
			round_for(a, false)
	for mark: String in doubt:
		fault("a swap was never put right, and nobody has %s" % marks.get(mark, mark), "the end")


# --- While somebody is out: friends/neighbours.gd and iCloud, without waiting --------------------------------------------------------


var _drops := 0.0  ## How often iCloud doesn't answer.


func read(id: String) -> Dictionary:
	if luck.randf() < _drops:
		return {}
	return {"found": cloud.has(id), "text": cloud[id].text if cloud.has(id) else "", "saved": cloud[id].saved if cloud.has(id) else 0.0}


## With the answer lost it may be there all the same.
func write(one: Somebody, id: String, text: String) -> Dictionary:
	var lost := luck.randf() < _drops
	if lost and luck.randf() < 0.5:
		return {}
	if cloud.has(id) and cloud[id].whose != one.id:
		return {"taken": true}
	cloud[id] = {"text": text, "saved": t, "whose": one.id}
	return {} if lost else {"done": true}


func round_for(one: Somebody, drops := true) -> void:
	be(one)
	_drops = 0.04 if drops else 0.0
	_drops = 1.0 if drops and luck.randf() < 0.05 else _drops  # No signal at all.
	for id: String in Visits.of(sim).gone.duplicate():
		if luck.randf() < _drops:
			break
		cloud.erase(id)
		Visits.of(sim).gone.erase(id)
	var empty := 0
	var before := parcels_of(one)
	for slot in Visits.SLOTS:
		var got := read(Visits.door_record(Visits.of(sim).code, slot))
		if got.is_empty():
			break
		if got.found:
			empty = 0
			Visits.read_note(sim, slot, got.text, t)
		else:
			Visits.nobody_at(sim, slot)
			empty += 1
			if empty >= 4:
				break
	if parcels_of(one) > before:
		note("presents found at the door")
	if Visits.of(sim).key == "":
		Visits.new_key(sim)
	if write(one, Visits.copy_record(Visits.of(sim).key), Visits.copy_of(sim)).has("done"):
		if Visits.needs_own(sim):
			Visits.lock_own(sim, Visits.of(sim).key, PretendLock.craft("lock", {"shut": Visits.of(sim).lock.shut, "text": Visits.own_words(sim)}).text)
		PretendLock.lock_keys(sim)
		if write(one, Visits.home_record(Visits.of(sim).code), Visits.gate_of(sim)).has("done"):
			Visits.of(sim).kept = true
	for pal: Dictionary in Visits.pals(sim).duplicate():
		look_in_on(one, pal)
	for pal: Dictionary in Visits.pals(sim).duplicate():
		if int(pal.sent) != int(pal.n) and one.at_gate.has(int(pal.uid)) and not Visits.is_settling(sim, pal.code):
			send_note(one, pal)
	if drops and luck.randf() < 0.15:
		reopen_home(one, "after a round")


func parcels_of(one: Somebody) -> int:
	return Rooms.items(one.sim).filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).size()


func look_in_on(one: Somebody, pal: Dictionary) -> void:
	var got := read(Visits.home_record(pal.code))
	if got.is_empty() or not got.found:
		return
	var gate := Visits.read_gate(got.text, sim, pal.code)
	if gate.is_empty() or not Visits.is_theirs(sim, pal, gate.shut):
		fault("a friend's gate isn't theirs", one.id)
		return
	one.at_gate[int(pal.uid)] = true
	var key := PretendLock.unlock(sim, gate) if Visits.has_yes(pal, gate) else ""
	if key != "" and Visits.take_key(sim, pal, gate, key) and pal.has("wait"):
		Visits.welcome(sim, pal)
	Visits.take_read(sim, pal, gate)
	if int(pal.sent) == int(pal.n) and not Visits.was_read(sim, pal, gate) and one.sent_after.get(int(pal.uid)) != got.saved:
		one.sent_after[int(pal.uid)] = got.saved
		pal.sent = -1
	if not Visits.opens(pal, gate):
		return
	var kept := read(Visits.copy_record(pal.key))
	if kept.is_empty() or not kept.found:
		return
	var copy := Visits.read_copy(kept.text, sim, pal.code)
	if copy.is_empty():
		fault("a friend's home can't be read", "%s of %s, day %d" % [one.id, pal.name, today])
		return
	pal.name = copy.name
	pal.seen_utc = minf(got.saved, t)
	if _drops > 0.0 and _drops < 1.0 and luck.randf() < 0.3:
		call_on(one, pal, copy)


## The friend is out, and somebody looks round their garden.
func call_on(one: Somebody, pal: Dictionary, copy: Dictionary) -> void:
	Fruits.saw(sim, copy.state.home.plants)
	Fruits.note(sim, pal, copy.state.home.plants)
	for plant: Dictionary in copy.state.home.plants:
		if luck.randf() < 0.3 and int(plant.stage) < int(content.rules.growth_stages) and not plant.cared_this_stage:
			Visits.leave_water(sim, pal, plant, t, copy.mark)
	for other: Somebody in people:
		if Visits.of(other.sim).code == pal.code and luck.randf() < 0.8:
			leave_present(one, other, false)
	if luck.randf() < 0.5:
		Visits.leave_page(sim, pal, GuestBook.new_number(), GuestBook.stamps()[0][0], GuestBook.lines()[0][0], t)
	Visits.leave_print(sim, pal, Vector2i(3, 3), t, copy.mark)
	note("called while they were out", one.id)


func leave_present(from: Somebody, to: Somebody, from_home: bool) -> void:
	be(from)
	var pal := Visits.find_pal(sim, Visits.of(to.sim).code)
	if pal.is_empty():
		fault("somebody is no friend any more", from.id)
		return
	if not Visits.can_leave_gift(pal):
		note("the last present isn't found yet")
		return
	var gift := something(from)
	if gift.is_empty():
		return
	var before := all_of(from)
	if not Visits.leave_gift(sim, pal, gift, Vector2i(2, 4), t, from_home):
		same(before, all_of(from), "a present that can't be left")
		note("too much for one present")
		return
	var after := all_of(from)
	add_lines(after, Presents.lines(pal.acts[-1].gift))
	same(before, after, "a present left in a note")
	note("sent from home" if from_home else "left while they were out", from.id)


func send_note(one: Somebody, pal: Dictionary) -> void:
	var n := int(pal.n)
	var mine := int(pal.slot)
	var places := range(Visits.SLOTS)
	if mine >= 0:
		places.erase(mine)
		places.push_front(mine)
	for slot: int in places:
		var id := Visits.door_record(pal.code, slot)
		if slot != mine:
			var there := read(id)
			if there.is_empty():
				return
			if there.found and not Visits.is_from(there.text, Visits.of(sim).code):
				continue
		Visits.claim(sim, pal, slot)
		var got := write(one, id, Visits.note(sim, pal, {"kind": "moss"}))
		if got.has("done"):
			pal.sent = n
		if not got.has("taken"):
			return
		Visits.move_place(sim, pal, "")
	fault("no place at a friend's door", one.id)
