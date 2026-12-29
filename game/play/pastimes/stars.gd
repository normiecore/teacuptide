extends Pastime
## Lying back. At night stars can be joined into shapes, which stay over the home for good. By day there are clouds to
## blow along: pushed apart they gather again as something else. Stars belong to the world, not to the crab, so the sky
## turns when it does. The clouds are only there while somebody lies looking at them.
## Friends join up the same sky, which belongs to whoever lives there. Two threads held out to each other tie the two stars
## together. Said between phones: join {j: [a, b]}, wipe {u: [a, b], at}, hold {h: star, v: where the thumb is}, {h: -1} for no
## longer, and all {all: every pair}, from the host. A friend takes down only what was put up since the visit began.

const SLOTS := 340  ## Places for stars all round. Some stay empty, or it would look like a pattern.
const LOWEST := 0.13  ## Sines of the lowest and the highest star.
const HIGHEST := 0.985
const MOST := 300  ## Threads that are kept.
const NEAR := 48.0  ## Points round a star in which a thumb lights it.
const PASSING := 31.0  ## The same while it slides from one to the next.
const ON_LINE := 24.0
const SLIP := 14.0
const REST := 3.5  ## Seconds without a touch before Nipper looks at what was made.
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16]
const TINTS := ["fff1c9", "ffe0a6", "d5e4ff", "ffd0b8", "e6dcff", "fff8e8"]
const CLOUDS := 6
const AWAY := 460.0  ## Metres to the clouds.
const WIDE := 0.96  ## Radians to either side in which they drift. More than one can see.
const LOOSE := 3.0  ## Seconds a cloud stays in bits.
const GATHER := 9.0

const NIGHT_FIRST := "Join a few up. They stay where you put them."
const DAY_FIRST := "Blow on one. Go on, nobody is looking."
const IDEAS := ["Clear night. You could lie back and join up a few stars.", "The hammock has the best view of the sky. So has the grass.", "I once joined eleven stars into a teapot. Look up, it may still be there."]
## What a shape looks like to him, by what kind of shape it is.
const SEES := {
	"line": ["That's a fishing rod. No fish yet.", "A walking stick. Somebody left it up there.", "The road home. Roughly.", "That's a worm. A noble one."],
	"tall": ["A lighthouse. Nobody in.", "That's a giraffe, thinking.", "A ladder. I would not climb it.", "A candle. It should last."],
	"wide": ["A long boat. Room for a cup.", "That's a cat, stretching.", "The hills over by the river. Good likeness.", "A caterpillar. Early for the time of year."],
	"three": ["A slice of cake. Mine, I believe.", "That's a tent. Two could sleep in it.", "A sail. Going nowhere, nicely."],
	"four": ["A kite. No string to worry about.", "That's a window. Someone left the light on.", "A biscuit tin. Let's not open it."],
	"round": ["That's a cushion. It has been sat on.", "A pond. With the moon's own ducks.", "A teacup. I have looked into it.", "That's a loaf. Still warm.", "A turnip. A proud one."],
	"handle": ["That's a ladle. Soup for everybody.", "A frying pan. Useful.", "A magnifying glass. For the small stars.", "A balloon. Hold on to it."],
	"pot": ["That's a kettle.", "A teapot. Handle and all.", "A watering can. For the rain, I suppose."],
	"loops": ["Spectacles. So that's where they went.", "A butterfly. It has settled.", "That's a snail with two houses."],
	"branch": ["A crab. Obviously.", "That's a tree in winter.", "A gull's footprint. A big gull.", "A starfish. In the right place at last.", "An umbrella, after the wind."],
	"many": ["That's the whole village. I can see your roof.", "A dragon. The kind that knits.", "Bartle's beard. To the life."],
}
const CLOUD_SEES := {"whale": ["A whale. He's off to the west."], "teapot": ["That's a teapot. Finally."], "rabbit": ["A rabbit. Don't sneeze."], "crab": ["That one's a crab. Fine figure."],
	"boat": ["A boat. Smooth crossing."], "snail": ["A snail. In no hurry, like us."], "cat": ["That's a cat, asleep. Shh."], "tree": ["A tree. It'll blow over."]}

var dirs := PackedVector3Array()  ## Where the stars stand. Their numbers are in saves, so this must never change.
var sizes := PackedFloat32Array()
var lines := []  ## Pairs of star numbers, oldest first, the same array as in the save.

var _stars := MultiMeshInstance3D.new()
var _threads := MultiMeshInstance3D.new()
var _awake := 0.0
var _lit := PackedFloat32Array()  ## How brightly each shines just now, and how brightly it should.
var _joined := PackedFloat32Array()
var _busy := {}  ## Stars still changing.
var _plucks := []  ## Threads that still tremble: {pair, t}.
var _wipes := []  ## Threads on their way out: {pair, at, t}.
var _tense := false  ## Whether anything drawn as a thread has moved.
var _from := -1  ## The star the thumb hangs on to.
var _seen := PackedVector2Array()
var _thumb := Vector2.ZERO
var _start := Vector2.ZERO
var _down := false
var _on_thread := []  ## The thread under the thumb, and where along it.
var _slid := 0.0
var _theirs := {}  ## At a friend's, what is over their home. It is never kept here.
var _tonight := []  ## Pairs joined since the visit began.
var _holds := {}  ## Friends with a star at their thumb: id to {star, to, was}.
var _say_wait := 0.0  ## Until the next word of where the thumb is.
var _loose_end := {}  ## A thread that was let go in empty sky slips back: {star, to, t}.
var _last := -1  ## The star last joined.
var _rest := 0.0
var _told := {}
var _spoken := ["", ""]
var _hint := 0.0
var _idea := -1

var _clouds := []
var _balls := MultiMeshInstance3D.new()
var _facing := 0.0
var _there := 0.0  ## How far the clouds are there at all.
var _packed := PackedVector4Array()
var _shapes_left := []


func build() -> void:
	_place_stars()
	for pair: Array in [[_stars, "stars", StarModels.star(), dirs.size()], [_threads, "star_lines", StarModels.thread(), MOST + 12], [_balls, "clouds", StarModels.ball(), CLOUDS * StarModels.EACH]]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = pair[1] == "stars"
		many.use_custom_data = pair[1] != "clouds"
		many.mesh = pair[2]
		many.instance_count = pair[3]
		var node: MultiMeshInstance3D = pair[0]
		node.multimesh = many
		var paint := ShaderMaterial.new()
		paint.shader = load("res://look/shaders/%s.gdshader" % pair[1])
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(-Vector3.ONE * 3000.0, Vector3.ONE * 6000.0)  # They go wherever the eye goes.
		node.visible = false
		game.add_child(node)
	for i in dirs.size():
		_stars.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, dirs[i]))
		_stars.multimesh.set_instance_color(i, Color(TINTS[_chance(i, 5) % TINTS.size()]))
	_threads.multimesh.visible_instance_count = 0
	_packed.resize(CLOUDS * StarModels.EACH)


func kept() -> Dictionary:
	return _theirs if game.together.away.on() else super()


func begin() -> void:
	if not game.together.away.on():
		_theirs = {}
	_holds.clear()
	var kept_ := kept()
	lines = []
	for pair: Variant in kept_.get("lines", []):  # Numbers come back from a file as floats, and a file may hold anything.
		if pair is Array and pair.size() == 2 and int(pair[0]) != int(pair[1]) and mini(int(pair[0]), int(pair[1])) >= 0 and maxi(int(pair[0]), int(pair[1])) < dirs.size():
			lines.append([int(pair[0]), int(pair[1])])
	while lines.size() > MOST:
		lines.pop_front()
	if kept_.has("lines"):
		kept_.lines = lines
	_plucks.clear()
	_wipes.clear()
	_loose_end = {}
	_from = -1
	_last = -1
	_told.clear()
	_count_joined()
	for i in dirs.size():
		_lit[i] = 0.0
		_show_star(i)
	_draw_threads()


func idea() -> Dictionary:
	if not _is_night():
		return {}
	_idea = (_idea + 1) % IDEAS.size()
	return {"say": IDEAS[_idea]}


# --- Beginning and ending -----------------------------------------------------------------------------------------------


func tap_home(_at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	if not game.walker.is_seated() or not _is_sky(origin, ray):
		return false
	if game.is_sure():
		start()
	return true


func tap_resting(_at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	if game.mode != game.Mode.HOME or not game.walker.is_seated() or not _is_sky(origin, ray):
		return false
	start()
	return true


## Whether a touch is on nothing but sky, well above where it meets the land.
func _is_sky(origin: Vector3, ray: Vector3) -> bool:
	if ray.y < 0.10 or game.here_home().tile_under(origin, ray) != null or game.ashore.crab_along(origin, ray) < INF:
		return false
	return not _is_hidden(origin, ray, true)


func began() -> void:
	var yaw := _best_yaw()
	if not game.walker.is_seated():
		game.uses.sit_here(yaw + PI)
	look_from = {"at": _head, "yaw": yaw, "pitch": 0.03, "distance": 3.3, "fov": 72.0, "lift": 2.85}
	if game.person.action == "lie":  # Lower down, so the hammock still shows.
		look_from.merge({"distance": 2.7, "fov": 77.0, "lift": 1.55}, true)
	_rest = 0.0
	_hint = 2.4
	_down = false
	_from = -1
	_last = -1
	if not _is_night():
		_gather_clouds()


func ended() -> void:
	look_from = {}
	_let_go()
	_loose_end = {}
	_hint = 0.0


func _is_night() -> bool:
	return (game.together.away.light() if game.together.away.on() else game.light_now()) == "night"


func _head() -> Vector3:
	return game.person.global_position + Vector3(0, 0.55, 0)


## The way with the most open sky, sooner past the player's own back than into their face, and not into the moon.
func _best_yaw() -> float:
	var views: QuietViews = game.quiet.views
	views._measure()
	var base := _base()
	var best := 0.0
	var most := -INF
	for i in 24:
		var yaw := i * TAU / 24.0
		var way := Vector3(sin(yaw + base), 0, cos(yaw + base))
		var eye: Vector3 = _head() + way * 3.3
		var score := 0.0
		for box in views._boxes.size():
			if views._boxes[box].grow(0.5).has_point(views._into[box] * eye):
				score -= 5.0
		for up: float in [0.12, 0.35, 0.6, 0.85, 1.08]:
			for side: float in [-0.3, 0.0, 0.3]:
				var ray := (-way).rotated(Vector3.UP, side) * cos(up) + Vector3.UP * sin(up)
				score -= (0.25 if up < 0.2 else 0.6) * float(_is_hidden(eye, ray, false))
		if game.person.action == "lie":
			score += 0.3 * absf(sin(yaw + base - game.person.global_rotation.y))
		elif game.walker.is_seated():
			score += 0.5 * cos(yaw + base - game.person.global_rotation.y - PI)
		var moon := absf(wrapf(yaw + base + PI - game.look.sun_yaw, -PI, PI))
		score -= 1.0 * (1.0 - smoothstep(0.35, 0.7, moon))
		score -= 0.2 * absf(wrapf(yaw + base - game.view.global_rotation.y, -PI, PI))
		if score > most:
			most = score
			best = yaw
	return best


func _base() -> float:
	return game.shore.rotation.y if game.shore else game.crab.yaw()


func _is_hidden(eye: Vector3, ray: Vector3, measure: bool) -> bool:
	var views: QuietViews = game.quiet.views
	if measure:
		views._measure()
	for i in views._boxes.size():
		if views._boxes[i].intersects_ray(views._into[i] * eye, views._into[i].basis * ray):
			return true
	if ray.y < 0.4:
		for i in range(1, 20):
			var p := eye + ray * i * 9.0
			if game.island.height(p.x, p.z) > p.y:
				return true
	return false


# --- Every frame ----------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	var night: bool = _is_night()
	if _awake != float(on):
		_awake = move_toward(_awake, float(on), dt / 1.6)
		game.look.open_sky(_awake)
	var show_night: bool = game.look.night > 0.3 and (on or _awake > 0.0 or not lines.is_empty())
	_stars.visible = show_night
	_threads.visible = show_night
	if show_night:
		var shown := smoothstep(0.0, 1.0, _awake)
		_stars.material_override.set_shader_parameter("awake", shown)
		_threads.material_override.set_shader_parameter("awake", shown)
		_move_stars(dt)
	_there = move_toward(_there, float(on and not night), dt / 1.5)
	if _there > 0.0 and _clouds.is_empty():  # The morning has come while somebody lay there.
		_gather_clouds()
	_balls.visible = _there > 0.0
	if _balls.visible:
		_move_clouds(dt)
	if not on:
		return
	_tell_thumb(dt)
	_rest = 0.0 if _down else _rest + dt
	if _hint > 0.0:
		_hint -= dt
		if _hint <= 0.0:
			var which := "night" if night else "day"
			if not super.kept().has(which):  # Once ever.
				super.kept()[which] = true
				say(NIGHT_FIRST if night else DAY_FIRST, 5.0, "Nipper")
	if night and _last >= 0 and _rest > REST:
		_look_at_shape(_last)
		_last = -1


# --- The thumb ------------------------------------------------------------------------------------------------------------


## From one star to the next and on to a third. By day, along the clouds.
func trail() -> Dictionary:
	if not _is_night():
		return {"id": "clouds", "path": across([[0.24, 0.34], [0.76, 0.34]]), "any": true} if _there > 0.9 else {}
	if not lines.is_empty():
		return {}
	_look()
	var size: Vector2 = game.get_viewport().get_visible_rect().size
	var path := PackedVector2Array()
	for want: Vector2 in [Vector2(0.28, 0.30), Vector2(0.55, 0.22), Vector2(0.74, 0.36)]:
		var star := _star_at(size * want, 90.0)
		if star >= 0 and not path.has(_seen[star]):
			path.append(_seen[star])
	return {"id": "stars", "path": path, "any": true} if path.size() > 1 else {}


func next_step() -> Dictionary:
	if not _is_night():
		return step_of("clouds", Callable(), {"id": "clouds"})
	return step_of("stars", Callable(), {"id": "stars"})


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.position)
		else:
			_thumb = event.position
			if event.canceled:
				_let_go()
			else:
				_lift()
		return
	if not _down:
		return
	var was := _thumb
	_thumb = event.position
	_slid = maxf(_slid, _thumb.distance_to(_start))
	if not _is_night():
		if _from >= 0:  # Morning has come under the thumb.
			_light(_from, 0.0)
		_from = -1
		_blow(event.relative)
	elif _from >= 0:
		_slide(was)
	elif _slid > SLIP:
		if not _on_thread.is_empty():  # Not a touch on the thread after all.
			_on_thread = []
			_from = _star_at(_start, NEAR, true)
			if _from >= 0:
				_ring(_from, 0.45)
				_slide(_start)
				return
		_turn(event.relative)


func _press(at: Vector2) -> void:
	_down = true
	_start = at
	_thumb = at
	_slid = 0.0
	_on_thread = []
	_from = -1
	if not _is_night():
		return
	_from = _star_at(at, NEAR * 0.5, true)
	if _from < 0:
		_on_thread = _thread_at(at)
		if not _on_thread.is_empty() and not may_wipe(_on_thread[0]):
			say(Friends.say_in("alongside", "stars_theirs", {"host": game.together.host_name()}), 4.0)
			_on_thread = []
			return
		if _on_thread.is_empty():
			_from = _star_at(at, NEAR)
	if _from >= 0:
		_ring(_from, 0.5)


## All the way from where the thumb was, because a quick one passes several stars between two frames.
func _slide(was: Vector2) -> void:
	_look()
	var steps := clampi(ceili(was.distance_to(_thumb) / 14.0), 1, 24)
	for i in steps:
		var to := _star_at(was.lerp(_thumb, (i + 1.0) / steps), PASSING)
		if to >= 0 and to != _from:
			_join(_from, to)
			_light(_from, 0.0)
			_from = to
	_tense = true


func _lift() -> void:
	if not _down:
		return
	if not _on_thread.is_empty() and _slid <= SLIP:
		_wipe(_on_thread[0], _on_thread[1])
	elif _from >= 0:
		var to := _star_at(_thumb, NEAR, true)
		if to >= 0 and to != _from and _slid > SLIP and _screen(_from).distance_to(_thumb) > PASSING:
			_join(_from, to)
		elif _slid > SLIP:
			_loose_end = {"star": _from, "to": _ray(_thumb), "t": 0.0}
	_let_go()


func _let_go() -> void:
	_down = false
	if _from >= 0:
		_light(_from, 0.0)
	_from = -1
	_on_thread = []
	_tense = true


## Empty sky follows the thumb round.
func _turn(by: Vector2) -> void:
	game.view.turn -= by.x * 0.0042


func _ray(at: Vector2) -> Vector3:
	return game.view.project_ray_normal(at)


func _screen(star: int) -> Vector2:
	return _on_screen(dirs[star])


func _on_screen(dir: Vector3) -> Vector2:
	var view: View = game.view
	if (-view.global_basis.z).dot(dir) < 0.2:
		return Vector2.INF
	return view.unproject_position(view.global_position + dir * 100.0)


func _is_by_moon(dir: Vector3) -> bool:
	return dir.angle_to(Look._direction(game.look.sun_yaw, 0.30)) < 0.13


## Where every star is on the screen just now. Worked out once for a whole stroke between two frames.
func _look() -> void:
	_seen.resize(dirs.size())
	for i in dirs.size():
		_seen[i] = Vector2.INF if _is_by_moon(dirs[i]) else _screen(i)


func _star_at(at: Vector2, reach: float, look_again := false) -> int:
	if look_again:
		_look()
	var best := -1
	var near := reach
	for i in _seen.size():
		var gap := _seen[i].distance_to(at)
		if gap < near:
			near = gap
			best = i
	return best


func _thread_at(at: Vector2) -> Array:
	var best := []
	var near := ON_LINE
	for pair: Array in lines:
		var a := _screen(pair[0])
		var b := _screen(pair[1])
		if a == Vector2.INF or b == Vector2.INF:
			continue
		var on_it := Geometry2D.get_closest_point_to_segment(at, a, b)
		if on_it.distance_to(at) < near:
			near = on_it.distance_to(at)
			best = [pair, on_it.distance_to(a) / maxf(a.distance_to(b), 1.0)]
	return best


# --- Stars and threads ----------------------------------------------------------------------------------------------------


## A number that is the same on every phone and for ever.
static func _chance(i: int, what: int) -> int:
	var x := (i * 7919 + what * 104729 + 12345) & 0x7fffffff
	for round_ in 3:
		x = (x * 1103515245 + 12345) & 0x7fffffff
		x = x ^ (x >> 11)
	return x


static func _part(i: int, what: int) -> float:
	return float(_chance(i, what) % 10007) / 10007.0


func _place_stars() -> void:
	for i in SLOTS:
		if _part(i, 1) < 0.17:
			continue
		var high := lerpf(LOWEST, HIGHEST, (i + 0.5 + (_part(i, 2) - 0.5) * 24.0) / SLOTS)
		high = clampf(high, LOWEST, HIGHEST)
		var round_ := i * 2.39996323 + (_part(i, 3) - 0.5) * 0.16 / sqrt(1.0 - high * high)
		var flat := sqrt(1.0 - high * high)
		dirs.append(Vector3(sin(round_) * flat, high, cos(round_) * flat))
		var k := _part(i, 4)
		sizes.append(0.0074 + 0.0022 * k + (0.0044 if k > 0.80 else 0.0))
	_lit.resize(dirs.size())
	_joined.resize(dirs.size())


func _show_star(i: int) -> void:
	_stars.multimesh.set_instance_custom_data(i, Color(_lit[i], _joined[i], _part(i, 6), sizes[i]))


## Lights a star or lets it go back to how it was.
func _light(i: int, to: float) -> void:
	_busy[i] = to


func _ring(i: int, loud: float) -> void:
	_light(i, 1.0)
	sound("note", loud, _note(i))


## Every star has its own note, higher up in the sky a higher one.
func _note(i: int) -> float:
	var at := clampi(int(dirs[i].y * SCALE.size() * 0.8 + _part(i, 7) * 2.4), 0, SCALE.size() - 1)
	return pow(2.0, (12 + SCALE[at]) / 12.0)


func _join(a: int, b: int, by := "me") -> void:
	_ring(b, 0.6)
	if by == "me":
		_last = b
		share({"j": [a, b]})
	for pair: Array in lines:
		if pair == [a, b] or pair == [b, a]:
			_pluck(pair)
			return
	var fresh := [a, b]
	lines.append(fresh)
	_tonight.append(fresh)
	while lines.size() > MOST:
		lines.pop_front()
	kept().lines = lines
	game.sim.dirty = true
	_pluck(fresh)
	_count_joined()


func _pluck(pair: Array) -> void:
	_plucks = _plucks.filter(func(p: Dictionary) -> bool: return p.pair != pair)
	_plucks.append({"pair": pair, "t": 0.0})
	_tense = true


func _wipe(pair: Array, at: float, by := "me") -> void:
	if by == "me":
		share({"u": pair, "at": snappedf(at, 0.01)})
	lines.erase(pair)
	kept().lines = lines
	game.sim.dirty = true
	_plucks = _plucks.filter(func(p: Dictionary) -> bool: return p.pair != pair)
	_wipes.append({"pair": pair, "at": at, "t": 0.0})
	if _last in pair:
		_last = -1
	sound("cloth", 0.25, 1.5)
	sound("note", 0.22, _note(pair[0]) * 0.5)
	_count_joined()


func _count_joined() -> void:
	var was := _joined.duplicate()
	_joined.fill(0.0)
	for pair: Array in lines:
		_joined[pair[0]] = 1.0
		_joined[pair[1]] = 1.0
	for i in dirs.size():
		if was[i] != _joined[i]:
			_show_star(i)


func _move_stars(dt: float) -> void:
	for i: int in _busy.keys():
		_lit[i] = lerpf(_lit[i], _busy[i], 1.0 - exp(-dt * (14.0 if _busy[i] > _lit[i] else 2.2)))
		if absf(_lit[i] - _busy[i]) < 0.004:
			_lit[i] = _busy[i]
			_busy.erase(i)
		_show_star(i)
	for p: Dictionary in _plucks:
		p.t += dt
	for w: Dictionary in _wipes:
		w.t += dt / 0.9
	if not _loose_end.is_empty():
		_loose_end.t += dt / 0.45
	if _tense or _down or not _holds.is_empty() or not _plucks.is_empty() or not _wipes.is_empty() or not _loose_end.is_empty():
		_draw_threads()
		_plucks = _plucks.filter(func(p: Dictionary) -> bool: return p.t < 5.0)
		_wipes = _wipes.filter(func(w: Dictionary) -> bool: return w.t < 1.0)
		if not _loose_end.is_empty() and _loose_end.t >= 1.0:
			_loose_end = {}
		else:
			_tense = false


func _draw_threads() -> void:
	var n := 0
	var trembling := {}
	for p: Dictionary in _plucks:
		trembling[p.pair] = p.t
	for pair: Array in lines:
		var aside := 0.0
		var warm := 0.0
		if trembling.has(pair):
			var t: float = trembling[pair]
			warm = exp(-t * 0.9)
			if not game.view.still:
				aside = 0.011 * cos(t * 21.0) * exp(-t * 3.6)
		n = _thread(n, dirs[pair[0]], dirs[pair[1]], Color(aside, 0.0, 0.0, warm))
	for w: Dictionary in _wipes.slice(0, 8):
		n = _thread(n, dirs[w.pair[0]], dirs[w.pair[1]], Color(0.0, maxf(smoothstep(0.0, 1.0, w.t), 0.001), w.at, 0.3))
	if _from >= 0 and _slid > 6.0:
		n = _thread(n, dirs[_from], _ray(_thumb), Color(0.0, 0.0, 0.0, 1.0))
	for one: Dictionary in _holds.values():
		if one.star >= 0:
			n = _thread(n, dirs[one.star], one.to, Color(0.0, 0.0, 0.0, 1.0))
	if not _loose_end.is_empty():
		var a := dirs[_loose_end.star]
		var k := 1.0 - smoothstep(0.0, 1.0, _loose_end.t)
		if k > 0.02:
			n = _thread(n, a, a.slerp(_loose_end.to, k), Color(0.0, 0.0, 0.0, k))
	_threads.multimesh.visible_instance_count = n


func _thread(n: int, a: Vector3, b: Vector3, how: Color) -> int:
	if n >= _threads.multimesh.instance_count or a.is_equal_approx(b):
		return n
	_threads.multimesh.set_instance_transform(n, Transform3D(Basis(a, b, a.cross(b)), Vector3.ZERO))
	_threads.multimesh.set_instance_custom_data(n, how)
	return n + 1


# --- What Nipper sees -----------------------------------------------------------------------------------------------------


## Every star that hangs together with this one, and the threads between them.
func shape_of(star: int) -> Dictionary:
	var stars := {star: 0}
	var threads := []
	var grew := true
	while grew:
		grew = false
		for pair: Array in lines:
			if pair not in threads and (stars.has(pair[0]) or stars.has(pair[1])):
				threads.append(pair)
				for end: int in pair:
					stars[end] = stars.get(end, 0) + 1
				grew = true
	return {"stars": stars, "threads": threads}


## Which kind of thing it could be: how many stars, closed or open, tall or wide.
func kind_of(shape: Dictionary) -> String:
	var stars: Dictionary = shape.stars
	var n := stars.size()
	var loops: int = shape.threads.size() - n + 1
	var ends: int = stars.values().count(1)
	var middle := Vector3.ZERO
	for i: int in stars:
		middle += dirs[i]
	middle = middle.normalized()
	var right := Vector3.UP.cross(middle).normalized()
	var up := middle.cross(right)
	var box := Rect2(dirs[stars.keys()[0]].dot(right), dirs[stars.keys()[0]].dot(up), 0, 0)
	for i: int in stars:
		box = box.expand(Vector2(dirs[i].dot(right), dirs[i].dot(up)))
	if n >= 15:
		return "many"
	if loops >= 2 and n >= 5:
		return "pot" if ends > 0 else "loops"
	if loops >= 1:
		return "three" if n == 3 else ("handle" if ends > 0 else ("four" if n == 4 else "round"))
	if stars.values().max() >= 3:
		return "branch"
	if box.size.y > box.size.x * 1.7:
		return "tall"
	if box.size.x > box.size.y * 1.7:
		return "wide"
	return "line"


func _look_at_shape(star: int) -> void:
	var shape := shape_of(star)
	if shape.stars.size() < 3 or not game.quiet.is_watched():
		return
	var known: int = shape.stars.keys().min()
	if shape.threads.size() < int(_told.get(known, 0)) + 3 and _told.has(known):  # He has said what it is.
		return
	_told[known] = shape.threads.size()
	_name(SEES[kind_of(shape)])


func _name(from: Array) -> void:
	var some := from.filter(func(l: String) -> bool: return l not in _spoken)
	var line: String = some.pick_random() if not some.is_empty() else ""
	if line == "":
		return
	_spoken.append(line)
	say(line, 4.5, "Nipper")


# --- Clouds ---------------------------------------------------------------------------------------------------------------


func _gather_clouds() -> void:
	if _balls.visible and not _clouds.is_empty():
		return
	_clouds.clear()
	for i in CLOUDS:
		var c := {"round": _ahead() + lerpf(-WIDE, WIDE, (i + 0.5) / CLOUDS), "high": [0.84, 0.52, 0.98, 0.60, 0.88, 0.48][i], "size": [0.17, 0.14, 0.15, 0.155, 0.15, 0.165][i],
			"drift": Vector2.ZERO, "blown": 0.0, "apart": -1.0, "shape": "", "at": [], "speed": [], "to": StarModels.balls(StarModels.PLAIN[i % 3])}
		c.home = c.high
		for b: Vector4 in c.to:
			c.at.append(b)
			c.speed.append(Vector3.ZERO)
		_clouds.append(c)


## Which way one looks when lying there. Clouds that drift out on one side come in on the other, both out of sight.
func _ahead() -> float:
	if on:
		_facing = _base() + look_from.yaw + game.view.turn + PI
	return _facing


func _cloud_dir(c: Dictionary) -> Vector3:
	return Vector3(sin(c.round) * cos(c.high), sin(c.high), cos(c.round) * cos(c.high))


## A breath: what the thumb passes over goes along with it, and what is hit hard enough comes apart.
func _blow(by: Vector2) -> void:
	for c: Dictionary in _clouds:
		var dir := _cloud_dir(c)
		var middle := _on_screen(dir)
		if middle == Vector2.INF:
			continue
		var points := _on_screen((dir + Vector3.UP.cross(dir).normalized() * -0.05).normalized()).distance_to(middle) / 0.05 * float(c.size)  # In one of its own units.
		var here := (_thumb - middle) / points * Vector2(1, -1)
		var push := by / points * Vector2(1, -1)
		var felt := 0.0
		for i in StarModels.EACH:
			var b: Vector4 = c.at[i]
			var near := exp(-pow(here.distance_to(Vector2(b.x, b.y)) / 0.62, 2.0))
			felt += near
			if not game.view.still:
				c.speed[i] = (c.speed[i] + Vector3(push.x, push.y, 0) * near * 1.7).limit_length(1.9)
		felt /= StarModels.EACH
		c.drift += push * felt * float(c.size) * 0.40
		c.blown += push.length() * felt
		if c.blown > 0.42 and c.apart < 0.0:
			_scatter(c, push.normalized())


func _scatter(c: Dictionary, way: Vector2) -> void:
	c.apart = 0.0
	sound("scoop", 0.12, 0.7)
	sound("cloth", 0.35, 0.55)
	var next := _next_shape()
	c.shape = next
	var to := StarModels.balls(StarModels.SHAPES[next])
	if way.x > 0.0 and next in ["whale", "rabbit", "snail", "cat"]:  # It faces the way it was blown.
		for i in to.size():
			to[i].x = -to[i].x
	# Each ball goes to the place most like where it is, so nothing has to cross over.
	var order := range(StarModels.EACH)
	order.sort_custom(func(a: int, b: int) -> bool: return c.at[a].x < c.at[b].x)
	to.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.x < b.x)
	for i in order.size():
		c.to[order[i]] = to[i]
	if game.view.still:
		return
	for i in StarModels.EACH:
		var a := i * 2.39996
		var out := Vector2(c.at[i].x, c.at[i].y) * 0.9 + Vector2(cos(a), sin(a)) * 0.5
		c.speed[i] += Vector3(out.x + way.x * 0.7, out.y + way.y * 0.7, sin(a * 3.0) * 0.4) * randf_range(0.5, 0.9)


func _next_shape() -> String:
	if _shapes_left.is_empty():
		_shapes_left = StarModels.SHAPES.keys()
		_shapes_left.shuffle()
	for c: Dictionary in _clouds:
		if c.shape in _shapes_left and _shapes_left.size() > 1 and _shapes_left.back() == c.shape:
			_shapes_left.push_front(_shapes_left.pop_back())
	return _shapes_left.pop_back()


func _move_clouds(dt: float) -> void:
	var ahead := _ahead()
	var still: bool = game.view.still
	var grown := smoothstep(0.0, 1.0, _there)
	for k in _clouds.size():
		var c: Dictionary = _clouds[k]
		c.blown = move_toward(c.blown, 0.0, dt * 0.5)
		c.drift = c.drift.limit_length(0.30) * exp(-dt * 0.7)
		var wind := 0.0 if still else 0.0045
		c.round -= (wind + c.drift.x) * dt / cos(c.high)
		c.round = ahead + wrapf(wrapf(c.round - ahead, -PI, PI), -WIDE, WIDE)
		c.high = clampf(c.high + c.drift.y * dt + (c.home - c.high) * (1.0 - exp(-dt * 0.08)), 0.40, 1.02)
		# How firmly it is itself: not at all while in bits, then more and more.
		var firm := 1.0
		if c.apart >= 0.0:
			c.apart += dt
			firm = smoothstep(LOOSE, LOOSE + GATHER, c.apart)
			if c.apart > LOOSE + GATHER + 1.5:
				c.apart = -1.0
				c.blown = 0.0
				sound("note", 0.25, pow(2.0, [12, 16, 19][k % 3] / 12.0))
				if on and randf() < 0.65 and game.quiet.is_watched() and game.hud.toast_text() == "":
					_name(CLOUD_SEES[c.shape])
		var dir := _cloud_dir(c)
		var right := dir.cross(Vector3.UP).normalized()
		var up := right.cross(dir)
		var size: float = c.size * AWAY
		for i in StarModels.EACH:
			var b: Vector4 = c.at[i]
			var to: Vector4 = c.to[i]
			var r := to.w
			if c.apart >= 0.0:
				r = lerpf(0.19 + 0.06 * sin(i * 2.7), to.w, smoothstep(0.25, 0.95, firm))
				if still:  # Goes small and comes back as something else, where it is.
					r = to.w * smoothstep(LOOSE + 1.0, LOOSE + 5.0, c.apart)
			if still:
				if c.apart < 0.0 or c.apart > LOOSE:
					b = Vector4(to.x, to.y, to.z, b.w)
			else:
				var v: Vector3 = c.speed[i]
				var off := Vector3(to.x - b.x, to.y - b.y, to.z - b.z)
				v += off * dt * (5.0 * firm * firm if c.apart >= 0.0 else 7.0)
				if firm < 1.0:  # In bits they go slowly round each other, and none goes far.
					var loose := (1.0 - firm) * dt
					var pull := 1.5 * smoothstep(0.6, 1.6, Vector2(b.x, b.y).length())
					v += Vector3(-b.y * 0.32 - b.x * pull, b.x * 0.32 - b.y * pull * 1.3, -b.z * 0.6) * loose
					v += Vector3(sin(game.time() * 0.6 + i * 1.9), cos(game.time() * 0.5 + i * 2.6), 0.0) * 0.16 * loose
				v *= exp(-dt * lerpf(1.1, 3.6, firm))
				c.speed[i] = v
				b += Vector4(v.x, v.y, v.z, 0.0) * dt
			b.w = lerpf(b.w, r, 1.0 - exp(-dt * 1.6))
			c.at[i] = b
			var p := dir * AWAY + (right * b.x + up * b.y - dir * b.z) * size
			_packed[k * StarModels.EACH + i] = Vector4(p.x, p.y, p.z, b.w * size * grown)
	_balls.material_override.set_shader_parameter("balls", _packed)
	_balls.material_override.set_shader_parameter("melt", 3.3 * grown)


# --- With friends -----------------------------------------------------------------------------------------------------


func visit_began() -> void:
	_tonight.clear()
	_theirs = {}
	if game.together.away.on():
		begin()


## Only what was put up since they came, unless this is the player's own sky.
func may_wipe(pair: Array) -> bool:
	return not game.together.away.on() or _tonight.any(func(p: Array) -> bool: return p[0] in pair and p[1] in pair)


func go_to() -> void:
	if may_join() and game.mode in [game.Mode.HOME, game.Mode.VISITING]:
		game.walker.stop()
		start()


func may_join() -> bool:
	return _is_night() and game.together.my_place() == 0


func for_newcomer() -> Dictionary:
	return {"all": lines}


## Where the thumb is, a few times a second, and that it has let go.
func _tell_thumb(dt: float) -> void:
	var holds := _from >= 0 and _down and _is_night()
	if holds:
		for one: Dictionary in _holds.values():
			if one.star >= 0 and one.star != _from and _slid > SLIP and _ray(_thumb).angle_to(one.to) < 0.07 and not lines.any(func(p: Array) -> bool: return one.star in p and _from in p):
				_join(_from, one.star)
	_say_wait -= dt
	if holds and _say_wait <= 0.0:
		_say_wait = 0.12
		var v := _ray(_thumb)
		share({"h": _from, "v": [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]}, false)
		_said_hold = true
	elif not holds and _said_hold:
		_said_hold = false
		share({"h": -1})


var _said_hold := false


func left_by(id: String) -> void:
	if _holds.has(id):
		if _holds[id].star >= 0:
			_light(_holds[id].star, 0.0)
		_holds.erase(id)
		_tense = true


func _pair(value: Variant) -> Array:
	if not Friends.is_point(value, 2):
		return []
	var a := Friends.whole(value[0])
	var b := Friends.whole(value[1])
	return [a, b] if a != b and mini(a, b) >= 0 and maxi(a, b) < dirs.size() else []


func heard(id: String, with: Dictionary) -> void:
	var away: bool = game.together.away.on()
	if with.get("all") is Array:
		if away and id == game.together.party.host:
			_theirs = {"lines": with.all.slice(0, MOST).filter(func(p: Variant) -> bool: return not _pair(p).is_empty())}
			begin()
	elif with.has("j"):
		var pair := _pair(with.j)
		if not pair.is_empty() and (away or lines.size() < MOST):
			_join(pair[0], pair[1], id)
			if not _holds.has(id):
				_light(pair[1], 0.0)
	elif with.has("u"):
		var pair := _pair(with.u)
		for line: Array in lines:
			if not pair.is_empty() and line[0] in pair and line[1] in pair:
				if (away and id == game.together.party.host) or _tonight.any(func(p: Array) -> bool: return p[0] in pair and p[1] in pair):
					_wipe(line, clampf(Friends.number(with.get("at"), 0.5), 0.0, 1.0), id)
				break
	elif with.has("h"):
		var star := Friends.whole(with.h, -1)
		if star < 0 or star >= dirs.size() or not Friends.is_point(with.get("v"), 3):
			left_by(id)
			return
		var to := Vector3(with.v[0], with.v[1], with.v[2])
		if to.length() < 0.5 or to.length() > 1.5:
			return
		var one: Dictionary = _holds.get_or_add(id, {"star": -1, "to": to.normalized()})
		if one.star != star:
			if one.star >= 0:
				_light(one.star, 0.0)
			_light(star, 1.0)
		one.star = star
		one.to = to.normalized()
