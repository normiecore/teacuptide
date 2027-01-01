extends RefCounted
## The sandbanks at the bay. What lies on them is play/bank_shells.gd. Here is the ground they keep people off, and what the
## sea has left: little, because it washes over most of it.


static func dress(shore: Shore, nature: Nature) -> void:
	for t: Vector2i in Bay.under():
		shore.block(t)
		shore.kinds[t] = "young_shell"
	await Cover.breath()
	if Shore.bare:
		return
	var s := nature.small
	for i in 46:
		var p := Vector3(nature.rng.randf_range(-7.0, 22.0), 0, nature.rng.randf_range(-7.0, 7.0))
		var tile := Shore.tile_under(p.x, p.z)
		p.y = shore.floor_at(p.x, p.z)
		if p.y < 0.12 or shore.kinds.has(tile) or Shore.SPOTS.bay.pickups.any(func(t: Array) -> bool: return Vector2i(t[0], t[1]) == tile):
			continue
		match i % 4:
			0: BeachModels.starfish(s, p + Vector3(0, 0.03, 0), nature.rng.randf_range(0.14, 0.2), Color("e8903c"), nature.rng.randf() * TAU)
			1: BeachModels.urchin(s, p + Vector3(0, 0.05, 0), 0.1, Color("b98aa8"))
			_: s.ball(p + Vector3(0, 0.02, 0), Vector3(0.09, 0.05, 0.07) * nature.rng.randf_range(0.7, 1.3), Color("fff2d6").lerp(Color("e9a98b"), nature.rng.randf()), 7, 4, 0.05)
