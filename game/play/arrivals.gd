class_name Arrivals
extends Node
## How something new to do arrives, so that nobody finds a line at the top of the screen and wonders where it came from. A
## small sign (ui/arrival.gd) comes up out of whoever brought it up and goes to where it is kept. What Nipper has noticed
## goes to the line at the top, which waits for it. What somebody asks for in a talk goes to the satchel, where In mind is,
## once the talk is over.
##
## Only what is on the page In mind is news. Watering, picking and the like are not, and neither is what Nipper merely
## suggests. Each arrives once, a step at a time, saved as "got:..." among the steps that have been seen. Whatever a home
## from before this already had doesn't arrive again.

const GOT := "got:"
const FIRST := "got:first"  ## The question of the first hour, once it has come. It is large, and then stands in the line.
const NO_NEWS := ["terrace", "more_shell", "shell_walk", "see", "rest", "kin_water", "kin_food", "kin_stroke", "young_warm"]  ## On the page, but looking after somebody or a suggestion.
const ASKED := ["do_", "find_"]  ## How the ids of tasks begin that come out of a talk with somebody who has a name.
const CALM := 0.35  ## Seconds of quiet before one comes.
const PATIENCE := 12.0  ## Seconds it lets Nipper finish what else he has to say.
const MOST := 2  ## From one talk.

var game: Node
var sign := Arrival.new()
var _next := {}  ## The one for the line at the top that is waiting for a calm moment: {got, key, row, over, who}.
var _asked: Array[Dictionary] = []  ## The same for the satchel.
var _now := {}  ## The one that shows.
var _waited := 0.0
var _talked := false
var _speaker: Node3D
var _called := ""
var _key := ""  ## The idea it was last asked about, and what it said.
var _got := ""


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	game.hud.lay_over_cloth(sign)
	sign.leaving.connect(_on_leaving)
	sign.gone.connect(func() -> void: _now = {})


## A home has been opened. One that was lived in before there were any of these has heard of all it knows.
func begin() -> void:
	_next = {}
	_asked.clear()
	_now = {}
	_key = ""
	_talked = false
	sign.drop()
	if not game.sim.seen("got") and (game.sim.seen("made") or int(game.sim.state.visit.number) > 1):
		game.sim.mark_seen("got")
		know_all()
	if not game.sim.seen(FIRST) and (game.sim.seen("made") or int(game.sim.state.visit.number) > 1):
		game.sim.mark_seen(FIRST)


## Everything there is to do has been seen, on the page or before. A look at the page isn't being told about an animal,
## though: one that Nipper hasn't spoken of yet still arrives, and asks for nothing until then.
func know_all(on_page := false) -> void:
	for task: Dictionary in Tasks.open(game.sim, game.words):
		if on_page and task.id.begins_with("animal_"):
			continue
		game.sim.mark_seen(_name_of(task))
		for step: Dictionary in task.steps:
			if step.idea != "" and not step.done:
				game.sim.mark_seen(GOT + task.id + ":" + step.idea)
	_key = ""


static func _name_of(task: Dictionary) -> String:
	return GOT + task.id


## What it is saved as if this idea of Nipper's is a step of something on the page that has not arrived yet, or "".
func _news(idea: Dictionary) -> String:
	if idea.id in NO_NEWS or idea.id.begins_with("hope_"):  # Those they chose themselves.
		return ""
	var id: String = Nipper.LEADS_TO.get(idea.id, idea.id)  # On the beach it goes by another name.
	for task: Dictionary in Tasks.open(game.sim, game.words):
		if task.steps.any(func(s: Dictionary) -> bool: return not s.done and s.idea == id):
			var got: String = GOT + task.id + ":" + id
			return "" if game.sim.seen(got) else got
	return ""


## The first quest of a new home: the question that the first hour is about, as soon as there is one. Nobody noticed the line at
## the top before they had seen something go into it.
func _first() -> Dictionary:
	if not Story.on or game.sim.seen(FIRST) or not game.ideas_on or Story.part(game.sim) != 0:
		return {}
	var task := Story.task(game.sim)
	var step := Tasks.next_step(task) if not task.is_empty() else {}
	return {"got": FIRST, "key": "first", "idea": step.get("idea", ""), "over": game.words.mind.wondered, "who": null, "row": {"text": task.title, "names": [], "kind": task.kind}} if not step.is_empty() else {}


## Whether this idea is news that has still to arrive. Until then it isn't at the top of the screen.
func holds(idea: Dictionary, key: String) -> bool:
	if not game.ideas_on or game.mode not in [game.Mode.HOME, game.Mode.SHORE, game.Mode.PROW, game.Mode.MOVING]:
		return false
	if key != _key:
		_key = key
		_got = _news(idea)
		_next = {}
		_waited = 0.0
	if _got == "" or game.sim.seen(_got):
		return false
	if _next.is_empty() and _now.get("got", "") != _got:
		_next = {"got": _got, "key": key, "idea": idea, "row": game.nipper.row_of(idea)}
		_next.merge(_from_whom(idea))
	return true


## Somebody has just been told about this in words, or has picked it themselves.
func know(idea: Dictionary) -> void:
	var got := _news(idea)
	if got != "":
		game.sim.mark_seen(got)
	_next = {}


## Whether one is on the screen, so that nobody talks over it.
func is_showing() -> bool:
	return sign.is_on()


func step(dt: float) -> void:
	sign.still = game.less_motion()
	if game.mode == game.Mode.HOME and not game.sim.seen("got"):  # A new home, once somebody is up and about in it. Until then it holds nothing.
		game.sim.mark_seen("got")
	_listen()
	var quiet: bool = game.mode in [game.Mode.HOME, game.Mode.SHORE] and not game.hud.is_open() and not game.story_play.is_busy() and not game.hud.cloth.open \
			and not game.hud.framing and not game.build.on and not game.rooms.on()
	if sign.is_on():
		if not quiet:
			sign.drop()
		sign.step(dt)
		return
	var first := _first() if quiet else {}
	if not quiet or game.quiet.hushes() or _next.is_empty() and _asked.is_empty() and first.is_empty():
		return
	_waited += dt
	if game.hud.toast_text() != "" or game.nipper.calm_for() < CALM or game.nipper.has_something_to_say() and _waited < PATIENCE:
		return
	if not first.is_empty():
		_show(first)
	elif not _asked.is_empty():
		var one: Dictionary = _asked.pop_front()
		for task: Dictionary in Tasks.open(game.sim, game.words):  # It may have been done in the meantime, in a room for one, or have come a step further.
			if _name_of(task) == one.got:
				one.row.text = Tasks.next_step(task).get("text", one.row.text)
				_show(one)
				return
		game.sim.mark_seen(one.got)
	elif _next.key == game.nipper.key_now():
		var next := _next
		_next = {}
		if _news(next.idea) == next.got:  # Done in the meantime, in a room for one, it isn't news any more.
			_show(next)


func _show(what: Dictionary) -> void:
	_now = what
	_waited = 0.0
	var from := _on_screen(what.get("who"))
	if what.get("who") == null:
		from = _on_screen(game.nipper.body)
		game.nipper.points_out()
	var to: Vector2 = game.hud.note.middle() if what.has("key") else game.hud.satchel.position + game.hud.satchel.size * 0.5
	sign.bring(what.row, what.over, from, to, game.hud._safe.x + 91.0, what.got == FIRST)
	game.sound.effect("note", 1.0, 0.45)
	create_tween().tween_callback(func() -> void: game.sound.effect("note", 1.335, 0.45)).set_delay(0.16)
	game.buzz(0.2)


func _on_leaving() -> void:
	if _now.is_empty():
		return
	game.sim.mark_seen(_now.got)
	if _now.got == FIRST:  # The line is about it from now on, and about nothing else that happens to be at hand.
		game.hud.note.land()
		game.nipper.choose_idea(_now.idea)
	elif _now.has("key"):
		game.hud.note.land()
		game.nipper.show_line()
	else:
		game.hud.bump()


func has(at: Vector2) -> bool:
	return sign.has(at)


## A touch on it does what a touch on the line would, or opens the page it is on.
func tap() -> void:
	var what := _now
	sign.hurry()
	sign.step(0.0)
	if what.get("got", "") == FIRST:
		game.nipper.touched_line()
	elif what.has("key"):
		game.nipper.touched(what.key)
	elif game.hopes.is_ready():
		game.hopes.open_page()


# --- Who brought it up ------------------------------------------------------------------------------------------------


func _on_screen(who: Variant) -> Vector2:
	if not is_instance_valid(who) or not who is Node3D or not who.is_visible_in_tree():
		return Vector2.INF
	var at: Vector3 = who.global_position + Vector3(0, 0.6, 0)
	if game.view.is_position_behind(at):
		return Vector2.INF
	var on: Vector2 = game.view.unproject_position(at)
	return on if game.get_viewport().get_visible_rect().has_point(on) else Vector2.INF


## {over, who}: the small words over it, and somebody who can be seen, or null for Nipper.
func _from_whom(idea: Dictionary) -> Dictionary:
	var said: Dictionary = game.words.mind.got
	var by: String = said.by.get(idea.id, Folk.gave(game.sim, idea.id))
	if by != "":
		return {"over": said.told.format({"who": Named.about(by).name if by in Named.all() else Folk.name_of(by, game.sim).get_slice(",", 0)}), "who": game.shore.people.get(by) if game.shore else null}
	if Guide.MET_AT.has(idea.id) and game.sim.been_to(Guide.MET_AT[idea.id]):
		return {"over": game.words.mind.from.format({"place": game.content.place_in(Guide.MET_AT[idea.id])}), "who": null}
	return {"over": said.nipper, "who": null}


## Hears who is talking. When it is over, whatever they have asked for arrives.
func _listen() -> void:
	if game.close.is_on():
		_talked = true
		_speaker = game.close.node
		_called = game.close.talks_to.get_slice(",", 0)
	elif _talked and not game.hud.is_open():  # A question may still be open after the last words.
		_talked = false
		var over: String = game.words.mind.got.asked.format({"who": _called}) if _called != "" else game.words.mind.got.new
		for task: Dictionary in Tasks.open(game.sim, game.words):
			if not _is_asked(task) or game.sim.seen(_name_of(task)):
				continue
			if _asked.size() >= MOST:
				game.sim.mark_seen(_name_of(task))
				continue
			var step := Tasks.next_step(task)
			var text: String = step.text
			var begins := Folk.gave(game.sim, task.id) != ""  # They only mentioned it, and it needn't come again at the top of the screen.
			if begins:
				game.sim.mark_seen("%s:%s" % [_name_of(task), step.idea])
			_asked.append({"got": _name_of(task), "over": game.words.mind.got.told.format({"who": _called}) if begins and _called != "" else over, "who": _speaker if is_instance_valid(_speaker) else null,
				"row": {"text": text, "names": [], "kind": task.kind}})


func _is_asked(task: Dictionary) -> bool:
	return Folk.gave(game.sim, task.id) != "" or task.pin.begins_with("favour:") and not Favours.is_lost(task.id) or ASKED.any(func(p: String) -> bool: return task.id.begins_with(p))
