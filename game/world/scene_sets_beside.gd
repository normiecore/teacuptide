extends RefCounted
## Places for the scenes of the side stories (data/views/beside.json), for world/scene_sets.gd. "set:ice" is Ingrid's iceberg as it lies
## off the Sounding Caves, by itself, so that what happened on it can be watched again when it has long sailed on.


static func has(place: String) -> bool:
	return place == "set:ice"


static func is_inside(_place: String) -> bool:
	return false


static func make(look: Look, _place: String) -> Node3D:
	var root := Node3D.new()
	var berg := Iceberg.new()
	root.add_child(berg)
	berg.position = -Iceberg.MIDDLE
	berg.build(look)
	return root


static func floor_at(_place: String, x: float, z: float) -> float:
	return Iceberg.TOP if absf(x) < Iceberg.HALF.x and absf(z) < Iceberg.HALF.y else 0.0


static func lamps(_place: String) -> Array:
	return []
