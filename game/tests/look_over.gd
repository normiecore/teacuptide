extends "res://tests/panels_shot.gd"
## Every page and place as it is on an iPhone, with a check of the words and buttons on it. scripts/look_over.py runs this
## with each shape of phone and size of words, and lists what it finds.
## A name in PAGES opens that page in a home after sixty days. Any other name is one of tests/shot.gd or tests/panels_shot.gd.
## NOTCH=62,34 is what to keep clear at the top and bottom, TEXT=1.45 is for larger words, LIGHT=night is the light on pages.

const SMALLEST := 11  ## Letters, in points.
static var _bare := RegEx.create_from_string("^\\s*\\d+ (of|/) \\d+\\s*$")  ## A count that doesn't say of what.
const TRUE_OF_EACH := ["Home ", "Done on "]  ## A line like these may stand on many rows: it is a fact about each. Any other said three times goes over them, once.
const FINGER := 44.0  ## A button less high than this is reported.
const DEEPER := ["one", "told", "kind", "unmet", "out"]  ## A page whose name ends so was opened from another one, and has a way back to it.

var main: Node
const NO_PAGE := ["faces", "line", "line_low", "line_part", "line_part_low"]  ## Only what stands on the screen by itself.
var PAGES := {
	"satchel": func() -> void: main.satchel.open(),
	"satchel_end": func() -> void:
		main.satchel.open()
		main.hud.cloth.slide = main.hud.cloth.widest(),
	"satchel_up": func() -> void:
		main.satchel.open()
		main.hud.cloth.pull_up(true),
	"satchel_kind": func() -> void:
		main.satchel.open()
		main.satchel.show_shelf("stored")
		main.hud.cloth.pull_up(true),
	"make_up": func() -> void:
		main.satchel.open("making")
		main.hud.cloth.pull_up(true),
	"make_full": func() -> void:
		_fill(99)
		main.satchel.open("making"),
	"make_first": func() -> void: main.satchel.open("making"),
	"make_last": func() -> void:
		main.satchel.pocket = main.satchel._pockets()[-1].id
		main.satchel.open("making"),
	"tune": func() -> void: _tune([2, -1, 4, 5, 4, -1, 1, -1]),
	"tune_empty": func() -> void: _tune([]),
	"sew": func() -> void: main.satchel.open("sewing"),
	"cook": func() -> void: main.satchel.open("cooking"),
	"recipes_islands": func() -> void:  # The longest words about what goes in.
		main.sim.state.kitchen.recipes_utc.island_crumble = main.clock.now()
		main.cooking.open_page()
		main.crabs.book.show_one("island_crumble"),
	"dress": func() -> void: main.dressing.dress_up(CrabPlay.key(main.crabs.at_home.pals[0].c)),
	"scarves": func() -> void:
		_some_scarves()
		main.pastimes.named("knitting").tray.open(-1, 1),
	"scarf_length": func() -> void: main.pastimes.named("knitting").ask_length(func(_rows: int) -> void: pass, 0),
	"looks": func() -> void: main.dressing.open_looks(),
	"mind": func() -> void: main.hopes.open_page(),
	"mind_done": func() -> void:
		main.hopes.open_page()
		main.hopes.page._lay(true),
	"mind_open": func() -> void:
		main.hopes.open_page()
		main.hopes.page.unroll(Tasks.open(main.sim, main.words)[0].id),
	"quest": func() -> void: _quest(0),
	"quest_told_one": func() -> void: _quest(Quests.Help.TOLD, main.hopes.open_page),
	"mind_home": func() -> void: _home_list(false),
	"mind_home_low": func() -> void: _home_list(true),
	"quest_low": func() -> void:
		main.hud.note.low = true
		_quest(1),
	"quest_need_low": func() -> void:
		_need(true)
		main.hopes.open_at("f_sandwich"),
	"faces": func() -> void:
		var on := Control.new()
		on.position = Vector2(30, 90)
		main.hud._root.add_child(on)
		var all := Array(FolkModels.ALL).map(func(id: String) -> String: return "folk:" + id) + Named.all().keys().map(func(id: String) -> String: return "named:" + id) + Residents.LINE.map(func(id: String) -> String: return "named:" + id) + NameCard.SKIN.values().map(func(id: String) -> String: return "skin:" + id) + Kin.mine(main.sim).map(func(c: Dictionary) -> String: return "kin:%d" % int(c.uid))
		on.draw.connect(func() -> void:
			for i in all.size():
				Faces.draw(on, main.hud.thumbs, all[i], "meet", Vector2(i % 6 * 58, i / 6 * 58), 26.0))
		for who: String in all:
			await Faces.paint(main, who, on),
	"line": func() -> void: _need(false),
	"line_low": func() -> void: _need(true),
	"line_part": func() -> void: _part(false),
	"line_part_low": func() -> void: _part(true),
	"part_need": func() -> void:
		_part(false)
		main.hopes.open_at("f_sandwich"),
	"part_need_low": func() -> void:
		_part(true)
		main.hopes.open_at("f_sandwich"),
	"quest_need": func() -> void:
		_need(false)
		main.hopes.open_at("f_sandwich"),
	"mind_ready": func() -> void:  # Something to take to somebody: two answers, side by side.
		Favours.of(main.sim).done.erase("f_bun")
		Favours.of(main.sim).asked.f_bun = 1.0
		main.hopes.open_page()
		main.hopes.page.unroll("f_bun"),
	"known": func() -> void: main.known.open_page(),
	"known_one": func() -> void:
		main.known.open_page()
		main.known.page.show_one(Known.all(main.sim, main.words)[0]),
	"known_told": func() -> void:
		main.known.open_page()
		main.known.page.show_told(Known.all(main.sim, main.words)[0]),
	"crabs_kinds": func() -> void: main.crabs.open_book("kinds"),
	"crabs_mine": func() -> void: main.crabs.open_book("mine"),
	"crabs_kind": func() -> void:
		main.crabs.open_book("kinds")
		main.crabs.book.show_kind(main.sim.crabs.mine()[0].kind),
	"crabs_unmet": func() -> void:
		main.crabs.open_book("kinds")
		main.crabs.book.show_kind("lantern_keeper"),
	"crabs_one": func() -> void:
		main.crabs.open_book("mine")
		main.crabs.book.show_crab(int(main.sim.crabs.mine()[0].uid)),
	"crabs_resting_one": func() -> void:
		main.crabs.open_book("mine")
		main.crabs.book.show_crab(int(main.sim.crabs.mine().filter(func(c: Dictionary) -> bool: return not c.out)[0].uid)),
	"animals": func() -> void: main.wildlife.open_page(),
	"animals_one": func() -> void:
		main.wildlife.open_page()
		main.wildlife.page.show_kind(Wildlife.met(main.sim)[0]),
	"tides": func() -> void: main.tides.open_page(),
	"tides_one": func() -> void:
		main.tides.open_page()
		main.tides.page.show_one(Tides.met(main.sim)[0]),
	"tides_letters": func() -> void:
		Tides.of(main.sim).letters = 2  # The second can be answered.
		Tides.of(main.sim).erase("replies")
		main.tides.open_page()
		main.tides.page.show_mine(),
	"cups": func() -> void: main.cups.open_page(),
	"cups_one": func() -> void: main.cups.open_page(Cups.of(main.sim)[0]),
	"cups_late": func() -> void:  # The most words there can be on one.
		var id: String = Cups.of(main.sim).filter(func(c: String) -> bool: return Cups.can_look_back(main.sim, c))[0]
		main.sim.state.cups_new = [id]
		main.cups.open_page(id),
	"cups_then_one": func() -> void:
		var old: String = Cups.of(main.sim).filter(func(id: String) -> bool: return Cups.can_look_back(main.sim, id))[0]
		main.cups.open_page(old)
		main.cups.page.look_back(old),
	"kin": func() -> void: main.kin.open_page(),
	"kin_one": func() -> void: main.kin.open_page(int(Kin.mine(main.sim)[0].uid)),
	"recipes": func() -> void: main.satchel.open_shelf("recipes"),
	"recipes_one": func() -> void:
		main.satchel.open_shelf("recipes")
		main.crabs.book.show_one(Kitchen.known(main.sim)[0]),
	"glazes": func() -> void: _glazes(8),
	"glazes_all": func() -> void: _glazes(1),
	"glazes_kiln": func() -> void:
		_glazes(3)
		main.crabs.book._turn_to("kiln"),
	"glazes_one": func() -> void:
		_glazes(1)
		main.crabs.book.show_one("mix_driftwood_sandstone_ring"),
	"glazes_unmet": func() -> void:  # As much as such a page can say: no kiln, and none of the things.
		_glazes(2)
		main.crabs.book.show_one("mix_driftwood_sandstone_kiln"),
	"postcard": func() -> void: main.postcards.open(),
	"card_paper": func() -> void: _card("paper"),
	"card_words": func() -> void: _card("words"),
	"card_stickers": func() -> void: _card("stickers"),
	"card_draw": func() -> void: _card("draw"),
	"settings": func() -> void: main.open_settings(),
	"volume": func() -> void: main.open_volume(),
	"more": func() -> void: main.open_settings(true),
	"testing": func() -> void: main.open_testing(),
	"runs": func() -> void: main._on_settings("runs"),
	"tell_us": func() -> void: _tell_us(),
	"tell_us_picture": func() -> void:
		_tell_us()
		main.tell_us._show_large(),
	"credits": func() -> void: main._on_settings("credits"),
	"privacy": func() -> void: main._on_settings("privacy"),
	"moving": func() -> void: main._on_settings("moving"),
	"homes": func() -> void: main._on_settings("homes"),
	"again": func() -> void: main.backup.ask_new(),
	"homes_many": func() -> void:
		main.backup.put_by()
		for i in 5:
			var other: Dictionary = main.backup.spares()[0].duplicate(true)
			other.merge({"home": "other%d" % (i / 2), "writer": "other%d" % (i / 2), "crab": ["Pip", "Juniper", "Marmalade Jones"][i / 2], "at": int(main.clock.now()) - 90000 * (i + 1)}, true)
			main.backup._put_by(other)
		main.backup.open_page(false),
	"homes_go": func() -> void: main.backup._confirm(main.backup.by_home()[-1][0], main.backup.open_page.bind(false)),
	"homes_delete": func() -> void: main.backup.deleting.ask(main.backup.by_home()[-1][0]),
	"homes_delete_this": func() -> void: main.backup.deleting.ask({}),
	"homes_deleted": func() -> void:
		_delete_one()
		main.backup.deleting.open_recent(),
	"homes_deleted_one": func() -> void:
		_delete_one()
		var one: Dictionary = main.backup.bin.all()[0]
		main.backup.deleting._open_one(one, main.backup.bin.copy_of(one)),
	"homes_days": func() -> void: main.backup.open_days(main.backup._id_of(main.backup.by_home()[-1][0]), 0),
	"backups": func() -> void: main.backup.open_backups(false),
	"name_crab": func() -> void: main.ask_name(func() -> void: pass),
	"name_you": func() -> void: main._on_settings("you"),
	"friends": func() -> void: main.together.open_page(),
	"friends_named": func() -> void:
		Friends.call_me(main.sim, "Wilhelmina Rose")
		main.sim.state.friends.shown = "Wilhelmina Rose"
		main.together.open_page(),
	"friends_words": func() -> void: main.together.open_words(),
	"visits": func() -> void: main.together.neighbours.open_page(),
	"pals_ask": func() -> void: _pals(-1, "open_page"),
	"pals_none": func() -> void: _pals(0, "open_page"),
	"pals": func() -> void: _pals(3, "open_page"),
	"pals_many": func() -> void: _pals(9, "open_page"),
	"pals_full": func() -> void: _pals(50, "open_page"),
	"pal_remove": func() -> void: _pals(3, "_ask_remove", [0, func() -> void: pass]),
	"pals_more": func() -> void: _pals(3, "_open_more"),
	"pals_add": func() -> void: _pals(3, "_add_friend"),
	"pals_wrong": func() -> void: _pals(3, "_add_friend", ["code_wrong", "ABC"]),
	"pals_knock": func() -> void: _pals(3, "_open_knock", [Visits.code_for(_shut(20))]),
	"pal": func() -> void: _pals(3, "_open_pal", [0]),
	"pal_waits": func() -> void: _pals(3, "_open_pal", [2]),
	"pal_more": func() -> void: _pals(3, "_open_pal_more", [0, main.together.neighbours.open_page]),
	"pals_stop": func() -> void: _pals(3, "_ask_stop"),
	"radio_ask": func() -> void:
		_radio(false)
		main.together.radio.pages.open(),
	"radio_list": func() -> void:
		_radio()
		main.together.radio.pages.open(),
	"radio_friend": func() -> void:
		_radio()
		main.together.radio.pages.open_friend(Visits.of(main.sim).pals[0]),
	"radio_call": func() -> void:
		_radio()
		_on_a_call()
		main.together.radio.pages.open_call(),
	"radio_calling": func() -> void:
		_radio()
		main.together.radio.calling = Visits.of(main.sim).pals[0]
		main.together.radio.pages.open_call(),
	"radio_ring": func() -> void:
		_radio()
		_somebody_rings(),
	"radio_ring_new": func() -> void:
		_radio(false)
		_somebody_rings(),
	"guests": func() -> void:
		_guests()
		main.together.guests.open_page(),
	"guests_one": func() -> void:
		_guests()
		main.together.guests.open_page()
		main.crabs.book.show_one(int(GuestBook.pages(main.sim)[-1].uid)),
	"guests_out": func() -> void:
		_guests()
		main.together.guests.open_page()
		main.crabs.book._ask_take_out(int(GuestBook.pages(main.sim)[-1].uid)),
	"guests_left": func() -> void:
		_guests()
		main.together.guests.open_page()
		main.crabs.book.show_mine(),
	"guests_line": func() -> void: main.together.guests._ask_line("shell"),
	"code": func() -> void: main.together._ask_code("code", ""),
	"card": func() -> void: main.cards.open("grass_tree"),
	"card_animal": func() -> void: main.cards.open("honeyeater"),
	"card_material": func() -> void: main.cards.open("driftwood"),
	"card_thing": func() -> void: main.cards.open("small_pond"),
	"card_short": func() -> void:
		main.sim.state.bag.materials.sandstone = 0
		main.cards.open("sandstone", "", main.satchel.open, false, [], 12),
	"satchel_none": func() -> void:
		main.sim.state.bag.materials.clay = 0
		main.satchel.open()
		main.satchel._crowded = true
		main.satchel.show_shelf("material"),
	"find": func() -> void: _look_for(""),
	"find_some": func() -> void: _look_for("wood"),
	"find_none": func() -> void: _look_for("submarine"),
	"card_unmet": func() -> void:  # A tool nobody here knows how to make yet.
		main.sim.state.patterns_utc.erase("kiln")
		main.cards.open("kiln"),
	"ideas": func() -> void:
		main.sim.state.get("sayings", {}).erase("told " + main.nipper._name_of(main.nipper.idea))  # He explains it only once.
		main.nipper._small_news.clear()
		main.nipper.ask(),  # As a touch on him. One on the line goes there.
	"build_on": func() -> void:
		main.sim.state.places.get_or_add("sounding_caves", {"spots": [], "refills_utc": 0.0}).visits = 1
		var walk := {"id": "rope_walk", "uid": 90210, "from_place": "long_sand", "skin": null, "tile": [2, 2], "turn": 0, "built": 3, "given": {"driftwood": 2}}
		main.sim.state.home.items = main.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.get("uid") != 90210) + [walk]
		main.stages.open(walk),
	"build_ground": func() -> void: main.build.open(),
	"build_walls": func() -> void:
		main.build.open()
		main.build.show_tab(1),
	"build_roofs": func() -> void:
		main.build.open()
		main.build.show_tab(2),
	"build_sides": func() -> void:
		main.build.open()
		main.build.show_tab(3),
	"said": func() -> void: main.nipper.say("We've stopped at a beach. Touch the sand and {crab} will help you down.", 60.0),
	"said_wide": func() -> void: main.hud.say("A place this full has something to look at wherever you turn, and nobody has to do anything about any of it.", 60.0),
	"said_over": func() -> void: main.hud.say(Sayings.TOLD + "Catches the light and puts it on the wall.", 60.0, "Bottle crab", false, [], func() -> Vector2: return main.view.unproject_position(main.person.global_position + Vector3(0.5, 0.3, 0.3))),
	"told": func() -> void:
		var bubble: Bubble = main.hud.open_bubble("Nipper", func() -> Vector2: return main.view.unproject_position(main.nipper.body.position + Vector3(0, 0.9, 0)))
		bubble.put("We've stopped at a beach. Touch the sand and I will help you down.")
		bubble.remind(),
	"where_to": func() -> void: _where_to(["long_sand"]),
	"map": func() -> void: _where_to(["long_sand", "dunes", "river_mouth"]),
	"mind_map": func() -> void:
		_found(["long_sand", "dunes", "river_mouth"])
		main.hopes.open_page(),
	"mind_map_story": func() -> void:
		_found(["long_sand", "dunes", "river_mouth"])
		main.hopes.open_page()
		main.hopes.page.side = HopePage.STORY
		main.hopes.page._lay(false),
	"map_from_home": func() -> void:
		_found(["long_sand", "dunes", "river_mouth"])
		main.travel.open_map(),
	"map_all": func() -> void: _where_to(main.sim.content.places.keys()),
	"question": func() -> void: main.hud.open_choice("Would you send us how smoothly Teacup Tide runs on your phone? It's only numbers, and you see them first.", [["Show me", main.hud.close], ["No thanks", main.hud.close]]),
	"wrap": func() -> void:
		_fill(99)
		_pals(3, "_send_gift", [0]),
	"wrap_some": func() -> void:
		_fill(99)
		_pals(3, "_send_gift", [0])
		for t in [0, 3, 3, 8]:
			main.together.giving.page._put_in(main.together.giving.page._tiles[t]),
	"parcel": func() -> void:
		main.together.giving.page.open({"id": "parcel", "uid": 1, "from": "=Wilhelmina Rose", "gift": Presents.as_one([{"kind": "gift", "id": "pigface", "many": 3}, {"kind": "stored", "id": "washing_line"}, {"kind": "material", "id": "driftwood", "many": 12},
			{"kind": "seed", "id": "grass_tree"}, {"kind": "dish", "id": Kitchen.dishes().keys()[0], "many": 2}, {"kind": "stored", "id": "lantern"}, {"kind": "keepsake", "id": "k_glass_float"}])}),
	"bag_few": func() -> void:
		_pack(main.sim, 2, false)
		main.satchel.open(),
	"bag_full": func() -> void:
		_fill(99)
		main.satchel.open(),
	"bag_full_half": func() -> void:
		_fill(99)
		main.satchel.open()
		main.hud.cloth.begin(2),
	"bag_full_up": func() -> void:
		_fill(99)
		main.satchel.open()
		main.hud.cloth.pull_up(true),
	"bag_chosen": func() -> void:
		_fill(99)
		main.satchel.open()
		main.satchel._choose(main.hud.cloth.things[1], 1),
	"bag_plants": func() -> void:
		_fill(99)
		main.satchel.open()
		main.satchel.show_shelf("plants"),
	"bag_materials": func() -> void:
		_fill(99)
		main.satchel.open()
		main.satchel.show_shelf("material")
		main.hud.cloth.pull_up(true),
	"cook_up": func() -> void:
		_fill(99)
		main.satchel.open("cooking")
		main.hud.cloth.pull_up(true),
	"sew_own": func() -> void:  # Something has been dyed, so its own colour is among the dyes.
		main.dressing._dye(Wardrobe.worn(main.sim).body, "pigface", func() -> Vector3: return Vector3.INF)
		main.satchel.open("sewing", "own")
		main.satchel.show_shelf("dye"),
	"make_bare": func() -> void:  # A fifth house could only be looked into.
		_fill(99)
		while not Rooms.too_many(main.sim, "cottage"):
			main.sim.state.bag.stored_items.append({"id": "hut", "from_place": "long_sand", "skin": null})
		main.satchel.open("making", "cottage")
		main.satchel._tell(main.hud.cloth.things[main.hud.cloth.chosen]),
	"bench_made": func() -> void:
		main.sim.state.bag.materials.glass = 24
		var craft: Node = main.furniture.sets.craft
		main.walker.stop()
		craft._to_bench(int(_bench().uid), "glasshouse")
		craft.making.made.emit(),
	"bench_all": func() -> void:
		main.sim.state.bag.gifts.pigface = 5
		main.walker.stop()
		main.furniture.sets.craft._to_bench(int(_bench().uid)),
	"bench_flowers": func() -> void:
		main.sim.state.unfold.known.flowers = main.clock.now()
		main.sim.state.bag.gifts.pigface = 5
		main.sim.state.bag.stored_items.append({"id": "clay_pot", "from_place": "long_sand", "skin": null})
		main.walker.stop()
		var flowers: FlowerBench = main.furniture.sets.craft.flowers
		flowers.begin(int(_bench().uid), {}, true),
	"storehouse": func() -> void: _shelves(Carry.STORE, 1),
	"storehouse_2": func() -> void: _shelves(Carry.STORE, 2),
	"storehouse_3": func() -> void: _shelves(Carry.STORE, 3),
	"loose_pile": func() -> void: _shelves(Carry.PILE, 1),
	"sew_up": func() -> void:
		main.satchel.open("sewing")
		main.hud.cloth.pull_up(true),
	"dress_up": func() -> void:
		main.dressing.dress_up(CrabPlay.key(main.crabs.at_home.pals[0].c))
		main.hud.cloth.pull_up(true),
	"shelf": func() -> void:
		_fill(99)
		main.satchel.open("shelf"),
}
var _is_home := false
var _to := ""  ## The folder a picture goes in, under the first argument.


## Headless there is nothing drawn to take a picture of.
func _tell_us() -> void:
	main.hud.close()
	main.tell_us.look()
	if main.tell_us.picture == null:
		main.tell_us.picture = Image.load_from_file("res://../web/poster.jpg")
	main._on_settings("tell_us")


## The shelves with some of everything on them, in place of the workbench.
func _shelves(which: String, floors: int) -> void:
	for n in Materials.ALL.size():
		main.sim.state.bag.materials[Materials.ALL[n]] = 3 + n * 7 % 40
	var store := _bench()
	store.id = which
	store.built = floors
	main.home.refresh()
	main.walker.stop()
	main.furniture.sets.yard._shelves(store, "bark" if floors < 3 else "")


## The workbench, in place of the driftwood bench if there is none, which is as large.
func _bench() -> Dictionary:
	var items: Array = main.sim.state.home.items
	var at: int = items.find_custom(func(i: Dictionary) -> bool: return i.id == "workbench")
	if at < 0:
		at = items.find_custom(func(i: Dictionary) -> bool: return i.id == "bench")
		items[at].id = "workbench"
		main.home.refresh()
	return items[at]


## Sitting between its eyes and asked where to, with this many places seen behind each beach.
func _found(them: Array) -> void:
	for p: String in main.sim.content.places:
		main.sim.state.places.get_or_add(p, {"spots": [], "refills_utc": 0.0}).visits = int(p in them)


func _where_to(them: Array) -> void:
	_found(them)
	main.travel._sit()
	main.travel.choose()


func _shut(n: int) -> String:
	return ("%x" % (n + 10)).repeat(Visits.SHUT_LONG).left(Visits.SHUT_LONG)


func _fill(most: int) -> void:
	_pack(main.sim, most, true)


func _delete_one() -> void:
	if main.backup.bin.all().is_empty():
		var homes: Array = main.backup.by_home().filter(func(days: Array) -> bool: return not main.backup._is_here(days[0]))
		if homes.is_empty():
			main.backup.put_by()
			var other: Dictionary = main.backup.spares()[0].duplicate(true)
			other.merge({"home": "gone", "writer": "gone", "crab": "Marmalade"}, true)
			main.backup._put_by(other)
			homes = main.backup.by_home().filter(func(days: Array) -> bool: return days[0].home == "gone")
		main.backup.bin.put_in(homes[-1], [])


## A card being made, with words and a sticker on it, and one of its tabs open.
func _card(tab: String) -> void:
	var picture := Image.create_empty(1106, 1330, false, Image.FORMAT_RGB8)
	picture.fill(Color("2f8790"))
	var p: Dictionary = main.pictures.keep(picture, {"under": "Long Sand, 29 December 2026"})
	main.pictures.open_page()
	var book: PicturesPage = main.crabs.book
	book.show_one(p)
	book.visible = false
	main.postcards.show_card(p, func() -> void:  # As from the page of the picture.
		book.visible = true
		book.show_one(p))
	var page: CardPage = main.postcards.page
	page.show_tab("words")
	page._write("The new kitchen is open!")
	page.stick("shape:heart")
	page.show_tab(tab)


## The glaze book with every so many'th in it.
func _glazes(every: int) -> void:
	Firing.ensure(main.sim)
	main.sim.state.pottery.book = {}
	var ids := Glazes.all().keys()
	for i in range(0, ids.size(), every):
		main.sim.state.pottery.book[ids[i]] = {"t": 1.0e9}
	main.satchel.open_shelf("glazes")


## Picking out a tune with these notes in it.
func _tune(notes: Array) -> void:
	main.sim.state.tune.notes = notes
	if main.sim.state.home.items.all(func(i: Dictionary) -> bool: return i.id != "marimba"):
		main.sim.state.home.items = main.sim.state.home.items.filter(func(i: Dictionary) -> bool: return Sim.tile_of(i).x > 3 or Sim.tile_of(i).y > 3)
		main.sim.state.home.plants = []
		main.sim.state.bag.stored_items.append({"id": "marimba", "from_place": "long_sand", "skin": null})
		main.sim.place_stored("marimba", Vector2i(1, 2), 0, main.clock.now())
		main.home.refresh()
	main.tunes.open(main.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "marimba")[0])


## This many friends: one is at home, one has a long name, and one hasn't answered yet. Then one of their pages. A number
## stands for one of the friends. -1 for somebody who hasn't said yes to visits.
func _pals(many: int, page: String, with := []) -> void:
	var sim: Sim = main.sim
	Visits.switched_on = true
	Friends.call_me(sim, "Fern")
	sim.state.friends.shown = true
	Friends.ensure(sim)
	sim.state.friends.erase("away")
	var d := Visits.of(sim)
	if many >= 0:
		Visits.take_lock(sim, {"open": "a", "shut": _shut(0)})
	for i in many:
		var pal := Visits._new_pal(sim, Visits.code_for(_shut(i + 1)), ["=Wilhelmina Rose", "n_maple", "=Bo"][i % 3] if many < 10 else "=" + ["Ada", "Bram", "Cleo", "Dov", "Esme", "Finn", "Gus", "Hana", "Ivo", "Juno", "Kit", "Lou", "Mina", "Nico", "Opal", "Pia", "Quin", "Remy", "Saul", "Tove"][i % 20] + ["", " B", " W"][i / 20], main.clock.now())
		if i % 3 == 0:
			pal.seen_utc = main.clock.now()
			pal.fruit = "mango"
		if i % 3 == 2:
			pal.wait = true
		if i % 3 == 1:
			pal.seen_utc = main.clock.now() - 86400.0 * i
	if many > 0:
		d.knocks.append({"code": Visits.code_for(_shut(20 if many < 10 else 90)), "name": "=Bartholomew", "slot": 1, "since_utc": main.clock.now()})
	main.together.neighbours.callv(page, with.map(func(w: Variant) -> Variant: return d.pals[w] if w is int else w))


const LONG_LINE := "The figs are ripe and there are far too many of them, so take a basket and come round by the back"


## Three friends and a radio. The first has left lines, and has some of mine waiting for them.
func _look_for(what: String) -> void:
	main.satchel.open()
	main.satchel.finder.open()
	main.satchel.finder._field.text = what
	main.satchel.finder.look(what)


func _radio(on := true) -> void:
	Chat.switched_on = true
	_pals(3, "open_page")
	main.hud.close()
	var radio: Radio = main.together.radio
	if main.together.door.apple == null:
		main.together.door.apple = Pretend.new()
		main.add_child(main.together.door.apple)
	radio.cut()
	main.together.door._signed_in = true
	main.together.door.may_write = true
	main.sim.state.friends.merge({"writes": on, "airs": on, "agreed": Chat.RULES if on else 0}, true)
	var pal: Dictionary = Visits.of(main.sim).pals[0]
	pal.merge({"key": "k", "shut": "s", "air": {"x": "x", "w": "w"}, "lines": []}, true)
	for n in RadioLines.MOST - 1:
		pal.lines.append({"n": n + 1, "at_utc": main.clock.now(), "x": "x"})
		if n > 0:
			radio.mine[n + 1] = "%s, no. %d" % [LONG_LINE.left(90), n]
	radio.waiting[int(pal.uid)] = [{"n": 5, "at": 0, "text": LONG_LINE}, {"n": 6, "at": 0, "text": "Hello?"}]


func _somebody_rings() -> void:
	var gate: Gate = main.together.door.gate
	gate.hosting = true
	gate._meet("a", "")
	gate.people.a.knocks = "waiting"
	main.together.radio.ringing = {"a": Visits.of(main.sim).pals[0]}
	main.together.radio.pages.open_ring("a")


func _on_a_call() -> void:
	var radio: Radio = main.together.radio
	radio._begin(true)
	for i in 3:
		radio.party.met(str(i), "")
		radio.party.people[str(i)].greeted = true
		radio.with[str(i)] = Visits.of(main.sim).pals[0] if i == 0 else {}
		radio._names[str(i)] = "Bartholomew"
		radio._keep(str(i), "%s, no. %d" % [LONG_LINE.left(90), i])


## Somebody with a long typed name who did everything there is to do, and a page left with them.
func _guests() -> void:
	if GuestBook.has_any(main.sim):
		return
	var page := GuestBook.begin(main.sim, "=Wilhelmina Rose", "moss", main.clock.now())
	for what: String in GuestBook.DID:
		GuestBook.did(main.sim, page, what)
	GuestBook.write(main.sim, page, {"n": 5, "s": "wave", "l": GuestBook.lines()[1][0]})
	GuestBook.answer(main.sim, page, "shell")
	GuestBook.leave(main.sim, 6, "=Wilhelmina Rose", "crab", GuestBook.lines()[1][0], main.clock.now())
	GuestBook.hear(main.sim, {"n": 6, "s": "cup"})


## Apple, who never answers.
class Pretend extends Node:
	func ask(_what: String, _with := {}) -> bool:
		return false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://look_over.json")
	main.save_file.erase()
	root.add_child(main)
	await _loaded()
	if OS.has_environment("DAY_OF_YEAR"):
		Season.want = float(OS.get_environment("DAY_OF_YEAR"))
	for shot: String in args.slice(1):
		seed(7)
		if "@" in shot:  # NAME@390x844@62,34@0.85@day: several phones, sizes of words and lights from one game.
			var as_on := shot.split("@")
			shot = as_on[0]
			root.size = Vector2i(int(as_on[1].get_slice("x", 0)), int(as_on[1].get_slice("x", 1)))
			OS.set_environment("NOTCH", as_on[2])
			OS.set_environment("TEXT", as_on[3])
			OS.set_environment("LIGHT", as_on[4])
			main.light_override = as_on[4]
			_to = "/".join(as_on.slice(5))
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if PAGES.has(shot):
			await _turn_to(shot)
		else:
			_is_home = false
			await _set_up(main, shot)
			_as_on_a_phone()
			if shot.get_slice("_", 0) not in ["talk", "first"]:
				main.hud.hush()
		for i in 40:
			await process_frame
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s/%s.png" % [args[0], _to, shot])
		for wrong: String in look_at(root):
			print("FOUND %s %s: %s" % [_to, shot, wrong] if _to else "FOUND %s: %s" % [shot, wrong])
		if PAGES.has(shot):
			for wrong: String in ways_out(shot):
				print("FOUND %s %s: %s" % [_to, shot, wrong] if _to else "FOUND %s: %s" % [shot, wrong])
		print("TAKEN %s" % shot)
	quit()


## A quest in the middle of a story, with so much help given.
func _quest(help: int, back := Callable()) -> void:
	main.nipper.help("frogs", help)
	for story: String in ["pool_low", "bath", "told:bath"]:
		main.sim.state.steps_seen.erase(story)
	main.sim.state.places.get_or_add("green_pool", {"spots": [], "refills_utc": 0.0}).visits = 2
	main.sim.state.people["olive"] = {"talks": 2}
	if "s_steps" not in main.sim.state.secrets:
		main.sim.state.secrets.append("s_steps")
	for task: Dictionary in Tasks.all(main.sim, main.words):
		if task.id == "pool":
			main.hopes.open_list(task.merged({"idea": {"id": "frogs", "at": "spot:frog_1", "uid": -1, "have": 0, "need": 0, "words": {}, "names": {}}}), back)


## Bartle's need, a little of it done, at the top of the list and on the line.
func _need(low: bool) -> void:
	main.hud.note.low = low
	main.sim.state.favours.asked["f_sandwich"] = 1.0
	main.sim.state.favours.done.erase("f_sandwich")
	main.sim.state.home.items = main.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != "potters_wheel")
	main.sim.state.kitchen.recipes_utc = {"ginger_tea": 1.0}
	main.sim.state.hope = "favour:f_sandwich"
	main.nipper._rethink()
	main.nipper.put_first(Hopes.now(main.sim))
	main.arrivals.know_all()
	main.nipper._rethink()


## The same with two of the three dishes made, so there is a bar.
func _part(low: bool) -> void:
	_need(low)
	main.sim.state.events = main.sim.state.events.filter(func(e: Dictionary) -> bool: return e.type != "cooked")
	main.sim.state.kitchen.recipes_utc = {"ginger_tea": 1.0, "fruit_punch": 1.0}
	main.nipper._task_for = ""
	main.nipper._rethink()
	main.nipper.put_first(Hopes.now(main.sim))
	main.arrivals.know_all()
	main.nipper._rethink()


## The side of the list that is about home, with a hammock picked and begun.
func _home_list(low: bool) -> void:
	main.hud.note.low = low
	main.sim.state.hope = "craft:hammock"
	main.nipper._rethink()
	main.hopes.open_page()
	main.hopes.page.side = Tasks.HOME
	main.hopes.page._unrolled = Quests.HOME
	main.hopes.page._lay(false)


func _loaded() -> void:
	while main.mode == main.Mode.LOADING:
		await process_frame


func _as_on_a_phone() -> void:
	var clear := OS.get_environment("NOTCH").split(",") if OS.has_environment("NOTCH") else PackedStringArray(["62", "34"])
	main.hud.notch = Vector2(float(clear[0]), maxf(0.01, float(clear[1])))
	main.sim.state.get_or_add("options", {}).text = float(OS.get_environment("TEXT")) if OS.has_environment("TEXT") else Paper.NORMAL
	main.apply_wishes()
	main.hud._layout()


## The home is opened once, and every page closed again before the next.
func _turn_to(page: String) -> void:
	if not _is_home:
		_is_home = true
		main.save_file.write(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json")))
		main.swap_home(0.0)
		await _loaded()
		main.cover.visible = false
		main.light_override = OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day"
		main.backup.apple = Pretend.new()
		main.feel.here = true
		Friends.switched_on = true
		for i in 600:  # Crabs that have grown swap shells first, and nothing opens meanwhile.
			await process_frame
			if i > 60 and not main.crabs.busy() and main.hud.toast_text() == "":
				break
	if main.postcards.is_open():
		main.postcards.close()
	if is_instance_valid(main.hud._reading):
		main.hud._reading.queue_free()
	main.stages.close()
	main.tunes.close()
	main.hands.cancel()
	main.build.close()
	if main.furniture.sets.craft.making != null or main.furniture.sets.craft.cleaning != null or main.furniture.sets.craft.picking != null:
		main.furniture.sets.craft._leave_bench()
	if main.furniture.sets.craft.flowers.page != null:
		main.furniture.sets.craft.flowers.leave()
	if main.furniture.sets.yard.page != null:
		main.furniture.sets.yard._close()
	main.crabs.close_book()
	main.hud.cloth.open = false
	main.hud.close()
	main.travel.leave()
	_as_on_a_phone()
	for i in 20:
		await process_frame
	for i in 3000:  # Two crabs may be swapping shells just now, and nothing opens until they are done.
		if not main.crabs.busy():
			break
		await process_frame
	main.hud.hush()
	(PAGES[page] as Callable).call()


# --- What can be told without looking ----------------------------------------------------------------------------------


## Whether it lies in a row that slides sideways, where the rest is meant to be past the edge.
func _slides_sideways(c: Control) -> bool:
	var up := c.get_parent()
	while up is Control:
		if up is ScrollContainer and up.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and up.get_global_rect().end.x <= root.get_viewport().get_visible_rect().size.x + 1.0:
			return true
		up = up.get_parent()
	return false


## A count at the end of a row that begins with the name of what is counted says of what.
func _is_named(count: Label) -> bool:
	return count.get_parent() is HBoxContainer and count.get_parent().get_children().slice(0, count.get_index()).any(func(c: Node) -> bool: return c is Label and c.text != "")


## Words that don't fit, lie over each other or are too small, and buttons that are hard to reach. What is drawn by hand
## has no words to ask about, so the pictures still have to be looked at.
func look_at(top: Node) -> PackedStringArray:
	var out := PackedStringArray()
	var room := root.get_viewport().get_visible_rect().size
	var clear: Vector2 = main.hud._safe
	var words: Array[Control] = []
	var page: Control = main.crabs.book if is_instance_valid(main.crabs.book) else (main.hud._reading if is_instance_valid(main.hud._reading) else null)
	for c: Control in (page if page and page.is_visible_in_tree() else top).find_children("*", "Control", true, false):  # What a page covers isn't seen.
		if not c.is_visible_in_tree() or _clearness(c) < 0.3:
			continue
		if c == main.hud._fps:  # In test versions only.
			continue
		var text: String = c.text if c is Label or c is Button else (c.placeholder_text if c is LineEdit and c.text == "" else "")
		if text.strip_edges() == "" and not (c is Button):
			continue
		var box := c.get_global_rect()
		var seen := _window(c)
		if not box.intersects(seen):
			continue
		var name_ := '"%s"' % text.left(40).replace("\n", " ")
		var scrolls := seen.size.y < room.y - 1.0
		if (box.position.x < -1.0 or box.end.x > room.x + 1.0) and not _slides_sideways(c):
			out.append("%s runs off the side" % name_)
		if not scrolls and (box.position.y < clear.x - 1.0 and c is Button or box.position.y < clear.x - 8.0):
			out.append("%s is under the notch (%d)" % [name_, box.position.y])
		if not scrolls and box.end.y > room.y - (clear.y if c is Button else clear.y * 0.5) + 1.0:
			out.append("%s is under the home bar (%d of %d)" % [name_, box.end.y, room.y])
		if text == "":
			continue
		var size := c.get_theme_font_size("font_size")
		if size < SMALLEST:
			out.append("%s has letters of %d" % [name_, size])
		if c is Label:
			if c.autowrap_mode == TextServer.AUTOWRAP_OFF and c.get_theme_font("font").get_string_size(text, 0, -1, size).x > box.size.x / c.scale.x + 2.0 and (c.clip_text or c.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING):
				out.append("%s is cut off" % name_)
			elif c.get_visible_line_count() < c.get_line_count():
				out.append("%s shows %d of %d lines" % [name_, c.get_visible_line_count(), c.get_line_count()])
		elif c is Button:
			if not c.has_meta("drawn") and c.autowrap_mode == TextServer.AUTOWRAP_OFF and c.get_theme_font("font").get_string_size(text, 0, -1, size).x > c.size.x + 2.0:  # By its own measure: a whole page may be drawn smaller.
				out.append("%s is wider than its button" % name_)
			if box.size.y < FINGER - 0.1:
				out.append("%s is only %d high" % [name_, box.size.y])
		elif c.get_theme_font("font").get_string_size(text, 0, -1, size).x > c.size.x - 12.0:
			out.append("%s is wider than its field" % name_)
		if not c is LineEdit:
			words.append(c)
	var said := {}
	for c in words:
		if c is Label:
			said[c.text] = int(said.get(c.text, 0)) + 1
			if _bare.search(c.text) and not _is_named(c):
				out.append("\"%s\" doesn't say of what" % c.text)
	for text: String in said:
		if said[text] > 2 and text.contains(" ") and not TRUE_OF_EACH.any(func(start: String) -> bool: return text.begins_with(start)):
			out.append('"%s" is on the page %d times' % [text.left(40), said[text]])
	for i in words.size():
		for j in range(i + 1, words.size()):
			var a := words[i]
			var b := words[j]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var both := _inked(a).intersection(_window(a)).intersection(_inked(b).intersection(_window(b)))
			if both.size.x > 3.0 and both.size.y > 5.0:
				out.append('"%s" lies over "%s"' % [a.text.left(30), b.text.left(30)])
	return out


## The same ways out everywhere: a page over the whole world ends with Close on the right,
## at the same height on each, and with Back on the left if it was opened from another. Neither is in what scrolls.
func ways_out(page: String) -> PackedStringArray:
	var out := PackedStringArray()
	var top: Control = main.crabs.book if is_instance_valid(main.crabs.book) else main.hud._reading if is_instance_valid(main.hud._reading) else null
	if top == null or not top.is_visible_in_tree():
		if main.hud._sheet and main.hud._sheet.has_meta("tray") and not main.hud._outside.is_valid() and (_named(main.hud._sheet, "Back") or _named(main.hud._sheet, "Close")):
			out.append("has a way out, and neither the world nor the round button closes it")
		return out
	var room := root.get_viewport().get_visible_rect().size
	var close := _named(top, "Close")
	var back := _named(top, "Back")
	if back == null:
		back = _named(top, "Keep it")
	if close == null:
		out.append("has no Close")
	elif close.get_global_rect().position.x < room.x * 0.5 - 1.0 or absf(close.get_global_rect().end.y - (room.y - main.hud._safe.y - 6.0)) > 2.0 and not (top is HopePage and not main.hud.note.low):  # The list of quests ends where its shade does.
		out.append("has Close somewhere else than the other pages: %s" % close.get_global_rect())
	if back == null and (page.get_slice("_", page.count("_")) in DEEPER or top is Credits):
		out.append("has no Back")
	elif back and close and (back.get_global_rect().end.x > room.x * 0.5 + 1.0 or absf(back.get_global_rect().end.y - close.get_global_rect().end.y) > 1.0):
		out.append("has Back somewhere else than the other pages: %s" % back.get_global_rect())
	return out


## What a button with these words on it does, on a page or a tray: Close leaves nothing open, and Back leaves something open.
func does_as_it_says(text: String) -> bool:
	var b := _named(main.hud._root, text)
	if b == null:
		return true
	b.pressed.emit()
	for i in 12:
		await process_frame
	for i in 1200:  # An old home melts into the one there is now.
		if text == "Back" or not is_instance_valid(main.crabs.book):
			break
		await process_frame
	return (main.hud.is_open() or main.hud.cloth.open or is_instance_valid(main.crabs.book)) == (text == "Back")  # Back may be to the satchel.


func _named(top: Node, text: String) -> Button:
	for b: Button in top.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree() and not b.is_queued_for_deletion() and _window(b).encloses(b.get_global_rect().grow(-1.0)) and not b.disabled:
			return b
	return null


## Where its letters are, which is less than the room it has.
func _inked(c: Control) -> Rect2:
	var box := c.get_global_rect()
	var size := c.get_theme_font_size("font_size")
	var font := c.get_theme_font("font")
	var wide: float = minf(font.get_string_size(c.text, 0, -1, size).x, box.size.x)
	var high := font.get_height(size) * 0.8
	if c is Label:
		high = c.get_line_count() * c.get_line_height() - font.get_height(size) * 0.2
		if c.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
			box.size.x = wide
		elif c.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			box = Rect2(box.end.x - wide, box.position.y, wide, box.size.y)
		if c.vertical_alignment == VERTICAL_ALIGNMENT_TOP:
			return Rect2(box.position, Vector2(box.size.x, minf(high, box.size.y)))
		if c.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
			return Rect2(box.position.x, box.end.y - high, box.size.x, high)
	return Rect2(box.get_center() - Vector2(minf(wide, box.size.x), high) * 0.5, Vector2(minf(wide, box.size.x), high))


func _clearness(c: CanvasItem) -> float:
	var out := c.self_modulate.a
	var at: Node = c
	while at is CanvasItem:
		out *= at.modulate.a
		at = at.get_parent()
	return out


## The part of the screen it can be seen in: a list that slides shows only some of itself.
func _window(c: Control) -> Rect2:
	var out := Rect2(Vector2.ZERO, root.get_viewport().get_visible_rect().size)
	var at := c.get_parent()
	while at is Control:
		if at is ScrollContainer or at.clip_contents:
			out = out.intersection(at.get_global_rect())
		at = at.get_parent()
	return out


## One the crab wears, and others in the basket.
func _some_scarves() -> void:
	var kept: Dictionary = main.pastimes.named("knitting").kept()
	kept.merge({"runs": [["sea_daisy", 30], ["moonflower", 60]], "id": 1, "goal": 140, "on": true, "wears": 1, "shown": true,
		"more": [{"id": 2, "runs": [["beach_glory", 200], ["sea_daisy", 60]], "goal": 260, "done": true}, {"id": 3, "runs": [["ginger", 55]], "goal": 55, "done": true}]}, true)
