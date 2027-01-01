class_name PoolHome
extends RefCounted
## Puts what the neighbours of the Green Pool live with beside it: the warm spring with its pipe and jug, and the bed of
## towels for as long as somebody lies in it. dress() may be called as often as anybody likes. Who is there, and when, is in
## core/pool_days.gd.

const JUG_STAND := Vector2i(12, -3)  ## Where the player stands to pour.
const BY_SPRING := Vector2i(10, -3)  ## The way past on this bank, between the spring and the water. Keep it free: without it, two steps are thirty.
const BED_STAND := Vector2i(11, -2)


static func middle(river: Shore, tile: Vector2i) -> Vector3:
	return river.at(tile)


static func dress(river: Shore, sim: Sim) -> void:
	river.inland.block(PoolDays.SPRING)
	river.nudged[BY_SPRING] = Vector3(-0.32, 0, 0)
	if not river.extras.has("spring"):
		_spring(river)
	set_warm(river, 1.0 if Named.did(sim, "walter", "warm") > 0 else 0.25)
	_bed(river, sim)
	_towels(river, sim)
	_olive(river, sim)


static func _spring(river: Shore) -> void:
	var on := Node3D.new()
	on.name = "spring"
	on.position = middle(river, PoolDays.SPRING)
	river.inland.add_child(on)
	river.extras.spring = on
	var m := MeshKit.new(181)
	SpringModels.spring(m)
	_quiet(river, river._look.put(m, on))
	var j := MeshKit.new(182)
	SpringModels.jug(j)
	river.extras.jug = _quiet(river, river._look.put(j, on, SpringModels.JUG))
	var wet := ShaderMaterial.new()
	wet.shader = load("res://look/shaders/spring_water.gdshader")
	river.extras.spring_water = _plain(river, SpringModels.water(), wet, on)
	var air := ShaderMaterial.new()
	air.shader = load("res://look/shaders/bath_steam.gdshader")
	river.extras.spring_steam = _plain(river, SpringModels.steam(), air, on)


## How warm it is, from 0 to 1. It shows in how much it steams, and never gets colder by itself.
static func set_warm(river: Shore, k: float) -> void:
	if river.extras.has("spring_steam"):
		(river.extras.spring_steam.material_override as ShaderMaterial).set_shader_parameter("amount", 0.10 + 0.55 * k)
		(river.extras.spring_water.material_override as ShaderMaterial).set_shader_parameter("warm", k)


static func set_day(river: Shore, day: float) -> void:
	if river.extras.has("spring_steam"):
		for id: String in ["spring_steam", "spring_water"]:
			(river.extras[id].material_override as ShaderMaterial).set_shader_parameter("day", day)


## Made up while he needs it, and folded beside the rail for as long as he might again.
static func _bed(river: Shore, sim: Sim) -> void:
	var how := "made" if PoolDays.told(sim, "button:fall") and PoolDays.is_carried(sim) and not PoolDays.told(sim, "button:up") else "folded" if PoolDays.told(sim, "button:up") else ""
	var old: Node3D = river.extras.get("bed")
	if old and old.get_meta("how") == how and old.get_meta("cared") == _cared(sim):
		return
	if old:
		for node: Node in old.get_children():
			river.details.erase(node)
		old.free()
		river.extras.erase("bed")
		river.inland._blocked.erase(PoolDays.BED)
	if how == "":
		return
	var on := Node3D.new()
	on.name = "bed"
	on.set_meta("how", how)
	on.set_meta("cared", _cared(sim))
	on.position = middle(river, PoolDays.BED)
	river.inland.add_child(on)
	river.extras.bed = on
	if how == "made":
		river.inland.block(PoolDays.BED)
	var m := MeshKit.new(183)
	SpringModels.bed(m, how == "folded")
	_quiet(river, river._look.put(m, on, Vector3.ZERO if how == "made" else Vector3(0.36, 0, -0.38)))
	if how == "made" and Story.on and StoryJobs.is_done(sim, "bed_down"):
		var b := MeshKit.new(185)
		StoryThings.draw(b, "low_bed", Transform3D.IDENTITY)
		_quiet(river, river._look.put(b, on))
	if how == "made" and Named.did(sim, "button", "splint") == 0 and has_spoon(sim):  # Lying there since last night. Nobody saw who left it.
		for each: Array in [["spoon", Vector3(-0.46, 0.0, 0.42), 0.5], ["strip", Vector3(-0.62, 0.0, 0.10), 0.9]]:
			var k := MeshKit.new(184)
			SpringModels.spoon(k) if each[0] == "spoon" else SpringModels.strip(k)
			var node := _quiet(river, river._look.put(k, on, each[1]))
			node.rotation.y = each[2]
			node.name = each[0]


## What changes how the bed looks: the spoon beside it, and the frame under it.
static func _cared(sim: Sim) -> int:
	return Named.did(sim, "button", "splint") + 100 * int(has_spoon(sim)) + 200 * int(Story.on and StoryJobs.is_done(sim, "bed_down"))


## In the main story it is only found once other things have been tried.
static func has_spoon(sim: Sim) -> bool:
	return not Story.on or StoryJobs.is_done(sim, "try_comb")


## Whether Olive's towels are on their rail. In the main story they are carried off twice: away from the frogs, and to be washed.
static func has_towels(sim: Sim) -> bool:
	if int(StoryJobs.of(sim, "towels_wet").get("n", 0)) > 0:
		return StoryJobs.is_done(sim, "towels_home")
	return not sim.seen("story:towels_up") or StoryJobs.is_done(sim, "towels_back")


static func _towels(river: Shore, sim: Sim) -> void:
	if not Story.on:
		return
	if not river.extras.has("towels"):
		var m := MeshKit.new(186)
		FrogModels.towels(m)
		river.extras.towels = _quiet(river, river._look.put(m, river.inland))
		river.details.erase(river.extras.towels)
	river.extras.towels.visible = has_towels(sim)


## On the bad days somebody puts her towels down and gets in too.
static func _olive(river: Shore, sim: Sim) -> void:
	var olive: PersonModel = river.people.get("olive")
	if olive == null:
		return
	if PoolDays.is_low(sim):
		olive.position = middle(river, PoolDays.SPRING) + Vector3(0.66, 0.25, -0.12)
		olive.rotation.y = -0.9
		olive.action = "sit"
	elif olive.action == "sit":
		olive.position = river.at(river.spot("olive"))
		olive.rotation.y = -0.7
		olive.action = ""


static func _plain(river: Shore, mesh: Mesh, paint: Material, on: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	on.add_child(node)
	return _quiet(river, node)


static func _quiet(river: Shore, node: MeshInstance3D) -> MeshInstance3D:
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = river.details.is_empty() or river.details[0].visible
	river.details.append(node)
	return node
