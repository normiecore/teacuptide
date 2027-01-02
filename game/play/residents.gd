class_name ResidentPlay
extends Node
## Meeting those who live here and have a name. The four crablets come up the ladder in a line, wave until somebody asks,
## and say who they are one at a time: Pim always first, whoever is touched. After that each has something to say when
## spoken to. Who has been met is in core/residents.gd, how they stand and march in world/crablets.gd.

const NEAR := 24.0  ## Points from the finger.
const GAP := 14.0
const HAILS := 14.0  ## And when somebody is. The small bubble over them can be touched as well (play/beckon.gd).

var game: Node
var _coming := false  ## They have just turned up, and have still to climb in.
var _shows := false  ## The view comes round to them once they are all up.
var _pressed := false  ## A finger rests on one of them,
var _pressed_for := 0.0  ## for so many seconds.
var _at := 0  ## Which of the lines for the beach is next.


func _init(main: Node) -> void:
	game = main


## The line where the player is, or null.
func line() -> Crablets:
	if game.shore:
		for part: Shore in game.shore.parts():
			if part.animals.has(Residents.CRABLETS):
				return part.animals[Residents.CRABLETS]
		return null
	return game.home.crablets()


## One of the four, once it has said who it is, or null.
func node_of(who: String) -> Animal:
	var here := line() if who in Residents.LINE and Named.is_met(game.sim, who) else null
	return here.one(who) if here != null else null


## The rules have just let them in.
func arrive() -> void:
	_coming = true
	var beach: Shore = game.ashore.shores.get("long_sand")
	if beach and beach.animals.has(Residents.CRABLETS):  # They can't be down there as well.
		beach.animals[Residents.CRABLETS].queue_free()
		beach.animals.erase(Residents.CRABLETS)


func step(dt: float) -> void:
	var here := line()
	if here == null:
		_pressed = false
		return
	if _pressed and game.hud.is_open():
		_pressed = false
	if _pressed:
		_pressed_for += dt
		if _pressed_for > Hands.HOLD:
			_lift(here)
	here.is_whole = Named.is_told(game.sim, "pim", "place") or Named.is_told(game.sim, "pim", "gap") and PoolDays.next(game.sim, "pim") == "place"  # They have closed up when she tells of it.
	here.copies = game.crab.happy > 0.0 or game.moods.habit in ["wipe", "yawn", "stretch"]
	if game.shore:
		return
	if _coming and game.mode == game.Mode.HOME:
		_coming = false
		here.keep_off = game.walker.way_ahead().merged(game.nipper.tiles())
		for x in range(-1, 2):  # Not right behind the player, where nobody would see them.
			for y in 4:
				here.keep_off[game.walker.tile + Vector2i(x, -y)] = true
		_shows = true
		if here.is_marching():
			_show(here)
		game.home.bring_crablets()
		game.sound.play("chirp")
	if _shows and not here.is_marching():  # Somebody may have moved meanwhile.
		_shows = false
		_show(here)
	here.keep_off = game.nipper.tiles().merged(game.crabs.tiles()).merged(game.walker.way_ahead()).merged(game.tides.pelican_tile())
	here.hails.clear()
	if here.talking == "" and game.mode == game.Mode.HOME:
		for id: String in _waiting():
			here.hails[id] = true


# --- Somewhere else -------------------------------------------------------------------------------------------------


## A finger has landed. True if it is on one of them, and resting there lifts all four.
func press(at: Vector2) -> bool:
	var here := line()
	if game.shore or here == null or here.home != game.home or not here.is_visible_in_tree() or here.talking != "" or here.is_marching() or game.together.away.on():
		return false
	var thing: Dictionary = game.hands.thing_at(at)
	var reach := NEAR if thing.is_empty() else minf(NEAR, game.hands.gap_to_thing)
	_pressed = _touched(here, at, reach) not in ["", "gap"]
	_pressed_for = 0.0
	return _pressed


func unpress() -> void:
	_pressed = false


func _lift(here: Crablets) -> void:
	_pressed = false
	game.forget_tap()
	here.lift()
	game.hands.carrying = {"id": "crab", "how": "crab", "plant": false, "line": here, "uid": -1}
	game.hud.hush()
	game.sound.effect("chirp", 1.5, 0.7)
	game.buzz(0.3)


## Called while they are in the hand. The squares they would stand on are marked.
func carry(job: Dictionary, dt: float) -> void:
	var here: Variant = job.line
	if not is_instance_valid(here) or here.home != game.home:
		game.hands.carrying = {}
		game.home.stake_out([])
		return
	var at: Vector3 = game.hands._point_over_ground(game.hands.finger - Vector2(0, Hands.ABOVE * 0.8))
	here.position = here.position.lerp(at + Vector3(0, 0.1, 0), 1.0 - exp(-dt * 13.0))
	var to: Vector2i = here.spot_for(at - Vector3(0, 0.85, 0))
	if job.get("to") != to:
		job.to = to
		game.home.stake_out(here.spot_tiles(to))


func let_go(job: Dictionary) -> void:
	var here: Variant = job.line
	if not is_instance_valid(here):
		return
	var to: Vector2i = job.get("to", here.middle)
	here.put(to, here.position)
	Residents.stand_at(game.sim, to)
	game.sound.effect("step", 1.5, 0.7)
	game.save()


## The finger was taken away. They are back where they stood.
func put_back(job: Dictionary) -> void:
	var here: Variant = job.line
	if is_instance_valid(here):
		here.put(here.middle, here.position)


## Turns the view, no further than it must, to where nobody stands in front of them.
func _show(here: Crablets) -> void:
	if game.mode != game.Mode.HOME or game.travel.untouched < 1.0 or game.hands.busy() or not game.view.can_move():
		return
	var eye: Vector3 = game.view.global_position - game.person.global_position
	var best := 0.0
	var fewest := 9
	for i in 11:
		for way: float in [i * 0.22, i * -0.22]:
			var from: Vector3 = game.person.global_position + eye.rotated(Vector3.UP, way)
			var hidden := Residents.LINE.filter(func(id: String) -> bool: return game.is_behind_us(here.place_of(id), from)).size()
			if hidden < fewest:
				fewest = hidden
				best = way
	if best != 0.0:
		game.view.swing(game.view.turn + best, 1.1)


## Who would like to be spoken to now: Pim, and once she has said her piece the others.
func _waiting() -> Array:
	var all := Residents.unmet(game.sim)
	return ["pim"] if "pim" in all else all


## A touch on them while they are waiting to be spoken to, which goes before anything beside them. A plant that is `ready`
## for something only gives way to a finger that is plainly on one of them: it wants one touch and is content, and they wave
## for as long as it takes.
func is_hailed(at: Vector2, ready := {}) -> bool:
	if _waiting().is_empty():
		return false
	var reach := minf(HAILS, game.hands.gap_to_thing)
	if not ready.is_empty():
		var plant: Vector3 = game.home.things[int(ready.uid)].global_transform * Vector3(0, PlantModels.height(ready.id, int(ready.stage)) * 0.5, 0)
		reach = minf(HAILS, game.screen_gap(plant, at) * 0.5)
	return _tap(at, reach, true)


## Any other touch in the garden. Returns whether it was for one of them.
func tap_home(at: Vector2) -> bool:
	var on_you: float = game.screen_gap(game.person.global_position + Vector3(0, 0.9, 0), at)  # Whoever sits touches themselves to get up.
	return _tap(at, minf(minf(NEAR, on_you), game.hands.gap_to_thing - 12.0))


## Whether a finger is on one of them.
func is_touched(at: Vector2, within: float) -> bool:
	var here := line()
	return here != null and here.is_visible_in_tree() and _touched(here, at, within) != ""


func _tap(at: Vector2, reach: float, hailed := false) -> bool:
	var here := line()
	if here == null or not here.is_visible_in_tree():
		return false
	var pal: SmallCrabs.Pal = game.crabs._pal_at(at, reach)
	var who := _touched(here, at, reach if pal == null else game.screen_gap(pal.middle(), at))  # A small crab right under the finger is the one that is meant.
	if hailed and Named.is_met(game.sim, who):  # Somebody who has said hello waits their turn behind a plant like anyone else.
		return false
	if who == "":
		return false
	if who == "gap":
		_walk_to("dilly", _say.bind("pim", [Residents.words().gap], Callable()))
	else:
		_walk_to(who, talk.bind(who))
	return true


## The one nearest the finger, "gap" for the place between them, or "".
func _touched(here: Crablets, at: Vector2, reach: float) -> String:
	var best := ""
	var near := reach
	for id: String in Residents.LINE:
		var middle: Vector3 = here.one(id).global_transform * Vector3(0, 0.2, 0)
		var gap: float = game.screen_gap(middle, at)
		if not here.hails.is_empty() and not here.hails.has(id):  # A touch between two is for the one who hasn't had a turn.
			gap += 8.0
		if here.one(id).visible and gap < near and not game.hands.hides(middle):
			near = gap
			best = id
	if here.hails.is_empty() and here.gap() != Vector3.INF and game.screen_gap(here.global_transform * (here.gap() + Vector3(0, 0.1, 0)), at) < minf(near, GAP):
		return "gap"
	return best


## Whoever has waited longest. The line at the top does this.
func talk_next() -> void:
	if not _waiting().is_empty() and line() != null:
		_walk_to(_waiting()[0], talk.bind(_waiting()[0]))


func _walk_to(who: String, then: Callable) -> void:
	game.known.seek.up_to(line().one(who), then)


func talk(who: String) -> void:
	var sim: Sim = game.sim
	var now: float = game.clock.now()
	if "pim" in _waiting():
		who = "pim"
	var chapter := Named.ready(sim, who, now)
	if chapter.is_empty():
		Named.share(sim, who, now)
		_say(who, [_small_talk(who)], Callable())
		return
	_say(who, Residents.lines(sim, who, chapter), func() -> void:
		if chapter.has("choice"):  # Closed without an answer, it is asked again another time.
			game.hud.open_choice(chapter.choice.ask, chapter.choice.options.map(func(o: Dictionary) -> Array: return [o.label, _answer.bind(who, o, chapter)]), game.hud.close)
			return
		var all_met := Residents.unmet(sim).is_empty()
		Named.tell(sim, who, now, "", chapter)
		game.save()
		if not all_met and Residents.unmet(sim).is_empty():
			game.nipper.well_done(Residents.words().all)
			game.nipper.sometime(Residents.words().moved))


func _answer(who: String, option: Dictionary, chapter: Dictionary) -> void:
	game.hud.close()
	if Named.tell(game.sim, who, game.clock.now(), option.id, chapter):
		game.save()
		_say(who, option.says, Callable())


func _small_talk(who: String) -> String:
	var line := Named.small_talk(game.sim, who)
	Named.heard(game.sim, who, line)
	return line


func _say(who: String, lines: Array, done: Callable) -> void:
	var here := line()
	if here == null:
		return
	game.sound.play("chirp")
	game.close.talk(here.one(who), Named.about(who).name, lines.map(func(l: String) -> String: return l.format({"crab": game.crab_name(), "you": Friends.me(game.sim)})), done, {
		"who": who,
		"alone": who == "tuck",  # His eyes are all there is to see. Pim speaks for him from further up the line.
		"cast": func(id: String) -> Dictionary: return {"node": line().one(id), "name": Named.about(id).name} if id in Residents.LINE and line() else {},
		"ended": func() -> void:
			if line():
				line().talking = ""})
	here.talking = who
	here.faces = game.close.faces(here)


## Who has something new to say, for the small bubbles over their heads (play/beckon.gd).
func about() -> Array:
	if line() == null or game.shore:
		return []
	return Residents.LINE.map(func(id: String) -> Dictionary:
		return {"node": line().one(id), "new": id in _waiting() or Named.is_met(game.sim, id) and not Named.ready(game.sim, id, game.clock.now()).is_empty(), "touch": _walk_to.bind(id, talk.bind(id))})


## On the beach nobody has a name yet.
func look_ashore() -> void:
	var lines: Array = Residents.words().beach
	game.hud.say((lines[_at % lines.size()] as String).format({"crab": game.crab_name(), "you": Friends.me(game.sim)}), 5.0)
	game.sound.play("chirp")
	_at += 1
