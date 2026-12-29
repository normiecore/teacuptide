extends "res://tests/pastime_kit.gd"
## The hill behind Washing Cove (world/hill.gd, data/places): three places one behind another, a gate that the letters open,
## and nine dark houses. Players don't have it yet, so it is checked here with everything open.


func _initialize() -> void:
	Content.early = Places.ALL
	await super()


func play() -> void:
	light("day")
	if wants("shut"):
		as_players_have_it()
	if wants("data"):
		what_is_written()
	await stand_on("washing_cove")
	if wants("gate"):
		await up_to_the_gate()
	if wants("top"):
		await to_the_top()


func as_players_have_it() -> void:
	var was := Content.early
	Content.early = []
	var usual := Content.new()
	Content.early = was
	for place: String in Places.ALL:
		check(usual.landing_of(place) == "" or not usual.places.has(place), "%s isn't open to players yet" % place)


func what_is_written() -> void:
	for place: String in Places.ALL:
		check(sim.content.landing_of(place) == "washing_cove", "%s belongs to Washing Cove" % place)
		check(main.words.arrive.has(place) and main.words.nipper.has(place) and CrabBook.FAR.has(place) and Gauge.PLACES.has(place) and main.words.home.stuff_where.has(place), "%s is announced" % place)
		check((Places.of(place).layout as Array).all(func(row: String) -> bool: return row.length() == Shore.SIZE) and Places.of(place).layout.size() == Shore.SIZE, "%s has sixteen rows of sixteen" % place)
		var lying: int = sim.content.places[place].get("later", []).size()
		for kind: String in sim.content.places[place].spots:
			lying += int(sim.content.places[place].spots[kind])
		check(lying <= Shore.SPOTS[place].pickups.size(), "%s: there is room for the %d things that lie there" % [place, lying])
	for what: String in ["field_wall", "old_quince", "town_house", "town_basin"]:
		check(main.words.steps.look_at.has(what), "there is a word about a %s" % what)


func part(place: String) -> Shore:
	return main.shore.parts().filter(func(s: Shore) -> bool: return s.place == place)[0]


## What can't be walked to, from where the player stands.
func out_of_reach(place: String) -> Array:
	var gone := []
	for what: String in Shore.SPOTS[place]:
		for t: Array in (Shore.SPOTS[place].pickups if what == "pickups" else [Shore.SPOTS[place][what]]):
			var there := Vector2i(t[0], t[1]) + part(place)._origin
			var beside := [there, there + Vector2i.LEFT, there + Vector2i.RIGHT, there + Vector2i.UP, there + Vector2i.DOWN] if what.begins_with("patch_") else [there]
			if not beside.any(func(b: Vector2i) -> bool: return main.shore.can_walk(b) and (b == main.walker.tile or not main.walker.find_path(main.walker.tile, {b: true}).is_empty())):
				gone.append([what, t])
	return gone


func up_to_the_gate() -> void:
	var path := part("hill_path")
	var hill := pastime("hill")
	await wait(0.5)
	check(out_of_reach("hill_path").is_empty(), "all of the first field can be walked to, but for %s" % [out_of_reach("hill_path")])
	check(main.walker.find_path(main.walker.tile, {part("hill_terraces").spot("entry"): true}).is_empty(), "nobody gets past the gate")
	main.walker.go([Hill.FROM + path._origin] as Array[Vector2i], false)
	await until(func() -> bool: return not main.walker.is_walking() and sim.here() == "hill_path", "walking up to the gate", 20.0)
	check(main.view.shot == "hill_path", "the view looks up the hill")
	hill._arrive("gate")
	check(main.hud.toast_text() == main.words.hill.gate, "the gate says what it is for")
	hill._arrive("boxes")
	check(not Hill.is_open(sim) and path.extras.post.visible, "the letters stay where they are while nobody knows whose they are")
	Hill.asked = true
	hill._arrive("gate")
	check(main.hud.toast_text() == main.words.hill.gate_soon, "then it says where the letters are")
	hill._arrive("boxes")
	await wait(2.5)
	check(Hill.is_open(sim) and not path.extras.post.visible and absf(path.extras.gate.rotation.y - Hill.OPEN) < 0.05, "taking them opens the gate")


func to_the_top() -> void:
	sim.mark_seen(Hill.TAKEN)
	await wait(1.0)
	for place: String in ["hill_terraces", "hill_town"]:
		var to := part(place).spot("entry") - Vector2i(0, 4 if place == "hill_town" else 1)
		main.walker.go([to] as Array[Vector2i], false)
		await until(func() -> bool: return not main.walker.is_walking() and sim.here() == place, "walking up to %s" % place, 60.0)
		check(out_of_reach(place).is_empty(), "%s: all of it can be walked to, but for %s" % [place, out_of_reach(place)])
	var town := part("hill_town")
	check(town.extras.lamps.filter(func(l: Node3D) -> bool: return l.visible).size() == 1 and town.lamps().size() == 1, "one window is lit")
	var each := {}
	for day in 9:
		each[Hill.lit(sim, day * 86400.0 + 5.0)[0]] = true
	check(each.size() == 9, "and in nine days it is every house's turn")
