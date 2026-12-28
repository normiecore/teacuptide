class_name InsideView
extends Node
## Being inside a house as whoever lives there sees it: the view is close, behind them, and over it is the roof that was
## really built (look/models/overhead.gd). For huts and cottages, the houses drawn with Build, and a friend's.
##
## It comes round slowly as they walk. What stands between it and them melts away. While something is being arranged, and
## for whoever pinches out, the whole room is seen from outside as ever, and pinching out once more leaves.
## It has shots of its own in world/view.gd, whose names begin with "in_", and leaves the others alone.

const SHOTS := ["in_high", "in_low", "in_open"]  ## Under a roof, under a floor above, and under the sky.
const HOLDS := 0.06  ## Seconds the old picture is held, and
const MELTS := 1.1  ## then takes to melt into the other view. Quicker, it would be a flash.
const AFTER := 1.0  ## Seconds after something was put down until the closer view comes back.
const ROUND := 0.62  ## Radians a second it comes round at most,
const GATHERS := 0.8  ## how quickly it gets there, in the same again each second,
const NEARLY := 0.35  ## and how far off it lets be.
const ASIDE := 0.22  ## Radians from straight behind, so that what they walk to isn't hidden by their hat.
const WAITS := 4.0  ## Seconds it leaves the view as the player has turned it.
const CHEST := 0.75  ## Metres over their feet that it circles.
const SHOWN := {"in_high": 1.75, "in_low": 1.9, "in_open": 1.95}  ## Metres of floor behind them that lie in the picture,
const MOST := 1.1  ## and how much further into the room the view goes at most when there isn't as much.
const BESIDE := 0.95  ## Metres between the middle of the picture and a wall beside it, or the eye would look along that from outside.
const STAYS := 0.6  ## Seconds somebody walks about in a drawn house before the view comes close.
const LOOKS := 0.2  ## Seconds from one look at what is in the way to the next.
const COVERS := 0.05  ## Part of the picture a thing may take up before it goes.
const COMES_BACK := 3  ## Looks in a row that something must be out of the way.

const NO_CUT := Vector4(0, 0, 1, 0)

static var off := false  ## For tests that touch things all over a room: every house is seen from outside, as ever.

var game: Node
var wide := false  ## The player has pinched out to see all of the room.
var _shot := ""  ## The view that is wanted, or "" for the usual one,
var _floor := ""  ## which floor of which house it is in,
var _on := false  ## and whether what is overhead is drawn now. It changes once the old picture is held.
var _tile := Vector2i(-99, 0)  ## The tile it looks in at, which waits for that too.
var _before := {}  ## How the player had the view in the garden.
var _rate := 0.0
var _arranging := 0.0
var _arranged := false
var _forced := false
var _walked := 0.0
var _inside := 0.0  ## Seconds they have been in a house.
var _look := 0.0
var _gone := {}  ## What has melted away: uid to how many looks ago it was last in the way.
var _boxes := {}  ## How large each thing is, as long as it stands there: uid to [where, box].
var _houses: Array[Node3D] = []
var _sky := false
var _shift := Vector3.ZERO
var _cuts := [NO_CUT, NO_CUT]


func _init(main: Node) -> void:
	game = main


# --- Where they are -------------------------------------------------------------------------------------------------------


func is_on() -> bool:
	return _shot != ""


## The room of a hut or cottage that the player is in, their own or a friend's, or null.
func room() -> Room:
	if game.rooms.on():
		return game.rooms.room
	return game.together.away.indoors.room if game.together.away.on() else null


## The closer view for where the player is, or "" if they are not in a house.
func _here() -> String:
	if off or game.shore or game.view.shot == "vista":
		return ""
	var in_room := room()
	if in_room:
		return {"floor": "in_low", "": "in_open"}.get(in_room.roofed_with(), "in_high")
	if game.view.shot not in SHOTS + ["home"] or game.mode not in [game.Mode.HOME, game.Mode.VISITING] or game.travel.seated or game.crabs.looks_in(game.walker.tile) != game.walker.tile:
		return ""
	var home: Home = game.here_home()
	var tile: Vector2i = game.walker.tile
	if home.houses.is_open(tile):
		return "in_open"
	if not House.is_room(game.here_sim(), tile):
		return ""
	return "in_low" if home.houses.is_low(tile) else "in_high"


## Which floor they are on, as text.
func _which() -> String:
	if room():
		return "room %s" % [room().get_instance_id()]
	return "%s %s" % [House.is_up(game.walker.tile), House.under_with(game.here_sim(), House.down(game.walker.tile)).hash()]


## Whether something is being arranged, so that the whole room has to be seen.
func _arranges() -> bool:
	if game.build.on or game.hands.busy() or game.rooms.moving_stairs or game.arrange._moving >= 0 or game.on_walls.wants_low():
		return true
	return _arranging > 0.0 and game.arrange._out > 0.1 and not game.arrange.tokens.is_empty()  # Its buttons don't slide away from under a thumb.


# --- The view -------------------------------------------------------------------------------------------------------------


## The name of the view a room is seen in: the closer one, or `usual`.
func shot(usual: String) -> String:
	return _shot if is_on() else usual


## They have just come in or gone up, behind a picture that covers everything: the view is there at once.
func begin() -> void:
	wide = false
	_arranging = 0.0
	_shot = _here()
	_floor = _which()
	_settle()
	_place_view()


## Somebody else wants the usual view of home now.
func let_go() -> void:
	if is_on():
		wide = true
		_go_to("")
		_settle()


## Call it every frame, before the view follows.
func step(dt: float) -> void:
	if game.view.shot == "framed":  # A talk or some work from close by. It comes back to the view it left.
		return
	if is_on() and game.view.shot not in SHOTS:  # Somebody has gone off to something else.
		_shot = ""
		_before = {}
		_rate = 0.0
		game.view.rests = 0.0
	_arranging = AFTER if _arranges() else maxf(0.0, _arranging - dt)
	var here := _here()
	if here == "":
		wide = false
	var to := "" if wide or _arranging > 0.0 or game.showing.is_on() else here
	var which := _which() if here != "" else ""
	_inside = _inside + dt if to != "" else 0.0
	if to != "" and _shot == "" and _inside < STAYS and game.walker.is_walking() and room() == null:
		return  # They may only be on their way through.
	if to != _shot or to != "" and which != _floor:
		_go_to(to)
	_floor = which
	if here == "":
		_before = {}
	if is_on():
		_come_round(dt)
	elif game.view.rests != 0.0:
		game.view.rests = 0.0


func _go_to(to: String) -> void:
	if not is_on() and room() == null and _before.is_empty():
		_before = game.view.kept()
	_shot = to
	game.view.blink(HOLDS, MELTS)
	_place_view()


func _place_view() -> void:
	var view: View = game.view
	_rate = 0.0
	if is_on():
		view.shot = _shot
		view.rests = _behind()
		view.recentre()
		_shift = _further_in()
		return
	view.rests = 0.0
	view.shot = room().level if room() else "home"
	view.recentre()
	if room() == null and not _before.is_empty():
		for part: String in _before:
			view.set(part, _before[part])


## How far round from where the view starts it is behind the person's back.
func _behind() -> float:
	return wrapf(game.person.rotation.y + PI + ASIDE - View.SHOTS[_shot].yaw, -PI, PI)


## Slowly round behind them while they walk. It doesn't while a finger turns it, nor for a while after.
func _come_round(dt: float) -> void:
	var view: View = game.view
	var walks: bool = game.walker.is_walking()
	_walked = _walked + dt if walks else 0.0
	_shift = _shift.lerp(_further_in(), 1.0 - exp(-dt * 1.6))
	view.rests = _behind()
	var off := wrapf(view.rests - view.turn, -PI, PI)
	var hands_off: bool = game._touches.is_empty() and game.time() - game._turned_at > WAITS
	if view.still:
		return
	var to := 0.0
	if hands_off and walks and _walked > 0.15 and absf(off) > NEARLY:
		to = signf(off) * minf((absf(off) - NEARLY) * 1.4, ROUND)
	_rate = move_toward(_rate, to, GATHERS * dt * (1.0 if to != 0.0 else 1.6))
	view.turn += _rate * dt


## Pinching out sees all of the room, and pinching right in comes back. Returns whether this was one of the two.
func pinched(past: float) -> bool:
	if past > 1.02 and is_on():
		wide = true
	elif past < 0.98 and wide and _here() != "":
		wide = false
	else:
		return false
	return true


## The point it circles: the person, and a little further into the room when the floor would end in the picture.
func focus() -> Vector3:
	return game.person.global_position + Vector3(0, CHEST, 0) + _shift


## Which way the view looks along the ground, once it has settled.
func _ahead() -> Vector3:
	var home: Home = game.here_home()
	var yaw: float = home.global_rotation.y + View.SHOTS[_shot].yaw + game.view.turn
	return -Vector3(sin(yaw), 0, cos(yaw))


## How far into the room it has to be moved, for the picture to end on the floor and not beyond it.
func _further_in() -> Vector3:
	var home: Home = game.here_home()
	var ahead := _ahead()
	var back := 0.0
	while back < SHOWN[_shot] and _has_floor(home.to_local(game.person.global_position - ahead * (back + 0.2))):
		back += 0.2
	var in_front := 0.0
	while in_front < MOST and _has_floor(home.to_local(game.person.global_position + ahead * (in_front + 0.2))):
		in_front += 0.2
	var out := ahead * minf(maxf(0.0, SHOWN[_shot] - back), in_front)
	var right := Vector3(-ahead.z, 0, ahead.x)
	var free := [0.0, 0.0]
	for i in 2:
		while free[i] < BESIDE * 2.0 and _has_floor(home.to_local(game.person.global_position + right * [-1.0, 1.0][i] * (free[i] + 0.1))):
			free[i] += 0.1
	if minf(free[0], free[1]) < BESIDE:
		var to := minf(BESIDE, (free[0] + free[1]) * 0.5)  # To the middle of a narrow one.
		out += right * (to - free[0] if free[0] < free[1] else free[1] - to)
	return out


func _has_floor(at: Vector3) -> bool:
	var home: Home = game.here_home()
	var tile: Vector2i = home.tile_at(at)
	if room():
		return Content.rect_of(room().level).has_point(tile)
	return home.houses.is_together(game.walker.tile, House.up(tile) if House.is_up(game.walker.tile) and not House.is_up(tile) else tile)


## The middle of a room's view: `usual`, unless this one has it.
func circled(usual: Vector3) -> Vector3:
	return focus() if is_on() else usual


# --- What is drawn --------------------------------------------------------------------------------------------------------


## For a picture taken from an eye of its own: whether it has what is overhead in it, as the closer view does.
func cover(on: bool) -> void:
	_forced = on
	var home: Home = game.here_home()
	if room():
		room().under = on or _on
		room().look_from(game.view.global_position)
	else:
		home.houses.under = on or _on


## The tile the houses are looked into at. Another floor only shows once the old picture is held.
func looks_in(on: Vector2i) -> Vector2i:
	return _tile if is_on() and game.view.is_leaving() and _tile.x > -99 else on


## Call it every frame, after the view has followed: whatever is to change is changed behind the old picture.
func settle(dt: float) -> void:
	if game.view.is_leaving():
		return
	_settle()
	_cut()
	_look -= dt
	if _look <= 0.0:
		_look = LOOKS
		_clear()


## What stands outside the house on the eye's side of it isn't drawn: the eye is out there, and may even be in a bank that the
## house stands against.
func _cut() -> void:
	var cuts := [NO_CUT, NO_CUT]
	if _on and game.view.shot in SHOTS and room() == null:
		var home: Home = game.here_home()
		var n := 0
		for side: Array in home.houses.past(_tile, home.to_local(game.view.global_position)):
			if n < 2:
				var way: Vector3 = home.global_basis * side[0]
				cuts[n] = Vector4(way.x, way.z, way.dot(home.to_global(side[0] * (side[1] + 0.12))), 0)
				n += 1
	if cuts != _cuts:
		_cuts = cuts
		RenderingServer.global_shader_parameter_set("g_cut_a", cuts[0])
		RenderingServer.global_shader_parameter_set("g_cut_b", cuts[1])


func _settle() -> void:
	_on = is_on() and game.view.shot in SHOTS + ["framed"]
	_tile = game.walker.tile
	var in_room := room()
	if in_room:
		in_room.under = _on or _forced
		var open := _on and _shot == "in_open"
		if open != _sky:
			_sky = open
			game.look.show_outside(open)
	else:
		_sky = false
		game.here_home().houses.under = _on or _forced


# --- What is in the way ---------------------------------------------------------------------------------------------------


## What stands between the eye and the person melts away, and comes back once it doesn't.
func _clear() -> void:
	var home: Home = game.here_home()
	var on: bool = _on and game.view.shot in SHOTS
	if not on and _gone.is_empty() and _houses.is_empty():
		return
	var met := {}
	if on:
		var eye: Vector3 = game.view.global_position
		var all := _rays(eye)
		var they := _person_rays()
		var far := eye.distance_to(game.person.global_position) + 2.5
		for uid: int in home.things:
			var thing: Node3D = home.things[uid]
			if not _gone.has(uid) and not thing.is_visible_in_tree() or thing.global_position.distance_to(eye) > far:
				continue
			var box := _box_of(uid, thing)
			if box.size.y < 0.25:
				continue
			var hits := 0
			for to: Vector3 in all:
				hits += int(box.intersects_segment(eye, to) != null)
			if hits > all.size() * (COVERS if _is_with_us(thing) else 0.0) or box.has_point(eye) or box.size.y > 0.7 and Array(they).any(func(to: Vector3) -> bool: return box.intersects_segment(eye, to) != null):
				met[uid] = true
		if room() == null:
			_clear_houses(eye, all)
	else:
		_clear_houses(Vector3.ZERO, PackedVector3Array())
	for uid: int in met:
		if not _gone.has(uid):
			home.melt_thing(uid, false)
		_gone[uid] = 0
	for uid: int in _gone.keys():
		if met.has(uid):
			continue
		_gone[uid] += 1
		if _gone[uid] >= COMES_BACK or not on:
			_gone.erase(uid)
			if home.things.has(uid):
				home.melt_thing(uid, true)


func _clear_houses(eye: Vector3, rays: PackedVector3Array) -> void:
	var home: Home = game.here_home()
	var now: Array[Node3D] = []
	if not rays.is_empty():
		now = home.houses.in_the_way(home.to_local(game.person.global_position), func(box: AABB) -> bool: return ClearWay._meets(home.global_transform * box, eye, rays))
	for house: Variant in _houses:
		if is_instance_valid(house) and house not in now:
			Melt.turn(house, true, game.look)
	for house in now:
		Melt.turn(house, false, game.look)
	_houses = now


## Everything comes back at once: the home is about to be another one.
func forget() -> void:
	var home: Home = game.here_home()
	for uid: int in _gone:
		if home.things.has(uid):
			home.show_thing(uid, true)
	for house: Variant in _houses:
		if is_instance_valid(house):
			house.visible = true
	_gone.clear()
	_houses.clear()
	_boxes.clear()
	_on = false
	_cut()


## Whether it stands in the same room as they do.
func _is_with_us(thing: Node3D) -> bool:
	return room() != null or game.here_home().houses.is_together(game.walker.tile, game.here_home().tile_at(thing.position))


func _box_of(uid: int, thing: Node3D) -> AABB:
	var known: Array = _boxes.get(uid, [])
	if known.is_empty() or known[0] != thing.global_transform:
		var was := thing.visible
		thing.visible = true
		known = [thing.global_transform, CloseUp.room_of(thing)]
		thing.visible = was
		_boxes[uid] = known
	return known[1]


## Lines from the eye through the picture, that end where the person is.
func _rays(eye: Vector3) -> PackedVector3Array:
	var view: View = game.view
	var out := PackedVector3Array()
	var up := tan(deg_to_rad(view.fov) * 0.5)
	var shape: Vector2 = view.get_viewport().get_visible_rect().size
	var far: float = (game.person.global_position + Vector3(0, CHEST, 0) - eye).dot(-view.global_basis.z) * 0.9
	for i in 6:
		for j in 9:
			var way := Vector3((i / 2.5 - 1.0) * up * shape.x / shape.y, (1.0 - j / 4.0) * up, -1.0) * 0.96
			out.append(eye + view.global_basis * way * far)
	return out


func _person_rays() -> PackedVector3Array:
	var foot: Vector3 = game.person.global_position
	var side: Vector3 = game.view.global_basis.x * 0.22
	return PackedVector3Array([foot + Vector3(0, 0.35, 0), foot + Vector3(0, 0.8, 0) + side, foot + Vector3(0, 0.8, 0) - side, foot + Vector3(0, 1.25, 0)])


# --- Out, and what is behind the walls ------------------------------------------------------------------------------------


## Whether something on this tile can be touched: from inside a house, nothing behind its walls can.
func reaches(tile: Vector2i) -> bool:
	return not is_on() or room() != null or _shot == "in_open" or game.here_home().houses.is_together(game.walker.tile, tile)


## Whether there are walls round them that a touch doesn't go through: a drawn house, seen from within.
func walls_in() -> bool:
	return is_on() and room() == null and _shot != "in_open"


## The word on the button that leads out, or "".
func way_out() -> String:
	return game.words.inside.way_out if is_on() and (room() == null or game.rooms.on()) else ""


## Out by the button.
func go_out() -> void:
	if game.rooms.on():
		game.rooms.leave()
		return
	var ends: Array[Vector2i] = []
	for door: Array in _doors(false):
		ends.append(door[1])
	game.sound.play("step")
	if not ends.is_empty():
		game.walker.go(ends, false)
	if not game.walker.is_walking():  # Something stands in the way. The button leads out all the same.
		_put_out()


## Beside the house at once, at the nearest place that is free.
func _put_out() -> void:
	var home: Home = game.here_home()
	var sim: Sim = game.here_sim()
	var from := House.down(game.walker.tile)
	var best: Variant = null
	for level: String in sim.state.home.terraces:
		for tile: Vector2i in sim.tiles_of(level):
			if not House.is_up(tile) and not House.is_room(sim, tile) and game.open_at_home(tile) and (best == null or (tile - from).length_squared() < (best - from).length_squared()):
				best = tile
	if best != null:
		game.walker.enter(best, home.tile_middle, game.open_at_home)


## The doors of the house they are in: [the tile inside, the tile outside, the middle of its foot]. `seen` ones only are in the picture.
func _doors(seen: bool) -> Array:
	var sim: Sim = game.here_sim()
	var home: Home = game.here_home()
	var out := []
	var plan := House.plan(sim)
	var house := House.under_with(sim, House.down(game.walker.tile))
	for line: Vector3i in plan.sides:
		var side: Array = plan.sides[line]
		if side[2] != "door" and (seen or side[2] != "open"):
			continue
		if side[0] not in house or House.is_up(side[0]) or seen and (House.is_up(game.walker.tile) or not home.houses.wall_shows(side[0], side[1])):
			continue
		var way: Vector2i = Rims.SIDES[side[1]]
		if game.open_at_home(side[0] + way):
			out.append([side[0], side[0] + way, home.to_global(home.tile_middle(side[0]) + Vector3(way.x, 0, way.y) * 0.5)])
	return out


## A touch on a door of a drawn house goes out by it. In a hut or a cottage play/indoors.gd does that.
func tap_door(at: Vector2, near: float) -> bool:
	if not is_on() or room():
		return false
	for door: Array in _doors(true):
		for high: float in [0.45, 0.9, 1.35]:
			if game.screen_gap(door[2] + Vector3(0, high, 0), at) < minf(30.0, near):
				game.sound.play("step")
				went("way_out")
				game.walker.go([door[1]] as Array[Vector2i], false)
				return true
	return false


# --- What a way is called, the first time ---------------------------------------------------------------------------------


## The stairs and the door in the picture, until each has been used once: {name: [a point in the world, what a touch does, what it was seen as]}.
func _ways() -> Dictionary:
	var out := {}
	if not is_on() or game.view.is_leaving() or game.hud.is_open() or game.mode == game.Mode.MOVING:
		return out
	var words: Dictionary = game.words.inside
	var up_here := false
	var stair: Variant = null
	var door: Variant = null
	var in_room := room()
	if in_room:
		up_here = in_room.level == Loft.LEVEL
		if up_here:
			stair = in_room.to_global(in_room.door_points()[0] + Vector3(0, 0.6, 0))
		elif not in_room.stair_points().is_empty():
			stair = in_room.to_global(in_room.stair_points()[2])
		if not up_here and in_room.door_points().size() > 1:
			door = in_room.to_global(in_room.door_points()[3])
	else:
		var home: Home = game.here_home()
		var stairs: Dictionary = House.plan(game.here_sim()).stairs
		up_here = House.is_up(game.walker.tile)
		for tile: Vector2i in stairs:
			if House.is_up(tile) == up_here and home.houses.is_together(tile, game.walker.tile):
				stair = home.to_global(home.tile_middle(tile) + Vector3(0, 0.6 if up_here else 1.3, 0))
		var doors := _doors(true)
		if not doors.is_empty():
			door = doors[0][2] + Vector3(0, 0.95, 0)
	if stair != null and not game.sim.seen("told:stairs"):
		out[words.stairs] = [stair, words.down if up_here else words.up, "stairs"]
	if door != null and not game.sim.seen("told:way_out"):
		out[words.door] = [door, words.out, "door"]
	return out


## Shows the names over the ways out, with whatever else has one.
func name_ways(at: Dictionary) -> void:
	var does: Dictionary = game._does()
	var ways := _ways()
	for name_: String in ways:
		var where: Vector3 = ways[name_][0]
		if game.view.is_position_behind(where) or not at.is_empty():
			continue
		var there: Vector2 = game.view.unproject_position(where)
		if game.get_viewport().get_visible_rect().grow(-30).has_point(there):
			at[name_] = there
			if does.is_empty():
				does = {name_: game.words.hints.touch_to % ways[name_][1]}
	game.hud.show_labels(at, does)


## Whether this is the name of a way out, and not of a thing.
func names(label: String) -> bool:
	return label in [game.words.inside.stairs, game.words.inside.door]


## Somebody has gone by the stairs, or by the door.
func went(by: String) -> void:
	if not game.sim.seen("told:" + by):
		game.sim.mark_seen("told:" + by)
