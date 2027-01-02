class_name Hints
extends Node
## A fingertip of light that slides the way a finger should, wherever something wants a drag and a touch won't do.
## It comes when nothing has happened for a moment, or at once when somebody has just tapped what wants a drag. Whoever
## has made that movement twice never sees it again, unless they are at a loss for it later. It has no words, so it works
## for everybody, and it goes on working for those who have turned Nipper's ideas off.
##
## A star means "touch this, it's yours to take" (world/shore.gd). This means "put a finger here and move it that way".
## Those are the only two marks in the game. Whatever only wants a touch gets neither: it moves by itself, and people look.

const WAIT := 4.0  ## Seconds without a touch before it comes.
const SOON := 0.5  ## The same after a tap on something that wants a drag.
const IN_A_ROW := 3  ## Times it runs before it leaves them alone,
const APART := 20.0  ## for this long,
const IN_ALL := 6  ## and in one visit.
const LEARNED := 2  ## Movements after which somebody knows it.
const AT_A_LOSS := 2  ## Taps in a row, where it wants a drag, after which it comes back for somebody who knew.
const ENOUGH := 90.0  ## Points of the right movement that count as having made it.
const DOWN := 0.35  ## Seconds the fingertip takes to come down,
const PRESSES := 0.9  ## to stay, for something that comes loose when it is held,
const PACE := 210.0  ## Points it slides in a second.
const UP := 0.45
const REST := 0.55
const STANDS := 6.0  ## Seconds it is there for whoever wants less movement.
const TALL := 1.6  ## Metres. What is lower hides nobody.
const JUST := 40.0  ## Seconds after turning the view in which nobody needs to be shown how.
const NEAR := 7.0  ## Metres from the line between the eye and somebody within which something built may hide them.
const BEHIND := 1.5  ## Seconds that somebody has stood out of sight behind something, after which the view wants turning.
const R := 17.0
const LIGHT := Color("fff6d2")
const EDGE := Color("0d2230")

var game: Node
var shown := ""  ## Which movement is being shown now, or "".
var _view := Control.new()
var _want := {}  ## What is being drawn, as wanted() gave it.
var _t := 0.0
var _clear := 0.0
var _runs := {}  ## How often each has run in this visit.
var _again_in := 0.0
var _lost := {}  ## Taps in a row on something that wants a drag.
var _soon := false
var _since := 0.0  ## Seconds since the last touch began or ended.
var _visit := -1
var _look_in := 0.0
var _covered := false
var turned_ago := 60.0  ## Seconds since a finger last turned the view.
var _behind := 0.0  ## Seconds they have been out of sight.
var _down := {}  ## The touch in progress: {index, from, want, done, for, slid}.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw)
	_view.visible = false
	game.hud.lay_over_cloth(_view)


# --- What wants a drag now ------------------------------------------------------------------------------------------


## The movement that would get somebody on from here: {id, path: points on the screen, hold: whether it must first be held
## still}, or nothing. A path of one point is a finger that stays where it is.
func wanted() -> Dictionary:
	var hud: Hud = game.hud
	if hud.is_open() or hud.framing or game.hands.busy() or game.crabs.busy() or game.rooms.on() or game.together.away.on() or game.quiet.resting():
		return {}
	if game.pastimes.is_on():
		return game.pastimes.now.trail()
	if hud.cloth.open or game.build.on:
		return _pull_up() if hud.cloth.out > 0.95 and game.mode == game.Mode.HOME else {}
	var size: Vector2 = game.get_viewport().get_visible_rect().size
	if _behind > BEHIND and game.sim.seen("turned"):
		return {"id": "round", "path": PackedVector2Array([size * Vector2(0.27, 0.60), size * Vector2(0.73, 0.60)]), "any": true}
	if game.mode != game.Mode.HOME:
		return {}
	if not game.sim.seen("turned"):
		return {"id": "turn", "path": PackedVector2Array([size * Vector2(0.27, 0.60), size * Vector2(0.73, 0.60)]), "any": true}
	if game.nipper.idea.get("id", "") == "lift":
		return _pick_up()
	return {}


## Out of the satchel: whatever Nipper means, or else the first thing that can be taken out and is in the picture.
func _pull_up() -> Dictionary:
	if game.satchel.mode == "sewing":
		return _onto_somebody() if game.hud.cloth.act.is_empty() and not game.hud.cloth.spread else {}
	if game.satchel.mode not in ["", "making"] or not game.hud.cloth.act.is_empty() or game.hud.cloth.spread:  # The button is quicker to find.
		return {}
	var cloth: Cloth = game.hud.cloth
	var which := -1
	for i in cloth.things.size():
		var thing: Dictionary = cloth.things[i]
		var x := cloth.middle_of(i).x
		if x < 30.0 or x > cloth.size.x - 30.0 or thing.get("short", "") != "" or thing.kind not in ["seed", "potted", "stored", "made", "gift"]:
			continue
		if which < 0 or thing.id == game.nipper.idea.get("show", ""):
			which = i
	if which < 0:
		return {}
	var from := cloth.middle_of(which)
	var to := Vector2(cloth.size.x * 0.5, cloth.position.y * 0.62)
	if cloth.things[which].kind == "gift":  # To the big face, if it can be seen.
		var face: Vector3 = game.crab.eyes_position()
		if not game.view.is_position_behind(face):
			var there: Vector2 = game.view.unproject_position(face)
			if Rect2(20, 80, cloth.size.x - 40.0, cloth.position.y - 90.0).has_point(there):
				to = there
	return {"id": "pull", "path": PackedVector2Array([from, to])}


## Out of the sewing basket and onto a small crab, if one that would fit is laid out and somebody is in the picture.
func _onto_somebody() -> Dictionary:
	var cloth: Cloth = game.hud.cloth
	var group: SmallCrabs = game.crabs.at_home
	if group == null or not is_instance_valid(group):
		return {}
	for i in cloth.things.size():
		var thing: Dictionary = cloth.things[i]
		var from := cloth.middle_of(i)
		if thing.kind != "garment" or from.x < 30.0 or from.x > cloth.size.x - 30.0:
			continue
		var item := Wardrobe.by_uid(game.sim, int(thing.id))
		if item.at != "basket" or Wardrobe.about(item.id).slot not in Wardrobe.FITS_ANYONE or Knitted.is_knitted(item.id):
			continue
		for p in group.pals:
			if p.c.has("by") or not p.node.visible or p.dressed or game.view.is_position_behind(p.middle()):
				continue
			var to: Vector2 = game.view.unproject_position(p.middle())
			if Rect2(30, 100, cloth.size.x - 60.0, cloth.position.y - 130.0).has_point(to):
				return {"id": "dress", "path": PackedVector2Array([from, to])}
	return {}


## Something in the garden, held until it comes loose and then carried.
func _pick_up() -> Dictionary:
	var size: Vector2 = game.get_viewport().get_visible_rect().size
	var best := Vector2.INF
	var near := INF
	for item: Dictionary in game.sim.state.home.items:
		var node: Node3D = game.home.things.get(int(item.uid))
		if node == null or not node.visible or game.content.is_ground(item.id) or game.view.is_position_behind(node.global_position):
			continue
		var at: Vector2 = game.view.unproject_position(node.global_position + Vector3(0, 0.3, 0))
		var gap := at.distance_to(size * 0.5)
		if Rect2(50, 140, size.x - 100.0, size.y - 380.0).has_point(at) and gap < near:
			near = gap
			best = at
	if near == INF:
		return {}
	return {"id": "lift", "path": PackedVector2Array([best, best + Vector2(80.0 if best.x < size.x * 0.5 else -80.0, -30.0)]), "hold": true}


# --- Whether they need showing --------------------------------------------------------------------------------------


func knows(id: String) -> bool:
	var sim: Sim = game.sim
	match id:
		"turn": return sim.seen("turned")
		"lift": return sim.seen("lifted")
		"dress": return sim.seen("dressed_friend")
		"pull": return sim.seen("made") and sim.seen("planted") or sim.seen("hand:pull:%d" % LEARNED)
	return sim.seen("hand:%s:%d" % [id, LEARNED])


func _made(id: String) -> void:
	_lost.erase(id)
	for n in range(1, LEARNED + 1):
		if not game.sim.seen("hand:%s:%d" % [id, n]):
			game.sim.mark_seen("hand:%s:%d" % [id, n])
			return


## Every touch and drag, before anything answers it.
func saw(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	_since = 0.0
	if event is InputEventScreenTouch and event.pressed:
		if _down.is_empty():
			_down = {"index": event.index, "from": event.position, "want": wanted(), "done": false, "for": 0.0, "slid": 0.0}
		return
	if _down.is_empty() or event.index != _down.index:
		return
	var want: Dictionary = _down.want
	if event is InputEventScreenDrag:
		var by: Vector2 = event.position - _down.from
		_down.slid = maxf(_down.slid, by.length())
		if _down.done or want.is_empty() or want.path.size() < 2:
			return
		var way: Vector2 = want.path[-1] - want.path[0]
		if by.length() >= minf(ENOUGH, _length(want.path) * 0.5) and (want.get("any", false) or absf(by.angle_to(way)) < 1.0):
			_down.done = true
			_made(want.id)
		return
	if not want.is_empty() and not _down.done and not event.canceled:
		if want.path.size() == 1:
			if _down.for > 1.0:
				_made(want.id)
			else:
				_at_a_loss(want.id)
		elif _down.slid < game.TAP_SLIP and _down.for < 0.8 and (game.pastimes.is_on() or _down.from.distance_to(want.path[0]) < 70.0):
			_at_a_loss(want.id)
	_down = {}


func _at_a_loss(id: String) -> void:
	_lost[id] = int(_lost.get(id, 0)) + 1
	if not knows(id) or _lost[id] >= AT_A_LOSS:
		_soon = true
		_again_in = 0.0
		_runs[id] = mini(int(_runs.get(id, 0)), IN_ALL - 1)


func lose_fingers() -> void:
	_down = {}


func step(dt: float) -> void:
	if int(game.sim.state.visit.number) != _visit:
		_visit = int(game.sim.state.visit.number)
		_runs.clear()
		_lost.clear()
		shown = ""
	_since += dt
	_again_in -= dt
	_look_behind(dt)
	if not _down.is_empty():  # Whoever has a finger down is trying something already.
		_down.for += dt
		_stop(dt)
		return
	if shown == "" and _clear <= 0.0 and not _may_begin():
		return
	var now := wanted()
	if now.is_empty():
		_soon = false
	if now.is_empty() or shown != "" and shown != now.id:
		_stop(dt)
		return
	if shown == "":
		if _clear > 0.0 or int(_runs.get(now.id, 0)) >= IN_ALL or knows(now.id) and not _soon:
			_stop(dt)
			return
		shown = now.id
		_t = 0.0
		_clear = 1.0
		_runs[now.id] = int(_runs.get(now.id, 0)) + 1
	_want = now
	_t += dt
	if _t > _lasts():
		shown = ""
		_clear = 0.0
		_soon = false
		_again_in = APART if int(_runs[now.id]) % IN_A_ROW == 0 or game.less_motion() else REST
	_show()


## Somebody who walks about without ever turning the view loses themselves behind a house or a rock, and that is where it helps.
func _look_behind(dt: float) -> void:
	turned_ago += dt
	if knows("round") or turned_ago < JUST or game.mode not in [game.Mode.HOME, game.Mode.SHORE]:
		_behind = 0.0
	else:
		_look_in -= dt
		if _look_in <= 0.0:
			_look_in = 0.3
			_covered = is_covered(game.person.global_position + Vector3(0, 0.9, 0))
		_behind = _behind + dt if _covered else 0.0


## Whether a hill or something large that was built stands between the eye and there. What only leaves hide doesn't count.
func is_covered(place: Vector3) -> bool:
	var eye: Vector3 = game.view.global_position
	var far := eye.distance_to(place)
	var ray := eye.direction_to(place)
	if game.mode == game.Mode.SHORE:
		return game.ashore._behind_a_hill(eye, ray, far - 0.5)
	for item: Dictionary in game.sim.state.home.items:
		var node: Node3D = game.home.things.get(int(item.uid))
		if node == null or not node.is_visible_in_tree() or ObjectModels.height(item.id) < TALL:
			continue
		if Geometry3D.get_closest_point_to_segment(node.global_position, eye, place).distance_to(node.global_position) > NEAR:  # Nowhere near the line, so its parts needn't be looked through.
			continue
		for part: Node in node.find_children("*", "MeshInstance3D", true, false):
			var skin := part as MeshInstance3D
			if not skin.visible:
				continue
			var inv := skin.global_transform.affine_inverse()
			var box := skin.get_aabb()
			if AABB(box.position + box.size * 0.1, box.size * 0.8).intersects_segment(inv * eye, inv * (place - ray * 0.4)) != null:
				return true
	return false


func _may_begin() -> bool:
	return _again_in <= 0.0 and _since > (SOON if _soon else WAIT) and not game.nipper.is_watching()


func _stop(dt: float) -> void:
	shown = ""
	if _clear > 0.0:
		_clear = move_toward(_clear, 0.0, dt * 5.0)
		_show()


func _show() -> void:
	_view.visible = _clear > 0.0
	if _view.visible:
		_view.queue_redraw()


# --- How it looks -----------------------------------------------------------------------------------------------------


static func _length(path: PackedVector2Array) -> float:
	var sum := 0.0
	for i in path.size() - 1:
		sum += path[i].distance_to(path[i + 1])
	return sum


## Part of the way along, from 0 to 1.
static func _along(path: PackedVector2Array, k: float) -> Vector2:
	var left := _length(path) * clampf(k, 0.0, 1.0)
	for i in path.size() - 1:
		var piece := path[i].distance_to(path[i + 1])
		if left <= piece and piece > 0.0:
			return path[i].lerp(path[i + 1], left / piece)
		left -= piece
	return path[-1]


func _presses() -> float:
	return 1.8 if _want.path.size() == 1 else (PRESSES if _want.get("hold", false) else 0.0)


func _slides() -> float:
	return 0.0 if _want.path.size() == 1 else clampf(_length(_want.path) / PACE, 0.7, 2.6) / float(_want.get("fast", 1.0))


func _lasts() -> float:
	return STANDS if game.less_motion() else DOWN + _presses() + _slides() + UP


func _draw() -> void:
	var path: PackedVector2Array = _want.get("path", PackedVector2Array())
	if path.is_empty():
		return
	if game.less_motion():
		_draw_still(path, _clear * minf(1.0, _t * 3.0) * clampf((STANDS - _t) * 3.0, 0.0, 1.0))
		return
	var press := smoothstep(0.0, DOWN, _t)
	var k := smoothstep(0.0, 1.0, (_t - DOWN - _presses()) / _slides()) if path.size() > 1 else 0.0
	var clear := _clear * press * (1.0 - smoothstep(_lasts() - UP, _lasts(), _t))
	if k > 0.0:  # Where it has been, thinner and fainter the longer ago.
		var long := maxf(_length(path), 1.0)
		var tail := minf(k * long, 120.0) / long
		var line := PackedVector2Array()
		var dark := PackedColorArray()
		var light := PackedColorArray()
		for i in 15:
			line.append(_along(path, k - tail * (1.0 - i / 14.0)))
			dark.append(Color(EDGE, 0.34 * clear * i / 14.0))
			light.append(Color(LIGHT, 0.80 * clear * i / 14.0))
		_view.draw_polyline_colors(line, dark, 12.0, true)
		_view.draw_polyline_colors(line, light, 7.0, true)
	if _presses() > 0.0:  # A ring closes while it is held.
		_ring(path[0], clampf((_t - DOWN) / _presses(), 0.0, 1.0), clear * (1.0 - k))
	_tip(_along(path, k), lerpf(1.5, 1.0, press), clear)


func _ring(at: Vector2, round_ : float, clear: float) -> void:
	if round_ <= 0.0 or clear <= 0.0:
		return
	_view.draw_arc(at, R + 9.0, -PI * 0.5, -PI * 0.5 + TAU * round_, 40, Color(EDGE, 0.35 * clear), 7.0, true)
	_view.draw_arc(at, R + 9.0, -PI * 0.5, -PI * 0.5 + TAU * round_, 40, Color(LIGHT, clear), 3.5, true)


func _tip(at: Vector2, size: float, clear: float) -> void:
	_view.draw_circle(at, R * size + 2.5, Color(EDGE, 0.34 * clear), true, -1.0, true)
	_view.draw_circle(at, R * size, Color(LIGHT, 0.45 * clear), true, -1.0, true)
	_view.draw_circle(at, R * size * 0.55, Color(LIGHT, 0.95 * clear), true, -1.0, true)


## For whoever wants less movement: where to begin, the way to go, and a point at the end of it.
func _draw_still(path: PackedVector2Array, clear: float) -> void:
	if path.size() == 1:
		_ring(path[0], 1.0, clear)
	else:
		if _want.get("hold", false):
			_ring(path[0], 1.0, clear)
		var end := path[-1]
		var way := (end - _along(path, 1.0 - 14.0 / maxf(_length(path), 15.0))).normalized()
		var side := way.orthogonal() * 11.0
		var line := path.duplicate()
		line[-1] = end - way * 14.0
		_view.draw_polyline(line, Color(EDGE, 0.34 * clear), 9.5, true)
		_view.draw_colored_polygon(PackedVector2Array([end + way * 5.0, end - way * 19.0 + side * 1.35, end - way * 19.0 - side * 1.35]), Color(EDGE, 0.34 * clear))
		_view.draw_polyline(line, Color(LIGHT, 0.85 * clear), 5.0, true)
		_view.draw_colored_polygon(PackedVector2Array([end, end - way * 16.0 + side, end - way * 16.0 - side]), Color(LIGHT, 0.95 * clear))
	_tip(path[0], 1.0, clear)
