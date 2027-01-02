extends Pastime
## The crab cart: half a boat on slices of a log, pulled along a loop of sand beside Long Sand with a wobbly load for the
## stall at the far end, and back with another (core/cart_run.gd has the rules, world/cart_loop.gd the track). One leans the cart
## into the bends, the other steadies the load with a thumb. Both can touch things beside the track to grab them. With
## nobody touching, the crab takes it easy and the load stays on, so that there's time to write or look round.
##
## Four fit: seats 0 and 2 lean, 1 and 3 steady. Somebody from the cafe takes whichever of the two nobody has taken.
## Only the cart leans. The view stays level behind it, and turns no quicker than CartRun.TURNS.
##
## Whoever has been on it the longest works out how the load lies, and the others follow. Between phones: once a second and
## sure {n: seat, r: a lot, o: seconds on it, x: thumb, h: whether it is down}, with {g: which trip, b: back, d: load, q: stage,
## z: what lies beside the track, c: colour} from that one; ten times a second {x, h}, with {s, v, y: sway, f: how fast that
## changes, m: how many things are on} from that one. At once: {go, b, d} to set off, {fell: {w, s, u}}, {got: {w, s}}, {find: i},
## {shoo: true}, {swap: seat}.

enum { START, GO, STALL }

const LONG_SAND := preload("res://world/dress/long_sand.gd")
const SEATS := [Vector3(-0.86, 0.44, -0.10), Vector3(0.90, 0.44, -0.16), Vector3(-0.92, 0.44, -0.86), Vector3(0.92, 0.44, -0.86)]  ## In the cart's own space.
const STANDS := Vector3(-9.5, 0, 2.5)  ## Where the cart is on the beach, in the space of Long Sand.
const SLIDES := 84.0  ## Points a thumb goes for all of it.
const REACHES := 11.0  ## Metres from the cart at which something beside the track can be grabbed.
const TELLS := 0.1
const SURE := 1.0
const EACH := 0.34  ## Seconds between one thing going over and the next.
const FLIES := 0.55
const SIGHTS := 9.0  ## Metres of track that one still view takes in, with less movement.
const SPECK := 2.2  ## Metres.
const LINES := {"gust": "gust", "galah": "galah", "birds": "birds", "roller": "roller"}

var words: Dictionary = CartRun.data.words
var ride: CartRun.Ride
var stage := START
var seat := 0
var _root: Node3D
var _to_make: Array[Callable] = []
var _cart: MeshInstance3D
var _wheels: Array[MeshInstance3D] = []
var _ropes: MeshInstance3D
var _crab: SmallCrabFigure
var _chaser: SmallCrabFigure
var _melon: Node3D
var _load: Array[Node3D] = []  ## What is on the cart, from the bottom up.
var _brought: Array[Node3D] = []  ## What has been taken off.
var _flying: Array = []  ## {node, from: Transform3D, to: Callable that gives one, t, then}
var _keith: Animal
var _stall := Transform3D.IDENTITY
var _birds: Array[Animal] = []
var _galah: Animal
var _sand: Node3D  ## What the wind blows over the track.
var _mate: PersonModel
var _mate_is := ""
var _mate_x := 0.0
var _small: Array[GeometryInstance3D] = []  ## On the beach, and not drawn from afar.
var _lying: Array = []  ## {w, s, u, node}
var _finds: Array = []  ## {kind, s, u, node}
var _trip := 0
var _paint := ""
var _busy := 0.0  ## Until things have been carried over.
var _clock := 0.0
var _x := 0.0
var _down := false
var _pressed := Vector2.INF
var _moved := 0.0
var _hold := 0.0
var _lean := 0.0  ## How far the cart is tipped,
var _push := 0.0  ## and the load is pushed.
var _turned := 0.0  ## The wheels.
var _been := 0.0
var _lot := 0
var _friends := {}  ## Id to {n, r, o, x, h, here}.
var _tell_in := 0.0
var _sure_in := 0.0
var _writes := 0.0
var _view_at := -1
var _was_on := ""
var _told := {}


# --- On the beach ---------------------------------------------------------------------------------------------------------


func _init(main: Node) -> void:
	super(main)
	talks = true


func _beach() -> Shore:
	if game.shore == null:
		return null
	for part: Shore in game.shore.parts():
		if part.place == CartLoop.PLACE:
			return part
	return null


## It stands there in its colour.
func _parked() -> void:
	var beach := _beach() if game.shore else null
	var tub: MeshInstance3D = beach.get_node_or_null("crab_cart") if beach else null
	if tub and tub.get_meta("painted", "red") != CartRun.paint(game.here_sim()):
		tub.set_meta("painted", CartRun.paint(game.here_sim()))
		LONG_SAND.paint_cart(tub, CartRun.paint(game.here_sim()))


func to_see() -> Vector3:
	return _beach().to_global(STANDS + Vector3(0, 1.1, 0)) if _beach() else Vector3.INF


func gap_ashore(at: Vector2) -> float:
	var it := to_see()
	return INF if not it.is_finite() or game.view.is_position_behind(it) else maxf(game.screen_gap(it, at) - 26.0, 0.0)


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH * 1.2:
		return false
	go_to()
	return true


func can_go() -> String:
	return "" if game.together.away.on() or Outings.is_open(game.sim, id) else words.not_yet


func may_join() -> bool:
	return _beach() != null and can_go() == ""


func go_to() -> void:
	var beach := _beach()
	if beach == null:
		return
	if can_go() != "":
		game.sound.play("tap")
		say(can_go(), 5.0)
		return
	if _free_seat() < 0:
		say(words.full, 4.0)
		return
	game.sound.play("step")
	var to := beach.spot("carts")
	if not game.together.others().is_empty():
		to = game.together.company.free_near(to)
	game.walker.go([to] as Array[Vector2i], false, func() -> void:
		if may_begin(game.shore) and _free_seat() >= 0:
			start())


# --- Getting on and off -----------------------------------------------------------------------------------------------------


func began() -> void:
	_lot = randi() % 1000000
	_been = 0.0
	_x = 0.0
	_down = false
	_pressed = Vector2.INF
	_hold = 0.0
	_lean = 0.0
	_push = 0.0
	_writes = 0.0
	_view_at = -1
	_told.clear()
	_was_on = ""
	seat = maxi(_free_seat(), 0)
	_open()
	stage = START
	ride = null
	_lying.clear()
	for one: Dictionary in CartRun.lying(game.sim, CartLoop.long()) if not game.together.away.on() else []:
		_lay(one)
	_paint = CartRun.paint(game.here_sim())
	_dress_cart()
	_trip = CartRun.brought(game.here_sim())
	_make_ride(CartRun.next_load(game.here_sim()), false)
	var lead := _leader()
	if not lead.is_empty() and lead.has("g"):  # They are at it already, and I sit down beside them.
		_take(lead)
	else:
		_fill_cart()
	game.walker.stop()
	game.walker._hop.clear()
	game.walker._seated = true  # Off the tiles until they are back on the beach.
	game.person.visible = true
	_sit_mate()
	game.view.blink(CloseUp.HOLD, CloseUp.MELT)
	_tell_all()
	if stage == START:
		say(words.load.format({"load": CartRun.about(ride.load_).name}), 4.0)


func _open() -> void:
	if is_instance_valid(_root):
		return
	CartLoop.read(game.island)
	_root = Node3D.new()
	_root.name = "carts"
	game.add_child(_root)
	_to_make = CartSide.pieces(game.look, _root)
	for i in 3:  # What can be seen from where it waits. The rest is made a piece a frame.
		_to_make.pop_front().call()
	_cart = _node(null)
	_wheels.clear()
	for i in 4:
		_wheels.append(_node(null))
	_ropes = _node(CartModels.ropes())
	_far_things(true)
	_crab = _small_crab(game.here_sim().crabs.companion(), "teacup")
	_chaser = _small_crab({}, "dapple")
	_chaser.visible = false
	_melon = _node(CartModels.thing("melon"))
	_stall = CartSide.stall_at()
	_node(CartModels.stall()).transform = _stall
	_keith = Animal.make(game.look, "keith", 0)
	_root.add_child(_keith)
	_keith.transform = _stall * Transform3D(Basis.from_scale(Vector3.ONE * 2.1), Vector3(0.75, 0.62, -0.40))
	_to_make.append(_bring_birds)
	_to_make.append(_make_sand)


func _node(mesh: Mesh) -> MeshInstance3D:
	return game.look.put_mesh(mesh, _root)


func _small_crab(c: Dictionary, kind: String) -> SmallCrabFigure:
	var out := SmallCrabFigure.new()
	_root.add_child(out)
	if c.is_empty():
		out.dress(game.look, kind, "grand", "smooth", 0, Color("f3a0b4"))
	else:
		out.dress(game.look, c.kind, c.age, str(c.get("shell", "smooth")), int(c.get("glaze", 0)), Color("f3a0b4"), c.get("keeps", []))
	out.calm = true
	return out


func _bring_birds() -> void:
	for k in 4:
		var b := Animal.make(game.look, "plover", 0)
		_root.add_child(b)
		b.scale = Vector3.ONE * (4.0 if k == 0 else 2.2)
		b.visible = false
		_birds.append(b)
	_galah = Animal.make(game.look, "galah", 0)
	_root.add_child(_galah)
	_galah.scale = Vector3.ONE * 1.3
	_galah.visible = false


func _make_sand() -> void:
	var m := MeshKit.new(77)
	m.stuff = "sand"
	for i in 46:
		var at := Vector3(m.rng.randf_range(-4.5, 4.5), m.rng.randf_range(0.15, 2.3), m.rng.randf_range(-8.0, 8.0))
		m.stick(at, at + Vector3(m.rng.randf_range(0.3, 0.9), m.rng.randf_range(-0.05, 0.05), 0), m.rng.randf_range(0.008, 0.02), Color("fbeecb"), 4)
	_sand = game.look.put(m, _root, Vector3.ZERO, false)
	var light := StandardMaterial3D.new()  # Blown sand shines through, and has no dark side.
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.albedo_color = Color(0.36, 0.38, 0.46, 0.5) if game.light_now() == "night" else Color(1.0, 0.95, 0.82, 0.6)
	_sand.material_override = light
	_sand.visible = false


## From the cart the beach is a good way off, and what is small on it is a speck that costs as much to draw as a tree.
func _far_things(hide: bool) -> void:
	for node: GeometryInstance3D in _small:
		if is_instance_valid(node):
			node.visibility_range_end = 0.0
	_small.clear()
	if not hide or game.shore == null:
		return
	for part: Shore in game.shore.parts():
		for node: GeometryInstance3D in part.find_children("*", "GeometryInstance3D", true, false):
			var size: float = (node.global_basis * node.get_aabb().size).length()
			if node.visibility_range_end == 0.0 and size < SPECK:
				node.visibility_range_end = maxf(size, 0.1) * 30.0
				_small.append(node)


func ended() -> void:
	_far_things(false)
	_leave_people()
	if not game.together.away.on():
		CartRun.keep_lying(game.sim, _plain(_lying))
	for what: Dictionary in _flying:
		if is_instance_valid(what.node):
			what.node.queue_free()
	_flying.clear()
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_to_make.clear()
	_wheels.clear()
	_birds.clear()
	_load.clear()
	_brought.clear()
	_lying.clear()
	_finds.clear()
	_galah = null
	_sand = null
	_mate = null
	_mate_is = ""
	ride = null
	game.view.blink()
	var beach := _beach()
	if beach:
		var foot := beach.spot("carts")
		game.walker.enter(foot if game.together.others().is_empty() else game.together.company.free_near(foot), game.shore.at, game.shore.can_walk)
	elif game.shore:
		game.walker.enter(game.walker.tile, game.shore.at, game.shore.can_walk)
	if not game.together.away.on():
		game.save()


func _leave_people() -> void:
	var person: PersonModel = game.person
	person.action = ""
	person.grip = [] as Array[Vector3]
	person.basis = Basis().scaled(Vector3.ONE * person.scale.x)
	for who: String in _friends:
		_let_go(who)


func way_out() -> String:
	return words.out


func sees_far() -> bool:
	return true


# --- Who sits where -----------------------------------------------------------------------------------------------------------


func _taken() -> Array:
	return _friends.values().map(func(f: Dictionary) -> int: return f.n)


func _free_seat() -> int:
	for i in SEATS.size():
		if i not in _taken():
			return i
	return -1


static func leans(which: int) -> bool:
	return which % 2 == 0


## The place that nobody has taken, where somebody from the cafe sits: 0 for leaning, 1 for the load, or -1.
func _for_mate() -> int:
	var all := _taken() + [seat]
	for role in 2:
		if not all.any(func(n: int) -> bool: return n % 2 == role):
			return role
	return -1


func _sit_mate() -> void:
	var at := _for_mate()
	if at < 0:
		if is_instance_valid(_mate):
			_mate.queue_free()
		_mate = null
		return
	if is_instance_valid(_mate):
		return
	var could := Cafe.regulars(game.here_sim(), game.clock.now())
	_mate_is = could[0] if not could.is_empty() else "bartle"
	_mate = FolkModels.make(game.look, _mate_is)
	_root.add_child(_mate)


func _mate_name() -> String:
	var who := _friends.keys().filter(func(w: String) -> bool: return leans(_friends[w].n) != leans(seat))
	return game.together.called(who[0]) if not who.is_empty() else Sayings.capital(Folk.name_of(_mate_is if _mate_is != "" else "bartle", game.here_sim()))


func _swap() -> void:
	if stage == GO:
		return
	var other := seat + (1 if leans(seat) else -1)
	sound("step", 0.5)
	if other in _taken():
		share({"swap": other, "n": seat})
		for f: Dictionary in _friends.values():
			if f.n == other:
				f.n = seat
	seat = other
	_sit_mate()
	_told.erase("how")
	_tell_all()


# --- The load --------------------------------------------------------------------------------------------------------------------


func _make_ride(load_: String, back: bool) -> void:
	var from := CartLoop.STALL if back else CartLoop.START
	var to := CartLoop.START + CartLoop.long() if back else CartLoop.STALL
	ride = CartRun.Ride.new(load_, back, from, to, _trip, CartLoop.bend)
	for one: Dictionary in _finds:
		one.node.queue_free()
	_finds.clear()
	for one: Dictionary in CartRun.finds(back, from, to, _trip):
		var node := _node(PatchModels.gift(one.kind))
		node.position = CartLoop.beside(one.s, one.u)
		_finds.append(one.merged({"node": node}))


## All of it is there at once.
func _fill_cart() -> void:
	_empty(_load)
	_empty(_brought)
	_flying.clear()
	_busy = 0.0
	for i in ride.on:
		_load.append(_node(CartModels.thing(ride.things[i])))


## It is handed up, a thing at a time, from where it stood.
func _load_up() -> void:
	_empty(_load)
	for i in ride.on:
		var node := _node(CartModels.thing(ride.things[i]))
		node.transform = _put_down(i)
		_load.append(node)
		_fly(node, _lies.bind(i), i * EACH)
	_busy = ride.on * EACH + FLIES


func _unload() -> void:
	_empty(_brought)
	_brought = _load.duplicate()
	_load.clear()
	var n := _brought.size()
	for i in n:
		_fly(_brought[i], _put_down.bind(i), (n - 1 - i) * EACH)
	_busy = n * EACH + FLIES


func _empty(all: Array[Node3D]) -> void:
	for node in all:
		_flying = _flying.filter(func(f: Dictionary) -> bool: return f.node != node)
		if is_instance_valid(node):
			node.queue_free()
	all.clear()


## Where it stands beside the cart: on the counter, or in the sand where the cart waits.
func _put_down(i: int) -> Transform3D:
	if stage == STALL or ride != null and ride.back and ride.s < CartLoop.STALL + 1.0:
		return _stall * Transform3D(Basis(), Vector3(-1.0 + 0.48 * i, CartModels.COUNTER, 0.05 + 0.10 * (i % 2)))
	var at := CartLoop.beside(CartLoop.START + 1.6 - 0.75 * i, CartLoop.HALF + 0.5)
	return Transform3D(Basis(Vector3.UP, 0.6 * i), at)


func _fly(node: Node3D, to: Callable, wait := 0.0, then := Callable()) -> void:
	_flying = _flying.filter(func(f: Dictionary) -> bool: return f.node != node)
	_flying.append({"node": node, "from": node.transform, "to": to, "t": -wait, "then": then})


func _step_flying(dt: float) -> void:
	_busy = maxf(_busy - dt, 0.0)
	for f: Dictionary in _flying.duplicate():
		if not is_instance_valid(f.node):
			_flying.erase(f)
			continue
		f.t += dt
		var k := clampf(f.t / FLIES, 0.0, 1.0)
		var to: Transform3D = f.to.call()
		var at: Transform3D = (f.from as Transform3D).interpolate_with(to, smoothstep(0.0, 1.0, k))
		at.origin.y += 1.0 * 4.0 * k * (1.0 - k)
		f.node.transform = at
		if k >= 1.0:
			_flying.erase(f)
			sound("place", 0.35, randf_range(1.2, 1.5))
			if f.then.is_valid():
				f.then.call()


## The cart as it stands on the track, without its lean.
func _flat() -> Transform3D:
	var s := ride.s
	var d := CartLoop.at(s + 1.0) - CartLoop.at(s - 1.0)
	var hop := 0.10 * sin(PI * clampf(ride.since / 0.35, 0.0, 1.0)) if ride.what() == "bump" else 0.0
	return Transform3D(Basis.from_euler(Vector3(-atan2(d.y, Vector2(d.x, d.z).length()), atan2(d.x, d.z), 0)), CartLoop.at(s) + Vector3(0, hop, 0))


func _tipped() -> Transform3D:
	return _flat() * Transform3D(Basis(Vector3.BACK, _lean * 0.20), Vector3.ZERO)


## Where the i-th thing lies on the load, which bends more the higher up it goes.
func _lies(i: int) -> Transform3D:
	var h := 0.0
	for k in mini(i, ride.things.size()):
		h += float(CartRun.data.things[ride.things[k]])
	var off := ride.sway * (0.22 * h + 0.75 * h * h) * 0.9
	return _tipped() * Transform3D(Basis(Vector3.BACK, ride.sway * (0.25 + 0.75 * h)) * Basis(Vector3.UP, 0.25 * i), CartModels.LOAD + Vector3(-off, h, 0))


## Towards something over the load, from above.
func _top() -> Vector3:
	return _lies(ride.on).origin


# --- What lies beside the track ---------------------------------------------------------------------------------------------------


static func _plain(all: Array) -> Array:
	return all.map(func(l: Dictionary) -> Dictionary: return {"w": l.w, "s": snappedf(l.s, 0.01), "u": snappedf(l.u, 0.01)})


func _lay(one: Dictionary) -> void:
	var node := _node(CartModels.thing(one.w))
	node.transform = _in_sand(one)
	_lying.append({"w": one.w, "s": one.s, "u": one.u, "node": node})
	if _lying.size() > CartRun.MOST_LYING:
		_lying.pop_front().node.queue_free()


func _in_sand(one: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, one.s * 2.0) * Basis(Vector3.RIGHT, 0.28), CartLoop.beside(one.s, one.u) + Vector3(0, 0.02, 0))


func _falls(one: Dictionary, sure := true) -> void:
	while _load.size() > maxi(ride.on, 1):
		var node: Node3D = _load.pop_back()
		var it := one.duplicate()
		it.node = node
		_lying.append(it)
		_fly(node, _in_sand.bind(it))
		one = {"w": one.w, "s": one.s + 0.8, "u": one.u}
	if _lying.size() > CartRun.MOST_LYING:
		_lying.pop_front().node.queue_free()
	sound("tumble" if game.sound.has("tumble") else "place_clay", 0.7, 0.8)
	game.buzz(0.3)
	if sure:
		share({"fell": {"w": one.w, "s": snappedf(one.s, 0.01), "u": snappedf(one.u, 0.01)}})
	say(words.fell.format({"thing": CartRun.data.called[one.w]}), 5.0)


## Something beside the track has been touched on the way past.
func _grab(one: Dictionary) -> void:
	share({"got": {"w": one.w, "s": snappedf(one.s, 0.01)}})
	_has(one)


func _has(one: Dictionary) -> void:
	_lying.erase(one)
	var goes_back: bool = ride.put_back(one.w) if _leads() else ride.on < ride.things.size() and ride.things[ride.on] == one.w
	if goes_back:
		if not _leads():
			ride.put_back(one.w)
		_load.append(one.node)
		_fly(one.node, _lies.bind(_load.size() - 1))
	else:  # Not what is missing now. It rides along behind, and is out of the way.
		_fly(one.node, func() -> Transform3D: return _tipped() * Transform3D(Basis().scaled(Vector3.ONE * 0.8), Vector3(0.0, CartModels.FLOOR, -0.85)), 0.0, one.node.queue_free)
	game.sound.play("pick")
	game.buzz(0.2)
	say(words.got.format({"thing": CartRun.data.called[one.w]}), 3.0)


func _find(i: int, mine := true) -> void:
	if i < 0 or i >= _finds.size() or _finds[i].get("got", false):
		return
	_finds[i].got = true
	_fly(_finds[i].node, func() -> Transform3D: return _tipped() * Transform3D(Basis().scaled(Vector3.ONE * 0.6), Vector3(0.5, CartModels.FLOOR, -0.75)), 0.0, _finds[i].node.hide)
	var kind: String = _finds[i].kind
	var bag: Dictionary = game.sim.state.bag.materials
	bag[kind] = int(bag.get(kind, 0)) + 1
	game.sim.dirty = true
	game.sound.play("pick")
	if mine:
		game.buzz(0.2)
		share({"find": i})


# --- Every frame ---------------------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not on:
		_parked()
	if not on or not is_instance_valid(_root) or ride == null:
		return
	if not _to_make.is_empty():
		_to_make.pop_front().call()
	_clock += dt
	_been += dt
	_hands(dt)
	if stage == GO and _busy <= 0.0:
		_drive(dt)
	else:
		ride.sway = lerpf(ride.sway, 0.0, 1.0 - exp(-dt * 3.0))
		ride.fast = 0.0
		ride.v = 0.0
	_step_flying(dt)
	_show_cart(dt)
	_show_people(dt)
	_show_happening(dt)
	_tell(dt)


## All thumbs together, and whoever from the cafe fills in.
func _hands(dt: float) -> void:
	var thumbs := [{"n": seat, "x": _x, "h": _down}] + _friends.values()
	var lean := 0.0
	var push := 0.0
	var held := 0.0
	for t: Dictionary in thumbs:
		if leans(t.n):
			lean += t.x
		else:
			push += t.x
			held = maxf(held, float(t.h))
	_mate_x = lerpf(_mate_x, CartRun.answer(ride), 1.0 - exp(-dt * 3.2))
	match _for_mate():
		0: lean = _mate_x * 0.85
		1:
			push = _mate_x * 0.8
			held = clampf(absf(ride.sway) * 3.5, 0.0, 0.8)
	_lean = lerpf(_lean, clampf(lean, -1.0, 1.0), 1.0 - exp(-dt * 7.0))
	_push = lerpf(_push, clampf(push, -1.0, 1.0), 1.0 - exp(-dt * 7.0))
	_hold = lerpf(_hold, held, 1.0 - exp(-dt * 8.0))


func _touched() -> bool:
	return _down or _friends.values().any(func(f: Dictionary) -> bool: return f.h)


func _drive(dt: float) -> void:
	var was := ride.s
	var knew := ride.now
	ride.leads = _leads()
	for i in maxi(ceili(dt * 30.0), 1):  # A slow frame throws the load no harder than others.
		ride.step(dt / maxi(ceili(dt * 30.0), 1), _lean, _push, _hold, _touched())
	_turned += (ride.s - was) / CartModels.WHEEL
	if ride.now != knew and ride.now >= 0:
		_begins(ride.what())
	for one: Dictionary in ride.fell:
		_falls({"w": one.w, "s": fposmod(ride.s + 1.2, CartLoop.long()), "u": one.way * 2.1})
	ride.fell.clear()
	if not ride.is_there():
		return
	if ride.back:
		_come_home()
	else:
		_arrive()


func _begins(what: String) -> void:
	if what == "gust":
		sound("gust_sand" if game.sound.has("gust_sand") else "wind", 0.8)
	elif what == "bump":
		sound("creak", 0.6, 0.8)
		game.buzz(0.25)
	if LINES.has(what):
		_say_once(what, words[LINES[what]])


## Each of these is said once in a home.
func _say_once(what: String, text: String, seconds := 5.0) -> void:
	if not game.sim.seen("told:cart_" + what):
		game.sim.mark_seen("told:cart_" + what)
		say(text, seconds)


func _show_cart(dt: float) -> void:
	var flat := _flat()
	_cart.transform = _tipped()
	for i in 4:
		_wheels[i].transform = flat * Transform3D(Basis(Vector3.RIGHT, _turned), CartModels.WHEELS[i])
	var s := ride.s + 3.5
	var to := CartLoop.at(s)
	_crab.step(dt, _clock, to, CartLoop.way(s))
	_crab.scale = Vector3.ONE * 1.9
	_crab.position = to
	var from := flat * CartModels.ROPES
	var end := to + Vector3(0, 0.40, 0) - CartLoop.ahead(s) * 0.35
	_ropes.transform = Transform3D(Basis.looking_at((from - end).normalized()).scaled_local(Vector3(1, 1, from.distance_to(end))), from)
	for i in _load.size():
		if not _is_flying(_load[i]):
			_load[i].transform = _lies(i)
	if stage == GO and ride.v > 0.3:
		game.sound.keep("cart", 0.25 * ride.v / CartRun.QUICK)
	_keith.near = _keith.to_local(_cart.position)
	_keith.visible = absf(wrapf(ride.s - CartLoop.STALL, -CartLoop.long() * 0.5, CartLoop.long() * 0.5)) < 32.0
	if _keith.visible:
		_keith.step(dt)


func _show_people(dt: float) -> void:
	_seat(game.person, seat, _down)
	if is_instance_valid(_mate):
		_seat(_mate, _for_mate(), true)
		_mate.step(dt, false)


## Whoever leans hangs out over the side with all their weight, and goes only a little way across the load. Whoever steadies it has both hands up.
func _seat(person: PersonModel, which: int, busy: bool) -> void:
	if which < 0:
		return
	var size := person.scale.x
	var at: Vector3 = SEATS[which]
	var right := leans(which)  # Seats 0 and 2 are on the right.
	var turn := Basis()
	person.action = "floor:paddle"
	if right:
		var out := _lean if _lean > 0.0 else _lean * 0.30
		turn = Basis(Vector3.BACK, out * 0.50)
		at.x -= out * 0.26
		person.grip = [Vector3(-0.30, 0.82, 0.34), Vector3(0.16, 0.86, 0.38)] as Array[Vector3]
	else:
		var much := _hold if busy else 0.2
		turn = Basis(Vector3.BACK, ride.sway * 0.3) * Basis(Vector3.UP, -0.95)
		at.y += 0.06 * much
		var high := lerpf(0.84, 1.12, much)
		person.grip = [Vector3(-0.24, high + 0.04 * sin(_clock * 7.0) * much, 0.42), Vector3(0.20, high, 0.42)] as Array[Vector3]
	person.global_transform = _tipped() * Transform3D(turn.scaled_local(Vector3.ONE * size * 1.05), at)
	if absf(person.scale.x - size) > 0.001:  # The next frame starts from its own size again.
		person.scale = Vector3.ONE * size


# --- What happens on the way ---------------------------------------------------------------------------------------------------------------


func _show_happening(dt: float) -> void:
	var what := ride.what() if stage == GO else ""
	if is_instance_valid(_sand):
		_sand.visible = what == "gust"
		if _sand.visible:
			var s := ride.s + 3.0
			_sand.transform = Transform3D(Basis(Vector3.UP, CartLoop.way(s)), CartLoop.at(s) + CartLoop.across(s) * ride.way() * (ride.since * 7.0 - 11.0))
			game.sound.keep("wind", 0.5)
	_step_birds(dt, what == "birds")
	_step_galah(dt, what == "galah")
	_step_melon(dt, what == "roller")
	_was_on = what


func _step_birds(dt: float, goes: bool) -> void:
	for k in _birds.size():
		var b := _birds[k]
		var q := (ride.since - 0.4 - k * 0.45) / 3.8
		b.visible = goes and q > -0.1 and q < 1.1
		if not b.visible:
			continue
		var s: float = ride.plan[ride.now].s + 16.0 + [0.0, 0.4, -0.25, 0.25][k]
		var u := lerpf(3.0, -3.0, clampf(q, 0.0, 1.0)) * ride.way()
		b.position = CartLoop.beside(s, u)
		var over := -CartLoop.across(s) * ride.way()
		b.rotation.y = atan2(over.x, over.z)
		b.play("go" if q > 0.0 and q < 1.0 else "rest")
		b.step(dt, 6.0 / 3.8 * dt if q > 0.0 and q < 1.0 else 0.0)


func _step_galah(dt: float, sits: bool) -> void:
	if not is_instance_valid(_galah):
		return
	var out := Vector3.ZERO
	if sits and not ride.shooed:
		_galah.visible = true
		var k := smoothstep(0.0, 1.2, ride.since)
		var from := _top() + CartLoop.across(ride.s) * ride.way() * 6.0 + Vector3(0, 5.0, 0)
		_galah.position = from.lerp(_top() - Vector3(0, 0.07, 0), k)
		_galah.rotation.y = CartLoop.way(ride.s) + PI * 0.8
		_galah.play("fly" if k < 1.0 else "rest")
	elif _galah.visible:  # Off again, up and away.
		out = CartLoop.across(ride.s) * ride.way() * 4.0 + Vector3(0, 3.6, 0) + CartLoop.ahead(ride.s) * ride.v
		_galah.position += out * dt
		_galah.play("fly")
		_galah.visible = _galah.position.y < _top().y + 7.0
	if _galah.visible:
		_galah.step(dt)


func _melon_lies() -> Transform3D:
	return _tipped() * Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.0, CartModels.FLOOR, -0.72))


## It hops over the side and rolls on up the road, where it can be seen. A small crab runs after it and brings it back. Nobody
## need do anything.
func _step_melon(dt: float, rolls: bool) -> void:
	var t := ride.since if rolls else INF
	var s: float = ride.plan[ride.now].s if rolls else 0.0  # Where it went over.
	_chaser.visible = rolls and t > 0.5
	if t < 5.6:
		var far := lerpf(0.0, 20.0, 1.0 - pow(1.0 - clampf(t / 2.9, 0.0, 1.0), 2.0))
		var at := CartLoop.at(s + far, lerpf(0.0, 1.75, smoothstep(0.0, 0.5, t)))
		var hop := absf(cos(t * 5.0)) * 0.55 * maxf(1.0 - t / 1.8, 0.0)
		var runs := CartLoop.at(lerpf(s + 2.0, s + 19.6, smoothstep(0.3, 3.1, t)), lerpf(3.0, 1.75, smoothstep(0.5, 2.0, t)))
		if t > 3.1:  # Back with it overhead.
			var k := smoothstep(3.1, 5.6, t)
			runs = CartLoop.at(lerpf(s + 19.6, ride.s + 2.2, k), lerpf(1.75, 1.45, k))
			at = runs + Vector3(0, 0.62, 0)
		_chaser.step(dt, _clock, runs, CartLoop.way(ride.s + 4.0) + (PI if t > 3.1 else 0.0))
		_chaser.scale = Vector3.ONE * 0.95
		_chaser.position = runs
		var from := _melon_lies()
		_melon.position = from.origin.lerp(at + Vector3(0, hop, 0), smoothstep(0.0, 0.45, t))
		_melon.basis = Basis(CartLoop.across(s), -far * 2.2) * Basis(Vector3.UP, 0.4)
	elif _was_on == "roller" and _melon.position.distance_to(_melon_lies().origin) > 0.3 and not _is_flying(_melon):
		_fly(_melon, _melon_lies)
	elif not _is_flying(_melon):
		_melon.transform = _melon_lies()
	if t >= 5.6 and _chaser.visible:  # It trots along beside them, and is left behind.
		var beside_ := CartLoop.at(ride.s + 2.2 - (t - 5.6) * 4.0, 1.45 + (t - 5.6))
		_chaser.step(dt, _clock, beside_, CartLoop.way(ride.s))
		_chaser.scale = Vector3.ONE * 0.95
		_chaser.position = beside_


func _is_flying(node: Node3D) -> bool:
	return _flying.any(func(f: Dictionary) -> bool: return f.node == node)


func _shoo(mine := true) -> void:
	if ride == null or ride.what() != "galah" or ride.shooed:
		return
	ride.shooed = true
	sound("flutter" if game.sound.has("flutter") else "pop", 0.5)
	if mine:
		share({"shoo": true})


# --- Setting off and getting there --------------------------------------------------------------------------------------------------------------


func _awaited() -> Array:
	return game.together.outing.still_coming(id)


func _set_off() -> void:
	if stage != START or _busy > 0.0:
		return
	share({"go": _trip, "b": false, "d": ride.load_})
	_goes()


func _head_back() -> void:
	if stage != STALL or _busy > 0.0:
		return
	share({"go": _trip, "b": true, "d": ride.load_})
	_goes_back()


func _goes() -> void:
	stage = GO
	sound("bell_toy" if game.sound.has("bell_toy") else "pop", 0.5)
	_say_how()


func _goes_back() -> void:
	var what := ride.load_
	_make_ride(what, true)
	_empty(_brought)
	_load_up()
	stage = GO


func _say_how() -> void:
	if _told.has("how"):
		return
	_told.how = true
	_say_once("lean" if leans(seat) else "steady", (words.lean_first if leans(seat) else words.steady_first).format({"name": _mate_name()}), 8.0)


func _arrive() -> void:
	stage = STALL
	var all := ride.on == ride.things.size()
	_unload()
	_hush()
	var opened := CartRun.deliver(game.sim, ride.load_, all)
	Outings.did(game.sim, id, game.clock.now(), _friends.keys())
	game.sound.shimmer(1.2)
	say(words.all if all else words.some, 5.0)
	_tell_all()
	await pause(_busy + 4.0)
	if not on or stage != STALL:
		return
	if opened.has("drink"):
		say(words.drink.format({"drink": Kitchen.about(opened.drink).name}), 6.0)
	elif opened.has("paint"):
		say(words.paint, 6.0)


func _come_home() -> void:
	stage = START
	var all := ride.on == ride.things.size()
	_trip += 1
	_unload()
	_hush()
	say(words.home_all if all else words.home_some, 4.0)
	_tell_all()
	var trip := _trip
	await pause(_busy + 2.0)
	if not on or stage != START or trip != _trip or not _leads():
		return
	_next_load(CartRun.next_load(game.sim))
	_tell_all()


func _next_load(which: String) -> void:
	_empty(_brought)
	_make_ride(which, false)
	_load_up()
	say(words.load.format({"load": CartRun.about(which).name}), 4.0)


func _hush() -> void:
	ride.now = -1
	if not game.together.away.on():
		CartRun.keep_lying(game.sim, _plain(_lying))


# --- What comes next ------------------------------------------------------------------------------------------------------------------------------


func next_step() -> Dictionary:
	if ride == null:
		return {}
	match stage:
		START:
			if _busy > 0.0 or ride.back:
				return {}
			var awaited := _awaited()
			if not awaited.is_empty():
				return {"say": words.waits.format({"name": game.together.called(awaited[0])})}
			return {"say": words.set_off, "do": _set_off}
		STALL:
			return {} if _busy > 0.0 else {"say": words.back_home, "do": _head_back}
	return {"say": words.lean, "id": "cart_lean"} if leans(seat) else {"say": words.steady, "id": "cart_steady"}


func also() -> Dictionary:
	if stage == GO or ride == null or _busy > 0.0:
		return {}
	if stage == START and not _awaited().is_empty():
		return {"say": words.set_off, "do": _set_off}
	return {"say": words.swap, "do": _swap}


func trail() -> Dictionary:
	if stage != GO or ride == null or _busy > 0.0:
		return {}
	if leans(seat):
		return {"id": "cart_lean", "path": across([[0.36, 0.78], [0.66, 0.78]]), "any": true}
	return {"id": "cart_steady", "path": across([[0.5, 0.78]])}


# --- The view ----------------------------------------------------------------------------------------------------------------------------------------


## Level, behind the cart, and turned only by the track evened out over some metres. With less movement it stands still
## for some metres at a time. Writing, it draws back and up, so that all of them are over the keyboard.
func aims(dt: float) -> bool:
	if not is_instance_valid(_root) or ride == null:
		return false
	_writes = move_toward(_writes, float(game.hud.keyboard.call() > 40.0), dt * 0.8)
	var w := smoothstep(0.0, 1.0, _writes)
	var s := ride.s
	if game.view.still and stage == GO:
		var which := int((s - ride.from) / SIGHTS)
		if which != _view_at:
			if _view_at >= 0:
				game.view.blink()
			_view_at = which
		var starts := CartLoop.at(ride.from + which * SIGHTS)
		var ends := CartLoop.at(ride.from + (which + 1) * SIGHTS)
		var mid := (starts + ends) * 0.5
		var along := Vector3(ends.x - starts.x, 0, ends.z - starts.z).normalized()
		var eye := mid - along * 11.0 + Vector3(0, lerpf(5.2, 5.6, w), 0)
		eye.y = maxf(eye.y, CartLoop.ground(eye) + 2.0)
		game.view.put(dt, eye, mid + Vector3(0, lerpf(0.4, -2.2, w), 0), lerpf(64.0, 78.0, w))
		return true
	if _view_at >= 0:
		_view_at = -1
		game.view.blink()
	var ahead := Vector3(sin(CartLoop.way(s + 0.5)), 0, cos(CartLoop.way(s + 0.5)))
	var at := CartLoop.about(s, 2.5)
	at.y = CartLoop.about(s, 7.0).y
	game.view.put(dt, at - ahead * lerpf(5.6, 6.2, w) + Vector3(0, lerpf(3.7, 4.1, w), 0), at + ahead * lerpf(4.0, 2.4, w) + Vector3(0, lerpf(0.95, -1.4, w), 0), lerpf(62.0, 76.0, w))
	return true


# --- Touches ------------------------------------------------------------------------------------------------------------------------------------------


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_moved += event.relative.length()
		if _pressed.is_finite():
			_x = clampf((event.position.x - _pressed.x) / SLIDES, -1.0, 1.0)
		return
	if event.pressed:
		_pressed = event.position
		_moved = 0.0
		_down = true
		return
	var was := _pressed
	_pressed = Vector2.INF
	_down = false
	_x = 0.0
	if not event.canceled and was.is_finite() and _moved <= game.TAP_SLIP:
		_tap_at(event.position)


func _tap_at(at: Vector2) -> void:
	var near := []
	if stage == GO:
		if ride.what() == "galah" and not ride.shooed and is_instance_valid(_galah):
			near.append([_galah.position + Vector3(0, 0.25, 0), _shoo])
		for one: Dictionary in _lying:
			if _is_near(one.s):
				near.append([one.node.position + Vector3(0, 0.2, 0), _grab.bind(one)])
		for i in _finds.size():
			if not _finds[i].get("got", false) and _is_near(_finds[i].s):
				near.append([_finds[i].node.position + Vector3(0, 0.2, 0), _find.bind(i)])
	elif stage == START and CartRun.paints(game.here_sim()).size() > 1 and not game.together.away.on():
		near.append([_tipped() * Vector3(0, 0.75, -1.2), _paint_it])
	var best := Callable()
	var least: float = game.REACH * 1.5
	for one: Array in near:
		var gap: float = game.screen_gap(one[0], at)
		if gap < least and not game.view.is_position_behind(one[0]):
			least = gap
			best = one[1]
	if best.is_valid():
		best.call()


func _is_near(s: float) -> bool:
	var long := CartLoop.long()
	var off := wrapf(s - ride.s, -long * 0.5, long * 0.5)
	return off > -2.5 and off < REACHES


func _paint_it() -> void:
	_paint = CartRun.paint_next(game.sim)
	_dress_cart()
	sound("brush", 0.6)
	_tell_all()


func _dress_cart() -> void:
	var it := CartRun.paint_of(_paint)
	_cart.mesh = CartModels.tub(it)
	for w in _wheels:
		w.mesh = CartModels.wheel(Color(it.trim))


# --- Friends --------------------------------------------------------------------------------------------------------------------------------------------


## The one who works it out, if that isn't me.
func _leader() -> Dictionary:
	var best := {}
	for f: Dictionary in _friends.values():
		if f.o >= 0.0 and (f.o > _been + 0.5 or f.o > _been - 0.5 and f.r < _lot) and (best.is_empty() or f.o > best.o):
			best = f
	return best


func _leads() -> bool:
	return _leader().is_empty()


func visit_began() -> void:
	for who: String in _friends.keys():
		left_by(who)


func _tell_all() -> void:
	_sure_in = SURE
	if not on or game.together.others().is_empty():
		return
	var all := {"n": seat, "r": _lot, "o": snappedf(_been, 0.1), "x": snappedf(_x, 0.01), "h": _down}
	if _leads() and ride:
		all.merge({"g": _trip, "b": ride.back, "d": ride.load_, "q": stage, "z": _plain(_lying), "c": _paint}.merged(_how_it_is()))
	share(all)


func _how_it_is() -> Dictionary:
	return {"s": snappedf(ride.s, 0.01), "v": snappedf(ride.v, 0.01), "y": snappedf(ride.sway, 0.001), "f": snappedf(ride.fast, 0.001), "m": ride.on}


func _tell(dt: float) -> void:
	_sure_in -= dt
	_tell_in -= dt
	for f: Dictionary in _friends.values():
		if f.o >= 0.0:
			f.o += dt
	if _sure_in <= 0.0:
		_tell_all()
	elif _tell_in <= 0.0 and stage == GO and not _friends.is_empty():
		_tell_in = TELLS
		share({"x": snappedf(_x, 0.01), "h": _down}.merged(_how_it_is() if _leads() else {}), false)


func joined(who: String) -> void:
	_friends[who] = {"n": maxi(_next_seat(), 0), "r": 0, "o": -1.0, "x": 0.0, "h": false, "here": false}
	if on:
		_sit_mate()
		_tell_all()


func _next_seat() -> int:
	for i in SEATS.size():
		if i not in _taken() and (not on or i != seat):
			return i
	return -1


func left_by(who: String) -> void:
	if not _friends.has(who):
		return
	_let_go(who)
	_friends.erase(who)
	if on:
		_sit_mate()


func _let_go(who: String) -> void:
	_friends[who].here = false
	if game.together.company.people.has(who):
		var guest: Company.Guest = game.together.company.people[who]
		guest.person.action = ""
		guest.person.grip = [] as Array[Vector3]
		guest.person.basis = Basis(Vector3.UP, 0.0).scaled(Vector3.ONE * guest.person.scale.x)
		game.together.company._appear(guest)


## How far somebody else has got is how far I am too.
func _take(lead: Dictionary) -> void:
	var same: bool = ride != null and _trip == lead.g and ride.back == lead.b and ride.load_ == lead.d
	_trip = lead.g
	if not same:
		_make_ride(lead.d, lead.b)
		ride.on = clampi(lead.m, 1, ride.things.size())
		_fill_cart()
	if stage != lead.q:
		if lead.q == STALL and same and stage == GO:
			ride.s = ride.to
			_arrive()
			return
		stage = lead.q
	if stage == GO:
		if absf(ride.s - lead.s) > 5.0:
			ride.s = lead.s
			ride.next = ride.plan.filter(func(p: Dictionary) -> bool: return p.s < lead.s).size()
			ride.now = -1
	elif not same:
		ride.s = ride.to if stage == STALL else ride.from


## Anything may come from another phone.
func heard(who: String, with: Dictionary) -> void:
	if not _friends.has(who):
		return
	var f: Dictionary = _friends[who]
	if with.has("x"):
		f.x = clampf(Friends.number(with.x), -1.0, 1.0)
		f.h = Friends.yes(with.get("h"))
	if with.has("o"):
		f.o = clampf(Friends.number(with.o), 0.0, 86400.0)
		f.r = Friends.whole(with.get("r"))
		f.n = clampi(Friends.whole(with.get("n")), 0, SEATS.size() - 1)
		if on and f.n == seat and (f.r < _lot or f.r == _lot and who < "me"):  # Two got on at the same moment.
			seat = maxi(_next_seat(), 0)
			_sit_mate()
			_tell_all()
		elif on:
			_sit_mate()
	if with.has("g") and not CartRun.about(with.get("d")).is_empty():
		f.g = clampi(Friends.whole(with.g), 0, 99999)
		f.b = Friends.yes(with.get("b"))
		f.d = with.d
		f.q = clampi(Friends.whole(with.get("q")), START, STALL)
		f.z = CartRun.clean(with.get("z"), CartLoop.long())
		f.c = CartRun.paint_of(with.get("c")).id
	if with.has("s"):
		f.s = clampf(Friends.number(with.s), 0.0, CartLoop.long() * 2.0)
		f.m = clampi(Friends.whole(with.get("m")), 1, 8)
	if not on or ride == null:
		return
	var leads: bool = _leader() == f
	if leads and with.has("g") and f.has("g") and f.has("s"):
		_follow_whole(f)
	elif leads and with.has("s") and stage == GO:
		_follow(f, with)
	if with.has("go"):
		_heard_go(f, with)
	elif with.get("fell") is Dictionary:
		for one: Dictionary in CartRun.clean([with.fell], CartLoop.long()):
			ride.on = mini(ride.on, maxi(_load.size() - 1, 1))
			_falls(one, false)
	elif with.get("got") is Dictionary:
		for one: Dictionary in _lying.duplicate():
			if one.w == with.got.get("w") and absf(one.s - Friends.number(with.got.get("s"))) < 0.1:
				_has(one)
				break
	elif with.has("find"):
		_find(Friends.whole(with.find), false)
	elif Friends.yes(with.get("shoo")):
		_shoo(false)
	elif with.has("swap") and stage != GO and Friends.whole(with.swap) == seat:
		seat = f.n if leans(f.n) != leans(seat) else seat
		f.n = Friends.whole(with.swap)
		_told.erase("how")
		_sit_mate()
		_tell_all()


func _heard_go(f: Dictionary, with: Dictionary) -> void:
	if with.get("d") != ride.load_ or Friends.whole(with.go) != _trip:
		return  # What the leader says every second sets it right.
	if Friends.yes(with.get("b")):
		if stage == STALL:
			_goes_back()
	elif stage == START and not ride.back:
		_goes()


func _follow(f: Dictionary, with: Dictionary) -> void:
	if absf(f.s - ride.s) > 5.0:
		return  # The next whole word of it sets that right.
	ride.s = clampf(lerpf(ride.s, f.s + 0.05 * ride.v, 0.25), ride.from, ride.to - 0.06)
	ride.v = lerpf(ride.v, clampf(Friends.number(with.get("v")), 0.0, 5.0), 0.4)
	ride.sway = lerpf(ride.sway, clampf(Friends.number(with.get("y")), -0.7, 0.7), 0.5)
	ride.fast = lerpf(ride.fast, clampf(Friends.number(with.get("f")), -4.0, 4.0), 0.5)


func _follow_whole(f: Dictionary) -> void:
	_take(f)
	if f.c != _paint:
		_paint = f.c
		_dress_cart()
	var here := _plain(_lying)
	if here.size() != f.z.size() or range(here.size()).any(func(i: int) -> bool: return here[i].w != f.z[i].w or absf(here[i].s - f.z[i].s) > 0.1):
		for one: Dictionary in _lying:
			one.node.queue_free()
		_lying.clear()
		for one: Dictionary in f.z:
			_lay(one)
	if stage == GO and _busy <= 0.0 and f.m != _load.size() and f.m <= ride.things.size():
		ride.on = f.m
		_fill_cart()


## They are seen on the cart by whoever is on it too. From the beach they have gone round the corner.
func beside(who: String, guest: Company.Guest, _dt: float) -> void:
	if not _friends.has(who):
		return
	guest.person.visible = on
	guest.walker.strides = false
	if on and is_instance_valid(_root) and ride:
		_seat(guest.person, _friends[who].n, _friends[who].h)
