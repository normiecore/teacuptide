extends SceneTree
## The rules of the iceberg: that it stops on request, waits until somebody has been, can't be missed, never appears or goes
## in front of anybody, and what the wants about it say.

const DAY := 86400.0
const T0 := 1782000000.0

var content := Content.new()
var fails := 0


func check(name: String, ok: bool) -> void:
	print(("  ok  " if ok else "  FAIL  ") + name)
	fails += int(not ok)


func home(place := "sounding_caves") -> Sim:
	var s: Dictionary = (load("res://tests/homes.gd") as GDScript).full(Content.new())
	s.created_utc = T0 - 40.0 * DAY
	s.last_seen_utc = T0
	s.crab.merge({"place": place, "next_place": "long_sand", "state": "resting", "arrived_utc": T0 - 100.0, "leaves_utc": T0 + 50.0 * DAY, "rest_until_utc": T0}, true)
	s.berg = {"place": null, "since_utc": T0 - 3.0 * DAY, "until_utc": T0 - DAY, "next_utc": T0 + 7.0 * DAY, "taken": [], "finds": []}
	var sim := Sim.new(content)
	sim.state = s
	Berg.ensure(sim)
	return sim


func _initialize() -> void:
	stops()
	goes_round()
	usual()
	resting()
	wants()
	print("all good" if fails == 0 else "%d failed" % fails)
	quit(fails)


func stops() -> void:
	var sim := home()
	Berg.step(sim, T0, true)
	check("without the flag it keeps to its own days", sim.state.berg.place == null)
	Berg.ask(sim)
	check("the flag is up", Berg.calls(sim, T0))
	Berg.step(sim, T0 + 60.0, false)
	check("it doesn't appear in front of anybody", sim.state.berg.place == null)
	Berg.step(sim, T0 + 0.3 * DAY, true)
	check("it is in by the next visit", Berg.is_near(sim) and not Berg.calls(sim, T0))
	for i in 60:
		Berg.step(sim, T0 + i * DAY, true)
	check("and waits two months for somebody", Berg.is_near(sim))
	Berg.stood(sim, T0 + 60.0 * DAY)
	check("they have been", Berg.has_been(sim))
	Berg.step(sim, T0 + 61.0 * DAY, true)
	check("it stays its two days from then", Berg.is_near(sim))
	Berg.step(sim, T0 + 62.5 * DAY, true)
	check("and goes", sim.state.berg.place == null)
	Berg.ask(sim)
	Berg.step(sim, T0 + 63.0 * DAY, true)
	check("it can be asked again at once", Berg.is_near(sim))


func goes_round() -> void:
	var sim := home("long_sand")
	Berg.arrive(sim, T0)
	Berg.ask(sim)
	Berg.step(sim, T0 + 60.0, false)
	check("lying where the crab is, it doesn't go while it can be seen", sim.state.berg.place == "long_sand")
	sim.state.crab.place = "washing_cove"
	Berg.step(sim, T0 + 120.0, false)
	check("once the crab is elsewhere it goes round to the flag", sim.state.berg.place == Berg.STOP)
	sim = home()
	Berg.ask(sim)
	sim.ashore = true
	Berg.step(sim, T0 + DAY, true)
	check("it doesn't come in while somebody is ashore", sim.state.berg.place == null)
	Berg.ask(sim, false)
	sim.ashore = false
	Berg.step(sim, T0 + DAY, true)
	check("with the flag down again it doesn't come", sim.state.berg.place == null)


func usual() -> void:
	var sim := home("long_sand")
	Berg.step(sim, T0 + 8.0 * DAY, true)
	check("it still turns up by itself where the crab is", sim.state.berg.place == "long_sand" and not sim.state.berg.waits)
	Berg.step(sim, T0 + 10.5 * DAY, true)
	check("and goes after two days", sim.state.berg.place == null)
	sim.state.berg = {"place": "long_sand", "since_utc": T0, "until_utc": T0 + 2.0 * DAY, "next_utc": null, "taken": [], "finds": []}
	Berg.step(sim, T0 + DAY, true)
	check("one from an older build is left as it is", Berg.is_near(sim))
	sim.state.berg.merge({"asked": "yes", "waits": 3})
	Mend.home(sim.state, content, T0)
	check("and a broken one is mended", sim.state.berg.asked is bool and sim.state.berg.waits is bool)


## Somebody who sits still for hours is in a new visit without having looked away.
func resting() -> void:
	for ashore: bool in [true, false]:
		var sim := home("long_sand")
		sim.ashore = ashore
		Calm.turn_over(sim, T0 + 8.0 * DAY, Vector2i.ZERO)
		check("it doesn't appear beside somebody resting, ashore %s" % ashore, sim.state.berg.place == null)
		sim.ashore = false
		Berg.step(sim, T0 + 8.5 * DAY, true)
		check("and is there when they next come back", sim.state.berg.place == "long_sand")


func wants() -> void:
	var real := Named._data
	Named._data = {"ties": {}, "neighbours": {"norris": {"name": "Somebody", "at": "sounding_caves", "chapters": [
		{"id": "met", "says": ["Hello."]}, {"id": "ice", "nights": 1, "after": [{"berg": "on"}, {"been": "sounding_caves"}], "says": ["Here."]}, {"id": "low", "says": ["Well."]}]}}}
	var sim := home()
	sim.state.neighbours = {}
	Named.ensure(sim)
	sim.state.places["sounding_caves"] = {"visits": 2, "refills_utc": T0, "spots": []}
	check("the wants can be used %s" % Named.fault(content), Named.fault(content) == "")
	Berg.arrive(sim, T0, Berg.STOP)
	check("nobody comes across before they are known", not Berg.has_norris(sim, T0))
	Named.tell(sim, "norris", T0)
	check("nor before a night has gone by", not Berg.has_norris(sim, T0 + 60.0))
	check("then they come along", Berg.has_norris(sim, T0 + DAY))
	check("but tell it only on the ice", Named.ready(sim, "norris", T0 + DAY).is_empty())
	Berg.stood(sim, T0 + DAY)
	Berg.step(sim, T0 + 20.0 * DAY, true)
	check("the ice doesn't go while that waits", Berg.is_near(sim))
	sim.on_ice = true
	check("standing there it can be told", Named.tell(sim, "norris", T0 + 20.0 * DAY))
	sim.state.neighbours.norris.told.erase("ice")
	sim.state.berg.place = "long_sand"
	Berg.ask(sim)
	Berg.step(sim, T0 + 20.0 * DAY, true)
	check("asked for at the caves it goes round to the flag even so, and waits there", sim.state.berg.place == Berg.STOP and sim.state.berg.waits and Berg.is_wanted(sim, T0 + 20.0 * DAY))
	Named.tell(sim, "norris", T0 + 20.0 * DAY)
	check("and then the ice is as free as ever", not Berg.is_wanted(sim, T0 + 20.0 * DAY))
	sim.came_across.norris = true
	check("they stay on it for the rest of the visit", Berg.has_norris(sim, T0 + 20.0 * DAY))
	check("having been lasts, being there doesn't", Deeds.is_lasting([{"berg": "been"}]) and not Deeds.is_lasting([{"berg": "on"}]) and not Deeds.is_lasting([{"berg": "near"}]))
	Named._data = real
