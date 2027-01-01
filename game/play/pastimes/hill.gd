extends Pastime
## The gate on the hill behind Washing Cove and the letter boxes beside it (world/hill.gd). The gate is for the post, so
## whoever takes the letters may go through.

const LOOK := 0.25  ## Seconds between one look at what has changed and the next.
const HIGH := Vector3(0, 0.7, 0)

var _left := 0.0
var _was := {}  ## What each part showed when it was last looked at.


func step(dt: float) -> void:
	if game.shore == null:
		_was.clear()
		_left = 0.0
		return
	_left -= dt
	if _left > 0.0:
		return
	_left = LOOK
	var sim: Sim = game.here_sim()
	_draw_near(sim)
	for part: Shore in game.shore.drawn():
		var now: Variant = null
		if part.place == Hill.PATH:
			now = Hill.is_open(sim)
			if _was.get(part) != now:
				Hill.open_gate(part, now, _was.has(part))
				part.landing()._find_cut_off()
		elif part.place == Hill.TOWN:
			now = [Hill.lit(sim, game.clock.now()), Hill.back(sim) + (_story().ajar() if Story.on else [])]
			if _was.get(part) != now:
				Hill.light(part, now[0])
				Hill.open_doors(part, now[1])
		else:
			continue
		_was[part] = now


## Nobody up there is drawn for somebody on the beach.
func _draw_near(sim: Sim) -> void:
	if game.shore.place != "washing_cove" or not sim.content.places.has(Hill.TOWN):
		return
	var here: String = game.sim.here()
	for who: String in Folk.guests_at(sim, Hill.TOWN):
		if game.shore.people.has(who):  # One who is down by the gate in the story can be seen from there, and not from the town.
			var is_up: bool = game.shore.spot(who).y < Shore.ORIGIN[Hill.PATH].y
			game.shore.people[who].visible = here in [Hill.TOWN if is_up else Hill.PATH, "hill_terraces"]


## What the story has up here of its own (play/story/beside_5.gd).
func _story() -> Node:
	return game.story_play.parts["beside_5"]


## What can be touched: [what, where in the world, tile to stand on].
func _here() -> Array:
	if game.shore == null or game.together.away.on() or game.sim.here() not in [Hill.PATH, Hill.TOWN]:
		return []
	var part: Shore = game.ashore.part()
	var out := []
	if part.place == Hill.TOWN:
		for i in 9:
			out.append(["door_%d" % i, part.to_global(Hill.door(part, i)), Hill.STEPS[i] + part._origin])
		return out.filter(func(d: Array) -> bool: return not game.view.is_position_behind(d[1]))
	if not Hill.is_open(game.sim):
		for one: Array in [["gate", Hill.GATE[0]], ["side_gate", Hill.SIDE_GATE[0]]]:
			out.append([one[0], part.to_global(part.at(one[1] + part._origin) + HIGH + Vector3(0.5, 0, 0)), Hill.FROM[one[0]] + part._origin])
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
	if Story.on and _story().at(what):
		return
	if what.begins_with("door_"):
		_at_door(int(what.trim_prefix("door_")), words)
		return
	game.person.rotation.y = PI
	game.sound.play("tap")
	if Hill.is_open(game.sim):
		game.hud.say(words.boxes_empty, 5.0)
	elif not Hill.may_take(game.sim):
		game.hud.say(words[what], 5.0)
	elif what != "boxes":
		game.hud.say(words[what + "_soon"], 5.0)
	else:
		_take()


func _take() -> void:
	game.person.action = "tie"
	game.sound.play("found")
	game.sim.mark_seen(Hill.TAKEN)
	Folk.town_opens(game.sim)
	game.shore.show_life(game.sim)
	game.hud.say(game.words.hill.taken, 6.0)
	game.save()
	await game.get_tree().create_timer(1.0).timeout
	if game.person.action == "tie":
		game.person.action = ""


## A letter goes through each door once. After that a door says who is in.
func _at_door(house: int, words: Dictionary) -> void:
	game.person.rotation.y = Hill._houses()[house][2] + PI
	if not Hill.is_posted(game.sim, house):
		game.person.action = "tie"
		game.sound.effect("page", 1.1, 0.6)
		game.sim.mark_seen(Hill.POSTED % house)
		game.hud.say(words.cards[house].say, 7.0, words.cards[house].from)
		game.save()
		await game.get_tree().create_timer(0.8).timeout
		if game.person.action == "tie":
			game.person.action = ""
		return
	game.sound.play("tap")
	if house in Hill.back(game.sim):
		game.hud.say(words.door_home[str(house)], 5.0)
	else:
		game.hud.say(words.door_warm if house == Hill.slept(game.sim, game.clock.now()) else words.door_shut, 5.0)
