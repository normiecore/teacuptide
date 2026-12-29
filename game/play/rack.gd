class_name RackPlay
extends Node
## Working the wood rack on Long Sand by touch, whoever minds it, and laying the deck on the flat for Mr Dace. The rules are
## in core/rack.gd and core/deck.gd, and world/rack_view.gd draws them.

const LOOKS := 5.0  ## Seconds between two looks at whether more has come in.
const OFFERS := 900.0  ## Seconds a crab holds out what it found, for as long as somebody is on that beach.

var game: Node
var crab: SmallCrabs  ## Whoever minds it, or offers to, on ground of its own beside the others who are out.
var _view: RackView
var _look := 0.0
var _he: Walker  ## Mr Dace, on his way to his deck.
var _went := false


func _init(main: Node) -> void:
	game = main


## That of the beach the player is on, or null.
func view() -> RackView:
	if game.shore == null or not game.sim.ashore or game.sim.here() != Rack.PLACE or game.together.away.on():
		return null
	return RackView.of(game.shore)


## A part of a landing has just been laid out.
func lay_out(shore: Shore) -> void:
	if shore.place != Rack.PLACE:
		return
	var v := RackView.of(shore)
	if v == null:
		v = RackView.on(shore)
	v.show_all(game.sim)
	_view = v
	_he = null


# --- Touch --------------------------------------------------------------------------------------------------------------


## The nearest to a touch: [what, how far].
func _under(at: Vector2) -> Array:
	var best := ["", game.REACH * 1.1]
	var v := view()
	if v == null:
		return best
	var seen := func(what: String, where: Vector3, by := 1.0) -> void:
		var there := v._shore.to_global(where)
		var away: float = game.screen_gap(there, at) * by if there.distance_to(game.person.global_position) < CloseUp.FAR else INF
		if away < best[1]:
			best[0] = what
			best[1] = away
	seen.call("rack", v.rack_at() + Vector3(0, 0.3, -0.2))
	if Deck.is_asked(game.sim) and not Deck.is_up(game.sim):
		seen.call("deck", v.deck_at() + Vector3(0, 0.2, 0), 0.8)
	return best


func _pal_at(at: Vector2) -> SmallCrabs.Pal:
	if view() == null or not is_instance_valid(crab) or crab.pals.is_empty():
		return null
	var p := crab.pals[0]
	return p if game.screen_gap(p.middle(), at) < 34.0 else null


func gap(at: Vector2) -> float:
	var p := _pal_at(at)
	if p:
		return game.screen_gap(p.middle(), at) * 0.8
	var found := _under(at)
	return found[1] if found[0] != "" else INF


func tap(at: Vector2) -> bool:
	var p := _pal_at(at)
	if p:
		if not touch(p):
			game.crabs.pet(p)
		return true
	var found := _under(at)
	if found[0] == "":
		return false
	var v := view()
	game.sound.play("tap")
	var tiles: Array[Vector2i] = []
	tiles.assign(RackView.TILES if found[0] == "rack" else RackView.deck_tiles())
	game.walker.go(tiles, true, func() -> void:
		if view() == v:
			call("_use_" + str(found[0])))
	return true


func _use_rack() -> void:
	var sim: Sim = game.sim
	Unfold.met_alone(sim, "rack", game.clock.now())
	Tasks.found(sim, "rack")
	game.nipper.knows("rack")
	if Rack.is_up(sim):
		_take()
	elif not Rack.is_open(sim):
		game.hud.say(game.words.rack.old, 6.0)
	elif Rack.can_put_up(sim):
		_offer("mend", game.words.rack.put_up, _put_up)
		game.hud.say(game.words.rack.can_put_up, 6.0)
	else:
		_wants(Rack.COST, "rack", game.words.rack.broken)


## What it still wants, in `line`, and where to find the first of that.
func _wants(cost: Dictionary, called: String, line: String) -> void:
	Carry.want(game.sim, cost, called)
	var short := {}
	for m: String in cost:
		if Carry.at_hand(game.sim, m) < int(cost[m]):
			short[m] = int(cost[m]) - Carry.at_hand(game.sim, m)
	game.hud.say("%s %s" % [line % Satchel.list(short).replace(", ", " and "), game.where_from(short.keys()[0])], 7.0)


func _offer(sign_: String, words: String, what: Callable) -> void:
	var v := view()
	game.wild.ask(game.ashore.part(), func() -> Vector3: return v._shore.to_global(v.rack_at() + Vector3(0, 0.5, 0)), [[sign_, words, what]])


func _put_up() -> void:
	if view() == null or not Rack.put_up(game.sim, game.clock.now()):
		return
	_do("hammer", "make")
	_view.show_all(game.sim)
	_view.float_in(game.sim)
	game.sound.effect("water", 0.9, 0.5)
	game.hud.say(str(game.words.rack.up).format({"crab": game.crab_name()}), 6.0)
	game.save()


func _take() -> void:
	var sim: Sim = game.sim
	var from := _view.rack_at()
	var was := Rack.skill(sim, Rack.minder(sim))
	var n := Rack.take(sim, game.clock.now())
	if n > 0:
		game.person.action = "pick"
		var flies: MeshInstance3D = game.look.put_mesh(RackModels.wood(n), _view, from, false)
		_view.show_all(sim)
		game.into_satchel(flies, flies.queue_free)
		game.sound.play("pick")
		game.hud.got(Satchel.list({"driftwood": n}))
		game.save()
		if Rack.skill(sim, Rack.minder(sim)) > was and not sim.seen("told:rack_%d" % (was + 1)):
			sim.mark_seen("told:rack_%d" % (was + 1))
			game.nipper.sometime(str(game.words.rack["minds_%d" % (was + 1)]).format({"name": _name(Rack.minder(sim))}))
		_let_go("pick")
	elif not Rack.may_widen(sim):
		game.hud.say(game.words.rack.empty, 5.0)
	if Rack.can_widen(sim):
		_offer("build", game.words.rack.widen, _widen)
	elif Rack.may_widen(sim) and n == 0:
		_wants(Rack.WIDER, "rack", game.words.rack.widen_wants)


func _widen() -> void:
	if view() == null or not Rack.widen(game.sim, game.clock.now()):
		return
	_do("hammer", "make")
	_view.show_all(game.sim)
	game.hud.say(game.words.rack.wide, 6.0)
	game.save()


func _use_deck() -> void:
	var sim: Sim = game.sim
	var now := Deck.could_give(sim)
	if now.is_empty():
		_wants(Deck.wants(sim), "deck", game.words.rack.deck_wants)
		return
	var v := _view
	game.wild.ask(game.ashore.part(), func() -> Vector3: return v._shore.to_global(v.deck_at() + Vector3(0, 0.4, 0)), [["build", game.words.rack.deck_give % Satchel.list(now).replace(", ", " and "), _give]])


func _give() -> void:
	if view() == null or Deck.put_in(game.sim).is_empty():
		return
	_do("hammer", "make")
	_view.show_all(game.sim)
	if Deck.is_up(game.sim):
		_step_up()
		game.crabs.sparkle(_view._shore.to_global(_view.deck_at() + Vector3(0, 0.5, 0)))
		game.hud.say(game.words.rack.deck_up, 6.0)
		_he_comes()
	game.save()


## Whoever stood where the deck is now stands on it.
func _step_up() -> void:
	if game.walker.tile in RackView.deck_tiles():
		game.person.position.y = _view._shore.at(game.walker.tile).y


func _do(what: String, heard: String) -> void:
	game.person.action = what
	if game.sound.has(heard):
		game.sound.effect(heard, 1.0, 0.8)
	_let_go(what)


func _let_go(what: String) -> void:
	await get_tree().create_timer(0.9 if what != "pick" else 0.35).timeout
	if game.person.action == what:
		game.person.action = ""


# --- Mr Dace --------------------------------------------------------------------------------------------------------


## He has seen it from where he was, and walks over with his chair. If he isn't on this beach he is on it the next time.
func _he_comes() -> void:
	var shore: Shore = _view._shore
	var he: Variant = shore.people.get("holiday")
	if not is_instance_valid(he) or not he.visible or Folk.is_aboard(game.sim, "holiday"):
		return
	var from := shore.spot("holiday")
	_he = Walker.new(he)
	var turned: float = he.rotation.y
	_he.enter(from, shore.at, func(t: Vector2i) -> bool: return (t == from or t == Deck.TILE or shore.can_walk(t)) and t != game.walker.tile)
	he.rotation.y = turned
	if _he.find_path(from, {Deck.TILE: true}).is_empty():
		_he = null
		return
	Folk.of(game.sim).about.get_or_add(FarSand.PLACE, [])
	if "holiday" not in Folk.of(game.sim).about[FarSand.PLACE]:
		Folk.of(game.sim).about[FarSand.PLACE].append("holiday")
	shore.led["holiday"] = true
	shore.stands["holiday"] = Deck.TILE
	_he.go([Deck.TILE] as Array[Vector2i], false, _sits.bind(shore, he))


func _sits(shore: Shore, he: Variant) -> void:
	_he = null
	if not is_instance_valid(shore) or not is_instance_valid(he):
		return
	shore.led.erase("holiday")
	he.rotation.y = Passers.far("holiday", game.sim)[1]
	RackView.sit(he, shore.at(Deck.TILE))
	RackView.of(shore).show_all(game.sim)
	game.sound.play("place")


# --- Whoever minds it -----------------------------------------------------------------------------------------------


func _name(c: Dictionary) -> String:
	return game.crabs.sentence(game.crabs.rules.name_of(c)) if not c.is_empty() else ""


## Who should be beside it now, or {}.
func _who() -> Dictionary:
	if view() == null or game.together.in_company() or StrandNight.is_on(game.sim):
		return {}
	var c := Rack.minder(game.sim)
	if c.is_empty():
		c = Rack.offers(game.sim)
	return c if game.crabs._walking_with() != int(c.get("uid", -9)) or Rack.minder(game.sim).is_empty() else {}  # Not while it is out for a walk with the player.


## The numbers of those who are out here and so not at home.
func away() -> Array:
	return crab.pals.map(func(p: SmallCrabs.Pal) -> int: return int(p.c.uid)) if is_instance_valid(crab) else []


## It is still seen there once the player is home again, and keeps where it is.
func _open(tile: Vector2i) -> bool:
	return game.crabs._on_beach == null or game.crabs._open_ashore(tile)


func _way(from: Vector2i, ends: Dictionary, avoid: Dictionary) -> Array[Vector2i]:
	return game.crabs._way_ashore(from, ends, avoid) if game.shore else [] as Array[Vector2i]


func _show_crab() -> void:
	var c := _who()
	var was: Array = away()
	if c.is_empty():
		if is_instance_valid(crab):
			crab.queue_free()
			crab = null
	else:
		if not is_instance_valid(crab):
			crab = SmallCrabs.new()
			_view._shore.add_child(crab)
			crab.build(game.look, game.crabs.rules, _view._shore.at, _open, _way)
			crab.clothes = game.crabs.worn_by
		if was != [int(c.uid)]:
			for p in crab.pals.duplicate():
				crab.remove(p)
			var p := crab.add(c, RackView.BESIDE)
			p.stay = true
			p.at_work = true
			crab.face(p, _view.rack_at() + Vector3(0, 0, 3.0))
			if Rack.minder(game.sim).is_empty():
				crab.set_pose(p, "offer", OFFERS, "driftwood")
				crab.look_at_person(p, OFFERS)
				_tell_once("offers", c)
	if was != away():
		game.crabs._show_home()


func _tell_once(what: String, c: Dictionary) -> void:
	if not game.sim.seen("told:rack_" + what):
		game.sim.mark_seen("told:rack_" + what)
		game.nipper.sometime(str(game.words.rack[what]).format({"name": _name(c)}))


## A touch on the one that offers says yes to it. Returns whether that is what it was.
func touch(p: SmallCrabs.Pal) -> bool:
	if not is_instance_valid(crab) or p not in crab.pals or not Rack.minder(game.sim).is_empty():
		return false
	Rack.ask(game.sim, p.c, game.clock.now())
	game.crabs.rules.be_kind(p.c, game.clock.now())
	p.joy = 1.3
	p.squash = 1.0
	crab.set_pose(p, "proud", 3.0)
	game.buzz(0.2)
	game.sound.effect("chirp", 1.1, 0.8)
	_view.show_all(game.sim)
	game.hud.say(str(game.words.rack.minds).format({"name": _name(p.c)}), 6.0)
	game.save()
	return true


# --- As time goes by ------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if _he:
		_he.step(dt)
	if is_instance_valid(crab) and not crab.is_queued_for_deletion():
		crab.step(game.time(), dt, {"person": game.person.position, "tile": game.walker.tile, "ahead": game.walker.way_ahead(), "walking": game.walker.is_walking(), "action": game.person.action,
			"seated": false, "light": game.light_now(), "crab_moving": false, "drowsy": 0.0, "music": false, "taken": {}, "named": {}, "stood": {}, "nipper": {}, "roam": false})
	elif crab != null and not is_instance_valid(crab):  # The beach it was on is gone.
		crab = null
		game.crabs._show_home()
	_look -= dt
	if _look > 0.0 or view() == null or game.mode != game.Mode.SHORE:
		return
	_look = LOOKS if _went else 1.0
	_went = true
	_view = view()
	if not game.walker.is_walking() or is_instance_valid(crab):
		_view.show_all(game.sim)
	_show_crab()
