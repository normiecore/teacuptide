class_name BeachCompany
extends Node
## Somebody from here comes to sit by a thing of the player's own ashore, such as the cloth of a picnic hamper.
##
##   game.wild.company.invite(area, tile, fare)
##
## asks one of those who are on that beach just now. They walk over, sit down on the ground beside `tile`, say a line of their
## own once the player is sitting there too, and eat or drink while `fare` says that there is something. They go back to where
## they were when the player goes, when the thing is put away (`thank`), or after a good while. It returns who comes, or ""
## when nobody is free, and then nothing is said about it. Nobody waits to be asked, and nothing anywhere counts it.
## Who may come and what they say is in data/company.json.

const FAR := 7.5  ## Metres. A player further off than this has gone.
const GONE := 3.0  ## Seconds before they notice.
const STAYS := 240.0  ## Seconds, and then they have things to do.
const NEAR := 13.0  ## Metres from which somebody comes.
const SAYS_AFTER := 2.4
const EATS := [5.0, 10.0]  ## Seconds between one bite and the next.
const BITE := 2.4
const WALKS := 0.95  ## How far the slowest get in a second.
const NOBODY := Vector2i(-99, 0)

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/company.json"))

var game: Node
var who := ""  ## Who is here or on the way, or "".
var there := false  ## They have sat down.
var _is_person := false
var _node: Node3D
var _area: Shore
var _place := ""
var _by := NOBODY  ## The tile they sit beside, and
var _seat := NOBODY  ## the one they sit on.
var _from := NOBODY
var _was: Variant  ## What Shore.moved said of them.
var _walker: Walker  ## For people. Animals walk with NeighbourSpots.
var _fare := Callable()
var _leaves := false
var _for := 0.0  ## Seconds since they sat down.
var _off := 0.0
var _said := false
var _next := 0.0
var _bite := 0.0
var _last := ""


func _init(main: Node) -> void:
	game = main


func has(id: String) -> bool:
	return who != "" and who == id


# --- Coming -----------------------------------------------------------------------------------------------------------


## Everybody on this beach who could come now: they know the player, have nothing to tell that matters more, and are only
## standing about.
func can_come(area: Shore, tile: Vector2i) -> Array:
	if game.shore == null or area not in game.shore.parts() or game.together.away.on() or StrandNight.is_on(game.sim):
		return []
	var out := []
	var at := area.at(tile)
	for id: String in area.people:
		var p: Variant = area.people[id]
		if data.lines.has(id) and is_instance_valid(p) and p.is_visible_in_tree() and p.action == "" and p.position.distance_to(at) < NEAR and _is_free(id):
			out.append(id)
	var s := _spots(area)
	if s:
		for id: String in s.ones:
			var one: NeighbourSpots.One = s.ones[id]
			if data.lines.has(id) and s.has(id) and one.node.is_visible_in_tree() and one.tile != NeighbourSpots.NOWHERE and not one.held and not one.wet and not one.is_busy() \
					and one.act != "sleep" and one.node.position.distance_to(at) < NEAR and Named.manner(game.sim, id, game.clock.now()) == "talks":
				out.append(id)
	return out


func _is_free(id: String) -> bool:
	if not Folk.is_known(game.sim, id) or Folk.is_aboard(game.sim, id) or Folk.next(game.sim, id).kind in Islanders.NEWS:
		return false
	return not (id == "nell" and game.pastimes.named("jetty").is_next())


func _spots(area: Shore) -> NeighbourSpots:
	var s: Variant = game.whereabouts.spots.get(area.place)
	return s if is_instance_valid(s) and s.get_parent() == area else null


## Somebody from here comes to sit by this thing ashore: beside `tile`, facing it. `fare` says whether there is anything to
## eat or drink, for as long as they are here. Whoever is nearest comes, and rather not the one who came the last time.
func invite(area: Shore, tile: Vector2i, fare := Callable()) -> String:
	if who != "":
		return ""
	var can := can_come(area, tile)
	var at := area.at(tile)
	var how_far := func(id: String) -> float: return _node_of(area, id).position.distance_to(at) + (NEAR if id == _last else 0.0)
	can.sort_custom(func(a: String, b: String) -> bool: return how_far.call(a) < how_far.call(b))
	for id: String in can:
		if _comes(area, tile, id):
			_fare = fare
			_last = id
			return id
	return ""


func _node_of(area: Shore, id: String) -> Node3D:
	return area.people[id] if area.people.has(id) else _spots(area).ones[id].node


## Beside it and across from the player, not in front of it, where nobody stands or is about to.
func _free_seat(area: Shore, tile: Vector2i, from: Vector2i) -> Vector2i:
	var taken: Dictionary = game.whereabouts.tiles_at(area.place).merged(game.walker.way_ahead())
	var best := NOBODY
	var most := -INF
	for x in range(-1, 2):
		for y in range(-1, 2):
			var t := tile + Vector2i(x, y)
			if t == tile or not area.can_walk(t) or taken.has(t) and t != from or absf(area.at(t).y - area.at(tile).y) > OutdoorPlay.SLOPE:
				continue
			var good: float = Vector2(t - game.walker.tile).length() - 0.25 * Vector2(t - from).length() - (0.5 if x != 0 and y != 0 else 0.0) - 3.0 * game.wild.outdoors.hides(area, tile, t)
			if good > most:
				most = good
				best = t
	return best


func _comes(area: Shore, tile: Vector2i, id: String) -> bool:
	_is_person = area.people.has(id)
	var s := _spots(area)
	_from = area.spot(id) if _is_person else s.ones[id].tile
	_seat = _free_seat(area, tile, _from)
	if _seat == NOBODY:
		return false
	_node = _node_of(area, id)
	_area = area
	_place = area.place
	_by = tile
	if _is_person:
		_walker = Walker.new(_node as PersonModel)
		var turned := _node.rotation.y
		_walker.enter(_from, area.at, _is_open)
		_node.rotation.y = turned
		if _seat != _from and _walker.find_path(_from, {_seat: true}).is_empty():
			_forget()
			return false
		_was = area.moved.get(id)
		area.moved[id] = _seat - area._origin
		area.led[id] = true
		_walker.go([_seat] as Array[Vector2i], false, _sit_down)
	else:
		var one: NeighbourSpots.One = s.ones[id]
		one.live = Callable()
		one.acts = []
		one.act = ""
		if not s.go(id, _seat, _sit_down, _pace(one)):
			_forget()
			game.whereabouts.ask_again = true
			return false
	who = id
	_leaves = false
	_said = false
	_for = 0.0
	_off = 0.0
	return true


## Their own seat is taken only because they are going there.
func _is_open(t: Vector2i) -> bool:
	return is_instance_valid(_area) and (t == _seat or t == _from or _area.can_walk(t)) and t != game.walker.tile


## The point on the ground under or over one. A slope is not as high everywhere as in the middle of its tile.
static func ground(area: Shore, at: Vector3) -> Vector3:
	return Vector3(at.x, area.floor_at(at.x, at.z), at.z)


func _pace(one: NeighbourSpots.One) -> float:
	return maxf(1.0, WALKS / maxf(float(one.node.about.get("speed", 0.4)) * one.node.scale.x, 0.05))


func _yaw() -> float:
	var way := _area.at(_by) - _area.at(_seat)
	return atan2(way.x, way.z)


func _sit_down() -> void:
	if _leaves or not is_instance_valid(_node):
		return
	there = true
	_for = 0.0
	_next = randf_range(EATS[0], EATS[1]) * 0.5
	if _is_person:
		var at := _area.at(_seat)
		_walker.take_seat(Transform3D(Basis(Vector3.UP, _yaw()), ground(_area, at.move_toward(_area.at(_by), 0.12))), "floor")
		_node.set("cup", true)
	else:
		var one: NeighbourSpots.One = _spots(_area).ones[who]
		one.yaw = _yaw()
		one.mood = "glad"
		one.node.sit_at_table(true)


# --- Being here -------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if who == "":
		return
	if not _is_still_here():
		part()
		return
	if _is_person:
		_walker.step(dt)
		if who == "":  # That was their last step home.
			return
		if there:
			FolkHabits.live(_node as PersonModel, who, game.time(), dt, game.person.global_position)
			if not _walker.is_walking() and _walker.is_seated() and not game.close.is_on():
				_node.rotation.y = lerp_angle(_node.rotation.y, _yaw(), 1.0 - exp(-dt * 3.0))
	if _leaves:
		return
	var away: float = game.person.global_position.distance_to(_area.to_global(_area.at(_by)))
	_off = _off + dt if away > FAR else 0.0
	if there:
		_for += dt
	if _off > GONE or _for > STAYS and not game.close.is_on():
		thank()
		return
	if there:
		_eat(dt)
		if not _said and _for > SAYS_AFTER and game.walker.is_seated() and _is_quiet():
			_said = true
			_speak()


func _is_still_here() -> bool:
	if game.shore == null or not is_instance_valid(_area) or not is_instance_valid(_node) or _area not in game.shore.parts():
		return false
	if _is_person:
		return _area.people.get(who) == _node
	var s := _spots(_area)
	return s != null and s.has(who) and s.ones[who].node == _node


func _eat(dt: float) -> void:
	if _bite > 0.0:
		_bite -= dt
		if _bite <= 0.0 and _is_person:
			(_node as PersonModel).eating = 0.0
		return
	_next -= dt
	if _next > 0.0 or game.close.is_on():
		return
	_next = randf_range(EATS[0], EATS[1])
	if not _fare.is_valid() or not _fare.call():
		return
	_bite = BITE
	if _is_person:
		(_node as PersonModel).eating = 1.0
	else:
		_node.sip()


## Whether the player has a moment, so that nobody talks over anything.
func _is_quiet() -> bool:
	return game.mode == game.Mode.SHORE and not game.hud.is_open() and not game.hud.cloth.open and not game.close.is_on() and not game.walker.is_walking() \
			and not game.hands.busy() and not game.cooking.is_eating() and game.hud.toast_text() == ""


## The first time their own line for this, and from then on what they would say at a table.
func _speak() -> void:
	var lines := [data.lines[who]]
	if game.sim.seen("sat:" + who):
		if _is_person:
			var more := Folk.table_talk(game.sim, who)
			lines = more if not more.is_empty() else lines
		else:
			var words := Named.small_talk(game.sim, who, TeaParty.TABLE)
			if words != "":
				Named.heard(game.sim, who, words)
				lines = [words]
	game.sim.mark_seen("sat:" + who)
	game.sound.play("tap")
	var called := Folk.called(who, game.sim) if _is_person else str(Named.about(who).name)
	game.close.talk(_node, called, lines.map(game.islanders.fill), game.hud.close, {"cast": game.islanders.who_says if _is_person else game.neighbours._who, "who": who})


# --- Going ------------------------------------------------------------------------------------------------------------


## They get up and go back to where they were.
func thank() -> void:
	if who == "" or _leaves:
		return
	_leaves = true
	if not _is_still_here():
		part()
		return
	_get_up()
	if not _is_person:
		_forget()
		return
	_put_back_spot()
	if _node.has_method("play"):
		_node.play("wave")
	_walker.go([_from] as Array[Vector2i], false, _forget)


func _get_up() -> void:
	there = false
	_bite = 0.0
	if _is_person:
		(_node as PersonModel).eating = 0.0
		_node.set("cup", false)
	else:
		_node.sit_at_table(false)
		_spots(_area).ones[who].mood = ""


func _put_back_spot() -> void:
	if _was == null:
		_area.moved.erase(who)
	else:
		_area.moved[who] = _was


## At once: the player has left the beach, or whoever it was isn't drawn any more.
func part() -> void:
	if who == "":
		return
	if is_instance_valid(_area):
		if is_instance_valid(_node):
			if _is_person and _area.people.get(who) == _node:
				_get_up()
				_walker.enter(_from, _area.at, _is_open)
			elif not _is_person and _spots(_area) and _spots(_area).has(who):
				_get_up()
		if _is_person:
			_put_back_spot()
	_forget()


## Whoever keeps track of them has them again: Shore for people, and for animals play/whereabouts.gd, which walks them home.
func _forget() -> void:
	var s := _spots(_area) if is_instance_valid(_area) else null
	if who != "" and not _is_person and s and s.has(who):
		s.ones[who].minds.erase("at")
		game.whereabouts._asked.erase(_place)
	if is_instance_valid(_area):
		_area.led.erase(who)
	who = ""
	there = false
	_leaves = false
	_node = null
	_area = null
	_walker = null
	_fare = Callable()


## What is wrong with the data, or "". For tests.
static func fault() -> String:
	for id: String in data.lines:
		if not Folk.people().has(id) and not Named.all().has(id):
			return "there is nobody called " + id
		if data.lines[id].length() > 110:
			return id + " says too much at once"
	return ""
