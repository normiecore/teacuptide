class_name KinPlay
extends Node
## Animals who know you, as they are met: the little one that turns up alone, what it does in the garden, being stroked and
## fed, names, and a welcome for whoever comes back. The rules are in core/kin.gd, the pages in ui/kin_book.gd and the words in
## data/kin.json. Those that go about by themselves are moved by world/critters.gd, like any animal. This only gives them
## errands: to the bowl, to the nest, to whoever has just come home. The ones that settled have places of their own in
## world/home.gd.

const SIZE := {"little": 0.74, "young": 0.88, "grown": 1.0}
const YOUNG := {"little": 1.0, "young": 0.45, "grown": 0.0}  ## How much of a child's head it still has.
const MEETS := 2.3  ## Metres.
const EDGES: Array[Vector2i] = [Vector2i(0, 5), Vector2i(5, 5), Vector2i(5, 1), Vector2i(0, 1)]
const CALM := 14.0  ## Seconds at home before somebody turns up.
const NAP_AFTER := 80.0  ## Seconds without anybody wanting anything of it.
const NAP := 55.0
const DRINKS := 5.6
const TRIES := 3
const TRIES_AGAIN := 60.0  ## Seconds until it looks again whether it can get to something it could not,
const TRIES_SOON := 6.0  ## and to what it has been waiting for: mostly it is only the player who stands in the way.
const COSY_FIRST := 5.0  ## Seconds somebody has been in a room before the first animal thinks of coming in too,
const COSY_NEXT := 22.0  ## and between one of them and the next.
const BATH_FIRST := 6.0  ## The same for the bath house, once it is evening.
const BATH_NEXT := 14.0
const SINKS := 0.34  ## How much of its height an animal has under water there.
const SIDE_BY_SIDE := 0.6  ## Nearer than this to somebody who sits, it would be on their lap.
const WALLED := 20.0  ## How much worse a tile behind a wall is, for somebody to be put down on.

var game: Node
var out: Critters
var page: KinBook
var _home: Home
var _errand := {}  ## By uid: {what, tile, at, uid, tries, t}. `t` counts down once it is there.
var _sipped := {}  ## Who has gone to a water bowl by itself since the home was opened, by uid.
var _idle := {}  ## By uid: seconds since anybody last had to do with it.
var _tick := 0.0
var _look_in := 0.0
var _here := 0.0  ## Seconds at home in one go.
var _welcomed := false
var _lines: Array[String] = []  ## To be said as soon as there is room.
var _egg: Node3D
var _rests := 0.0  ## Seconds until the next of them sets about its job.
var _naming := false  ## A name is about to be asked for.
var _cosy_in := COSY_FIRST  ## Seconds until the next of them comes in to where the player is.
var _bath_in := BATH_FIRST  ## And until the next goes to sit in the warm water.
var _loads := {}  ## What somebody has on its head, by uid.
var _shut_off := {}  ## Things nobody could get to, by uid: when that was.


func _init(main: Node) -> void:
	game = main


## A new visit, or another home.
func begin() -> void:
	_welcomed = false
	_naming = false
	_lines.clear()
	_errand.clear()
	_loads.clear()
	_idle.clear()
	_shut_off.clear()
	_here = 0.0
	_cosy_in = COSY_FIRST
	_bath_in = BATH_FIRST
	if is_instance_valid(out):
		out.queue_free()
	out = null


func say(what: String, c := {}, fill := {}) -> String:
	if not c.is_empty():
		what = Kin.line(Kin.data.say, what, c)
	var line: Variant = Kin.data.say[what]
	if line is Array:
		line = Sayings._in_turn(game.sim, "kin " + what, line)
	if not c.is_empty():
		fill = fill.merged({"name": Kin.called(c), "kind": Kin._plain(c)})
	var text := (line as String).format(fill)
	return Sayings.capital(text)


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if _home != game.home or not is_instance_valid(out):
		_settle_in()
	var there: bool = game.shore == null and not game.rooms.on() and game.here_sim() == game.sim
	out.visible = there
	if not there or game.mode in [game.Mode.WAKING, game.Mode.NAMING, game.Mode.LOADING] or not game.sim.seen("water"):
		_here = 0.0
		return
	_here += dt
	_bring_out()
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 0.4
		_make_way()
	for one in out.ones:
		grow(one)
		_go_on(one, dt)
		if not one.flight.is_empty():  # One long hop, with its legs as they are in a short one.
			one.node.way = float(Animal.code(one.id).ABOUT.get("stride", 0.6)) * 0.72 * one.flight.t
	out.step(dt, game.wildlife._now(game.person.position))
	_mind_loads()
	_tick -= dt
	if _tick <= 0.0:
		_tick = 0.5
		_twice_a_second()


func _settle_in() -> void:
	if is_instance_valid(out):
		out.queue_free()
	_home = game.home
	_errand.clear()
	_loads.clear()
	out = Critters.new()
	_home.add_child(out)
	out.build(game.look, _home.tile_middle, game.open_at_home)
	out.home = _home
	out.called = game.wildlife._called


## Whether the player is in a hut or a cottage, where those who came along are looked after by play/housemates.gd.
func _is_elsewhere() -> bool:
	return game.rooms.on() and self == game.kin


func _one_of(uid: int) -> Critters.One:
	for one in out.ones if is_instance_valid(out) else []:
		if int(one.own.uid) == uid:
			return one
	return null


## Everybody who lives here and isn't in the picture yet.
func _bring_out(arrives := false) -> void:
	for c: Dictionary in Kin.about(game.sim):
		var uid := int(c.uid)
		if _one_of(uid) != null or game.tea_guests.has(str(uid)) or out._coming.any(func(o: Critters.One) -> bool: return int(o.own.uid) == uid):
			continue
		var one := make(out, c)
		one.arrives = arrives
		one.tile = _edge() if not c.met else _roomy(_beginning(c))
		one.range_ = {one.tile: true}
		out._coming.append(one)
		_idle[uid] = 0.0


## One of them, still to be given a place.
static func make(among: Critters, c: Dictionary) -> Critters.One:
	var one := among._one({"id": c.id, "kind": Kin.colouring(c), "spot": "ground"}, 0, "", true)
	one.own = c
	one.as_big = SIZE[c.age]
	one.ease_ = 0.6 if c.met else 0.1
	one.noted = true
	one.yaw = 0.4
	var about: Dictionary = Animal.code(c.id).ABOUT
	one.size = float(about.size) * Regulars.grown(c.id) * one.as_big
	one.speed = float(about.get("speed", 1.0)) * sqrt(Regulars.grown(c.id))
	return one


## Whoever has just hatched is by the nest, and anybody else out in the garden.
func _beginning(c: Dictionary) -> Vector2i:
	var nest := Young.nest(game.sim) if c.from == "born" and c.age == "little" else {}
	return House.down(Sim.tile_of(nest)) if not nest.is_empty() else Vector2i(4, 4)


## A free tile near `by` with room to go about from, so that nobody is put down in a gap between flower pots, or on top of
## somebody else. In a garden with hardly any room left it may be further off, and on the other side of a wall only if there
## is no other.
func _roomy(by: Vector2i) -> Vector2i:
	var taken := {game.walker.tile: true}
	for one: Critters.One in out.ones + out._coming:
		taken[one.flight.get("tile", one.tile)] = true
		for t: Vector2i in one.path:
			taken[t] = true
	for far: int in [3, 8]:
		var best := by
		var most := -INF
		for x in range(-far, far + 1):
			for y in range(-far, far + 1):
				var t := by + Vector2i(x, y)
				if taken.has(t) or out.shut.has(t) or not out.is_open(t):
					continue
				var good := -0.6 * Vector2(x, y).length() - (WALLED if _home.is_walled(by, t) else 0.0)
				for off in Critters.AROUND:
					if out.is_open(t + off) and t + off != game.walker.tile:
						good += 1.0
				if good > most:
					most = good
					best = t
		if most > (-INF if far > 3 else -WALLED / 2.0) and game.open_at_home(best):
			return best
	return game.free_tile_near(by)


## The corner of the garden furthest from whoever is in it, and not inside a room.
func _edge() -> Vector2i:
	var here: Vector2i = game.walker.tile
	var best := game.free_tile_near(EDGES[0]) as Vector2i
	for corner in EDGES:
		var t: Vector2i = game.free_tile_near(corner)
		if _home.is_in_room(best) or not _home.is_in_room(t) and (t - here).length_squared() > (best - here).length_squared() + 2:
			best = t
	return best


static func grow(one: Critters.One) -> void:
	var big: float = SIZE[one.own.age]
	if one.as_big != big and one.path.is_empty():
		one.size *= big / one.as_big
		one.as_big = big
		one.node.scale = Vector3.ONE * Regulars.grown(one.id) * big
	one.node.young = YOUNG[one.own.age]
	one.node.nature = Kin.nature_of(one.own)


## Off what has been put down in the garden, and out of everybody else's way.
func _make_way() -> void:
	var taken: Dictionary = game.nipper.tiles().merged(game.crabs.tiles()).merged(game.nipper._crablets())
	if is_instance_valid(game.wildlife.at_home):
		for other: Critters.One in game.wildlife.at_home.ones:
			taken[other.tile] = true
	for one in out.ones:
		for t: Vector2i in one.range_:
			if not game.open_at_home(t):
				taken[t] = true
		if one.spot == "nest" and one.seat.has("uid") and (not Haunts.follow(one.seat, _home) or House.is_up(Sim.tile_of(game.sim.by_uid(int(one.seat.uid))))):
			_get_up(one)
	out.shut = taken


# --- Errands ------------------------------------------------------------------------------------------------------


static func _moves(one: Critters.One) -> bool:
	return not (one.path.is_empty() and one.on_step.is_empty() and one.flight.is_empty())


func _busy(one: Critters.One) -> bool:
	return _errand.has(int(one.own.uid))


## Sends it to a thing in the garden, or to the player if there is no `thing`.
func _send(one: Critters.One, what: String, thing := {}) -> void:
	if one.spot == "nest":
		_get_up(one)
	_idle[int(one.own.uid)] = 0.0
	_errand[int(one.own.uid)] = {"what": what, "uid": int(thing.get("uid", -1)), "tile": Vector2i(-99, 0), "tries": 0, "t": 0.0}


## A bell has been rung. Those who are out and awake come running, and those who have settled show that they heard.
## Returns how many.
func call_all() -> int:
	var n := 0
	for one in out.ones:
		if one.own.met and not _busy(one):
			_send(one, "welcome")
			n += 1
		elif one.own.met and _errand[int(one.own.uid)].what == "welcome":  # On its way already.
			n += 1
	for c: Dictionary in Kin.mine(game.sim):
		if c.from == "settled" and _home.animals.has(c.creature) and _home.animals[c.creature].visible:
			_glad(c.creature)
			n += 1
	return n


## Whoever is out and has nothing else to do goes to see what is at a tile. Returns who, or {}.
func go_and_look(tile: Vector2i) -> Dictionary:
	for one in out.ones:
		if one.own.met and not _busy(one) and one.spot == "ground":
			_send(one, "look")
			_errand[int(one.own.uid)].spot_to_see = tile
			return one.own
	return {}


func _drop(one: Critters.One) -> void:
	_errand.erase(int(one.own.uid))
	one.again = 12.0
	one.given = false
	one.wait = 1.5


func _go_on(one: Critters.One, dt: float) -> void:
	one.node.holds_out = float(Story.on and one.own.who == "little_one" and not Named.is_told(game.sim, "nettle", "hand"))
	if one.posing:
		return
	var c := one.own
	_idle[int(c.uid)] = float(_idle.get(int(c.uid), 0.0)) + dt
	if not c.met:  # It sits where it is, quite still, and watches.
		one.wait = 3.0
		one.given = true
		return
	if one.spot == "ground" and one.tile == game.walker.tile and not _moves(one) and not game.walker.is_walking():  # Somebody has come to stand just here.
		var to := _roomy(one.tile)
		if to != one.tile:
			_hop(one, _home.tile_middle(to))
			one.flight.tile = to
			one.range_ = {to: true}
			return
	if one.seat.get("cosy", false) and _is_wanted(one):
		_get_up(one)
		return
	if not _busy(one):
		if one.spot == "nest" and _idle[int(c.uid)] > float(one.seat.get("stay", NAP)):
			_get_up(one)
			_idle[int(c.uid)] = 0.0
		return
	var job: Dictionary = _errand[int(c.uid)]
	one.given = true
	one.again = 9.0
	one.wait = maxf(one.wait, 1.0)
	if _moves(one):
		return
	if job.t > 0.0:
		job.t -= dt
		if job.t <= 0.0:
			_done(one, job)
		return
	var to := _middle_of(job)
	if to == Vector3.INF:
		_drop(one)
		return
	var high := House.is_up(_tile_of(job))
	var gap := Vector2(to.x - one.node.position.x, to.z - one.node.position.z).length()
	var wide := _reach_of(job)
	if gap < 1.62 + wide and one.tile == job.tile or job.tries > TRIES or high:
		if gap > 2.6 + wide or high or out.go_round and _home.is_walled(one.tile, _home.tile_at(to)):  # There is no getting there. Whoever touched it goes over instead.
			_drop(one)
			_shut_off[job.uid] = game.time()
			if job.what == "stroke":
				one.wait = 6.0
				game.walker.go([one.tile] as Array[Vector2i], true, func() -> void:
					if is_instance_valid(one.node):
						_stroked(one))
			return
		one.yaw = atan2(to.x - one.node.position.x, to.z - one.node.position.z)
		_begin(one, job)
		return
	job.tries += 1
	_walk_up(one, job, to)


## How much further than one tile the middle of a large thing is from whoever stands beside it.
func _reach_of(job: Dictionary) -> float:
	var thing: Dictionary = game.sim.by_uid(job.uid) if job.uid >= 0 else {}
	if thing.is_empty() or job.what not in ["fetch", "bring"] and not BathHouse.is_one(thing):
		return 0.0
	return (Vector2(game.content.size_of(thing.id, int(thing.turn))) - Vector2.ONE).length() * 0.5


## The tiles under what it is going to.
func _tiles_under(job: Dictionary) -> Array[Vector2i]:
	var thing: Dictionary = game.sim.by_uid(job.uid) if job.uid >= 0 else {}
	if thing.is_empty() or job.what not in ["fetch", "bring"] and not BathHouse.is_one(thing):
		return [_tile_of(job)]
	return game.sim.cells(thing.id, Sim.tile_of(thing), int(thing.turn))


func _middle_of(job: Dictionary) -> Vector3:
	if job.has("spot_to_see"):
		return _home.tile_middle(job.spot_to_see)
	if job.uid < 0:
		return game.person.position
	return _home.things[job.uid].position if _home.things.has(job.uid) else Vector3.INF


func _tile_of(job: Dictionary) -> Vector2i:
	if job.has("spot_to_see"):
		return job.spot_to_see
	return game.walker.tile if job.uid < 0 else Sim.tile_of(game.sim.by_uid(job.uid))


## To a free tile beside it: on foot, squeezing past whatever is in the way, or through the air for those with wings. Where
## there are walls and no way round, it comes out on the other side, and the next go is on foot, in by the door.
func _walk_up(one: Critters.One, job: Dictionary, to: Vector3) -> void:
	one.range_ = out._reach(one, out.shut)
	var best := Vector2i(-99, 0)
	var least := INF
	var under := _tiles_under(job)
	for i in under.size() * 9:
		var middle := under[i / 9]
		var x := i % 3 - 1
		var y := i / 3 % 3 - 1
		var t := middle + Vector2i(x, y)
		if t in under or not _home.can_cross(middle, Vector2i(x, y)) or not game.open_at_home(t) or t == game.walker.tile or t != one.tile and not out._is_free(t, one):
			continue
		var p: Vector3 = _home.tile_middle(t)
		if absf(p.y - to.y) > 0.9:
			continue
		var cost := p.distance_to(one.node.position) + (2.0 if job.what == "cosy" and t != _in_front(job.uid) else 0.0) + (0.0 if x == 0 or y == 0 else 0.7) + (0.0 if one.range_.has(t) else 6.0)
		if cost < least:
			least = cost
			best = t
	if best.x < -90:
		return
	job.tile = best
	if best == one.tile:
		return
	var how := "run" if job.what == "welcome" else "go"
	if out._go(one, best, how):
		return
	if out.go_round and _home.is_walled(one.tile, best):  # Somebody is in the doorway. No hop goes through a wall in here.
		return
	if out._flies(one) and not _home.is_walled(one.tile, best):
		out._launch(one, _home.tile_middle(best))
		one.flight.tile = best
		one.range_ = {best: true}
		return
	if out.squeeze(one, best, how):
		return
	if not _home.is_walled(one.tile, best):
		job.tile = Vector2i(-99, 0)
		return
	if job.tries < TRIES:
		var by := _way_round(one, best)
		if by.x > -90:
			job.tile = Vector2i(-99, 0)
			if out._go(one, by, how):
				return
			best = by
	_hop(one, _home.tile_middle(best), 0.7)
	one.flight.tile = best
	one.range_ = {best: true}


## With walls between it and where it is going: out of the room it is in, or else to a tile from which the rest can be
## walked and that one hop can reach. (-99, 0) if there is neither.
func _way_round(one: Critters.One, to: Vector2i) -> Vector2i:
	var from_there := out._tiles_from(to)
	var inside := _home.is_in_room(one.tile)
	var best := Vector2i(-99, 0)
	var least := INF
	for t: Vector2i in (one.range_.keys() if inside else from_there):
		if _home.is_in_room(t) or not out._is_free(t, one) or not inside and _home.is_walled(one.tile, t):
			continue
		var cost := Vector2(t - (one.tile if inside else to)).length()
		if cost < least:
			least = cost
			best = t
	return best


func _begin(one: Critters.One, job: Dictionary) -> void:
	match job.what:
		"drink", "sip":
			out._do(one, "drink", DRINKS + 1.0)
			game.sound.effect("water", 1.4, 0.35)
			job.t = DRINKS
		"nest":
			into_nest(out, one, game.sim.by_uid(job.uid), _home)
			job.t = 0.8
		"job", "fetch", "bring":
			out._do(one, "habit", 2.4)
			job.t = 1.5
		"cosy":
			_lie_down(one, game.sim.by_uid(job.uid))
			job.t = 0.8
		"meal":
			one.seat = Haunts._on_thing("nest", game.sim.by_uid(job.uid), _home, Vector3(0, Cosy.UP[game.sim.by_uid(job.uid).id], 0.08), 0.0).merged({"cosy": true, "stay": 40.0})
			one.spot = "nest"
			_hop(one, one.seat.at)
			one.flight.seat = one.seat
			one.flight.tile = _home.tile_at(one.seat.at)
			job.t = 0.8
		"eat":
			out._do(one, "drink", DRINKS + 1.0)
			job.t = DRINKS
		_:
			one.node.play("gentle", true)
			one.gentle_left = 4.2
			one.wait = 5.0
			job.t = 1.2


func _done(one: Critters.One, job: Dictionary) -> void:
	var c := one.own
	var thing: Dictionary = game.sim.by_uid(job.uid) if job.uid >= 0 else {}
	_shut_off.erase(job.uid)
	_drop(one)
	match job.what:
		"drink":
			if thing.is_empty() or not _is_new(c, "bowl", thing) or not is_same(thing, _house("bowl")):  # An older bowl is no news.
				return
			if Kin.use(game.sim, c, "bowl", thing.look, game.clock.now()):
				_tell(say("drinks", c), 5.0)
				_please(one)
				game.nipper.well_done()
				_name_after(c, 4.6)
			else:
				_tell(say("bowl_again", c))
			game.save()
		"sip":
			if not game.sim.seen("sips"):  # It drinks often. That one of its own would fit is news once.
				game.sim.mark_seen("sips")
				_tell(say("sips", c), 5.0)
		"nest":
			one.again = 99.0
			out._do(one, "sleep", 30.0)
			if thing.is_empty() or not _is_new(c, "nest", thing):
				return
			var first := Kin.use(game.sim, c, "nest", thing.look, game.clock.now())
			_tell(say("nest", c), 5.0)
			if first:
				game.sound.shimmer(2.0)
				game.nipper.well_done()
			game.save()
		"cosy":
			_settled_down(one, thing)
		"meal":
			if not thing.is_empty() and one.seat.get("cosy", false):  # Up on the chair. Now the bowl.
				_errand[int(c.uid)] = job.merged({"what": "eat", "t": 0.0}, true)
				_begin(one, _errand[int(c.uid)])
		"eat":
			_idle[int(c.uid)] = 0.0
			one.again = 99.0
			if one.seat.get("cosy", false) and game.furniture.sets.dining.guest_ate(job.table, job.place):
				out._do(one, "rest", 40.0)
				if not game.sim.seen("told:at_table"):
					game.sim.mark_seen("told:at_table")
					_tell(say("at_table", c), 5.0)
		"stroke":
			_stroked(one)
		"job":
			_worked(one, thing)
		"fetch":
			_picked_up(one, job)
		"bring":
			_set_down(one, job)
		"welcome":
			Kin.came_near(game.sim, c, game.clock.now())


# --- Indoors ------------------------------------------------------------------------------------------------------


## The room the player is in, as {tile: true}, or {} outside and upstairs, where animals can't follow.
func _room_here() -> Dictionary:
	var here: Vector2i = game.walker.tile
	if House.is_up(here) or not _home.is_in_room(here):
		return {}
	return Inner.part_round(game.sim, here)


## Whoever is in there with the player.
func _in_with(room: Dictionary) -> Array:
	return out.ones.filter(func(one: Critters.One) -> bool: return room.has(_home.tile_at(one.node.position))) if is_instance_valid(out) else []


## Somebody comes in to where the player is, or finds another place to lie in there. Returns whether they went.
func _come_in(one: Critters.One) -> bool:
	var room := _room_here()
	if room.is_empty() or one.spot != "ground":
		return false
	var inside := _in_with(room)
	if one in inside and _sit_up(one):
		return true
	if _cosy_in > 0.0:
		return false
	if one not in inside and inside.size() >= Cosy.most("", Bunches.has_in(game.sim, room, "soft")):
		return false
	return _find_cosy(one, room)


## In the evening there is always somebody who likes warm water. As many go as fit beside whoever is in it already.
func _go_bathing(one: Critters.One) -> bool:
	if _bath_in > 0.0 or one.spot != "ground" or game.light_now() not in Cosy.NIGHT or game.rooms.on():
		return false
	var bath := BathHouse.warm(game.sim)
	if bath.is_empty() or _shut_off.has(int(bath.uid)) or not _home.things.has(int(bath.uid)):
		return false
	var uid := int(bath.uid)
	var there := out.ones.filter(func(o: Critters.One) -> bool: return int(o.seat.get("uid", -1)) == uid or _errand.get(int(o.own.uid), {}).get("uid", -1) == uid)
	if there.size() >= int(BathHouse.GUESTS.get(BathHouse.built(bath), 0)):
		return false
	_bath_in = BATH_NEXT
	_send(one, "cosy", bath)
	return true


## Up to the table with the player, when something is laid at another chair. Not before they have sat down: until then it may
## be meant for them.
func _sit_up(one: Critters.One) -> bool:
	if game.person.action not in PersonModel.SEATS:
		return false
	for each: Dictionary in game.furniture.sets.dining.guest_places():
		var chair: Dictionary = game.sim.by_uid(each.seat) if each.seat >= 0 else {}
		if Cosy.UP.has(chair.get("id", "")) and _off(each.at) < 2.5 and not _taken_things().has(int(chair.uid)) and _home.things.has(int(chair.uid)):
			_send(one, "meal", chair)
			_errand[int(one.own.uid)].merge({"table": each.table, "place": each.place, "yaw": each.yaw})
			return true
	return false


func _find_cosy(one: Critters.One, room: Dictionary) -> bool:
	var thing := Cosy.choose(game.sim, one.id, room, _taken_things(), randf())
	if thing.is_empty():
		return false
	_cosy_in = COSY_NEXT * (0.4 if Bunches.has_in(game.sim, room, "soft") else 1.0)
	_send(one, "cosy", thing)
	return true


## Things that somebody lies on or is on the way to, the player's own seat, and what nobody could get to.
func _taken_things() -> Dictionary:
	var taken := _shut_off.duplicate()
	for one in out.ones:
		if one.seat.has("uid"):
			taken[int(one.seat.uid)] = true
	for job: Dictionary in _errand.values():
		taken[job.uid] = true
	for thing: Dictionary in game.sim.state.home.items:
		if Cosy.ON.has(thing.id) and _home.things.has(int(thing.uid)) and Cosy.ON[thing.id].size() == 1 and _off(_home.things[int(thing.uid)].position) < 1.0:
			taken[int(thing.uid)] = true
	return taken


func _off(place: Vector3) -> float:
	return Vector2(place.x - game.person.position.x, place.z - game.person.position.z).length()


## Whether the player is about to be where it lies. It gets up before they touch.
func _is_wanted(one: Critters.One) -> bool:
	return one.flight.is_empty() and (_off(one.node.position) < (SIDE_BY_SIDE if game.person.action in PersonModel.SEATS else 0.85) or game.walker.is_walking() and game.walker.way_ahead().has(_home.tile_at(one.node.position)))


## Somebody would like to sit or lie on this. Whoever is on it already makes room.
func make_room(uid: int) -> void:
	if BathHouse.is_one(game.sim.by_uid(uid)):  # There is room for everybody. Whoever would be in the way moves by itself.
		return
	for one in out.ones if is_instance_valid(out) else []:
		if one.seat.get("cosy", false) and int(one.seat.get("uid", -1)) == uid:
			_get_up(one)


## The tile a thing faces.
func _in_front(uid: int) -> Vector2i:
	var thing: Dictionary = game.sim.by_uid(uid)
	if thing.is_empty():
		return Vector2i(-99, 0)
	var way := (Basis(Vector3.UP, -int(thing.turn) * PI * 0.5) * Vector3.BACK).round()
	return Sim.tile_of(thing) + Vector2i(int(way.x), int(way.z))


## Up onto it, or down beside it.
func _lie_down(one: Critters.One, thing: Dictionary) -> void:
	if thing.is_empty() or not Cosy.ON.has(thing.id):
		one.node.play("rest")
		return
	var on: Transform3D = _home.things[int(thing.uid)].transform
	var places: Array = Cosy.ON[thing.id].filter(func(p: Vector3) -> bool: return _has_no_one(on * p, one))
	if places.is_empty():
		one.node.play("rest")
		return
	var where: Vector3 = places[randi() % places.size()]
	for each: Vector3 in places:  # Not where the player sits on the same rug or sofa.
		if _off(on * each) > _off(on * where) + 0.3:
			where = each
	if game.person.action in PersonModel.SEATS and _off(on * where) < SIDE_BY_SIDE:
		one.node.play("rest")
		return
	if BathHouse.is_one(thing):  # Up to the shoulders, however large it is.
		where.y = float(FurnitureModels.fact("WATER", BathHouse.ID)) - one.size * SINKS
	one.seat = Haunts._on_thing("nest", thing, _home, where, 0.5).merged({"cosy": true, "stay": Cosy.stay(game.light_now(), randf(), Bunches.has(game.sim, Sim.tile_of(thing), "soft"))})
	one.spot = "nest"
	_hop(one, one.seat.at)
	one.flight.seat = one.seat
	one.flight.tile = _home.tile_at(one.seat.at)  # A rug covers several, and nobody else is to stand on this one.


## Whether none of the others is there or on the way there.
func _has_no_one(place: Vector3, but: Critters.One) -> bool:
	var tile := _home.tile_at(place)
	return out.ones.all(func(o: Critters.One) -> bool: return o == but or o.node.position.distance_to(place) > 0.6 and o.flight.get("tile", o.tile) != tile and (o.path.is_empty() or o.path[-1] != tile))


## It is there. The first time in each sort of place, something is said about it.
func _settled_down(one: Critters.One, thing: Dictionary) -> void:
	if thing.is_empty():
		return
	var on: bool = one.seat.get("cosy", false)
	var long := float(one.seat.get("stay", 0.0)) if on else Cosy.stay(game.light_now(), randf()) * 0.6
	one.asleep = on
	one.again = 99.0
	one.given = true
	out._do(one, "sleep" if not BathHouse.is_one(thing) and (on or game.light_now() in Cosy.NIGHT) else "rest", long)
	_idle[int(one.own.uid)] = 0.0
	if BathHouse.is_one(thing):
		game.furniture.sets.bath.has_guests()
		return
	var sort := "bed" if Sizes.kind(thing.id) in ["bed", "bed_roll", "canopy_bed"] else ("warm" if thing.id in Cosy.WARM else ("water" if thing.id in Cosy.WATER else "soft"))
	if not game.sim.seen("told:cosy_" + sort) and game.hud.toast_text() == "" and not game.nipper.is_talking():
		game.sim.mark_seen("told:cosy_" + sort)
		_tell(say("cosy_" + sort, one.own), 4.5)


## Into the bed of long grass that was made for it in the first hour (play/story_play.gd).
func goes_to_bed() -> void:
	var at: Vector2i = game.story_play.bed()
	for one in out.ones:
		if one.own.who == "little_one" and at != Vector2i(-99, 0) and one.spot != "nest":
			one.seat = Haunts.seat("nest", _home.tile_middle(at) + Vector3(0, 0.05, 0), 0.5).merged({"stay": 90.0})
			one.spot = "nest"
			_hop(one, one.seat.at)
			one.flight.seat = one.seat
			one.flight.tile = at
			one.asleep = true
			one.again = 99.0
			out._do(one, "sleep", 60.0)
			_idle[int(one.own.uid)] = 0.0


func _hop(one: Critters.One, to: Vector3, secs := 0.5) -> void:
	hop(out, one, to, secs)


static func into_nest(among: Critters, one: Critters.One, nest: Dictionary, home: Home) -> void:
	var high := PotteryModels.filled_to(Kin.HOUSE.nest, nest.get("look", {})) + 0.03
	one.seat = Haunts._on_thing("nest", nest, home, Vector3(0, high, 0), 0.5)
	one.spot = "nest"
	hop(among, one, one.seat.at)
	one.flight.seat = one.seat
	one.asleep = true


static func hop(among: Critters, one: Critters.One, to: Vector3, secs := 0.5) -> void:
	among._launch(one, to)
	one.flight.secs = secs
	one.flight.high = 0.45
	one.node.play("go", true)


## Out of the nest, onto the ground beside it.
func _get_up(one: Critters.One) -> void:
	var nest: Dictionary = game.sim.by_uid(int(one.seat.get("uid", -1)))  # It may have been put away just now.
	one.spot = "ground"
	one.asleep = false
	one.seat = {}
	if not nest.is_empty():
		one.tile = _home.tile_at(one.node.position)
	var to := _roomy(House.down(Sim.tile_of(nest)) if not nest.is_empty() else one.tile)
	one.again = 8.0
	if to != one.tile and not out._flies(one) and out.squeeze(one, to, "go"):
		return
	one.tile = to
	one.range_ = {one.tile: true}
	_hop(one, _home.tile_middle(one.tile))
	one.flight.tile = one.tile


## The newest one in the garden, or {}. One upstairs is no use to anybody, and neither is a nest with an egg in it.
func _house(what: String) -> Dictionary:
	var found := {}
	var laid_in := int(Young.nest(game.sim).get("uid", -1)) if what == "nest" and not Young.egg(game.sim).is_empty() else -1
	for item: Dictionary in game.sim.state.home.items:
		if item.id == Kin.HOUSE[what] and item.get("look") is Dictionary and not Arranging.holds_any(item) and not Salt.is_in(item) and _home.things.has(int(item.uid)) \
				and not House.is_up(Sim.tile_of(item)) and int(item.uid) != laid_in and not _shut_off.has(int(item.uid)):
			found = item
	return found


## Whether this is the bowl or the nest that somebody here has been waiting for.
func _is_awaited(uid: int) -> bool:
	var id: String = game.sim.by_uid(uid).get("id", "")
	return out.ones.any(func(one: Critters.One) -> bool: return Kin.HOUSE.get(Kin.wish(game.sim, one.own), "none") == id)


## A water bowl that was made for anybody, or {}. It does for a drink, though not for a bowl of its own.
func _any_water() -> Dictionary:
	for item: Dictionary in game.sim.state.home.items:
		if item.id == "water_bowl" and _home.things.has(int(item.uid)):
			return item
	return {}


static func _is_new(c: Dictionary, what: String, thing: Dictionary) -> bool:
	return not c.made.has(what) or JSON.stringify(Pottery.tidy(thing.get("look"))) != JSON.stringify(Pottery.tidy(c.made[what]))


# --- Now and then -------------------------------------------------------------------------------------------------


func _calm() -> bool:
	return game.mode == game.Mode.HOME and not game.hud.is_open() and not game.hud.cloth.open and not game.hands.busy() and not game.build.on and not game.travel.seated \
			and not game.crabs.busy() and not game.postcards.is_open() and game.chores.jobs.is_empty()


func _twice_a_second() -> void:
	_rests -= 0.5
	_cosy_in = maxf(_cosy_in - 0.5, 0.0) if not _room_here().is_empty() else COSY_FIRST
	_bath_in = maxf(_bath_in - 0.5, 0.0) if game.light_now() in Cosy.NIGHT else BATH_FIRST
	_show_egg()
	if not _calm():
		return
	if _here > CALM and Kin.is_due(game.sim, game.clock.now()) and (game.nipper.leaves_room() or Story.on and game.nipper._hush > Nipper.ROOM):
		Kin.arrive(game.sim, game.clock.now())
		_bring_out(true)
		game.nipper.later_here(say("nipper_came"))
		game.nipper.knows("kin_meet")
		game.save()
		return
	_welcome()
	if _welcomed:
		_tell_news()
		var e := Young.egg(game.sim)
		if is_instance_valid(_egg) and not e.told:
			e.told = true
			game.sim.dirty = true
			var by := Kin.by_uid(game.sim, int(e.parent))
			_lines.append(say("egg", by, {"parent": Kin.called(by)}))
	_mention()
	for uid: int in _shut_off.keys():
		if game.time() - _shut_off[uid] > (TRIES_SOON if _is_awaited(uid) else TRIES_AGAIN):
			_shut_off.erase(uid)
	for one in out.ones:
		var c := one.own
		if not c.met:
			if not _naming and one.node.position.distance_to(game.person.position) < MEETS and not game.walker.is_walking():
				_meet(one)
			continue
		if _busy(one) or _moves(one) or _naming:
			continue
		var bowl := _house("bowl")
		var nest := _house("nest")
		if not bowl.is_empty() and _is_new(c, "bowl", bowl):
			if not bowl.look.get("full", false):  # The first of it comes with the bowl.
				bowl.look.full = true
				game.sim.dirty = true
				_home.refresh()
			_send(one, "drink", bowl)
		elif c.from != "born" and not Story.on and not c.made.has("bowl") and not _sipped.has(int(c.uid)) and not _any_water().is_empty():  # Thirsty is thirsty.
			_sipped[int(c.uid)] = true
			_send(one, "sip", _any_water())
		elif (c.made.has("bowl") or Story.on) and c.name == "" and _here > 6.0 and _lines.is_empty() and game.hud.toast_text() == "":
			_name(c)
		elif not nest.is_empty() and c.from != "born" and c.name != "" and (_is_new(c, "nest", nest) or one.spot != "nest" and _idle[int(c.uid)] > NAP_AFTER):
			_send(one, "nest", nest)
		elif nest.is_empty() and one.spot != "nest" and c.who == "little_one" and _idle[int(c.uid)] > NAP_AFTER and game.story_play.bed().x > -99:
			goes_to_bed()
		elif _here > 9.0 and _rests <= 0.0 and one.spot == "ground" and not Jobs.next(game.sim, c, game.clock.now(), _shut_off).is_empty():
			_rests = 7.0
			_send(one, "job", Jobs.next(game.sim, c, game.clock.now(), _shut_off))
		elif _here > 9.0 and _rests <= 0.0 and one.spot == "ground" and _go_carrying(one):
			_rests = 7.0
		elif _go_bathing(one) or _come_in(one):
			pass
		elif one.spot == "ground" and one.path.is_empty():
			one.range_ = out._reach(one, out.shut)
			if int(c.shared) >= Kin.FOLLOWS and _idle[int(c.uid)] < NAP_AFTER and randf() < 0.05 and one.node.position.distance_to(game.person.position) > 4.0 and not game.walker.is_walking():
				var was: float = _idle[int(c.uid)]
				_send(one, "near")
				_idle[int(c.uid)] = was
	_speak()


## Whoever knows the player best looks up, and a little one comes running. One line for all of them.
func _welcome() -> void:
	if _welcomed or _here < 2.5:
		return
	_welcomed = true
	_tell_news()
	var said := not _lines.is_empty()
	if game.sim.is_first_visit():
		return
	for one in out.ones:
		if one.own.met and int(one.own.shared) >= Kin.RUNS and one.own.name != "" and not _busy(one):
			_send(one, "welcome")
			if not said:
				_lines.append(say("welcome", one.own))
				said = true
	var known := Kin.mine(game.sim).filter(func(c: Dictionary) -> bool:
		return c.from == "settled" and int(c.shared) > 0 and _home.animals.has(c.creature) and _home.animals[c.creature].visible)
	known.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.shared) > int(b.shared))
	for c: Dictionary in known:
		_glad(c.creature)
	if not said and not known.is_empty() and known[0].name != "":
		_lines.append(say("welcome_settled", known[0]))


func _tell_news() -> void:
	for each: Dictionary in Kin.news(game.sim):
		var c := _known(each.uid)
		if not c.is_empty() and Kin.data.say.has(each.what):
			var other := _known(each.thing) if each.what == "job_from" else {}
			if each.what == "job_from" and other.is_empty():  # Whoever it learnt from isn't here.
				continue
			var family := _known(c.parents[0]) if not c.parents.is_empty() else {}
			_lines.append(say(each.what, c, {"thing": Kin.thing_name(game.sim, each.thing), "parent": Kin.called(family) if not family.is_empty() else "",
				"other": Kin.called(other) if not other.is_empty() else ""}))


## One of those this version can tell of, or {}.
func _known(uid: Variant) -> Dictionary:
	var c := Kin.by_uid(game.sim, int(uid))
	return c if Wildlife.all().has(c.get("id")) else {}


## Once, that there is a page for whoever moved in. It says what it is called, too.
func _mention() -> void:
	if _here < 30.0 or game.sim.seen("kin_settled") or not game.nipper.leaves_room() or game.nipper.has_something_to_say():
		return
	for c: Dictionary in Kin.mine(game.sim):
		if c.from == "settled" and c.name != "" and not Kin.is_somebody(c) and _home.animals.has(c.creature) and _home.animals[c.creature].visible:
			game.sim.mark_seen("kin_settled")
			_tell_of_page(c)
			return


func _glad(creature: String) -> void:
	for a: Node in _home.animals[creature].find_children("*", "Node3D", true, false):
		if a is Animal:
			a.glad = 4.2
			a.nature = Kin.nature_of(Kin.settled(game.sim, creature))  # It may have moved in since it was drawn.


func _tell(text: String, seconds := 4.5) -> void:
	game.hud.say(text, seconds)
	game.wildlife._spoke = game.time()


## Whatever is waiting to be said, once nobody else is speaking.
func _speak() -> void:
	if _lines.is_empty() or game.hud.toast_text() != "" or game.nipper.has_something_to_say() or game.nipper.is_talking():
		return
	_tell(_lines.pop_front(), 5.0)
	game.sound.play("chirp")
	game.hud.bump()


# --- Meeting it, and its name -------------------------------------------------------------------------------------


func _meet(one: Critters.One) -> void:
	var c := one.own
	Kin.meet(game.sim, c, game.clock.now())
	var to: Vector3 = game.person.position - one.node.position
	one.yaw = atan2(to.x, to.z)
	one.ease_ = 0.7
	one.given = false
	if Story.on and c.who != "":
		game.sim.mark_seen("story:pocket")
	_tell(StoryJobs.words().first_hour.came if Story.on and c.who != "" else say("came", c), 5.5)
	game.sound.play("arrive")
	game.wildlife._call(one.id, 0.7)
	game.save()


func _name_after(c: Dictionary, seconds: float) -> void:
	_naming = true
	var here: int = game.homes
	await get_tree().create_timer(seconds).timeout
	_naming = false
	if here == game.homes and is_inside_tree() and c.name == "" and _calm():
		_name(c)


## Whoever has a part in the story is called the same in every home, and Nipper is the one who says it first.
func _name(c: Dictionary) -> void:
	if not Kin.is_somebody(c):
		return
	Kin.give_name(game.sim, c, Kin.own_name(c), game.clock.now())
	game.nipper.say(Kin.data.characters[c.who].says)
	game.sound.shimmer(1.6)
	_tell_of_page(c)
	game.save()


func _tell_of_page(c: Dictionary) -> void:
	if not game.sim.seen("kin_page"):
		game.sim.mark_seen("kin_page")
		game.nipper.sometime(say("page", c))


## Another name for somebody, asked for on their page, and then `then`.
func ask_name(c: Dictionary, then: Callable) -> void:
	var names: Array = Kin.names(c)[0] + Kin.names(c)[1]
	names = names.filter(func(n: String) -> bool: return n not in Given.taken(game.sim))
	names.shuffle()
	names.push_front(c.name)  # Whoever only looked can keep the one it has.
	game.hud.open_naming(names.slice(0, 6), func(chosen: String) -> void:
		Kin.give_name(game.sim, c, chosen, game.clock.now())
		game.hud.close()
		then.call(), ["", "What will you call %s?" % ("them" if Kin.is_many(c) else "it")], func() -> void:
			game.hud.close()
			then.call(), c.name)


# --- Touches ------------------------------------------------------------------------------------------------------


## `most` is how near the touch must be: nearer to the animal than to whatever stands beside it.
func tap_home(at: Vector2, most: float) -> bool:
	if not is_instance_valid(out) or not out.visible:
		return false
	var one := out.nearest(_gap.bind(at), most)
	if one == null:
		return false
	_touch(one)
	return true


## How far a touch is from one of them, INF for whoever is inside a closed house.
func _gap(middle: Vector3, at: Vector2) -> float:
	var gap: float = game.screen_gap(middle, at)
	return INF if gap < 60.0 and _home.covers(game.view.global_position, middle) else gap


func _touch(one: Critters.One) -> void:
	var c := one.own
	_idle[int(c.uid)] = 0.0
	if not c.met:
		game.walker.go([one.tile] as Array[Vector2i], true, func() -> void:
			if is_instance_valid(one.node) and not c.met:
				_meet(one))
		return
	if c.who != "" and game.story_play.waits(c.who) and not _busy(one):
		game.known.seek.up_to(one.node, game.story_play.talk.bind(c.who, one.node))
		return
	if one.spot == "nest" and one.asleep:
		_tell(say("asleep", c))
		_get_up(one)
		_send(one, "stroke")
		return
	if _busy(one) and _errand[int(c.uid)].what in ["drink", "nest"]:
		return
	if _loads.has(int(c.uid)):  # Its arms are full, so it is told how well it does and walks on.
		game.buzz(0.2)
		game.wildlife._call(one.id, 0.6)
		if Kin.be_kind(game.sim, c, "stroke"):
			_please(one)
		_tell(say("carrying", c))
		return
	if one.node.position.distance_to(game.person.position) < 1.7 and not _moves(one) and not _home.is_walled(game.walker.tile, one.tile):
		_stroked(one)
	else:
		_send(one, "stroke")


func _stroked(one: Critters.One) -> void:
	var c := one.own
	var person: PersonModel = game.person
	if person.action == "" and not game.walker.is_walking() and one.node.position.distance_to(person.position) < 2.4:
		game.walker._turn_to(one.node.position, 1.0)
		person.action = "pat"
		person.strike = 1.0
		var errand: int = game.walker.errand
		get_tree().create_timer(1.1).timeout.connect(func() -> void:
			if person.action == "pat" and errand == game.walker.errand:
				person.action = "")
	one.node.play("gentle", true)
	one.gentle_left = 3.6
	one.wait = 4.5
	one.again = 20.0
	one.ease_ = 1.0
	game.buzz(0.2)
	game.wildlife._call(one.id, 0.6)
	if Kin.be_kind(game.sim, c, "stroke"):
		_please(one)
	game.pastimes.wool_came(Fleece.stroke(game.sim, c, game.clock.now()))
	if not c.made.has("bowl") and c.from != "born":
		var any := _any_water()
		if not _house("bowl").is_empty():
			_send(one, "drink", _house("bowl"))
		elif Kin.stands(game.sim, "bowl"):
			_tell(say("again_shut", c))
		elif any.is_empty():
			_tell(say("again", c))
		else:
			_send(one, "sip", any)
	else:
		_tell(say("stroke", c), 4.0)
	if c.met:
		_offer(one.node, c)


## Something it had asked for.
func _please(one: Critters.One) -> void:
	game.crabs.sparkle(one.middle() + Vector3(0, 0.3, 0))
	game.sound.shimmer(1.4)
	game.hud.bump()


## One of those with a place of its own. Returns whether something was said about it.
func touch_settled(creature: String) -> bool:
	var c := Kin.settled(game.sim, creature)
	if c.is_empty():
		return false
	var first: bool = not c.done
	Kin.be_kind(game.sim, c, "stroke")
	_glad(creature)
	_offer(_home.animals[creature], c)
	if c.name == "":
		return false
	if not first:
		return false
	game.wildlife.touched(creature)
	_tell(say_glad(c))
	return true


## What a finger held on one of those who go about here brings, or an empty Callable: what there is to say about its kind, and
## food and clothes beside it.
func held_at(at: Vector2) -> Callable:
	if not is_instance_valid(out) or not out.visible:
		return Callable()
	var one := out.nearest(_gap.bind(at), minf(game.REACH * 0.75, game.hands.gap_to_thing - 12.0))
	if one == null or not one.own.met or _busy(one) or one.asleep or not game.wildlife.naming.is_on(one.node, at):
		return Callable()
	return func() -> void:
		game.sim.mark_seen("held_animal")
		if game.wildlife._meet_up_close(one, out, one.own.name):
			_offer(one.node, one.own)


func _offer(node: Node3D, c: Dictionary) -> void:
	game.arrange.beside_somebody(node, "kin:%d" % int(c.uid), "animal:%d" % int(c.uid))


## The same for one with a place of its own, if it lives here.
func offer_settled(creature: String) -> void:
	var c := Kin.settled(game.sim, creature)
	if not c.is_empty():
		_offer(_home.animals[creature], c)


func say_glad(c: Dictionary) -> String:
	return (Kin.data.settled[c.creature].glad as String).format({"name": c.name})


## Whoever of them is at one of these points on the screen, as in core/kin.gd, or {}: those that go about, then those with a
## place of their own. For anything held out and let go over an animal.
func who_at(points: Array) -> Dictionary:
	if _is_elsewhere():
		return game.housemates.who_at(points)
	if game.mode != game.Mode.HOME or not is_instance_valid(out) or not out.visible:
		return {}
	for where: Vector2 in points:
		var one := out.nearest(_gap.bind(where), 46.0)
		if one != null and one.own.met:
			return one.own
		for id: String in _home.animals:
			var c := Kin.settled(game.sim, id)
			if not c.is_empty() and _home.animals[id].visible and game.screen_gap(_home.animal_middle(id), where) < 42.0:
				return c
	return {}


## How far the one that something was let go over is from it, or INF.
func gap_to(at: Vector2, finger: Vector2) -> float:
	var c := {} if _is_elsewhere() else who_at([at, finger])
	if c.is_empty():
		return INF
	var one := _one_of(int(c.uid))
	var middle: Vector3 = one.middle() if one != null else _home.animal_middle(c.creature)
	return minf(game.screen_gap(middle, at), game.screen_gap(middle, finger))


## Something picked was let go over one of them. Returns whether it was meant for it.
func fed(plant: String, at: Vector2, finger: Vector2) -> bool:
	if _is_elsewhere():
		return game.housemates.fed(plant, at, finger)
	var c := who_at([at, finger])
	if c.is_empty():
		return false
	_eat(c, plant, _one_of(int(c.uid)))
	return true


func _eat(c: Dictionary, plant: String, one: Critters.One = null) -> void:
	var how := Kin.feed(game.sim, c, plant, game.clock.now())
	if how == "":
		return
	var gift: String = game.content.plants[plant].gift
	_tell(say("eats" if how == "likes" and one != null else how, c, {"gift": gift}), 5.0)
	if how == "not_that":
		return
	if one != null:
		_idle[int(c.uid)] = 0.0
		if one.spot == "nest":
			_get_up(one)
		elif not _busy(one):
			out._do(one, "habit", 6.0)
			one.again = 14.0
			one.given = true
	else:
		_glad(c.creature)
	game.wildlife._call(c.id, 0.7)
	if how == "favourite":
		game.sound.shimmer(2.2)
		game.nipper.well_done()
	if one != null and how != "likes":
		_please(one)
	game.save()


# --- Small jobs ---------------------------------------------------------------------------------------------------


## The player has picked or watered something at home, and whoever goes about there may have watched.
func saw(job: String) -> void:
	if not is_instance_valid(out) or not out.visible:
		return
	var c := Jobs.watched(game.sim, job)
	if c.is_empty():
		return
	_lines.append(say("learnt_" + job if c.job == job or job == "pick" else "learnt_%s_too" % job, c))
	var one := _one_of(int(c.uid))
	if one != null:
		_please(one)
	game.save()


func _worked(one: Critters.One, plant: Dictionary) -> void:
	var c := one.own
	var now: float = game.clock.now()
	if plant.is_empty() or int(Jobs.next(game.sim, c, now).get("uid", -1)) < 0 or game.chores.has(int(plant.uid)):
		return
	if c.job == "pick" and game.take_ripe(plant):
		Jobs.did(game.sim, c)
	elif c.job == "water" and game.sim.care(plant, now):
		Jobs.did(game.sim, c)
		game.drip(_home.things[int(plant.uid)].global_position)
		game.sound.effect("water", 1.3, 0.3)
		_home.refresh()
		_home.pop(int(plant.uid), 0.12)
	one.again = 6.0


## Sets off for something to carry, if there is anything. What it is about is on its errand as {machine, to, way, of, n}.
func _go_carrying(one: Critters.One) -> bool:
	var but := _shut_off.duplicate()
	for job: Dictionary in _errand.values():
		if job.has("machine"):
			but[job.machine] = true
	var what := Jobs.next_load(game.sim, one.own, game.clock.now(), but)
	if what.is_empty() or _is_at(int(what.machine.uid)):
		return false
	var store := Jobs.storehouse(game.sim, _shut_off)
	var goes_in: bool = what.way == "in"
	_send(one, "fetch", store if goes_in else what.machine)
	_errand[int(one.own.uid)].merge({"machine": int(what.machine.uid), "to": int(what.machine.uid) if goes_in else int(store.get("uid", -1)), "way": what.way, "of": what.of, "n": what.n})
	return true


## Whether somebody is on the way to what this machine has done, or soon will be.
func fetches(machine: int) -> bool:
	if not is_instance_valid(out) or not out.visible or game.rooms.on() or _shut_off.has(machine):
		return false
	return out.ones.any(func(one: Critters.One) -> bool:
		if _errand.get(int(one.own.uid), {}).get("machine", -1) == machine:
			return true
		var what := Jobs.next_load(game.sim, one.own, game.clock.now())
		return not what.is_empty() and what.way == "out" and int(what.machine.uid) == machine)


func _is_at(machine: int) -> bool:
	return game.furniture.sets.yard.is_at(machine)


## It is where the load is. What a machine has done is the player's from now on, whatever becomes of the walk, and what is to
## go into one stays theirs until it is there.
func _picked_up(one: Critters.One, job: Dictionary) -> void:
	var machine: Dictionary = game.sim.by_uid(job.machine)
	if machine.is_empty() or _is_at(job.machine) or not Jobs.has_time(one.own):
		return
	if job.way == "out":
		if Refine.collect(game.sim, machine, game.clock.now()) == 0:
			return
		Jobs.did(game.sim, one.own)
		_home.refresh()
		game.save()
	elif Jobs.spare(game.sim, machine) == 0:
		return
	_load_up(one, job.of)
	game.sound.effect("place", 1.2, 0.4)
	_send(one, "bring", game.sim.by_uid(job.to) if job.to >= 0 else {})
	_errand[int(one.own.uid)].merge({"machine": job.machine, "to": job.to, "way": job.way, "of": job.of, "n": job.n})


func _set_down(one: Critters.One, job: Dictionary) -> void:
	var load_: Node3D = _loads.get(int(one.own.uid))
	_loads.erase(int(one.own.uid))
	var how := "in"
	if job.way == "in":
		var machine: Dictionary = game.sim.by_uid(job.machine)
		if not _is_at(job.machine) and not machine.is_empty() and Refine.fill(game.sim, machine, mini(job.n, Jobs.spare(game.sim, machine)), game.clock.now()) > 0:
			Jobs.did(game.sim, one.own)
			game.furniture.sets.yard.goes_in(machine)
			_home.refresh()
			game.save()
		else:
			how = ""
	elif job.to >= 0:
		how = "out"
		game.sound.effect("place", 1.0, 0.6)
		_home.pop(job.to, 0.04, false)
	else:
		how = "you"
		if is_instance_valid(load_):
			load_.reparent(game)
			game.into_satchel(load_, load_.queue_free)
			load_ = null
	if is_instance_valid(load_):
		load_.queue_free()
	if how != "" and not game.sim.seen("told:carries_" + how):
		game.sim.mark_seen("told:carries_" + how)
		_tell(say("carries_" + how, one.own, {"of": game.words.home.stuff_where.what[job.of]}), 5.0)


## On its head, where it can be seen to be careful.
func _load_up(one: Critters.One, of: String) -> void:
	var on := Node3D.new()
	one.node.add_child(on)
	game.look.put_mesh(game.furniture.sets.yard.load_of(of), on)
	var seat: Array = _head_of(one)
	on.scale = Vector3.ONE * clampf(float(seat[2]) * 5.4, 0.24, 0.54)
	on.set_meta("of", of)
	_loads[int(one.own.uid)] = on


## The line for a hat on one of these: [joint, place, how wide the head is].
static func _head_of(one: Critters.One) -> Array:
	return Outfit.SEATS.get(one.id, {}).get("head", ["head", Vector3(0, one.size * 0.6, 0), 0.05])


## It goes where the head goes and stays level, on top of a hat if there is one. Whoever was called away has put it down.
## Nothing is lost by that.
func _mind_loads() -> void:
	for uid: int in _loads.keys():
		var one := _one_of(uid)
		if _errand.get(uid, {}).get("what", "") != "bring" or one == null or not is_instance_valid(_loads[uid]):
			if is_instance_valid(_loads[uid]):
				_loads[uid].queue_free()
			_loads.erase(uid)
			continue
		var seat := _head_of(one)
		var high := float(seat[2]) * (0.75 if Wardrobe.on(game.sim, Kin.key(one.own)).has("head") else 0.42)
		if one.node.names.has(seat[0]):
			_loads[uid].global_position = one.node.spot(one.node.names[seat[0]], seat[1] + Vector3(0, high - 0.012, -0.02))


# --- The bowl and the nest ----------------------------------------------------------------------------------------


## Fresh water, for whoever drinks from it.
func at_bowl(uid: int) -> void:
	if _is_elsewhere():
		game.housemates.at_bowl(uid)
		return
	var bowl: Dictionary = game.sim.by_uid(uid)
	if not bowl.get("look") is Dictionary:
		return
	var thirsty: bool = out.ones.any(func(one: Critters.One) -> bool: return one.own.met and Kin.wish(game.sim, one.own) == "water")
	if bowl.look.get("full", false) and not thirsty:  # A bowl that was in the satchel overnight is still full, and stale.
		_tell(say("full"))
		return
	bowl.look.full = true
	game.sim.dirty = true
	game.person.action = "splash"
	game.sound.play("water")
	game.drip(_home.things[uid].global_position + Vector3(0, 0.25, 0))
	_home.refresh()
	_home.pop(uid, 0.08, false)
	get_tree().create_timer(1.1).timeout.connect(func() -> void:
		if game.person.action == "splash":
			game.person.action = "")
	var comes: Critters.One = null
	for one in out.ones:
		if one.own.met and one.own.made.has("bowl") and not House.is_up(Sim.tile_of(bowl)):
			comes = one
			_send(one, "drink", bowl)
			if Kin.be_kind(game.sim, one.own, "water"):
				_please(one)
	_tell(say("fill", comes.own) if comes else say("fill_nobody" if not House.is_up(Sim.tile_of(bowl)) else "upstairs", {}, {"thing": "bowl"}))


## Something has been set down on a floor above. Once, it is said that a bowl, a nest or a shell for those who can't climb
## stairs is no use there.
func set_down_upstairs(thing: Dictionary) -> void:
	var what: String = {Kin.HOUSE.bowl: "bowl", Kin.HOUSE.nest: "nest"}.get(thing.id, "shell" if thing.id in Crabs.SHELLS else "")
	if what == "" or game.sim.seen("kin_stairs") or what == "shell" and game.sim.crabs.out().is_empty() or int(Young.nest(game.sim).get("uid", -1)) == int(thing.uid):
		return
	game.sim.mark_seen("kin_stairs")
	_tell(say("upstairs", {}, {"thing": what}), 5.5)


func at_nest(uid: int) -> void:
	if _is_elsewhere():
		game.housemates.at_nest(uid)
		return
	if not Young.egg(game.sim).is_empty() and int(Young.nest(game.sim).get("uid", -1)) == uid:
		_warm(uid)
		return
	if House.is_up(Sim.tile_of(game.sim.by_uid(uid))):
		_tell(say("upstairs", {}, {"thing": "nest"}))
		return
	for one in out.ones:
		if one.spot == "nest" and int(one.seat.get("uid", -1)) == uid:
			_tell(say("sleeping", one.own))
			return
	_tell(say("empty_nest"))


func _warm(uid: int) -> void:
	var e := Young.egg(game.sim)
	e.told = true
	var first := Young.warm(game.sim)
	_tell(say("warm_again" if not first else ("warm" if int(e.days) == 0 else "warm_move")), 5.0)
	game.buzz(0.2)
	if first:
		game.crabs.sparkle(_home.things[uid].global_position + Vector3(0, 0.4, 0))
		game.sound.shimmer(1.4)
	if is_instance_valid(_egg):
		var t := _egg.create_tween()
		for way: float in [0.16, -0.12, 0.06, 0.0]:
			t.tween_property(_egg, "rotation:z", way * (0.3 if game.less_motion() else 1.0), 0.16).set_trans(Tween.TRANS_SINE)
	game.save()


## What lies in the nest, drawn when it comes and taken away when it has hatched.
func _show_egg() -> void:
	var e := Young.egg(game.sim)
	var nest := Young.nest(game.sim) if not e.is_empty() else {}
	var under: Node3D = _home.things.get(int(nest.get("uid", -1)))
	if under == null or is_instance_valid(_egg) and _egg.get_parent() != under:
		if is_instance_valid(_egg):
			_egg.queue_free()
		_egg = null
	if under == null or is_instance_valid(_egg):
		return
	var id: String = Kin.by_uid(game.sim, int(e.parent)).get("id", "")
	_egg = Node3D.new()
	under.add_child(_egg)
	_egg.position.y = PotteryModels.filled_to(Kin.HOUSE.nest, nest.look) + 0.02
	game.look.put_mesh(_eggs(id), _egg)


## One egg, or for a frog a heap of them in foam.
static func _eggs(id: String) -> ArrayMesh:
	var m := MeshKit.new(5)
	if id == "tree_frog":
		m.ball(Vector3(0, 0.035, 0), Vector3(0.20, 0.075, 0.19), Color("eef3ec"), 16, 8, 0.10)
		for i in 9:
			var a := i * 2.4
			m.ball(Vector3(cos(a) * 0.045 * sqrt(i), 0.095 - 0.004 * i, sin(a) * 0.045 * sqrt(i)), 0.034, Color("4d6a58").lerp(Color("8fb39a"), 0.12 * (i % 4)), 9, 7)
		return m.mesh()
	var shell := Color("f3ead6") if id == "water_dragon" else Color("cfe3e6")
	m.ball(Vector3(0, 0.125, 0), Vector3(0.105, 0.140, 0.105), shell, 18, 12)
	for i in 16:  # Speckles, more of them towards the wide end.
		var a := i * 2.4
		var up := -0.75 + 1.4 * pow(i / 16.0, 1.4)
		var r := sqrt(1.0 - up * up)
		m.ball(Vector3(cos(a) * r * 0.103, 0.125 + up * 0.138, sin(a) * r * 0.103), 0.007 + 0.004 * (i % 3), Color("a9825c"), 6, 4)
	return m.mesh()


# --- For Nipper and the book --------------------------------------------------------------------------------------


## Where the one who wants something is, for Nipper to show.
func tile() -> Vector2i:
	var one := _who_wants()
	return one.tile if one else game.walker.tile


## Where it is this moment, for the view to go along with. Its tile is a whole step ahead of it or behind.
func stands() -> Vector3:
	var one := _who_wants()
	return one.node.global_position if one and one in out.ones else game.home.to_global(game.home.tile_middle(tile()))


func _who_wants() -> Critters.One:
	for one in out.ones + out._coming if is_instance_valid(out) else []:
		if Kin.wish(game.sim, one.own) != "":
			return one
	return null


## Nodes the player's own person may look at.
func seen() -> Array:
	return out.ones.map(func(one: Critters.One) -> Node3D: return one.node) if is_instance_valid(out) and out.visible else []


func open_page(uid := -1) -> void:
	game.hud.close()
	game.sound.effect("page", 1.0, 0.8)
	page = KinBook.new(game.crabs, game.hud._safe, KinBook.MINE)
	game.crabs.book = page
	game.hud.show_page(page)
	if uid >= 0:
		page.show_one(uid)
