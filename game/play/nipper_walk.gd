class_name NipperWalk
extends RefCounted
## Where Nipper stands, and how he gets there without being in the way. play/nipper.gd decides what he is about.

const SPEED := 3.6

var nipper: Nipper
var _hop_high := 0.7
var _goes := false  ## He is on his way home from a beach.
var _at_home := Vector2i(2, 5)  ## The tile he left there.
var _watched := -1  ## The thing being made that he has already stepped back from.
var game: Node:
	get: return nipper.game


func _init(of: Nipper) -> void:
	nipper = of


func _stand(dt: float) -> void:
	var parent: Node3D = game.home
	var stays := nipper.stays_home()
	var size := Nipper.SMALLER if stays else 1.0
	if nipper.body.scale.x != size:  # Too slowly to be noticed.
		nipper.body.scale = Vector3.ONE * (move_toward(nipper.body.scale.x, size, dt * 0.02) if nipper.is_here() and nipper.body.scale.x > size else size)
	if stays:
		if _stays_out(dt):
			return
		parent = game.shore if game.shore else game.home
	elif game.mode == game.Mode.MOVING:
		parent = game.person
	elif game.shore:
		parent = game.shore
	if nipper.body.get_parent() != parent:
		nipper._hop_from = nipper.body.global_position
		nipper._hop = 0.0
		nipper.life.stop()
		nipper.body.reparent(parent)
		nipper.body.scale = Vector3.ONE * size
		nipper._path.clear()
		if stays and parent == game.home:
			nipper._tile = _at_home
			nipper.body.position = nipper._middle(_at_home)
			nipper._hop = 1.0
		elif parent != game.person:
			nipper._tile = _beside(game.walker.tile, 2)
	var rest := Vector3.ZERO
	if parent == game.person:
		rest = nipper.life.on_hat()
	elif nipper.sits_along():
		rest = Travel.SEAT + Vector3(0.95, 0.02, -0.15)
	else:
		if nipper._hop >= 1.0:
			_walk(dt)
		if nipper._hop >= 1.0:
			return
		rest = nipper._middle(nipper._tile)
	if nipper._hop < 1.0:
		nipper._hop = minf(1.0, nipper._hop + dt / 0.45)
		var to: Vector3 = parent.global_transform * rest
		nipper.body.global_position = nipper._hop_from.lerp(to, smoothstep(0.0, 1.0, nipper._hop)) + Vector3(0, sin(nipper._hop * PI) * _hop_high, 0)
		nipper.body.flying = nipper._hop < 1.0
		if nipper._hop >= 1.0:
			_hop_high = 0.7
			nipper.body.land()
	else:
		if nipper.body.position.distance_to(rest) > 0.8:  # Just sat down: hop over.
			nipper._hop_from = nipper.body.global_position
			nipper._hop = 0.0
			return
		nipper.body.position = rest
		nipper._tile = game.walker.tile


## Once he lives at home. Returns whether there is nothing to do for him: he is up there while the player is on a beach, or
## just leaving it.
func _stays_out(dt: float) -> bool:
	var body := nipper.body
	var out: bool = body.get_parent() != game.home
	if game.shore == null or game.mode == game.Mode.MOVING:
		_goes = false
		nipper._with = 0.0
		if out:
			_go_up()
		return false if game.shore == null else true
	if _goes:
		nipper._hop = minf(1.0, nipper._hop + dt / 0.5)
		body.global_position = nipper._hop_from.lerp(_behind_us(), smoothstep(0.0, 1.0, nipper._hop)) + Vector3(0, sin(nipper._hop * PI) * _hop_high, 0)
		if nipper._hop >= 1.0:
			_goes = false
			_go_up()
		return true
	if not out:
		return true
	if nipper._with <= 0.0 and nipper._hop >= 1.0 and nipper._talking <= 0.0 and nipper._queue.is_empty() and not game.close.is_on() and not game.hud.is_open() and not game.story_play.is_saying():
		nipper.life.stop()
		nipper._path.clear()
		_goes = true
		nipper._hop_from = body.global_position
		nipper._hop = 0.0
		body.flying = true
		return true
	return false


## To the player on a beach, in one hop from just out of the picture.
func come_down() -> void:
	_goes = false
	var body := nipper.body
	if body.get_parent() != game.home or game.mode == game.Mode.MOVING:
		return
	_at_home = nipper._tile
	nipper.life.stop()
	nipper._path.clear()
	body.reparent(game.shore)
	body.scale = Vector3.ONE * Nipper.SMALLER
	body.global_position = _behind_us()
	nipper._tile = _beside(game.walker.tile, 2)
	nipper._hop_from = body.global_position
	nipper._hop = 0.0


func _go_up() -> void:
	nipper.life.stop()
	nipper._path.clear()
	nipper.body.reparent(game.home, false)
	nipper.body.scale = Vector3.ONE * Nipper.SMALLER
	nipper.body.flying = false
	nipper._tile = _at_home
	nipper._hop = 1.0
	nipper.body.position = game.home.tile_middle(_at_home)


## Just out of the picture, behind whoever is looking.
func _behind_us() -> Vector3:
	var at: Vector3 = game.person.global_position
	var way: Vector3 = game.view.global_position - at
	return at + Vector3(way.x, 0, way.z).limit_length(5.0)


## Whether this one thing is what the line at the top asks for: "shell", "tide" or "lump". Then its star comes more often and
## larger, and nothing else on the beach has one, so nobody has to guess which is meant.
func asks_for(at: String) -> bool:
	return game.ideas_on and game.shore != null and nipper.idea.get("at", "") == at


## The star of such a thing.
func shine(star: Node3D) -> void:
	var t := fposmod(game.time(), 1.8) / 1.2
	star.visible = game.less_motion() or t < 1.0
	star.scale = Vector3.ONE * (1.0 if game.less_motion() else maxf(0.01, sin(minf(t, 1.0) * PI)) * 1.3)


## A free tile near one, not the player's own. Ashore, not on the player's side of it either, or he would hide it from them.
func _beside(tile: Vector2i, within := 3) -> Vector2i:
	var to_player := Vector2(game.walker.tile - tile).normalized() if game.shore else Vector2.ZERO
	var prints: Pastime = game.pastimes.named("prints")
	var to_eye := Vector2.ZERO  # Nor does he stand between it and whoever is looking.
	if game.shore:
		var way: Vector3 = game.shore.global_basis.inverse() * game.view.global_basis.z
		to_eye = Vector2(way.x, way.z).normalized()
	for r in range(1, within + 3 if tile != game.walker.tile else 14):  # Never in the player's own place, however far off the next free one is.
		var best := Vector2i(999, 0)
		var near := INF
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var t := tile + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and nipper._open(t):
					var side := Vector2(x, y).normalized()
					var gap := Vector2(t - nipper._tile).length() + 12.0 * maxf(0.0, maxf(side.dot(to_player), side.dot(to_eye)) - 0.3) + 12.0 * float(prints.is_on_them(t))
					if gap < near:
						near = gap
						best = t
		if near < INF:
			return best
	return nipper._tile if nipper._crablets().has(tile) else tile  # In a garden this full he stays where he is, and not on top of them.


## Which thing lying on the beach that this idea means is nearest to the player, or -1.
func _nearest(of: Dictionary) -> int:
	var area: Shore = game.ashore.part()
	var spots: Array = game.sim.state.places[area.place].spots
	var best := -1
	var near := INF
	for i in spots.size():
		var gap := Vector2(area.pickup_tile(i) - game.walker.tile).length()
		if not spots[i].taken and gap < near and spots[i].kind.begins_with(of.get("kind", "")):
			near = gap
			best = i
	return best


func _nearest_spot(of: Dictionary) -> String:
	var i := _nearest(of)
	return game.sim.state.places[game.ashore.part().place].spots[i].kind if i >= 0 else "driftwood"


## What is being put together or planted now, if anything.
func _making() -> Dictionary:
	for job: Dictionary in game.chores.jobs:
		if job.has("pieces"):
			return game.sim.by_uid(job.uid)
	return {}


## Beside or behind something being made, where he can watch without hiding it from the player.
func _watching(thing: Dictionary) -> Vector2i:
	var middle: Vector3 = game.home.things[int(thing.uid)].position
	var eye: Vector3 = game.home.to_local(game.view.global_position) - middle
	var front := Vector2(eye.x, eye.z).normalized()
	var best := nipper._tile
	var least := INF
	for x in range(-4, 5):
		for y in range(-4, 5):
			var t := Sim.tile_of(thing) + Vector2i(x, y)
			if not nipper._open(t):
				continue
			var off := nipper._middle(t) - middle
			var gap := Vector2(off.x, off.z)
			if gap.length() < 1.4:
				continue
			var cost := maxf(0.0, gap.normalized().dot(front)) * 3.0 + absf(gap.length() - 2.0) + 0.2 * Vector2(t - nipper._tile).length()
			if cost < least:
				least = cost
				best = t
	return best


func _goal_tile() -> Vector2i:
	var here: Vector2i = game.walker.tile
	if game.quiet.hushes() or nipper.keeps_it_to_himself():
		return here
	var at: String = nipper.idea.get("at", "")
	if Nipper.is_ashore(at) == (game.shore == null):  # The idea is from a moment ago, on the other side of the claw.
		return here
	match at:
		"job", "spot:job":
			return game.story_play.tile_of(nipper.idea.id)
		"thing":
			var thing: Dictionary = game.sim.by_uid(int(nipper.idea.uid))
			if not thing.is_empty():
				return Sim.tile_of(thing)
		"line":
			if game.home.crablets():
				return game.home.parade_tile
		"tile":
			return nipper.idea.tile
		"kin":
			return game.kin.tile()
		"beach":
			return Vector2i(5, 5)
		"face":
			return Vector2i(3, 5)
		"pickup":
			var i := _nearest(nipper.idea)
			return game.ashore.part().pickup_tile(i) if i >= 0 else here
		"bartle", "path", "nell", "ines", "olive":
			return game.shore.spot(at) if Shore.SPOTS[game.shore.place].has(at) else here
		"secret":  # It is down on the beach, and they may be up behind it by now.
			return game.ashore.part().spot(at) if Shore.SPOTS[game.ashore.part().place].has(at) else here
		"hook":
			return game.ashore.hook_tile()
		"doorstep":
			return Vector2i(0, -10)
		"crust":
			return game.ledge.stand(nipper.idea.level)
		"berg":
			return Vector2i(-2, 13) if game.shore.berg else here
		"tide":
			return game.tides.tile() if game.tides.tile().x >= 0 else here
		"lump":
			return game.sea_lumps.tile() if game.sea_lumps.tile().x >= 0 else here
		"shell":
			return game.crabs.waiting_tile() if game.crabs.waiting_tile().x > -90 else here
	if at.begins_with("spot:") and Shore.SPOTS[game.ashore.part().place].has(at.trim_prefix("spot:")):
		return game.ashore.part().spot(at.trim_prefix("spot:"))
	return here


func _walk(dt: float) -> void:
	nipper._move_in -= dt
	nipper._rest -= dt
	# He scuttles off the path of whoever is coming, rather than being walked through.
	if nipper._path.is_empty() and game.walker.is_walking() and game.walker.way_ahead().has(nipper._tile):
		var ahead: Dictionary = game.walker.way_ahead()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			if nipper._open(nipper._tile + d) and not nipper._is_walled(d) and not ahead.has(nipper._tile + d) and absf(nipper._middle(nipper._tile + d).y - nipper._middle(nipper._tile).y) < 0.3:
				nipper._path = [nipper._tile + d] as Array[Vector2i]
				break
	if nipper._path.is_empty() and nipper._move_in <= 0.0 and not nipper.life.is_away() and not game.hands.busy() and not game.crabs.busy() and not game.close.has_view():
		nipper._move_in = 0.7
		var making := {} if game.shore else _making()
		if not making.is_empty():
			if making.uid != _watched:
				_watched = making.uid
				var spot := _watching(making)
				if spot != nipper._tile:
					nipper._path = game.walker.find_path(nipper._tile, {spot: true}, nipper._busy_tiles())
			if nipper._path.is_empty():
				return
		var goal := nipper._tile if not nipper._path.is_empty() else _goal_tile()
		if nipper._path.is_empty() and not nipper._is_needed():  # Where he likes, unless somebody is standing on him.
			if nipper._tile != game.walker.tile and nipper._open(nipper._tile):
				return
			goal = nipper._tile
		if House.is_up(goal):  # He leaves the stairs to whoever lives here, as the small crabs do.
			goal = House.down(goal)
		# He waits by the thing, or stays within a few steps of the player if it is nothing in particular.
		var far := Vector2(goal - nipper._tile).length()
		var pointing: bool = not nipper.keeps_it_to_himself() and Nipper.is_ashore(nipper.idea.get("at", "")) or nipper.idea.get("at", "") in ["thing", "kin", "job", "beach", "face", "hook", "doorstep", "crust"] and not nipper.keeps_it_to_himself()
		if nipper._path.is_empty() and (far > (1.5 if pointing else 3.2) or nipper._tile == game.walker.tile or not nipper._open(nipper._tile)):
			var to := _beside(goal)
			if to != nipper._tile:
				nipper._path = game.walker.find_path(nipper._tile, {to: true}, nipper._busy_tiles())
				if nipper._path.is_empty() and nipper._tile != game.walker.tile and not game.walker.find_path(nipper._tile, {to: true}).is_empty():
					return  # Somebody is in the doorway. He waits, rather than going through the wall.
				if nipper._path.is_empty():  # Things all round him, so he goes over them.
					_spring(to)
					return
	if not nipper._path.is_empty() and nipper._path[0] != nipper._tile and (not nipper._open(nipper._path[0]) or nipper._is_walled(nipper._path[0] - nipper._tile)):  # Something was put down or drawn on his way, or somebody stands there.
		if nipper.life.leads():
			nipper.life.stop()
		nipper._path = [nipper._tile] as Array[Vector2i]
	if nipper._path.is_empty() or nipper._rest > 0.0 and nipper._path.size() < 6:
		return
	if not nipper.life.leads():
		nipper.life.up()
	var aim := nipper._middle(nipper._path[0])
	if absf(aim.y - nipper._middle(nipper._tile).y) > Nipper.LEDGE:
		nipper._tile = nipper._path.pop_front()
		nipper._hop_from = nipper.body.global_position
		_hop_high = 0.35
		nipper._hop = 0.0
		return
	var flat := Vector3(aim.x - nipper.body.position.x, 0, aim.z - nipper.body.position.z)
	var stride := dt * SPEED * (1.6 if nipper._path.size() > 5 else 1.0)
	nipper.body.position.y = lerpf(nipper.body.position.y, aim.y, 1.0 - exp(-dt * 12.0))
	if flat.length() <= stride:
		nipper.body.position = Vector3(aim.x, nipper.body.position.y, aim.z)
		nipper._tile = nipper._path.pop_front()
		if nipper.life.chance(0.3):
			nipper._rest = nipper.life.between(0.10, 0.26)
	else:
		nipper.body.position += flat.normalized() * stride
		nipper.life.go_sideways(flat, dt)


## Out of the picture, to somewhere he can still see it from. `eye` is where the camera is.
func stand_back(middle: Vector3, eye: Vector3, at_once := false) -> void:
	if not nipper.is_here():
		return
	var front := Vector2(eye.x - middle.x, eye.z - middle.z).normalized()
	var best := nipper._tile
	var least := INF
	# Anywhere at home: in a full garden there may be nothing free close by.
	var where := Rect2i(nipper._tile - Vector2i(6, 6), Vector2i(13, 13)) if game.shore else Content.GARDEN
	for x in range(where.position.x, where.end.x):
		for y in range(where.position.y, where.end.y):
			var t := Vector2i(x, y)
			if not nipper._open(t) or game.crabs.tiles().has(t):
				continue
			var off := Vector2(nipper._middle(t).x - middle.x, nipper._middle(t).z - middle.z)
			var cost := absf(off.length() - 2.6) + maxf(0.0, off.normalized().dot(front) + 0.2) * 4.0 + 0.1 * Vector2(t - nipper._tile).length()
			if cost < least:
				least = cost
				best = t
	nipper.life.up()
	if at_once:
		nipper._path.clear()
		nipper._place(best)
	elif best != nipper._tile:
		nipper._path = game.walker.find_path(nipper._tile, {best: true}, nipper._busy_tiles())
		if nipper._path.is_empty():
			_spring(best)


## In one hop to a tile there is no way to on foot.
func _spring(to: Vector2i) -> void:
	nipper._hop_from = nipper.body.global_position
	_hop_high = 0.7 + 0.1 * nipper._middle(to).distance_to(nipper._middle(nipper._tile))
	nipper._hop = 0.0
	nipper._tile = to


func _hop_up() -> void:
	nipper.life.up()
	if nipper._hop >= 1.0 and nipper._path.is_empty():
		nipper.body.hop()
