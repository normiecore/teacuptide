class_name CrabSettled
extends RefCounted
## One small crab on the beach who used to live at home and went back (Crabs.send_back). There is never more than one to see,
## and another every day when several live there. A touch goes over to it, and it can be asked home again. play/crabs.gd
## holds this.

const DOES := [["peer", 4.0], ["proud", 3.0], ["wave", 1.8], ["dig", 5.0], ["sway", 4.0]]  ## What it is at when nobody is beside it.
const GREETS := 4.5  ## How near somebody comes, in metres, before it looks up.

var crabs: CrabPlay
var tile := SmallCrabs.NOWHERE
var pal: SmallCrabs.Pal
var _group: SmallCrabs
var _greeted := false
var game: Node:
	get: return crabs.game


func _init(of: CrabPlay) -> void:
	crabs = of


## Puts out whoever is about on this beach today, clear of the shells lying there.
func lay(beach: Shore) -> void:
	leave()
	if not crabs.rules.abroad.is_empty():
		return
	var now: float = game.clock.now()
	var c := crabs.rules.seen_at(beach.place, now)
	if c.is_empty() and beach.berg:
		c = crabs.rules.seen_at("iceberg", now)
	if c.is_empty():
		return
	var spots := CrabPlay.free_spots(beach)
	var free: Array = (spots[0] + spots[1]).filter(func(t: Vector2i) -> bool:
		return crabs.lying_at().all(func(other: Vector2i) -> bool: return (other - t).length_squared() > 5))
	if free.is_empty():
		return
	tile = free[absi(hash("%s %d" % [Crabs.day_of(now), int(c.uid)])) % free.size()]
	_group = SmallCrabs.new()
	beach.add_child(_group)
	_group.build(game.look, crabs.rules, beach.at, crabs._open_ashore, crabs._way_ashore)
	_group.clothes = crabs.worn_by
	pal = _group.add(c, tile)
	pal.stay = true


func leave() -> void:
	if is_instance_valid(_group):
		_group.queue_free()
	_group = null
	pal = null
	tile = SmallCrabs.NOWHERE
	_greeted = false


func is_here() -> bool:
	return pal != null and is_instance_valid(_group) and not _group.is_queued_for_deletion()


func step(dt: float) -> void:
	if not is_here():
		return
	_group.still = game.view.still
	_group.step(game.time(), dt, {"person": game.person.position, "tile": game.walker.tile, "ahead": game.walker.way_ahead(), "walking": game.walker.is_walking(), "action": game.person.action,
		"seated": false, "light": game.light_now(), "crab_moving": false, "drowsy": 0.0, "music": false, "taken": {}, "named": {}, "stood": {}, "nipper": {}, "roam": false})
	var near: bool = game.shore != null and pal.node.position.distance_to(game.person.position) < GREETS
	if near and not _greeted:
		_greeted = true
		_group.face(pal, game.person.position)
		_group.look_at_person(pal, 5.0)
		_group.set_pose(pal, "wave", 2.0)
		pal.joy = 1.0
		game.sound.effect("chirp", 1.1, 0.5)
	elif not near and pal.wait <= 0.0:
		var next: Array = DOES.pick_random()
		_group.set_pose(pal, next[0], next[1], "mound" if next[0] == "dig" else "")


func gap(at: Vector2) -> float:
	if not is_here() or not pal.node.is_visible_in_tree():
		return INF
	var away: float = game.screen_gap(pal.middle(), at)
	return away if away < 34.0 else INF


func tap() -> void:
	var run := crabs._run
	game.sound.play("tap")
	game.walker.go([tile] as Array[Vector2i], true, func() -> void:
		if run == crabs._run and is_here():
			_asks())


func _asks() -> void:
	_group.face(pal, game.person.position)
	_group.set_pose(pal, "peer", 30.0)
	_group.look_at_person(pal, 30.0)
	pal.joy = 1.0
	game.sound.effect("chirp", 1.0, 0.8)
	var c := pal.c
	var name := crabs.sentence(crabs.rules.name_of(c))
	game.hud.open_choice(crabs.say("asks", {"name": name}) + "\n" + str(game.words.small_crabs.best[crabs.rules.kinds[c.kind].best]),
			[[crabs.say("ask"), _comes.bind(crabs._run)], ["Not now", game.hud.close]], game.hud.close)


func _comes(run: int) -> void:
	game.hud.close()
	if run != crabs._run or not is_here():
		return
	crabs.ask_home(pal.c, func(came: bool) -> void:
		if not came or run != crabs._run or not is_here():
			return
		var node := pal.node
		_group.pals.erase(pal)
		pal = null
		tile = SmallCrabs.NOWHERE
		game.into_satchel(node, node.queue_free))
