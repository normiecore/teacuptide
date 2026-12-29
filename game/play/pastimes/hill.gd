extends Pastime
## The gate on the hill behind Washing Cove and the letter boxes beside it (world/hill.gd). The gate is for the post, so
## whoever takes the letters may go through.

const HIGH := Vector3(0, 0.7, 0)

var _was := {}  ## What each part showed when it was last looked at.


func step(_dt: float) -> void:
	if game.shore == null:
		_was.clear()
		return
	var sim: Sim = game.here_sim()
	for part: Shore in game.shore.drawn():
		var now: Variant = null
		if part.place == Hill.PATH:
			now = Hill.is_open(sim)
			if _was.get(part) != now:
				Hill.open_gate(part, now, _was.has(part))
				part.landing()._find_cut_off()
		elif part.place == Hill.TOWN:
			now = Hill.lit(sim, game.clock.now())
			if _was.get(part) != now:
				Hill.light(part, now)
		else:
			continue
		_was[part] = now


## What can be touched: [what, where in the world, tile to stand on].
func _here() -> Array:
	if game.shore == null or game.together.away.on() or game.sim.here() != Hill.PATH:
		return []
	var part: Shore = game.ashore.part()
	var out := []
	if not Hill.is_open(game.sim):
		out.append(["gate", part.to_global(part.at(Hill.GATE[0] + part._origin) + HIGH + Vector3(0.5, 0, 0)), Hill.FROM + part._origin])
	out.append(["boxes", part.to_global(part.at(Hill.BOXES + part._origin) + HIGH + Vector3(0, 0.3, 0)), Hill.BEFORE_BOXES + part._origin])
	return out.filter(func(d: Array) -> bool: return not game.view.is_position_behind(d[1]))


func _nearest(at: Vector2) -> Array:
	var best: float = game.REACH * 1.3
	var found := []
	for d: Array in _here():
		var gap: float = game.screen_gap(d[1], at)
		if gap < best:
			best = gap
			found = d
	return found


func gap_ashore(at: Vector2) -> float:
	var found := _nearest(at)
	return INF if found.is_empty() else game.screen_gap(found[1], at)


func to_see() -> Vector3:
	var best := Vector3.INF
	for d: Array in _here():
		if d[1].distance_to(game.person.global_position) < best.distance_to(game.person.global_position):
			best = d[1]
	return best


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var found := _nearest(at)
	if found.is_empty():
		return false
	game.sound.play("step")
	game.walker.go([found[2]] as Array[Vector2i], true, _arrive.bind(found[0]))
	return true


func _arrive(what: String) -> void:
	if game.mode != game.Mode.SHORE:
		return
	var words: Dictionary = game.words.hill
	game.person.rotation.y = PI
	game.sound.play("tap")
	if Hill.is_open(game.sim):
		game.hud.say(words.boxes_empty, 5.0)
	elif not Hill.may_take(game.sim):
		game.hud.say(words.gate if what == "gate" else words.boxes, 5.0)
	elif what == "gate":
		game.hud.say(words.gate_soon, 5.0)
	else:
		_take()


func _take() -> void:
	game.person.action = "tie"
	game.sound.play("found")
	game.sim.mark_seen(Hill.TAKEN)
	game.hud.say(game.words.hill.taken, 6.0)
	game.save()
	await game.get_tree().create_timer(1.0).timeout
	if game.person.action == "tie":
		game.person.action = ""
