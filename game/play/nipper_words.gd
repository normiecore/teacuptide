class_name NipperWords
extends RefCounted
## When Nipper says something, and what waits until there is room for it. play/nipper.gd decides what he is about.

const GAP_EARLY := 4.0
const GAP_IDEA := 30.0  ## The same before he explains an idea.
const GAP_IDEA_EARLY := 8.0
const SMALL_NEWS := 18.0  ## Seconds nobody has said anything before small news from home.
const LOOKS_FOR := 12.0  ## Seconds the buttons for how you look stay, while he tells of them.
const HOW := 2  ## Times he explains each step of making and planting, ever.

var nipper: Nipper
var _showing_how := ""  ## The words that go with it.
var _beckon := 0.0
var game: Node:
	get: return nipper.game


func _init(of: Nipper) -> void:
	nipper = of


## `aloud` is for the few things that may be said while somebody rests. When he has just been touched his words stand over him,
## where the player is looking. The view stays, because he is mostly talking about something else that is to be seen.
func say(text: String, seconds := 0.0, aloud := false, over_him := false) -> void:
	if text == "":
		return
	var line := nipper._fill(text, nipper.idea)
	nipper._last = line
	var held := seconds if seconds > 0.0 else 2.8 + line.length() * 0.05
	var here := nipper.is_here()  # From up at home nobody hears him, so it is only to be read.
	game.hud.say(line, held, "Nipper" if here else "", aloud, Names.spans(line, nipper._names_in(nipper.idea)), _head_on_screen if over_him else Callable())
	if not here:
		return
	if game.hud.hushed and not aloud:
		return
	nipper._talking = minf(held, 0.5 + line.length() * 0.035)
	nipper.life.speak(nipper._talking)
	game.sound.play("chirp")


func _head_on_screen() -> Vector2:
	var at: Vector3 = nipper.body.global_transform * Vector3(0, 0.75, 0)
	if not nipper.body.is_visible_in_tree() or game.view.is_position_behind(at):
		return Vector2.INF
	var on: Vector2 = game.view.unproject_position(at)
	return on if game.get_viewport().get_visible_rect().grow(-8.0).has_point(on) else Vector2.INF


func later(text: String) -> void:
	nipper._queue.append(text)


## The same for something that is over there: not said any more once the player has gone up or down in the meantime. With
## `place`, nor once they have walked on from there.
func later_here(text: String, place := "") -> void:
	if not nipper.is_here():
		return
	if text not in nipper._queue:  # It is dropped by its words, so it must not wait there twice.
		nipper._queue.append(text)
	nipper._only_at[text] = [game.shore, place]


func _drop_what_is_past() -> void:
	for text: String in nipper._only_at.keys():
		if text not in nipper._queue:
			nipper._only_at.erase(text)
		elif game.shore != nipper._only_at[text][0] or nipper._only_at[text][1] not in ["", game.sim.here()]:
			nipper._queue.erase(text)
			nipper._only_at.erase(text)


func has_something_to_say() -> bool:
	return not nipper._queue.is_empty()


## For what can wait, such as small news from home. He never says it by himself: three dots over him say that there is
## something, and a touch on him brings it.
func sometime(text: String) -> void:
	if text not in nipper._small_news:
		nipper._small_news.append(text)


## Whether he has small news for whoever touches him. It is all about home, so he keeps it for there.
func has_news() -> bool:
	return not nipper._small_news.is_empty() and game.shore == null and nipper.body.visible and nipper.body.get_parent() == game.home and not game.travel.seated


## What he counts an idea as, once he has explained it. What others ask for is a new one each time.
func _name_of(of: Dictionary) -> String:
	return of.id + (" " + Hopes.id_of(game.sim.state.hope) if of.id == "hope_favour" else "")


func _was_told(name: String) -> bool:
	return game.sim.state.get("sayings", {}).has("told " + name)


## The player has heard of this now, from him or in what somebody else said, so he won't explain it unasked again.
func knows(name: String) -> void:
	if not _was_told(name):
		game.sim.state.get_or_add("sayings", {})["told " + name] = 1
		game.sim.dirty = true


func _is_early() -> bool:
	return int(game.sim.state.visit.number) < Nipper.EARLY


## Whether he has said enough by himself for now.
func _has_said_enough() -> bool:
	return not _is_early() and nipper._own.size() >= Nipper.MOST and nipper._time - float(nipper._own[-Nipper.MOST]) < Nipper.WINDOW


## Says something nobody asked for. The one way to do so from in here, so that it is counted.
func _say_unasked(text: String) -> void:
	say(text)
	nipper._own.append(nipper._time)
	nipper._own = nipper._own.slice(-Nipper.MOST)
	nipper._own_ends = nipper._time + nipper._talking


## Nobody has said anything for a while, so something small may show itself.
func has_been_quiet() -> bool:
	return nipper._hush > SMALL_NEWS


## Whether captions that come by themselves, such as for an animal nobody has met, have room. Touches are always answered.
func leaves_room() -> bool:
	return nipper._hush > Nipper.ROOM and (int(game.sim.state.visit.number) > 1 or game.sim.seen("met_crab"))


## Walks through making and planting the first time, one step as each is reached.
func _coach(dt: float) -> void:
	var sim: Sim = game.sim
	_beckon -= dt
	# How to get home, told once while there is still plenty to do, so that it is known before it is wanted.
	if game.mode == game.Mode.SHORE and sim.walked_in == "" and nipper.idea.get("id", "") == "gather" and int(nipper.idea.have) >= 2 and nipper._queue.is_empty() and not sim.seen("way_back") and nipper.is_here():
		sim.mark_seen("way_back")
		if int(sim.state.visit.number) < 3:
			later(game.words.nipper.way_back.format({"crab": game.sentence_name()}))
			knows("climb")
	var first: bool = not sim.seen("made") or not sim.seen("planted")
	if game.ideas_on and nipper.idea.get("at", "") == "satchel" and _beckon <= 0.0 and game.hud.satchel_shown() and not game.hands.busy():
		_beckon = 2.6
		game.hud.bump()
	if game.ideas_on and nipper.idea.get("at", "") == "build" and _beckon <= 0.0:
		_beckon = 2.6
		game.build.bump()
	var step := ""
	if first and game.ideas_on and not game.shore:
		if game.hud.cloth.open and game.satchel.mode in ["", "making"] and nipper.idea.get("id", "") in ["make", "plant", "unpack"]:
			step = "plant_open" if nipper.idea.id == "plant" else "make_open"
		elif game.hands.busy() and game.hands.carrying.how in ["made", "seed", "potted", "stored"]:
			step = "carry"
	if game.ideas_on and not sim.seen("helped") and not sim.seen("built") and not nipper._making().is_empty():
		step = "help"
	if step != nipper._step:
		if nipper._step in ["carry", "help"] and game.hud.toast_text() == _showing_how:  # Never what has been said since.
			game.hud.hush()
		nipper._step = step
		if step != "" and not sim.seen("how_%s_%d" % [step, HOW]):
			sim.mark_seen("how_%s_%d" % [step, 2 if sim.seen("how_%s_1" % step) else 1])
			_showing_how = nipper._fill(game.words.steps[step], nipper.idea)
			game.hud.say(_showing_how, 12.0, "Nipper")


func _talk(dt: float) -> void:
	# Somebody left between the first watering and the naming, or while the names were on the screen.
	if game.sim.state.crab.name == "" and nipper._calm >= 0.9 and game.mode == game.Mode.HOME and game.travel.untouched > 0.7:
		game.ask_name(later.bind(game.words.nipper.named), game.words.nipper.met_unnamed)
		return
	if nipper._may_ask_you():
		game.sim.mark_seen("asked_you")
		nipper._wonders = true
		_say_unasked(game.words.nipper.you_hint)
		return
	if nipper._may_tell_looks() and not _has_said_enough() and game.arrange.beside_me(LOOKS_FOR):
		game.sim.mark_seen("looks_told")
		_say_unasked(game.words.nipper.looks_hint)
		return
	if not game.ideas_on and nipper._queue.is_empty():
		return
	if game.sim.is_walking() and int(game.sim.state.crab.walks) == 0:
		nipper._first_ride(dt)
	if nipper._calm < 0.9:
		return
	_drop_what_is_past()
	if not nipper._queue.is_empty():
		if _has_said_enough():
			_keep_for_later()
		elif not nipper.is_here():
			nipper.come()
		elif nipper._time - nipper._own_ends > (GAP_EARLY if _is_early() else Nipper.GAP) and (nipper._hush > Nipper.BREATH or game.shore or _is_early()):
			_say_unasked(nipper._queue.pop_front())
		return
	if nipper._told > 0 or not game.ideas_on or nipper.idea.is_empty():
		return
	if nipper.stays_home() or nipper.idea.id in Nipper.SILENT or _was_told(_name_of(nipper.idea)):  # The line at the top is enough. He goes and stands by it.
		nipper._told = 1
		nipper.life.show_place()
		return
	if game.travel.untouched < 1.2 or _has_said_enough() or nipper._time - nipper._own_ends < (GAP_IDEA_EARLY if _is_early() else GAP_IDEA):
		return
	if game.travel.seated and not Nipper._from_seat(nipper.idea):  # First, how to get up.
		if not _was_told("stand"):
			knows("stand")
			_say_unasked(game.words.steps.stand)
		return
	nipper._told = 1
	knows(_name_of(nipper.idea))
	nipper.life.show_place()
	_say_unasked(nipper._fill(_from_here(game.words.guide[nipper.idea.id].say), nipper.idea))
	# The view comes round to it by itself. On a first visit it does so for the shell and the ring too.
	if nipper.idea.id == "ashore" or (int(game.sim.state.visit.number) < 2 and nipper.idea.get("at", "") in ["shell", "secret", "line"]):
		nipper.show_it()


## "By me" is no help from somebody behind the camera.
func _from_here(words: String) -> String:
	return game.words.nipper.far_off if game.shore and nipper.idea.get("at", "") == "pickup" and _head_on_screen() == Vector2.INF else words


## What there is no room for now. What is about something in sight is dropped, because it would make no sense by then.
func _keep_for_later() -> void:
	for text: String in nipper._queue:
		if not nipper._only_at.has(text):
			sometime(text)
	nipper._queue.clear()
	nipper._only_at.clear()
