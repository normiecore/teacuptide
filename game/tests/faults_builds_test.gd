extends "res://tests/faults.gd"
## Testers' homes come from real builds, and no update may break one. Opens a home from each build that changed what a home holds.

const Kept := preload("res://tests/kept.gd")
const HOMES := "res://tests/homes/"


func case_homes_from_every_build() -> void:
	for file: String in DirAccess.get_files_at(HOMES):
		if not file.ends_with(".json"):
			continue
		var before := failures.size()
		var was := SaveFile.decode(FileAccess.get_file_as_string(HOMES + file))
		check(not was.is_empty(), "it can be read")
		if was.is_empty():
			continue
		for sent: Dictionary in was.get("friends", {}).get("away", {}).get("invites", []):  # None may run out while this goes on.
			if not sent.has("over"):
				sent.until_utc = floorf(main.clock.now()) + 86400.0
		await open_home(was.duplicate(true))
		for change in Kept.lost(was, sim.state) + odd():
			check(false, change)
		for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
			if House.is_house(thing):  # HouseView draws whole houses, and nobody reads a word about one square.
				check(drawn(Sim.tile_of(thing)), "a room at %s cannot be seen" % Sim.tile_of(thing))
				continue
			check(main.words.objects.has(thing.id) or main.words.plants.has(thing.id), "no words for " + thing.id)
			var node: Node3D = main.home.things.get(int(thing.uid))
			check(node != null and not node.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s cannot be seen" % thing.id)
		await close_and_open(30.0)
		for line in odd():
			check(false, "a day later: " + line)
		for i in range(before, failures.size()):
			failures[i] = "%s: %s" % [file, failures[i]]
		if was.get("friends", {}).has("away"):
			await open_home()  # What this one keeps in iCloud is to be taken away by whichever home is opened next, so not by one of these.
			Visits.of(sim).gone.clear()  # As once iCloud has answered.


func drawn(tile: Vector2i) -> bool:
	for group: Dictionary in main.home.houses._groups.values():
		if tile in group.tiles:
			return not group.node.find_children("*", "MeshInstance3D", true, false).is_empty()
	return false
