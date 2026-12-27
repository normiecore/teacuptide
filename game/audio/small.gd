class_name SmallSounds
extends Node
## The small sounds: hands, cloth, clay, little creatures and little rewards. Several takes were made of most of them, and
## they take turns so that the same one is never heard twice in a row. The tables beside the files say how each is played.

signal started(what: String, file: String, pitch: float, db: float)  ## What was asked to play, for tests and listening.

const TABLES := ["res://audio/small_hands.json", "res://audio/small_touch.json", "res://audio/small_home.json", "res://audio/creatures.json", "res://audio/creatures_more.json", "res://audio/voices.json", "res://audio/hums.json"]
const FOLDER := "res://audio/small/"
const PLAYERS := 16
const TIRE := 1.2  ## Decibels softer for each time the same thing comes again soon,
const TIRED := 5.0  ## never more than this,
const RESTED := 3.0  ## and in this many seconds all of it is forgotten.
const STEPS_TIRED := 2.0  ## Steps come steadily and are soft already.
const TUNE := 1.08  ## Two pitches further apart than this are a melody, and a melody does not tire.
const CROWD := 0.25  ## Seconds that count as at once. So many sounds may begin in it as loud as ever,
const CROWD_FROM := 3
const CROWDED := [2.0, 6.0]  ## and each one more is this much softer, never more than that. Voices are left as they are.
const VOICE_FRESH := 12.0  ## Seconds without a voice, and the next is as loud as ever.
const VOICE_TIRED := 4.0  ## Decibels softer that voices get in a long talk.
const LET_GO := 0.5  ## A lasting sound that nobody has asked for this long is on its way out.
const FADE_IN := 0.4
const FADE_OUT := 0.8

var on := true:
	set(value):
		on = value
		if not on:
			_stop()
var others := false
var resting := 0.0
var place := "sea"
var ground := ""  ## What the player walks on, a step_ sound. Without it a step sounds as it usually does in this place.
var luck := RandomNumberGenerator.new()  ## Our own, so that a sound never changes what else chance brings.
var _table := {}
var _streams := {}  ## Name to its takes, once they are loaded.
var _bags := {}  ## Name to the takes that have not had their turn yet. The last one played is kept too.
var _last := {}  ## Name to when it was last played, at what pitch, and how tired it is.
var _players: Array[AudioStreamPlayer] = []
var _ends := PackedFloat64Array()  ## When each player will have finished.
var _lasting := {}  ## Name to {player, loud, asked, level}.
var _begun := PackedFloat64Array()  ## When the latest few began.
var _voice_at := -99.0
var _spoke := 0.0  ## How many decibels softer voices are by now.
var _to_load: Array = []
var _time := 0.0


func _init() -> void:
	luck = Sound.own_luck("small")
	for path: String in TABLES:
		if FileAccess.file_exists(path):
			var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if read is Dictionary:
				_table.merge(read)
	_to_load = _table.keys().filter(func(what: String) -> bool: return _table[what].get("as", "") == "")


func _ready() -> void:
	for i in PLAYERS:
		_players.append(_player())
		_ends.append(0.0)


func has(what: String) -> bool:
	return not _takes(_really(what).name).is_empty()


## Played no more often than the table allows.
func play(what: String) -> void:
	if _time - _last.get(what, [-99.0])[0] >= _gap(what):
		_start(what, 1.0, 1.0)


func effect(what: String, pitch := 1.0, loud := 1.0) -> void:
	var last: Array = _last.get(what, [])
	if last.is_empty() or _time - last[0] > 0.02 or absf(last[1] - pitch) > 0.001:  # Two of the same at once are only louder.
		_start(what, pitch, loud)


## A foot comes down. The step that answered the touch may only just have been heard.
func foot(loud: float) -> void:
	if _time - _last.get("step", [-99.0])[0] > 0.18:
		_start("step", 1.0, loud)


## One voice at a time, whoever's it is, and each a little softer while the talk goes on.
func voice(what: String, loud := 1.0) -> void:
	_spoke = 0.0 if _time - _voice_at > VOICE_FRESH else minf(VOICE_TIRED, _spoke + 1.0)
	_voice_at = _time
	_start(what, 1.0, loud * db_to_linear(-_spoke))


func time_since_voice() -> float:
	return _time - _voice_at


func keep(what: String, loud := 1.0) -> void:
	if not on:
		return
	if not _lasting.has(what):
		var real := _really(what)
		var takes := _takes(real.name)
		if takes.is_empty() or not real.line.get("loop", false):
			return
		var player := _player()
		player.stream = takes[0]
		player.pitch_scale = real.pitch
		_lasting[what] = {"player": player, "loud": loud, "gain": db_to_linear(real.db), "asked": _time, "level": 0.0, "file": real.name, "db": real.db}
	_lasting[what].loud = loud
	_lasting[what].asked = _time


func _process(dt: float) -> void:
	_time += dt
	if not _to_load.is_empty():
		_takes(_to_load.pop_back())  # A few each frame, so that none has to be fetched at the moment it is needed.
	for what: String in _lasting:
		_step_lasting(what, _lasting[what], dt)


func _step_lasting(what: String, it: Dictionary, dt: float) -> void:
	var wanted: bool = _time - it.asked <= LET_GO
	var player: AudioStreamPlayer = it.player
	if not wanted and it.level <= 0.0:
		return
	it.level = move_toward(it.level, 1.0 if wanted else 0.0, dt / (FADE_IN if wanted else FADE_OUT))
	if it.level <= 0.0:
		player.stop()
		return
	var volume: float = it.level * it.loud * it.gain * _softer()
	if absf(player.volume_linear - volume) > 0.0001:
		player.volume_linear = volume
	if not player.playing:
		player.play(luck.randf() * player.stream.get_length() * 0.9)
		started.emit(what, it.file, player.pitch_scale, linear_to_db(maxf(0.001, it.loud)) + it.db)


func _start(what: String, pitch: float, loud: float) -> void:
	if not on or loud <= 0.0:
		return
	var real := _really(what)
	var takes := _takes(real.name)
	if takes.is_empty() or real.line.get("loop", false):
		return
	var which := next_take(_bags, real.name, takes.size(), luck)
	var spread: float = real.line.get("spread", 0.0)
	var db: float = real.db - _tire(what, pitch) - _crowd(what) + linear_to_db(loud)
	pitch *= real.pitch * luck.randf_range(1.0 - spread, 1.0 + spread)
	var i := _free_player()
	var player := _players[i]
	player.stream = takes[which]
	player.pitch_scale = pitch
	player.volume_linear = db_to_linear(db) * _softer()
	player.play()
	_ends[i] = _time + takes[which].get_length() / pitch
	started.emit(what, "%s_%d" % [real.name, which + 1], pitch, db)


## Resting, or with somebody else's voice in the room, everything is touched more lightly.
func _softer() -> float:
	return db_to_linear(-5.0 * clampf(resting, 0.0, 1.0) - (3.0 if others else 0.0))


## How much softer this one is for having come so often just now. It also remembers this time.
func _tire(what: String, pitch: float) -> float:
	var last: Array = _last.get(what, [-99.0, pitch, 0.0])
	var tired := maxf(0.0, last[2] - (_time - last[0]) * TIRED / RESTED)
	var melody := maxf(pitch, last[1]) / minf(pitch, last[1]) > TUNE
	_last[what] = [_time, pitch, tired if melody else minf(STEPS_TIRED if what == "step" else TIRED, tired + TIRE)]
	return tired


## How much softer this one is because much else has only just begun: a row of plants, a whole shelf, a box of shells.
func _crowd(what: String) -> float:
	while not _begun.is_empty() and _time - _begun[0] > CROWD:
		_begun.remove_at(0)
	_begun.append(_time)
	return 0.0 if what.begins_with("voice_") else clampf((_begun.size() - CROWD_FROM) * CROWDED[0], 0.0, CROWDED[1])


## An empty one, or when all are busy the one that has least left to say.
func _free_player() -> int:
	var best := 0
	for i in PLAYERS:
		if _ends[i] < _ends[best]:
			best = i
	return best


## Every take has its turn before any comes again, and the first of a new round is never the last of the old one.
## The bags belong to whoever asks: each holds the takes still to come, and the one that came last.
static func next_take(bags: Dictionary, what: String, count: int, chance: RandomNumberGenerator) -> int:
	var bag: Dictionary = bags.get_or_add(what, {"left": [], "last": -1})
	var left: Array = bag.left
	if left.is_empty():
		for i in count:
			left.insert(chance.randi_range(0, i), i)
		if count > 1 and left[-1] == bag.last:
			left[-1] = left[0]
			left[0] = bag.last
	bag.last = left.pop_back()
	return bag.last


## Which sound a name stands for here: some are another one at a different pitch, and some change with the ground.
func _really(what: String) -> Dictionary:
	if not _table.has(what):
		return {"name": what, "pitch": 1.0, "db": 0.0, "line": {}}
	var out := {"name": what, "pitch": 1.0, "db": 0.0, "line": _table[what]}
	for i in 4:
		out.db += out.line.get("db", 0.0)
		out.pitch *= out.line.get("pitch", 1.0)
		var next: String = ground if out.name == "step" and ground != "" else out.line.get("at", {}).get(place, out.line.get("as", ""))
		if next == "" or next == out.name or not _table.has(next) or _takes(next).is_empty() and _table[next].get("as", "") == "":
			break
		out.name = next
		out.line = _table[next]
	return out


func _gap(what: String) -> float:
	return _table.get(what, {}).get("gap", 0.05)


## The takes of a sound, or nothing for a name that has none yet.
func _takes(real: String) -> Array:
	if _streams.has(real):
		return _streams[real]
	var out := []
	var line: Dictionary = _table.get(real, {})
	if line.get("loop", false):
		out = _loaded(FOLDER + real + ".ogg")
	else:
		for i in int(line.get("files", 0)):
			out += _loaded("%s_%d.ogg" % [line.path, i + 1] if line.has("path") else "%s%s_%d.wav" % [FOLDER, real, i + 1])  # Some are shared with nature.gd.
	if not out.is_empty() and line.get("loop", false):
		_go_round(out[0])
	_streams[real] = out
	return out


func _loaded(path: String) -> Array:
	return [load(path)] if ResourceLoader.exists(path) else []


static func _go_round(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate) - 4  # Right at the end Godot reads a little past it, and clicks.
	else:
		stream.loop = true


func _player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Small"
	add_child(p)
	return p


func _stop() -> void:
	for i in _players.size():
		_players[i].stop()
		_ends[i] = 0.0
	for what: String in _lasting:
		_lasting[what].player.stop()
		_lasting[what].level = 0.0
		_lasting[what].asked = -99.0
