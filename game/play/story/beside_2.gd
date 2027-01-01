extends StoryPart
## Cyril and Mabel's tune (data/story/beside_2.json): each has three notes of it, and the player carries them from one to the other, on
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

var _heard := []  ## The last notes the player has rung, as 0, 4 or 7.
var _since := 0.0
var _misses := 0
var _pegs: Node3D
var _dips := [0.0, 0.0, 0.0]
var _busy := false


func step(dt: float) -> void:
	_since += dt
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
