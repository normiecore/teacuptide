class_name NamedTalk
extends Node
## Talking to the animals with a name. What they say and how far their stories have come is in core/named.gd, and the
## closer view is play/close_up.gd. Whoever draws them calls talk() when one is touched, and adds a function to `cast` that
## takes an id and gives the node of that animal if it is about, or null. That is also how it is known who can chime in, and
## who gets the small bubble with dots (play/beckon.gd).

var game: Node
var cast: Array[Callable] = []
var bringing := Bringing.new(null)  ## Plants given to them.
var answers := {}  ## What somebody says next, whatever else they may have to say: {id: lines}.
var talking_to := ""  ## Whoever has the player's attention: they stay where they are until this is "" again.
const LET_BE := 90.0  ## Seconds.
var _another_day := {}  ## When the player said they would rather hear it another day, by who had asked.
var _home := ""  ## The home they said it in.
var _before := {}  ## How often somebody who won't talk yet was touched, so that they don't do the same thing twice running.


func _init(main: Node) -> void:
	game = main
	bringing.game = main


func build() -> void:
	game.beckon.asks.append(about)
	game.close.also.append(bringing.offer)


## Where somebody is, if they are about and in sight.
func node_of(id: String) -> Node3D:
	for each in cast:
		var there: Variant = each.call(id)
		if is_instance_valid(there) and there is Node3D and there.is_visible_in_tree():
			return there
	return null


## For Beckon: everybody who is here, and whether they have something new to say.
func about() -> Array:
	var out := []
	for id: String in Named.all():
		var there := node_of(id)
		if there:
			out.append({"node": there, "new": manner(id) == "news" or game.story_play.waits(id), "who": id, "touch": game.known.seek.up_to.bind(there, talk.bind(id, there))})
	return out


## As Named.manner, but somebody who was asked to wait for another day has only their usual talk until then.
func manner(id: String) -> String:
	var now: float = game.clock.now()
	var out := StrandNight.manner(game.sim, id, now)
	return "talks" if out == "news" and _is_put_off(id, now) else out


func _is_put_off(id: String, now: float) -> bool:
	if _home != str(game.sim.state.save_id):  # Another home was opened, where nobody has been asked.
		_home = str(game.sim.state.save_id)
		_another_day.clear()
	if Story.on:  # The story waits for nobody's night. They are left alone for a moment, and then it is offered again.
		return _another_day.has(id) and now - _another_day[id] < LET_BE
	return _another_day.has(id) and Named.nights(game.sim, _another_day[id], now) < 1


## Somebody was touched. Gives whether they had anything to say or do.
func talk(id: String, node: Node3D) -> bool:
	if not answers.has(id) and game.story_play.talk(id, node):
		return true
	if answers.has(id):
		_say(id, node, answers[id])
		answers.erase(id)
		return true
	var now: float = game.clock.now()
	var next := {}
	match manner(id):
		"":
			return false
		"not_yet":
			var does: Array = Named.about(id).before
			_say(id, node, [does[int(_before.get(id, 0)) % does.size()]])
			_before[id] = int(_before.get(id, 0)) + 1
			return true
		"news":
			if _take_back(id, node):
				return true
			next = Named.ready(game.sim, id, now)
		"talks":  # Somebody who still lies there hurt asks again, and doesn't pass the time of day.
			if _is_put_off(id, now) and not StrandNight.stands_by(game.sim, id) and Named.ready(game.sim, id, now).get("scene", false):
				next = Named.ready(game.sim, id, now)
	if next.is_empty():
		return _small_talk(id, node)
	if next.id == "met":
		game.story_play.introduces.first(id, node, _begin.bind(id, node, next))
	else:
		_begin(id, node, next)
	return true


func _begin(id: String, node: Node3D, next: Dictionary) -> void:
	if next.get("tender", "") != "":
		_say(id, node, [next.tender], func() -> void:
			game.hud.open_choice(Named.about(id).name, [["Go on", _tell.bind(id, node, next)], ["Another day", func() -> void:
				_another_day[id] = game.clock.now()
				game.hud.close()]], game.hud.close))
	else:
		_tell(id, node, next)


## What the sea brought and the player mended, if it is theirs and in the satchel.
func _take_back(id: String, node: Node3D) -> bool:
	var parcel := Favours.parcel_for(game.sim, id)
	if parcel == "":
		return false
	_say(id, node, Favours.all()[parcel].take, func() -> void:
		var got := Favours.finish(game.sim, parcel, game.clock.now())
		Named.share(game.sim, id, game.clock.now())
		game.hud.close()
		game.islanders._hand_over(id, got, node if is_instance_valid(node) else null)
		game.save())
	return true


func _small_talk(id: String, node: Node3D) -> bool:
	var here := bringing.place_of(id)
	var since := Brought.news(game.sim, id, here, game.clock.now())
	if not since.is_empty():
		Brought.heard(game.sim, id)
		Named.share(game.sim, id, game.clock.now())
		_say(id, node, since)
		return true
	var words := Named.small_talk(game.sim, id, here)
	if words == "":
		return false
	Named.heard(game.sim, id, words)
	Named.share(game.sim, id, game.clock.now())
	if Story.on:
		game.close.in_passing(node, Named.about(id).name, [game.islanders.fill(words)], {"cast": _who, "who": id})
		return true
	_say(id, node, [words], Callable(), func() -> String:
		var more := Named.small_talk(game.sim, id, here)
		if more != "":
			Named.heard(game.sim, id, more)
		return more)
	return true


## A chapter counts once all of it has been heard, and one with a question once that has its answer.
func _tell(id: String, node: Node3D, chapter: Dictionary) -> void:
	if Story.on and chapter.get("view") is Dictionary:
		_tell_and_show(id, node, chapter)
		return
	if Story.on and game.story_play.may_show(chapter.get("film", "")):  # It is seen instead, and what follows from it with it.
		_told(id, chapter)
		for next: Dictionary in Named.chapters(id).filter(func(c: Dictionary) -> bool: return c.id in chapter.get("films", [])):
			_told(id, next)
		game.story_play.begin_scene(chapter.film, func(_was_shown: bool) -> void: game.hud.close())
		return
	if chapter.get("view", "") is String and SceneView.may_show(chapter.get("view", "")) and game.scene_view.can_begin(chapter.view):
		game.hud.close()
		_told(id, chapter)  # First, so that whoever skips it or closes the game has heard it too.
		talking_to = ""
		game.scene_view.begin(chapter.view)
		return
	var lines: Array = Locals.back(game.sim, id) + Named.lines(game.sim, chapter)
	var shown: Node3D = game.whereabouts.young_by(node) if chapter.get("shows", "") == "young" else null
	if shown:  # Its first line is about them, and is read with them in the picture.
		_say(id, shown, [lines.pop_front()], _tell_rest.bind(id, node, chapter, lines))
	else:
		_tell_rest(id, node, chapter, lines)


func _tell_rest(id: String, node: Node3D, chapter: Dictionary, lines: Array) -> void:
	_say(id, node, lines, func() -> void:
		if not chapter.has("choice"):
			_told(id, chapter)
			return
		game.hud.open_choice(chapter.choice.ask, chapter.choice.options.map(func(o: Dictionary) -> Array:
			return [o.label, _answer.bind(id, node, o, chapter)]), game.hud.close, game.words.known.once))


## One that leads into a scene: "view": {"scene": "nobody_came", "from": 1, "to": 3}. The lines up to `from` are said, it counts and is saved,
## the scene runs, and the lines from `to` on are said. If the scene can't be shown, all that is left of them. Not for one with a choice.
func _tell_and_show(id: String, node: Node3D, chapter: Dictionary) -> void:
	var lines := Named.lines(game.sim, chapter)
	var from := int(chapter.view.from)
	_say(id, node, Locals.back(game.sim, id) + lines.slice(0, from), func() -> void:
		_told(id, chapter)
		game.hud.close()
		game.story_play.begin_scene(chapter.view.scene, func(was_shown: bool) -> void:
			_say(id, node if is_instance_valid(node) else node_of(id), lines.slice(int(chapter.view.to) if was_shown else from))))


func _answer(id: String, node: Node3D, option: Dictionary, chapter: Dictionary) -> void:
	_told(id, chapter, option.id)
	game.hud.close()
	_say(id, node, Named.lines(game.sim, option))


func _told(id: String, chapter: Dictionary, answer := "") -> void:
	if Named.tell(game.sim, id, game.clock.now(), answer, chapter):
		game.hud.bump()
		game.save()


func _say(id: String, node: Node3D, lines: Array, done := Callable(), again := Callable()) -> void:
	if lines.is_empty() or not is_instance_valid(node):
		if done.is_valid():
			done.call()
		return
	var with := {"cast": _who, "who": id, "shy": manner(id) == "not_yet" and not answers.has(id), "ended": func() -> void: talking_to = ""}
	if again.is_valid():
		with.again = func() -> String: return game.islanders.fill(again.call())
	game.close.talk(node, Named.about(id).name, lines.map(game.islanders.fill), done, with)
	talking_to = id  # After the call: it may have ended a talk with somebody else.


## Whoever an "id: " in front of a line stands for: another named animal, an islander or Nipper.
func _who(id: String) -> Dictionary:
	if Named.all().has(id):
		var there := node_of(id)
		return {"node": there, "name": Named.about(id).name}
	return game.islanders.who_says(id)
