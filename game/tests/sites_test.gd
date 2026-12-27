extends SceneTree
## Large things begun before there is enough for them: staked out, filled a little at a time, finished or taken down.

var content := Content.new()
var fails := 0


func check(name: String, ok: bool) -> void:
	print(("  ok  " if ok else "  FAIL  ") + name)
	fails += int(not ok)


func _init() -> void:
	var t0 := 1782000000.0
	var sim := Sim.new(content, 7)
	sim.start_new(t0)
	check("not on the first morning with nothing done", sim.things_placed() >= 6 or not Sites.can_begin(sim, "site_hut"))
	for i in 6:
		sim.state.home.items.append({"uid": sim._uid(), "id": "lantern", "tile": [i, 5], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": t0, "placed_at": "long_sand", "memory": null})
	check("later, a hut can be begun with nothing", Sites.can_begin(sim, "site_hut") and sim.make("site_hut"))
	check("but only one large thing at a time", not Sites.can_begin(sim, "site_cottage"))
	check("nobody is told to make one", not sim.can_make("site_hut"))
	sim.unmake("site_hut")
	check("putting it back unplaced leaves nothing behind", sim.stored_count("site_hut") == 0)
	sim.state.home.terraces.append("terrace_2")
	sim.make("site_hut")
	var before := sim.things_placed()
	var site := {}
	for y in range(-4, 6):
		for x in 6:
			if site.is_empty():
				site = sim.place_stored("site_hut", Vector2i(x, y), 0, t0 + 10)
	check("it can be staked out", not site.is_empty() and Sites.standing(sim) == site)
	check("and isn't counted as made, or as a thing", sim.things_placed() == before and not Deeds.met(sim, [{"made": "hut"}]) and not sim.state.events.any(func(e: Dictionary) -> bool: return "site" in str(e.id)))
	check("nothing goes in from an empty satchel", Sites.put_in(sim, site, t0 + 20).is_empty() and Sites.is_site(site.id))
	sim.state.bag.materials = {"driftwood": 5, "stone": 1, "fibre": 9}
	var went := Sites.put_in(sim, site, t0 + 30)
	check("only what it wants goes in", went == {"driftwood": 5, "stone": 1, "fibre": 6} and int(sim.state.bag.materials.fibre) == 3)
	check("and it says what is left", Sites.wants(sim, site) == {"driftwood": 7, "stone": 5})
	var home := Home.new()
	home.sim = sim
	check("and it is drawn again with what went in", home._what_is_on({"uid": 99, "id": "site_hut", "tile": [0, 0], "turn": 0, "given": {}}) != home._what_is_on({"uid": 99, "id": "site_hut", "tile": [0, 0], "turn": 0, "given": went}))
	home.free()
	var again := Sim.new(content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), t0 + 60)
	check("a save keeps it", Sites.wants(again, Sites.standing(again)) == {"driftwood": 7, "stone": 5})
	again.put_away(Sites.standing(again))
	check("taking it down gives everything back", int(again.state.bag.materials.driftwood) == 5 and int(again.state.bag.materials.stone) == 1 and int(again.state.bag.materials.fibre) == 9 and again.stored_count("site_hut") == 0)
	var seen := Friends.tidy_thing(site, content)
	check("a friend sees how far it has got", seen.id == "site_hut" and seen.given == {"driftwood": 5, "stone": 1, "fibre": 6})
	sim.state.bag.materials = {"driftwood": 7, "stone": 9, "fibre": 0}
	Sites.put_in(sim, site, t0 + 90 * Sim.DAY)
	check("with the last of it, it is a hut", site.id == "hut" and not site.has("given") and Sites.standing(sim).is_empty())
	check("made on the day it was finished", Deeds.when(sim, [{"made": "hut"}]) == t0 + 90 * Sim.DAY and int(sim.state.bag.materials.stone) == 4)
	check("then another can be begun", Sites.can_begin(sim, "site_cottage"))
	print("%s" % ("all good" if fails == 0 else "%d failed" % fails))
	quit(int(fails > 0))
