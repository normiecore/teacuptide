extends SceneTree
## The music player, with a small pretend music from tools/sound/fake_music.py: first by a pretend clock, then a recording in real time.
##   godot --headless --fixed-fps 160 --path game -s res://tests/music_test.gd
## Add `-- FILE.wav` to keep the recording. ONLY=steady runs one part.

const Player := preload("res://audio/music.gd")
const STEP := 1.0 / 60.0
const PULSE := 0.2371  ## Seconds between the notes of the piece "pulse".

var failures := PackedStringArray()
var folder := "user://music_test_%d" % OS.get_process_id()
var music: Player
var heard: Array = []  ## [voice, midi, at, loud]
var begun: Array = []  ## [piece, when]
var missing := folder + "/nowhere"


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	var said := []
	var tool := ProjectSettings.globalize_path("res://tools/sound/fake_music.py")
	check(OS.execute("python3", [tool, ProjectSettings.globalize_path(folder)], said, true) == 0, "the pretend music is written: %s" % "".join(said))
	for part: String in OS.get_environment("ONLY").split(",") if OS.has_environment("ONLY") else ["silence", "damaged", "exact", "stutter", "variety", "an_hour", "leaving", "arriving", "others", "resting", "raining", "walking", "shimmering", "gramophone", "scenes", "written_scenes", "full", "written_music", "threads", "no_sound", "steady"]:
		await call(part)
		if is_instance_valid(music):
			music.free()
	for f in failures:
		printerr("FAILED: " + f)
	print("Music test passed" if failures.is_empty() else "Music test failed")
	OS.delay_msec(300)  # The sound thread lets go of the last sounds.
	erase(ProjectSettings.globalize_path(folder))
	quit(0 if failures.is_empty() else 1)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func erase(path: String) -> void:
	for sub in DirAccess.get_directories_at(path):
		erase(path + "/" + sub)
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path + "/" + file)
	DirAccess.remove_absolute(path)


## A player with a clock of ours, somewhere.
func begin(place: String, light := "day", walking := false) -> void:
	make()
	music.play_near(place, light, walking)


func make(real := false, from := folder) -> void:
	if is_instance_valid(music):
		music.free()
	music = Player.new()
	music.folder = from
	music.pretend = not real
	music.sounded.connect(func(voice: String, midi: int, at: float, loud: float) -> void: heard.append([voice, midi, at, loud]))
	root.add_child(music)
	music.set_process(real)
	heard.clear()
	begun.clear()


func frame(dt := STEP) -> void:
	var before := music.now_playing()
	music._process(dt)
	if music.now_playing() != before and before == "":
		begun.append([music.now_playing(), music.time()])


func go(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		frame()


## Goes on until something is so. Returns whether it came to that.
func until(what: Callable, limit := 600.0) -> bool:
	var end := music.time() + limit
	while music.time() < end:
		if what.call():
			return true
		frame()
	return false


func is_playing() -> bool:
	return music.now_playing() != ""


func silence() -> void:
	make(false, missing)
	music.play_near("sea", "day", false)
	music.shimmer(5.0)
	go(60.0)
	check(not music.playing() and heard.is_empty(), "without a table nothing happens")


## One mistake in the table costs one piece, not the music.
func damaged() -> void:
	var good := {"beat": 0.5, "bar": 3, "form": [["a"]], "parts": {"a": {"bars": 4, "layers": {"x": [[[0, "cup", 60, 0.5], [3, "cup", 64, 0.5]]]}}}}
	var table := {"voices": {"cup": {"notes": [60, 64], "lead": 0.06, "db": null}, "bad": 3}, "pieces": {"good": good, "list": []}}
	for change: Dictionary in [{"beat": null}, {"bar": 0}, {"form": "a"}, {"parts": null}, {"parts": {"a": {}}}, {"where": "sea"}, {"keys": ["C"]},
			{"parts": {"a": {"bars": 4, "layers": {"x": [[[0, "cup"]]]}}}}, {"parts": {"a": {"bars": 4, "layers": {"x": [[[0, 5, 60, 0.5]]]}}}}]:
		table.pieces["bad_%d" % table.pieces.size()] = good.merged(change, true)
	# As it is read: every number is a fraction.
	var kept := Player._sift(JSON.parse_string(JSON.stringify(table)))
	check(kept.pieces.keys() == ["good"] and kept.voices.keys() == ["cup"], "only what can be played is kept (%s, %s)" % [kept.pieces.keys(), kept.voices.keys()])
	for odd: Dictionary in [{}, {"voices": [], "pieces": null}, {"voices": kept.voices}]:
		make(false, missing)
		music._open_table(Player._sift(odd))
		music.play_near("sea", "day", false)
		music.shimmer(3.0)
		go(30.0)
		check(not music.playing(), "with half a table nothing goes on for ever")


## Every note that was written comes at its time, and no other. The unknown voice is passed over.
func exact() -> void:
	var ghosts := 0
	for place: String in ["sea", "long_sand", "elsewhere"]:
		begin(place)
		music.loose = 0.0
		until(is_playing)
		check(absf(music.time() - 4.0) < 0.1, "the first piece begins about 4 s after the start (%.2f)" % music.time())
		var written := []
		while is_playing():
			var next: Array = music._layers[0] if music._layers else []
			frame()
			if next and (music._layers.is_empty() or not is_same(music._layers[0], next)):
				for note: Array in next[1][music._taken[next[2]]]:
					if note[1] == "ghost":
						ghosts += 1
					elif note.size() < 5:
						written.append([next[0] + note[0] * music._beat, note[1], music._midi(note, music._shelves[0].key)])
		go(1.0)
		var off := 0.0
		var lost := 0
		var left := heard.duplicate()
		for note: Array in written:
			var found := -1
			for i in left.size():
				if left[i][0] == note[1] and left[i][1] == note[2] and absf(left[i][2] - note[0]) < 0.001:
					found = i
					break
			if found < 0:
				lost += 1
			else:
				off = maxf(off, absf(left[found][2] - note[0]))
				left.remove_at(found)
		check(written.size() > 60 and lost == 0, "%s: all of %d notes come within 1 ms of what is written (%d do not)" % [place, written.size(), lost])
		check(left.size() <= 8 and left.all(func(n: Array) -> bool: return n[1] % 12 in [2, 7, 9]), "%s: only notes left to chance come besides (%d)" % [place, left.size()])
		print("%s: %d notes, at most %.4f ms off" % [place, written.size(), off * 1000.0])
	check(ghosts > 0, "a voice that does not exist was asked for")


## A hold-up: what is long past is left out, and the rest goes on in time.
func stutter() -> void:
	begin("long_sand")
	music.loose = 0.0
	until(is_playing)
	go(8.0)
	heard.clear()
	var from := music.time()
	frame(2.0)
	check(heard.all(func(n: Array) -> bool: return n[2] >= from + 2.0 - 0.001), "nothing is heard before now")
	check(heard.size() < 5, "the notes missed in a hold-up do not all come at once (%d)" % heard.size())
	heard.clear()
	go(4.0)
	var steps := heard.filter(func(n: Array) -> bool: return n[0] == "cup").map(func(n: Array) -> float: return absf(fposmod((n[2] - music._begun) / music._beat + 0.25, 0.5) - 0.25))
	check(steps.size() > 5 and steps.max() < 0.002, "after it the notes are in time again")


func variety() -> void:
	begin("sea")
	var last := {}
	var again := 0
	var takes := 0
	while music.time() < 5400.0:
		var next: Array = music._layers[0] if music._layers else []
		frame(0.04)
		if next and (music._layers.is_empty() or not is_same(music._layers[0], next)) and next[1].size() > 1:
			var take: int = music._taken[next[2]]
			again += int(last.get(next[2], -1) == take)
			last[next[2]] = take
			takes += 1
	var pieces := begun.map(func(b: Array) -> String: return b[0])
	var twice := 0
	for i in range(1, pieces.size()):
		twice += int(pieces[i] == pieces[i - 1])
	check(takes > 40 and again == 0, "a layer is never played the same way twice running (%d of %d)" % [again, takes])
	check(pieces.size() > 15 and twice == 0, "no piece comes twice running (%s)" % [pieces])
	check(pieces.slice(0, 2).all(func(p: String) -> bool: return p in ["morning", "tide"]) and pieces.count("morning") > 2, "pieces written for a place come first (%s)" % [pieces])
	check(music._shelves.size() == 2, "the sounds of two pieces are kept (%d)" % music._shelves.size())
	var louds := heard.filter(func(n: Array) -> bool: return n[0] == "cup" and n[1] == 60).map(func(n: Array) -> float: return n[3])
	check(louds.max() / louds.min() > 1.2 and louds.max() / louds.min() < 1.42, "notes differ a little in loudness")
	begin("nowhere_special", "night")
	go(1500.0)
	check(begun.size() > 3 and begun.slice(0, 2).all(func(b: Array) -> bool: return b[0] in ["anywhere", "quiet"]) and begun.all(func(b: Array) -> bool: return b[0] not in ["morning", "tide", "drops", "strolling"]), "elsewhere there is first what fits anywhere (%s)" % [begun])


func an_hour() -> void:
	var shares := []
	for i in 3:
		begin("sea")
		var sounding := 0
		var frames := 0
		while music.time() < 3600.0:
			frame(0.04)
			frames += 1
			sounding += int(music.playing())
		shares.append(snappedf(sounding * 1.0 / frames, 0.01))
	print("music in an hour at home: ", shares)
	check(shares.all(func(s: float) -> bool: return s >= 0.65 and s <= 0.95), "an hour at home has music for most of it, with short rests (%s)" % [shares])


func leaving() -> void:
	for wait: float in [5.0, 7.3, 11.0]:
		begin("sea", "day")
		until(is_playing)
		go(wait)
		var bar := music._bar
		var left_at := music.time()
		music.play_near("long_sand", "day", false)
		until(func() -> bool: return not is_playing())
		var stop := music.time()
		var bars := (stop - music._begun) / bar
		check(absf(bars - roundf(bars)) * bar < 0.05 and stop - left_at < bar + 0.15, "the piece ends with the bar (%.2f bars, after %.1f s)" % [bars, stop - left_at])
		check(heard.all(func(n: Array) -> bool: return n[2] < stop - 0.02), "no note comes after the last bar")
		var size := heard.size()
		until(is_playing)
		check(heard.size() == size, "nothing is played in the rest")
		check(music.time() - stop > 11.9 and music.time() - stop < 25.2, "after leaving, the rest is short (%.1f s)" % (music.time() - stop))
		check(music.now_playing() == "sand", "then comes the piece of the new place (%s)" % music.now_playing())
	# Leaving in the very last bar is leaving, too.
	begin("sea", "day")
	until(is_playing)
	until(func() -> bool: return music.time() > music._end - 0.5 * music._bar)
	music.play_near("long_sand", "day", false)
	until(func() -> bool: return not is_playing())
	check(music._next - music.time() < 25.1, "after leaving in the last bar the rest is short (%.1f s)" % (music._next - music.time()))
	# A line that would go on for long after the bar is faded. In these tests the players run by the real clock, so only the plan is looked at.
	begin("sea")
	while music.now_playing() != "tide":
		frame()
	until(func() -> bool: return heard.any(func(n: Array) -> bool: return n[0].begins_with("@")))
	music.play_near("green_pool", "day", false)
	check(Array(music._fades).any(func(f: float) -> bool: return f == music._cut), "a long line fades from the end of the bar")
	music._start([music.time() + 0.01, 0.0, 0.0, 0.5, music._shelves[0].sounds["@home_a1"][0], "@home_a1", 0])
	check(Array(music._fades).count(music._cut) == 2, "so does one that was still to begin in that bar")


func arriving() -> void:
	begin("sea")
	until(is_playing)
	until(func() -> bool: return not is_playing())
	music.stop_tune()
	go(8.0)
	music.play_near("long_sand", "day", false)
	go(6.0)
	check(not is_playing(), "arriving soon after music brings none at once")
	go(25.0)
	music.play_near("river_mouth", "day", false)
	go(5.0)
	check(is_playing(), "arriving after a silence brings music in about 4 s")


func others() -> void:
	for switch: String in ["others", "on"]:
		begin("sea")
		until(is_playing)
		go(9.0)
		var before := music.now_playing()
		if switch == "others":
			music.wait_for_others(true)
		else:
			music.on = false
		heard.clear()
		frame()
		check(not music.playing(), "%s: our music stops at once" % switch)
		check(Array(music._fades).any(func(f: float) -> bool: return f < INF), "%s: what still rings begins to fade" % switch)
		go(1.6)
		check(music._players.all(func(p: AudioStreamPlayer) -> bool: return not p.playing), "%s: after a second and a half nothing rings" % switch)
		music.shimmer(5.0)
		go(300.0)
		check(heard.is_empty() and not music.playing(), "%s: no note comes meanwhile" % switch)
		music.wait_for_others(false)
		music.on = true
		var from := music.time()
		until(is_playing)
		check(music.time() - from > 5.9 and music.time() - from < 8.0, "%s: then it begins again after 6 s (%.1f)" % [switch, music.time() - from])
		check(music.now_playing() != before, "%s: with another piece" % switch)


	# Off and on again while the notes of a piece are being fetched.
	begin("sea")
	until(func() -> bool: return music.time() > 3.0)
	music.wait_for_others(true)
	frame()
	music.wait_for_others(false)
	music._begin(music._read_piece("morning", 0, [] as Array[Dictionary]))
	check(not is_playing(), "a piece that was being fetched does not begin at once after others")
	var since := music.time()
	until(is_playing)
	check(music.time() - since > 5.9, "it waits like any other (%.1f)" % (music.time() - since))


func resting() -> void:
	begin("sea")
	music.resting = 1.0
	var rests := []
	for i in 6:
		until(is_playing)
		check(music.now_playing() == "quiet", "at rest only calm pieces are played (%s)" % music.now_playing())
		until(func() -> bool: return not is_playing())
		var from := music.time()
		until(is_playing)
		rests.append(music.time() - from)
	check(rests.min() > 24.0 and rests.max() < 51.5, "at rest the silences are a little longer (%.0f to %.0f s)" % [rests.min(), rests.max()])


func raining() -> void:
	begin("green_pool")
	music.rain = 1.0
	until(is_playing)
	check(music.now_playing() == "drops", "rain has its own piece (%s)" % music.now_playing())
	music.rain = 0.0
	go(3000.0)
	check(begun.size() > 8 and begun.slice(1).all(func(b: Array) -> bool: return b[0] != "drops"), "which is not played in dry weather")


func walking() -> void:
	begin("river_mouth")
	until(is_playing)
	check(music.now_playing() != "strolling", "a piece for walking waits for a walk")
	begin("river_mouth", "day", true)
	until(is_playing)
	check(music.now_playing() == "strolling", "and comes with one")


func shimmering() -> void:
	begin("sea")
	until(is_playing)
	until(func() -> bool: return not is_playing())
	var next := music._next
	music.shimmer(20.0)
	go(1.0)
	music.wait_for_others(true)
	frame()
	music.wait_for_others(false)
	check(not music.playing() and music._next == next, "a shimmer that is broken off does not bring the next piece sooner")
	begin("sea")
	go(1.0)
	music.shimmer(20.0)
	var over := music._shimmer_until
	music.shimmer(5.0)
	check(music._shimmer_until == over, "a short shimmer does not end a longer one")
	go(19.0)
	check(heard.size() > 15 and heard.size() < 60, "a shimmer has scattered notes (%d)" % heard.size())
	check(heard.all(func(n: Array) -> bool: return n[1] % 12 in [0, 2, 4, 7, 9] and n[1] > 69), "high ones, from C D E G A")
	check(heard.all(func(n: Array) -> bool: return n[3] < 0.36), "and soft")
	var half := heard.size() / 2
	var height := func(notes: Array) -> float: return notes.reduce(func(sum: float, n: Array) -> float: return sum + n[1], 0.0) / notes.size()
	check(height.call(heard.slice(half)) > height.call(heard.slice(0, half)) + 3.0, "it climbs")
	check(not is_playing(), "no piece begins under it")
	until(is_playing)
	go(6.0)
	heard.clear()
	music.shimmer(8.0)
	go(9.0)
	check(heard.any(func(n: Array) -> bool: return n[1] >= 84) and is_playing(), "it can sound over a piece")


## Many more notes than players.
## Somebody touches the gramophone: another piece, whether it suits or not, and silence when they have had enough.
func gramophone() -> void:
	begin("nowhere at all")
	go(1.0)
	var played := {}
	for i in 3:
		var last := music.now_playing()
		music.next_tune()
		check(until(is_playing, 3.0), "the gramophone plays within three seconds")
		check(music.now_playing() != last and music.tune_name() != "", "and it is another piece, with a name")
		played[music.now_playing()] = true
		go(8.0)
		check(is_playing(), "it goes on, though it belongs somewhere else")
	check(played.size() == 3, "three touches, three pieces")
	music.play_near("nowhere at all", "night", false)
	go(5.0)
	check(is_playing(), "nightfall does not stop it")
	music.stop_tune()
	check(music.tune_name() == "", "it stops at once")
	begun.clear()
	go(60.0)
	check(begun.is_empty(), "and it stays quiet for a good while")
	music.next_tune()
	music.stop_tune()
	go(60.0)
	check(begun.is_empty(), "also when it was stopped before it had begun")


## A scene has music of its own, shot by shot, and that of the place waits until it is over.
func scenes() -> void:
	var notes := func(midi: int, n: int) -> Array: return range(n).map(func(i: int) -> Array: return [0.3 + i * 0.5, "cup", midi, 0.4])
	var table := {"wave": {"every": 4.0, "sections": [{"notes": notes.call(60, 3), "keep": []}, {"notes": notes.call(64, 8), "keep": []}, {"notes": notes.call(67, 1), "keep": [[0.0, "cup", 72, 0.2]]}, {"notes": [[0.1, "nobody", 60, 1.0], "nonsense"]}]}}
	var file := FileAccess.open(folder + "/scene_music.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(table))
	file.close()
	begin("sea")
	check(until(is_playing), "there is music at home before a scene")
	go(2.0)
	music.scene("wave", 0)
	heard.clear()
	go(2.5)
	check(music.now_playing() == "" and heard.map(func(n: Array) -> int: return n[1]) == [60, 60, 60], "the first shot has its own notes and no others: %s" % [heard])
	music.scene("wave", 1)
	go(1.1)
	music.scene("wave", 2)
	heard.clear()
	go(11.0)
	var last := heard.map(func(n: Array) -> int: return n[1])
	check(last.count(64) == 0 and last.count(67) == 1, "what was still to come of a shot isn't played in the next: %s" % [last])
	check(last.count(72) in [2, 3], "a shot that runs on has its soft chord again: %s" % [last])
	music.scene("wave", 3)
	music.scene("wave", 9)
	heard.clear()
	go(20.0)
	check(heard.is_empty() and music.now_playing() == "", "a shot without notes is quiet, and so is a wrong one")
	music.scene("wave", 0)
	go(0.5)
	music.scene("wave", -1)
	heard.clear()
	go(3.0)
	check(heard.is_empty(), "skipping ends it")
	check(until(is_playing, 60.0), "the music of the place comes back")
	music.scene("no_such_scene", 0)
	heard.clear()
	go(60.0)
	check(heard.is_empty(), "a scene without music is quiet")
	music.scene("no_such_scene", -1)
	music.wait_for_others(true)
	music.scene("wave", 0)
	go(3.0)
	music.scene("wave", 1)
	go(3.0)
	check(heard.is_empty(), "somebody's own music isn't talked over by a scene")


## The real music of the scenes: as many sections as the scene has shots, and every note can be played.
func written_scenes() -> void:
	make(false, "res://audio")
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/scene_music.json"))
	check(table.size() > 20, "the music of the scenes is there")
	for id: String in table:
		var read: Dictionary = music._read_scene(id)
		for i: int in table[id].sections.size():
			for list: String in ["notes", "keep"]:
				check(read.sections[i][list].size() == table[id].sections[i][list].size(), "every note of shot %d of %s has a sound" % [i + 1, id])
	for view: Dictionary in preload("res://play/scene_view.gd").all():
		if table.has(view.id):
			var shots := 0  # Shots with an "if" that follow each other are one moment, told in the way that fits. Only one is seen.
			for k: int in view.shots.size():
				if not (view.shots[k].has("if") and k > 0 and view.shots[k - 1].has("if")):
					shots += 1
			check(shots == table[view.id].sections.size(), "%s has %d shots and music for %d: change tools/sound/scenes.py" % [view.id, shots, table[view.id].sections.size()])


func full() -> void:
	begin("sea")
	for i in 40:
		music.shimmer(30.0)
		music._shimmer_until = -INF
	go(60.0)
	check(heard.size() > 500, "a crowd of notes was played (%d)" % heard.size())
	check(music.get_child_count() == Player.PLAYERS and music._players.size() == Player.PLAYERS, "with no more than %d players" % Player.PLAYERS)
	check(music._score.size() < 400, "notes that were played are forgotten (%d)" % music._score.size())


## The real music, once there is some: every note has its sound, in every key, and nothing in it is beyond the player.
func written_music() -> void:
	if not FileAccess.file_exists("res://audio/music.json"):
		return
	make(false, "res://audio")
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/music.json"))
	check(music._pieces.size() == written.pieces.size() and music._voices.size() == written.voices.size(), "all of it can be played")
	for id: String in music._pieces:
		var piece: Dictionary = music._pieces[id]
		var lost := {}
		var shelves: Array[Dictionary] = []
		for key: float in piece.get("keys", [0]):
			var shelf := music._read_piece(id, int(key), shelves)
			for voice: String in shelf.sounds:
				for midi: int in shelf.sounds[voice]:
					var sound: Array = shelf.sounds[voice][midi]
					if sound.is_empty():
						lost["%s %d" % [voice, midi]] = true
					else:
						check(sound[4] < Player.REACH and absf(log(sound[1]) / log(2.0) * 12.0) < 7.0, "%s: %s %d is near a note that was recorded" % [id, voice, midi])
			shelves.assign([shelf])
		check(lost.is_empty(), "%s: every note has its sound (%s have none)" % [id, ", ".join(lost.keys())])
		for step: Array in piece.form:
			check(step.all(func(part: String) -> bool: return part == "" or piece.parts.has(part)), "%s: the form names parts that are there" % id)
	print("the real music has ", music._pieces.size(), " pieces")


## In the game the files are read on another thread. Here the frames take their real time.
func threads() -> void:
	make(true)
	music.play_near("long_sand", "day", false)
	music.loose = 0.0
	var worst := 0
	var all := []
	var end := Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < end:
		OS.delay_msec(12)
		await process_frame
		var from := Time.get_ticks_usec()
		music.set_process(false)
		music._process(0.0)
		var took := Time.get_ticks_usec() - from
		worst = maxi(worst, took)
		all.append(took)
	all.sort()
	check(is_playing() and heard.size() > 8, "the real clock plays, too (%d notes)" % heard.size())
	print("a frame takes %.3f ms, the longest %.2f ms" % [all[all.size() / 2] / 1000.0, worst / 1000.0])


## A phone call, or a web page nobody has touched yet: no sound is made, and the notes must not pile up for afterwards.
func no_sound() -> void:
	make(true)
	music.play_near("long_sand", "day", false)
	var end := Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < end:
		await process_frame
	music._clock.stream_paused = true
	OS.delay_msec(120)
	await process_frame
	heard.clear()
	end = Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < end:
		await process_frame
	check(is_playing() and heard.size() <= 1, "without sound no notes are started (%d)" % heard.size())
	music._clock.stream_paused = false
	end = Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < end:
		await process_frame
	check(heard.size() > 1 and heard.size() < 14, "with sound again they go on as before (%d)" % heard.size())


## The sound driver used in tests makes sound in lumps of 93 ms, four times those of a phone, so these notes have a longer lead.
## Records a regular pulse of notes, higher notes and lines through the real mix, with uneven frames, and measures the gaps between the attacks.
func steady() -> void:
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
	var ear := AudioEffectCapture.new()
	ear.buffer_length = 3.0
	AudioServer.add_bus_effect(AudioServer.bus_count - 1, ear)
	make(true)
	music.loose = 0.0
	music.play_near("pulse", "day", false)
	var sound := PackedFloat32Array()
	var end := Time.get_ticks_msec() + 27000
	while Time.get_ticks_msec() < end and not (sound.size() > 10.0 * AudioServer.get_mix_rate() and not music.playing()):
		OS.delay_usec(randi_range(8000, 26000))
		await process_frame
		for s in ear.get_buffer(ear.get_frames_available()):
			sound.append((s.x + s.y) * 0.5)
	check(ear.get_discarded_frames() == 0, "nothing was lost from the recording")
	var rate := AudioServer.get_mix_rate()
	var attacks := attacks_in(sound, rate)
	keep(sound, int(rate))
	check(attacks.size() >= 80, "at least 80 notes are in the recording (%d)" % attacks.size())
	if attacks.size() < 80:
		return
	var told := heard.map(func(n: Array) -> float: return n[2])
	told.sort()
	# A slow computer holds up a frame now and then. A note held up for longer than its lead is late, and may run into the
	# next one. The player knows by how much, so each note that is heard is compared with the nearest one it told us of.
	var off := []
	for first in 3:
		var start: float = attacks[0] - told[first]
		var far: Array = Array(attacks).map(func(at: float) -> float:
			var near := INF
			for t: float in told:
				if absf(at - start - t) < absf(near):
					near = at - start - t
			return near * 1000.0)
		var sorted := far.duplicate()
		sorted.sort()
		var middle: float = sorted[sorted.size() / 2]
		far = far.map(func(o: float) -> float: return o - middle)
		if off.is_empty() or spread_of(far) < spread_of(off):
			off = far
	print("%d of %d notes heard, off by %.3f ms on average, from %.3f to %.3f ms" % [attacks.size(), told.size(), spread_of(off), off.min(), off.max()])
	check(absi(told.size() - attacks.size()) <= told.size() / 20, "nearly every note that was started is in the recording (%d of %d)" % [attacks.size(), told.size()])
	check(spread_of(off) < 3.0, "the pulse is steady: notes are off by %.2f ms" % spread_of(off))


func spread_of(gaps: Array) -> float:
	return sqrt(gaps.reduce(func(sum: float, g: float) -> float: return sum + g * g, 0.0) / gaps.size())


## The moments at which a note begins: loud, after a twentieth of a second without.
func attacks_in(sound: PackedFloat32Array, rate: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var loud := -rate
	for i in sound.size():
		if absf(sound[i]) > 0.1:
			if i - loud > rate * 0.05:
				out.append(i / rate)
			loud = i
	return out


func keep(sound: PackedFloat32Array, rate: int) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		return
	var data := PackedByteArray()
	data.resize(sound.size() * 2)
	for i in sound.size():
		data.encode_s16(i * 2, int(clampf(sound[i], -1.0, 1.0) * 32767.0))
	var file := AudioStreamWAV.new()
	file.format = AudioStreamWAV.FORMAT_16_BITS
	file.mix_rate = rate
	file.data = data
	file.save_to_wav(args[0])
