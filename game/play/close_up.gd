class_name CloseUp
extends Node
## Talking to somebody up close: the view comes in to them, what they say stands in a bubble over their head, and the next
## touch goes on. When there is nothing left to say, the view goes back to exactly where the player had it.
##   game.close.talk(node, "Olive", ["Hello.", "~ It looks at your shoes."], func() -> void: ...)
## Anybody will do. How large they are and where the head is are measured, unless the node has a face(). A line that begins
## with "~ " tells about them and isn't their own words. Whatever is opened in `done`, such as a choice or another talk,
## keeps the view close, and it goes back once nothing is open any more.
## Two or more can talk among themselves: a line that begins with somebody's id and a colon, such as "bo: Mine.", is theirs if
## `about.cast` knows them. It is called with the id and gives {node, name}, or {}.
## Without a node they are only heard. They are all in the picture from the start.
## The view turns as little as it can and holds still until it is over. The picture melts from one view to the other, with
## nothing dark in between: a quick zoom made people dizzy, and a quick dark fade is a flash. Whoever likes the zoom can
## choose it in Settings (main.talks_by_zoom), and it is slower than it first was.
## An animal that happens to stand in front of them is left out of the picture until the view goes back, and no other walks in.

const FOV := 34.0
const HIGH := [1.9, 5.6]  ## The least and the most metres of the world that fit in the picture from top to bottom.
const SHARE := 0.27  ## How much of that somebody takes up.
const SIDE := 1.15  ## Radians the view may be off from straight in front of them.
const TURN := 0.8  ## Radians it turns from where the player was looking, at the most.
const MELT := 1.1  ## Seconds.
const HOLD := 0.06  ## Before that.
const PACE := 2.0  ## How quickly it flies, for those who chose that.
const LOW := 0.56  ## How far down the screen their middle is, to leave room for the bubble.
const FAR := 22.0  ## Metres from which nobody is talked to.
const TOGETHER := 4.0  ## Metres between two who are shown in one picture.
const REACH := 70.0  ## Points from somebody that a touch is still for them.

signal said(line: String)  ## The one that can be read now.

var game: Node
var also: Array[Callable] = []  ## Asked with {node, name, who} when somebody has finished: each gives [] or [words, what to do].
var node: Node3D  ## Whoever is being talked to.
var talks_to := ""  ## And what they are called.
var _on := false
var _framed := {}
var _before := {}  ## What the player's own view was.
var _shot := ""
var _was_at := Vector3.ZERO
var _tall := 1.0
var _wide := 1.0
var _middle := Vector3.ZERO  ## From the node, in the world's directions.
var _tops := {}  ## How far over each of them the bubble's tail ends.
var _yaw := 0.0
var _idle := 0
var _all: Array[Node3D] = []  ## Everybody who is in the picture.
var _speaks: Node3D  ## Whose head the bubble is over just now.
var _told := false  ## Whether the line is about them, and isn't theirs.
var _ended := Callable()
var _left_out: Array[Node3D] = []  ## Who isn't drawn meanwhile, because they stood in front.
var _things_out: Array[int] = []  ## The same for furniture and plants.
var _how := {}  ## How a thing is looked at, if it is one. See look_at_thing.
var _stays := Callable()
var _looked := false  ## Whether that has been seen to since the view came in.


func _init(main: Node) -> void:
	game = main


func is_on() -> bool:
	return _on


## Whether the view is held by this just now.
func has_view() -> bool:
	return not _framed.is_empty()


## `about` may have: again, called when the same one is touched after the last line, which gives another line or "";
## cast, as above; ended, called once it is over, however it ended; who, an id for `also`; and view = false to leave the view
## alone, as for plain animals and small crabs: it comes in only to those who speak.
func talk(whom: Node3D, called: String, lines: Array, done := Callable(), about := {}) -> void:
	if lines.is_empty():
		if done.is_valid():
			done.call()
		return
	var all := _everybody(whom, lines, about)
	if whom != node or not _on or all.any(func(each: Node3D) -> bool: return each not in _all):
		_let_go()
		node = whom
		_all = all
		_measure()
		if game.walker.is_walking() and not game.chores.busy():  # Whatever they were on their way to would end the talk.
			game.walker.stop()
		if game._close_for > 0.0 and about.get("view", true) and not game.crabs.busy():  # The game had just opened on something.
			game._open_out(3.0)
		if about.get("view", true) and _may_move():
			_come_in()
	_on = true
	talks_to = called
	_idle = 0
	_ended = about.get("ended", _ended)
	var left := lines.duplicate()
	_speaks = whom
	var bubble: Bubble = game.hud.open_bubble(called, _head_on_screen)
	bubble.waits = game.view.is_leaving
	var next := func() -> void:
		if left.is_empty() and about.has("again") and _is_touched():
			var more: String = about.again.call()
			if more != "":
				left.append(more)
		if not left.is_empty():
			_say(bubble, left.pop_front(), whom, called, about)
			return
		game.hud.close()
		if done.is_valid():
			done.call()
		if not game.hud.is_open():
			_offer(called, about)
	game.hud.on_touch(next)
	_say(bubble, left.pop_front(), whom, called, about)


func _say(bubble: Bubble, line: String, whom: Node3D, called: String, about: Dictionary) -> void:
	var who := _who_says(line, about)
	var here := is_instance_valid(who.get("node"))
	_speaks = who.node if here else whom
	bubble.speaker(who.name if not who.is_empty() else called)
	var words := line.substr(line.find(": ") + 2) if not who.is_empty() else line
	bubble.put(words if here or who.is_empty() else Sayings.TOLD + words)  # Only heard, from somewhere: no tail.
	game.hud.remind_later(bubble)
	_told = bubble.told
	said.emit(line)
	var mood: Variant = _speaks.get("mood") if is_instance_valid(_speaks) and not bubble.told else null
	game.sound.voice(line.left(line.find(": ")) if not who.is_empty() else str(about.get("who", "")), words,
			mood if mood is String else "", 1.0 if here or who.is_empty() else 0.5)
	if is_instance_valid(_speaks) and "talking" in _speaks and not bubble.told:
		_speaks.talking = 0.6 + line.length() * 0.04


## {node, name} of somebody else whose line this is, or {}.
func _who_says(line: String, about: Dictionary) -> Dictionary:
	var end := line.find(": ")
	if end <= 0 or not about.has("cast") or " " in line.left(end):
		return {}
	return about.cast.call(line.left(end))


## Whoever is too far away to be in the same picture is only heard.
func _everybody(whom: Node3D, lines: Array, about: Dictionary) -> Array[Node3D]:
	var out: Array[Node3D] = [whom]
	for line: String in lines:
		var who := _who_says(line, about)
		if is_instance_valid(who.get("node")) and who.node not in out and who.node.is_visible_in_tree() and who.node.global_position.distance_to(whom.global_position) < TOGETHER:
			out.append(who.node)
	return out


func _offer(called: String, about: Dictionary) -> void:
	if not is_instance_valid(node) or game.together.away.on():
		return
	var options := []
	for each in also:
		var o: Array = each.call({"node": node, "name": called, "who": about.get("who", "")})
		if not o.is_empty():
			options.append(o)
	if not options.is_empty():
		game.hud.open_choice(called, options + [["Goodbye", game.hud.close]], game.hud.close)


## The same view of a thing and not of somebody, for as long as `stays` says so. `node` stands where the thing does and
## `size` is how large that is. `how` has front, the way it faces or INF for any, pitch, high and low.
func look_at_thing(whom: Node3D, size: Vector3, how: Dictionary, stays: Callable) -> void:
	_let_go()
	node = whom
	_all = [whom]
	_speaks = whom
	_told = false
	_tall = size.y
	_wide = size.x
	_middle = Vector3(0, size.y * 0.5, 0)
	_how = how
	_stays = stays
	_on = true
	_idle = 0
	if _may_move():
		_come_in()


func _is_touched() -> bool:
	if not is_instance_valid(node) or not is_instance_valid(_speaks):
		return false
	var at: Vector2 = game.hud.touched_at
	var middle := _on_screen(node.global_position + _middle)
	var top := _on_screen(_head())
	if middle == Vector2.INF or top == Vector2.INF:
		return false
	return at.distance_to(middle) < maxf(REACH, middle.distance_to(top) * 1.5)


# --- Who it is ----------------------------------------------------------------------------------------------------


## How much room somebody takes up as they stand there now.
static func room_of(who: Node3D) -> AABB:
	var box := AABB()
	for part: Node in [who] + who.find_children("*", "MeshInstance3D", true, false):
		if part is MeshInstance3D and part.mesh and part.is_visible_in_tree() and part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			var its: AABB = part.global_transform * part.get_aabb()
			box = box.merge(its) if box.has_volume() else its
	return box if box.has_volume() else AABB(who.global_position - Vector3(0.2, 0, 0.2), Vector3(0.4, 0.5, 0.4))


func _measure() -> void:
	var box := room_of(node)
	_tops.clear()
	for each in _all:
		var its := room_of(each)
		_tops[each] = Vector3(its.get_center().x, its.end.y, its.get_center().z) - each.global_position
		box = box.merge(its)
	_tall = clampf(box.size.y, 0.12, 3.0)
	_wide = clampf(maxf(box.size.x, box.size.z), 0.12, 4.0)
	_middle = box.get_center() - node.global_position


func _head() -> Vector3:
	if _speaks.has_method("face"):
		return _speaks.face() + Vector3(0, 0.34, 0)
	return _speaks.global_position + (_tops.get(_speaks, Vector3(0, 0.6, 0)) as Vector3)


func _on_screen(at: Vector3) -> Vector2:
	return Vector2.INF if game.view.is_position_behind(at) else game.view.unproject_position(at)


func _head_on_screen() -> Vector2:
	if _told and game.stories.looks_on():  # What is told about stands in the middle then, and not in front of it.
		return Vector2.INF
	if not is_instance_valid(_speaks) or not _speaks.is_visible_in_tree():
		return Vector2.INF
	var at := _on_screen(_head())
	return at if at != Vector2.INF and game.get_viewport().get_visible_rect().grow(20.0).has_point(at) else Vector2.INF


# --- The view -----------------------------------------------------------------------------------------------------


## Only from the garden or a beach as the player walks about in it. Whatever has a view of its own keeps it.
func _may_move() -> bool:
	return game.mode in [game.Mode.HOME, game.Mode.SHORE] and (not game.rooms.on() or not _how.is_empty()) and not game.travel.seated and not game.together.away.on() \
			and not game.quiet.resting() and not game.crabs.busy() and (has_view() or game.view.can_move()) and node.global_position.distance_to(game.person.global_position) < FAR


func _base() -> float:
	return game.shore.rotation.y if game.shore else game.crab.yaw()


func _come_in() -> void:
	var view: View = game.view
	if not has_view():
		_before = view.kept()
		_shot = view.shot
		_was_at = game.person.position
	var shape: Vector2 = game.get_viewport().get_visible_rect().size
	var high: float = _how.get("high", clampf(maxf(_tall / SHARE, _wide * 1.35 * shape.y / shape.x), HIGH[0], HIGH[1]))
	_yaw = _way_to_look()
	_framed = {"yaw": wrapf(_yaw - _base(), -PI, PI), "pitch": _how.get("pitch", lerpf(0.36, 0.17, smoothstep(0.4, 1.4, _tall))), "distance": high / (2.0 * tan(deg_to_rad(FOV) * 0.5)),
		"fov": FOV, "lift": high * (_how.get("low", LOW) - 0.5), "close": true}
	view.frame(_framed)
	_looked = false
	_change_view()
	var nipper: Nipper = game.nipper
	if nipper.body != node and nipper.body.is_visible_in_tree() and blocks(nipper.stands_at()) > 0.0:
		var inside: Node3D = nipper.body.get_parent()
		var at := node.global_position
		nipper.stand_back(inside.to_local(at), inside.to_local(at + 3.0 * Vector3(sin(_yaw), 0, cos(_yaw))))


func _change_view() -> void:
	if game.talks_by_zoom():
		game.view.fly()
		game.view.pace = PACE
	else:
		game.view.blink(HOLD, MELT)


## As near as can be to how the player was looking, but from in front and with nothing in between.
func _way_to_look() -> float:
	var now: float = game.view.global_rotation.y
	var at: Vector3 = node.global_position + _middle
	var to: Vector3 = game.person.global_position - at
	var front: float = atan2(to.x, to.z) if Vector2(to.x, to.z).length() > 0.4 else now
	if not _how.is_empty():  # A shelf is only of use from in front. What stands there is left out of the picture.
		return _how.front if _how.front < INF else now
	var best := now
	var least := INF
	for i in range(-12, 13):
		var yaw := now + i * TURN / 12.0
		var cost := 1.3 * absf(yaw - now) + 2.0 * maxf(0.0, absf(wrapf(yaw - front, -PI, PI)) - SIDE)
		cost += 1.2 * maxf(0.0, 0.45 - absf(wrapf(yaw - front, -PI, PI)))  # The player stands there.
		cost += 3.0 * _in_the_way(at, Vector2(sin(yaw), cos(yaw)))
		if cost < least:
			least = cost
			best = yaw
	return best


## How much stands between them and a view from that side.
func _in_the_way(at: Vector3, towards: Vector2) -> float:
	var out := 0.0
	var things := [[game.person.global_position, 1.6]]
	if game.shore == null:
		for item: Dictionary in game.sim.state.home.items:
			if game.home.things.has(int(item.uid)):
				things.append([game.home.things[int(item.uid)].global_position, ObjectModels.height(item.id) * (1.5 if item.id in ["tarp_shelter", "washing_line", "hammock", "hut", "cottage", "arbour"] else 1.0)])
		for plant: Dictionary in game.sim.state.home.plants:
			if game.home.things.has(int(plant.uid)):
				things.append([game.home.things[int(plant.uid)].global_position, PlantModels.height(plant.id, int(plant.stage)) if game.content.plants.has(plant.id) else 0.5])
	for spots: NeighbourSpots in game.whereabouts.spots.values():
		if is_instance_valid(spots) and spots.is_visible_in_tree():
			for one: NeighbourSpots.One in spots.ones.values():
				if is_instance_valid(one.node) and one.node.visible and one.node not in _all:
					things.append([one.node.global_position, 0.9])
	if game.shore:
		for part: Shore in game.shore.parts():
			for id: String in part.patches:
				things.append([part.patch_middle(id), 0.5])
			for tile: Vector2i in part.kinds:
				if part.kinds[tile] not in ["rock", "log"]:  # Those are low. The tall ones fade out by themselves, but not whole.
					things.append([part.global_transform * part.at(tile), 1.4])
	for each: Array in things:
		var off := Vector2(each[0].x - at.x, each[0].z - at.z)
		var along := off.dot(towards)
		if along > 0.3 and along < 7.0 and absf(off.cross(towards)) < 0.8 + _wide * 0.3:
			out += maxf(0.0, each[0].y + each[1] - at.y - along * 0.35)
	return minf(out, 3.0)


## Where the view is, or will be once it has flown there.
func _eye() -> Vector3:
	if not game.talks_by_zoom():
		return game.view.global_position
	var up: float = _framed.pitch
	return node.global_position + _middle + Vector3(sin(_yaw) * cos(up), sin(up), cos(_yaw) * cos(up)) * float(_framed.distance)


## Whether something that wide and high at `at` would hide a good part of whoever is talked to.
func is_in_front(at: Vector3, wide := 0.4, high := 0.5) -> bool:
	if not has_view() or not is_instance_valid(node):
		return false
	var foot := node.global_position + _middle - Vector3(0, _tall * 0.5, 0)
	var eye := _eye()
	var to := Vector2(eye.x - foot.x, eye.z - foot.z)
	var off := Vector2(at.x - foot.x, at.z - foot.z)
	var part := off.dot(to) / maxf(to.length_squared(), 0.01)  # 0 is beside them, 1 at the view.
	if part * to.length() < 0.1 or part > 1.0:
		return false
	return absf(off.cross(to.normalized())) < _wide * 0.5 * (1.0 - part) + wide * 0.5 and at.y + high > lerpf(foot.y + _tall * 0.3, eye.y, part)


## Done behind the old picture, so that nobody is seen to vanish.
func _leave_out() -> void:
	_looked = true
	var about: Array[Node3D] = []
	for group: Variant in game.wildlife.ashore.values() + [game.wildlife.at_home, game.wildlife.on_ice, game.kin.out]:
		if is_instance_valid(group) and group.is_visible_in_tree():
			for one: Critters.One in group.ones:
				about.append(one.node)
	for group: Variant in [game.crabs.at_home, game.crabs.ashore]:
		if is_instance_valid(group) and group.is_visible_in_tree():
			for pal: SmallCrabs.Pal in group.pals:
				about.append(pal.node)
	if not _how.is_empty():
		about.append(game.person)
		_leave_things_out()
	for each in about:
		if not is_instance_valid(each) or not each.visible or _all.any(func(who: Node3D) -> bool: return who == each or each.is_ancestor_of(who)):
			continue
		if _hides(each):
			each.visible = false
			_left_out.append(each)


## Furniture and plants in front of a shelf. They go by number, because a thing is made afresh whenever it changes.
func _leave_things_out() -> void:
	for uid: int in game.home.things:
		var thing: Node3D = game.home.things[uid]
		if thing.visible and thing.global_position.distance_to(node.global_position) > 0.1 and _hides(thing):
			game.home.show_thing(uid, false)
			_things_out.append(uid)


func _hides(each: Node3D) -> bool:
	var room := room_of(each)
	return is_in_front(Vector3(room.get_center().x, room.position.y, room.get_center().z), maxf(room.size.x, room.size.z), room.size.y)


func _bring_back() -> void:
	for each in _left_out:
		if is_instance_valid(each):
			each.visible = true
	_left_out.clear()
	for uid in _things_out:
		if game.home.things.has(uid):
			game.home.show_thing(uid, true)
	_things_out.clear()


## Whether somebody standing there would be in front of the view: 0 for not at all, up to 1.
func blocks(at: Vector3) -> float:
	if not is_instance_valid(node):
		return 0.0
	var off := at - node.global_position
	var yaw := _to_view()
	var towards := Vector2(sin(yaw), cos(yaw))
	var flat := Vector2(off.x, off.z)
	return clampf(1.6 - absf(flat.cross(towards)), 0.0, 1.0) if flat.dot(towards) > 0.0 else 0.0


## Where the view is from them, or will be as soon as it has got there.
func _to_view() -> float:
	if has_view():
		return _yaw
	var off: Vector3 = game.view.global_position - node.global_position
	return atan2(off.x, off.z)


## Which way they turn to be seen as well as to see: between the player and the view, in the space of `inside`.
func faces(inside: Node3D) -> float:
	var at := node.global_position
	var to: Vector3 = game.person.global_position - at
	var mine := atan2(to.x, to.z)
	var yaw := mine + clampf(wrapf(_to_view() - mine, -PI, PI), -SIDE, SIDE) * (0.85 if has_view() else 0.6)
	return yaw - inside.global_rotation.y


## Called by the game for every frame in which it aims the view. True while this does it.
func aims(dt: float) -> bool:
	if not has_view():
		return false
	if not is_instance_valid(node) or game.view.shot != "framed" or game.view.framed != _framed:  # Somebody else has taken the view over.
		_framed = {}
		return false
	game.view.follow(dt, _base(), node.global_position + _middle)
	if not _looked and not game.view.is_leaving():
		_bring_back()
		_leave_out()
	return true


func step(_dt: float) -> void:
	if not has_view() and not (_left_out.is_empty() and _things_out.is_empty()) and not game.view.is_leaving():
		_bring_back()
	if not _on:
		return
	if (game.hud.is_open() or _stays.is_valid() and _stays.call()) and is_instance_valid(node):
		_idle = 0
		return
	_idle += 1
	if _idle > 2 or not is_instance_valid(node):  # A choice or an answer may still come after the last line.
		_end()


## At once, for when they go somewhere else.
func finish() -> void:
	if _on:
		_end()
	_bring_back()


func _end() -> void:
	_on = false
	if game.hud.has_bubble():
		game.hud.close()
	if has_view() and game.view.shot == "framed" and game.view.framed == _framed:
		if game.person.position.distance_to(_was_at) > 0.5:
			_before.slide = Vector3.ZERO
		game.view.unframe(_shot, _before)
		_change_view()
	_framed = {}
	_let_go()


func _let_go() -> void:
	var over := _ended
	_ended = Callable()
	_how = {}
	_stays = Callable()
	node = null
	_all.clear()
	if over.is_valid():
		over.call()
