class_name CleaningStage
extends Node3D
## What came out of the sea, on the workbench: the find with its crust, what falls off it, and how it looks mended. The page
## over it is play/cleaning.gd, and the rules are in core/sea_finds.gd. It is a child of the bench. Its middle is where the
## find stands, and its floor is the top of the bench.

const GRAINS := 110
const DROPS := 46
const FALLS := 5.2  ## Metres a second, every second. Less than outside, so that there is time to see it.
const EDGE := 0.31  ## From here to the front edge of the bench, and to the back.
const ENDS := [-0.60, 1.14]  ## And to its ends.
const FLOOR := -0.80
const BRUSH := 0.65  ## Half as wide as a finger rubs, in squares.
const DAB := 1.75  ## A touch without a drag takes more with it.
const TURNS := 0.85  ## As far as it turns to either side while it is covered.
const WIDEST := 0.50  ## What is larger is drawn smaller, and small things a little larger.
const TALLEST := 0.44
const SAND := [Color("b89a72"), Color("a18560"), Color("d2b688")]


## Many small things that fall, land and are gone after a while, drawn as one.
class Falling extends MultiMeshInstance3D:
	var at := PackedVector3Array()
	var going := PackedVector3Array()
	var left := PackedFloat32Array()
	var large := PackedFloat32Array()
	var lies := 1.0  ## Seconds it lies there.
	var next := 0
	var busy := false

	func _init(mesh: Mesh, paint: Material, count: int, stays: float) -> void:
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = count
		multimesh.visible_instance_count = 0
		material_override = paint
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
		lies = stays
		at.resize(count)
		going.resize(count)
		left.resize(count)
		large.resize(count)

	func add(from: Vector3, way: Vector3, size: float) -> void:
		at[next] = from
		going[next] = way
		left[next] = lies
		large[next] = size
		next = (next + 1) % at.size()
		multimesh.visible_instance_count = at.size()
		busy = true

	func step(dt: float) -> void:
		if not busy:
			return
		busy = false
		for i in at.size():
			if left[i] <= 0.0:
				multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
				continue
			busy = true
			var on_top := CleaningStage.is_over_bench(at[i]) and at[i].y > -0.03
			if on_top and at[i].y <= 0.004 and going[i].y <= 0.0:
				at[i].y = 0.004
				going[i] = going[i].lerp(Vector3.ZERO, 1.0 - exp(-dt * 14.0))
				left[i] -= dt
			else:
				going[i].y -= CleaningStage.FALLS * dt
				at[i] += going[i] * dt
				if at[i].y < CleaningStage.FLOOR:
					left[i] = 0.0
			multimesh.set_instance_transform(i, Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), i * 2.4).scaled(Vector3.ONE * large[i] * smoothstep(0.0, 0.4, left[i])), at[i]))
		if not busy:
			multimesh.visible_instance_count = 0


static var _bare := {}

var game: Node
var it := {}  ## The lump: core/sea_finds.gd.
var still := false  ## With less movement, nothing hops or swings.
var front := 0.0  ## The turn that shows its front to whoever is looking.
var turned := 0.0  ## How far the player has turned it from there.
var _holds := Node3D.new()  ## Turns, and carries the find.
var _find := MeshInstance3D.new()
var _crust: LumpModels.Crust
var _gleam := ShaderMaterial.new()
var _sand: Falling
var _wet: Falling
var _off := []  ## Barnacles and weed on their way: {node, going, spin, lies, weed, large, hit}.
var _box := AABB()  ## Of the find, with its crust.
var _sides := {}  ## Part to the turn that shows it.
var _drawn := ""
var _heard := 0.0
var _rng := RandomNumberGenerator.new()


static func is_over_bench(at: Vector3) -> bool:
	return absf(at.z) < EDGE and at.x > ENDS[0] and at.x < ENDS[1]


func _init(main: Node, lump: Dictionary, faces: float) -> void:
	game = main
	it = lump
	front = faces
	still = game.view.still


func _ready() -> void:
	add_child(_holds)
	_holds.add_child(_find)
	_find.material_override = game.look.paint
	_gleam.shader = load("res://look/shaders/gleam.gdshader")
	var grain := MeshKit.new(4)
	grain.stuff = "soil"
	grain.ball(Vector3.ZERO, Vector3(1.0, 0.6, 0.8), SAND[0], 6, 4, 0.2)
	_sand = Falling.new(grain.mesh(), game.look.paint, GRAINS, 2.2)
	var drop := MeshKit.new(5)
	drop.stuff = "eye"
	drop.ball(Vector3.ZERO, Vector3(0.7, 1.0, 0.7), Color("9fdbe6"), 7, 5)
	_wet = Falling.new(drop.mesh(), game.look.paint, DROPS, 0.5)
	add_child(_sand)
	add_child(_wet)
	_show_look("")
	_box = _find.mesh.get_aabb()
	if not SeaFinds.is_clean(it):
		_crust = LumpModels.Crust.over(_find.mesh, it, game.look)
		_holds.add_child(_crust)
		_crust.show_rubbed(it.rubbed, true)
		_box = _box.merge(_around(_crust, _crust))
	var fits := minf(WIDEST / maxf(_box.size.x, 0.05), TALLEST / maxf(_box.size.y, 0.05))
	_holds.scale = Vector3.ONE * clampf(fits, 0.25, 1.35)
	_holds.rotation.y = front


static func _around(node: Node, top: Node3D) -> AABB:
	var out := AABB()
	for each: Node in node.find_children("*", "VisualInstance3D", true, false):
		var place := Transform3D.IDENTITY
		var up: Node = each
		while up != top:
			place = (up as Node3D).transform * place
			up = up.get_parent()
		var box: AABB = place * (each as VisualInstance3D).get_aabb()
		out = box if out.size == Vector3.ZERO else out.merge(box)
	return out


# --- Where it is --------------------------------------------------------------------------------------------------


## The middle of it, in the world.
func middle() -> Vector3:
	return _holds.global_transform * _box.get_center()


## How high it stands, in metres.
func tall() -> float:
	return _box.end.y * _holds.scale.y


## Where it is on the screen: its middle, and how far it reaches from there.
func on_screen() -> Rect2:
	var out := Rect2(game.view.unproject_position(middle()), Vector2.ZERO)
	for i in 8:
		out = out.expand(game.view.unproject_position(_holds.global_transform * _box.get_endpoint(i)))
	return out


## The point of it under a point of the screen, in its own measure, or Vector3.INF. Beside the crust, and once that is off,
## it is taken for a round thing of its size and `grown` times that, because a finger is not so exact.
func _under(at: Vector2, grown := 1.0) -> Vector3:
	if _crust:
		var on := _crust.meets(game.view.project_ray_origin(at), game.view.project_ray_normal(at))
		if on != Vector3.INF:
			return on
	var back := _holds.global_transform.affine_inverse()
	var half := _box.size * 0.5
	var from: Vector3 = (back * game.view.project_ray_origin(at) - _box.get_center()) / half
	var way: Vector3 = (back.basis * game.view.project_ray_normal(at) / half).normalized()
	var near := -from.dot(way)
	var gap := (from + way * near).length()
	if gap > grown:
		return Vector3.INF
	return (from + way * (near - sqrt(maxf(0.0, 1.0 - gap * gap)))) * half / maxf(1.0, gap) + _box.get_center()


# --- Rubbing ------------------------------------------------------------------------------------------------------


## The squares under a finger that went from one point of the screen to another. `reach` is how far it rubs to every side.
func cells(from: Vector2, to: Vector2, reach: float) -> Array:
	if _crust == null:
		return []
	var here := on_screen()
	var steps := clampi(ceili(from.distance_to(to) / maxf(6.0, here.size.x / SeaFinds.ACROSS * 0.7)), 1, 8)
	var square := _box.size / Vector3(SeaFinds.ACROSS, SeaFinds.DOWN, 1.0)
	var out := {}
	for i in range(0 if from == to else 1, steps + 1):
		var p := _under(from.lerp(to, i / float(steps)), 1.35)
		if p == Vector3.INF:
			continue
		out[_crust.cell_at(p)] = true
		for ring: float in ([1.0] if reach < 1.0 else [0.5, 1.0]):
			for k in 10:
				out[_crust.cell_at(p + Vector3(cos(k * TAU / 10.0) * square.x, sin(k * TAU / 10.0) * square.y, 0.0) * reach * ring)] = true
		if from == to:
			break
	out.erase(-1)
	return out.keys()


## A finger went over these squares. Returns what SeaFinds.rub() says came of it.
func rub(squares: Array, at: Vector2) -> Dictionary:
	var fresh := squares.filter(func(c: int) -> bool: return not SeaFinds.is_rubbed(it, c))
	var got := SeaFinds.rub(game.sim, squares)
	if fresh.is_empty() or _crust == null:
		return got
	for i: int in got.off:
		_let_fall(i, got.clean)
	_crust.show_rubbed(it.rubbed)
	for i in mini(3 + fresh.size() * 2, 18):
		_grain(_holds.transform * _crust.middle_of(fresh[i % fresh.size()]), 0.35)
	_heard += fresh.size()
	if _heard >= 2.0:
		_heard = 0.0
		game.sound.effect("brush", 1.25 + 0.4 * SeaFinds.how_clean(it) + _rng.randf_range(-0.06, 0.06), 0.55)
		game.buzz(0.08)
	return got


func _grain(from: Vector3, spread: float) -> void:
	var toward := Vector3(sin(front), 0, cos(front))
	_sand.add(from + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 0.03,
			toward * _rng.randf_range(0.10, 0.34) + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.0, 1.2), _rng.randf_range(-1, 1)) * spread, _rng.randf_range(0.004, 0.011))


## One barnacle hops off, or a strand of weed slips down.
func _let_fall(i: int, with_the_rest: bool) -> void:
	var node := _crust.bit(i)
	if node == null:
		return
	var about: Dictionary = SeaFinds.bits(it)[i]
	node.reparent(self)
	var out := node.position - _holds.position - Vector3(0, _box.get_center().y * _holds.scale.y, 0)
	out.y = 0.0
	out = (out.normalized() + Vector3(sin(front), 0, cos(front))).normalized()
	var hop := 0.0 if still else (0.35 if about.weed else _rng.randf_range(0.9, 1.35))
	_off.append({"node": node, "going": out * _rng.randf_range(0.25, 0.48) + Vector3(0, hop, 0), "spin": Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * (0.0 if still else 1.5 if about.weed else 9.0),
		"weed": about.weed, "large": node.scale, "lies": 1.1 if about.weed else 0.8, "hit": 0, "wait": _rng.randf() * 0.25 if with_the_rest else 0.0})
	if with_the_rest:
		return
	if about.weed:
		game.sound.effect("rustle", 1.4, 0.4)
		game.buzz(0.1)
	else:
		game.sound.effect("pick", 1.25 + _rng.randf() * 0.4 - 0.3 * about.big, 0.6)
		game.buzz(0.22)


func _step_off(dt: float) -> void:
	for each: Dictionary in _off.duplicate():
		var node: Node3D = each.node
		if not is_instance_valid(node):
			_off.erase(each)
			continue
		if each.wait > 0.0:
			each.wait -= dt
			continue
		var on_top := is_over_bench(node.position) and node.position.y > -0.05
		each.going.y -= FALLS * (0.45 if each.weed else 1.0) * dt
		node.position += each.going * dt
		node.rotation += each.spin * dt
		if on_top and node.position.y < 0.008 and each.going.y < 0.0:
			node.position.y = 0.008
			if not each.weed and not still and each.hit < 3 and each.going.y < -0.35:  # It bounces, lower each time, and rolls on.
				if each.hit < 2:
					game.sound.effect("tap", 1.9 + _rng.randf() * 0.4, 0.22 / (1 + each.hit))
				each.hit += 1
				each.going.y *= -0.42
				each.spin *= 0.7
			else:
				each.going.y = 0.0
				var rolls := exp(-dt * (9.0 if each.weed or still else 0.9))
				each.going.x *= rolls
				each.going.z *= rolls
				each.spin = Vector3.ZERO if each.weed or still else each.spin
				if Vector2(each.going.x, each.going.z).length() < 0.12 or each.weed or still:
					each.lies -= dt
		node.scale = each.large * clampf(each.lies / 0.3, 0.001, 1.0)
		if each.lies <= 0.0 or node.position.y < FLOOR:
			node.queue_free()
			_off.erase(each)


## Whatever still sits on it drops off by itself, water runs over it, and there it is. `then` is called when it can be seen.
func come_clean(then: Callable) -> void:
	var crust := _crust
	_crust = null
	if crust:
		crust.drop_all()
	var half := _box.size * 0.5
	for i in 60:
		var a := _rng.randf() * TAU
		var y := _rng.randf_range(-0.8, 0.9)
		var r := sqrt(1.0 - y * y)
		_grain(_holds.transform * (_box.get_center() + Vector3(cos(a) * r, y, sin(a) * r) * half), 0.25)
	game.sound.effect("sand_wood", 0.85, 0.8)
	game.buzz(0.4)
	var t := create_tween()
	t.tween_interval(0.75)
	t.tween_callback(func() -> void:
		if is_instance_valid(crust):
			crust.queue_free()
		game.sound.effect("pour", 1.15, 0.7)
		for i in DROPS:
			var a := _rng.randf() * TAU
			var r := _rng.randf_range(0.2, 1.0)
			_wet.add(_holds.transform * (_box.get_center() + Vector3(cos(a) * r, 0, sin(a) * r) * half + Vector3(0, half.y * _rng.randf_range(0.7, 1.6), 0)), Vector3(cos(a), 0, sin(a)) * 0.12 * r, _rng.randf_range(0.006, 0.012)))
	gleam(t, Color(0.55, 0.85, 1.0), Vector3.DOWN, 0.8)
	t.tween_callback(func() -> void: game.sound.effect("splash", 1.4, 0.35))
	t.tween_callback(then)


## A band of light goes over it once.
func gleam(t: Tween, tint: Color, way: Vector3, seconds: float) -> void:
	t.tween_callback(func() -> void:
		var box := _find.mesh.get_aabb()
		var long := maxf(0.01, absf(way.normalized().dot(box.size)))
		_gleam.set_shader_parameter("way", way.normalized() / long)
		_gleam.set_shader_parameter("from", box.get_center() - way.normalized() * long * 0.5)
		_gleam.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		_find.material_overlay = _gleam)
	t.tween_method(func(k: float) -> void: _gleam.set_shader_parameter("at", k), -0.25, 1.25, seconds)
	t.tween_callback(func() -> void: _find.material_overlay = null)


# --- Mending ------------------------------------------------------------------------------------------------------


## What each part is made of so far, for the drawing. The one being chosen is seen where it goes: `part`.
func _made_of(part: String) -> Dictionary:
	var of := {}
	for p: Dictionary in SeaFinds.parts(it.id):
		of[p.part] = it.look.get(p.part, "")
		if p.part == part and p.get("inside", false):
			of.open = true
	if it.look.has("polish"):
		of.polish = it.look.polish
	return of


static func _mesh(id: String, of: Dictionary) -> MeshKit:
	var m := MeshKit.new()
	FurnitureModels.SETS.finds.draw(m, id, of)
	return m


## A small picture of one, for `game.hud.thumbs`: whole under "find:" and its id, or as it came out of the sand under "bare:".
static func paint(game: Node, id: String, whole := true) -> void:
	var key := ("find:" if whole else "bare:") + id
	if game.hud.thumbs.has(key):
		return
	var mesh: ArrayMesh = _mesh(id, FurnitureModels.SETS.finds.USUAL.get(id, {})).mesh() if whole else bare(id)
	var box := mesh.get_aabb()
	await Thumbs.add(game.hud.thumbs, game.look, game, key, [[mesh], maxf(box.size.x, box.size.y) * 1.25, box.size.y], null)


## A find with everything still missing, for wherever else it is seen.
static func bare(id: String) -> ArrayMesh:
	if not _bare.has(id):
		var of := {}
		for p: Dictionary in SeaFinds.parts(id):
			of[p.part] = ""
		_bare[id] = _mesh(id, of).mesh()
	return _bare[id]


func _show_look(part: String) -> void:
	var of := _made_of(part)
	var key := JSON.stringify(of)
	if key == _drawn:
		return
	_drawn = key
	_find.mesh = _mesh(it.id, of).mesh()


## The find as it would be with what has been chosen, turned so that this part can be seen. `anew` when that has just changed.
func show_part(part: String, anew := false) -> void:
	_show_look(part)
	if part != "" and part != "polish":
		if not _sides.has(part):
			_sides[part] = _side_of(part)
		if not anew:
			turned = _sides[part]
	elif not anew:
		turned = 0.0
	if anew and not still:
		var t := create_tween()
		t.tween_property(_find, "scale", Vector3.ONE, 0.24).from(Vector3(1.05, 0.93, 1.05)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## How far it has to turn for a part to face whoever is looking: worked out from what is there with it and not without it.
func _side_of(part: String) -> float:
	var about: Dictionary = SeaFinds.parts(it.id).filter(func(p: Dictionary) -> bool: return p.part == part)[0]
	var of := {}
	for p: Dictionary in SeaFinds.parts(it.id):
		of[p.part] = ""
	if about.get("inside", false):
		of.open = true
	var bare := {}
	for p in _mesh(it.id, of).points:
		bare[Vector3i(p * 2000.0)] = true
	of[part] = about.of.keys()[0]
	var sum := Vector3.ZERO
	var many := 0
	var all := _mesh(it.id, of).points
	for p in all:
		if not bare.has(Vector3i(p * 2000.0)):
			sum += p
			many += 1
	if many == 0 or many > all.size() * 0.6:
		return 0.0
	sum = sum / many - _box.get_center()
	if Vector2(sum.x, sum.z).length() < 0.12 * maxf(_box.size.x, _box.size.z):
		return 0.0
	return clampf(-atan2(sum.x, sum.z), -2.3, 2.3) * 0.8


## The parts settle into place, and it catches the light. `then` once it is all there.
func settle(then: Callable) -> void:
	if SeaFinds.all()[it.id].has("opens"):
		_lid_up(then)
		return
	_show_look("")
	turned = 0.0
	var t := create_tween()
	if not still:
		t.tween_property(_find, "position:y", 0.055, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_property(_find, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		game.sound.effect("clink", 0.9, 0.7)
		game.buzz(0.5))
	if not still:
		t.tween_property(_find, "scale", Vector3.ONE, 0.25).from(Vector3(1.06, 0.92, 1.06)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	gleam(t, Color(1.0, 0.86, 0.55), Vector3(1, 0.45, 0), 0.75)
	t.tween_callback(then)


## Something with a lock is opened: it shakes a little, and then its lid is up.
func _lid_up(then: Callable) -> void:
	turned = 0.0
	var t := create_tween()
	game.sound.effect("clink", 1.5, 0.5)
	if not still:
		t.tween_method(func(k: float) -> void: _find.rotation.z = 0.05 * sin(k * TAU * 2.0) * (1.0 - k), 0.0, 1.0, 0.45)
	else:
		t.tween_interval(0.45)
	t.tween_callback(func() -> void:
		_drawn = ""
		_find.mesh = _mesh(it.id, {"open": true}).mesh()
		game.sound.effect("clink", 0.9, 0.7)
		game.buzz(0.5))
	gleam(t, Color(1.0, 0.86, 0.55), Vector3(1, 0.45, 0), 0.75)
	t.tween_callback(then)


## What was in it comes up out of it, and goes into the satchel. The rest stays on the bench.
func hand_over_what_was_in(keepsake: String) -> void:
	var flying := Node3D.new()
	game.add_child(flying)
	flying.global_position = _holds.global_transform * Vector3(0, 0.05, 0)
	var node: MeshInstance3D = game.look.put_mesh(FoodModels.keepsake(keepsake), flying)
	node.scale = Vector3.ONE * 0.6
	node.rotation.y = global_rotation.y + front
	var up := create_tween()
	up.tween_property(flying, "position:y", flying.position.y + 0.22, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	up.tween_interval(1.4)
	up.tween_callback(func() -> void: game.into_satchel(flying, flying.queue_free))
	flying.tree_exiting.connect(up.kill)


## Off the bench and into the satchel.
func hand_over() -> void:
	var flying := Node3D.new()
	game.add_child(flying)
	flying.global_position = _holds.global_position
	_find.reparent(flying)
	game.into_satchel(flying, flying.queue_free)


# --- Every frame --------------------------------------------------------------------------------------------------


func turn_by(by: float) -> void:
	turned += by
	if _crust:  # Its back has nothing to rub.
		turned = clampf(turned, -TURNS, TURNS)


func _process(dt: float) -> void:
	_holds.rotation.y = lerp_angle(_holds.rotation.y, front + turned, 1.0 if still else 1.0 - exp(-dt * 9.0))
	_sand.step(dt)
	_wet.step(dt)
	_step_off(dt)
