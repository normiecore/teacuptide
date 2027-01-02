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
## The view is in front of them, turns no further than it must for that, and has nothing between (play/clear_side.gd). It holds
## still until it is over, and they turn to it and look into it, so that they talk to whoever holds the phone. The picture melts from one view to the other, with
## nothing dark in between: a quick zoom made people dizzy, and a quick dark fade is a flash. Whoever likes the zoom can
## choose it in Settings (main.talks_by_zoom), and it is slower than it first was.
## An animal that happens to stand in front of them is left out of the picture until the view goes back, and no other walks in.

const FOV := 34.0
const HIGH := [1.9, 5.6]  ## The least and the most metres of the world that fit in the picture from top to bottom.
const SHARE := 0.27  ## How much of that somebody takes up.
const SIDE := 1.15  ## Radians they turn from the player towards a view that has stayed where it was.
const ASIDE := 0.2  ## Radians they turn from the view towards the player, so that nobody stands square on like a photograph.
const EASES := 0.9  ## Radians the view may be off from where the player stands, for somebody who can turn to it.
const FIXED := 0.35  ## The same from straight in front of somebody who can't, because they sit somewhere.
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
var _speaks_up := false  ## Whether they have a voice: a person, or somebody with a line of their own in this talk.
var _told := false  ## Whether the line is about them, and isn't theirs.
var _ended := Callable()
var _left_out: Array[Node3D] = []  ## Who isn't drawn meanwhile, because they stood in front.
var _things_out: Array[int] = []  ## The same for furniture and plants.
var _how := {}  ## How a thing is looked at, if it is one. See look_at_thing.
var _stays := Callable()
var _low := LOW  ## How far down the screen their middle is now.
var _clear: ClearSide
var _way: ClearWay
var _desk: Node3D  ## Stands where somebody works. See work_at.
var _tilt := 0.0  ## How steeply it looks down on them.
var _shy := false  ## They won't talk, and look away.
var _melted := false  ## It melted there, so it melts back.
var _passing := []  ## Everyday words that are being said: [who, what they are called, the lines to come, about, this line].
var _looked := false  ## Whether that has been seen to since the view came in.


func _init(main: Node) -> void:
	game = main
	_clear = ClearSide.new(main)
	_way = ClearWay.new(main)


func is_on() -> bool:
	return _on


## Whether the view is held by this just now.
func has_view() -> bool:
	return not _framed.is_empty()


## `about` may have: again, called when the same one is touched after the last line, which gives another line or "";
## cast, as above; ended, called once it is over, however it ended; who, an id for `also`; alone = true to have only them in the picture, and the others heard; and view = false to leave the view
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
		_shy = about.get("shy", false)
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
	_speaks_up = Folk.people().has(about.get("who", "")) or lines.any(func(line: String) -> bool: return not line.begins_with(Sayings.TOLD) and _who_says(line, about).is_empty())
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


## Everyday words over somebody's head, a line at a time, which go by themselves. The view stays, nothing waits for a touch,
## and the player can walk on. It is how whoever has nothing to tell is known from whoever has. Where something can be given
## to them, they are still asked about it.
func in_passing(whom: Node3D, called: String, lines: Array, about := {}) -> void:
	if not _offers(whom, called, about).is_empty():
		talk(whom, called, lines, Callable(), about.merged({"view": false}))
		return
	var told: bool = (lines[0] as String).begins_with(Sayings.TOLD)  # About them, so nobody says it.
	var line: String = (lines[0] as String).trim_prefix(Sayings.TOLD)
	_passing = [whom, called, lines.slice(1), about, line]
	game.hud.say(line, (1.8 + line.length() * 0.055) * maxf(1.0, Paper.text), "" if told else called, false, [], Callable() if told else game.scenes.above(whom))
	said.emit(lines[0])
	if told:
		return
	var mood: Variant = whom.get("mood")
	game.sound.voice(str(about.get("who", "")), line, mood if mood is String else "", 1.0)
	if "talking" in whom:
		whom.talking = 0.6 + line.length() * 0.04


## The next of them, once the one before has been up for as long as it takes to read. Anything else that is said ends it.
func _pass_on() -> void:
	if _passing.is_empty() or game.hud.toast_text() == _passing[4]:
		return
	var it := _passing
	_passing = []
	if game.hud.toast_text() == "" and not it[2].is_empty() and is_instance_valid(it[0]) and not game.hud.is_open():
		in_passing(it[0], it[1], it[2], it[3])


func _say(bubble: Bubble, line: String, whom: Node3D, called: String, about: Dictionary) -> void:
	var who := _who_says(line, about)
	var here := is_instance_valid(who.get("node"))
	_speaks = who.node if here else whom
	# What somebody does is no line of theirs, so their name isn't over it. It stays for whoever never says a word, because there it tells who that is.
	bubble.speaker(who.name if not who.is_empty() else "" if _speaks_up and line.begins_with(Sayings.TOLD) else called)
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
	if about.get("alone", false):
		return out
	for line: String in lines:
		var who := _who_says(line, about)
		if is_instance_valid(who.get("node")) and who.node not in out and who.node.is_visible_in_tree() and who.node.global_position.distance_to(whom.global_position) < TOGETHER:
			out.append(who.node)
	return out


func _offer(called: String, about: Dictionary) -> void:
	if not is_instance_valid(node) or game.together.away.on():
		return
	var options := _offers(node, called, about)
	if not options.is_empty():
		game.hud.open_choice(called, options + [["Goodbye", game.hud.close]], game.hud.close)


func _offers(whom: Node3D, called: String, about: Dictionary) -> Array:
	return also.map(func(each: Callable) -> Array: return each.call({"node": whom, "name": called, "who": about.get("who", "")})).filter(func(o: Array) -> bool: return not o.is_empty())


## Work seen by whoever does it: from where they stand or sit, and they aren't in the picture. `at` is the middle of it, in the
## world, and `thing` the node it is done at. `how` as for look_at_thing. Without `front` it is seen from `from`, where they are.
## It can be called again for the next piece of work at the same place. Everything that is done by hand up close uses this.
func work_at(thing: Node3D, at: Vector3, from: Vector3, how: Dictionary, stays: Callable) -> void:
	if is_instance_valid(_desk):
		_desk.queue_free()
	_desk = Node3D.new()
	thing.get_parent().add_child(_desk)
	_desk.global_position = at
	var full := {"front": atan2(from.x - at.x, from.z - at.z), "low": 0.5, "first": true, "plain": true, "floor": thing.global_position.y}
	full.merge(how, true)
	look_at_thing(_desk, Vector3.ZERO, full, stays)


## Whether that is still what the view is of. It isn't once somebody has been called away.
func is_at_work() -> bool:
	return has_view() and is_instance_valid(_desk) and node == _desk


## Which way it is seen from: how far round, in the space of `inside`.
func side_of(inside: Node3D) -> float:
	return wrapf(_yaw - inside.global_rotation.y, -PI, PI)


## The work is done. The view goes back at once, and what was left out comes back behind the old picture.
func stop_work() -> void:
	if _on and is_instance_valid(_desk) and node == _desk:
		_end()


## The same view of a thing and not of somebody, for as long as `stays` says so. `node` stands where the thing does and
## `size` is how large that is. `how` has front, the way it is seen from (or INF, for from where the player is), pitch, high and low, and perhaps
## keeps, uids that are part of what is looked at, without, uids that aren't to be seen, floor, how high the ground is there, first,
## when it is the player who looks, so that they aren't in the picture, plain, for nothing that looks on from behind, and all,
## points in the world that the giant crab shouldn't hide.
## Whatever stands between is left out of it (play/clear_way.gd), and the view never goes into anything that can't be.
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


## Somebody is seen as in a talk, with nothing said, for as long as `stays` says so: whoever is being dressed ashore. Right after a
## talk the view is there already. `low` leaves room for a tray under them. `shy`: they don't look into the view.
func stay_with(whom: Node3D, low: float, stays: Callable, shy := false) -> void:
	_let_go()
	node = whom
	_all = [whom]
	_speaks = whom
	_told = false
	_shy = shy
	_low = low
	_measure()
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
	return (game.mode in [game.Mode.HOME, game.Mode.SHORE] and not game.together.away.on() or game.mode == game.Mode.VISITING and game.together.lent.on()) and (not game.rooms.on() or not _how.is_empty()) and not game.travel.seated \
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
	var distance := high / (2.0 * tan(deg_to_rad(FOV) * 0.5))
	var was := view.global_rotation.y
	_choose(high, distance, _how.get("pitch", lerpf(0.36, 0.17, smoothstep(0.4, 1.4, _tall))))
	_framed = {"yaw": wrapf(_yaw - _base(), -PI, PI), "pitch": _tilt, "distance": distance,
		"fov": FOV, "lift": high * (_how.get("low", _low) - 0.5), "close": true}
	view.frame(_framed)
	_looked = false
	_melted = not game.talks_by_zoom() or absf(wrapf(_yaw - was, -PI, PI)) > View.WIDE  # That far would be a sweep.
	_change_view()
	var nipper: Nipper = game.nipper
	if nipper.body != node and nipper.body.is_visible_in_tree() and blocks(nipper.stands_at()) > 0.0:
		var inside: Node3D = nipper.body.get_parent()
		var at := node.global_position
		nipper.stand_back(inside.to_local(at), inside.to_local(at + 3.0 * Vector3(sin(_yaw), 0, cos(_yaw))))


func _change_view() -> void:
	if _melted:
		game.view.blink(HOLD, MELT)
	else:
		game.view.fly()
		game.view.pace = PACE


## From in front, as near as can be to how the player was looking, and with nothing in between.
func _choose(high: float, distance: float, pitch: float) -> void:
	_yaw = game.view.global_rotation.y
	_tilt = pitch
	if not _how.is_empty():
		var front: float = _how.front
		if front == INF:
			var off: Vector3 = game.person.global_position - node.global_position
			front = atan2(off.x, off.z) if Vector2(off.x, off.z).length() > 0.3 else _yaw
		var way := _clear.nearest(node.global_position + _middle, front, pitch, distance, _how.get("plain", false), _how.get("all", []))
		_yaw = way[0]
		_tilt = way[1]
		return
	var at := node.global_position + _middle
	var to: Vector3 = game.person.global_position - at
	var player := atan2(to.x, to.z) if Vector2(to.x, to.z).length() > 0.4 else INF
	var turns := _can_turn()
	var found := _clear.best({"at": at, "tall": _tall, "wide": _wide, "high": high, "distance": distance, "pitch": pitch, "now": _yaw, "reach": View.WIDE if game.talks_by_zoom() else INF, "aside": player,
			"front": player if turns else node.global_rotation.y, "eases": EASES if turns else FIXED}, _all)
	_yaw = found[0]
	_tilt = found[1]


## Whoever sits, or has a perch or a burrow at home, stays as they are.
func _can_turn() -> bool:
	if node is PersonModel:
		return node.action == ""
	return not node is Animal or node.get_parent() is NeighbourSpots or node.get_parent() is Crablets


## Where the view is, or will be once it has flown there.
func _eye() -> Vector3:
	if _melted:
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


## Everybody who might stand in front of a view, without whoever is in `but`.
func who_is_about(but := []) -> Array[Node3D]:
	var about: Array[Node3D] = []
	if game.person not in but:
		about.append(game.person)
	for g: Company.Guest in game.together.company.people.values():
		if not g.down:
			about.append(g.person)
	if game.shore:
		about.append_array(game.shore.people.values())
	for group: Variant in game.wildlife.ashore.values() + [game.wildlife.at_home, game.wildlife.on_ice, game.kin.out]:
		if is_instance_valid(group) and group.is_visible_in_tree():
			for one: Critters.One in group.ones:
				about.append(one.node)
	for group: Variant in [game.crabs.at_home, game.crabs.ashore]:
		if is_instance_valid(group) and group.is_visible_in_tree():
			for pal: SmallCrabs.Pal in group.pals:
				about.append(pal.node)
	return about


## The best way to see something that is worked at, as [yaw, pitch]: from `front` or as near to it as can be. See ClearSide.nearest.
func clearest(at: Vector3, front: float, pitch: float, distance: float) -> Array:
	return _clear.nearest(at, front, pitch, distance)


## The same for somebody, with nothing that stands about in between. See ClearSide.best.
func clear_side(who: Dictionary, out: Array) -> Array:
	return _clear.best(who, out)


## Whether somebody can be made out from an eye. See ClearSide.can_see and ClearSide.solid_round.
func can_see(eye: Vector3, at: Vector3, high: float, things: Array) -> bool:
	return _clear.can_see(eye, at, high, things)


func solid_round(at: Vector3, far: float) -> Array:
	return _clear.solid_round(at, far)


## See ClearSide.open_way.
func open_way(eye: Vector3, yaw: float, room: float, turns: Array) -> float:
	return _clear.open_way(eye, yaw, room, turns)


## Done behind the old picture, so that nobody is seen to vanish.
func _leave_out() -> void:
	_looked = true
	var about := who_is_about()
	if not _how.is_empty():
		if _how.get("first", false):
			game.person.visible = false
			_left_out.append(game.person)
		var at := node.global_position + _middle
		_way.hide(_eye(), at, 2.0 * float(_framed.distance) * tan(deg_to_rad(FOV) * 0.5), _framed.lift, _how.get("floor", node.global_position.y), _how.get("keeps", []), about)
		for uid: int in _how.get("without", []):
			if game.home.things.has(uid) and game.home.things[uid].visible:
				game.home.show_thing(uid, false)
				_things_out.append(uid)
		return
	if game.shore == null and not game.rooms.on():
		_leave_things_out()
	for each in about:
		if not is_instance_valid(each) or not each.visible or _all.any(func(who: Node3D) -> bool: return who == each or each.is_ancestor_of(who)):
			continue
		if _hides(each):
			each.visible = false
			_left_out.append(each)


## Furniture and plants in front of somebody in a garden so full that no side is clear. They go by number, because a thing is made afresh whenever it changes.
func _leave_things_out() -> void:
	var who := {"at": node.global_position + _middle, "tall": _tall, "wide": _wide}
	for uid: int in game.home.things:
		var thing: Node3D = game.home.things[uid]
		var off := thing.global_position.distance_to(node.global_position)
		if thing.visible and off < _framed.distance + 3.0 and _clear.covers(thing, who, _eye()):  # They may stand right under an arch.
			game.home.show_thing(uid, false)
			_things_out.append(uid)
	game.home.listened_to.assign(_all)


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
	if game.home:
		game.home.listened_to.clear()
	_way.bring_back()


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


## Which way they turn, in the space of `inside`: to the view, and a little to the player. Without a view of their own it is
## between the two. `whom` is asked about when nobody has the view, for a word in passing: then it is to the player.
func faces(inside: Node3D, whom: Node3D = null) -> float:
	var them := node if is_instance_valid(node) else whom
	if not is_instance_valid(them):  # Gone in the meantime.
		return 0.0
	var at := them.global_position
	var to: Vector3 = game.person.global_position - at
	var mine := atan2(to.x, to.z)
	if them != node:
		return mine - inside.global_rotation.y
	var off := wrapf(_to_view() - mine, -PI, PI)
	var yaw := _yaw - clampf(off, -ASIDE, ASIDE) if has_view() else mine + clampf(off, -SIDE, SIDE) * 0.6
	return yaw - inside.global_rotation.y


## Whoever speaks looks into the view, not past it at where the player stands.
func _look_at_us() -> void:
	for one in _all:
		if is_instance_valid(one) and "gaze" in one:
			one.gaze = game.view.global_position if has_view() and _how.is_empty() and not _shy and (one == node or one == _speaks) else Vector3.INF


## Called by the game for every frame in which it aims the view. True while this does it.
func aims(dt: float) -> bool:
	if not has_view():
		return false
	if not is_instance_valid(node) or game.view.shot != "framed" or game.view.framed != _framed:  # Somebody else has taken the view over.
		_framed = {}
		return false
	game.view.follow(dt, _base(), node.global_position + _middle)
	if not game.view.is_leaving():
		_look_at_us()
	if not _looked and not game.view.is_leaving():
		_bring_back()
		_leave_out()
	return true


func step(_dt: float) -> void:
	if not _on and game.mode in [game.Mode.HOME, game.Mode.SHORE] and not game.rooms.on():
		_clear.learn()
	if not has_view() and (_way.is_on() or not (_left_out.is_empty() and _things_out.is_empty())) and not game.view.is_leaving():
		_bring_back()
	_pass_on()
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
	_low = LOW
	_stays = Callable()
	for one in _all:
		if is_instance_valid(one) and "gaze" in one:
			one.gaze = Vector3.INF
	node = null
	_all.clear()
	if over.is_valid():
		over.call()
