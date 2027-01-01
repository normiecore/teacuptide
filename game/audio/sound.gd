class_name Sound
extends Node
## Everything there is to hear, asked for by name: play("tap"), effect("clink", 1.2, 0.5), keep("fire", 0.6). A name with
## no file yet is passed over in silence, so a moment can be written before its sound is made.
## Behind it are three parts, each with a volume of its own: small.gd for what hands and crabs do, nature.gd for the place
## and its animals, music.gd for the music.

signal heard(what: String, words: String)  ## An animal calls. For the words that whoever plays without sound may read.

const PARTS := ["Music", "Nature", "Small"]
const WAYS := {"glad": "glad", "proud": "glad", "surprised": "glad", "curious": "ask", "sad": "low", "shy": "low", "tired": "low", "cross": "cross", "wary": "cross"}  ## Mood to way of speaking.
const TOLD := "~ "  ## Begins a line about somebody instead of from them.
static var MUSIC_OF := Places.with("music", {"dunes": "long_sand", "middle": "green_pool", "burrows": "grass_shoulder"})  ## Places that share the pieces of another.
const VOICE_REST := 0.7  ## Seconds from the start of one voice until the next may begin.

var on := true:
	set(value):
		on = value
		AudioServer.set_bus_mute(0, not on)
		_balance()
var music_on := true:
	set(value):
		music_on = value
		_balance()
var loudness := {"Music": 1.0, "Nature": 1.0, "Small": 1.0}  ## Each part as the player likes it, from 0, which is off, to 1. Change it with set_loudness.
var others := false:  ## Something else is playing on the phone, such as the news. Our music waits, and the sea goes on quietly.
	set(value):
		others = value
		small.others = value
		nature.others = value
		music.wait_for_others(value)
var resting := 0.0:  ## 0 up and about, 1 settled down to rest: less music, a closer sea, nothing sudden.
	set(value):
		resting = value
		small.resting = value
		nature.resting = value
		music.resting = value
var rain := 0.0:  ## How much rain there is to hear, 0 to 1.
	set(value):
		rain = value
		nature.rain = value
		music.rain = value
var wind := 0.0:  ## How much wind there is to hear, 0 to 1.
	set(value):
		wind = value
		nature.wind = value
var indoors := false:  ## The sea and the birds are heard through a wall.
	set(value):
		if value != indoors:
			indoors = value
			AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Nature"), 0, value)
			_balance()
var small: SmallSounds
var nature: PlaceSounds
var music: Node


func _init() -> void:
	_make_buses()
	small = SmallSounds.new()
	nature = PlaceSounds.new()
	music = _music()
	_balance()


func _ready() -> void:
	for part: Node in [small, nature, music]:
		add_child(part)
	nature.heard.connect(heard.emit)
	_end_a_little_sooner(music)


## Godot 4.8 throws away the last loudness of a sound two frames after it has changed, and its own sound thread may still be
## reading it if that thread was made to rest meanwhile. Then the whole program ends. So the game waits for the thread once a
## frame, which costs next to nothing. Tests ended that way often, where thousands of frames go by in a second. On a phone
## the thread would have to rest for 33 thousandths of a second, as it may when a call comes in or the phone is very busy.
func _process(_dt: float) -> void:
	AudioServer.lock()
	AudioServer.unlock()


## Music tells the time by a silence that goes round and round. Where a loop ends exactly with its data, Godot reads a
## little past it, and that is a loud click every time round.
func _end_a_little_sooner(part: Node) -> void:
	for p in part.get_children():
		if p is AudioStreamPlayer and p.stream is AudioStreamWAV and p.stream.loop_mode != AudioStreamWAV.LOOP_DISABLED:
			p.stream.loop_end -= 8


## Made once and kept, however often the game is opened again. The limiter only guards against many things at once: nothing
## is lost where there is none, as on the web.
static func _make_buses() -> void:
	for part: String in PARTS:
		if AudioServer.get_bus_index(part) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, part)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var nature_bus := AudioServer.get_bus_index("Nature")
	if AudioServer.get_bus_effect_count(nature_bus) == 0:
		var wall := AudioEffectLowPassFilter.new()
		wall.cutoff_hz = 900.0
		AudioServer.add_bus_effect(nature_bus, wall)
		AudioServer.set_bus_effect_enabled(nature_bus, 0, false)
	if AudioServer.get_bus_effect_count(0) == 0:
		var guard := AudioEffectHardLimiter.new()
		guard.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, guard)


func set_loudness(part: String, value: float) -> void:
	loudness[part] = clampf(value, 0.0, 1.0)
	_balance()


## Whether a part can be heard at all. What can't is told in words where it matters.
func is_heard(part: String) -> bool:
	return on and loudness[part] > 0.0 and (part != "Music" or music_on)


## The buses belong to the whole program, so they are set even where nothing has changed. An ear hears the middle of the way
## as about half as loud.
func _balance() -> void:
	small.on = is_heard("Small")
	nature.on = is_heard("Nature")
	music.on = is_heard("Music")
	for part: String in PARTS:
		var wall := -7.0 if part == "Nature" and indoors else 0.0
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(part), linear_to_db(maxf(0.0001, pow(loudness[part], 1.6))) + wall)


## Chance for sounds alone. The game's own is not even asked for a number to begin with, so everything else goes as it
## would without them. In tests it is the same each time.
static func own_luck(who: String) -> RandomNumberGenerator:
	var luck := RandomNumberGenerator.new()
	if OS.has_environment("TEST_CLOCK") or OS.has_environment("SEED"):
		luck.seed = hash(who + OS.get_environment("SEED"))
	else:
		luck.randomize()
	return luck


static func _music() -> Node:
	return load("res://audio/music.gd").new() if ResourceLoader.exists("res://audio/music.gd") else NoMusic.new()


class NoMusic extends Node:
	var on := true
	var resting := 0.0
	var rain := 0.0

	func play_near(_place: String, _light: String, _walking: bool) -> void:
		pass

	func wait_for_others(_yes: bool) -> void:
		pass

	func playing() -> bool:
		return false

	func shimmer(_seconds: float) -> void:
		pass

	func scene(_id: String, _shot: int) -> void:
		pass

	func can_tune() -> bool:
		return false

	func next_tune() -> void:
		pass

	func stop_tune() -> void:
		pass

	func tune_name() -> String:
		return ""


func has(what: String) -> bool:
	return nature.has_bed(what) or small.has(what)


## Is there music just now? For whoever sways along.
func tune_playing() -> bool:
	return music.playing()


## For what may come often, such as steps: no more often than suits it.
func play(what: String) -> void:
	small.play(what)


## Exactly now, higher or lower, louder or softer.
func effect(what: String, pitch := 1.0, loud := 1.0) -> void:
	small.effect(what, pitch, loud)


## Something that goes on, such as a fire. Ask again every frame while it lasts: it fades by itself soon after the asking stops,
## so it can never be left on.
func keep(what: String, loud := 1.0) -> void:
	if nature.has_bed(what):
		nature.keep(what, loud)
	else:
		small.keep(what, loud)


func can_tune() -> bool:
	return music.can_tune()


## For a gramophone: another piece, now; or none. Its name comes a moment after it is asked for.
func next_tune() -> void:
	music.next_tune()


func stop_tune() -> void:
	music.stop_tune()


func tune_name() -> String:
	return music.tune_name()


## An animal's own voice, close by. Its kind doesn't also call from far off just then.
func creature(id: String, loud := 1.0, pitch := 1.0) -> void:
	nature.hold_back(id)
	small.effect("creature_" + id, pitch, loud)


## An animal answers a touch: with its own voice, or if it has none with what can be heard of it. Only one we know nothing of
## squeaks. Somebody with a name who has just begun to speak needs no other sound.
func answer(id: String, loud := 1.0) -> void:
	if small.time_since_voice() < 0.1:
		return
	if small.has("creature_" + id):
		creature(id, loud)
	else:
		small.effect("answer_" + id if small.has("answer_" + id) else "chirp", 1.0, loud)


## Somebody begins to say `line`: a small murmur of their own, never words. How it sounds follows from the line, and otherwise
## from their mood, one of Face.MOODS. A line that tells what they do is silent, and so is anybody without a voice.
## `loud` is for somebody who is only heard from somewhere else.
func voice(who: String, line: String, mood := "", loud := 1.0) -> void:
	if line.begins_with(TOLD) or not small.has("voice_" + who):
		return
	var way := way_to_say(line, mood)
	if small.time_since_voice() < VOICE_REST:  # Tapping quickly through a talk isn't a chatter.
		return
	small.voice("voice_" + who + ("_" + way if way != "" else ""), loud)


## "ask", "glad", "low", "cross" or "" for a line. A sad question is still sad first.
static func way_to_say(line: String, mood := "") -> String:
	if WAYS.has(mood) and WAYS[mood] in ["low", "cross"]:
		return WAYS[mood]
	var said := line.strip_edges().trim_suffix("\"").trim_suffix("'")
	return "ask" if said.ends_with("?") else "glad" if said.ends_with("!") else WAYS.get(mood, "")


## A shot of a scene that takes the view has begun, or with -1 the scene is over.
func scene(id: String, shot: int) -> void:
	music.scene(id, shot)


## High, scattered notes that climb, for something quietly wonderful.
func shimmer(seconds: float) -> void:
	music.shimmer(seconds)


## `on_ice` is out on an iceberg that has run aground there. The music stays that of the beach, or it would change with a step.
func set_scene(place: String, light: String, walking: bool, on_ice := false) -> void:
	small.place = "iceberg" if on_ice else place
	nature.music = music.playing()
	nature.set_scene(small.place, light, walking)
	music.play_near(MUSIC_OF.get(place, place), light, walking)
	if walking and place == "sea":
		keep("walking", 0.6)
