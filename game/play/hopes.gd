class_name HopePlay
extends Node
## The page of everything there is to do, what its answers do, and a word from Nipper when something that was kept at the
## top of the screen has come true. The rules are in core/tasks.gd and core/hopes.gd.

const LEDGE_FROM := 16.0  ## Metres the view keeps from the middle of it.
var game: Node
var page: HopePage
var quest: QuestPage
var _meant := {}  ## What they chose to go to a beach for, until they are on one.
var _kept_below := false


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	game.sim.happened.connect(func(kind: String, hope: String) -> void:
		if kind == "hope" and game.words.hopes["true"].has(Hopes.kind_of(hope)):
			game.nipper.later(game.words.hopes["true"][Hopes.kind_of(hope)]))


## Whether there is a page to open yet: somebody has mentioned something, and it is one's own home.
func is_ready() -> bool:
	return not _on_it().is_empty()


## The same, with whether something on it has never been looked at: {ready, new}. For whoever shows both, because working it
## all out takes a moment in a home that has much on its mind.
func about() -> Dictionary:
	var all := _on_it()
	return {"ready": not all.is_empty(), "new": all.any(func(t: Dictionary) -> bool: return not t.done and Tasks.is_new(game.sim, t))}


func _on_it() -> Array:
	return Tasks.all(game.sim, game.words) if game.sim.seen("made") and not game.together.away.on() and not game.is_coming_in() else []


## With `offers`, or while Nipper asks for a choice, it opens at the two to choose from, which are at its foot.
func open_page(offers := false) -> void:
	offers = offers or game.nipper.idea.get("id", "") == "choose"
	game.sim.mark_seen("hopes")
	game.arrivals.know_all(true)
	game.hud.close()
	game.hud.note.open = false  # Or the tray it was opened from lies over whatever is shown from it.
	game.sound.effect("page", 1.0, 0.8)
	page = HopePage.new(game.crabs, game.hud._safe)
	game.crabs.book = page
	game.hud.show_page(page)
	if offers:
		page.go_to_offers()


## The page of a quest. `back` leads to the page it was opened from.
func open_quest(idea: Dictionary, back := Callable()) -> void:
	game.sim.mark_seen("read")
	game.hud.close()
	game.hud.note.open = false
	game.sound.effect("page", 1.0, 0.8)
	quest = QuestPage.new(game.crabs, game.hud._safe, idea, back)
	game.crabs.book = quest
	game.hud.show_page(quest)


## The page of what somebody needs, whether or not it is what is kept at the top.
func open_need(favour: String, back := Callable()) -> void:
	open_quest({"id": "hope_favour", "favour": favour, "at": "", "uid": -1, "have": 0, "need": 0, "words": {"line": Favours.line_of(favour)}, "names": {}}, back)


## What the large button on it says and does: {answer, go}, or an empty answer while it is still to be worked out where to go.
func way_of(idea: Dictionary) -> Dictionary:
	var go := func() -> void:
		game.crabs.close_book()
		game.nipper.go_to_it(game.nipper._key(idea))
	var need := Quests.need_of(game.sim, idea)
	if need != "":  # There is nowhere to go before it is done, and each step says how.
		var to := _way_to_whoever(need)
		return _way(game.words.quest.see.format({"who": Folk.called(Favours.all()[need].who, game.sim)}), func() -> void:
			game.crabs.close_book()
			to.go.call()) if to.answer != "" else (_way("", Callable(), to.says) if to.says != "" or not game.ideas_on or game.sim.state.hope == "favour:" + need else _way(game.words.mind.keep, keep.bind("favour:" + need)))
	if game.words.guide[idea.id].has("go"):
		return _way(game.words.guide[idea.id].go, go)
	if idea.at == "beach":
		return _way(game.words.mind.go.format({"place": game.content.place_in(game.sim.state.crab.place)}), go)
	return _way(game.words.quest.there, go) if game.nipper.help_with(idea.id) == Quests.Help.TOLD else _way()


## From its line in the page In mind, and back to that.
func _read(task: Dictionary) -> void:
	var idea: Dictionary = game.nipper.idea_of(_idea_for(task))
	var back := func() -> void:
		game.crabs.close_book()
		open_page()
		page.unroll(task.id)
	if idea.is_empty() and not Quests.has_steps(task.id):
		return
	game.crabs.close_book()
	if Quests.has_steps(task.id):
		open_need(task.id, back)
	else:
		open_quest(idea, back)


# --- What can be done about one from the page -------------------------------------------------------------------------


## {answer, go, says}: what the answer under its steps is called and does, and a line to read, mostly where there is none.
## `beside` is a second answer of the same kind, if there is one.
func way_to(task: Dictionary) -> Dictionary:
	var sim: Sim = game.sim
	if task.pin != "" and not game.ideas_on:  # There is no line at the top to keep it in.
		return _way() if not task.pin.begins_with("favour:") else _way_for(task)
	if task.pin != "":
		var top := _to_top(task)
		var to := _way_for(task) if task.pin.begins_with("favour:") else _way()
		if to.answer == "":
			top.says = to.says
			return top
		to.beside = top  # Taking it there comes first, and the line at the top is for later.
		return to
	if task.get("id", "").begins_with("news_") and task.note == "" and game.neighbours.manner(task.id.trim_prefix("news_")) == "talks":
		return _way("", Callable(), game.words.mind.named.later)  # They were asked to keep it for another day.
	if task.get("id", "").begins_with("news_") and task.steps.size() == 1:  # As from their page in Who's who, which knows where they are at this hour.
		var one: Dictionary = game.known.seek.one_of(task.id.trim_prefix("news_"))
		if not one.is_empty():
			var way: Dictionary = game.known.seek.way_to(one)
			return _way(way.answer, game.known.seek.go_to.bind(one), way.says if way.answer == "" else "")
	if task.get("id", "") == "ledge":
		return _way("", Callable(), game.words.mind.from_home) if sim.ashore else _way(game.words.mind.show, _show_ledge)
	var idea: String = Tasks.next_step(task).get("idea", "") if not task.has("to") else ""
	if idea == "rest":  # All of it is there, and they come by themselves.
		return _way()
	if idea == "hook" and sim.ashore and sim.state.crab.place == task.place:
		return _way("", Callable(), game.words.mind.from_home)
	var place: String = task.get("to", task.place)
	var named: String = game.content.place_in(place) if game.content.places.has(place) else ""
	var stop := Tasks.landing(game.content, task)
	if Quests.is_one(game.words, game.nipper.idea_of(_idea_for(task)).get("id", "")):
		return _way(game.words.quest.more, _read.bind(task))
	if stop != "" and sim.ashore and place == sim.here() or _idea_for(task) != "":
		return _way(game.words.mind.show, _show.bind(task))
	if stop == "":
		return _way()
	if sim.ashore and stop == sim.state.crab.place and not _tiles_of(place).is_empty():
		return _way(game.words.mind.go.format({"place": named}), _walk_over.bind(place, task))
	if sim.ashore:
		return _way("", Callable(), game.words.mind.at.format({"place": named}))
	if game.crab_is_moving():
		return _way("", Callable(), game.words.mind.going.format({"crab": game.crab_name()}))
	return _way(game.words.mind.go.format({"place": named}), _go.bind(stop, task))


func _to_top(task: Dictionary) -> Dictionary:
	return _way(game.words.hopes.let_go, let_go) if game.sim.state.hope == task.pin else _way(game.words.mind.keep if game.ideas_on else game.words.mind.keep_quietly, keep.bind(task.pin))


## To whoever asked, or to read about it while there is something to do for them first.
func _way_for(task: Dictionary) -> Dictionary:
	var to := _way_to_whoever(Hopes.id_of(task.pin))
	return _way(game.words.quest.more, _read.bind(task)) if to.answer == "" and to.says == "" and Quests.has_steps(task.id) else to


## To whoever is waiting for this, once it is done or in the satchel.
func _way_to_whoever(favour: String) -> Dictionary:
	var f := Hopes.favour(game.sim, favour)
	var one: Dictionary = game.known.seek.one_of(f.who) if not f.is_empty() and (Favours.all()[favour].has("to") or Favours.is_met(game.sim, favour)) else {}
	if one.is_empty():
		return _way()
	var way: Dictionary = game.known.seek.way_to(one)
	return _way(way.answer, game.known.seek.go_to.bind(one), way.says if way.answer == "" else "")


func _way(answer := "", go := Callable(), says := "") -> Dictionary:
	return {"answer": answer, "go": go, "says": says}


## It shows at once. If it can't be done where they are, that is said, or it would look as if nothing had come of it.
func keep(hope: String) -> void:
	Hopes.pick(game.sim, hope)
	if not game.ideas_on and is_instance_valid(page):  # There is no line at the top then, so it is seen to be kept here.
		page.show_kinds()
		return
	if game.hud.note.tucked:  # They asked for it there, so the line comes out again.
		game.hud.note.tucked = false
		game._keep_option("tucked", false)
	game.crabs.close_book()
	_kept_below = false
	if game.nipper.put_first(Hopes.now(game.sim)):
		return
	_kept_below = game.sim.ashore
	game.hud.say(game.words.mind.kept_below if game.sim.ashore else game.words.mind.kept_later, 5.0)


## Whether something was kept while they were down on a beach. It is only asked once, back at home.
func kept_below() -> bool:
	var was := _kept_below
	_kept_below = false
	return was


func let_go() -> void:
	Hopes.pick(game.sim, "")
	if is_instance_valid(page):
		page.show_kinds()


## The key of the idea of Nipper's that shows the way to the next step just now, or "".
func _idea_for(task: Dictionary) -> String:
	if task.has("to"):  # He has one idea for all the places nobody has seen, and it may be about another.
		return ""
	var ids: Array = task.steps.filter(func(s: Dictionary) -> bool: return not s.done and s.idea != "").map(func(s: Dictionary) -> String: return s.idea)
	return game.nipper.key_of(ids)


## The bare shell, all of it.
func _show_ledge() -> void:
	game.crabs.close_book()
	if game.rooms.on():
		await game.rooms.leave()
	var id := Ledge.at(game.sim.state)
	if id != "":
		game.showing.place(game.ledge._middle.bind(id), LEDGE_FROM)


func _show(task: Dictionary) -> void:
	game.crabs.close_book()
	if game.rooms.on():  # Nipper and all he can point at are in the garden.
		await game.rooms.leave()
		if game.rooms.on() or game.mode != game.Mode.HOME:
			return
	var key := _idea_for(task)
	if Quests.is_one(game.words, game.nipper.idea_of(key).get("id", "")):  # They have only just got here. It goes to the top, and is theirs to work out.
		game.nipper.put_first(game.nipper.idea_of(key))
	elif key != "":
		game.nipper.choose(key)
		_close_to(game.nipper.idea)
	else:
		game.nipper.say(game.words.mind.look)


## The view goes in to what is meant as well, if that stands in the garden. Nipper only turns to it, and the player only sets
## off for it, so something in plain sight seemed not to be shown at all. What hangs outside the garden is turned to.
func _close_to(idea: Dictionary) -> void:
	if game.mode != game.Mode.HOME or game.hud.is_open() or game.close.is_on():
		return
	match idea.get("at", ""):
		"thing":
			game.showing.thing(int(idea.uid))
		"doorstep":
			game.showing.place(func() -> Vector3: return game.home.to_global(game.stories.step_at()))
		"kin":  # It may walk on. When it is about something else by then, the view stays where it was.
			var key: String = game.nipper._key(idea)
			game.showing.place(func() -> Vector3:
				return game.home.to_global(game.nipper._middle(game.nipper._goal_tile()) + Vector3(0, 0.3, 0)) if game.nipper._key(game.nipper.idea) == key else game.showing.last())


## What they came down here for, as the key of the idea that shows the way to it, or "". It is only asked once.
func came_for() -> String:
	var key := "" if _meant.is_empty() else _idea_for(_meant)
	_meant = {}
	return key


func _go(stop: String, task := {}) -> void:
	_meant = task
	game.crabs.close_book()
	if stop == game.sim.state.crab.place:
		game.ashore.go_down()
	elif not game.travel.seated:
		game.travel.go_and_show(stop)
	elif not game.travel.busy:
		game.travel._show(stop)


## Where to stand in a place that can be reached on foot from this beach, a step or more in from its edge.
func _tiles_of(place: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var from: Vector2i = Shore.ORIGIN.get(place, Vector2i.ZERO)
	for x in Shore.SIZE:
		for y in range(1, Shore.SIZE - 1):
			var tile := from + Vector2i(x, y)
			if game.shore and game.shore.can_walk(tile):
				out.append(tile)
	return out


## Up behind the beach, or back down to it, and then to what they came for.
func _walk_over(place: String, task: Dictionary) -> void:
	game.crabs.close_book()
	game.sound.play("step")
	game.walker.go(_tiles_of(place), false, func() -> void:
		await get_tree().create_timer(0.6).timeout  # Until Nipper has seen where they are.
		if game.sim.ashore and game.sim.here() == place and not game.hud.is_open() and not game.walker.is_walking() and _idea_for(task) != "":
			_show(task))
