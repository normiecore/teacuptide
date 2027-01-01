class_name HopePlay
extends Node
## The page of everything there is to do, what its answers do, and a word from Nipper when something that was kept at the
## top of the screen has come true. The rules are in core/tasks.gd and core/hopes.gd.

const LEDGE_FROM := 16.0  ## Metres the view keeps from the middle of it.
var game: Node
var page: HopePage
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
	return _may_be_read() and Tasks.has_any(game.sim, game.words)


## The same, with whether something on it has never been looked at: {ready, new}. For whoever shows both, because working it
## all out takes a moment in a home that has much on its mind.
func about() -> Dictionary:
	var all := _on_it()
	return {"ready": not all.is_empty(), "new": all.any(func(t: Dictionary) -> bool: return not t.done and Tasks.is_new(game.sim, t))}


func _on_it() -> Array:
	return Tasks.all(game.sim, game.words) if _may_be_read() else []


func _may_be_read() -> bool:
	return game.sim.seen("made") and not game.together.away.on() and not game.is_coming_in()


## The list, open at what is at hand. With `offers`, or while Nipper asks for a choice, it opens at the two to choose from.
func open_page(offers := false) -> void:
	offers = offers or game.nipper.idea.get("id", "") == "choose"
	open_list({} if offers else game.nipper.at_hand(), Callable(), not offers)
	if offers:
		page.go_to_offers()


## The list, with this one first and its steps under it. `back` leads to the page it was opened from.
func open_list(first := {}, back := Callable(), by_line := false) -> void:
	game.sim.mark_seen("hopes")
	if not first.is_empty():
		game.sim.mark_seen("read")
	game.arrivals.know_all(true)
	game.hud.close()
	if is_instance_valid(game.crabs.book):  # Opened from another page, that one would stay under it for good.
		game.crabs.book.queue_free()
	game.sound.effect("page", 1.0, 0.8)
	page = HopePage.new(game.crabs, game.hud._safe, first, back, by_line)
	game.crabs.book = page
	game.hud.show_page(page)


## The list at one of them, by its id.
func open_at(task: String, back := Callable()) -> void:
	for each: Dictionary in Tasks.all(game.sim, game.words):
		if each.id == task:
			open_list(each, back)
			return
	open_page()


## What the large button under a quest says and does: {answer, go}, or an empty answer while it is still to be worked out where to go.
func way_of(idea: Dictionary) -> Dictionary:
	var go := func() -> void:
		game.crabs.close_book()
		game.nipper.go_to_it(game.nipper._key(idea))
	if idea.id == "hope_lost":  # Whose it is comes last, and then the way to them.
		return _way_to_whoever(Hopes.id_of(game.sim.state.hope)) if game.nipper.help_with(idea.id) == Quests.Help.TOLD else _way()
	var need := Quests.need_of(game.sim, idea)
	if need != "":  # To where the next step is done, or to whoever asked. Each step at home says how.
		return _way_for_favour(need)
	if idea.at in ["beach", "face", "crab"]:  # It is somewhere else, and the idea only says how they get away from here.
		var beyond := _way_to_step(idea.id)
		if beyond.answer != "":
			return beyond
	if game.words.guide[idea.id].has("go"):
		return _way(game.words.guide[idea.id].go, go)
	if idea.at == "beach":
		return _way(game.words.mind.go.format({"place": game.content.place_in(game.sim.state.crab.place)}), go)
	return _way(game.words.quest.there, go) if game.nipper.help_with(idea.id) == Quests.Help.TOLD and idea.at != "player" else _way()


## The same for an idea that is no puzzle: there it is walked to, and anywhere else it is shown.
func way_at_hand(idea: Dictionary) -> Dictionary:
	if Quests.has_page(game.sim, game.words, idea):
		return way_of(idea)
	var go := func() -> void:
		game.crabs.close_book()
		game.nipper.go_to_it(game.nipper._key(idea))
	var lacks: String = StoryJobs.missing_at(game.sim, idea.id)
	if lacks != "" and lacks != game.sim.here():
		return _way_there(lacks, {})
	if idea.at in ["beach", "face", "crab"]:  # It is somewhere else, and the idea only says how they get away from here.
		var beyond := _way_to_step(idea.id)
		if beyond.answer != "":
			return beyond
	if idea.at == "beach":
		return _way(game.words.mind.go.format({"place": game.content.place_in(game.sim.state.crab.place)}), go)
	return _way(game.words.quest.there if game.nipper.can_walk_to(idea.at) else game.words.mind.show, go)


## To where a step of the story is, in whichever task it stands. An empty answer if it is at home, or no step of one.
func _way_to_step(idea: String) -> Dictionary:
	if Story.on:
		for task: Dictionary in Tasks.open(game.sim, game.words):
			if not task.has("question") and not Story.leads(idea):
				continue
			for step: Dictionary in task.steps:
				if step.done or step.get("idea", "") != idea:
					continue
				if step.get("at", "") == Tasks.FAR and step.has("to"):
					return _way_beyond(step.to, task)
				var place: String = Tasks.leads_to(game.sim, task, idea).place
				return _way_there(place, task) if place != "" else _way()
	return _way()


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
	var next := Tasks.next_step(task)
	if next.get("at", "") == Tasks.FAR and next.has("to"):  # The main story goes on somewhere new. It is gone to, and not named.
		return _way_beyond(next.to, task)
	var place: String = Tasks.leads_to(sim, task).place
	var stop: String = Tasks.landing(game.content, task) if place == "" else game.content.landing_of(place)  # The step's own, where that is known.
	var lacks: String = StoryJobs.missing_at(sim, idea)
	if lacks != "" and lacks != sim.here():
		return _way_there(lacks, {})
	if (idea.begins_with(StoryJobs.IDEA) or task.has("question")) and place in ["", "home"] and sim.ashore:
		return _way("", Callable(), game.words.mind.from_home)
	var puzzle: Dictionary = game.nipper.idea_of(_idea_for(task))
	if Story.leads(puzzle.get("id", "")) and puzzle.at in ["beach", "face", "crab"]:  # The line has the story's next step also while it is somewhere else.
		return _way_there(Tasks.leads_to(sim, task, puzzle.id).place, task)
	if Quests.is_one(game.words, puzzle.get("id", "")):
		return way_of(puzzle)
	if stop != "" and sim.ashore and place == sim.here() or _idea_for(task) != "":
		return _way(game.words.mind.show, _show.bind(task))
	return _way_there(place, task) if stop != "" else _way()


## To a place that nobody has been to, so its name isn't said.
func _way_beyond(place: String, task: Dictionary) -> Dictionary:
	if game.crab_is_moving():
		return _way("", Callable(), game.words.mind.going.format({"crab": game.crab_name()}))
	var here: String = game.sim.state.crab.place
	var stop: String = game.content.landing_of(place)
	if stop != here and stop not in game.sim.can_go():  # One beach nearer, then.
		stop = game.content.way_to(here, stop)
		place = stop
	if game.together.away.on() or stop != here and stop not in game.sim.can_go():
		return _way()
	return _way(game.words.quest.there, _go.bind(place, task))


## To a place, from wherever they are now.
func _way_there(place: String, task: Dictionary) -> Dictionary:
	var sim: Sim = game.sim
	if place in ["", "home"]:
		return _way("", Callable(), game.words.mind.from_home) if sim.ashore else _way()
	var named: String = game.content.place_in(place)
	var stop: String = game.content.landing_of(place)
	if sim.ashore and not game.together.away.on() and (not _tiles_of(place).is_empty() if stop == sim.state.crab.place else stop in sim.can_go()):
		return _way(game.words.mind.go.format({"place": named}), _go.bind(place, task))
	if sim.ashore:
		return _way("", Callable(), game.words.mind.at.format({"place": named}))
	if game.crab_is_moving():
		return _way("", Callable(), game.words.mind.going.format({"crab": game.crab_name()}))
	return _way(game.words.mind.go.format({"place": named}), _go.bind(place, task))


func _to_top(task: Dictionary) -> Dictionary:
	return (_way(game.words.hopes.let_go, let_go) if game.sim.state.hope == task.pin else _way(game.words.mind.keep if game.ideas_on else game.words.mind.keep_quietly, keep.bind(task.pin))).merged({"main": false})


## To whoever asked. While there is something to do for them first there is nowhere to go, and each step says how.
func _way_for(task: Dictionary) -> Dictionary:
	var id := Hopes.id_of(task.pin)
	if Quests.is_lost(id) and game.nipper.help_with("hope_lost") < Quests.Help.TOLD:
		return _way()
	return _way_for_favour(id)


func _way_for_favour(id: String) -> Dictionary:
	var to := _way_to_whoever(id)
	if to.answer != "":
		return _way(game.words.quest.see.format({"who": Folk.called(Favours.all()[id].get("to", Favours.all()[id].who), game.sim)}), func() -> void:
			game.crabs.close_book()
			to.go.call())
	if Favours.is_met(game.sim, id) or Favours.all()[id].has("to"):
		return to
	for task: Dictionary in Tasks.open(game.sim, game.words):
		if task.id == id:
			var place: String = Tasks.leads_to(game.sim, task).place
			if place != "" and not (game.sim.ashore and game.sim.here() == place):
				return _way_there(place, task)
	return _way()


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
		close_to_ground(id)


## All sides that are to be had, or only this one.
func close_to_ground(id: String) -> void:
	var sides: Array = Ledge.sides(game.sim) if Ledge.is_budding(game.sim.state) else [id]
	if sides.is_empty():  # With the story the crab grows by itself, and no side is asked about.
		return
	game.showing.place(func() -> Vector3: return sides.map(game.ledge.middle).reduce(func(a: Vector3, b: Vector3) -> Vector3: return a + b) / sides.size(), LEDGE_FROM)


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
	elif not game.story_play.walks_up(task):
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
		"crust":
			close_to_ground(idea.level)
		"kin":  # It may walk on. When it is about something else by then, the view stays where it was.
			var key: String = game.nipper._key(idea)
			game.showing.place(func() -> Vector3:
				return game.kin.stands() + Vector3(0, 0.3, 0) if game.nipper._key(game.nipper.idea) == key else game.showing.last())


## What they came down here for, as the key of the idea that shows the way to it, or "". It is only asked once.
func came_for() -> String:
	var key := "" if _meant.is_empty() else _idea_for(_meant)
	_meant = {}
	return key


## All the way to a place, also one behind a beach. On the beach itself came_for() says what it was about.
func _go(place: String, task := {}) -> void:
	_meant = task
	game.crabs.close_book()
	game.travel.go_to_place(place, _arrived.bind(place, task) if place != game.content.landing_of(place) else Callable())


func _arrived(place: String, task: Dictionary) -> void:
	await get_tree().create_timer(0.6).timeout  # Until Nipper has seen where they are.
	if not task.is_empty() and game.sim.ashore and game.sim.here() == place and not game.hud.is_open() and not game.walker.is_walking() and _idea_for(task) != "":
		_show(task)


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
