extends SceneTree
## The rules of the wood rack and of Mr Dace's deck, without the game round them (core/rack.gd, core/deck.gd).
##   godot --headless --path game -s res://tests/rack_test.gd

const DAY := 86400.0
const START := 1798020000.0

var content := Content.new()
var failures := 0
var sim: Sim


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	for step: String in ["costs", "fills", "minds", "carries", "widens", "deck", "damaged"]:
		var before := failures
		sim = Sim.new(content, 3)
		sim.start_new(START)
		sim._event("made", "workbench", START)
		sim.state.bag.materials = {"driftwood": 30, "fibre": 30, "planks": 9}
		call(step)
		print(("ok      " if failures == before else "FAILED  ") + step)
	quit(0 if failures == 0 else 1)


func have(what: String) -> int:
	return int(sim.state.bag.materials.get(what, 0))


func crab(at: String, shared := 9) -> Dictionary:
	sim.crabs.data.waiting[at] = {"kind": "mudpie", "glaze": 0, "from_utc": START, "met": false, "shell": ""}
	sim.crabs.meet(at, START)
	var c := sim.crabs.bring_home(at, START)
	c.shared = shared
	c.out = true
	return c


func costs() -> void:
	sim.state.bag.materials.driftwood = 3
	check(not Rack.put_up(sim, START) and have("driftwood") == 3, "nothing is taken when there isn't enough")
	sim.state.bag.materials.driftwood = 4
	check(Rack.put_up(sim, START) and have("driftwood") == 0 and have("fibre") == 26, "it costs what it says")
	check(Rack.wood(sim) == Rack.FIRST and not Rack.put_up(sim, START), "and has its first wood, once")


func fills() -> void:
	Rack.put_up(sim, START)
	check(Rack.take(sim, START) == 2 and Rack.take(sim, START) == 0, "it is emptied")
	for i in 24 * 60:  # Looked after once a minute, as while somebody plays.
		Rack.look_after(sim, START + (i + 1) * 60.0)
	check(absf(float(sim.state.rack.wood) - 2.0) < 0.01, "two a day by itself, however often it is counted: %s" % sim.state.rack.wood)
	Rack.look_after(sim, START + 30 * DAY)
	check(Rack.wood(sim) == 6 and Rack.is_full(sim), "never more than it holds after a month away")
	Rack.look_after(sim, START - DAY)
	check(Rack.wood(sim) == 6, "and a clock that went back takes nothing")
	Rack.take(sim, START)
	for i in 12:
		Rack.landed(sim)
	check(Rack.wood(sim) in [1, 2] and float(sim.state.rack.wood) > 1.9, "twelve walks of the giant crab are worth a day")


func minds() -> void:
	Rack.put_up(sim, START)
	check(Rack.offers(sim).is_empty(), "nobody offers while nobody lives here")
	var far := crab("river_mouth")
	check(Rack.offers(sim) == far, "whoever brings things offers")
	var near := crab("long_sand", 4)
	check(Rack.offers(sim) == near, "but one from this beach first")
	Rack.ask(sim, far, START)
	check(Rack.offers(sim).is_empty() and Rack.a_day(sim) == 4.0, "a new one catches four a day")
	for i in 3:
		sim.state.rack.wood = 6.0
		Rack.take(sim, START)
	check(Rack.a_day(sim) == 6.0, "and six once it knows it")
	CrabHelp.let_rest(sim, far, true)
	check(Rack.a_day(sim) == 2.0 and Rack.offers(sim) == near, "one that rests leaves it to another")
	Rack.ask(sim, near, START)
	check(Rack.a_day(sim) == 6.0, "one from this beach knows it at once")
	near.out = false
	check(Rack.minder(sim).is_empty() and Rack.is_up(sim), "one that has moved out doesn't mind it")


func carries() -> void:
	Rack.put_up(sim, START)
	var c := crab("long_sand")
	Rack.ask(sim, c, START)
	c.skill = {"mind": 8}
	sim.state.rack.wood = 6.0
	check(Rack.to_carry(sim).is_empty(), "with plenty at home it leaves the wood where it is")
	sim.state.bag.materials.driftwood = 2
	var load_ := CrabHelp.load_of(sim, c)
	check(load_.get("n") == 6 and load_.what == "driftwood", "short of wood, it brings a full rack")
	CrabHelp.did_bring(sim, c, load_, START)
	check(have("driftwood") == 8 and Rack.wood(sim) == 0, "and that is out of the rack")
	check(not CrabHelp.load_of(sim, c).has("rack"), "an empty one isn't carried")


func widens() -> void:
	Rack.put_up(sim, START)
	sim.mark_seen("made:planks")
	check(not Rack.may_widen(sim), "nobody has thought of a wider one yet")
	Rack.ask(sim, crab("long_sand"), START)
	check(Rack.may_widen(sim) and Rack.widen(sim, START) and have("planks") == 6, "a crab who knows it, and planks")
	check(Rack.a_day(sim) == 9.0 and Rack.holds(sim) == 8, "nine a day, and eight can wait")


func deck() -> void:
	check(not Deck.is_asked(sim), "nothing is marked out before he asks")
	sim.state.bag.materials = {"driftwood": 6}
	check(Deck.put_in(sim) == {"driftwood": 6} and not Deck.is_up(sim) and have("driftwood") == 0, "it takes what there is")
	check(Deck.put_in(sim).is_empty(), "and nothing when there is nothing")
	sim.state.bag.materials = {"driftwood": 20, "fibre": 9}
	Deck.put_in(sim)
	check(Deck.is_up(sim) and have("driftwood") == 12 and have("fibre") == 5 and sim.seen("deck_up"), "no more than it needs")
	check(Folk._goes_far(sim, "holiday"), "and he is on it from then on")


func damaged() -> void:
	var said := PackedStringArray()
	sim.state.rack = {"up": 3, "wood": "many", "t": null, "uid": [], "wide": "no", "later": 1}
	Rack.mend(sim.state, said)
	check(sim.state.rack == {"up": true, "wide": false, "later": 1}, "a damaged one still stands: %s" % sim.state.rack)
	Rack.look_after(sim, START)
	check(Rack.wood(sim) == 0 and Rack.minder(sim).is_empty() and Rack.take(sim, START) == 0, "and works")
	sim.state.deck = {"up": 2, "given": {"driftwood": [], "fibre": 2}}
	Deck.mend(sim.state, said)
	check(sim.state.deck == {"given": {"fibre": 2}}, "what went into the deck is kept: %s" % sim.state.deck)
	sim.state.deck = {"up": 1}
	Deck.mend(sim.state, said)
	check(Deck.is_up(sim), "and a deck that was done is done")
