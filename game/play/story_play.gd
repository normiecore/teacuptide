class_name StoryPlay
extends Node
## What the player does by hand in the main story, where it is done: draws what stands on each spot, takes the touches, and lets
## whoever it is done with ask for it. The rules, and what each of them says, are in core/story_jobs.gd.

const NEAR := 2.6  ## Metres from somebody at which they can be given something without a walk.

var game: Node
var parts := {}  ## What a part has of its own: {number: StoryPart}, from play/story/part_N.gd, and a side story's {"beside_N": StoryPart}.
var introduces: Introduces  ## The first time somebody is met.
var _look_in := 0.0
var _was := ""  ## The place the player was in a moment ago.
var _drawn := {}  ## What is drawn of them in each part of the land, and at home: {key: {"on": Node3D, "what": String, "mesh": Node3D}}.
var _lines := []  ## What is still to be said over the world: [who, line].
var _saying := ""
var _busy := false
var _lets := -1
var _news := []  ## A part that has ended or begun, until there is a quiet moment to say so.
var spot := -1  ## Which spot of a job is being done, for what a part runs itself.


func _init(main: Node) -> void:
	game = main
	introduces = Introduces.new(main)
	add_child(introduces)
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
	_tell_news()
	var here := _place()
	if here != _was:
		if _was != "":
			StoryJobs.leaves(game.sim, _was)
		_was = here
		for part: StoryPart in parts.values():
			part.arrives(here)
	refresh()


## A part has ended or begun ("story_ended", "story"), and that is said once nobody talks: the list alone told nobody.
func goes_on(kind: String, which: int) -> void:
	if which > 0:
		_news.append(Story.about(which).when_over if kind == "story_ended" and which == Story.LAST else (StoryJobs.words().ended if kind == "story_ended" else StoryJobs.words().begins).format({"question": Story.question(game.sim, which)}))


func _tell_news() -> void:
	if _news.is_empty() or _busy or _place() == "" or game.hud.is_open() or game.hud.has_bubble() or game.close.is_on() or game.scene_view.is_on() or game.hud.toast_text() != "" or game.nipper.is_talking():
		return
	game.nipper.well_done()
	game.hud.say(_news.pop_front(), 6.0)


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
		if StoryJobs.is_waited_for(game.sim, job):
			for beside: Array in job.get("round", []):
				all.append([beside[0], beside[1], 0.0])
				for tile: Array in beside[2]:
					shut[_tile(on, tile)] = true
	if place == "home" and bed() != Vector2i(-99, 0):
		all.append(["grass_bed", [bed().x, bed().y], 0.4])
	var now := str(all)
	var was: Dictionary = _drawn.get(place, {})
	if was.get("what", "[]") == now and (now == "[]" or is_instance_valid(was.get("on")) and was.on == on):
		return
	if is_instance_valid(was.get("mesh")):
		was.mesh.queue_free()
	if on is Shore and (on as Shore).in_story != shut:
		(on as Shore).in_story = shut
		(on as Shore).landing()._find_cut_off()  # A way may have opened to ground behind it.
	var m := MeshKit.new(71)
	for each: Array in all:
		var middle := _at(on, each[1])
		StoryThings.draw(m, each[0], Transform3D(Basis(Vector3.UP, each[2]), middle), func(x: float, z: float) -> float:
			return (on as Shore).floor_at(middle.x + x, middle.z + z) - middle.y if on is Shore else 0.0)
		if StoryThings.HANGS_ON.has(each[0]):
			m.hangs_on(_at(on, StoryThings.HANGS_ON[each[0]]))
		else:
			m.hangs_on()
	_drawn[place] = {"on": on, "what": now, "mesh": game.look.put(m, on) if not all.is_empty() else null}
	if on is Shore and all.any(func(each: Array) -> bool: return StoryThings.HANGS_ON.has(each[0])):
		_drawn[place].mesh.material_override = game.look.tall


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
				var gap := _gap(area, job, i, at)
				if gap < best[0]:
					best = [gap, job, i, area]
	return best


## How far a finger is from a spot on the screen: from one point of it, or for something tall from all of it.
func _gap(area: Node3D, job: Dictionary, i: int, at: Vector2) -> float:
	var foot := _at(area, _spot(job, i))
	var last := area.to_global(foot + Vector3(0, float(job.get("high", 0.2)), 0))
	var out: float = game.screen_gap(last, at)
	for by: Array in job.get("along", []):
		var next := area.to_global(foot + Vector3(float(by[0]), float(by[1]), float(by[2]) if by.size() > 2 else 0.0))
		if not game.view.is_position_behind(last) and not game.view.is_position_behind(next):
			out = minf(out, at.distance_to(Geometry2D.get_closest_point_to_segment(at, game.view.unproject_position(last), game.view.unproject_position(next))))
		last = next
	return out


func gap(at: Vector2) -> float:
	var it := _under(at)
	return minf(it[0] if it[0] < game.REACH * 1.2 else INF, _own(at)[0])


## What a part has there of its own, ashore or at home: [how far from the finger, the part].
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


## Something at home was touched that the story has a use for. Returns whether it is asked about. `_lets` is one wanted for what it always does.
func touches(thing: Dictionary) -> bool:
	var job := StoryJobs.at_thing(game.sim, Sizes.kind(thing.get("id", ""))) if Story.on and not _busy else {}
	if job.is_empty() or _lets == int(thing.uid) or game.hud.is_open():
		_lets = -1
		return false
	game.sound.play("tap")
	game.hud.open_choice(job.text, [[job.verb, func() -> void:
		game.hud.close()
		game.walker.go([Sim.tile_of(thing)] as Array[Vector2i], true, func() -> void:
			if not _busy and StoryJobs.is_open(game.sim, job):
				if game.home.things.has(int(thing.uid)):
					game.person.look_at_point(game.home.things[int(thing.uid)].global_position, 1.0)
				_do(job, -1, game.home))], [StoryJobs.words().use_it, func() -> void:
		game.hud.close()
		_lets = int(thing.uid)
		game._touch_thing(thing)]], game.hud.close)
	return true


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
	var but: String = parts[StoryJobs.owner_of(job)].may(job, i) if parts.has(StoryJobs.owner_of(job)) else ""
	if but != "":
		game.sound.play("tap")
		say_all([but])
		return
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
		game.nipper.come()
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


## Returns whether it was done. What a part runs itself may say false: the player went off in the middle of it.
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
	if StoryJobs.all().any(func(j: Dictionary) -> bool: return j.has("puts") and (j.id == job.id or {"job": job.id} in j.until)):
		game.home.refresh()
	game.buzz(0.3)
	game.save()
	var lines := StoryJobs.lines(game.sim, job.get("says", {}).get(str(did.n), [])) + StoryJobs.lines(game.sim, job.get("says_at", {}).get(str(did.spot), []))
	for option: Dictionary in job.get("options", []):
		if option.id == StoryJobs.chose(game.sim, job.id):
			lines.append_array(option.says)
	if did.done:
		for part: StoryPart in parts.values():
			part.did(job.id)
		if job.get("bright", false):
			game.sound.shimmer(1.4)
		if job.has("gives"):
			game.islanders._hand_over(job.get("who", ""), did.got, with)
		begin_scene(job.get("scene", ""), func(was_shown: bool) -> void:
			if not was_shown:
				lines.append_array(StoryJobs.lines(game.sim, job.get("instead", [])))
			if job.id == CORNER:
				game.kin.goes_to_bed()
			lines.append_array(StoryJobs.lines(game.sim, job.get("thanks", [])))
			if job.has("tells"):
				lines.append_array(Folk.moments()[job.tells].say)
				Favours.tell(game.sim, job.tells, game.clock.now())
			if with and is_instance_valid(with):
				_talk(job.who, with, lines, _has_said.bind(job.id))
			else:
				say_all(lines)
				_has_said(job.id))
		return
	if with and is_instance_valid(with) and job.has("on"):
		_talk(job.who, with, lines, _offer.bind(job, with))
		return
	if job.has("questions") and with and is_instance_valid(with):  # And the next one at once.
		_talk(job.who, with, lines, talk.bind(job.who, with))
		return
	say_all(lines)


func _has_said(job: String) -> void:
	for part: StoryPart in parts.values():
		part.said(job)
	game.save()


## The view is taken for a moment, if this is a moment that has a scene and it can be shown from here. `then` is told whether it was.
func begin_scene(id: String, then: Callable) -> void:
	if not may_show(id) or not game.get("scene_view").begin(id, then.bind(true)):
		then.call(false)


## Whether the story has somebody who won't have this begun yet. They say so themselves.
func stops(what: String) -> bool:
	return Story.on and parts.values().any(func(part: StoryPart) -> bool: return part.stops(what))


## Whether that scene has the view now.
func is_showing(id: String) -> bool:
	var view: Variant = game.get("scene_view")
	return view != null and view.is_on() and view.now.id == id


func may_show(id: String) -> bool:
	var view: Variant = game.get("scene_view")
	return id != "" and view != null and view.may_show(id) and view.can_begin(id)


# --- What only the last part needs of others --------------------------------------------------------------------------------


## Somebody who has come up for the day, or null.
func guest(who: String) -> Node3D:
	for part: StoryPart in parts.values():
		if part.node_of(who):
			return part.node_of(who)
	return null


## The cup comes up out of the sea. Returns whether the story has something on it, and then nobody is in it.
func brings_up(cup: Node3D) -> bool:
	return Story.on and parts.has(5) and parts[5].ties_on(cup)


## The cup hangs on its string again.
func came_up() -> void:
	if Story.on and parts.has(5):
		parts[5].label_comes()


func rang(note: int, on: String) -> bool:
	var was_heard := false
	for part: StoryPart in parts.values() if Story.on else []:
		was_heard = part.rang(note, on) or was_heard
	return was_heard


# --- Words over the world -----------------------------------------------------------------------------------------------


## Lines one after another while the player goes on walking about. "marram: " in front says who, "~ " is what can be seen, and
## without either Nipper says it.
func say_all(lines: Array) -> void:
	_lines.append_array(lines)


## Whether some of that is still to come, or still to be read.
func is_saying() -> bool:
	return not _lines.is_empty() or game.hud.toast_text() != ""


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
		game.hud.say(game.islanders.fill(line.trim_prefix(Sayings.TOLD)), 4.5, "", game.mode == game.Mode.PASTIME)
	elif node:
		_saying = game.islanders.fill(line.substr(end + 2))
		game.hud.say(_saying, (1.8 + _saying.length() * 0.055) * maxf(1.0, Paper.text), _name(who), game.mode == game.Mode.PASTIME, [], _over.bind(node))
		game.sound.voice(who, _saying, "", 1.0)
		return
	elif who in ["", "nipper"]:
		game.nipper.come()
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


## The little one, for play/beckon.gd, and whoever a part has standing somewhere. They have no mark of their own anywhere else.
func about() -> Array:
	var node := node_of("little_one") if waits("little_one") else null
	return parts.values().reduce(func(all: Array, part: StoryPart) -> Array: return all + part.about(), []) + [{"node": node, "new": true, "who": "little_one", "touch": game.known.seek.up_to.bind(node, talk.bind("little_one", node))}].slice(0, int(node != null))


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
	var lines: Array = job.get("ask", []) if first else [] if can and not job.has("verb") and not job.has("options") else job.get("again", job.get("ask", []))
	introduces.first(who, node, _asks.bind(who, node, job, StoryJobs.lines(game.sim, lines), can))
	return true


func _asks(who: String, node: Node3D, job: Dictionary, lines: Array, can: bool) -> void:
	_talk(who, node, lines, func() -> void:
		StoryJobs.ask(game.sim, job.id)
		game.save()
		if can and not job.has("verb") and not job.has("options"):
			if job.has("runs"):
				_with(job, node)
			else:
				_finish(job, node)
		elif can:
			_offer(job, node)
		elif job.has("verb"):
			game.hud.close()
			_could(job))


func _offer(job: Dictionary, node: Node3D) -> void:
	if job.has("options"):
		game.hud.open_choice(job.question, job.options.map(func(o: Dictionary) -> Array: return [o.label, func() -> void:
			StoryJobs.choose(game.sim, job.id, o.id)
			_with(job, node)]), game.hud.close)
		return
	var asks: String = job.questions[mini(StoryJobs.count(game.sim, job.id), job.questions.size() - 1)] if job.has("questions") else job.get("question", job.get("text", ""))
	var answers := [[job.verb, _answers.bind(job, node, 0)], [StoryJobs.words().later, game.hud.close]]
	if job.has("or"):
		answers[1] = [job["or"].verb, _answers.bind(job.merged(job["or"], true), node, 1)]
	game.hud.open_choice(asks, answers, game.hud.close)


## Talks that a part has in the middle of something of its own. Both come back when it is over, whether it was heard out or not.
func tells(who: String, node: Node3D, lines: Array) -> void:
	var over := [false]
	_talk(who, node, lines, func() -> void: over[0] = true)
	await _until_shut(over)


## The same for a question. Returns which answer was touched, or -1 for none: another page that took its place, and Android's own
## way back, count as none, or every spot of the story would wait for an answer nobody can give any more.
func chooses(question: String, answers: Array, note := "") -> int:
	var over := [false]
	var said := [-1]
	game.hud.open_choice(question, answers.map(func(a: String) -> Array: return [a, func() -> void:
		said[0] = answers.find(a)
		over[0] = true
		game.hud.close()]), game.hud.close, note)
	await _until_shut(over)
	return said[0]


func _until_shut(over: Array) -> void:
	await get_tree().process_frame
	while not over[0] and (game.hud.is_open() or game.close.is_on()):
		await get_tree().process_frame


## Whether this is what the giant crab is waiting to be shown.
func would_show(id: String) -> bool:
	return Story.on and not _busy and game.shore == null and _at_hand("crab").get("item", "") == id


## Something the player does by hand is going on, and nobody else talks or arrives meanwhile.
func is_busy() -> bool:
	return _busy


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
	var got := StoryJobs.do(game.sim, job.id, -1, game.clock.now())
	game.dressing.refresh()  # It may have come off the player.
	_after(job, got, node)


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
	var next := Tasks.next_step(task)
	var aside: bool = Story.beside().any(func(it: Dictionary) -> bool: return it.id == task.id)
	var who: String = next.get("who", task.get("who", "")).trim_prefix("folk:").trim_prefix("named:") if aside else next.get("with", "")
	var node := node_of(who) if who != "" else null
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
	if idea.begins_with(Story.STEP):
		job = {"who": Story.with_whom(Story.step_of(idea))}
	if job.is_empty():
		return game.walker.tile
	if job.has("who"):
		var node := node_of(job.who) if job.who != "" else null
		if node:
			return Shore.tile_under(game.shore.to_local(node.global_position).x, game.shore.to_local(node.global_position).z) if game.shore else game.home.tile_at(game.home.to_local(node.global_position))
		return game.walker.tile
	if job.has("by"):
		for item: Dictionary in game.sim.state.home.items:
			if Sizes.kind(item.id) == job.by:
				return Sim.tile_of(item)
		return game.walker.tile
	var left := StoryJobs.left_in(game.sim, job)
	var on: Node3D = game.home
	if game.shore:
		for area: Shore in game.shore.parts():
			if area.place == job.place:
				on = area
	return _tile(on, _spot(job, left[0])) if not left.is_empty() else game.walker.tile
