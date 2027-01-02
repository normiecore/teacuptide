class_name Counts
extends Node
## How far people get, counted without names, in test versions, for whoever said yes when they were asked. Each message says one
## thing that happened for the first time, or how a visit with a friend went, with the game's version and the kind of phone, and
## nothing that joins it to another. data/privacy.json says exactly that, so nothing may be added here without new words there.
## The site's half is not in this repository.
##
## What happened is kept on the phone, beside the homes and never in one. It waits there until somebody has said yes, and is
## thrown away after a no. Only homes begun since there are counts send first times: in an older one a second day isn't a second.

const FILE := "user://counts.json"
const LOOKS := 5.0  ## Seconds between two looks at how far this home is.
const TRIES := 60.0  ## And between two tries when there is no signal.
const MOST := 40  ## Messages that wait at most.
const QUIET := 2.5  ## Seconds in which nothing else happens, before it asks,
const WORDS := 9.0  ## and while words stand there that wait for something to be done.
const DAYS := {2: "day_2", 7: "day_7", 30: "day_30"}
const PARTS := {0.25: "quests_quarter", 0.5: "quests_half", 0.75: "quests_three_quarters"}
const FIRSTS := ["picked", "made", "built", "landed", "talked", "quest", "second_place", "friend", "visit"]
const VISITS := ["visit_met", "visit_nobody", "visit_no_line", "visit_line_lost", "visit_not_let_in", "visit_other_version"]

static var asks := OS.get_name() in ["iOS", "Android"]  ## A computer is never asked. A test sets this.

var game: Node
var file := FILE
var data := {"answer": "", "homes": {}, "waiting": []}  ## homes: {save_id: {new, had: [what was counted], days, day}}
var _post := ReportPost.new()
var _look_in := 1.0
var _try_in := 0.0
var _calm := 0.0


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	add_child(_post)
	read()


func read() -> void:
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null
	if kept is Dictionary and kept.get("homes") is Dictionary and kept.get("waiting") is Array and kept.get("answer") is String:
		data = kept


static func on() -> bool:
	return ProjectSettings.get_setting("shellbound/test_version", false) and asks


func is_counting() -> bool:
	return data.answer == "yes"


func step(dt: float) -> void:
	if not on() or data.answer == "no" or game.mode in [game.Mode.WAKING, game.Mode.NAMING]:
		return
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = LOOKS
		look()
	if data.answer == "":
		_perhaps_ask(dt)
		return
	_try_in -= dt
	if _try_in <= 0.0 and not data.waiting.is_empty():
		_send()


# --- What is counted --------------------------------------------------------------------------------------------------


## How far this home is by now.
func look() -> void:
	var sim: Sim = game.sim
	if game.mode == game.Mode.VISITING:
		return
	var today := Time.get_date_string_from_system()
	var here: Dictionary = data.homes.get(sim.state.save_id, {})
	var was := JSON.stringify(here)
	if here.is_empty():
		here = {"new": int(sim.state.visit.number) <= 1 and not sim.seen("shore"), "had": [], "days": 0, "day": ""}
		here.had = reached(sim) + (["quest"] if not Tasks.finished(sim, game.words).is_empty() else [])  # What is so from the start says nothing.
		data.homes[sim.state.save_id] = here
	if here.day != today:
		here.day = today
		here.days = int(here.days) + 1
	if here.new:
		var done: bool = "quest" not in here.had and not Tasks.finished(sim, game.words).is_empty()
		for what: String in reached(sim) + (["quest"] if done else []) + (["visit"] if int(sim.state.friends.get("hosted", 0)) > 0 else []) + ([DAYS[int(here.days)]] if DAYS.has(int(here.days)) else []):
			if what not in here.had:
				here.had.append(what)
				_wait_with(what)
	if JSON.stringify(here) != was:
		save()


## Everything of these that has happened in this home.
static func reached(sim: Sim) -> Array:
	var out := []
	var places: int = sim.state.places.keys().filter(func(p: String) -> bool: return sim.been_to(p)).size()
	var is_so := {
		"picked": sim.seen("picked") or sim.state.places.values().any(func(p: Dictionary) -> bool: return p.get("spots", []).any(func(s: Dictionary) -> bool: return s.taken)),
		"made": sim.seen("made"),
		"built": Rooms.items(sim).any(func(i: Dictionary) -> bool: return sim.content.objects.get(i.id, {}).get("big", false) or sim.content.objects.get(i.id, {}).has("set")),
		"landed": places > 0,
		"talked": sim.state.steps_seen.any(func(s: String) -> bool: return s.begins_with(Introduces.SEEN)),
		"second_place": places > 1,
		"friend": not Visits.friends(sim).is_empty(),
	}
	for what: String in is_so:
		if is_so[what]:
			out.append(what)
	var far := share(sim)
	for part: float in PARTS:
		if far >= part:
			out.append(PARTS[part])
	return out


## How much of the main story has been done, from 0 to 1. Its steps are the quests that everybody has.
static func share(sim: Sim) -> float:
	var whole := 0
	var done := 0
	for part: int in Story.parts().size() if Story.on else 0:
		var steps: Array = Story.steps(Story.about(part))
		whole += steps.size()
		if Story.has_ended(sim, part):
			done += steps.size()
		elif part <= Story.part(sim):
			done += steps.filter(func(s: Dictionary) -> bool: return Deeds.met(sim, s.done)).size()
	return done / maxf(1.0, whole)


## How a visit to a friend went, each time. Told by whoever goes, so that one visit isn't counted on two phones.
func visit(how: String) -> void:
	if not on() or data.answer == "no" or how not in VISITS:
		return
	_wait_with(how)
	var here: Dictionary = data.homes.get(game.sim.state.save_id, {})
	if how == "visit_met" and here.get("new", false) and "visit" not in here.had:
		here.had.append("visit")
		_wait_with("visit")
	save()


func _wait_with(what: String) -> void:
	if data.waiting.size() < MOST:
		data.waiting.append(what)


# --- Asking, and the answer ---------------------------------------------------------------------------------------------


## Once, on the first beach or the second time the game is opened, when nothing else is going on.
func _perhaps_ask(dt: float) -> void:
	var sim: Sim = game.sim
	var due: bool = sim.seen("shore") and game.mode == game.Mode.SHORE or int(sim.state.visit.number) > 1 and game.mode in [game.Mode.HOME, game.Mode.SHORE]
	var calm: bool = due and game.hud.may_ask() and not game.hud.cloth.open and (game.hud.toast_text() == "" or game.travel.untouched > WORDS) and not game.arrivals.is_showing() \
			and not game.story_play.is_busy() and not game.scene_view.is_on() and not game.close.has_view() and not game.walker.is_walking() \
			and not game.hands.busy() and not game.chores.busy() and not game.crabs.busy() and not game.postcards.is_open() and game.travel.untouched > QUIET
	_calm = _calm + dt if calm else 0.0
	if _calm >= 1.0:
		_calm = 0.0
		ask()


func ask() -> void:
	var words: Dictionary = game.words.counts
	game.hud.open_choice(words.asks, [[words.yes, answer.bind(true)], [words.no, answer.bind(false)], [words.read, open_words.bind(ask)]])


## What the privacy policy says of it, word for word.
func open_words(back: Callable, yes := Callable()) -> void:
	game.hud.open_note(Privacy.about_counts(), ([[game.words.counts.yes, yes]] if yes.is_valid() else []) + [[game.words.counts.back, back]])


## Also from Settings, where it can be changed at any time.
func answer(yes: bool) -> void:
	data.answer = "yes" if yes else "no"
	if not yes:
		data.waiting = []
		for id: String in data.homes:  # If they say yes later, what happened in between is missing.
			data.homes[id].new = false
	_try_in = 0.0
	save()
	game.hud.close()


func save() -> void:
	var to := FileAccess.open(file, FileAccess.WRITE)
	if to:
		to.store_string(JSON.stringify(data))


# --- Sending ----------------------------------------------------------------------------------------------------------


## One at a time. When it can't be sent it waits for another minute, and nobody hears of it.
func _send() -> void:
	_try_in = TRIES
	_post.send_count({"what": data.waiting[0], "version": game.build_name(), "phone": "Android" if OS.get_name() == "Android" else "iPhone"}, func(arrived: bool) -> void:
		if arrived and not data.waiting.is_empty() and data.answer == "yes":
			data.waiting.pop_front()
			_try_in = 1.0
			save())
