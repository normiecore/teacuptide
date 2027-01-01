class_name MapView
extends Control
## The map of the island, on the tray that everything to choose from lies on. It takes the place of the list of beaches once
## a few places have been found (core/island_map.gd). The picture is the island itself, taken from high over it by
## tools/bake_map.gd, and only what the player has found is lit. The crab and the player stand where they are. A beach is a
## button of the game's own glaze, and a place further in a smaller one, with a dotted way from the beach it is reached by.
## A touch on either goes there, as Travel.go_to_place does it. A face on one is somebody there with something for them.
##
## Friends who are together at one home are on it too: the head and name of each under the name of the place they are at, or
## beside the crab for whoever is up at home. That follows them while the map is open. A guest has the map of what they have found themselves, with the friend's crab on it (IslandMap.found_on_visit).
##
## Names find their own room: `_arrange` lays each as near to its place as it can, off the others and off whoever stands there.
## Where they can't all lie clear of each other, places further in with nobody to see are only a dot (`_fold`) until it is touched.

signal chosen(place: String)

const WIDE := 1280  ## Of the picture, in pixels.
const HIGH := 1024
const METRES := 400.0  ## Across the whole of it,
const TILT := deg_to_rad(62.0)  ## seen from this far over the sea,
const MIDDLE := 0.0
const PART := Rect2(104, 8, 1072, 992)  ## and what the page shows of it.
const PICTURE := "res://look/tex/island_map.webp"
const HomeIsland := preload("res://look/models/home/island.gd")
const SHADER := preload("res://look/shaders/island_map.gdshader")
const MOST := 0.44  ## Of the screen, for the whole tray.
const SPILL := 12.0  ## Points a name may stand out over each side of the picture.
const TOUCH := 44.0
const OUT := 11.0  ## Metres seaward of a beach's middle that its light lies,
const SIDE := 17.0  ## how far along the shore it goes each way,
const BEACH_LIT := 32.0  ## and how far around that.
const COAST_LIT := 17.0  ## The coast between two beaches they know has gone by under them.
const INNER_LIT := 14.0
const CLEARS := 1.4  ## Seconds in which the dark goes from over a new place.
const CRAB := 46.0  ## How large the two stand on it, in points.
const ME := 36.0
const UP := "up"
const ROW := 190.0  ## Points that friends may take up beside each other, before the next goes underneath.
const FRIEND_LIT := 10.0  ## Around a friend who is where the player hasn't been.
const LINES := 64  ## Of light, at most, as in the shader.
const DOT := 18.0  ## How large a place is that has no room for its name.
const BAY_FROM := Island.DOCK_AT
const LOOKS := 0.4  ## Seconds between looks at where the friends are.

var game: Node
var _font := Paper.font("Alegreya", 700)
var _names: Array[Dictionary] = []  ## {place, says, inner, new, here, who, from, box}
var _island := TextureRect.new()
var _fresh := []
var _age := 0.0
var _down := ""  ## The one under a finger.
var _here := ""
var _crab := Vector2.ZERO
var _me := Vector2.ZERO  ## Where the player stands ashore, or nothing while they are up on the crab.
var _found := []
var _friends := {}  ## Where friends are: {place: [ID, ...]}, with UP for those at home on the crab.
var _look := LOOKS
var _asked := ""  ## The dot touched last, whose name is written.


func _init(main: Node, wide: float, high: float) -> void:
	game = main
	var scale := minf(wide / PART.size.x, high / PART.size.y)
	custom_minimum_size = Vector2(wide, roundf(PART.size.y * scale))
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("map", true)
	var part := AtlasTexture.new()
	part.atlas = load(PICTURE)
	part.region = PART
	_island.texture = part
	_island.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_island.size = PART.size * scale
	_island.position = ((size - _island.size) * 0.5).round()
	_island.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_island.show_behind_parent = true
	_island.material = ShaderMaterial.new()
	_island.material.shader = SHADER
	add_child(_island)
	var sim: Sim = game.sim
	var beach: String = game.here_sim().state.crab.place
	_crab = on(game.crab.position)
	if game.together.away.on():
		_here = Shore.part_at(beach, game.walker.tile.y) if game.shore else beach
		_found = IslandMap.found_on_visit(sim, beach)
	else:
		_here = sim.here() if sim.ashore else beach
		_found = IslandMap.found(sim)
		_fresh = _found.filter(func(p: String) -> bool: return not sim.seen(IslandMap.SEEN + p))
		for p: String in _fresh:
			sim.mark_seen(IslandMap.SEEN + p)
	if game.shore != null and game.person.is_visible_in_tree():
		_me = on(game.person.global_position)
	elif sim.ashore:
		_me = on(IslandMap.spot(_here))
	if game.hud.still or _fresh.size() > 2:  # A home from before there was a map: it opens as it is.
		_fresh = []
	_friends = _where_all_are()
	_gather()
	_arrange()
	_light()
	_paint()


## Where something in the world lies on this page.
## The bay lies further out than the picture goes, so it is brought in to where that ends, a little to one side.
func on(at: Vector3) -> Vector2:
	if at.z > BAY_FROM:
		var far := (at.z - BAY_FROM) / (Bay.OUT - BAY_FROM)
		at = Vector3(at.x * 0.3 - 62.0 * far, at.y, BAY_FROM + 4.0 * far)
	var across := at.x / METRES + 0.5
	var down := 0.5 + ((at.z - MIDDLE) * sin(TILT) - at.y * cos(TILT)) / (METRES * HIGH / WIDE)
	return _island.position + (Vector2(across * WIDE, down * HIGH) - PART.position) * _island.size.x / PART.size.x


# --- What is on it ------------------------------------------------------------------------------------------------


func _gather() -> void:
	var sim: Sim = game.sim
	var guest: bool = game.together.away.on()
	var news := IslandMap.news(sim, game.words) if not guest else {}  # Their own story waits at home.
	for p: String in _found:
		_names.append(_about(p, game.content.name_of(p), on(IslandMap.spot(p)), news.get(p, "")))
	for p: String in _friends:
		if p not in _found:
			_names.append(_among(p))
	if guest or game.crab_is_moving() or sim.is_walking():
		return
	for p: String in IslandMap.beyond(sim):  # Out in the dark, on the side it lies. The crab would turn that way too.
		var a: float = Island.angle_of(game.travel.place())
		var to := a + wrapf(Island.angle_of(p) - a, -PI, PI) * 0.62
		_names.append(_about(p, game.words.steps.map.new, on(IslandMap.spot(p) if p == Bay.PLACE else Vector3(sin(to), 0, cos(to)) * Island.SHORE_AT), ""))
		_names[-1].new = true


func _about(p: String, says: String, from: Vector2, who: String) -> Dictionary:
	var inner: bool = game.content.landing_of(p) != p
	var points := mini(Paper.pt(14.5 if inner else 17.0), 18 if inner else 22)  # Nine names have to find room.
	var long := _font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var tall := maxf(25.0 if inner else 32.0, points * 1.1 + (6.0 if inner else 12.0))
	var face := tall * 0.5 + 1.0 if who != "" else 0.0  # Half as wide as the picture.
	var out := {"place": p, "says": says, "inner": inner, "new": false, "folded": false, "here": p == _here, "who": who, "from": from, "points": points, "face": face, "tall": tall, "top": tall,
		"wide": long + (16.0 if inner else 22.0) + (face * 2.0 - 4.0 if face > 0.0 else 0.0)}
	_with_friends(out)
	return out


## Friends who are where the player hasn't been, or up at home, without the name of a place over them.
func _among(p: String) -> Dictionary:
	var out := {"place": p, "says": "", "inner": true, "new": false, "folded": false, "here": false, "who": "", "points": _small(), "face": 0.0, "tall": 0.0, "top": 0.0, "wide": 0.0,
		"from": _crab - Vector2(0, CRAB * 0.1) if p == UP else on(IslandMap.spot(p))}
	_with_friends(out)
	return out


## Makes room under a name for the friends who are there: {id, says, at, r}, each beside or under the one before.
func _with_friends(n: Dictionary) -> void:
	var r := _small() * 0.72
	var row := r * 2.0 + 3.0
	n.friends = []
	var size := Vector2(n.wide, n.tall)
	var at := Vector2(5.0, n.tall + (0.0 if n.tall > 0.0 else 3.0))
	for id: String in _friends.get(n.place, []):
		var says: String = game.together.called(id)
		var wide := r * 2.0 + 4.0 + _font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, _small()).x + 9.0
		if at.x > 5.0 and at.x + wide > ROW:
			at = Vector2(5.0, at.y + row)
		n.friends.append({"id": id, "says": says, "at": at + Vector2(r, r), "r": r})
		at.x += wide
		size = Vector2(maxf(size.x, at.x), at.y + row + 1.0)
	n.box = Rect2((n.box as Rect2).position if n.has("box") else Vector2.ZERO, size)


## Each name goes where it is nearest to its place without lying on another, on the crab or on the player. The first ones laid
## don't know yet where the last will be, so all are looked at again a few times.
func _arrange() -> void:
	var stands := _stands()
	for n: Dictionary in _names:
		_unfold(n)
	_lay_from_each(stands)
	while true:
		var tight := _names.filter(func(n: Dictionary) -> bool: return _can_fold(n) and _names.any(func(o: Dictionary) -> bool: return _over_each_other(n, o)))
		if tight.is_empty():
			tight = _names.filter(_can_fold) if _names.any(func(n: Dictionary) -> bool: return _names.any(func(o: Dictionary) -> bool: return _over_each_other(n, o))) else []
		if tight.is_empty():
			return
		_fold(tight.back())  # Of those in the way, the furthest in: places come in that order.
		_lay_all(_names, stands)


func _lay_from_each(stands: Array) -> void:
	var best_of := INF
	var kept := []
	for order in mini(4, _names.size()):  # Whoever is laid first takes the best room, so it is tried from several of them.
		var turn := _names.slice(order * _names.size() / 4) + _names.slice(0, order * _names.size() / 4)
		_lay_all(turn, stands)
		var all := 0.0
		for n: Dictionary in _names:
			all += _worth(n, n.box, stands)
		if all < best_of:
			best_of = all
			kept = _names.map(func(n: Dictionary) -> Rect2: return n.box)
	for i in _names.size():
		_names[i].box = kept[i]


static func _over_each_other(a: Dictionary, b: Dictionary) -> bool:
	return not is_same(a, b) and not a.folded and not b.folded and a.box.grow(-1.0).intersects(b.box.grow(-1.0))


## A place further in with nobody there and nothing new gives way first, unless it is the one that was asked for.
func _can_fold(n: Dictionary) -> bool:
	return n.inner and not n.folded and not n.here and n.who == "" and n.friends.is_empty() and n.says != "" and n.place != _asked


func _fold(n: Dictionary) -> void:
	n.folded = true
	n.box = Rect2(n.from - Vector2.ONE * DOT * 0.5, Vector2.ONE * DOT)


func _unfold(n: Dictionary) -> void:
	if n.folded:
		n.folded = false
		_with_friends(n)


## A dot was touched: its name is written, and any that it can't lie clear of gives way to it. The rest stay where they are.
func _write(n: Dictionary) -> void:
	_asked = n.place
	_unfold(n)
	_lay_all([n], _stands())
	for o: Dictionary in _names:
		if _over_each_other(n, o) and _can_fold(o):
			_fold(o)
	if _names.any(func(o: Dictionary) -> bool: return _over_each_other(n, o)):
		_arrange()
	queue_redraw()


## What no name should lie on.
func _stands() -> Array:
	var out := [Rect2(_crab - Vector2(CRAB * 0.42, CRAB * 0.5), Vector2(CRAB * 0.84, CRAB * 0.8))]
	if _me != Vector2.ZERO:
		out.append(Rect2(_me - Vector2(ME * 0.26, ME * 0.86), Vector2(ME * 0.52, ME * 0.9)))
	return out


func _lay_all(names: Array, stands: Array) -> void:
	for n: Dictionary in names:
		n.laid = n.folded
	for again in 3:
		for n: Dictionary in names:
			if n.folded:
				continue
			var best := INF
			var at: Vector2 = n.box.position
			for ring in 9:
				if ring * 9.0 - 24.0 > best:  # Anything further off is worse for that alone.
					break
				for i in 16:
					var way := Vector2.from_angle(TAU * i / 16.0 + PI * 0.5)
					var middle: Vector2 = n.from + way * (Vector2(n.box.size.x * 0.5, n.box.size.y * 0.5) * 0.9 + Vector2.ONE * (2.0 + ring * 9.0))
					var box := Rect2(middle - n.box.size * 0.5, n.box.size)
					box.position.x = clampf(box.position.x, -SPILL, size.x + SPILL - box.size.x)
					box.position.y = clampf(box.position.y, 0.0, size.y - box.size.y)
					var bad := _worth(n, box, stands, best)
					if bad < best:
						best = bad
						at = box.position
			n.box.position = at.round()
			n.laid = true


## How badly a name lies there. Once it is worse than `enough`, nobody needs to know by how much.
func _worth(n: Dictionary, box: Rect2, stands: Array, enough := INF) -> float:
	var near := _edge(box, n.from)
	var bad: float = near.distance_to(n.from) + box.get_center().distance_to(n.from) * 0.25
	for other: Dictionary in _names:
		if bad >= enough:
			return bad
		if is_same(other, n):
			continue
		if other.laid:
			bad += _over(box.grow(3.0), other.box) * 3.0
			if _crosses(other.box, near, n.from) or _crosses(box, _edge(other.box, other.from), other.from):
				bad += 60.0
			var apart: float = absf(box.get_center().y - other.box.get_center().y)  # Room for a thumb on each.
			if box.position.x < other.box.end.x and other.box.position.x < box.end.x and apart < 38.0:
				bad += (38.0 - apart) * 2.5
		if box.grow(4.0).has_point(other.from):
			bad += 26.0
	for each: Rect2 in stands:
		bad += _over(box, each) * 2.0
	for other: Dictionary in _names:  # What is there is to be seen.
		if not other.new and not other.inner:
			bad += _over(box, Rect2(other.from - Vector2(19, 11), Vector2(38, 22))) * 0.35
	if box.grow(3.0).has_point(n.from) and n.inner:
		bad += 14.0
	return bad


## Where the line from a name to its place leaves it.
static func _edge(box: Rect2, to: Vector2) -> Vector2:
	return Vector2(clampf(to.x, box.position.x + 8.0, box.end.x - 8.0), clampf(to.y, box.position.y, box.end.y))


static func _crosses(box: Rect2, a: Vector2, b: Vector2) -> bool:
	if a.distance_to(b) < 9.0:
		return false
	for i in range(1, 8):
		if box.has_point(a.lerp(b, i / 8.0)):
			return true
	return false


static func _over(a: Rect2, b: Rect2) -> float:
	var both := a.intersection(b)
	return 40.0 + sqrt(both.get_area()) * 3.0 if both.has_area() else 0.0


## The light, one line for each place found, one for each way between two of them, and one for where the crab stands.
func _light() -> void:
	var metre := _island.size.x / PART.size.x * WIDE / METRES
	var lines := PackedVector4Array()
	var reach := PackedFloat32Array()
	var grown := 1.0 if _fresh.is_empty() else smoothstep(0.0, 1.0, clampf((_age - 0.35) / CLEARS, 0.0, 1.0))
	var add := func(a: Vector2, b: Vector2, far: float) -> void:
		a -= _island.position
		b -= _island.position
		lines.append(Vector4(a.x, a.y, b.x, b.y))
		reach.append(far * metre)
	for p: String in _friends:
		if p != UP and p not in _found:
			add.call(on(IslandMap.spot(p)), on(IslandMap.spot(p)), FRIEND_LIT)
	for p: String in _found:
		var k := grown if p in _fresh else 1.0
		if game.content.landing_of(p) == p:
			var stand := Island.landing(p)
			add.call(on(stand * Vector3(-SIDE, 0, OUT)), on(stand * Vector3(SIDE, 0, OUT)), BEACH_LIT * k)
		else:
			add.call(on(IslandMap.spot(p)), on(IslandMap.spot(p).lerp(IslandMap.spot(_from(p)), k)), INNER_LIT * k)
		for next: String in game.content.neighbours(p):
			if next > p and next in _found:  # Each stretch once.
				var a := Island.angle_of(p)
				var b := a + wrapf(Island.angle_of(next) - a, -PI, PI)
				var far := COAST_LIT * (grown if p in _fresh or next in _fresh else 1.0)
				for i in 3:
					add.call(_coast(lerpf(a, b, i / 3.0)), _coast(lerpf(a, b, (i + 1) / 3.0)), far)
	add.call(_crab, _crab, 22.0)
	var paint: ShaderMaterial = _island.material
	paint.set_shader_parameter("many", lines.size())
	paint.set_shader_parameter("points", _island.size)
	while lines.size() < LINES:
		lines.append(Vector4.ZERO)
		reach.append(0.0)
	paint.set_shader_parameter("lit", lines)
	paint.set_shader_parameter("reach", reach)


func _coast(a: float) -> Vector2:
	return on(Vector3(sin(a), 0, cos(a)) * 143.0)


## Where the way to a place further in begins: the next one out that they have been to.
func _from(p: String) -> String:
	var out: String = game.content.places[p].walk_in_from
	while game.content.places[out].has("walk_in_from") and out not in _found:
		out = game.content.places[out].walk_in_from
	return out


func _paint() -> void:
	for n: Dictionary in _names:
		if n.who != "":
			Faces.paint(game, n.who, self)
	_picture("map:crab")
	_picture("map:me")
	for p: String in _friends:
		for id: String in _friends[p]:
			_paint_friend(id)


## The giant crab with its home on its back, as on the map table, and the player as they are dressed now.
func _picture(key: String) -> void:
	var into: Dictionary = game.hud.thumbs
	if key == "map:me":
		into.erase(key)
	if not into.has(key) and DisplayServer.get_name() != "headless":
		var stand := Node3D.new()
		if key == "map:crab":
			var m := MeshKit.new(6)
			HomeIsland._map_table__crab(m)
			game.look.put(m, stand, Vector3.ZERO, false)
			var middle: Vector3 = HomeIsland.MOVES.map_table.crab + Vector3(0, 0.045, 0)
			await Thumbs.add(into, game.look, game, key, [[], 0.15, middle, stand, Vector3(0.5, 2.6, 5.4)], null)
		else:
			var person := PersonModel.new()
			stand.add_child(person)
			var card: Dictionary = game.together._me()
			person.looks = HeadModels.tidy(card.get("looks"))
			person.build(game.look)
			person.dress(card.worn, true)
			person.step(0.1, false)
			await Thumbs.add(into, game.look, game, key, [[], 1.5, Vector3(0, 0.66, 0), stand, Vector3(0.9, 1.4, 6.0)], null)
	if is_inside_tree():
		queue_redraw()


# --- Friends ------------------------------------------------------------------------------------------------------


static func _small() -> int:
	return clampi(Paper.pt(13.0), 12, 16)


## Where each friend at this home is: {place: [ID, ...]}.
func _where_all_are() -> Dictionary:
	var out := {}
	var beach: String = game.here_sim().state.crab.place
	for id: String in game.together.company.people:
		var g: Company.Guest = game.together.company.people[id]
		out.get_or_add(Shore.part_at(beach, g.goal.y) if g.place == Together.BEACH else UP, []).append(id)
	return out


## Friends go about while the map is open. Only a name that somebody comes to or leaves is laid again: the others stay where
## they are, or they would slip from under a thumb.
func _follow() -> void:
	if _down != "":
		return
	var now := _where_all_are()
	if now == _friends:
		return
	var had := _friends
	_friends = now
	var changed := []
	for n: Dictionary in _names.duplicate():
		if had.get(n.place, []) == now.get(n.place, []) or n.new:
			continue
		if n.says == "" and not now.has(n.place):
			_names.erase(n)
			continue
		n.folded = false
		_with_friends(n)
		changed.append(n)
	for p: String in now:
		for id: String in now[p]:
			_paint_friend(id, false)
		if not _names.any(func(n: Dictionary) -> bool: return n.place == p):
			_names.append(_among(p))
			changed.append(_names[-1])
	var stands := _stands()
	_lay_all(changed, stands)
	if changed.any(func(n: Dictionary) -> bool: return stands.any(func(r: Rect2) -> bool: return r.grow(-4.0).intersects(n.box)) or _names.any(func(o: Dictionary) -> bool: return not is_same(o, n) and n.box.grow(-1.0).intersects(o.box))):
		_arrange()  # No room left between the others.
	_light()
	queue_redraw()


## As they are dressed now.
func _paint_friend(id: String, anew := true) -> void:
	if anew:
		game.hud.thumbs.erase(Faces.key("friend:" + id))
	Faces.paint(game, "friend:" + id, self)


# --- Drawing it ---------------------------------------------------------------------------------------------------


func _process(dt: float) -> void:
	if not _fresh.is_empty() and _age < CLEARS + 0.4:
		_age += dt
		_light()
		queue_redraw()
	_look -= dt
	if _look <= 0.0:
		_look = LOOKS
		_follow()


func _draw() -> void:
	for n: Dictionary in _names:
		if n.inner and n.place != UP:
			_way(n)
	for n: Dictionary in _names:
		_lead(n)
	var thumbs: Dictionary = game.hud.thumbs
	if thumbs.get("map:crab"):
		draw_texture_rect(thumbs["map:crab"], Rect2(_crab - Vector2(0.5, 0.56) * CRAB, Vector2.ONE * CRAB), false)
	for n: Dictionary in _names:
		_name(n)
	var at := _me if _me != Vector2.ZERO else _crab - Vector2(0, CRAB * 0.10)
	if thumbs.get("map:me"):
		draw_texture_rect(thumbs["map:me"], Rect2(at - Vector2(0.5, 0.9) * ME, Vector2.ONE * ME), false)


## Dots from a place further in to the one it is reached from.
func _way(n: Dictionary) -> void:
	var a: Vector2 = n.from
	var b := on(IslandMap.spot(_from(n.place)))
	var many := maxi(2, int(a.distance_to(b) / 7.0))
	for i in many:
		var at := a.lerp(b, float(i) / many)
		var r := 3.4 if i == 0 else 1.9
		draw_circle(at + Vector2(0, 0.8), r + 0.5, Color(0.08, 0.14, 0.16, 0.45), true, -1, true)
		draw_circle(at, r, Cloth.CREAM, true, -1, true)


## A name that had to go some way off has a line to what it is the name of.
func _lead(n: Dictionary) -> void:
	var near := _edge(n.box, n.from)
	if n.new or n.folded or near.distance_to(n.from) <= 9.0:
		return
	draw_line(near, n.from, Color(0.08, 0.14, 0.16, 0.45), 3.4, true)
	draw_line(near, n.from, Cloth.CREAM, 1.6, true)
	draw_circle(n.from, 2.6, Cloth.CREAM, true, -1, true)


func _name(n: Dictionary) -> void:
	var box: Rect2 = n.box
	var pressed: bool = _down == n.place
	if n.folded:
		draw_circle(n.from + Vector2(0, 1.2), 7.6, Color(0.08, 0.14, 0.16, 0.5), true, -1, true)
		draw_circle(n.from, 7.0, Cloth.CREAM, true, -1, true)
		draw_circle(n.from, 5.0, Color("3f97a0") if pressed else Color("1d4d59"), true, -1, true)
		return
	var round := int(minf(box.size.y * 0.5, 16.0))
	if pressed:
		box.position.y += 1.5
	if not n.inner:
		draw_style_box(Paper.box(Color(0.02, 0.06, 0.10, 0.28), round, 0, 0), Rect2(n.box.position + Vector2(0, 5), box.size))
		draw_style_box(Paper.box(Color("b07a4e"), round, 0, 0), Rect2(n.box.position + Vector2(0, 3), box.size))
	var face := Paper.box(Color("3f97a0") if n.here or pressed else Color("23606e") if not n.inner else Color("1d4d59"), round, 0, 0)
	face.border_color = Cloth.CREAM if not n.inner else Color(Cloth.CREAM, 0.8)
	face.set_border_width_all(2 if not n.inner else 1)
	draw_style_box(face, box)
	var from := box.position.x + (11.0 if not n.inner else 8.0)
	if n.face > 0.0:
		Faces.draw(self, game.hud.thumbs, n.who, "people", Vector2(box.position.x + n.face - 1.0, box.position.y + n.top * 0.5), n.face)
		from += n.face * 2.0 - 4.0
	if n.says != "":
		draw_string(_font, Vector2(from, box.position.y + n.top * 0.5 + n.points * 0.31), n.says, HORIZONTAL_ALIGNMENT_LEFT, -1, n.points, Cloth.CREAM)
	for f: Dictionary in n.friends:
		var middle: Vector2 = box.position + f.at
		Faces.draw(self, game.hud.thumbs, "friend:" + f.id, "people", middle, f.r)
		draw_string(_font, middle + Vector2(f.r + 4.0, _small() * 0.31), f.says, HORIZONTAL_ALIGNMENT_LEFT, -1, _small(), Cloth.CREAM)


# --- Touching it --------------------------------------------------------------------------------------------------


## The one whose room for a thumb this is, the nearest if there are two.
func at_point(at: Vector2) -> String:
	var best := ""
	var near := INF
	for n: Dictionary in _names:
		if n.says == "":  # Nowhere the player knows a way to.
			continue
		var more := Vector2(maxf(0.0, TOUCH - n.box.size.x), maxf(0.0, TOUCH - n.box.size.y)) * 0.5
		if not Rect2(n.box.position - more, n.box.size + more * 2.0).has_point(at):
			continue
		var inside := Vector2(clampf(at.x, n.box.position.x, n.box.end.x), clampf(at.y, n.box.position.y, n.box.end.y))
		if inside.distance_to(at) < near:
			near = inside.distance_to(at)
			best = n.place
	return best


func _has_point(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow_individual(SPILL, 0, SPILL, 0).has_point(at)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	var there := at_point(event.position)
	var was := _down
	_down = there if event.pressed else ""
	queue_redraw()
	if not event.pressed and there != "" and there == was:
		var dots := _names.filter(func(n: Dictionary) -> bool: return n.place == there and n.folded)
		if dots.is_empty():
			chosen.emit(there)
		else:
			game.sound.play("tap")
			_write(dots[0])
