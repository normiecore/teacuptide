extends SceneTree
## Checks the animals and the rules for who turns up, without drawing anything. Run with:
## godot --headless --path game -s res://tests/wildlife_test.gd

const DAY := 86400.0
const START := 1_798_000_000.0
const PLACES := ["long_sand", "river_mouth", "green_pool", "grass_shoulder", "sounding_caves", "washing_cove", "iceberg", "home"]
const LIGHTS := ["dawn", "day", "dusk", "night"]
const LOTS := {"bough": 3, "post": 3, "ledge": 3, "rock": 3, "log": 3, "pool": 3, "flowers": 3, "reeds": 3, "mud": 3, "perch": 3, "bowl": 1, "basin": 1, "stool": 2, "bath": 2}
var failures := 0
var content := Content.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	for test: String in ["data", "drawn", "faces", "somebody", "who_comes", "ground_brings", "nobody_leaves", "old_home", "known_first", "held_back", "one_at_a_time", "after_news", "a_month", "everybody_in_the_end"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func opening() -> Sim:
	var sim := Sim.new(content, 5)
	sim.start_new(START)
	return sim


func test_data() -> void:
	check(Wildlife.all().size() >= 71, "there are 71 animals")
	for id: String in Wildlife.all():
		var a: Dictionary = Wildlife.all()[id]
		check(ResourceLoader.exists("res://look/models/animals/%s.gd" % id), "%s has a model" % id)
		check((a.where.size() > 0 or a.has("passes") or a.has("caught") or CoastWalk.data.animals.any(func(p: Dictionary) -> bool: return p.who.any(func(w: Dictionary) -> bool: return w.id == a.get("along", "") or w.id == id and a.has("along")))) and a.lines.size() >= 2 and a.meet != "" and a.gentle != "" and a.fact != "", "%s has a place to be and things to be said about it" % id)
		check(Wildlife.OFTEN.has(a.often), "%s: how often is known" % id)
		check(Deeds.fault(content, a.get("after", [])) == "" and Deeds.is_lasting(a.get("after", [])), "%s: what it waits for can be done, and stays done: %s" % [id, Deeds.fault(content, a.get("after", []))])
		var kinds: Array = Animal.code(id).KINDS
		check(kinds.map(func(k: Dictionary) -> String: return k.id) == a.kinds.map(func(k: Dictionary) -> String: return k.id), "%s: its colourings are in the same order as in the model" % id)
		for where: Dictionary in a.where:
			check(Shore.LAYOUTS.has(where.place) or where.place in PLACES + ["sea", "sky"], "%s: %s is a place" % [id, where.place])
		for line: String in a.lines + [a.meet, a.gentle, a.fact] + (a.awake.lines + [a.awake.meet, a.awake.gentle] if a.has("awake") else []):
			check(line.length() < 130 and not "—" in line, "%s: a line that fits: %s" % [id, line])


## Whether any of it glows like the sea at night: paint.gdshader takes a glow between -1.5 and 0 for that. A player asked whether
## the water rat had something on.
func _shines_blue(arrays: Array) -> bool:
	return Array(arrays[Mesh.ARRAY_TEX_UV2]).any(func(how: Vector2) -> bool: return how.y < -0.001 and how.y > -1.5)


func test_drawn() -> void:
	for id: String in Wildlife.all():
		var d := Skins.of(id)
		check(not d.is_empty() and d.get("from", "") == Skins.signature(id), "%s is stored as it is drawn now (tools/animal_skins.gd)" % id)
		if d.is_empty():
			continue
		check(d.kinds.size() == Wildlife.all()[id].kinds.size(), "%s: every colouring is stored" % id)
		check(not _shines_blue(Skins.parts(id, 0)[0]), "%s doesn't shine blue at night" % id)
		var faced: bool = Animal.code(id).ABOUT.has("face")  # Those who may be somebody. There are few of them at a time.
		var most := 4000 if faced else 3000
		for shape: Dictionary in d.shapes:
			check(shape.held[Mesh.ARRAY_INDEX].size() / 3 <= most, "%s: at most %d triangles, not %d" % [id, most, shape.held[Mesh.ARRAY_INDEX].size() / 3])
			check(shape.joints.size() <= (Animal.MOST_WITH_FACE if faced else Figure.MOST) + 1, "%s: too many joints, %d" % [id, shape.joints.size() - 1])
			check(shape.joints.any(func(j: Array) -> bool: return j[0] == "lid_l") == faced, "%s has a face if its ABOUT says so" % id)
			if faced:  # Far off nobody sees a lid.
				check(not shape.simpler.is_empty() and shape.simpler.values()[-1].size() / 3 <= 1700, "%s: light from a distance, not %s" % [id, shape.simpler.values().map(func(t: PackedInt32Array) -> int: return t.size() / 3)])


## A face takes any mood and comes back, shuts its eyes to sleep, and looks at whoever is there.
func test_faces() -> void:
	var look := Look.new()
	root.add_child(look)
	for id: String in Wildlife.all():
		if not Animal.code(id).ABOUT.has("face"):
			continue
		var a := Animal.make(look, id)
		var held := func() -> Array: return ["lid_l", "lid_r", "low", "gaze_l", "gaze_r"].map(func(j: String) -> Transform3D: return a.bent(a.names[j]))
		var go := func(seconds: float) -> void:
			for i in int(seconds / 0.05):
				a._blink = 9.0
				a.step(0.05)
		a.near = Vector3(0, 0.6, 2.0)
		go.call(2.0)
		var usual: Array = held.call()
		for mood: String in Face.MOODS:
			a.mood = mood
			go.call(2.0)
			check(mood == "" or not held.call()[0].is_equal_approx(usual[0]), "%s looks %s" % [id, mood])
			check(held.call().all(func(t: Transform3D) -> bool: return t.is_finite()), "%s holds together when %s" % [id, mood])
		a.mood = "nothing of the kind"
		a.talking = 1.0
		go.call(3.0)
		check(a.talking == 0.0, "%s stops talking" % id)
		check(held.call()[0].basis.is_equal_approx(usual[0].basis), "%s goes back to its usual self" % id)
		var before: Transform3D = held.call()[3]
		a.near = Vector3(2.0, 0.6, 1.4)
		a.step(0.05)
		a.step(0.05)
		check(not before.is_equal_approx(held.call()[3]), "%s: its eyes follow you" % id)
		a.play("sleep")
		go.call(1.0)
		check(a.shut and absf(a.bent(a.names.lid_l).basis.get_rotation_quaternion().get_angle()) > 0.9, "%s shuts its eyes to sleep" % id)
		a.be_somebody(3)
		check(Face.NATURES.has(a.nature), "%s is somebody" % id)
		a.free()
	look.free()


## Those with a name are drawn like the kinds, but don't stand among the animals to be found.
func test_somebody() -> void:
	var look := Look.new()
	root.add_child(look)
	for file in DirAccess.get_files_at(Animal.FOLDER):
		var id := file.trim_suffix(".remap").trim_suffix(".gd")
		if "." in id or Wildlife.all().has(id):
			continue
		var d := Skins.of(id)
		check(d.get("from", "") == Skins.signature(id), "%s is stored as they are drawn now (tools/animal_skins.gd)" % id)
		if d.is_empty():
			continue
		for shape: Dictionary in d.shapes:
			check(shape.held[Mesh.ARRAY_INDEX].size() / 3 <= 4600, "%s: at most 4,600 triangles, not %d" % [id, shape.held[Mesh.ARRAY_INDEX].size() / 3])
			check(shape.joints.size() <= Animal.MOST_WITH_FACE + 1, "%s: too many joints, %d" % [id, shape.joints.size() - 1])
		var a := Animal.make(look, id)
		check(a.names.has("lid_l"), "%s has a face" % id)
		for what: String in ["rest", "go", "sleep", "wary"] + a.about.get("acts", []):
			check(a.can(what), "%s can %s" % [id, what])
			a.play(what)
			for i in 60:
				a.step(0.05, 0.02 if what == "go" else 0.0)
			var box := a.box_now()
			check(box.is_finite() and box.size.length() < 6.0 * float(a.about.size), "%s holds together: %s" % [id, what])
		a.free()
	look.free()


func test_blankets_keep_their_colours_at_night() -> void:
	for id: String in ["patchwork", "patchwork_cushion"]:
		check(not _shines_blue(SewingModels.get_mesh(id, SewingModels.SAMPLE).surface_get_arrays(0)), "%s doesn't shine blue at night" % id)


func test_who_comes() -> void:
	for place: String in PLACES:
		for light: String in LIGHTS:
			var sim := opening()
			for id: String in Wildlife.all():
				Wildlife.meet(sim, id, 0, START)
			for visit in 12:
				sim.state.visit.number = visit
				var here := Wildlife.about(sim, place, light, "clear", LOTS)
				check(here.size() <= Wildlife.HOW_MANY[place], "%s by %s: not a crowd" % [place, light])
				for each: Dictionary in here:
					check(Wildlife.all()[each.id].where.any(func(w: Dictionary) -> bool: return Wildlife.fits(w, place, light)), "%s belongs at %s by %s" % [each.id, place, light])
					check(each.kind < Wildlife.all()[each.id].kinds.size(), "%s: a colouring there is" % each.id)
	check(Wildlife.about(opening(), "long_sand", "day", "clear", {}).all(func(e: Dictionary) -> bool: return e.spot not in LOTS), "without a perch nobody perches")


## Every ground in the Build tray has somebody who comes for it at any hour, and nobody comes for ground that isn't there.
func test_ground_brings() -> void:
	var sim := opening()
	for ground: String in Groundwork.SURFACES:
		check(Wildlife._data.words.grounds.has(ground) and Wildlife._data.words.short.has(ground), "there are words for %s" % ground)
		for light: String in LIGHTS:
			var who := Wildlife.who_comes_for(sim, ground, light, "clear", [], 3)
			check(not who.is_empty() or ground == "grass" and light == "night", "somebody comes for %s by %s" % [ground, light])
			check(who.is_empty() or Wildlife.all()[who.id].often != "rare" and not Wildlife.is_held_back(sim, who.id), "and not the rare one first, nor one it is too early for")
	Wildlife.meet(sim, "lyrebird", 0, START)
	Wildlife.meet(sim, "turnstone", 0, START)
	check(range(9).all(func(n: int) -> bool: return Wildlife.who_comes_for(sim, "sand", "day", "clear", [], n).id == "turnstone"), "one already known comes before anybody new")
	Wildlife.meet(sim, "quokka", 0, START)
	check(Wildlife.who_comes_for(sim, "moss", "night", "clear", [], 3).id == "quokka", "and one that was held back, once it is known")
	for visit in 60:
		sim.state.visit.number = visit
		for each: Dictionary in Wildlife.about(sim, "home", LIGHTS[visit % 4], "clear", LOTS, 4, func(what: String) -> bool: return what == "on:moss"):
			check(each.on in ["", "moss"], "%s doesn't come for %s that isn't there" % [each.id, each.on])
	sim.state.home.items.clear()
	for x in 4:
		sim.state.home.items.append({"id": "ground_sand", "uid": 900 + x, "tile": [x, 2], "turn": 0, "back": {}})
	check(Groundwork.patches(sim).keys() == ["sand"], "four squares together are a patch")
	sim.state.home.items.pop_at(1)
	Groundwork._known_of = []
	check(Groundwork.patches(sim).is_empty(), "and three are not")


func test_nobody_leaves() -> void:
	var sim := opening()
	Wildlife.meet(sim, "quokka", 0, START)
	Wildlife.befriend(sim, "quokka", START)
	Wildlife.meet(sim, "quokka", 1, START + 60.0)
	var kept := Sim.new(content, 5)
	kept.state = JSON.parse_string(JSON.stringify(sim.state))
	check(Wildlife.has_met(kept, "quokka") and Wildlife.is_friendly(kept, "quokka") and Wildlife.kinds_met(kept, "quokka").size() == 2, "who was met is still there after saving")
	check(Wildlife.has_met(kept, "quokka") and Wildlife.about(kept, "grass_shoulder", "day", "clear", LOTS) != null, "and a year away changes nothing")


const NAMED := ["button", "walter", "pearl", "monty", "sid", "doris", "norris"]


func test_old_home() -> void:
	var sim := Sim.new(content, 5)
	sim.state = JSON.parse_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	sim.state.erase("wildlife")
	check(Wildlife.met(sim).is_empty(), "an older home has met nobody yet")
	var came := false
	for visit in Wildlife.DRY + 1:
		sim.state.visit.number += 1
		var here := Wildlife.about(sim, "long_sand", "day", "clear", LOTS)
		Wildlife.landed(sim, here)
		came = came or not here.is_empty()
	check(came, "and before long somebody comes")
	Wildlife.meet(sim, "gull", 0, START)
	check(Wildlife.has_met(sim, "gull"), "and can be met")


## One more chapter of somebody's story has been told. The stories here are made up, so that this test stays as it is when
## the real ones change.
func told(sim: Sim, id: String, at: float) -> void:
	Named._kept(sim, id).told[Named.chapters(id)[Named.step(sim, id)].id] = at


## Does all this at once: nobody with a name but these, and back to everybody afterwards.
func with_stories(stories: Dictionary, what: Callable) -> void:
	var real := Named._data
	Named._data = {"neighbours": stories}
	what.call()
	Named._data = real


func small_ones() -> Dictionary:
	var out := {}
	for id: String in ["pim", "bo", "dilly", "tuck"]:
		out[id] = {"name": id, "chapters": [{"id": "met"}]}
	for id: String in NAMED:
		out[id] = {"name": id, "chapters": range(12).map(func(n: int) -> Dictionary: return {"id": str(n)})}
	return out


func test_known_first() -> void:
	with_stories(small_ones(), func() -> void:
		var sim := opening()
		for id: String in ["gull", "wagtail", "tern", "plover"]:
			Wildlife.meet(sim, id, 0, START)
		check(range(40).all(func(n: int) -> bool:
			sim.state.visit.number = n
			return Wildlife.about(sim, "long_sand", "day", "clear", LOTS).all(func(e: Dictionary) -> bool: return Wildlife.has_met(sim, e.id))), "nobody new straight after somebody new")
		sim.state.wildlife.dry = 1
		var with_new := 0
		for visit in 400:
			sim.state.visit.number = visit
			var here := Wildlife.about(sim, "long_sand", "day", "clear", LOTS)
			var fresh := here.filter(func(e: Dictionary) -> bool: return not Wildlife.has_met(sim, e.id))
			check(fresh.size() <= 1, "at most one is new")
			check(here.size() == Wildlife.room(sim, "long_sand") and Wildlife.has_met(sim, here[0].id), "those already known are there, and come first")
			check(JSON.stringify(here) == JSON.stringify(Wildlife.about(sim, "long_sand", "day", "clear", LOTS)), "looking twice gives the same")
			with_new += fresh.size()
		check(with_new > 60 and with_new < 160, "somebody new only now and then (%d of 400)" % with_new)
		sim.state.wildlife.dry = Wildlife.DRY
		var here := Wildlife.about(sim, "long_sand", "day", "clear", LOTS)
		check(here.any(func(e: Dictionary) -> bool: return not Wildlife.has_met(sim, e.id)), "but for certain after a long time without"))


func test_held_back() -> void:
	with_stories(small_ones(), func() -> void:
		var sim := opening()
		sim.state.wildlife.dry = Wildlife.DRY
		var held := Wildlife.all().keys().filter(func(id: String) -> bool: return Wildlife.all()[id].has("after"))
		for id: String in ["quokka", "kangaroo", "wombat", "echidna", "tree_roo", "possum", "glider", "cassowary", "goanna"]:
			check(id in held and Wildlife.is_held_back(sim, id), "a new home has no %s yet" % id)
		for visit in 200:
			sim.state.visit.number = visit
			var place: String = ["grass_shoulder", "green_pool", "river_mouth", "home"][visit % 4]
			for each: Dictionary in Wildlife.about(sim, place, LIGHTS[visit / 4 % 4], "clear", LOTS, 5, func(_what: String) -> bool: return true):
				check(each.id not in held, "too early for a %s" % each.id)
		Wildlife.meet(sim, "kangaroo", 0, START)
		sim.state.wildlife.dry = 0
		check(not Wildlife.is_held_back(sim, "kangaroo") and range(20).any(func(n: int) -> bool:
			sim.state.visit.number = n
			return Wildlife.about(sim, "grass_shoulder", "dusk", "clear", LOTS).any(func(e: Dictionary) -> bool: return e.id == "kangaroo")), "one that was met before goes on coming"))


## As the weeks go by and the garden grows, the large ones become possible one after another.
func test_one_at_a_time() -> void:
	with_stories(small_ones(), func() -> void:
		var sim := opening()
		var garden := content.plants.keys()
		sim.state.places["green_pool"] = {"visits": 1}
		var free := []
		for day in 60:
			sim.state.last_seen_utc = START + day * DAY
			if day in [1, 3, 5, 7]:
				told(sim, ["pim", "bo", "dilly", "tuck"][day / 2], START + day * DAY)
			elif day > 7:
				told(sim, NAMED[day % NAMED.size()], START + day * DAY)
			if day % 2 == 0 and day / 2 < garden.size():
				sim._event("grown", garden[day / 2], START + day * DAY)
			var now_free := Wildlife.all().keys().filter(func(id: String) -> bool: return Wildlife.all()[id].has("after") and not Wildlife.is_held_back(sim, id))
			check(now_free.size() <= free.size() + 1, "one at a time, not %s on day %d" % [now_free.filter(func(id: String) -> bool: return id not in free), day])
			free = now_free
		check(free.size() == Wildlife.all().values().filter(func(a: Dictionary) -> bool: return a.has("after")).size(), "and in the end all of them"))


func test_after_news() -> void:
	var stories := small_ones()
	stories["new"] = {"name": "New", "turn": 1, "at": "long_sand", "chapters": [{"id": "met"}, {"id": "more", "nights": 1}]}
	with_stories(stories, func() -> void:
		var sim := opening()
		sim.state.wildlife.dry = Wildlife.DRY
		var anybody_new := func() -> bool: return Wildlife.about(sim, "long_sand", "day", "clear", LOTS).any(func(e: Dictionary) -> bool: return not Wildlife.has_met(sim, e.id))
		check(Wildlife.has_news(sim, "long_sand") and not anybody_new.call(), "while somebody with a name can be met, nobody else new comes")
		sim.state.wildlife.dry = Wildlife.PATIENT
		check(Wildlife.has_news(sim, "long_sand") and anybody_new.call(), "but not for ever, if nobody goes to hear it")
		sim.state.wildlife.dry = Wildlife.DRY
		Wildlife.meet(sim, "gull", 0, START)
		check(Wildlife.about(sim, "long_sand", "day", "clear", LOTS).map(func(e: Dictionary) -> String: return e.id) == ["gull"], "but one already known does")
		Named.tell(sim, "new", START)
		check(not Wildlife.has_news(sim, "long_sand") and anybody_new.call(), "on a day without news there is room for another")
		sim.state.last_seen_utc = START + DAY
		check(Wildlife.has_news(sim, "long_sand") and not anybody_new.call(), "and not when there is more to tell")
		Named.tell(sim, "new", START + DAY)
		check(not Wildlife.has_news(sim, "long_sand") and anybody_new.call(), "until it has been told"))


## Two short visits a day, going round the places at whatever time it is.
func test_a_month() -> void:
	with_stories(small_ones(), _a_month)


func _a_month() -> void:
	var sim := opening()
	var found := []
	var garden := content.plants.keys()  # Something new grows up at home every other day, the quick ones first.
	garden.sort_custom(func(a: String, b: String) -> bool: return content.plants[a].grow_hours < content.plants[b].grow_hours)
	for day in 30:
		if day % 2 == 0:
			sim._event("grown", garden[day / 2], START + day * DAY)
		sim.state.last_seen_utc = START + day * DAY
		if day in [1, 3, 5, 7]:
			told(sim, ["pim", "bo", "dilly", "tuck"][day / 2], START + day * DAY)
		for half in 2:
			sim.state.visit.number = day * 2 + half
			var place: String = PLACES[randi() % 6]
			var here := Wildlife.about(sim, place, LIGHTS[randi() % 4], "clear", LOTS)
			Wildlife.landed(sim, here)
			for each: Dictionary in here:
				if randf() < 0.6:
					Wildlife.meet(sim, each.id, each.kind, START + day * DAY)
		found.append(Wildlife.met(sim).size())
	print("Met after 1, 3, 7, 14 and 30 days: ", [0, 2, 6, 13, 29].map(func(d: int) -> int: return found[d]))
	check(found[2] <= 4, "only a few are met in the first days, so that each can be known")
	check(found[13] >= 1, "and somebody within two weeks, with only one place seen at each visit")
	check(found[29] > found[13] and found[29] <= 16, "and there is still somebody new after two weeks, one now and then")


## Nothing is made impossible to meet by coming seldom or late: given time, a home where all has been told and grown meets
## everybody who comes of their own accord. Those with a place of their own, and those who only pass by, are met in other ways.
func test_everybody_in_the_end() -> void:
	with_stories(small_ones(), func() -> void:
		var sim := opening()
		for id: String in small_ones():
			for c: Dictionary in Named.chapters(id):
				told(sim, id, START)
		for id: String in content.plants:
			sim._event("grown", id, START)
		sim.state.places["green_pool"] = {"visits": 1}
		sim.state.last_seen_utc = START + 60 * DAY
		var lots := LOTS.merged({"hollow": 1, "bower": 1})
		for visit in 6000:
			sim.state.visit.number = visit
			var here := Wildlife.about(sim, PLACES[visit % 8], LIGHTS[visit / 8 % 4], "clear", lots, -1, func(_what: String) -> bool: return true)
			Wildlife.landed(sim, here)
			for each: Dictionary in here:
				Wildlife.meet(sim, each.id, each.kind, START)
		for id: String in Wildlife.all():
			if Wildlife.all()[id].where.any(func(w: Dictionary) -> bool: return w.spot != "resident"):
				check(Wildlife.has_met(sim, id), "%s is met in the end" % id))
