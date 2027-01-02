extends SceneTree
## Three whole games at once, each on its own pretend phone, joined by a pretend Game Center that is slow and loses
## things. Ann opens her home, Ben and Cat come over, and everything is done by touching their screens.
##   godot --headless --path game -s res://tests/together_test.gd
## Add `-- FOLDER` (and a real display) for pictures. ONLY=meet,hands does just those parts. TEXT=1.45 plays it with the largest words.

const SIZE := Vector2i(390, 844)
static var aloud := false  ## Says at once what went wrong, and what comes next, for an app that may end before the test does.

var failures := PackedStringArray()
var pictures := ""
var wire := Wire.new()
var phones := {}  ## Name to Phone.
var doorman := Doorman.new()
var _shots := 0


## Carries what is sent from one phone to the others.
class Wire extends Node:
	var links := {}  ## Name to Pretend.
	var rooms := {}  ## Name to the number they look under, or came in by.
	var looking := {}  ## Names of those who are looking for somebody, to the number they look under.
	var matches := {}  ## Name to the match they are in.
	var _matches := 0
	var on_way := []  ## [when, to, event]
	var time := 0.0
	var lag := 0.10
	var rng := RandomNumberGenerator.new()
	var log := []
	var loss := 0.3  ## How many of the unsure messages never arrive.
	var jitter := 0.1  ## Seconds an unsure message may be later than a sure one, so that they overtake each other.
	var stall := 0.0  ## Sure messages wait up to this long, and then come all at once, in order.
	var cut := {}  ## Names nobody hears and who hear nobody, though no phone has been told so.
	var children := []  ## Names whom Apple doesn't let write to others.
	var asleep := {}  ## Names whose game is in the background. What is sent to them waits.
	var differ := {}  ## Names of those with another version of the game. Neither side can read the other's.
	var _last := {}  ## When the last sure message between two phones arrives.

	func post(to: String, e: Dictionary, late := 0.0) -> void:
		on_way.append([time + lag + late, to, e])

	## Sure messages keep their order, as Game Center promises. Unsure ones promise nothing.
	func carry(from: String, to: String, text: String, sure: bool) -> void:
		if cut.has(from) or cut.has(to) or not sure and rng.randf() < loss:
			return
		if differ.has(from) or differ.has(to):
			for key: String in ["v", "g"] if Party.VERSION != Gate.VERSION else ["g"]:
				text = text.replace("\"%s\":%d" % [key, Party.VERSION], "\"%s\":%d" % [key, Party.VERSION - 1])
		var late := rng.randf() * (stall if sure else jitter)
		if sure:
			var pair := from + ">" + to
			late = maxf(late, _last.get(pair, 0.0) - time - lag)
			_last[pair] = time + lag + late
		post(to, {"e": "heard", "from": from, "text": text}, late)
		log.append(text)

	## Somebody looks for others with the same number. As with Game Center, two are put together only while both are looking,
	## or one looks for more people for the match they are in. A search ends with the first person it finds.
	func enter(who: String, room: String) -> void:
		if rooms.get(who, "") != room:
			rooms[who] = room
			matches.erase(who)
		looking[who] = room
		for other: String in looking.keys():
			if other != who and looking[other] == room and rooms.get(other, "") != room:  # They have gone elsewhere since. What an old search finds takes the place of that.
				part(other)
				rooms[other] = room
			if other != who and looking[other] == room and not cut.has(who) and not cut.has(other) and not (matches.has(who) and matches.has(other)):
				looking.erase(who)
				looking.erase(other)
				put_together(who, other)
				return

	## Somebody accepts an invite to where these people are. Nobody has to be looking.
	func invited(who: String, room: String) -> void:
		rooms[who] = room
		for other: String in rooms:
			if other != who and rooms[other] == room:
				put_together(who, other)
				return

	func put_together(one: String, other: String) -> void:
		var new := one if matches.has(other) else other
		var there := other if new == one else one
		if not matches.has(there):
			_matches += 1
			matches[there] = _matches
		for who: String in matches.keys().filter(func(w: String) -> bool: return matches[w] == matches[there]):
			post(who, {"e": "joined", "id": new, "name": "Real Name Of " + new})
			post(new, {"e": "joined", "id": who, "name": "Real Name Of " + who})
		matches[new] = matches[there]

	func are_together(one: String, other: String) -> bool:
		return matches.has(one) and matches[one] == matches.get(other)

	func leave(who: String) -> void:
		part(who)
		looking.erase(who)

	## Lets go of the match alone. A search goes on.
	func part(who: String) -> void:
		for other: String in matches:
			if other != who and are_together(who, other):
				post(other, {"e": "left", "id": who})
		rooms.erase(who)
		matches.erase(who)

	## A line that breaks by itself: both sides hear of it from Apple, and nobody has said goodbye.
	func drop(who: String) -> void:
		for other: String in matches:
			if other != who and are_together(who, other):
				post(who, {"e": "left", "id": other})
		leave(who)

	func _process(dt: float) -> void:
		time += dt
		var now := on_way.filter(func(m: Array) -> bool: return m[0] <= time and not asleep.has(m[1]))
		on_way = on_way.filter(func(m: Array) -> bool: return m[0] > time or asleep.has(m[1]))
		for m: Array in now:
			if links.has(m[1]):
				links[m[1]].happened.emit(m[2])


## One phone's Apple.
class Pretend extends Node:
	signal happened(event: Dictionary)
	var who := ""
	var wire: Wire
	var asked := []

	func ask(what: String, with := {}) -> bool:
		asked.append(what)
		match what:
			"start": wire.post(who, {"e": "signed_in", "id": who, "name": "Real Name Of " + who, "most": 4, "allowed": true, "personal": who not in wire.children})
			"code": wire.enter(who, str(int(with.group)))
			"stop_looking": wire.looking.erase(who)
			"leave": wire.leave(who)
			"send":
				var text: String = with.text
				for other: String in wire.rooms:
					if other != who and with.to in ["", other] and wire.are_together(who, other):
						wire.carry(who, other, text, with.sure)
		return true


## Lets in whoever knocks, for all the tests that aren't about the door.
class Doorman extends Node:
	var phones := {}
	var on := true

	func _process(_dt: float) -> void:
		for p: Phone in phones.values():
			if on and is_instance_valid(p.main) and p.main.together and p.main.together.hosting():
				var gate: Gate = p.main.together.door.gate
				for id: String in gate.people.keys().filter(gate.is_waiting):
					gate.open(id)


## One player's phone and the game on it.
class Phone:
	var who := ""
	var view: SubViewport
	var main: Node
	var apple: Pretend
	var path := ""
	var sim: Sim:
		get: return main.sim


var last_clear := []  ## Of the last touch: whether nothing stood in its way, where it was and on what.


func _initialize() -> void:
	await set_up(["ann", "ben", "cat"])
	await play([meet, walk_about, words, gifts, water, sit, crabs, pot, build, hands, ropes, houses, beach, dropping, goodnight, after])
	finish("Together test")


## For every test with pretend phones: opens a game for each of these people.
func set_up(names: Array) -> void:
	InsideView.off = true
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""
	if Visits.switched_on == null:
		Visits.switched_on = false  # Opening a home with a code is what these play. With visits on, friends meet by themselves: meet_anytime_test.gd.
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	wire.rng.seed = 11
	await process_frame
	root.size = SIZE
	Engine.time_scale = 4.0
	Friends.switched_on = true
	root.add_child(wire)
	doorman.phones = phones
	root.add_child(doorman)
	for who: String in names:
		await turn_on(who)


func play(steps: Array) -> void:
	for step: Callable in steps:
		if OS.has_environment("ONLY") and step.get_method() not in OS.get_environment("ONLY").split(","):
			continue
		var before := failures.size()
		if aloud:
			print("now: ", step.get_method())
		await step.call()
		print(("ok      " if failures.size() == before else "FAILED  ") + step.get_method())
		if failures.size() > 8:
			break


func finish(what: String) -> void:
	for p: Phone in phones.values():
		DirAccess.remove_absolute(p.path)
	for f in failures:
		printerr("FAILED: " + f)
	print(what + (" passed" if failures.is_empty() else " failed"))
	quit(0 if failures.is_empty() else 1)


## The game goes to the background, as when somebody answers a call, and comes back when `on` is false.
func sleep(who: String, on: bool) -> void:
	var p: Phone = phones[who]
	if on:
		wire.asleep[who] = true
		p.main.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
		p.main.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		wire.asleep.erase(who)
		p.main.process_mode = Node.PROCESS_MODE_INHERIT
		p.main.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)


func new_apple() -> Pretend:
	return Pretend.new()


## The home somebody starts with, as it is saved.
func home_for(_who: String) -> Dictionary:
	return preload("res://tests/homes.gd").early()  # With the four small crabs known, who would answer touches meant for a friend.


func turn_on(who: String) -> void:
	var p := Phone.new()
	p.who = who
	p.path = "user://together_%s_%d.json" % [who, OS.get_process_id()]
	var state := home_for(who)
	state.crab.name = "Secret " + who
	state.save_id = "id-" + who
	if OS.has_environment("TEXT"):
		state.options = {"text": OS.get_environment("TEXT").to_float()}
	FileAccess.open(p.path, FileAccess.WRITE).store_string(SaveFile.encode(state))
	p.view = SubViewport.new()
	p.view.size = SIZE
	p.view.own_world_3d = true
	p.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(p.view)
	p.apple = new_apple()
	p.apple.who = who
	p.apple.wire = wire
	wire.links[who] = p.apple
	p.main = (load("res://main.tscn") as PackedScene).instantiate()
	p.main.save_file = SaveFile.new(p.path)
	p.main.backup.apple = p.apple
	p.view.add_child(p.main)
	phones[who] = p
	await until(func() -> bool: return p.main.mode == p.main.Mode.HOME, who + "'s home opens")
	show_screen(p, false)
	p.sim.mark_seen("nipper")
	p.sim.crabs.data.mine.append({"uid": 1, "kind": {"ann": "biscuit", "ben": "moss", "cat": "bell"}.get(who, "biscuit"), "glaze": 0, "name": "Private " + who, "age": "little",
		"shell": "", "shared": 4, "out": true, "ready_utc": null, "for_uid": -1, "extra_day": "", "last_day": "", "met_utc": 0.0, "met_at": "long_sand"})


# --- What happens -------------------------------------------------------------------------------------------------


func meet() -> void:
	var names := {"ann": "Fern", "ben": "Pip", "cat": "Fern"}
	for who: String in names:
		await friends_page(who)
		await picture(who, "names")
		await fits(who, "the names")
		await type_name(who, names[who])
		check(Friends.shown(phones[who].sim) == "=" + names[who], who + " has a name")
		await picture(who, "friends")
		await fits(who, "the friends page")
	await press("ann", "Open my home")
	await until(func() -> bool: return button("ann", "Say goodnight") != null, "Ann's home is open")
	await picture("ann", "open")
	await fits("ann", "the open home")
	var code: String = phones.ann.main.together.door.code
	check(Gate.read_code(code.to_lower().insert(4, " ")) == code, "the code can be typed as it is read out: " + code)
	await press("ann", "Share your code, " + phones.ann.main.together.door.code_text())
	check("share" in phones.ann.apple.asked, "the share sheet opens")
	await press("ann", "Close")
	for who: String in ["ben", "cat"]:
		await press(who, "Visit a friend")
		var field: LineEdit = phones[who].main.hud.find_children("*", "LineEdit", true, false)[-1]
		field.text = str(code)
		await fits(who, "the code page")
		await press(who, "Go")
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING and phones.cat.main.mode == phones.cat.main.Mode.VISITING, "Ben and Cat are at Ann's", 40.0)
	await until(func() -> bool: return company("ann").people.size() == 2 and company("ben").people.size() == 2 and company("cat").people.size() == 2, "everybody sees the other two")
	for text: String in wire.log:
		for secret: String in ["Secret", "Private", "Real Name", "id-ann", "id-ben"]:
			if secret in text:
				check(false, "\"%s\" must never leave a phone: %s" % [secret, text.left(120)])
				return
	check(away("ben").sim.state.crab.name == "", "the crab's typed name stays with Ann")
	check(phones.ben.main.together.called("ann") == "Fern" and phones.ben.main.together.called("cat") == "the other Fern", "two people called Fern are told apart")
	check(not phones.ben.main.home.visible, "Ben's own home is out of sight")
	await wait(2.0)
	check(company("ann").people.ben.name.visible and company("ann").people.ben.name.text == "Pip", "names are over heads")
	await picture("ann", "company")
	await picture("ben", "visiting")


## Ann's home with these people in it, for tests that begin in the middle of a visit. Everybody has picked a name.
func gather(guests: Array) -> void:
	for who: String in phones:
		phones[who].sim.state.friends.name = {"ann": "n_fern", "ben": "n_pip", "cat": "n_teal", "dee": "n_hazel"}[who]
	phones.ann.main.together._host_now()
	await until(func() -> bool: return phones.ann.main.together.hosting(), "Ann's home is open")
	phones.ann.main.together.door.share()
	phones.ann.main.hud.close()
	for who: String in guests:
		phones[who].main.together.visit(phones.ann.main.together.door.code)
		await until(func() -> bool: return phones[who].main.mode == phones[who].main.Mode.VISITING, who + " is at Ann's", 40.0)
	await until(func() -> bool: return company("ann").people.size() == guests.size() and guests.all(func(who: String) -> bool: return company(who).people.size() == guests.size()),
			"everybody sees everybody")
	await wait(1.0)


func walk_about() -> void:
	var main: Node = phones.ben.main
	var to := Vector2i(1, 5)
	for y in range(5, 0, -1):  # Not where one of Ann's small crabs is standing: a touch there is for the crab.
		if can_touch_ground("ben", Vector2i(1, y)):
			to = Vector2i(1, y)
			break
	to = main.free_tile_near(to)
	await tap_tile("ben", to)
	await until(func() -> bool: return main.walker.tile == to, "Ben walks where he touched")
	await until(func() -> bool: return company("ann").people.ben.walker.tile == to and company("cat").people.ben.walker.tile == to, "and the others see him there")
	var stand: Vector3 = company("ann").people.ben.person.position
	check(stand.distance_to(main.person.position) < 0.2, "in the same place")


func words() -> void:
	await press_words("ben")
	await picture("ben", "words")
	await fits("ben", "the words")
	check(phones.ben.main.hud.find_children("*", "LineEdit", true, false).filter(func(l: Node) -> bool: return not l.is_queued_for_deletion()).is_empty(), "there is nowhere to type")
	await press("ben", "Wave")
	check(phones.ben.main.person.gesture == "wave", "Ben waves")
	await until(func() -> bool: return company("ann").people.ben.person.gesture == "wave" and company("cat").people.ben.person.gesture == "wave", "and is seen waving")
	await press_words("ann")
	await press("ann", "It's lovely here")
	await until(func() -> bool: return company("ben").is_speaking("ann") and company("ben").people.ann.words.text == "It's lovely here", "Ann's words are over her head on Ben's phone")
	await picture("ben", "speaking")
	await wait(5.5)
	check(not company("ben").is_speaking("ann"), "and go after a while")


func gifts() -> void:
	var ben: Sim = phones.ben.sim
	var ann: Sim = phones.ann.sim
	ben.state.bag.gifts["ginger"] = 3
	var things: int = ann.state.home.items.size()
	await pull_out("ben", "gift", "ginger")
	await until(func() -> bool: return ann.state.home.items.size() == things + 1, "a parcel stands in Ann's home")
	await until(func() -> bool: return int(ben.state.bag.gifts.ginger) == 2, "one has left Ben's satchel, once")
	await until(func() -> bool: return away("cat").sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "parcel"), "and Cat sees the parcel")
	var parcel: Dictionary = ann.state.home.items[-1]
	check(parcel.id == "parcel" and Friends.name_of(parcel.from) == "Pip", "it says who it is from")
	await wait(1.0)
	await picture("ann", "parcel")
	var had := int(ann.state.bag.gifts.get("ginger", 0))
	await tap_thing("ann", int(parcel.uid))
	await until(func() -> bool: return button("ann", "Take it") != null, "Ann sees what is in it")
	check(int(ann.state.bag.gifts.get("ginger", 0)) == had, "which isn't in her satchel yet")
	await press("ann", "Take it")
	check(int(ann.state.bag.gifts.get("ginger", 0)) == had + 1, "until she takes it")
	check(phones.ann.main.hud.toast_text().contains("Pip"), "and reads who gave it: " + phones.ann.main.hud.toast_text())
	await until(func() -> bool: return not away("cat").sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "parcel"), "it is gone from Cat's view, too")
	# Ann holds something out to Cat.
	var cats := int(phones.cat.sim.state.bag.gifts.get("ginger", 0))
	await open_satchel("ann")
	await carry("ann", "gift", "ginger", func() -> Vector2: return at_person("ann", "cat"))
	await until(func() -> bool: return button("cat", "Take it") != null, "Cat sees what Ann held out")
	await press("cat", "Take it")
	check(int(phones.cat.sim.state.bag.gifts.get("ginger", 0)) == cats + 1, "and has it")
	await until(func() -> bool: return int(ann.state.bag.gifts.get("ginger", 0)) == had, "and Ann no longer does")


func water() -> void:
	var ann: Sim = phones.ann.sim
	var plant: Dictionary = ann.state.home.plants[0]
	for p: Dictionary in ann.state.home.plants:
		if ann.can_care(p):
			plant = p
	if not ann.can_care(plant):
		plant.cared = false
		plant.stage = 1
		plant.erase("cared_utc")
	await wait(1.5)
	check(ann.can_care(plant), "there is something to water")
	await until(func() -> bool: return away("ben").sim.can_care(away("ben").sim.by_uid(int(plant.uid))), "Ben sees that it wants water")
	await tap_thing("ben", int(plant.uid))
	await until(func() -> bool: return not ann.can_care(plant), "Ben waters Ann's plant")
	# What a guest may not do.
	var before := str(ann.state.home.items.map(func(i: Dictionary) -> Array: return [i.uid, i.tile]))
	var item: Dictionary = ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id not in ["rug", "path", "bench", "fire_ring"])[0]
	await press_long("ben", on_screen("ben", away("ben").home.things[int(item.uid)].global_position + Vector3(0, 0.3, 0)))
	check(not phones.ben.main.hands.busy(), "Ben can't lift Ann's things")
	check(str(ann.state.home.items.map(func(i: Dictionary) -> Array: return [i.uid, i.tile])) == before, "and nothing has moved")


func sit() -> void:
	var ann: Sim = phones.ann.sim
	var bench := put("bench")
	if bench.is_empty():
		return
	await until(func() -> bool: return away("ben").home.things.has(int(bench.uid)) and away("cat").home.things.has(int(bench.uid)), "the guests see what Ann puts out")
	await tap_thing("ben", int(bench.uid))
	await until(func() -> bool: return phones.ben.main.person.action == "sit", "Ben sits down")
	await until(func() -> bool: return company("ann").people.ben.person.action == "sit", "Ann sees him sit")
	await tap_thing("cat", int(bench.uid))
	await until(func() -> bool: return phones.cat.main.person.action == "sit", "there is room for Cat beside him")
	check(phones.cat.main.person.position.distance_to(phones.ben.main.person.position) > 0.6, "and not on his knee")
	await wait(1.0)
	await picture("ann", "bench")
	phones.ben.sim.state.kitchen.dishes["pot_luck"] = 1
	await open_satchel("ben")
	await tap_cloth("ben", "dish", "pot_luck")
	var cloth: Cloth = phones.ben.main.hud.cloth
	await tap_at("ben", cloth.position + cloth.act_box().get_center())  # "Eat".
	await until(func() -> bool: return company("ann").people.ben.person.eating > 0.0, "Ann sees Ben eat what he brought")
	await until(func() -> bool: return phones.ben.main.person.eating == 0.0, "he finishes it")
	var tile: Vector2i = phones.ben.main.walker.tile
	var garden: Node3D = away("ben").home
	var to: Vector2i = phones.ben.main.free_tile_near(tile + Vector2i(0, 2))
	for by: Vector2i in [Vector2i(0, 2), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, -2), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(-2, -2)]:  # Not where an animal or a small crab stands, or a friend, or right beside a thing, or the touch is for them.
		var free: Vector2i = phones.ben.main.free_tile_near(tile + by)
		var there: Vector3 = garden.to_global(garden.tile_middle(free))
		if garden.animals.keys().all(func(id: String) -> bool: return not garden.animals[id].visible or garden.animal_middle(id).distance_to(there) > 1.4) \
				and away("ben").pals.pals.all(func(c: SmallCrabs.Pal) -> bool: return c.middle().distance_to(there) > 1.4) \
				and garden.things.values().all(func(thing: Node3D) -> bool: return thing.global_position.distance_to(there) > 1.2) \
				and company("ben").people.values().all(func(one: RefCounted) -> bool: return one.person.global_position.distance_to(there) > 1.2):
			to = free
			break
	await tap_tile("ben", to)
	await until(func() -> bool: return company("ann").people.ben.person.action == "", "he gets up")


func crabs() -> void:
	var group: SmallCrabs = phones.ann.main.crabs.at_home
	check(group.pals.size() == 3, "each guest has brought a crab: %d" % group.pals.size())
	await until(func() -> bool: return away("ben").pals.pals.size() == 3, "and Ben sees them all")
	phones.ann.main.together._next_meeting = 0.1
	await until(func() -> bool: return group.pals.filter(func(p: SmallCrabs.Pal) -> bool: return p.joy > 0.5).size() >= 2, "crabs that meet play", 40.0)
	await until(func() -> bool: return away("ben").pals.pals.filter(func(p: SmallCrabs.Pal) -> bool: return p.joy > 0.2).size() >= 2, "Ben sees them play")
	await picture("ann", "crabs")
	var mine: SmallCrabs.Pal = away("cat").pals.find_pal(1)
	mine.path.clear()
	await tap_clear("cat", func() -> Vector2: return on_screen("cat", mine.middle()))
	await until(func() -> bool: return mine.joy > 0.0 or phones.cat.main.hud.toast_text() != "", "Cat pets Ann's crab")
	var visitor: SmallCrabs.Pal = group.pals.filter(func(p: SmallCrabs.Pal) -> bool: return p.c.has("by"))[0]
	phones.ann.main.crabs.pet(visitor)
	check(phones.ann.main.hud.toast_text().contains("who came with"), "Ann is told whose crab it is: " + phones.ann.main.hud.toast_text())
	check(phones.ann.sim.crabs.mine().size() == 1, "and it isn't hers")


func pot() -> void:
	var ann: Sim = phones.ann.sim
	var fire: Dictionary = put("fire_ring")
	if fire.is_empty():
		return
	fire.on = true
	phones.ann.main.home.refresh()
	await until(func() -> bool: return away("ben").home.things.has(int(fire.uid)) and away("cat").sim.is_on(away("cat").sim.by_uid(int(fire.uid))), "the fire is lit on every phone")
	for who: String in ["ben", "cat"]:
		phones[who].sim.state.bag.gifts["taro" if who == "ben" else "ginger"] = 2
	var bowls := func(who: String) -> int: return phones[who].sim.state.kitchen.dishes.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)
	var had := {"ann": bowls.call("ann"), "ben": bowls.call("ben"), "cat": bowls.call("cat")}
	for who: String in ["ben", "cat"]:
		await tap_thing(who, int(fire.uid))
		await until(func() -> bool: return phones[who].main.hud.cloth.open and phones[who].main.satchel.mode == "pot", who + " looks for something for the pot")
		await wait(0.6)
		if who == "ben":
			await picture("ben", "pot")
		await tap_cloth(who, "food", "taro" if who == "ben" else "ginger")
		if who == "ben":
			await until(func() -> bool: return phones.ann.main.cooking.pot.size() == 1, "Ben's taro is in the pot")
			var cloth: Cloth = phones.ann.main.hud.cloth
			cloth.things.clear()
			phones.ann.main.cooking.fill(cloth)
			var offered := cloth.things.map(func(t: Dictionary) -> String: return t.kind)
			cloth.things.clear()
			check(not phones.ann.main.cooking.offer().is_empty() and "empty" not in offered, "Ann can cook it, and what Ben gave stays in: %s" % [offered])
	await until(func() -> bool: return phones.ann.main.cooking.pot.size() == 2 or phones.ann.main.cooking.busy(), "both things are in Ann's pot")
	await until(func() -> bool: return ["ann", "ben", "cat"].all(func(who: String) -> bool: return bowls.call(who) > had[who]), "everybody has a bowl", 40.0)
	check(int(phones.ben.sim.state.bag.gifts.taro) == 1 and int(phones.cat.sim.state.bag.gifts.ginger) == 1, "for one thing each")
	fire.on = false


func build() -> void:
	var ann: Sim = phones.ann.sim
	for item: Dictionary in ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id in ["bench", "fire_ring"]):
		ann.put_away(item)  # It is a small home, and a feast needs room.
	phones.ann.main.home.refresh()
	for id: String in ["sandcastle", "feast_table"]:
		await friends_page("ann")
		await press("ann", "Build something together")
		await picture("ann", "what_to_build")
		await fits("ann", "what to build")
		await press("ann", phones.ann.main.content.name_of(id))
		var t: Together = phones.ann.main.together
		if t.site.is_empty():
			check(false, "no room to build a %s: %s" % [id, phones.ann.main.hud.toast_text()])
			return
		await until(func() -> bool: return not phones.ben.main.together.site.is_empty() and not phones.cat.main.together.site.is_empty(), "the guests see where it goes")
		if id == "sandcastle":
			await tap_site("ann")
			await until(func() -> bool: return int(t.site.get("done", 0)) == int(t.site.need) - 1, "Ann gets nearly all the way alone", 40.0)
			await wait(3.0)
			check(not t.site.is_empty() and phones.ann.main.hud.toast_text().contains("somebody else"), "but the last of it takes a friend")
			await picture("ann", "nearly")
		else:
			await tap_site("cat")
			await until(func() -> bool: return int(t.site.get("done", 0)) >= 2, "Cat starts on the table", 30.0)
			await picture("cat", "building")
		var helper := "ben"
		await tap_site(helper)
		await until(func() -> bool: return t.site.is_empty() and ann.state.home.items.any(func(i: Dictionary) -> bool: return i.id == id), "the %s is finished" % id, 60.0)
		var made: Dictionary = ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)[0]
		check(made.by.size() == 2 and "Pip" in made.by.map(Friends.name_of), "it keeps the names of those who built it: %s" % [made.by])
		await until(func() -> bool: return phones.ben.sim.stored_count("small_" + id) == 1, "Ben has a little one to take home")
		await until(func() -> bool: return away("cat").home.things.has(int(made.uid)) and phones.cat.main.together.site.is_empty(), "Cat sees it standing")
		await wait(1.0)
		await picture("ann", id)
	check(phones.ann.sim.stored_count("small_sandcastle") == 1 and phones.cat.sim.stored_count("small_sandcastle") == 0, "a little one for those who helped")
	var castle: Dictionary = ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "sandcastle")[0]
	phones.ben.main.together.tell_builders(away("ben").sim.by_uid(int(castle.uid)))
	check(phones.ben.main.hud.toast_text().begins_with("Built by Fern and Pip"), phones.ben.main.hud.toast_text())


## The tile furthest away that can be touched now, or the one they stand on.
func _furthest_ground(who: String) -> Vector2i:
	var at: Vector2i = phones[who].main.walker.tile
	var far := at
	for x in range(0, 7):
		for y in range(0, 7):
			var t := Vector2i(x, y)
			if (t - at).length() > (far - at).length() and can_touch_ground(who, t):
				far = t
	return far


func hands() -> void:
	var ann: Node = phones.ann.main
	var ben: Node = phones.ben.main
	await tap_person("ann", "ben")
	await until(func() -> bool: return company("ann").body("ben").global_position.distance_to(ann.person.global_position) < 2.3 and not ann.walker.is_walking(), "Ann goes up to Ben")
	await wait(0.6)
	if ben.together._offers.is_empty():
		await tap_person("ann", "ben")
	await until(func() -> bool: return ben.together._offers.has("ann"), "she holds out a hand")
	await tap_person("ben", "ann")
	await until(func() -> bool: return company("ann").hands.get("ben", "") == "me" and company("ben").hands.get("me", "") == "ann", "Ben takes it")
	await until(func() -> bool: return company("cat").hands.get("ben", "") == "ann", "and Cat sees it")
	await calm("ann")
	# Not looked for in one frame only: on a slow phone somebody may just be passing, or the view still turning.
	await until(func() -> bool: return _furthest_ground("ann") != ann.walker.tile, "there is somewhere to go")
	var far := _furthest_ground("ann")
	await tap_at("ann", ground("ann", far))
	await until(func() -> bool: return ann.walker.tile == far, "Ann leads the way", 15.0)
	await until(func() -> bool: return maxi(absi(ben.walker.tile.x - far.x), absi(ben.walker.tile.y - far.y)) in [1, 2] and not ben.walker.is_walking(), "Ben comes along")
	# On Ann's phone Ben is still walking up when he already stands there on his own: the pretend link is that slow.
	await until(func() -> bool: return company("ann").body("ben").global_position.distance_to(ann.person.global_position) < Company.HAND, "Ann sees him come", 3.0)
	await wait(0.1)
	check(ann.person.holding != null and ben.person.holding != null or ann.person.global_position.distance_to(ben.person.global_position) >= Company.HAND, "their hands meet")
	await wait(0.6)
	await picture("ann", "hands")
	await tap_person("ben", "ann")
	await until(func() -> bool: return company("ann").hands.is_empty() and company("cat").hands.is_empty() and ann.person.holding == null, "and he lets go")


## Ann takes a house down and puts a hut away while Ben stands in the one and Cat looks on. Undo brings both back for all.
## Ben rides in Ann's basket, and the others see him in it.
func ropes() -> void:
	var main: Node = phones.ann.main
	var made := []
	var tiles: Array = main.sim.tiles_of("terrace_1")
	for a: Vector2i in tiles:
		for b: Vector2i in tiles:
			if made.is_empty() and RopePosts.why(main.sim, RopePosts.BASKET, a, b) == "":
				made = RopePosts.stand(main.sim, RopePosts.BASKET, [a, b], main.clock.now())
	check(made.size() == 2, "there is room for a basket")
	if made.size() < 2:
		return
	main.home.refresh()
	await until(func() -> bool: return away("ben").home.things.has(int(made[1].uid)) and away("cat").home.things.has(int(made[1].uid)), "the guests see the posts")
	var ben: Walker = phones.ben.main.walker
	await tap_thing("ben", int(made[0].uid))
	await until(func() -> bool: return ben._roped != null, "Ben gets in")
	for who: String in ["ann", "cat"]:
		await until(func() -> bool: return company(who).people.ben.walker._roped != null, who + " sees him set off in the basket", 5.0)
	await picture("ann", "basket")
	await until(func() -> bool: return not ben.is_walking(), "he is over there", 40.0)
	await wait(1.0)
	for who: String in ["ann", "cat"]:
		check(company(who).people.ben.person.position.distance_to(phones.ben.main.person.position) < 0.3, who + " sees him where he got out")
	for item: Dictionary in made:
		main.sim.put_away(item)
	main.sim.state.bag.stored_items = main.sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id != RopePosts.BASKET)
	main.home.refresh()
	await wait(1.0)


func houses() -> void:
	var ann: Sim = phones.ann.sim
	var main: Node = phones.ann.main
	var had: Array = ann.state.home.items.duplicate(true)
	var grew: Array = ann.state.home.plants
	ann.state.home.plants = []
	for item: Dictionary in ann.state.home.items.duplicate():  # A house needs room, too.
		if not Groundwork.is_drawn(item):
			ann.put_away(item)
	ann.state.bag.materials = {"driftwood": 90, "stone": 90, "fibre": 90}
	var hall := []
	for t: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		if Groundwork.change(ann, "wall_timber+tile", t, main.clock.now()) == "":
			hall.append(t)
	for t: Vector2i in hall.slice(0, 4):
		Groundwork.change(ann, "wall_lime+tile", House.up(t), main.clock.now())
	House.settle(ann)
	check(House.floors(ann).size() == 4, "a house of two floors: %s" % [House.map(ann).keys()])
	main.home.refresh()
	var cottage := put("hut")
	if cottage.is_empty():
		return
	Rooms.number_of(ann, cottage)
	await until(func() -> bool: return away("ben").home.things.has(int(cottage.uid)) and House.floors(away("ben").sim).size() == 4, "the guests see both houses")
	var up: Vector2i = House.up(hall.filter(func(t: Vector2i) -> bool: return not House.is_stair(ann, t))[0])
	phones.ben.main.walker.enter(up, away("ben").home.tile_middle, phones.ben.main.open_at_home)
	await wait(1.5)
	main.arrange.put_away([cottage])
	main.build.take_down(hall[0])
	await until(func() -> bool: return not away("ben").home.things.has(int(cottage.uid)) and House.map(away("ben").sim).is_empty() and House.map(away("cat").sim).is_empty(), "they are gone for the guests as well")
	await wait(2.0)
	check(away("ben").sim.terrace_of(phones.ben.main.walker.tile) != "" and not House.is_up(phones.ben.main.walker.tile), "Ben isn't left hanging in the air: %s" % phones.ben.main.walker.tile)
	main.build.go_back()
	main.build.go_back()
	await until(func() -> bool: return away("ben").home.things.has(int(cottage.uid)) and House.floors(away("cat").sim).size() == 4, "Undo brings both back for everybody")
	check(int(ann.by_uid(int(cottage.uid)).get("room", 0)) > 0 and Rooms.holds_any(ann, {"room": ann.by_uid(int(cottage.uid)).room}), "with what was inside")
	main.arrange.put_away([ann.by_uid(int(cottage.uid))])
	main.build.take_down(hall[0])
	for other: Dictionary in ann.state.home.items.duplicate():  # They stand wherever there was room, and it is large.
		if other.id in ["sandcastle", "feast_table"]:
			main.arrange.put_away([other])
	for who: String in phones:  # And nobody is built over.
		var tile := Vector2i(phones.keys().find(who), 5)
		phones[who].main.walker.enter(tile, (away(who).home if away(who).on() else main.home).tile_middle, phones[who].main.open_at_home)
	await until(func() -> bool: return company("ann").tiles("ann").keys().all(func(t: Vector2i) -> bool: return t.y == 5), "they step aside")
	cottage = put("cottage")  # There is room for it now.
	if not cottage.is_empty():
		var n := Rooms.number_of(ann, cottage)
		var inside: Dictionary = Rooms.all(ann)[str(n)].duplicate(true)
		await until(func() -> bool: return away("ben").home.things.has(int(cottage.uid)), "the guests see a cottage")
		main.arrange.put_away([cottage])
		await until(func() -> bool: return not away("ben").home.things.has(int(cottage.uid)) and not away("cat").home.things.has(int(cottage.uid)), "it goes for them too")
		main.arrange._bring_out()
		await until(func() -> bool: return away("ben").home.things.has(int(cottage.uid)) and away("cat").home.things.has(int(cottage.uid)), "and comes back")
		check(Rooms.all(ann)[str(n)] == inside, "with its room as it was")
		main.arrange.put_away([ann.by_uid(int(cottage.uid))])
	ann.state.home.items = had
	ann.state.home.plants = grew
	ann.state.home.next_uid = int(ann.state.home.next_uid) + 1
	main.home.refresh()
	await until(func() -> bool: return House.map(away("ben").sim).is_empty(), "and all is as before")
	await wait(1.0)


func beach() -> void:
	var ann: Node = phones.ann.main
	ann.ashore.go_down()
	await until(func() -> bool: return company("ben").people.ann.down, "the others see that she has gone")
	await until(func() -> bool: return company("ben").people.ann.place == Together.BEACH, "and gets down there", 40.0)
	check(phones.ben.main.hud.toast_text().contains("beach"), "they read where she is: " + phones.ben.main.hud.toast_text())
	await until(func() -> bool: return ann.mode == ann.Mode.SHORE, "Ann goes down to the beach", 40.0)
	await wait(1.0)
	ann.ashore.go_up()
	await until(func() -> bool: return ann.mode == ann.Mode.HOME, "Ann comes back up", 40.0)
	await until(func() -> bool: return not company("ben").people.ann.down, "and is seen again")


## Cat's line goes with a present on its way, for a moment and then for good.
func dropping() -> void:
	await blip()
	var cat: Sim = phones.cat.sim
	cat.state.bag.gifts["ginger"] = 2
	wire.lag = 5.0
	await pull_out("cat", "gift", "ginger")
	wire.on_way = wire.on_way.filter(func(m: Array) -> bool: return m[2].get("from", "") != "cat")
	wire.lag = 0.1
	wire.cut["cat"] = true
	wire.drop("cat")
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.HOME, "Cat is back at her own home", Party.HOLD + 10.0)
	wire.cut.clear()
	check(int(cat.state.bag.gifts.ginger) == 2, "with what she hadn't given")
	check(phones.cat.main.home.visible and phones.cat.main.person.get_parent() == phones.cat.main.home, "standing in it")
	check(cat.stored_count("small_feast_table") == 1, "and with what she got")
	await until(func() -> bool: return not company("ann").people.has("cat"), "Ann sees her gone")
	check(phones.ann.main.crabs.at_home.pals.size() <= 3, "her crab too")
	await friends_page("cat")
	await press("cat", "Visit a friend")
	check(phones.cat.main.hud.find_children("*", "LineEdit", true, false)[-1].text == phones.ann.main.together.door.code_text(), "the code is there already")
	await press("cat", "Go")
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.VISITING and company("ann").people.has("cat"), "she comes back with the same code", 40.0)


## Somebody's line goes, `meanwhile` happens, and all the phones find each other again.
func out_of_reach(who: String, meanwhile: Callable) -> void:
	wire.drop(who)
	await until(func() -> bool: return phones.keys().all(func(o: String) -> bool: return o == who or phones[o].main.together.party == null or phones[o].main.together.party.has_slipped(who)), who + " is out of reach")
	await meanwhile.call()
	await until(func() -> bool:
		return phones.keys().all(func(o: String) -> bool:
			var theirs: Party = phones[o].main.together.party
			return o == who or theirs == null or wire.are_together(o, who) and not theirs.has_slipped(who) and not phones[who].main.together.party.has_slipped(o)), who + " is found again", 40.0)
	await wait(2.0)


## Everybody stays where they are, the phones find each other again by themselves, and the present arrives once.
func blip() -> void:
	var cat: Sim = phones.cat.sim
	cat.state.bag.gifts["ginger"] = 1
	var parcels := func() -> int: return phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel").size()
	var before: int = parcels.call()
	wire.lag = 5.0
	await pull_out("cat", "gift", "ginger")
	wire.on_way = wire.on_way.filter(func(m: Array) -> bool: return m[2].get("from", "") != "cat")
	wire.lag = 0.1
	wire.drop("cat")
	await until(func() -> bool: return phones.cat.main.hud.toast_text().contains("out of reach for a moment"), "Cat is told")
	await until(func() -> bool: return wire.are_together("cat", "ann") and not phones.cat.main.together.party.has_slipped("ann") and not phones.ann.main.together.party.has_slipped("cat"), "Cat and Ann find each other again", Party.HOLD)
	check(phones.cat.main.mode == phones.cat.main.Mode.VISITING and company("ann").people.has("cat"), "and she never left")
	await until(func() -> bool: return int(cat.state.bag.gifts.get("ginger", 0)) == 0 and parcels.call() == before + 1, "her present is there once")
	await until(func() -> bool: return company("cat").people.has("ben") and company("ben").people.has("cat"), "and Ben sees her")


func goodnight() -> void:
	await friends_page("ann")
	await press("ann", "Say goodnight")
	await picture("ann", "goodnight")
	await fits("ann", "goodnight")
	await press("ann", "Goodnight")
	for who: String in ["ben", "cat"]:
		await until(func() -> bool: return phones[who].main.mode == phones[who].main.Mode.HOME, who + " walks home")
		check(phones[who].main.hud.toast_text().contains("goodnight"), "and is told why: " + phones[who].main.hud.toast_text())
	await picture("ben", "home_again")
	check(phones.ann.main.together.party == null and company("ann").people.is_empty(), "Ann is by herself")
	check(phones.ann.main.crabs.visiting_none() if phones.ann.main.crabs.has_method("visiting_none") else phones.ann.main.together.visiting_crabs().is_empty(), "the visiting crabs have gone")


## Every home is saved, opens again and still works.
func after() -> void:
	await wait(3.0)
	check(int(phones.ann.sim.state.friends.hosted) == 1 and int(phones.ben.sim.state.friends.visits) == 1, "the visit is counted")
	for who: String in phones:
		var p: Phone = phones[who]
		p.main.save()
		var kept := SaveFile.new(p.path).read()
		check(kept.crab.name == "Secret " + who, who + "'s home is still theirs")
		check(not str(kept).contains("Real Name"), "nobody's own name is kept")
		var again := Sim.new(p.main.content)
		again.resume(kept, p.main.clock.now() + 86400.0)
		check(again.state.home.items.size() == p.sim.state.home.items.size(), "and opens again")
	var ben: Sim = phones.ben.sim
	var spot: Variant = Friends.room_for(ben, "small_sandcastle", Vector2i(3, 3))
	if spot != null:
		var little := ben.place_stored("small_sandcastle", spot, 0, phones.ben.main.clock.now())
		phones.ben.main.home.refresh()
		check(little.get("by", []).size() == 2, "the little one remembers who built it")
		ben.put_away(little)
		check(ben.stored_count("small_sandcastle") == 1, "and can be put away")
		phones.ben.main.home.refresh()


# --- Hands on a phone ---------------------------------------------------------------------------------------------


func company(who: String) -> Company:
	return phones[who].main.together.company


func away(who: String) -> Away:
	return phones[who].main.together.away


func on_screen(who: String, world: Vector3) -> Vector2:
	return phones[who].main.view.unproject_position(world)


## A touch arrives as itself and as a mouse click, as Godot gives them on a phone.
func touch(who: String, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 5
	e.position = at
	e.pressed = down
	phones[who].view.push_input(e, true)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.position = at
	m.global_position = at
	m.pressed = down
	phones[who].view.push_input(m, true)


func tap_at(who: String, at: Vector2) -> void:
	check(Rect2(0, 0, 390, 844).has_point(at), "%s's touch at %s is on the screen" % [who, at])
	touch(who, at, true)
	await process_frame
	touch(who, at, false)
	await process_frame


func slide(who: String, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 5
	e.position = to
	e.relative = to - from
	phones[who].view.push_input(e, true)


## Types what somebody would like their friends to call them.
func type_name(who: String, name: String) -> void:
	await wait(0.4)
	var fields: Array = phones[who].main.hud._sheet.find_children("*", "LineEdit", true, false) if phones[who].main.hud._sheet else []
	check(not fields.is_empty(), who + " is asked for a name")
	if fields.is_empty():
		return
	fields[0].text = name
	fields[0].text_changed.emit(name)
	await press(who, "Use this name")


func press_long(who: String, at: Vector2) -> void:
	touch(who, at, true)
	await wait(0.7)
	touch(who, at, false)
	await process_frame


## Until words are closed and nobody is walking, a touch might mean something else.
func calm(who: String) -> void:
	var main: Node = phones[who].main
	if main.quiet.resting():  # Whoever stood about has sat down to rest, and then the first touch only brings everything back: quiet_test.
		main.quiet.wake(false)
		await wait(1.0)
	for i in 6:  # An animal in the way was asked up close. A touch beside it goes on, and the last one lets it go.
		if not main.close.is_on():
			break
		await tap_at(who, Vector2(60, 200))
		await wait(0.6)
	await until(func() -> bool: return main._time - main._words_until > 0.7 and not main.walker.is_walking() and not main.hud.cloth.open, who + " is standing still")


## Whether one of the four small crabs who live here, or the bubble over somebody's head, would answer a touch there.
func resident_at(main: Node, at: Vector2) -> bool:
	if main.beckon._here.any(func(each: Dictionary) -> bool: return at.distance_to(main.beckon._spot(each) + BeckonMarks.MIDDLE) < main.beckon.REACH + 4.0):
		return true
	var line: Crablets = main.residents.line()
	return line != null and Residents.LINE.any(func(id: String) -> bool:
		return line.one(id).visible and main.screen_gap(line.one(id).global_transform * Vector3(0, 0.2, 0), at) < 26.0)


## Turns the view until the point can be touched and nobody stands in the way of it, then touches it.
func tap_clear(who: String, at: Callable, but := "", uid := 0, over_animals := false) -> void:
	await calm(who)
	var main: Node = phones[who].main
	var found := false
	for i in 28:
		var p: Vector2 = at.call()
		var person: String = company(who).at(p)
		var thing: Dictionary = main.hands.thing_at(p)
		var group: SmallCrabs = away(who).pals if away(who).on() else main.crabs.at_home
		var clear: bool = uid == 0 or int(thing.get("uid", -1)) == uid and not group.pals.any(func(c: SmallCrabs.Pal) -> bool: return main.screen_gap(c.middle(), p) < 32.0) \
				and main.screen_gap(main.person.global_position + Vector3(0, 0.9, 0), p) >= minf(24.0, main.hands.gap_to_thing) \
				and (away(who).on() or not is_instance_valid(main.wildlife.at_home) or main.wildlife.at_home.nearest(main.screen_gap.bind(p), 40.0) == null)
		if clear and Rect2(20, 120, 350, 590).has_point(p) and (person == "" or person == but) and not main.hud.satchel_has(p) and not main.together.button_has(p) and not main.nipper.touched_by(p, thing) \
				and (over_animals or not main.here_home().animals.keys().any(func(id: String) -> bool: return main.screen_gap(main.here_home().animal_middle(id), p) < 36.0)) \
				and not (away(who).locals.has(p) if away(who).on() else resident_at(main, p)):
			found = true
			break
		main.view.turn += 0.45
		await wait(0.5)
	last_clear = [found, at.call(), phones[who].main.hands.thing_at(at.call()).get("id", "")]
	await tap_at(who, at.call())


func ground(who: String, tile: Vector2i) -> Vector2:
	var home: Home = phones[who].main.here_home()
	return on_screen(who, home.to_global(home.tile_middle(tile)))


## Whether a touch there means the ground, and nothing or nobody on it.
func can_touch_ground(who: String, tile: Vector2i) -> bool:
	var main: Node = phones[who].main
	if not main.open_at_home(tile) or company(who).tiles().has(tile):
		return false
	var p := ground(who, tile)
	var group: SmallCrabs = away(who).pals if away(who).on() else main.crabs.at_home
	if not away(who).on() and is_instance_valid(main.wildlife.at_home) and main.wildlife.at_home.nearest(main.screen_gap.bind(p), 40.0):
		return false
	if away(who).on() and away(who).locals.has(p):
		return false
	var line: Crablets = main.home.crablets() if not away(who).on() else null
	if line and Residents.LINE.any(func(id: String) -> bool: return main.screen_gap(line.one(id).global_transform * Vector3(0, 0.2, 0), p) < 50.0):
		return false  # Whoever is touched there has something to say.
	if not away(who).on() and minf(main.pastimes.named("cup").gap_to(p), main.pastimes.named("sea_room").gap_to(p)) < 1.1:
		return false  # That waits for when they are alone.
	return Rect2(20, 120, 350, 590).has_point(p) and company(who).at(p) == "" and main.hands.thing_at(p).is_empty() and not main.hud.satchel_has(p) \
			and not main.together.button_has(p) and not group.pals.any(func(c: SmallCrabs.Pal) -> bool: return main.screen_gap(c.middle(), p) < 40.0)


func tap_tile(who: String, tile: Vector2i) -> void:
	await tap_clear(who, func() -> Vector2: return on_screen(who, phones[who].main.here_home().to_global(phones[who].main.here_home().tile_middle(tile))), "", -1)


func tap_thing(who: String, uid: int) -> void:
	var main: Node = phones[who].main
	var thing: Dictionary = main.here_sim().by_uid(uid)
	var high := 0.3
	await tap_clear(who, func() -> Vector2:
		var points: Array = ObjectModels.touch_points(thing.id) if not thing.has("stage") else [Vector3(0, high, 0)]
		for point: Vector3 in points + points.map(func(p: Vector3) -> Vector3: return p + Vector3(0.4, 0, 0)) + points.map(func(p: Vector3) -> Vector3: return p - Vector3(0.4, 0, 0)):
			var at := on_screen(who, main.here_home().things[uid].global_transform * point)
			if company(who).at(at) == "":
				return at
		return on_screen(who, main.here_home().things[uid].global_transform * points[0]), "", uid)


func at_person(who: String, other: String) -> Vector2:
	return on_screen(who, company(who).people[other].person.global_transform * Vector3(0, 0.9, 0))


func tap_person(who: String, other: String) -> void:
	await tap_clear(who, at_person.bind(who, other), other)


## Whatever is being built gets the touch before an animal beside it, so only people have to be out of the way.
## The middle of it, or another corner while somebody stands in front of that.
func tap_site(who: String) -> void:
	await tap_clear(who, func() -> Vector2:
		var t: Together = phones[who].main.together
		var middle := on_screen(who, t._site_node.global_position + Vector3(0, 0.2, 0))
		for at: Vector2 in [middle] + t.building._site_cells().map(func(c: Vector2i) -> Vector2: return ground(who, c)):
			if company(who).at(at) == "" and t._site_has(at):
				return at
		return middle, "", 0, true)


func buttons(who: String) -> Array:
	return phones[who].main.hud.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.is_queued_for_deletion())


func button(who: String, text: String) -> Button:
	for b: Button in buttons(who):
		if b.text == text or (b.text == "" and b.get_meta("says", "") == text):  # An emote is a picture, and says its name so.
			return b
	return null


func press(who: String, text: String) -> void:
	await wait(0.4)
	var b := button(who, text)
	if b == null:
		check(false, "%s has no \"%s\" button, only %s. Toast: %s" % [who, text, buttons(who).map(func(x: Button) -> String: return x.text).slice(0, 8), phones[who].main.hud.toast_text()])
		return
	var above := b.get_parent()
	while above and not above is ScrollContainer:
		above = above.get_parent()
	if above:
		(above as ScrollContainer).ensure_control_visible(b)
		await process_frame
		await process_frame
	await tap_at(who, b.get_global_rect().get_center())
	await wait(0.4)


func open_satchel(who: String) -> void:
	await calm(who)
	var hud: Hud = phones[who].main.hud
	await until(func() -> bool: return hud.satchel_shown(), who + "'s satchel is there")
	await tap_at(who, hud.satchel.position + hud.satchel.size * 0.5)
	await until(func() -> bool: return hud.cloth.out > 0.95, "it opens")


func friends_page(who: String) -> void:
	await open_satchel(who)
	var cloth: Cloth = phones[who].main.hud.cloth
	var i := cloth.pages.find_custom(func(p: Dictionary) -> bool: return p.id == "friends")
	check(i >= 0, "there is a Friends page")
	await picture(who, "satchel")
	await tap_at(who, cloth.middle_of_page(i))
	await wait(0.4)


func press_words(who: String) -> void:
	await calm(who)
	var t: Together = phones[who].main.together
	await until(func() -> bool: return t._button.modulate.a > 0.9, "the speech button shows")
	await tap_at(who, t._button.position + t._button.size * 0.5)
	await wait(0.4)
	if button(who, "More"):
		await press(who, "More")


func show_on_cloth(who: String, kind: String, id: String) -> Vector2:
	var cloth: Cloth = phones[who].main.hud.cloth
	var i := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == kind and t.id == id)
	check(i >= 0, "%s has %s on the cloth" % [who, id])
	cloth.slide = clampf((i - 1) * Cloth.each(), 0.0, cloth.widest())
	return cloth.middle_of(i)


func tap_cloth(who: String, kind: String, id: String) -> void:
	await tap_at(who, show_on_cloth(who, kind, id))


func pull_out(who: String, kind: String, id: String) -> void:
	await open_satchel(who)
	await carry(who, kind, id, func() -> Vector2: return Vector2(195, 400))


func carry(who: String, kind: String, id: String, to: Callable) -> void:
	var from := show_on_cloth(who, kind, id)
	touch(who, from, true)
	await process_frame
	var last := from
	for i in 12:
		var next := from.lerp(to.call() + Vector2(0, 40), (i + 1) / 12.0)
		slide(who, last, next)
		last = next
		await process_frame
	for i in 8:  # The view may still be turning. A finger stays with what it is held out to.
		await wait(0.05)
		var next: Vector2 = to.call() + Vector2(0, 40)
		slide(who, last, next)
		last = next
	touch(who, last, false)
	await process_frame


## Ann has one of these out, near the middle.
func put(id: String) -> Dictionary:
	var main: Node = phones.ann.main
	for item: Dictionary in main.sim.state.home.items:
		if item.id == id:
			return item
	var tile: Variant = Friends.room_for(main.sim, id, Vector2i(3, 3), company("ann").tiles("ann"))
	check(tile != null, "there is room for a " + id)
	if tile == null:
		return {}
	main.sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	var item: Dictionary = main.sim.place_stored(id, tile, 0, main.clock.now())
	main.home.refresh()
	return item


# --- Checking -----------------------------------------------------------------------------------------------------


func check(good: bool, what: String) -> void:
	if not good:
		failures.append(what)
		if aloud:
			print("not so: ", what)


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func until(done: Callable, what: String, limit := 20.0) -> void:
	var left := limit
	while left > 0.0:
		if done.call():
			return
		await process_frame
		left -= root.get_process_delta_time()
	var where := phones.values().map(func(p: Phone) -> String: return "%s: mode %d at %s doing \"%s\", \"%s\"" % [p.who, p.main.mode, p.main.walker.tile, p.main.person.action, p.main.hud.toast_text()])
	check(false, "%s (gave up after %d seconds. %s)" % [what, limit, "; ".join(where)])


## Everything on the open sheet is on the screen.
func fits(who: String, what: String) -> void:
	await wait(0.5)
	for c: Control in phones[who].main.hud.find_children("*", "Control", true, false):
		if (c is Button or c is Label) and c.is_visible_in_tree() and c.text != "" and not c.is_queued_for_deletion() and not _in_scroll(c):
			check(Rect2(-1, -1, 392, 846).encloses(c.get_global_rect()), "%s: \"%s\" is on the screen (%s)" % [what, c.text.left(30), c.get_global_rect()])


func _in_scroll(c: Node) -> bool:
	while c:
		if c is ScrollContainer:
			return true
		c = c.get_parent()
	return false


func picture(who: String, what: String) -> void:
	if pictures == "":
		return
	await wait(0.5)
	show_screen(phones[who], true)
	for i in 4:
		await RenderingServer.frame_post_draw
	_shots += 1
	phones[who].view.get_texture().get_image().save_png("%s/%02d_%s_%s.png" % [pictures, _shots, who, what])
	show_screen(phones[who], false)


## Only the phone being photographed is drawn, or three at once would take all day.
func show_screen(p: Phone, on: bool) -> void:
	var how := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	p.view.render_target_update_mode = how
	if OS.has_environment("SCALE"):  # Pictures for somebody else to look at.
		p.view.size_2d_override = SIZE
		p.view.size_2d_override_stretch = true
		p.view.size = SIZE * (int(OS.get_environment("SCALE")) if on else 1)
	p.main.look.stage.render_target_update_mode = how
