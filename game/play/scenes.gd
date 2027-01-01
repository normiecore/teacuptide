class_name ScenePlay
extends Node
## Acts out the scenes of core/scenes.gd. The view, the walking and every touch stay the player's: words come up over the heads
## of those who say them, and low on the screen while those are out of sight. A scene stops while the player talks to somebody
## or has a page open, and goes on after. If they walk away from it, everybody goes back to where they were and it plays from
## its beginning another time. It counts as seen once its last step has been.
##
## Its steps, one after another:
##   {"who": id, "says": words}             over their head, for as long as it takes to read
##   {"who": id, "goes": [[x, y], ...]}     tiles for people, and points in tiles for animals, with `pace` for how fast
##   {"who": id, "looks": id, "you" or [x, y]}  turns there, `for` so many seconds. The scene goes on meanwhile
##   {"who": id, "does": what}              for people a gesture or an action of theirs, for animals what they can play, `for` seconds
##   {"who": id, "sinks": metres}           into the ground, and back out of it when the scene is over
##   {"who": id, "gathers": thing}          the four small crabs at home go and stand beside something the player has built
##   {"puts": id}                           one of Scenes.things is there from now on
##   {"wait": seconds}
## An extra without a model is a voice: whatever is there, such as an echo, says it.
## "meanwhile": true goes on to the next step at once.

signal stepped(id: String, step: int)  ## A scene has come to a step, the first one too. -1 is over, or given up.

const NEAR := 11.0  ## Metres from the first of `with` at which it begins.
const FAR := 17.0
const HOMELY := 480.0  ## Seconds at home, without going ashore, until Nipper has heard something. It waits under his three dots.
const GONE := 4.0  ## Seconds out there before it is given up.
const FIRST := 1.2  ## Seconds of quiet before anything begins, so that the player has had a look round.
const GAP := 0.35  ## Between one line and the next.
const TURN := 7.0

var game: Node
var now := {}  ## The scene that is on, or {}.
var _step := -1
var _keeps := true
var _left := 0.0  ## Seconds that the step still takes.
var _waits_for := {}  ## Who has to arrive before the next step.
var _saying := ""
var _quiet := 0.0
var _off := 0.0
var _look_in := 0.0
var _at_home := 0.0
var _walkers := {}  ## People who go somewhere in it: {who: [Walker, from, was moved]}.
var _busy := {}  ## Who is doing something: {who: seconds left}.
var _looks := {}  ## {who: [at whom, seconds left]}.
var _spots: NeighbourSpots  ## The extras of the place the player is in.
var _has: MeshInstance3D  ## What they have brought.
var _lies: MeshInstance3D  ## What lies about.
var _lying := []  ## The same as in Scenes.things.
var _put := []  ## What a scene that is on has put out.
var _found := []  ## What has changed there since the player was last here, for a scene that is still to come.
var _came_to := ""  ## Where that was looked up.
var _led := {}  ## Animals with a name who are in it, and what they were at: {who: {live, acts, act, yaw, tile}}.
var _voices := {}  ## Whoever is only heard: {who: Node3D}.
var _sunk := {}  ## {who: [height of their feet, how deep, how deep they are going]}.
var _put_for := []
var _said_of := {}  ## Which of their words comes next.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	game.sim.happened.connect(func(kind: String, id: String) -> void: Scenes.happened(game.sim, kind, id))


func place() -> String:
	if game.shore:
		return game.sim.here()
	return "home" if game.mode == game.Mode.HOME and not game.rooms.on() else ""


func step(dt: float) -> void:
	_at_home = 0.0 if game.shore else _at_home + dt if game.mode == game.Mode.HOME else _at_home
	if _at_home > HOMELY and _is_free():
		_at_home = 0.0
		var n := Scenes.news(game.sim)
		if not n.is_empty():
			Scenes.saw(game.sim, n.id)
			game.nipper.sometime(n.say)
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 0.5
		_put_out()
	if is_instance_valid(_spots):
		_spots.step(dt, Vector3(99, 0, 99))
	_move(dt)
	if now.is_empty():
		_quiet = _quiet + dt if _is_free() and not game.close.is_on() else 0.0
		if _quiet > FIRST and _look_in == 0.5:
			var s := Scenes.next(game.sim, place(), func(who: String) -> bool: return node_of(who) != null and not (who == "bartle" and FerryHouse.meets(game.sim)))  # He has gone to stand somewhere else.
			if not s.is_empty() and _gap(s) < NEAR:
				begin(s)
		return
	if place() != now.place or not now.with.all(func(who: String) -> bool: return node_of(who) != null):
		stop()
		return
	_off = _off + dt if _gap(now) > FAR else 0.0
	if _off > GONE:
		stop()
		return
	if not _is_free():
		return
	_left -= dt
	if _left <= 0.0 and _may_go_on() and _waits_for.keys().all(func(who: String) -> bool: return not _goes(who)):
		_next()


## Whether nothing else has the player's attention. They may walk about.
func _is_free() -> bool:
	return game.mode in [game.Mode.SHORE, game.Mode.HOME] and not game.hud.is_open() and not game.hud.cloth.open and not game.hud.framing and not game.close.is_on() \
			and not game.hands.busy() and not game.together.away.on() and not game.crabs.busy() and not game.crab_is_moving() \
			and not game.moving_day.on  # They are carrying things then.


## Nobody talks over words that are still being read. Walking and looking can go on under them.
func _may_go_on() -> bool:
	var s: Dictionary = now.steps[_step + 1] if _step + 1 < now.steps.size() else {}
	return not s.has("says") or game.hud.toast_text() in ["", _saying]


## Whether somebody with a name does as a scene says just now, and not as their day has it.
func leads(who: String) -> bool:
	return _led.has(who)


## Whether somebody is in a scene that is on, and so isn't waiting to be asked anything.
func has(node: Node3D) -> bool:
	return not now.is_empty() and now.with.any(func(who: String) -> bool: return node_of(who) == node)


func _gap(s: Dictionary) -> float:
	var node := node_of(s.with[0])
	return node.global_position.distance_to(game.person.global_position) if node else INF


## Somebody who is there now: one of the people, an animal with a name, or an extra. null if they aren't.
func node_of(who: String) -> Node3D:
	if is_instance_valid(_spots) and _spots.has(who):
		return _spots.ones[who].node
	if is_instance_valid(_voices.get(who)):
		return _voices[who]
	var there: Variant = null
	if game.shore == null and Residents.LINE.has(who):
		there = game.home.crablets().one(who) if game.home.crablets() else null
	elif Folk.people().has(who):
		there = game.shore.people.get(who) if game.shore else game.islanders.seated.get(who)
	elif Named.all().has(who):
		there = game.whereabouts.node_of(who)
	return there if is_instance_valid(there) and (there as Node3D).is_visible_in_tree() else null


# --- Going through it -------------------------------------------------------------------------------------------------


## `at` is the step it starts from, for somebody who comes in on one that is already on. With
## `keeps` off it is only shown: nothing is noted in the home, whoever's scene it is.
func begin(s: Dictionary, at := 0, keeps := true) -> void:
	_keeps = keeps
	now = s
	_step = at - 1
	_left = 0.0
	_off = 0.0
	_waits_for.clear()


## Given up, or over: whoever was sent somewhere goes back.
func stop() -> void:
	if now.is_empty():
		return
	stepped.emit(now.id, -1)
	now = {}
	_quiet = 0.0
	if _saying != "" and game.hud.toast_text() == _saying:
		game.hud.hush()
	_saying = ""
	for who: String in _looks.keys():
		_look_away(who)
	for who: String in _busy:
		_let_be(who)
	_busy.clear()
	for who: String in _walkers:
		_walkers[who][0].go([_walkers[who][1]] as Array[Vector2i], false)
	for who: String in _sunk:
		_sunk[who][2] = 0.0
	for who: String in _led.keys():
		_give_back(who)
	_put.clear()
	_look_in = 0.0
	_put_for = []  # Those who only stand about are sent home by _put_out.


func _next() -> void:
	_waits_for.clear()
	_step += 1
	if _step >= now.steps.size():
		if _keeps:
			Scenes.saw(game.sim, now.id)
			game.save()
		stop()
		return
	stepped.emit(now.id, _step)
	var s: Dictionary = now.steps[_step]
	_left = float(s.get("wait", 0.0))
	var who: String = s.get("who", "")
	if s.has("says"):
		_saying = game.islanders.fill(s.says)
		var takes: float = (1.5 + _saying.length() * 0.055) * maxf(1.0, Paper.text)
		game.hud.say(_saying, takes, _name(who), false, [], _head.bind(who))
		_left = takes + GAP
	elif s.has("puts"):
		_put.append(s.puts)
		_lay_out(game.ashore.part())
	elif s.has("sinks"):
		if not _sunk.has(who):
			_sunk[who] = [node_of(who).position.y, 0.0, 0.0]
		_sunk[who][2] = float(s.sinks)
		_left = 1.2
	elif s.has("gathers"):
		_gather(who, s.gathers)
	elif s.has("goes"):
		_send(who, s.goes, float(s.get("pace", 1.0)))
		_waits_for[who] = true
	elif s.has("looks"):
		_looks[who] = [s.looks, float(s.get("for", 3.0))]
	elif s.has("does"):
		_do(who, s.does)
		_busy[who] = float(s.get("for", 2.0))
		_left = _busy[who]
	if s.get("meanwhile", false):
		_left = 0.0
		_waits_for.clear()


func _name(who: String) -> String:
	for e: Dictionary in _put_for:
		if e.id == who and e.has("name"):
			return e.name
	return Folk.called(who, game.sim) if Folk.people().has(who) else str(Named.about(who).name) if Named.all().has(who) else ""


## Where the words over somebody go, or Vector2.INF while their head can't be seen.
func _head(who: String) -> Vector2:
	return over(node_of(who))


## The same for words that stay a while, when whoever says them may be drawn again or go in the meantime.
func above(node: Node3D) -> Callable:
	var id := node.get_instance_id()
	return func() -> Vector2: return over(instance_from_id(id) as Node3D if is_instance_id_valid(id) else null)


func over(node: Node3D) -> Vector2:
	if node == null:
		return Vector2.INF
	var at: Vector3 = node.face() + Vector3(0, 0.42, 0) if node is PersonModel else node.global_position + Vector3(0, 0.55, 0)
	if game.view.is_position_behind(at):
		return Vector2.INF
	var on: Vector2 = game.view.unproject_position(at)
	return on if game.get_viewport().get_visible_rect().grow(-12.0).has_point(on) else Vector2.INF


func _looked_at(what: Variant) -> Variant:
	if what is Array:
		return game.ashore.part().to_global(_point(what)) if game.shore else null  # The player may have just left.
	var node: Node3D = game.person if what == "you" else node_of(what)
	return node.global_position if node else null


func _look_away(who: String) -> void:
	_looks.erase(who)
	var node := node_of(who)
	if node and node.get_parent() is NeighbourSpots:
		(node.get_parent() as NeighbourSpots).let_go(who)


func _send(who: String, to: Array, pace: float) -> void:
	var node := node_of(who)
	_look_away(who)
	if node is PersonModel:
		if game.shore == null:
			return
		if not _walkers.has(who):
			var from: Vector2i = game.shore.spot(who)
			var w := Walker.new(node as PersonModel)
			var turned := node.rotation.y
			w.enter(from, game.shore.at, func(t: Vector2i) -> bool: return (game.shore.can_walk(t) or t == from) and t != game.walker.tile)
			node.rotation.y = turned
			w.pace = 0.5
			_walkers[who] = [w, from, game.shore.moved.get(who)]
			game.shore.led[who] = true
		var tile := Vector2i(int(to[-1][0]), int(to[-1][1]))
		_walkers[who][0].go([tile] as Array[Vector2i], false)
		game.shore.moved[who] = tile
	elif node.get_parent() is NeighbourSpots:
		var s := node.get_parent() as NeighbourSpots
		if s != _spots:  # Somebody with a name walks round things, as on any day.
			_lead(who)
			s.go(who, Vector2i(int(to[-1][0]), int(to[-1][1])), Callable(), pace)
		else:
			s.along(who, to.map(_point), "go", NeighbourSpots.NOWHERE, Callable(), pace)


func _lead(who: String) -> void:
	var one := _one(who)
	if one == null or _led.has(who) or one.node.get_parent() == _spots:
		return
	_led[who] = {"live": one.live, "acts": one.acts, "act": one.act, "yaw": one.yaw, "tile": one.tile}
	one.live = Callable()
	one.acts = []
	one.act = ""


## Back to their own day, and to where it had them.
func _give_back(who: String) -> void:
	var was: Dictionary = _led[who]
	_led.erase(who)
	var one := _one(who)
	if one == null:
		return
	if one.tile != was.tile and was.tile != NeighbourSpots.NOWHERE:
		(one.node.get_parent() as NeighbourSpots).go(who, was.tile)
	one.live = was.live
	one.acts = was.acts
	one.act = was.act
	one.yaw = was.yaw


func _one(who: String) -> NeighbourSpots.One:
	var node := node_of(who)
	return (node.get_parent() as NeighbourSpots).ones.get(who) if node and node.get_parent() is NeighbourSpots else null


## In front of the thing, or as near to it as four small crabs can stand in a row.
func _gather(who: String, thing: String) -> void:
	for item: Dictionary in game.sim.state.home.items:
		if item.id == thing:
			if game.home.crablets().come_to(Sim.tile_of(item) + Vector2i(1, int(game.content.objects[thing].size[1]))):
				_waits_for[who] = true
			return


## A point given in tiles, on the ground of the place.
func _point(at: Array) -> Vector3:
	var area: Shore = game.ashore.part()
	var p := Vector3(float(at[0]) - 7.5, 0, float(at[1]) - 7.5)
	return Vector3(p.x, area.floor_at(p.x, p.z), p.z)


func _goes(who: String) -> bool:
	if _walkers.has(who):
		return _walkers[who][0].is_walking()
	if game.shore == null and Residents.LINE.has(who):
		return game.home.crablets() != null and game.home.crablets().is_marching()
	var one := _one(who)
	return one != null and one.is_busy()


func _do(who: String, what: String) -> void:
	var node := node_of(who)
	if node is PersonModel:
		if what == "eat":
			(node as PersonModel).eating = 1.0
		elif PersonModel.GESTURE_FOR.has(what):
			(node as PersonModel).play(what)
		else:
			(node as PersonModel).action = what
	elif _one(who):
		_lead(who)
		if what == "eat":
			_one(who).node.sip()
		else:
			_one(who).act = what


func _let_be(who: String) -> void:
	var node := node_of(who)
	if node is PersonModel:
		(node as PersonModel).eating = 0.0
		(node as PersonModel).action = ""
	elif _one(who):
		_one(who).act = ""


## Whoever is on the way, doing something or looking at somebody.
func _move(dt: float) -> void:
	for who: String in _busy.keys():
		_busy[who] -= dt
		if _busy[who] <= 0.0:
			_busy.erase(who)
			_let_be(who)
	for who: String in _looks.keys():
		_looks[who][1] -= dt
		var node := node_of(who)
		var to: Variant = _looked_at(_looks[who][0])
		if node and to != null and _looks[who][1] > 0.0 and not _goes(who):
			var way: Vector3 = to - node.global_position
			if node is PersonModel:
				(node as PersonModel).look_at_point(to + Vector3(0, 1.1 if _looks[who][0] is String and (_looks[who][0] == "you" or Folk.people().has(_looks[who][0])) else 0.3, 0), 0.3)
				node.global_rotation.y = lerp_angle(node.global_rotation.y, atan2(way.x, way.z), 1.0 - exp(-dt * TURN))
			elif node.get_parent() is NeighbourSpots:
				(node.get_parent() as NeighbourSpots).hold(who, atan2(way.x, way.z) - (node.get_parent() as Node3D).global_rotation.y)
		else:
			_look_away(who)
	for who: String in _sunk.keys():
		var down: Array = _sunk[who]
		var body := node_of(who)
		down[1] = move_toward(down[1], down[2], dt * (0.16 if down[2] > 0.0 else 0.6))
		if body:
			body.position.y = down[0] - down[1]
		if down[2] <= 0.0 and down[1] <= 0.0 or body == null:
			_sunk.erase(who)
	for who: String in _walkers.keys():
		var each: Array = _walkers[who]
		var w: Walker = each[0]
		if not is_instance_valid(w.person) or game.shore == null or game.shore.people.get(who) != w.person:
			_walkers.erase(who)
			continue
		w.step(dt)
		if now.is_empty() and not w.is_walking():  # Back again.
			if each[2] == null:
				game.shore.moved.erase(who)
			else:
				game.shore.moved[who] = each[2]
			game.shore.led.erase(who)
			_walkers.erase(who)


## For friends who are down there: who only stands about in `place`, and where they belong.
func bystanders(part: Shore) -> NeighbourSpots:
	return _spots if is_instance_valid(_spots) and _spots.get_parent() == part else null


func standing() -> Array:
	return _put_for


func lying(part: Shore) -> Array:
	return _lying if is_instance_valid(_lies) and _lies.get_parent() == part else []


# --- Those who only stand about -----------------------------------------------------------------------------------------


func _put_out() -> void:
	var here: Shore = game.ashore.part() if game.shore else game.ashore.land() if not game.together.away.on() else null
	if now.is_empty():
		if _came_to != place():
			_came_to = place()
			_found = Scenes.finds(game.sim, _came_to)
		_lay_out(here)
	if here == null or is_instance_valid(_spots) and _spots.get_parent() != here:
		if is_instance_valid(_spots):
			_spots.queue_free()
		_spots = null
		_has = null
		_put_for = []
		if here == null:
			return
	var want := Scenes.extras(game.sim, here.place)
	if not now.is_empty() or want == _put_for:
		return
	if want.is_empty() and not is_instance_valid(_spots):
		return
	if not is_instance_valid(_spots):
		_spots = NeighbourSpots.new()
		here.add_child(_spots)
		_spots.build(game.look, here.at, here.can_walk)
	_put_for = want
	for id: String in _spots.ones.keys():
		if not want.any(func(e: Dictionary) -> bool: return e.id == id):
			_spots.take_away(id)
	for e: Dictionary in want:
		var x := float(e.at[0]) - 7.5
		var z := float(e.at[1]) - 7.5
		var to := Vector3(x, here.floor_at(x, z), z)
		if _spots.has(e.id) and game.shore == here:  # They walk over, since the player may be looking.
			var one: NeighbourSpots.One = _spots.ones[e.id]
			one.yaw = float(e.yaw)
			if one.node.position.distance_to(to) > 0.05:
				_spots.along(e.id, [to], "go", NeighbourSpots.NOWHERE, Callable(), 2.0)
		elif e.model == "":
			if is_instance_valid(_voices.get(e.id)):
				continue
			var voice := Node3D.new()
			_spots.add_child(voice)
			voice.position = to + Vector3(0, 1.2, 0)
			_voices[e.id] = voice
		else:
			var a := Regulars.make(game.look, e.model, int(e.kind))
			_spots.add_child(a)
			var one := _spots.put(e.id, to, float(e.yaw), a)
			one.mine = true
			one.acts = e.get("acts", [])
			a.set_meta("no_shadow", true)
	if is_instance_valid(_has):
		_has.queue_free()
	_has = lay_down(game.look, want, here, _spots)


## What each has brought lies beside its place. All of it is one drawing.
static func lay_down(look: Look, want: Array, here: Shore, on: Node3D) -> MeshInstance3D:
	var m := MeshKit.new(61)
	for e: Dictionary in want:
		var turn := float(e.get("yaw", 0.0))
		var p := Vector3(float(e.at[0]) - 7.5, 0, float(e.at[1]) - 7.5) + Vector3(cos(turn), 0, -sin(turn)) * 0.24
		p.y = here.floor_at(p.x, p.z)
		match str(e.get("has", "")):
			"pebble": m.ball(p + Vector3(0, 0.035, 0), Vector3(0.075, 0.05, 0.06), Color("9fb0b4"), 9, 5)
			"stick": m.stick(p + Vector3(-0.02, 0.0, -0.05), p + Vector3(0.04, 0.42, 0.05), 0.014, Color("a98a66"), 5)
			"tin":
				m.tube([p, p + Vector3(0, 0.11, 0)], [0.055, 0.055], Color("c4553c"), 9, 1)
				m.tube([p + Vector3(0, 0.11, 0), p + Vector3(0, 0.118, 0)], [0.059, 0.059], Color("d9d2c0"), 9, 1)
	return look.put(m, on)


## Everything the scenes of this place have left lying about, in one drawing. Nobody walks through any of it.
func _lay_out(here: Shore) -> void:
	var want: Array = [] if here == null else Scenes.data.things.get(here.place, []).filter(func(t: Dictionary) -> bool: return t.id in _put or t.id in _found or t in Scenes.things(game.sim, here.place))
	want = want.filter(func(t: Dictionary) -> bool: return t.id in _found or not want.any(func(o: Dictionary) -> bool: return o.id in _found and o.at == t.at))  # An empty bowl stands where the full one did.
	if want == _lying and (want.is_empty() or is_instance_valid(_lies) and _lies.get_parent() == here):
		return
	if is_instance_valid(_lies):
		(_lies.get_parent() as Shore).laid = {}
		_lies.queue_free()
	_lies = null
	_lying = want
	if not want.is_empty():
		_lies = leave(game.look, want, here)


## Draws them in `here`, and closes their tiles.
static func leave(look: Look, want: Array, here: Shore) -> MeshInstance3D:
	var m := MeshKit.new(67)
	for t: Dictionary in want:
		var x := float(t.at[0]) - 7.5
		var z := float(t.at[1]) - 7.5
		SceneThings.draw(m, t.what, Transform3D(Basis(Vector3.UP, float(t.yaw)), Vector3(x, here.floor_at(x, z), z)))
		here.laid[Vector2i(roundi(t.at[0]), roundi(t.at[1]))] = true
	return look.put(m, here)


## How far a touch is from the nearest of them.
func gap(at: Vector2) -> float:
	return _nearest(at)[1]


func _nearest(at: Vector2) -> Array:
	var best := ["", INF]
	if game.shore and is_instance_valid(_spots):
		for id: String in _spots.ones:
			var far: float = game.screen_gap(_spots.middle_of(id), at)
			if far < best[1]:
				best = [id, far]
		if is_instance_valid(_lies):
			for t: Dictionary in _lying:
				var far: float = game.screen_gap(_lies.get_parent().to_global(_point(t.at) + Vector3(0, 0.12, 0)), at)
				if t.has("about") and far < best[1]:
					best = [t.id, far]
	return best


## A touch on one of them: it looks up, and there is a word about it.
func tap(at: Vector2) -> bool:
	var id: String = _nearest(at)[0]
	if id == "":
		return false
	for e: Dictionary in _put_for + _lying:
		if e.id == id:
			var turn := int(_said_of.get(id, 0))
			_said_of[id] = turn + 1
			if e.has("model"):
				_looks[id] = ["you", 3.0]
				game.sound.answer(e.model)
			else:
				game.sound.play("tap")
			game.hud.say((e.about[turn % e.about.size()] as String).trim_prefix(Sayings.TOLD), 4.0)
			return true
	return false
