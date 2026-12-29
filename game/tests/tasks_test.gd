extends SceneTree
## The page "In mind": whatever Nipper or anybody else has brought up is on it, under its place, with its steps, and stays
## until it is done. Then it is among what is done. Nothing nobody has heard of is ever on it.

const Homes := preload("res://tests/homes.gd")
const PASSING := ["ashore", "dunes_home", "burrows_home", "beds_back", "middle", "travel", "show", "ride", "climb", "back", "bare", "bare_up", "pool_again", "new_beach", "pool_home", "berg", "ice", "ice_in", "see_again", "story_here", "gather", "gather_in", "kin_find", "wanted", "extra", "more", "beach",
	"tide", "tide_home", "lump_home", "one_seed", "one_more", "friends", "postcard", "make", "make_new", "make_for", "pattern", "basket", "sew", "unpack", "wool", "build", "room", "dresser", "hope_begin", "hope_make", "full", "full_up", "put_down", "take_along",
	"plant", "pick", "water", "water_some", "cook", "cook_new", "bench", "cross", "young_nest", "young_wheel", "young_put", "young_warm", "young_back", "house_back", "eat", "give", "shell", "book", "look", "sky", "wear", "lift", "dig", "cup", "rest", "choose", "wait",
	"listen", "wind", "plug", "pack"]  ## Said while they can be done, or things that are only nice to try. They are not kept.

var content := Content.new()
var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
var fails := 0


func check(name: String, ok: bool) -> void:
	if not ok:
		printerr("FAILED: " + name)
	fails += int(not ok)


func by_id(tasks: Array) -> Dictionary:
	var out := {}
	for t: Dictionary in tasks:
		check("%s is there once" % t.id, not out.has(t.id))
		out[t.id] = t
	return out


func _init() -> void:
	content.give_words(words)
	the_data()
	animals()
	later()
	stories()
	favours()
	whose_trouble()
	a_shell_indoors()
	everything_said()
	print("Tasks test %s" % ("passed" if fails == 0 else "failed"))
	quit(int(fails > 0))


func begin(t0: float) -> Sim:
	var sim := Sim.new(content, 7)
	sim.start_new(t0)
	for step: String in ["water", "turned", "shore", "made", "planted", "picked", "nudged", "sky", "dressed", "packed", "unpacked", "satchel", "rested", "hopes"]:
		sim.mark_seen(step)
	return sim


func been(sim: Sim, place: String, times := 1) -> void:
	sim.state.places.get_or_add(place, {"spots": [], "visits": 0, "refills_utc": 0.0}).visits = times


func the_data() -> void:
	for t: Dictionary in Tasks._data:
		check("%s is at a place" % t.id, t.place == Tasks.HOME or content.places.has(t.place))
		check("%s has a sign" % t.id, t.kind in SignModels.KINDS)
		for s: Dictionary in t.steps:
			check("%s: '%s' has an idea that shows the way" % [t.id, s.text], s.idea == "" or words.guide.has(s.idea))
	for id: String in words.guide:
		if id in PASSING or id.begins_with("use_") or id.begins_with("hope_") or content.creatures.has(id):
			continue
		var kept: bool = Tasks._data.any(func(t: Dictionary) -> bool: return t.steps.any(func(s: Dictionary) -> bool: return s.idea == id))
		check("'%s' has a place on the page, or is only for the moment (tests/tasks_test.gd)" % id, kept or id.begins_with("kin_") or id in ["line_new", "line_late", "line_rest", "see", "socks", "sock", "sock_line", "sock_inside", "crab_corner", "pair", "terrace", "crust", "more_shell", "shell_walk", "new_shell", "big_shell", "beds", "field", "rack", "creek", "lump", "lump_clean", "lump_mend", "lump_inside", "lump_bench"])


func animals() -> void:
	var t0 := 1782000000.0
	var sim := begin(t0)
	check("nobody hears of a penguin before the caves", not by_id(Tasks.all(sim, words)).has("animal_penguin"))
	been(sim, "sounding_caves")
	var penguin: Dictionary = by_id(Tasks.open(sim, words)).get("animal_penguin", {})
	check("the penguin is on the page, at the caves", penguin.get("place", "") == "sounding_caves" and penguin.title == words.guide.penguin.goal)
	check("with both things it wants", penguin.steps.size() == 2 and penguin.steps[1].need == 2 and not penguin.steps[0].done)
	check("nothing else at the caves is given away", by_id(Tasks.open(sim, words)).stones.steps.size() == 1)
	Hopes.pick(sim, penguin.pin)
	var ideas := Guide.ideas(sim, t0)
	check("kept, it is near the front, and there once", ideas.filter(func(i: Dictionary) -> bool: return i.id == "penguin").size() == 1 and ideas.find_custom(func(i: Dictionary) -> bool: return i.id == "penguin") < 2)
	var again := Sim.new(content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), t0 + 60)
	check("and in the save", again.state.hope == "animal:penguin")
	sim.state.creatures.penguin = {"step": "passing", "since_utc": t0, "home_uid": null}
	penguin = by_id(Tasks.open(sim, words)).animal_penguin
	check("on its way, it comes whatever has been moved since, so nothing is asked for", penguin.steps.slice(0, -1).all(func(s: Dictionary) -> bool: return s.done))
	check("and all that is left is to wait for it", penguin.steps.size() == 3 and not penguin.steps[-1].done and penguin.steps[-1].text == words.mind.comes)
	sim.state.creatures.penguin = {"step": "settled", "since_utc": t0, "home_uid": null}
	Hopes.step(sim)
	check("once it lives here it is let go", sim.state.hope == "")
	var done := by_id(Tasks.finished(sim, words))
	check("and is among what is done, all of it, with the day", done.has("animal_penguin") and done.animal_penguin.steps.all(func(s: Dictionary) -> bool: return s.done) and done.animal_penguin.when == t0)
	check("new until it has been on the page", Tasks.is_new(sim, by_id(Tasks.open(sim, words)).stones))
	Tasks.shown(sim, Tasks.open(sim, words))
	check("and not after", not Tasks.open(sim, words).any(func(t: Dictionary) -> bool: return Tasks.is_new(sim, t)))


## Once most things are known there are still other ideas than a new dish.
func later() -> void:
	var t0 := 1782000000.0
	var sim := begin(t0)
	sim.resume(Homes.full(content), t0)
	sim.state.bag.stored_items = []
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id not in ["workbench", "wax_lamp"])
	sim.state.home.items.append({"id": "workbench", "uid": 9001, "tile": [0, 0], "turn": 0, "from_place": "long_sand"})
	sim.state.bag.materials = {"wax": 6}
	var has := func(id: String) -> bool: return Guide.ideas(sim, t0).any(func(i: Dictionary) -> bool: return i.id == id)
	check("nobody needs a lamp, so the bench isn't mentioned", not has.call("bench"))
	been(sim, "river_mouth")
	sim.state.creatures.erase("hawk_moths")
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return "lamp" not in content.objects.get(i.id, {}).get("tags", []))
	check("the bench comes up when it has what somebody is waiting for", has.call("bench"))
	sim.state.bag.materials = {"wax": 5}
	check("and not before", not has.call("bench"))
	sim.state.bag.materials = {"wax": 6}
	sim.state.bag.stored_items.append({"id": "wax_lamp", "from_place": "long_sand", "skin": null})
	check("nor for what they have", not has.call("bench"))
	sim.state.visit.number = 3
	var first: String = Guide.ideas(sim, t0)[0].id
	check("whoever is waving comes first", first.begins_with("line_") or Residents.unmet(sim).is_empty())
	sim.state.visit.number = 40
	var late := Guide.ideas(sim, t0).map(func(i: Dictionary) -> String: return i.id)
	check("and after many visits something else may", not late[0].begins_with("line_") and (Residents.unmet(sim).is_empty() or late.any(func(id: String) -> bool: return id.begins_with("line_"))))


func stories() -> void:
	var sim := begin(1782000000.0)
	been(sim, "river_mouth")
	var one: Dictionary = by_id(Tasks.open(sim, words)).landing
	check("first there is only Bartle", one.steps.size() == 1 and not one.steps[0].done)
	sim.state.people.bartle = {"talks": 1}
	one = by_id(Tasks.open(sim, words)).landing
	check("then what he leads to, with him ticked off", one.steps.size() == 3 and one.steps[0].done and Tasks.next_step(one).idea == "lamp")
	sim.state.choices.c_lamp = "lit"
	for step: String in ["boathouse_open", "boathouse", "told:boathouse"]:
		check("not done before %s" % step, by_id(Tasks.open(sim, words)).has("landing"))
		sim.mark_seen(step)
	check("then it is done", by_id(Tasks.finished(sim, words)).landing.steps.size() == 5)
	check("Nell's picture waits for all the stories", not by_id(Tasks.all(sim, words)).has("picture"))
	been(sim, "long_sand")
	check("a name that would give something away comes late", by_id(Tasks.open(sim, words)).ring.title == "The ring of shells")
	been(sim, "washing_cove", 2)
	check("the odd sock is at the cove", by_id(Tasks.open(sim, words)).sock.place == "washing_cove")
	Tales.take_sock(sim)
	check("and then at home", by_id(Tasks.open(sim, words)).sock.place == Tasks.HOME and by_id(Tasks.open(sim, words)).sock.steps.size() == 2)
	var line: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "washing_line")[0]
	sim.put_away(line)
	check("with the line put away, that comes first", Tasks.next_step(by_id(Tasks.open(sim, words)).sock).idea == "sock_line" and Guide.ideas(sim, 1782000000.0).any(func(i: Dictionary) -> bool: return i.id == "sock_line"))


func favours() -> void:
	var t0 := 1782000000.0
	var sim := begin(t0)
	Favours.ask(sim, "f_line", t0)
	Favours.ask(sim, "f_bun", t0)
	var open := by_id(Tasks.open(sim, words))
	check("a favour has the doing and the telling", open.f_line.steps.size() == 3 and open.f_line.steps[1].need == 2 and Tasks.leads_to(sim, open.f_line).home)
	check("a parcel has been taken and is still to give", open.f_bun.steps[0].done and not open.f_bun.steps[1].done and open.f_bun.place == "river_mouth")
	sim.state.choices.c_lamp = "dark"
	sim.state.visit.number = 5
	check("Bartle is looked for at home on the days he sits up there", Shore.bartle_is_visiting(sim) and by_id(Tasks.open(sim, words)).f_bun.place == Tasks.HOME \
			and Favours.open(sim).all(func(f: Dictionary) -> bool: return f.id != "f_bun" or f.place == ""))
	sim.state.visit.number = 6
	check("and at the river on the others", by_id(Tasks.open(sim, words)).f_bun.place == "river_mouth")
	Favours.tell(sim, "r_hetty", t0)
	Favours.ask(sim, "f_oven", t0)
	check("Hetty is looked for at the cove", by_id(Tasks.open(sim, words)).f_oven.place == "washing_cove")
	Folk.of(sim).caller = {"who": "baker", "visit": int(Folk.of(sim).visit)}
	check("and at home while she has tea there", by_id(Tasks.open(sim, words)).f_oven.place == Tasks.HOME)
	Favours.ask(sim, "f_river", t0)
	var fitch := func() -> String: return by_id(Tasks.open(sim, words)).f_river.place
	check("whoever walks about is looked for along the coast", fitch.call() == Tasks.ABOUT)
	check("while what is to be done is somewhere else, and that is where it leads", Tasks.leads_to(sim, by_id(Tasks.open(sim, words)).f_river).place == "river_mouth")
	Folk.of(sim).caller = {"who": "mapmaker", "visit": int(Folk.of(sim).visit)}
	check("and at home while they are there", fitch.call() == Tasks.HOME)
	Favours.finish(sim, "f_line", t0 + 5)
	check("finished, it is among what is done", by_id(Tasks.finished(sim, words)).f_line.when == t0 + 5)


## The lines that say whose trouble something is belong to somebody, and a tool is made for whoever is waiting for it.
func whose_trouble() -> void:
	var sim := begin(1782000000.0)
	for key: String in Tasks._file.news:
		var who := key.get_slice(":", 0)
		check("%s is a part of a story" % key, Named.chapters(who).any(func(c: Dictionary) -> bool: return c.id == key.get_slice(":", 1)))
	for who: String in Named.all():
		for c: Dictionary in Named.chapters(who):
			check("%s:%s has a line of its own" % [who, c.id], c.get("aside", false) or c.id in ["met", "hello"] or Tasks._file.needs.has("do_%s_%s" % [who, c.id]) or Tasks._file.news.has("%s:%s" % [who, c.id]))
	for id: String in Tasks._file.made_for:
		check("%s can be built" % id, content.objects.has(id) and Tasks._file.made_for[id].why != "")
	check("nobody waits for a saw before they are known", Quests.made_for(sim, "saw_bench").is_empty())
	Named.of(sim)["monty"] = Named.NEW.duplicate(true).merged({"told": {"crooked": 1.0}}, true)
	var after: bool = Quests.made_for(sim, "saw_bench").get("who", "") == "named:monty"
	check("and then somebody does", after)


## A small crab that has outgrown its shell, and a bigger one that was put down in a hut.
func a_shell_indoors() -> void:
	var t0 := 1782000000.0
	var sim := begin(t0)
	sim.crabs.data.waiting.long_sand = {"kind": "biscuit", "glaze": 0, "from_utc": t0, "met": false, "shell": ""}
	sim.crabs.meet("long_sand", t0)
	sim.crabs.bring_home("long_sand", t0).shared = 99
	check("a big shell is to be found first", not by_id(Tasks.open(sim, words)).big_shell.steps[0].done)
	sim.state.rooms = {"1": {"items": [{"id": "shell_ridged", "uid": 900, "tile": [20, 0], "turn": 0}], "plants": [], "terraces": ["room_hut"], "next_uid": 901}}
	var steps: Array = by_id(Tasks.open(sim, words)).big_shell.steps
	check("one in a hut has been found, and the garden is where it is wanted", steps[0].done and not steps[1].done and "garden" in steps[1].text)


## In every home there is: whatever Nipper has to suggest that isn't only for the moment is on the page.
func everything_said() -> void:
	var homes := {"new": Homes.new_home(content), "early": Homes.early(), "full": Homes.full(content)}
	for file: String in DirAccess.get_files_at("res://tests/homes"):
		if file.ends_with(".json"):
			homes[file] = SaveFile.decode(FileAccess.get_file_as_string("res://tests/homes/" + file))
	for name: String in homes:
		if homes[name].is_empty():
			continue
		var sim := Sim.new(content, 7)
		var now := float(homes[name].last_seen_utc) + 60.0
		sim.resume(homes[name], now)
		for at: String in [""] + sim.state.places.keys():
			if at != "" and sim.been_to(at):
				sim.ashore = true
				sim.state.crab.place = content.places[at].get("walk_in_from", at)
				sim.walked_in = at if content.places[at].has("walk_in_from") else ""
			elif at != "":
				continue
			var ideas := []
			for t: Dictionary in Tasks.open(sim, words):
				ideas.append_array(t.steps.filter(func(s: Dictionary) -> bool: return not s.done).map(func(s: Dictionary) -> String: return s.idea))
				check("%s: %s has a sign, a name and steps" % [name, t.id], t.kind in SignModels.KINDS and t.title != "" and not "{" in t.title and t.steps.all(func(s: Dictionary) -> bool: return s.text != "" and not "{" in s.text))
			for idea: Dictionary in Guide.ideas(sim, now) + Guide.chat(sim, now).filter(func(c: Dictionary) -> bool: return content.creatures.has(c.id)):
				if idea.id in PASSING or idea.id.begins_with("use_") or idea.id.begins_with("hope_"):
					continue
				check("%s, %s: '%s' is on the page" % [name, at if at != "" else "home", idea.id], idea.id in ideas)
