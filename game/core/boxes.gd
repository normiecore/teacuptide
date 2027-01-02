class_name Boxes
extends RefCounted
## What soap, a tune box, a tea box and an island of tiles keep of their own in their look, for core/friends.gd and core/mend.gd.

const OURS := [Soap.ID, TuneBox.ID, TeaBox.ID, TableGames.ISLE]  ## They stand on a shelf as well.


## Only what this game knows, whoever it came from.
static func tidy(thing: Dictionary) -> Dictionary:
	var look: Variant = thing.get("look")
	if not look is Dictionary:
		return {}
	match thing.get("id"):
		Soap.ID: return Soap.tidy(look)
		TuneBox.ID: return {} if TuneBox.checked(look.get("notes")).is_empty() else {"notes": TuneBox.checked(look.notes)}
		TeaBox.ID: return {"blend": look.blend} if Tea.is_blend(look.get("blend")) else {}
		TableGames.ISLE: return {"isle": look.isle} if IslandTiles.is_kept(look.get("isle")) else {}
	return {}


## What can't be read goes, and what isn't known stays: it may be from a newer build.
static func mend(item: Dictionary, said: PackedStringArray) -> void:
	if item.get("id") not in OURS or not item.get("look") is Dictionary:
		return
	var bad: Array = []
	var look: Dictionary = item.look
	match item.id:
		Soap.ID:
			if look.has("scent") and not look.scent is String:
				bad.append("scent")
			if look.has("left") and not (Mend.is_number(look.left) and int(look.left) > 0):
				bad.append("left")
		TuneBox.ID:
			if look.has("notes") and TuneBox.checked(look.notes).is_empty():
				bad.append("notes")
		TeaBox.ID:
			if look.has("blend") and not look.blend is String:
				bad.append("blend")
		TableGames.ISLE:
			if look.has("isle") and not IslandTiles.is_kept(look.isle):
				bad.append("isle")
	for key: String in bad:
		said.append("%s.look.%s" % [item.id, key])
		look.erase(key)
