class_name SitAshore
extends Pastime
## Sitting down on the sand with something set out in front of you, for as long as anybody likes. The tea box opens so
## (play/home/boxes.gd), and anything else that is taken along can:
##
##   SitAshore.of(game).begin(things, lines, done)
##
## `things` is a Node3D with what is set out, drawn about its own middle, with the player at +z. It is seen
## from -x, so tall things belong at +x; if the view is from the other side, its children change sides. It is freed at the end.
## `lines` may have {step: what the big button says, do: what it does, out: what the way out is called, nobody: said when
## there is no company, joined: said when somebody sits down, with {name}}. `done` is called once, however it ends: the way
## out, the crab walking on, the game being put away. So use nothing up before then that has to come back.
##
## An animal with a name or somebody who stands near comes over if they have nothing else to tell, and goes back afterwards.
## `guest` is their name while they sit there, and guest_sips() and talk() have them drink and say something of their own.

const TAKES := {"tea_box": "sit_tea"}  ## What can be used from the satchel ashore: id to its button, in words.satchel. Its set has `ashore(thing)`.
const FRONT := 0.78  ## Metres from the player to the middle of what is set out.
const NEAR := 11.0  ## Metres from which somebody comes.
const COMES := 2.5  ## Seconds until they set off.
const LONGEST := 14.0  ## Somebody still on their way after so long is as near as they get.
const WALKS := 0.95

var guest := ""  ## What they are called, or "".
var _things: Node3D
var _lines := {}
var _done := Callable()
var _shore: Shore
var _yaw := 0.0
var _side := 1.0  ## Which side of the player it is seen from.
var _who := {}  ## Whoever comes: {kind: "named" or "folk", id, node, spots, walker, from, stands, there, t}.
var _in := 0.0


## The one there is, made the first time it is asked for.
static func of(main: Node) -> SitAshore:
	var one: SitAshore = main.pastimes.named("sit_ashore")
	if one == null:
		one = SitAshore.new(main)
		one.id = "sit_ashore"
		main.pastimes.all.append(one)
		main.pastimes.add_child(one)
	return one


## Without anything to set out it is only a new home being opened. `on` says afterwards whether there was room to sit down.
func begin(things: Node3D = null, lines := {}, done := Callable()) -> void:
	if things == null:
		return
	var room := _room() if may_begin(game.shore) else {}
	if room.is_empty() or on:
		things.queue_free()
		return
	_things = things
	_lines = lines
	_done = done
	_yaw = room.yaw
	_shore = room.part
	start()


## A way to look with an open square in front, towards the sea if there is one: {yaw, part}, or {}.
func _room() -> Dictionary:
	var part: Shore = game.ashore.part()
	var tile: Vector2i = game.walker.tile
	if part == null or game.walker.is_walking() or game.chill.on_ice():
		return {}
	for way: Vector2i in [Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		if part.can_walk(tile + way) and absf(part.at(tile + way).y - part.at(tile).y) < 0.12 and not _is_taken(tile + way):
			return {"yaw": atan2(way.x, way.y), "part": part}
	return {}


func _is_taken(tile: Vector2i) -> bool:
	return game.whereabouts.tiles().has(tile)


func began() -> void:
	_in = 0.0
	_who = {}
	guest = ""
	var here: Vector3 = _shore.at(game.walker.tile)
	_side = 1.0 if cos(_yaw) > -0.5 else -1.0
	look_from = {"at": func() -> Vector3: return game.person.global_position + Basis(Vector3.UP, _shore.rotation.y + _yaw) * Vector3(0, 0.30, 0.72), "yaw": _yaw + _side * 1.25, "pitch": 0.30, "distance": 5.0, "fov": 44.0, "lift": 0.0}
	game.uses.sit_here(_yaw)
	_shore.add_child(_things)
	_things.position = here + Vector3(sin(_yaw), 0, cos(_yaw)) * FRONT
	_things.rotation.y = _yaw + PI
	if _side < 0.0:
		_change_sides()
	if not game.view.still:
		_things.scale = Vector3.ONE * 0.05
		_things.create_tween().tween_property(_things, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.35)
	sound("cloth", 0.7)


func _change_sides() -> void:
	for one: Node3D in _things.get_children():
		one.position.x = -one.position.x
		one.rotation.y = -one.rotation.y


func ended() -> void:
	if is_instance_valid(_things):
		_things.queue_free()
	_things = null
	_send_back()
	game.person.cup = false
	if game.person.action == "floor":
		game.walker.get_up()
	var then := _done
	_done = Callable()
	if then.is_valid():
		then.call()


func way_out() -> String:
	return _lines.get("out", super())


func next_step() -> Dictionary:
	return {"say": _lines.step, "do": _lines["do"]} if _lines.has("step") and _lines.has("do") and game.person.action == "floor" else {}


func step(dt: float) -> void:
	if _who.has("walker") and is_instance_valid(_who.node) and _who.node is PersonModel:
		_who.walker.step(dt)
	if not on:
		return
	if not is_instance_valid(_shore) or game.shore == null or not is_instance_valid(_things) or _shore not in game.shore.parts():
		leave()
		return
	var before := _in
	_in += dt
	if before < COMES and _in >= COMES:
		_who = _nearest()
		if _who.is_empty():
			if _lines.get("nobody", "") != "" and _is_empty():
				say(_lines.nobody, 4.0)
		else:
			_fetch()
	if not _who.is_empty() and not _who.there:
		_who.t += dt
		if not is_instance_valid(_who.node) or not _who.node.is_visible_in_tree():
			_who = {}
		elif _who.t > LONGEST:
			_sits_down()


# --- Company ----------------------------------------------------------------------------------------------------------


## Whoever is nearest and only has everyday things to say. Nobody is fetched away from news, or from being hurt or shy, and
## nobody comes while somebody is already here for the hamper: one guest at a time.
func _nearest() -> Dictionary:
	if game.wild.company.who != "":
		return {}
	var best := {}
	var least := NEAR
	var me: Vector3 = game.person.global_position
	var spots: Variant = game.whereabouts.spots.get(_shore.place)
	if is_instance_valid(spots):
		for id: String in spots.ones:
			var one: NeighbourSpots.One = spots.ones[id]
			if one.held or one.is_busy() or one.live.is_valid() or one.tile == NeighbourSpots.NOWHERE or one.keeps > 0.0 or not one.node.visible or not Named.is_met(game.sim, id) or game.neighbours.manner(id) != "talks" or _busy_act(one.act):
				continue
			var off: float = one.node.global_position.distance_to(me)
			if off < least:
				least = off
				best = {"kind": "named", "id": id, "node": one.node, "spots": spots, "from": one.tile, "there": false, "t": 0.0}
	if not best.is_empty():
		return best
	for who: String in _shore.people:
		var p: PersonModel = _shore.people[who]
		if not is_instance_valid(p) or not p.visible or p.action != "" or not Folk.is_known(game.sim, who) or Folk.has_news(game.sim, who, Folk.usual_place(game.sim, who)):
			continue
		var off := p.global_position.distance_to(me)
		if off < least:
			least = off
			best = {"kind": "folk", "id": who, "node": p, "from": _shore.spot(who), "there": false, "t": 0.0}
	return best


## Whether nobody at all is about. Somebody with news stays where they are, and is found there.
func _is_empty() -> bool:
	var spots: Variant = game.whereabouts.spots.get(_shore.place)
	var here: Array = _shore.people.values()
	if is_instance_valid(spots):
		here += spots.ones.values().map(func(one: NeighbourSpots.One) -> Node3D: return one.node)
	return not here.any(func(n: Variant) -> bool: return is_instance_valid(n) and n.visible and n.global_position.distance_to(game.person.global_position) < NEAR * 1.5)


func _busy_act(act: String) -> bool:
	return act in ["sleep", "swim"]


## Beside what is set out and on its far side, so that both faces are seen, never on top of anybody.
func _seat() -> Vector2i:
	var tile: Vector2i = game.walker.tile
	var way := Vector2i(roundi(sin(_yaw)), roundi(cos(_yaw)))
	var away := Vector2i(way.y, -way.x) * -int(_side)
	for t: Vector2i in [tile + way + away, tile + way * 2 + away, tile + way * 2, tile + away, tile + way - away, tile - away]:
		if _shore.can_walk(t) and not _is_taken(t) and absf(_shore.at(t).y - _shore.at(tile).y) < 0.2:
			if t == tile + way - away or t == tile - away:  # Only this side has room, so look from the other.
				_side = -_side
				look_from.yaw = _yaw + _side * 1.25
				_change_sides()
			return t
	return NeighbourSpots.NOWHERE


func _fetch() -> void:
	var to := _seat()
	if to == NeighbourSpots.NOWHERE:
		_who = {}
		return
	_who.tile = to
	if _who.kind == "named":
		var size: float = _who.node.scale.x
		if not _who.spots.go(_who.id, to, _sits_down, maxf(1.0, WALKS / maxf(float(_who.node.about.get("speed", 0.4)) * size, 0.05))):
			_who = {}
		return
	var from: Vector2i = _who.from
	var part := _shore
	_who.yaw = _who.node.rotation.y
	_who.stands = part.stands.has(_who.id)
	_who.walker = Walker.new(_who.node)
	_who.walker.enter(from, part.at, func(t: Vector2i) -> bool: return part.can_walk(t) and t != game.walker.tile or t == from)
	_who.walker.go([to] as Array[Vector2i], false, _sits_down)
	if not _who.walker.is_walking():
		_who = {}


func _sits_down() -> void:
	if not on or _who.is_empty() or _who.there or not is_instance_valid(_who.node):
		return
	_who.there = true
	var to: Vector3 = _things.global_position - _who.node.global_position
	var face := atan2(to.x, to.z) - _shore.global_rotation.y
	if _who.kind == "named":
		_who.spots.stop(_who.id)
		_who.spots.hold(_who.id, face)
		guest = Named.about(_who.id).name
		Named.share(game.sim, _who.id, game.clock.now())
	else:
		_who.walker.take_seat(Transform3D(Basis(Vector3.UP, face), _who.node.position + ObjectModels.SEATS["rug:sit"][0]), "floor")
		guest = Folk.called(_who.id, game.sim)
	if _lines.get("joined", "") != "":
		say((_lines.joined as String).format({"name": guest}), 4.0)
	note(12, 0.3)


## They drink or eat with the player.
func guest_sips() -> void:
	if guest == "" or not is_instance_valid(_who.get("node")):
		return
	if _who.kind == "folk":
		_who.node.set("cup", true)
	elif _who.node.has_method("sip"):
		_who.node.sip()


## Something of their own, of what they say on any day. Returns whether they had anything.
func talk() -> bool:
	if guest == "" or not is_instance_valid(_who.get("node")):
		return false
	var line := ""
	if _who.kind == "named":
		line = Named.small_talk(game.sim, _who.id, TeaParty.TABLE)
		if line != "":
			Named.heard(game.sim, _who.id, line)
	else:
		var said := Folk.table_talk(game.sim, _who.id)
		if said.size() == 1:  # A longer one belongs to a talk.
			line = said[0]
	if line == "" or line.contains(": ") and line.find(": ") < 14:
		return false
	game.sound.answer(_who.id)
	say(game.islanders.fill(line), 6.0, guest)
	return true


func _send_back() -> void:
	var who := _who
	guest = ""
	_who = {}
	if who.is_empty() or not is_instance_valid(who.node):
		return
	if who.kind == "named":
		if is_instance_valid(who.spots) and who.spots.has(who.id):
			who.spots.let_go(who.id)
			var id: String = who.id
			var home: Vector2i = who.from
			who.spots.go(id, home)
		return
	who.node.set("cup", false)
	if not is_instance_valid(_shore) or game.shore == null:
		return
	who.there = true
	_who = who  # Until they are back: step() goes on walking them.
	var node: PersonModel = who.node
	var yaw: float = who.yaw
	who.walker.go([who.from] as Array[Vector2i], false, func() -> void:
		if is_instance_valid(node):
			node.rotation.y = yaw)
