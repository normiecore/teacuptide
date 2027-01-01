extends "res://tests/pastime_kit.gd"
## The finds that belong to somebody: carried to them, given back in a talk, seen at their place from then on, and spoken of
## another day. And the one that is locked.
##   scripts/test.py sea_finds_owned
##   godot --path game --fixed-fps 30 -s res://tests/sea_finds_owned_test.gd -- FOLDER [washed_bell,washed_lamp,box]

const DAY := 86400.0
## Where each is met, where the player stands for it, and where they look at it from.
const MET := {
	"washed_bell": ["washing_cove", Vector2i(5, 9), Vector2i(4, 7)],
	"washed_trumpet": ["sounding_caves", Vector2i(11, 11), Vector2i(12, 11)],
	"washed_board": ["sounding_caves", Vector2i(5, 11), Vector2i(4, 12)],
	"washed_lamp": ["river_mouth", Vector2i(6, -1), Vector2i(4, -2)],
}


func _init() -> void:
	Story.switch(false)  # A new home that skips its first hour: with the story, that hour and the parts after it still hold back what this is about.


func play() -> void:
	light("day")
	rules()
	the_box()
	for id: String in MET:
		if wants(id):
			await one(id)
	if wants("box"):
		await key_and_punch()


## Everything there is to tell has been told, long ago.
func all_told(s: Sim, at: float) -> void:
	for who: String in Folk.people():
		s.state.people[who] = {"talks": 9}
	for scene: Dictionary in Scenes.all():  # Whoever has heard all this has seen them.
		Scenes.saw(s, scene.id)
	for id: String in s.content.choices:
		s.state.choices[id] = s.content.choices[id].b.id
	for id: String in Folk.moments().keys() + Folk.rides().keys():
		Favours.of(s).told[id] = at
	for id: String in Favours.all():
		if not Favours.is_washed(id):
			Favours.of(s).asked[id] = at
			Favours.of(s).done[id] = at
	for id: String in Named.all():
		var kept: Dictionary = Named.NEW.duplicate(true)
		for c: Dictionary in Named.chapters(id):
			kept.told[c.id] = at
		Named.of(s)[id] = kept


## As if it had been brought home, rubbed and mended.
func mended(s: Sim, id: String, now: float, last := false) -> Dictionary:
	SeaFinds.of(s).lump = {"id": id, "n": 0, "in": "bag", "rubbed": "1".repeat(SeaFinds.ACROSS * SeaFinds.DOWN), "look": {}}
	for p: Dictionary in SeaFinds.parts(id):
		for m: String in p.of:
			s.state.bag.materials[m] = 9
		SeaFinds.choose(s, p.part, p.of.keys()[-1 if last else 0])
	return SeaFinds.mend_it(s, now)


func rules() -> void:
	var now: float = main.clock.now()
	for id: String in MET:
		var s := Sim.new(main.content, 7)
		s.start_new(now - 60.0 * DAY)
		s.state.last_seen_utc = now
		all_told(s, now - 30.0 * DAY)
		var f: Dictionary = SeaFinds.all()[id]
		check(SeaFinds.carried(s).is_empty() and not mended(s, id, now).is_empty(), "%s is mended" % id)
		check(SeaFinds.carried(s).get("id") == id and Favours.parcels(s) == [id], "%s is carried" % id)
		check(not s.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id == id), "and isn't something to put out at home")
		var task: Array = Tasks.open(s, main.words).filter(func(t: Dictionary) -> bool: return t.id == id)
		check(task.size() == 1 and task[0].title == f.line and not str(task).contains("Somebody"), "it is on the page of things to do: %s" % [task])
		check(Hopes.favour(s, id).get("who") == f.to, "and can be kept at the top")
		check(Named.manner(s, f.to, now) == "news" if Named.all().has(f.to) else Folk.has_news(s, f.to, MET[id][0]), "%s has something new to say" % id)
		var looked := SeaFinds.look_of(s, id).duplicate()
		check(looked.size() == SeaFinds.parts(id).size(), "what it was mended with is remembered")
		check(SeaFinds.give_back(s, "nobody", now).is_empty() and SeaFinds.give_back(s, f.to, now).get("id") == id, "only its owner takes it")
		check(SeaFinds.was_given(s, id) and SeaFinds.carried(s).is_empty() and SeaFinds.later(s, f.to) == "", "they have it, and say nothing more that day")
		s.state = SaveFile.decode(SaveFile.encode(s.state))
		check(Mend.home(s.state, main.content, now).is_empty() and SeaFinds.look_of(s, id) == looked and SeaFinds.was_given(s, id), "saved and opened again")
		s.state.last_seen_utc = now + 2.0 * DAY
		s.state.crab.place = "sounding_caves"
		s.ashore = true
		check(SeaFinds.later(s, f.to) == f.later, "another day they speak of it")
		s.state.visit.number += 1
		Folk.new_visit(s, now + 2.0 * DAY)
		var said := [says(s, f.to), says(s, f.to)]
		check(said[0] == f.later and said[1] != f.later, "once, before anything else: %s" % [said])
		check(Retold.of(s, {"id": f.to, "kind": "named" if Named.all().has(f.to) else "folk"}, main.words).any(func(t: Dictionary) -> bool: return t.says == f.take), "and it can be read again")


## The next thing for any day, heard to the end.
func says(s: Sim, who: String) -> String:
	if Named.all().has(who):
		var words := Named.small_talk(s, who)
		Named.heard(s, who, words)
		return words
	var what := Folk.next(s, who)
	Folk.heard(s, who, what, float(s.state.last_seen_utc))
	return what.say[0]


func the_box() -> void:
	var now: float = main.clock.now()
	var s := Sim.new(main.content, 7)
	s.start_new(now)
	Unfold.met_alone(s, SeaFinds.PART, now)
	for id: String in SeaFinds.all():
		if id != "tin_box" and SeaFinds.all()[id].kind != "everyday":
			SeaFinds.of(s).made[id] = {"n": 1, "t": now}
	Favours.tell(s, "r_hetty", now)
	check(SeaFinds.next_special(s) == "", "it doesn't come to somebody without the key")
	s.state.bag.keepsakes.append("k_key")
	check(SeaFinds.next_special(s) == "tin_box", "and does to somebody who has it")
	SeaFinds.of(s).lump = {"id": "tin_box", "n": 0, "in": "bag", "rubbed": "0".repeat(SeaFinds.ACROSS * SeaFinds.DOWN), "look": {}}
	check(not SeaFinds.can_mend(s), "nothing is opened under a crust")
	SeaFinds.rub(s, range(SeaFinds.ACROSS * SeaFinds.DOWN))
	check(Presents.stays(s, "keepsake", "k_key") != "" and Presents.stays(s, "keepsake", "k_button") == "", "nobody gives the key away before")
	var before := SeaFinds.about_keepsake(s, main.words, "k_key")
	s.state.bag.keepsakes.erase("k_key")
	check(not SeaFinds.can_mend(s), "it wants its key")
	s.state.home.items.append({"uid": 900, "id": "keepsake_shelf", "tile": [3, 3], "turn": 0, "shows": ["k_key"]})
	check(SeaFinds.can_mend(s) and not SeaFinds.can_polish(s), "which may stand on a shelf")
	var had: Dictionary = s.state.bag.materials.duplicate()
	var thing := SeaFinds.mend_it(s, now)
	check(thing.get("got") == {"keepsake": "ticket_punch"} and "ticket_punch" in s.state.bag.keepsakes and s.state.bag.materials == had, "what was in it is in the satchel, and nothing is used up")
	check(Berg.has_keepsake(s, "k_key") and Presents.stays(s, "keepsake", "k_key") == "", "the key stays, and may be given away now")
	check(SeaFinds.about_keepsake(s, main.words, "k_key") != before, "and is known for what it is")
	check(not s.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id == "tin_box") and SeaFinds.next_special(s) == "", "it comes once")


# --- By touch -----------------------------------------------------------------------------------------------------------


func one(id: String) -> void:
	var f: Dictionary = SeaFinds.all()[id]
	var now: float = main.clock.now()
	if main.shore:
		main.ashore.leave_now()
		main.ashore.reset()
		main.set_mode(main.Mode.HOME)
		await wait(0.5)
	all_told(sim, now - 30.0 * DAY)
	Favours.done(sim).erase(id)
	Favours.of(sim).asked.erase(id)
	mended(sim, id, now)
	Folk.of(sim).about = {}
	await stand_on(MET[id][0])
	var s: Shore = main.shore
	check(not is_instance_valid(s.extras.get(id)), "%s isn't there yet" % id)
	main.walker.enter(MET[id][1], s.at, s.can_walk)
	main.view.recentre()
	await wait(2.5)
	main.hud.hush()
	var named := Named.all().has(f.to)
	var who := func() -> Node3D: return main.neighbours.node_of(f.to) if named else s.people.get(f.to)
	await until(func() -> bool: return is_instance_valid(who.call()) and who.call().visible, "whoever it belongs to is here", 60.0)
	check(main.beckon.asks.any(func(ask: Callable) -> bool: return ask.call().any(func(a: Dictionary) -> bool: return a.node == who.call() and a.new)), "with something new to say")
	await picture(id + "_before")
	if named:
		main.whereabouts.tap(on_screen(main.whereabouts._high(where_is(f.to), f.to)), 60.0)
	else:
		main.ashore.go_and_talk(f.to)
	await until(func() -> bool: return main.hud.has_bubble(), "a touch talks to them")
	await wait(1.5)
	await picture(id + "_talk")
	check(not SeaFinds.was_given(sim, id), "it counts once it has all been heard")
	var seeds: int = sim.state.bag.seeds.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)
	for i in 14:
		if SeaFinds.was_given(sim, id):
			break
		await tap_at(Vector2(195, 760))
		await wait(0.8)
	check(SeaFinds.was_given(sim, id), "%s is given back" % id)
	check(sim.state.bag.seeds.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0) == seeds + 1, "for a seed")
	await hear_out()
	# Another day it is there for good.
	Favours.of(sim).done[id] = now - 2.0 * DAY
	s.show_life(sim)
	main.whereabouts.ask_again = true
	check(is_instance_valid(s.extras.get(id)), "and it is where it belongs")
	main.walker.enter(MET[id][2], s.at, s.can_walk)
	main.view.recentre()
	await wait(4.0)
	main.hud.hush()
	await picture(id + "_there")
	var at: Array = GivenBack.where(s, id)
	check(not s.is_cut_off(at[1]) and s.can_walk(at[1]), "there is a way to %s" % id)
	if id == "washed_lamp":
		light("dusk")
		await wait(2.0)
		check(not GivenBack.lamps(s).is_empty(), "it shines")
		await picture(id + "_evening")
		light("day")
	if id == "washed_board":
		check(SeaFinds.has_company(sim) and main.whereabouts.spots.sounding_caves.has_node("next_in_line"), "somebody waits behind")
	main.hud.hush()
	if id == "washed_bell":
		check(not main.stories.points(s).any(func(p: Array) -> bool: return p[0] == id), "nobody rings what is out of sight, with the hut out of the way")
		main.view.turn = PI
		await wait(2.5)
	check(main.stories.points(s).any(func(p: Array) -> bool: return p[0] == id), "it answers a touch")
	main.stories.go_to(id)
	await until(func() -> bool: return not main.walker.is_walking(), "walking over to it")
	await wait(0.3)
	if id != "washed_bell":
		check(main.hud.toast_text() == f.carry + ".", "and says what it is: %s" % main.hud.toast_text())
	await picture(id + "_touched")
	await wait(2.0)


func where_is(who: String) -> String:
	for place: String in main.whereabouts.spots:
		if is_instance_valid(main.whereabouts.spots[place]) and main.whereabouts.spots[place].has(who):
			return place
	return ""


func key_and_punch() -> void:
	SeaFinds.of(sim).made.tin_box = {"n": 1, "t": 1.0}
	check(main.words.keepsakes.has("ticket_punch") and Friends._is_keepsake("ticket_punch", main.content), "what was in it is a keepsake like any other")
	check(FoodModels.keepsake("ticket_punch").get_aabb().size.y > 0.02, "with a drawing")
