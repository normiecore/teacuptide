class_name PlaceSounds
extends Node
## The place itself: a bed of steady sea, river, rain or insects, single waves and gusts that come when they like, and now
## and then an animal, far off. Beds never go round: each melts into another part of itself. Files and tables come from
## tools/sound; a name with no file yet is passed over in silence.

signal started(what: String, file: String, pitch: float, db: float)  ## What was asked to play, for tests and listening.
signal heard(what: String, words: String)  ## An animal calls, and there are words for it. Sent with the sound off too.

const TABLES := ["res://audio/nature_water.json", "res://audio/nature_life.json", "res://audio/nature_more.json"]
const FOLDER := "res://audio/nature/"
const MELT := 5.0  ## Seconds in which a bed turns into another part of itself.
const GLIDE := 2.5  ## Seconds in which the place changes around you.
const APART := 6.0  ## The least quiet between the end of one animal and the next,
const QUIET := [6.0, 70.0]  ## and so much more, now short and now long, or a full place would never be still.
const BREATH := 4.0  ## Decibels a bed sinks and rises again, over a minute or so, so that it is never one long hiss.
const LET_GO := 0.5  ## A bed that was asked for by name, and that nobody has asked for this long, goes.
const VOICES := 6  ## Waves, gusts and animals at the same time.
## Under a roof of rock the weather is further away.
const WEATHER_IN := {"sounding_caves": 0.4, "washing_cove": 0.85, "burrows": 0.12}
const BEYOND := 0.35  ## How much of the beach is heard from the back of the crab that rests there.
const OWN_SEA := ["sea_far", "lap", "shore", "ice"]  ## The crab's back has the sea all round already.
const LIVING := ["insects_night", "insects_dusk", "birds_far", "frogs_far", "bees"]  ## What sits out the rain.

var on := true:
	set(value):
		on = value
		if not on:
			_stop()
var others := false
var resting := 0.0
var rain := 0.0
var wind := 0.0
var music := false  ## Our music is playing, so animals mostly listen.
var at_once := OS.has_environment("TEST_CLOCK")  ## In tests files are read at once, so that every run goes the same way.
var luck := RandomNumberGenerator.new()  ## Our own, so that a sound never changes what else chance brings.
var place := ""
var light := ""
var walking := false
var alive := {}  ## Beds that whatever lives here adds to the place, {bed: how loud}.
var also := "":  ## Something here that isn't there from the first day. Animals that belong to it call as well.
	set(value):
		if also != value:
			also = value
			_fit()
var beyond := ""  ## The place that lies just outside this one, or "".
var _beds := {}  ## Name to {line, want, level, speed, now, then, from, left, melt}: two players, the one heard and the one it melts into.
var _asked := {}  ## Beds asked for by name: [how loud, when last].
var _swells := {}  ## Name to {line, want, wait, path}.
var _calls := {}  ## Name to {line, wait, path, quiet}.
var _fitting: Array = []  ## The animals that belong to this place at this hour.
var _places := {}
var _voices: Array = []  ## {player, what, left, gain, level, path}. Nothing in `what` means it is free.
var _bags := {}
var _streams := {}  ## Path to a stream, or null while it is being read. Let go when it has been heard.
var _absent := {}  ## Files that are not there.
var _may_begin := true  ## Finding a place inside a long file takes a moment, so only one bed does it in a frame.
var _time := 0.0
var _look_again := 0.0
var _calm_until := 8.0  ## No animal before this.


func _init() -> void:
	luck = Sound.own_luck("nature")
	for path: String in TABLES:
		if FileAccess.file_exists(path):
			var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if read is Dictionary:
				_take_in(read, path)
	for id: String in Places.ALL:
		_take_in({"places": {id: Places.of(id)}}, TABLES[-1])


func _take_in(table: Dictionary, path: String) -> void:
	for what: String in table.get("beds", {}):
		_beds[what] = {"line": table.beds[what], "table": path, "want": 0.0, "level": 0.0, "speed": 0.0, "now": null, "then": null, "from": 0.0, "left": 0.0, "lasted": 0.0, "melt": -1.0, "breath": 1.0, "phase": luck.randf() * TAU}
	for what: String in table.get("swells", {}):
		_swells[what] = {"line": table.swells[what], "want": 0.0, "wait": 0.0, "path": ""}
	for what: String in table.get("calls", {}):
		_calls[what] = {"line": table.calls[what], "wait": -1.0, "path": "", "quiet": APART}
	for where: String in table.get("places", {}):
		var here: Dictionary = _places.get_or_add(where, {"beds": {}, "swells": {}})
		here.beds.merge(table.places[where].get("beds", {}), true)
		here.swells.merge(table.places[where].get("swells", {}), true)


func _ready() -> void:
	for i in VOICES:
		_voices.append({"player": _player(), "what": "", "left": 0.0, "gain": 0.0, "level": 0.0, "path": ""})


func has_bed(what: String) -> bool:
	return _beds.has(what)


## A bed that belongs to no place, such as the sound under water. Asked for again and again while it lasts.
func keep(what: String, loud: float) -> void:
	var fresh := not _asked.has(what)
	_asked[what] = [loud, _time]
	if fresh:
		_look_about()


## Someone of this kind is right here, so nobody far off calls for a while.
func hold_back(id: String) -> void:
	var what := "boobook" if id == "owl" else id
	if _calls.has(what):
		_calls[what].wait = maxf(_calls[what].wait, 40.0)


func set_scene(new_place: String, new_light: String, new_walking: bool) -> void:
	if place == new_place and light == new_light and walking == new_walking:
		return
	place = new_place
	light = new_light
	walking = new_walking
	_fit()
	_look_about()


func _fit() -> void:
	_fitting = _calls.keys().filter(func(what: String) -> bool:
		var line: Dictionary = _calls[what].line
		return (_suits(line.get("where", []), place) or also != "" and also in line.get("where", [])) and _suits(line.get("light", []), light))


func _process(dt: float) -> void:
	_time += dt
	if place == "":
		return
	_may_begin = true
	_look_again -= dt
	if _look_again <= 0.0:
		_look_about()
	if on:
		for what: String in _beds:
			var bed: Dictionary = _beds[what]
			if bed.want > 0.0 or bed.level > 0.0:
				_step_bed(what, bed, dt)
		for voice: Dictionary in _voices:
			if voice.what != "":
				_step_voice(voice, dt)
	for what: String in _swells:
		var swell: Dictionary = _swells[what]
		if swell.want > 0.0 and not others:
			_step_swell(what, swell, dt)
	var pace := _animals()
	for what: String in _fitting:
		_step_call(what, _calls[what], dt * pace)


## What belongs here now, and how loud. The weather changes slowly, so four times a second is plenty.
func _look_about() -> void:
	_look_again = 0.25
	var here: Dictionary = _places.get(place, _places.get("sea", {"beds": {}, "swells": {}}))
	var beds := _all_beds(here.beds)
	for what: String in _beds:
		var bed: Dictionary = _beds[what]
		var want := _bed_here(what, beds)
		if _asked.has(what):
			if _time - _asked[what][1] > LET_GO:
				_asked.erase(what)
			else:
				want = maxf(want, _asked[what][0])
		want *= 0.45 if others else 1.0
		bed.breath = db_to_linear(-BREATH * (0.25 + 0.3 * sin(_time * TAU / 41.0 + bed.phase) + 0.2 * sin(_time * TAU / 17.3 + bed.phase * 3.0)))
		if not is_equal_approx(want, bed.want):
			bed.want = want
			bed.speed = maxf(0.02, absf(want - bed.level) / GLIDE)
	for what: String in _swells:
		var swell: Dictionary = _swells[what]
		var before: float = swell.want
		swell.want = _swell_here(what, here.swells)
		if before <= 0.0 and swell.want > 0.0:
			swell.path = ""  # New here, so the first should not keep you waiting.
	_let_go()


## Those of the place, what lives there, and a little of what lies outside it.
func _all_beds(own: Dictionary) -> Dictionary:
	if alive.is_empty() and beyond == "":
		return own
	var all := own.duplicate()
	var outside: Dictionary = _places.get(beyond, {}).get("beds", {})
	for what: String in outside:
		if what not in OWN_SEA:
			all[what] = maxf(all.get(what, 0.0), outside[what] * BEYOND)
	for what: String in alive:
		all[what] = maxf(all.get(what, 0.0), alive[what])
	return all


## What was read for a place we have left before it was its turn. One that is still being read is let go when it is there.
func _let_go() -> void:
	var needed := {}
	for what: String in _beds:
		if _beds[what].want > 0.0 or _beds[what].level > 0.0:
			needed[FOLDER + _beds[what].line.file] = true
	for what: String in _swells:
		if _swells[what].want > 0.0:
			needed[_swells[what].path] = true
	for what: String in _fitting:
		needed[_calls[what].path] = true
	for voice: Dictionary in _voices:
		if voice.what != "":
			needed[voice.path] = true
	for path: String in _streams.keys():
		if not needed.has(path) and _stream(path) != null:
			_streams.erase(path)


## An empty list is no wish at all.
static func _suits(wished: Array, here: String) -> bool:
	return wished.is_empty() or here in wished


func _bed_here(what: String, beds: Dictionary) -> float:
	var line: Dictionary = _beds[what].line
	if not _suits(line.get("light", []), light):
		return 0.0
	match what:
		"rain":
			return smoothstep(0.0, 0.45, rain) * (1.0 - 0.6 * smoothstep(0.5, 1.0, rain)) * _weather_here()
		"rain_full":
			return smoothstep(0.45, 1.0, rain) * _weather_here()
		"wind":
			return smoothstep(0.0, 1.0, wind) * _weather_here()
	var want: float = beds.get(what, 0.0)
	if what in LIVING:
		return want * (1.0 - 0.9 * smoothstep(0.2, 0.8, rain))  # Insects, frogs and birds sit out the rain.
	return want * (1.0 + 0.12 * clampf(resting, 0.0, 1.0))  # A little closer when there is time to listen.


func _swell_here(what: String, swells: Dictionary) -> float:
	var usual: float = swells.get(what, 0.0)
	match what:
		"drops":
			return 0.7 * rain * _weather_here() if rain > 0.1 else 0.0
		"gust":
			return maxf(usual, wind * _weather_here() if wind > 0.15 and not swells.has("gust_grass") else 0.0)
		"gust_grass", "gust_sand":
			return minf(1.0, usual * (1.0 + 0.4 * wind))
		"thunder":
			return 0.5 + rain * 0.4 if rain > 0.75 else 0.0
	return usual * (1.0 - 0.2 * clampf(resting, 0.0, 1.0))


func _weather_here() -> float:
	return WEATHER_IN.get(place, 1.0)


# --- Beds -----------------------------------------------------------------------------------------------------


func _step_bed(what: String, bed: Dictionary, dt: float) -> void:
	bed.level = move_toward(bed.level, bed.want, bed.speed * dt)
	if bed.level <= 0.0:
		_end_bed(bed)
		return
	if bed.now == null:
		var stream := _stream(FOLDER + bed.line.file) if _may_begin else null
		if stream == null:
			bed.level = 0.001  # It swells up from nothing once it is there.
			return
		for side: String in ["now", "then"]:
			bed[side] = _player()
			bed[side].stream = stream
		_play_part(what, bed, bed.now, -99.0)
	var gain: float = bed.level * bed.breath * db_to_linear(bed.line.get("db", 0.0))
	bed.left -= dt
	if bed.melt < 0.0 and _may_begin and (bed.left <= 0.0 or not bed.now.playing):
		bed.melt = 0.0
		_play_part(what, bed, bed.then, bed.from)
	if bed.melt >= 0.0:
		bed.melt += dt / _melt(bed.now.stream)
		if bed.melt < 1.0:
			bed.now.volume_linear = gain * cos(bed.melt * PI * 0.5)
			bed.then.volume_linear = gain * sin(bed.melt * PI * 0.5)
			return
		bed.now.stop()
		var other: AudioStreamPlayer = bed.now
		bed.now = bed.then
		bed.then = other
		bed.melt = -1.0
	if absf(bed.now.volume_linear - gain) > 0.0001:  # Each change costs the phone a little, even one to the same.
		bed.now.volume_linear = gain


## Starts somewhere in the file, but not near where this bed is just now or where it last began.
func _play_part(what: String, bed: Dictionary, player: AudioStreamPlayer, last: float) -> void:
	var length := player.stream.get_length()
	var melt := _melt(player.stream)
	var here: float = last + bed.lasted
	var best := 0.0
	var furthest := -1.0
	for i in 5:
		var from := luck.randf() * maxf(0.0, length - melt * 2.0 - 8.0)
		var away := minf(absf(from - last), absf(from - here))
		if away > furthest:
			furthest = away
			best = from
		if away > 7.0:
			break
	var room := length - best - melt - 0.4  # So much can be heard before the next part has to begin.
	bed.from = best
	bed.lasted = room * luck.randf_range(0.7, 1.0)
	bed.left = bed.lasted
	player.volume_linear = 0.0
	player.play(best)
	_may_begin = false
	started.emit(what, "%s from %.1f s" % [bed.line.file, best], 1.0, bed.line.get("db", 0.0))


static func _melt(stream: AudioStream) -> float:
	return minf(MELT, stream.get_length() * 0.2)


func _end_bed(bed: Dictionary) -> void:
	bed.level = 0.0
	bed.melt = -1.0
	_streams.erase(FOLDER + bed.line.file)
	for side: String in ["now", "then"]:
		if bed[side]:
			bed[side].queue_free()
			bed[side] = null


# --- Waves, gusts and animals ---------------------------------------------------------------------------------


func _step_swell(what: String, swell: Dictionary, dt: float) -> void:
	swell.wait -= dt
	if swell.path == "":
		swell.path = _next_path(what, swell.line)
		swell.wait = _between(swell.line) * luck.randf_range(0.1, 0.5)
	if swell.wait < 3.0 and on:
		_stream(swell.path)
	if swell.wait > 0.0:
		return
	_begin(what, swell, swell.want, luck.randf_range(-3.0, 1.0), luck.randf_range(0.93, 1.07))
	swell.wait = _between(swell.line) * (1.0 + 0.25 * clampf(resting, 0.0, 1.0))
	swell.path = _next_path(what, swell.line)


## How readily animals call: 1 on an ordinary quiet day.
func _animals() -> float:
	if others:
		return 0.08
	var pace := 1.0 - 0.95 * smoothstep(0.3, 0.8, rain)
	if music:
		pace *= 0.7
	if resting > 0.5:
		pace *= 0.5
	return pace


func _step_call(what: String, call: Dictionary, dt: float) -> void:
	if call.path == "":
		call.path = _next_path(what, call.line)
		call.wait = _between(call.line) * luck.randf_range(0.3, 1.0)
	call.wait -= dt
	if call.wait < 1.0 and on:
		_stream(call.path)
	if call.wait > 0.0:
		return
	if _time < _calm_until:
		call.wait = _calm_until - _time + luck.randf_range(0.0, 20.0)  # Somebody else has only just been. Two in a row are company, three are a zoo.
		return
	_begin(what, call, 1.0, luck.randf_range(-4.0, 0.0) - (4.0 if resting > 0.5 else 0.0), luck.randf_range(1.0 - call.line.get("spread", 0.02), 1.0 + call.line.get("spread", 0.02)))
	call.quiet = APART + luck.randf_range(QUIET[0], QUIET[1]) / maxf(0.25, _animals())
	_calm_until = _time + 5.0 + call.quiet  # Its length counts too, as soon as it is known.
	call.wait = _between(call.line)
	call.path = _next_path(what, call.line)
	if call.line.get("say", "") != "":
		heard.emit(what, call.line.say)


func _begin(what: String, it: Dictionary, level: float, db: float, pitch: float) -> void:
	db += it.line.get("db", 0.0)
	started.emit(what, it.path.get_file().get_basename(), pitch, db + linear_to_db(level))
	if not on:
		return
	for voice: Dictionary in _voices:
		if voice.what == "":
			voice.merge({"what": what, "left": -1.0, "gain": level * db_to_linear(db), "level": 1.0, "path": it.path}, true)
			voice.player.pitch_scale = pitch
			return


## Rings out, unless the place it belongs to is left behind.
func _step_voice(voice: Dictionary, dt: float) -> void:
	var player: AudioStreamPlayer = voice.player
	if voice.left < 0.0:
		player.stream = _stream(voice.path)
		if player.stream == null:
			if _absent.has(voice.path):
				voice.what = ""
			return
		voice.left = player.stream.get_length() / player.pitch_scale + 0.1
		player.volume_linear = voice.gain
		player.play()
		if _calls.has(voice.what):
			_calm_until = maxf(_calm_until, _time + voice.left + _calls[voice.what].quiet)
	voice.left -= dt
	var gone: bool = _swells.has(voice.what) and (_swells[voice.what].want <= 0.0 or others)
	if gone:
		voice.level -= dt / GLIDE
		player.volume_linear = voice.gain * maxf(0.0, voice.level)
	if voice.left <= 0.0 or voice.level <= 0.0:
		player.stop()
		player.stream = null
		voice.what = ""
		_streams.erase(voice.path)


func _between(line: Dictionary) -> float:
	var every: Array = line.get("every", [60.0, 200.0])
	return luck.randf_range(every[0], every[1])


func _next_path(what: String, line: Dictionary) -> String:
	return "%s%s_%d.ogg" % [FOLDER, what, SmallSounds.next_take(_bags, what, int(line.get("files", 1)), luck) + 1]


## Read beside the game, so that it never has to wait for a long file. Nothing until it is there. One that is not finished
## when it is let go is simply asked for again.
func _stream(path: String) -> AudioStream:
	if _streams.has(path):
		if _streams[path] == null and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			_streams[path] = ResourceLoader.load_threaded_get(path)
		return _streams[path]
	if not _absent.has(path) and ResourceLoader.exists(path):
		if at_once:
			_streams[path] = load(path)
			return _streams[path]
		_streams[path] = null
		ResourceLoader.load_threaded_request(path)
	else:
		_absent[path] = true
	return null


func _player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Nature"
	p.volume_linear = 0.0
	add_child(p)
	return p


## The waiting goes on meanwhile, so that what would have been heard can be told in words.
func _stop() -> void:
	for what: String in _beds:
		_end_bed(_beds[what])
	for voice: Dictionary in _voices:
		voice.player.stop()
		voice.what = ""
