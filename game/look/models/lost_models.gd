class_name LostModels
extends RefCounted
## What somebody has lost and the tide has left in the old boat at the far end of Long Sand. The words are under "found" in
## data/favours.json. Each stands on the ground, a little bigger than it is, so that it can be made out from where people walk.

const BIG := 1.45


static func draw(id: String) -> MeshKit:
	var m := MeshKit.new(83)
	if SeaFinds.is_owned(id):  # Out of a lump, and only ever in the satchel.
		FurnitureModels.SETS.finds.draw(m, id, FurnitureModels.SETS.finds.USUAL[id])
		return m
	match id:
		"lost_boat":
			m.xf = Transform3D(Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3.ONE * 0.8), Vector3(0, 0.05, 0))
			TideModels._other(m, "boat")
		"lost_hat":
			m.xf = Transform3D(Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3.ONE * 0.62), Vector3(0, 0.12, 0))
			ClothesModels._hat(m, "straw_hat")
			m.glow = 0.0
		"lost_pencil":
			m.xf = Transform3D(Basis(Vector3.UP, 1.1) * Basis(Vector3.RIGHT, -0.18) * Basis.from_scale(Vector3.ONE * 2.6), Vector3(0, 0.10, 0))
			FolkThings.pencil(m)
		"lost_song":
			_song(m)
		"lost_boot":
			m.xf = Transform3D(Basis(Vector3.UP, 0.7) * Basis.from_scale(Vector3.ONE * 1.0), Vector3(0, 0.42, 0))
			ClothesModels._boot(m)
			m.stuff = "leaf"
			for i in 7:  # Something has taken to it.
				var a := i * 2.4
				m.tube([Vector3(cos(a) * 0.03, -0.17, sin(a) * 0.03), Vector3(cos(a) * 0.07, -0.02, sin(a) * 0.07), Vector3(cos(a) * 0.15, 0.05 + 0.02 * (i % 3), sin(a) * 0.15)], [0.012, 0.016, 0.004], Color("6fa04c") if i % 2 else Color("8bb85a"), 5, 6)
		"lost_lantern":
			m.xf = Transform3D(Basis(Vector3.UP, 0.4) * Basis.from_scale(Vector3.ONE * 1.35), Vector3(0, 0.43, 0))
			FolkThings.lantern(m)
			m.usual = ""
			m.box(Vector3(0.10, -0.12, 0.05), Vector3(0.075, 0.10, 0.008), Color("e9d3a4"), Vector3(0, 0.5, 0.25), 0.0)
	m.xf = Transform3D.IDENTITY
	for i in m.points.size():
		m.points[i] *= BIG
	return m


## A page of music that has been folded in four. The last line has run.
static func _song(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.xf = Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.45), Vector3(0, 0.15, 0))
	var bend := func(x: float, z: float) -> float: return 0.035 * absf(x) / 0.2 + 0.020 * absf(z) / 0.26
	m.surf(8, 10, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.42
		var z := (v - 0.5) * 0.54
		return Vector3(x, bend.call(x, z), z), Color("fbf3dc"), false, false)
	for line in 4:
		var z := -0.19 + line * 0.125
		var ink := Color("4b4a5c") if line < 3 else Color("8fa9b8")
		for s: float in [-0.022, 0.022]:
			m.tube([Vector3(-0.17, bend.call(-0.17, z) + 0.007, z + s), Vector3(0, bend.call(0.0, z) + 0.007, z + s), Vector3(0.17, bend.call(0.17, z) + 0.007, z + s)], [0.0035, 0.0035, 0.0035], ink, 4, 4)
		for i in 5:
			var x := -0.14 + i * 0.068
			m.ball(Vector3(x, bend.call(x, z) + 0.010, z + 0.022 * ((i * 2 + line) % 3 - 1)), Vector3(0.015, 0.005, 0.012) * (1.0 if line < 3 else 1.7), ink, 7, 4)
	m.stuff = ""
