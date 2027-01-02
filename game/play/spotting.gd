class_name Spotting
extends RefCounted
## Who is under a finger while the camera is up, and what there is to say about them: their kind's own name, its scientific name,
## how long it is and a fact, for somebody who knows their birds. Also who is in a picture, for the Field Journal. Nobody runs off or comes over because of it.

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


## Whoever this node is, as in everybody(), or {}.
func of(node: Node3D) -> Dictionary:
	for who in everybody():
		if is_instance_valid(node) and (who.node == node or who.node.is_ancestor_of(node) or node.is_ancestor_of(who.node)):
			return who
	return {}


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


const FARTHER := 0.02  ## How much each metre further off counts against somebody: from a beach, those at home on the giant crab can be seen too.


## Whoever is nearest to a point on the screen, or {}. Somebody who fills the picture is touched anywhere on them, and a small one
## behind them is still the one that is meant when the finger is right on it.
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
		if gap >= maxf(reach, large):
			continue
		var part := gap / maxf(reach, large) + there.distance_to(view.global_position) * FARTHER
		if part < least and not is_hidden(there, who):
			least = part
			best = who
	return best


## Whether ground or a house stands between them and an eye: the camera's own, if no other is given.
func is_hidden(there: Vector3, who: Dictionary, eye := Vector3.INF) -> bool:
	return game.shore == null and not game.rooms.on() and not who.get("flies", false) and game.here_home().covers(eye if eye.is_finite() else game.view.global_position, there + Vector3(0, float(who.high) * 0.4, 0))


## Whether a tree, a rock or a wall hides them, as well as all that is_hidden() knows of. It takes longer, so not for every frame.
## `things` is from solid(), for who asks from several places.
func is_behind(there: Vector3, who: Dictionary, things: Array, eye := Vector3.INF) -> bool:
	return is_hidden(there, who, eye) or not game.close.can_see(eye if eye.is_finite() else game.view.global_position, there, float(who.high), things)


## All that could hide somebody within so many metres of a point.
func solid(round_: Vector3, far: float) -> Array:
	return [] if game.rooms.on() or game.together.away.on() else game.close.solid_round(round_, far)


# --- What there is to say -----------------------------------------------------------------------------------------


## {name, under, fact, id, kind, new} for whoever it is, or {} for somebody who hasn't been met and will say it themselves. `new` is for a kind there is no picture of.
## A name the player gave comes first, with the kind under it.
func about(who: Dictionary) -> Dictionary:
	if who.has("id"):
		var kind := Wildlife.kind_of(who.id, who.kind)
		var full := Wildlife.called(who.id, who.kind)
		var under := PackedStringArray([full] if who.called != "" else [])
		if kind.get("latin", "") != "":
			under.append(kind.latin)
		if kind.get("long", "") != "":
			under.append(Wildlife.inside(kind.long) if not under.is_empty() else kind.long)
		return {"name": who.called if who.called != "" else full, "under": ", ".join(under), "fact": Wildlife.fact(who.id, who.kind), "id": who.id, "kind": who.kind, "new": FieldJournal.shot(game.sim, who.id, who.kind).is_empty()}
	if who.has("crab"):
		var its: String = game.crabs.rules.kinds[who.crab].name
		return {"name": who.called if who.called != "" else its, "under": its if who.called != "" else "", "fact": ""}
	return {"name": who.called, "under": "", "fact": ""} if who.called != "" else {}


# --- Who is on one of Mr Dace's lists (core/lenses.gd) ------------------------------------------------------------


## A picture has been taken at home, so whoever can be made out in it counts. Returns what there is to say about the open list, or "".
func count(lens: Dictionary) -> String:
	if game.shore or not game.album._is_mine():
		return ""
	var new := Lenses.shot(game.sim, in_picture(lens), game.clock.now())
	if new.is_empty():
		return ""
	var want: Dictionary = Favours.all()[Lenses.open_list(game.sim)].want[0]
	var words: Dictionary = game.words.pictures
	var have := Deeds.count(game.sim, want)
	return words.list_done if have >= Deeds.need(want) else (words.on_list as String).format({"who": Wildlife.all()[new[0]].name, "have": have, "need": Deeds.need(want)})


## The kinds of animal that can be made out in a picture.
func in_picture(lens: Dictionary) -> Array:
	var out := []
	for one: Array in seen(lens):
		if one[0] not in out:
			out.append(one[0])
	return out


const EDGE := 0.06  ## Somebody whose middle is nearer to the edge than this is half out of the picture.
const MOST := 12  ## So many are written down with a picture.


## Who can be made out in a picture, the largest first: [animal, kind, how far across its middle is, how far down, how much of the
## height it takes up]. One of each kind.
func seen(lens: Dictionary) -> Array:
	var eye: Vector3 = lens.from.origin
	var near := []
	var far := 0.0
	for who in everybody():
		var there := middle(who)
		var its := []
		if who.has("id") and there.is_finite():
			_make_out(its, lens, there, who.id, who.kind, who.high)
		if not its.is_empty():
			near.append([who, there, its[0]])
			far = maxf(far, there.distance_to(eye))
	var things := solid(eye, far) if not near.is_empty() else []
	var out := near.filter(func(one: Array) -> bool: return not is_behind(one[1], one[0], things, eye)).map(func(one: Array) -> Array: return one[2])
	return _each_once(out)


func _make_out(out: Array, lens: Dictionary, there: Vector3, id: String, kind: int, size: float) -> void:
	var at := Portrait._across(lens, there)
	var high := size / maxf(there.distance_to(lens.from.origin), 0.1) / float(lens.high)
	if Rect2(EDGE, EDGE, 1.0 - EDGE * 2.0, 1.0 - EDGE * 2.0).has_point(at) and high >= Lenses.SMALLEST:
		out.append([id, Wildlife.kind_id(id, kind), snappedf(at.x, 0.001), snappedf(1.0 - at.y, 0.001), snappedf(high, 0.001)])


static func _each_once(all: Array) -> Array:
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[4] > b[4])
	var had := {}
	return all.filter(func(one: Array) -> bool:
		var key: String = one[0] + ":" + one[1]
		var first := not had.has(key)
		had[key] = true
		return first).slice(0, MOST)


## Who is in a picture on this phone. One from before that was written down has them in the line it can be drawn again from.
func who_in(p: Dictionary) -> Array:
	if not p.has("who"):
		p.who = _from_line(DrawnAgain.read(p.again)) if p.get("again", "") != "" else []
	return p.who


func _from_line(it: Dictionary) -> Array:
	if it.is_empty():
		return []
	var e: Array = it.eye
	var lens := {"from": Transform3D(Basis(Quaternion(e[3], e[4], e[5], e[6]).normalized()), Vector3(e[0], e[1], e[2])), "high": clampf(e[7], 0.02, 4.0), "off": Vector2(e[8], e[9])}
	var out := []
	for one: Dictionary in it.cast:
		if one.has("crab") or not Wildlife.all().has(one.id) or not Animal.exists(one.id):
			continue
		var size: float = float(Animal.code(one.id).ABOUT.size) * float(one.get("big", 1.0))
		_make_out(out, lens, Vector3(one.at[0], one.at[1] + size * 0.4, one.at[2]), one.id, clampi(int(one.n), 0, Wildlife.all()[one.id].kinds.size() - 1), size)
	return _each_once(out)


## The player's own pictures with one of this kind in them, the newest first.
func pictures_of(id: String, kind: int) -> Array:
	var its := Wildlife.kind_id(id, kind)
	return game.pictures.all().filter(func(p: Dictionary) -> bool:
		return p.by == "" and not Pictures.is_card(p) and who_in(p).any(func(one: Array) -> bool: return one[0] == id and one[1] == its))


## The pictures from before there was a place for them in the Field Journal go in, once, from the first that belongs to this home.
func look_back() -> void:
	var w := Wildlife.of(game.sim)
	if w.has("looked_back"):
		return
	w.looked_back = true
	game.sim.dirty = true
	var since: float = w.met_utc.values().reduce(func(a: float, b: float) -> float: return minf(a, b), INF)
	var all: Array = game.pictures.all().duplicate()
	all.reverse()
	for p: Dictionary in all:
		if p.by == "" and not Pictures.is_card(p) and float(p.t) >= since:
			FieldJournal.add(game.sim, who_in(p), p.id, float(p.t))


## Pictures taken at home before he had asked. Who is in them stands in the line that each can be drawn again from.
func count_old_ones() -> void:
	for p: Dictionary in game.pictures.all():
		if p.get("place") == "home" and not p.has("by") and p.get("home", "") == "" and p.get("again", "") != "":
			Lenses.shot(game.sim, DrawnAgain.read(p.again).get("cast", []).map(func(one: Dictionary) -> String: return one.id), float(p.t))
