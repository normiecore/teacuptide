class_name Lenses
extends RefCounted
## Which lenses the player has for the camera (play/glass.gd), and what they still need for the next.
## Saved in state.lenses as {have: [lens]}.


static func ensure(sim: Sim) -> void:
	of(sim)


static func of(sim: Sim) -> Dictionary:
	if not sim.state.has("lenses"):
		sim.state.lenses = {"have": []}
	return sim.state.lenses


## The one everybody has, and then the others in the order they came.
static func owned(sim: Sim) -> Array:
	return ["kit"] + (of(sim).have as Array).filter(func(id: Variant) -> bool: return id is String and id != "kit" and Glass.LENSES.has(id))
