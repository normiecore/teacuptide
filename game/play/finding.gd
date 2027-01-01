class_name Finding
extends RefCounted
## The way from the page of an animal or a small crab that lives here to that very one: across the garden, the room or the
## beach, up from the beach or out of a house, until it is in front of the player with its name over it. It is only shown.
## Stroking it is left to them. If there is no going to it now, it says where it is. Somebody with a name of their own who
## is elsewhere is gone to as from Who's who (play/seeking.gd), which this gives the same kind of answer as.
## `c` is one of core/kin.gd or of core/crabs.gd.

const STAYS := 14.0  ## Seconds a small crab waits for whoever is on the way to it.
const NAMED := 7.0  ## Seconds its name is over it, once they are there.
const TRIES := 3  ## It may have gone on a little meanwhile.
const FAR := 2.9  ## Metres. Further off than this it is gone after.

var game: Node


func _init(main: Node) -> void:
	game = main


## {how, place, answer, says}, as Seeking.way_to().
func way_to(c: Dictionary) -> Dictionary:
	var seek: Seeking = game.known.seek
	var who := _called(c)
	if game.together.away.on():
		return _no("own_home", c)
	if game.mode not in [game.Mode.HOME, game.Mode.PROW, game.Mode.SHORE] or game.hands.busy() or game.is_coming_in() or game.crabs.busy():
		return _no("busy", c)
	var known := _known(c)
	if not known.is_empty():
		return seek.way_to(known)
	if _node(c) != null:
		return seek._way("here", game.words.known.to.format({"who": who}))
	if not _is_kin(c) and Crabs.is_away(c):
		return seek._way("")  # Its page says which beach it lives on.
	if not _is_kin(c) and not c.out:
		return _no("resting", c)
	if _is_kin(c) and c.from == "settled" and not _is_in_garden(c):
		return seek._way("") if Kin.misses(game.sim, c) != "" else _no("not_now", c)  # Its page says what it has nowhere to be without.
	if game.shore:
		return seek._way("up", game.words.known.up.format({"who": who}))
	return seek._way("here", game.words.known.to.format({"who": who}))


func go_to(c: Dictionary) -> void:
	var way := way_to(c)
	var known := _known(c)
	if not known.is_empty() and way.how != "":
		game.known.seek.go_to(known)
		return
	game.crabs.close_book()
	if way.how == "up":
		await game.ashore.walk_home()
		if game.shore:
			return
	elif way.how != "here":
		return
	elif game.rooms.on() and _node(c) == null:
		await game.rooms.leave()
	if game.travel.seated:
		game.travel.leave()
	var errand: int = game.walker.errand
	for i in Seeking.LOOKS:
		if _node(c) != null:
			break
		await game.get_tree().create_timer(0.25).timeout
	if game.walker.errand == errand:
		_over_to(c, TRIES)


## Anything the player does meanwhile comes first.
func _over_to(c: Dictionary, tries: int) -> void:
	if game.hud.is_open() or game.close.is_on() or game.mode not in [game.Mode.HOME, game.Mode.SHORE]:
		return
	var node := _node(c)
	if node == null:
		game.nipper.say(game.words.mind.look)
		return
	_keep(c)
	_name(c, STAYS)
	var ends: Dictionary = game.known.seek._round(node)
	if ends.has(game.walker.tile) or ends.is_empty():
		_show(c)  # Beside it already, or it is up where nobody can stand. Its name says where.
		return
	game.sound.play("step")
	var ground: Object = game.shore
	game.walker.go(Array(ends.keys(), TYPE_VECTOR2I, "", null), false, func() -> void:
		var there := _node(c)
		if game.shore != ground or there == null:
			return
		if tries > 1 and there.global_position.distance_to(game.person.global_position) > FAR:
			_over_to(c, tries - 1)
		else:
			_show(c))


## It knows who has come, unless it is asleep.
func _show(c: Dictionary) -> void:
	var node := _node(c)
	_name(c, NAMED)
	if node.global_position.distance_to(game.person.global_position) < 6.0:
		game.walker._turn_to(game.person.get_parent().to_local(node.global_position), 1.0)
	_look_round_to(c, node)
	if not _is_kin(c):
		var group := _group()
		var p := group.find_pal(int(c.uid))
		group.look_at_person(p, NAMED)
		p.joy = 1.0
		game.sound.effect("chirp", 1.0, 0.6)
		return
	var from: KinPlay = _keeper()
	var one := from._one_of(int(c.uid))
	if one == null:
		from._glad(c.creature)
	elif not one.asleep and one.spot != "nest" and not from._busy(one):
		from._send(one, "welcome")


## Turns the view only if it can't be seen from here.
func _look_round_to(c: Dictionary, node: Node3D) -> void:
	if game.shore or game.rooms.on():
		return
	var over: Variant = _top(c)
	var eye: Vector3 = game.view.global_position
	var tile: Vector2i = game.home.tile_at(node.position)
	if game.home.covers(eye, over) or game.nipper._is_hidden(tile, game.home.to_local(eye)):
		game.nipper._look_round_to(tile)
	elif game.view.is_position_behind(over) or not game.get_viewport().get_visible_rect().grow(-30.0).has_point(game.view.unproject_position(over)):
		game.turn_towards(node.global_position, 0.6)


## It stays about where it is until they are there.
func _keep(c: Dictionary) -> void:
	if _is_kin(c):
		var one := _keeper()._one_of(int(c.uid))
		if one != null:
			one.wait = maxf(one.wait, STAYS)
		return
	var group := _group()
	var p := group.find_pal(int(c.uid))
	if p.stay:
		return
	if group.games:
		group.games.leave(p)
	p.path.clear()
	p.next = {}
	p.stay = true
	game.get_tree().create_timer(STAYS).timeout.connect(func() -> void:
		if is_instance_valid(p.node) and not game.close.is_on():  # Being talked to, it is let go at the end of that.
			p.stay = false)


func _name(c: Dictionary, seconds: float) -> void:
	game._called = {"uid": -1, "left": seconds, "name": Sayings.capital(_called(c)), "at": _top.bind(c)}


# --- Which one it is ----------------------------------------------------------------------------------------------


static func _is_kin(c: Dictionary) -> bool:
	return c.has("from")


func _called(c: Dictionary) -> String:
	if _is_kin(c):
		return Kin.called(c)
	return c.name if c.name != "" else "the " + (game.crabs.rules.name_of(c) as String).to_lower()


func _no(why: String, c: Dictionary) -> Dictionary:
	var lines: Dictionary = game.words.known.way
	if _is_kin(c) and Kin.is_many(c) and lines.has(why + "_many"):
		why += "_many"
	var out: Dictionary = game.known.seek._no(why, _called(c))
	out.says = Sayings.capital(out.says)
	return out


## The same one as in Who's who, if it is one of those who are to be met elsewhere too, or {}.
func _known(c: Dictionary) -> Dictionary:
	return game.known.seek.one_of(Whereabouts.AT_HOME.get(c.creature, "")) if _is_kin(c) and c.from == "settled" and c.name != "" else {}


## Those who are where the player is: in a house, on a beach or in the garden.
func _keeper() -> KinPlay:
	return game.housemates if game.rooms.on() else game.kin


func _group() -> SmallCrabs:
	return game.housemates.crabs if game.rooms.on() else game.crabs.ashore if game.shore else game.crabs.at_home


func _is_in_garden(c: Dictionary) -> bool:
	var garden: Home = game.rooms._garden if game.rooms.on() else game.home
	return garden.animals.has(c.creature) and garden.animals[c.creature].visible


## The drawing of the one meant, if it is where the player is, or null.
func _node(c: Dictionary) -> Node3D:
	var node: Node3D = null
	if not _is_kin(c):
		var group: Variant = _group()
		var p: SmallCrabs.Pal = group.find_pal(int(c.uid)) if is_instance_valid(group) else null
		node = p.node if p else null
	else:
		var one := _keeper()._one_of(int(c.uid))
		if one:
			node = one.node
		elif c.from == "settled" and not game.rooms.on() and game.shore == null and _is_in_garden(c):
			node = game.home.animals[c.creature]
	return node if is_instance_valid(node) and node.is_visible_in_tree() else null


## Just over its head, for its name, or null if it has gone.
func _top(c: Dictionary) -> Variant:
	var node := _node(c)
	if node == null:
		return null
	if not _is_kin(c):
		return _group().find_pal(int(c.uid)).middle() + Vector3(0, 0.45, 0)
	var one := _keeper()._one_of(int(c.uid))
	return one.middle() + Vector3(0, one.size * 0.6 + 0.15, 0) if one else game.home.animal_middle(c.creature) + Vector3(0, 0.45, 0)
