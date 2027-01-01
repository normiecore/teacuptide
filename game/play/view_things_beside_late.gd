extends RefCounted
## What is held and touched in the later scenes beside the main story (data/views/beside_late.json), for play/view_things.gd.

const THINGS := ["hill_table", "hill_cup", "hill_cup_two", "hatchling"]

static var _made := {}


static func has(id: String) -> bool:
	return id in THINGS


static func mesh(id: String) -> Mesh:
	if not _made.has(id):
		var m := MeshKit.new(19)
		match id:
			"hill_table":
				HillTable.table(m)  # Her stool is pushed away: she is on her feet all through it.
				HillTable.laid_for_one(m)
			"hill_cup": HillTable.cup(m, Vector3.ZERO, HillTable.BLUE)
			"hill_cup_two": HillTable.cup(m, Vector3.ZERO, HillTable.CREAM)
			"hatchling": StrandNight.hatchling(m)
		_made[id] = m.mesh()
	return _made[id]
