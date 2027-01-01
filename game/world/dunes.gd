class_name Dunes
extends RefCounted
## The dunes coming back to life. There are four looks, one for each step of core/revive.gd: 0 dry sand with a few straws,
## 1 the first green, 2 young trees and shrubs, 3 grown trees, flowers and open water. The beds show what was planted.
## Each look is made of a few sheets joined beforehand. Those that don't belong to the step are hidden and cost nothing.

const PLACE := "dunes"
const PLOTS := ["plot_1", "plot_2", "plot_3", "plot_4", "plot_5", "plot_6"]
const PAN := Vector3(1.0, 0.0, -14.5)  ## The middle of the clay pan. Its height comes from the ground.
const PAN_HALF := Vector2(1.12, 0.70)
## Where nobody walks at any step, in this place's own rows, and what a touch says it is.
const SOLID := [[3, 11, "log"], [3, 12, "log"], [4, 12, "log"], [5, 12, "log"], [8, 9, "pan"], [9, 9, "pan"],
	[3, 6, "dune_tree"], [8, 5, "dune_tree"], [13, 8, "dune_tree"], [2, 11, "dune_tree"],
	[3, 5, "dune_tree"], [8, 4, "dune_tree"], [1, 11, "dune_tree"],  # Under the lowest boughs of the grown ones.
	[1, 7, "bush"], [5, 5, "bush"], [11, 5, "bush"], [14, 10, "bush"], [2, 14, "bush"], [14, 13, "bush"], [8, 3, "bush"],
	[12, 12, "rock"], [13, 12, "rock"], [13, 11, "rock"],
	[1, 4, "fence"], [2, 4, "fence"], [2, 3, "fence"], [3, 3, "fence"], [4, 3, "fence"], [5, 3, "fence"], [6, 3, "fence"],
	[3, 15, "fence"], [4, 15, "fence"], [10, 15, "fence"], [11, 15, "fence"], [12, 15, "fence"]]
## Trees: tile, what grows there, how tall at the last step.
const TREES := [[3, 6, "banksia", 1.35], [8, 5, "banksia", 1.75], [13, 8, "pandanus", 1.65], [2, 11, "banksia", 1.15]]
const BUSHES := [[1, 7, "coast_rosemary"], [5, 5, "grass_tree"], [11, 5, "coast_rosemary"], [14, 10, "grass_tree"], [2, 14, "silver_grass"], [14, 13, "coast_rosemary"], [8, 3, "silver_grass"]]
const BED := 0.88  ## How big a plant in a bed is beside one at home, so that nobody next to it has a branch in the face.
const SHEETS := 10  ## How many grow_next() makes.
const TENDED := 12  ## Beds with something in them from which the flowers that came by themselves leave the view to those.
const SLOW := 7.0  ## Seconds in which a new step comes up while somebody looks on.
const FINE := 0.014  ## How far what grows may be from its full shape, in metres.


## Draws step and beds as they are in the save. What was drawn before stays if nothing has changed.
static func show(s: Shore, sim: Sim, now: float, quietly := false) -> void:
	var step := Revive.step(sim, s.place)
	while s.still_to_grow() > 0:
		grow_next(s)
	var was: int = s.extras.get("step", -1)
	var left_out := _left_out(sim)
	if not quietly and s.extras.get("left_out", []) != left_out:  # Only before anybody sees it.
		s.extras.left_out = left_out
		SwampView.show(s, Swamp.look(sim))
		was = -1
	if was != step:
		s.extras.step = step
		_go_to(s, was, step, quietly and was >= 0)
	_beds(s, sim, now, quietly)


## What makes room for something else: the small pool for the swamp, and the wild flowers for that and for a planted circle.
static func _left_out(sim: Sim) -> Array:
	var look := Swamp.look(sim)
	var out := [look]
	if look == 2:
		out.append("pool")
	if look == 2 or Revive.planted(sim, PLACE).size() + Fields.beds(sim, PLACE).size() >= TENDED:
		out.append("flowers")
	return out


static func _belongs(s: Shore, sheet: Array, step: int) -> bool:
	return step >= sheet[0] and step <= sheet[1] and sheet[4] not in s.extras.get("left_out", [])


## For a picture: bare, as on the first day, and back to how it is.
static func as_found(s: Shore, bare: bool) -> void:
	_go_to(s, 0, 0 if bare else int(s.extras.get("step", 0)), false)
	for bed: Array in s.extras.get("beds", {}).values():
		if bed[1] is Node3D:
			bed[1].visible = not bare
	for since: Variant in [s.get_node_or_null("field"), s.extras.get("swamp_node")]:
		if is_instance_valid(since):
			since.visible = not bare


static func _go_to(s: Shore, was: int, step: int, quietly: bool) -> void:
	if s.extras.get("tween"):
		(s.extras.tween as Tween).kill()
		s.extras.erase("tween")
	var turf := s._look.ground
	if not quietly:
		for sheet: Array in s.extras.sheets:
			_stand(sheet, 1.0 if _belongs(s, sheet, step) else 0.0)
		turf.set_shader_parameter("turf", float(step))
		return
	var t := s.create_tween().set_parallel()
	s.extras.tween = t
	t.tween_method(func(k: float) -> void: turf.set_shader_parameter("turf", k), float(was), float(step), SLOW)
	for sheet: Array in s.extras.sheets:
		var there := _belongs(s, sheet, step)
		if there == _belongs(s, sheet, was):
			_stand(sheet, float(there))
			continue
		t.tween_method(func(k: float) -> void: _stand(sheet, k), 0.0 if there else 1.0, 1.0 if there else 0.0, SLOW * 0.6).set_delay(SLOW * 0.4 if there else 0.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## `up` is 1 for a sheet that has grown and 0 for one that isn't there. Trees that are up sink out of the player's way
## like any other, and the rest stays.
static func _stand(sheet: Array, up: float) -> void:
	var node: MeshInstance3D = sheet[2]
	node.visible = up > 0.0
	var stay := 0.0 if up >= 1.0 and sheet[3] else 2.0 - up
	node.set_instance_shader_parameter("stay", stay)
	var shade := Look.shade_of(node)
	if shade:
		shade.set_instance_shader_parameter("stay", stay)


# --- What grows ---------------------------------------------------------------------------------------------------------


## Makes the next sheet: [first step, last step, node, whether it is trees, what it is if it can be left out]. Each is made once, and all of them together
## would hold up the picture, so Ashore does one a frame. show() makes whatever is left.
static func grow_next(s: Shore) -> void:
	var number: int = s.extras.get("sheets_made", 0)
	if number == 0:
		s.extras.sheets = []
		s._look.ground.set_shader_parameter("turf_at", Vector3(s.global_position.x + PAN.x - 0.5, s.global_position.z + PAN.z, 7.6))
	s.extras.sheets_made = number + 1
	var pan := Vector3(PAN.x, s.floor_at(PAN.x, PAN.z), PAN.z)
	match number:
		0:
			var dry := _sheet(s, 21)
			DuneModels.pan(dry.tall, pan, PAN_HALF, 0.0)
			dry.stands(pan)
			_tufts(s, dry, 46, 7.4, func(p: Vector3) -> void: DuneModels.straw(dry.tall, p, dry.rng.randf_range(0.20, 0.42)))
			_close(s, dry, 0, 0, false)
		1:
			var twigs := _sheet(s, 22)
			for t: Array in TREES + BUSHES:
				var p := s.at(Vector2i(t[0], t[1]) + s._origin)
				DuneModels.bare_bush(twigs.tall, p, 1.35 if t.size() > 3 else 0.85)
				twigs.stands(p)
			_close(s, twigs, 0, 0, false)
		2:
			var first := _sheet(s, 23)
			DuneModels.pan(first.tall, pan, PAN_HALF, 1.0)
			first.stands(pan)
			for t: Array in TREES + BUSHES:
				_plant(first, t[2], 1 if t.size() > 3 else 0, s.at(Vector2i(t[0], t[1]) + s._origin), 0.8 if t.size() > 3 else 1.3)
			_tufts(s, first, 60, 5.6, func(p: Vector3) -> void: BeachModels.dune_grass(first.tall, p, first.rng.randf_range(0.18, 0.30), 0.7))
			_close(s, first, 1, 1, false)
		3:
			var creeping := _sheet(s, 24)
			if not Shore.bare:
				for r: Array in [[-6.6, -17.0, 0.6], [5.9, -18.2, 2.4], [-5.6, -13.6, 0.4], [6.6, -13.9, 2.9], [0.5, -19.6, 1.4], [-2.6, -18.8, 1.2]]:
					for i in 3:
						var from := creeping.tall.points.size()
						BeachModels.runner(creeping.tall, Vector2(r[0], r[1]), r[2] + (i - 1) * 0.6, creeping.rng.randf_range(1.3, 2.1), s.floor_at, 2)
						if creeping.tall.points.size() > from:
							creeping.stands(Vector3(r[0], 0, r[1]))
			_close(s, creeping, 1, 3, false)
		4:
			var young := _sheet(s, 25)
			for t: Array in TREES:
				_tree(young, t, s.at(Vector2i(t[0], t[1]) + s._origin), 0.62)
			for t: Array in BUSHES:
				_plant(young, t[2], 1, s.at(Vector2i(t[0], t[1]) + s._origin), 1.25)
			_tufts(s, young, 34, 6.2, func(p: Vector3) -> void: BeachModels.dune_grass(young.tall, p, young.rng.randf_range(0.26, 0.42), 0.7))
			_close(s, young, 2, 2, true)
		5:
			var grown := _sheet(s, 26)
			for t: Array in TREES:
				var p := s.at(Vector2i(t[0], t[1]) + s._origin)
				_tree(grown, t, p, 1.0)
			for t: Array in BUSHES:
				_plant(grown, t[2], 2, s.at(Vector2i(t[0], t[1]) + s._origin), 1.1 if t[2] == "grass_tree" else 1.45, true)
			_close(s, grown, 3, 3, true)
		6:
			var full := _sheet(s, 27)
			_tufts(s, full, 40, 7.0, func(p: Vector3) -> void: BeachModels.dune_grass(full.tall, p, full.rng.randf_range(0.30, 0.55), 0.7))
			_close(s, full, 3, 3, false)
		7:
			var low := _sheet(s, 28)
			DuneModels.pan(low.tall, pan, PAN_HALF, 1.0)
			DuneModels.water(low.tall, pan, PAN_HALF, 0.62)
			low.stands(pan)
			_close(s, low, 2, 2, false, "pool")
		8:
			var pool := _sheet(s, 29)
			DuneModels.pan(pool.tall, pan, PAN_HALF, 1.0)
			DuneModels.water(pool.tall, pan, PAN_HALF, 0.92)
			pool.stands(pan)
			for a: float in [2.4, 3.0, 3.9, 4.6]:
				var p := pan + Vector3(cos(a) * 1.0, 0.0, sin(a) * 0.66)
				pool.put("reeds", p, a, 0.62, Nature.SINKS, Color.WHITE, FINE)
			_close(s, pool, 3, 3, false, "pool")
		9:
			var wild := _sheet(s, 30)
			var kinds := ["pigface", "sea_daisy", "paper_daisy", "sea_daisy", "beach_glory"]
			var n := [0]
			_tufts(s, wild, 15, 6.6, func(p: Vector3) -> void:
				_plant(wild, kinds[n[0] % kinds.size()], 2, p, wild.rng.randf_range(0.62, 0.9), true)
				n[0] += 1)
			_close(s, wild, 3, 3, false, "flowers")


static func _sheet(s: Shore, from_seed: int) -> Nature:
	var n := Nature.new(s, from_seed)
	n.feet = false
	n.close = FINE
	return n


static func _close(s: Shore, n: Nature, first: int, last: int, trees: bool, what := "") -> void:
	var node: MeshInstance3D
	if trees:
		node = n.finish(s._look)[Nature.SINKS]
		if node:
			s.add_child(node)
			Look.lighten_shadow(node)
	else:
		node = stand_still(s, n)
	if node == null:
		return
	node.visible = false
	s.extras.sheets.append([first, last, node, trees, what])


## Joins what is low, and too thin for a shadow that anyone would miss. It never sinks out of the player's way.
static func stand_still(s: Shore, n: Nature) -> MeshInstance3D:
	var node := n.finish(s._look)[Nature.SINKS]
	if node == null:
		return null
	s.add_child(node)
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_instance_shader_parameter("stay", 1.0)
	return node


## `k` is how much of its height a tree has reached. Out here they are broader than those in the garden.
static func _tree(n: Nature, t: Array, p: Vector3, k: float) -> void:
	if t[2] == "banksia":
		n.put("banksia", p, n.rng.randf() * TAU, t[3] * k, Nature.SINKS, Color.WHITE, FINE / t[3])
	else:
		_plant(n, t[2], 2, p, t[3] * k, k == 1.0)


static func _plant(n: Nature, id: String, stage: int, p: Vector3, size: float, bearing := false) -> void:
	var there := Transform3D(Basis(Vector3.UP, n.rng.randf() * TAU).scaled(Vector3.ONE * size), p)
	n.put_wild(id, stage, there, FINE / size)
	if bearing:
		n.put_wild(id, stage, there.translated(Nature.FRUIT_FOOT) if id == "pandanus" else there, FINE / size, true)
		if id == "pandanus":  # It can be picked.
			n.shore().bearing(p, there * PlantModels.gift(id).get_aabb().get_center(), [])


## Puts `draw` down `count` times round the pan, thick near it and thin further out, and off the way in, the beds and
## whatever lies there to be picked up.
static func _tufts(s: Shore, n: Nature, count: int, reach: float, draw: Callable) -> void:
	if Shore.bare:
		return
	var left := count
	for go in count * 6:
		if left == 0:
			return
		var off := Vector2.from_angle(n.rng.randf() * TAU) * reach * pow(n.rng.randf(), 0.62)
		var p := Vector3(PAN.x - 0.5 + off.x * 1.12, 0, PAN.z + off.y)
		if p.z > -8.6 or p.z < -23.0 or absf(p.x) > 7.6 or not is_clear(s, p):
			continue
		p.y = s.floor_at(p.x, p.z)
		draw.call(p)
		n.stands(p)
		left -= 1


## Whether something small may grow at a point.
static func is_clear(s: Shore, p: Vector3) -> bool:
	if absf(p.x + 0.5) < 1.0 and p.z > PAN.z + 1.0:  # The way in.
		return false
	if Vector2((p.x - PAN.x) / 1.55, (p.z - PAN.z) / 1.1).length() < 1.0:
		return false
	for what: String in Shore.SPOTS.dunes:
		for t: Array in (Shore.SPOTS.dunes.pickups if what == "pickups" else [Shore.SPOTS.dunes[what]]):
			if Vector2(p.x - t[0] + 7.5, p.z - t[1] + 7.5 - s._origin.y).length() < 0.68:
				return false
	return not Fields.is_near("dunes", Vector2(p.x + 7.5, p.z + 7.5 - s._origin.y))


# --- The beds -----------------------------------------------------------------------------------------------------------


static func _beds(s: Shore, sim: Sim, now: float, quietly: bool) -> void:
	var all := Revive.planted(sim, s.place)
	var shown: Dictionary = s.extras.get_or_add("beds", {})
	for spot: String in PLOTS:
		var there: Dictionary = all.get(spot, {})
		var key := "" if there.is_empty() or not sim.content.plants.has(there.id) else "%s %d %d" % [there.id, Revive.stage(sim, there, now), int(Revive.has_gift(sim, s.place, spot, now))]
		if shown.get(spot, ["", null])[0] == key:
			continue
		var picked: bool = key.get_slice(" ", 1) == "2" and shown.get(spot, [""])[0].begins_with(key.left(-2))  # Or bearing again: it doesn't grow anew.
		if shown.has(spot) and is_instance_valid(shown[spot][1]):
			shown[spot][1].queue_free()
		shown[spot] = [key, null]
		if key == "":
			continue
		var node := Node3D.new()
		s.add_child(node)
		node.position = s.at(s.spot(spot))
		node.rotation.y = hash(spot) % 7
		var stage := key.get_slice(" ", 1).to_int()
		s._look.put_mesh(PlantModels.body(there.id, stage), node).scale *= BED
		if stage == 2:
			if key.ends_with(" 1"):  # Picked, it stands without, as in the other beds.
				s._look.put_mesh(PlantModels.gift(there.id), node).scale *= BED
			Gather.under(node, s._look)
		if s.is_far or (s.get_parent() as Shore).is_far:
			for part: Node in node.find_children("*", "GeometryInstance3D", true, false):
				if part.layers != 0:
					s._look.set_far(part)
		if quietly and not picked:
			node.scale = Vector3.ONE * 0.05
			node.create_tween().tween_property(node, "scale", Vector3.ONE, 2.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		shown[spot] = [key, node]
	var empty := PLOTS.filter(func(spot: String) -> bool: return shown.get(spot, [""])[0] == "")
	_trowel(s, empty)
	for spot: String in PLOTS:  # People pass beside what stands there. The hollows with nothing in them are open sand.
		if spot in empty.slice(1) and not all.has(spot):
			s.landing().growing.erase(s.spot(spot))
		else:
			s.landing().growing[s.spot(spot)] = true


## It stands in the first empty bed, and moves on to the next when that one has been planted.
static func _trowel(s: Shore, empty: Array) -> void:
	var node: Node3D = s.extras.get("trowel")
	if node == null:
		var m := MeshKit.new(5)
		DuneModels.trowel(m, Vector3.ZERO)
		node = s._look.put_mesh(m.mesh(), s)
		s.extras.trowel = node
		if s.is_far or (s.get_parent() as Shore).is_far:
			s._look.set_far(node)
	node.visible = not empty.is_empty()
	if node.visible:
		node.position = s.at(s.spot(empty[0]))
