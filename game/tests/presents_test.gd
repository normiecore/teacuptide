extends SceneTree
## What can go into a present, what comes out of it, and that nothing is lost or doubled on the way.
##   godot --headless --path game -s res://tests/presents_test.gd

const Homes := preload("res://tests/homes.gd")
const NOW := 1798000000.0
## Things that can't be made with materials alone, or are found, and that a home can have again or has plenty of. Anything new
## of that sort belongs here, or in "once" in data/friends.json if there is only ever one of it.
const AGAIN := ["doorstep_shell", "parcel", "shell_smooth", "shell_ridged", "sandcastle", "driftwood_arch", "lantern_string", "feast_table", "small_sandcastle", "small_driftwood_arch", "small_lantern_string", "small_feast_table",
	"patchwork", "patchwork_cushion", "site_hut", "site_cottage", "site_bread_oven", "site_cabinet", "site_storehouse", "site_saw_bench", "site_kiln", "site_rope_walk", "site_water_wheel", "site_large_glasshouse", "site_bath_house", "site_sail_boat", "clay_pot", "clay_vase", "clay_bowl", "clay_plate", "clay_nest", "clay_cup", "clay_jug", "clay_jar", "clay_teapot", "clay_tile", "clay_great_jar", "clay_fountain", "painting", "woven_rug", "boards", "grass_seed", "ground_boards", "ground_sand",
	"ground_stone", "ground_moss", "ground_soil", "ground_water", "lawn", "bed_roll", "feeder", "channel_driftwood", "channel_clay", "channel_copper", "reed_nest", "bark_hollow", "sandstone_bank", "wax_lamp", "copper_bell", "glasshouse", "soap", "washed_bottle", "washed_jar", "washed_tin", "bouquet", "loose_pile", "paper_lantern", "picnic_hamper"]

var content := Content.new()
var fails := 0


func check(good: bool, what: String) -> void:
	if not good:
		fails += 1
		printerr("FAILED: " + what)


func _init() -> void:
	only_once()
	everything()
	old_shapes()
	some_of_it()
	too_much()
	what_stays()
	from_elsewhere()
	for_older_games()
	print("Presents test %s" % ("passed" if fails == 0 else "failed"))
	quit(int(fails > 0))


## A home with something of every kind in the satchel.
func full() -> Sim:
	var sim := Sim.new(content, 7)
	sim.resume(Homes.full(content), NOW)
	Kitchen.ensure(sim)
	MakeSpace.ensure(sim)
	var bag: Dictionary = sim.state.bag
	bag.gifts = {"ginger": 4, "pigface": 1}
	bag.seeds = {"taro": 12, "banksia": 2}
	bag.materials = {"driftwood": 57, "stone": 3, "fibre": 0, "glass": 6, "planks": 2}
	bag.potted = [{"id": "taro", "stage": 1, "cared_this_stage": true, "stage_ready_utc": 900.0, "gift_ready_utc": null, "from_place": "green_pool", "planted_utc": NOW - 9000.0},
		{"id": "taro", "stage": int(content.rules.growth_stages), "cared_this_stage": false, "stage_ready_utc": null, "gift_ready_utc": 0.0, "from_place": "long_sand", "planted_utc": NOW - 90000.0}]
	bag.keepsakes = ["k_spoon", "plate:wave:4", "s_teapot"]
	bag.stored_items = [{"id": "rug", "from_place": "long_sand", "skin": "pigface"}, {"id": "rug", "from_place": "long_sand", "skin": "banksia"}, {"id": "bench", "from_place": "long_sand", "skin": null, "fresh": true}, {"id": "bench", "from_place": "long_sand", "skin": null},
		{"id": "small_sandcastle", "from_place": "long_sand", "skin": null, "by": ["n_fern", "n_wren"], "built_utc": NOW - 5000.0},
		{"id": "clay_plate", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("plate", "japan"), "glaze": "white", "ware": "tobikanna"})}]
	sim.state.kitchen.dishes = {"pot_luck": 2}
	return sim


func line(of: Dictionary, n := 0) -> Dictionary:
	var out := {"kind": of.kind, "id": of.id, "many": n if n > 0 else of.have}
	if of.has("key"):
		out.key = of.key
	return out


func bundle(holds: Array) -> Dictionary:
	return {"kind": Presents.BUNDLE, "id": Presents.BUNDLE, "holds": holds}


## All that is in the satchel, whatever order it lies in.
func bag_of(sim: Sim) -> String:
	var bag: Dictionary = sim.state.bag
	var out := []
	for pocket: String in ["gifts", "seeds", "materials"]:
		for id: String in bag[pocket]:
			if int(bag[pocket][id]) > 0:
				out.append("%s %s %d" % [pocket, id, int(bag[pocket][id])])
	for id: String in sim.state.kitchen.dishes:
		out.append("dish %s %d" % [id, int(sim.state.kitchen.dishes[id])])
	for each: Variant in bag.stored_items + bag.potted + bag.keepsakes:
		out.append(JSON.stringify(each, "", true))
	out.sort()
	return "\n".join(out)


func home(items := 0) -> Sim:
	var sim := Sim.new(content, 9)
	sim.start_new(NOW)
	Kitchen.ensure(sim)
	MakeSpace.ensure(sim)
	sim.state.bag.stored_items = []
	return sim


func arrives(gift: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(gift))


func only_once() -> void:
	var once: Array = Friends._data.once
	for id: String in once:
		check(content.objects.has(id) and id not in AGAIN, id + " is there once")
	for id: String in content.objects:
		var o: Dictionary = content.objects[id]
		if (o.get("found", false) or o.get("cost", {}).is_empty()) and Hanging.of(id) == id:
			check(id in once or id in AGAIN or Sizes.kind(id) != id, id + " is either the only one or can be had again. Say which, in data/friends.json or here.")


## Whatever can be given leaves once, comes back as it was, and arrives as it was.
func everything() -> void:
	var sim := full()
	var before := bag_of(sim)
	var all := Presents.in_satchel(sim).filter(func(l: Dictionary) -> bool: return l.why == "")
	for kind: String in Presents.KINDS:
		check(all.any(func(l: Dictionary) -> bool: return l.kind == kind), "a %s can be given" % kind)
	check(bag_of(sim) == before, "looking changes nothing")
	for of: Dictionary in all:
		check(Presents.held(sim, line(of)) == of.have, "%s %s: %d" % [of.kind, of.id, Presents.held(sim, line(of))])
		var sent := Friends.send_off(sim, line(of))
		check(not sent.is_empty() and Presents.held(sim, line(of, 1)) == 0, "%s %s has left the satchel" % [of.kind, of.id])
		check(Presents.can_be_given(content, arrives(sent.gift)), "%s is a present" % [sent.gift])
		Friends.settle(sim, sent, false)
		check(bag_of(sim) == before and not sim.state.friends.has("on_way"), "%s %s is back as it was" % [of.kind, of.id])
	# As many as fit, all together, by way of a save on each side.
	var lines := []
	for of: Dictionary in all:
		if Presents.fits(Presents.preview(sim, lines + [line(of)])):
			lines.append(line(of))
	check(lines.size() > 8, "%d things fit into one present" % lines.size())
	check(bag_of(sim) == before, "trying what fits changes nothing")
	var sent := Friends.send_off(sim, bundle(lines))
	check(sent.gift == Presents.preview(full(), lines), "it is what was shown")
	var closed := Sim.new(content, 7)
	closed.resume(SaveFile.decode(SaveFile.encode(sim.state)), NOW + 5.0)
	Friends.bring_all_back(closed)
	check(closed.state.bag.stored_items.size() == full().state.bag.stored_items.size() and Presents.held(closed, {"kind": "material", "id": "driftwood"}) == 57 and Presents.held(closed, {"kind": "potted", "id": "taro"}) == 2 \
			and "k_spoon" in closed.state.bag.keepsakes and int(closed.state.kitchen.dishes.pot_luck) == 2, "closing the game on the way loses nothing")
	Friends.settle(sim, sent, true)
	var there := home()
	var had := bag_of(there)
	var parcel := Friends.leave_parcel(there, arrives(sent.gift), Vector2i(3, 3), "n_fern", NOW)
	check(not parcel.is_empty() and bag_of(there) == had, "it waits to be opened")
	there.resume(SaveFile.decode(SaveFile.encode(there.state)), NOW + 5.0)
	parcel = there.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL)[0]
	Friends.open_parcel(there, parcel)
	var got := {}
	for of: Dictionary in Presents.in_satchel(there):
		got["%s %s" % [of.kind, of.id]] = int(got.get("%s %s" % [of.kind, of.id], 0)) + int(of.have)
	for of: Dictionary in lines:
		check(int(got.get("%s %s" % [of.kind, of.id], 0)) >= int(of.many), "%s %s arrived" % [of.kind, of.id])
	var old: Dictionary = there.state.bag.potted.filter(func(p: Dictionary) -> bool: return int(p.stage) == 1)[0]
	check(old.cared_this_stage and int(old.stage_ready_utc) == 900 and old.from_place == "green_pool", "a plant is as far along as it was: %s" % [old])
	check(there.next_stored("small_sandcastle").by == ["n_fern", "n_wren"], "who built it is still known")
	check(there.set_down("taro", Vector2i(2, 2), NOW) if there.has_method("set_down") else not MakeSpace.potted(there, "taro") == 0, "and it can be planted")


## One single thing is sent as it always was.
func old_shapes() -> void:
	var sim := full()
	for gift: Dictionary in [{"kind": "gift", "id": "ginger"}, {"kind": "dish", "id": "pot_luck"}, {"kind": "seed", "id": "taro"}, {"kind": "stored", "id": "bench"}]:
		var sent := Friends.send_off(sim, bundle([gift]))
		check(sent.gift == gift, "%s" % [sent.gift])
	check(Presents.is_bundle(Friends.send_off(sim, {"kind": "seed", "id": "taro", "many": 3}).gift), "three of something isn't, because an older game would give one")


func some_of_it() -> void:
	var sim := home()
	var gift := bundle([{"kind": "material", "id": "glass", "many": 6}, {"kind": "stored", "id": "bench"}, {"kind": "seed", "id": "taro", "many": 2}])
	var parcel := Friends.leave_parcel(sim, gift, Vector2i(3, 3), "n_fern", NOW)
	check(Presents.take_out(sim, parcel, []).is_empty() and Presents.lines(parcel.gift).size() == 3, "taking nothing leaves it all")
	check(Presents.take_out(sim, parcel, [0, 2]).size() == 2 and int(sim.state.bag.materials.glass) == 6 and int(sim.state.bag.seeds.taro) == 2 and sim.stored_count("bench") == 0, "only what was ticked is taken")
	check(parcel in sim.state.home.items and parcel.gift == {"kind": "stored", "id": "bench"}, "the rest stays in the parcel: %s" % [parcel.gift])
	check(Presents.take_out(sim, parcel, [0]).size() == 1 and sim.stored_count("bench") == 1 and parcel not in sim.state.home.items, "until it is taken too")
	check(Presents.take_out(sim, parcel, [0]).is_empty() and sim.stored_count("bench") == 1, "once")


func too_much() -> void:
	var sim := full()
	var before := bag_of(sim)
	check(Friends.send_off(sim, {"kind": "gift", "id": "ginger", "many": 5}).is_empty() and bag_of(sim) == before, "no more than there is")
	check(Friends.send_off(sim, bundle([{"kind": "gift", "id": "ginger", "many": 3}, {"kind": "gift", "id": "ginger", "many": 2}])).is_empty() and bag_of(sim) == before, "also in two parts")
	var plates := []
	for i in 40:
		var look := Pottery.tidy({"rings": Pottery.form("plate", "japan"), "glaze": "white", "bands": [[i % 9, "blue"]]})
		sim.state.bag.stored_items.append({"id": "clay_bowl", "from_place": "long_sand", "skin": null, "by": ["n_fern"], "built_utc": NOW - i, "look": look})
	before = bag_of(sim)
	check(Friends.send_off(sim, {"kind": "stored", "id": "clay_bowl", "many": 40}).is_empty() and bag_of(sim) == before and not sim.state.friends.has("on_way"), "forty bowls that all differ are too much for one present, and stay")
	check(Presents.MOST_LETTERS + 300 < Party.LONG, "a host hears a whole present")


func what_stays() -> void:
	var sim := full()
	var bag: Dictionary = sim.state.bag
	bag.stored_items = [{"id": "deep_bell", "from_place": "long_sand", "skin": null}, {"id": "clay_nest", "from_place": "long_sand", "skin": null, "look": {}, "egg": true}, {"id": "clay_nest", "from_place": "long_sand", "skin": null, "look": {}},
		{"id": "painting", "from_place": "long_sand", "skin": null, "look": {"painting": "p1"}}, {"id": "painting", "from_place": "long_sand", "skin": null}, {"id": "hut", "from_place": "long_sand", "skin": null, "room": 1}, {"id": "hut", "from_place": "long_sand", "skin": null}]
	sim.state.rooms = {"1": {"items": [{"id": "stool", "from_place": "long_sand", "skin": null, "uid": 1, "tile": [40, 40], "turn": 0}], "plants": [], "terraces": ["room_hut"], "next_uid": 2, "style": 0}}
	for id: String in ["clay_nest", "painting", "hut"]:
		check(Presents.held(sim, {"kind": "stored", "id": id}) == 1, "one %s can go" % id)
		Friends.settle(sim, Friends.send_off(sim, {"kind": "stored", "id": id}), true)
		check(sim.stored_count(id) == 1 and Friends.send_off(sim, {"kind": "stored", "id": id}).is_empty(), "the other %s stays" % id)
	check(Friends.send_off(sim, {"kind": "stored", "id": "deep_bell"}).is_empty() and Friends.send_off(sim, {"kind": "keepsake", "id": "s_teapot"}).is_empty(), "what there is only one of stays")
	var why := {}
	for of: Dictionary in Presents.in_satchel(sim):
		if of.why != "":
			why[of.id] = of.why
			check(Friends._data.words.has(of.why), of.why + " is said")
	check(why == {"deep_bell": "stays_once", "clay_nest": "stays_egg", "painting": "stays_painting", "hut": "stays_full", "s_teapot": "stays_once"}, "%s" % [why])
	# One left by an older game can be opened all the same.
	var there := home()
	Friends.open_parcel(there, Friends.leave_parcel(there, {"kind": "stored", "id": "deep_bell"}, Vector2i(3, 3), "n_fern", NOW))
	check(there.stored_count("deep_bell") == 1, "a bell that was given before still arrives")


func from_elsewhere() -> void:
	var many := []
	for i in 13:
		many.append({"kind": "seed", "id": "taro"})
	for bad: Variant in [bundle([]), bundle(many), bundle([{"kind": "seed", "id": "taro"}, 4]), bundle([bundle([{"kind": "seed", "id": "taro"}])]), {"kind": "bundle", "id": "bundle", "holds": "x"}, {"kind": "bundle"}, bundle([{"kind": "stored", "id": "parcel"}])]:
		check(not Presents.can_be_given(content, bad) and not Presents.is_too_new(content, bad), "%s is no present" % [bad])
	for new: Dictionary in [bundle([{"kind": "seed", "id": "taro"}, {"kind": "seed", "id": "moonbeam"}]), {"kind": "hat", "id": "straw"}, {"kind": "material", "id": "gold"}]:
		check(not Presents.can_be_given(content, new) and Presents.is_too_new(content, new), "%s is from a newer game" % [new])
	var sim := home()
	for n: Variant in [-5, 1e18, INF, "x", null, 0]:
		var parcel := Friends.leave_parcel(sim, bundle([{"kind": "material", "id": "glass", "many": n}, {"kind": "potted", "id": "taro", "plant": {"stage": n, "stage_ready_utc": n, "gift_ready_utc": n, "from_place": n, "uid": 5, "name": "Rude"}}]), Vector2i(3, 3), "n_fern", NOW)
		check(not "Rude" in JSON.stringify(parcel), "nothing else comes along")
		Friends.open_parcel(sim, parcel)
	check(int(sim.state.bag.materials.glass) <= Presents.MOST_MANY * 2 + 5 and int(sim.state.bag.materials.glass) > 0, "%d pieces of glass" % int(sim.state.bag.materials.glass))
	check(sim.state.bag.potted.all(func(p: Dictionary) -> bool: return int(p.stage) >= 0 and int(p.stage) <= int(content.rules.growth_stages) and p.from_place is String and not p.has("uid")), "plants that can grow")
	check(Mend.home(sim.state.duplicate(true), content, NOW).is_empty(), "and nothing to mend")
	# A parcel whose list was damaged gives what can still be read.
	var hurt := Friends.leave_parcel(sim, bundle([{"kind": "seed", "id": "taro"}, {"kind": "stored", "id": "bench"}]), Vector2i(3, 3), "n_fern", NOW)
	hurt.gift.holds[0] = 7
	check(Presents.take_out(sim, hurt, [0]).size() == 1 and sim.stored_count("bench") == 1 and hurt not in sim.state.home.items, "the bench is still there")


## The builds testers have now know four kinds and no bundles. They must say "too new" and not take one thing out of five.
func for_older_games() -> void:
	var sim := full()
	for of: Dictionary in Presents.in_satchel(sim).filter(func(l: Dictionary) -> bool: return l.why == ""):
		var gift := Presents.preview(sim, [line(of)])
		check(gift.kind not in Presents.FIRST_KINDS or not gift.has("many"), "%s would lose some of it" % [gift])
