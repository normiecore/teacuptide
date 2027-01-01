class_name StoryPlay
extends Node
## What the player does by hand in the main story, where it is done: draws what stands on each spot, takes the touches, and lets
## whoever it is done with ask for it. The rules, and what each of them says, are in core/story_jobs.gd.

const NEAR := 2.6  ## Metres from somebody at which they can be given something without a walk.

var game: Node
var parts := {}  ## What a part has of its own: {number: StoryPart}, from play/story/part_N.gd, and a side story's {"beside_N": StoryPart}.
var _look_in := 0.0
var _was := ""  ## The place the player was in a moment ago.
var _drawn := {}  ## What is drawn of them in each part of the land, and at home: {key: {"on": Node3D, "what": String, "mesh": Node3D}}.
var _lines := []  ## What is still to be said over the world: [who, line].
var _saying := ""
var spot := 0  ## Which of a job's spots is being done, for what a part runs itself.
var _busy := false


func _init(main: Node) -> void:
	game = main
	for which: int in Story.LAST + 1:
		var at := "res://play/story/part_%d.gd" % which
		if ResourceLoader.exists(at):
			parts[which] = load(at).new(main)
			add_child(parts[which])
	for which: int in range(1, Story.BESIDES + 1):
		var at := "res://play/story/beside_%d.gd" % which
		if ResourceLoader.exists(at):
			parts["beside_%d" % which] = load(at).new(main)
			add_child(parts["beside_%d" % which])


func step(dt: float) -> void:
	if not Story.on:
		return
	for part: StoryPart in parts.values():
		part.step(dt)
	_speak()
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.4
	var here := _place()
	if here != _was:
		if _was != "":
			StoryJobs.leaves(game.sim, _was)
		_was = here
		for part: StoryPart in parts.values():
			part.arrives(here)
	refresh()


## Where the player is: a place, "home", or "" while they are on their way.
func _place() -> String:
	if game.shore:
		return game.sim.here()
	return "home" if game.mode == game.Mode.HOME else _was


# --- What can be seen ---------------------------------------------------------------------------------------------------


## Everything of it, in one drawing for each part of the land. Nothing is made again unless something has changed.
func refresh() -> void:
	var land: Shore = game.shore if game.shore else game.ashore.land() if not game.together.away.on() else null
	for area: Shore in land.parts() if land else []:
		_lay_out(area.place, area)
	if not game.together.away.on():
		_lay_out("home", game.home)


func _lay_out(place: String, on: Node3D) -> void:
	var all := []
	var shut := {}
	for job: Dictionary in StoryJobs.all():
		if job.place != place or not job.has("spots"):
			continue
		for i: int in job.spots.size():
			var what := StoryJobs.shown(game.sim, job, i)
			if what != "":
				all.append([what, _spot(job, i), float(job.get("turn", 0.0))])
				if StoryJobs.is_shut(game.sim, job, i):
					for tile: Array in job.covers[i] if job.has("covers") else [_spot(job, i)]:
						shut[_tile(on, tile)] = true
	if place == "home" and bed() != Vector2i(-99, 0):
		all.append(["grass_bed", [bed().x, bed().y], 0.4])
	var now := str(all)
	var was: Dictionary = _drawn.get(place, {})
	if was.get("what", "[]") == now and (now == "[]" or is_instance_valid(was.get("on")) and was.on == on):
		return
	if is_instance_valid(was.get("mesh")):
		was.mesh.queue_free()
	if on is Shore:
		(on as Shore).in_story = shut
	var m := MeshKit.new(71)
	for each: Array in all:
		var middle := _at(on, each[1])
		StoryThings.draw(m, each[0], Transform3D(Basis(Vector3.UP, each[2]), middle), func(x: float, z: float) -> float:
			return (on as Shore).floor_at(middle.x + x, middle.z + z) - middle.y if on is Shore else 0.0)
	_drawn[place] = {"on": on, "what": now, "mesh": game.look.put(m, on) if not all.is_empty() else null}


## Where one of a job's spots is. At home its part may have to look for it.
func _spot(job: Dictionary, i: int) -> Array:
	var own: Array = parts[StoryJobs.owner_of(job)].where(job, i) if parts.has(StoryJobs.owner_of(job)) else []
	return own if not own.is_empty() else job.spots[i]


## Tiles are counted in the place's own rows. A spot may lie between two of them.
static func _tile(on: Node3D, spot: Array) -> Vector2i:
	return Vector2i(roundi(spot[0]), roundi(spot[1])) + ((on as Shore)._origin if on is Shore else Vector2i.ZERO)


func _at(on: Node3D, spot: Array) -> Vector3:
	if on is Shore:
		var x := float(spot[0]) + (on as Shore)._origin.x - 7.5
		var z := float(spot[1]) + (on as Shore)._origin.y - 7.5
		return Vector3(x, (on as Shore).floor_at(x, z), z)
	var tile := _tile(on, spot)
	return game.home.tile_middle(tile) + Vector3(float(spot[0]) - tile.x, 0, float(spot[1]) - tile.y)


const BED := "pocket_bed"
const CORNER := "pocket_corner"


## Where the little one's bed of long grass lies, or (-99, 0). Anything may be put where it was: then it lies beside that. It goes
## once there is a nest.
func bed() -> Vector2i:
	if not Story.on or not StoryJobs.of(game.sim, BED).has("at") or game.sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == Kin.HOUSE.nest):
		return Vector2i(-99, 0)
	var was := Vector2i(int(StoryJobs.of(game.sim, BED).at[0]), int(StoryJobs.of(game.sim, BED).at[1]))
	return was if game.is_clear_but_for_plants(was) and game.sim.plant_at(was).is_empty() else game.free_tile_near(was)


# --- Spots --------------------------------------------------------------------------------------------------------------


## The nearest spot with something to do on it: [how far from the finger, the job, which spot, its part of the land].
func _under(at: Vector2) -> Array:
	var best := [INF, {}, -1, null]
	if not Story.on:
		return best
	var areas: Array = game.shore.parts() if game.shore else [game.home]
	for area: Node3D in areas:
		for job: Dictionary in StoryJobs.open(game.sim, (area as Shore).place if area is Shore else "home"):
			for i: int in StoryJobs.left_in(game.sim, job):
				var gap: float = game.screen_gap(area.to_global(_at(area, _spot(job, i)) + Vector3(0, float(job.get("high", 0.2)), 0)), at)
				if gap < best[0]:
					best = [gap, job, i, area]
	return best


func gap(at: Vector2) -> float:
	var it := _under(at)
	return minf(it[0] if it[0] < game.REACH * 1.2 else INF, _own(at)[0])


## What a part has there of its own: [how far from the finger, the part].
func _own(at: Vector2) -> Array:
	var best := [INF, null]
	for part: StoryPart in parts.values() if Story.on else []:
		var off := part.gap(at)
		if off < best[0]:
			best = [off, part]
	return best


func tap(at: Vector2) -> bool:
	var it := _under(at)
	var own := _own(at)
	if own[0] < it[0]:
		own[1].tap(at)
		return true
	if it[0] >= game.REACH * 1.2:
		return false
	game.sound.play("step")
	_go_to(it[1], it[2], it[3])
	return true


## At home, before what else may lie under the finger: [how far, what to do].
func tap_home(at: Vector2, most: float) -> bool:
	return minf(_under(at)[0], _own(at)[0]) < most and tap(at)


func _go_to(job: Dictionary, i: int, area: Node3D) -> void:
	var tiles: Array[Vector2i] = []
	for tile: Array in job.covers[i] if job.has("covers") else [_spot(job, i)]:
		tiles.append(_tile(area, tile))
	game.walker.go(tiles, true, _reached.bind(job, i, area))


func _reached(job: Dictionary, i: int, area: Node3D) -> void:
	if _busy or not is_instance_valid(area) or not StoryJobs.is_open(game.sim, job):
		return
	var middle := area.to_global(_at(area, _spot(job, i)))
	game.person.look_at_point(middle, 1.0)
	if not _could(job):
		return
	if job.get("takes", {}).is_empty() or area == game.home or StoryJobs.count(game.sim, job.id) > 0:
		_do(job, i, area)
	else:  # It uses something up, so there is a button first. Whoever has done it once knows what comes of it.
		game.wild.ask(area, func() -> Vector3: return middle + Vector3(0, 0.35, 0), [[job.get("button", "put"), job.verb, _do.bind(job, i, area)]])


## Whether everything is there for it. If not, it is said what is missing and where that is.
func _could(job: Dictionary) -> bool:
	if not StoryJobs.is_ready(game.sim, job):
		_tell(job.get("short", StoryJobs.words().not_yet))
		return false
	var short := StoryJobs.short(game.sim, job)
	if not short.is_empty():
		if job.has("called"):  # Enough of it at home can be packed with one touch there.
			Carry.want(game.sim, job.takes, job.called)
		_tell(_missing(job, short))
	return short.is_empty()


func _tell(line: String) -> void:
	game.sound.play("tap")
	if line.begins_with("nipper: "):
		game.nipper.say(line.trim_prefix("nipper: "))
	else:
		game.hud.say(game.islanders.fill(line), 5.0)


func _missing(job: Dictionary, short: Dictionary) -> String:
	if job.has("lacks"):
		return job.lacks
	var what := short.keys().map(func(kind: String) -> String:
		return StoryJobs.words().dish if kind == "dish" else game.content.some_of(kind.get_slice(":", 1)) if ":" in kind else "%d %s" % [int(job.takes[kind]), game.words.home.stuff_where.what[kind]])
	var first: String = short.keys()[0]
	return (StoryJobs.words().short as String).format({"what": Content.listed(what)}) + ("" if ":" in first or first == "dish" else " " + game.where_from(first))


func _do(job: Dictionary, i: int, area: Node3D) -> void:
	if _busy:
		return
	_busy = true
	spot = i
	var was_done: bool = await _by_hand(job)
	_busy = false
	if not was_done or not is_instance_valid(area):
		return
	_after(job, StoryJobs.do(game.sim, job.id, i, game.clock.now()), null)


## Returns whether it was done. What a part runs itself can be broken off.
func _by_hand(job: Dictionary) -> bool:
	if job.has("runs"):
		var was: Variant = await parts[StoryJobs.owner_of(job)].call(job.runs)
		return not (was is bool) or was
	var what: String = job.get("does", "give")
	if PersonModel.GESTURE_FOR.has(what):
		game.person.play(what)
	else:
		game.person.action = what
	if job.has("sound") and game.sound.has(job.sound):
		game.sound.effect(job.sound, 1.0, 0.8)
	await get_tree().create_timer(float(job.get("for", 1.1))).timeout
	if game.person.action == what:
		game.person.action = ""
	return true


## It has been done once more. `with` is whoever it was done with.
func _after(job: Dictionary, did: Dictionary, with: Node3D) -> void:
	if did.is_empty():
		return
	if job.id == BED and with:
		var tile: Vector2i = game.free_tile_near(game.home.tile_at(game.home.to_local(with.global_position)))
		StoryJobs.lies_at(game.sim, BED, tile)
	refresh()
	game.buzz(0.3)
	game.save()
	var lines: Array = job.get("says", {}).get(str(did.n), []) + job.get("says_at", {}).get(str(did.spot), [])
	if did.done:
		for part: StoryPart in parts.values():
			part.did(job.id)
		if job.get("bright", false):
			game.sound.shimmer(1.4)
		if job.has("gives"):
			game.islanders._hand_over(job.get("who", ""), did.got, with)
		begin_scene(job.get("scene", ""), func(was_shown: bool) -> void:
			if not was_shown:
				lines.append_array(job.get("instead", []))
			if job.id == CORNER:
				game.kin.goes_to_bed()
			lines.append_array(StoryJobs.fitting(game.sim, job.get("thanks", [])))
			if with and is_instance_valid(with):
				_talk(job.who, with, lines, func() -> void:
					game.save()
					parts[StoryJobs.owner_of(job)].said(job.id) if parts.has(StoryJobs.owner_of(job)) else null)
			else:
				say_all(lines))
		return
	if job.has("questions") and with and is_instance_valid(with):  # And the next one at once.
		_talk(job.who, with, lines, talk.bind(job.who, with))
		return
	say_all(lines)


## The view is taken for a moment, if this is a moment that has a scene and it can be shown from here. `then` is told whether it was.
func begin_scene(id: String, then: Callable) -> void:
	if not may_show(id) or not game.get("scene_view").begin(id, then.bind(true)):
		then.call(false)


func may_show(id: String) -> bool:
	var view: Variant = game.get("scene_view")
	return id != "" and view != null and view.may_show(id)


# --- What only the last part needs of others --------------------------------------------------------------------------------


## Somebody who has come up for the day, or null.
func guest(who: String) -> Node3D:
	return parts[5].node_of(who) if parts.has(5) else null


## The cup comes up out of the sea. Returns whether the story has something on it, and then nobody is in it.
func brings_up(cup: Node3D) -> bool:
	return Story.on and parts.has(5) and parts[5].ties_on(cup)


## The cup hangs on its string again.
func came_up() -> void:
	if Story.on and parts.has(5):
		parts[5].label_comes()


# --- Words over the world -----------------------------------------------------------------------------------------------


## Lines one after another while the player goes on walking about. "marram: " in front says who, "~ " is what can be seen, and
## without either Nipper says it.
func say_all(lines: Array) -> void:
	_lines.append_array(lines)


func _speak() -> void:
	if _lines.is_empty() or _saying != "" and game.hud.toast_text() == _saying or game.close.is_on() or game.hud.is_open():
		return
	_saying = ""
	if game.hud.toast_text() != "":
		return
	var line: String = _lines.pop_front()
	var end := line.find(": ")
	var who := line.left(end) if end > 0 else ""
	var node := node_of(who) if who not in ["", "nipper"] else null
	if line.begins_with(Sayings.TOLD):
		game.hud.say(game.islanders.fill(line.trim_prefix(Sayings.TOLD)), 4.5)
	elif node:
		_saying = game.islanders.fill(line.substr(end + 2))
		game.hud.say(_saying, (1.8 + _saying.length() * 0.055) * maxf(1.0, Paper.text), _name(who), false, [], _over.bind(node))
		game.sound.voice(who, _saying, "", 1.0)
		return
	elif who in ["", "nipper"]:
		game.nipper.say(game.islanders.fill(line.trim_prefix("nipper: ")), 0.0, game.mode == game.Mode.PASTIME)
	_saying = game.hud.toast_text()


## Over their head, or nowhere once they have gone: the player may leave while it is being said.
func _over(node: Variant) -> Vector2:
	return game.scenes.over(node) if is_instance_valid(node) else Vector2.INF


# --- Somebody to do it with ---------------------------------------------------------------------------------------------


## Where somebody is, if they can be seen: one of the people, an animal with a name, or the little one.
func node_of(who: String) -> Node3D:
	if who == "nipper":
		return game.nipper.body
	if who == "little_one":
		for one in game.kin.out.ones if game.kin.out else []:
			if one.own.who == who and is_instance_valid(one.node) and one.node.is_visible_in_tree():
				return one.node
	for part: StoryPart in parts.values():
		if part.node_of(who):
			return part.node_of(who)
	return null if who == "little_one" else game.scenes.node_of(who)


func _name(who: String) -> String:
	return "Nipper" if who == "nipper" else Folk.name_of(who, game.sim) if Folk.people().has(who) else str(Named.about(who).get("name", ""))


## What the story has for somebody here. Whoever hasn't been met says hello first.
func _at_hand(who: String) -> Dictionary:
	if Folk.people().has(who) and not Folk.is_known(game.sim, who) or Named.all().has(who) and not Named.is_met(game.sim, who):
		return {}
	var places := [_place()]
	if game.shore:
		places = game.shore.parts().map(func(area: Shore) -> String: return area.place)
	for place: String in places:
		var job := StoryJobs.with(game.sim, who, place)
		if not job.is_empty():
			return job
	return {}


## For play/beckon.gd: whether somebody has something to say that belongs to the story.
func waits(who: String) -> bool:
	var job := _at_hand(who) if Story.on else {}
	return not job.is_empty() and (not StoryJobs.of(game.sim, job.id).get("asked", false) or _can(job))


## The little one, for play/beckon.gd. It has no mark of its own anywhere else.
func about() -> Array:
	var node := node_of("little_one") if waits("little_one") else null
	return [{"node": node, "new": true, "who": "little_one", "touch": game.known.seek.up_to.bind(node, talk.bind("little_one", node))}] if node else []


func _can(job: Dictionary) -> bool:
	return StoryJobs.is_ready(game.sim, job) and StoryJobs.short(game.sim, job).is_empty()


## Somebody was touched. Returns whether the story had something for them to say or do, which comes before all else they might say.
func talk(who: String, node: Node3D) -> bool:
	if not Story.on or _busy:
		return false
	var job := _at_hand(who)
	if job.is_empty():
		return false
	var first: bool = not StoryJobs.of(game.sim, job.id).get("asked", false)
	var can := _can(job)
	if not first and not can and not job.has("again"):  # They have said it, and go on with their day.
		return false
	var lines := StoryJobs.fitting(game.sim, job.get("ask", []) if first else [] if can and not job.has("verb") else job.get("again", job.get("ask", [])))
	_talk(who, node, lines, func() -> void:
		StoryJobs.ask(game.sim, job.id)
		game.save()
		if can and not job.has("verb"):
			if job.has("runs"):
				_with(job, node)
			else:
				_finish(job, node)
		elif can:
			var asks: String = job.questions[mini(StoryJobs.count(game.sim, job.id), job.questions.size() - 1)] if job.has("questions") else job.get("question", job.get("text", ""))
			var answers := [[job.verb, _answers.bind(job, node, 0)], [StoryJobs.words().later, game.hud.close]]
			if job.has("or"):
				answers[1] = [job["or"].verb, _answers.bind(job.merged(job["or"], true), node, 1)]
			game.hud.open_choice(asks, answers, game.hud.close)
		elif job.has("verb"):
			game.hud.close()
			_could(job))
	return true


## The giant crab's face was touched, and there is something to show it. Returns whether that was the thing to do.
func shows_crab() -> bool:
	var job := _at_hand("crab") if Story.on and not _busy and game.shore == null else {}
	if job.is_empty() or game.hud.is_open() or game.hands.busy():
		return false
	game.sound.play("tap")
	game.hud.hush()
	game.hud.open_choice((job.question as String).format({"crab": game.sentence_name()}), [[job.verb, func() -> void:
		game.hud.close()
		_busy = true
		await parts[1].holds(job)
		_busy = false
		_finish(job, null)], [StoryJobs.words().later, game.hud.close]], game.hud.close)
	return true


## Either answer does it, if there are two.
func _answers(job: Dictionary, node: Node3D, which: int) -> void:
	if job.has("or"):
		StoryJobs.answer(game.sim, job.id, which)
	_with(job, node)


func _with(job: Dictionary, node: Node3D) -> void:
	game.hud.close()
	_busy = true
	if is_instance_valid(node):
		game.person.look_at_point(node.global_position + Vector3(0, 0.3, 0), 1.2)
	var was_done: bool = await _by_hand(job)
	_busy = false
	if was_done:
		_finish(job, node if is_instance_valid(node) else null)


func _finish(job: Dictionary, node: Node3D) -> void:
	_after(job, StoryJobs.do(game.sim, job.id, -1, game.clock.now()), node)


func _talk(who: String, node: Node3D, lines: Array, done: Callable) -> void:
	if lines.is_empty() or not is_instance_valid(node):
		done.call()
	elif Folk.people().has(who):
		game.islanders._play(who, lines, func() -> void:
			game.hud.close()
			done.call())
	else:
		game.close.talk(node, _name(who) if who != "little_one" else Kin.data.characters.little_one.name, lines.map(game.islanders.fill), done, {"cast": game.neighbours._who, "who": who})


## "Show me" for a step that is a talk with somebody who is here: the player goes up to them. Returns whether there is anybody to go to.
func walks_up(task: Dictionary) -> bool:
	var who: String = Tasks.next_step(task).get("who", task.get("who", "")).trim_prefix("folk:").trim_prefix("named:")
	var node := node_of(who) if Story.beside().any(func(it: Dictionary) -> bool: return it.id == task.id) else null
	if node == null:
		return false
	game.known.seek.up_to(node, func() -> void:
		if is_instance_valid(node):
			game.person.look_at_point(node.global_position, 1.0))
	return true


# --- For the line at the top --------------------------------------------------------------------------------------------


## Where a job is done here, for Nipper and "Take me there", or the player's own tile if that can't be said.
func tile_of(idea: String) -> Vector2i:
	var job := StoryJobs.by_id(idea.trim_prefix(StoryJobs.IDEA))
	if job.is_empty():
		return game.walker.tile
	if job.has("who"):
		var node := node_of(job.who)
		if node:
			return Shore.tile_under(game.shore.to_local(node.global_position).x, game.shore.to_local(node.global_position).z) if game.shore else game.home.tile_at(game.home.to_local(node.global_position))
		return game.walker.tile
	var left := StoryJobs.left_in(game.sim, job)
	var on: Node3D = game.home
	if game.shore:
		for area: Shore in game.shore.parts():
			if area.place == job.place:
				on = area
	return _tile(on, _spot(job, left[0])) if not left.is_empty() else game.walker.tile
