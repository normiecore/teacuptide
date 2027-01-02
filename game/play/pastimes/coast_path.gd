extends Pastime
## The walk along the coast path, from the signpost at the far end of Long Sand round to River Mouth (world/coast_path.gd,
## world/path_side.gd, core/coast_walk.gd). They walk by themselves, so that both hands are free to write to each other, look
## round or take a picture. Nothing in it can be missed: what there is to stop at waits, and can be stopped at next time too.
##
## Everybody on it walks as one group, in one place along the path. Whoever stops, stops all of them, and anybody can go on.
## Whoever comes late turns up beside the others. Between phones, once a second: {s: metres along, p: where they have
## stopped or "", o: seconds I have been at it, r: a lot, l: whether I have moved the log before, h: hands on the log}. The one who has been at it
## the longest is right about s and p. At once: {p, s} for stopping or going on, {set: true} for setting off and
## {rolled: true} for the log.

const PACE := 0.9  ## Metres a second,
const CATCHES_UP := 1.9  ## and for getting to where one belongs.
const SIGN := Vector3(23.35, 0, 0.35)  ## The signpost, in the space of Long Sand.
const LANES := [Vector2(-0.62, 0.0), Vector2(0.64, 0.0), Vector2(-0.45, -1.35), Vector2(0.75, -1.45)]  ## Aside, and along.
const AHEAD := 16.0  ## How much further the giant crab is, so that it is in sight.
const TELLS := 1.0
const SURE := 2.5  ## Seconds for which what was done here counts for more than what comes from the one who leads.
const GOES_ON := 22.0  ## After stopping for an animal, if nobody does anything.
const BEFORE_LOG := 1.15
const HELP_IN := 3.0  ## Alone, until somebody comes along the path.
const HELP_LATE := 20.0  ## The same while a friend could do it.
const ROLLS := 2.2
const AT := {"seat": PathSide.SEAT, "log": PathSide.LOG - BEFORE_LOG, "garden": PathSide.GARDEN, "top": PathSide.TOP}

var words: Dictionary = CoastWalk.data.words
var s := 0.0
var stop := "start"  ## Where they stand: start, seat, log, garden, top, end, or "a0" to "a2" for an animal. "" on the way.
var _root: Node3D
var _parts := {}
var _to_make: Array[Callable] = []
var _animals := []  ## {id, at, side, body}
var _bird: Animal  ## At the stone with rain in it.
var _lane := 0
var _lot := 0
var _been := 0.0  ## Seconds at it.
var _still := 0.0  ## Since anybody did anything.
var _mine_for := 0.0  ## How long what I did still counts.
var _again_in := 0.0
var _friends := {}  ## Id to {s, p, o, r, l, h, at: Transform3D}.
var _me := Transform3D.IDENTITY
var _seated := false
var _had_log := false  ## Whether I had moved it before this walk.
var _gone := 0.0  ## How far off the path the log is.
var _rolls := false
var _hands := false  ## Mine are on it.
var _wait_log := 0.0
var _helper: PersonModel
var _help_s := 0.0
var _helped := false
var _saw := []
var _pics := []
var _last_pic: Variant = null
var _with := {}  ## Who has come along, by the names I know them by.
var _seeds := false
var _added := false
var _look := Vector2.ZERO
var _look_for := 0.0
var _pressed := Vector2.INF
var _moved := 0.0
var _eye := Vector3.ZERO
var _aim := Vector3.ZERO
var _cut := true
var _writes := 0.0
var _sat_for := 0.0
var _ends := false


# --- The signpost -------------------------------------------------------------------------------------------------------


func _init(main: Node) -> void:
	super(main)
	talks = true


func _sand() -> Shore:
	if game.shore == null:
		return null
	for part: Shore in game.shore.parts():
		if part.place == CoastWalk.FROM:
			return part
	return null


func to_see() -> Vector3:
	return _sand().to_global(SIGN + Vector3(0.2, 1.2, 0)) if _sand() else Vector3.INF


func gap_ashore(at: Vector2) -> float:
	var post := to_see()
	return INF if not post.is_finite() or game.view.is_position_behind(post) else game.screen_gap(post, at)


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH * 1.2:
		return false
	go_to()
	return true


func can_go() -> String:
	return "" if game.together.away.on() or Outings.is_open(game.sim, id) else words.not_yet


func may_join() -> bool:
	return _sand() != null and can_go() == ""


func go_to() -> void:
	var sand := _sand()
	if sand == null:
		return
	if can_go() != "":
		game.sound.play("tap")
		game.hud.say(can_go(), 5.0)
		return
	game.sound.play("step")
	var to := sand.spot("coast")
	if not game.together.others().is_empty():
		to = game.together.company.free_near(to)
	game.walker.go([to] as Array[Vector2i], false, func() -> void:
		if may_begin(game.shore):
			start())


# --- Beginning and ending -------------------------------------------------------------------------------------------------


func began() -> void:
	s = 0.0
	stop = "start"
	_lot = randi() % 1000000
	_been = 0.0
	_still = 0.0
	_mine_for = 0.0
	_gone = 0.0
	_rolls = false
	_hands = false
	_wait_log = 0.0
	_helped = false
	_saw.clear()
	_pics.clear()
	_with.clear()
	_last_pic = game.postcards.kept.get("id")
	_seeds = false
	_added = false
	_ends = false
	_look = Vector2.ZERO
	_writes = 0.0
	_pressed = Vector2.INF
	_had_log = _knows_log()
	_open()
	var lead := _leader()
	if not lead.is_empty():  # They are on their way already, and I turn up beside them.
		s = lead.s
		stop = lead.p
	for who: String in _friends:
		_with[who] = game.together.called(who)
	_lane = _free_lane()
	_gone = float(_is_log_gone())
	PathSide.lay_log(_parts.log, _gone)
	game.walker.stop()
	game.walker._hop.clear()
	game.walker._seated = true  # Off the tiles until they are back on a beach.
	_me = _place(_lane)
	_seated = false
	game.person.visible = true
	_cut = true
	game.view.blink(CloseUp.HOLD, CloseUp.MELT)
	_tell()


func _open() -> void:
	if is_instance_valid(_root):
		return
	CoastPath.read(game.island)
	_root = Node3D.new()
	_root.name = "coast_path"
	game.add_child(_root)
	_parts.clear()
	_to_make = PathSide.pieces(game.look, _root, _parts)
	_to_make.pop_back().call()  # The log is asked about from the start.
	for i in 2:  # What they stand on, and what is beside it. The rest is made ahead of them, a piece a frame.
		_to_make.pop_front().call()
	_animals.clear()
	for one: Dictionary in CoastWalk.who_is_out(game.sim, game.light_now(), game.clock.now()):
		if Animal.exists(one.id):
			_to_make.append(_bring.bind(one))
	_to_make.append(_bring_bird)


func _bring(one: Dictionary) -> void:
	var body := Animal.make(game.look, one.id, one.kind)
	_root.add_child(body)
	var at := CoastPath.beside(one.at, one.side)
	var ahead := CoastPath.ahead(one.at)
	body.position = at
	body.rotation.y = atan2(-ahead.x, -ahead.z) + 0.7 * signf(one.side)
	body.play("rest")
	_animals.append(one.merged({"body": body}))


func _bring_bird() -> void:
	if not Animal.exists("honeyeater") or game.light_now() == "night":
		return
	_bird = Animal.make(game.look, "honeyeater", 0)
	_root.add_child(_bird)
	_bird.position = PathSide.garden() + Vector3(0, 0.49, 0) + CoastPath.ahead(PathSide.GARDEN) * 0.34
	_bird.play("rest")


func ended() -> void:
	_tell_gone()
	var person: PersonModel = game.person
	person.action = ""
	game.walker.strides = false
	person.basis = Basis(Vector3.UP, 0.0).scaled(Vector3.ONE * person.scale.x)
	for who: String in _friends:
		_let_go(who)
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_animals.clear()
	_to_make.clear()
	_parts.clear()
	_bird = null
	_helper = null
	game.view.blink()
	var sand := _sand()
	if sand:
		var foot := sand.spot("coast")
		game.walker.enter(foot if game.together.others().is_empty() else game.together.company.free_near(foot), game.shore.at, game.shore.can_walk)
	elif game.shore:
		game.walker.enter(game.walker.tile, game.shore.at, game.shore.can_walk)
	if not game.together.away.on():
		game.save()


func way_out() -> String:
	return words.out


func sees_far() -> bool:
	return true


## The giant crab walks along in the water, as far round as they are (main.gd, friends/away.gd).
func crab_at() -> Array:
	return Island.crab_pose(CoastWalk.FROM, CoastWalk.TO, clampf((s + AHEAD * smoothstep(0.0, 30.0, s)) / CoastPath.long(), 0.0, 1.0)) if s > 0.0 else []


# --- Where everybody is ---------------------------------------------------------------------------------------------------


## The one who is right about how far they are.
func _leader() -> Dictionary:
	var best := {}
	for f: Dictionary in _friends.values():
		if f.o > _been + 0.5 or f.o > _been - 0.5 and f.r < _lot:
			if best.is_empty() or f.o > best.o:
				best = f
	return best


func _free_lane() -> int:
	for i in LANES.size():
		if not _friends.values().any(func(f: Dictionary) -> bool: return f.lane == i):
			return i
	return 0


func _facing(at: Vector3, to: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(to.x - at.x, to.z - at.z)), at)


## Where somebody in that lane belongs just now.
func _place(lane: int) -> Transform3D:
	var by: Vector2 = LANES[lane % LANES.size()]
	match stop:
		"seat":
			return PathSide.seat(lane)
		"garden":
			var middle := PathSide.garden()
			var p := middle + CoastPath.across(PathSide.GARDEN) * 1.45 + CoastPath.ahead(PathSide.GARDEN) * ([-0.8, 0.8, -1.7, 1.7][lane % 4] as float)
			p.y = CoastPath.ground(p)
			return _facing(p, middle)
		"top":
			var p := CoastPath.at(PathSide.TOP + ([0.1, -2.2, 0.9, -3.0][lane % 4] as float), 0.45)
			return _facing(p, PathSide.heap())
	var on := maxf(s + by.y, 0.1)
	var at := CoastPath.at(on, by.x)
	var one := _animal_here()
	if not one.is_empty():  # Off the path and near, one beside the other.
		var its: Vector3 = (one.body as Node3D).position
		var near := its - CoastPath.across(one.at) * signf(one.side) * ([1.2, 0.7, 1.7, -0.3][lane % 4] as float) + CoastPath.ahead(one.at) * ([-0.5, 1.5, 0.9, 1.9][lane % 4] as float)
		near.y = CoastPath.ground(near)
		return _facing(near, its)
	return _facing(at, at + CoastPath.ahead(on))


func _animal_here() -> Dictionary:
	if stop.begins_with("a") and stop.length() == 2:
		for one: Dictionary in _animals:
			if one.at == _stop_at(stop):
				return one
	return {}


## How far along that is, or -1.
func _stop_at(what: String) -> float:
	if AT.has(what):
		return AT[what]
	if what.length() == 2 and what[0] == "a" and what[1].is_valid_int() and int(what[1]) < CoastWalk.data.animals.size():
		return CoastWalk.data.animals[int(what[1])].at
	return 0.0 if what == "start" else CoastPath.long() if what == "end" else -1.0


## They walk there, and stand or sit when they have come. Returns [where now, whether they are walking, whether they sit].
func _go(now: Transform3D, lane: int, dt: float) -> Array:
	var to := _place(lane)
	var flat := Vector3(to.origin.x - now.origin.x, 0, to.origin.z - now.origin.z)
	var left := flat.length()
	var far := minf(left, CATCHES_UP * dt) if left > 0.5 or stop != "" else minf(left, maxf(PACE * 1.25 * dt, left * 4.0 * dt))
	if left > 9.0:  # They have only just come, or fell far behind.
		return [to, false, stop == "seat"]
	if stop == "seat" and left < 0.06:
		return [Transform3D(now.basis.slerp(to.basis, 1.0 - exp(-dt * 9.0)).orthonormalized(), now.origin.lerp(to.origin, 1.0 - exp(-dt * 9.0))), false, true]
	var p := now.origin + (flat / left * far if left > 0.0001 else Vector3.ZERO)
	var walks := left > 0.03
	p.y = lerpf(now.origin.y, _floor(p, to), 1.0 - exp(-dt * 12.0))
	var turn := to.basis if left < 0.25 or stop == "" else Basis(Vector3.UP, atan2(flat.x, flat.z))
	return [Transform3D(now.basis.slerp(turn, 1.0 - exp(-dt * 7.0)).orthonormalized(), p), walks, false]


func _floor(p: Vector3, to: Transform3D) -> float:
	return maxf(CoastPath.ground(p), to.origin.y) if stop in ["", "start", "log", "top", "end"] else CoastPath.ground(p) + 0.03


# --- Every frame ------------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not on or not is_instance_valid(_root):
		return
	if not _to_make.is_empty():
		_to_make.pop_front().call()
	_been += dt
	_still += dt
	_mine_for -= dt
	if game.hud.keyboard.call() > 40.0:
		_still = 0.0
	_follow(dt)
	if stop == "":
		_walk(dt)
	elif stop.begins_with("a") and _still > GOES_ON:
		_go_on()
	_step_log(dt)
	_step_animals(dt)
	var now := _go(_me, _lane, dt)
	_me = now[0]
	_show(game.person, _me, now[2])
	game.walker.strides = now[1]
	_note_pictures()
	_again_in -= dt
	if _again_in <= 0.0:
		_tell()


func _show(person: PersonModel, at: Transform3D, sits: bool) -> void:
	var size := person.scale.x
	person.global_transform = Transform3D(at.basis.scaled(Vector3.ONE * size), at.origin + (Vector3(0, -0.24, 0) if sits else Vector3.ZERO))
	if sits:
		person.action = "sit"
	elif person.action == "sit":
		person.action = ""


func _walk(dt: float) -> void:
	var was := s
	s += PACE * dt
	if was < AT.log and s >= AT.log and not _is_log_gone():
		s = AT.log
		_stop_here("log")
		say(words.log, 5.0)
	elif s >= CoastPath.long() - 1.0:
		s = CoastPath.long() - 1.0
		_stop_here("end")


## Nobody is pulled about for a step or two. Only who is well behind or ahead is set right.
func _follow(dt: float) -> void:
	var lead := _leader()
	if lead.is_empty() or _mine_for > 0.0:
		return
	if lead.p != stop:
		_take(lead.p, lead.s)
	elif stop == "":
		lead.s += PACE * dt
		var off: float = lead.s - s
		s = lead.s if absf(off) > 6.0 else s + clampf(off, -PACE * 0.5 * dt, PACE * 0.6 * dt)


func _take(what: String, at: float) -> void:
	_still = 0.0
	if what != "log":
		_hands = false
	stop = what
	s = at if what == "" else _stop_at(what)
	if what == "end":
		_arrive()


func _stop_here(what: String) -> void:
	_mine_for = SURE
	_take(what, s)
	share({"p": what, "s": s})


func _go_on() -> void:
	if stop == "" or stop == "end" or stop == "log" and not _is_log_gone():
		return
	_mine_for = SURE
	_take("", maxf(s, 0.0))
	share({"p": "", "s": s})


func _set_off() -> void:
	if stop != "start":
		return
	if CoastWalk.walks(game.sim).is_empty():
		say(words.begins, 6.0)
	_go_on()


## Of those who have said that they're coming, somebody isn't here yet.
func _awaited() -> Array:
	return game.together.outing.still_coming(id)


# --- What comes next ----------------------------------------------------------------------------------------------------------


func sits() -> bool:
	return stop == "seat"


func next_step() -> Dictionary:
	match stop:
		"start":
			var awaited := _awaited()
			if not awaited.is_empty():
				return {"say": words.waits.format({"name": game.together.called(awaited[0])})}
			return {"say": words.set_off, "do": _set_off}
		"":
			return _near()
		"log":
			if _rolls:
				return {}
			return {"say": words.on, "do": _go_on} if _is_log_gone() else {} if _hands else {"say": words.push, "do": _push}
		"end":
			return {}
		"garden":
			if not _seeds:
				return {"say": words.seeds, "do": _take_seeds}
	return {"say": words.on, "do": _go_on}


func also() -> Dictionary:
	match stop:
		"start":
			return {"say": words.set_off, "do": _set_off} if not _awaited().is_empty() else {}
		"garden":
			return {"say": words.on, "do": _go_on} if not _seeds else {}
	return {}


## What they are just coming to.
func _near() -> Dictionary:
	for what: String in ["seat", "garden", "top"]:
		if s > AT[what] - 6.0 and s < AT[what] + 1.5 and not (what == "top" and _added):
			return {"say": words[what], "do": _stop_here.bind(what) if what != "top" else _add_shell}
	return {}


func _add_shell() -> void:
	if stop != "top":
		_stop_here("top")
	_added = true
	sound("place_clay", 0.5, 1.4)
	game.buzz(0.12)
	var n := CoastWalk.walks(game.sim).size()
	say(words.added[n % words.added.size()], 5.0)


func _take_seeds() -> void:
	_seeds = true
	if CoastWalk.take_seeds(game.sim):
		game.sound.play("found")
		say(words.got_seeds, 6.0)
	else:
		say(words.no_seeds, 5.0)


# --- The log ------------------------------------------------------------------------------------------------------------------


## Kept with my own home, also on a walk at a friend's.
func _knows_log() -> bool:
	return CoastWalk.is_log_gone(game.sim)


## It lies there again for as long as anybody here has never moved it.
func _is_log_gone() -> bool:
	return _gone >= 1.0 or _had_log and _friends.values().all(func(f: Dictionary) -> bool: return f.l)


func _push() -> void:
	if stop != "log" or _hands or _rolls:
		return
	_hands = true
	_still = 0.0
	sound("creak", 0.4, 0.8)
	game.buzz(0.15)
	_tell()


func _pushing() -> int:
	return int(_hands) + _friends.values().filter(func(f: Dictionary) -> bool: return f.h).size()


func _step_log(dt: float) -> void:
	if _rolls:
		_gone = minf(_gone + dt / ROLLS, 1.0)
		PathSide.lay_log(_parts.log, _gone)
		if _gone >= 1.0:
			_rolls = false
			_hands = false
			game.person.action = ""
			CoastWalk.kept(game.sim).log = true
			game.sim.dirty = true
			game.buzz(0.3)
			sound("place", 0.8, 0.6)
			say(words.rolled, 5.0)
	elif stop == "log" and not _is_log_gone():
		if _pushing() >= 2:
			_roll()
			share({"rolled": true})
		elif _pushing() == 1:
			_wait_log += dt
			if _helper == null and _wait_log > (HELP_IN if _friends.is_empty() else HELP_LATE):
				_bring_help()
	else:
		var gone := float(_is_log_gone())
		if gone != _gone and stop != "log" and absf(s - PathSide.LOG) > 12.0:
			_gone = gone
			PathSide.lay_log(_parts.log, _gone)
	if _hands or _rolls:
		game.person.action = "tie" if stop == "log" else ""
	_step_help(dt)


func _roll() -> void:
	if _rolls or _gone >= 1.0:
		return
	_rolls = true
	_still = 0.0
	sound("creak", 0.8, 0.6)
	game.buzz(0.3)


## Somebody on their round comes along behind, puts their hands to it, and goes on ahead.
func _bring_help() -> void:
	_helper = FolkModels.make(game.look, "postie")
	_root.add_child(_helper)
	_help_s = AT.log - 8.5
	_helped = false
	_helper.position = CoastPath.at(_help_s, 1.5)


func _step_help(dt: float) -> void:
	if not is_instance_valid(_helper):
		return
	var walks := true
	if _gone < 1.0:
		var was := _help_s
		_help_s = minf(_help_s + 1.5 * dt, AT.log + 0.1)
		walks = _help_s < AT.log + 0.1
		if not walks and was < _help_s:
			say(words.help, 5.0, Folk.name_of("postie", game.here_sim()))
		if not walks and not _rolls:
			_wait_log += dt
			if _wait_log > HELP_IN + 9.0 or _pushing() == 0:
				_roll()
				share({"rolled": true})
		_helper.action = "" if walks else "tie"
	else:
		if not _helped:
			_helped = true
			_helper.action = ""
			say(words.helped, 5.0, Folk.name_of("postie", game.here_sim()))
		_help_s += 1.6 * dt
		if _help_s > s + 30.0 or _help_s > CoastPath.long() - 1.0:
			_helper.queue_free()
			_helper = null
			return
	var at := CoastPath.at(_help_s, 1.5)
	var ahead := CoastPath.ahead(_help_s)
	_helper.position = at
	_helper.rotation.y = atan2(ahead.x, ahead.z)
	_helper.step(dt, walks)


# --- Animals --------------------------------------------------------------------------------------------------------------------


func _step_animals(dt: float) -> void:
	for one: Dictionary in _animals:
		var body: Animal = one.body
		body.visible = absf(one.at - s) < 45.0
		if not body.visible:
			continue
		body.near = body.global_transform.affine_inverse() * game.person.global_position
		body.step(dt)
	if _bird:
		_bird.visible = absf(PathSide.GARDEN - s) < 30.0
		if _bird.visible:
			_bird.step(dt)


func _meet(one: Dictionary) -> void:
	var what := "a%d" % CoastWalk.data.animals.find_custom(func(a: Dictionary) -> bool: return a.at == one.at)
	if stop != what:
		_stop_here(what)
	_still = 0.0
	if one.id not in _saw:
		_saw.append(one.id)
	(one.body as Animal).play("habit")
	game.wildlife.tell(one.id, one.kind)


# --- The end --------------------------------------------------------------------------------------------------------------------


func _arrive() -> void:
	if _ends:
		return
	_ends = true
	var now: float = game.clock.now()
	CoastWalk.walked(game.sim, now, _with.values(), _saw.duplicate(), _pics.duplicate())
	Outings.did(game.sim, id, now, _friends.keys())
	game.sound.shimmer(1.6)
	var crab: String = game.here_sim().state.crab.name
	crab = Sayings.capital(crab if crab != "" else "the giant crab")
	var comes: bool = not game.together.away.on() or _friends.has(game.together.party.host if game.together.party else "")
	say((words.end if comes else words.end_alone).format({"crab": crab}), 5.0)
	await pause(2.6)
	if not on or stop != "end":
		return
	leave()
	if not game.together.away.on():
		await game.ashore.go_through("coast")
	if CoastWalk.walks(game.sim).size() == 1:
		say(words.page, 7.0)


func _note_pictures() -> void:
	var last: Variant = game.postcards.kept.get("id")
	if last != _last_pic:
		_last_pic = last
		if last != null:
			_pics.append(last)


# --- The view --------------------------------------------------------------------------------------------------------------------


## Behind them and a little inland, so that the sea is beside the path. Writing, it comes round to where both faces are in
## sight over the keyboard. At a place to stop it looks at what is there.
func aims(dt: float) -> bool:
	if not is_instance_valid(_root):
		return false
	_writes = move_toward(_writes, float(game.hud.keyboard.call() > 40.0), dt * 0.8)
	_look_for -= dt
	if _look_for < 0.0 and stop == "":  # It comes back by itself, slowly.
		_look = _look.lerp(Vector2.ZERO, 1.0 - exp(-dt * 0.7))
	var w := smoothstep(0.0, 1.0, _writes)
	var here := (_me.origin + _middle_of_friends()) * 0.5 if stop == "" or stop in ["start", "log", "end"] else _me.origin
	var ahead := CoastPath.ahead(s)
	var sea := CoastPath.across(s)
	var wide := lerpf(58.0, 78.0, w)
	var to := here + ahead * lerpf(3.4, 2.4, w) + sea * lerpf(0.6, 0.3, w) + Vector3(0, lerpf(1.0, -1.0, w), 0)
	var eye := here - ahead * lerpf(5.6, 4.6, w) - sea * lerpf(1.9, 1.5, w) + Vector3(0, lerpf(3.0, 2.7, w), 0)
	var quick := 2.2
	_sat_for = _sat_for + dt if stop == "seat" else 0.0
	match stop:
		"seat":
			sea = CoastPath.across(PathSide.SEAT)
			var sits := PathSide.seat(_lane).origin if _friends.is_empty() else PathSide.seat(0).origin.lerp(PathSide.seat(1).origin, 0.5)
			var k := 1.0 if game.view.still else smoothstep(2.0, 16.0, _sat_for)  # Slowly further back and up, until the bay is most of the picture.
			to = sits + sea * lerpf(5.0, 8.0, k) + CoastPath.ahead(PathSide.SEAT) * lerpf(0.9, 1.6, k) + Vector3(0, lerpf(0.3, 0.2, k), 0)
			eye = sits - sea * lerpf(4.2, 6.0, k) - CoastPath.ahead(PathSide.SEAT) * lerpf(1.2, 1.6, k) + Vector3(0, lerpf(1.9, 3.2, k), 0)
		"garden":
			sea = CoastPath.across(PathSide.GARDEN)
			to = PathSide.garden() + Vector3(0, 0.4, 0)
			eye = to + sea * 6.4 - CoastPath.ahead(PathSide.GARDEN) * 0.3 + Vector3(0, 2.6, 0)
		"top":
			to = PathSide.heap() + Vector3(0, 0.7, 0)
			eye = CoastPath.at(PathSide.TOP) - CoastPath.ahead(PathSide.TOP) * 3.4 - CoastPath.across(PathSide.TOP) * 3.6 + Vector3(0, 2.5, 0)
		"start":  # From the side of the sea, past the signpost.
			to = here + ahead * 1.6 - sea * 0.5 + Vector3(0, 0.9, 0)
			eye = here - ahead * 4.4 + sea * 1.7 + Vector3(0, 2.2, 0)
		"end":
			to += ahead * 2.0
	var one := _animal_here()
	if not one.is_empty():
		var its: Vector3 = (one.body as Node3D).position + Vector3(0, 0.3, 0)
		var off := CoastPath.across(one.at) * -signf(one.side)  # From along the path, with them on one side and it on the other.
		to = its + ahead * 0.1 + Vector3(0, 0.05, 0)
		to += off * 0.55 + Vector3(0, 0.25, 0)
		eye = its + off * 0.95 - ahead * 4.3 + Vector3(0, 1.5, 0)
		wide = 46.0
	eye = to + _round(eye - to)
	eye.y = maxf(eye.y, CoastPath.ground(eye) + 0.5)
	if _cut and not game.view.is_leaving():
		_cut = false
		_eye = eye
		_aim = to
	elif _cut:
		_eye = eye
		_aim = to
	else:
		_eye = _eye.lerp(eye, 1.0 - exp(-dt * quick))
		_aim = _aim.lerp(to, 1.0 - exp(-dt * quick))
	_eye.y = maxf(_eye.y, CoastPath.ground(_eye) + 0.45)
	game.view.put(dt, _eye, _aim, wide)
	return true


func _middle_of_friends() -> Vector3:
	var by: Vector2 = LANES[_lane]
	var other := CoastPath.at(maxf(s, 0.1), -by.x) if not _friends.is_empty() else _me.origin
	return other


func _round(v: Vector3) -> Vector3:
	var level := Vector2(v.x, v.z).length()
	var pitch := clampf(atan2(v.y, level) + _look.y, minf(0.02, atan2(v.y, level)), 1.25)
	return Basis(Vector3.UP, _look.x) * Vector3(v.x, 0, v.z).normalized() * v.length() * cos(pitch) + Vector3(0, v.length() * sin(pitch), 0)


# --- Touches ----------------------------------------------------------------------------------------------------------------------


func touched(event: InputEvent) -> void:
	_still = 0.0
	if event is InputEventScreenDrag:
		_moved += event.relative.length()
		if _moved > game.TAP_SLIP:
			_look.x = wrapf(_look.x - event.relative.x * 0.0070, -PI, PI)
			_look.y = clampf(_look.y + event.relative.y * 0.0050, -0.8, 1.0)
			_look_for = 6.0
		return
	if event.pressed:
		_pressed = event.position
		_moved = 0.0
		return
	var was := _pressed
	_pressed = Vector2.INF
	if not event.canceled and was.is_finite() and _moved <= game.TAP_SLIP:
		_tap_at(event.position)


func _tap_at(at: Vector2) -> void:
	if stop in ["start", "end"]:
		return
	var near := []
	for one: Dictionary in _animals:
		if absf(one.at - s) < 14.0:
			near.append([(one.body as Node3D).position + Vector3(0, 0.25, 0), _meet.bind(one)])
	for what: String in ["seat", "garden", "top"]:
		if absf(AT[what] - s) < 12.0 and stop != what:
			var p: Vector3 = PathSide.seat(0).origin if what == "seat" else PathSide.garden() if what == "garden" else PathSide.heap()
			near.append([p + Vector3(0, 0.4, 0), _stop_here.bind(what)])
	if stop == "log":
		near.append([CoastPath.at(PathSide.LOG) + Vector3(0, 0.5, 0), _push if not _is_log_gone() else _go_on])
	var best := Callable()
	var least: float = game.REACH * 1.3
	for one: Array in near:
		var gap: float = game.screen_gap(one[0], at)
		if gap < least and not game.view.is_position_behind(one[0]):
			least = gap
			best = one[1]
	if best.is_valid():
		best.call()


# --- Friends ------------------------------------------------------------------------------------------------------------------------


func visit_began() -> void:
	for who: String in _friends.keys():
		left_by(who)


func _tell() -> void:
	_again_in = TELLS
	if on and not game.together.others().is_empty():
		share({"s": snappedf(s, 0.01), "p": stop, "o": snappedf(_been, 0.1), "r": _lot, "n": _lane, "l": _had_log, "h": _hands})


func _tell_gone() -> void:
	_hands = false


func joined(who: String) -> void:
	_friends[who] = {"s": 0.0, "p": "start", "o": -1.0, "r": 0, "l": true, "h": false, "lane": _next_lane(), "at": Transform3D.IDENTITY, "here": false}
	if on:
		_with[who] = game.together.called(who)
		_tell()


func _next_lane() -> int:
	for i in LANES.size():
		if (not on or i != _lane) and not _friends.values().any(func(f: Dictionary) -> bool: return f.lane == i):
			return i
	return LANES.size() - 1


func left_by(who: String) -> void:
	if _friends.has(who):
		_let_go(who)
		_friends.erase(who)


func _let_go(who: String) -> void:
	_friends[who].here = false
	if game.together.company.people.has(who):
		var guest: Company.Guest = game.together.company.people[who]
		guest.walker.strides = false
		guest.person.action = ""
		guest.person.basis = Basis(Vector3.UP, guest.person.rotation.y).scaled(Vector3.ONE * guest.person.scale.x)
		game.together.company._appear(guest)


## Anything may come from another phone.
func heard(who: String, with: Dictionary) -> void:
	if not _friends.has(who):
		return
	var f: Dictionary = _friends[who]
	if Friends.yes(with.get("rolled")):
		if on and stop == "log":
			_roll()
		return
	var what: String = with.p if with.get("p") is String and (with.p == "" or _stop_at(with.p) >= 0.0) else ""
	var at := clampf(Friends.number(with.get("s")), 0.0, CoastPath.long())
	if with.has("o"):
		f.o = clampf(Friends.number(with.o), 0.0, 86400.0)
		f.r = Friends.whole(with.get("r"))
		f.lane = clampi(Friends.whole(with.get("n")), 0, LANES.size() - 1)
		f.l = Friends.yes(with.get("l"))
		var hands := Friends.yes(with.get("h"))
		if hands and not f.h and on and stop == "log" and not _hands:
			say(words.push_friend.format({"name": game.together.called(who)}), 4.0)
		f.h = hands
		if on and f.lane == _lane and (f.r < _lot or f.r == _lot and who < "me"):  # Two came at the same moment.
			_lane = _next_lane()
			_tell()
	elif on and stop != "end":  # They stopped, or went on.
		_mine_for = 0.0
		_take(what, at)
	f.p = what
	f.s = at


## They are seen on the path by whoever is on it too. From the beach they have gone round the corner.
func beside(who: String, guest: Company.Guest, dt: float) -> void:
	if not _friends.has(who):
		return
	var f: Dictionary = _friends[who]
	var person: PersonModel = guest.person
	person.visible = on
	if not on or not is_instance_valid(_root):
		return
	if not f.here:
		f.here = true
		f.at = _place(f.lane)
	var now := _go(f.at, f.lane, dt)
	f.at = now[0]
	guest.walker.strides = now[1]
	_show(person, f.at, now[2])
	if f.h or _rolls and stop == "log":
		person.action = "tie"
	elif person.action == "tie":
		person.action = ""
