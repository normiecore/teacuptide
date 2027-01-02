class_name Whereabouts
extends Node
## Where the animals with a name are just now, wherever the player is: on the beach they walk about on, or in the garden. It
## asks everybody in HERE, puts out whoever is about, and passes a touch on to play/neighbours.gd, which does the talking.
##
## Whoever has a day of their own is a script with
##   static func here(sim: Sim, place: String, light: String) -> Dictionary   {id: where}
## `place` is a beach, a place further in, or "home", and an id that is left out isn't there now. `where` has
##   at      a tile, or a point in that place's own space, such as the top of a post
## and may have
##   yaw, act, acts, mood   as in NeighbourSpots.One
##   as      an animal that stands there already and turns out to be them, by its name in Shore.animals
##   live    func(spots, one, dt, person), called every frame that nobody talks to them
##   with_them  the same, but during a talk too, for somebody small who is with them
##   now     they are there at once, behind a short blink, because the story has just said so
##   high    how far over their feet to look for them, if it isn't by their size
## It is asked again when the light changes, when evening comes by the clock, after every talk, and at each visit. Somebody
## who should be elsewhere walks there if there is a way, and otherwise waits until nobody is looking.

const HERE: Array[GDScript] = [
	preload("res://world/strand_night.gd"),  # First, because whoever comes to that is nowhere else.
	preload("res://world/neighbours/part_4.gd"),  # Whom the main story has somewhere.
	preload("res://world/neighbours/beside_4.gd"),  # And a side story.
	preload("res://world/neighbours/ingrid.gd"),  # Before the others too: whoever is on the ice isn't ashore.
	preload("res://world/neighbours/norris.gd"),
	preload("res://world/neighbours/sid.gd"),
	preload("res://world/neighbours/agnes.gd"),
	preload("res://world/neighbours/keith.gd"),
	preload("res://core/pool_days.gd"),
	preload("res://world/neighbours/doris.gd"),
	preload("res://world/neighbours/quokkas.gd"),
]
const Part4 := preload("res://world/neighbours/part_4.gd")
const Beside4 := preload("res://world/neighbours/beside_4.gd")
const EVERY := 1.0
const NEAR := 3.2  ## Metres from which nobody walks up to them first.
const SMALL := 24.0  ## Points round somebody very small.
const FAR := 26.0  ## Out of sight.

static var ask_again := false  ## Somebody has gone, and may be somewhere else now.

var game: Node
var spots := {}  ## Place to its NeighbourSpots.
var _asked := {}  ## Place to what was asked last.
var _told := {}  ## Place to the answer.
var _look_in := 0.0
var _talked := ""


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	game.neighbours.cast.append(node_of)


func begin() -> void:
	_asked.clear()


func step(dt: float) -> void:
	_look_in -= dt
	var again := _look_in <= 0.0
	if again:
		_look_in = EVERY
	if ask_again:
		ask_again = false
		_asked.clear()
	var talks := talking_to()
	if talks != _talked:
		if _talked != "":
			for s: NeighbourSpots in _all():
				s.let_go(_talked)
			_asked.clear()
		_talked = talks
	var here := _places()
	for place: String in spots.keys():
		if not is_instance_valid(spots[place]) or spots[place].get_parent() != here.get(place):
			if is_instance_valid(spots[place]):
				spots[place].queue_free()
			spots.erase(place)
			_asked.erase(place)
	for place: String in here:
		if not spots.has(place):
			_open(place, here[place])
		var s: NeighbourSpots = spots[place]
		s.visible = game.shore == null and not game.rooms.on() if place == "home" else here[place] != game.shore or not game.ashore.is_hidden(here[place])
		if not s.visible:
			continue
		if again:
			_settle(place, s)
			if talks == "" and not game.close.is_on() and place in [PoolDays.POOL, PoolDays.HOME]:
				PoolYoung.dress(s, place, game.sim)
		s.keep_off = game.walker.way_ahead().merged({game.walker.tile: true})
		var person: Vector3 = s.to_local(game.person.global_position) if (game.shore == null) == (place == "home") else Vector3(99, 0, 99)
		s.step(dt, person)
		var young := s.get_node_or_null("young") as PoolYoung
		if young:
			young.step(dt, person, game.light_now())


## Nobody is about any more, until the next step.
func hide() -> void:
	for s: NeighbourSpots in _all():
		s.visible = false


func talking_to() -> String:
	return game.neighbours.talking_to if game.neighbours.talking_to != "" else game.neighbours.bringing.waits()


func _all() -> Array:
	return spots.values().filter(func(s: Variant) -> bool: return is_instance_valid(s))


## {place: what it is drawn in}.
func _places() -> Dictionary:
	var out := {}
	if game.home and not game.together.away.on():
		out.home = game.home
	var beach: Shore = game.shore if game.shore else (game.ashore.land() if not game.together.away.on() else null)
	if beach:
		for part: Shore in beach.parts():
			out[part.place] = part
	return out


func _open(place: String, inside: Node3D) -> void:
	var s := NeighbourSpots.new()
	inside.add_child(s)
	if inside is Shore:
		s.build(game.look, inside.at, inside.can_walk)
	else:
		s.build(game.look, inside.tile_middle, game.open_at_home)
	spots[place] = s


## Who should be here, and where.
func _settle(place: String, s: NeighbourSpots) -> void:
	var now: float = game.clock.now()
	for one: NeighbourSpots.One in s.ones.values():
		one.manner = StrandNight.manner(game.sim, one.id, now)
		one.keeps = float(Ties.view(game.sim, one.id).get("keeps", 0.0))
	var asked := "%s %s %d %s" % [game.light_now(), game.sim.by_dusk or game.sim.by_night, int(game.sim.state.visit.number), game.sim.ashore]
	var inside := s.get_parent()
	if inside is Shore:  # Dressed anew, its animals are other ones.
		asked += " %s" % [inside.animals.values().map(func(n: Node) -> int: return n.get_instance_id())]
		asked += " %s" % [inside.own_seats]
	elif _told.has(place):  # Something put down where one of them stays, and they find another place. In a full garden there may be none.
		asked += " %s" % [_told[place].values().map(func(to: Dictionary) -> bool: return to.at is Vector2i and PoolDays._is_free(game.sim, to.at))]
	_light_the_night(place, s)
	if _asked.get(place, "") != asked:
		_asked[place] = asked
		_told[place] = {}
		for who: GDScript in HERE:
			_told[place].merge(who.here(game.sim, place, game.light_now()))
		for id: String in _told[place].keys():  # Nobody is in two places.
			var kept := Part4.where(game.sim, id)
			if (kept if kept != "" else Beside4.where(game.sim, id)) not in ["", place]:
				_told[place].erase(id)
		if inside is Shore:
			_offer_seat(inside, _told[place])
	var told: Dictionary = _told[place]
	if not game.tea_guests.guests.is_empty():
		told = told.duplicate()
		for id: String in _told[place]:  # Whoever is having tea is nowhere else.
			if game.tea_guests.has(id):
				told.erase(id)
	if inside is Shore:  # The plain ones only stood in for them. They would be there twice, or while they are somewhere else.
		for called: String in AT_HOME:
			var who: String = AT_HOME[called]
			var plain: Animal = inside.animals.get(called)
			if plain and Named.all().has(who) and (not told.has(who) or NeighbourSpots.model(who) != plain.id):
				plain.visible = false
	for id: String in s.ones.keys():
		if not told.has(id) and not _is_seen(s, id) and not game.wild.company.has(id):
			s.take_away(id)
	for id: String in told:
		var to: Dictionary = told[id]
		var node: Animal = inside.animals.get(to.as) if to.has("as") and inside is Shore else null
		if node and NeighbourSpots.model(id) != node.id:  # They have a drawing of their own.
			node = null
		var one: NeighbourSpots.One = s.ones.get(id)
		if one and (one.held or game.wild.company.has(id) or game.scenes.leads(id)):
			continue
		var moved := false
		var fresh := not s.has(id) or node != null and one.node != node and not one.mine
		if fresh:
			one = s.put(id, to.at, to.get("yaw", 0.0), node)
		elif not is_same(one.minds.get("at"), to.at):  # A tile or a point: != can't compare the two.
			moved = true
			if to.at is Vector2i and s.go(id, to.at):
				pass
			elif _is_seen(s, id) and not to.get("now", false):
				continue
			else:
				if _is_seen(s, id):
					game.view.blink()
				var minds := one.minds
				one = s.put(id, to.at, to.get("yaw", 0.0), null if one.mine else one.node)
				one.minds = minds
		one.minds.at = to.at
		if fresh or moved or not to.has("live"):  # Otherwise their own day decides from here on.
			one.yaw = to.get("yaw", 0.0)
			one.act = to.get("act", "")
			one.acts = to.get("acts", [])
		one.mood = to.get("mood", "")
		one.live = to.get("live", Callable())
		one.with_them = to.get("with_them", Callable())
		if fresh and inside is Shore:
			Whereabouts.match_far(one.node, inside.is_far)
		if fresh:
			one.manner = StrandNight.manner(game.sim, id, now)


## Whether somebody with a name is on one of these seats.
func sits_on(place: String, seats: Array) -> bool:
	return is_instance_valid(spots.get(place)) and spots[place].ones.values().any(func(one: NeighbourSpots.One) -> bool:
		return seats.any(func(s: Dictionary) -> bool: return one.node.position.distance_to(s.at) < 0.3))


## On every other visit these sit on something the player has put out where they live, unless they have news.
const SITTERS := {"dunes": "nettle"}


func _offer_seat(shore: Shore, told: Dictionary) -> void:
	var who: String = SITTERS.get(shore.place, "")
	var free: Array = shore.own_seats.filter(func(s: Dictionary) -> bool: return s.kind == "stool")
	if free.is_empty() or not told.has(who) or not told[who].at is Vector2i or int(game.sim.state.visit.number) % 2 == 1 or Named.manner(game.sim, who, game.clock.now()) in ["news", "not_yet"]:
		return
	told[who] = told[who].merged({"at": free[0].at, "yaw": free[0].yaw, "act": "", "acts": []}, true)


## The one night on Long Sand, when evening comes with the player on the beach already, and once more from the beginning when
## the telling of it was broken off: what had come up out of the sand is in the sea by then.
func _light_the_night(place: String, s: NeighbourSpots) -> void:
	if place != "long_sand" or s.get_parent() != game.shore or talking_to() != "" or game.close.is_on() or not StrandNight.is_on(game.sim):
		return
	var night: StrandNight = game.shore.extras.get("night")
	if night and (night.stage < 0 or Named.is_told(game.sim, StrandNight.TELLS, StrandNight.CHAPTER)):
		return
	game.view.blink()
	if night:
		night.queue_free()
		game.shore.extras.erase("night")
		s.take_away("sid")  # He had gone out in front.
	StrandNight.put_out(game.shore, game.sim)


## As Shore.set_far does for whoever is there when it is called.
static func match_far(node: Node3D, far: bool) -> void:
	for part: Node in [node] + node.find_children("*", "GeometryInstance3D", true, false):
		if part is GeometryInstance3D:
			part.layers = 2 if far else 1
			if not part.has_meta("no_shadow"):
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _is_seen(s: NeighbourSpots, id: String) -> bool:
	if not s.has(id) or not s.ones[id].node.is_visible_in_tree():
		return false
	var at := s.middle_of(id)
	return game.view.is_position_in_frustum(at) and at.distance_to(game.view.global_position) < FAR


# --- Those who live in the garden already ----------------------------------------------------------------------------

## Animals of the garden (core/content.gd, "creatures") who turn out to be somebody, once they have moved in.
const AT_HOME := {"penguin": "norris", "gull": "sid"}


## Whether one of the garden's own animals is out just now, because the player can meet them down on the beach instead.
static func is_out(sim: Sim, called: String, light: String) -> bool:
	if called == "gull" and Hoard.is_stopping(sim):  # He is on the baker's step, wherever the crab is.
		return true
	return AT_HOME.has(called) and Named.all().has(AT_HOME[called]) and not sim.is_walking() \
			and HERE.any(func(who: GDScript) -> bool: return who.here(sim, sim.state.crab.place, light).has(AT_HOME[called]))


## Whether one of the regulars is somebody with a story, who is talked to.
func is_somebody(called: String) -> bool:
	var id: String = AT_HOME.get(called, "")
	return id != "" and Named.manner(game.sim, id, game.clock.now()) != ""


## One of the garden's own animals was touched. Returns whether it was somebody who can be talked to.
func regular(called: String, node: Node3D) -> bool:
	var id: String = AT_HOME.get(called, "")
	if id == "" or Named.manner(game.sim, id, game.clock.now()) == "":
		return false
	game.known.seek.up_to(node, _talk_to_regular.bind(called, node))
	return true


func _talk_to_regular(called: String, node: Node3D) -> void:
	var id: String = AT_HOME[called]
	if not is_instance_valid(node) or not game.neighbours.talk(id, node.get_child(0) if node.get_child_count() > 0 else node):
		return
	game.sound.answer(id)
	var known := Kin.settled(game.sim, called)
	if not known.is_empty():
		Kin.be_kind(game.sim, known, "stroke")


# --- For the talking ----------------------------------------------------------------------------------------------


## The drawing of somebody who is about, or null.
func node_of(id: String) -> Node3D:
	for s: NeighbourSpots in _all():
		if s.has(id) and s.is_visible_in_tree():
			return s.ones[id].node
	for called: String in AT_HOME:
		if AT_HOME[called] == id and game.shore == null and not game.rooms.on() and game.home.animals.has(called) and game.home.animals[called].visible:
			return game.home.animals[called].get_child(0)
	return null


## The place somebody is in, if the player can see them there, or "".
func where_is(id: String) -> String:
	for place: String in spots:
		if is_instance_valid(spots[place]) and spots[place].has(id) and spots[place].is_visible_in_tree():
			return place
	return ""


## Tiles that somebody with a name stands on, where the player is, for others to walk round.
func tiles() -> Dictionary:
	var out := {}
	for place: String in spots:
		if (place == "home") == (game.shore == null):
			out.merge(tiles_at(place))
	return out


func tiles_at(place: String) -> Dictionary:
	return spots[place].tiles() if is_instance_valid(spots.get(place)) and spots[place].visible else {}


func _high(place: String, id: String) -> Vector3:
	var high: float = _told.get(place, {}).get(id, {}).get("high", 0.0)
	return spots[place].ones[id].node.global_position + Vector3(0, high, 0) if high > 0.0 else spots[place].middle_of(id)


## Whether somebody at this place can be meant by a touch: not from outside while they are under a hill, nor the other way round.
func _can_be_touched(place: String) -> bool:
	var s: Variant = spots[place]
	return is_instance_valid(s) and s.is_visible_in_tree() and (place == "home") == (game.shore == null) and not (s.get_parent() is Shore and game.ashore.is_hidden(s.get_parent()))


## How far a touch is from the nearest of them, on the screen.
func gap(at: Vector2) -> float:
	var least := INF
	for place: String in spots:
		var s: NeighbourSpots = spots[place]
		if _can_be_touched(place):
			for id: String in s.ones:
				if s.has(id) and s.ones[id].node.is_visible_in_tree():
					least = minf(least, game.screen_gap(_high(place, id), at))
	return least


## The young ones who lie near `node`, or null.
func young_by(node: Node3D) -> Node3D:
	for s: NeighbourSpots in _all():
		var young := s.get_node_or_null("young") as PoolYoung
		if young and young.how != "" and young.is_visible_in_tree() and young.global_position.distance_to(node.global_position) < CloseUp.TOGETHER:
			return young
	return null


## The same for their young ones on a beach, who are very small.
func gap_young(at: Vector2) -> float:
	return _young_at(at)[1]


func tap_young(at: Vector2) -> bool:
	var small := _young_at(at)
	if small[2]:
		_touch_young(small[2], small[0])
	return small[2] != null


## [which, how far, among whom], or [-1, INF, null].
func _young_at(at: Vector2) -> Array:
	var best := [-1, INF, null]
	for place: String in spots:
		var s: NeighbourSpots = spots[place]
		if place == "home" or not _can_be_touched(place):
			continue
		var young := s.get_node_or_null("young") as PoolYoung
		var small: Array = young.nearest(game, at) if young else [-1, INF]
		if small[1] < minf(best[1], SMALL):
			best = small + [young]
	return best


func _touch_young(young: PoolYoung, which: int) -> void:
	young.touched(which)
	game.sound.play("chirp")
	game.buzz(0.10)


## A touch on one of them. `most` is how near it has to be. Returns whether it was.
func tap(at: Vector2, most: float) -> bool:
	for place: String in spots:
		var s: NeighbourSpots = spots[place]
		if not _can_be_touched(place):
			continue
		var best := ""
		var near := most
		for id: String in s.ones:
			if s.has(id) and s.ones[id].node.is_visible_in_tree():
				var gap: float = game.screen_gap(_high(place, id), at)
				if gap < near and not (place == "home" and game.hands.hides(_high(place, id))):
					near = gap
					best = id
		if best != "" and game.neighbours.manner(best) != "":
			game.known.seek.up_to(s.ones[best].node, talk.bind(best))
			return true
		if best != "" and talk(best):
			return true
		var young := s.get_node_or_null("young") as PoolYoung
		var small: Array = young.nearest(game, at) if young else [-1, INF]
		if small[1] < minf(near, SMALL):
			_touch_young(young, small[0])
			return true
	return false


## They stop and turn round, the talk begins, and the player walks over if it is a way off.
func talk(id: String) -> bool:
	for place: String in spots:
		var s: NeighbourSpots = spots[place]
		if not is_instance_valid(s) or not s.has(id) or not s.is_visible_in_tree():
			continue
		var node: Animal = s.ones[id].node
		if not game.neighbours.talk(id, node):
			return _is_only_an_animal(place, s, id)
		game.sound.answer(id)
		var shy := PI * 0.8 if s.ones[id].manner == "not_yet" else 0.0  # Whoever won't talk shows their back.
		if shy > 0.0 and node.can("turn_away"):  # In their own way, for some.
			s.ones[id].act = "turn_away"
			shy = 0.0
		s.hold(id, shy + game.close.faces(s, node))
		_talked = id
		_walk_over(s, node)
		return true
	return false


## Until it is their turn to be met, there is what can be said of any gull or penguin, or what they are too busy with. Nobody
## who can be seen is silent: a touch that does nothing is tried again and again. They have no name yet, and go on with it.
func _is_only_an_animal(place: String, s: NeighbourSpots, id: String) -> bool:
	var called: String = _told.get(place, {}).get(id, {}).get("as", "")
	if called != "":
		return game.ashore.look_at_animal(s.get_parent(), called, s.ones[id].node)
	if place == "home":  # There the touch goes on to what lies under them.
		return false
	game.sound.answer(id)
	game.close.talk(s.ones[id].node, Named.about(id).name if Named.is_met(game.sim, id) else "", [Named.about(id).get("busy", game.words.passed_over)], Callable(), {"who": id, "view": false})
	return true


func _walk_over(s: NeighbourSpots, node: Node3D) -> void:
	var person: Vector3 = s.to_local(game.person.global_position)
	if Vector2(node.position.x - person.x, node.position.z - person.z).length() < NEAR:
		return
	var middle: Vector2i = Shore.tile_under(node.position.x, node.position.z) if game.shore else game.walker.tile
	var best := NeighbourSpots.NOWHERE
	var least := INF
	var taken := s.tiles()
	for x in range(-4, 5):
		for y in range(-4, 5):
			var t := middle + Vector2i(x, y)
			if taken.has(t) or not s._open.call(t):
				continue
			var p: Vector3 = s._middle.call(t)
			var off := Vector2(p.x - node.position.x, p.z - node.position.z).length()
			if off < 1.6 or off > 3.4:
				continue
			var cost: float = off + 0.5 * Vector2(p.x - person.x, p.z - person.z).length() + 6.0 * game.close.blocks(s.to_global(p))
			if cost < least:
				least = cost
				best = t
	if best != NeighbourSpots.NOWHERE:
		game.walker.go([best] as Array[Vector2i], false, func() -> void:
			if is_instance_valid(node):
				var to: Vector3 = node.global_position - game.person.global_position
				game.person.rotation.y = atan2(to.x, to.z) - game.person.get_parent_node_3d().global_rotation.y)
