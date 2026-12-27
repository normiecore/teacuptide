extends "res://tests/together_test.gd"
## Two phones whose games are not equally new, and a home with no room left in it. Whatever one game knows and the other
## doesn't must stay out of the way, and out of everybody's saved home. Unknown ids all have NEW in them.
##   godot --headless --path game -s res://tests/hard_versions_test.gd

const NEW := "from_next_year"
const SUMS := 72.0  ## A frame may take as long as this many sums, half as much again as it does. The slowest is while a home with something on every tile of a grown crab is put up, behind the page that is being turned. See _time_a_sum.
const VISITS := 10

var pacer := Pacer.new()


## Runs each game itself, so that it can be timed.
class Pacer extends Node:
	var phones := {}
	var longest := {}  ## Milliseconds of the slowest frame since the last reset, by phone, and of all that both did in one.
	var _last := 0

	func _process(dt: float) -> void:
		var now := Time.get_ticks_usec()
		if _last > 0:
			longest.both = maxf(longest.get("both", 0.0), (now - _last) / 1000.0)
		_last = now
		for who: String in phones:
			var main: Node = phones[who].main
			main.set_process(false)
			var from := Time.get_ticks_usec()
			main._process(dt)
			longest[who] = maxf(longest.get(who, 0.0), (Time.get_ticks_usec() - from) / 1000.0)


func _initialize() -> void:
	await set_up(["ann", "ben"])
	for who: String in phones:
		phones[who].sim.state.friends.name = "n_fern" if who == "ann" else "n_wren"
	await play([newer_host, newer_things, newer_words, newer_place, newer_presents, newer_guest, bowl, own_parcel, left_alone, full_home, another_home_while_out])
	finish("Hard versions test")


func ben_goes_over() -> void:
	var ann: Together = phones.ann.main.together
	if not ann.hosting():
		ann._host_now()
		await until(ann.hosting, "Ann's home is open")
		ann.door.share()
		phones.ann.main.hud.close()
	phones.ben.main.together.visit(ann.door.code)
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING and company("ann").people.has("ben"), "Ben is at Ann's")


func ben_goes_home() -> void:
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME and not company("ann").people.has("ben"), "Ben is home again")


## The nearest tile with nothing on it.
func free_tile() -> Vector2i:
	return Friends.room_for(phones.ann.sim, "lantern", Vector2i(3, 4), company("ann").tiles("ann"))


func new_thing(more := {}) -> Dictionary:
	var sim: Sim = phones.ann.sim
	var at := free_tile()
	var thing := {"id": NEW, "uid": sim._uid(), "tile": [at.x, at.y], "turn": 0, "from_place": NEW, "skin": NEW, "placed_utc": 1766400000.0, "placed_at": NEW, "memory": NEW, NEW: {"a": [1, NEW]}}
	thing.merge(more, true)
	return thing


## A guest whose game is older sees the rest of the home as it is.
func newer_host() -> void:
	var sim: Sim = phones.ann.sim
	var known: int = sim.state.home.items.size()
	sim.state.home.items.append(new_thing())
	sim.state.home.items.append(new_thing({"id": "table", "holds": {"kind": NEW, "id": NEW}}))
	sim.state.home.items.append(new_thing({"id": "table", "holds": {"kind": "dish", "id": NEW}}))
	sim.state.home.items.append(new_thing({"id": "keepsake_shelf", "shows": [NEW, "s_teapot"]}))
	sim.state.home.items.append(new_thing({"id": "sandcastle", "tile": [30, 30], "by": ["n_" + NEW, "n_wren"], "built_utc": 1766400000.0}))
	sim.state.home.plants.append(new_thing({"stage": 1, "stage_ready_utc": null, "cared_this_stage": false, "gift_ready_utc": null}))
	sim.state.creatures[NEW] = {"step": "settled", "since_utc": 0.0, "home_uid": null}
	sim.state.creatures["gull"] = {"step": NEW, "since_utc": 0.0, "home_uid": null}
	sim.state[NEW] = {"a": 1}
	await ben_goes_over()
	var there := away("ben")
	check(there.sim.state.home.items.filter(func(i: Dictionary) -> bool: return there.sim.content.objects.has(i.id)).size() >= known + 3, "Ben sees all that he knows")
	check(there.home.things.size() >= known + 3, "and it stands there")
	check(not there.home.animals.has("gull"), "an animal doing something new isn't there")
	for thing: Dictionary in there.sim.state.home.items:
		if there.sim.content.objects.has(thing.id):
			check(there.sim.terrace_of(Sim.tile_of(thing)) != "", "nothing hangs in the air: %s" % [thing])
	check(there.home.things.size() == there.home.get_children().filter(func(n: Node) -> bool: return n in there.home.things.values()).size(), "all of it is drawn")


## And what changes while he is there.
func newer_things() -> void:
	var sim: Sim = phones.ann.sim
	var there := away("ben")
	var known: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "lantern")[0]
	sim.state.home.items.append(new_thing())
	sim.state.home.items.append(new_thing({"id": "table", "holds": {"kind": "gift", "id": NEW}}))
	sim.state.creatures["gull"].step = NEW + "2"
	sim.state.home.terraces.append(NEW)
	known.on = not sim.is_on(known)
	var on: bool = known.on
	await until(func() -> bool: return there.sim.is_on(there.sim.by_uid(int(known.uid))) == on, "Ben still hears what is new at Ann's")
	await wait(1.2)
	check(there.on() and there.home.things.has(int(known.uid)), "and is still there")
	sim.state.home.terraces.erase(NEW)
	phones.ben.main._time += 9.0
	for thing: Dictionary in there.sim.state.home.items.duplicate():
		if there.home.things.has(int(thing.uid)):
			there._use(thing)
	check(NEW not in phones.ben.main.hud.toast_text(), "no strange word is shown")
	phones.ben.main.walker.stop()


func newer_words() -> void:
	var ann: Party = phones.ann.main.together.party
	var ben: Party = phones.ben.main.together.party
	for each: Party in [ann, ben]:
		each.tell(NEW, {"id": NEW})
		each.tell("gesture", {"id": NEW})
		each.tell("say", {"id": NEW})
		each.tell("hand", {"do": NEW})
		each.tell("stance", {"a": NEW, "at": [0, 9.7, 0], "r": 0.0, "eat": NEW, NEW: 1})
		each.post.call("", true, JSON.stringify({"k": NEW, "x": NEW}))
		each.post.call("", true, JSON.stringify({"k": "present", "n": 77, "gift": {"kind": NEW, "id": NEW}, "with": {"why": NEW}}))
		phones["ann" if each == ann else "ben"].sim.state.friends.name = "n_" + NEW
		each.change_me({"name": "n_" + NEW, "worn": {"head": {"id": NEW, "dye": NEW}, NEW: {"id": NEW}}, "crab": {"kind": NEW, "age": NEW, "glaze": 40}, NEW: 3})
	ann.tell("site", {"id": NEW, "tile": [3, 3], "turn": 0, "done": 0, "need": 90})
	ann.tell("built", {"id": NEW, "by": ["n_" + NEW]})
	ann.tell("pot", {"name": NEW, "id": NEW})
	ann.tell("joy", {"uids": [990], NEW: true})
	ann.tell("pals", {"list": [{"uid": 5, "kind": NEW, "age": "little", "tile": [2, 3], "by": NEW}, {"uid": 6, "kind": "moss", "age": NEW, "glaze": 40, "tile": [2, 3], "by": NEW}]})
	await wait(1.0)
	ann.tell("pal", {"u": 6, "to": [2, 4], "n": {"pose": NEW, "for": 2.0, "prop": NEW, "face": [0, 0, 0]}})
	for who: String in phones:
		var words := PackedStringArray()
		for l: Label in phones[who].main.find_children("*", "Label", true, false):
			words.append(l.text)
		check(NEW not in " ".join(words), who + " reads nothing strange")
	check(phones.ben.main.together.site.is_empty(), "nothing is built that Ben doesn't know")
	check(phones.ben.main.together.called("ann") == "A friend", "Ann, whose name is new, is a friend: " + phones.ben.main.together.called("ann"))
	check(away("ben").pals.pals.size() >= 1, "small crabs he knows are there")
	await wait(1.5)
	check(away("ben").on() and company("ann").people.has("ben"), "and the visit goes on")
	phones.ann.sim.state.friends.name = "n_fern"
	phones.ben.sim.state.friends.name = "n_wren"


## Ann's crab goes to a landing Ben has never heard of.
func newer_place() -> void:
	await ben_goes_home()
	var crab: Dictionary = phones.ann.sim.state.crab
	var was := crab.duplicate(true)
	crab.merge({"place": NEW, "next_place": NEW + "2"}, true)
	phones.ann.main.process_mode = Node.PROCESS_MODE_DISABLED  # Her own game knows the way. This one stands in for it.
	var text := Party.pack(Friends.for_friends(phones.ann.sim.state))
	crab.merge(was, true)
	phones.ann.main.process_mode = Node.PROCESS_MODE_INHERIT
	var ben: Together = phones.ben.main.together
	await ben_goes_over()
	await ben_goes_home()
	ben._new_party()
	ben.party.host = "ann"
	ben.party.met("ann", "Ann")
	ben.party.home_came.emit(Party.unpack(text))
	await until(func() -> bool: return ben.away.on() and phones.ben.main.mode == phones.ben.main.Mode.VISITING, "Ben can still go over")
	if ben.away.on():
		await wait(0.5)
		ben._from_host("now", {"parts": {"crab": {"place": NEW, "state": "walking", "next_place": NEW, "walk_started_utc": 1766400000.0}}})
		await wait(0.5)
		check(ben.away.sim.state.crab.place in Island.ORDER, "and the crab is somewhere he knows")
	ben.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "and come home")


## What the other game doesn't know stays with whoever gave it, and they are told why.
func newer_presents() -> void:
	await ben_goes_over()
	for pair: Array in [["ann", "ben"], ["ben", "ann"]]:
		var giver: Phone = phones[pair[0]]
		giver.main.content.plants[NEW] = giver.main.content.plants.ginger
		giver.sim.state.bag.gifts[NEW] = 2
		var together: Together = giver.main.together
		var had := [phones[pair[1]].sim.state.home.items.size(), phones[pair[1]].sim.state.bag.gifts.size()]
		together._give(pair[1], {"kind": "gift", "id": NEW}, {"why": "gift" if pair[0] == "ann" else "parcel"}, true)
		await until(func() -> bool: return together._giving.is_empty(), "%s hears whether %s has it" % pair)
		check(int(giver.sim.state.bag.gifts.get(NEW, 0)) == 2, pair[0] + " still has both")
		var said: String = giver.main.hud.toast_text()
		check("no room" not in said and "answer" not in said and said != "", "and is told the truth: " + said)
		check(had == [phones[pair[1]].sim.state.home.items.size(), phones[pair[1]].sim.state.bag.gifts.size()], pair[1] + "'s home is as it was")
		giver.sim.state.bag.gifts.erase(NEW)
		giver.main.content.plants.erase(NEW)


## Ben's game is the newer one. What he asks for and Ann doesn't know changes nothing.
func newer_guest() -> void:
	var before := JSON.stringify(phones.ann.sim.state.home)
	var ben: Party = phones.ben.main.together.party
	for what: String in ["water", "pet", "help", NEW]:
		ben.tell(what, {"uid": 99999, NEW: 1}, "ann")
	ben.post.call("ann", true, JSON.stringify({"k": "gift", "id": NEW, "tile": [3, 3], "n": 900}))
	await wait(1.0)
	check(JSON.stringify(phones.ann.sim.state.home) == before, "Ann's home is as it was")


## Everybody who put something in the pot has a bowl, though the dish may be too new for a name.
func bowl() -> void:
	var dishes: Dictionary = phones.ben.sim.state.kitchen.dishes
	var had := int(dishes.get("pot_luck", 0))
	phones.ann.main.together._give("ben", {"kind": "dish", "id": NEW}, {"why": "bowl"}, false)
	await wait(1.0)
	check(int(dishes.get("pot_luck", 0)) == had + 1 and not dishes.has(NEW), "Ben has a bowl of something: %s" % [dishes])


## A parcel in one's own home, left by a newer game. It waits until the game has caught up.
func own_parcel() -> void:
	var sim: Sim = phones.ann.sim
	var parcel := new_thing({"id": Friends.PARCEL, "from": "n_wren", "gift": {"kind": "gift", "id": NEW}})
	sim.state.home.items.append(parcel)
	phones.ann.main.home.refresh()
	phones.ann.main.together.unwrap(parcel)
	check(parcel in sim.state.home.items and not sim.state.bag.gifts.has(NEW), "it is still there")
	check(phones.ann.main.hud.toast_text() != "" and NEW not in phones.ann.main.hud.toast_text(), "and Ann hears why: " + phones.ann.main.hud.toast_text())
	sim.state.home.items.erase(parcel)
	phones.ann.main.home.refresh()


## Ben's saved home has nothing in it that his game doesn't know.
func left_alone() -> void:
	await ben_goes_home()
	phones.ben.main.save()
	var kept := FileAccess.get_file_as_string(phones.ben.path)
	check(NEW not in kept, "nothing new is in Ben's home: " + kept.substr(maxi(0, kept.find(NEW) - 60), 120))
	check(phones.ben.main.home.visible, "and he is back in it")


# --- Full homes ---------------------------------------------------------------------------------------------------


## Every tile taken, all the crabs out, and years of memories.
func fill_up(sim: Sim) -> void:
	var home: Dictionary = sim.state.home
	home.merge({"terraces": Content.TERRACE_RECTS.keys(), "items": [], "plants": []}, true)
	var ids: Array = sim.content.objects.keys().filter(func(id: String) -> bool: return not sim.content.is_ground(id))
	var kinds: Array = sim.content.plants.keys()
	for i in 14:
		ids.append("pot")
	var n := 0
	for level: String in home.terraces:
		var r: Rect2i = Content.TERRACE_RECTS[level]
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				var tile := Vector2i(x, y)
				for k in ids.size():
					var id: String = ids[(n + k) % ids.size()]
					if sim.can_place(id, tile, 0):
						n += 1
						stand(sim, id, tile)
						if id == "pot":
							sim._add_plant(kinds[n % kinds.size()], tile, "long_sand", 1766400000.0).stage = n % 3
						break
				stand(sim, "path", tile)
	for id: String in sim.content.creatures:
		sim.state.creatures[id] = {"step": "settled", "since_utc": 0.0, "home_uid": null}
	for i in 3000:
		sim.state.events.append({"t": 1766400000.0 + i, "type": "place", "id": "long_sand"})
	var all: Array = sim.crabs.kinds.keys()
	sim.crabs.data.mine.clear()
	for i in all.size():
		sim.crabs.data.mine.append({"uid": i + 1, "kind": all[i], "glaze": 0, "name": "Private", "age": "grand", "shell": "smooth", "shared": 9, "out": i < int(sim.crabs.rules.out_at_home_max),
			"ready_utc": null, "for_uid": -1, "extra_day": "", "last_day": "", "met_utc": 0.0, "met_at": "long_sand"})


func stand(sim: Sim, id: String, tile: Vector2i) -> void:
	var item := {"id": id, "uid": sim._uid(), "tile": [tile.x, tile.y], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": 1766400000.0, "placed_at": "long_sand", "memory": null}
	if id == Friends.PARCEL:
		item.merge({"gift": {"kind": "gift", "id": "ginger"}, "from": "n_wren"})
	sim.state.home.items.append(item)


## How long this machine takes over a fixed piece of work, in milliseconds, so that a slow one isn't blamed on the game.
func _time_a_sum() -> float:
	var best := INF
	for i in 20:
		var from := Time.get_ticks_usec()
		var sum := 0
		for k in 100000:
			sum = (sum + k * 7) % 1000003
		best = minf(best, (Time.get_ticks_usec() - from) / 1000.0)
	return best


## Ten visits to it on a slow line. How long the slowest frame is depends on the machine, so there is plenty to spare
## and only the best of the ten counts. What is left behind afterwards doesn't.
func full_home() -> void:
	var sim: Sim = phones.ann.sim
	fill_up(sim)
	for level: String in ["terrace_2", "terrace_3"]:
		phones.ann.main.home.open_terrace(level)
	phones.ann.main.home.refresh()
	phones.ann.main.home.show_animals()
	wire.log.clear()
	wire.lag = 0.5
	wire.stall = 0.5
	pacer.phones = phones
	root.add_child(pacer)
	await wait(2.0)
	check(sim.state.home.items.size() + sim.state.home.plants.size() < Friends.MOST_THINGS, "even this home is within what a friend's phone shows")
	var best := {"ann": INF, "ben": INF, "both": INF}
	var nodes := []
	var objects := []
	var took := 0.0
	for i in VISITS:
		pacer.longest.clear()
		var from: float = wire.time
		await ben_goes_over()
		took = maxf(took, wire.time - from)
		await wait(1.0)
		if i == 0:
			await wait(2.0)
			var there := away("ben")
			check(there.sim.state.home.items.size() == sim.state.home.items.size() and there.sim.state.home.plants.size() == sim.state.home.plants.size(), "all of it arrives")
			check(there.home.things.size() == sim.state.home.items.size() + sim.state.home.plants.size(), "and stands there")
			check(there.pals.pals.size() >= 6, "with every crab that is out")
		await ben_goes_home()
		await wait(0.6)
		wire.lag = 0.03  # Once is enough to wait for a slow line.
		wire.stall = 0.0
		nodes.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		objects.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		for who: String in best:
			best[who] = minf(best[who], pacer.longest[who])
	pacer.queue_free()
	print("        joining takes %.1f s on a slow line. The slowest frame is %.0f ms for Ann, %.0f ms for Ben and %.0f ms for all that both do. Nodes %s, objects %s" % [took, best.ann, best.ben, best.both, nodes, objects])
	check(took < 8.0, "joining takes %.1f s" % took)
	var sum := _time_a_sum()
	print("        a plain sum takes %.1f ms here" % sum)
	check(maxf(best.ann, best.ben) < sum * SUMS, "no frame of either phone takes long: %s, when a sum takes %.1f ms" % [best, sum])
	check(nodes.max() - nodes.min() < 40 and nodes[-1] - nodes[1] < 20, "nothing is left behind: %s" % [nodes])
	check(objects[-1] - objects[1] < 60, "nor anything unseen: %s" % [objects])
	check(wire.log.all(func(text: String) -> bool: return text.length() < 20000), "no message is too long for Apple")


## Ben opens another of his homes, and then begins one again, while he is at Ann's. Both open at once, and Ann is alone again.
func another_home_while_out() -> void:
	for p: Phone in phones.values():
		p.main.set_process(true)  # The pacer ran them by itself.
	var ben: Node = phones.ben.main
	for how: String in ["another", "again"]:
		await ben_goes_over()
		ben.backup.apple.happened.emit({"e": "file", "chosen": false, "found": false, "text": ""})
		check(not ben.hud.is_open(), "no page about files opens at Ann's")
		var copy: Dictionary = ben.backup.copies.wrap(ben.sim.state.duplicate(true), "iPhone")
		if how == "another":
			ben.backup.take(copy)
		else:
			ben.start_again()
		check(not away("ben").on() and ben.home.visible, "%s: his own home stands there" % how)
		await wait(4.0)
		check(ben.mode == (ben.Mode.HOME if how == "another" else ben.Mode.WAKING), "%s: and goes on as it began" % how)
		await until(func() -> bool: return not company("ann").people.has("ben"), "%s: he has left Ann's" % how)
		phones.ben.sim = ben.sim
		ben.hud.close()
