class_name View
extends Camera3D
## The camera. It circles a point, usually the player. Each scene has its own starting angle, and the player can turn,
## tilt, zoom and slide it from there. All movement is eased.

## `yaw` is measured from the way the crab (or the landing) faces. `lift` aims above the middle, to let more sky in.
static var SHOTS := Places.with("view", {
	"home": {"yaw": -0.42, "pitch": 0.50, "distance": 23.0, "fov": 45.0, "lift": 0.2},
	"room_hut": {"yaw": -0.66, "pitch": 0.60, "distance": 19.6, "fov": 38.0, "lift": 0.0},
	"room_cottage": {"yaw": -0.60, "pitch": 0.62, "distance": 26.0, "fov": 38.0, "lift": 0.0},
	"room_loft": {"yaw": -0.60, "pitch": 0.62, "distance": 26.0, "fov": 38.0, "lift": 0.0},
	"in_high": {"yaw": -0.50, "pitch": 0.35, "distance": 5.0, "fov": 60.0, "lift": 0.90},
	"in_low": {"yaw": -0.50, "pitch": 0.22, "distance": 4.4, "fov": 62.0, "lift": 0.45},
	"in_open": {"yaw": -0.50, "pitch": 0.30, "distance": 5.6, "fov": 60.0, "lift": 1.15},
	"wake": {"yaw": -0.95, "pitch": 0.62, "distance": 14.0, "fov": 42.0, "lift": -1.6},
	"crab": {"yaw": -0.42, "pitch": 0.20, "distance": 27.0, "fov": 40.0, "lift": -2.0},
	"look": {"yaw": -0.95, "pitch": 0.16, "distance": 60.0, "fov": 44.0, "lift": 5.0},
	"whale": {"yaw": -0.56, "pitch": 0.10, "distance": 34.0, "fov": 58.0, "lift": 11.0},
	"close": {"yaw": -0.42, "pitch": 0.42, "distance": 6.5, "fov": 40.0, "lift": 0.0},
	"claw": {"yaw": -0.95, "pitch": 0.20, "distance": 25.0, "fov": 46.0, "lift": 0.0},
	"lift": {"yaw": -0.42, "pitch": 0.44, "distance": 18.0, "fov": 52.0, "lift": 2.6},
	"prow": {"yaw": PI, "pitch": 0.55, "distance": 13.0, "fov": 58.0, "lift": 4.0},
	"shore": {"yaw": 2.95, "pitch": 0.40, "distance": 18.0, "fov": 48.0, "lift": 1.7},
	"pool": {"yaw": -0.10, "pitch": 0.38, "distance": 17.0, "fov": 48.0, "lift": 1.9},
	"dunes": {"yaw": -0.16, "pitch": 0.36, "distance": 17.5, "fov": 48.0, "lift": 1.7},
	"middle": {"yaw": -0.14, "pitch": 0.40, "distance": 17.5, "fov": 48.0, "lift": 1.7},
	"burrows": {"yaw": -0.08, "pitch": 0.92, "distance": 14.0, "fov": 46.0, "lift": 0.6},
	"frogs": {"yaw": -0.10, "pitch": 0.44, "distance": 21.0, "fov": 50.0, "lift": 1.7},
	"lamps": {"yaw": 3.08, "pitch": 0.66, "distance": 14.5, "fov": 48.0, "lift": 0.0},
	"vanes": {"yaw": 0.32, "pitch": 0.30, "distance": 22.5, "fov": 50.0, "lift": 0.6},
	"hut": {"yaw": 0.12, "pitch": 0.46, "distance": 11.5, "fov": 48.0, "lift": 0.6},
	"behind": {"yaw": 3.02, "pitch": 0.10, "distance": 3.4, "fov": 74.0, "lift": 0.8},
	"cliff": {"yaw": 0.80, "pitch": 0.34, "distance": 17.0, "fov": 48.0, "lift": 2.0},
	"cave": {"yaw": -0.12, "pitch": 0.24, "distance": 13.0, "fov": 50.0, "lift": 1.2},
	"vista": {"yaw": 3.0, "pitch": 0.20, "distance": 9.0, "fov": 60.0, "lift": 1.9},
})
## How far each scene lets the player go: nearest and furthest zoom, lowest and highest angle, and how far to slide.
static var LIMITS := Places.with("limits", {
	"home": [0.34, 1.7, 0.16, 1.35, 8.0],
	"home_grown": [0.34, 2.3, 0.16, 1.35, 15.0],  # Of a crab whose shell has grown (core/grown.gd).
	"room_hut": [0.36, 1.25, 0.20, 1.35, 3.0],
	"room_cottage": [0.30, 1.25, 0.20, 1.35, 4.0],
	"room_loft": [0.30, 1.25, 0.20, 1.35, 4.0],
	"in_high": [0.5, 1.3, 0.05, 1.3, 3.0],  # Somebody's own house from within (play/inside_view.gd).
	"in_low": [0.5, 1.3, 0.05, 1.3, 3.0],
	"in_open": [0.5, 1.3, 0.05, 1.3, 3.0],
	"lift": [0.7, 1.6, 0.05, 1.0, 0.0],
	"wake": [0.5, 1.6, 0.16, 1.35, 5.0],
	"prow": [0.6, 1.2, 0.05, 0.9, 0.0],
	"look": [0.55, 1.5, 0.05, 1.2, 0.0],
	"shore": [0.36, 1.6, 0.16, 1.35, 12.0],
	"pool": [0.36, 1.5, 0.16, 1.35, 12.0],
	"dunes": [0.36, 1.5, 0.16, 1.35, 12.0],
	"middle": [0.36, 1.5, 0.16, 1.35, 12.0],
	"burrows": [0.40, 1.5, 0.50, 1.35, 10.0],
	"frogs": [0.36, 1.4, 0.16, 1.35, 12.0],
	"lamps": [0.36, 1.6, 0.16, 1.35, 12.0],
	"vanes": [0.36, 1.6, 0.16, 1.35, 12.0],
	"hut": [0.36, 1.6, 0.16, 1.35, 12.0],
	"behind": [0.8, 1.2, 0.02, 0.5, 0.0],
	"cliff": [0.36, 1.6, 0.16, 1.35, 12.0],
	"cave": [0.40, 1.3, 0.12, 1.35, 6.0],
	"vista": [0.6, 1.5, 0.05, 1.2, 4.0],
})

const PARTS := ["yaw", "pitch", "distance", "fov", "lift"]
const STEEPEST := 1.3  ## As far down as it looks to see over something.
const WHOLE := 0.7  ## Metres below the point it circles that it still looks over a hill at, so that more than a hat shows.
const BLINK := 0.2  ## Seconds the old picture is held while the next view is made ready behind it.
const MELT := 0.5  ## Seconds it then takes to melt into that.
const WORTH := 0.4  ## Seconds of a zoom. With less than this left, a touch isn't about that.
const WIDE := 1.3  ## Radians. A view never swings further than this in one quick sweep, which makes people dizzy. It melts instead.
const QUICK := 1.1  ## Radians a second, above which a sweep is quick.

var _climbed := []  ## What _climb was last asked and what it said.
var shot := "home"
var grown := 0  ## How far the giant crab has grown.
var turn := 0.0  ## Radians round from the starting angle.
var rests := 0.0  ## The turn it goes back to when it is put right. Indoors that is behind the player's back.
var tilt := 0.0
var zoom := 1.0
const RAISES := 0.2  ## Seconds or so for most of the way.
var slide := Vector3.ZERO  ## Metres along the ground from the point being circled.
var lean := Vector3.ZERO  ## The same, asked for by whatever is being done there. It is let go of as gently.
var focus_distance := 21.0
var keep_out := Vector4.ZERO  ## A ball the camera may not enter: middle and radius.
var ground := Callable()  ## Height of the ground under a point.
var sight := Callable()  ## How high it must look over at a point, to see whoever it looks at. It goes higher when it has to.
var pace := 2.2  ## How quickly it settles into a new scene.
var still := false  ## For players who want less movement: a new view melts in, and is never swung or flown to.
var veil := 0.0  ## How dark the picture is, for something that dims the light.
var held := 0.0  ## How much of the old picture still lies over the new one, 1 to 0. See Look.keep_picture().
var keep := Callable()  ## Keeps the picture as it is now.
var _keeps := false
var _melt := MELT
var _flies := false
var _anew := false  ## A view has been made up on the spot since the last frame.
var further_off := 0.0  ## Metres further than the view says, for something large that comes by. Whoever sets it changes it slowly.
var framed := {}  ## A view made up on the spot, used while `shot` is "framed". It has the same parts as those in SHOTS.
var reach := []  ## How far that one lets the player go, as in LIMITS, or nothing if it can't be moved.
var nearer := 1.0  ## See let_go_further().
var further := 1.0
var lowest := 1.0
var glass := 0.0  ## How high the view is a metre away, with another lens on the camera (play/glass.gd), or 0 for the scene's own.
var onto := Callable()  ## Whom that lens circles instead of the player: a point in the world, somewhere new each frame if they walk.
var after := Callable()  ## Whom it only turns after, because they fly.
var aim_up := 0.0  ## How far over the middle of the screen they are to be seen, as a part of its height.
var _ratio := 1.0  ## The lens that is on, beside the scene's own.
var _aims := 0.0
var _turns := 0.0
var _after := Vector3.ZERO
var _over := 0.0  ## How much higher it has gone to see over a bank or a hill.
var _fade_in := 0.0
var _shown_shot := ""
var _yaw := 0.0
var _now := {}
var _hand := {"turn": 0.0, "tilt": 0.0, "zoom": 1.0}
var _slide := Vector3.ZERO
var _raising := 0.0  ## How fast it is moving up or down. See raise.
var _lean := Vector3.ZERO
var _focus := Vector3.ZERO
var _fresh := true
var borrowed := {}  ## How the player had it, as kept() gives it, while they are being shown something (play/look_in.gd).
var _swinging: Tween  ## What is turning or moving the view by itself just now. It ends when the view is put back.
var _easing: Tween
var _still_goes := 0.0  ## Seconds that this one has left.

func cut() -> void:
	_fresh = true


## The player's own hand on the camera ------------------------------------------------------------------------------


func can_move() -> bool:
	return not limits().is_empty()


func want() -> Dictionary:
	return SHOTS[shot] if SHOTS.has(shot) else framed


func limits() -> Array:
	var out: Array = LIMITS.home_grown if shot == "home" and grown > 0 else reach if shot == "framed" else LIMITS.get(shot, [])
	return out if out.is_empty() or nearer == 1.0 and further == 1.0 and lowest >= 1.0 else [out[0] * nearer, out[1] * further, minf(out[2], lowest)] + out.slice(3)


## How much nearer and further than usual two fingers can bring it, 1 being as usual, and how low it may look. Set by
## play/postcards.gd while the camera is up, and afterwards the view goes back to where it may be.
func let_go_further(near := 1.0, far := 1.0, low := 1.0) -> void:
	nearer = near
	further = far
	lowest = low
	if can_move():
		var limit := limits()
		zoom = clampf(zoom, limit[0], limit[1])
		tilt = maxf(tilt, limit[2] - want().pitch)


## Takes the other lens off, and comes back to the player.
func take_off() -> void:
	glass = 0.0
	onto = Callable()
	after = Callable()


## One finger: the near side of the scene follows it.
func spin(by: Vector2) -> void:
	turn -= by.x * 0.0085
	tilt += by.y * 0.006
	var limit := limits()
	tilt = clampf(tilt, limit[2] - want().pitch, limit[3] - want().pitch)


func twist(angle: float) -> void:
	turn += angle


## Returns how far past the end of the zoom the player is pulling: below 1 is closer, above 1 is further.
func pinch(factor: float) -> float:
	var to := zoom * factor
	zoom = clampf(to, limits()[0], limits()[1])
	return to / zoom


## Two fingers: the ground follows them.
func drag(by: Vector2) -> void:
	var metres := 2.0 * focus_distance * tan(deg_to_rad(fov) * 0.5) / get_viewport().get_visible_rect().size.y
	var yaw := global_rotation.y
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
	slide += (-right * by.x + ahead * by.y / maxf(sin(-global_rotation.x), 0.4)) * metres
	slide = slide.limit_length(limits()[4])


## Moves the picture up out of the way of a tray, or down again (less than 0 is up). It sets off as gently as it stops.
func raise(to: float, dt: float) -> void:
	var stiff := 2.0 / RAISES
	var k := stiff * dt
	var eases := 1.0 / (1.0 + k + 0.48 * k * k + 0.235 * k * k * k)
	var off := v_offset - to
	var push := (_raising + stiff * off) * dt
	_raising = (_raising - stiff * push) * eases
	v_offset = to + (off + push) * eases


## Changes what the angle is measured from without moving the camera.
func rebase(yaw: float) -> void:
	if not _now.is_empty():
		_now.yaw = wrapf(_now.yaw + _yaw - yaw, -PI, PI)
	_yaw = yaw


## Another starting angle for a place that is all one piece with this one. Comes round slowly from wherever it is now.
func reframe(to: String) -> void:
	if shot == to:
		return
	shot = to
	_let_go()
	pace = 0.9


## To a view made up on the spot, from wherever it is now. See `framed`.
func frame(what: Dictionary, how_far := []) -> void:
	for t: Tween in [_swinging, _easing]:  # Or it would go on moving this one.
		if t:
			t.kill()
	framed = what
	reach = how_far
	shot = "framed"
	_let_go()
	if not _now.is_empty():
		_now.distance *= _hand.zoom
		_now.lift *= minf(_hand.zoom, 1.0)
	_focus += _slide
	slide = Vector3.ZERO
	_slide = Vector3.ZERO
	zoom = 1.0
	_hand.zoom = 1.0
	pace = 0.9
	_anew = true
	if still:
		blink()


## What the player's own hand has done to this view, to give to unframe() later.
func kept() -> Dictionary:
	return borrowed.duplicate() if not borrowed.is_empty() else {"turn": turn, "tilt": tilt, "zoom": zoom, "slide": slide}


## Back from such a view to the one before, just as the player had it, from wherever it is now.
func unframe(to: String, was: Dictionary) -> void:
	shot = to
	framed = {}
	reach = []
	turn = was.turn
	tilt = was.tilt
	zoom = was.zoom
	slide = was.slide
	if not _now.is_empty():
		_now.yaw = wrapf(_now.yaw + _hand.turn - turn, -PI, PI)
		_now.pitch += _hand.tilt - tilt
		_now.distance *= _hand.zoom / zoom
		_now.lift *= minf(_hand.zoom, 1.0) / minf(zoom, 1.0)
	_hand = {"turn": turn, "tilt": tilt, "zoom": zoom}
	_focus += _slide - slide
	_slide = slide


## The picture melts into the next view, for places too far apart to swing between. It never goes dark on the way: a quick
## dark moment is a flash, and those are worse for some people than the movement.
## The old picture is held for so many seconds, for whatever has to be made ready behind it, and then takes `melts` to go.
func blink(holds := BLINK, melts := MELT) -> void:
	_fade_in = holds
	_melt = melts


## Whether the old picture is still held, and nothing of the next view can be seen yet.
func is_leaving() -> bool:
	return _fade_in > 0.0


## The next change of view is flown, however wide, because the player has asked for that.
func fly() -> void:
	_flies = true


## What the player's hand has done becomes part of where the view starts from.
func _let_go() -> void:
	if not _now.is_empty():
		_now.yaw = wrapf(_now.yaw + _hand.turn, -PI, PI)
		_now.pitch += _hand.tilt
	for key: String in ["turn", "tilt"]:
		set(key, 0.0)
		_hand[key] = 0.0


## Turns by itself to an angle. The shorter way round.
func swing(to: float, seconds: float) -> void:
	to = turn + wrapf(to - turn, -PI, PI)
	if _swinging:
		_swinging.kill()
	var far := absf(to - turn)
	if still or far > WIDE and far > QUICK * seconds:
		if far > 0.05:
			blink()
		turn = to
		return
	_swinging = create_tween()
	_swinging.tween_property(self, "turn", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Moves the player's own zoom, tilt and slide, and perhaps the angle, to somewhere else.
func ease_to(where: Dictionary, seconds: float) -> void:
	if still:
		for what: String in where:
			set(what, where[what])
		blink()
		return
	if _easing:
		_easing.kill()
	_easing = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for what: String in where:
		_easing.tween_property(self, what, where[what], seconds)
	_still_goes = seconds


func _eases() -> bool:
	return _easing != null and _easing.is_running() and _still_goes > WORTH


## Whether it still has a way to go that a touch would hurry. Until then the touch is for that, and for nothing under it.
func is_on_its_way() -> bool:
	if shot != "framed" or _fade_in > 0.0 or held > 0.3 or still:  # Out of a close view, a touch is about what is under it.
		return false
	return _eases() or not _now.is_empty() and absf(log(_now.distance / maxf(want().distance, 0.1))) > 0.3


## Whoever touches while it comes in to something needn't wait for it. The picture melts to where it was going, which is never a
## quicker zoom: those make people dizzy. True if there was enough of it left to be worth that.
func hurry() -> bool:
	if not is_on_its_way():
		return false
	blink(0.06, 1.1)
	if _eases():
		_easing.custom_step(_still_goes + 1.0)
		_still_goes = 0.0
	return true


## The same, slowly, to something the player wants to see. Where that would be a wide sweep it melts instead, and with less
## movement always. Returns whether it is on its way, and not there already behind the old picture.
func glide(where: Dictionary, seconds: float) -> bool:
	if _swinging:
		_swinging.kill()
	if _easing:
		_easing.kill()
	if still or absf(where.turn - turn) > WIDE:
		for what: String in where:
			set(what, where[what])
		blink()
		return false
	ease_to(where, seconds)
	return true


func recentre() -> void:
	for t: Tween in [_swinging, _easing]:
		if t:
			t.kill()
	_hand.turn = wrapf(_hand.turn, rests - PI, rests + PI)
	turn = rests
	tilt = 0.0
	zoom = 1.0
	slide = Vector3.ZERO


func moved() -> bool:
	return can_move() and (absf(wrapf(turn - rests, -PI, PI)) > 0.5 or absf(tilt) > 0.35 or absf(zoom - 1.0) > 0.35 or slide.length() > 2.0)


## The point on the ground that it circles. It stays the same as the view turns.
func middle() -> Vector3:
	return _focus + _slide + _lean


## Every frame --------------------------------------------------------------------------------------------------------


## `base_yaw` is which way the crab or landing faces, `focus` the point to circle.
func follow(dt: float, base_yaw: float, focus: Vector3) -> void:
	_still_goes = maxf(_still_goes - dt, 0.0)
	if _melts(dt, base_yaw):
		return
	if not _fresh and focus.distance_to(_focus) > 60.0:  # The crab came a long way while the phone was away.
		_fresh = true
	if onto.is_valid():
		focus = onto.call()
	var to := want()
	if _fresh:
		_now = to.duplicate()
	var k := 1.0 if _fresh else 1.0 - exp(-dt * pace)
	var quick := 1.0 if _fresh else 1.0 - exp(-dt * 14.0)
	for key: String in PARTS:
		_now[key] = lerp_angle(_now[key], to[key], k) if key == "yaw" else lerpf(_now[key], to[key], k)
	for key: String in _hand:
		_hand[key] = lerpf(_hand[key], get(key), quick)
	_slide = _slide.lerp(slide, quick)
	_yaw = base_yaw if _fresh else lerp_angle(_yaw, base_yaw, 1.0 - exp(-dt * 3.0))
	_focus = focus if _fresh else _focus.lerp(focus, 1.0 - exp(-dt * lerpf(4.0, 14.0, _aims)))
	var begun := _fresh
	_fresh = false
	var own := 2.0 * tan(deg_to_rad(_now.fov) * 0.5)
	var soon := 1.0 if begun else 1.0 - exp(-dt * 5.0)
	_ratio = exp(lerpf(log(_ratio), log(glass / own) if glass > 0.0 else 0.0, soon))
	if absf(_ratio - 1.0) < 0.001 and glass == 0.0:
		_ratio = 1.0
	_aims = lerpf(_aims, float(onto.is_valid()), soon)
	fov = _now.fov if _ratio == 1.0 else rad_to_deg(2.0 * atan(own * _ratio * 0.5))
	var yaw: float = _yaw + _now.yaw + _hand.turn
	var pitch := clampf(_now.pitch + _hand.tilt, 0.03, 1.4)
	_lean = _lean.lerp(lean, quick if begun else 1.0 - exp(-dt * 2.0))
	var middle := middle()
	var far_off: float = (_now.distance + further_off) * _hand.zoom
	var inside := shot == "behind"  # With rock all round, which this view looks through.
	var climb := 0.0 if inside else _climb(middle, Vector3(sin(yaw), 0, cos(yaw)), far_off, pitch)
	_over = climb if begun else lerpf(_over, climb, 1.0 - exp(-dt * 8.0))
	pitch += _over
	var way := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	focus_distance = far_off if inside else _clear_distance(middle, way, far_off)
	position = middle + way * focus_distance
	var floor_height: float = ground.call(position) if ground.is_valid() and not inside else -9.0 if inside else 0.0
	position.y = maxf(position.y, floor_height + 1.2)
	var to_see := middle + Vector3(0, lerpf(_now.lift * minf(_hand.zoom, 1.0), -aim_up * own * _ratio * focus_distance, _aims), 0)
	if after.is_valid():
		_after = after.call()
	_turns = lerpf(_turns, float(after.is_valid()), soon) if after.is_valid() or _turns > 0.001 else 0.0
	if _turns > 0.0:
		var far := position.distance_to(_after)
		var there := position + (_after - Vector3(0, aim_up * own * _ratio * far, 0) - position).normalized() * position.distance_to(to_see)
		to_see = to_see.lerp(there, _turns)
	look_at(to_see)


## Put exactly here by something that moves along with it, such as a kayak on a river. True while the old picture is still held.
func put(dt: float, eye: Vector3, to: Vector3, wide: float) -> bool:
	if _melts(dt, _yaw):
		return true
	_fresh = true  # Whatever comes next starts from its own place.
	fov = wide
	_focus = to
	_slide = Vector3.ZERO
	_lean = Vector3.ZERO
	focus_distance = eye.distance_to(to)
	position = eye
	look_at(to)
	return false


## With less movement, or when it would be a wide sweep, the old picture is held while the new scene is made ready, and then
## melts into it. True while it is held.
func _melts(dt: float, base_yaw: float) -> bool:
	veil = move_toward(veil, 0.0, dt / 0.30)
	if (_anew or shot != _shown_shot) and _shown_shot != "" and not _fresh and _fade_in <= 0.0:
		if not _flies and (still or absf(wrapf(base_yaw + want().yaw + turn - _yaw - _now.yaw - _hand.turn, -PI, PI)) > WIDE):
			blink()
	_shown_shot = shot
	_anew = false
	_flies = false
	if _fade_in <= 0.0:
		_keeps = false
		held = move_toward(held, 0.0, dt / _melt)
		return false
	if not _keeps:
		_keeps = true
		if keep.is_valid():
			keep.call()
		held = 1.0
	_fade_in -= dt
	if _fade_in > 0.0:
		return true
	_keeps = false
	_fresh = true
	return false


## Comes in closer when the crab's body would be in the way.
func _clear_distance(from: Vector3, way: Vector3, far: float) -> float:
	if keep_out.w <= 0.0:
		return far
	var to := Vector3(keep_out.x, keep_out.y, keep_out.z) - from
	var along := to.dot(way)
	var gap2 := to.length_squared() - along * along
	if along <= 0.0 or gap2 >= keep_out.w * keep_out.w or to.length() <= keep_out.w:
		return far
	var hit := along - sqrt(keep_out.w * keep_out.w - gap2)
	return minf(far, maxf(hit, 5.0))


## How much steeper it has to look down for nothing on the ground to stand between it and what it looks at.
func _climb(from: Vector3, flat: Vector3, far: float, pitch: float) -> float:
	if not sight.is_valid():
		_climbed = []
		return 0.0
	# Looking at eighty places on the ground takes long, and most of the time neither the eye nor the player has moved.
	if not _climbed.is_empty() and _climbed[0] == sight and from.distance_to(_climbed[1]) < 0.002 and flat.distance_to(_climbed[2]) < 0.0002 and absf(far - _climbed[3]) < 0.002 and absf(pitch - _climbed[4]) < 0.0002:
		return _climbed[5]
	var up := _steeper(from, flat, far, pitch)
	_climbed = [sight, from, flat, far, pitch, up]
	return up


func _steeper(from: Vector3, flat: Vector3, far: float, pitch: float) -> float:
	var side := Vector3(flat.z, 0, -flat.x) * 0.35
	var least := pitch
	var reach := minf(far * cos(pitch), 24.0)
	var d := 0.6
	while d < reach:
		var low := from.y - WHOLE * smoothstep(1.2, 3.0, d)  # Further off than a step in the ground, it sees over it to their feet.
		for k: float in [-1.0, 0.0, 1.0]:
			least = maxf(least, atan2(float(sight.call(from + flat * d + side * k)) + 0.15 - low, d * 0.96))  # The top may be between two steps.
		d += 0.4 if d < 14.0 else 0.8  # Rocks have steep sides.
	return minf(least, STEEPEST) - pitch if least > pitch and pitch < STEEPEST else 0.0


## Whether it looks down on home at least as steeply, and from as near, as when nobody has moved it.
func looks_down() -> bool:
	return not _now.is_empty() and _now.pitch + _hand.tilt > SHOTS.home.pitch - 0.01 and focus_distance < SHOTS.home.distance * 1.02 and _slide.length() < 1.0


func settled() -> bool:
	return not _now.is_empty() and absf(_now.distance - want().distance) < 0.5
