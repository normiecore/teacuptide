class_name BroughtPlants
extends RefCounted
## Draws the plants that were brought to somebody (core/brought.gd), near where they live. Dug earth at the foot shows that
## the player planted them. On the ice there is no ground, so there it is a pot. People pass between them as among any others.

const MARK := "brought:"  ## In front of whose it is, among what a place has to look at (Shore.sights).
const POT := 0.62  ## How large a plant is in its pot, beside the same in the ground.
const HIGH := 0.17


static func show(shore: Shore, sim: Sim) -> void:
	_put(shore, shore, shore.place, sim)
	if shore.berg:
		_put(shore, shore.berg, Brought.ICE, sim)


static func _put(shore: Shore, on: Node3D, place: String, sim: Sim) -> void:
	var there := Brought.at(sim, place)
	var was: Dictionary = on.get_meta("brought", {})
	for who: String in was.keys():
		if not there.has(who):  # Another home was opened.
			was[who][0].queue_free()
			shore.landing().growing.erase(was[who][1])
			shore.sights = shore.sights.filter(func(s: Array) -> bool: return s[0] != MARK + who)
			was.erase(who)
	for who: String in there:
		if was.has(who):
			continue
		var tile: Vector2i = there[who][1]
		var at := shore.at(tile) if place != Brought.ICE else Iceberg.at(tile)
		var node := Node3D.new()
		on.add_child(node)
		node.position = at
		var id: String = there[who][0]
		if place == Brought.ICE:
			var pot := MeshKit.new(5)
			pot.tube([Vector3.ZERO, Vector3(0, 0.12, 0), Vector3(0, 0.125, 0), Vector3(0, HIGH, 0)], [0.10, 0.145, 0.165, 0.165], Color("b8674a"), 14)
			pot.ball(Vector3(0, HIGH - 0.02, 0), Vector3(0.15, 0.03, 0.15), Color("5b4330"), 12, 4)
			shore._look.put(pot, node)
			shore._look.put_mesh(PatchModels.unplanted(PlantModels.body(id, 2)), node, Vector3(0, HIGH - 0.02, 0)).scale = Vector3.ONE * POT
		else:
			shore._look.put_mesh(PlantModels.body(id, 2), node)
			shore._look.put_mesh(PlantModels.gift(id), node)
		shore.landing().growing[tile] = true
		shore.tells(MARK + who, at, minf(PlantModels.height(id, 2), 1.4))
		was[who] = [node, tile]
	on.set_meta("brought", was)


## Where somebody's plant stands, anywhere on this landing, or null.
static func node_of(land: Shore, who: String) -> Node3D:
	for on: Node3D in land.parts() + ([land.berg] if land.berg else []):
		if on.get_meta("brought", {}).has(who):
			return on.get_meta("brought")[who][0]
	return null
