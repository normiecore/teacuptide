class_name TunePlay
extends Node
## The tune of a home, from the marimba to whoever hums it. The Tune button beside the marimba opens ui/tune_page.gd, and
## core/home_tune.gd says what is kept and who has a voice to hum with.
##
## It is heard for months, so it comes seldom: once somebody has changed it, a little after the player comes home, and then
## every few minutes, less often the longer they stay. It waits until the music rests, hums under all else, and stops as soon
## as anybody speaks. Mostly one of them hums, sometimes only half of it, more slowly in the evening, and never the same one
## twice running. Its loudness is that of the effects. With those off, or no notes, nobody hums.

const BEAT := {"dawn": 0.46, "day": 0.42, "dusk": 0.47, "night": 0.54}  ## Seconds to a step.
const PAUSE := [240.0, 420.0]  ## Seconds between one and the next,
const LONGER := 1.2  ## each time this much more,
const LONGEST := 2.5  ## but no more than so many times over.
const HOME_AGAIN := [9.0, 18.0]  ## After coming home,
const HOME_LEAST := 180.0  ## unless it was heard less long ago than this.
const TRIES := 0.9  ## Seconds after the tray has gone until somebody tries it.
const SHARED := 0.25  ## How often two of them do it, the second half a tune behind.
const GIANT := 0.12  ## How often it is the giant crab.
const FAR := 15.0  ## Metres from the player.
const ORDINARY := 0.8
const RISES := 1.5  ## Seconds a small note goes up.

var game: Node
var page: TunePage
var _of := -1  ## The marimba it is open for.
var _errand := -1
var _was := []
var _heard_at := -1.0  ## Seconds into hearing it on the marimba, or -1.
var _notes := []  ## Still to be hummed: {at, who, bar, long, loud}.
var _time := 0.0
var _wait := 0.0
var _times := 0
var _last := ""  ## Who hummed last.
var _ended := -INF
var _away := false
var _home := 0
var _marks := Control.new()
var _rising := []  ## Small notes over whoever hums: {node, up, age, bar}.
var _luck := Sound.own_luck("tune")


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marks.draw.connect(_draw_marks)
	game.hud.lay_over_cloth(_marks)
	_marks.get_parent().move_child(_marks, 0)
	_wait = _luck.randf_range(HOME_AGAIN[0], HOME_AGAIN[1])


# --- Picking it out -----------------------------------------------------------------------------------------------


func open(marimba: Dictionary) -> void:
	if page != null or game.hud.is_open() or game.hud.cloth.open:
		return
	hush()
	game.walker.stop()
	_errand = game.walker.errand
	_of = int(marimba.uid)
	_was = HomeTune.notes(game.sim)
	page = TunePage.new(_was.duplicate(), game.words.tune, game.hud._safe)
	page.others = FireBand.tunes(game.sim).map(func(t: Dictionary) -> Array: return HomeTune.tidy(t.notes))
	page.put_by.connect(func(was: Array) -> void: FireBand.remember(game.sim, was, game.clock.now()))
	page.help = game.words.tune.how if HomeTune.count(_was) == 0 else ""
	page.struck.connect(func(bar: int) -> void:
		_heard_at = -1.0
		page.step = -1
		_strike(bar))
	page.changed.connect(func() -> void:
		_heard_at = -1.0
		page.step = -1
		HomeTune.keep(game.sim, page.notes))
	page.hear.connect(func() -> void: _heard_at = 0.0)
	page.done.connect(close)
	game.hud.hush()
	game.hud.framing = true
	game.hud.show_dial(false)
	game.hud.show_page(page)


func close() -> void:
	var was := page
	page = null
	_heard_at = -1.0
	if not is_instance_valid(was):
		return
	was.closing = true
	was.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.hud.show_page(null)
	was.create_tween().tween_callback(was.queue_free).set_delay(0.3)
	game.hud.framing = false
	game.hud.show_dial(game.mode != game.Mode.VISITING)
	if HomeTune.notes(game.sim) != _was:
		game.save()
		_try_it()


func _strike(bar: int) -> void:
	var marimba: Dictionary = game.sim.by_uid(_of)
	if not marimba.is_empty() and game.home.things.has(_of):
		game.furniture.sets.play._strike_bar(marimba, bar)


## On the marimba, a step at a time.
func _go_on_hearing(dt: float) -> void:
	var beat: float = BEAT.day
	var before := floori(_heard_at / beat) if _heard_at > 0.0 else -1
	_heard_at += dt
	var now := floori(_heard_at / beat)
	if now >= HomeTune.STEPS:
		_heard_at = -1.0
		page.step = -1
	elif now != before:
		page.step = now
		if page.notes[now] != HomeTune.QUIET:
			_strike(page.notes[now])


# --- Who hums it --------------------------------------------------------------------------------------------------


## Whoever is about, awake and has a voice: {node, key, name, throat, body}. `body` is what moves as it does.
func singers() -> Array:
	var out := []
	var had := {}
	var add := func(node: Node3D, key: String, called: String, kind: String, body: Object) -> void:
		if not is_instance_valid(node) or had.has(node) or not HomeTune.THROATS.has(kind) or not node.is_visible_in_tree() or node.global_position.distance_to(game.person.global_position) > FAR:
			return
		had[node] = true
		out.append({"node": node, "key": key, "name": called, "throat": HomeTune.THROATS[kind], "body": body})
	for id: String in Named.all():
		var there: Node3D = game.neighbours.node_of(id)
		if there and not _sleeps(there):
			add.call(there, id, Named.about(id).name, id, there)
	var indoors: bool = game.rooms.on()
	var crabs: SmallCrabs = game.housemates.crabs if indoors else game.crabs.at_home
	if is_instance_valid(crabs):
		for p in crabs.pals:
			if not p.held:
				add.call(p.node, CrabPlay.key(p.c), game.crabs.rules.name_of(p.c), "crab", p.whole)
	var kin: Critters = game.housemates.out if indoors else game.kin.out
	if is_instance_valid(kin):
		for one in kin.ones:
			if one.own.get("met", false) and not one.asleep and not _sleeps(one.node):
				add.call(one.node, "kin %d" % int(one.own.uid), Kin.called(one.own), one.id, one.node)
	if not indoors:
		if is_instance_valid(game.wildlife.at_home):
			for one: Critters.One in game.wildlife.at_home.ones:
				if not one.asleep and one.flight.is_empty() and not _sleeps(one.node):
					add.call(one.node, one.id, Wildlife.mention(one.id, one.kind), one.id, one.node)
		for id: String in game.home.animals:
			var node: Node3D = game.home.animals[id]
			if id == Residents.CRABLETS:
				for who: String in Crablets.WHO:  # All but Tuck when only two eyes show.
					var small: Animal = (node as Crablets).one(who)
					if not _sleeps(small) and small.position.y > -0.05:
						add.call(small, who, Named.about(who).name, who, small)
				continue
			if node.get_child_count() == 0 or not node.get_child(0) is Animal or _sleeps(node.get_child(0)):
				continue
			var own := Kin.settled(game.sim, id)
			add.call(node.get_child(0), id, Kin.called(own) if not own.is_empty() else "the " + game.content.creatures[id].name.to_lower(), (node.get_child(0) as Animal).id, node.get_child(0))
	return out


static func _sleeps(node: Node3D) -> bool:
	return node is Animal and ((node as Animal).shut or (node as Animal).doing == "sleep")


func _giant() -> Dictionary:
	return {"node": game.crab, "key": "giant", "name": game.crab_name(), "throat": HomeTune.THROATS.giant}


## Up to `most` of them, those in the picture first and never the one from last time if there is another.
func _choose(most: int, giant := GIANT) -> Array:
	var all := singers()
	var worth := {}
	for each: Dictionary in all:
		worth[each.key] = _luck.randf() + (2.0 if game.view.is_position_in_frustum(each.node.global_position) else 0.0) - (4.0 if each.key == _last else 0.0)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return worth[a.key] > worth[b.key])
	if not game.rooms.on() and (all.is_empty() or _last != "giant" and _luck.randf() < giant):
		return [_giant()]
	return all.slice(0, most)


## Lays out a tune to be hummed from `after` seconds on. Returns when it will be over.
func _hum(who: Dictionary, tune: Array, after: float, beat: float, loud: float) -> float:
	var end := after
	var near: float = clampf(remap(who.node.global_position.distance_to(game.person.global_position), 4.0, FAR, 1.0, 0.5), 0.5, 1.0) if who.key != "giant" else 1.0
	who.up = 0.0 if who.key == "giant" else CloseUp.room_of(who.node).end.y - who.node.global_position.y
	for n: Array in HomeTune.sung(tune):
		# The first of each half leans a little, and nobody hums like a clock.
		_notes.append({"at": _time + after + n[0] * beat + _luck.randf_range(-0.012, 0.018), "who": who, "bar": n[1], "long": n[2], "loud": loud * near * (1.0 if n[0] % 4 == 0 else 0.86)})
		end = maxf(end, after + (n[0] + minf(n[2], 3)) * beat)
	_notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	_last = who.key
	return end


## It has just been changed. Whoever is nearest has it already, and then another joins in.
func _try_it() -> void:
	hush()
	_again()
	var tune := HomeTune.notes(game.sim)
	if HomeTune.count(tune) == 0 or not game.sound.is_heard("Small"):
		return
	var who := _choose(2, 0.0)
	if who.is_empty():
		return
	var beat: float = BEAT[game.light_now()]
	var after := _hum(who[0], tune, TRIES, beat, 1.0)
	if who.size() > 1:
		after = maxf(after + beat, TRIES + HomeTune.STEPS * beat)
		_hum(who[0], tune, after, beat, 0.9)
		_hum(who[1], tune, after + HomeTune.STEPS * 0.5 * beat, beat, 0.9)
	if not game.sim.seen("said:tune"):  # Told once. From then on it can be seen.
		game.sim.mark_seen("said:tune")
		game.hud.say(Sayings.capital((game.words.tune.tries as String).format({"name": who[0].name})), 5.0)


## As they go about the day.
func _hum_a_little() -> void:
	var tune := HomeTune.notes(game.sim)
	var who := _choose(2)
	if who.is_empty():
		_wait = 20.0  # Indoors, before anybody has come in.
		return
	_again()
	var beat: float = BEAT[game.light_now()] * _luck.randf_range(0.97, 1.06)
	if who.size() > 1 and _luck.randf() < SHARED:
		_hum(who[1], tune, HomeTune.STEPS * 0.5 * beat, beat, ORDINARY * 0.85)
		_hum(who[0], tune, 0.0, beat, ORDINARY)
	else:
		var how := _luck.randf()
		_hum(who[0], HomeTune.part(tune, "" if how < 0.5 else "first" if how < 0.8 else "last"), 0.0, beat, ORDINARY)


func _again() -> void:
	_wait = _luck.randf_range(PAUSE[0], PAUSE[1]) * minf(LONGEST, pow(LONGER, _times))
	_times += 1


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_time += dt
	if _home != game.homes:
		_home = game.homes
		hush()
		_times = 0
		_last = ""
		_wait = _luck.randf_range(HOME_AGAIN[0], HOME_AGAIN[1])
	if page != null:
		if game.sim.by_uid(_of).is_empty() or game.walker.errand != _errand or game.mode != game.Mode.HOME:
			close()
		elif _heard_at >= 0.0:
			_go_on_hearing(dt)
	_rise(dt)
	if game.mode != game.Mode.HOME:
		_away = _away or game.shore != null
		if not _notes.is_empty():
			hush()
		return
	if _away:  # Home from a beach.
		_away = false
		if _time - _ended > HOME_LEAST:
			_wait = minf(_wait, _luck.randf_range(HOME_AGAIN[0], HOME_AGAIN[1]))
	if not _notes.is_empty():
		_ended = _time
		_sing()
	elif page == null and HomeTune.has(game.sim):
		_wait -= dt
		if _wait <= 0.0 and _may():
			_hum_a_little()


## Nobody hums over music, a talk, words or anything the player is busy with.
func _may() -> bool:
	return game.sound.is_heard("Small") and not game.sound.others and not game.sound.tune_playing() and game.furniture.sets.play.playing() == -1 and not _is_talk() \
			and not game.hud.is_open() and not game.hud.cloth.open and game.hud.toast_text() == "" and not game.hands.busy() and not game.build.on and not game.pastimes.is_on() \
			and not game.travel.busy and not game.together.away.on() and not game.crabs.busy() and game.sound.small.time_since_voice() > 4.0


func _is_talk() -> bool:
	return game.close.has_view() or game.hud.has_bubble()


func hush() -> void:
	_notes.clear()


func _sing() -> void:
	if _is_talk() or game.furniture.sets.play.playing() != -1 or not game.sound.is_heard("Small"):
		hush()
		return
	while not _notes.is_empty() and _notes[0].at <= _time:
		var note: Dictionary = _notes.pop_front()
		var node: Variant = note.who.node
		if not is_instance_valid(node) or not node.is_visible_in_tree():
			_notes = _notes.filter(func(n: Dictionary) -> bool: return is_instance_valid(n.who.node) and n.who.key != note.who.key)
			continue
		var hum := HomeTune.hum(note.who.throat, note.bar, note.long)
		game.sound.effect(hum[0], hum[1], note.loud)
		var body: Variant = note.who.get("body")
		if is_instance_valid(body) and "talking" in body:
			body.talking = maxf(body.talking, 0.25 + 0.2 * mini(note.long, 3))
		_rising.append({"who": note.who, "age": 0.0, "bar": note.bar})


# --- What there is to see -----------------------------------------------------------------------------------------


func _rise(dt: float) -> void:
	if _rising.is_empty():
		return
	for one: Dictionary in _rising:
		one.age += dt
	_rising = _rising.filter(func(one: Dictionary) -> bool: return one.age < RISES and is_instance_valid(one.who.node))
	_marks.visible = not (game.hud.is_open() or game.hud.framing or game.build.on)
	_marks.queue_redraw()


## A small note over whoever hums, further to the right the higher it is. With less movement it only comes and goes.
func _draw_marks() -> void:
	for one: Dictionary in _rising:
		var node: Node3D = one.who.node
		var from: Vector3 = game.crab.eyes_position() + Vector3(0, 0.8, 0) if one.who.key == "giant" else node.global_position + Vector3(0, one.who.up + 0.1, 0)
		if game.view.is_position_behind(from):
			continue
		var k: float = one.age / RISES
		var clear := smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.55, 1.0, k))
		var up: float = 6.0 if game.view.still else 6.0 + 30.0 * (1.0 - pow(1.0 - k, 2.0))
		var at: Vector2 = game.view.unproject_position(from) + Vector2(-14.0 + 4.0 * one.bar + (0.0 if game.view.still else 3.0 * sin(k * 5.0 + one.bar)), -up)
		Glyphs.mark(_marks, "music", at + Vector2(0, 1.3), 8.5, Color(Hud.NIGHT, 0.55 * clear), Color.TRANSPARENT)
		Glyphs.mark(_marks, "music", at, 8.0, Color(Hud.CREAM, clear), Color.TRANSPARENT)
