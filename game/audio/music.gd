class_name Music
extends Node
## The music. It is written beforehand, note by note, in audio/music.json. This picks a piece that suits the place and the
## light, chooses between the ways each part was written, and starts every note at its exact moment. Then a short rest.
##
## Godot starts sounds only at the beginning of a block of sound, 12 to 23 thousandths of a second apart, and we only get to ask once
## a frame. Notes started when they are due would stumble. So every note file begins with a little silence, its lead. A note is
## started early, part of the way into that silence, so that the note itself comes out on time.

## A note was given to a player: `at` is when it will be heard, on the clock of time().
signal sounded(voice: String, midi: int, at: float, loud: float)

const PLAYERS := 28
const LATE := 0.06  ## Seconds. A note later than this is left out.
const REACH := 0.3  ## No lead is longer than this, in seconds.
const AHEAD := 3.0  ## How long before a part begins its notes are written down.
const CLOCK := 10  ## Seconds of silence, round and round, that we tell the time by.
const REST := [12.0, 28.0]
const LONG_REST := [25.0, 50.0]  ## Settled down to rest.
const AGAIN := 1200.0  ## Pieces from other places take a turn before one is heard again sooner than this.
const STOPPED := [120.0, 240.0]  ## After somebody stopped it.
const REST_AFTER_LEAVING := [12.0, 25.0]
const RINGS := 3.0  ## A line may go on this long after the music has stopped. A longer one is faded.
const FIVE := [0, 2, 4, 7, 9]  ## C D E G A, which are in every key the music is written in.

var folder := "res://audio"  ## Where music.json and music/ are.
var on := true
var resting := 0.0  ## 0 up and about, 1 settled down to rest.
var rain := 0.0
var loose := 0.012  ## Seconds a note may come early or late, as under a hand.
var pretend := OS.has_environment("TEST_CLOCK")  ## In tests time goes with the frames, and files are read at once.

var _others := false
var _place := ""
var _light := ""
var _walking := false
var _luck := RandomNumberGenerator.new()  ## Our own, so that a sound never changes what else chance brings.

var _voices := {}
var _pieces := {}
var _jobs: Array = []  ## Reading to be done away from the frames: [what to do, what to do with the result].
var _reader: Thread  ## Our own: what WorkerThreadPool reads leaves a little behind each time in Godot 4.8. Null while nothing is read.
var _result: Variant
var _shelves: Array[Dictionary] = []  ## Sounds of the last two pieces: {"name", "key", "sounds", "files"}.
var _bells: Array = []  ## Sounds for shimmer, low to high.

var _time := 0.0  ## Seconds of sound the phone has made since we began. A sound started now is heard at this moment.
var _clock: AudioStreamPlayer
var _clock_at := 0.0

var _piece := ""  ## The one being played.
var _last := ""
var _wanted := ""  ## A piece somebody asked for, and not only because it suits.
var _guest := ""  ## A piece from somewhere else, because those written for here were all heard not long ago.
var _heard := {}  ## When each piece was last begun.
var _heard_until := -INF  ## When the last music stopped.
var _next := INF  ## When the next piece begins.
var _next_resting := INF  ## The same, if we have settled down to rest by then.
var _wait_until := -INF  ## No piece begins before this, because the phone was playing something else, or ours was off.
var _hushed := false
var _begun := 0.0
var _end := 0.0
var _cut := INF  ## Nothing of this piece is played from here on, because we have gone somewhere else.
var _beat := 0.5
var _bar := 2.0  ## Seconds.
var _layers: Array = []  ## Still to be written down: [when the part begins, the ways it was written, its name for _taken].
var _taken := {}  ## Which way each layer was played last time.
var _score: Array = []  ## Notes to come: [heard at, written at, its part's beginning, loudness, sound, voice, midi].
var _at := 0  ## The first note in the score that may still have to be started.
var _shimmer_until := -INF
var _in_scene := false  ## A scene has the view. Nothing of the place is played until it is over.
var _scene := ""  ## Which one.
var _shot := 0
var _sections: Array = []  ## What is played in each of its shots: {"notes", "keep"}, each note [seconds, loudness, sound, voice, midi].
var _every := 4.0
var _again := INF  ## When the soft chord of this shot comes next, if the shot runs on.

var _players: Array[AudioStreamPlayer] = []
var _started := PackedFloat64Array()
var _louds := PackedFloat64Array()
var _ends := PackedFloat64Array()  ## For lines, when they are over. 0 for notes.
var _fades := PackedFloat64Array()  ## When each player begins to fade. INF: never.
var _fade_times := PackedFloat64Array()  ## And how long that takes.


func _ready() -> void:
	_luck = Sound.own_luck("music")
	for i in PLAYERS:
		_players.append(_new_player(&"Music"))
	_started.resize(PLAYERS)
	_louds.resize(PLAYERS)
	_ends.resize(PLAYERS)
	_fade_times.resize(PLAYERS)
	_fades.resize(PLAYERS)
	_fades.fill(INF)
	if not pretend:
		_start_clock()
	_later(_read_table, _open_table)


func _exit_tree() -> void:
	if _reader:
		_reader.wait_to_finish()
		_reader = null


func _process(dt: float) -> void:
	if pretend:
		_time += dt
	else:
		_tell_time()
	_collect()
	_fade()
	if _pieces.is_empty() and _voices.is_empty():
		return
	if _others or not on:
		_hush()
		return
	_hushed = false
	if _in_scene:
		_hold_on()
		_start_due()
		return
	_write_ahead()
	_go_on()
	_start_due()


# What the game asks for

## Where we are. Asked every frame.
func play_near(place: String, light: String, walking: bool) -> void:
	_walking = walking
	if place == _place and light == _light:
		return
	var arrived := place != _place
	_place = place
	_light = light
	if _piece != "":
		if _cut == INF and (arrived if _wanted != "" or _piece == _guest else not _fits(_pieces[_piece])):
			_stop_at_bar()
	elif arrived and _time - _heard_until > 15.0:
		_next = minf(_next, _time + 4.0)
		_next_resting = minf(_next_resting, _time + 4.0)


## Something else is playing on the phone, such as the news.
func wait_for_others(yes: bool) -> void:
	_others = yes


## Is there music just now? For whoever sways along.
func playing() -> bool:
	return _piece != "" or _at < _score.size()


## Half bars since the piece began, for whoever taps along: even at the start of a bar. -1 while there is no music.
func half_bars() -> int:
	return floori((_time - _begun) / (_bar * 0.5)) if _piece != "" and _time >= _begun else -1


func now_playing() -> String:
	return _piece


func time() -> float:
	return _time


## Could a tune be played now? Not with music switched off, or while the phone plays somebody's own.
func can_tune() -> bool:
	return on and not _others and not _pieces.is_empty()


## For a gramophone: whichever piece was heard longest ago, now, wherever we are.
func next_tune() -> void:
	if _others or not on or _pieces.is_empty():
		return
	var best := ""
	for id: String in _pieces:
		if id != _last and (best == "" or _heard.get(id, -1e6) < _heard.get(best, -1e6)):
			best = id
	stop_tune()
	_wait_until = _time
	_wanted = best
	_next = INF
	_next_resting = INF
	_later(_read_piece.bind(best, 0, _shelves.duplicate()), _begin)


## Silence, and for a good while, because somebody asked for it.
func stop_tune() -> void:
	_hush()
	_hushed = false
	_rest(_draw(STOPPED), _draw(STOPPED))


## What to call it, for people. Nothing while there is no music.
func tune_name() -> String:
	var words: String = _pieces.get(_piece, {}).get("name", _piece.replace("_", " "))
	return Sayings.capital(words)


## A shot of a scene that takes the view has begun (play/scene_view.gd), or with -1 the scene is over. `id` is the scene, and its
## piece in scene_music.json. One without a piece there is quiet. Each shot has a section of its own, because shots with words last as long as those.
func scene(id: String, shot: int) -> void:
	if shot < 0:
		if _in_scene:
			_hushed = false
			_hush()
		_in_scene = false
		_scene = ""
		_sections = []
		_again = INF
		return
	_shot = shot
	if not _in_scene or id != _scene:
		_hushed = false
		_hush()
		_in_scene = true
		_scene = id
		_sections = []
		_again = INF
		if on and not _others:
			_later(_read_scene.bind(id), _open_scene.bind(id))
	elif _sections:
		_play_section()


## High, scattered notes that climb, for something quietly wonderful. They suit whatever piece is being played.
func shimmer(seconds: float) -> void:
	if _others or not on or _voices.is_empty():
		return
	if _bells.is_empty():
		_later(_read_bells, func(bells: Array) -> void:
			_bells = bells
			_write_shimmer(seconds))
	else:
		_write_shimmer(seconds)


# Reading files. This happens on another thread, so that no frame waits for it.

func _later(work: Callable, after: Callable) -> void:
	_jobs.append([work, after])
	_next_job()
	if pretend:
		while not _jobs.is_empty():
			_collect()


func _next_job() -> void:
	if _reader == null and not _jobs.is_empty():
		_reader = Thread.new()
		if not OS.has_feature("threads") or _reader.start(_jobs[0][0], Thread.PRIORITY_LOW) != OK:  # On the web there is only one.
			_result = _jobs[0][0].call()


func _collect() -> void:
	if _reader == null or _reader.is_alive() and not pretend:
		return
	var result: Variant = _reader.wait_to_finish() if _reader.is_started() else _result
	_reader = null
	var after: Callable = _jobs.pop_front()[1]
	_result = null
	after.call(result)
	_next_job()


func _read_table() -> Dictionary:
	var path := folder + "/music.json"
	if not FileAccess.file_exists(path):
		return {}
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return _sift(table) if table is Dictionary else {}


## Keeps only what can be played, so that one mistake in the table costs one piece and not all the music.
static func _sift(table: Dictionary) -> Dictionary:
	var out := {"voices": {}, "pieces": {}}
	for kind: String in out:
		var all: Variant = table.get(kind)
		if not all is Dictionary:
			continue
		for id: String in all:
			var one: Variant = all[id]
			if one is Dictionary:
				for key: String in one.keys():
					if one[key] == null:  # The same as not given.
						one.erase(key)
				if _is_voice(one) if kind == "voices" else _is_piece(one):
					out[kind][id] = one
					continue
			push_warning("music.json: %s in %s cannot be played" % [id, kind])
	return out


static func _is_voice(voice: Dictionary) -> bool:
	return voice.get("lead", 0.0) is float and voice.get("db", 0.0) is float and _all_numbers(voice.get("notes", []))


static func _is_piece(piece: Dictionary) -> bool:
	for list: String in ["where", "light"]:
		if not piece.get(list, []) is Array:
			return false
	for number: String in ["beat", "bar"]:
		if not piece.get(number) is float or piece[number] <= 0.0:
			return false
	if not _all_numbers(piece.get("keys", [])) or not piece.get("sway", 0.0) is float:
		return false
	var form: Variant = piece.get("form")
	var parts: Variant = piece.get("parts")
	return form is Array and form.all(func(step: Variant) -> bool: return step is Array) and parts is Dictionary and parts.values().all(_is_part)


static func _is_part(part: Variant) -> bool:
	if not part is Dictionary or not part.get("bars") is float or not part.get("layers") is Dictionary or not part.get("chance", {}) is Dictionary:
		return false
	for takes: Variant in part.layers.values():
		if not takes is Array:
			return false
		for take: Variant in takes:
			if not take is Array or not take.all(_is_note):
				return false
	return true


static func _is_note(note: Variant) -> bool:
	return note is Array and note.size() >= 4 and note[1] is String and _all_numbers([note[0], note[2], note[3]] + note.slice(4))


static func _all_numbers(list: Variant) -> bool:
	return list is Array and list.all(func(one: Variant) -> bool: return one is float)


## The notes of a scene with their sounds: {"every", "sections"}, or {} if there is no such piece.
func _read_scene(id: String) -> Dictionary:
	var path := folder + "/scene_music.json"
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var piece: Variant = table.get(id) if table is Dictionary else null
	if not piece is Dictionary or not piece.get("sections") is Array:
		return {}
	var files := {}
	var sections := []
	for written: Variant in piece.sections:
		var section := {"notes": [], "keep": []}
		for list: String in section:
			var notes: Variant = written.get(list, []) if written is Dictionary else []
			for note: Variant in notes if notes is Array else []:
				if _is_note(note):
					var sound := _sound_for(note[1], int(note[2]), files, [])
					if sound:
						section[list].append([note[0], note[3] * sound[3], sound, note[1], int(note[2])])
		sections.append(section)
	return {"every": maxf(1.0, float(piece.get("every", 4.0))), "sections": sections}


func _open_scene(piece: Dictionary, id: String) -> void:
	if _in_scene and id == _scene and piece:
		_every = piece.every
		_sections = piece.sections
		_play_section()


func _open_table(table: Dictionary) -> void:
	_voices = table.get("voices", {})
	_pieces = table.get("pieces", {})


## Finds a sound for every note that this piece may need in this key.
func _read_piece(name_: String, key: int, shelves: Array[Dictionary]) -> Dictionary:
	var shelf := {"name": name_, "key": key, "lines": false, "sounds": {}, "files": {}}
	for take: Array in _all_takes(_pieces[name_]):
		if take.any(func(note: Array) -> bool: return note[1].begins_with("@")):  # These were recorded at one speed and in one key.
			shelf.lines = true
			shelf.key = 0
	for take: Array in _all_takes(_pieces[name_]):
		for note: Array in take:
			var known: Dictionary = shelf.sounds.get_or_add(note[1], {})
			var midi := _midi(note, shelf.key)
			if not known.has(midi):
				known[midi] = _sound_for(note[1], midi, shelf.files, shelves)
	return shelf


func _all_takes(piece: Dictionary) -> Array:
	var all := []
	for part: Dictionary in piece.parts.values():
		for takes: Array in part.layers.values():
			all.append_array(takes)
	return all


static func _midi(note: Array, key: int) -> int:
	return 0 if note[1].begins_with("@") else int(note[2]) + key


## [stream, speed, lead in the file, loudness, lead as heard], or [] if there is no such voice.
func _sound_for(voice: String, midi: int, files: Dictionary, shelves: Array[Dictionary]) -> Array:
	var line := voice.begins_with("@")
	if not line and not _voices.has(voice):
		return []
	var about: Dictionary = _voices.get(voice, {})
	var lead: float = about.get("lead", _voices.values()[0].get("lead", 0.0) if line and not _voices.is_empty() else 0.0)
	var path := "%s/music/lines/%s" % [folder, voice.substr(1)]
	var speed := 1.0
	if not line:
		var from := _nearest(about.get("notes", []), midi)
		if from < 0:
			return []
		path = "%s/music/notes/%s_%d" % [folder, voice, from]
		speed = pow(2.0, (midi - from) / 12.0)
	var stream := _open(path, files, shelves)
	return [stream, speed, lead, db_to_linear(about.get("db", 0.0)), lead / speed] if stream else []


static func _nearest(notes: Array, midi: int) -> int:
	var best := -1
	for note: float in notes:
		if best < 0 or absi(int(note) - midi) < absi(best - midi):
			best = int(note)
	return best


func _open(path: String, files: Dictionary, shelves: Array[Dictionary]) -> AudioStream:
	for shelf: Dictionary in shelves:
		if shelf.files.has(path):
			files[path] = shelf.files[path]
	if not files.has(path):
		files[path] = _read(path)
	return files[path]


## The game's own files were taken in by Godot. Others, such as a test's, are read as they are.
static func _read(path: String) -> AudioStream:
	for kind: String in [".wav", ".ogg"]:
		if ResourceLoader.exists(path + kind):
			return load(path + kind)
		if FileAccess.file_exists(path + kind):
			return AudioStreamWAV.load_from_file(path + kind) if kind == ".wav" else AudioStreamOggVorbis.load_from_file(path + kind)
	return null


# Choosing

## Was this piece written for here and now?
func _fits(piece: Dictionary) -> bool:
	return _in(_place, piece.get("where", [])) and _in(_light, piece.get("light", []))


static func _in(what: String, list: Variant) -> bool:
	return not list is Array or list.is_empty() or what in list


func _may_begin(piece: Dictionary) -> bool:
	var walking: Variant = piece.get("walking")
	return _fits(piece) and (walking == null or walking == _walking) and (not piece.get("rain", false) or rain > 0.3)


## Never the last one again if there is another, then one written for this place, then the one heard longest ago.
func _choose() -> String:
	var could := _pieces.keys().filter(func(id: String) -> bool: return _may_begin(_pieces[id]))
	if resting > 0.5:
		var calm := could.filter(func(id: String) -> bool: return _pieces[id].get("calm", false))
		could = calm if calm.size() else could
	var best := ""
	var most := -INF
	for id: String in could:
		var piece: Dictionary = _pieces[id]
		var worth := minf(_time - _heard[id], 1e5) if _heard.has(id) else 1e5 + _luck.randf()
		if piece.get("where", []) or piece.get("rain", false):
			worth += 1e6
		if id != _last:
			worth += 1e7
		if worth > most:
			most = worth
			best = id
	_guest = "" if best == "" or _time - _heard.get(best, -INF) > AGAIN else _choose_guest()
	return _guest if _guest != "" else best


## A piece from another place that suits the hour and has not been heard for a while, or "".
func _choose_guest() -> String:
	var best := ""
	var most := AGAIN
	for id: String in _pieces:
		var piece: Dictionary = _pieces[id]
		if piece.get("rain", false) or piece.get("walking") == true or not _in(_light, piece.get("light", [])) or resting > 0.5 and not piece.get("calm", false):
			continue
		var worth: float = _time - _heard[id] if _heard.has(id) else 1e5 + _luck.randf()
		if worth > most:
			most = worth
			best = id
	return best


func _go_on() -> void:
	if _piece != "":
		if _time >= minf(_cut, _end):
			_finish()
	elif _time >= maxf(maxf(_shimmer_until, _wait_until), _next_resting if resting > 0.5 else _next):
		var id := _choose()
		_rest(5.0, 5.0)  # If nothing suits, look again soon.
		if id != "":
			_next = INF
			_next_resting = INF
			var keys: Array = _pieces[id].get("keys", [0])
			_later(_read_piece.bind(id, int(_pick(keys)) if keys else 0, _shelves.duplicate()), _begin)


func _finish() -> void:
	var left := _cut < INF
	_rest(_draw(REST_AFTER_LEAVING if left else REST), _draw(REST_AFTER_LEAVING if left else LONG_REST))
	_piece = ""
	_wanted = ""
	_layers.clear()
	_heard_until = _time


func _rest(seconds: float, seconds_resting: float) -> void:
	_next = _time + seconds
	_next_resting = _time + seconds_resting


func _draw(span: Array) -> float:
	return _luck.randf_range(span[0], span[1])


func _pick(from: Array) -> Variant:
	return from[_luck.randi() % from.size()]


# A performance

func _begin(shelf: Dictionary) -> void:
	if _in_scene or _piece != "" or (_wanted != "" and shelf.name != _wanted):
		return
	_shelves.assign(_shelves.filter(func(old: Dictionary) -> bool: return old.name != shelf.name))
	_shelves.push_front(shelf)
	_shelves.resize(mini(_shelves.size(), 2))
	var piece: Dictionary = _pieces[shelf.name]
	if _others or not on or _time < _wait_until or not (_wanted != "" or shelf.name == _guest and _in(_light, piece.get("light", [])) or _may_begin(piece)):  # Things changed while it was fetched.
		if _next == INF:
			_rest(6.0, 6.0)
		return
	_piece = shelf.name
	_last = _piece
	_heard[_piece] = _time
	var sway: float = 0.0 if shelf.lines else piece.get("sway", 0.0)
	_beat = piece.beat * (1.0 + _luck.randf_range(-sway, sway))
	_bar = _beat * piece.bar
	_begun = _time + 0.4
	_cut = INF
	_choose_parts(piece)


## Who plays in which part is settled at the start. The notes are written down as they come near.
func _choose_parts(piece: Dictionary) -> void:
	_layers.clear()
	var at := _begun
	for step: Array in piece.form:
		var id: String = _pick(step) if step else ""
		if not piece.parts.has(id):
			continue
		var part: Dictionary = piece.parts[id]
		for layer: String in part.layers:
			if _luck.randf() < part.get("chance", {}).get(layer, 1.0) and part.layers[layer]:
				_layers.append([at, part.layers[layer], "%s/%s/%s" % [_piece, id, layer]])
		at += part.bars * _bar
	_end = at


## One layer a frame, so that no frame has much to do.
func _write_ahead() -> void:
	if _layers.is_empty() or _layers[0][0] > _time + AHEAD:
		return
	var layer: Array = _layers.pop_front()
	var part_at: float = layer[0]
	var sounds: Dictionary = _shelves[0].sounds
	var key: int = _shelves[0].key
	for note: Array in _take(layer[1], layer[2]):
		var midi := _midi(note, key)
		var sound: Array = sounds[note[1]][midi]
		var written: float = part_at + note[0] * _beat
		if sound.is_empty() or _is_cut(written, part_at) or (note.size() > 4 and _luck.randf() >= note[4]):
			continue
		var at := written if note[1].begins_with("@") else written + _luck.randf_range(-loose, loose)
		_score.append([at, written, part_at, _touch(note[3] * sound[3]), sound, note[1], midi])
	_sort()


## One of the ways a layer was written, but not the one we heard last time.
func _take(takes: Array, id: String) -> Array:
	var last: int = _taken.get(id, -1)
	var i := _luck.randi() % takes.size()
	if i == last and takes.size() > 1:
		i = (i + 1 + _luck.randi() % (takes.size() - 1)) % takes.size()
	_taken[id] = i
	return takes[i]


## No two notes are struck quite alike: up to 1.5 dB louder or softer.
func _touch(loud: float) -> float:
	return loud * db_to_linear(_luck.randf_range(-1.5, 1.5))


func _sort() -> void:
	_score = _score.slice(_at)
	_at = 0
	_score.sort()  # By the first number, which is when.


func _is_cut(written: float, part_at: float) -> bool:
	return maxf(written, part_at) > _cut - 0.001


## We have gone somewhere else: play this bar to its end and let it ring.
func _stop_at_bar() -> void:
	# The first notes of a bar are started a little early. If that has happened, that bar is played too.
	_cut = _begun + maxf(0.0, ceilf((_time + 0.1 - _begun) / _bar)) * _bar
	_score = _score.slice(_at).filter(func(note: Array) -> bool: return not _is_cut(note[1], note[2]))
	_at = 0
	for i in PLAYERS:
		if _players[i].playing:
			_fade_long_line(i)


func _fade_long_line(i: int) -> void:
	if _cut < INF and _ends[i] > _cut + RINGS:
		_fade_out(i, _cut, 2.5)


## Not one more note, and what still rings fades away.
func _hush() -> void:
	_wait_until = _time + 6.0
	if _hushed:
		return
	_hushed = true
	_wanted = ""
	if _piece != "":
		_heard_until = _time
		_piece = ""
		_rest(0.0, 0.0)
	_layers.clear()
	_score.clear()
	_at = 0
	_shimmer_until = -INF
	for i in PLAYERS:
		if _players[i].playing:
			_fade_out(i, _time, 1.5)


## What was still to come of the last shot isn't played. What rings goes on ringing.
func _play_section() -> void:
	_score.clear()
	_at = 0
	_again = INF
	if _others or not on or _shot >= _sections.size():
		return
	var from := _time + 0.05
	var end := from
	for note: Array in _sections[_shot].notes:
		end = maxf(end, from + note[0])
		_add_to_scene(from, note)
	if _sections[_shot].keep:
		_again = end + _every - 1.0
	_sort()


func _hold_on() -> void:
	if _time < _again - REACH:
		return
	for note: Array in _sections[_shot].keep:
		_add_to_scene(_again, note)
	_again += _every
	_sort()


func _add_to_scene(from: float, note: Array) -> void:
	_score.append([from + note[0], -INF, -INF, note[1], note[2], note[3], note[4]])


func _write_shimmer(seconds: float) -> void:
	if _bells.is_empty() or _others or not on or _in_scene:
		return
	var from := maxf(_time + 0.1, _shimmer_until)
	if from >= _time + seconds:  # One is under way that lasts longer.
		return
	_shimmer_until = _time + seconds
	var t := from
	while t < _shimmer_until:
		var part := (t - from) / (_shimmer_until - from)
		var step := mini(_bells.size() - 1, int(part * (_bells.size() - 2)) + _luck.randi() % 3)
		var bell: Array = _bells[step]
		var sound: Array = bell[2]
		_score.append([t, -INF, -INF, _touch(0.3 * sin(PI * (0.1 + 0.85 * part)) * sound[3]), sound, bell[0], bell[1]])
		t += _luck.randf_range(0.35, 1.1)
	_sort()


## C D E G A over an octave and a half, in the first voice that goes high, or else in the highest there is.
func _read_bells() -> Array:
	var voice := ""
	var top := 0
	for id: String in _voices:
		var notes: Array = _voices[id].get("notes", [])
		if not id.begins_with("@") and notes and int(notes.max()) > top:
			voice = id
			top = int(notes.max())
			if top > 84:
				break
	var bells := []
	var files := {}
	for midi in range(top - 17, top + 1):
		if midi % 12 in FIVE:
			var sound := _sound_for(voice, midi, files, _shelves.duplicate())
			if sound:
				bells.append([voice, midi, sound])
	return bells


# Time and players

## A player of silence, which goes round for ever. How far it has got is exactly how much sound has been made.
func _start_clock() -> void:
	var silence := AudioStreamWAV.new()
	var rate := int(AudioServer.get_mix_rate())
	var data := PackedByteArray()
	data.resize(rate * CLOCK)
	silence.data = data
	silence.mix_rate = rate
	silence.loop_mode = AudioStreamWAV.LOOP_FORWARD
	silence.loop_end = data.size()
	_clock = _new_player(&"Master")
	_clock.stream = silence
	_clock.playback_type = AudioServer.PLAYBACK_TYPE_STREAM  # On the web too, where a sample would not tell the time.
	_clock.play()


## While the phone makes no sound at all, for instance during a call, or on a web page nobody has touched yet, time stands still.
## Otherwise the notes of all that while would wait in their players and then sound all at once.
func _tell_time() -> void:
	if not _clock.playing and not _clock.stream_paused:  # We were taken out of the game and put back.
		_clock.play()
		_clock_at = 0.0
	var at := _clock.get_playback_position()
	_time += fposmod(at - _clock_at, CLOCK)
	_clock_at = at


func _new_player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus  # If there is no such bus, Godot uses Master.
	add_child(p)
	return p


## A higher note runs through its lead sooner, so it is started later. That is why notes are not started quite in order.
func _start_due() -> void:
	for i in range(_at, _score.size()):
		var note: Array = _score[i]
		if note[0] > _time + REACH:
			break
		if note[4] and note[0] <= _time + note[4][4]:
			_start(note)
			note[4] = []
	while _at < _score.size() and not _score[_at][4]:
		_at += 1
	if _at > 0 and _at == _score.size():
		_score.clear()
		_at = 0


func _start(note: Array) -> void:
	if not pretend:
		_tell_time()  # More sound may have been made since the frame began.
	if note[0] < _time - LATE:
		return
	var sound: Array = note[4]
	var i := _free_player()
	var p := _players[i]
	p.stream = sound[0]
	p.pitch_scale = sound[1]
	p.volume_linear = note[3]
	var from := _play_at(p, note[0], sound)
	_started[i] = _time
	_louds[i] = note[3]
	_ends[i] = _time + sound[0].get_length() if note[5].begins_with("@") else 0.0
	_fades[i] = INF
	_fade_long_line(i)
	sounded.emit(note[5], note[6], _time + (sound[2] - from) / sound[1], note[3])


## Starts a sound so that its note is heard at this moment. Returns how far into the sound it began.
## If more sound was made just while we were asking, the note would come a block late, so we ask again. Nothing of it has been heard yet.
func _play_at(p: AudioStreamPlayer, at: float, sound: Array) -> float:
	var from := 0.0
	for attempt in 3:
		from = clampf(sound[2] - (at - _time) * sound[1], 0.0, sound[2])
		p.play(from)
		if pretend or _clock.get_playback_position() == _clock_at:
			break
		_tell_time()
	return from


## If all are busy, the note that has rung longest makes room. A line is one long phrase, so it goes last.
func _free_player() -> int:
	var oldest := 0
	var least := INF
	for i in PLAYERS:
		if not _players[i].playing:
			return i
		var age := _started[i] + (1e6 if _ends[i] > _time else 0.0)
		if age < least:
			least = age
			oldest = i
	return oldest


func _fade_out(i: int, from: float, seconds: float) -> void:
	_louds[i] = _players[i].volume_linear  # It may be fading already.
	_fades[i] = from
	_fade_times[i] = seconds


func _fade() -> void:
	for i in PLAYERS:
		if _time >= _fades[i]:
			var left := 1.0 - (_time - _fades[i]) / _fade_times[i]
			_players[i].volume_linear = _louds[i] * maxf(0.0, left)
			if left <= 0.0:
				_players[i].stop()
				_fades[i] = INF
