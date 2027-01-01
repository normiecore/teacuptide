extends SceneTree
## The game's sound: every name it asks for is there, nothing repeats or crowds, places come and go, and off is off.
## Sound plays at its own speed while a test runs ahead, so this looks at what was asked to play and how loud, never at
## whether something has finished.
##   godot --headless --path game -s res://tests/sound_test.gd

## Names the game asks for whose sounds are still to be made. Take a name off this list when its file arrives.
const WAITING := []
const STEP := 1.0 / 60.0

var failures: Array[String] = []
var sound: Sound
var played: Array = []  ## [when, what, file, pitch, dB]
var said: Array = []
var now := 0.0


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	sound = Sound.new()
	root.add_child(sound)
	for part: Node in [sound.small, sound.nature]:
		part.set_process(false)  # The test says how time goes by.
		part.connect("started", func(what: String, file: String, pitch: float, db: float) -> void: played.append([now, what, file, pitch, db]))
	sound.heard.connect(func(what: String, words: String) -> void: said.append([now, what, words]))
	var began := Time.get_ticks_msec()
	for part: Callable in [names, asked_once, tables, silence_for_strangers, takes, ground, feet, busy, fast_tapping, voices, lasting, places, own_sounds, living, melting, weather, off_and_on, volumes, crowd, others, animals, cost]:
		await part.call()
		print("%s: %d ms" % [part.get_method(), Time.get_ticks_msec() - began])
		began = Time.get_ticks_msec()
	for f in failures:
		printerr("FAILED: " + f)
	print("Sound test passed" if failures.is_empty() else "Sound test failed")
	sound.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)


func check(ok: bool, what: String) -> void:
	if not ok and what not in failures:
		failures.append(what)


## Lets this many seconds go by for small sounds and nature. `each` is done before every frame.
func pass_time(seconds: float, step := STEP, each := Callable()) -> void:
	var until := now + seconds
	if step >= 0.5 and not sound.on:  # Hours of it, with nothing to hear.
		while now < until:
			sound.nature._process(step)
			now += step
	while now < until:
		if each.is_valid():
			each.call()
		sound.small._process(step)
		sound.nature._process(step)
		now += step


func heard_of(what: String) -> Array:
	return played.filter(func(p: Array) -> bool: return p[1] == what)


func bed_level(what: String) -> float:
	var bed: Dictionary = sound.nature._beds.get(what, {})
	return bed.level if not bed.is_empty() else -1.0


# --- Names and files ------------------------------------------------------------------------------------------


func scripts(folder: String) -> Array:
	var out := []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			out.append(folder.path_join(file))
	for under in DirAccess.get_directories_at(folder):
		if under not in ["tests", "tools"] and not under.begins_with("."):
			out += scripts(folder.path_join(under))
	return out


func names() -> void:
	var asking := RegEx.create_from_string("sound\\.(play|effect|keep)\\(([^,)]*)")
	var word := RegEx.create_from_string("(?<!== )\"([a-z_]+)\"")
	var asked := {}
	for path: String in scripts("res://"):
		for call in asking.search_all(FileAccess.get_file_as_string(path)):
			for name in word.search_all(call.get_string(2)):
				asked[name.get_string(1)] = path
	for job: Dictionary in StoryJobs.all():  # And what is done by hand in the story.
		if job.has("sound"):
			asked[job.sound] = "the story's " + job.id
	check(asked.size() > 15, "the names the game asks for are found (%d)" % asked.size())
	for what: String in asked:
		if what in WAITING:
			check(not sound.has(what), "%s has its sound now, so it can leave the list of those waiting" % what)
		else:
			check(sound.has(what), "%s asks for \"%s\", and there is no such sound" % [asked[what], what])


## What goes on, such as a fire, is only heard through keep(). Asked for once it says nothing, and nobody is told. Pastimes
## ask with a sound() of their own.
func asked_once() -> void:
	var asking := RegEx.create_from_string("(?:sound\\.(?:play|effect)|(?<![\\w.] )(?<![\\w.])sound)\\(([^\\n]*?)(?:, |\\)\\n|\\)$)")
	var word := RegEx.create_from_string("(?<!== )\"([a-z_]+)\"")
	var found := 0
	for path: String in scripts("res://play"):
		for call in asking.search_all(FileAccess.get_file_as_string(path)):
			for name in word.search_all(call.get_string(1)):
				var what := name.get_string(1)
				found += 1
				check(not sound.small._table.get(what, {}).get("loop", false), "%s asks once for \"%s\", which only keep() can play" % [path, what])
				check(sound.has(what) or "has(\"%s\")" % what in call.get_string(1), "%s asks for \"%s\", and there is no such sound" % [path, what])
	check(found > 100, "the sounds asked for once are found (%d)" % found)


## What the tables promise is there.
func tables() -> void:
	for what: String in sound.small._table:
		var line: Dictionary = sound.small._table[what]
		check(line.get("at", {}).values().all(func(other: String) -> bool: return sound.has(other)), "%s changes into sounds that are there" % what)
		if line.get("as", "") != "":
			check(sound.has(line.as), "%s is another name for %s, which is there" % [what, line.as])
		elif line.has("path"):
			for i in int(line.files):
				check(ResourceLoader.exists("%s_%d.ogg" % [line.path, i + 1]), "%s has its take %d" % [what, i + 1])
		elif line.get("loop", false):
			check(ResourceLoader.exists(SmallSounds.FOLDER + what + ".ogg"), "%s.ogg is there" % what)
		else:
			for i in int(line.get("files", 0)):
				check(ResourceLoader.exists("%s%s_%d.wav" % [SmallSounds.FOLDER, what, i + 1]), "%s_%d.wav is there" % [what, i + 1])
	var nature := sound.nature
	for what: String in nature._beds:
		var path: String = PlaceSounds.FOLDER + nature._beds[what].line.file
		check(ResourceLoader.exists(path) and load(path).get_length() > 20.0, "%s is there, and long enough to melt into itself" % path)
	for kind: Dictionary in [nature._swells, nature._calls]:
		for what: String in kind:
			for i in int(kind[what].line.files):
				var path := "%s%s_%d.ogg" % [PlaceSounds.FOLDER, what, i + 1]
				check(ResourceLoader.exists(path) and load(path) != null, "%s is there" % path)
	for place: String in nature._places:
		for what: String in nature._places[place].beds:
			check(nature._beds.has(what), "%s asks for the bed %s" % [place, what])
		for what: String in nature._places[place].swells:
			check(nature._swells.has(what), "%s asks for the swell %s" % [place, what])
	for what: String in nature._calls:
		check(nature._calls[what].line.get("say", "") != "", "there are words for the %s" % what)


func silence_for_strangers() -> void:
	played.clear()
	sound.play("no_such_thing")
	sound.effect("no_such_thing", 1.2, 0.5)
	sound.keep("no_such_thing")
	pass_time(0.2)
	check(played.is_empty() and not sound.has("no_such_thing"), "a name without a sound is passed over")


# --- Small sounds ---------------------------------------------------------------------------------------------


func takes() -> void:
	var small := sound.small
	for what: String in small._table:
		var line: Dictionary = small._table[what]
		var count := int(line.get("files", 0))
		if count < 2 or line.get("as", "") != "" or not line.get("at", {}).is_empty():
			continue
		played.clear()
		for i in count * 6:
			sound.effect(what)
			pass_time(1.0, 0.5)
		var files := played.map(func(p: Array) -> String: return p[2])
		check(files.size() == count * 6, "%s plays each time it is asked for" % what)
		for i in range(1, files.size()):
			check(files[i] != files[i - 1], "%s never plays the same take twice in a row" % what)
		for i in range(0, files.size(), count):
			var turn := {}
			for file: String in files.slice(i, i + count):
				turn[file] = true
			check(turn.size() == count, "every take of %s has its turn" % what)
		await process_frame  # Godot clears away what has been played once a frame, and slowly if there is a lot.


func ground() -> void:
	var line: Dictionary = sound.small._table.get("step", {})
	for place: String in line.get("at", {}):
		played.clear()
		sound.set_scene(place, "day", false)
		sound.effect("step")
		check(played.size() == 1 and played[0][2].begins_with(line.at[place]), "a step at %s is a %s" % [place, line.at[place]])
		pass_time(1.0, 0.1)


## Whoever walks is heard on what they walk on, one foot after the other, and the step that answered the touch isn't doubled.
func feet() -> void:
	sound.set_scene("sounding_caves", "day", false)
	sound.small.ground = "step_wood"
	pass_time(5.0, 0.1)
	played.clear()
	sound.play("step")
	sound.small.foot(0.8)
	check(played.size() == 1 and played[0][2].begins_with("step_wood"), "boards in a cave sound like boards, once")
	for i in 10:
		pass_time(0.21, 0.05)
		sound.small.foot(0.8 if i % 2 else 0.6)
	check(heard_of("step").size() == 11, "every foot is heard (%d)" % heard_of("step").size())
	sound.small.ground = ""
	# Every tile of every place has a sound under it, and they are the ones that belong there.
	var under := {}
	for place: String in Shore.LAYOUTS:
		for x in Shore.SIZE:
			for y in Shore.SIZE:
				var what := Surroundings.ashore(place, Vector2i(x, y) + Shore.ORIGIN.get(place, Vector2i.ZERO), false)
				check(sound.has(what), "%s has %s under foot, which is a sound" % [place, what])
				under.get_or_add(place, {})[what] = true
	for each: Array in [["long_sand", "step_sand"], ["long_sand", "step_wet"], ["river_mouth", "step_wood"], ["washing_cove", "step_wood"], ["dunes", "step_sand"], ["middle", "step_grass"], ["burrows", "step_earth"], ["sounding_caves", "step_stone"]]:
		check(under[each[0]].has(each[1]), "%s has %s somewhere" % each)
	check(not under.burrows.has("step_sand") and not under.dunes.has("step_wet"), "and none that doesn't belong")
	for what: String in Surroundings.LAID.values() + Surroundings.OF.values():
		check(sound.has(what), "%s is a sound" % what)
	pass_time(5.0, 0.1)


func busy() -> void:
	var before := sound.small.get_child_count()
	played.clear()
	for i in 300:
		sound.effect(["tap", "whale", "grow", "place", "make"][i % 5], 1.0 + 0.001 * i)
		pass_time(0.02, 0.02)
		if i % 20 == 0:
			await process_frame
	played = played.filter(func(p: Array) -> bool: return sound.small._table.has(p[1]))
	check(played.size() == 300, "even when everything is busy, a new sound is heard (%d of 300)" % played.size())
	check(sound.small.get_child_count() == before, "and there are never more players (%d, then %d)" % [before, sound.small.get_child_count()])
	# The one nearest its end makes room, so a long sound is not cut off by many short ones.
	pass_time(20.0, 0.5)
	sound.effect("whale")
	var whale: float = sound.small._ends[0]
	for player in sound.small._ends.size():
		whale = maxf(whale, sound.small._ends[player])
	for i in 60:
		sound.effect("tap", 1.0 + 0.001 * i)
		pass_time(0.005, 0.005)
	check(whale in sound.small._ends, "many taps do not cut the whale short")
	pass_time(20.0, 0.5)


## Everybody who says anything has a voice, it follows what is said, and it stays small.
func voices() -> void:
	var folk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/folk.json")).people
	var named: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/neighbours.json")).neighbours
	var talk := folk.keys() + ["nipper"]
	for who: String in named:
		if not named[who].get("chapters", []).is_empty():
			talk.append(who)
	for who: String in talk:
		for way: String in ["", "_ask", "_glad", "_low", "_cross"]:
			var what := "voice_" + who + way
			check(sound.has(what), "%s has a voice (%s)" % [who, what])
			for take: AudioStream in sound.small._takes(what):
				check(take.get_length() < 1.8, "%s is short (%.2f s)" % [what, take.get_length()])
	for each: Array in [["Hello.", "", ""], ["Is it?", "", "ask"], ["It is!", "", "glad"], ["Is it?", "sad", "low"], ["It is!", "cross", "cross"], ["Hello.", "proud", "glad"], ["\"Two what?\"", "", "ask"]]:
		check(Sound.way_to_say(each[0], each[1]) == each[2], "%s, %s is said like \"%s\"" % each)
	pass_time(20.0, 0.5)
	played.clear()
	sound.voice("olive", "~ She counts a towel.")
	sound.voice("nobody", "Hello.")
	check(played.is_empty(), "what they do has no voice, and nobody has none")
	for i in 40:
		sound.voice("olive", "Hello.")
		pass_time(0.1, 0.05)
	var spoken := played.filter(func(p: Array) -> bool: return p[1].begins_with("voice_")).size()  # The sea goes on meanwhile.
	check(spoken in [5, 6], "touching quickly through a talk is no chatter (%d in 4 s)" % spoken)
	check(played[-1][4] < played[0][4] - 3.0, "and a long talk grows softer (%.1f, then %.1f dB)" % [played[0][4], played[-1][4]])
	sound.on = false
	pass_time(20.0, 0.5)
	played.clear()
	sound.voice("olive", "Hello.")
	check(played.is_empty(), "with the sound off nobody is heard")
	sound.on = true
	pass_time(1.0)


func fast_tapping() -> void:
	played.clear()
	for i in 12:
		sound.effect("tap")
		pass_time(0.15, 0.05)
	check(played[11][4] < played[0][4] - 3.0 and played[11][4] > played[0][4] - 5.1, "fast tapping grows softer (%.1f, then %.1f dB)" % [played[0][4], played[11][4]])
	pass_time(3.0, 0.1)
	sound.effect("tap")
	check(is_equal_approx(played[-1][4], played[0][4]), "and after three seconds it is itself again")
	played.clear()
	for i in 12:
		sound.effect("note", pow(2.0, [0, 4, 7, 9][i % 4] / 12.0), 0.5)
		pass_time(0.3, 0.05)
	check(is_equal_approx(played[11][4], played[0][4]), "but a melody keeps its loudness")
	played.clear()
	for i in 30:
		sound.play("tap")
		pass_time(STEP)
	check(played.size() <= 7, "play() is held to the table's gap (%d taps in half a second)" % played.size())


func lasting() -> void:
	var what := ""
	for name: String in sound.small._table:
		if sound.small._table[name].get("loop", false):
			what = name
	if what == "":
		what = "walking"
	sound.set_scene("green_pool", "day", false)
	pass_time(3.0, 0.05, func() -> void: sound.keep(what, 0.6))
	var it: Dictionary = sound.small._lasting.get(what, {})
	check(not it.is_empty() and is_equal_approx(it.level, 1.0) and it.player.playing, "%s goes on while it is asked for" % what)
	if it.is_empty():
		return
	pass_time(0.4)
	check(it.level == 1.0, "a moment without asking does not matter")
	pass_time(1.0)
	check(it.level == 0.0 and not it.player.playing, "and soon after the asking stops it has faded by itself")


# --- The place ------------------------------------------------------------------------------------------------


func places() -> void:
	var nature := sound.nature
	for place: String in nature._places:
		sound.set_scene(place, "day", false)
		pass_time(4.0, 0.05)
		for what: String in nature._beds:
			var here: float = nature._places[place].beds.get(what, 0.0)
			var fits: bool = PlaceSounds._suits(nature._beds[what].line.get("light", []), "day")
			check(is_equal_approx(bed_level(what), here if fits else 0.0), "%s in %s (%.2f)" % [what, place, bed_level(what)])
			check((nature._beds[what].now != null) == (bed_level(what) > 0.0), "%s has players only while it is heard" % what)
		await process_frame
	sound.set_scene("green_pool", "night", false)
	pass_time(4.0, 0.05)
	var day: Array = nature._beds.keys().filter(func(what: String) -> bool: return nature._beds[what].line.get("light", []) == ["dawn", "day"])
	check(day.all(func(what: String) -> bool: return bed_level(what) == 0.0), "what belongs to the day is gone at night")
	var ever := nature._beds.keys().filter(func(what: String) -> bool: return bed_level(what) > 0.0)
	check(ever.size() >= 1, "and the night has a sound")
	# Nothing jumps: from one place to another every bed glides.
	sound.set_scene("long_sand", "day", false)
	var before := {}
	for i in 200:
		for what: String in nature._beds:
			before[what] = bed_level(what)
		pass_time(STEP * 0.5)
		for what: String in nature._beds:
			check(absf(bed_level(what) - before[what]) < 0.03, "%s glides" % what)
	# A bed with no place of its own.
	if sound.nature.has_bed("under"):
		pass_time(4.0, 0.05, func() -> void: sound.keep("under", 0.7))
		check(is_equal_approx(bed_level("under"), 0.7), "a bed can be asked for by name")
		pass_time(4.0, 0.05)
		check(bed_level("under") == 0.0, "and goes when nobody asks")


## No two places on the island sound the same, and each has something nobody else has, or a mixture of its own.
func own_sounds() -> void:
	var nature := sound.nature
	var known := {}
	for place: String in Shore.LAYOUTS.keys() + ["sea", "iceberg"]:
		if Shore.BESIDE.has(place) or place in Shore.UP.values():  # The rest of a long beach, and it sounds like that beach.
			continue
		check(nature._places.has(place), "%s has a sound of its own" % place)
		var here := "%s" % nature._places.get(place, {})
		check(not known.has(here), "%s doesn't sound like %s" % [place, known.get(here, "")])
		known[here] = place
	for place: String in ["dunes", "middle", "burrows"]:
		check(sound.music._pieces.values().any(func(p: Dictionary) -> bool: return Sound.MUSIC_OF[place] in p.where), "%s has music" % place)


## A home gains sounds with what lives there, and the beach it rests at is heard a little.
func living() -> void:
	var nature := sound.nature
	sound.set_scene("sea", "day", false)
	pass_time(5.0, 0.05)
	check(bed_level("leaves") == 0.0 and bed_level("bees") == 0.0, "a bare home has the sea and nothing else")
	var sea := bed_level("sea_far")
	nature.alive = {"leaves": 0.4, "bees": 0.5, "frogs_far": 0.5}
	nature.beyond = "river_mouth"
	pass_time(5.0, 0.05)
	check(is_equal_approx(bed_level("leaves"), 0.4) and is_equal_approx(bed_level("bees"), 0.5) and bed_level("frogs_far") == 0.0, "then trees and bees are heard, and the frogs wait for dusk")
	check(bed_level("river") > 0.2 and bed_level("river") < 0.4 and bed_level("shore") == 0.0 and is_equal_approx(bed_level("sea_far"), sea), "and the river, a little, but no second sea")
	sound.rain = 1.0
	pass_time(5.0, 0.05)
	check(bed_level("bees") < 0.1 and bed_level("leaves") > 0.3, "bees sit out the rain")
	sound.rain = 0.0
	nature.alive = {}
	nature.beyond = ""
	pass_time(5.0, 0.05)
	check(bed_level("leaves") == 0.0 and bed_level("river") == 0.0, "and all of it goes again")


## For ten minutes in one place, what is heard of a bed is always as loud as it should be, and it is never the same twice.
func melting() -> void:
	sound.set_scene("green_pool", "day", false)
	pass_time(4.0, 0.05)
	var what := "pool"
	if not sound.nature.has_bed(what):
		return
	var bed: Dictionary = sound.nature._beds[what]
	played.clear()
	var most := 0
	for i in 6000:
		if i % 100 == 0:
			await process_frame
		pass_time(0.1, 0.1)
		var a: float = bed.now.volume_linear
		var b: float = bed.then.volume_linear if bed.melt >= 0.0 else 0.0
		check(absf(sqrt(a * a + b * b) - bed.level * bed.breath * db_to_linear(bed.line.db)) < 0.01, "%s keeps its loudness while it melts" % what)
		most = maxi(most, sound.nature.get_children().filter(func(p: Node) -> bool: return not p.is_queued_for_deletion()).size())
	var parts := heard_of(what)
	check(parts.size() >= 8, "a bed melts into other parts of itself (%d in ten minutes)" % parts.size())
	for i in range(1, parts.size()):
		check(parts[i][2] != parts[i - 1][2], "never the same part again")
	check(most <= PlaceSounds.VOICES + 2 * sound.nature._beds.size(), "and players do not pile up (%d)" % most)


func weather() -> void:
	sound.set_scene("long_sand", "day", false)
	pass_time(4.0, 0.05)
	var dry := bed_level("shore")
	for step: Array in [[0.3, "rain", "rain_full"], [1.0, "rain_full", "rain"]]:
		sound.rain = step[0]
		pass_time(6.0, 0.05)
		check(bed_level(step[1]) > bed_level(step[2]), "at rain %.1f, %s is heard more than %s" % step)
	check(is_equal_approx(bed_level("shore"), dry), "the sea goes on in the rain")
	played.clear()
	pass_time(120.0, 0.1)
	check(not heard_of("drops").is_empty(), "and it drips")
	sound.rain = 0.0
	sound.wind = 0.8
	pass_time(6.0, 0.05)
	check(bed_level("rain") == 0.0 and bed_level("rain_full") == 0.0 and bed_level("wind") > 0.5, "then the rain is over and there is wind")
	sound.wind = 0.0
	pass_time(6.0, 0.05)
	check(bed_level("wind") == 0.0, "and then not")


func off_and_on() -> void:
	sound.set_scene("long_sand", "day", false)
	pass_time(30.0, 0.05)
	sound.effect("whale")
	sound.on = false
	pass_time(1.0)
	var quiet := func(p: Node) -> bool: return not p is AudioStreamPlayer or not p.playing
	check(sound.small.get_children().all(quiet) and sound.nature.get_children().filter(func(p: Node) -> bool: return not p.is_queued_for_deletion()).all(quiet), "with sound off nothing goes on playing")
	check(AudioServer.is_bus_mute(0), "and everything is mute")
	played.clear()
	sound.play("tap")
	sound.effect("grow")
	sound.keep("walking")
	pass_time(1.0)
	check(played.filter(func(p: Array) -> bool: return not sound.nature._swells.has(p[1]) and not sound.nature._calls.has(p[1])).is_empty(), "nothing new begins")
	said.clear()
	for i in 18:
		pass_time(100.0, 0.1)
		await process_frame
	check(said.size() >= 3 and said.all(func(s: Array) -> bool: return s[2] != ""), "but animals can still be read about (%d in half an hour)" % said.size())
	sound.on = true
	pass_time(4.0, 0.05)
	check(bed_level("shore") > 0.0 and sound.nature._beds.shore.now.playing and not AudioServer.is_bus_mute(0), "on again, the place comes back")
	sound.music_on = false
	check(not sound.music.on, "the music has a switch of its own")
	sound.on = false
	sound.on = true
	check(not sound.music.on, "which stays as it was")
	sound.music_on = true
	check(sound.music.on, "and brings it back")


## Each part has a loudness of its own, and one that is all the way down is as good as off.
func volumes() -> void:
	var bus := func(part: String) -> float: return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(part))
	sound.set_loudness("Nature", 0.5)
	check(bus.call("Nature") < -7.0 and bus.call("Nature") > -13.0, "half way is about half as loud (%.1f dB)" % bus.call("Nature"))
	check(is_zero_approx(bus.call("Music")) and is_zero_approx(bus.call("Small")), "and nothing else changes")
	sound.indoors = true
	check(bus.call("Nature") < -14.0, "the wall comes on top of it")
	sound.indoors = false
	check(bus.call("Nature") > -13.0, "and goes again")
	sound.set_loudness("Nature", 0.0)
	check(not sound.nature.on and sound.small.on and sound.music.on and not sound.is_heard("Nature"), "at nothing that part is off, and only that")
	sound.on = false
	sound.set_loudness("Nature", 1.0)
	check(not sound.nature.on and AudioServer.is_bus_mute(0), "moving one leaves all sound off")
	sound.on = true
	check(sound.nature.on and is_zero_approx(bus.call("Nature")), "and it is heard again")


## A whole shelf at once isn't as loud as each thing on it added up.
func crowd() -> void:
	pass_time(4.0)
	played.clear()
	for what: String in ["knock", "cup", "bowl", "jar", "lid", "cloth", "basket", "place"]:
		sound.effect(what)
	var db: Array = played.map(func(p: Array) -> float: return p[4])
	check(db.size() == 8 and db.slice(0, 3).all(func(d: float) -> bool: return d > -0.1), "the first few are as loud as ever")
	check(db[4] < -3.9 and db[7] > -6.1 and db[7] < -5.9, "and those on top of them softer, but never lost (%.1f dB)" % db[-1])
	pass_time(1.0)
	sound.effect("clink")
	check(played[-1][4] > -0.1, "a moment later all is as before")


func others() -> void:
	sound.set_scene("long_sand", "day", false)
	pass_time(4.0, 0.05)
	var alone := bed_level("shore")
	sound.others = true
	pass_time(4.0, 0.05)
	var db := linear_to_db(bed_level("shore") / alone)
	check(db < -5.5 and db > -8.5, "beside somebody else's voice the sea is quieter (%.1f dB)" % db)
	played.clear()
	for i in 36:  # An hour. In twenty minutes there are two or three, and by chance now and then a fourth.
		pass_time(100.0, 0.1)
		await process_frame
	check(heard_of("wave").is_empty(), "without its waves")
	check(sound.nature._voices.all(func(v: Dictionary) -> bool: return v.what == "" or v.what in sound.nature._calls), "and the last of them has faded")
	var calls := played.filter(func(p: Array) -> bool: return sound.nature._calls.has(p[1]))
	check(calls.size() <= 12, "and the animals keep quiet (%d in an hour)" % calls.size())
	sound.others = false
	pass_time(60.0, 0.1)
	check(is_equal_approx(bed_level("shore"), alone) and not heard_of("wave").is_empty(), "afterwards all is as before")


## Hours of every place and light. An animal is never on another's heels, and none comes more often than its line says.
func animals() -> void:
	var nature := sound.nature
	sound.on = false  # Only the words, so that hours go by in a moment.
	var usual := 0
	for place: String in nature._places:
		for light: String in ["dawn", "day", "dusk", "night"]:
			sound.set_scene(place, light, false)
			var from := now
			said.clear()
			pass_time(1800.0, 0.5)
			usual += said.size()
			for i in range(1, said.size()):
				check(said[i][0] - said[i - 1][0] >= PlaceSounds.APART + 4.0, "%s and %s are apart (%.1f s)" % [said[i - 1][1], said[i][1], said[i][0] - said[i - 1][0]])
			var each := {}
			for s: Array in said:
				each[s[1]] = each.get(s[1], 0) + 1
				var line: Dictionary = nature._calls[s[1]].line
				check(PlaceSounds._suits(line.where, place) and PlaceSounds._suits(line.light, light), "a %s belongs in %s at %s" % [s[1], place, light])
			for what: String in each:
				check(each[what] <= ceili((now - from) / nature._calls[what].line.every[0]) + 1, "the %s keeps to its line (%d in half an hour)" % [what, each[what]])
			check(said.size() <= 40, "there is room between them in %s at %s (%d in half an hour)" % [place, light, said.size()])
			print("%s, %s: %d calls in half an hour" % [place, light, said.size()])
	var some := func() -> int:
		said.clear()
		sound.set_scene("green_pool", "dusk", false)
		pass_time(7200.0, 0.5)
		return said.size()
	var plain: int = some.call()
	sound.resting = 1.0
	var rested: int = some.call()
	sound.resting = 0.0
	sound.rain = 1.0
	var wet: int = some.call()
	sound.rain = 0.0
	check(usual > 50, "there are animals (%d)" % usual)
	check(rested < plain * 0.7 and rested > plain * 0.3, "about half as many when resting (%d, not %d)" % [rested, plain])
	check(wet < plain * 0.15, "hardly any in heavy rain (%d, not %d)" % [wet, plain])
	nature.music = true
	said.clear()
	pass_time(7200.0, 0.5)
	check(said.size() < plain * 0.85, "fewer while there is music (%d, not %d)" % [said.size(), plain])
	nature.music = false
	sound.on = true


## What it costs each frame on a computer, for the busiest ordinary scene. The best of many tries, because others use it too.
func cost() -> void:
	sound.set_scene("river_mouth", "dusk", false)
	pass_time(20.0, 0.05)
	var best := INF
	for turn in 60:
		var began := Time.get_ticks_usec()
		for i in 50:
			sound.set_scene("river_mouth", "dusk", false)
			sound.keep("walking", 0.5)
			sound.small._process(STEP)
			sound.nature._process(STEP)
			sound.music._process(STEP)
		best = minf(best, (Time.get_ticks_usec() - began) / 50000.0)
	print("Sound takes %.3f ms each frame" % best)
	check(best < 0.15, "sound costs little (%.3f ms each frame)" % best)
