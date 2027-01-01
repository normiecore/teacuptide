class_name Spotting
extends RefCounted
## Who is under a finger while the camera is up, and what there is to say about them: their kind's own name, its scientific name
## and a fact, for somebody who knows their birds. Nobody runs off or comes over because of it.

const REACH := 46.0  ## Points round somebody small that still count as them.

var game: Node


func _init(main: Node) -> void:
	game = main


## Everybody who can be seen, as {node, high, and either id with kind, or crab, and called}. `up` is how far over its feet somebody's
## middle is, and `flies` is for whoever the camera can only turn after.
func everybody() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var wild: AnimalPlay = game.wildlife
	for where: Variant in (wild.ashore.values() + [wild.on_ice] if game.shore else [wild.at_home, game.housemates.out if game.rooms.on() else game.kin.out]):
		if is_instance_valid(where) and where.is_visible_in_tree():
			for one: Critters.One in where.ones:
				var called: String = one.own.name if not one.own.is_empty() and one.own.met else ""
				_add(out, one.node, {"id": one.id, "kind": one.kind, "up": one.size * 0.4, "high": one.size, "called": called, "flies": one.spot == "air"})
	for p: Node3D in wild.going_by._ones:
		_add(out, p, {"id": wild.going_by.id, "kind": (p as Animal).kind, "up": 0.0, "high": p.scale.y, "called": "", "flies": true})
	if game.shore:
		for beach: Shore in game.shore.parts():
			for called: String in beach.animals:
				_regular(out, called, beach.animals[called], beach.animal_middle(called))
	elif not game.rooms.on():
		for called: String in game.here_home().animals:
			if called != Residents.CRABLETS:
				_regular(out, called, game.here_home().animals[called], game.here_home().animal_middle(called))
	for id: String in Named.all():
		var node: Node3D = game.whereabouts.node_of(id)
		if node:  # Who they are is for them to say, the first time.
			out = out.filter(func(each: Dictionary) -> bool: return each.node != node and not each.node.is_ancestor_of(node))
			_add(out, node, {"up": 0.35, "high": 0.7, "called": Named.all()[id].name if Named.is_met(game.sim, id) else ""})
	for group: Variant in [game.crabs.ashore, game.crabs.at_home, game.housemates.crabs]:
		if is_instance_valid(group) and group.is_visible_in_tree():
			for p: SmallCrabs.Pal in group.pals:
				_add(out, p.node, {"crab": p.c.kind, "up": 0.2 * p.size(), "high": 0.5 * p.size(), "called": p.c.get("name", "")})
	return out


func _add(out: Array[Dictionary], node: Node3D, who: Dictionary) -> void:
	if is_instance_valid(node) and node.is_visible_in_tree():
		out.append(who.merged({"node": node}))


func _regular(out: Array[Dictionary], called: String, node: Node3D, middle: Vector3) -> void:
	if Regulars.IDS.has(called):
		var its := node as Animal
		if its == null and node.get_child_count() > 0:
			its = node.get_child(0) as Animal
		_add(out, node, {"id": Regulars.IDS[called], "kind": its.kind if its else 0, "up": middle.y - node.global_position.y, "high": 0.5, "called": ""})


static func middle(who: Dictionary) -> Vector3:
	return who.node.global_position + Vector3(0, who.up, 0) if is_instance_valid(who.get("node")) and who.node.is_inside_tree() else Vector3.INF


## Whoever is nearest to a point on the screen, or {}. Somebody who fills the picture is touched anywhere on them.
func at(point: Vector2, reach := REACH, inside := Rect2()) -> Dictionary:
	var best := {}
	var least := INF
	var view: Camera3D = game.view
	var dots := view.get_viewport().get_visible_rect().size.y / (2.0 * tan(deg_to_rad(view.fov) * 0.5))
	for who in everybody():
		var there := middle(who)
		if not there.is_finite() or view.is_position_behind(there):
			continue
		var on := view.unproject_position(there)
		if inside.has_area() and not inside.has_point(on):
			continue
		var large: float = float(who.high) * 0.6 * dots / maxf(there.distance_to(view.global_position), 0.5)
		var gap := on.distance_to(point)
		if gap < maxf(reach, large) and gap - large < least and not _is_hidden(there, who):
			least = gap - large
			best = who
	return best


func _is_hidden(there: Vector3, who: Dictionary) -> bool:
	return game.shore == null and not game.rooms.on() and not who.get("flies", false) and game.here_home().covers(game.view.global_position, there + Vector3(0, float(who.high) * 0.4, 0))


# --- What there is to say -----------------------------------------------------------------------------------------


## {name, under, fact, id, kind} for whoever it is, or {} for somebody who hasn't been met and will say it themselves.
## A name the player gave comes first, with the kind under it.
func about(who: Dictionary) -> Dictionary:
	if who.has("id"):
		var kind := kind_of(who.id, who.kind)
		var full := full_name(who.id, who.kind)
		var under := PackedStringArray([full] if who.called != "" else [])
		if kind.get("latin", "") != "":
			under.append(kind.latin)
		if kind.get("long", "") != "":
			under.append(kind.long)
		return {"name": who.called if who.called != "" else full, "under": ", ".join(under), "fact": fact(who.id, who.kind), "id": who.id, "kind": who.kind}
	if who.has("crab"):
		var its: String = game.crabs.rules.kinds[who.crab].name
		return {"name": who.called if who.called != "" else its, "under": its if who.called != "" else "", "fact": ""}
	return {"name": who.called, "under": "", "fact": ""} if who.called != "" else {}


static func kind_of(id: String, kind: int) -> Dictionary:
	var kinds: Array = Wildlife.all()[id].kinds
	return kinds[clampi(kind, 0, kinds.size() - 1)]


## "Willie wagtail". Until a kind has its full name in the data it is its group with what it is called there.
static func full_name(id: String, kind: int) -> String:
	var its := kind_of(id, kind)
	if its.get("full", "") != "":
		return its.full
	var group: String = Wildlife.all()[id].name
	if group.to_lower() in its.name.to_lower():
		return its.name
	return group if Wildlife.all()[id].kinds.size() < 2 else "%s: %s" % [group, its.name.to_lower()]


static func fact(id: String, kind: int) -> String:
	return kind_of(id, kind).get("fact", Wildlife.all()[id].fact)
