class_name ClayTouches
extends Node
## What a touch does to a cup, a jug, a jar, a teapot and a fountain from the potter's wheel, on the ground or on a table. The
## rules are in core/clay_things.gd, and play/home/craft.gd has this beside the wheel.
## A piece here is {thing, host, place}: the thing itself, the uid of what stands in the garden, and the place it has on that,
## or -1 when it stands there by itself. Its drawing is made afresh whenever its home changes, so it is asked for each time.

const Models := preload("res://look/models/home/craft.gd")
const Pouring := preload("res://look/models/home/kitchen.gd")
const LOOKS := 1.0  ## Seconds between two looks at what is here.
const SIPPING := 2.4
const IN_HAND := 0.62  ## How large a cup is drawn in the hand, beside one on the ground.
const HEARD := 5.0  ## Metres a fountain is heard from.
const STIRS := [16.0, 34.0]  ## Seconds between two small sounds from a jar somebody lives in, until they have been met.
const STIRS_NEAR := 3.2
const TEA := PotteryModels.TEA
const WATER := Color("8fcbd6")
const LODGER := 0.17  ## How large a very small crab is beside those in the garden.

var game: Node
var set_of: HomeSet  ## The set whose lines are said.
var _busy := {}  ## The uid of a host to when it is free again, by game.time().
var _awake := {}  ## The same for hosts whose parts move, so they aren't joined with what stands still.
var _puffs: Array[MeshInstance3D] = []
var _steams := []  ## {at, left, of}: where steam rises.
var _look_again := 0.0
var _time := 0.0
var _fountains := []
var _stirs := 12.0


func _init(from: HomeSet) -> void:
	set_of = from
	game = from.game


func new_home() -> void:
	_busy.clear()
	_awake.clear()
	_steams.clear()
	_fountains.clear()
	for puff in _puffs:
		puff.visible = false


# --- The pieces -------------------------------------------------------------------------------------------------------


static func standing(thing: Dictionary) -> Dictionary:
	return {"thing": thing, "host": int(thing.uid), "place": -1}


## The drawing of a piece, a child of what stands in the garden, or null if it has gone.
func drawing(piece: Dictionary) -> MeshInstance3D:
	var host: Node3D = game.home.things.get(piece.host)
	if host == null:
		return null
	for part in host.get_children():
		if part is MeshInstance3D and not part.is_queued_for_deletion() and part.get_meta("pot", -1) == piece.place:
			return part
	return null


## Every piece of a kind that stands here now.
func pieces(id: String) -> Array:
	var out := []
	for item: Dictionary in game.sim.state.home.items:
		if item.id == id:
			out.append(standing(item))
		elif item.has("pots"):
			var pots := Shelf.pots(item)
			for place: int in pots:
				if pots[place].id == id:
					out.append({"thing": pots[place], "host": int(item.uid), "place": place})
	return out.filter(func(p: Dictionary) -> bool: return game.home.things.has(p.host))


## Whether a piece is still where it was, now that somebody has walked there.
func _is_there(piece: Dictionary) -> bool:
	var host: Dictionary = game.sim.by_uid(piece.host)
	return drawing(piece) != null and not host.is_empty() and is_same(host if piece.place < 0 else Shelf.pots(host).get(piece.place), piece.thing)


func _is_busy(piece: Dictionary) -> bool:
	return _busy.get(piece.host, -1.0) > game.time()


## Nothing else begins there for a while, and its parts can move.
func _hold(piece: Dictionary, seconds: float) -> void:
	_busy[piece.host] = game.time() + seconds
	_wake(piece.host, seconds)


func _wake(host: int, seconds: float) -> void:
	_awake[host] = maxf(_awake.get(host, 0.0), game.time() + seconds)
	game.home.wake(host)


## Above the middle of a piece, in the world.
func _over(piece: Dictionary, up: float) -> Vector3:
	var part := drawing(piece)
	return part.global_transform * Vector3(0, up, 0)


# --- A touch ----------------------------------------------------------------------------------------------------------


## Returns whether it is one of these.
func touch(thing: Dictionary) -> bool:
	if thing.id == ClayThings.FOUNTAIN:
		set_of.go_to(thing, _fountain.bind(thing))
		return true
	if thing.id not in ClayThings.ON_TABLES:
		return false
	_go(standing(thing))
	return true


## The same for one that stands on a table. `place` is as in Shelf.at.
func touch_on(table: Dictionary, place: int) -> bool:
	var thing := ClayThings.on_table(table, place)
	if thing.is_empty():
		return false
	_go({"thing": thing, "host": int(table.uid), "place": place - int(table.id in Shelf.TABLES)})
	return true


func _go(piece: Dictionary) -> void:
	if _is_busy(piece):
		return
	set_of.go_to(game.sim.by_uid(piece.host), func() -> void:
		if not _is_there(piece) or _is_busy(piece):
			return
		set_of.used(piece.thing)
		match piece.thing.id:
			ClayThings.CUP: _sip(piece)
			ClayThings.JUG: _water(piece)
			ClayThings.JAR: _look_in(piece)
			ClayThings.TEAPOT: _pour(piece)
		, false)


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# --- A cup ------------------------------------------------------------------------------------------------------------


## Up to the mouth and down again. There is always a sip in it, and what a teapot poured is drunk.
func _sip(piece: Dictionary) -> void:
	var person: PersonModel = game.person
	if person.sipping or game.cooking.mouth_full():
		return
	_hold(piece, SIPPING + 0.3)
	var part := drawing(piece)
	part.visible = false
	var look: Dictionary = Models.shape_of(piece.thing).duplicate()
	look.full = true
	person.hold_bowl(game.look, PotteryModels.made(ClayThings.CUP, look))
	var held := person._bowl.get_child(0) as Node3D  # Its handle to the hand.
	held.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * IN_HAND), Vector3.ZERO)
	person.sipping = true
	game.sound.effect("cup", 1.1, 0.4)
	_steam(part.global_transform * Vector3(0, 0.16, 0), 0.8)
	await _pause(0.9)
	game.sound.effect("sip", 1.0, 0.7)
	await _pause(SIPPING - 0.9)
	person.sipping = false
	if game.cooking._bites <= 0.0:  # They may have begun on a dish, and hold that now.
		person.hold_bowl(game.look, null)
	if is_instance_valid(part):
		part.visible = true
		game.home.wake(piece.host)
	if ClayThings.is_full(piece.thing):
		ClayThings.fill(game.sim, piece.thing, false)
		game.home.refresh(true)
	game.sound.effect("cup", 0.95, 0.4)


# --- A jug ------------------------------------------------------------------------------------------------------------


## How a piece is, tipped so far forward about the hand that holds it, and turned to face `yaw` from how it stands.
static func _tipped(piece: Dictionary, rest: Transform3D, tilt: float, up: float, yaw := 0.0) -> Transform3D:
	var hand := PotteryModels.turning(piece.thing.id, Models.shape_of(piece.thing))
	return rest * Transform3D(Basis(Vector3.UP, yaw), Vector3(0, up, 0)) * Transform3D(Basis.IDENTITY, hand) * Transform3D(Basis(Vector3.BACK, -tilt), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -hand)


## Glides from one way of standing to another.
func _glide(part: Node3D, to: Transform3D, seconds: float) -> void:
	var from := part.transform
	part.create_tween().tween_method(func(k: float) -> void: part.transform = from.interpolate_with(to, k), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	await _pause(seconds)


## Waters the thirsty plants right around it. With none of those it is filled, and ready for when there are.
func _water(piece: Dictionary) -> void:
	var host: Dictionary = game.sim.by_uid(piece.host)
	var dry := ClayThings.thirsty(game.sim, game.sim.cells(host.id, Sim.tile_of(host), int(host.turn)))
	var part := drawing(piece)
	var rest := part.transform
	var look := Models.shape_of(piece.thing)
	_hold(piece, 1.6 + 0.3 * dry.size())
	if dry.is_empty():
		var tall := PotteryModels.size_of(ClayThings.JUG, look).y
		var falls: MeshInstance3D = game.look.put_mesh(Pouring.stream(Vector3(0.05, tall + 0.42, 0), Vector3(0, tall * 0.5, 0), WATER), part, Vector3.ZERO, false)
		game.sound.effect("pour", 1.15, 0.6)
		set_of.gesture("pat", 0.9)
		await _pause(0.8)
		if is_instance_valid(falls):
			falls.queue_free()
			game.drip(part.global_transform * Vector3(0, tall, 0))
			game.sound.effect("drip", 1.0, 0.4)
		if not game.sim.seen("said:jug"):
			game.sim.mark_seen("said:jug")
			set_of.say("jug_full", 4.5)
		return
	var middle := part.global_position
	var angle := func(p: Dictionary) -> float:
		var at: Vector3 = game.home.things[int(p.uid)].global_position - middle
		return atan2(at.x, at.z)
	dry.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return angle.call(a) < angle.call(b))  # Round it, like the hand of a clock.
	var ahead := (part.global_basis * Vector3.RIGHT)
	for i in dry.size():
		var to: Node3D = game.home.things.get(int(dry[i].uid))
		if to == null or not is_instance_valid(part):
			break
		var away := to.global_position - middle
		var yaw := wrapf(atan2(-away.z, away.x) - atan2(-ahead.z, ahead.x), -PI, PI)
		await _glide(part, _tipped(piece, rest, 0.95, 0.20, yaw), 0.30 if i == 0 else 0.18)
		var plant := set_of.still(dry[i])
		if not plant.is_empty() and game.sim.care(plant, game.clock.now()):
			game.sound.effect("water" if i % 2 == 0 else "grow", 1.05 + 0.05 * i, 0.7)
			game.home.refresh()
			game.home.pop(int(plant.uid), 0.20)
			game.drip(game.home.things[int(plant.uid)].global_position)
		await _pause(0.12)
	if is_instance_valid(part):
		await _glide(part, rest, 0.28)
		game.sound.effect("place_clay", 1.25, 0.4)


# --- A jar ------------------------------------------------------------------------------------------------------------


## The lid comes off as a piece of its own: [the jar without it, the lid], both in the host's own space.
func _part_lid(piece: Dictionary) -> Array:
	var part := drawing(piece)
	var look := Models.shape_of(piece.thing)
	part.mesh = PotteryModels.opened(ClayThings.JAR, look)
	return [part, game.look.put_mesh(PotteryModels.lid(ClayThings.JAR, look), part)]


func _whole_again(piece: Dictionary, part: Variant, lid: Variant) -> void:
	if is_instance_valid(lid):
		lid.queue_free()
	if is_instance_valid(part):
		part.mesh = PotteryModels.made(ClayThings.JAR, Models.shape_of(piece.thing))
		game.home.wake(piece.host)


func _look_in(piece: Dictionary) -> void:
	_hold(piece, 3.4)
	var there := _part_lid(piece)
	var part: MeshInstance3D = there[0]
	var lid: MeshInstance3D = there[1]
	var size := PotteryModels.size_of(ClayThings.JAR, Models.shape_of(piece.thing))
	var lodger := ClayThings.lodger(piece.thing)
	set_of.gesture("pick", 1.0)
	game.sound.effect("lid", 1.2, 0.5)
	var off := Transform3D(Basis(Vector3.BACK, -0.5), Vector3(size.x * 1.1, size.y * 0.55, 0))
	_glide(lid, off, 0.45)
	await _pause(0.6)
	if lodger != "" and is_instance_valid(part):
		var crab: MeshInstance3D = game.look.put_mesh(SmallCrabModels.get_mesh(lodger, "little"), part, Vector3.ZERO, false)
		var eye: Vector3 = part.to_local(game.view.global_position)
		var rim: float = Pottery.tidy(Models.shape_of(piece.thing)).rings[-1][1] * PotteryModels.grows_of(ClayThings.JAR)
		var big: float = minf(LODGER, rim * 0.95 / 0.40)
		crab.scale = Vector3.ONE * big
		crab.rotation.y = atan2(eye.x, eye.z)
		var low := size.y - 0.62 * big
		crab.position.y = low - 0.10
		var t := crab.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(crab, "position:y", low + 0.36 * big, 0.35)
		t.tween_interval(0.9)
		t.tween_property(crab, "position:y", low - 0.10, 0.22).set_trans(Tween.TRANS_SINE)
		t.tween_callback(crab.queue_free)
		game.sound.effect("scuttle", 1.6, 0.4)
		await _pause(0.45)
		game.sound.effect("chirp", 1.9, 0.25)
		if not game.sim.seen("met:jar"):
			game.sim.mark_seen("met:jar")
			game.save()
			set_of.say("jar_found", 5.0)
		await _pause(1.05)
	else:
		if not game.sim.seen("said:jar"):
			game.sim.mark_seen("said:jar")
			set_of.say("jar_empty", 4.0)
		await _pause(0.7)
	if is_instance_valid(lid):
		await _glide(lid, Transform3D.IDENTITY, 0.35)
		game.sound.effect("lid", 0.95, 0.5)
	_whole_again(piece, part, lid)


## A lid that lifts by itself, a very little, while somebody is near who hasn't met whoever lives there. No more is said.
func _stir() -> void:
	for piece: Dictionary in pieces(ClayThings.JAR):
		if ClayThings.lodger(piece.thing) == "" or _is_busy(piece) or not _is_near(piece, STIRS_NEAR):
			continue
		_hold(piece, 0.8)
		var there := _part_lid(piece)
		await _glide(there[1], Transform3D(Basis(Vector3.BACK, 0.10), Vector3(0, 0.022, 0)), 0.16)
		await _pause(0.28)
		if is_instance_valid(there[1]):
			await _glide(there[1], Transform3D.IDENTITY, 0.10)
			game.sound.effect("lid", 1.7, 0.12)
		_whole_again(piece, there[0], there[1])
		return


func _is_near(piece: Dictionary, metres: float) -> bool:
	return game.home.things.has(piece.host) and game.home.things[piece.host].global_position.distance_to(game.person.global_position) < metres


# --- A teapot ---------------------------------------------------------------------------------------------------------


## The cups a teapot pours into where it stands: on the same table, or on the ground close by.
func cups_for(pot: Dictionary) -> Array:
	var out := pieces(ClayThings.CUP)
	if pot.place >= 0:
		out = out.filter(func(c: Dictionary) -> bool: return c.host == pot.host)
	else:
		var at := drawing(pot).global_position
		out = out.filter(func(c: Dictionary) -> bool: return c.place < 0 and drawing(c) != null and drawing(c).global_position.distance_to(at) < ClayThings.NEAR)
	return out.filter(func(c: Dictionary) -> bool: return drawing(c) != null).slice(0, ClayThings.MOST_CUPS)


## Into every cup in turn, or a breath of steam when there is none.
func _pour(piece: Dictionary) -> void:
	var cups := cups_for(piece)
	var part := drawing(piece)
	var rest := part.transform
	var look := Models.shape_of(piece.thing)
	var spout := PotteryModels.spout(ClayThings.TEAPOT, look)
	_hold(piece, 1.4 + 1.1 * cups.size())
	set_of.gesture("pat", 0.7)
	game.sound.effect("lid", 1.35, 0.35)
	if cups.is_empty():
		_steam(part.global_transform * spout, 2.2)
		await _glide(part, _tipped(piece, rest, 0.16, 0.03), 0.22)
		if is_instance_valid(part):
			await _glide(part, rest, 0.25)
		return
	var host := part.get_parent() as Node3D
	var small := rest.basis.get_scale().x
	for cup: Dictionary in cups:
		if not is_instance_valid(part) or not _is_there(cup):
			break
		var into := drawing(cup)
		_wake(cup.host, 2.0)
		var mouth := host.to_local(into.global_transform * Vector3(0, PotteryModels.size_of(ClayThings.CUP, Models.shape_of(cup.thing)).y, 0))
		var way := mouth - rest.origin
		var yaw := wrapf(atan2(-way.z, way.x) - rest.basis.get_euler().y, -PI, PI)
		var over := _tipped(piece, Transform3D(rest.basis, Vector3.ZERO), 0.62, 0.0, yaw)
		over.origin += mouth + Vector3(0, 0.10, 0) - over * spout
		await _glide(part, over, 0.38)
		if not is_instance_valid(part) or not is_instance_valid(into):
			break
		game.sound.effect("pour", 1.25, 0.6)
		var stream: MeshInstance3D = game.look.put_mesh(Pouring.stream(over * spout, mouth - Vector3(0, 0.07 * small, 0), TEA), host, Vector3.ZERO, false)
		await _pause(0.45)
		if is_instance_valid(stream):
			stream.queue_free()
		if is_instance_valid(into):
			ClayThings.fill(game.sim, cup.thing, true)
			into.mesh = PotteryModels.of(cup.thing)  # The home is drawn again once the pot is back.
			_steam(into.global_transform * Vector3(0, 0.14, 0), 5.0)
	for cup: Dictionary in cups:  # Also when the table was drawn afresh meanwhile and the pot never got round to it.
		if _is_there(cup):
			ClayThings.fill(game.sim, cup.thing, true)
	if is_instance_valid(part):
		await _glide(part, rest, 0.35)
		game.sound.effect("place_clay", 1.4, 0.3)
	game.home.refresh(true)


## A few puffs that rise from a point for so many seconds.
func _steam(at: Vector3, seconds: float) -> void:
	_steams.append({"at": at, "left": seconds, "home": game.home})
	if _steams.size() > 4:
		_steams.pop_front()


func _step_steam(dt: float) -> void:
	if _puffs.is_empty():
		var m := MeshKit.new(3)
		m.ball(Vector3.ZERO, 0.020, Color("f4efe2"), 7, 5, 0.1)
		var mesh := m.mesh()
		for i in 8:
			_puffs.append(game.look.put_mesh(mesh, game, Vector3.ZERO, false))
	for one: Dictionary in _steams:
		one.left -= dt
	_steams = _steams.filter(func(s: Dictionary) -> bool: return s.left > 0.0 and is_same(s.home, game.home))
	for i in _puffs.size():
		var there := not _steams.is_empty()
		_puffs[i].visible = there
		if there:
			var one: Dictionary = _steams[i % _steams.size()]
			var t := fposmod(_time * 0.6 + i / 8.0, 1.0)
			_puffs[i].global_position = one.at + Vector3(0.025 * sin(i * 2.4 + t * 4.0), 0.26 * t, 0.025 * cos(i * 2.4 + t * 4.0))
			_puffs[i].scale = Vector3.ONE * maxf(0.01, sin(t * PI) * 0.8 * minf(1.0, one.left * 2.0))


# --- The fountain -----------------------------------------------------------------------------------------------------


## A hand in the water, and birds that take it for an invitation. If it stood still it runs again.
func _fountain(fountain: Dictionary) -> void:
	set_of.gesture("splash", 0.9)
	if not ClayThings.runs(fountain):
		switch(fountain)
	else:
		game.sound.effect("splash", 1.1, 0.6)
		game.home.pop(int(fountain.uid), 0.03, false)
	game.drip(set_of.node_of(fountain).global_position + Vector3(0, 0.6, 0))
	game.hands.keep_warm(int(fountain.uid))  # So that turning the water off lies beside it.
	await _pause(1.2)
	if ClayThings.runs(fountain) and set_of.node_of(fountain) != null:
		game.furniture.sets.garden.birds_to(fountain)


## Turns the water on or off. Beside the fountain as one of its tokens (play/arrange.gd).
func switch(fountain: Dictionary) -> void:
	var on := not ClayThings.runs(fountain)
	if fountain.get("look") is Dictionary and fountain.look.has("rings") or not on:
		if not fountain.get("look") is Dictionary:
			fountain.look = Models.shape_of(fountain).duplicate(true)
		if on:
			fountain.look.erase("open")
		else:
			fountain.look.open = false
	else:
		fountain.erase("look")
	game.sim.dirty = true
	_look_again = 0.0
	game.home.refresh()
	game.sound.effect("splash" if on else "drip", 0.95, 0.6)


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_time += dt
	if not _steams.is_empty():
		_step_steam(dt)
	if not _awake.is_empty():
		for host: int in _awake.keys():
			if _awake[host] < game.time() or not game.home.things.has(host):
				_awake.erase(host)
			else:
				game.home.wake(host)
	if game.mode != game.Mode.HOME:
		return
	_look_again -= dt
	if _look_again <= 0.0:
		_look_again = LOOKS
		_fountains = pieces(ClayThings.FOUNTAIN).filter(func(p: Dictionary) -> bool: return ClayThings.runs(p.thing))
		if not game.together.away.on():
			for jar: Dictionary in pieces(ClayThings.JAR):
				if not _is_busy(jar):
					ClayThings.moves_in(game.sim, jar.thing)
	if not _fountains.is_empty():
		var near := HEARD
		for fountain: Dictionary in _fountains:
			if game.home.things.has(fountain.host):
				near = minf(near, game.home.things[fountain.host].global_position.distance_to(game.person.global_position))
		if near < HEARD:
			game.sound.keep("river", 0.20 * (1.0 - near / HEARD))
	_stirs -= dt
	if _stirs <= 0.0:
		_stirs = randf_range(STIRS[0], STIRS[1])
		if not game.sim.seen("met:jar") and not game.hud.is_open():
			_stir()
