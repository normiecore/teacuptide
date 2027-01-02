class_name LookIn
extends RefCounted
## What "Show me" does: the page is gone, and the view glides in to the very thing until it fills a good part of the picture,
## with its name over it. It stays a while, longer for whoever touches or turns it, and then glides back to how the player
## had it. A touch on anything else goes back at once, and does what it always does.
## It is slow and even both ways, because quick zooms make people dizzy. With less movement, or where it would have to swing
## far round, the picture melts instead (world/view.gd). main.gd holds it.

const GLIDES := 1.8  ## Seconds in, and out again.
const STAYS := 8.0  ## Seconds it is shown once the view is there.
const NEAREST := 4.4  ## Metres from something with no height at all,
const PER_HIGH := 1.3  ## and this much further off for each metre it is high,
const PER_WIDE := 2.6  ## or for each tile it is wide, if that is more. The screen is narrow.
const STEPS := 15  ## How many angles to either side it tries, a fifth of a radian apart.
const COVERED := 8.0  ## What an angle costs from which a house or a bank is in front, against IN_FRONT for lesser things.
const LET_GO := 0.6  ## Whoever pinches out as far as this has seen enough.

var game: Node
var uid := -1
var _at := Callable()  ## Its middle in the world, or null once it is gone.
var _much := 0.0  ## How far the view circles this instead of the player, 0 to 1.
var _last := Vector3.ZERO
var _left := 0.0
var _aim := {}  ## Where the view was sent.
var _on := false
var _slides: Tween


func _init(main: Node) -> void:
	game = main


func is_on() -> bool:
	return _on


func last() -> Vector3:
	return _last


## Something that stands in the garden. False if it can't be shown from where the player is.
func thing(id: int) -> bool:
	var what: Dictionary = game.sim.by_uid(id)
	if what.is_empty():
		return false
	var grows: bool = what.has("stage") and game.content.plants.has(what.id)
	var high: float = PlantModels.height(what.id, int(what.stage)) if grows else ObjectModels.height(what.id)
	var size: Vector2i = Vector2i.ONE if grows else game.content.size_of(what.id, int(what.get("turn", 0)))
	var far := NEAREST + maxf(PER_HIGH * high, PER_WIDE * (maxi(size.x, size.y) - 1))
	var middle := func() -> Variant:
		var node: Variant = game.home.things.get(id)
		if is_instance_valid(node):
			return node.global_position + Vector3(0, high * 0.5, 0)
		return null if game.sim.by_uid(id).is_empty() else game.home.to_global(game.home.tile_middle(Sim.tile_of(what)))  # Ground is drawn all in one.
	if not place(middle, far):
		return false
	uid = id
	game._called = {"uid": id, "left": GLIDES + STAYS}
	return true


## Anywhere in the garden. `middle` is asked every frame, for whoever walks about.
func place(middle: Callable, far := NEAREST + 1.0) -> bool:
	if game.shore or game.rooms.on() or game.mode not in [game.Mode.HOME, game.Mode.PROW] or middle.call() == null:
		return false
	if game.travel.seated:
		game.travel.leave()
	game.inside.let_go()
	if game.mode != game.Mode.HOME or game.view.shot != "home":
		return false
	uid = -1
	_at = middle
	_last = middle.call()
	_left = GLIDES + STAYS
	if not _on:
		game.view.borrowed = game.view.kept()
	_on = true
	var zoom: float = far / View.SHOTS.home.distance
	_aim = {"turn": _angle(far), "tilt": clampf(game.view.tilt, -0.1, 0.25), "zoom": zoom, "slide": Vector3.ZERO}
	_glide(_aim, 1.0)
	var yaw: float = View.SHOTS.home.yaw + _aim.turn
	var here: Vector3 = game.home.to_local(_last)
	game.nipper.stand_back(here, here + Vector3(sin(yaw), 0, cos(yaw)))
	return true


## Whoever came over to it may stand in front of it now.
func look_round() -> void:
	var to := _angle(float(_aim.zoom) * View.SHOTS.home.distance)
	if absf(to - _aim.turn) > 0.1 and _is_as_sent():
		_aim.turn = to
		_glide(_aim, 1.0)


## A finger is on the screen. Nothing moves away from under it.
func touched() -> void:
	_left = maxf(_left, STAYS)


## A touch that is over. On the thing itself it stays close, or it would slip away from what it brought up.
func tapped(at: Vector2) -> void:
	if _on and (uid < 0 or int(game.hands.thing_at(at).get("uid", -1)) != uid):
		end()


## Back to how the player had it. What they turned meanwhile stays turned.
func end() -> void:
	if not _on:
		return
	var back: Dictionary = game.view.borrowed.duplicate()
	if absf(game.view.turn - _aim.turn) > 0.05 and not _is_gliding():
		back.turn = game.view.turn
		back.tilt = game.view.tilt
	if not _is_gliding() and game.view.zoom > LET_GO:
		back.zoom = game.view.zoom
	_stop()
	_glide(back, 0.0)


func step(dt: float) -> void:
	if not _on:
		return
	if game.mode != game.Mode.HOME or game.view.shot != "home":  # Something else has the view now, and knows from `borrowed` how it was.
		_stop()
		_much = 0.0
		return
	var now: Variant = _at.call()
	if now != null and game.album.holds_view():  # A card is held up to it.
		_left = 0.0
		return
	_left -= dt
	if _left <= 0.0 or now == null or game.hud.is_open() or game.hands.busy() or game.build.on or game.postcards.is_open() \
			or game.view.zoom > LET_GO and not _is_gliding():
		end()


## What the view circles: the player, `usual`, or what is shown, or something between them on the way.
func focus(usual: Vector3) -> Vector3:
	if _on:
		var now: Variant = _at.call()
		_last = now if now != null else _last
	return usual.lerp(_last, _much) if _much > 0.0 else usual


func _stop() -> void:
	_on = false
	uid = -1
	game.view.borrowed = {}
	if _slides:
		_slides.kill()


func _is_gliding() -> bool:
	return _slides != null and _slides.is_running()


## A touch has hurried the view, so it circles what it was sent to as well.
func hurried() -> void:
	if _is_gliding():
		_slides.custom_step(GLIDES + 1.0)


## Whether the player has left the view where it was sent.
func _is_as_sent() -> bool:
	return _is_gliding() or absf(game.view.turn - _aim.turn) < 0.05


func _glide(where: Dictionary, much: float) -> void:
	if _slides:
		_slides.kill()
	where.turn = game.view.turn + wrapf(where.turn - game.view.turn, -PI, PI)
	if game.view.glide(where, GLIDES):
		_slides = game.create_tween()
		_slides.tween_property(self, "_much", much, GLIDES).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		_much = much


## How far to turn: as little as will do for nothing to stand in front of it.
func _angle(far: float) -> float:
	var here: Vector3 = game.home.to_local(_last)
	var best: float = game.view.turn
	var least := INF
	for i in STEPS + 1:
		for side: float in [1.0, -1.0]:
			var turn: float = game.view.turn + side * i * 0.2
			var yaw: float = View.SHOTS.home.yaw + turn
			var pitch: float = View.SHOTS.home.pitch
			var eye := here + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * far
			var cost: float = 0.05 * i + game.crabs.moving.in_the_way(here, yaw) + COVERED * float(game.home.covers(game.home.to_global(eye), _last))
			if cost < least:
				least = cost
				best = turn
	return best
