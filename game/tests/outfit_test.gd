extends SceneTree
## Clothes on animals and small crabs, without the game around them: whose is what, what is kept in a save and what becomes
## of clothes when somebody leaves, that every kind has its own taste and words for it, and that everything fits on everybody
## as one light mesh.
##   godot --headless --path game -s res://tests/outfit_test.gd

const NOW := 1782000000.0
const MORE := 2600  ## At most this many triangles more than undressed, in a hat and something round the neck.

var content := Content.new()
var fails := 0


func check(name: String, ok: bool) -> void:
	if not ok:
		printerr("FAILED: " + name)
	fails += int(not ok)


func _init() -> void:
	content.give_words(JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json")))
	rules()
	saved()
	tastes()
	named()
	on_animals()
	on_crabs()
	print("Outfit test %s" % ("passed" if fails == 0 else "failed"))
	quit(int(fails > 0))


func begin() -> Sim:
	var sim := Sim.new(content, 7)
	sim.start_new(NOW)
	return sim


func crab(sim: Sim, kind := "biscuit") -> String:
	sim.crabs.data.waiting["long_sand"] = {"kind": kind, "glaze": 0, "from_utc": NOW, "met": false, "shell": "shell_ridged"}
	return "crab:%d" % int(sim.crabs.bring_home("long_sand", NOW).uid)


func rules() -> void:
	var sim := begin()
	var one := crab(sim)
	var other := crab(sim, "moss")
	var hat := int(Wardrobe.find(sim, "straw_hat", NOW).uid)
	var bow := int(Wardrobe.find(sim, "bow", NOW).uid)
	var coat := int(Wardrobe.find(sim, "patchwork_jacket", NOW).uid)
	var many := Wardrobe.items(sim).size()
	check("a hat goes on", Wardrobe.lend_to(sim, hat, one) and Wardrobe.on(sim, one) == {"head": {"id": "straw_hat", "dye": ""}})
	check("only once", not Wardrobe.lend_to(sim, hat, one))
	check("a bow as well", Wardrobe.lend_to(sim, bow, one) and Wardrobe.on(sim, one).size() == 2)
	check("a jacket is cut for a person", not Wardrobe.lend_to(sim, coat, one))
	var cap := int(Wardrobe.find(sim, "night_cap", NOW).uid)
	Wardrobe.lend_to(sim, cap, one)
	check("one hat at a time, and the first is in the basket", Wardrobe.on(sim, one).head.id == "night_cap" and Wardrobe.by_uid(sim, hat).at == "basket" and not Wardrobe.by_uid(sim, hat).has("who"))
	check("it can go from one to another", Wardrobe.lend_to(sim, cap, other) and not Wardrobe.on(sim, one).has("head") and Wardrobe.on(sim, other).head.id == "night_cap")
	check("and to the player", not Wardrobe.wear(sim, cap, NOW) and Wardrobe.worn(sim).head.id == "night_cap" and Wardrobe.on(sim, other).is_empty())
	check("and straight off the player", Wardrobe.lend_to(sim, cap, other) and not Wardrobe.worn(sim).has("head"))
	var line: Dictionary = {"uid": 77, "id": "washing_line"}
	Wardrobe.by_uid(sim, hat).merge({"at": "line", "line_uid": 77, "peg": 1, "hung_utc": NOW}, true)
	check("and off the line", Wardrobe.lend_to(sim, hat, one) and Wardrobe.on_line(sim, line.uid).is_empty() and Wardrobe.by_uid(sim, hat).peg == null)
	check("nothing was lost or doubled", Wardrobe.items(sim).size() == many + 1)
	Wardrobe.arrive_in(sim, other, "neckerchief", "pigface")
	Wardrobe.arrive_in(sim, other, "neckerchief", "pigface")
	check("somebody can come with something of their own, once", Wardrobe.on(sim, other).neck == {"id": "neckerchief", "dye": "pigface"} and Wardrobe.items(sim).size() == many + 2)
	check("a favourite is news once", Wardrobe.found_love(sim, "biscuit") and not Wardrobe.found_love(sim, "biscuit") and Wardrobe.knows_love(sim, "biscuit") and not Wardrobe.knows_love(sim, "moss"))


func saved() -> void:
	var sim := begin()
	var one := crab(sim)
	Wardrobe.lend_to(sim, int(Wardrobe.find(sim, "gumnut_hat", NOW).uid), one)
	Wardrobe.lend_to(sim, int(Wardrobe.find(sim, "bow", NOW).uid), "crablet:pim")
	Wardrobe.by_uid(sim, int(Wardrobe.items(sim)[-1].uid)).finish = "speckled"
	Wardrobe.found_love(sim, "biscuit")
	var again := Sim.new(content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), NOW + 60.0)
	check("clothes are still on after closing the game", Wardrobe.on(again, one).get("head", {}).get("id") == "gumnut_hat" and Wardrobe.knows_love(again, "biscuit"))
	check("somebody this version doesn't know keeps theirs", Wardrobe.on(again, "crablet:pim").neck == {"id": "bow", "dye": "", "finish": "speckled"})
	again.state.crabs.mine.clear()
	Wardrobe.ensure(again, NOW)
	check("whoever is gone leaves them in the basket", Wardrobe.on(again, one).is_empty() and Wardrobe.in_basket(again).any(func(i: Dictionary) -> bool: return i.id == "gumnut_hat"))
	var torn: Dictionary = JSON.parse_string(SaveFile.encode(sim.state))
	for wrong: Variant in [null, 7, [], {}]:
		var state := SaveFile.decode(JSON.stringify(torn))
		state.wardrobe.loved = wrong
		state.wardrobe.items[-1].who = wrong
		Mend.home(state, content, NOW)
		check("a damaged wearer, %s, hands it back" % [wrong], state.wardrobe.items[-1].at == "basket" and state.wardrobe.loved == [])
	var old := Sim.new(content, 7)
	old.resume(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json")), NOW)
	Wardrobe.ensure(old, NOW)
	check("a home from before clothes gets a wardrobe", not Wardrobe.items(old).is_empty() and Wardrobe.on(old, "crab:1").is_empty() and not Wardrobe.knows_love(old, "biscuit"))


func tastes() -> void:
	var sim := begin()
	var all: Array = sim.crabs.kinds.keys() + Outfit.SEATS.keys().filter(func(id: String) -> bool: return not Named.all().has(id))
	var said := {}
	for who: String in all:
		var t := Wardrobe.taste("", who)
		check("%s has a taste" % who, not t.is_empty())
		if t.is_empty():
			continue
		var slots: Array = Outfit.slots(who) if Outfit.SEATS.has(who) and not sim.crabs.kinds.has(who) else Wardrobe.FITS_ANYONE
		check("%s can wear what it loves, %s" % [who, t.loves], Wardrobe.garments().has(t.loves) and Wardrobe.about(t.loves).slot in slots)
		check("%s doesn't also turn it down" % who, t.get("wont") != t.loves and (not t.has("wont") or Wardrobe.garments().has(t.wont)))
		check("%s likes colours there are: %s" % [who, t.colours], t.colours.size() >= 2 and t.colours.all(func(c: String) -> bool: return Wardrobe.dyes().has(c)))
		check("%s has its own words, and a name to put in them" % who, "{name}" in t.say and not said.has(t.say))
		said[t.say] = true
		check("what goes down well with %s" % who, Wardrobe.answer(sim, {"id": t.loves, "dye": null}, "", who) == "loves")
	for id: String in Wardrobe.garments():
		var about := Wardrobe.about(id)
		if about.slot in Wardrobe.FITS_ANYONE and id != "night_cap":
			check("somebody would love %s" % id, all.any(func(who: String) -> bool: return Wardrobe.taste("", who).loves == id) or not about.has("cost"))
	check("somebody by name comes before their kind", Wardrobe.taste("biscuit", "moss") == Wardrobe.taste("", "biscuit"))
	check("nobody known likes everything a little", Wardrobe.answer(sim, {"id": "bow", "dye": "taro"}, "x", "y") == "fine")


## The animals with a name know their own minds.
func named() -> void:
	var sim := begin()
	var goes := func(who: String, id: String, dye: Variant = null) -> String: return Wardrobe.answer(sim, {"id": id, "dye": dye}, "named:" + who, "named:" + who)
	for who: String in Named.all():
		if not Animal.exists(who) and not Outfit.SEATS.has(who):
			continue
		var t := Wardrobe.taste("named:" + who, "")
		check("%s has an opinion about clothes" % who, not t.is_empty())
		if t.get("bare", false):
			check("nothing suits %s, and there are words for it" % who, "{name}" in t.no and goes.call(who, "bow") == "wont" and goes.call(who, "straw_hat", "coconut") == "wont")
			continue
		check("%s can wear what they love" % who, Wardrobe.about(t.loves).slot in Outfit.slots(who) and "{name}" in t.say and t.colours.all(func(c: String) -> bool: return Wardrobe.dyes().has(c)))
		check("%s has words for a place that is taken" % who, Wardrobe.FITS_ANYONE.all(func(s: String) -> bool: return s in Outfit.slots(who)) or t.has("own"))
	check("Norris won't be seen in red", goes.call("norris", "woolly_hat") == "wont" and goes.call("norris", "woolly_hat", "ginger") == "wont")
	check("but loves it in grey", goes.call("norris", "woolly_hat", "silver_grass") == "loves" and Wardrobe.likes_dye("silver_grass", "named:norris", "") and not Wardrobe.likes_dye("ginger", "named:norris", ""))
	check("Sid wants nothing from you", goes.call("sid", "scarf") == "wont")
	Named.of(sim).sid = Named.NEW.duplicate(true)
	Named.of(sim).sid.told.back = NOW
	check("until he has given things back", goes.call("sid", "scarf") == "loves" and goes.call("sid", "woolly_hat") == "fine" and goes.call("sid", "paper_hat") == "wont")
	Wardrobe.lend_to(sim, int(Wardrobe.find(sim, "scarf", NOW).uid), "named:sid")
	Wardrobe.lend_to(sim, int(Wardrobe.find(sim, "woolly_hat", NOW).uid), "named:sid")
	check("and then one thing at a time", Wardrobe.on(sim, "named:sid").keys() == ["head"])
	Wardrobe.ensure(sim, NOW)
	check("which he keeps", Wardrobe.on(sim, "named:sid").head.id == "woolly_hat")


func garments(slot: String) -> Array:
	return Wardrobe.garments().keys().filter(func(id: String) -> bool: return Wardrobe.about(id).slot == slot)


func triangles(mesh: Mesh) -> int:
	return RenderingServer.mesh_surface_get_arrays(mesh.get_rid(), 0)[Mesh.ARRAY_INDEX].size() / 3


## The dearest hat and the dearest thing for the neck, which are not always the same ones.
func dearest(slot: String) -> String:
	var ids := garments(slot)
	var cost := func(id: String) -> int:
		return Outfit.parts(Outfit.SEATS.quokka, {slot: {"id": id, "dye": ""}}).reduce(func(sum: int, p: Array) -> int: return sum + triangles(p[0]), 0)
	ids.sort_custom(func(a: String, b: String) -> bool: return cost.call(a) > cost.call(b))
	return ids[0]


func on_animals() -> void:
	var look := Look.new()
	var most := {"head": {"id": dearest("head"), "dye": ""}, "neck": {"id": dearest("neck"), "dye": ""}}
	for id: String in Outfit.SEATS:
		var four := Residents.LINE.find(id)
		var a := Animal.make(look, id, 0) if four < 0 else Animal.make(look, "crablet", four + 1)
		check("%s is known when they are seen" % id, Outfit.who(a) == id)
		var bare := a.mesh
		for slot: String in Outfit.slots(id):
			for what: String in garments(slot):
				Outfit.put_on(a, {slot: {"id": what, "dye": ""}})
				var box := a.mesh.get_aabb()
				check("%s fits %s as one mesh" % [what, id], a.mesh != bare and a.mesh.get_surface_count() == 1 and box.size.length() < bare.get_aabb().size.length() * 1.8)
		Outfit.put_on(a, most)
		var more := triangles(a.mesh) - triangles(bare)
		check("%s in %s and %s is %d triangles more" % [id, most.head.id, most.neck.id, more], more > 0 and more < MORE)
		Outfit.put_on(a, {})
		check("%s is itself again" % id, a.mesh == bare)
		a.free()
	look.free()


func on_crabs() -> void:
	for age: String in ["little", "grown", "grand"]:
		for slot: String in Wardrobe.FITS_ANYONE:
			for what: String in garments(slot):
				var mesh := SmallCrabModels.get_mesh("biscuit", age, "", 0, "all", Color.PINK, [], {slot: {"id": what, "dye": ""}})
				check("%s on a %s crab is one mesh, above the ground" % [what, age], mesh.get_surface_count() == 1 and mesh.get_aabb().position.y > -0.03)
