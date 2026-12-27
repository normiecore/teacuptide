extends Pastime
## Knitting a scarf for the crab. A thumb held down anywhere knits, row after row; let go and the needles rest. Two quick
## touches, or a long hold, and they go on by themselves until the next one. A ball of wool changes the colour. Whatever
## has been knitted is on the crab afterwards, every stripe where it was made. There is no end to a scarf.
## Kept: {runs: [[wool, rows]...] oldest first, wool: the ball in use, stitches: how far into a row, on: whether the crab
## wears it, shown: whether it has had its first look at itself}.

const BASKET := "knitting_basket"
const RUNS := 60
const PACE := 4.4  ## Stitches in a second.
const LONG_HOLD := 4.0  ## Held this long, the needles go on when the thumb is lifted.
const TWICE := 0.38  ## Two touches within this do the same.
const QUICK := 0.28  ## A touch shorter than this is not meant for knitting.
const LAP := 27  ## Rows that can be seen before the rest is in the basket.
const WIDE := 0.50  ## Of the piece on the lap, in the person's own space.
const TALL := 0.034  ## Of one row.
## The way of the knitting from the needles over the shins and into the basket, seen from the side: height and depth.
const WAY := [Vector2(0.785, 0.415), Vector2(0.72, 0.47), Vector2(0.645, 0.52), Vector2(0.56, 0.575), Vector2(0.49, 0.66), Vector2(0.475, 0.75),
	Vector2(0.53, 0.82), Vector2(0.592, 0.87), Vector2(0.60, 0.935), Vector2(0.53, 1.0), Vector2(0.44, 1.03)]
const BACK := 0.10  ## How much further than a tile from the basket they sit.
const SITS := 0.23  ## How far below its tile somebody sitting on the ground is.

var _scarf: CrabScarf
var _uid := -1
var _phase := ""  ## "knit", or "wear" while the crab is given its first scarf.
var _down := false
var _held := 0.0
var _own := false  ## The needles go by themselves.
var _since_tap := 9.0
var _began_on := ""  ## What the finger came down on: "", "wool" or "end".
var _was_own := false
var _going := 0.0  ## Eases in and out of knitting, 0 to 1.
var _beat := 0.0  ## How far into this stitch.
var _drop := 0.0  ## A finished row slipping down off the needles, from -1 to 0.
var _time := 0.0
var _mixed := {}  ## Rows begun in another wool: row to [that wool, stitches of it]. Only for the lap.
var _side := Vector3(0, 0, 1)
var _hidden: Array[int] = []
var _table: Array = []  ## The way in even steps: [point, along, out] at every centimetre.
var _new_rows := 0  ## Since the crab last had it tried on.
var _wear_due := false
var _wear_t := 0.0
var _glad := false

# Only while it is being done.
var _work: Node3D  ## The basket with its balls apart.
var _balls: Array[MeshInstance3D] = []
var _lap: Node3D  ## Needles and knitting, on the person.
var _piece: MultiMeshInstance3D
var _shade: MeshInstance3D
var _shade_rows := -1
var _needles: Array[MeshInstance3D] = []
var _thread: MeshInstance3D
var _laid := false  ## The knitting lies as it should, and need not be put in place again.
var _x := 0.0  ## Where along the row the needles meet.


func begin() -> void:
	_wear_due = _wear_due and worn() and not kept().get("shown", false)  # The one it was for may be in another home.
	if _scarf == null or not is_instance_valid(_scarf):
		_scarf = null
		if game.crab.eye(0).distance_to(game.crab.eye(1)) < 0.5:  # Not standing yet, so there is nothing to measure. See step().
			return
		_scarf = CrabScarf.new()
		_scarf.build(game.look, game.crab)
	_put_on()


## The crab wears what there is.
func _put_on() -> void:
	if _scarf == null:
		return
	_scarf.show_rows(_runs() if worn() else [])
	_new_rows = 0


# --- What is kept -----------------------------------------------------------------------------------------------------


func _runs() -> Array:
	return kept().get_or_add("runs", [])


func rows() -> int:
	var all := 0
	for run: Array in _runs():
		all += int(run[1])
	return all


func worn() -> bool:
	return bool(kept().get("on", true)) and rows() > 0


func wool() -> String:
	var now: String = str(kept().get("wool", "ginger"))
	return now if now in KnittingModels.WOOL else "ginger"


## One more row at the young end. When there are many stripes the two oldest become one.
static func add_row(runs: Array, of: String) -> void:
	if not runs.is_empty() and runs[-1][0] == of:
		runs[-1][1] = int(runs[-1][1]) + 1
		return
	runs.append([of, 1])
	while runs.size() > RUNS:
		var first: Array = runs.pop_front()
		runs[0] = [runs[0][0] if int(runs[0][1]) >= int(first[1]) else first[0], int(runs[0][1]) + int(first[1])]


# --- In the garden ----------------------------------------------------------------------------------------------------


func brings() -> String:
	return BASKET if int(game.sim.state.visit.number) >= 3 else ""


func idea() -> Dictionary:
	var basket := _basket()
	if basket.is_empty():
		return {}
	return {"say": "There's always another row in that basket. No hurry about it." if rows() > 0 else "Somebody left a basket of wool. As far as I know, the crab has never had a scarf.",
		"at": game.home.to_global(game.home.rest_of(basket).origin)}


func _basket() -> Dictionary:
	for item: Dictionary in game.sim.state.home.items:
		if item.id == BASKET:
			return item
	return {}


func use(thing: Dictionary) -> bool:
	if thing.id != BASKET:
		return false
	if game.together.away.on():  # Somebody else's.
		return true
	var tile := Sim.tile_of(thing)
	var d := _best_side(tile)
	var uid := int(thing.uid)
	game.walker.go([tile + d] as Array[Vector2i], false, func() -> void:
		if game.sim.by_uid(uid).is_empty() or Sim.tile_of(game.sim.by_uid(uid)) != tile or game.mode != game.Mode.HOME or game.hud.is_open():
			return
		_uid = uid
		_side = Vector3(d.x, 0, d.y)
		_phase = "knit"
		start())
	return true


## Which side of the basket to sit on: free, with the home behind and nothing tall before.
func _best_side(tile: Vector2i) -> Vector2i:
	var best := Vector2i(0, -1)
	var most := -INF
	var level: String = game.sim.terrace_of(tile)
	var r: Rect2i = Content.TERRACE_RECTS.get(level, Content.TERRACE_RECTS.terrace_1)
	var middle := Vector2(r.get_center()) - Vector2(tile) - Vector2(0.5, 0.5)
	for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
		var seat := tile + d
		if game.sim.terrace_of(seat) != level:
			continue
		var score := 0.35 * Vector2(d).dot(middle) + (0.8 if d == Vector2i(0, -1) else 0.0)
		if not game.open_at_home(seat) or not game.home.can_cross(tile, d):
			score -= 50.0
		if not game.open_at_home(tile - d) and r.has_point(tile - d):
			score -= 1.5
		if score > most:
			most = score
			best = d
	return best


# --- Beginning and ending ---------------------------------------------------------------------------------------------


func began() -> void:
	if _phase == "wear":
		_begin_wearing()
		return
	_down = false
	_own = false
	_held = 0.0
	_since_tap = 9.0
	_going = 0.0
	_drop = 0.0
	_mixed.clear()
	var home: Home = game.home
	var node: Node3D = home.things[_uid]
	var turned := atan2(-_side.x, -_side.z)  # The way they face, over the basket.
	var seat: Vector3 = home.tile_middle(Sim.tile_of(game.sim.by_uid(_uid)) + Vector2i(roundi(_side.x), roundi(_side.z)))
	game.walker.take_seat(Transform3D(Basis(Vector3.UP, turned), seat + _side * BACK - Vector3(0, SITS, 0)), "floor")
	home.hold(_uid, true)
	home.rising[_uid] = true
	home.show_thing(_uid, false)
	_set_out(node.position, node.rotation.y, turned)
	_clear_view(seat, turned)
	look_from = {"at": _eye_on, "yaw": turned + 0.16, "pitch": 0.33, "distance": 3.2, "fov": 40.0, "lift": 0.0}
	if not kept().get("told", false):
		kept().told = true
		say("Hold anywhere and they knit. Let go and they rest. Any wool you fancy.", 7.0, "Nipper")


func _eye_on() -> Vector3:
	return game.person.global_transform * Vector3(0.0, 0.67, 0.42)


## Everything for the hands, where the basket stands.
func _set_out(at: Vector3, from_yaw: float, to_yaw: float) -> void:
	var look: Look = game.look
	_work = Node3D.new()
	game.home.add_child(_work)
	_work.position = at
	_work.rotation.y = from_yaw
	if game.view.still:
		_work.rotation.y = to_yaw
	else:
		_work.create_tween().tween_property(_work, "rotation:y", from_yaw + wrapf(to_yaw - from_yaw, -PI, PI), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	look.put_mesh(KnittingModels.get_mesh("basket"), _work)
	_balls.clear()
	for i in KnittingModels.WOOL.size():
		var ball := look.put_mesh(KnittingModels.get_mesh("ball%d" % i), _work, KnittingModels.LIES[i], false)
		_balls.append(ball)
	_lap = Node3D.new()
	game.person.add_child(_lap)
	_needles.clear()
	for i in 2:
		_needles.append(look.put_mesh(KnittingModels.get_mesh("needle"), _lap))
	_piece = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = KnittingModels.get_mesh("stitch")
	many.instance_count = (LAP + 1) * KnittingModels.ACROSS
	many.custom_aabb = AABB(Vector3(-0.4, 0.2, 0.2), Vector3(0.8, 0.8, 0.9))
	_piece.multimesh = many
	_piece.material_override = KnittingModels.matt(look)
	_piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lap.add_child(_piece)
	_shade = look.put_mesh(ArrayMesh.new(), _lap)
	_shade.material_override = _piece.material_override
	_shade_rows = -1
	_thread = look.put_mesh(ArrayMesh.new(), _lap, Vector3.ZERO, false)
	_measure_way()
	_laid = false
	_x = _meets()
	_lay_stitches()


## Whatever tall stands between is taken out of the picture for a while.
func _clear_view(seat: Vector3, turned: float) -> void:
	_hidden.clear()
	var out := Vector3(sin(turned + 0.16), 0, cos(turned + 0.16))
	for uid: int in game.home.things:
		var node: Node3D = game.home.things[uid]
		if uid == _uid or not node.visible:
			continue
		var to: Vector3 = node.position - seat
		var along := to.dot(out)
		if along < 0.9 or along > 3.6 or absf(to.y) > 1.5:
			continue
		var high := 0.0
		var wide := 0.3
		for part: Node in node.get_children():
			if part is MeshInstance3D:
				var box: AABB = (part as MeshInstance3D).transform * (part as MeshInstance3D).get_aabb()
				high = maxf(high, box.end.y)
				wide = maxf(wide, minf(box.size.x, box.size.z) * 0.5)
		if (to - out * along).length() < wide + 0.55 and high > 0.30:
			game.home.show_thing(uid, false)
			_hidden.append(uid)


func ended() -> void:
	if _phase == "wear":
		_end_wearing()
		return
	_down = false
	_own = false
	var home: Home = game.home
	for uid: int in _hidden:
		if home.things.has(uid):
			home.show_thing(uid, true)
	_hidden.clear()
	home.rising.erase(_uid)
	home.hold(_uid, false)
	if home.things.has(_uid):
		home.show_thing(_uid, true)
	for node: Node3D in [_work, _lap]:
		if node and is_instance_valid(node):
			node.queue_free()
	_work = null
	_lap = null
	_balls.clear()
	_needles.clear()
	game.walker.stop()
	if _new_rows > 0:
		if worn() and not kept().get("shown", false):
			_wear_due = true  # It is put round it in step(), if somebody is there to see.
		else:
			_put_on()
	_phase = ""
	game.sim.dirty = true


# --- Touches ----------------------------------------------------------------------------------------------------------


## A thumb that stays down.
func trail() -> Dictionary:
	return {"id": "knitting", "path": across([[0.5, 0.60]])} if _phase == "knit" and not _own else {}


func next_step() -> Dictionary:
	if _phase != "knit":
		return {}
	return step_of("rest", func() -> void: _own = false) if _own else step_of("knit", func() -> void: _own = true)


func touched(event: InputEvent) -> void:
	if _phase == "wear":
		if event is InputEventScreenTouch and event.pressed and _wear_t > 2.0:
			leave()
		return
	if not event is InputEventScreenTouch:
		return
	if event.pressed:
		_down = true
		_held = 0.0
		_was_own = _own
		_began_on = ""
		var ball := _ball_at(event.position)
		if ball >= 0:
			_began_on = "wool"
			_take(ball)
		elif _end_gap(event.position) < 30.0:
			_began_on = "end"
		if _began_on == "":
			_own = false
	else:
		_down = false
		if event.canceled:
			return
		if _began_on == "" and _held < QUICK:
			if _since_tap < TWICE and not _was_own:
				_own = true
			_since_tap = 0.0 if not _was_own else 9.0
		elif _began_on == "end" and _held < QUICK:
			_off_or_on()
		elif _held > LONG_HOLD:
			_own = true


func _ball_at(at: Vector2) -> int:
	var best := -1
	var near := 40.0
	for i in _balls.size():
		var gap: float = game.screen_gap(_balls[i].global_position, at)
		if gap < near:
			near = gap
			best = i
	return best


func _end_gap(at: Vector2) -> float:
	return game.screen_gap(_work.global_transform * KnittingModels.END_AT, at)


## Another ball of wool, from this stitch on.
func _take(i: int) -> void:
	var to: String = KnittingModels.WOOL[i]
	if to == wool():
		return
	if _stitches() > 0 and not _mixed.has(rows()):
		_mixed[rows()] = [wool(), _stitches()]
	kept().wool = to
	_laid = false
	game.sim.dirty = true
	sound("cloth", 0.35, 1.25)


## The scarf comes off the crab, or goes back on. It is never lost.
func _off_or_on() -> void:
	if rows() == 0:
		return
	kept().on = not worn()
	_put_on()
	_new_rows = int(worn() and not kept().get("shown", false))  # It still wants its first look at itself.
	sound("cloth", 0.5)
	say("Off it comes. It's folded in the basket, for when there's a chill." if not worn() else "And back on.", 4.0, "Nipper")
	game.sim.dirty = true


# --- Knitting ---------------------------------------------------------------------------------------------------------


func _stitches() -> int:
	return clampi(int(kept().get("stitches", 0)), 0, KnittingModels.ACROSS - 1)


func step(dt: float) -> void:
	if _scarf == null:
		begin()
	elif is_instance_valid(_scarf):
		_scarf.step(dt, game.view.still)
	if _wear_due and not on:
		_try_wearing()
	if not on:
		return
	_time += dt
	if _phase == "wear":
		_wear(dt)
		return
	if _down:
		_held += dt
	_since_tap += dt
	if not game.walker.is_seated() or _lap == null:
		return
	var knits: bool = (_down and _began_on != "end" and _held > 0.10 or _own) and game.person.action == "floor"
	_going = move_toward(_going, float(knits), dt * 3.0)
	if _going > 0.0:
		_beat += dt * PACE * smoothstep(0.0, 1.0, _going)
		while _beat >= 1.0:
			_beat -= 1.0
			_stitch()
	(_piece.material_override as ShaderMaterial).set_shader_parameter("lamps", game.look._lamps_sent)
	_drop = lerpf(_drop, 0.0, 1.0 - exp(-dt * 9.0))
	_x = lerpf(_x, _meets(), 1.0 - exp(-dt * 7.0))
	_hold_needles()
	if _going > 0.0 or absf(_drop) > 0.002 or not _laid:  # At rest there is nothing to move.
		_laid = _going <= 0.0 and absf(_drop) <= 0.002
		_lay_stitches()
	_draw_thread()
	for i in _balls.size():
		var chosen: bool = KnittingModels.WOOL[i] == wool()
		var up: float = KnittingModels.LIES[i].y + (0.055 if chosen else 0.0)
		_balls[i].position.y = lerpf(_balls[i].position.y, up, 1.0 - exp(-dt * 6.0))
		if chosen and not game.view.still:
			_balls[i].rotate_object_local(Vector3(0.3, 1.0, 0.2).normalized(), dt * 0.7 * _going)
			_balls[i].position.x = KnittingModels.LIES[i].x + 0.006 * sin(_time * 2.3) * _going


## One stitch goes from one needle to the other.
func _stitch() -> void:
	var mine := kept()
	var done := _stitches() + 1
	var tone: float = 1.0 + 0.05 * (done % 2) + randf_range(-0.02, 0.02)
	if game.sound.has("needles"):
		sound("needles", 0.35, tone)
	else:
		sound("tap", 0.10, tone * 1.7)
	if done < KnittingModels.ACROSS:
		mine.stitches = done
		return
	mine.stitches = 0
	add_row(_runs(), wool())
	mine.on = true
	_new_rows += 1
	_laid = false
	_drop = -1.0
	if _new_rows % 6 == 0:
		game.sim.dirty = true


## Rows go there and back, so every other one is made from the other side.
func _place_in_row(i: int, row: int) -> int:
	return i if row % 2 == 0 else KnittingModels.ACROSS - 1 - i


func _across(i: float) -> float:
	return ((i + 0.5) / KnittingModels.ACROSS - 0.5) * WIDE


func _meets() -> float:
	var row := rows()
	return _across(_place_in_row(_stitches(), row))


func _measure_way() -> void:
	_table.clear()
	var c := Curve2D.new()
	for i in WAY.size():
		var pull: Vector2 = (WAY[mini(i + 1, WAY.size() - 1)] - WAY[maxi(i - 1, 0)]) / 6.0
		c.add_point(WAY[i], -pull, pull)
	c.bake_interval = 0.005
	for i in ceili((LAP + 2) * TALL / 0.01) + 2:
		var a := c.sample_baked(i * 0.01)
		var b := c.sample_baked(i * 0.01 + 0.01)
		var along := Vector3(0, b.x - a.x, b.y - a.y)
		along = along.normalized() if along.length() > 0.001 else Vector3(0, -1, 0)
		_table.append([Vector3(0, a.x, a.y), along, Vector3.RIGHT.cross(along) * -1.0])


## The wool of a stitch on the lap.
func _wool_at(row: int, i: int, of: String) -> String:
	if _mixed.has(row):
		var first: Array = _mixed[row]
		if (i if row % 2 == 0 else KnittingModels.ACROSS - 1 - i) < int(first[1]):
			of = first[0]
	return KnittingModels.at_stitch(row, i, of)


## Puts every stitch where it is now: the row on the needles, and those below it down the way into the basket.
func _lay_stitches() -> void:
	var across := KnittingModels.ACROSS
	var all := rows()
	var runs := _runs()
	var done := _stitches()
	var buffer := PackedFloat32Array()
	buffer.resize((LAP + 1) * across * 16)
	var wide := WIDE / across
	var run := runs.size() - 1
	var left := int(runs[run][1]) if run >= 0 else 0
	var paints := {}
	for each: String in KnittingModels.WOOL:
		paints[each] = KnittingModels.colour(each)
	for r in LAP + 1:
		var row := all - r
		if row < 0:
			break
		var of := wool()
		if r > 0:
			while left <= 0 and run > 0:
				run -= 1
				left = int(runs[run][1])
			left -= 1
			of = runs[run][0]
		var s := maxf(0.0, r + (_drop if r > 0 else 0.0)) * TALL
		var spot: Array = _table[mini(int(s / 0.01), _table.size() - 1)]
		var after: Array = _table[mini(int(s / 0.01) + 1, _table.size() - 1)]
		var at: Vector3 = (spot[0] as Vector3).lerp(after[0], fmod(s, 0.01) / 0.01)
		var up: Vector3 = -spot[1] * TALL * 0.95
		var out: Vector3 = spot[2]
		var narrow := 1.0 - 0.40 * smoothstep(0.45, 0.82, s)
		var thick := out * wide * 1.05
		for i in across:
			var k := (r * across + i) * 16
			var big := 1.0
			if r == 0:
				var nth := i if row % 2 == 0 else across - 1 - i
				if nth > done:
					continue
				if nth == done:
					big = smoothstep(0.45, 0.95, _beat) if _going > 0.0 else 0.0
					if big <= 0.01:
						continue
			var x := _across(i) * narrow
			# A little round across the lap, and not quite even, as made by hand.
			var bulge := out * (0.030 * (1.0 - pow(absf(x) / (WIDE * 0.5), 2.0)))
			var q := at + bulge
			var c: Color = paints[_wool_at(row, i, of)]
			var w := 0.035 * sin(row * 12.9 + i * 78.2)
			buffer[k] = wide * narrow * big
			buffer[k + 1] = up.x * big
			buffer[k + 2] = thick.x * big
			buffer[k + 3] = x
			buffer[k + 4] = wide * w
			buffer[k + 5] = up.y * big
			buffer[k + 6] = thick.y * big
			buffer[k + 7] = q.y
			buffer[k + 8] = 0.0
			buffer[k + 9] = up.z * big
			buffer[k + 10] = thick.z * big
			buffer[k + 11] = q.z
			buffer[k + 12] = c.r + w * 0.5
			buffer[k + 13] = c.g + w * 0.5
			buffer[k + 14] = c.b + w * 0.5
			buffer[k + 15] = 1.0
	_piece.multimesh.buffer = buffer
	# A cloth behind the stitches, in their own colours in shade, so that nothing shows through between them.
	var seen := mini(all, LAP)
	if all != _shade_rows:
		_shade_rows = all
		var m := MeshKit.new(1)
		if seen > 0:
			var behind := PackedColorArray()
			var at_run := runs.size() - 1
			var rest := int(runs[at_run][1])
			for r in seen + 1:
				behind.append((paints[runs[at_run][0]] as Color).darkened(0.35))
				rest -= 1
				if rest <= 0 and at_run > 0:
					at_run -= 1
					rest = int(runs[at_run][1])
			m.glow = KnittingModels.MATT
			m.surf(6, seen, func(u: float, v: float) -> Vector3:
				var s := v * seen * TALL
				var t: Array = _table[mini(int(s / 0.01), _table.size() - 1)]
				var x := (u - 0.5) * WIDE * 0.97 * (1.0 - 0.40 * smoothstep(0.45, 0.82, s))
				return t[0] + Vector3(x, 0, 0) + t[2] * (0.030 * (1.0 - pow(absf(x) / (WIDE * 0.5), 2.0)) - 0.006),
				func(_u: float, v: float, _p: Vector3) -> Color: return behind[mini(roundi(v * seen), seen)], false, false)
		_shade.mesh = m.mesh()


## The needles cross where the next stitch is. One stays, the other goes in, round and out again. The hands follow.
func _hold_needles() -> void:
	var person: PersonModel = game.person
	var p := _beat
	var go := _going
	var into := smoothstep(0.0, 0.28, p) * smoothstep(1.0, 0.72, p) * go
	var circle := Vector3(sin(p * TAU) * 0.010, cos(p * TAU) * 0.008, 0) * go
	var still_ := Vector3(0, 0.004 * sin(_time * 1.6), 0)
	var meet := Vector3(_x, 0.797, 0.437) + still_
	var tips := [meet + Vector3(0.034, 0.030 + 0.006 * into, 0.004), meet + Vector3(-0.022 - 0.022 * into, 0.026 + 0.012 * (1.0 - into), 0.022) + circle]
	var hands := [Vector3(_x * 0.50 - 0.245, 0.728, 0.375) + still_, Vector3(_x * 0.50 + 0.245, 0.730, 0.380) + circle * 0.8 + Vector3(-0.012 * into, 0, 0) + still_]
	for i in 2:
		var tip: Vector3 = tips[i]
		var way_ := (tip - (hands[i] as Vector3) - Vector3(0, 0.012, 0.02)).normalized()
		var side := way_.cross(Vector3(0, 0, 1)).normalized()
		_needles[i].transform = Transform3D(Basis(side, way_, side.cross(way_)), tip - way_ * KnittingModels.NEEDLE)
	# Hands of their own for this. Sitting on the ground they would lean on it.
	if person.action == "floor" and "_hand" in person and person.has_method("_bend"):
		var from_ground := person.rig.of(PersonModel.CHEST).affine_inverse()
		for i in 2:
			person._hand[i] = from_ground * (hands[i] as Vector3)
			person._pole[i] = Vector3(-0.9 if i == 0 else 0.9, -0.55, -0.35)
		person._nod.x = lerpf(person._nod.x, 0.16, 0.5)
		person._bend()
		person.rig.show_pose()
	person.look_at_point(person.global_transform * Vector3(_x, 0.74, 0.45), 0.3)


## The wool from its ball over the rim to the needles.
func _draw_thread() -> void:
	var i := KnittingModels.WOOL.find(wool())
	var from: Vector3 = _lap.global_transform.affine_inverse() * (_balls[i].global_transform.origin + Vector3(0, 0.07, 0))
	var to: Vector3 = _needles[1].transform * Vector3(0, KnittingModels.NEEDLE - 0.05, 0.012)
	var out := 0.09 if from.x >= -0.05 else 0.05
	var middle_ := from.lerp(to, 0.62) + Vector3(out, 0.008 * sin(_time * 5.0) * _going - 0.06, 0.05)
	var m := MeshKit.new(1)
	m.glow = KnittingModels.MATT
	m.tube([from, from.lerp(middle_, 0.4) + Vector3(out * 0.5, 0.06, 0.02), middle_, to], [0.0095, 0.0095, 0.0095, 0.0095], KnittingModels.colour(wool()).darkened(0.06), 5, 14)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = m.points
	a[Mesh.ARRAY_NORMAL] = m.normals
	a[Mesh.ARRAY_COLOR] = m.colors
	a[Mesh.ARRAY_TEX_UV2] = m.extras
	a[Mesh.ARRAY_INDEX] = m.indices
	var mesh := _thread.mesh as ArrayMesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


# --- The first time it gets it ----------------------------------------------------------------------------------------


const WINDS := 4.5  ## Seconds for the scarf to go round.


func _try_wearing() -> void:
	if game.pastimes.is_on() or game.mode != game.Mode.HOME or game.hud.is_open() or game.together.away.on():
		if not game.pastimes.is_on() and game.mode in [game.Mode.PROW, game.Mode.LOOKING, game.Mode.SHORE]:
			_wear_due = false
			_put_on()
		return
	if game.travel.untouched > 20.0:  # New things wait until somebody looks.
		return
	_wear_due = false
	_phase = "wear"
	start()


func _begin_wearing() -> void:
	kept().shown = true
	_put_on()
	_wear_t = 0.0
	_glad = false
	_scarf.wind(1.0 if game.view.still else 0.0)
	look_from = {"at": func() -> Vector3: return game.crab.eyes_position() - Vector3(0, 2.5, 0), "yaw": -0.42, "pitch": 0.13, "distance": 18.0, "fov": 40.0, "lift": 0.0}
	game.view.blink()
	game.travel.busy = true  # So that it looks where it is told to.
	game.crab.duck.fill(0.0)


func _wear(dt: float) -> void:
	_wear_t += dt
	var crab: CrabModel = game.crab
	var k := clampf((_wear_t - 0.8) / WINDS, 0.0, 1.0)
	if not game.view.still:
		_scarf.wind(smoothstep(0.0, 1.0, k))
	if k < 1.0:
		crab.look_at_point(_scarf.wound_to(smoothstep(0.0, 1.0, k)), 0.3)
	elif _wear_t < WINDS + 3.2:  # Down at itself, one side and the other.
		crab.look_at_point(_scarf.wound_to(0.02 if _wear_t < WINDS + 2.0 else 0.98), 0.3)
	else:
		crab.look_at_point(game.view.global_position, 0.3)
		if not _glad:
			_glad = true
			crab.happy = 3.0
			game.sound.play("crab")
	if _wear_t > WINDS + 7.0:
		leave()


func _end_wearing() -> void:
	game.travel.busy = false
	if _scarf and is_instance_valid(_scarf):
		_scarf.wind(1.0)
	_phase = ""
	game.view.blink()
