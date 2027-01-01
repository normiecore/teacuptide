class_name VisitingCrabs
extends RefCounted
## The small crabs that come along on a visit, and how both phones see them. friends/together.gd holds it.

const VISITOR := 900001  ## Friends' crabs are numbered from here, clear of the home's own.

var together: Together
var _next_visitor := VISITOR
var _pals_at := {}  ## Where each was last said to be going, and what it sits on there.
var game: Node:
	get: return together.game


func _init(of: Together) -> void:
	together = of


func visiting_crabs() -> Array:
	return together._visitors.values()


## Everybody brings one. It goes where it likes, as the home's own do.
func _show_visitor(id: String) -> void:
	var c: Dictionary = together._card(id).crab
	if c.is_empty():
		together._visitors.erase(id)
		return
	var had: Dictionary = together._visitors.get(id, {})
	if had.is_empty():
		c.uid = _next_visitor
		_next_visitor += 1
	else:
		c.uid = had.uid
	c.by = together.called(id)
	c.out = true
	together._visitors[id] = c


func pet_visitor(p: SmallCrabs.Pal) -> void:
	p.squash = 1.0
	p.joy = maxf(p.joy, 0.8)
	p.wait = maxf(p.wait, 3.0)
	game.crabs.at_home.face(p, game.person.position)
	game.buzz(0.2)
	game.sound.effect("chirp", 0.85 + 0.5 * fposmod(hash(p.c.kind) * 0.618, 1.0), 0.8)
	together.say("crab_with", {"crab": game.sim.crabs.kinds[p.c.kind].name, "name": p.c.by})
	if together.party:
		together.party.tell("joy", {"uids": [int(p.c.uid)]})


## The player has petted one of their own, which stops where it is. The guests see that.
func petted(p: SmallCrabs.Pal) -> void:
	if not together.hosting() or together.my_place() != 0:  # One that has come into a room is seen only there.
		return
	if not p.path.is_empty():
		_pal_went(p, p.tile, {})
	together.party.tell("joy", {"uids": [int(p.c.uid)]})


func _pals() -> Array:
	var out := []
	if is_instance_valid(game.crabs.at_home):
		for p: SmallCrabs.Pal in game.crabs.at_home.pals:
			var at: Vector2i = p.path[-1] if not p.path.is_empty() else p.tile
			out.append({"uid": int(p.c.uid), "kind": p.c.kind, "age": p.c.age, "shell": p.c.shell, "glaze": int(p.c.glaze), "keeps": p.c.get("keeps", []), "tile": [at.x, at.y],
				"by": p.c.get("by", ""), "worn": p.c.get("worn", {}), "on": int(p.perch.get("uid", -1))})
	return out


func _tell_pals() -> void:
	var group: SmallCrabs = game.crabs.at_home
	if not is_instance_valid(group) or not together.garden_goes_on():
		return
	group.went = _pal_went
	var who := str(group.pals.map(func(p: SmallCrabs.Pal) -> Array: return [p.c.uid, p.looks]))
	if who != together._pals_told:
		together._pals_told = who
		var list := _pals()
		together.party.tell("pals", {"list": list})
		_pals_at.clear()
		for c: Dictionary in list:
			_pals_at[c.uid] = [Vector2i(c.tile[0], c.tile[1]), c.on]
	for p: SmallCrabs.Pal in group.pals:  # Something was in the way, and it is not where it set out for.
		var on := int(p.perch.get("uid", -1))
		if p.path.is_empty() and p.hop.is_empty() and _pals_at.get(int(p.c.uid)) != [p.tile, on]:
			var next := {"pose": p.pose, "for": maxf(p.wait, 0.0)} if p.pose != "" else {}  # And goes on with what it is doing there.
			if on >= 0:
				next.on = on
			if p.pose != "":
				next.face = p.node.position + Vector3(sin(p.yaw), 0, cos(p.yaw))
			_pal_went(p, p.tile, next)


func _pal_went(p: SmallCrabs.Pal, to: Vector2i, next: Dictionary) -> void:
	if together.party == null:
		return
	_pals_at[int(p.c.uid)] = [to, int(next.get("on", -1))]
	var n := {}
	for key: String in ["pose", "for", "prop", "on"]:
		if next.has(key):
			n[key] = next[key]
	if next.get("face") is Vector3:
		n.face = [snappedf(next.face.x, 0.01), snappedf(next.face.y, 0.01), snappedf(next.face.z, 0.01)]
	together.party.tell("pal", {"u": int(p.c.uid), "to": [to.x, to.y], "n": n})


## Now and then somebody's crab and another one go up to each other and play.
func _let_crabs_meet() -> void:
	var group: SmallCrabs = game.crabs.at_home
	if not is_instance_valid(group) or game.shore or together.my_place() != 0:
		return
	var idle := group.pals.filter(func(p: SmallCrabs.Pal) -> bool: return p.path.is_empty() and p.hop.is_empty() and p.perch.is_empty() and not p.held and not p.stay)
	var guests := idle.filter(func(p: SmallCrabs.Pal) -> bool: return p.c.has("by"))
	if guests.is_empty() or idle.size() < 2:
		together._next_meeting = 3.0  # They are walking about. Soon, then.
		return
	var a: SmallCrabs.Pal = guests.pick_random()
	idle.erase(a)
	var b: SmallCrabs.Pal = idle.pick_random()
	a.wait = 14.0
	a.pose = ""
	if not group.go(b, group.free_near(a.tile, b, 1), {"face": a.node.position, "pose": "", "for": 7.0}):
		together._next_meeting = 3.0
		return
	for i in 40:
		await together.get_tree().create_timer(0.25).timeout
		if together.party == null or together.my_place() != 0 or not is_instance_valid(group) or a not in group.pals or b not in group.pals:
			return
		if b.path.is_empty() and b.hop.is_empty():
			break
	if a.node.position.distance_to(b.node.position) > 2.2:
		return
	group.face(a, b.node.position)
	group.face(b, a.node.position)
	a.joy = 1.6
	b.joy = 1.6
	a.wait = 5.0
	together.party.tell("joy", {"uids": [int(a.c.uid), int(b.c.uid)], "meet": true})
	_chirps()


func _chirps() -> void:
	for i in 4:
		game.sound.effect("chirp", [1.0, 1.25, 1.1, 1.4][i], 0.35)
		await together.get_tree().create_timer(0.24).timeout
