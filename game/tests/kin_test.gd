extends SceneTree
## Animals who know you, by the rules alone: somebody small turns up, is given a bowl, a name and a nest, grows on the days
## somebody was kind and only then, finds a favourite, and is on the page In mind while there is something to do for it.

const DAY := 86400.0

var content := Content.new()
var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
var fails := 0


func check(name: String, ok: bool) -> void:
	if not ok:
		printerr("FAILED: " + name)
	fails += int(not ok)


func _init() -> void:
	Story.switch(false)  # The old beginning. With the story: story_hour_test.gd and story_test.gd.
	content.give_words(words)
	the_data()
	raising()
	away()
	settled()
	somebody_already()
	clothes_move_over()
	seen_in_the_dunes()
	damaged()
	old_homes()
	one_name_each()
	print("Kin test %s" % ("passed" if fails == 0 else "failed"))
	quit(int(fails > 0))


func begin(t0: float) -> Sim:
	var sim := Sim.new(content, 7)
	sim.start_new(t0)
	for step: String in ["water", "turned", "shore", "made", "planted", "picked", "nudged", "sky", "dressed", "packed", "unpacked", "satchel", "rested", "hopes"]:
		sim.mark_seen(step)
	sim.state.visit.number = 2
	return sim


func idea_of(sim: Sim, now: float) -> String:
	for i: Dictionary in Guide.ideas(sim, now):
		if i.id.begins_with("kin_"):
			return i.id
	return ""


## What Nipper suggests for it is always a step on the page, still to do.
func in_mind(sim: Sim, now: float) -> void:
	var id := idea_of(sim, now)
	if id == "":
		return
	var steps := []
	for t: Dictionary in Tasks.open(sim, words):
		if t.id.begins_with("kin_"):
			steps.append_array(t.steps)
	check("%s is on the page: %s" % [id, steps.map(func(s: Dictionary) -> String: return s.idea)], steps.any(func(s: Dictionary) -> bool: return s.idea == id and not s.done))


func the_data() -> void:
	for id: String in Kin.data.settled:
		var about: Dictionary = Kin.data.settled[id]
		check("%s is a creature and an animal" % id, content.creatures.has(id) and Wildlife.all().has(about.is) and Animal.exists(about.is))
		check("%s has a place of its own" % id, Regulars.IDS.has(id))
	var all := Content.new("res://data/content.json", "release")  # With those of places that aren't open yet.
	for likes: Array in Kin.data.settled.values().map(func(a: Dictionary) -> Array: return a.likes) + Kin.data.alone.values().map(func(a: Dictionary) -> Array: return a.likes):
		check("they like things that grow here: %s" % [likes], likes.size() > 2 and likes.all(func(p: String) -> bool: return all.plants.has(p)))
	for wish: String in ["water", "food", "stroke", "bowl", "nest"]:
		check("%s has words" % wish, words.guide.has("kin_" + wish) and Kin.data.page.wants.has(wish))


func raising() -> void:
	var now := 1782000000.0
	var sim := begin(now)
	check("it comes once there is a garden", Kin.is_due(sim, now + Kin.SETTLED))
	check("but not among all the rest of the first quarter of an hour", int(sim.state.visit.number) > 1 or not Kin.is_due(sim, now + 15.0 * 60.0))
	var early := begin(now)
	early.state.steps_seen.erase("planted")
	check("and not before", not Kin.is_due(early, now + Kin.SETTLED))
	var c := Kin.arrive(sim, now)
	check("only once", not Kin.is_due(sim, now + Kin.SETTLED))
	check("it is to be met", Kin.wish(sim, c) == "meet" and idea_of(sim, now) == "kin_meet")
	in_mind(sim, now)
	check("nobody knows of a bowl yet", not str(Tasks.all(sim, words)).contains(Kin.data.tasks.bowl))
	Kin.meet(sim, c, now)
	check("it wants a bowl", Kin.wish(sim, c) == "bowl" and Kin.wants_made(sim) == "bowl")
	check("the wheel can be made from now on", Patterns.knows(sim, Kin.WHEEL))
	sim.state.bag.materials = {"driftwood": 1}
	check("with what is missing, the beach", idea_of(sim, now) == "kin_stuff")
	in_mind(sim, now)
	var asked := []
	var places: Dictionary = sim.state.places
	sim.state.places = {"long_sand": {"spots": [{"kind": "stone", "taken": false}]}}
	Guide._for_the_wheel(sim, "long_sand", asked)
	sim.state.places = places
	check("the wood and the stones are asked for together", not asked.is_empty() and asked[0].words.what == "driftwood and stones" and asked[0].need == 6)
	sim.state.bag.materials = {"driftwood": 9, "stone": 9, "fibre": 9}
	check("with enough, the wheel", idea_of(sim, now) == "kin_wheel")
	in_mind(sim, now)
	sim.state.bag.stored_items.append({"id": Kin.WHEEL, "from_place": "long_sand", "skin": null})
	var wheel := {}
	for x in 6:
		for y in 6:
			if wheel.is_empty():
				wheel = sim.place_stored(Kin.WHEEL, Vector2i(x, y), 0, now)
	check("there is room for the wheel", not wheel.is_empty())
	check("then a bowl on it", idea_of(sim, now) == "kin_bowl")
	in_mind(sim, now)
	var hut := {"id": "hut", "uid": 900, "tile": [2, -8], "turn": 0, "from_place": "long_sand", "skin": null, "room": 1}
	sim.state.home.items.append(hut)
	sim.state.rooms = {"1": {"items": [wheel], "plants": [], "terraces": ["room_hut"], "next_uid": 901, "style": 0}}
	sim.state.home.items.erase(wheel)
	check("with the wheel in a hut, through that door, and not another wheel", idea_of(sim, now) == "kin_wheel_in")
	in_mind(sim, now)
	sim.state.rooms["1"].items = [{"id": "clay_bowl", "uid": 901, "tile": [20, 0], "turn": 0, "look": {}}]
	check("a bowl left in there is to be brought out", idea_of(sim, now) == "kin_inside")
	in_mind(sim, now)
	sim.put_away(hut)
	check("and the hut itself put back", Guide.ideas(sim, now).any(func(i: Dictionary) -> bool: return i.id == "house_back" and i.show == "hut" and i.words.thing == "bowl"))
	sim.state.rooms = {}
	sim.state.bag.stored_items.clear()
	sim.state.home.items.append(wheel)
	sim.state.bag.stored_items.append({"id": "clay_bowl", "from_place": "long_sand", "skin": null, "look": {}})
	check("then it is put down", idea_of(sim, now) == "kin_put")
	in_mind(sim, now)
	sim.state.bag.stored_items.clear()
	var stands := {"id": "clay_bowl", "uid": 902, "tile": [3, 3], "turn": 0, "look": {}}
	sim.state.home.items.append(stands)
	check("once it stands there, nobody asks for another", not idea_of(sim, now).begins_with("kin_") and Kin.wants_made(sim) == "")
	var page: Array = Tasks.open(sim, words).filter(func(t: Dictionary) -> bool: return t.id == "kin_%d" % int(c.uid))
	check("and In mind has the bowl ticked", page.size() == 1 and page[0].steps.all(func(s: Dictionary) -> bool: return s.done == (s.text != Kin.data.tasks.find_bowl)))
	sim.state.home.items.erase(stands)
	check("the first drink is the first", Kin.use(sim, c, "bowl", {}, now) and not Kin.use(sim, c, "bowl", {}, now))
	check("then a name, which is for Nipper to say", Kin.wish(sim, c) == "name" and Kin.is_somebody(c) and Kin.own_name(c) != "")
	Kin.give_name(sim, c, "Dot", now)
	Kin.step(sim, now)
	check("one named by the player has its own name now", Kin.called(c) == Kin.own_name(c) and Kin.wish(sim, c) == "")
	for n in 7:  # A week of somebody coming by.
		now += DAY
		Kin.step(sim, now)
		in_mind(sim, now)
		if n == 0:
			check("after the first night it would like a nest", Kin.wish(sim, c) == "nest")
			Kin.use(sim, c, "nest", {}, now)
		else:
			check("it asks for one thing: %s" % Kin.wish(sim, c), Kin.wish(sim, c) in ["", "water", "food", "stroke"])
			Kin.be_kind(sim, c, "stroke")
	check("half grown after a week of kindness", c.age == "young")
	check("and that is news, once", Kin.news(sim).any(func(n: Dictionary) -> bool: return n.what == "grew_young") and Kin.news(sim).is_empty())
	for n in 7:
		Kin.be_kind(sim, c, "stroke")
		now += DAY
		Kin.step(sim, now)
	check("grown after two", c.age == "grown" and Kin.wish(sim, c) == "")
	var done: Array = Tasks.finished(sim, words).filter(func(t: Dictionary) -> bool: return t.id.begins_with("kin_"))
	check("and among what is done", done.size() == 1 and done[0].when > 0.0 and done[0].steps.all(func(s: Dictionary) -> bool: return s.done))
	sim.state.bag.gifts = {c.favourite: 2, "moonflower": 1}
	check("it hands back what it doesn't like", Kin.feed(sim, c, "moonflower", now) == "not_that" and sim.state.bag.gifts.moonflower == 1)
	check("the favourite is found out once", Kin.feed(sim, c, c.favourite, now) == "favourite" and Kin.feed(sim, c, c.favourite, now) == "favourite_again")
	var again := Sim.new(content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), now + 60)
	check("it is all in the save", Kin.mine(again)[0].name == Kin.own_name(c) and Kin.mine(again)[0].moments.size() == c.moments.size())


## Nothing is lost by being away, and nobody is told so.
func away() -> void:
	var now := 1782000000.0
	var sim := begin(now)
	var c := Kin.arrive(sim, now)
	Kin.meet(sim, c, now)
	Kin.use(sim, c, "bowl", {}, now)
	Kin.give_name(sim, c, Kin.own_name(c), now)
	Kin.step(sim, now + DAY)
	Kin.use(sim, c, "nest", {}, now + DAY)
	Kin.step(sim, now + 2 * DAY)
	Kin.news(sim)
	var before := c.duplicate(true)
	Kin.step(sim, now + 60 * DAY)
	check("two months away change nothing but the day", c.cared == before.cared and c.shared == before.shared and c.age == before.age and c.name == before.name and c.moments.size() == before.moments.size())
	check("and there is no news of it", Kin.news(sim).is_empty())


func settled() -> void:
	var now := 1782000000.0
	var sim := begin(now)
	sim.state.creatures["tree_frog"] = {"step": "settled", "since_utc": now - 9 * DAY}
	sim.state.creatures["crablets"] = {"step": "settled", "since_utc": now}
	Kin.step(sim, now)
	Kin.step(sim, now)
	var frog := Kin.settled(sim, "tree_frog")
	check("whoever settled has a page, once", Kin.mine(sim).size() == 1 and frog.id == "tree_frog" and frog.came_utc == now - 9 * DAY)
	check("it is called something already: %s" % frog.name, frog.name in Kin.data.settled.tree_frog.called)
	Kin.give_name(sim, frog, "Zed", now)
	Kin.step(sim, now + DAY)
	check("and keeps what the player calls it", frog.name == "Zed")
	check("and asks for nothing", Kin.wish(sim, frog) == "" and idea_of(sim, now) == "")
	check("somebody small may still turn up", Kin.is_due(sim, now + Kin.SETTLED))


## Somebody in the dunes is told of the little one once, and not before it has a name.
func seen_in_the_dunes() -> void:
	for way: String in ["by going there", "by the day after"]:
		var now := 1782000000.0
		var sim := begin(now)
		var c := Kin.arrive(sim, now)
		Kin.meet(sim, c, now)
		if way == "by going there":
			sim.walked_in = "dunes"
		else:
			Revive.set_step(sim, "dunes", Revive.LAST, now - 3 * DAY)
		Kin.step(sim, now)
		check("nobody hears of one without a name, %s" % way, Named.did(sim, "marram", "saw") == 0)
		Kin.give_name(sim, c, "Dot", now)
		if way == "by the day after":
			sim.state.revive.dunes.since_utc = now
			Kin.step(sim, now)
			check("nor on the same day", Named.did(sim, "marram", "saw") == 0)
			now += DAY
		Kin.step(sim, now)
		Kin.step(sim, now + 60.0)
		check("seen once, %s" % way, Named.did(sim, "marram", "saw") == 1)


func damaged() -> void:
	var now := 1782000000.0
	var sim := begin(now)
	Kin.arrive(sim, now)
	sim.state.kin.mine[0].age = "old"
	sim.state.kin.mine[0].erase("made")
	sim.state.kin.mine[0].erase("nature")
	sim.state.kin.mine[0]["from_later"] = {"a": 1}
	sim.state.kin.mine[0].moments = [3, {"what": "came", "t": 1.0, "thing": ""}]
	sim.state.kin.mine.append("nobody")
	sim.state.kin.news = {}
	var kept: Dictionary = SaveFile.decode(SaveFile.encode(sim.state))
	Mend.home(kept, content, now)
	var again := Sim.new(content, 7)
	again.resume(kept, now + 60)
	var c: Dictionary = again.state.kin.mine[0]
	check("a damaged one is made whole", again.state.kin.mine.size() == 1 and c.age == "little" and c.made is Dictionary and c.moments.size() == 1 and again.state.kin.news is Array)
	check("what a later version wrote is kept", c.nature == "" and c.from_later is Dictionary)
	var natures := range(1, 30).map(func(uid: int) -> String: return Kin.nature_of({"id": "quokka", "uid": uid, "nature": ""}))
	check("everybody has a nature, and they aren't all alike", natures.all(func(n: String) -> bool: return Face.NATURES.has(n)) and natures.any(func(n: String) -> bool: return n != natures[0]))
	check("one that was given is kept to", Kin.nature_of({"id": "quokka", "uid": 1, "nature": "grave"}) == "grave" and Kin.nature_of(c) == Kin.nature_of(c.duplicate()))


## Norris was somebody before he moved in. Nobody has to think of a name for him, and his page has it once he is known.
func somebody_already() -> void:
	var now := 1782000000.0
	var sim := begin(now)
	sim.state.creatures["penguin"] = {"step": "settled", "since_utc": now}
	Kin.step(sim, now)
	var him := Kin.settled(sim, "penguin")
	check("he is somebody, and his name isn't known yet", Kin.is_somebody(him) and him.name == "")
	Named.ensure(sim)
	Named._kept(sim, "norris").told.met = now
	Kin.step(sim, now)
	check("then he has the one that he gave", him.name == "Norris")
	check("and nothing happened that day but that he moved in", him.moments.map(func(m: Dictionary) -> String: return m.what) == ["moved_in"])


## Clothes put on Sid or Norris at home by an older build, or before anybody knew who they were.
func clothes_move_over() -> void:
	var now := 1782000000.0
	var sim := begin(now)
	for id: String in ["penguin", "gull"]:
		sim.state.creatures[id] = {"step": "settled", "since_utc": now}
	Kin.step(sim, now)
	var on := {}
	for each: Array in [["penguin", "woolly_hat", "silver_grass"], ["penguin", "bow", ""], ["gull", "scarf", ""], ["gull", "paper_hat", ""], ["gull", "woolly_hat", ""]]:
		var item := Wardrobe.find(sim, each[1], now)
		item.dye = each[2] if each[2] != "" else null
		item.merge({"at": "friend", "who": "animal:%d" % int(Kin.settled(sim, each[0]).uid)}, true)
		on[each[0] + " " + each[1]] = item
	var many := Wardrobe.items(sim).size()
	Kin.step(sim, now)
	check("while nobody knows them they keep it all on", on.values().all(func(i: Dictionary) -> bool: return i.at == "friend" and i.who.begins_with("animal:")))
	Named.ensure(sim)
	Named._kept(sim, "norris").told.met = now
	Named._kept(sim, "sid").told.merge({"met": now, "back": now})
	Kin.step(sim, now)
	check("what Norris would wear ashore he keeps on", Wardrobe.on(sim, "named:norris").keys() == ["head"] and on["penguin woolly_hat"].who == "named:norris")
	check("and Sid one thing", Wardrobe.items_on(sim, "named:sid") == [on["gull scarf"]])
	check("the rest is in the basket, and nothing is lost", ["penguin bow", "gull paper_hat", "gull woolly_hat"].all(func(k: String) -> bool: return on[k].at == "basket") and Wardrobe.items(sim).size() == many)


## Homes from before this had none of it. Those who had settled there have pages from the start.
func old_homes() -> void:
	for file: String in ["res://tests/home_20261222.json", "res://tests/home_full.json"]:
		var state: Variant = SaveFile.decode(FileAccess.get_file_as_string(file))
		if not state is Dictionary:
			state = JSON.parse_string(FileAccess.get_file_as_string(file))
		var sim := Sim.new(content, 7)
		var now: float = state.last_seen_utc + 60.0
		sim.resume(state, now)
		var there: Array = sim.state.creatures.keys().filter(func(id: String) -> bool: return Kin.data.settled.has(id) and sim.creature_step(id) == "settled")
		check("%s opens, with %d who settled" % [file, there.size()], Kin.mine(sim).size() == there.size())


## Players talk about whoever lives on the island by name, so nobody is offered one of those for anybody else.
func one_name_each() -> void:
	var taken: Array = Named.all().values().map(func(a: Dictionary) -> String: return a.name) + Kin.data.characters.values().map(func(a: Dictionary) -> String: return a.name)
	for about: Dictionary in Folk.people().values():
		taken.append(about.name.get_slice(",", 0).get_slice(" the ", 0))
	var sim := begin(1782000000.0)
	var offered := {"the giant crab": words.crab_names, "small crabs": sim.crabs.called.values().reduce(func(a: Array, b: Array) -> Array: return a + b, []) + sim.crabs.more_names,
		"animals": Kin.data.settled.values().reduce(func(a: Array, b: Dictionary) -> Array: return a + b.get("called", []), []) + Kin.data.names, "players": Friends.offered().map(func(n: Array) -> String: return n[1])}
	for whom: String in offered:
		check("no name of somebody's for %s: %s" % [whom, offered[whom].filter(func(n: String) -> bool: return n in taken)], offered[whom].all(func(n: String) -> bool: return n not in taken))
	# "Touch Biscuit to climb back up" beside a new Biscuit crab sent people to the wrong one.
	var kinds: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/crabs.json")).kinds.map(func(k: Dictionary) -> String: return k.name.get_slice(" ", 0))
	check("the giant crab isn't offered the name of a kind of small crab", words.crab_names.all(func(n: String) -> bool: return n not in kinds))
	for n in 80:
		sim.crabs.data.mine.append({"kind": "moss", "name": Given.pick(sim, [sim.crabs.called.moss, sim.crabs.more_names], n)})
	var given: Array = sim.crabs.data.mine.map(func(c: Dictionary) -> String: return c.name)
	var different := {}
	for name: String in given:
		different[name] = true
	check("everybody is called something, and nobody the same before the names run out", "" not in given and different.size() == sim.crabs.called.moss.size() + sim.crabs.more_names.size())
	check("the player has no name yet", Friends.me(sim) == "" and not Deeds.holds(sim, {"called": true}))
	sim.state.friends.name = "n_wren"
	check("one that isn't offered any more is still theirs", Friends.me(sim) == "Wren" and Deeds.holds(sim, {"called": true}))
