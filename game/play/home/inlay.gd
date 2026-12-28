extends HomeSet
## The table with somebody's own tiles in its top, the chest with a lid, and the bed with curtains. Eating at the table is
## dining.gd's, and what goes into the chest and comes out again is play/shelf_view.gd's. Here are the lid, and the pattern:
## the table from above, each touch on a square lays the next tile there, and three round buttons lie under it.

const Models := preload("res://look/models/home/inlay.gd")
const PITCH := 1.12  ## How steeply it looks down on the pattern.
const HIGH := 3.1  ## Metres from the top of the screen to the bottom.
const LIFTS := 0.7  ## Seconds the lid takes.

var _laying := -1  ## The table whose pattern is being laid.
var _was: Variant = null  ## The pattern it had, null if it never had one of its own.
var _anchor: Node3D  ## Stands where the table does, because that is drawn afresh at every touch.
var _asked := false  ## Whether Undo lies there.
var _lid_moves := false


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match thing.id:
		Shelf.CHEST: go_to(thing, _open.bind(int(thing.uid)))
		"canopy_bed":
			used(thing)
			game._lie_down(thing)
		_: return false
	return true


func offers(thing: Dictionary) -> Array:
	return [["pattern", lay_pattern.bind(thing)]] if thing.id == TileLay.ID and _laying < 0 else []


func new_home() -> void:
	_forget()
	Shelf.open_chest = -1
	_lid_moves = false


func finish() -> void:
	_stop()
	if Shelf.open_chest >= 0:
		Shelf.open_chest = -1
		_lid_moves = false
		game.home.refresh()


func put_away(thing: Dictionary) -> void:
	if int(thing.uid) == _laying:
		_stop()
	if int(thing.uid) == Shelf.open_chest:
		Shelf.open_chest = -1
		_lid_moves = false


func step(_dt: float) -> void:
	if Shelf.open_chest >= 0 and not _lid_moves and not (game.shelf.is_on() and int(game.shelf.thing().uid) == Shelf.open_chest):
		_shut()
	if _laying < 0:
		return
	var table: Dictionary = game.sim.by_uid(_laying)
	if table.is_empty() or not game.home.things.has(_laying) or game.mode != game.Mode.HOME or not is_instance_valid(_anchor) or game.close.node != _anchor or game.hud.cloth.open:
		_stop()
	elif not game.arrange.is_asking(_laying):
		_ask(table)
	else:
		game.hands.stay_warm()


# --- The chest --------------------------------------------------------------------------------------------------------


func _open(uid: int) -> void:
	Shelf.open_chest = uid
	_lid_moves = true
	game.home.refresh()
	game.sound.effect("lid", 0.75, 0.7)
	game.buzz(0.15)
	var lid: Node3D = game.home.part_of(uid, "lid")
	if lid == null:
		_lid_moves = false
	else:
		lid.rotation.x = 0.0
		lid.create_tween().tween_property(lid, "rotation:x", Models.LID_OPEN, LIFTS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	game.shelf.open(game.sim.by_uid(uid))
	_lid_moves = false


func _shut() -> void:
	var uid := Shelf.open_chest
	var lid: Node3D = game.home.part_of(uid, "lid")
	if lid == null:
		Shelf.open_chest = -1
		game.home.refresh()
		return
	_lid_moves = true
	var tween := lid.create_tween()
	tween.tween_property(lid, "rotation:x", 0.0, LIFTS * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.finished.connect(func() -> void:
		game.sound.effect("lid", 0.62, 0.6))
	get_tree().create_timer(LIFTS * 0.7 + 0.05).timeout.connect(func() -> void:  # The lid itself may have been drawn afresh by then.
		if _lid_moves and Shelf.open_chest == uid:
			Shelf.open_chest = -1
			_lid_moves = false
			game.home.refresh())


# --- The pattern ------------------------------------------------------------------------------------------------------


func is_laying() -> bool:
	return _laying >= 0


func lay_pattern(table: Dictionary) -> void:
	go_to(table, _begin.bind(int(table.uid)), false)


func _begin(uid: int) -> void:
	_stop()
	var table: Dictionary = game.sim.by_uid(uid)
	_laying = uid
	_was = own(table, "lay")
	var node: Node3D = game.home.things[uid]
	_anchor = Node3D.new()
	node.get_parent().add_child(_anchor)
	_anchor.global_transform = node.global_transform.orthonormalized()
	var along := _anchor.global_basis.x  # From its short end, whichever is nearer to where they stand: it fills a phone held upright.
	var front := atan2(along.x, along.z)
	if along.dot(game.person.global_position - _anchor.global_position) < 0.0:
		front = wrapf(front + PI, -PI, PI)
	game.close.look_at_thing(_anchor, Vector3(1.0, Models.TOP * 2.0, 1.0), {"front": front, "pitch": PITCH, "high": HIGH, "low": 0.36, "keeps": [uid], "first": true}, is_laying)
	game._called = {}  # Its name would lie over the tiles.
	say("pattern", 5.0)
	_ask(table)


func _ask(table: Dictionary) -> void:
	_asked = own(table, "lay") != _was
	var offers := [["other_way", _another]]
	if _asked:
		offers.append(["undo_lay", _undo])
	offers.append(["keep", _stop])
	game.arrange.ask(table, offers)


## A touch while the pattern is being laid. Returns whether it was for that. One beside the table ends it, and it stays as it is.
func tapped(at: Vector2) -> bool:
	if _laying < 0:
		return false
	if game.view.is_leaving():
		return true
	var square := square_at(at)
	if square < 0:
		_stop()
		return true
	var table: Dictionary = game.sim.by_uid(_laying)
	_lay(table, TileLay.next(TileLay.of(table), square, TileLay.tiles(table)))
	game.sound.effect("place_clay", 1.25 + 0.05 * (square % 4), 0.5)
	game.buzz(0.12)
	return true


## Which square lies under a point on the screen, or -1.
func square_at(at: Vector2) -> int:
	var to := _anchor.global_transform.affine_inverse()
	var eye: Vector3 = to * game.view.project_ray_origin(at)
	var ray: Vector3 = to.basis * game.view.project_ray_normal(at)
	if ray.y > -0.01:
		return -1
	var on := eye + ray * ((Models.TOP - eye.y) / ray.y)
	var x := floori((on.x / Models.INNER.x + 0.5) * TileLay.ACROSS)
	var z := floori((on.z / Models.INNER.y + 0.5) * TileLay.DEEP)
	return z * TileLay.ACROSS + x if x in range(TileLay.ACROSS) and z in range(TileLay.DEEP) else -1


func _lay(table: Dictionary, lay: Array) -> void:
	keep(table, "lay", lay)
	game.hud.hush()
	if (own(table, "lay") != _was) != _asked:
		_ask(table)


func _another() -> void:
	var table: Dictionary = game.sim.by_uid(_laying)
	if table.is_empty():
		return
	keep(table, "lay", TileLay.another(TileLay.of(table), TileLay.tiles(table)))
	game.sound.effect("clink", 0.9, 0.5)
	_ask(table)


## As it was when they began.
func _undo() -> void:
	var table: Dictionary = game.sim.by_uid(_laying)
	if table.is_empty():
		return
	if _was == null:
		table.look.erase("lay")
		game.sim.dirty = true
		game.home.refresh()
	else:
		keep(table, "lay", (_was as Array).duplicate())
	game.sound.effect("place_clay", 0.95, 0.5)
	_ask(table)


func _stop() -> void:
	if _laying < 0:
		return
	var uid := _laying
	_laying = -1
	_was = null
	game.arrange.clear()
	if not game.sim.by_uid(uid).is_empty():
		game.hands.keep_warm(uid)
	if is_instance_valid(_anchor):  # The view leaves from it.
		_anchor.create_tween().tween_callback(_anchor.queue_free).set_delay(1.0)
	_anchor = null


func _forget() -> void:
	_laying = -1
	_was = null
	_anchor = null
