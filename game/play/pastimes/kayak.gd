extends Pastime
## Up the rope from the Green Pool in a basket, and down the river in a kayak (world/river.gd, world/rope_line.gd). It is
## begun by touching the post. Somebody sits in the basket at the pool, goes up when they like, stays at the landing for as
## long as they like, and comes down the river, over the fall and back into the pool beside the post.
## Holding a thumb to one side goes there and paddles harder. With no thumb the river carries them past every stone.
##
## Friends each have a basket and a kayak of their own, and nobody waits for anybody. Whoever sets off takes along all who
## sit in a basket, or in a kayak. Between phones: kayak {g: stage, i: which kayak, r: a number that settles who moves up when
## two took the same}, unsure and ten times a second {g, i, s, u, v, l, p} on the way, and {all: true} for setting off together.

const Rope := preload("res://look/models/rope_models.gd")
const Boats := preload("res://look/models/kayak_models.gd")
const PLACE := "green_pool"
const HIGH := Vector3(0, 0.9, 0)  ## Where on the post a touch is meant for it.
const FIRST := 0.62  ## Metres up the rope from the post to the first basket,
const NEXT := 1.7  ## and from one to the next.
const LIFTS := 15.0  ## Seconds up to the landing,
const LOWERS := 2.6  ## and down from the last wheel to the ground.
const LANES := [1.85, 0.65, -0.55, -1.75]  ## Where the kayaks lie on the still pool, to the side.
const WAITS_AT := 3.1  ## And how far down it.
const LIP := 0.5  ## Metres before the end of the river at which it falls.
const WATCHES := 5.0  ## The same for when the view goes ahead to the pool.
const DRIFTS := 6.5  ## Seconds from the fall to the bank.
const PULLED_UP := Vector3(-3.15, 0.30, -14.5)
const BANK := Vector2i(4, -6)  ## Where somebody gets out.
const TELLS := 0.1
const FLOATS := [[17.5, 0.9, "driftwood"], [58.0, 1.1, "reeds"], [105.0, -0.9, "driftwood"], [129.0, -0.6, "fibre"]]  ## What drifts on the water: how far down, how far aside and what.
const GIVES := {"driftwood": 2, "reeds": 2, "fibre": 2}
const HEAP_ID := 90
const HEAP := {"clay": 2, "stone": 3}  ## And what lies up at the landing.

enum { AWAY, BASKET, UP, LANDING, RUN, FALL, POOL }

var stage := AWAY
var boat: KayakBoat
var _spare: KayakBoat  ## The other one, for whoever may come.
var _root: Node3D  ## In the river's space.
var _water: MeshInstance3D
var _sides: Node3D
var _basket: Node3D
var _other: Node3D  ## What comes down as somebody goes up.
var _heavy: Animal
var _idle_basket: Node3D  ## The one at the post for whoever comes.
var _idle_far := -1.0
var _which := 0
var _lot := 0  ## See `r` above.
var _far := 0.0  ## Metres up the rope.
var _from := 0.0
var _t := 0.0
var _clock := 0.0
var _down := false
var _pressed := Vector2.ZERO
var _pull := INF
var _slid := 0.0
var _look := Vector2.ZERO
var _eye := Vector3.ZERO
var _aim := Vector3.ZERO
var _cut := true
var _watching := false
var _tell_in := 0.0
var _again_in := 0.4
var _drops := []  ## Of water: [node, how fast it goes].
static var _drop: Mesh
var _friends := {}  ## Who is at it: id to {g, i, basket, boat, far, t, all}.
var _things: Array[Node3D] = []  ## What drifts, in the order of FLOATS.
var _heap: Node3D
var _guide: Animal
var _guide_at := 0.0
var _perched: Array[Animal] = []
var _crab: SmallCrabFigure
var _hidden: Node3D  ## The same crab, down on the beach.


func words_of(key: String) -> String:
	return game.words.kayak[key]


func _away() -> bool:
	return game.together.away.on()


## The Green Pool's own part of the beach, or null.
func _part() -> Shore:
	if game.shore == null:
		return null
	for part: Shore in game.shore.parts():
		if part.place == PLACE:
			return part
	return null


func _pulls_left() -> int:
	return 0 if _away() else Ways.PULLS - Ways.pulled(game.sim)


# --- The post ---------------------------------------------------------------------------------------------------------


func _post_at() -> Vector3:
	var part := _part()
	return part.to_global(part.extras.rope[0] + HIGH) if part and part.extras.has("rope") else Vector3.INF


func gap_ashore(at: Vector2) -> float:
	if game.shore == null or game.ashore.part().place != PLACE:
		return INF
	var post := _post_at()
	if not post.is_finite() or game.view.is_position_behind(post):
		return INF
	var gap: float = game.screen_gap(post, at)
	if is_instance_valid(_idle_basket) and _idle_basket.visible and _pulls_left() == 0:
		gap = minf(gap, game.screen_gap(_idle_basket.global_position - Vector3(0, 0.9, 0), at))
	return gap


func to_see() -> Vector3:
	return _post_at() if game.shore and game.ashore.part().place == PLACE else Vector3.INF


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH * 1.3:
		return false
	go_to()
	return true


func go_to() -> void:
	var part := _part()
	if part == null:
		return
	game.sound.play("step")
	game.walker.go([part.spot("rope")] as Array[Vector2i], true, arrive)


func arrive() -> void:
	if not may_begin(game.shore) or _part() == null:
		return
	if _pulls_left() > 0:
		_haul()
	else:
		start()


## Hand over hand, once for each touch, and the basket comes nearer. It stays down for good.
func _haul() -> void:
	game.person.rotation.y = PI
	game.person.action = "tie"
	game.sound.effect("creak", 0.8, 0.8)
	game.buzz(0.3)
	var n := Ways.pulled(game.sim)
	Named.do(game.sim, "monty", "rope", game.clock.now())
	game.hud.say(game.words.ways.rope_pull[mini(n, Ways.PULLS - 1)], 4.5)
	await pause(1.0)
	if game.person.action == "tie":
		game.person.action = ""
	if n + 1 == Ways.PULLS:
		game.sound.shimmer(1.8)
		game.nipper.well_done()
	game.save()


## The one that hangs there for whoever comes, as far off as it still is.
func _hang(dt: float) -> void:
	if _part() == null:
		if is_instance_valid(_idle_basket):
			_idle_basket.queue_free()
		_idle_basket = null
		_idle_far = -1.0
		return
	var to := FIRST + 2.6 * _pulls_left()
	if not is_instance_valid(_idle_basket):
		_idle_basket = Node3D.new()
		_idle_basket.name = "basket"
		game.add_child(_idle_basket)
		game.look.put_mesh(Rope.basket(), _idle_basket)
		_idle_far = to
	var was := _idle_far
	_idle_far = move_toward(_idle_far, to, dt * 2.6)
	_idle_basket.visible = not (stage in [BASKET, UP, LANDING] and _which == 0) and not _friends.values().any(func(f: Dictionary) -> bool: return f.g in [BASKET, UP, LANDING] and f.i == 0)
	_idle_basket.global_transform = Island.landing(River.PLACE) * _hung(_idle_far, signf(was - to))


## How a basket hangs so far up the rope.
func _hung(far: float, pulls := 0.0, down := false) -> Transform3D:
	var swing := 0.0 if game.less_motion() else 0.045 * sin(_clock * 1.4 + far * 0.05)
	return Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, swing + 0.08 * pulls), RopeLine.at(far, down) - Vector3(0, 0.11, 0))


# --- Beginning and ending ---------------------------------------------------------------------------------------------


func began() -> void:
	_open()
	_which = _free_place()
	_lot = randi() % 1000000
	_again_in = 0.4
	game.walker.stop()
	game.walker._hop.clear()
	game.walker._seated = true  # Off the tiles until they are back at the pool.
	_sit_in_basket()


func _sit_in_basket() -> void:
	stage = BASKET
	_t = 0.0
	_far = FIRST + NEXT * _which
	_basket.visible = true
	_down = false
	_pull = INF
	_look = Vector2.ZERO
	_blink()
	sound("basket", 0.6)
	_tell()


## Everything that is only there while somebody is at it.
func _open() -> void:
	if is_instance_valid(_root):
		return
	_root = Node3D.new()
	_root.name = "kayaking"
	game.add_child(_root)
	_root.transform = Island.landing(River.PLACE)
	_basket = _new_basket()
	_other = _new_basket()
	if Wildlife.has_met(game.here_sim(), "wombat"):
		_heavy = Animal.make(game.look, "wombat", 0)
		_heavy.position = Vector3(0, -Rope.HANGS - 0.30, 0)
		_heavy.rotation.y = -PI * 0.5
		_other.add_child(_heavy)
		_heavy.play("rest")
	else:
		var m := MeshKit.new(5)
		m.stuff = "rock"
		for i in 6:
			m.ball(Vector3(cos(i * 1.1) * 0.15, -Rope.HANGS - 0.14 + 0.05 * i, sin(i * 1.1) * 0.15), Vector3(0.17, 0.12, 0.15), Color("85897f").darkened(0.05 * (i % 3)), 9, 6, 0.12)
		game.look.put(m, _other)
	boat = KayakBoat.new(game.look, _root, _which)
	boat.node.visible = false


func _new_basket() -> Node3D:
	var node := Node3D.new()
	_root.add_child(node)
	game.look.put_mesh(Rope.basket(), node)
	node.visible = false
	return node


## The river as it looks from close by. Made on the way up, once they can no longer see that it isn't there yet.
func _bring_river() -> void:
	if is_instance_valid(_water):
		return
	_water = River.water(game.look, true)
	_water.transform = Transform3D.IDENTITY
	_root.add_child(_water)
	_sides = RiverSide.build(game.look)
	_sides.transform = Transform3D.IDENTITY
	_root.add_child(_sides)
	game.island.stream.visible = false
	_spare = KayakBoat.new(game.look, _root, 1)
	_spare.put(WAITS_AT - 2.9, LANES[1])  # Behind, out of the way of the first one.
	_spare.empty()
	_bring_company()
	_lay_out_things()


## At any moment: back on their feet at the post, or where a kayak is pulled up.
func ended() -> void:
	var at_bank := stage in [RUN, FALL, POOL]
	stage = AWAY
	_tell()
	_blink()
	_show_crab_below()
	var person: PersonModel = game.person
	person.action = ""
	person.grip = [] as Array[Vector3]
	person.basis = Basis(Vector3.UP, 0.0 if at_bank else PI).scaled(Vector3.ONE * person.scale.x)
	game.island.stream.visible = true
	_free_all()
	if game.shore and _part():
		var foot: Vector2i = BANK if at_bank else _part().spot("rope")
		game.walker.enter(foot if game.together.others().is_empty() else game.together.company.free_near(foot), game.shore.at, game.shore.can_walk)
	elif game.shore:
		game.walker.enter(game.walker.tile, game.shore.at, game.shore.can_walk)
	if not _away():
		game.save()


func _free_all() -> void:
	for id: String in _friends:
		_friends[id].basket = null
		_friends[id].boat = null
	_things.clear()
	_perched.clear()
	_guide = null
	_crab = null
	_heap = null
	_heavy = null
	boat = null
	_spare = null
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_water = null


func _blink() -> void:
	game.view.blink()
	_cut = true


func back() -> void:
	sound("creak", 0.4)
	if stage in [UP, LANDING]:  # Down again the way they came.
		_sit_in_basket()
	else:
		leave()


func way_out() -> String:
	match stage:
		UP, LANDING:
			return words_of("down")
		RUN, FALL:
			return words_of("stop")
	return words_of("out")


func sees_far() -> bool:
	return stage in [UP, LANDING, RUN]


# --- What comes next --------------------------------------------------------------------------------------------------


func next_step() -> Dictionary:
	match stage:
		BASKET:
			return {"say": words_of("up_all" if _with(BASKET) else "up"), "do": _go_up.bind(true)}
		UP:
			return {"say": words_of("there"), "do": _be_there} if _t > 1.5 and int(kept().get("runs", 0)) > 0 and _far < RopeLine.long() * 0.8 else {}
		LANDING:
			if _t < 1.0:
				return {}
			return {"say": words_of("off_all" if _with(LANDING) else "off"), "do": _push_off.bind(true)}
		RUN:
			return {"say": words_of("steer"), "id": "kayak"}
		POOL:
			return {"say": words_of("again"), "do": _again} if _t > 1.8 else {}
	return {}


func also() -> Dictionary:
	if stage == BASKET and not _away() and Ways.can_go(game.sim, "rope"):
		return {"say": words_of("over"), "do": _over}
	if stage == LANDING and _t > 1.0 and _has_heap():
		return {"say": words_of("load"), "do": _load}
	return {}


func trail() -> Dictionary:
	return {"id": "kayak", "path": across([[0.5, 0.72], [0.8, 0.72]])} if stage == RUN and not _down and boat.s > 7.0 else {}


## Over the hill, as it always went.
func _over() -> void:
	leave()
	game.ashore.go_through("rope")


func _go_up(tell_all := false) -> void:
	if stage != BASKET:
		return
	stage = UP
	_t = 0.0
	_from = _far
	_look = Vector2.ZERO
	sound("creak", 0.7, 0.85)
	game.buzz(0.3)
	_tell({"all": true} if tell_all else {})


func _be_there() -> void:
	if stage == UP:
		_arrive_up()
		_blink()


func _arrive_up() -> void:
	_bring_river()
	stage = LANDING
	_t = 0.0
	_look = Vector2.ZERO
	boat.which = _which
	boat.node.visible = true
	boat.put(WAITS_AT, LANES[_which])
	boat.empty()
	_basket.visible = false
	_other.visible = false
	_blink()
	sound("bump" if game.sound.has("bump") else "wood", 0.5)
	if not kept().has("up"):
		kept().up = true
		game.sim.dirty = true
		say(words_of("first"), 6.0)
	_tell()


func _push_off(tell_all := false) -> void:
	if stage != LANDING:
		return
	if Shore.pool_down > 0.3:
		say(words_of("low"), 5.0)
		return
	stage = RUN
	_t = 0.0
	_pull = INF
	_down = false
	_look = Vector2.ZERO
	_watching = false
	boat.calm = game.view.still
	boat.put(WAITS_AT, LANES[_which])
	_guide_at = WAITS_AT + 4.4
	_blink()
	sound("splash", 0.4, 1.1)
	game.buzz(0.4)
	_tell({"all": true} if tell_all else {})


func _again() -> void:
	if stage == POOL:
		_sit_in_basket()
		boat.node.visible = false
		_go_up()


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_clock += dt
	_hang(dt)
	_drops_fall(dt)
	if not on:
		if is_instance_valid(_root) and _friends.is_empty():
			_free_all()
		return
	if _part() == null:
		leave()
		return
	_t += dt
	match stage:
		BASKET:
			_far = move_toward(_far, FIRST + NEXT * _which, dt)
			_ride(_far, 0.0)
		UP:
			_climb()
		LANDING:
			_rest_there()
		RUN:
			_run(dt)
		FALL:
			_fall(dt)
		POOL:
			boat.drift(dt, clampf(_t / DRIFTS, 0.0, 1.0), PULLED_UP + Vector3(1.1, 0, 0.35) * _which)
			boat.seat(game.person)
			if boat.strokes(dt):
				sound("splash", 0.12, 1.4)
	_company(dt)
	_tell_on(dt)


## Somebody sitting in a basket on the rope, looking out to sea.
func _ride(far: float, lowered: float) -> void:
	_basket.transform = _hung(far).translated(Vector3(0, -lowered, 0))
	_sit_in(game.person, _basket)


func _sit_in(person: PersonModel, basket: Node3D) -> void:
	var on_floor := basket.global_transform * Vector3(0, -Rope.HANGS - 0.30, 0)
	person.global_transform = Transform3D((_root.global_basis * basket.basis * Basis(Vector3.UP, -PI * 0.5)).orthonormalized().scaled(Vector3.ONE * person.scale.x), on_floor)
	person.action = "floor"


func _climb() -> void:
	var top := RopeLine.long()
	var k := clampf(_t / LIFTS, 0.0, 1.0)
	var was := _far
	_far = lerpf(_from, top, lerpf(k, smoothstep(0.0, 1.0, k), 0.6))
	if _far > top * 0.35:
		_bring_river()
	var low := smoothstep(0.0, 1.0, clampf((_t - LIFTS) / LOWERS, 0.0, 1.0))
	_ride(_far, low * RopeLine.LETS_DOWN)
	_other.visible = true
	_other.transform = _hung(top - (_far - _from), 0.0, true)
	if _heavy:
		_heavy.near = _other.global_transform.affine_inverse() * _basket.global_position
	if int(was / 5.0) != int(_far / 5.0):
		sound("creak", 0.16, 0.9 + 0.05 * sin(_far))
	if _t >= LIFTS + LOWERS:
		_arrive_up()


## On the edge of the planks, with their feet over the water.
func _seat_up() -> Transform3D:
	var c := River.landing
	var to_water := RiverSide._to_water()
	var along := Vector3(-to_water.z, 0, to_water.x)
	var spots := [0.75, -0.55, 1.35, -1.15]
	return Transform3D(Basis(Vector3.UP, 0.25), c + along * float(spots[_which]) * 0.85 + to_water * 1.2 + Vector3(0, 0.09, 0))


func _rest_there() -> void:
	var person: PersonModel = game.person
	var seat := _seat_up()
	person.global_transform = _root.global_transform * Transform3D(seat.basis.scaled(Vector3.ONE * person.scale.x), seat.origin)
	person.action = "floor"
	boat.node.position.y = River.at(boat.s).y + 0.02 + 0.015 * sin(_clock * 1.3)


func _run(dt: float) -> void:
	var fast := River.fast(boat.s)
	boat.go(dt, _pull, _high())
	boat.step(dt)
	boat.seat(game.person)
	game.sound.keep("river", 0.35 + 0.65 * fast)
	if boat.strokes(dt):
		sound("splash", 0.10 + 0.06 * fast, randf_range(1.25, 1.5))
	if boat.bumped != "":
		sound("splash" if boat.bumped == "bank" else "wood", 0.4, 0.8)
		game.buzz(0.35)
	_guide_on(dt)
	_pick_up()
	if boat.s >= River.long() - LIP:
		stage = FALL
		_t = 0.0
		boat.fall()
		game.person.play("cheer")
		_tell()


func _fall(dt: float) -> void:
	if boat.drop(dt):
		stage = POOL
		_t = 0.0
		sound("splash", 1.0, 0.75)
		sound("bubbles", 0.5, 0.9)
		game.buzz(0.8)
		_splash(River.LANDS)
		kept().runs = int(kept().get("runs", 0)) + 1
		game.sim.dirty = true
		if kept().runs == 1:
			say(words_of("through"), 5.0)
		_tell()
	boat.seat(game.person)


## Water thrown up all round, which falls back.
func _splash(at: Vector3) -> void:
	if not is_instance_valid(_root):
		return
	if _drop == null:
		var m := MeshKit.new(3)
		m.ball(Vector3.ZERO, Vector3(0.055, 0.075, 0.055), Color("eef7f4"), 7, 5)
		_drop = m.mesh()
	for i in 12 if game.view.still else 34:
		var a := randf() * TAU
		var node: MeshInstance3D = game.look.put_mesh(_drop, _root, at + Vector3(cos(a) * 0.5, 0.05, sin(a) * 0.9), false)
		node.scale = Vector3.ONE * randf_range(0.6, 1.5)
		_drops.append([node, Vector3(cos(a) * randf_range(0.5, 1.9), randf_range(2.0, 4.6), sin(a) * randf_range(0.5, 1.9))])


func _drops_fall(dt: float) -> void:
	for d: Array in _drops:
		if is_instance_valid(d[0]):
			d[1].y -= 9.0 * dt
			d[0].position += d[1] * dt
			if d[0].position.y < River.LANDS.y - 0.1:
				d[0].queue_free()
	_drops = _drops.filter(func(d: Array) -> bool: return is_instance_valid(d[0]) and not d[0].is_queued_for_deletion())


## The lanterns along the banks, for whoever is up there.
func lights() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if sees_far() and is_instance_valid(_water):
		for p: Vector3 in RiverSide.lanterns():
			var at: Vector3 = _root.global_transform * p
			out.append(Vector4(at.x, at.y, at.z, 1.3))
	return out


## After rain the river is higher and quicker.
func _high() -> float:
	return 1.0 if game.weather.is_raining() else 0.0


# --- The thumb --------------------------------------------------------------------------------------------------------


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_down = true
		_pressed = event.position
		_slid = 0.0
		if stage == RUN:  # A thumb that is only put down paddles straight on, or to the side of the screen that it is on.
			_pull = 0.0
	elif event is InputEventScreenDrag:
		_slid = maxf(_slid, event.position.distance_to(_pressed))
		if stage == RUN:
			_pull = clampf((event.position.x - _pressed.x) / 70.0, -1.0, 1.0)
			_pressed.x = clampf(_pressed.x, event.position.x - 95.0, event.position.x + 95.0)
		elif _slid > game.TAP_SLIP:
			_look.x = clampf(_look.x - event.relative.x * 0.005, -1.9, 1.9)
			_look.y = clampf(_look.y + event.relative.y * 0.003, -0.25, 0.5)
	elif event is InputEventScreenTouch:
		_down = false
		_pull = INF


# --- Where the view is ------------------------------------------------------------------------------------------------


func aims(dt: float) -> bool:
	if not is_instance_valid(_root):
		return false
	var calm: bool = game.view.still
	var eye := Vector3.ZERO
	var to := Vector3.ZERO
	var wide := 60.0
	var quick := 5.0
	match stage:
		BASKET:
			var b := _basket.position
			eye = b + _round(Vector3(3.6, 1.1, 4.6))
			to = b + Vector3(-0.2, -0.3, 0)
			wide = 52.0
		UP:
			var b := _basket.position
			eye = b + _round(Vector3(-2.1, 1.5, -5.0))
			to = b + Vector3(-0.35, -1.0, 0.0)
			wide = 62.0
			quick = 14.0
		LANDING:
			var c := River.landing
			eye = c + Vector3(1.7, 2.6, -4.3)
			to = eye + _round(Vector3(-0.45, -1.9, 8.0))
			wide = 64.0
		RUN:
			quick = 2.6 if calm else 6.0
			wide = 66.0
			if not _watching and boat.s > River.long() - WATCHES:
				_watching = true
				_blink()
			if _watching:
				eye = _pool_eye()
				to = boat.node.position.lerp(River.LANDS, 0.45)
			else:
				var behind := 6.4 if calm else 5.0
				var over := 3.6 if calm else 2.35
				var beside := 0.0
				for r: Array in River.STONES:  # Up over a great stone and past it, or it would fill the picture.
					var by := float(r[3]) * exp(-pow((boat.s - behind + 1.2 - r[0]) / 2.6, 2.0))
					over += 1.3 * by
					beside -= 0.9 * by * signf(r[1])
				eye = _along(boat.s - behind, lerpf(River.clear(boat.s - behind), boat.u, 0.15) + beside) + Vector3(0, over, 0)
				to = (boat.node.position + Vector3(0, 0.6, 0)).lerp(_along(boat.s + 5.0, boat.u * 0.6) + Vector3(0, 0.7, 0), 0.42)
		FALL, POOL:
			quick = 3.0
			eye = _pool_eye()
			to = boat.node.position.lerp(River.LANDS, 0.45 if stage == FALL else 0.3 * (1.0 - clampf(_t / DRIFTS, 0.0, 1.0))) + Vector3(0, 0.6, 0)
	if _cut and not game.view.is_leaving():
		_eye = eye
		_aim = to
		_cut = false
	elif not _cut:
		_eye = _eye.lerp(eye, 1.0 - exp(-dt * quick))
		_aim = _aim.lerp(to, 1.0 - exp(-dt * quick))
	else:  # The old picture is about to be let go of, and the next one is drawn first.
		_eye = eye
		_aim = to
	var land := _root.global_transform
	if not game.view.put(dt, land * _eye, land * _aim, wide) and game.view.held >= 1.0:
		_cut = false
	return true


func _pool_eye() -> Vector3:
	return Vector3(2.6, 1.9, -11.4)  # Under the bough, which would lie across whoever comes over the edge.


## Turned by whoever looks round.
func _round(v: Vector3) -> Vector3:
	return Basis(Vector3.UP, _look.x) * v + Vector3(0, _look.y * v.length(), 0)


## The river, going straight on before its beginning and past its end.
func _along(s: float, u: float) -> Vector3:
	var on := clampf(s, 0.0, River.long())
	return River.at(on) + River.across(on) * u + River.ahead(on) * (s - on)


# --- Things and animals on the way ------------------------------------------------------------------------------------


func _bring_company() -> void:
	var sim: Sim = game.here_sim()
	if Wildlife.has_met(sim, "platypus"):
		_guide = Animal.make(game.look, "platypus", 0)
		_root.add_child(_guide)
		_guide.scale = Vector3.ONE * 1.5  # So that it can be seen from behind the kayak.
		_guide.play("swim")
		_guide_at = WAITS_AT + 4.4
	for at: Array in [["water_dragon", 6], ["water_dragon", 13], ["little_pied", 10], ["kookaburra", 2]]:  # On stones they pass.
		if not Animal.exists(at[0]) or not Wildlife.has_met(sim, at[0]):
			continue
		var a := Animal.make(game.look, at[0], 0)
		_root.add_child(a)
		var stone: Array = River.STONES[at[1]]
		var way := -River.ahead(stone[0])
		a.position = River.at(stone[0]) + River.across(stone[0]) * float(stone[1]) + Vector3(0, stone[3] * 0.85 - 0.14, 0)
		a.rotation.y = atan2(way.x, way.z) + 0.5
		a.play("rest")
		_perched.append(a)
	var c: Dictionary = game.sim.crabs.companion()
	if c.is_empty():
		return
	_crab = SmallCrabFigure.new()
	_root.add_child(_crab)
	_crab.dress(game.look, c.kind, c.age, str(c.get("shell", "smooth")), int(c.get("glaze", 0)), game.crabs._flower(), c.get("keeps", []), {}, game.crabs.worn_by(c))
	_crab.calm = true
	if game.crabs.ashore:
		for p in game.crabs.ashore.pals:
			if int(p.c.uid) == int(c.uid):
				_hidden = p.node
				_hidden.visible = false


func _show_crab_below() -> void:
	if is_instance_valid(_hidden):
		_hidden.visible = true
	_hidden = null


func _company(dt: float) -> void:
	if _spare:
		_spare.node.visible = _which != 1 and not _friends.values().any(func(f: Dictionary) -> bool: return f.g >= LANDING and f.i == 1)
	for a in _perched:
		a.near = a.global_transform.affine_inverse() * game.person.global_position
		a.step(dt)
	if _heavy and _other.visible:
		_heavy.step(dt)
	if _crab and boat.node.visible:
		var on: Vector3 = boat.node.transform * Boats.BOW
		_crab.pose = "sit" if stage != FALL else "wave"
		_crab.step(dt, _clock, on, boat.node.rotation.y)


## The platypus keeps ahead on the way that is clear of stones. Where the water runs it dives, and comes up again further on.
func _guide_on(dt: float) -> void:
	if _guide == null:
		return
	var was := _guide_at
	var to := boat.s + 4.7
	_guide_at = maxf(_guide_at, lerpf(_guide_at, to, 1.0 - exp(-dt * 1.6)))
	var u := River.clear(_guide_at) * 0.9
	var under := smoothstep(0.22, 0.42, River.fast(_guide_at))
	var way := River.ahead(_guide_at)
	_guide.visible = under < 0.95 and _guide_at < River.long() - 5.0
	_guide.position = River.top(_guide_at, u) + Vector3(0, -0.35 * under, 0)
	_guide.rotation = Vector3(0.7 * under, atan2(way.x, way.z), 0)
	_guide.step(dt, _guide_at - was)


# --- What drifts, and what lies up there --------------------------------------------------------------------------------


## In a home of one's own, once every tide.
func _lay_out_things() -> void:
	_things.clear()
	if _away():
		return
	var tide := Wildlife.tides_since(game.clock.now())
	if int(kept().get("tide", -1)) != tide:
		kept().merge({"tide": tide, "got": []}, true)
	for i in FLOATS.size():
		var node := Node3D.new()
		_root.add_child(node)
		node.visible = not i in kept().got.map(func(n: Variant) -> int: return int(n))
		node.position = River.top(FLOATS[i][0], FLOATS[i][1])
		game.look.put_mesh(PatchModels.gift(FLOATS[i][2]), node, Vector3(0, -0.05, 0), false)
		_things.append(node)
	_heap = Node3D.new()
	_root.add_child(_heap)
	_heap.position = _heap_at()
	_heap.visible = _has_heap()
	game.look.put_mesh(PatchModels.gift("clay"), _heap, Vector3.ZERO, false)
	var m := MeshKit.new(8)
	m.stuff = "rock"
	for i in 5:
		m.ball(Vector3(0.35 + 0.17 * (i % 3), 0.07 + 0.11 * floorf(i / 3.0), 0.1 - 0.15 * (i % 2)), Vector3(0.12, 0.08, 0.10), Color("9a9d94").darkened(0.05 * i), 9, 6, 0.08)
	game.look.put(m, _heap, Vector3.ZERO, false)


func _heap_at() -> Vector3:
	var c := River.landing
	return c + RiverSide._to_water() * 0.4 + Vector3(-1.9, 0.02, 0.3)


func _has_heap() -> bool:
	return not _away() and not HEAP_ID in kept().get("got", []).map(func(n: Variant) -> int: return int(n))


func _gain(what: Dictionary, id_: int) -> void:
	for kind: String in what:
		game.sim.state.bag.materials[kind] = int(game.sim.state.bag.materials.get(kind, 0)) + int(what[kind])
	kept().got.append(id_)
	game.sim.dirty = true
	game.sound.play("pick")
	game.buzz(0.25)


func _load() -> void:
	if _has_heap():
		_gain(HEAP, HEAP_ID)
		_heap.visible = false
		say(words_of("loaded"), 4.0)


## Whatever is passed close by is lifted into the kayak.
func _pick_up() -> void:
	for i in _things.size():
		var node := _things[i]
		if not node.visible:
			continue
		node.position = River.top(FLOATS[i][0], FLOATS[i][1]) + Vector3(0, 0.02 * sin(_clock * 1.7 + i), 0)
		if absf(boat.s - FLOATS[i][0]) < 1.5 and absf(boat.u - FLOATS[i][1]) < 0.95:
			node.visible = false
			var kind: String = FLOATS[i][2]
			_gain({kind: GIVES[kind]}, i)
			say(words_of("got_" + kind), 2.5)


# --- Friends ------------------------------------------------------------------------------------------------------------


func _with(at_stage: int) -> bool:
	return _friends.values().any(func(f: Dictionary) -> bool: return f.g == at_stage)


## The first basket nobody has.
func _free_place() -> int:
	for i in LANES.size():
		if not _friends.values().any(func(f: Dictionary) -> bool: return f.g != AWAY and f.i == i):
			return i
	return 0


func visit_began() -> void:
	for id: String in _friends.keys():
		left_by(id)


func may_join() -> bool:
	return _part() != null


func joined(who: String) -> void:
	_friends[who] = {"g": AWAY, "i": 0, "r": 0, "basket": null, "boat": null, "far": FIRST, "to": FIRST, "t": 0.0}
	if on:
		_tell()


func left_by(who: String) -> void:
	if not _friends.has(who):
		return
	var f: Dictionary = _friends[who]
	if is_instance_valid(f.basket):
		f.basket.queue_free()
	if f.boat:
		f.boat.free_it()
	_friends.erase(who)
	if game.together.company.people.has(who):
		var person: PersonModel = game.together.company.people[who].person
		person.grip = [] as Array[Vector3]
		person.basis = Basis(Vector3.UP, person.rotation.y).scaled(Vector3.ONE * 0.95)


func _tell(more := {}) -> void:
	if game.together.others().is_empty():
		return
	share({"g": stage, "i": _which, "r": _lot}.merged(more))


func _tell_on(dt: float) -> void:
	_tell_in -= dt
	_again_in -= dt
	if _again_in <= 0.0:  # Now and then all the same, for whoever has only just heard that I'm at it.
		_again_in = 1.5
		_tell()
	if _tell_in > 0.0 or stage not in [UP, RUN] or game.together.others().is_empty():
		return
	_tell_in = TELLS
	if stage == UP:
		share({"g": stage, "i": _which, "s": snappedf(_far, 0.01)}, false)
	else:
		share({"g": stage, "i": _which, "s": snappedf(boat.s, 0.01), "u": snappedf(boat.u, 0.01), "v": snappedf(boat.speed, 0.01), "l": snappedf(boat.lean, 0.01), "p": snappedf(boat.push, 0.01)}, false)


func heard(who: String, with: Dictionary) -> void:
	if not _friends.has(who):
		return
	var f: Dictionary = _friends[who]
	var g := clampi(Friends.whole(with.get("g")), AWAY, POOL)
	var unsure := with.has("s")
	if unsure and g != f.g:  # Late, or ahead of the word that they have set off.
		return
	f.i = clampi(Friends.whole(with.get("i")), 0, LANES.size() - 1)
	if unsure:
		if g == UP:
			f.to = clampf(Friends.number(with.s), FIRST, RopeLine.long())
		elif g == RUN and f.boat:
			f.boat.told(Friends.number(with.s), Friends.number(with.get("u")), Friends.number(with.get("v")), Friends.number(with.get("l")), Friends.number(with.get("p")))
		return
	f.r = Friends.whole(with.get("r"))
	if g != f.g:
		var was: int = f.g
		f.g = g
		f.t = 0.0
		if g == BASKET:
			f.far = FIRST + NEXT * f.i
			f.to = f.far
		elif g == FALL and f.boat:
			f.boat.fall()
		elif g == RUN and f.boat and was == LANDING:
			f.boat.put(WAITS_AT, LANES[f.i])
	if on and stage == f.g and stage in [BASKET, LANDING] and f.i == _which and (f.r > _lot or f.r == _lot and who < "me"):  # Two got in at the same moment.
		_which = _free_place()
		boat.free_it()
		boat = KayakBoat.new(game.look, _root, _which)
		boat.node.visible = stage == LANDING
		boat.put(WAITS_AT, LANES[_which])
		boat.empty()
		_tell()
	if with.get("all") is bool and with.all and on and stage != f.g:  # They set off for everybody who was sitting there too.
		if g == UP and stage == BASKET:
			_go_up()
		elif g == RUN and stage == LANDING:
			_push_off()


## Where a friend is on the rope or the river, over what their figure would do by itself.
func beside(who: String, guest: Company.Guest, dt: float) -> void:
	if not _friends.has(who) or _part() == null:
		return
	var f: Dictionary = _friends[who]
	if f.g == AWAY:
		return
	_open()
	if not is_instance_valid(f.basket):
		f.basket = _new_basket()
	if f.boat == null or f.boat.which != f.i:
		if f.boat:
			f.boat.free_it()
		f.boat = KayakBoat.new(game.look, _root, f.i)
		f.boat.put(WAITS_AT, LANES[f.i])
	f.t += dt
	f.boat.calm = game.view.still
	f.basket.visible = f.g in [BASKET, UP]
	f.boat.node.visible = f.g in [LANDING, RUN, FALL, POOL]
	var person: PersonModel = guest.person
	match f.g:
		BASKET, UP:
			f.far = lerpf(f.far, f.to, 1.0 - exp(-dt * 6.0))
			var low := smoothstep(0.0, 1.0, clampf((f.t - LIFTS) / LOWERS, 0.0, 1.0)) if f.g == UP else 0.0
			f.basket.transform = _hung(f.far).translated(Vector3(0, -low * RopeLine.LETS_DOWN, 0))
			_sit_in(person, f.basket)
		LANDING:
			var mine := _which
			_which = f.i
			var seat := _seat_up()
			_which = mine
			person.global_transform = _root.global_transform * Transform3D(seat.basis.scaled(Vector3.ONE * person.scale.x), seat.origin)
			person.action = "floor"
			f.boat.empty()
		RUN:
			f.boat.follow(dt)
			_keep_apart(f.boat, dt)
			f.boat.step(dt)
			f.boat.seat(person)
		FALL:
			if f.boat.falling < 0.0:
				f.boat.put(River.long() - LIP, 0.0)
				f.boat.fall()
			if f.boat.drop(dt):
				f.t = 0.0
				_splash(River.LANDS)
				sound("splash", 0.6, 0.8)
			if f.boat.landed:
				f.boat.drift(dt, clampf(f.t / DRIFTS, 0.0, 1.0), PULLED_UP + Vector3(1.1, 0, 0.35) * f.i)
			f.boat.seat(person)
		POOL:
			if not f.boat.landed:
				if f.boat.falling < 0.0:
					f.boat.put(River.long() - LIP, 0.0)
					f.boat.fall()
				if f.boat.drop(dt):
					f.t = 0.0
			else:
				f.boat.drift(dt, clampf(f.t / DRIFTS, 0.0, 1.0), PULLED_UP + Vector3(1.1, 0, 0.35) * f.i)
			f.boat.seat(person)


## Mine gives way a little to a friend's that lies against it. Theirs does the same on their phone.
func _keep_apart(other: KayakBoat, dt: float) -> void:
	if not on or stage != RUN:
		return
	var along := boat.s - other.s
	var aside := boat.u - other.u
	if absf(along) < 2.9 and absf(aside) < 0.95:
		boat.u += (signf(aside) if absf(aside) > 0.02 else (1.0 if _which > other.which else -1.0)) * dt * 1.6
		if absf(aside) < 0.7 and boat.bumped == "":
			boat._meets("boat")
