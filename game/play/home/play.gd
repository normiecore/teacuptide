extends HomeSet
## Things to play with: instruments, a kite, a ball, bubbles, sand and a telescope. How they look is in
## look/models/home/play.gd. The marimba and the drum answer the moment a finger lands and the marimba goes on answering
## while it slides, so touches on those are looked at here before the rest of the game sees them.

const Models := preload("res://look/models/home/play.gd")
const LIVE := ["pinwheel", "weathervane", "kite", "gramophone", "music_box"]  ## These move by themselves.
const NOTES := HomeTune.SCALE  ## The marimba's bars, in semitones above C. No two of them clash.
const HUMS := [[0, 7, 12, 16, 19], [-3, 4, 9, 12, 16], [5, 9, 12, 16, 21], [-5, 2, 7, 11, 14]]
const GLIDE := 0.9  ## Seconds the kite takes to go up, and to come down again.
const BUBBLES := 12
const LOOKING := 8.0  ## Seconds at the telescope before it is let go of by itself.
const RING := 158.0  ## How large the round picture in the telescope is, in points.

## The records, as a tune and what goes under it. A tune is semitones above C and beats, a bar to each bar line, "r" for a
## rest. Under it, a bass note and the notes over it for each bar.
const RECORDS := [
	{"beat": 0.60, "bar": 4, "feel": "slow", "tune": "4:2 7:1 9:1|7:3 r:1|5:2 4:1 2:1|4:3 r:1|4:2 7:1 12:1|11:2 9:2|7:1 5:1 4:1 2:1|0:3 r:1",
		"under": [[-12, 4, 7], [-8, 2, 7], [-7, 0, 5], [-12, 0, 7], [-12, 4, 7], [-3, 0, 4], [-5, 2, 5], [-12, 0, 7]]},
	{"beat": 0.34, "bar": 3, "feel": "waltz", "tune": "7:2 4:1|5:2 2:1|4:1 7:1 12:1|9:3|9:2 5:1|7:2 4:1|2:1 4:1 5:1|2:3|7:2 4:1|9:2 5:1|12:1 11:1 9:1|7:3|5:1 7:1 9:1|4:2 7:1|2:1 4:1 2:1|0:3",
		"under": [[-12, 0, 4], [-5, 2, 5], [-12, 0, 4], [-7, 0, 5], [-7, 0, 5], [-12, 0, 4], [-5, 2, 5], [-5, 2, 7], [-12, 0, 4], [-7, 0, 5], [-7, 0, 5], [-12, 0, 4], [-7, 0, 5], [-12, 0, 4], [-5, 2, 5], [-12, 0, 4]]},
	{"beat": 0.21, "bar": 8, "feel": "steps", "tune": "-3:1 0:1 4:1 r:1 4:1 2:1 0:1 r:1|2:1 5:1 9:1 r:1 9:1 7:1 5:1 r:1|4:1 r:1 8:1 r:1 11:2 8:1 r:1|9:3 r:1 4:1 r:1 0:1 r:1|0:1 4:1 7:1 r:1 7:1 5:1 4:1 r:1|5:1 9:1 12:1 r:1 12:1 11:1 9:1 r:1|8:2 11:1 r:1 4:1 5:1 8:1 r:1|9:4 r:4",
		"under": [[-15, -3, 0], [-10, -3, 2], [-8, -4, 2], [-15, -3, 0], [-12, 0, 4], [-7, 0, 5], [-8, -4, 2], [-15, -3, 0]]},
]
const WOUND := {"beat": 0.27, "bar": 8, "feel": "box", "tune": "12:1 16:1 19:1 16:1 21:2 19:1 16:1|14:1 17:1 21:1 17:1 19:3 r:1|12:1 16:1 19:1 24:1 23:2 21:1 19:1|17:1 16:1 14:1 11:1 12:4", "under": [[0], [5], [4], [7]]}

var _time := 0.0
var _count := 0.0
var _home := 0  ## Which home this was last in, as Main.homes counts them.
var _live := []  ## Those of LIVE that stand in the garden, looked for once a second.
var _wind := {}  ## How fast each pinwheel is going.
var _swing := {}  ## Weathervanes still swinging after a touch, and how much.
var _up := {}  ## How far up each kite is on its way, from 0 to 1.
var _notes := []  ## Still to be heard: [when, sound, pitch, loudness], in order.
var _song := {}  ## What is playing: {uid, id, notes, at, from, until}.
var _record := -1  ## The record on the gramophone.
var _humming := {}  ## Harps whose strings can still be seen to move.
var _ball := {}  ## The ball on its way: {uid, from, to, t, seconds, turns}.
var _bubbles := []  ## {node, at, way, age, life, size, pop}. Those with an age below 0 are still to come.
var _air: Node3D
var _finger := -1  ## The finger that touched something here, where it landed, and what it is doing.
var _from := Vector2.ZERO
var _slid := false
var _playing := -1
var _struck := -1  ## The instrument this touch has already sounded.
var _bar := -1
var _caught := {}  ## The kite or the bubble in the air this touch landed on.
var _glass := {}  ## The view through the telescope: {step, t, uid, sight, yaw, pitch, fov, fingers, moved}.
var _sight := -1
var _iris: Control


func touch(thing: Dictionary, at: Vector2) -> bool:
	match thing.id:
		"pinwheel":
			_wind[int(thing.uid)] = 17.0
			game.sound.effect("page", 1.5, 0.5)
			_come(thing, "")
		"beach_ball": go_to(thing, _kick.bind(thing))
		"bubble_bowl": go_to(thing, _blow.bind(thing))
		"drum", "marimba":
			if _struck != int(thing.uid):
				_strike(thing, at)
			_struck = -1
			_come(thing, "pat")
			if thing.id == "drum":
				_once("drum")
			else:  # What it plays can be kept: Tune lies beside it.
				game.hands.keep_warm(int(thing.uid))
		"music_box": go_to(thing, _wind_up.bind(thing))
		"kite": _toggle_kite(thing)
		"weathervane": _read_vane(thing)
		"wind_harp": _hum(thing)
		"sandpit": go_to(thing, _scoop.bind(thing))
		"telescope": go_to(thing, _look.bind(thing))
		"gramophone": go_to(thing, _next_record.bind(thing))
		"crab_slide":
			for i in 3:
				_later(i * 0.10, "knock", [1.0, 1.26, 1.5][i], 0.9)
			game.home.pop(int(thing.uid), 0.05, false)
			say("slide", 4.0)
			used(thing)
		_: return false
	return true


func put_away(thing: Dictionary) -> void:
	var uid := int(thing.uid)
	if thing.id == "kite" and thing.get("look") != null:  # It comes down on the way into the satchel, and lies with the others.
		thing.look.erase("up")
		if thing.look.is_empty():
			thing.erase("look")
	if _song.get("uid", -1) == uid:
		_stop_song()
	if _ball.get("uid", -1) == uid:
		_ball = {}
	if _glass.get("uid", -1) == uid:
		_leave_glass()
	for all: Dictionary in [_wind, _swing, _up, _humming]:
		all.erase(uid)


## Comes over to something that has already answered, if it isn't within reach, and lends it a hand.
func _come(thing: Dictionary, action: String) -> void:
	used(thing)
	if game.person.action not in ["", "pat"] or not _is_beside(thing):
		go_to(thing, func() -> void:
			if action != "":
				gesture(action, 0.4))
	elif action != "" and not game.walker.is_walking():
		var middle: Vector3 = game.home.rest_of(thing).origin
		var way: Vector3 = middle - game.person.position
		game.person.rotation.y = atan2(way.x, way.z)
		gesture(action, 0.4)


func _is_beside(thing: Dictionary) -> bool:
	return game.sim.cells(thing.id, Sim.tile_of(thing), int(thing.turn)).any(func(t: Vector2i) -> bool:
		return maxi(absi(t.x - game.walker.tile.x), absi(t.y - game.walker.tile.y)) <= 1)


## Words for something that can only be heard or is not plain to see. Once is enough.
func _once(key: String, seconds := 4.0) -> void:
	if not game.sim.seen("said:" + key):
		game.sim.mark_seen("said:" + key)
		say(key, seconds)


func _later(wait: float, sound: String, pitch: float, loud: float) -> void:
	_notes.append([_time + wait, sound, pitch, loud])
	_notes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## The voice made for something, or the one that does for it until there is one.
func _voice(wanted: String, instead: String) -> String:
	return wanted if game.sound.call("has", wanted) else instead


static func _pitch(semitones: float) -> float:
	return pow(2.0, semitones / 12.0)


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_time += dt
	if _home != game.homes:  # Another has been opened, where other things have the same numbers.
		_home = game.homes
		_stop_song()
	_count -= dt
	if _count <= 0.0:
		_count = 1.0
		_live = game.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id in LIVE)
	while not _notes.is_empty() and _notes[0][0] <= _time:
		var note: Array = _notes.pop_front()
		game.sound.effect(note[1], note[2], note[3])
	for thing: Dictionary in _live:
		_animate(thing, dt)
	if not _song.is_empty():
		_play_on(dt)
	if not _humming.is_empty():
		_tremble(dt)
	if not _ball.is_empty():
		_roll(dt)
	if not _bubbles.is_empty():
		_drift(dt)
	if not _glass.is_empty():
		_see(dt)


func _animate(thing: Dictionary, dt: float) -> void:
	var uid := int(thing.uid)
	match thing.id:
		"pinwheel":
			var wheel := part_of(thing, "wheel")
			if wheel:
				var speed: float = _wind.get(uid, 0.0)
				speed = lerpf(speed, 0.7 + 0.35 * sin(_time * 0.6 + uid), 1.0 - exp(-dt * 0.75))
				_wind[uid] = speed
				wheel.rotation.z = wrapf(wheel.rotation.z - speed * dt, -PI, PI)
		"weathervane":
			var vane := part_of(thing, "vane")
			if vane:
				var swing := move_toward(float(_swing.get(uid, 0.0)), 0.0, dt * 0.6)
				_swing[uid] = swing
				var to := _way_to_go(vane.get_parent()) + 0.05 * sin(_time * 0.9 + uid) + swing * 0.9 * sin(_time * 8.0)
				vane.rotation.y = lerp_angle(vane.rotation.y, to, 1.0 - exp(-dt * 5.0))
		"kite":
			var to := float(own(thing, "up", false))
			var now: float = _up.get(uid, to)
			if now > 0.0 or to > 0.0:
				_up[uid] = move_toward(now, to, dt / GLIDE)
				if part_of(thing, "kite"):
					Models.fly(node_of(thing), _up[uid], _time)
		"gramophone":
			if _song.get("uid", -1) == uid and part_of(thing, "record"):
				part_of(thing, "record").rotation.y -= dt * 3.4
		"music_box":
			if _song.get("uid", -1) == uid and part_of(thing, "crab"):
				var slowing: float = 1.0 - 0.65 * smoothstep(0.6, 1.0, _song.at / _song.until)
				part_of(thing, "crab").rotation.y += dt * 2.6 * slowing
				part_of(thing, "key").rotation.x += dt * 3.0 * slowing


# --- The wind ---------------------------------------------------------------------------------------------------------


func _toggle_kite(kite: Dictionary) -> void:
	var uid := int(kite.uid)
	var up := not bool(own(kite, "up", false))
	_up[uid] = _up.get(uid, float(not up))
	keep(kite, "up", up)
	if kite not in _live:
		_live.append(kite)
	_animate(kite, 0.0)
	game.sound.effect("cloth", 1.25 if up else 0.9, 0.9)
	game.sound.effect("rope", 1.3 if up else 0.8, 0.5)
	if up:
		_once("kite_up", 4.5)
	_come(kite, "haul")


## Which way a weathervane points, in its own space: towards the place the crab means to go to next.
func _way_to_go(node: Node3D) -> float:
	var to: Vector3 = Landmarks.point(game.travel.wish(), 0.0) - node.global_position
	var way := node.global_basis.orthonormalized().inverse() * to
	return atan2(way.x, way.z)


func _read_vane(vane: Dictionary) -> void:
	_swing[int(vane.uid)] = 1.0
	game.sound.effect("knock", 1.5, 0.5)
	used(vane)
	say("vane_going" if game.sim.is_walking() else "vane", 5.0, {"place": game.content.place_in(game.travel.wish()), "crab": game.sentence_name()})


# --- Instruments ------------------------------------------------------------------------------------------------------


## The bar nearest a point on the screen, and how far off it is.
func _bar_at(node: Node3D, at: Vector2) -> Array:
	var best := -1
	var near := INF
	for i in Models.BARS:
		var a: Vector2 = game.view.unproject_position(node.global_transform * (Models.bar_at(i) - Vector3(0, 0, Models.bar_long(i))))
		var b: Vector2 = game.view.unproject_position(node.global_transform * (Models.bar_at(i) + Vector3(0, 0, Models.bar_long(i))))
		var gap := at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b))
		if gap < near:
			near = gap
			best = i
	return [best, near]


func _strike(thing: Dictionary, at: Vector2) -> void:
	var node := node_of(thing)
	if node == null:
		return
	if thing.id == "marimba":
		_strike_bar(thing, _bar_at(node, at)[0])
		return
	# Where on the skin it was touched. The side of the drum counts as its edge.
	var inside := node.global_transform.affine_inverse()
	var from: Vector3 = inside * game.view.project_ray_origin(at)
	var way: Vector3 = inside.basis * game.view.project_ray_normal(at)
	var p := from + way * ((Models.SKIN - from.y) / minf(way.y, -0.01))
	var low := Vector2(p.x, p.z).length() < Models.SKIN_WIDE * 0.55
	if _voice("drum", "") == "drum":
		game.sound.effect("drum", 1.0 if low else 1.5, 1.0 if low else 0.8)
		if not low:
			game.sound.effect("tap", 0.8, 0.4)
	elif low:
		game.sound.effect("place", 0.42, 1.0)
		game.sound.effect("knock", 0.42, 0.9)
	else:
		game.sound.effect("knock", 1.05, 0.9)
		game.sound.effect("tap", 0.8, 0.5)
	last_beat = "low" if low else "high"
	game.home.pop(int(thing.uid), 0.09 if low else 0.04, false)
	game.person.strike = 1.0


var last_beat := ""  ## Of the drum, and the last bar of the marimba. For the tests.
var last_bar := -1


func _strike_bar(marimba: Dictionary, i: int) -> void:
	last_bar = i
	game.sound.effect(_voice("wood", "note"), _pitch(NOTES[i]), 0.85)
	if _voice("wood", "") == "":
		game.sound.effect("knock", 1.5 + i * 0.09, 0.22)
	game.home.pop(int(marimba.uid), 0.012, false)
	game.person.strike = 1.0
	game.story_play.rang(NOTES[i], "marimba")
	var bar := node_of(marimba).get_node_or_null("bar_%d" % i) as MeshInstance3D
	if bar == null:
		return
	if bar.has_meta("dip") and is_instance_valid(bar.get_meta("dip")):
		bar.get_meta("dip").kill()
	var dip := bar.create_tween()
	bar.set_meta("dip", dip)
	bar.position.y = -0.05
	bar.set_instance_shader_parameter("flash", 0.7)
	dip.tween_property(bar, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	dip.parallel().tween_method(func(v: float) -> void: bar.set_instance_shader_parameter("flash", v), 0.7, 0.0, 0.3)


var _hummed := -1


func _hum(harp: Dictionary) -> void:
	_hummed = (_hummed + 1) % HUMS.size()
	var chord: Array = HUMS[_hummed]
	game.sound.effect("pad", _pitch(chord[0]), 0.8)
	for i in chord.size():
		_later(0.02 + 0.075 * i, _voice("pluck", "note"), _pitch(chord[i]), 0.55 - 0.05 * i)
	_later(0.9, "pad", _pitch(chord[2]), 0.35)
	_humming[int(harp.uid)] = 0.9
	_once("harp", 4.5)
	_come(harp, "pat")


## The strings can be seen to move, a little less each time.
func _tremble(dt: float) -> void:
	for uid: int in _humming.keys():
		_humming[uid] -= dt
		var strings: Node3D = game.home.part_of(uid, "strings")
		if strings:
			strings.position.x = 0.022 * maxf(0.0, _humming[uid]) * sin(_time * 62.0)
		if _humming[uid] <= 0.0 or strings == null:
			_humming.erase(uid)


# --- Tunes ------------------------------------------------------------------------------------------------------------


## A record written out as notes: [when, sound, semitones, loudness].
static func _written(piece: Dictionary) -> Array:
	var out := []
	var beat: float = piece.beat
	var bars: PackedStringArray = piece.tune.split("|")
	for b in bars.size():
		var at: float = b * piece.bar * beat
		var t := at
		for word: String in bars[b].split(" "):
			var long := word.get_slice(":", 1).to_float() * beat
			if word.get_slice(":", 0) != "r":
				out.append([t, "note", word.get_slice(":", 0).to_int(), 0.62 if t == at else 0.52])
			t += long
		var under: Array = piece.under[b]
		match piece.feel:
			"slow":
				out.append([at, "pad", under[0] + 12, 0.42])
				for i in 3:
					out.append([at + (i + 1) * beat, "note", under[1 + i % 2], 0.20])
				out.append([at, "note", under[0], 0.45])
			"waltz":
				out.append([at, "note", under[0], 0.55])
				for i: int in [1, 2]:
					for n: int in under.slice(1):
						out.append([at + i * beat, "note", n, 0.17])
			"steps":
				for i in 4:
					if i % 2 == 0:
						out.append([at + i * 2 * beat, "note", under[0] + (7 if i == 2 else 0), 0.50])
					else:
						for n: int in under.slice(1):
							out.append([at + i * 2 * beat, "note", n, 0.18])
					out.append([at + i * 2 * beat, "knock", 14 if i % 2 else 5, 0.12])
			"box":
				out.append([at, "note", under[0] + 12, 0.25])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


static func _length(piece: Dictionary) -> float:
	return piece.tune.split("|").size() * piece.bar * piece.beat


func _play(thing: Dictionary, piece: Dictionary, times: int, wait: float) -> void:
	var notes := []
	for i in times:
		for n: Array in _written(piece):
			var sound: String = _voice("music_box", "note") if piece.feel == "box" else n[1]
			notes.append([wait + n[0] + i * _length(piece), sound, n[2], n[3]])
	if piece.feel == "box":  # It runs down.
		var all := _length(piece)
		for n: Array in notes:
			n[0] = wait + (n[0] - wait) * (1.0 + 0.42 * pow((n[0] - wait) / all, 4.0))
	_song = {"uid": int(thing.uid), "notes": notes, "at": 0.0, "until": notes[-1][0] + 1.6}
	game.sound.stop_tune()  # The music of the place waits its turn.


## Whether something here is playing, and what.
func playing() -> int:
	return _song.get("uid", -1)


func _stop_song() -> void:
	if _song.get("theirs", false):
		game.sound.stop_tune()
	_song = {}


func _play_on(dt: float) -> void:
	_song.at += dt
	if game.sim.by_uid(_song.uid).is_empty() or game.mode not in [game.Mode.HOME, game.Mode.LOOKING, game.Mode.PROW] or _song.at > _song.until:
		_stop_song()
		return
	if _song.get("theirs", false):
		_hear_out()
		return
	while not _song.notes.is_empty() and _song.notes[0][0] <= _song.at:
		var n: Array = _song.notes.pop_front()
		game.sound.effect(n[1], _pitch(n[2]), n[3])


## A piece of the game's own music says its name a moment after it has begun, and can come to its end by itself.
func _hear_out() -> void:
	if not _song.named and _song.at > 0.4:
		var its_name: String = game.sound.tune_name()
		if its_name != "":
			_song.named = true
			game.hud.say(its_name.trim_suffix(".") + ".", 3.5)
	if _song.at > 4.0 and not game.sound.tune_playing():
		_song = {}


## The next record each time, and after the last one it is quiet.
func _next_record(gramophone: Dictionary) -> void:
	if playing() != int(gramophone.uid):
		_record = -1
	_record += 1
	gesture("pat", 0.45)
	game.person.strike = 1.0
	game.home.pop(int(gramophone.uid), 0.03, false)
	if _record >= RECORDS.size():
		_stop_song()
		game.sound.effect("tap", 0.8, 0.8)
		say("record_off", 3.5)
		return
	game.sound.effect("page", 0.7, 0.4)
	game.sound.effect("tap", 1.1, 0.6)
	_listeners(gramophone)
	if game.sound.can_tune():  # Music written for the game, rather than these little ones.
		_song = {"uid": int(gramophone.uid), "notes": [], "at": 0.0, "until": 600.0, "theirs": true, "named": false}
		game.sound.next_tune()
		return
	_play(gramophone, RECORDS[_record], 2 if _record == 0 else 3, 0.6)
	say("record_%d" % _record, 3.5)


## Whoever is in the room comes to hear it, and says so once it has got going.
func _listeners(gramophone: Dictionary) -> void:
	var with := Evenings.gather(game, gramophone)
	var record := _record
	if not with.is_empty():
		get_tree().create_timer(9.0).timeout.connect(func() -> void:
			if playing() == int(gramophone.uid) and _record == record:
				Evenings.heard(game, with, "record"))


func _wind_up(box: Dictionary) -> void:
	gesture("tie", 0.6)
	for i in 5:
		_later(i * 0.11, "tap", 1.5 + i * 0.1, 0.45)
	if part_of(box, "key"):
		part_of(box, "key").create_tween().tween_property(part_of(box, "key"), "rotation:x", -TAU, 0.6).as_relative()
	if HomeTune.has(game.sim):
		_play_ours(box, 0.75)
		_once("music_box_ours", 4.0)
	else:
		_play(box, WOUND, 1, 0.75)
		_once("music_box", 4.0)


## It has learnt the tune of the home (core/home_tune.gd), and plays that for as long as there is one.
func _play_ours(box: Dictionary, wait: float) -> void:
	var beat := 0.36
	var all := HomeTune.STEPS * 2.0
	var notes := HomeTune.boxed(HomeTune.notes(game.sim)).map(func(n: Array) -> Array:
		return [wait + n[0] * beat * (1.0 + 0.30 * pow(n[0] / all, 4.0)), _voice("music_box", "note"), n[1], n[2]])
	_song = {"uid": int(box.uid), "notes": notes, "at": 0.0, "until": notes[-1][0] + 1.6}
	game.sound.stop_tune()


# --- The ball ---------------------------------------------------------------------------------------------------------


## Where a ball can roll when it is kicked from `from`: as far as it can go within three tiles, straight on if possible,
## and off the edge at an angle if there is nowhere ahead. It stays on its terrace, and doesn't squeeze between two things.
func _rolls_to(ball: Dictionary, from: Vector2i) -> Vector2i:
	var here := Sim.tile_of(ball)
	var way := (here - from).sign()
	if way == Vector2i.ZERO:
		way = Vector2i(0, 1)
	var far := randi_range(2, 3)
	var best := here
	for bend: int in [0, 1, -1, 2, -2, 3, -3]:
		var a := roundi(atan2(way.y, way.x) / (PI * 0.25)) + bend
		var d := Vector2i(roundi(cos(a * PI * 0.25)), roundi(sin(a * PI * 0.25)))
		var to := here
		for i in far:
			var next := to + d
			if not _rolls_over(ball, next) or d.x and d.y and not (_rolls_over(ball, to + Vector2i(d.x, 0)) and _rolls_over(ball, to + Vector2i(0, d.y))):
				break
			to = next
		if (to - here).length_squared() > (best - here).length_squared() and (best == here or maxi(absi(best.x - here.x), absi(best.y - here.y)) < 2):
			best = to
	return best


func _rolls_over(ball: Dictionary, tile: Vector2i) -> bool:
	return tile != game.walker.tile and not game.crabs.tiles().has(tile) and not game.together.company.tiles().has(tile) and game.sim.terrace_of(tile) == game.sim.terrace_of(Sim.tile_of(ball)) and game.sim.can_place(ball.id, tile, int(ball.turn), int(ball.uid))


func _kick(ball: Dictionary) -> void:
	if not _ball.is_empty() or game.hands.busy():
		return
	var uid := int(ball.uid)
	var from: Vector3 = game.home.rest_of(ball).origin
	var to_tile := _rolls_to(ball, game.walker.tile)
	var stuck := to_tile == Sim.tile_of(ball)
	game.sound.effect("clay", 0.8, 1.0)
	game.sound.effect("place", 1.25, 0.5)
	gesture("pat", 0.3)
	game.home.pop(uid, 0.14, false)
	if stuck:
		_once("ball_stuck", 3.6)
	else:
		game.sim.move_thing(ball, to_tile, int(ball.turn))
	game.home.hold(uid, true)
	var to: Vector3 = game.home.rest_of(ball).origin
	var far := from.distance_to(to)
	_ball = {"uid": uid, "from": from, "to": to, "t": 0.0, "seconds": 0.55 + 0.22 * far, "turns": maxf(1.0, roundf(far / (TAU * Models.BALL))) if not stuck else 0.0}


func finish() -> void:
	if not _ball.is_empty():
		_ball.t = 1.0
		_roll(0.0)


func _roll(dt: float) -> void:
	var uid: int = _ball.uid
	if not game.home.things.has(uid) or int(game.hands.carrying.get("uid", -1)) == uid:
		_ball = {}
		return
	var was: float = _ball.t
	_ball.t = minf(1.0, _ball.t + dt / _ball.seconds)
	var t: float = _ball.t
	var node: Node3D = game.home.things[uid]
	var along := 1.0 - pow(1.0 - t, 1.7)
	var at: Vector3 = _ball.from.lerp(_ball.to, along)
	# Three bounces, each lower than the last. The first starts at the foot.
	var bounce := t * 3.0
	at.y += [0.50, 0.24, 0.09][mini(int(bounce), 2)] * sin(fposmod(bounce, 1.0) * PI) if t < 1.0 else 0.0
	if int(bounce) > int(was * 3.0) and t < 1.0:
		game.sound.effect("clay", 0.9 + 0.1 * int(bounce), 0.7 / int(bounce))
	var way: Vector3 = _ball.to - _ball.from
	var axis := Vector3.UP.cross(way).normalized() if way.length() > 0.1 else Vector3.RIGHT
	var turned := Basis(axis, along * _ball.turns * TAU) * Basis(Vector3.UP, -int(game.sim.by_uid(uid).turn) * PI * 0.5)
	var middle := Vector3(0, Models.BALL, 0)
	var size := node.scale
	node.transform = Transform3D(turned, at + middle - turned * middle)
	node.scale = size
	if t >= 1.0:
		_ball = {}
		node.rotation = Vector3(0, -int(game.sim.by_uid(uid).turn) * PI * 0.5, 0)
		game.home.hold(uid, false)
		game.home.refresh()


# --- Bubbles ----------------------------------------------------------------------------------------------------------


func _blow(bowl: Dictionary) -> void:
	gesture("tie", 0.7)
	if not is_instance_valid(_air) or _air.get_parent() != game.home:  # A home that has been opened again starts with clear air.
		_bubbles.clear()
		_air = Node3D.new()
		game.home.add_child(_air)
	game.sound.effect("water", 1.7, 0.35)
	var from: Vector3 = node_of(bowl).transform * Vector3(0.34, 0.60, 0.20)
	for i in 7:
		var one := {}
		if _bubbles.size() < BUBBLES:
			var node: MeshInstance3D = game.look.put_mesh(Models.small_mesh("bubble"), _air, Vector3.ZERO, false)
			one = {"node": node}
			_bubbles.append(one)
		else:  # The oldest makes room.
			one = _bubbles.pop_front()
			_bubbles.append(one)
		one.node.visible = false
		one.merge({"at": from, "way": Vector3(randf_range(-0.28, 0.42), randf_range(0.30, 0.50), randf_range(-0.36, 0.30)), "age": -0.12 * i, "life": randf_range(6.0, 9.0),
			"size": randf_range(0.75, 1.55), "pop": 0.0, "off": randf() * TAU}, true)
	_once("bubbles")


func _drift(dt: float) -> void:
	if not is_instance_valid(_air):
		_bubbles.clear()
		return
	var facing: Basis = _air.global_basis.orthonormalized().inverse() * game.view.global_basis.orthonormalized()
	var left := false
	for one: Dictionary in _bubbles:
		if one.pop > 0.18:
			one.node.visible = false
			continue
		left = true
		one.age += dt
		if one.age < 0.0:
			continue
		var big: float = one.size * smoothstep(0.0, 0.5, one.age)
		if one.pop > 0.0 or one.age > one.life:
			if one.pop == 0.0:
				game.sound.effect("tap", 2.3, 0.25)
			one.pop += dt
			big *= 1.0 + 2.2 * one.pop
		else:
			one.way.y = move_toward(one.way.y, 0.20, dt * 0.05)
			one.at += (one.way + Vector3(0.13 * sin(one.age * 1.3 + one.off), 0.06 * sin(one.age * 2.1), 0.10 * cos(one.age * 1.1 + one.off))) * dt
		var wobble := 0.05 * sin(one.age * 5.0 + one.off)
		one.node.visible = true
		one.node.position = one.at
		one.node.basis = facing.scaled_local(Vector3(big * (1.0 + wobble), big * (1.0 - wobble), big))
	if not left:
		for one: Dictionary in _bubbles:
			one.node.queue_free()
		_bubbles.clear()


func bubbles_in_the_air() -> int:
	return _bubbles.filter(func(b: Dictionary) -> bool: return b.pop == 0.0 and b.age > 0.0).size()


# --- Sand -------------------------------------------------------------------------------------------------------------


func _scoop(pit: Dictionary) -> void:
	var scoops := int(own(pit, "scoops", 0))
	var what := int(own(pit, "builds", 0)) % Models.BUILDS
	var middle: Vector3 = game.home.to_global(game.home.rest_of(pit).origin + Vector3(0, 0.25, 0))
	if scoops >= Models.SCOOPS:
		gesture("pat", 0.6)
		game.person.strike = 1.0
		game.sound.effect("clay", 0.6, 1.0)
		game.sound.effect("place", 0.6, 0.5)
		pit.look.builds = (what + 1) % Models.BUILDS
		keep(pit, "scoops", 0)
		_once("sand_flat")
		return
	gesture("dig" if scoops < Models.SCOOPS - 1 else "pat", 0.6)
	game.person.strike = 1.0
	game.sound.effect("scoop", 0.9 + 0.08 * scoops, 1.0)
	keep(pit, "scoops", scoops + 1)
	game.hands.puff(middle, 0.35)
	if scoops + 1 == Models.SCOOPS:
		_later(0.12, "place", 1.3, 0.6)
		say("sand_%d" % what, 4.0)


# --- The telescope ----------------------------------------------------------------------------------------------------


## What there is to see from here: the rare things first, then where the crab is going, then the rest of the coast.
func _sights() -> Array:
	var out := []
	if game._whale_t > 4.0 and game._whale_t < 26.0 and game._whale.visible:
		out.append("whale")
	if Berg.is_near(game.sim) and game.ashore.land().berg:
		out.append("berg")
	var places := []
	for p: String in [game.travel.wish()] + game.travel.ring():
		if p not in places and Landmarks.nodes[p].visible:
			places.append(p)
	if places.is_empty():
		places = ["sea"]
	out.append(places.pop_front())
	if game.light_now() == "night":
		out.append("stars")
	return out + places + (["sea"] if "sea" not in out else [])


func _look(telescope: Dictionary) -> void:
	if not _glass.is_empty() or game.hud.cloth.open:  # The satchel was opened on the way.
		return
	var sights := _sights()
	_sight += 1
	if sights[0] in ["whale", "berg"] and not game.sim.seen("spied:" + sights[0]):
		_sight = 0
	var sight: String = sights[_sight % sights.size()]
	if sight in ["whale", "berg"]:
		game.sim.mark_seen("spied:" + sight)
	if _iris == null:
		_make_iris()
	game.sound.effect("knock", 1.4, 0.4)
	game.sound.effect("page", 0.8, 0.3)
	_glass = {"step": "in", "t": 0.0, "errand": game.walker.errand, "uid": int(telescope.uid), "sight": sight, "yaw": 0.0, "pitch": 0.0, "fingers": {}, "moved": 0.0}


func _make_iris() -> void:
	var sheet := CanvasLayer.new()
	sheet.layer = 3  # Over the world and under the words.
	add_child(sheet)
	_iris = Control.new()
	_iris.set_anchors_preset(Control.PRESET_FULL_RECT)
	_iris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(_iris)
	_iris.draw.connect(func() -> void:
		var hole: float = _iris.get_meta("hole", 0.0)
		var middle := _iris.size * Vector2(0.5, 0.46)
		var wide := _iris.size.length()
		_iris.draw_arc(middle, hole + wide * 0.5, 0.0, TAU, 96, Color("131a24"), wide, true)
		if hole < RING * 1.5:
			_iris.draw_arc(middle, hole + 4.0, 0.0, TAU, 96, Color("c98f3c"), 9.0, true)
			_iris.draw_arc(middle, hole + 1.0, 0.0, TAU, 96, Color("5b3b22"), 3.0, true))


func _set_iris(hole: float) -> void:
	_iris.visible = true
	_iris.set_meta("hole", hole)
	_iris.queue_redraw()


## Whether somebody is looking through it now, and at what.
func looking_at() -> String:
	return _glass.sight if _glass.get("step", "") == "look" else ""


func _see(dt: float) -> void:
	var glass := _glass
	if game.mode != game.Mode.HOME or game.hud.is_open() or game.postcards.is_open() or glass.errand != game.walker.errand:
		_leave_glass()
		return
	glass.t += dt
	var wide := _iris.size.length() * 0.55
	match glass.step:
		"in":
			_set_iris(lerpf(wide, 0.0, smoothstep(0.0, 0.32, glass.t)))
			if glass.t >= 0.34:
				glass.step = "look"
				glass.t = 0.0
				game.hud.show_satchel(false)
				game.hud.show_dial(false)
				game.show_shelter(false)
				game.person.visible = false
				game.rooms.look_out(true)
				game.view.shot = "vista"  # So that the far coast isn't lost in haze.
				_say_sight(glass.sight)
		"look":
			_set_iris(RING * smoothstep(0.0, 0.45, glass.t))
			if glass.t > LOOKING:
				_shut(glass)
		"out":
			_set_iris(RING * (1.0 - smoothstep(0.0, 0.25, glass.t)))
			if glass.t >= 0.27:
				_come_back()
				glass.step = "back"
				glass.t = 0.0
		"back":
			_set_iris(wide * smoothstep(0.0, 0.4, glass.t))
			if glass.t >= 0.4:
				_leave_glass()
				return
	if glass.step in ["look", "out"]:
		_aim_glass(glass)


func _shut(glass: Dictionary) -> void:
	if glass.step == "look":
		glass.step = "out"
		glass.t = 0.0
		game.sound.effect("knock", 1.1, 0.4)


## The home as it was before.
func _come_back() -> void:
	game.person.visible = true
	game.rooms.look_out(false)
	game.show_shelter(true)
	if game.mode == game.Mode.HOME:
		game.hud.show_satchel(true)
		game.hud.show_dial(true)
		if game.view.shot == "vista":
			game.view.shot = game.rooms.shot()
			game.view.cut()


func _leave_glass() -> void:
	if _glass.is_empty():
		return
	if _glass.step in ["look", "out"]:
		_come_back()
	_glass = {}
	_iris.visible = false


func _say_sight(sight: String) -> void:
	say("look_" + sight, 5.5)
	if sight == "whale":
		game.sound.effect("whale", 1.0, 0.6)


## Puts the eye out past the edge of the garden, a little higher than a person, and swings it onto what there is to see.
func _aim_glass(glass: Dictionary) -> void:
	var from: Vector3 = game.person.global_position + Vector3(0, 2.4, 0)
	var way := Vector3.FORWARD
	var angle := 0.3  # How much of the picture is taken up, in radians from top to bottom.
	match glass.sight:
		"whale":
			way = game._whale.global_position - from
			angle = 15.0 / way.length()
		"berg":
			way = game.ashore.land().global_transform * (Iceberg.MIDDLE + Iceberg.PEAK * 0.3 + Vector3(0, 1.6, 0)) - from
			angle = 7.5 / way.length()
		"stars":
			var out: Vector3 = game.crab.position * Vector3(1, 0, 1)
			way = out.normalized() + Vector3(0, 0.62, 0)
			angle = 0.42
		"sea":
			var out: Vector3 = game.crab.position * Vector3(1, 0, 1)
			way = out.normalized() + Vector3(0, -0.012, 0)
			angle = 0.22
		_:
			way = Landmarks.point(glass.sight, Landmarks.TOP[glass.sight] * 0.42) - from
			angle = Landmarks.TOP[glass.sight] * 1.05 / way.length()
	var settle: float = 1.0 - smoothstep(0.0, 1.5, glass.t) if glass.step == "look" else 0.0
	if game.view.still:
		settle = 0.0
	var yaw: float = atan2(-way.x, -way.z) + angle * (0.55 * settle + 0.03 * sin(_time * 0.7)) + glass.yaw
	var pitch: float = atan2(way.y, Vector2(way.x, way.z).length()) + angle * 0.02 * sin(_time * 0.9) + glass.pitch
	var view: View = game.view
	var level := Vector3(way.x, 0, way.z).normalized()
	view.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), from + level * 3.0)
	view.v_offset = 0.0
	var tall := 844.0 if _iris.size.y < 1.0 else _iris.size.y
	view.fov = clampf(rad_to_deg(2.0 * atan(tan(angle * 0.5) * tall / (RING * 1.7))), 8.0, 75.0)
	# The picture is a little above the middle of the screen.
	view.rotate_object_local(Vector3.RIGHT, -tan(deg_to_rad(view.fov) * 0.5) * 0.08)


func _touch_glass(event: InputEvent) -> void:
	var glass := _glass
	if event is InputEventScreenTouch:
		if event.pressed:
			glass.fingers[event.index] = true
			glass.moved = 0.0
		elif not glass.fingers.erase(event.index):
			game.forget_tap()  # It was down before. The rest of the game is still waiting for it.
			return
		elif glass.moved < 14.0:
			_shut(glass)
	elif glass.fingers.has(event.index):
		glass.moved += event.relative.length()
		if glass.step == "look" and glass.moved >= 14.0:
			var turn := deg_to_rad(game.view.fov) / 844.0
			glass.yaw = clampf(glass.yaw + event.relative.x * turn, -0.5, 0.5)
			glass.pitch = clampf(glass.pitch + event.relative.y * turn, -0.10, 0.25)
			glass.t = minf(glass.t, LOOKING * 0.5)  # No hurry while somebody is looking round.
	get_viewport().set_input_as_handled()


# --- Fingers ----------------------------------------------------------------------------------------------------------


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag) or game == null:
		return
	if event is InputEventScreenTouch and event.long_press:  # The same finger, half a second later. Main passes over it, too.
		return
	if not _glass.is_empty():
		_touch_glass(event)
		return
	if event is InputEventScreenTouch and event.pressed:
		_struck = -1
		if game.fingers_down() > 0:
			_let_be()
		elif _is_for_us(event.position):
			_press(event)
	elif event.index != _finger:
		return
	elif event is InputEventScreenDrag:
		_slide(event)
	else:
		_lift(event)


func _let_be() -> void:
	_finger = -1
	_playing = -1
	_caught = {}


## Nothing that lies over the garden is under the finger.
func _is_for_us(at: Vector2) -> bool:
	var hud: Hud = game.hud
	return game.mode == game.Mode.HOME and not (hud.is_open() or hud.cloth.open or game.hands.busy() or game.postcards.is_open() or game.postcards.framing
		or hud.dial_has(at) or hud.cog_has(at) or hud.goal_has(at) or hud.satchel_has(at) or game.arrange.token_at(at) >= 0 or game.together.button_has(at) or game.stories.inside >= 0)


func _press(event: InputEventScreenTouch) -> void:
	_let_be()
	_finger = event.index
	_from = event.position
	_slid = false
	_bar = -1
	for one: Dictionary in _bubbles:
		if one.pop == 0.0 and one.age > 0.0 and one.node.visible and game.screen_gap(one.node.global_position, event.position) < 24.0:
			one.pop = 0.001
			game.sound.effect(_voice("bubble", "tap"), 1.4 if _voice("bubble", "") else 2.0, 0.6)
			game.buzz(0.1)
			_caught = {"bubble": true}
			return
	for thing: Dictionary in _live:
		if thing.id == "kite" and _up.get(int(thing.uid), 0.0) > 0.9 and part_of(thing, "kite") and game.screen_gap(part_of(thing, "kite").global_position, event.position) < 34.0:
			_caught = thing
			return
	var under: Dictionary = game.hands.thing_at(event.position)
	if under.get("id", "") in ["marimba", "drum"] and node_of(under) and not game.home.rising.has(int(under.uid)) and not game.chores.has(int(under.uid)):
		_playing = int(under.uid)
		_struck = _playing
		_strike(under, event.position)
		_bar = last_bar


func _slide(event: InputEventScreenDrag) -> void:
	if _playing < 0:
		return
	var thing: Dictionary = game.sim.by_uid(_playing)
	if game.hands.busy() or thing.is_empty() or thing.id != "marimba" or node_of(thing) == null:
		_let_be()
		return
	if not _slid and event.position.distance_to(_from) < 9.0:
		return
	if not _slid:
		_slid = true
		game.hands.unpress()
		game.crabs.unpress()
	get_viewport().set_input_as_handled()
	var under := _bar_at(node_of(thing), event.position)
	if under[0] == _bar or under[1] > 40.0:
		return
	while _bar != under[0]:  # A quick finger still plays every bar it crosses.
		_bar += signi(under[0] - _bar)
		_strike_bar(thing, _bar)


func _lift(event: InputEventScreenTouch) -> void:
	if game.hands.busy():  # It has come to hold something, and only lets go of that.
		pass
	elif not _caught.is_empty() and event.position.distance_to(_from) < 14.0:
		game.forget_tap()
		if _caught.has("uid") and not still(_caught).is_empty():
			_toggle_kite(_caught)
	elif _playing >= 0 and _slid:
		game.forget_tap()
		var thing: Dictionary = game.sim.by_uid(_playing)
		if not thing.is_empty():
			_come(thing, "pat")
			game.hands.keep_warm(int(thing.uid))
	_let_be()
