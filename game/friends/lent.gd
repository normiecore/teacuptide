class_name Lent
extends VisitPart
## A friend's wheel or workbench, used by a guest. It works on a copy of the thing that only this phone has, so nothing of
## the host's changes: what a guest makes comes out of their own satchel and goes into it. Clay that isn't finished waits in
## their own home, and lies on the next wheel they sit down at in somebody else's.
##
## And what everybody else sees of whoever sits at a wheel, host or guest: the clay under their hands. Between phones:
##   clay {u, c, m}   I am at the wheel with this number, making this. Without c, no longer.

const Craft := preload("res://play/home/craft.gd")
const NUMBER := -7  ## Of the copy. No thing has such a number.
const TAKES := ["workbench", "potters_wheel"]
const EVERY := 0.8  ## Seconds between two times the others hear how the clay looks, if it has changed.
const SHOWN := "their_clay"

var thing := {}  ## The copy, while it is in use.
var _of := 0  ## The number the thing has at the host's.
var _next := 0.0
var _told := ""
var _at := 0  ## The wheel the others know me to be at.
var _seen := {}  ## Others at a wheel, by id: {u, c, m, node, drawn}.


func on() -> bool:
	return not thing.is_empty()


func _craft() -> HomeSet:
	return game.furniture.sets.craft


## The thing itself, as it stands in the friend's home.
func node() -> Node3D:
	return game.here_home().things.get(_of)


func part(name: String) -> Node3D:
	return game.here_home().part_of(_of, name)


## What a thing goes by where it stands.
func number_of(what: Dictionary) -> int:
	return _of if int(what.uid) == NUMBER else int(what.uid)


func use(what: Dictionary) -> bool:
	if not visit.away.on() or Hanging.of(what.id) not in TAKES:
		return false
	if on():
		return true
	if Hanging.of(what.id) == "potters_wheel":
		if _waiting().is_empty() and not Pottery.can_pay(game.sim):
			_craft().say("no_clay")
			return true
		game.uses.sit(what, func() -> void:
			_borrow(what)
			_craft()._begin(NUMBER))
		return true
	game.walker.go(game.here_sim().cells(what.id, Sim.tile_of(what), int(what.turn)), true, func() -> void:
		if game.here_home().things.has(int(what.uid)):
			_borrow(what)
			_craft()._to_bench(NUMBER))
	return true


func _borrow(what: Dictionary) -> void:
	_of = int(what.uid)
	thing = {"uid": NUMBER, "id": what.id, "tile": what.tile, "turn": what.turn, "look": _waiting() if Hanging.of(what.id) == "potters_wheel" else {}}


## Clay a guest got up from at somebody's wheel.
func _waiting() -> Dictionary:
	var kept: Variant = game.sim.state.friends.get("clay")
	return kept.duplicate(true) if kept is Dictionary and kept.has("clay") else {}


## Every frame at somebody else's home, also in the kept copy of it.
func work(dt: float) -> void:
	if not on():
		return
	var craft := _craft()
	if not craft._pot.is_empty():
		craft._turn_wheel(dt)
	elif not craft._bench.is_empty():
		craft._at_bench(dt)
	if craft._pot.is_empty() and craft._bench.is_empty():
		_give_back()


## At once, for when the page turns.
func put_down() -> void:
	if not on():
		return
	if not _craft()._pot.is_empty():
		_craft()._leave()
	elif not _craft()._bench.is_empty():
		_craft()._leave_bench()
	_give_back()


func _give_back() -> void:
	if Hanging.of(thing.id) == "potters_wheel":
		if thing.look.has("clay") and float(thing.look.get("open", 1.0)) > 0.0:
			game.sim.state.friends.clay = thing.look
		else:
			game.sim.state.friends.erase("clay")
		game.sim.dirty = true
		var wheel := node()
		if wheel and part("head"):
			_show_own(part("head"), true)
			if part("head").has_node("my_clay"):
				part("head").get_node("my_clay").queue_free()
	thing = {}


## My clay on their wheel. Theirs, if some waits there, is out of sight meanwhile.
func my_clay(head: Node3D) -> MeshInstance3D:
	if head.has_node("my_clay"):
		return head.get_node("my_clay")
	_show_own(head, false)
	var out := MeshInstance3D.new()
	out.name = "my_clay"
	head.add_child(out)
	return out


func _show_own(head: Node3D, yes: bool) -> void:
	if head.has_node("clay"):
		head.get_node("clay").visible = yes


# --- What the others see ------------------------------------------------------------------------------------------


func began() -> void:
	_told = ""
	_at = 0


func ended() -> void:
	put_down()
	for id: String in _seen.keys():
		_clear(id)


func went(id: String) -> void:
	_clear(id)


func moved_place() -> void:
	put_down()


func step(dt: float) -> void:
	_tell(dt)
	for id: String in _seen:
		_draw(id, dt)


func _tell(dt: float) -> void:
	_next -= dt
	var craft := _craft()
	var page: Potting = craft.potting
	if is_instance_valid(page) and not craft._pot.is_empty():
		if _next > 0.0:
			return
		_next = EVERY
		_at = _of if on() else int(craft._pot.uid)
		var now := {"u": _at, "c": page.clay(), "m": page.makes}
		if JSON.stringify(now) != _told:
			_told = JSON.stringify(now)
			visit.party.tell("clay", now)
	elif _at != 0:
		visit.party.tell("clay", {"u": _at})
		_at = 0
		_told = ""


## For somebody who has just come.
func came(_id: String) -> void:
	_told = ""


func told(id: String, what: String, with: Dictionary) -> bool:
	if what != "clay":
		return false
	_clear(id)
	if with.get("c") is Dictionary and visit.party.may(id, "clay", 6.0, 2.0):
		_seen[id] = {"u": Friends.whole(with.get("u")), "c": Pottery.tidy(with.c), "m": with.m if with.get("m") is String and Pottery.MAKES.has(with.m) else "pot", "node": null}
	return true


func _clear(id: String) -> void:
	var one: Dictionary = _seen.get(id, {})
	_seen.erase(id)
	if is_instance_valid(one.get("node")):
		_show_own(one.node.get_parent(), true)
		one.node.name = "gone"
		one.node.queue_free()


func _draw(id: String, dt: float) -> void:
	var one: Dictionary = _seen[id]
	if not visit.company.people.has(id) or visit.company.people[id].down:
		return
	var head: Node3D = game.here_home().part_of(one.u, "head")
	if head == null:
		return
	head.rotation.y = fposmod(head.rotation.y + Craft.SPIN * dt, TAU)
	if is_instance_valid(one.node):
		return
	_show_own(head, false)
	var shown: MeshInstance3D = game.look.put_mesh(Craft.clay_mesh(one.c, one.m), head, Vector3(0, Craft.Models.HEAD.y, 0))
	shown.name = SHOWN
	one.node = shown
