extends "res://tests/places.gd"
## A picture of every panel, with the notch and the home bar of an iPhone: panels_satchel, panels_make, panels_guide,
## panels_settings, panels_saved, panels_more, panels_build, panels_walls, panels_undo, panels_dress, panels_choice, panels_name, panels_card, panels_mind, panels_book, panels_home.
## Run through scripts/places.py. "_left" is for the left hand. A "_night" at the end is for the light, as in shot.gd.


func _set_up(main: Node, shot: String) -> void:
	var parts := shot.split("_")
	if parts[0] != "panels":
		await super(main, shot)
		return
	await super(main, "home_night" if "night" in parts else "home_day")
	half_way(main)
	main.home.refresh()
	main.hud.notch = Vector2(62, 34)
	main.hud._layout()
	var sim: Sim = main.sim
	sim.state.bag.materials = {"driftwood": 9, "stone": 11, "fibre": 9}
	sim.state.bag.seeds = {"sea_spinach": 2, "grass_tree": 1, "taro": 1, "moonflower": 3, "banana": 1}
	sim.state.bag.gifts = {"pigface": 3, "sea_spinach": 2}
	sim.state.tides.last_utc[Tides.all().keys()[0]] = main.clock.now()
	for step: String in ["ground_drawn", "met_crab"]:
		sim.mark_seen(step)
	await create_timer(1.5).timeout
	main.hud.hush()
	if "left" in parts:
		main.hud.left_hand = true
		main.hud._layout()
	match parts[1]:
		"satchel": main.satchel.open()
		"bag":  # panels_bag_few_day, half or full, with _up for all the rows, _part for three, and a kind of thing (core/shelves.gd) if only that is wanted.
			_pack(sim, {"few": 2, "half": 9}.get(parts[2], 99), parts[2] != "few")
			if "large" in parts:
				main._keep_option("text", 1.45)
				main.apply_wishes()
			main.satchel._counted = Recent.count(sim)
			main.satchel.open()
			for each: Array in Shelves.ORDER + [[Shelves.RECENT]]:
				if each[0] in parts:
					main.satchel.show_shelf(each[0])
			if "up" in parts:
				main.hud.cloth.pull_up(true)
			if "part" in parts:  # Left at three rows.
				main.hud.cloth.begin(3)
			await create_timer(1.5).timeout
			if "chosen" in parts:
				main.satchel._choose(main.hud.cloth.things[1], 1)
		"make": main.satchel.open("making")
		"chosen", "short", "cook":  # The button that does what comes next.
			if "large" in parts:
				main._keep_option("text", 1.6)
				main.apply_wishes()
			if parts[1] == "cook":
				main.satchel.open("cooking")
				main.cooking.pot.assign(["taro", "sea_spinach"])
			else:
				if parts[1] == "short":
					sim.state.bag.materials = {"driftwood": 1, "stone": 0, "fibre": 0}
				main.satchel.open("making" if parts[1] == "short" else "")
			main.satchel.fill()
			await create_timer(0.6).timeout
			if parts[1] != "cook":
				main.satchel._choose(main.hud.cloth.things[0], 0)
		"wheel", "bench":
			var id: String = {"wheel": "potters_wheel", "bench": "workbench"}[parts[1]]
			var there := {}
			sim.state.home.items = []
			sim.state.bag.stored_items = [{"id": id, "from_place": "long_sand", "skin": null}]
			sim.state.bag.materials = {"driftwood": 1, "stone": 6, "fibre": 6}
			for t: Vector2i in sim.tiles_for(id, "terrace_1") if there.is_empty() else []:
				there = sim.place_stored(id, t, 0, main.clock.now()) if there.is_empty() else there
			main.home.refresh()
			await create_timer(0.5).timeout
			main.furniture.sets.craft._begin(int(there.uid)) if parts[1] == "wheel" else main.furniture.sets.craft._to_bench(int(there.uid))
			await create_timer(2.0).timeout
		"sew": main.satchel.open("sewing")
		"sewing":  # With something to be sewn chosen.
			sim.state.bag.materials.fibre = 4
			main.satchel.open("sewing")
			await create_timer(0.6).timeout
			main.satchel._choose(main.hud.cloth.things[0], 0)
		"dress":
			sim.crabs.data.waiting["long_sand"] = {"kind": "pebble", "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": "shell_ridged"}
			sim.crabs.bring_home("long_sand", main.clock.now())
			main.crabs._show_home()
			await create_timer(2.0).timeout
			main.dressing.dress_up(CrabPlay.key(main.crabs.at_home.pals[0].c))
		"guide": main.nipper.touched_line()
		"settings", "saved":  # As on an iPhone, where homes can go to iCloud and the phone can shake.
			main.backup.apple = Node.new()
			main.feel.here = true
			Friends.switched_on = "alone" not in parts
			if parts[1] == "saved":
				main.backup.on = true
				main.backup.last_kept = int(main.clock.now()) - 600
			if "large" in parts:
				main._keep_option("text", 1.6)
				main.apply_wishes()
			main.open_settings()
		"volume":
			if "large" in parts:
				main._keep_option("text", 1.6)
				main.apply_wishes()
			main._on_volume("Nature", 0.6)
			main._on_volume("Music", 0.0 if "quiet" in parts else 0.85)
			main.open_volume()
		"more":
			main.open_settings()
			for b: Button in main.hud._sheet.find_children("*", "Button", true, false):
				if b.text == "More":
					b.pressed.emit()
					break
		"testing": main.open_testing()
		"build", "walls":
			main.build.open()
			if parts[1] == "walls":
				main.build.show_tab(1)
		"undo":
			main.build.open()
			main.build.show_tab(1)
			var before := BuildUndo.look(sim)
			var stroke := Groundwork.Stroke.new(sim, "wall_timber+shingle", main.clock.now())
			for y in range(-2, 8):
				for x in range(-2, 10):
					if stroke.tiles.size() < 2:
						stroke.add(Vector2i(x, y))
			stroke.finish(sim, main.clock.now())
			main.build.undo.keep(sim, before)
			main.home.refresh()
		"meal":  # panels_meal_day, the bowl on the satchel. DISH and LEFT say which and how much, TOLD what a touch says.
			var dish := OS.get_environment("DISH") if OS.has_environment("DISH") else "shore_stew"
			Kitchen.eaten(sim, main.clock.now(), dish)
			sim.state.kitchen.fed_until_utc -= Kitchen.FED * (1.0 - float(OS.get_environment("LEFT") if OS.has_environment("LEFT") else "1"))
			await create_timer(2.0).timeout
			if "touched" in parts:
				main.cooking.tell()
				if OS.has_environment("TOLD"):
					main.hud.say(OS.get_environment("TOLD"), 30.0, "", true)
				await create_timer(1.0).timeout
		"eat":  # panels_eat_day, a dish chosen in the satchel.
			if "large" in parts:
				main._keep_option("text", 1.6)
				main.apply_wishes()
			sim.mark_seen("ate")
			sim.state.kitchen.dishes = {"shore_stew": 2, "ginger_tea": 1, "berry_cakes": 3}
			main.satchel.open()
			main.satchel.show_shelf("food")
			await create_timer(1.0).timeout
			var at: int = main.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == "dish")
			main.satchel._choose(main.hud.cloth.things[at], at)
			await create_timer(1.0).timeout
		"choice": main.hud.open_choice("Would you like to look round the boathouse?", [["Go in", main.hud.close], ["Not now", main.hud.close]])
		"name": main.ask_name(func() -> void: pass)
		"crab":  # One of the small crabs' own pages.
			sim.crabs.data.waiting["long_sand"] = {"kind": "pebble", "glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": "shell_ridged"}
			sim.crabs.bring_home("long_sand", main.clock.now())
			main.crabs.open_book()
			main.crabs.book.show_crab(int(sim.crabs.mine()[0].uid))
		"taken":  # A postcard with its picture on it.
			main.hud.close()
			main.postcards.open()
			await create_timer(1.0).timeout
			await main.postcards._do("take")
			main.postcards.close()
			main.postcards.show_card(main.postcards.kept, Callable())
			await create_timer(2.0).timeout
		"many", "see":  # Several at once, and a thing looked at before it is made.
			if "large" in parts:
				main._keep_option("text", 1.6)
				main.apply_wishes()
			sim.state.bag.materials = {"driftwood": 40 if parts[1] == "many" else 1, "stone": 20, "fibre": 20}
			main.satchel.open("making", "bench")
			await create_timer(0.6).timeout
			main.satchel._do_more(parts[1])
		"tune", "hums":  # Picking out a tune, or whoever lives here humming it.
			sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return Sim.tile_of(i).x > 3 or Sim.tile_of(i).y > 1)
			sim.state.home.plants = sim.state.home.plants.filter(func(i: Dictionary) -> bool: return Sim.tile_of(i).x > 3 or Sim.tile_of(i).y > 1)
			sim.state.bag.stored_items = [{"id": "marimba", "from_place": "long_sand", "skin": null}, {"id": "flat_stone", "from_place": "long_sand", "skin": null}]
			var marimba := sim.place_stored("marimba", Vector2i(1, 0), 0, main.clock.now())
			sim.place_stored("flat_stone", Vector2i(3, 0), 0, main.clock.now())
			sim.state.creatures["water_dragon"] = {"step": "settled", "since_utc": main.clock.now(), "home_uid": null}
			HomeTune.keep(sim, [2, -1, 4, 5, 4, -1, 1, -1])
			main.home.refresh()
			main.home.show_animals()
			await create_timer(1.0).timeout
			if parts[1] == "tune":
				main.tunes.open(marimba)
			else:
				main.sound.on = true
				main.view.zoom = 0.6
				main.tunes._try_it()
				for n: Dictionary in main.tunes._notes:  # The picture is taken nearly five seconds from now.
					n.at += float(OS.get_environment("AFTER") if OS.has_environment("AFTER") else "0.5")
		"card": main.cards.open("grass_tree")
		"mind": main.hopes.open_page()
		"book": main.crabs.open_book("kinds")


## A satchel with this many different things of each kind in it.
func _pack(sim: Sim, most: int, all: bool) -> void:
	var bag: Dictionary = sim.state.bag
	bag.gifts = {}
	bag.seeds = {}
	bag.stored_items = []
	bag.potted = []
	bag.keepsakes = []
	sim.state.kitchen.dishes = {}
	bag.materials = {"driftwood": 9, "stone": 11, "fibre": 9}
	var plants: Array = sim.content.plants.keys()
	for id: String in plants.slice(0, mini(most, 14)):
		bag.seeds[id] = 1 + bag.seeds.size() % 3
	if all:
		for id: String in plants.filter(func(p: String) -> bool: return sim.content.plants[p].has("gift")).slice(0, mini(most, 14)):
			bag.gifts[id] = 1 + bag.gifts.size() % 4
		for id: String in Kitchen.dishes().keys().slice(0, most / 2 if most < 20 else 16):
			sim.state.kitchen.dishes[id] = 1 + sim.state.kitchen.dishes.size() % 3
		for id: String in ["stool", "lantern", "rug", "bench", "path", "washing_line", "table", "clay_pot", "shelf", "windmill", "hammock", "cabinet", "birdbath", "beehive", "stone_wall", "fire_ring", "arch", "well"].filter(func(o: String) -> bool: return sim.content.objects.has(o)).slice(0, most / 2 if most < 20 else 18):
			bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
		bag.keepsakes = Satchel.KEPT.keys().slice(0, most / 4 if most < 20 else 14)
		if most > 20:
			bag.materials = {"driftwood": 64, "stone": 41, "fibre": 38, "shells": 22, "clay": 17, "glass": 9, "copper": 6, "reeds": 14, "wax": 5, "sandstone": 12, "bark": 8, "planks": 11, "bricks": 7}
			for id: String in plants.slice(0, 5):
				bag.potted.append({"id": id, "stage": 2, "cared_this_stage": false, "stage_ready_utc": 100.0, "gift_ready_utc": null, "from_place": "long_sand", "planted_utc": 0.0})
	for id: String in bag.gifts.keys().slice(0, 3) + bag.seeds.keys().slice(1, 3):
		Recent.note(sim, "gift" if bag.gifts.has(id) else "seed", id)
	for id: String in sim.state.kitchen.dishes.keys().slice(0, 2):
		Recent.note(sim, "dish", id)
