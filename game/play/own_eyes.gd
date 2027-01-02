class_name OwnEyes
extends RefCounted
## Where the camera (play/postcards.gd) is: at the player's own eyes, so that each lens shows what it would from where they
## stand. The player isn't in the picture then. For a picture with them in it the camera stands a few steps in front of them
## and looks back (`before`).
## One finger turns the view just as far as the picture moves under it, so the longer the lens, the less it turns. Nothing here
## ever sweeps: a turn that would be one melts instead, and the view of before melts back in when the camera is put away.

const NEAR := 0.2  ## Metres from the eye that things begin to be seen. The usual view has more, and would look into a wall beside them.
const LOW := -1.25  ## How far down and up it turns, in radians.
const HIGH := 1.3
const LEVEL := -0.06  ## It begins nearly level.
const AHEAD := 9.0  ## Metres ahead that the light and the lamps are seen to.
const WIDEST := 155.0  ## Degrees of the whole screen. More can't be drawn.
const SWEEP := 0.5  ## Radians. Further than this it melts.
const NODS := 0.12  ## Metres the head may move before the camera goes along. Breathing is no reason.
const STOOD := 2.6  ## Metres it stands in front of the player,
const NEAREST := 1.2  ## and how near and how far two fingers bring it.
const FURTHEST := 7.0
const SIDES := [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]  ## Ways it tries when something is right before their eyes,
const ROOM := 4.5  ## within so many metres.
const LEANS := 1.3  ## Metres they lean closer with the macro.

var game: Node
var on := false
var before := false  ## It stands in front of the player.
var far := STOOD
var high := 1.0  ## How high the whole screen is a metre away, with the lens that is on.
var toward := Callable()  ## Whom the view stays on: a point in the world, somewhere new each frame if they walk. A finger lets go of them.
var lean := 0.0  ## Metres closer to them than the eye.
var middle := 0.0  ## How far the middle of the picture is over the middle of the screen, as a part of its height,
var note := 0.0  ## and how much further up somebody is kept while a note lies under them.
var _yaw := 0.0  ## Where the middle of the picture looks, from the way the ground under the player faces.
var _pitch := 0.0
var _now := Vector2.ZERO  ## The same, on its way there.
var _high := 1.0
var _lean := 0.0
var _note := 0.0
var _head := 1.3  ## Their eyes over their feet.
var _feet := Vector3.ZERO
var _cut := false
var _was_near := 0.5


func _init(main: Node) -> void:
	game = main


## The camera is up. It looks the way the player was looking at the world.
func begin() -> void:
	if on:
		return
	var view: View = game.view
	on = true
	before = false
	lean = 0.0
	note = 0.0
	toward = Callable()
	_was_near = view.near
	var ahead := -view.global_basis.z
	_yaw = wrapf(atan2(-ahead.x, -ahead.z) - _ground(), -PI, PI)
	_pitch = LEVEL
	_head = _eyes_high()
	_feet = game.person.global_position
	if not game.rooms.on() and not game.together.away.on():
		_yaw += game.close.open_way(eye(), _yaw + _ground(), ROOM, SIDES)
	_show_player(false)
	_melt()


func end() -> void:
	if not on:
		return
	on = false
	toward = Callable()
	_show_player(true)
	game.view.near = _was_near
	_melt()


## To the front of the player, or back to their own eyes.
func go_before(there: bool) -> void:
	if not on or before == there:
		return
	before = there
	toward = Callable()
	lean = 0.0
	if there:
		far = STOOD
		_yaw = wrapf(_way_to_see_them() + PI - _ground(), -PI, PI)
		_pitch = -0.1
	else:
		_yaw = wrapf(_yaw + PI, -PI, PI)  # What they see from there is what was behind the camera.
		_pitch = LEVEL
	_show_player(there)
	_melt()


## From which side they are best seen: in front of them, with nothing between.
func _way_to_see_them() -> float:
	var front: float = game.person.global_rotation.y
	if game.rooms.on() or game.together.away.on():
		return front
	return game.close.clear_side({"at": _face() - Vector3(0, 0.45, 0), "tall": 1.5, "wide": 0.7, "high": 2.2, "distance": STOOD, "pitch": 0.1, "now": front, "reach": PI, "front": INF, "eases": 0.0, "aside": INF}, [game.person, game.nipper.body])[0]


func _show_player(yes: bool) -> void:
	game.person.visible = yes


func _ground() -> float:
	return (game.person.get_parent() as Node3D).global_rotation.y


func _eyes_high() -> float:
	return maxf((game.person.face() as Vector3).y - game.person.global_position.y, 0.35)


## Their eyes, without the nodding and breathing.
func eye() -> Vector3:
	return _feet + Vector3(0, _head, 0)


func _face() -> Vector3:
	return eye() - Vector3(0, 0.1, 0)


## Whether the player has to wait before the next view can be seen.
func _melt() -> void:
	_cut = true
	game.view.blink()


## One finger, or two that slide: the picture stays under them.
func drag(by: Vector2) -> void:
	if toward.is_valid():  # From wherever it is just now.
		toward = Callable()
		_yaw = _now.x
		_pitch = _now.y
	var each: float = _high / game.get_viewport().get_visible_rect().size.y
	_yaw = wrapf(_yaw + by.x * each / maxf(cos(_pitch), 0.35), -PI, PI)
	_pitch = clampf(_pitch + by.y * each, LOW, HIGH)


## Two fingers bring the camera nearer to the player or further off, while it stands in front of them.
func pinch(factor: float) -> void:
	if before:
		far = clampf(far * factor, NEAREST, FURTHEST)


## The way the middle of the picture looks.
func way() -> Vector3:
	return _way(_now.x + _ground(), _now.y)


static func _way(yaw: float, pitch: float) -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


## Every frame, in place of whatever moves the view otherwise. False while the camera isn't up.
func aims(dt: float) -> bool:
	if not on:
		return false
	var view: View = game.view
	view.near = NEAR
	_follow_feet(dt)
	if toward.is_valid() and not before:
		_look_toward()
	if _cut and view.is_leaving():  # The old picture is still held.
		view.put(dt, view.position, view.position - view.global_basis.z, view.fov)
		if view.is_leaving():
			return true
	var k := 1.0 if _cut else 1.0 - exp(-dt * (3.0 if toward.is_valid() else 18.0))
	_now = Vector2(wrapf(lerp_angle(_now.x, _yaw, k), -PI, PI), lerpf(_now.y, _pitch, k))
	var soon := 1.0 if _cut else 1.0 - exp(-dt * 5.0)
	_high = exp(lerpf(log(_high), log(high), soon))
	_lean = lerpf(_lean, lean, soon * 0.6 if not _cut else 1.0)
	_note = lerpf(_note, note if toward.is_valid() else 0.0, soon)
	_cut = false
	var shown := minf(_high, 2.0 * tan(deg_to_rad(WIDEST) * 0.5))
	var ahead := way()
	var from := _from(ahead)
	# The picture isn't in the middle of the screen, so the screen's own middle looks a little lower.
	var down := atan(middle * shown) + atan(_note * shown)
	view.put(dt, from, from + _way(_now.x + _ground(), clampf(_now.y - down, -1.5, 1.5)) * AHEAD, rad_to_deg(2.0 * atan(shown * 0.5)))
	_turn_player(dt)
	return true


func _from(ahead: Vector3) -> Vector3:
	if not before:
		return eye() + ahead * _lean
	var at := _face()
	var off := far
	while off > NEAREST and _is_shut(at - ahead * off, at):
		off -= 0.2
	var from := at - ahead * off
	if game.shore:
		from.y = maxf(from.y, game._floor_under(from) + 0.3)
	else:
		from.y = maxf(from.y, _feet.y + 0.25)
	return from


func _is_shut(from: Vector3, at: Vector3) -> bool:
	return game.shore == null and not game.rooms.on() and not game.here_home() is Room and game.here_home().covers(at, from)


## Along with the player, up a step as gently as down. With less movement the view waits for them to get there, and melts.
func _follow_feet(dt: float) -> void:
	var now: Vector3 = game.person.global_position
	if game.view.still and game.walker.is_walking():
		return
	if now.distance_to(_feet) > (0.6 if game.view.still else 4.0):
		_melt()
	if _cut or game.view.still:
		_feet = now
	else:
		_feet = Vector3(now.x, lerpf(_feet.y, now.y, 1.0 - exp(-dt * 6.0)), now.z)
	var tall := _eyes_high()
	if absf(tall - _head) > NODS and not game.walker.is_walking():
		_head = lerpf(_head, tall, 1.0 - exp(-dt * 3.0))


func _look_toward() -> void:
	var to: Vector3 = toward.call() - eye()
	if to.length() < 0.05:
		return
	_yaw = wrapf(atan2(-to.x, -to.z) - _ground(), -PI, PI)
	_pitch = clampf(asin(to.normalized().y), LOW, HIGH)
	if not _cut and way().angle_to(to) > maxf(SWEEP, _high * 0.5):
		_melt()


## They face what they take a picture of, as anybody beside them sees.
func _turn_player(dt: float) -> void:
	if not before and game.person.action == "" and not game.walker.is_walking():
		game.person.rotation.y = lerp_angle(game.person.rotation.y, _now.x + PI, 1.0 - exp(-dt * 7.0))
