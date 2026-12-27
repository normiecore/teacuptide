class_name Field
extends Node3D
## One of the three fields as it is seen: turned earth, what grows in it and what stands about to work it with. The rules
## are in core/fields.gd, and a touch goes through play/field.gd. A row is drawn as one, because a phone minds the number
## of things more than their detail, and only what has changed is made again.

const SIZE := {"long_sand": 0.88, "dunes": 0.88, "grass_shoulder": 0.80}  ## Beside the same plant at home.
const BROAD := {"banana": 0.7, "coconut": 0.7, "pandanus": 0.75, "banksia": 0.8, "lilly_pilly": 0.8, "mango": 0.8, "fig": 0.8, "lychee": 0.8, "starfruit": 0.8, "papaya": 0.8}  ## These would hang over the next bed.
const FINE := 0.014  ## How far a plant may be from its full shape, in metres.
const TALL := 1.5  ## Metres. What is taller sinks out of the way when it hides the player, like any tree. The rest stays, or a field would look empty from close by.
const WEED := Vector2i(18, 7)
const GATE := Vector3(-3.4, 0.0, -22.0)  ## In the landing's own space, as everything here is.
const WAY := [Vector2(-3.4, -21.9), Vector2(-3.0, -20.9), Vector2(-1.9, -19.6), Vector2(-1.3, -18.2), Vector2(-1.1, -16.9), Vector2(-0.5, -15.6), Vector2(0.0, -14.9)]
const GROWS := 1.6  ## Seconds.

var place := ""
var plough: MeshInstance3D
var trowel: MeshInstance3D
var weed: MeshInstance3D
var gate: MeshInstance3D
var creek: MeshInstance3D
var part: Shore
var _look: Look
var _earth: MeshInstance3D
var _rows := {}  ## Row: [what it shows, node].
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
	return f


static func tile(at_place: String, b: String) -> Vector2i:
	return Fields.tile_of(at_place, b) + (Shore.ORIGIN[at_place] if at_place == "dunes" else Vector2i.ZERO)


## Where a bed is, in the landing's own space.
func bed_at(b: String) -> Vector3:
	return part.at(tile(place, b))


## The first bed of the next row to be ploughed, where the plough waits, or "".
func next_bed(sim: Sim) -> String:
	var n := Fields.rows(sim, place)
	return Fields.bed(n, 0) if n < Fields.SHAPE[place].y else ""


## Draws everything as it is. `quietly` lets what has changed grow in, for somebody who is standing there.
func show_all(sim: Sim, now: float, quietly := false) -> void:
	_show_earth(sim)
	for row in Fields.SHAPE[place].y:
		_show_row(sim, row, now, quietly)
	_show_tools(sim, now, quietly)
	_show_trowel(sim)


func _show_earth(sim: Sim) -> void:
	var n := Fields.rows(sim, place)
	if n == _dug:
		return
	_dug = n
	if _earth:
		_earth.queue_free()
		_earth = null
	if n == 0:
		return
	var m := MeshKit.new(7)
	for b: String in Fields.ploughed(sim, place):
		DuneModels.bed(m, bed_at(b), place == "grass_shoulder")
	_earth = _look.put(m, self, Vector3.ZERO, false)
	_far(_earth)


static func _key(sim: Sim, at_place: String, b: String, now: float) -> String:
	var at := Fields.stage(sim, at_place, b, now)
	return "" if at < 0 else "%s %d %d" % [Fields.beds(sim, at_place)[b].id, at, int(Fields.has_gift(sim, at_place, b, now))]


func _show_row(sim: Sim, row: int, now: float, quietly: bool) -> void:
	var beds := PackedStringArray()
	var keys := PackedStringArray()
	for column: int in Fields.SHAPE[place].x:
		beds.append(Fields.bed(row, column))
		keys.append(_key(sim, place, beds[column], now))
	var whole := "|".join(keys)
	if _rows.get(row, ["", null])[0] == whole:
		return
	if _rows.has(row) and is_instance_valid(_rows[row][1]):
		_rows[row][1].queue_free()
	var changed := {}
	var ground: Shore = part if part.get_parent() is not Shore else part.get_parent()
	for i in beds.size():
		if _was.get(beds[i], "") != keys[i]:
			changed[beds[i]] = keys[i]
			_was[beds[i]] = keys[i]
			if keys[i] == "":
				ground.growing.erase(tile(place, beds[i]))
			else:
				ground.growing[tile(place, beds[i])] = true
	if not quietly or changed.is_empty():
		_rows[row] = [whole, _plants(beds, keys)]
		return
	# What is new comes up by itself, and joins the others when it is up.
	var still := PackedStringArray()
	for i in beds.size():
		still.append("" if changed.has(beds[i]) else keys[i])
	var others := _plants(beds, still)
	_rows[row] = [whole, others]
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
		if is_inside_tree() and _rows[row][0] == whole:
			if is_instance_valid(_rows[row][1]):
				_rows[row][1].queue_free()
			_rows[row] = [whole, _plants(beds, keys)])


## The plants of these beds, joined: the low ones and any tall ones.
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
		var there := Transform3D(Basis(Vector3.UP, float(hash(beds[i]) % 628) / 100.0).scaled(Vector3.ONE * size), bed_at(beds[i]) + Vector3(0, 0.03, 0))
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
	var landing: Shore = part if part.get_parent() is not Shore else part.get_parent()
	if landing.is_far or part.is_far:
		for each: Node in [node] + node.find_children("*", "GeometryInstance3D", true, false):
			if each is GeometryInstance3D and each.layers != 0:
				_look.set_far(each)
