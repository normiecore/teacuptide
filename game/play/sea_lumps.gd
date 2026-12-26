class_name SeaLumps
extends Node
## The lump that the sea has left at the water's edge, until it is in the satchel. What is in it and when the next one
## comes is in core/sea_finds.gd. It lies in the shallows wherever the crab rests, one step from dry sand.
##
## It is never seen to appear. It is there when the crab gets to a place, or when somebody sets off down to the beach, or it
## comes while nobody is looking that way.
##
## A big one goes home in both arms, slowly, and is put down beside the workbench. There it lies, crusted or clean, until it is
## mended, and a touch on it goes to the bench. Without a workbench it lies somewhere near.

## The tile to pick it up from, and the way the water is from there. Each is low sand that runs gently into the sea, near where
## one steps ashore, with nothing of its own on it, and where no leg or claw comes while the crab settles. sea_lumps_test.gd looks at every one.
const EDGES := {
	"long_sand": [[13, 13, 0, 1], [1, 12, 0, 1]],
	"river_mouth": [[6, 6, 1, 0], [6, 5, 1, 0]],
	"grass_shoulder": [[8, 14, 0, 1], [14, 12, 0, 1]],
	"sounding_caves": [[9, 13, -1, 0], [9, 11, -1, 0]],
	"washing_cove": [[11, 12, 0, 1], [4, 12, 0, 1]],
}
const OUT := [0.46, 0.52, 0.58, 0.64, 0.70]  ## How far from the middle of that tile it lies: the first that is under water. The feet of whoever stands there stay clear of it.
const OUT_BIG := [0.72, 0.78, 0.84]
const DEEPEST := -0.22  ## A big one never goes under further than this.
const SHALLOW := -0.07
const HIGH := 0.18  ## Its middle, for a finger.
const HIGH_BIG := 0.30
const EVERY := 0.5
const IN_ARMS := Transform3D(Basis.IDENTITY, Vector3(0, 0.47, 0.44))  ## In the space of the player's own person.
const ARMS_SIZE := 0.86  ## A little smaller there, or it would hide whoever carries it.
const SLOW := 0.6  ## What is left of the usual walk.
const WAITS := 1.0  ## Seconds at home before it is put down.
const TRIES := 3
const SETTLES := 0.45
const NEAR := 2.5  ## From further off it isn't seen to go there.
const ROUND := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]

const NOWHERE := Vector2i(-99, 0)

var game: Node
var _node: Node3D
var _tile := Vector2i(-99, 0)
var _beach: Shore
var _laid := ""  ## Which lump it is and at which stop.
var _stop := ""  ## The stop that was looked over last.
var _nowhere := false  ## There is one, and this beach has no place for it.
var _busy := false
var _mode := -1
var _look_in := 0.0
var _arms := Armful.new()
var _slowed := false
var _home_for := 0.0
var _tried := 0  ## So often they have been sent to put it down.
var _lying: Node3D  ## The big one in the garden,
var _lying_as := ""
var _lying_on := NOWHERE
var _from: Variant = null  ## where it comes down from, and how far it has come.
var _settled := 1.0


func _init(main: Node) -> void:
	game = main


## A new visit, or another home.
func begin() -> void:
	_clear()
	_forget_arms()
	_take_up()
	_home_for = 0.0
	_tried = 0
	_stop = ""
	_look_in = 0.0
	_busy = false


func step(dt: float) -> void:
	var sets_off: bool = game.mode == game.Mode.MOVING and _mode != game.Mode.MOVING and game.shore == null
	_mode = game.mode
	_look_in -= dt
	if _look_in <= 0.0 or sets_off:
		_look_in = EVERY
		_look_over(sets_off)
		_look_home()
	_catch_light()
	_carry(dt)
	_settle(dt)


func _clear() -> void:
	if is_instance_valid(_node):
		_node.queue_free()
	_node = null
	_tile = Vector2i(-99, 0)
	_laid = ""


func _look_over(sets_off: bool) -> void:
	var sim: Sim = game.sim
	if _busy or sim.is_walking() or game.is_coming_in():
		return
	var stop := "%s %s" % [sim.state.crab.place, sim.state.crab.walks]
	var just_here := stop != _stop
	_stop = stop
	_nowhere = false
	if not SeaFinds.is_ashore(sim) or game.together.away.on():
		_clear()
		return
	var it := SeaFinds.lump(sim)
	var which := "%s %s %d" % [stop, it.id, int(it.n)]
	if which == _laid:
		return
	_clear()
	var edge := _edge(game.ashore.land(), which)
	_nowhere = edge.is_empty()
	if _nowhere:
		return
	var big := SeaFinds.is_big(it.id)
	var at := _lies(game.ashore.land(), edge, big)
	if just_here or sets_off or not _is_seen(game.ashore.land().global_transform * at):
		_lay(Vector2i(edge[0], edge[1]), at, big)
		_laid = which


func _lay(tile_: Vector2i, at: Vector3, big: bool) -> void:
	_beach = game.ashore.land()
	_tile = tile_
	_node = Node3D.new()
	_beach.add_child(_node)
	_node.position = at
	_node.rotation.y = 0.6 * sin(tile_.x * 2.0 + tile_.y)
	Gather.edge(game.look.put_mesh(LumpModels.big() if big else LumpModels.ashore(), _node), game.look)
	var star := Shore._star()
	star.name = "star"
	star.position = Vector3(0, 0.95 if big else 0.62, 0)
	star.visible = false
	_node.add_child(star)
	if _beach.is_far:
		for part: GeometryInstance3D in _node.find_children("*", "GeometryInstance3D", true, false):
			game.look.set_far(part)


## One of the places on this beach that is free now, the same for the whole of a stop, or [].
func _edge(beach: Shore, which: String) -> Array:
	var all: Array = EDGES.get(beach.place, [])
	var from := absi(hash(which))
	for i in all.size():
		var edge: Array = all[(from + i) % all.size()]
		if _is_free(beach, Vector2i(edge[0], edge[1])):
			return edge
	return []


func _is_free(beach: Shore, at: Vector2i) -> bool:
	var close := func(t: Vector2i) -> bool: return maxi(absi(t.x - at.x), absi(t.y - at.y)) <= 1
	return beach.can_walk(at) and not (beach.berg and Iceberg.has(at)) and not close.call(game.tides.tile()) and not game.crabs.lying_at().any(close)


static func _lies(beach: Shore, edge: Array, big := false) -> Vector3:
	var foot := beach.at(Vector2i(edge[0], edge[1]))
	var at := Vector3.ZERO
	for out: float in (OUT_BIG if big else OUT):
		at = foot + Vector3(edge[2], 0, edge[3]) * out
		at.y = beach.floor_at(at.x, at.z) - 0.02
		if at.y < SHALLOW:
			break
	if big:
		at.y = maxf(at.y, DEEPEST)
	return at


## Whether somebody would see it come.
func _is_seen(at: Vector3) -> bool:
	return [Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), Vector3(0, 0.6, 0)].any(func(by: Vector3) -> bool: return game.view.is_position_in_frustum(at + by))


func _catch_light() -> void:
	if not is_instance_valid(_node):
		return
	var star: Node3D = _node.get_node("star")
	if _busy:
		star.visible = false
	elif game.nipper.asks_for("lump"):
		game.nipper.shine(star)
	else:
		var s := (fposmod(game.time() + 0.6, 3.4) - 1.1) / 0.85
		star.visible = s > 0.0 and s < 1.0
		star.scale = Vector3.ONE * maxf(0.01, sin(clampf(s, 0.0, 1.0) * PI))


## Where to stand for it, for Nipper.
func tile() -> Vector2i:
	return _tile if is_instance_valid(_node) else Vector2i(-99, 0)


## Whether an idea about fetching it would lead somewhere. Not on a beach without a place for it, nor until it has been laid
## there for somebody who is on it already.
func can_be_fetched() -> bool:
	return not _nowhere and (game.shore == null or tile().x > -90)


## How far a touch is from it, or INF when it is too far or there is nothing.
func gap(at: Vector2) -> float:
	if not is_instance_valid(_node) or _busy or game.shore == null or game.sim.walked_in != "" or game.together.away.on():
		return INF
	var away: float = game.screen_gap(_node.global_position + Vector3(0, HIGH_BIG if SeaFinds.is_big(SeaFinds.lump(game.sim).get("id", "")) else HIGH, 0), at)
	return away if away < game.REACH * 1.15 else INF


func tap_ashore(at: Vector2) -> bool:
	if gap(at) == INF:
		return false
	game.sound.play("tap")
	if not SeaFinds.can_take(game.sim):
		game.hud.say(game.words.sea_lumps.full, 4.5)
		return true
	game.walker.go([_tile] as Array[Vector2i], false, _reach)
	return true


func _reach() -> void:
	if _busy or not is_instance_valid(_node) or game.shore != _beach or not SeaFinds.is_ashore(game.sim):
		return
	_busy = true
	var way: Vector3 = _node.global_position - game.person.global_position
	game.person.rotation.y = atan2(way.x, way.z) - game.shore.rotation.y
	game.person.action = "pick"
	await get_tree().create_timer(0.45).timeout
	if game.person.action == "pick":
		game.person.action = ""
	_busy = false
	if not is_instance_valid(_node) or game.shore != _beach:
		return
	var it := SeaFinds.lump(game.sim)
	if not SeaFinds.take(game.sim):
		return
	game.sound.effect("splash", 0.9, 0.7)
	game.sound.play("pick")
	game.hands.puff(_node.global_position * Vector3(1, 0, 1), 0.5)
	var node := _node
	_node = null
	_clear()
	node.get_node("star").queue_free()
	if SeaFinds.in_arms(game.sim):
		game.buzz(0.5)
		var from := node.global_transform
		node.reparent(game)
		_arms.hold(node, from)
	else:
		game.into_satchel(node, node.queue_free)
	_tell(it)
	game.save()


## What it looks like under all that, the first time there is one of its kind, and once ever where it is cleaned.
func _tell(it: Dictionary) -> void:
	var said: Dictionary = game.words.sea_lumps
	var told: Dictionary = SeaFinds.of(game.sim).told
	if int(it.n) > 0:
		game.hud.got(said.name)
		return
	var line: String = SeaFinds.all()[it.id].crusted
	if not told.has("where"):
		told.where = true
		line += " " + said.where
		for idea: String in ["lump", "lump_home", "lump_clean", "lump_mend"]:  # He has said it now, and needn't explain it again.
			game.nipper.knows(idea)
			game.sim.mark_seen(Arrivals.GOT + Tasks.LUMP + ":" + idea)
	if SeaFinds.is_big(it.id) and not told.has("heavy"):
		told.heavy = true
		line += " " + said.heavy
	game.nipper.say(line)


# --- In both arms -----------------------------------------------------------------------------------------------------


func _carry(dt: float) -> void:
	if not SeaFinds.in_arms(game.sim) or game.together.away.on() or not is_instance_valid(game.person) or not game.person.is_inside_tree():
		_forget_arms()
		return
	if not is_instance_valid(_arms.node):
		var node := Node3D.new()
		game.add_child(node)
		Gather.edge(game.look.put_mesh(LumpModels.big(), node), game.look)
		_arms.hold(node)
	_arms.step(dt, game, game.person.action != "" or game.pastimes.is_on(), IN_ARMS, ARMS_SIZE, Vector2(0.75, -0.02))
	game.walker.pace = minf(game.walker.pace, SLOW)
	_slowed = true
	_come_home(dt)


func _forget_arms() -> void:
	var node := _arms.let_go(game.person)
	if is_instance_valid(node):
		node.queue_free()
	if _slowed:
		game.walker.pace = 1.0
	_slowed = false


## They are in a house, or at somebody else's home. It waits, and nothing of it is seen.
func set_aside() -> void:
	_forget_arms()
	_home_for = 0.0


## Once they are at home and not in the middle of anything, they walk over to the workbench and put it down.
func _come_home(dt: float) -> void:
	var calm: bool = game.shore == null and game.mode == game.Mode.HOME and not game.pastimes.is_on() and not game.hud.is_open() and not game.hud.framing and not game.quiet.resting() \
			and game._close_for <= 0.0 and not game.close.has_view() and not game.hands.busy() and not game.walker.is_walking() and game.person.action == ""
	_home_for = _home_for + dt if calm else 0.0
	if _home_for < WAITS:
		return
	_home_for = 0.0
	var to := _place_at_home()
	if to == NOWHERE or _tried >= TRIES:  # Nowhere to go, or the way there is shut.
		_put_down()
		return
	_tried += 1
	game.walker.go([to] as Array[Vector2i], true, _put_down)


func _put_down() -> void:
	if not SeaFinds.put_down(game.sim):
		return
	_tried = 0
	var node: Node3D = _arms.node
	_from = node.global_transform if is_instance_valid(node) and node.is_inside_tree() else null
	_forget_arms()
	_look_home()
	game.buzz(0.4)
	var bench := not _bench().is_empty()
	var told: Dictionary = SeaFinds.of(game.sim).told
	var line := "down" if bench else "down_alone"
	if not told.has(line):
		told[line] = true
		game.nipper.say(game.words.sea_lumps[line])
	game.save()


# --- In the garden ----------------------------------------------------------------------------------------------------


## Whether the big one is seen there, so that it isn't in the satchel as well.
func lies_at_home() -> bool:
	return _lying_on != NOWHERE and is_instance_valid(_lying)


## Nobody walks through it.
func lies_on(tile_: Vector2i) -> bool:
	return tile_ == _lying_on


func _take_up() -> void:
	if is_instance_valid(_lying):
		_lying.queue_free()
	_lying = null
	_lying_as = ""
	_lying_on = NOWHERE


## Puts it where it lies, and somewhere else once something is built there.
func _look_home() -> void:
	var it := SeaFinds.lump(game.sim)
	if not SeaFinds.in_bag(game.sim) or not SeaFinds.is_big(it.id) or game.together.away.on() or game.rooms.on():
		_take_up()
		return
	var stays := _lying_on
	_lying_on = NOWHERE  # Or it would be in its own way.
	if stays == NOWHERE or not _is_open(stays) or stays == game.walker.tile and game.shore == null:
		stays = _place_at_home()
	_lying_on = stays
	if stays == NOWHERE:
		_take_up()
		return
	var clean := SeaFinds.is_clean(it)
	var as_ := "%s %s" % [it.id, clean]
	if as_ != _lying_as or not is_instance_valid(_lying):
		if is_instance_valid(_lying):
			_lying.queue_free()
		_lying = Node3D.new()
		game.home.add_child(_lying)
		Gather.edge(game.look.put_mesh(CleaningStage.bare(it.id) if clean else LumpModels.big(), _lying), game.look)
		_lying_as = as_
		_settled = 1.0
		if _from is Transform3D:
			_from = game.home.global_transform.affine_inverse() * (_from as Transform3D)
			_settled = 0.0 if (_from as Transform3D).origin.distance_to(_rests().origin) < NEAR else 1.0
	if _settled >= 1.0:
		_lying.transform = _rests()


func _rests() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.5 * sin(_lying_on.x * 2.0 + _lying_on.y)), game.home.tile_middle(_lying_on))


func _settle(dt: float) -> void:
	if not is_instance_valid(_lying):
		return
	_lying.visible = game.home.visible and game.furniture.sets.craft.cleaning == null  # Then it is on the bench.
	if _settled >= 1.0:
		return
	_settled = minf(1.0, _settled + dt / SETTLES) if not game.view.still else 1.0
	var at := (_from as Transform3D).orthonormalized().interpolate_with(_rests(), smoothstep(0.0, 1.0, _settled))
	at.origin.y += 0.12 * sin(_settled * PI)
	_lying.transform = Transform3D(at.basis * lerpf(ARMS_SIZE, 1.0, _settled), at.origin)
	if _settled >= 1.0:
		_from = null
		game.sound.effect("place_stone", 0.7, 1.0)
		game.hands.puff(_lying.global_position, 0.6)


## Beside the workbench, or as near as there is room, or near the player without one. Never where it would shut a way.
func _place_at_home() -> Vector2i:
	var bench := _bench()
	var from: Vector2i = Sim.tile_of(bench) if not bench.is_empty() else game.walker.tile if game.shore == null else Vector2i(2, 2)
	var level: String = game.sim.terrace_of(from)
	for r in range(1, 7):
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var t := from + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and game.sim.terrace_of(t) == level and _is_open(t) and _leaves_ways(t) and (game.shore != null or t != game.walker.tile):
					return t
	return NOWHERE


func _is_open(t: Vector2i) -> bool:
	return game.open_at_home(t)


## The open squares round this one hang together without it.
func _leaves_ways(t: Vector2i) -> bool:
	var open := ROUND.map(func(d: Vector2i) -> bool: return _is_open(t + d))
	var gaps := range(8).filter(func(i: int) -> bool: return open[i] and not open[(i + 1) % 8]).size()
	return gaps == 1 or gaps == 0 and open[0]


## How far a touch at home is from it, or INF when it is too far or there is nothing.
func gap_home(at: Vector2) -> float:
	if not lies_at_home() or not _lying.is_visible_in_tree() or game.view.is_position_behind(_lying.global_position):
		return INF
	var away: float = game.screen_gap(_lying.global_position + Vector3(0, HIGH_BIG, 0), at)
	return away if away < game.REACH else INF


## A touch on it is a touch on the workbench.
func tap_home(at: Vector2) -> bool:
	var away := gap_home(at)
	if away == INF or away > game.hands.gap_to_thing:
		return false
	game.sound.play("tap")
	to_bench()
	return true


# --- From the satchel ---------------------------------------------------------------------------------------------------


## Over to the workbench with it, as a touch on the bench does, or to whatever comes before that.
func to_bench() -> void:
	game.hud.cloth.open = false
	if game.travel.seated:
		game.travel.leave()
	var bench := _bench()
	if bench.is_empty() and game.rooms.on():
		await game.rooms.leave()
		if game.rooms.on() or game.mode != game.Mode.HOME:
			return
		bench = _bench()
	if not bench.is_empty():
		game.uses.touch(bench, game.hands.finger)
		return
	var house := Rooms.house_with(game.sim, SeaFinds.BENCH)
	if house.has("uid"):
		game.nipper.say(game.words.guide.lump_inside.say)
		game.nipper.point_out(int(house.uid))
	elif not house.is_empty():
		game.satchel.open("", house.id)
	else:
		game.satchel.open("" if game.sim.stored_count(SeaFinds.BENCH) > 0 else "making", SeaFinds.BENCH)


func _bench() -> Dictionary:
	for item: Dictionary in game.sim.state.home.items:
		if item.id == SeaFinds.BENCH:
			return item
	return {}
