class_name Seeking
extends RefCounted
## Setting off to somebody from their page in Who's who: across the garden or the beach and into a talk, down to the beach
## they are on, or over to the place they are at, as a touch on the line at the top does (play/nipper.gd, "Going there").
## `one` is one of Known.all(). If there is no going to them now, it says why, and only what the player knows.

const NEAR := [1.0, 2.4]  ## Metres from somebody to stop at, the least and the most.
const LOOKS := 12  ## Quarters of a second to look for somebody, once down on the beach.
const LIGHTS := ["dawn", "day", "dusk", "night"]

var game: Node


func _init(main: Node) -> void:
	game = main


## Somebody the player knows, by their id, as in Known.all(), or {}.
func one_of(id: String) -> Dictionary:
	for one: Dictionary in Known.all(game.sim, game.words):
		if one.id == id:
			return one
	return {}


## {how, place, answer, says}. `how` is
##   "here"   they are where the player is        "down"  on the beach below
##   "up"     at home, and the player isn't       "far"   at another landing, `place`, that the crab can go to
##   "climb"  the same from a beach: up first     ""      they can't be gone to now, and `says` is why
func way_to(one: Dictionary) -> Dictionary:
	var sim: Sim = game.sim
	var who := Known.short(one)
	if game.mode not in [game.Mode.HOME, game.Mode.PROW, game.Mode.SHORE] or game.hands.busy() or game.is_coming_in():
		return _no("busy", who)
	if is_beside(one):
		return _way("here", game.words.known.to.format({"who": who}))
	var stop: String = sim.state.crab.place
	if not game.crab_is_moving():
		for part: String in _parts(stop):
			if _is_at(one, part, game.light_now()):
				return _way("down", game.words.known.to.format({"who": who})) if game.shore == null else _way("", "", game.words.mind.look)
	if _is_at_home(one):
		if game.shore:
			return _way("up", game.words.known.up.format({"who": who}))
		return _way("here", game.words.known.to.format({"who": who})) if game.rooms.on() else _no("not_now", who)
	if one.kind == "named" and Named.place_of(sim, one.id) == Berg.ICE and Tasks.where_now(sim, one.id) == Berg.ICE:
		var berg: Variant = sim.state.get("berg", {}).get("place")
		return _no("ice", who) if not berg is String or not sim.been_to(berg) else _far(one, berg, who)
	if game.content.places.has(one.place):
		return _far(one, _by_now(one), who)
	var roams: Array = Folk.about(one.id).get("roams", []).filter(sim.been_to) if one.kind == "folk" else []
	return _no("comes", who) if roams.is_empty() else _no("roams", who, Content.listed(roams.map(game.content.place_in), "or"))


## Where somebody is at this time of day, if that is a place the player knows, and otherwise where they usually are.
func _by_now(one: Dictionary) -> String:
	if one.kind == "named" and not _is_at(one, one.place, game.light_now()):
		for place: String in game.content.places:
			if _is_at(one, place, game.light_now()):
				return place
	return one.place


func _far(one: Dictionary, place: String, who: String) -> Dictionary:
	var stop: String = game.content.landing_of(place)
	var lights := LIGHTS.filter(func(light: String) -> bool: return _is_at(one, place, light))
	var dark: bool = one.kind == "named" and not lights.is_empty() and lights.all(func(l: String) -> bool: return l in ["dusk", "night"]) and game.light_now() not in lights
	if game.crab_is_moving():
		return _no("going", who)
	if stop == game.sim.state.crab.place:
		return _no("dark" if dark else "in" if one.kind == "folk" else "not_now", who)
	var out := _way("climb" if game.shore else "far", game.words.mind.go.format({"place": game.content.place_in(place)}), game.words.known.way.dark.format({"who": who}) if dark else "")
	out.place = place
	return out


func _way(how: String, answer := "", says := "") -> Dictionary:
	return {"how": how, "place": "", "answer": answer, "says": says}


func _no(why: String, who: String, places := "") -> Dictionary:
	return _way("", "", game.words.known.way[why].format({"who": who, "crab": game.crab_name(), "places": places}))


# --- Where they are ---------------------------------------------------------------------------------------------------


## The drawing of somebody who is where the player is, or null.
func _node(one: Dictionary) -> Node3D:
	if one.kind == "folk":
		return game.islanders._cast(one.id).get("node")
	if one.id in Residents.LINE:
		var line: Crablets = game.residents.line() if game.shore == null else null
		return line.one(one.id) if line and line.is_visible_in_tree() else null
	for place: String in game.whereabouts.spots:
		var s: NeighbourSpots = game.whereabouts.spots[place]
		if is_instance_valid(s) and (place == "home") == (game.shore == null) and s.has(one.id) and s.ones[one.id].node.is_visible_in_tree():
			return s.ones[one.id].node
	var regular := _regular(one.id)
	return game.home.animals[regular] if regular != "" else null


func is_beside(one: Dictionary) -> bool:
	return is_instance_valid(_node(one))


## Which of the garden's own animals somebody turned out to be, if it is out there now, or "".
func _regular(id: String) -> String:
	for called: String in Whereabouts.AT_HOME:
		if Whereabouts.AT_HOME[called] == id and game.shore == null and not game.rooms.on() and game.home.animals.has(called) and game.home.animals[called].visible:
			return called
	return ""


## A landing and what lies behind it.
func _parts(stop: String) -> Array:
	return [stop] + game.content.further(stop)


## Whether somebody is on a beach, or further in, by this light. People are known only where the crab stands. A place the
## player hasn't been to is not given away.
func _is_at(one: Dictionary, place: String, light: String) -> bool:
	if not game.sim.been_to(place):
		return false
	if one.kind == "folk":
		var beach: Shore = game.ashore.land()
		return place == game.sim.state.crab.place and beach.place == place and beach.people.has(one.id) and not Folk.is_aboard(game.sim, one.id)
	return Whereabouts.HERE.any(func(who: GDScript) -> bool: return who.here(game.sim, place, light).has(one.id))


func _is_at_home(one: Dictionary) -> bool:
	if one.kind == "folk":
		return one.place == Known.ABOARD or Folk.caller(game.sim) == one.id or one.id == "bartle" and Shore.bartle_is_visiting(game.sim)
	return one.place == Known.HOME


# --- Going ------------------------------------------------------------------------------------------------------------


func go_to(one: Dictionary) -> void:
	var way := way_to(one)
	game.crabs.close_book()
	match way.how:
		"here":
			if game.rooms.on():
				await game.rooms.leave()
			if game.travel.seated:
				game.travel.leave()
			await _over_to(one)
		"down":
			if game.rooms.on():
				await game.rooms.leave()
			await game.ashore.go_down()
			if game.shore:
				await _over_to(one)
		"up":
			await game.ashore.walk_home()
			if game.shore == null:
				await _over_to(one)
		"climb":  # Up first. The crab goes when it is asked again, so nobody is taken off a beach by one touch.
			game.nipper.later(game.words.mind.at.format({"place": game.content.place_in(way.place)}))
			game.ashore.walk_home()
		"far":
			game.hopes._go(game.content.landing_of(way.place))


## On foot, once they are to be seen, and then they are spoken to. Anything the player does meanwhile comes first.
func _over_to(one: Dictionary) -> void:
	var errand: int = game.walker.errand
	for i in LOOKS:
		if is_beside(one):
			break
		await game.get_tree().create_timer(0.25).timeout
	var node := _node(one)
	if game.walker.errand != errand or game.hud.is_open() or game.close.is_on() or game.mode not in [game.Mode.HOME, game.Mode.SHORE]:
		return
	if node == null:
		game.nipper.say(game.words.mind.look)
		return
	if one.kind == "folk" and game.shore:
		game.ashore.go_and_talk(one.id)
		return
	var ground: Object = game.shore
	var ends := _round(node)
	game.sound.play("step")
	var talk := func() -> void:
		if game.shore == ground and is_beside(one) and not game.hud.is_open():
			_talk(one)
	if ends.is_empty() or not ends.has(game.walker.tile) and game.walker.find_path(game.walker.tile, ends, {}, {}, true).is_empty():
		talk.call()  # Nowhere to stand beside them, such as out on the ice. A touch reaches them from here too.
	else:
		game.walker.go(Array(ends.keys(), TYPE_VECTOR2I, "", null), false, talk)


## The tiles from which somebody can be spoken to.
func _round(node: Node3D) -> Dictionary:
	var out := {}
	var ground: Node3D = game.shore if game.shore else game.home
	var at := ground.to_local(node.global_position)
	var middle: Vector2i = Shore.tile_under(at.x, at.z) if game.shore else game.free_tile_near(game.walker.tile)
	var from := Content.GARDEN.position if game.shore == null else middle - Vector2i(3, 3)
	var to := Content.GARDEN.end if game.shore == null else middle + Vector2i(4, 4)
	for reach: float in [NEAR[1], NEAR[1] + 1.4]:
		for x in range(from.x, to.x):
			for y in range(from.y, to.y):
				var tile := Vector2i(x, y)
				if not (game.shore.can_walk(tile) if game.shore else game.open_at_home(tile)):
					continue
				var p: Vector3 = game.shore.at(tile) if game.shore else game.home.tile_middle(tile)
				var gap := Vector2(p.x - at.x, p.z - at.z).length()
				if gap >= NEAR[0] and gap <= reach and absf(p.y - at.y) < 2.0:
					out[tile] = true
		if not out.is_empty():
			break
	return out


func _talk(one: Dictionary) -> void:
	if one.kind == "folk":
		game.islanders.talk(one.id, "aboard" if game.islanders.seated.has(one.id) else "home")
	elif one.id in Residents.LINE:
		game.residents.talk(one.id)
	elif not game.whereabouts.talk(one.id):
		var regular := _regular(one.id)
		if regular != "":
			game.whereabouts.regular(regular, game.home.animals[regular])
