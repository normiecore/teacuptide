extends StoryPart
## The tune, and the evening at the stage by the pool (data/story/beside_2.json). Of the stage: a short walk with somebody small, three leaves,
## and the light of that evening. What stands there is world/pool_stage.gd.
## The tune: each has three notes of it, and the player carries them from one to the other, on
## three pegs in the sand beside Cyril, on the ringing stones at the caves, or on a marimba at home. It goes by which of the three was
## low, middle or high, so that it is the same tune on all of them.

const PEGS := [0, 4, 7]  ## In semitones, as the stones at the caves ring.
const PLACES := {"river_mouth": [2.5, 10.3], "long_sand": [9.1, 10.5]}  ## On the open sand near where he stands, in tiles.
const HIS := [0, 7, 4]
const HERS := [4, 7, 0]
const STEP := 0.62  ## Seconds from one note to the next, when somebody hums.
const PATIENT := 6.0  ## Seconds after which a note belongs to another try.
const HEIGHTS := [0.52, 0.42, 0.33]  ## The longer the lower, as with the stones.
const HIS_WAY := "~ Low, high, middle. That's how Cyril's goes."
const HER_WAY := "~ Middle, high, low. That's how Mabel's goes."
const LOW_KNOWN := ["~ Low, high, middle. You have the bottom half of it."]
const TO_MABEL := ["That's the bottom of ours. Who's been leaving that about?", "He's flat on the second. He's not been eating.", "~ She hums the other three. Middle, high, low.", "There. That's the top. Take it back to him."]
const TO_CYRIL := ["~ He comes in underneath.", "Mm. She's standing in a draught. You can hear it on the top one.", "We said, if we got lost, go and stand where we always stand. That's Washing Cove.", "Only I might pass her on the way."]

const WALK := [Vector2i(9, -4), Vector2i(6, -4), Vector2i(6, -1)]  ## Over the river to the stage, with two stops.
const BEHIND := [Vector2i(10, -4), Vector2i(7, -4), Vector2i(5, -2)]  ## Where the player stops each time.
const ON_THE_WAY := ["button: What if he doesn't know?", "button: What if he does?"]
const LEAVES := ["A fig leaf", "A fern", "Some tea tree"]
const NOT_THAT := {"A fig leaf": "That's too flat.", "A fern": "That's too many leaves.", "Some tea tree": "That's too pointy."}
const POOL := "green_pool"

var _own := ""  ## The light before that evening.
var _evening := false
var _look_in := 0.0
var _offered := false
var _heard := []  ## The last notes the player has rung, as 0, 4 or 7.
var _since := 0.0
var _misses := 0
var _pegs: Node3D
var _dips := [0.0, 0.0, 0.0]
var _busy := false


func step(dt: float) -> void:
	_since += dt
	_see_to_the_evening()
	_look_in -= dt
	if _look_in <= 0.0 and game.shore:
		_look_in = 0.5
		PoolStage.dress(game.shore, game.sim)
	_put_pegs()
	for i in 3 if is_instance_valid(_pegs) else 0:
		_dips[i] = move_toward(_dips[i], 0.0, dt * 1.6)
		var peg := _pegs.get_child(i) as Node3D
		peg.position.y = float(peg.get_meta("y")) - 0.05 * smoothstep(0.0, 1.0, _dips[i])
		peg.rotation.z = 0.05 * _dips[i] * sin(_dips[i] * 30.0)


func did(job: String) -> void:
	if job == "choir_hum":
		_put_pegs()
		_hum(HIS, "choir_low", -12)
	if job == "n2_walk":  # Done for Monty too, so that what he has to tell needn't wait for something lighter (Named.was_tender).
		Named.do(game.sim, "monty", "called_on", game.clock.now())


func _knows(what: String) -> bool:
	return Named.did(game.sim, "choir", what) > 0


func _is_over() -> bool:
	return _knows("both") or Favours.is_told(game.sim, "r_low") or Favours.is_told(game.sim, "r_high")


# --- Three pegs in the sand -----------------------------------------------------------------------------------------------


## They stand beside Cyril from when he has hummed until both halves are known.
func _wants_pegs() -> bool:
	return game.shore != null and StoryJobs.is_done(game.sim, "choir_hum") and not _is_over()


func _put_pegs() -> void:
	var cyril: Node3D = game.story_play.node_of("choir_low") if _wants_pegs() else null
	if cyril == null:
		if is_instance_valid(_pegs) and not _wants_pegs():
			_pegs.queue_free()
			_pegs = null
		return
	var land: Shore = game.shore.parts().filter(func(area: Shore) -> bool: return PLACES.has(area.place)).pop_front()
	if is_instance_valid(_pegs) or land == null:
		return
	_pegs = Node3D.new()
	land.add_child(_pegs)
	for i in 3:
		var m := MeshKit.new(20 + i)
		m.stuff = "wood"
		HomeKit.turned(m, Vector3(0, -0.12, 0), [[0.0, 0.030], [0.12, 0.050], [HEIGHTS[i], 0.050], [HEIGHTS[i] + 0.02, 0.064], [HEIGHTS[i] + 0.10, 0.060], [HEIGHTS[i] + 0.12, 0.030]], Color("b98d5c").lightened(0.07 * i), 14)
		m.stuff = ""
		var x: float = PLACES[land.place][0] + 0.42 * i + land._origin.x - 7.5
		var z: float = PLACES[land.place][1] + land._origin.y - 7.5
		var node: Node3D = game.look.put(m, _pegs, Vector3(x, land.floor_at(x, z), z))
		node.set_meta("y", node.position.y)


func gap(at: Vector2) -> float:
	return _nearest(at)[0]


func _nearest(at: Vector2) -> Array:
	var best := [INF, -1]
	for i in 3 if is_instance_valid(_pegs) and _pegs.is_visible_in_tree() else 0:
		var off: float = game.screen_gap((_pegs.get_child(i) as Node3D).global_position + Vector3(0, HEIGHTS[i] * 0.7, 0), at)
		if off < best[0]:
			best = [off, i]
	return best if best[0] < game.REACH else [INF, -1]


func tap(at: Vector2) -> void:
	var which: int = _nearest(at)[1]
	if which < 0:
		return
	if game.person.global_position.distance_to((_pegs.get_child(which) as Node3D).global_position) < 2.2:
		_strike(which)
		return
	var land: Shore = game.shore
	var there := land.to_local((_pegs.get_child(1) as Node3D).global_position)
	game.walker.go([Shore.tile_under(there.x, there.z)] as Array[Vector2i], true, _strike.bind(which))


func _strike(which: int) -> void:
	if not is_instance_valid(_pegs):
		return
	game.person.look_at_point((_pegs.get_child(which) as Node3D).global_position, 1.0)
	game.person.strike = 1.0
	_dip(which)
	game.sound.effect("note", pow(2.0, PEGS[which] / 12.0), 0.85)
	game.sound.effect("knock", 1.7, 0.25)
	rang(PEGS[which], "pegs")


func _dip(which: int) -> void:
	if is_instance_valid(_pegs):
		_dips[which] = 1.0


# --- What was played --------------------------------------------------------------------------------------------------------


## A note the player has rung, in semitones above C, on "pegs", "stones" or "marimba". True if somebody was listening for it.
func rang(note: int, on: String) -> bool:
	if not Story.on or _busy or _is_over() or not StoryJobs.is_done(game.sim, "choir_hum"):
		return false
	var tune := _wanted()
	if tune.is_empty():
		return false
	if _since > PATIENT:
		_heard.clear()
	_since = 0.0
	var listens: bool = on != "stones" or _knows("low")
	_heard.append(posmod(note, 12))
	if _heard.slice(-3) == tune:
		_heard.clear()
		_misses = 0
		_played(tune)
	elif _heard.size() >= 3 and _heard.size() % 3 == 0:  # After every three, for whoever can't hear it.
		_misses += 1
		game.story_play.say_all([HIS_WAY if tune == HIS else HER_WAY])
	return listens


## The half that whoever is here hasn't heard. Away from both of them only the low half can be found by oneself.
func _wanted() -> Array:
	var sim: Sim = game.sim
	if not _knows("low"):
		return HIS
	if not _knows("high"):
		return HIS if _node("choir_high") and sim.here() == NorrisWay.CAVES else []
	return HERS if _node("choir_low") else []


func _node(who: String) -> Node3D:
	return game.story_play.node_of(who) if game.shore else null


func _played(tune: Array) -> void:
	var sim: Sim = game.sim
	var now: float = game.clock.now()
	_busy = true
	await get_tree().create_timer(0.7).timeout
	if not _knows("low"):
		Named.do(sim, "choir", "low", now)
		game.save()
		game.sound.shimmer(1.4)
		game.story_play.say_all(LOW_KNOWN)
	elif not _knows("high"):
		var mabel := _node("choir_high")
		Named.do(sim, "choir", "high", now)
		game.save()
		if mabel:
			await game.story_play.tells("choir_high", mabel, TO_MABEL.slice(0, 2))
			await _hum(HERS, "choir_high", 12)
			await game.story_play.tells("choir_high", mabel, TO_MABEL.slice(2))
	elif tune == HERS:
		var cyril := _node("choir_low")
		Named.do(sim, "choir", "both", now)
		game.save()
		await _hum(HERS, "choir_low", -12, HIS)
		game.sound.shimmer(1.4)
		if cyril and is_instance_valid(cyril):
			await game.story_play.tells("choir_low", cyril, TO_CYRIL)
	_busy = false


# --- Humming ------------------------------------------------------------------------------------------------------------------


func his() -> void:
	await _hum(HIS, "choir_low", -12)


func hers() -> void:
	await _hum(HERS, "choir_high", 12)


## Somebody hums three notes, so many semitones up or down, and the peg for each goes down with it, for whoever has the sound off.
func _hum(tune: Array, who: String, up: int, under := []) -> void:
	for i in tune.size():
		var node := _node(who)
		if node is PersonModel:
			(node as PersonModel).talking = STEP * 0.9
		_voice(tune[i] + up)
		if not under.is_empty():
			_voice(under[i] - 12)
		_dip(PEGS.find(tune[i]))
		await get_tree().create_timer(STEP).timeout


func _voice(note: int) -> void:
	var throat := "low" if note < 0 else "soft"
	var from := "c" if posmod(note, 12) <= 4 else "a"
	game.sound.effect("hum_%s_%s" % [throat, from], pow(2.0, (posmod(note, 12) - (0 if from == "c" else 9)) / 12.0), 0.9)


# --- The stage ------------------------------------------------------------------------------------------------------------------


func arrives(place: String) -> void:
	_offered = false
	if place == "home" and _evening:
		_evening = false
		if game.light_override == "dusk":
			game.light_goes(_own)


## It is evening for as long as it's opening night, whatever the clock says. Once it is over the flowers can be thrown at once.
func _see_to_the_evening() -> void:
	var sim: Sim = game.sim
	if game.shore == null or sim.here() != POOL or not Named.is_told(sim, "monty", "opening") or Named.is_told(sim, "monty", "after"):
		return
	if not _evening and game.light_now() not in ["dusk", "night"]:
		_evening = true
		_own = game.light_override
		game.light_goes("dusk")
	if not _offered and StoryJobs.is_done(sim, "n2_sit") and not StoryJobs.is_done(sim, "n2_throw") and not game.scene_view.is_on() and not game.hud.is_open() and not game.close.is_on():
		var monty: Node3D = game.story_play.node_of("monty")
		if monty:
			_offered = true
			game.neighbours.talk("monty", monty)


## Over to the stage with him. He stops twice. False if the player went somewhere else instead.
func walks() -> bool:
	for i in WALK.size():
		PoolDays.goes_to = WALK[i]
		game.whereabouts.begin()
		await get_tree().create_timer(1.6).timeout  # He goes first: the stepping stones are as wide as one of them.
		if not _is_at_the_pool():
			break
		game.walker.go([BEHIND[i]] as Array[Vector2i], false)
		var waited := 0.0
		while _is_at_the_pool() and waited < 14.0 and (waited < 0.8 or game.walker.is_walking() or _is_under_way("button")):
			await get_tree().create_timer(0.2).timeout
			waited += 0.2
		var node := _node("button")
		if not _is_at_the_pool() or node == null:
			PoolDays.goes_to = Vector2i.ZERO
			game.whereabouts.begin()
			return false
		game.person.look_at_point(node.global_position, 1.2)
		if i < ON_THE_WAY.size():
			game.story_play.say_all([ON_THE_WAY[i]])
			await get_tree().create_timer(3.2).timeout
	var was_there := PoolDays.goes_to == WALK[-1] and _is_at_the_pool()
	PoolDays.goes_to = Vector2i.ZERO
	game.whereabouts.begin()
	return was_there


func _is_at_the_pool() -> bool:
	return game.mode == game.Mode.SHORE and game.shore != null and game.sim.here() in [POOL, "river_mouth"]  # One way leads through both.


func _is_under_way(who: String) -> bool:
	var spots: NeighbourSpots = game.whereabouts.spots.get(POOL)
	return spots != null and spots.has(who) and spots.ones[who].is_busy()


## Three leaves, one after another. Whichever is the last is the one.
func holds_up() -> bool:
	var left := LEAVES.duplicate()
	while true:
		var which: int = await game.story_play.chooses("Which one do you hold up?", left)
		if which < 0:
			return false
		var held: String = left.pop_at(which)
		game.person.play("point")
		game.sound.effect("rustle", 1.2, 0.6)
		if left.is_empty():
			return true
		var node := _node("button")
		if node == null:
			return false
		await game.story_play.tells("button", node, [NOT_THAT[held]])
	return false
