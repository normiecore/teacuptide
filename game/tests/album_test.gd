extends "res://tests/silly_test.gd"
## Funny moments, caught with the camera and kept on the page of whoever is in them (core/album.gd, play/album.gd): from
## the card to the page, taken off and put back, no button that comes by itself, and drawing one again from its recipe.
##   godot --headless --path game --fixed-fps 160 -s res://tests/album_test.gd


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["rules", "damage", "caught_in_a_card", "framed_without_it", "no_button_by_itself", "two_in_a_room", "a_beach", "drawn_again", "size"]))


func cards() -> Array:
	return Album.cards(sim)


## The camera is held up, and the player turns and pinches the view until somebody is in it.
func hold_up(node: Node3D) -> void:
	main.postcards.open()
	var view: View = main.view
	var zoom: float = view.limits()[0] if not main.rooms.on() and main.shore == null else maxf(view.limits()[0], 5.0 / float(View.SHOTS[view.shot].distance))
	var round_it: Vector3 = main.rooms.circled(zoom) if main.rooms.on() else main.shore.transform * (main.person.position + Vector3(0, 0.9, 0)) if main.shore else main.home.to_global(main.person.position + Vector3(0, 0.9, 0))
	var to: Vector3 = main.album._middle(main.album._by_node(node)) - Vector3(0, 0.2 + float(View.SHOTS[view.shot].lift) * minf(zoom, 1.0), 0)
	view.glide({"turn": view.turn, "tilt": view.tilt, "zoom": zoom, "slide": (to - round_it).limit_length(view.limits()[4])}, 0.7)


func take_it() -> void:
	await press("Take the picture")
	await wait(1.0)


func case_rules() -> void:
	await quiet_home([])
	var c := Album.add(sim, "habit", ["crab:70"], "Any crumbs?", "home", "{}", 1000.0)
	check(Album.of(sim, "crab:70") == [c] and Album.of(sim, "crab:71").is_empty(), "it is on the page of whoever is in it")
	Album.add(sim, "habit", ["crab:70"], "Any crumbs?", "home", "", 1001.0)
	check(Album.count(sim) == 1 and Album.next(sim, "crab:70", ["ride"]) == "", "the same moment twice counts once, and nothing is hinted at yet")
	Album.add(sim, "ride", ["crab:70", "crab:71"], "Going up", "home", "", 1002.0)
	Album.add(sim, "nest", ["animal:5"], "Fast asleep", "home", "", 1003.0)
	check(Album.count(sim) == 3 and Album.next(sim, "crab:71", ["ride", "ball"]) == "ball", "after three, one that is still to come")
	Album.remove(sim, c)
	check(Album.by_uid(sim, 1).is_empty(), "it comes off")
	Album.put_back(sim, c)
	Album.put_back(sim, c)
	check(cards()[0] == c and cards().size() == 4, "and goes back where it was, once")
	for i in 200:
		Album.add(sim, "habit", ["wild:gecko"], "x", "home", "", 2000.0 + i)
	check(cards().size() == Album.MOST and Album.has(sim, "crab:70", "ride") and Album.has(sim, "animal:5", "nest"), "the list has an end, and what there is one of stays")
	for what: String in Album.data.moments:
		check(what == "habit" or Album.data.moments[what].words.size() >= 2, "there are words for " + what)
		check(Album.hint(what) != "", "and a hint")
	for kind: String in SmallCrabs.HABITS:
		check(Album.data.habits.has(kind), "a caption for every small crab: " + kind)
	for id: String in Wildlife.all():
		if Wildlife.all()[id].tab != "fish" and Animal.exists(id):
			check(Album.data.habits.has(id), "a caption for every animal: " + id)


func case_damage() -> void:
	var good := {"eye": [0.0, 1.0, 2.0, 0.0, 0.0, 0.0, 1.0, 0.5, 0.0, 0.0], "hour": 12.0, "cast": [{"id": "quokka", "n": 0, "at": [0.0, 0.0, 0.0, 0.0], "act": "habit", "for": 2.0}]}
	check(not Album.read(Album.written(good)).is_empty(), "a whole recipe can be read")
	for key: String in good:
		for bad: Variant in [null, 3, "x", [], {}, [[]], ["a"]]:
			var broken := good.duplicate(true)
			broken[key] = bad
			var it := Album.read(Album.written(broken))
			check(it.is_empty() or it.cast is Array, "a broken one is no picture, and no harm: " + key)
	for line: String in ["", "[", "[]", "null", "{\"eye\":1}"]:
		check(Album.read(line).is_empty(), "nor is " + line)
	var odd_one := good.duplicate(true)
	odd_one.cast.append({"id": "unicorn", "n": 9, "at": [0.0, 0.0, 0.0, 0.0], "act": "fly", "for": 1.0, "on": {"head": {"id": "crown"}, "neck": 4}})
	odd_one.near = "unicorn_bed,1,1,0;pot;;bench,1,1,0;"
	odd_one.land = "terrace_1,moon"
	AlbumView._world(main, Album.read(Album.written(odd_one)), false).free()
	odd_one.room = [44, -3]
	odd_one.land = "moon"
	AlbumView._world(main, Album.read(Album.written(odd_one)), false).free()


func case_caught_in_a_card() -> void:
	await yard("beach_ball")
	if not await begin("ball", 90.0):
		return
	var p: SmallCrabs.Pal = main.silly.now.pal
	var was := kept()
	hold_up(p.node)
	check(main.postcards.is_open() and main.postcards.framing, "the camera is up")
	await wait(3.0)
	var on: Vector2 = main.album._in_card(main.album._by_node(p.node), main.postcards.lens_of(main.postcards.camera.window()))
	check(on.distance_to(Vector2(0.5, 0.5)) < 0.2, "in the middle of the card (%s)" % on)
	await wait(11.0)
	check(p.posing and p.scene == "ball" and p.perch.has("uid"), "it stays up there for as long as it takes (%s)" % p.scene)
	await take_it()
	check(cards().size() == 1 and cards()[0].what == "ball" and cards()[0].who == [CrabPlay.key(p.c)], "the moment is kept (%s)" % [cards()])
	if cards().is_empty():
		main.postcards.close()
		return
	check(Album.read(cards()[0].again).cast[0].act in ["sway", "proud"], "and as it stood (%s)" % Album.read(cards()[0].again).cast[0])
	check("Kept on" in main.postcards.camera.hint(), "and it is said where (%s)" % main.postcards.camera.hint())
	check(main.pictures.all()[0].lines[0] == cards()[0].words and main.pictures.all()[0].moment == Pictures.key_of(sim, cards()[0]), "it is among all the pictures too, with its words for a card (%s)" % [main.pictures.all()[0]])
	check(main.postcards.framing and cards().size() == 1, "another can be taken, and the first is kept")
	await press("Close")
	await wait(0.5)
	check(not p.posing and not main.postcards.is_open(), "then it does as it likes")
	check(kept() == was, "nothing else has changed")
	main.crabs.open_book("mine")
	main.crabs.book.show_crab(int(p.c.uid))
	await wait(0.5)
	var small := button(cards()[0].words)
	check(main.crabs.book.find_child("inside", true, false) != null, "it is on the page")
	main.crabs.book.show_caught(int(cards()[0].uid), main.crabs.book.show_crab.bind(int(p.c.uid)))
	await wait(0.5)
	await press("Take it off this page")
	check(cards().is_empty(), "it can be taken off")
	await press("Put it back")
	check(cards().size() == 1, "and put back")
	await press("Send a postcard") if not button("Send a postcard").disabled else main.postcards.show_caught(cards()[0], PlaceholderTexture2D.new(), "x", Callable())
	await wait(0.5)
	check(main.postcards.is_open() and button("Keep") != null, "and put on a card")
	await press("Back")
	check(not main.postcards.is_open(), "and back to the book")
	main.crabs.close_book()
	await wait(0.3)
	var again := {"album": sim.state.album.duplicate(true)}
	var said := PackedStringArray()
	Album.mend(again, said)
	check(said.is_empty() and again.album == sim.state.album, "what is saved is sound")


func case_framed_without_it() -> void:
	await yard("")
	var p: SmallCrabs.Pal = pals()[0]
	var below: SmallCrabs.Pal = pals()[1]
	main.crabs.at_home.climb_on(p, below, 5.0)
	await until(func() -> bool: return p.rides == below and p.hop.is_empty(), "one is up on the other")
	main.postcards.open()
	await wait(9.0)
	check(p.rides == below, "it doesn't get down while the camera is up")
	var at := {"node": p.node, "high": 0.4}
	main.view.zoom = main.view.limits()[0]
	main.person.position = p.node.position + Vector3(0.9, 0, 0.6)
	await wait(1.0)
	await take_it()
	if main.album._in_card(at, main.postcards.lens_of(main.postcards.camera.window())).x >= 0.0:
		check(cards().size() == 1 and (cards()[0].what == "ride" and cards()[0].who.size() == 2 or cards()[0].who[0].begins_with("animal")), "both have it on their page (%s)" % [cards()])
	else:
		check(not cards().any(func(c: Dictionary) -> bool: return c.what == "ride"), "somebody who isn't in the picture isn't kept: %s" % [cards()])
	await press("Close")
	await until(func() -> bool: return p.rides == null, "then it gets down", 20.0)


## Players never wanted a picture when the button for one came up, so a touch is a touch again.
func case_no_button_by_itself() -> void:
	await yard("rug")
	var one: Critters.One = main.kin.out.ones[0]
	main.kin._send(one, "cosy", thing("rug"))
	await until(func() -> bool: return one.spot == "nest" and one.asleep and one.flight.is_empty(), "somebody is asleep on the rug", 60.0)
	hold_up(one.node)
	await wait(4.0)
	await take_it()
	check(one.asleep and cards().size() == 1 and (cards()[0].what == "rug" or main.album.everybody().any(func(s: Dictionary) -> bool: return s.has("pal") and s.what != "")), "it is caught asleep (%s)" % [cards()])
	await press("Close")
	await wait(4.0)
	if not one.asleep:
		main.kin._send(one, "cosy", thing("rug"))
		await until(func() -> bool: return one.spot == "nest" and one.asleep and one.flight.is_empty(), "and again", 60.0)
	main.kin._touch(one)  # Somebody small may have come to stand in front of it.
	await wait(0.6)
	check(main.arrange.tokens.is_empty() or main.arrange._out == 0.0, "nothing is laid out beside it")
	await until(func() -> bool: return one.spot != "nest", "a touch wakes it", 10.0)


func case_two_in_a_room() -> void:
	await cottage([["rug", 2, 2]])
	if not await begin("share", 90.0):
		return
	await wait(1.0)
	var one: Critters.One = main.silly.now.one
	var other: Critters.One = main.silly.now.other
	hold_up(one.node)
	await wait(12.0)
	check(one.scene == "share" and other.scene == "share", "both lie there for as long as it takes")
	await take_it()
	check(cards().size() == 1 and cards()[0].what == "share" and cards()[0].who.size() == 2, "it is on the page of both")
	if not cards().is_empty():
		var cast: Array = Album.read(cards()[0].again).cast
		check(cast.filter(func(c: Dictionary) -> bool: return c.act == "sleep").size() == 2, "and both are in the recipe (%s)" % [cast])
	await press("Close")


func case_a_beach() -> void:
	await yard("")
	# With no moment in it, it goes on nobody's page.
	main.postcards.open()
	await take_it()
	check(not main.pictures.all().is_empty() and (main.pictures.all()[0].moment != "") == not cards().is_empty(), "a plain picture is kept, and is on nobody's page")
	await press("Close")


func case_drawn_again() -> void:
	await yard("beach_ball", [["bench", 4, 1], ["pot", 0, 1]])
	if not await begin("ball", 90.0):
		return
	hold_up(main.silly.now.pal.node)
	await wait(2.5)
	await take_it()
	check(cards().size() == 1, "one is kept")
	if cards().is_empty():
		return
	var it := Album.read(cards()[0].again)
	check(it.cast.size() >= 1 and it.cast[0].act in ["sway", "proud"] and "beach_ball" in it.near and it.land.begins_with("terrace"), "the recipe has who, what and where (%s)" % cards()[0].again.left(400))
	print("a recipe of ", cards()[0].again.length(), " letters")
	var view := AlbumView._world(main, it, false)
	var stand: Home = view.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is Home)[0]
	check(stand.sim.state.home.items.any(func(t: Dictionary) -> bool: return t.id == "beach_ball"), "the garden is as it was")
	check(stand.sim != sim and sim.state.home.items.size() == 3, "and today's is untouched: %s" % [sim.state.home.items.map(func(t: Dictionary) -> String: return t.id)])
	view.free()
	await press("Close")


## How much a hundred real recipes add to a backup, as it is sent.
func case_size() -> void:
	await yard("beach_ball", [["bench", 4, 1], ["pot", 0, 1], ["rug", 0, 4], ["armchair", 5, 0]])
	var packed := func() -> int: return JSON.stringify(sim.state).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE).size()
	var bare: int = packed.call()
	main.postcards.open()
	for i in 100:
		main.view.turn = i * 0.37
		main.person.position = Vector3(randf_range(-2, 2), main.person.position.y, randf_range(-2, 2))
		await process_frame
		var lens: Dictionary = main.postcards.lens_of(main.postcards.camera.window())
		var all: Array = main.album.everybody()
		var first: Dictionary = all[i % all.size()]
		all.erase(first)
		Album.add(sim, ["ball", "habit", "rug"][i % 3], first.who, "The best seat", "home", Album.written(main.album._recipe(lens, [first] + all.slice(0, 3))), 1.79e9 + i * 7013.0)
	var most := 0
	for c: Dictionary in cards():
		most = maxi(most, c.again.length())
	print("home %d bytes, with 100 pictures %d; the longest recipe %d letters" % [bare, packed.call(), most])
	check(packed.call() - bare < 40000 and most <= Album.LONGEST, "a hundred pictures stay small")
	await press("Close")


func middle_of(what: Control) -> Vector2:
	return what.get_global_rect().get_center()
