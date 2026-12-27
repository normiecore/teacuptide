extends SceneTree
## Cups that turn up for days that mattered, the dresser they stand on, and looking back at home as it was.

var content := Content.new()
var fails := 0


func check(name: String, ok: bool) -> void:
	print(("  ok  " if ok else "  FAIL  ") + name)
	fails += int(not ok)


func home(began: float) -> Sim:
	var sim := Sim.new(content, 7)
	sim.start_new(began)
	return sim


## A new visit `days` after the home was begun.
func visit(sim: Sim, days: float) -> float:
	var now: float = sim.state.created_utc + days * Sim.DAY
	sim.resume(sim.state, now)
	return now


func put(sim: Sim, id: String, tile: Vector2i, now: float) -> void:
	sim.state.home.items.append({"uid": sim._uid(), "id": id, "tile": [tile.x, tile.y], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": now, "placed_at": "long_sand", "memory": null})


func _init() -> void:
	var t0 := 1782000000.0
	for id: String in Cups.all():
		var c: Dictionary = Cups.all()[id]
		check("%s: its day can be read, and it has a picture and words" % id, c.has("from") or Deeds.fault(content, c.after) == "" and c.paint != "" and c.says != "" and c.name != "")
	check("no cup is about an amount", Cups.all().values().all(func(c: Dictionary) -> bool:
		return c.get("after", []).all(func(w: Dictionary) -> bool: return Deeds.kind_of(w) in ["days"] or Deeds.need(w) == 1 or w.get(Deeds.kind_of(w)) is Array)))

	# A new home.
	var sim := home(t0)
	check("a new home has no cups and a plan of its first day", Cups.of(sim).is_empty() and sim.state.home_snapshots.size() == 1)
	for i in 40:
		sim.tick(t0 + i)
	check("nothing turns up while anyone is watching", Cups.of(sim).is_empty() and sim.stored_count(Cups.DRESSER) == 0)
	visit(sim, 0.8)
	check("the first cup is there on the next visit, with the dresser in the satchel", Cups.of(sim) == ["moved_in"] and sim.stored_count(Cups.DRESSER) == 1)
	check("it is about the day they moved in", sim.state.cups_utc.moved_in == t0)
	visit(sim, 1.6)
	check("nothing else comes when nothing else has happened", Cups.of(sim).size() == 1 and sim.stored_count(Cups.DRESSER) == 1)

	# Two days that matter, close together.
	sim.state.wonders.whale_over = t0 + 1.7 * Sim.DAY
	for i in 40:
		sim.tick(t0 + 1.7 * Sim.DAY + i)
	check("a plan of home is kept with the day", absf(sim.state.home_snapshots[-1].t - t0 - 1.7 * Sim.DAY) < 60.0)
	sim.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	sim._event("terrace", "terrace_3", t0 + 1.8 * Sim.DAY)
	visit(sim, 2.5)
	check("the earlier day comes first, on the very next visit", Cups.of(sim) == ["moved_in", "whale"])
	check("so it isn't late", not Cups.is_late(sim, "whale", t0 + 2.5 * Sim.DAY))
	visit(sim, 2.8)
	check("not two on one day", Cups.of(sim).size() == 2)
	visit(sim, 3.4)
	check("the other is there the day after, with its own date", Cups.of(sim) == ["moved_in", "whale", "garden_top"] and sim.state.cups_utc.garden_top == t0 + 1.8 * Sim.DAY)
	check("one that had to wait longer is known to be late", Cups.is_late(sim, "garden_top", t0 + 4.8 * Sim.DAY))
	check("a new cup is marked until it is picked up", Cups.is_new(sim, "garden_top"))
	Cups.picked_up(sim, "garden_top")
	check("and not after", not Cups.is_new(sim, "garden_top"))

	# Saving.
	var kept: Dictionary = SaveFile.decode(SaveFile.encode(sim.state))
	var again := Sim.new(content, 7)
	again.resume(kept, t0 + 3.45 * Sim.DAY)
	check("cups and plans survive a save", Cups.of(again) == Cups.of(sim) and Then.parts(again.state.home_snapshots[0]).size() == Then.parts(sim.state.home_snapshots[0]).size())

	# Looking back.
	check("a home that has hardly changed isn't offered", not Cups.can_look_back(sim, "moved_in"))
	for i in 10:
		put(sim, "bench" if i % 2 else "lantern", Vector2i(i % 6, 4 + i / 6), t0 + 8 * Sim.DAY)
	check("one that has is", Cups.can_look_back(sim, "moved_in"))
	var before := JSON.stringify(sim.state)
	var then := Then.home_at(sim, Cups.day_shown(sim, "moved_in"))
	check("the first day is put together again", then.state.home.items.size() == Sim.LEFT_BEHIND.size() and then.state.home.plants.size() == 2 and then.state.home.terraces == ["terrace_1"])
	check("and today's home is left alone", JSON.stringify(sim.state) == before)

	# A home from before there were any.
	var old := home(t0)
	for key: String in ["cups_utc", "cups_due_utc", "cups_new", "cup_painted_utc"]:
		old.state.erase(key)
	old.state.home_snapshots = [{"t": t0 + 6 * Sim.DAY, "terraces": ["terrace_1"], "layout": [["bench", 1, 1, 0]]}]
	old.mark_seen("water")
	for e: Array in [["terrace", "terrace_3", 9.0], ["cooked", "greens", 2.0], ["wonder", "whale_over", 12.0], ["grown", "coconut", 5.0], ["tide", "rainbow", 14.0], ["tide", "falling_stars", 21.0]]:
		old._event(e[0], e[1], t0 + e[2] * Sim.DAY)
	old.state.home.terraces = ["terrace_1", "terrace_2", "terrace_3"]
	old.state.wonders.whale_over = t0 + 12 * Sim.DAY
	Tides.of(old).seen_utc.merge({"rainbow": t0 + 14 * Sim.DAY, "falling_stars": t0 + 21 * Sim.DAY})
	var now := visit(old, 30.0)
	var came := Cups.of(old)
	check("an old home finds a few at once, from its first day to its last", came.size() == Cups.AT_ONCE and came[0] == "moved_in" and came[-1] == "stars")
	check("each with the day it happened", old.state.cups_utc.stars == t0 + 21 * Sim.DAY)
	check("the rest are still to come, dated too", old.state.cups_due_utc.size() >= 2 and old.state.cups_due_utc.values().all(func(t: float) -> bool: return t < now))
	check("and its first day is known, though no plan was kept", absf(Then.plan_near(old, t0).t - t0) < 1.0)
	visit(old, 34.0)
	check("one more the next time", Cups.of(old).size() == Cups.AT_ONCE + 1)

	# Somebody else's own cup.
	check("a cup that is handed over is there at once", Cups.give(old, "a_year", now) and Cups.has(old, "a_year") and not Cups.give(old, "a_year", now))
	Cups.give(old, "baker", now)
	check("and never late", not Cups.is_late(old, "baker", now + 9 * Sim.DAY))
	check("a favour or pattern can ask for one", Deeds.met(old, [{"cup": "a_year"}]) and not Deeds.met(sim, [{"cup": "a_year"}]))
	var shown := Friends.for_friends(old.state)
	check("friends see which cups there are, and not the days", shown.cups_utc.size() == Cups.of(old).size() and shown.cups_utc.values().all(func(t: float) -> bool: return t == 0.0) and not shown.has("cups_due_utc"))
	print("%s" % ("all good" if fails == 0 else "%d failed" % fails))
	quit(int(fails > 0))
