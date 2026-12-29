class_name Field
extends Node3D
## One of the three fields as it is seen: turned earth, what grows in it and what stands about to work it with. The rules
## are in core/fields.gd, and a touch goes through play/field.gd. All its plants are one Crowd and all its beds another, so
## that a large field costs a phone little more than a small one, and only what has changed is made again.

const SIZE := {"long_sand": 0.88, "dunes": 0.88, "grass_shoulder": 0.80}  ## Beside the same plant at home.
const BROAD := {"banana": 0.7, "coconut": 0.7, "pandanus": 0.75, "banksia": 0.8, "lilly_pilly": 0.8, "mango": 0.8, "fig": 0.8, "lychee": 0.8, "starfruit": 0.8, "papaya": 0.8, "quince": 0.8, "beach_hibiscus": 0.7, "tree_fern": 0.7, "tea_tree": 0.75}  ## These would hang over the next bed.
const FINE := 0.014  ## How far a plant may be from its full shape, in metres.
const TALL := 1.5  ## Metres. What is taller sinks out of the way when it hides the player, like any tree. The rest stays, or a field would look empty from close by.
const WEED := Vector2i(18, 7)
const GATE := Vector3(-3.4, 0.0, -22.0)  ## In the landing's own space, as everything here is.
const WAY := [Vector2(-3.4, -21.9), Vector2(-3.0, -20.9), Vector2(-1.9, -19.6), Vector2(-1.3, -18.2), Vector2(-1.1, -16.9), Vector2(-0.5, -15.6), Vector2(0.0, -14.9)]
const WILD := {"grass_shoulder": 6}  ## The row from which a field is overgrown until it is ploughed.
const GROWS := 1.6  ## Seconds.

var place := ""
var plough: MeshInstance3D
var trowel: MeshInstance3D
var weed: MeshInstance3D
var gate: MeshInstance3D
var creek: MeshInstance3D
var part: Shore
var _look: Look
var _earth: Crowd  ## The dug beds, and long grass where nobody has ploughed yet.
var _crowd: Crowd
var _was := {}  ## Bed: what it shows.
var _dug := -1
var _plough_whole := -1
var _gate_up := -1
var _blocks := {}


## Which part of the land the field of a landing or a place behind it is on, or null.
static func part_of(shore: Shore, at_place: String) -> Shore:
	if shore == null:
		return null
	if at_place == shore.place:
		return shore.aside if shore.aside else shore
	return shore.inland if shore.inland and shore.inland.place == at_place else null


static func on(of_part: Shore, at_place: String) -> Field:
	var f := Field.new()
	f.name = "field"
	f.place = at_place
	f.part = of_part
	f._look = of_part._look
	of_part.add_child(f)
	f._crowd = Crowd.new(of_part._look)
	f.add_child(f._crowd)
	f._earth = Crowd.new(of_part._look)
	f._earth.flat = true
	f.add_child(f._earth)
	return f


static func tile(at_place: String, b: String) -> Vector2i:
	return Fields.tile_of(at_place, b) + (Shore.ORIGIN[at_place] if at_place == "dunes" else Vector2i.ZERO)


## Where a bed is, in the landing's own space.
func bed_at(b: String) -> Vector3:
	return part.at(tile(place, b))


## The first bed of the next row to be ploughed, where the plough waits, or "".
func next_bed(sim: Sim) -> String:
	var n := Fields.rows(sim, place)
	return Fields.bed(n, 0) if n < Fields.ROWS[place].size() else ""


## Draws everything as it is. `quietly` lets what has changed grow in, for somebody who is standing there.
func show_all(sim: Sim, now: float, quietly := false) -> void:
	_crowd.far = _is_far()
	_earth.far = _crowd.far
	_show_earth(sim)
	for row: int in Fields.ROWS[place].size():
		_show_row(sim, row, now, quietly)
	_show_tools(sim, now, quietly)
	_show_trowel(sim)


func _show_earth(sim: Sim) -> void:
	var n := Fields.rows(sim, place)
	if n == _dug:
		return
	_dug = n
	for row: int in Fields.ROWS[place].size():
		for column: int in Fields.ROWS[place][row]:
			var b := Fields.bed(row, column)
			if row < n:
				var which := posmod(hash(b), FieldShapes.BEDS)
				var on_earth := place == "grass_shoulder"
				_earth.learn("bed %d %s" % [which, on_earth], FieldShapes.bed.bind(which, on_earth))
				_earth.put(b, "bed %d %s" % [which, on_earth], Transform3D(Basis.IDENTITY, bed_at(b)))
			elif row >= WILD.get(place, 99):
				_grow_over(b)


## The beds that grass still stands on.
func overgrown(sim: Sim) -> PackedStringArray:
	var out := PackedStringArray()
	for row in range(maxi(Fields.rows(sim, place), WILD.get(place, 99)), Fields.ROWS[place].size()):
		for column: int in Fields.ROWS[place][row]:
			out.append(Fields.bed(row, column))
	return out


## Grass has grown over the terraces since somebody last ploughed there.
func _grow_over(b: String) -> void:
	ShoulderModels.learn()
	var luck := posmod(hash(b), 1000) / 1000.0
	var id := "long_grass_%d" % (posmod(hash(b), 7) % 3)
	_earth.learn(id, func() -> Array: return Nature._models[id])
	_earth.put(b, id, Transform3D(Basis(Vector3.UP, luck * TAU).scaled(Vector3.ONE * (0.8 + 0.5 * luck)), bed_at(b) + Vector3(luck - 0.5, 0, 0.5 - fmod(luck * 7.0, 1.0)) * 0.5))


## The plough goes through a bed: whatever had grown over it is gone.
func cut(b: String) -> void:
	_earth.drop(b)


static func _key(sim: Sim, at_place: String, b: String, now: float) -> String:
	var at := Fields.stage(sim, at_place, b, now)
	return "" if at < 0 else "%s %d %d" % [Fields.beds(sim, at_place)[b].id, at, int(Fields.has_gift(sim, at_place, b, now))]


func _show_row(sim: Sim, row: int, now: float, quietly: bool) -> void:
	var ground: Shore = part if part.get_parent() is not Shore else part.get_parent()
	var changed := {}
	for column: int in Fields.ROWS[place][row]:
		var b := Fields.bed(row, column)
		var key := _key(sim, place, b, now)
		if _was.get(b, "") == key:
			continue
		changed[b] = key
		_was[b] = key
		if key == "":
			ground.growing.erase(tile(place, b))
		else:
			ground.growing[tile(place, b)] = true
		if key == "" or quietly:
			_crowd.drop(b)
		else:
			_plant(b, key)
	if not quietly or changed.is_empty():
		return
	# What is new comes up by itself, and joins the others when it is up.
	for b: String in changed:
		if changed[b] == "":
			continue
		var one := Node3D.new()
		add_child(one)
		one.position = bed_at(b)
		var node := _plants([b], [changed[b]])
		node.reparent(one, false)
		node.position = -one.position
		one.scale = Vector3(1.0, 0.1, 1.0)
		var t := one.create_tween()
		t.tween_property(one, "scale", Vector3.ONE, GROWS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_callback(one.queue_free)
	get_tree().create_timer(GROWS - 0.05).timeout.connect(func() -> void:
		if is_inside_tree():
			for b: String in changed:
				if changed[b] != "" and _was[b] == changed[b]:  # Else somebody has picked or dug it up meanwhile.
					_plant(b, changed[b]))


## How large it is, which way it is turned and where it stands.
func _stand(b: String, id: String) -> Transform3D:
	var size: float = SIZE[place] * BROAD.get(id, 1.0)
	return Transform3D(Basis(Vector3.UP, float(hash(b) % 628) / 100.0).scaled(Vector3.ONE * size), bed_at(b) + Vector3(0, 0.03, 0))


## Puts what grows in a bed among the others. A plant and what it bears are one thing to draw.
func _plant(b: String, key: String) -> void:
	var what := key.split(" ")
	_crowd.learn("field " + key, FieldShapes.plant.bind(what[0], int(what[1]), what[2] == "1"), _is_tall(key), FINE / (SIZE[place] * BROAD.get(what[0], 1.0)) * 0.97)  # The same copy as in _join.
	_crowd.put(b, "field " + key, _stand(b, what[0]))


## The plants of these beds, joined, for while they come up: the low ones and any tall ones.
func _plants(beds: Array, keys: Array) -> Node3D:
	var out := Node3D.new()
	add_child(out)
	for tall: bool in [false, true]:
		var some := range(beds.size()).filter(func(i: int) -> bool: return keys[i] != "" and _is_tall(keys[i]) == tall)
		if not some.is_empty():
			_join(out, some.map(func(i: int) -> String: return beds[i]), some.map(func(i: int) -> String: return keys[i]), tall)
	return out


func _is_tall(key: String) -> bool:
	return PlantModels.height(key.get_slice(" ", 0), int(key.get_slice(" ", 1))) * SIZE[place] > TALL


func _join(into: Node3D, beds: Array, keys: Array, tall: bool) -> void:
	var n := Nature.new(part, 40)
	n.feet = false
	for i in beds.size():
		var what: PackedStringArray = keys[i].split(" ")
		var size: float = SIZE[place] * BROAD.get(what[0], 1.0)
		var there := _stand(beds[i], what[0])
		n.put_wild(what[0], int(what[1]), there, FINE / size)
		if what[2] == "1":
			n.put_wild(what[0], int(what[1]), there, FINE / size, true)
	var node := n.finish(_look)[Nature.SINKS]
	into.add_child(node)
	if not tall:
		node.material_override = _look.paint
	Look.lighten_shadow(node)
	_far(node)


func _show_tools(sim: Sim, now: float, quietly: bool) -> void:
	var whole := Fields.has_plough(sim)
	var to := next_bed(sim)
	var here := to != "" and (whole or place == "long_sand")
	if here and _plough_whole != int(whole):
		_plough_whole = int(whole)
		if plough:
			plough.queue_free()
		plough = _look.put_mesh(FieldModels.plough(whole), self)
		_far(plough)
	if plough:
		plough.visible = here
		if here and not plough.has_meta("held"):
			plough.position = bed_at(to)
			plough.rotation = Vector3(0, 0.25, 0) if whole else Vector3(0.5, 0.6, 0)
	if place == "long_sand":
		var lies := Fields.has_weed(sim, now)
		if lies and weed == null:
			weed = _look.put_mesh(FieldModels.weed(), self, part.at(WEED))
			_far(weed)
		if weed:
			weed.visible = lies
	if place == "dunes":
		var up := Fields.has_creek(sim)
		var can := up or Fields.can_let_in(sim)
		if can and _gate_up != int(up):
			_gate_up = int(up)
			if gate:
				gate.queue_free()
			gate = _look.put_mesh(FieldModels.gate(up), self, Vector3(GATE.x, part.floor_at(GATE.x, GATE.z), GATE.z))
			_far(gate)
		if not up and creek:  # The pool goes on standing until the next time somebody comes.
			creek.queue_free()
			creek = null
		if up and creek == null:
			if quietly:
				_run()
			else:
				_draw_creek(1.0)


## It stands in the next empty bed. In the dunes one stands in the old beds first, and there are never two.
func _show_trowel(sim: Sim) -> void:
	var empty := Fields.empty_beds(sim, place)
	var other: Node3D = part.extras.get("trowel")
	var here := not empty.is_empty() and not (other and other.visible)
	if here and trowel == null:
		var m := MeshKit.new(5)
		DuneModels.trowel(m, Vector3.ZERO)
		trowel = _look.put_mesh(m.mesh(), self)
		_far(trowel)
	if trowel:
		trowel.visible = here
		if here:
			trowel.position = bed_at(empty[0])


func _draw_creek(to: float) -> void:
	if creek:
		creek.queue_free()
	creek = _look.put_mesh(FieldModels.creek(WAY, part.floor_at, to), self, Vector3.ZERO, false)
	creek.set_meta("no_shadow", true)
	_far(creek)


## The water finds its way down for the first time.
func _run() -> void:
	_draw_creek(0.05)
	var t := create_tween()
	for i in 12:
		t.tween_interval(0.35)
		t.tween_callback(func() -> void:
			if creek:  # Else the gate has been shut again.
				_draw_creek((i + 1) / 12.0))


## Seen from the crab's back it is drawn like the rest of the land.
func _far(node: MeshInstance3D) -> void:
	if _is_far():
		for each: Node in [node] + node.find_children("*", "GeometryInstance3D", true, false):
			if each is GeometryInstance3D and each.layers != 0:
				_look.set_far(each)


func _is_far() -> bool:
	return part.is_far or (part.get_parent() is Shore and part.get_parent().is_far)
