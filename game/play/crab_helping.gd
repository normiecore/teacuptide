class_name CrabHelping
extends RefCounted
## The small crabs who help, as it is seen: one comes with a watering can and waits to be asked, one waters by itself, one
## looks on and learns, one brings something home, and one helps at the saw. Who does what and how well is in core/crab_help.gd. play/crabs.gd
## holds this and has the rest of what they do.
##
## Nobody is sent. One that is patted at it, picked up or wanted elsewhere just stops, and nothing is lost by that.

const OFFERS := 32.0  ## Seconds it stands there with its can before it goes off again,
const ASKS_AGAIN := 240.0  ## and until one offers again.
const HOLDS_UP := 16.0  ## Seconds it holds up what it brought before it puts it in the satchel itself.
const SETTLED := 5.0  ## Seconds at home before any of them starts.
const RESTS := 9.0  ## Seconds between one job and the next.
const POURS := 2.4
const SAWS := 7.0
const LONGEST := 25.0  ## Seconds it tries to get to one plant.
const SEES_FOR := 12.0
const FAR := 3.2  ## Tiles from the player at which one with something for them comes after them.


## One of them at its job.
class Work:
	var p: SmallCrabs.Pal
	var job := "water"
	var part := ""  ## What it is in the middle of: a function here is called after it, see step().
	var t := 0.0  ## Seconds into that.
	var plants := []  ## Numbers of those still to do.
	var done := 0
	var to := SmallCrabs.NOWHERE
	var praised := false
	var spills := false
	var tries := 7  ## How often it goes back to one it couldn't get to.
	var follows := 2  ## How often it still comes after the player.
	var brings := {}  ## {what, n}
	var after: Work  ## Whom it watches.


var crabs: CrabPlay
var works: Array[Work] = []
var game: Node:
	get: return crabs.game
var group: SmallCrabs:
	get: return crabs.at_home
var _settled := 0.0
var _rest := 0.0
var _asked := -INF  ## When one last offered, in the seconds of this session.
var _looked := {}  ## By uid, when each last looked on.
var _tick := 0.0
var _to_see := SmallCrabs.NOWHERE  ## Where the player has just watered something,
var _see_for := 0.0  ## and for how many seconds more it is worth a look.


func _init(of: CrabPlay) -> void:
	crabs = of


## Whether anybody is about whom they could help. While friends are over the crabs are with them: they greet, play and nap
## beside whoever sits.
func _is_home() -> bool:
	return game.mode == game.Mode.HOME and game.shore == null and not game.rooms.on() and not crabs._scene and not game.crab_is_moving() \
			and is_instance_valid(group) and not game.together.away.on() and not game.together.in_company()


func step(dt: float) -> void:
	if not _is_home():
		if not works.is_empty():
			stop()
		_settled = 0.0
		return
	_settled += dt
	_rest -= dt
	for w: Work in works.duplicate():
		if w.p not in group.pals or w.p.held:
			leave(w.p)
			continue
		w.t += dt
		w.p.wait = maxf(w.p.wait, 1.0)  # Nobody wanders off by itself.
		call("_" + w.part, w)
	_tick -= dt
	if _tick > 0.0:
		return
	_tick = 1.0
	if _see_for > 0.0:
		_see_for -= 1.0
		_go_and_see()
	if works.is_empty() and _rest <= 0.0 and _settled > SETTLED:
		_begin()


func _begin() -> void:
	var now: float = game.clock.now()
	var able := _free()
	if able.is_empty():
		return
	if CrabHelp.is_due(game.sim, "water", now) and not CrabHelp.is_taken(game.sim) and _begin_watering(able):
		return
	if CrabHelp.is_due(game.sim, "saw", now) and _begin_sawing(able):
		return
	if CrabHelp.is_due(game.sim, "bring", now) and _is_free_to_look():
		_begin_bringing(able)


## The player isn't in the middle of something that this would talk over.
func _is_free_to_look() -> bool:
	return not game.close.is_on() and not game.hud.is_open() and not game.hud.cloth.open and not game.build.on and not game.hands.busy() and not game.walker.is_walking() and not game.travel.seated


## Those with nothing better to do. One that is having a nap goes on with it.
func _free() -> Array:
	return group.pals.filter(func(p: SmallCrabs.Pal) -> bool:
		return not p.c.has("by") and not p.held and not p.stay and p.scene == "" and not p.posing and p.rides == null and p.perch.is_empty() and p.hop.is_empty() \
				and not p.sent.is_valid() and p.pose not in ["nap", "heap", "hide"] and p.node.visible and not _is_at_work(p))


func _is_at_work(p: SmallCrabs.Pal) -> bool:
	return works.any(func(w: Work) -> bool: return w.p == p)


## Whoever is best at it, as a rule, and now and then one that still has to learn.
func _choose(from: Array, job: String) -> SmallCrabs.Pal:
	if from.is_empty():
		return null
	if randf() < 0.35:
		return from.pick_random()
	return from.reduce(func(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> SmallCrabs.Pal: return b if CrabHelp.times(b.c, job) > CrabHelp.times(a.c, job) else a)


func _add(p: SmallCrabs.Pal, job: String, part: String) -> Work:
	if group.games:
		group.games.leave(p)
	var w := Work.new()
	w.p = p
	w.job = job
	w.part = part
	works.append(w)
	p.at_work = true
	return w


## Whoever is done can be asked for something else again.
func _is_done(w: Work) -> void:
	works.erase(w)
	w.p.at_work = false


func _go_on(w: Work, part: String) -> void:
	w.part = part
	w.t = 0.0


static func _is_there(p: SmallCrabs.Pal) -> bool:
	return p.path.is_empty() and p.hop.is_empty()


## Somebody has been picked up, or is wanted for something else.
func leave(p: SmallCrabs.Pal) -> void:
	for w: Work in works.duplicate():
		if w.p == p:
			_is_done(w)
			for other: Work in works.duplicate():
				if other.after == w:
					_is_done(other)
			if is_instance_valid(p.node) and not p.held:
				p.path.clear()
				p.next = {}
				group.set_pose(p, "", 2.0)
	if works.is_empty():
		_rest = RESTS


func stop() -> void:
	for w: Work in works.duplicate():
		leave(w.p)


# --- What the player does -----------------------------------------------------------------------------------------


## A touch was for one of them that is at something. Whoever offers is told yes, whoever holds something up gives it, and
## whoever waters is praised.
func touch(p: SmallCrabs.Pal) -> bool:
	for w: Work in works:
		if w.p != p or w.after != null:
			continue
		var first := not w.praised
		w.praised = true
		crabs.rules.be_kind(p.c, game.clock.now())
		p.joy = maxf(p.joy, 0.9)
		p.squash = 1.0
		game.buzz(0.2)
		game.sound.effect("chirp", 0.95 + 0.4 * fposmod(hash(p.c.kind) * 0.618, 1.0), 0.8)
		if w.part == "offers":
			w.praised = false
			_starts(w)
		elif w.part == "by_the_saw":
			w.praised = false
			_go_on(w, "starts_to_saw")
		elif w.part == "holds_up":
			_gives(w)
		elif first:
			group.look_at_person(p, 1.5)
		return true
	return false


## Whether a touch landed on one that stands there for the player, before anything beside it is meant.
func tap(at: Vector2, gap_to_thing: float) -> bool:
	for w: Work in works:
		if w.part in ["offers", "holds_up", "by_the_saw"] and is_instance_valid(w.p.node):
			var gap: float = game.screen_gap(w.p.middle(), at)
			if gap < 34.0 and gap < gap_to_thing + 8.0 and not game.hands.hides(w.p.middle()):
				return touch(w.p)
	return false


## The player has watered something. Whoever learns by looking on comes to look, once it is free and finds a way.
func saw(tile: Vector2i) -> void:
	_to_see = tile
	_see_for = SEES_FOR


func _go_and_see() -> void:
	for p: SmallCrabs.Pal in _free():
		if CrabHelp.looks_on(game.sim, p.c) != "you" or game.time() - _looked.get(int(p.c.uid), -INF) < 60.0:
			continue
		if group.games:
			group.games.leave(p)
		if group.go(p, group._way_beside(p, _to_see), {"face": group._middle.call(_to_see), "pose": "peer", "for": 6.0}):
			_looked[int(p.c.uid)] = game.time()
			_see_for = 0.0
			CrabHelp.looked_on(game.sim, p.c)
			return


# --- Watering -----------------------------------------------------------------------------------------------------


func _thirsty(from: Vector2i, n: int, but := {}) -> Array:
	var shut := but.duplicate()
	for plant: Dictionary in game.sim.state.home.plants:
		if game.chores.has(int(plant.uid)) or game.chores.is_tending(int(plant.uid)):
			shut[int(plant.uid)] = true
	return CrabHelp.thirsty(game.sim, from, n, shut)


func _begin_watering(able: Array) -> bool:
	var could := able.filter(func(p: SmallCrabs.Pal) -> bool: return CrabHelp.would(game.sim, p.c, "water") and CrabHelp.dares(game.sim, p.c))
	var p := _choose(could, "water")
	if p == null or _thirsty(p.tile, 1).is_empty():
		return false
	if CrabHelp.level(p.c, "water") == 0:
		if game.time() - _asked < ASKS_AGAIN or not _is_free_to_look():
			return false
		var one := _add(p, "water", "offers")
		if not _comes(p, "can", OFFERS):
			_is_done(one)
			return false
		_asked = game.time()
		_tell_once("offers", p)
		return true
	_starts(_add(p, "water", "walks"))
	return true


## Beside the player, holding something out to them. False if it finds no way there just now.
func _comes(p: SmallCrabs.Pal, what: String, seconds: float) -> bool:
	var how := {"face": game.person.position, "pose": "offer", "for": seconds + 10.0, "prop": what}
	var at := _in_sight(p)
	if (at == SmallCrabs.NOWHERE or not group.go(p, at, how)) and not group.go(p, group._way_beside(p, game.walker.tile), how):
		return false
	group.look_at_person(p, seconds)
	return true


## The tile beside the player that is most in view, on the side the picture is seen from, so that what it holds isn't behind them.
func _in_sight(p: SmallCrabs.Pal) -> Vector2i:
	var tile: Vector2i = game.walker.tile
	var here: Vector3 = group._middle.call(tile)
	var eye: Vector3 = group.to_local(game.view.global_position) - here
	var toward := Vector2(eye.x, eye.z).normalized()
	var best := SmallCrabs.NOWHERE
	var most := -0.1
	for d: Vector2i in SmallCrabs.BESIDE + SmallCrabs.CORNERS:
		var to := tile + d
		var side := Vector2(d).normalized()
		var good := toward.dot(side) + 0.8 * absf(toward.cross(side))  # In front and to one side.
		if good > most and group.is_free(to, p) and group._can_cross(tile, d) and absf((group._middle.call(to) as Vector3).y - here.y) < 0.3:
			most = good
			best = to
	return best


## It waits for a touch, and comes after somebody who has walked on, but not for ever.
func _waits(w: Work, what: String, seconds: float) -> void:
	if _is_there(w.p) and w.p.pose != "offer" and w.tries > 0 and w.t > 1.0:  # Something stopped it on the way.
		w.tries -= 1
		w.t = 0.0
		_comes(w.p, what, seconds)
	elif _is_there(w.p) and w.follows > 0 and w.t > 4.0 and not game.walker.is_walking() and Vector2(w.p.tile - game.walker.tile).length() > FAR:
		w.follows -= 1
		_comes(w.p, what, seconds)


func _offers(w: Work) -> void:
	_waits(w, "can", OFFERS)
	if w.t > OFFERS or _thirsty(w.p.tile, 1).is_empty():  # Somebody else has seen to them, or it isn't wanted. It has other things to do.
		_is_done(w)
		_rest = RESTS
		group.go(w.p, group._somewhere(w.p), {"for": 3.0})


## It is going to water. What it does first depends on who it is.
func _starts(w: Work) -> void:
	var sim: Sim = game.sim
	var good := CrabHelp.level(w.p.c, "water")
	var all := _thirsty(w.p.tile, CrabHelp.CAN[good])
	if CrabHelp.learns(sim, w.p.c) == "bold" and CrabHelp.times(w.p.c, "water") == 0 and w.done == 0 and _is_there(w.p) and Vector2(w.p.tile - game.walker.tile).length() < 1.6:
		w.plants = all.map(func(plant: Dictionary) -> int: return int(plant.uid))
		w.done = -1  # So that it is the boots only once.
		group.face(w.p, game.person.position)
		group.set_pose(w.p, "pour", 6.0, "can")
		_go_on(w, "boots")
		return
	w.done = 0
	if good >= 1:
		_find_company(w, all, good)
	w.plants = all.map(func(plant: Dictionary) -> int: return int(plant.uid))
	_next(w)


## One that likes company takes half of it, and whoever has least practice looks on.
func _find_company(w: Work, all: Array, good: int) -> void:
	var sim: Sim = game.sim
	var others := _free().filter(func(p: SmallCrabs.Pal) -> bool: return CrabHelp.would(sim, p.c, "water") and p.node.position.distance_to(w.p.node.position) < 9.0)
	if all.size() > 1:
		var mates := others.filter(func(p: SmallCrabs.Pal) -> bool: return CrabHelp.level(p.c, "water") >= 1 and "company" in [CrabHelp.learns(sim, p.c), CrabHelp.learns(sim, w.p.c)])
		if not mates.is_empty():
			var mate: SmallCrabs.Pal = mates.pick_random()
			others.erase(mate)
			var theirs := _add(mate, "water", "walks")
			for i in range(all.size() - 1, 0, -2):
				theirs.plants.push_front(int(all[i].uid))
				all.remove_at(i)
			_next(theirs)
	var new := others.filter(func(p: SmallCrabs.Pal) -> bool: return CrabHelp.looks_on(sim, p.c) == "crab" or good == 3 and CrabHelp.level(p.c, "water") < 3)
	if not new.is_empty():
		var one := _add(new.reduce(func(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> SmallCrabs.Pal: return b if CrabHelp.times(b.c, "water") < CrabHelp.times(a.c, "water") else a), "water", "looks_on")
		one.after = w
		one.t = 99.0


## Where the water comes out of its can.
static func _spout(p: SmallCrabs.Pal) -> Vector3:
	return p.prop.global_position if p.prop else p.middle()


## Down at the player's own feet. It thinks that went well.
func _boots(w: Work) -> void:
	if w.t > 0.7 and w.to == SmallCrabs.NOWHERE:
		w.to = w.p.tile
		game.drip(game.person.global_position, _spout(w.p))
		game.sound.effect("water", 1.45, 0.45)
		game.buzz(0.15)
		game.person.look_at_point(w.p.middle(), 2.5)
	if w.t > POURS:
		w.p.joy = 0.8
		_next(w)


## To the next plant, or home.
func _next(w: Work) -> void:
	w.done = maxi(w.done, 0)
	var shut := []
	while not w.plants.is_empty():
		var plant: Dictionary = game.sim.by_uid(w.plants[0])
		if not plant.is_empty() and plant.has("stage") and game.sim.can_care(plant) and not game.chores.is_tending(int(plant.uid)):
			var tile := Sim.tile_of(plant)
			var to := group._way_beside(w.p, tile)
			if maxi(absi(to.x - tile.x), absi(to.y - tile.y)) <= 1 and game.home.things.has(int(plant.uid)) \
					and group.go(w.p, to, {"face": group._middle.call(tile), "pose": "offer", "for": 8.0, "prop": "can"}):
				w.to = to
				_go_on(w, "walks")
				return
			shut.append(w.plants[0])
		w.plants.pop_front()
	if shut.is_empty() or w.tries <= 0:
		_finish(w)
		return
	w.tries -= 1
	w.plants = shut
	_go_on(w, "looks_for_a_way")


## Somebody stands where it would have to. They may move on.
func _looks_for_a_way(w: Work) -> void:
	if w.t > 2.0:
		_next(w)


## The next, and this one afterwards.
func _leaves_it(w: Work) -> void:
	if not w.plants.is_empty():
		var plant: int = w.plants.pop_front()
		if w.tries > 0:
			w.tries -= 1
			w.plants.append(plant)
	_next(w)


func _walks(w: Work) -> void:
	if w.t > LONGEST:
		_leaves_it(w)
	elif w.t > 0.1 and _is_there(w.p):
		var plant: Dictionary = game.sim.by_uid(w.plants[0]) if not w.plants.is_empty() else {}
		var tile := Sim.tile_of(plant) if not plant.is_empty() else SmallCrabs.NOWHERE
		if maxi(absi(w.p.tile.x - tile.x), absi(w.p.tile.y - tile.y)) > 1:  # Somebody was in the way.
			_leaves_it(w)
			return
		var good := CrabHelp.level(w.p.c, "water")
		w.spills = good in [1, 2] and CrabHelp.learns(game.sim, w.p.c) != "shy" and randf() < 0.2
		group.face(w.p, group._middle.call(tile) + (Vector3(0.9, 0, 0.5) if w.spills else Vector3.ZERO))
		group.set_pose(w.p, "pour", 8.0, "can")
		_go_on(w, "spills" if w.spills else "pours")


## Beside the plant. It looks at the puddle, and then does it properly.
func _spills(w: Work) -> void:
	if w.t < 1.5:
		return
	if w.p.pose == "pour":
		group.set_pose(w.p, "offer", 8.0, "can")
		group.look_at_spot(w.p, w.p.node.position + Vector3(0.6, 0, 0.3), 1.0)
	if w.t > 2.6 and not w.plants.is_empty():
		var plant: Dictionary = game.sim.by_uid(w.plants[0])
		if not plant.is_empty():
			group.face(w.p, group._middle.call(Sim.tile_of(plant)))
		group.set_pose(w.p, "pour", 8.0, "can")
		_go_on(w, "pours")


func _pours(w: Work) -> void:
	var plant: Dictionary = game.sim.by_uid(w.plants[0]) if not w.plants.is_empty() else {}
	if w.t > 0.8 and not plant.is_empty() and w.to != SmallCrabs.NOWHERE:
		w.to = SmallCrabs.NOWHERE  # Once for each.
		if game.home.things.has(int(plant.uid)):
			game.drip(game.home.things[int(plant.uid)].global_position, _spout(w.p))
			game.sound.effect("water", 1.3, 0.3)
	if w.t < POURS:
		return
	if not plant.is_empty() and not game.chores.has(int(plant.uid)) and game.sim.can_care(plant) and game.sim.care(plant, game.clock.now()):
		w.done += 1
		game.home.refresh()
		game.home.pop(int(plant.uid), 0.14)
	w.plants.pop_front()
	_next(w)


func _finish(w: Work) -> void:
	_is_done(w)
	_rest = RESTS
	for other: Work in works.duplicate():
		if other.after == w:
			_is_done(other)
			if w.done > 0:
				CrabHelp.looked_on(game.sim, other.p.c, true)
				other.p.joy = maxf(other.p.joy, 0.5)
			group.set_pose(other.p, "", 2.0)
	if w.done > 0:
		var reached := CrabHelp.did_water(game.sim, w.p.c, game.clock.now(), w.praised)
		_got_better(w.p, "water", reached)
		game.save()
	group.set_pose(w.p, "proud" if w.done > 0 else "", 3.0)
	group.look_at_person(w.p, 3.0)


## Somebody who isn't good at it yet goes where the other one goes.
func _looks_on(w: Work) -> void:
	var one := w.after.p
	if w.t < 1.0 or not _is_there(w.p) or not _is_there(one):
		return
	if w.to != one.tile:
		w.to = one.tile
		w.t = 0.0
		if maxi(absi(w.p.tile.x - one.tile.x), absi(w.p.tile.y - one.tile.y)) > 1:
			group.go(w.p, group.free_near(one.tile, w.p, 1), {"face": one.node.position, "pose": "peer", "for": 20.0})
		else:
			group.face(w.p, one.node.position)
			group.set_pose(w.p, "peer", 20.0)
		group.look_at_pal(w.p, one, 9.0)


# --- Bringing something home --------------------------------------------------------------------------------------


func _begin_bringing(able: Array) -> void:
	var could := able.filter(func(p: SmallCrabs.Pal) -> bool: return not CrabHelp.load_of(game.sim, p.c).is_empty())
	var p := _choose(could, "bring")
	if p == null:
		return
	var w := _add(p, "bring", "holds_up")
	w.brings = CrabHelp.load_of(game.sim, p.c)
	if not _comes(p, seen_as(w.brings), HOLDS_UP + 8.0):
		_is_done(w)
		return
	_tell_once("brings", p)


## What it is seen to carry, one of SmallCrabs.CARRIED.
static func seen_as(load_: Dictionary) -> String:
	return load_.what + ("s" if load_.what in ["driftwood", "stone"] and int(load_.n) > 1 else "")


func _holds_up(w: Work) -> void:
	if not _is_there(w.p):
		w.t = minf(w.t, HOLDS_UP * 0.5)
		return
	_waits(w, seen_as(w.brings), HOLDS_UP + 8.0)
	if w.t > HOLDS_UP and not game.walker.is_walking():
		_gives(w)


func _gives(w: Work) -> void:
	_is_done(w)
	_rest = RESTS
	var p := w.p
	var from: Vector3 = p.prop.global_position if p.prop else p.middle()
	group.set_pose(p, "proud", 2.5)
	var node := Node3D.new()
	game.add_child(node)
	node.global_position = from
	game.look.put_mesh(SmallCrabs._prop(seen_as(w.brings)), node).scale = Vector3.ONE * float(SmallCrabs.CARRIED[seen_as(w.brings)])
	game.into_satchel(node, node.queue_free)
	game.sound.play("pick")
	_got_better(p, "bring", CrabHelp.did_bring(game.sim, p.c, w.brings, game.clock.now(), w.praised))
	game.save()


# --- At the saw ---------------------------------------------------------------------------------------------------


## The load the player put in the saw is done sooner with a crab at it. One that hasn't the knack yet stands there with a
## piece of wood and waits for a touch. None of them puts anything in.
func _begin_sawing(able: Array) -> bool:
	var bench := CrabHelp.saw_at_work(game.sim, game.clock.now())
	if bench.is_empty() or not game.home.things.has(int(bench.uid)):
		return false
	var p := _choose(able.filter(func(one: SmallCrabs.Pal) -> bool: return CrabHelp.would(game.sim, one.c, "saw")), "saw")
	if p == null:
		return false
	var asks := CrabHelp.level(p.c, "saw") == 0
	if asks and (game.time() - _asked < ASKS_AGAIN or not _is_free_to_look()):
		return false
	var at := group._beside(p, ["saw_bench"], false, false, true)
	if at.is_empty():
		return false
	var w := _add(p, "saw", "by_the_saw" if asks else "walks_to_the_saw")
	w.plants = [int(bench.uid)]
	w.to = at[0]
	if not group.go(p, at[0], {"face": at[1], "pose": "offer", "for": OFFERS + 10.0, "prop": "driftwood"}):
		_is_done(w)
		return false
	if asks:
		_asked = game.time()
		_tell_once("saw", p)
	return true


## The load in the saw it is at, or {} once that is done or taken out.
func _bench_of(w: Work) -> Dictionary:
	var bench := CrabHelp.saw_at_work(game.sim, game.clock.now())
	return bench if not bench.is_empty() and int(bench.uid) == int(w.plants[0]) and game.home.things.has(int(bench.uid)) else {}


func _by_the_saw(w: Work) -> void:
	if not _is_there(w.p):
		w.t = minf(w.t, 1.0)
	elif w.t > 1.5 and w.p.watch != "person":
		group.look_at_person(w.p, OFFERS)
	if w.t > OFFERS or _bench_of(w).is_empty() or _is_there(w.p) and w.p.tile != w.to:
		_goes_off(w)


func _goes_off(w: Work) -> void:
	_is_done(w)
	_rest = RESTS
	group.go(w.p, group._somewhere(w.p), {"for": 3.0})


func _walks_to_the_saw(w: Work) -> void:
	if w.t > LONGEST or _bench_of(w).is_empty() or _is_there(w.p) and w.t > 0.1 and w.p.tile != w.to:
		_goes_off(w)
	elif w.t > 0.1 and _is_there(w.p):
		_go_on(w, "starts_to_saw")


func _starts_to_saw(w: Work) -> void:
	if not _is_there(w.p):
		return
	if _bench_of(w).is_empty():
		_goes_off(w)
		return
	group.face(w.p, game.home.things[int(w.plants[0])].position)
	group.set_pose(w.p, "saw", SAWS * 2.0, "driftwood")
	w.done = 0
	_go_on(w, "saws")


func _saws(w: Work) -> void:
	var bench := _bench_of(w)
	if bench.is_empty():
		_goes_off(w)
		return
	if w.t > 0.4 + w.done * 1.6 and w.t < SAWS - 0.8:
		w.done += 1
		game.sound.effect("saw", 1.25, 0.35)
		game.home.pop(int(bench.uid), 0.03, false)
	if w.t < SAWS:
		return
	_is_done(w)
	_rest = RESTS
	game.hands.puff(game.home.things[int(bench.uid)].global_position + Vector3(0, 0.1, 0), 0.5)
	_got_better(w.p, "saw", CrabHelp.did_saw(game.sim, w.p.c, bench, game.clock.now(), w.praised))
	_tell_once("sawn", w.p)
	game.save()
	group.set_pose(w.p, "proud", 3.0)
	group.look_at_person(w.p, 3.0)


# --- Getting better -----------------------------------------------------------------------------------------------


func _got_better(p: SmallCrabs.Pal, job: String, reached: int) -> void:
	if reached == 0:
		return
	p.joy = 1.3
	crabs.sparkle(p.node.global_position)
	crabs.tune([0, 4, 7], 0.13, 0.45)
	_tell_once("%s_%d" % [job, reached], p)


## Each of these is said once in a home. After that it can be seen.
func _tell_once(what: String, p: SmallCrabs.Pal) -> void:
	var mark := "told:crab_" + what
	if game.sim.seen(mark):
		return
	game.sim.mark_seen(mark)
	game.nipper.sometime(crabs.say("helps_" + what, {"name": crabs.sentence(crabs.rules.name_of(p.c))}))
