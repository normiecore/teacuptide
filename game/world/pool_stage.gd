class_name PoolStage
extends RefCounted
## Puts the bowerbird's stage beside the Green Pool, as his story has left it. dress() may be called as often as anybody
## likes: nothing is drawn again until something has changed.

const TILE := Vector2i(5, -3)  ## Counted from River Mouth.
const FRONT := Vector2i(6, -2)  ## Where the front row is.
const YAW := 0.70
const WHO := "monty"
const PLANKS := 3
## Where each branch lies while the stage is down, in the landing's space: across, in from the sea, and which way round.
const LYING := [[-1.28, -9.24, 0.5], [-3.02, -10.92, -0.55], [-4.35, -10.18, 0.15]]


## "whole", "down" (with planks() of them back up), "mended" or "opening".
static func state(sim: Sim) -> String:
	if Named.is_told(sim, WHO, "opening"):
		return "opening"
	if Named.is_told(sim, WHO, "crooked"):
		return "mended"
	var down: bool = Named.is_told(sim, WHO, "stage_down") or Named.ready(sim, WHO, float(sim.state.last_seen_utc)).get("id", "") == "stage_down"  # He did it in the night, before anybody was told.
	return "down" if down else "whole"


## What lies on the seat that is kept: "leaf", "empty" or "wrong_leaf".
static func seat(sim: Sim) -> String:
	if Named.is_told(sim, "button", "leaf"):
		return "wrong_leaf"
	if Story.on and StoryJobs.is_done(sim, "n2_leaves"):
		return "wrong_leaf"
	if Story.on and Named.is_told(sim, "monty", "because") and not Named.is_told(sim, WHO, "after"):
		if Deeds.met(sim, [{"heard": "doris:hers"}]) and not Named.is_told(sim, "sid", "leaf"):
			return "white_feather"
		if Deeds.met(sim, [{"heard": "sid:rude"}]):
			return "feather"
	return "empty" if Hoard.has_leaf(sim) else "leaf"


static func did(sim: Sim, thing: String) -> bool:
	var kept: Variant = Named.of(sim).get(WHO)
	return kept is Dictionary and kept.get("did") is Dictionary and kept.did.has(thing)


static func planks(sim: Sim) -> int:
	return range(PLANKS).filter(func(i: int) -> bool: return is_up(sim, i)).size()


## In the story each branch lies there only once somebody has given what it's held up with, and the player has carried it over.
static func is_here(sim: Sim, i: int) -> bool:
	return not Story.on or is_up(sim, i) or did(sim, ["rail", "oar", "fence"][i])


## The four proper seats in the front row, as many as are built.
static func benches(sim: Sim) -> int:
	return StoryJobs.count(sim, "n2_seats") if Story.on and not StoryJobs.by_id("n2_seats").is_empty() and Named.is_told(sim, WHO, "crooked") else 0


static func is_up(sim: Sim, i: int) -> bool:
	return did(sim, "plank_%d" % (i + 1))


## The river's side of it, whichever part was asked.
static func _landing(shore: Shore) -> Shore:
	return shore if shore.place == "river_mouth" else shore.get_parent() as Shore


static func root(shore: Shore) -> Node3D:
	var river := _landing(shore)
	return river.extras.get("stage") if river and is_instance_valid(river.extras.get("stage")) else null


## `held` is a branch that is just now in somebody's hands, so that it is neither down nor up.
static func dress(shore: Shore, sim: Sim, held := -1) -> void:
	var river := _landing(shore)
	if river == null or river.inland == null:
		return
	var up := range(PLANKS).filter(func(i: int) -> bool: return is_up(sim, i))
	var how := state(sim)
	if how == "down":
		up.erase(held)
	var here := range(PLANKS).filter(func(i: int) -> bool: return is_here(sim, i))
	var built := benches(sim)
	var lids := Story.on and StoryJobs.is_done(sim, "n2_lids")
	var key := "%s %s %s %d" % [how, seat(sim), up if how == "down" else [], held]
	if Story.on:
		key += " %s %d %s" % [here, built, lids]
	var old := root(river)
	if old:
		if old.get_meta("key") == key:
			return
		for node: Node in old.get_children():
			river.details.erase(node)
		old.free()
	for tile: Vector2i in [TILE, FRONT]:
		river.inland.block(tile)
	var on := Node3D.new()
	on.name = "stage"
	on.set_meta("key", key)
	on.transform = Transform3D(Basis(Vector3.UP, YAW), river.at(TILE))
	river.inland.add_child(on)
	river.extras.stage = on
	var m := MeshKit.new(171)
	StageModels.stage(m, up if how == "down" else [0, 1, 2], how != "whole", how == "opening", seat(sim), Story.on, built)
	if lids:
		StageModels.lids(m)
	if how == "down":
		var back := on.transform.affine_inverse()
		for i in PLANKS:
			if i not in up and i != held and i in here:
				m.xf = back * lying(river, i)
				StageModels.branch(m, i)
				if Story.on:
					StageModels.given(m, i)
		m.xf = Transform3D()
	_quiet(river, river._look.put(m, on)).name = "stage_all"
	show_blues(river, on)


## The blue things are apart from the rest, so that one of them can hop.
static func show_blues(river: Shore, on: Node3D, but := -1) -> void:
	var old: Node = on.get_node_or_null("blues")
	if old:
		river.details.erase(old)
		old.free()
	var m := MeshKit.new(172)
	StageModels.treasures(m, in_row(on), but)
	_quiet(river, river._look.put(m, on)).name = "blues"


static func in_row(on: Node3D) -> bool:
	return String(on.get_meta("key")).begins_with("down")


static func _quiet(river: Shore, node: MeshInstance3D) -> MeshInstance3D:
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = river.details.is_empty() or river.details[0].visible
	river.details.append(node)
	return node


## Flat on the ground, in the landing's space.
static func lying(river: Shore, i: int) -> Transform3D:
	var at: Array = LYING[i]
	return Transform3D(Basis(Vector3.UP, at[2]) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * 0.8), Vector3(at[0], river.floor_at(at[0], at[1]) + 0.035, at[1] - 0.35))
