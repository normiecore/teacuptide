extends Pastime
## Up over Grass Shoulder on a swing for two under a big kite. It is begun by touching the post with a small kite on it. They
## sit on the swing at the top of the hill for as long as they like, a kangaroo pulls it off, a sea eagle shows where the air
## rises, and then it goes round by itself, high over home, until somebody asks to come down. Nobody steers, so hands are free to
## write. Where it is comes from play/kite_flight.gd, and its shapes from look/models/kite_models.gd.
##
## Two friends share a swing, and the next two have a kite of their own. Whoever sets off takes along all who sit there. Everybody
## comes down by themselves when they like. Seeds drift past all the while, to be caught together (play/kite_seeds.gd) or left.
## Between phones: {g: stage, l: my turn, t: seconds in it, a: animals known, s: which seeds}, and {all: true} for setting off together.

const Models := preload("res://look/models/kite_models.gd")
const Flight := preload("res://play/kite_flight.gd")
const PLACE := "grass_shoulder"
const POST := Vector3(-2.5, 0, 4.9)  ## On the beach.
const FOOT := Vector2i(6, 12)
const BACK_AT := Vector2i(8, 13)
const MOST := 4
const HELPERS := ["kangaroo", "sea_eagle"]
const BEHIND := 0.062  ## How far round the second kite is behind the first, in radians,
const WITHIN := 6.5  ## and how far inside its circle, so that everybody has both in view.
const BESIDE := Vector3(-5.0, 0, -2.0)  ## Where it waits on the hill.
const FARTHER := 5.5  ## How much further away they are seen from then.
const AGAIN := 1.5
const COUNTS := 40.0  ## Seconds up there that make it an outing.
const BOWS := 6  ## On each tail.
const FROM := 8.6  ## Metres from the eye to the swing.
const LIFTS := 2.4  ## How far down the view looks while somebody writes.
const LEADS := [11.0, 75.0]  ## The seconds between which the eagle is there.
const SEEN_LANDING := 0.84  ## From here on the way down it is seen from the water, standing still.
const LIFTED := 8.0  ## Seconds after setting off until it is seen from behind, once it is clear of the hill. Before that it is seen from the slope in front.
const ROO_FROM := 1.6  ## Metres before the swing.

const BASKET := Vector3(1.10, 0.30, 0.05)  ## On the swing.
const HAT := Vector3(0.06, 1.47, -0.04)  ## On somebody who sits there.
const COARSE := 4.0  ## How many dots a shape in the distance may be off by up there. It is 1 elsewhere.
const SHAKES := 1.8  ## Seconds until whoever comes along shakes a head that is held.

enum { AWAY, SWING, FLY, DOWN }

var stage := AWAY
var t := 0.0
var _lot := 0.0
var _from := Vector3.ZERO  ## Where the way down began.
var _root: Node3D  ## In the landing's space.
var _sign: MeshInstance3D
var _kites := {}  ## Whose it is, "me" or an id, to {node, seat, bows}.
var _friends := {}  ## id to {g, l, t, from}.
var _eagle: Animal
var _roo: Animal
var _rope: MeshInstance3D
var _mate: PersonModel  ## Who comes along with somebody alone.
var _mate_id := ""
var _pal: SmallCrabFigure
var _said := 0
var _clock := 0.0
var _up_for := 0.0
var _with := {}  ## Who was up there too, by the names I know them by.
var _saw := {}
var _again_in := 0.0
var _look := Vector2.ZERO
var _writes := 0.0
var _pressed := Vector2.ZERO
var _slid := 0.0
var _cut := true
var _landing := false
var seeds: KiteSeeds
var _which := 0  ## Which seeds come by: the same number for everybody up there.
var _hats := {}  ## Who has a flower on the hat, to {node, colour}.
var _second := -1  ## Which kite the player has: 0 or 1.
var _two := 0.0  ## Whether both kites are in the view, and where the middle between them is from here.
var _apart := Vector3.ZERO
var _off := false
var _eye := Vector3.ZERO
var _aim := Vector3.ZERO


func _init(main: Node) -> void:
	super(main)
	talks = true


func words_of(key: String) -> String:
	return game.words.kite[key]


func _part() -> Shore:
	if game.shore == null:
		return null
	for part: Shore in game.shore.parts():
		if part.place == PLACE:
			return part
	return null


# --- The post ---------------------------------------------------------------------------------------------------------


func _post_at() -> Vector3:
	var part := _part()
	return part.to_global(POST + Vector3(0, Flight.ground(POST.x, POST.z) + 1.2, 0)) if part else Vector3.INF


func gap_ashore(at: Vector2) -> float:
	var post := _post_at() if game.shore and game.ashore.part().place == PLACE else Vector3.INF
	return INF if not post.is_finite() or game.view.is_position_behind(post) else game.screen_gap(post, at)


func to_see() -> Vector3:
	return _post_at() if game.shore and game.ashore.part().place == PLACE else Vector3.INF


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH * 1.3:
		return false
	go_to()
	return true


func can_go() -> String:
	return words_of("full") if not on and _friends.size() >= MOST else ""


func may_join() -> bool:
	return _part() != null and can_go() == ""


func go_to() -> void:
	if _part() == null:
		return
	if can_go() != "":
		game.hud.say(can_go(), 4.0)
		return
	game.sound.play("step")
	game.walker.go([FOOT] as Array[Vector2i], true, func() -> void:
		if may_begin(game.shore) and _part() and can_go() == "":
			start())


func _stand() -> void:
	if _part() == null:
		if is_instance_valid(_sign):
			_sign.queue_free()
		_sign = null
		return
	if is_instance_valid(_sign):
		return
	_sign = game.look.put_mesh(Models.sign_(), game)
	_sign.name = "kite_post"
	_sign.global_transform = Island.landing(PLACE) * Transform3D(Basis(Vector3.UP, 0.25), POST + Vector3(0, Flight.ground(POST.x, POST.z), 0))


# --- Beginning and ending ---------------------------------------------------------------------------------------------


func began() -> void:
	_open()
	_drop_seeds()
	_lot = 0.0
	for id: String in _friends:
		_lot = maxf(_lot, floorf(_friends[id].l) + 1.0)
	_lot += randf() * 0.9
	stage = SWING
	t = 0.0
	_off = false
	_up_for = 0.0
	_with = {}
	_saw = {}
	note_from_now()
	_look = Vector2.ZERO
	_two = 0.0
	_second = -1
	_writes = 0.0
	_cut = true
	game.walker.stop()
	game.walker._hop.clear()
	game.walker._seated = true  # Off the tiles until they are down again.
	for id: String in _friends:  # They are up there already.
		if _friends[id].g == FLY:
			stage = FLY
			t = _friends[id].t
			_off = t > LIFTED
			_which = _friends[id].s
			_let_seeds()
			break
	if _friends.is_empty() and not game.together.in_company():
		_bring_somebody()
	game.view.blink()
	sound("creak", 0.4)
	_tell()
	if not kept().has("told"):
		kept().told = true
		game.sim.dirty = true
		say(words_of("first"), 5.0)


func _open() -> void:
	if is_instance_valid(_root):
		return
	_root = Node3D.new()
	_root.name = "kite"
	game.add_child(_root)
	_root.transform = Island.landing(PLACE)
	_rope = game.look.put_mesh(Models.line(), _root, Vector3.ZERO, false)
	_rope.visible = false
	_bring_animals()


## The kangaroo and the eagle come for everybody up there, if one of them has met them: 1 and 2, added up.
func _known() -> int:
	var all := 0
	for i in 2:
		if Wildlife.has_met(game.here_sim(), HELPERS[i]) or Wildlife.has_met(game.sim, HELPERS[i]):
			all += 1 << i
	return all


func _bring_animals() -> void:
	var known := _known()
	for who: String in _friends:
		known |= _friends[who].a
	if known & 1 and _roo == null:
		_roo = Animal.make(game.look, HELPERS[0])
		_root.add_child(_roo)
		_roo.scale = Vector3.ONE * 1.25
	if known & 2 and _eagle == null:
		_eagle = Animal.make(game.look, HELPERS[1])
		_root.add_child(_eagle)
		_eagle.scale = Vector3.ONE * 2.2
		_eagle.visible = false


func _kite(whose: String, which: int) -> Dictionary:
	if not _kites.has(whose):
		var node: MeshInstance3D = game.look.put_mesh(Models.sail(which), _root)
		var seat: MeshInstance3D = game.look.put_mesh(Models.swing(which), _root)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = Models.bow()
		many.instance_count = BOWS * 2
		for i in BOWS * 2:
			many.set_instance_color(i, Models.bow_colour(i % BOWS + which))
		var bows := MultiMeshInstance3D.new()
		bows.multimesh = many
		bows.material_override = game.look.paint
		bows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bows.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 120, 400))
		_root.add_child(bows)
		game.look.put_mesh(Models.basket(), seat, BASKET, false)
		var in_it := MultiMesh.new()
		in_it.transform_format = MultiMesh.TRANSFORM_3D
		in_it.use_colors = true
		in_it.mesh = Models.seed_lying()
		in_it.instance_count = KiteSeeds.MOST
		in_it.visible_instance_count = 0
		var lying := MultiMeshInstance3D.new()
		lying.multimesh = in_it
		lying.material_override = game.look.paint
		lying.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lying.custom_aabb = AABB(BASKET - Vector3.ONE * 0.5, Vector3.ONE)
		seat.add_child(lying)
		_kites[whose] = {"node": node, "seat": seat, "bows": bows, "which": which, "in_it": in_it}
		_show_basket()
	return _kites[whose]


func _drop_kite(whose: String) -> void:
	if _kites.has(whose):
		for part: String in ["node", "seat", "bows"]:
			_kites[whose][part].queue_free()
		_kites.erase(whose)


## Somebody from the island comes along, or a small crab, in turn.
func _bring_somebody() -> void:
	var n := Outings.times(game.sim, id)
	var lines: Dictionary = game.words.kite.with
	var could: Array = lines.keys().filter(func(who: String) -> bool: return Folk.is_known(game.sim, who) and not Folk.is_aboard(game.sim, who) and Folk.caller(game.sim) != who and not game.shore.people.has(who))
	var c: Dictionary = game.sim.crabs.companion()
	_said = 0
	if not could.is_empty() and (n % 2 == 1 or c.is_empty()):
		_mate_id = could[floori(n / 2.0) % could.size()]
		_mate = FolkModels.make(game.look, _mate_id)
		_root.add_child(_mate)
	elif not c.is_empty():
		_pal = SmallCrabFigure.new()
		_root.add_child(_pal)
		_pal.dress(game.look, c.kind, c.age, str(c.get("shell", "smooth")), int(c.get("glaze", 0)), game.crabs._flower(), c.get("keeps", []), {}, game.crabs.worn_by(c))
		_pal.calm = true
		_pal.pose = "sit"


func _send_mate_home() -> void:
	for node: Node3D in [_mate, _pal]:
		if is_instance_valid(node):
			node.queue_free()
	_mate = null
	_pal = null
	_mate_id = ""


## At any moment: back on the grass.
func ended() -> void:
	game.get_viewport().mesh_lod_threshold = 1.0
	stage = AWAY
	_tell()
	if _up_for > COUNTS:
		Outings.did(game.sim, id, game.clock.now(), _with.keys())
		Outings.leave_page(game.sim, id, game.clock.now(), _with.values(), _saw.keys(), taken.duplicate(), seeds.basket.duplicate() if seeds else [])
	_take_home()
	_send_mate_home()
	_drop_kite("me")
	game.view.blink()
	var person: PersonModel = game.person
	person.action = ""
	person.basis = Basis(Vector3.UP, 0.0).scaled(Vector3.ONE * person.scale.x)
	if _friends.is_empty():
		_close()
	if game.shore:
		var foot: Vector2i = BACK_AT if _part() else game.walker.tile
		game.walker.enter(game.together.company.free_near(foot) if game.together.in_company() else foot, game.shore.at, game.shore.can_walk)


func _close() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	seeds = null
	_hats.clear()
	_kites.clear()
	_eagle = null
	_roo = null
	_rope = null


func way_out() -> String:
	return words_of("out")


func sees_far() -> bool:
	return true


# --- What comes next --------------------------------------------------------------------------------------------------


func next_step() -> Dictionary:
	match stage:
		SWING:
			if t < 1.0:
				return {}
			return {"say": words_of("off_all" if _friends.values().any(func(f: Dictionary) -> bool: return f.g == SWING) else "off"), "do": _set_off.bind(true)}
		FLY:
			return {"say": words_of("down"), "do": _come_down} if t > Flight.JOINS else {}
		DOWN:
			return {"say": words_of("there"), "do": leave} if t > 2.0 else {}
	return {}


func also() -> Dictionary:
	if stage == SWING and t > 1.0:
		var late: Array = game.together.outing.still_coming(id)
		if not late.is_empty():
			return {"say": words_of("waits").format({"name": Sayings.capital(game.together.called(late[0]))}), "do": func() -> void: pass}
	return {}


func _set_off(all := false) -> void:
	if stage != SWING:
		return
	stage = FLY
	t = 0.0
	if all:  # Whoever sets off first says which seeds come by.
		_which = int(_lot * 1000.0) * 2 + int(game.light_now() in ["dusk", "night"])
	_let_seeds()
	sound("creak", 0.5, 0.8)
	game.buzz(0.5)
	_tell({"all": true} if all else {})


func _come_down() -> void:
	if stage != FLY:
		return
	_from = _swing_at("me")
	stage = DOWN
	t = 0.0
	_landing = false
	game.sound.play("tap")
	_tell()


# --- Who sits where ---------------------------------------------------------------------------------------------------


func _of(who: String) -> Dictionary:
	return {"g": stage, "l": _lot, "t": t} if who == "me" else _friends[who]


## Those on the swing or in the air, in the order they came. "me" is the player.
func _up() -> Array:
	var all := _friends.keys().filter(func(who: String) -> bool: return _friends[who].g in [SWING, FLY])
	if on and stage in [SWING, FLY]:
		all.append("me")
	all.sort_custom(func(a: String, b: String) -> bool: return _of(a).l < _of(b).l or _of(a).l == _of(b).l and a < b)
	return all


## Which kite somebody has and which half of its swing: [whose, 0 or 1, side]. Whoever is on the way down has one to themselves.
func _place(who: String) -> Array:
	var all := _up()
	var n := all.find(who)
	if n < 0:
		return [who, 0, 0]
	return [all[n - n % 2], mini(n / 2, 1), n % 2]


func _swing_at(who: String) -> Vector3:
	var it := _of(who)
	match it.g:
		SWING:
			return Flight.at(-1.0) + BESIDE * _place(who)[1]
		FLY:
			var second: int = _place(who)[1]
			var joined := smoothstep(0.0, Flight.RISES, it.t)
			var then: float = it.t - second * BEHIND / Flight.ROUND * joined
			var in_by := Flight.outward(Flight.angle(then)) * WITHIN + Vector3(0, 1.8, 0)
			return Flight.at(then) + (BESIDE * (1.0 - joined) - in_by * joined) * second
		DOWN:
			return Flight.down(_from if who == "me" else it.from, clampf(it.t / Flight.LANDS, 0.0, 1.0))
	return Vector3.ZERO


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_clock += dt
	_stand()
	if not on:
		if is_instance_valid(_root) and (_friends.is_empty() or _part() == null):
			_close()
		_fly_all(dt)
		return
	if _part() == null:
		leave()
		return
	t += dt * (0.5 if game.view.still and stage == FLY and t > Flight.JOINS else 1.0)
	if stage == FLY:
		_up_for += dt
		for who: String in _friends:
			if who not in _with and _friends[who].g == FLY:
				_with[who] = game.together.called(who)
		_keep_time(dt)
	_again_in -= dt
	if _again_in <= 0.0:
		_tell()
	if stage == FLY and not _off and t > LIFTED:
		_off = true
		_cut = true
		game.view.blink()
	if stage == DOWN and not _landing and t >= Flight.LANDS * SEEN_LANDING:
		_landing = true
		_cut = true
		game.view.blink()
	if stage == DOWN and t >= Flight.LANDS + 1.0:
		sound("step", 0.5)
		leave()
		return
	if stage in [SWING, FLY]:  # Somebody went down, and the second kite's people are on the first now.
		var second: int = _place("me")[1]
		if second != _second and _second >= 0:
			_cut = true
			game.view.blink()
		_second = second
	note_pictures()
	game.get_viewport().mesh_lod_threshold = COARSE if _off else 1.0  # The whole island is below.
	if seeds:
		_step_seeds(dt)
	_writes = move_toward(_writes, float(game.hud.keyboard.call() > 40.0), dt * 1.5)
	_fly_all(dt)
	_company(dt)


## Those who are up together are at the same moment of it: whoever was there first says which.
func _keep_time(dt: float) -> void:
	var first: String = _up()[0]
	if first == "me":
		return
	var gap: float = _friends[first].t - t
	t = _friends[first].t if absf(gap) > 20.0 else t + clampf(gap, -dt * 0.4, dt * 0.4)


func _fly_all(dt: float) -> void:
	if not is_instance_valid(_root):
		return
	for who: String in _friends:
		_friends[who].t += dt
	var used := {}
	for who: String in (["me"] if on else []) + _friends.keys():
		if _of(who).g == AWAY:
			continue
		var place := _place(who)
		if not used.has(place[0]):
			used[place[0]] = true
			_lay(_kite(place[0], place[1]), place[0], dt)
	for whose: String in _kites.keys():
		if not used.has(whose):
			_drop_kite(whose)
	if on:
		_sit(game.person, "me")
	_pulls(dt)
	_leads(dt)


## Where the kite is and how it hangs. With less movement it doesn't sway.
func _lay(kite: Dictionary, who: String, dt: float) -> void:
	var at := _swing_at(who)
	var calm := 0.25 if game.view.still else 1.0
	var out := at - Vector3(Flight.MIDDLE.x, at.y, Flight.MIDDLE.y)
	var it := _of(who)
	var yaw := atan2(-out.x, -out.z)
	if it.g == FLY:
		yaw += 0.55 * smoothstep(Flight.PULLED, Flight.JOINS, it.t)
	elif it.g == DOWN:
		yaw += 0.55 * (1.0 - smoothstep(0.0, 6.0, it.t))
	if it.g == DOWN and out.length() < 2.0:
		yaw = kite.get("yaw", yaw)
	kite.yaw = lerp_angle(kite.get("yaw", yaw), yaw, 1.0 - exp(-dt * 2.0))
	var sways := Basis(Vector3.UP, kite.yaw) * Basis(Vector3.BACK, 0.030 * sin(_clock * 0.9) * calm)
	kite.seat.transform = Transform3D(sways * Basis(Vector3.RIGHT, 0.03 * sin(_clock * 0.7 + 1.0) * calm), at)
	kite.node.transform = Transform3D(Basis(Vector3.UP, kite.yaw) * Basis(Vector3.BACK, 0.035 * sin(_clock * 0.9 + 0.5) * calm) * Basis(Vector3.RIGHT, -0.20 + 0.025 * sin(_clock * 1.3) * calm), at + Vector3(0, Models.HANGS + 0.15 + 0.05 * sin(_clock * 1.1) * calm, 0))
	var bows: MultiMesh = kite.bows.multimesh
	for i in BOWS * 2:
		var j := i % BOWS
		var from: Vector3 = kite.node.transform * (Models.TAILS[i / BOWS] as Vector3)
		var wave := 0.5 * _clock * TAU - j * 0.7 + (i / BOWS)
		var off: Vector3 = kite.node.basis * Vector3(0.14 * sin(wave) * j / 5.0, -0.02 * j, -0.24 * (j + 1)) * (calm if calm == 1.0 else 1.0)
		bows.set_instance_transform(i, Transform3D(kite.node.basis * Basis(Vector3.BACK, 0.6 * sin(j * 1.3 + _clock * 3.0 * calm)), from + off))


func _sit(person: PersonModel, who: String, size := -1.0) -> void:
	var place := _place(who)
	if not _kites.has(place[0]):
		return
	var seat: Transform3D = _root.global_transform * _kites[place[0]].seat.transform
	var s := person.scale.x if size < 0.0 else size
	person.action = "sit"
	person.global_transform = seat * Transform3D(Basis.from_scale(Vector3.ONE * s), Models.SEATS[place[2]])
	person._hand[0] = Models.HANDS[0]
	person._hand[1] = Models.HANDS[1]
	person._bend()
	person.rig.show_pose()
	_wear(who, seat, place[2])


## The kangaroo hops down the hill with the line, and lets go.
func _pulls(dt: float) -> void:
	var who := _whose_start()
	var on_hill := who != ""
	_rope.visible = on_hill and _roo != null and _of(who).t < Flight.PULLED or on_hill and _roo != null and _of(who).g == SWING
	if _roo == null:
		return
	_roo.visible = on_hill
	if not on_hill:
		return
	_saw[HELPERS[0]] = true
	var it := _of(who)
	var run: float = maxf(it.t - 0.8, 0.0) if it.g == FLY else 0.0
	var inward := -Flight.outward(Flight.angle(0.0))
	var far := ROO_FROM + 1.9 * minf(run, 6.5) + 0.20 * pow(minf(run, 6.5), 2.0)
	var flat := Vector3(Flight.HILL.x - 0.9, 0, Flight.HILL.y) + inward * far
	var hops := run > 0.0 and run < 6.5
	flat.y = Flight.ground(flat.x, flat.z) + (0.28 * absf(sin(run * 5.0)) if hops else 0.0)
	_roo.position = flat
	_roo.rotation.y = atan2(inward.x, inward.z)
	_roo.play("run" if hops else "rest")
	_roo.step(dt, 3.5 * dt if hops else 0.0)
	if _rope.visible:
		var a := flat + Vector3(0, 0.95, -0.1)
		var b := _swing_at(who) + inward * 0.2
		_rope.transform = Transform3D(Basis.looking_at(a - b, Vector3.UP, true) * Basis.from_scale(Vector3(1, 1, a.distance_to(b))), b)


## Whoever is at the start of it, for the kangaroo: the player first.
func _whose_start() -> String:
	for who: String in (["me"] if on else []) + _friends.keys():
		if _of(who).g == SWING or _of(who).g == FLY and _of(who).t < 11.0:
			return who
	return ""


## The eagle comes in, goes round beside them while they rise, and leaves them to it.
func _leads(dt: float) -> void:
	if _eagle == null:
		return
	var who := "me" if on and stage == FLY else ""
	if who == "" and not on:
		for each: String in _friends:
			if _friends[each].g == FLY:
				who = each
	var now: float = _of(who).t if who != "" else -1.0
	_eagle.visible = now > LEADS[0] and now < LEADS[1]
	if not _eagle.visible:
		return
	var comes := 1.0 - smoothstep(LEADS[0], LEADS[0] + 9.0, now)
	var goes := smoothstep(LEADS[1] - 14.0, LEADS[1], now)
	var ahead := Flight.angle(now) - 0.045
	var a := Flight.at(now)
	var flat := Vector3(a.x - Flight.MIDDLE.x, 0, a.z - Flight.MIDDLE.y).length()
	var at := Vector3(Flight.MIDDLE.x, 0, Flight.MIDDLE.y) + Flight.outward(ahead) * (flat - 6.5 - 30.0 * goes - 18.0 * comes)
	at.y = a.y - 2.2 + 0.5 * sin(now * 0.6) + 14.0 * comes + 12.0 * goes
	var along := Flight.outward(ahead + PI * 0.5)
	_saw[HELPERS[1]] = true
	_eagle.transform = Transform3D((Basis(Vector3.UP, atan2(along.x, along.z)) * Basis(Vector3.BACK, 0.18)).scaled(Vector3.ONE * 2.2), at)
	_eagle.play("fly")
	_eagle.step(dt, 7.0 * dt)
	if on and now > 20.0 and now < 24.0:
		game.person.look_at_point(_eagle.global_position, 0.4)


func _company(dt: float) -> void:
	if (_mate or _pal) and not _friends.is_empty():
		game.view.blink()
		_send_mate_home()
	var other: Vector3 = Models.SEATS[1]
	var seat: Transform3D = _root.global_transform * _kites.me.seat.transform if _kites.has("me") else Transform3D()
	if _pal:
		var at := _root.global_transform.affine_inverse() * (seat * Vector3(other.x, 0.14, 0))
		_pal.step(dt, _clock, at, _kites.me.yaw)
	if _mate == null or not _kites.has("me"):
		return
	_mate.action = "sit"
	_mate.global_transform = seat * Transform3D(Basis.from_scale(Vector3.ONE * _mate.scale.x), other)
	_mate.step(dt, false)
	_mate._hand[0] = Models.HANDS[0]
	_mate._hand[1] = Models.HANDS[1]
	_mate._bend()
	_mate.rig.show_pose()
	_wear("mate", seat, 1)
	var lines: Array = game.words.kite.with[_mate_id]
	if _said < lines.size() and stage == FLY and t > [34.0, 95.0][mini(_said, 1)]:
		say(lines[_said], 6.0, Folk.name_of(_mate_id, game.sim))
		_mate.talking = 2.5
		_mate.look_at_point(game.person.face(), 4.0)
		game.person.look_at_point(_mate.face(), 4.0)
		_said += 1


# --- The seeds --------------------------------------------------------------------------------------------------------


func _let_seeds() -> void:
	_drop_seeds()
	seeds = KiteSeeds.new(game.look, _which, _which % 2 == 1)
	_root.add_child(seeds)


func _drop_seeds() -> void:
	if is_instance_valid(seeds):
		seeds.queue_free()
	seeds = null
	for who: String in _hats:
		if is_instance_valid(_hats[who]):
			_hats[who].queue_free()
	_hats.clear()


func _step_seeds(dt: float) -> void:
	var place := _place("me")
	seeds.visible = stage == FLY
	if stage != FLY or not _kites.has(place[0]):
		return
	for n: int in seeds.step(dt, t, _kites[place[0]].seat.transform * BASKET, game.view.still):
		sound("cloth", 0.4, 1.3)
	for n: int in seeds.about(t):  # Whoever comes along does the second half.
		if seeds.holder(n) == "me" and (_mate or _pal) and t - seeds._held[n].t > SHAKES:
			_did("b", n, "mate")
	if t > KiteSeeds.FIRST + 4.0 and not kept().has("seeds"):
		kept().seeds = true
		game.sim.dirty = true
		say(words_of("seeds"), 6.0)


func _seed_at(at: Vector2) -> int:
	var best := -1
	var gap: float = game.REACH * 1.2
	for n: int in seeds.about(t):
		var there: Vector3 = _root.to_global(seeds.at(n, t))
		var off: float = INF if game.view.is_position_behind(there) else game.screen_gap(there, at)
		if off < gap:
			gap = off
			best = n
	return best


func _touch_seed(at: Vector2) -> void:
	if seeds == null or stage != FLY:
		return
	var n := _seed_at(at)
	if n < 0:
		return
	var what := "c" if not KiteSeeds.is_head(n) else "b" if seeds.is_held(n) else "h"
	if what == "b" and seeds.holder(n) == "me" and (_mate or _pal or _up().size() > 1):
		sound("cloth", 0.3)  # It takes somebody else.
		if _up().size() > 1:
			say(words_of("two"), 3.0)
		return
	if _did(what, n, "me"):
		game.buzz(0.3)
		share({what: n})


func _did(what: String, n: int, who: String) -> bool:
	var had := seeds.basket.size()
	if not seeds.do(what, n, who):
		return false
	match what:
		"h":
			sound("cloth", 0.5, 1.2)
			if who != "me":
				say(words_of("shake").format({"name": Sayings.capital(game.together.called(who))}), 4.0)
		"b":
			sound("flap", 0.4, 1.3)
			sound("chimes", 0.3)
		"c":
			sound("pick", 0.5, 1.0 + 0.05 * seeds.basket.size())
			if had < seeds.basket.size():
				_show_basket()
				if seeds.basket.size() % 4 == 3:
					_grow_on_a_hat(n)
				if seeds.is_full():
					say(words_of("full_basket_all" if _up().size() > 1 else "full_basket"), 5.0)
	return true


func _show_basket() -> void:
	for whose: String in _kites:
		var in_it: MultiMesh = _kites[whose].in_it
		in_it.visible_instance_count = seeds.basket.size() if seeds else 0
		for k in in_it.visible_instance_count:
			in_it.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.9), BASKET + Vector3(0.14 * cos(k * 2.4), 0.0 + 0.014 * k, 0.14 * sin(k * 2.4))))
			in_it.set_instance_color(k, KiteSeeds.colour(seeds.basket[k]))


## Now and then one misses the basket as well, and takes root on a hat until they are down.
func _grow_on_a_hat(n: int) -> void:
	var all := _up()
	if _mate:
		all.append("mate")
	var who: String = all[n / 5 % all.size()]
	if _hats.has(who):
		return
	_hats[who] = game.look.put_mesh(Models.hat_flower(), _root, Vector3.ZERO, false)


func _wear(who: String, seat: Transform3D, side: int) -> void:
	if _hats.has(who):
		_hats[who].global_transform = seat * Transform3D(Basis(Vector3.BACK, 0.12 * sin(_clock * 1.7)), Models.SEATS[side] + HAT)


## Everybody has all of it.
func _take_home() -> void:
	if seeds == null:
		return
	var many := {}
	for plant: String in seeds.basket:
		many[plant] = many.get(plant, 0) + 1
		game.sim.state.bag.seeds[plant] = int(game.sim.state.bag.seeds.get(plant, 0)) + 1
		game.sim.state.bag.seed_sources[plant] = PLACE
	_drop_seeds()
	if not many.is_empty():
		game.sim.dirty = true
		say(words_of("home").format({"seeds": Content.listed(many.keys().map(func(plant: String) -> String: return game.content.plants[plant].name.to_lower()))}), 6.0)


# --- Where the view is ------------------------------------------------------------------------------------------------


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_pressed = event.position
		_slid = 0.0
	elif event is InputEventScreenTouch and _slid <= game.TAP_SLIP:
		_touch_seed(event.position)
	elif event is InputEventScreenDrag:
		_slid = maxf(_slid, event.position.distance_to(_pressed))
		if _slid > game.TAP_SLIP:
			_look.x = wrapf(_look.x - event.relative.x * 0.0070, -PI, PI)
			_look.y = clampf(_look.y + event.relative.y * 0.005, -0.45, 0.8)


## From outside the circle, over their shoulders, towards home. It follows slowly and its horizon is always level.
func aims(dt: float) -> bool:
	if not is_instance_valid(_root) or not _kites.has(_place("me")[0]):
		return false
	var at := _swing_at("me")
	var all := _up()
	_two = move_toward(_two, float(stage != DOWN and all.size() > 2), dt * 0.25)
	if stage != DOWN and all.size() > 2:
		var first: bool = _place("me")[1] == 0
		_apart = (_swing_at(all[2 if first else 0]) - at) * (0.35 if first else 0.65)  # The first is nearer, and needs more room.
	var two := smoothstep(0.0, 1.0, _two)
	at += _apart * two
	var out := (at - Vector3(Flight.MIDDLE.x, at.y, Flight.MIDDLE.y)).normalized()
	if stage == DOWN:
		out = (_from - Vector3(Flight.MIDDLE.x, _from.y, Flight.MIDDLE.y)).normalized()
	var w := smoothstep(0.0, 1.0, _writes)
	var up := smoothstep(Flight.PULLED, Flight.JOINS, t) if stage == FLY else 1.0 - smoothstep(Flight.LANDS * 0.55, Flight.LANDS, t) if stage == DOWN else 0.0
	var over := lerpf(1.6, 4.2, up)
	var away := out.rotated(Vector3.UP, _look.x)
	var eye := at + away * (FROM + FARTHER * two) + Vector3(0, over + _look.y * 6.0, 0)
	var aim := at - away * 3.0 + Vector3(0, lerpf(1.15, 0.25, up) - LIFTS * w, 0)
	if stage in [SWING, FLY] and not _off:
		var start := Flight.at(-1.0) + (BESIDE * 0.5 if all.size() > 2 else Vector3.ZERO)
		eye = start + Vector3(4.0 + 1.5 * sin(_look.x), 0, 7.8) * (1.0 + 0.3 * two)
		eye.y = Flight.ground(eye.x, eye.z) + 2.6
		aim = start + (at - start) * 0.5 + Vector3(-0.2, 0.9 - LIFTS * w * 0.6, 0)
	if stage == DOWN and _landing:
		eye = Vector3(Flight.MIDDLE.x + 4.0, 7.2, Flight.MIDDLE.y + 7.5)
		aim = Vector3(Flight.MIDDLE.x, 2.6, Flight.MIDDLE.y)
	eye.y = maxf(eye.y, Flight.ground(eye.x, eye.z) + 1.5)
	if _cut and not game.view.is_leaving():
		_eye = eye
		_aim = aim
		_cut = false
	elif _slid > game.TAP_SLIP:
		_eye = _eye.lerp(eye, 1.0 - exp(-dt * 8.0))
		_aim = _aim.lerp(aim, 1.0 - exp(-dt * 8.0))
	else:
		_eye = _eye.lerp(eye, 1.0 - exp(-dt * 3.0))
		_aim = _aim.lerp(aim, 1.0 - exp(-dt * 3.0))
	game.view.put(dt, _root.global_transform * _eye, _root.global_transform * _aim, 62.0)
	return true


# --- With friends -----------------------------------------------------------------------------------------------------


func visit_began() -> void:
	for who: String in _friends.keys():
		left_by(who)


func _tell(more := {}) -> void:
	_again_in = AGAIN
	share({"g": stage, "l": snappedf(_lot, 0.001), "t": snappedf(t, 0.01), "a": _known(), "s": _which}.merged(more))


func joined(who: String) -> void:
	_friends[who] = {"g": AWAY, "l": 0.0, "t": 0.0, "a": 0, "s": 0, "from": Vector3.ZERO}
	if on:
		_tell()


func left_by(who: String) -> void:
	if not _friends.has(who):
		return
	_friends.erase(who)
	_drop_kite(who)
	if game.together.company.people.has(who):
		var guest: Company.Guest = game.together.company.people[who]
		guest.walker.strides = false
		if is_instance_valid(guest.person):
			guest.person.action = ""
			guest.person.basis = Basis(Vector3.UP, guest.person.rotation.y).scaled(Vector3.ONE * 0.95)


func heard(who: String, with: Dictionary) -> void:
	if not _friends.has(who):
		return
	for what: String in ["c", "h", "b"]:
		if with.has(what) and seeds and stage == FLY and _friends[who].g == FLY:
			_did(what, Friends.whole(with[what], -1), who)
	if not with.has("g"):
		return
	var f: Dictionary = _friends[who]
	var g := clampi(Friends.whole(with.g), AWAY, DOWN)
	var then := clampf(Friends.number(with.get("t")), 0.0, 1e6)
	f.l = clampf(Friends.number(with.get("l")), 0.0, 1000.0)
	if g == DOWN and f.g != DOWN:
		f.from = _swing_at(who) if f.g == FLY else Flight.at(60.0)
	f.s = clampi(Friends.whole(with.get("s", 0)), 0, 4000000)
	if g != f.g or absf(then - f.t) > 1.0:
		f.t = then
	else:
		f.t = lerpf(f.t, then, 0.3)
	f.g = g
	f.a = clampi(Friends.whole(with.get("a", 0)), 0, 3)
	if is_instance_valid(_root):
		_bring_animals()
	if with.get("all") is bool and with.all and on and stage == SWING and g == FLY:
		_which = f.s
		_set_off()


func beside(who: String, guest: Company.Guest, _dt: float) -> void:
	if not _friends.has(who) or _friends[who].g == AWAY or _part() == null:
		return
	_open()
	guest.walker.strides = false
	_sit(guest.person, who, 0.95)
