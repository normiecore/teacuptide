class_name Suds
extends Pastime
## Washing clothes in the ferry bucket, a bath, the tin bath or the rain barrel. A thumb goes round in the water, or touches it, and
## the suds rise and the marks go. Left half way, whatever the player had on is on again, and the rest is in the sewing basket. Begun by play/wash_day.gd.

const WATER := {"ferry_bucket": [0.52, 0.31, 0.31], "tin_bath": [0.31, 0.36, 0.22], "bath_tub": [0.74, 0.56, 0.26], "rain_barrel": [0.87, 0.25, 0.25]}  ## How high the water is, and how far it reaches.
const ROUND := 1500.0  ## Points a thumb slides for the whole wash.
const TAP := 0.09
const BUBBLES := 7
const WITH_SOAP := 16
const SNAP_EVERY := 3.4  ## Seconds from one bubble that a small crab gets to the next, or a little more.
const OVER := 2.2  ## Seconds a bubble takes to drift over to it.

var words: Dictionary
var done := 0.0  ## 0 to 1.
var clean := false
var _tub := {}
var _uids := []
var _soap := {}  ## The bar it is washed with, or {}.
var _root: Node3D
var _foam: Node3D
var _turning: Node3D
var _cloth: Array[Node3D] = []
var _bubbles: Array[Node3D] = []
var _spin := 0.0
var _time := 0.0
var _pressed := Vector2.ZERO
var _slid := 0.0
var _heard := 0.0
var _crabs: Array[SmallCrabs.Pal] = []  ## Come for the bubbles.
var _stray := {}  ## The bubble on its way to one of them: {node, to, from, t}.
var _stray_in := SNAP_EVERY
var _turn := 0
var popped := 0


func begin() -> void:
	words = game.words.laundry


func prepare(tub: Dictionary, uids: Array, soap := {}) -> void:
	_soap = soap
	_tub = tub
	_uids = uids


func began() -> void:
	done = 0.0
	clean = false
	_spin = 0.0
	if game.sim.by_uid(int(_tub.get("uid", -1))).is_empty() or not game.home.things.has(int(_tub.uid)) or _uids.is_empty():
		leave.call_deferred()
		return
	# What the player has on stays theirs until it is clean. Left half way, or with the game closed, they still have it on.
	game.dressing.off = _uids.filter(func(uid: int) -> bool: return Wardrobe.by_uid(game.sim, uid).get("at") == "worn")
	Laundry.undress(game.sim, _uids.filter(func(uid: int) -> bool: return uid not in game.dressing.off))
	game.dressing.refresh()
	game.home.refresh()
	_make()
	popped = 0
	_stray_in = SNAP_EVERY
	_crabs = game.crabs.come_and_look(Sim.tile_of(_tub), 90.0)
	var far: float = 4.4 + 5.2 * WATER[_tub.id][1]
	var way: Array = game.close.clearest(_between(), _side() + game.crab.yaw(), 0.62, far)
	look_from = {"at": _between, "yaw": wrapf(way[0] - game.crab.yaw(), -PI, PI), "pitch": way[1], "distance": far, "fov": 40.0, "lift": 0.0, "keeps": [int(_tub.uid)]}
	sound("water", 0.6, 1.0)
	game.sound.effect("cloth", 1.0, 0.7)


## The view takes in the tub and whoever washes, a little nearer the tub.
func _between() -> Vector3:
	if not is_instance_valid(_root):
		return game.person.global_position
	return _root.global_position.lerp(game.person.global_position + Vector3(0, 0.7, 0), 0.38)


## From the side, and a little from across the tub, so that their face shows. Of the two sides, the one nearer the usual view.
func _side() -> float:
	var way: Vector3 = game.person.position - _root.position
	var behind := atan2(way.x, way.z)
	var usual: float = game.view.SHOTS.home.yaw
	var sides := [behind + 1.95, behind - 1.95]
	return sides[0] if absf(angle_difference(sides[0], usual)) < absf(angle_difference(sides[1], usual)) else sides[1]


func ended() -> void:
	game.dressing.off = []
	game.dressing.refresh()
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_stray = {}
	for p in _crabs.filter(_is_about):
		if p.pose == "peer" or not p.path.is_empty():  # Off again soon, each in its own time.
			p.next = {}
			game.crabs.at_home.act(p, [["proud" if popped > 0 else "peer", randf_range(1.0, 2.5)], ["", 0.5]])
	_crabs.clear()
	_cloth.clear()
	_bubbles.clear()
	if game.person.action in ["splash", "tie"]:
		game.person.action = ""
	_gift(true)


## What the crab once put in the bucket waits under the suds.
func _gift(shown: bool) -> void:
	var bucket: Pastime = game.pastimes.named("bucket")
	if bucket != null and is_instance_valid(bucket._shown):
		bucket._shown.visible = shown


func _make() -> void:
	var node: Node3D = game.home.things[int(_tub.uid)]
	var water: Array = WATER[_tub.id]
	_gift(false)
	_root = Node3D.new()
	game.home.add_child(_root)
	_root.position = node.position + Vector3(0, water[0], 0)
	_root.rotation.y = node.rotation.y
	_turning = Node3D.new()
	var oval := Node3D.new()  # It turns as a circle and is drawn as wide as the tub.
	oval.scale = Vector3(water[1], minf(water[1], water[2]), water[2])
	_root.add_child(oval)
	oval.add_child(_turning)
	var m := MeshKit.new(12)
	for i in 30:
		var a := i * 2.4
		var r := 0.86 * sqrt((i + 0.4) / 30.0)
		var big := (0.17 if _soap.is_empty() else 0.23) + 0.05 * (i * 7 % 4)
		m.ball(Vector3(cos(a) * r, 0.16 + 0.30 * (1.0 - r) + 0.04 * (i % 3), sin(a) * r), big, Color("ffffff").lerp(Color("cfe6ee"), 0.7 * float(i % 4 == 1)), 8, 6)
	_foam = game.look.put(m, _turning, Vector3.ZERO, false)
	for k in _uids.size():
		var holder := Node3D.new()
		_root.add_child(holder)
		holder.set_meta("uid", _uids[k])
		_cloth.append(holder)
	_show_cloth()
	for i in WITH_SOAP if not _soap.is_empty() else BUBBLES:
		var b := MeshKit.new(4)
		b.ball(Vector3.ZERO, 0.035 + 0.008 * (i % 3), Color("dff3f6"), 9, 6)
		_bubbles.append(game.look.put(b, _root, Vector3.ZERO, false))


func _show_cloth() -> void:
	for holder in _cloth:
		for old in holder.get_children():
			old.queue_free()
		var worn := Wardrobe.look_of(Wardrobe.by_uid(game.sim, holder.get_meta("uid")))
		worn.wet = 2
		var mesh := ClothesModels.as_it_is(ClothesModels.hung(worn.id, worn.dye), worn)
		var box := mesh.get_aabb()
		var node: Node3D = game.look.put_mesh(mesh, holder)
		var small: float = 1.15 * minf(WATER[_tub.id][1], WATER[_tub.id][2]) / maxf(box.size.x, box.size.y)
		node.scale = Vector3.ONE * small  # Its middle floats, and nothing of it reaches the sides.
		node.position = -box.get_center() * small


# --- Every frame ----------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not on or not is_instance_valid(_root):
		return
	if game.sim.by_uid(int(_tub.uid)).is_empty():
		leave()
		return
	_time += dt
	_spin = lerpf(_spin, 0.0, 1.0 - exp(-dt * 1.8))
	var still: bool = game.view.still
	_turning.rotation.y += _spin * dt * (0.3 if still else 1.0)
	_foam.scale = Vector3(1, 1, 1) * lerpf(0.12, 1.0, smoothstep(0.0, 0.75, done))
	var water: Array = WATER[_tub.id]
	for k in _cloth.size():
		var a := _turning.rotation.y * 0.8 + k * TAU / _cloth.size() + 0.6
		var lift := smoothstep(0.86, 1.0, done) * 0.16
		_cloth[k].position = Vector3(cos(a) * water[1] * 0.36, 0.20 + lift + 0.03 * sin(_time * 2.0 + k), sin(a) * water[2] * 0.36)
		_cloth[k].rotation = Vector3(-1.2, -a, 0.25 * sin(_time * 1.3 + k))
	for i in _bubbles.size():
		var t := fposmod(_time * 0.22 + i * 0.618, 1.0)
		_bubbles[i].visible = done > 0.12 and not still
		_bubbles[i].position = Vector3(water[1] * 0.8 * sin(i * 2.4 + t), 0.15 + 0.95 * t, water[2] * 0.8 * cos(i * 2.4))
		_bubbles[i].scale = Vector3.ONE * maxf(0.01, sin(t * PI))
	_let_one_go(dt)
	if not game.walker.is_walking():
		game.person.action = "splash" if absf(_spin) > 0.6 and not clean else ""
		game.person.look_at_point(_root.global_position, 0.5)


func _is_about(p: SmallCrabs.Pal) -> bool:
	return is_instance_valid(game.crabs.at_home) and p in game.crabs.at_home.pals and not p.held


## Now and then a bubble drifts over to one of the small crabs, which snaps at it.
func _let_one_go(dt: float) -> void:
	if not _stray.is_empty():
		_stray.t += dt / OVER
		var p: SmallCrabs.Pal = _stray.to
		if not _is_about(p) or not p.path.is_empty():
			_stray.node.queue_free()
			_stray = {}
			return
		var to: Vector3 = _root.to_local(p.middle() + Vector3(0, 0.34 * p.size(), 0))
		var t: float = minf(_stray.t, 1.0)
		_stray.node.position = (_stray.from as Vector3).lerp(to, smoothstep(0.0, 1.0, t)) + Vector3(0, 0.35 * sin(t * PI), 0)
		_stray.node.scale = Vector3.ONE * minf(1.6, 0.3 + 4.0 * t)
		if t >= 0.72 and p.whole.playing() != "snip":
			p.whole.play("snip")
		if t >= 1.0:
			_stray.node.queue_free()
			_stray = {}
			popped += 1
			p.squash = 0.6
			p.joy = maxf(p.joy, 0.5)
			game.sound.effect("bubble", randf_range(1.2, 1.5), 0.4)
		return
	_stray_in -= dt
	var there := _crabs.filter(func(p: SmallCrabs.Pal) -> bool: return _is_about(p) and p.pose == "peer" and p.path.is_empty() and p.hop.is_empty())
	if _stray_in > 0.0 or done < 0.12 or there.is_empty() or game.view.still:
		return
	_stray_in = SNAP_EVERY * randf_range(0.8, 1.4)
	_turn += 1
	var p: SmallCrabs.Pal = there[_turn % there.size()]
	var b := MeshKit.new(4)
	b.ball(Vector3.ZERO, 0.045, Color("dff3f6"), 9, 6)
	var from := Vector3(0, 0.30, 0)
	_stray = {"node": game.look.put(b, _root, from, false), "to": p, "from": from, "t": 0.0}
	game.crabs.at_home.look_at_spot(p, _root.global_position + Vector3(0, 0.4, 0), OVER)


func _swirl(by: float, way: float) -> void:
	if clean or not is_instance_valid(_root):
		return
	done = minf(done + by, 1.0)
	_spin = clampf(_spin + way * by * 26.0, -7.0, 7.0)
	_heard += by
	if _heard > 0.13:
		_heard = 0.0
		game.sound.effect("bubbles", 0.9 + 0.3 * done, 0.35)
		game.buzz(0.08)
	if done >= 1.0:
		_come_clean()


func _come_clean() -> void:
	clean = true
	var plant: String = game.wash_day.use_flower(int(_tub.uid))
	if not _soap.is_empty():  # A flower in the water is stronger than the one in the soap.
		var scent := Soap.use(game.sim, _soap)
		plant = scent if plant == "" else plant
		_soap = {}
		game.home.refresh()
	Laundry.undress(game.sim, _uids)
	game.dressing.off = []
	Laundry.wash(game.sim, _uids, game.clock.now(), plant)
	_show_cloth()
	sound("water", 0.8, 1.2)
	game.buzz(0.4)
	for i in 3:
		note(12 + [0, 4, 7][i], 0.3)
	game.person.be_glad(2.0)
	var first: bool = not game.sim.seen("washed")
	game.sim.mark_seen("washed")
	if game.wash_day.somewhere().is_empty():
		say(words.no_line, 5.0)
	elif plant != "":
		say((words.scented as String).format({"flower": str(game.content.plants[plant].name).to_lower()}), 4.0)
	elif first:
		say(words.about_flowers, 5.0)
	game.save()


# --- A thumb --------------------------------------------------------------------------------------------------------------


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_pressed = event.position
		_slid = 0.0
	elif event is InputEventScreenDrag:
		var by: Vector2 = event.position - _pressed
		_pressed = event.position
		_slid += by.length()
		if _slid > game.TAP_SLIP and is_instance_valid(_root):
			var out: Vector2 = event.position - game.view.unproject_position(_root.global_position)
			_swirl(by.length() / ROUND, 1.0 if out.cross(by) <= 0.0 else -1.0)
	elif event is InputEventScreenTouch and _slid <= game.TAP_SLIP and not event.canceled:
		_swirl(TAP, 1.0)


func next_step() -> Dictionary:
	if clean:
		return step_of("hang", _hang) if not game.wash_day.somewhere().is_empty() else {}
	return step_of("swirl", Callable(), {"id": "suds"})


func _hang() -> void:
	leave()
	game.wash_day.hang_up()


func trail() -> Dictionary:
	if clean or not is_instance_valid(_root) or done > 0.25:
		return {}
	var middle: Vector2 = game.view.unproject_position(_root.global_position)
	var path := PackedVector2Array()
	for i in 13:
		path.append(middle + Vector2(cos(i * TAU / 14.0), sin(i * TAU / 14.0)) * 70.0)
	return {"id": "suds", "path": path, "any": true}
