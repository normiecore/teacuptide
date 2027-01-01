extends RefCounted
## What stands by the pool on the stage's first evening (data/views/opening_night.json), for play/view_things.gd. The scene has a stage of its
## own, so that it is the same evening whenever it is watched again, and its curtain can move.

const Lamps := preload("res://look/models/story/things_beside_2.gd")
const LAMPS := [Vector3(-0.35, 0, 0.74), Vector3(0.0, 0, 0.77), Vector3(0.35, 0, 0.74)]

static var _made := {}


static func has(id: String) -> bool:
	return id in ["stage", "front_row", "curtain_left", "curtain_right", "paper_ears", "rusty_leaf", "seat_cushion"]


static func mesh(id: String) -> Mesh:
	if not _made.has(id):
		var m := MeshKit.new(171)
		match id:
			"stage":
				StageModels.stage(m, [0, 1, 2], true, true, "", true, -1, false)
				StageModels.treasures(m, false)
			"front_row":
				StageModels.seats(m, "", StageModels.BENCHES.size())
				for at: Vector3 in LAMPS:
					m.xf = Transform3D(Basis.IDENTITY, at)
					Lamps.lamp(m, true)
			"curtain_left": StageModels.curtain(m, -1.0)
			"curtain_right": StageModels.curtain(m, 1.0)
			"paper_ears": StageModels.paper_ears(m)
			"rusty_leaf": StageModels._wrong(m, Vector3.ZERO)
			"seat_cushion": Lamps.draw(m, "cushion", Transform3D.IDENTITY, Callable())
		_made[id] = m.mesh()
	return _made[id]
