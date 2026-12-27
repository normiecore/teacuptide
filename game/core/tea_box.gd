class_name TeaBox
extends RefCounted
## A wooden box with two cups the player made and one kind of tea, to have at home or on any beach. The tea in it is a blend
## they have poured or kept (core/tea.gd). It never runs out, and another can go in at any time.
## It keeps the blend as `blend` in its look, and the two cups are its parts (core/layered.gd).

const ID := "tea_box"


static func blend(box: Dictionary) -> String:
	return box.look.blend if box.get("look") is Dictionary and Tea.is_blend(box.look.get("blend")) else ""


## The blends there are to choose from: those kept to make again, and then the others that were ever poured, newest first.
static func blends(sim: Sim) -> Array:
	var tea := Tea.of(sim)
	var out: Array = tea.kept.filter(Tea.is_blend)
	var poured: Array = tea.blends.keys().filter(func(b: Variant) -> bool: return Tea.is_blend(b) and b not in out)
	poured.sort_custom(func(a: String, b: String) -> bool: return float(tea.blends[a]) > float(tea.blends[b]))
	return out + poured


static func fill(sim: Sim, box: Dictionary, with: String) -> void:
	if not Tea.is_blend(with):
		return
	if not box.get("look") is Dictionary:
		box.look = {}
	box.look.blend = with
	sim.dirty = true


## One that is in the satchel, with tea in it if there is one, or {}.
static func carried(sim: Sim) -> Dictionary:
	var all: Array = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == ID)
	var full := all.filter(func(i: Dictionary) -> bool: return blend(i) != "")
	return full[0] if not full.is_empty() else all[0] if not all.is_empty() else {}
