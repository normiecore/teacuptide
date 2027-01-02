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
const FIRST := 0.9  ## Metres up the rope from the post to the first basket,
const NEXT := 1.7  ## and from one to the next.
const LIFTS := 15.0  ## Seconds up to the landing,
const LOWERS := 3.0  ## down from the last wheel to the ground, as somebody lets the rope out,
const STEPS := 3.6  ## and over the rim and across to the edge of the planks. Back down is all of it the other way round.
const CUSHION := Rope.HANGS + 0.36 - 0.17 + SITS_AT  ## From where a basket hangs down to where somebody in it is.
const SITS_AT := 0.19  ## How far over that they sit, in the pose "floor".
const OUT := 0.27  ## How much of that is the hop over the rim,
const SITS := 0.88  ## and when they sit down.
const WAITS := LOWERS + 1.2  ## How much longer whoever is behind hangs there, until there is room on the ground.
const OVER_HILL := 45.0  ## Metres down the river from which nothing of it can be seen from the planks.
const SEEN := 0.35  ## How much of the way up it takes until the river can be seen.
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
var _high_up: Node3D  ## All there is along the river, which isn't shown before it can be seen.
var _to_make: Array[Callable] = []  ## What of it isn't there yet. One is made each frame, or the ride would stumble.
var _hides := false  ## See _hide_over_hill().
var _line: MeshInstance3D  ## The rope that lets my basket down.
var _sides: Node3D
var _basket: Node3D
var _other: Node3D  ## What comes down as somebody goes up.
var _heavy: Animal
var _idle_basket: Node3D  ## The one at the post for whoever comes.
var _idle_far := -1.0
var _which := 0
var _lot := 0  ## See `r` above.
var _far := 0.0  ## Metres up the rope.
var _way := 0.0  ## Seconds along the whole way from the pool to the planks: LIFTS, LOWERS and STEPS.
var _goes := 1.0  ## Up, or -1 for down,
var _rate := 0.0  ## and how fast by now.
var _t := 0.0
var _clock := 0.0
var _down := false
var _pressed := Vector2.ZERO
var _pull := INF
var _slid := 0.0
var _look := Vector2.ZERO  ## How far they have turned the view: round, and up or down.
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
		gap = minf(gap, game.screen_gap(_idle_basket.global_position - Vector3(0, Rope.HANGS, 0), at))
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


## How a basket hangs so far up the rope. It swings less the nearer it is to the ground.
func _hung(far: float, pulls := 0.0, down := false, swings := 1.0) -> Transform3D:
	var swing := 0.0 if game.less_motion() else 0.03 * swings * sin(_clock * 1.4 + far * 0.05)
	return Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, swing + 0.08 * pulls), RopeLine.at(far, down) - Vector3(0, 0.11, 0))


# --- Beginning and ending ---------------------------------------------------------------------------------------------


func began() -> void:
	_open()
	_plan_river()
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
	_way = 0.0
	_rate = 0.0
	_goes = 1.0
	_far = _far_at(0.0, _which)
	_basket.visible = true
	_other.visible = false
	_line.visible = false
	boat.node.visible = false
	game.walker.strides = false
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
	_line = _new_line()
	boat = KayakBoat.new(game.look, _root, _which)
	boat.node.visible = false


## A rope one long, hanging down from where it is put.
func _new_line() -> MeshInstance3D:
	var m := MeshKit.new(3)
	m.tube([Vector3.ZERO, Vector3(0, -0.5, 0), Vector3(0, -1, 0)], [0.02, 0.02, 0.02], Rope.ROPE, 5, 2)
	var node: MeshInstance3D = game.look.put(m, _root)
	node.visible = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _new_basket() -> Node3D:
	var node := Node3D.new()
	_root.add_child(node)
	game.look.put_mesh(Rope.basket(), node)
	node.visible = false
	return node


## The river as it looks from close by. It is made while they sit in the basket, a piece a frame, and nobody sees that yet.
func _plan_river() -> void:
	if is_instance_valid(_high_up):
		return
	_high_up = Node3D.new()
	_high_up.visible = false
	_root.add_child(_high_up)
	_sides = Node3D.new()
	_high_up.add_child(_sides)
	_to_make = RiverSide.pieces(game.look, _sides)
	_to_make.push_front(func() -> void:
		_water = River.water(game.look, true)
		_water.transform = Transform3D.IDENTITY
		_high_up.add_child(_water))
	_to_make.append(func() -> void:
		_spare = KayakBoat.new(game.look, _high_up, 1)
		_spare.put(WAITS_AT - 2.9, LANES[1])  # Behind, out of the way of the first one.
		_spare.empty())
	_to_make.append_array([_bring_company, _bring_crab, _lay_out_things])


## There it is, in place of the rough one that is seen from afar.
func _bring_river() -> void:
	if not is_instance_valid(_high_up) or _high_up.visible:
		return
	while not _to_make.is_empty():
		_to_make.pop_front().call()
	_high_up.visible = true
	game.island.stream.visible = false
	if is_instance_valid(_hidden):
		_hidden.visible = false
	boat.which = _which
	boat.node.visible = true
	boat.put(WAITS_AT, LANES[_which])
	boat.empty()


func _has_river() -> bool:
	return is_instance_valid(_high_up) and _high_up.visible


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
		_friends[id].line = null
		_friends[id].boat = null
	_things.clear()
	_perched.clear()
	_guide = null
	_crab = null
	_heap = null
	_heavy = null
	_high_up = null
	_to_make.clear()
	_hides = false
	_line = null
	game.walker.strides = false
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
	match stage:
		UP:  # The other way, from wherever they are.
			_goes = -_goes
			_t = 0.0
			_tell()
		LANDING:  # Down again the way they came.
			_go_down()
		_:
			leave()


func way_out() -> String:
	match stage:
		UP:
			return words_of("down" if _goes > 0.0 else "up_back")
		LANDING:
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
			if _t < 1.5:
				return {}
			if _goes < 0.0:
				return {"say": words_of("bottom"), "do": _be_down} if _way > 3.0 else {}
			return {"say": words_of("there"), "do": _be_there} if int(kept().get("runs", 0)) > 0 and _way < LIFTS * 0.8 else {}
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
	_goes = 1.0
	_rate = 0.0
	_look = Vector2.ZERO
	sound("creak", 0.7, 0.85)
	game.buzz(0.3)
	_tell({"all": true} if tell_all else {})


## From the planks back into the basket, up off the ground and down to the pool.
func _go_down() -> void:
	if stage != LANDING:
		return
	stage = UP
	_t = 0.0
	_goes = -1.0
	_rate = 0.0
	_way = _whole(_which)
	_tell()


func _be_down() -> void:
	if stage == UP:
		_sit_in_basket()


func _be_there() -> void:
	if stage == UP:
		_blink()
		_look = Vector2.ZERO
		_arrive_up()


func _arrive_up() -> void:
	_bring_river()
	stage = LANDING
	_t = 0.0
	_way = _whole(_which)
	_other.visible = false
	game.walker.strides = false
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
	_hide_over_hill(false)
	stage = RUN
	_t = 0.0
	_basket.visible = false
	_line.visible = false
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
	if not _to_make.is_empty() and not game.view.is_leaving():
		_to_make.pop_front().call()
	match stage:
		BASKET:
			_basket.transform = _hung(_far_at(0.0, _which))
			_sit_in(game.person, _basket)
		UP:
			_climb(dt)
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


## How many seconds the whole way takes whoever has basket `i`.
func _whole(i: int) -> float:
	return LIFTS + WAITS * i + LOWERS + STEPS


## How far up the rope basket `i` is then. They go up one behind another, and each waits until the one before has got out.
func _far_at(way: float, i: int) -> float:
	var k := clampf(way / LIFTS, 0.0, 1.0)
	var far := lerpf(FIRST + NEXT * i, RopeLine.long() - NEXT * i, lerpf(k, smoothstep(0.0, 1.0, k), 0.6))
	return far + NEXT * i * smoothstep(0.0, 1.0, clampf((way - LIFTS - WAITS * i + 1.5) / 1.5, 0.0, 1.0))


## How much of the way down from the last wheel it has gone,
func _low_at(way: float, i: int) -> float:
	return smoothstep(0.0, 1.0, clampf((way - LIFTS - WAITS * i) / LOWERS, 0.0, 1.0))


## and how much of the way from there to the planks.
func _off_at(way: float, i: int) -> float:
	return clampf((way - LIFTS - WAITS * i - LOWERS) / STEPS, 0.0, 1.0)


func _sit_in(person: PersonModel, basket: Node3D) -> void:
	var on_floor := basket.global_transform * Vector3(0, -CUSHION, 0)
	person.global_transform = Transform3D((_root.global_basis * basket.basis * Basis(Vector3.UP, -PI * 0.5)).orthonormalized().scaled(Vector3.ONE * person.scale.x), on_floor)
	person.action = "floor"


## Somebody at that moment of the way up, or of the way down when `goes` is below 0: in the basket, getting out, and on foot.
func _travel(person: PersonModel, walker: Walker, basket: Node3D, line: Node3D, way: float, i: int, goes: float, dt: float) -> void:
	_lay_basket(basket, line, way, i)
	var off := _off_at(way, i)
	walker.strides = off > OUT and off < SITS
	if off <= 0.0:
		_sit_in(person, basket)
		return
	var seat := _seat_up(i)
	var inside := basket.position - Vector3(0, CUSHION, 0)
	var out := inside + Vector3(0.1, 0, 1.15)
	out.y = _floor_up(out)
	var at := seat.origin
	var faces := seat.basis.get_euler().y
	person.action = ""
	if off < OUT:
		var k := off / OUT
		at = inside.lerp(out, smoothstep(0.0, 1.0, k)) + Vector3(0, 0.30 * smoothstep(0.0, 0.35, k) * (1.0 - smoothstep(0.65, 1.0, k)), 0)  # Over the rim, and under the bow.
		faces = 0.0
		person.action = "floor" if k < 0.6 else ""
	elif off < SITS:
		at = out.lerp(seat.origin, (off - OUT) / (SITS - OUT))
		at.y = _floor_up(at)
		var on := (seat.origin - out) * goes
		faces = atan2(on.x, on.z)
	else:
		at.y = lerpf(_floor_up(at), at.y, smoothstep(SITS, 1.0, off))
		person.action = "floor"
	var was := (_root.global_basis.inverse() * person.global_basis).orthonormalized().get_euler().y
	person.global_transform = _root.global_transform * Transform3D(Basis(Vector3.UP, lerp_angle(was, faces, 1.0 - exp(-dt * 9.0))).scaled(Vector3.ONE * person.scale.x), at)


## What stands along the river behind the hill isn't drawn for somebody on the planks, who has both shores below them as it is.
func _hide_over_hill(hide: bool) -> void:
	if hide == _hides:
		return
	_hides = hide
	for piece in _sides.get_children():
		piece.visible = not hide or piece.get_meta("reach").x < OVER_HILL
	for a in _perched:
		a.visible = not hide or a.position.y > River.at(OVER_HILL).y
	for i in _things.size():
		_things[i].visible = not _is_got(i) and (not hide or FLOATS[i][0] < OVER_HILL)


## The ground up there, or the planks that lie on it.
func _floor_up(p: Vector3) -> float:
	var d := p - River.landing
	var along := d.dot(RiverSide._to_water())
	return lerpf(River.landing.y + 0.005, River.landing.y + 0.10, smoothstep(-0.5, -0.2, along))


## A basket at that moment of the way, and the rope that lets it down, if it has one of its own.
func _lay_basket(basket: Node3D, line: Node3D, way: float, i: int) -> void:
	var low := _low_at(way, i)
	var hung := _hung(_far_at(way, i), 0.0, false, 1.0 - low)
	var from := hung.origin
	var ground := River.landing.y + 0.04 + Rope.HANGS + 0.38
	hung.origin.y = lerpf(from.y, ground, low)
	basket.transform = hung
	if line:
		line.visible = low > 0.0
		line.position = from + Vector3(0, 0.11, 0)
		line.scale = Vector3(1, maxf(from.y - hung.origin.y, 0.01), 1)


## Whether somebody behind basket `i` still has to come down to where it stands.
func _one_behind(i: int) -> bool:
	return on and stage == UP and _which > i or _friends.values().any(func(f: Dictionary) -> bool: return f.g == UP and f.i > i)


func _climb(dt: float) -> void:
	_rate = move_toward(_rate, _goes, dt * 1.6)
	_way = clampf(_way + dt * _rate, 0.0, _whole(_which))
	var was := _far
	_far = _far_at(_way, _which)
	if _way > LIFTS * SEEN:
		_bring_river()
	_hide_over_hill(_off_at(_way, _which) > 0.0)
	_travel(game.person, game.walker, _basket, _line, _way, _which, _goes, dt)
	_basket.visible = _off_at(_way, _which) < OUT or not _one_behind(_which)
	_line.visible = _line.visible and _basket.visible
	_other.visible = _way < LIFTS * 0.85  # Then it is far below.
	_other.transform = _hung(RopeLine.long() - (_far - _far_at(0.0, _which)), 0.0, true)
	if _heavy:
		_heavy.near = _other.global_transform.affine_inverse() * _basket.global_position
	if int(was / 5.0) != int(_far / 5.0) or _low_at(_way, _which) > 0.0 and _low_at(_way, _which) < 1.0 and int(_way * 1.5) != int((_way - dt) * 1.5):
		sound("creak", 0.16, 0.9 + 0.05 * sin(_far))
	if _goes > 0.0 and _way >= _whole(_which):
		_arrive_up()
	elif _goes < 0.0 and _way <= 0.0:
		_sit_in_basket()


## On the planks, looking out over the water.
func _seat_up(i: int) -> Transform3D:
	var c := River.landing
	var to_water := RiverSide._to_water()
	var along := Vector3(-to_water.z, 0, to_water.x)
	var spots := [0.75, -0.55, 1.35, -1.15]
	return Transform3D(Basis(Vector3.UP, 0.25), c + along * float(spots[i]) * 0.85 + to_water * 1.2 + Vector3(0, 0.09 - SITS_AT, 0))


func _rest_there() -> void:
	_hide_over_hill(true)
	var person: PersonModel = game.person
	var seat := _seat_up(_which)
	person.global_transform = _root.global_transform * Transform3D(seat.basis.scaled(Vector3.ONE * person.scale.x), seat.origin)
	person.action = "floor"
	_lay_basket(_basket, _line, _way, _which)
	_basket.visible = not _one_behind(_which)
	_line.visible = _basket.visible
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
		Outings.did(game.sim, id, game.clock.now(), _friends.keys().filter(func(w: String) -> bool: return _friends[w].g != AWAY))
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
			_look.x = wrapf(_look.x - event.relative.x * 0.0085, -PI, PI)
			_look.y = clampf(_look.y + event.relative.y * 0.006, -0.9, 1.2)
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
			to = _middle() + Vector3(0.1, 0.15, 0)
			eye = to + _round(Vector3(3.3, 1.2, 4.4))
			wide = 52.0
		UP, LANDING:  # From behind, out over the sea, and on the planks out over the river and the kayaks.
			var off := _off_at(_way, _which)
			var up := smoothstep(0.0, 1.0, off)
			to = _middle() + Vector3(-0.3, -0.5, 0).lerp(Vector3(0.35, -0.1, 0.25), up)
			eye = to + _round(Vector3(1.2, 3.0, -5.0).lerp(RiverSide._to_water() * -4.6 + Vector3(0, 1.9, 0), up))
			wide = 62.0
			quick = 14.0 if off <= 0.0 else 6.0
		RUN:
			quick = 2.6 if calm else 6.0
			wide = 66.0
			if not _watching and boat.s > River.long() - WATCHES:
				_watching = true
				_blink()
			if _watching:
				to = boat.node.position.lerp(River.LANDS, 0.45)
				eye = to + _round(_pool_eye() - to)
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
			to = boat.node.position.lerp(River.LANDS, 0.45 if stage == FALL else 0.3 * (1.0 - clampf(_t / DRIFTS, 0.0, 1.0))) + Vector3(0, 0.6, 0)
			eye = to + _round(_pool_eye() - to)
	eye = _over_ground(eye)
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


## Where they are, from their feet to their hat.
func _middle() -> Vector3:
	return _root.to_local(game.person.global_position) + Vector3(0, 0.95, 0)


## From whatever is looked at to the eye, turned by whoever looks round. It goes all the way round them, and from just
## under them to nearly straight above.
func _round(v: Vector3) -> Vector3:
	var level := Vector2(v.x, v.z).length()
	var far := v.length()
	var pitch := clampf(atan2(v.y, level) + _look.y, minf(-0.15, atan2(v.y, level)), 1.3)
	var flat := Basis(Vector3.UP, _look.x) * Vector3(v.x, 0, v.z).normalized()
	return flat * far * cos(pitch) + Vector3(0, far * sin(pitch), 0)


## Never in the ground.
func _over_ground(eye: Vector3) -> Vector3:
	return Vector3(eye.x, maxf(eye.y, RiverSide._ground(eye) + 0.45), eye.z)


## The river, going straight on before its beginning and past its end.
func _along(s: float, u: float) -> Vector3:
	var on := clampf(s, 0.0, River.long())
	return River.at(on) + River.across(on) * u + River.ahead(on) * (s - on)


# --- Things and animals on the way ------------------------------------------------------------------------------------


func _bring_company() -> void:
	var sim: Sim = game.here_sim()
	if Wildlife.has_met(sim, "platypus"):
		_guide = Animal.make(game.look, "platypus", 0)
		_high_up.add_child(_guide)
		_guide.scale = Vector3.ONE * 1.5  # So that it can be seen from behind the kayak.
		_guide.play("swim")
		_guide_at = WAITS_AT + 4.4
	for at: Array in [["water_dragon", 6], ["water_dragon", 13], ["little_pied", 10], ["kookaburra", 2]]:  # On stones they pass.
		if not Animal.exists(at[0]) or not Wildlife.has_met(sim, at[0]):
			continue
		var a := Animal.make(game.look, at[0], 0)
		_high_up.add_child(a)
		var stone: Array = River.STONES[at[1]]
		var way := -River.ahead(stone[0])
		a.position = River.at(stone[0]) + River.across(stone[0]) * float(stone[1]) + Vector3(0, stone[3] * 0.85 - 0.14, 0)
		a.rotation.y = atan2(way.x, way.z) + 0.5
		a.play("rest")
		_perched.append(a)


func _bring_crab() -> void:
	var c: Dictionary = game.sim.crabs.companion()
	if c.is_empty():
		return
	_crab = SmallCrabFigure.new()
	_high_up.add_child(_crab)
	_crab.dress(game.look, c.kind, c.age, str(c.get("shell", "smooth")), int(c.get("glaze", 0)), game.crabs._flower(), c.get("keeps", []), {}, game.crabs.worn_by(c))
	_crab.calm = true
	if game.crabs.ashore:
		for p in game.crabs.ashore.pals:
			if int(p.c.uid) == int(c.uid):
				_hidden = p.node


func _show_crab_below() -> void:
	if is_instance_valid(_hidden):
		_hidden.visible = true
	_hidden = null


func _company(dt: float) -> void:
	if _heavy and _other.visible:
		_heavy.step(dt)
	if not _has_river():
		return
	if _spare:
		_spare.node.visible = _which != 1 and not _friends.values().any(func(f: Dictionary) -> bool: return f.g >= LANDING and f.i == 1)
	for a in _perched:
		a.near = a.global_transform.affine_inverse() * game.person.global_position
		a.step(dt)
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
		_high_up.add_child(node)
		node.visible = not _is_got(i)
		node.position = River.top(FLOATS[i][0], FLOATS[i][1])
		game.look.put_mesh(PatchModels.gift(FLOATS[i][2]), node, Vector3(0, -0.05, 0), false)
		_things.append(node)
	_heap = Node3D.new()
	_high_up.add_child(_heap)
	_heap.position = _heap_at()
	_heap.visible = _has_heap()
	game.look.put_mesh(PatchModels.gift("clay"), _heap, Vector3.ZERO, false)
	var m := MeshKit.new(8)
	m.stuff = "rock"
	for i in 5:
		m.ball(Vector3(0.35 + 0.17 * (i % 3), 0.07 + 0.11 * floorf(i / 3.0), 0.1 - 0.15 * (i % 2)), Vector3(0.12, 0.08, 0.10), Color("9a9d94").darkened(0.05 * i), 9, 6, 0.08)
	game.look.put(m, _heap, Vector3.ZERO, false)


func _is_got(i: int) -> bool:
	return i in kept().get("got", []).map(func(n: Variant) -> int: return int(n))


func _heap_at() -> Vector3:
	var c := River.landing
	return c + RiverSide._to_water() * 0.4 + Vector3(-1.9, 0.02, 0.3)


func _has_heap() -> bool:
	return not _away() and not _is_got(HEAP_ID)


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
	_friends[who] = {"g": AWAY, "i": 0, "r": 0, "basket": null, "line": null, "boat": null, "way": 0.0, "to": -1.0, "down": false, "t": 0.0}
	if on:
		_tell()


func left_by(who: String) -> void:
	if not _friends.has(who):
		return
	var f: Dictionary = _friends[who]
	if is_instance_valid(f.basket):
		f.basket.queue_free()
		f.line.queue_free()
	if f.boat:
		f.boat.free_it()
	_friends.erase(who)
	if game.together.company.people.has(who):
		var person: PersonModel = game.together.company.people[who].person
		game.together.company.people[who].walker.strides = false
		person.grip = [] as Array[Vector3]
		person.basis = Basis(Vector3.UP, person.rotation.y).scaled(Vector3.ONE * 0.95)


func _tell(more := {}) -> void:
	if game.together.others().is_empty():
		return
	share({"g": stage, "i": _which, "r": _lot, "b": _goes < 0.0}.merged(more))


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
		share({"g": stage, "i": _which, "s": snappedf(_far, 0.01), "o": snappedf(_way, 0.01), "b": _goes < 0.0}, false)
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
			if with.has("o"):  # Builds before it only say how far up the rope they are, and go on by the clock.
				f.to = clampf(Friends.number(with.o), 0.0, _whole(f.i))
			f.down = with.get("b") is bool and with.b
		elif g == RUN and f.boat:
			f.boat.told(Friends.number(with.s), Friends.number(with.get("u")), Friends.number(with.get("v")), Friends.number(with.get("l")), Friends.number(with.get("p")))
		return
	f.r = Friends.whole(with.get("r"))
	if g != f.g:
		var was: int = f.g
		f.g = g
		f.t = 0.0
		if g == BASKET:
			f.way = 0.0
			f.to = -1.0
		elif g == UP:
			f.way = _whole(f.i) if was == LANDING else 0.0
			f.to = -1.0
			f.down = was == LANDING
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
		f.line = _new_line()
	if f.boat == null or f.boat.which != f.i:
		if f.boat:
			f.boat.free_it()
		f.boat = KayakBoat.new(game.look, _root, f.i)
		f.boat.put(WAITS_AT, LANES[f.i])
	f.t += dt
	f.boat.calm = game.view.still
	f.basket.visible = f.g in [BASKET, UP]
	f.line.visible = false
	guest.walker.strides = false
	f.boat.node.visible = f.g in [LANDING, RUN, FALL, POOL]
	var person: PersonModel = guest.person
	match f.g:
		BASKET, UP:
			if f.g == UP and f.to < 0.0:
				f.way = clampf(f.way + (-dt if f.down else dt), 0.0, LIFTS + WAITS * f.i + LOWERS)
			elif f.g == UP:
				f.way = lerpf(f.way, f.to, 1.0 - exp(-dt * 6.0))
			_travel(person, guest.walker, f.basket, f.line, f.way, f.i, -1.0 if f.down else 1.0, dt)
			f.basket.visible = _off_at(f.way, f.i) < OUT or not _one_behind(f.i)
			f.line.visible = f.line.visible and f.basket.visible
		LANDING:
			var seat := _seat_up(f.i)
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
