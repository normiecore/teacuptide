class_name Home
extends Node3D
## The home on the crab's back: terraces, everything placed on them, and whoever has moved in.
## It draws what the rules say is there. The floor above a terrace is HouseView.STOREY higher. Tile (0, 0) is the back left corner of the first terrace.

const FRONT := 4.3  ## Where the front edge of the first terrace is, towards the crab's face.
const MARGIN := 0.42
const LADDER := Vector3(3.05, 9.7, 4.0)

var sim: Sim
var things := {}  ## uid to node
var animals := {}
var bartle: PersonModel
var _look: Look
var dusk := false  ## Whether it is only getting dark, for whoever is somewhere else just then.
var _shown := {}
var _shape := {}  ## What the shell was like when this home was last looked at (core/shell.gd).
var _stood := 0  ## What House went by when this home was last looked at.
var _hung := []  ## What hangs on walls.
var _inner := []  ## Walls inside the houses.
var _sees := {}
var _full := {}  ## Those of them that are drawn as high as they are, by line: which side the eye is on, -1 or 1. The others are drawn low.
var wall_gap := 0.0  ## How much further back the walls are than in a drawn house.
var _rests := {}  ## uid to where it was put when it was last looked at.
var _crusts := {}
var _sprouts := {}  ## What grows through the next crust: {id, count, node}.
var _grounds := {}
var _covered := {}  ## Tiles with something flat on them.
var _tufts := {}  ## By terrace: the tufts where its tiles meet, and the corners that are covered, as text.
var _drink_for := 0.0
var sitter: Node3D  ## Whoever has settled down here and sits quite still, or null.
var still_for := 0.0  ## And for how many seconds.
var falling := {}  ## Things on their way down after being let go.
var rising := {}  ## Things still being put together. Held, but standing on the ground.
var _stakes: MeshInstance3D  ## Where boards could be laid, while some are in the hand.
var _tweens := {}
var _batch: Batch
static var _lamp_points := {}  ## Where the light of each kind of thing is, or INF. Asked of everything here on every frame.
var _contact := Contact.new()
var houses := HouseView.new()  ## The rooms drawn with the Build button.
var _joins := Joins.new()  ## Which way fences, walls and paths run on into each other.
var company := HomeCompany.new(self)  ## The animals who live here.
var ground := HomeGround.new(self)  ## The terraces and their edges.
var lines := WheelLines.new(self)  ## What the water wheel sends about.
var ropes := RopeWays.new(self)  ## Ziplines and baskets, and whoever is on them.
var _ladders := {}  ## By line, as Ladders.all.


func _init() -> void:
	add_child(houses)


func build(look: Look, rules: Sim) -> void:
	_look = look
	sim = rules
	_batch = Batch.new(look)
	add_child(_batch)
	look.beside.watch(_batch)
	add_child(_contact)
	add_child(lines)
	lines.build(look)
	add_child(ropes)
	ropes.build(look)
	for id: String in sim.content.terraces:
		if id in sim.state.home.terraces:
			_show_terrace(id)
		elif id in Shell.heights(sim.state) and id not in Grown.GROUND and not Grown.is_later(id) or id == OldCrust.next(sim):
			_show_crust(id)
	_build_ladder()
	refresh()


## The middle of a tile, `high` metres up.
static func at(tile: Vector2i, high := 0.0) -> Vector3:
	return Vector3(House.down(tile).x - 2.8, high, tile.y - 5.5 + FRONT)


## How high a level is here. The other shell has other heights, and a friend's home may be drawn beside one's own.
func height_of(level: String) -> float:
	return Shell.top(sim.state, level)


## Whether it is still on the shell it was last drawn on (core/shell.gd).
func is_on_its_shell() -> bool:
	return _shape.get("nth", 1) == Shell.nth(sim.state)


func tile_middle(tile: Vector2i) -> Vector3:
	var level := sim.terrace_of(tile)
	return at(tile, Slope.rise(sim, tile) + height_of(level if level != "" else (House.level_up(tile, sim.state.home.terraces) if House.is_up(tile) else Land.level_at(sim, tile))))  # Or where boards or a floor could go.


## Middle of everything a thing covers.
func thing_middle(id: String, tile: Vector2i, turn: int, plant: bool) -> Vector3:
	var size := Vector2i.ONE if plant else sim.content.size_of(id, turn)
	var out := tile_middle(tile) + Vector3((size.x - 1) * 0.5, 0, (size.y - 1) * 0.5)
	if size != Vector2i.ONE and Slope.has(sim, tile):  # Where it will be once the ground has been made level under it.
		var high := 0.0
		for cell in sim.cells(id, tile, turn):
			high += tile_middle(cell).y
		out.y = high / (size.x * size.y)
	return out


## The ground under any place of a terrace that slopes, `p` in the home's own space. Elsewhere it is where it was.
func on_ground(p: Vector3, tile: Vector2i) -> Vector3:
	if not Slope.has(sim, tile):
		return p
	var level := sim.terrace_of(tile)
	return Vector3(p.x, height_of(level) + Slope.at(sim, level, Vector2(p.x + 3.3, p.z + 6.0 - FRONT)), p.z)


## How far along a ray the ground of a level is, or INF, `over` metres above it. Both in the home's own space.
func meets(level: String, o: Vector3, d: Vector3, over := 0.0) -> float:
	if absf(d.y) < 0.001:
		return INF
	var low := (height_of(level) + over - o.y) / d.y
	if Slope.kind(sim.state, level) == "":
		return low
	var gap := func(t: float) -> float:
		var p := o + d * t
		return p.y - over - height_of(level) - Slope.at(sim, level, Vector2(p.x + 3.3, p.z + 6.0 - FRONT))
	var t := (height_of(level) + over + 3.5 - o.y) / d.y  # Down from over the highest hill, a quarter of a metre at a time.
	if d.y > 0.0:
		return low
	t = maxf(t, 0.0)
	var step := 0.25 / d.length()
	while t < low + 2.0 / d.length() and gap.call(t) > 0.0:
		t += step
	var from := t - step
	for i in 7:
		var half := (from + t) * 0.5
		if gap.call(half) > 0.0:
			from = half
		else:
			t = half
	return t


## Which tile a ray meets first, or null. Give it in world space.
func tile_under(origin: Vector3, direction: Vector3) -> Variant:
	var inv := global_transform.affine_inverse()
	var o := inv * origin
	var d := inv.basis * direction
	var best := INF
	var found: Variant = null
	for id: String in sim.levels():
		if absf(d.y) < 0.001:
			continue
		var t: float = meets(id, o, d)
		var p := o + d * t
		var tile := Vector2i(floori(p.x + 3.3), floori(p.z + 6.0 - FRONT))
		if id.begins_with("above_"):
			tile = House.up(tile)
			if not houses.shows(tile):
				continue
		if t > 0.0 and t < best and sim.terrace_of(tile) == id:
			best = t
			found = tile
	var shut := houses.hit(o, d.normalized())
	if shut[0] < best * d.length():
		return shut[1]
	return found


## Opens the house somebody is in towards the eye. What stands on a floor above comes and goes with it.
func look_in(on: Vector2i, eye: Vector3) -> void:
	for one: Array in houses.step(on, eye):
		for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
			var uid := int(thing.uid)
			if things.has(uid) and Sim.tile_of(thing) in one[0] and things[uid].visible != one[1]:
				show_thing(uid, one[1])
	show_hung()


## Whatever hangs on a wall goes out of the picture with it.
func show_hung() -> void:
	for thing: Dictionary in _hung:
		var uid := int(thing.uid)
		if things.has(uid):
			var on: bool = _batch.held.has(uid) and not rising.has(uid) or wall_shows(Sim.tile_of(thing), int(thing.turn))
			if things[uid].visible != on:
				things[uid].visible = on
				_batch.disturb(uid)


## A wall inside a house is only drawn as high as it is behind whoever is in there, seen from the eye. In front of them, and
## when `low` is asked for, a low one is left, as with the outer walls. Call it before look_in().
func show_inner(on: Vector2i, eye: Vector3, low: bool) -> void:
	var known := sim.terrace_of(on) != ""
	var here := tile_middle(on) if known else Vector3.ZERO
	for wall: Dictionary in _inner:
		var uid := int(wall.uid)
		if not things.has(uid):
			continue
		var tile := Sim.tile_of(wall)
		var side := int(wall.turn) % 4
		var line := Rims.line(tile, side)
		var out := Vector3(1, 0, 0) if line.z == 1 else Vector3(0, 0, 1)  # The same from both sides of it.
		var on_it := tile_middle(tile) + Vector3(Rims.SIDES[side].x, 0, Rims.SIDES[side].y) * 0.5
		var gap := out.dot(eye - on_it)
		if absf(gap) > 0.2 or not _sees.has(line):  # Seen along its edge it stays as it was.
			_sees[line] = 1 if gap > 0.0 else -1
		var full: bool = not low and (not known or out.dot(here - on_it) * _sees[line] > 0.0) or _batch.held.has(uid)
		if full:
			_full[line] = _sees[line]
		else:
			_full.erase(line)
		var small: Node3D = things[uid].get_node_or_null("low")
		if small and small.visible == full:
			small.visible = not full
			things[uid].get_child(0).visible = full
			_batch.disturb(uid)


## Whether that side of a tile has a wall that is in the picture now.
func wall_shows(tile: Vector2i, side: int) -> bool:
	return _inner_shows(tile, side) if Inner.kind_at(sim, tile, side) != "" else houses.wall_shows(tile, side)


func _inner_shows(tile: Vector2i, side: int) -> bool:
	return _full.get(Rims.line(tile, side), 0) == (1 if side % 4 in [0, 3] else -1)


## How much further off the walls of this home stand than those that are drawn with Build.
func gap_at(tile: Vector2i, side: int) -> float:
	return wall_gap if wall_gap > 0.0 and Inner.kind_at(sim, tile, side) == "" else 0.0


## Whether ground or a house stands between the eye and somewhere. A floor above counts with its house.
func covers(eye: Vector3, place: Vector3) -> bool:
	var inv := global_transform.affine_inverse()
	var from := inv * eye
	var way := inv * place - from
	var far := way.length() - 0.3
	return is_under_ground(eye, place) or houses.hit(from, way.normalized())[0] < far


## The same for the ground of the terraces alone.
func is_under_ground(eye: Vector3, place: Vector3) -> bool:
	var inv := global_transform.affine_inverse()
	var from := inv * eye
	var way := inv * place - from
	var far := way.length() - 0.3
	for id: String in sim.state.home.terraces:
		if absf(way.y) < 0.001:
			continue
		var t: float = meets(id, from, way)
		var p := from + way * t
		if t > 0.0 and t * way.length() < far and sim.terrace_of(Vector2i(floori(p.x + 3.3), floori(p.z + 6.0 - FRONT))) == id:
			return true
	return false


## Whether a step from this tile goes through no wall.
func can_cross(from: Vector2i, d: Vector2i) -> bool:
	return (d.x == 0 or d.y == 0 or not _posts.has(from * 2 + d)) and House.can_cross(sim, from, d)


## Whether a ladder stands between two squares that touch.
func has_ladder(a: Vector2i, b: Vector2i) -> bool:
	return not _ladders.is_empty() and (b - a).length_squared() == 1 and _ladders.has(Ladders.between(a, b))


## Whether steps are cut in the wall between two squares.
func has_steps(a: Vector2i, b: Vector2i) -> bool:
	return Shell.has_way(a, b) and Shell.is_second(sim.state)


## The tile this place in the home's own space is on, on whichever floor.
func tile_at(place: Vector3) -> Vector2i:
	var tile := Vector2i(roundi(place.x + 2.8), roundi(place.z + 5.5 - FRONT))
	return House.up(tile) if House.floors(sim).has(House.up(tile)) and place.y > tile_middle(House.up(tile)).y - 0.5 else tile


func is_in_room(tile: Vector2i) -> bool:
	return House.at(sim, tile).get("wall", "") != ""


## Every tile inside four walls, {tile: true}. Nothing wild goes in there, where nobody would see it.
func room_tiles() -> Dictionary:
	var out := {}
	for room: Array in House.plan(sim).rooms:
		for t: Vector2i in room:
			out[t] = true
	return out


## Whether a wall or a floor is in the way of a hop straight from one tile to another.
func is_walled(from: Vector2i, to: Vector2i) -> bool:
	if House.map(sim).is_empty() and House.plan(sim).stops.is_empty():  # A cottage has no drawn tiles, but may have walls inside.
		return false
	if House.is_up(from) != House.is_up(to):
		return true
	var gap := to - from
	var n := maxi(absi(gap.x), absi(gap.y))
	var here := from
	for i in n:
		var next := from + Vector2i((Vector2(gap) * (i + 1) / n).round())
		if not can_cross(here, next - here):
			return true
		here = next
	return false


## Which way somebody on a thing faces. Where four walls meet, that is out between two of them.
func way_out(thing: Dictionary) -> Basis:
	return rest_of(thing).basis * Basis(Vector3.UP, PI * 0.25 if drawn(thing).ends_with("~cross") else 0.0)


# --- Ground ---------------------------------------------------------------------------------------------------


static func _bounds(id: String) -> Rect2:
	return _in_metres(Content.rect_of(id))


static func _in_metres(r: Rect2i) -> Rect2:
	return Rect2(r.position.x - 3.3, r.position.y - 6.0 + FRONT, r.size.x, r.size.y)


## The outline of a terrace, from its middle, a little ragged.
static func _edge(a: float, id: String) -> Vector2:
	var b := _bounds(id)
	var half := b.size * 0.5 + Vector2.ONE * MARGIN
	var x := cos(a)
	var z := sin(a)
	var k := pow(pow(absf(x), 7.0) + pow(absf(z), 7.0), -1.0 / 7.0) * (1.0 + 0.012 * sin(a * 9.0) + 0.012 * sin(a * 17.0 + 1.0))
	var e := Vector2(x * half.x, z * half.y) * k
	return e if id == "terrace_1" else Vector2(e.x, minf(e.y, b.size.y * 0.5))  # Not over the garden in front.


static func _draw_fringe(id: String, laid: Array, top: float) -> ArrayMesh:
	var b := _bounds(id)
	var c := b.get_center()
	var m := MeshKit.new(hash(id) % 100 + 1)
	var deep := Color("6b9450")
	for i in 110:
		var a := i / 110.0 * TAU
		var e := _edge(a, id)
		var o := Vector3(e.x, 0, e.y).normalized()
		if id != "terrace_1" and e.y >= b.size.y * 0.5 - 0.01:
			e.y -= 0.16  # Its grass stays off whatever stands against it.
		for j in 3:
			var p := Vector3(c.x + e.x * 0.99, top - 0.04, c.y + e.y * 0.99) + Vector3(m.rng.randf_range(-0.15, 0.15), 0, m.rng.randf_range(-0.15, 0.15))
			var d := o * 0.22 + Vector3(0, m.rng.randf_range(-0.45, 0.22), 0)
			var tip := m.vary(Color("b3ca74"))
			if Vector2i(floori(p.x + 3.3), floori(p.z + 6.0 - FRONT)) not in laid:
				m.blade(p, d, 0.06, deep, tip, 0.2, 0.03)
	return m.mesh()


const SOIL_DEEP := 2.6  ## Metres of earth under a terrace.


static func _draw_terrace(id: String, top: float, deep := SOIL_DEEP) -> ArrayMesh:
	var b := _bounds(id)
	var c := b.get_center()
	var m := MeshKit.new(hash(id) % 100)
	var edge := _edge.bind(id)
	m.glow = -1.75  # Matt, so the lawn doesn't mirror the sky.
	m.stuff = "grass"
	m.ground = top
	m.stuff_at = func(_u: float, v: float, _p: Vector3) -> String: return "soil" if v > 0.69 else "grass"
	m.surf(64, 18, func(u: float, v: float) -> Vector3:
		var e: Vector2 = edge.call(u * TAU)
		if v < 0.6:
			var r := v / 0.6
			return Vector3(c.x + e.x * r, top - 0.05 * pow(r, 8.0), c.y + e.y * r)
		var t := (v - 0.6) / 0.4
		var pull := 1.0 + 0.03 * sin(t * PI) - 0.30 * t * t
		return Vector3(c.x + e.x * pull, top - 0.05 - deep * t - 0.2 * t * sin(u * TAU * 9.0), c.y + e.y * pull),
		func(_u: float, v: float, p: Vector3) -> Color:
			if v > 0.68:
				var t := smoothstep(0.68, 1.0, v)
				return HomeKit.EARTH.lerp(HomeKit.SUBSOIL, t).lightened(0.06 * sin(p.y * 14.0))
			return m.vary(HomeKit.grass_at(p), 0.015), true)
	m.glow = 0.0
	m.stuff = ""
	m.stuff_at = Callable()
	m.ground = NAN
	return m.mesh()


# --- Things ---------------------------------------------------------------------------------------------------


## With `drying` it is only the washing that looks different, and nothing hops for it.
func refresh(drying := false) -> void:
	var now: float = sim.state.last_seen_utc
	var alive := {}
	var soils := _soils()
	_posts = UnderGlass.posts(sim)
	var moved := false
	House.look_again(sim)
	_hung = sim.state.home.items.filter(func(i: Dictionary) -> bool: return sim.content.layer_of(i.id) == Content.WALL)
	_inner = sim.state.home.items.filter(func(i: Dictionary) -> bool: return Inner.is_wall(i.id))
	Slope.look_again(sim)
	var stirred := ground.slopes_again() or _stood != House._stood or not _batch.held.is_empty()  # Kept here as well: more than one home can be drawn at a time.
	_stood = House._stood
	if _shape.hash() != sim.state.get("shell", {}).hash():
		_shape = sim.state.shell.duplicate(true)
		stirred = true
		ground.reshape()
	FurnitureModels.SETS.ground.there = sim.standing()
	houses.refresh(sim, _look)
	var loose := {}  # In the hand, and no part of a fence or a path for now.
	for uid: int in _batch.held:
		if not rising.has(uid):
			loose[uid] = true
	_joins.read(sim, loose)
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		var uid := int(thing.uid)
		alive[uid] = true
		if things.has(uid) and House.is_house(thing):  # HouseView has drawn it, and nothing here moves.
			continue
		var plant := thing.has("stage")
		var fits: float = _room_for(thing, soils) if plant else House.scale_under(sim, thing)  # Smaller in a small pot, or under a low roof.
		var state: String = thing.id + " " + (_how_it_grows(thing, now, fits) if plant else _what_is_on(thing) + (" %.2f" % fits if fits < 1.0 else ""))
		var still: bool = not stirred and not moved and _shown.get(uid) == state and _rests.get(uid) == things[uid].transform  # Nothing has moved, and nor has this.
		var in_hand: bool = _batch.held.has(uid) and not rising.has(uid) and things.has(uid)
		if _shown.get(uid) != state and not in_hand and not (loose.has(uid) and Joins.joins(thing.id)):  # What grows in the hand shows it once it is down.
			var fresh := things.has(uid)
			_make_thing(thing, plant, state)
			moved = true
			for part: Node3D in things[uid].get_children() if fits < 1.0 else []:
				part.scale *= fits
				part.position *= fits
			if fresh and thing.id == Friends.BLANKET:
				_sew_on(thing)
			elif fresh and sim.content.layer_of(thing.id) not in [Content.LAND, Content.SURFACE, Content.HOUSE]:  # The ground stays where it is under what stands on it.
				if thing.id in Meals.TABLES or drying:
					pop(uid, 0.02, false)  # It changes with every bite, or as it dries, and would keep jumping and going pale.
				else:
					pop(uid)
		if still or _batch.held.has(uid) or falling.has(uid):
			continue
		var node: Node3D = things[uid]
		var before := node.transform
		var rest := rest_of(thing, soils)
		node.position = rest.origin
		if leans(thing):
			node.transform = rest
		else:
			node.rotation = Vector3(0, rest.basis.get_euler().y, 0)
		_rests[uid] = node.transform
		if not node.transform.is_equal_approx(before):
			_batch.disturb(uid)
			moved = true
	FurnitureModels.SETS.ground.there = []
	if moved or things.size() != alive.size() or not falling.is_empty() or not _batch.held.is_empty():
		_ground_things()
		_covered.clear()
		for item: Dictionary in sim.state.home.items:
			if (sim.content.is_ground(item.id) or Groundwork.is_surface(item.id) or House.is_house(item)) and not _batch.held.has(int(item.uid)):
				for cell in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
					_covered[cell] = true
		for id: String in _tufts:
			_show_tufts(id)
			_show_fringe(id)
		_show_sprouts()
	for uid: int in things.keys():
		if not alive.has(uid):
			_batch.disturb(uid)
			things[uid].queue_free()
			things.erase(uid)
			falling.erase(uid)
			_batch.held.erase(uid)
			_shown.erase(uid)
			_rests.erase(uid)
	lines.read(sim, _batch.held)
	ropes.calm = calm
	ropes.read(sim, _batch.held)
	_ladders = Ladders.all(sim)


## Joins everything that stands still at once, for a home that is about to be shown whole.
func join_now() -> void:
	for i in 4000:
		if not _batch.step(Batch.CALM + 0.1, things):
			return
		OS.delay_usec(200)  # The joining is done beside the game.


## The same a little at a time, for one that nobody is near yet. False once all of it is joined.
func join_some() -> bool:
	return _batch.step(Batch.CALM + 0.1, things)


## How far a plant is and whether it wants picking or watering, as text that changes when any of them does.
func _how_it_grows(plant: Dictionary, now: float, fits: float) -> String:
	var out := str(plant.stage)
	if sim.content.plants.has(plant.id):
		out += " gift" if sim.has_gift(plant, now) else " dry" if sim.can_care(plant) else ""
	if Heap.richness(plant) > 0:
		out += " rich"
	if plant.has("spot"):
		out += " in a bed"
	return out if fits >= 1.0 else out + " %.2f" % fits


var calm := false  ## Less movement was asked for: washing hardly stirs. Refresh after changing it.
const RAIL := Vector3(-0.02, 1.37, -0.185)  ## Where a garment hangs on a towel rail, in front of the towel.
const CARRIES := ["given", "holds", "shows", "spots", "pots", "sewn", "skin", "look", "other", "woven"]


## Whether it is lit, what it holds and what hangs from it, as text that changes when any of them does.
func _what_is_on(item: Dictionary) -> String:
	if Groundwork.is_surface(item.id) or item.id in [Land.BOARDS, Land.LAWN]:
		return FurnitureModels.drawn(item, sim, item.id) + FurnitureModels.state(item, sim)
	var out := drawn(item) + ("+" if sim.is_on(item) else "-") + FurnitureModels.state(item, sim)
	if Story.on and item.has("uid"):
		out += "".join(StoryJobs.put_on(sim, item))
	if Workshop.is_channel(item.id):
		return out + ("sunk" if _joins.is_sunk(item) else str(_joins.mouths(item)))
	for part: String in CARRIES:  # Most things have none of these, and this is asked of everything in the garden.
		if item.get(part) != null:
			out += part + str(item[part])
	if item.id == Cups.DRESSER:
		out += str(Cups.on_shelf(sim))
	if Hanging.of(item.id) in Laundry.LINES:
		out += "~" if calm else ""
		var hung := Wardrobe.on_line(sim, int(item.uid))
		for peg: int in hung:
			out += " %d%s" % [peg, Wardrobe.look_of(hung[peg])]
	return out


## The name of what is drawn for a thing: itself, lit or not, or the shape in which it joins its neighbours.
func drawn(item: Dictionary) -> String:
	if Joins.joins(item.id):
		return _joins.shape_of(item)[0]
	if PartBuilt.has(item.id):
		return PartBuilt.drawn(item)
	return FurnitureModels.drawn(item, sim, ObjectModels.shown_as(item.id, sim.is_on(item)))


## Where a thing stands when nobody is moving it. Whoever asks for many hands over `soils` as well.
func rest_of(thing: Dictionary, soils := _soils()) -> Transform3D:
	var tile := Sim.tile_of(thing)
	var plant := thing.has("stage")
	var middle := thing_middle(thing.id, tile, int(thing.get("turn", 0)), plant)
	if not plant and wall_gap > 0.0 and sim.content.layer_of(thing.id) == Content.WALL:
		middle += Vector3(Rims.SIDES[int(thing.turn) % 4].x, 0, Rims.SIDES[int(thing.turn) % 4].y) * gap_at(tile, int(thing.turn))
	if plant:
		middle.y += soils.get(tile, Vector3.ZERO).x
		middle += GardenBed.off(sim, thing)
	var out := Transform3D(Basis(Vector3.UP, int(thing.uid) * 1.3 if plant else -(RopePosts.side(sim, thing) if thing.id in RopePosts.IDS else int(_joins.shape_of(thing)[1])) * PI * 0.5), middle)
	return along_ground(out, tile) if leans(thing) else out


## What lies flat and what runs on into the next of its kind goes up and down with the ground. Everything else stands upright.
func leans(thing: Dictionary) -> bool:
	if thing.has("stage") or not Slope.has(sim, Sim.tile_of(thing)):
		return false
	return Joins.joins(thing.id) or sim.content.layer_of(thing.id) in [Content.GROUND, Content.LAND, Content.SURFACE, Content.RIM]


## Pushed up and down as the ground of a tile goes, and not turned: posts stay upright and rails lean.
func along_ground(at_rest: Transform3D, tile: Vector2i) -> Transform3D:
	var by := Slope.lean(sim, tile)
	if by == Vector2.ZERO:
		return at_rest
	return Transform3D(Basis(Vector3(1, by.x, 0), Vector3.UP, Vector3(0, by.y, 1)) * at_rest.basis, at_rest.origin)


## The top of the earth on a tile, in whatever pot stands or hangs there.
func soil_at(tile: Vector2i) -> Vector3:
	return tile_middle(tile) + Vector3(0, _soils().get(tile, Vector3.ZERO).x, 0)


const OVERHEAD := 1.2  ## Earth higher up than this hangs, and what grows in it stands on no ground.
var _posts := {}  ## See UnderGlass.posts.


## The earth in every pot and trough, by tile: how high it is, how large a plant is in it, and how high there is room for
## one to grow, or 0 under the sky.
func _soils() -> Dictionary:
	var out := {}
	for item: Dictionary in sim.state.home.items:
		if sim.content.is_planter(item.id):
			var soil := FurnitureModels.room(item)
			var over: float = FurnitureModels.fact("CEILING", item.id) if FurnitureModels.fact("CEILING", item.id) != null else 0.0
			for cell in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
				out[cell] = Vector3(soil.x, soil.y, over)
			var each := FurnitureModels.rooms(item)  # Pots of its own, no two alike.
			for i in each.size():
				out[sim.own_cells(item.id, Sim.tile_of(item), int(item.turn))[i]] = Vector3(each[i].x, each[i].y, over)
	return out


## How large a plant is drawn: smaller in a small pot, and no taller than the roof over it.
func _room_for(plant: Dictionary, soils: Dictionary) -> float:
	var room: Vector3 = soils.get(Sim.tile_of(plant), Vector3(0, 1, 0))
	if room.z <= 0.0 or not sim.content.plants.has(plant.id):
		return room.y
	return minf(room.y, room.z / maxf(0.1, PlantModels.height(plant.id, int(plant.stage))))


func _ground_things() -> void:
	_contact.clear()
	var soils := _soils()
	for tree: Dictionary in Shade.trees(sim):
		if things[int(tree.uid)].visible and not _batch.held.has(int(tree.uid)):
			_contact.add_leaves(Shade.under(sim, tree).filter(func(t: Vector2i) -> bool: return not Groundwork.is_wet(sim, t) and House.at(sim, t).is_empty()).map(
				func(t: Vector2i) -> Array: return [tile_middle(t), t - Sim.tile_of(tree)]))
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		var node: Node3D = things[int(thing.uid)]
		if node.visible and (rising.has(int(thing.uid)) or not _batch.held.has(int(thing.uid))):
			if sim.content.layer_of(thing.id) in [Content.LAND, Content.SURFACE, Content.HOUSE]:
				continue
			var shape := "" if thing.has("stage") else drawn(thing)
			if shape == "picnic_blanket~bare":
				continue  # Only its small basket stands there.
			if Joins.joins(thing.id) and "~" in shape:
				Joins.shade(_contact, _shade_of(thing, soils), shape)
			else:
				if thing.has("stage") and soils.get(Sim.tile_of(thing), Vector3.ZERO).x > OVERHEAD:
					continue
				if thing.has("stage") and Heap.richness(thing) > 0:
					_contact.add_soil(_shade_of(thing, soils), 0.27 if soils.has(Sim.tile_of(thing)) else 0.47)
				if thing.has("spot"):  # Small enough to end at the boards.
					_contact.add(_shade_of(thing, soils), Vector2.ONE * 0.2, 0.72)
					continue
				_contact.add_thing(_shade_of(thing, soils), thing.id, int(thing.get("stage", -1)))
	_contact.finish()


## Where its shadow lies.
func _shade_of(thing: Dictionary, soils: Dictionary) -> Transform3D:
	var rest := rest_of(thing, soils)
	return rest if leans(thing) else along_ground(rest, Sim.tile_of(thing))


func _make_thing(thing: Dictionary, plant: bool, state: String) -> void:
	var uid := int(thing.uid)
	if things.has(uid):
		things[uid].queue_free()
		falling.erase(uid)  # Its way down ends with it, and nothing else would say that it has landed.
	var node := Node3D.new()
	add_child(node)
	node.visible = not things.has(uid) or things[uid].visible  # What waits out of the picture still does.
	if plant and sim.content.plants.has(thing.id):
		var body: Callable = PlantModels.in_a_bed if thing.has("spot") else PlantModels.body
		_look.put_mesh(body.call(thing.id, int(thing.stage), sim.can_care(thing)), node)
		if sim.has_gift(thing, sim.state.last_seen_utc):
			_look.put_mesh(PlantModels.gift(thing.id), node)
	elif House.is_house(thing) or _joins.is_sunk(thing):
		pass  # Drawn whole by HouseView, or under water.
	elif SewingModels.has(thing.id):
		_look.put_mesh(SewingModels.get_mesh(thing.id, Friends.tidy_sewn(thing.get("sewn"))), node)
	else:
		_look.put_mesh(ObjectModels.get_mesh(drawn(thing), FurnitureModels.dye_of(thing)) if sim.content.objects.has(thing.id) else ObjectModels.get_mesh("unknown"), node, Vector3.ZERO, not Groundwork.is_surface(thing.id))  # What lies flat throws no shadow.
		var mouths := _joins.mouths(thing)
		for side: int in mouths:
			var shape := _joins.shape_of(thing)
			var turned := Basis(Vector3.UP, (int(shape[1]) - side) * PI * 0.5)
			var mouth := _look.put_mesh(ObjectModels.get_mesh(thing.id + "~mouth" + ("~wet" if str(shape[0]).ends_with("~wet") else ""), FurnitureModels.dye_of(thing)), node, turned * Joins.N * 0.5)
			mouth.basis = turned * Basis.from_scale(Vector3(1, 1, mouths[side]))
		if FurnitureModels.has(thing.id):
			FurnitureModels.furnish(node, thing, _look, sim)
		if Sizes.kind(thing.id) == "washing_line":
			var hung := Wardrobe.on_line(sim, uid)
			for peg: int in hung:
				var worn := Wardrobe.look_of(hung[peg])
				var cloth := ClothesModels.as_it_is(ClothesModels.hung(worn.id, worn.dye), worn)
				_look.put_mesh(ClothesModels.blowing(cloth, ClothesModels.lift(int(worn.get("wet", 0)), calm)), node, ObjectModels.peg(peg, thing.id))
		for what: String in StoryJobs.put_on(sim, thing):
			var theirs := MeshKit.new(72)
			StoryThings.draw(theirs, what, Transform3D.IDENTITY)
			_look.put(theirs, node)
		if Loft.built(thing) == Loft.ROOF:
			var vane := Node3D.new()  # It turns (world/weather.gd), so it is never joined with the rest.
			vane.position = BuildModels.VANE
			vane.add_to_group("wind_vanes")
			node.add_child(vane)
			_look.put_mesh(BuildModels.vane(), vane)
		if thing.id == "towel_rail":
			for hung: Dictionary in Wardrobe.on_line(sim, uid).values():
				var worn := Wardrobe.look_of(hung)
				var cloth := ClothesModels.as_it_is(ClothesModels.hung(worn.id, worn.dye), worn)
				_look.put_mesh(ClothesModels.blowing(cloth, ClothesModels.INDOORS), node, RAIL - Vector3(0, 0, cloth.get_aabb().position.z))
		if Sites.is_site(thing.id):
			for piece: Dictionary in SiteModels.up(sim.content, thing):
				_look.put_mesh(piece.mesh, node)
		elif thing.has("given"):
			var so_far := PartBuilt.up_so_far(sim.content, thing)
			if so_far != null:
				_look.put_mesh(so_far, node)
		if thing.id == Cups.DRESSER and not Cups.on_shelf(sim).is_empty():
			_look.put_mesh(CupModels.shelf_cups(Cups.on_shelf(sim)), node)
		var places := ObjectModels.shelf(thing.id) if not Shelf.is_shut(thing) else []
		var spots := Shelf.spots(thing)
		for i in mini(Shelf.shows(thing).size(), places.size()):  # Some things put up their own.
			var find := FoodModels.keepsake(thing.shows[i])
			_look.put_mesh(find, node).transform = Shelf.stand_plate(thing, places[spots[i]], find.get_aabb()) if Plates.is_one(thing.shows[i]) else Shelf.stand(thing, places[spots[i]], find.get_aabb())
		if thing.has("pots") and not places.is_empty():
			var pots := Shelf.pots(thing)
			for place: int in pots:
				var pot := PotteryModels.of(pots[place])
				var part := _look.put_mesh(pot, node)
				part.transform = Shelf.stand_pot(thing, places[place], pot.get_aabb(), pots[place])
				part.set_meta("pot", place)
		if thing.get("holds") != null:
			lay_on(node, thing, _look)
	things[uid] = node
	_batch.disturb(uid)
	_shown[uid] = state


## What lies on a table in the place for a dish.
static func lay_on(node: Node3D, thing: Dictionary, look: Look) -> void:
	var held: Dictionary = thing.holds
	var part := look.put_mesh(FoodModels.bowl(held.id) if held.kind == "dish" else (PlantModels.gift(held.id) if held.kind == "gift" else FoodModels.keepsake(held.id)), node, ObjectModels.plate(thing.id))
	if held.kind == "keepsake":
		part.scale = Vector3.ONE * Shelf.scale_of(thing, FoodModels.keepsake(held.id).get_aabb().size)
	if held.kind == "gift":  # A plant is taller than a table wants.
		part.scale = Vector3.ONE * 0.6
		part.position.y -= PlantModels.gift(held.id).get_aabb().position.y * 0.6


## Something in the hand is drawn as something else until it is let go. Returns what it is drawn as.
func show_as(uid: int, id: String) -> Node3D:
	var before: Transform3D = things[uid].transform
	var like := sim.by_uid(uid).duplicate()
	like.id = id
	_make_thing(like, false, "")
	things[uid].transform = before
	return things[uid]


## The newest patch comes down onto the blanket, which lies still under whoever sits there.
func _sew_on(blanket: Dictionary) -> void:
	var sewn := Friends.tidy_sewn(blanket.get("sewn"))
	if sewn == "":
		return
	var last := sewn.length() / 2 - 1
	var part := _look.put_mesh(SewingModels.patch(sewn, last), things[int(blanket.uid)])
	var to := SewingModels.place(last) + Vector3(0, 0.004, 0)
	part.position = to + Vector3(0, 0.24, 0)
	part.scale = Vector3(1.3, 1.0, 1.3)
	part.rotation.y = 0.35
	var tween := part.create_tween().set_parallel()
	tween.tween_property(part, "position", to, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(part, "scale", Vector3.ONE, 0.6)
	tween.tween_property(part, "rotation:y", 0.0, 0.6)
	tween.chain().tween_callback(part.queue_free)


## One of the moving parts of a thing (FurnitureModels.MOVES), or null while it is being built or is gone.
func part_of(uid: int, name: String) -> Node3D:
	return things[uid].get_node_or_null(name) if things.has(uid) and not rising.has(uid) else null


## A little spring, so a touched thing answers at once.
func pop(uid: int, strength := 0.16, bright := true) -> void:
	if not things.has(uid):
		return
	var node: Node3D = things[uid]
	var tween := move(uid)
	node.scale = Vector3(1.0 + strength, 1.0 - strength, 1.0 + strength)
	tween.tween_property(node, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if not bright:
		return
	for part: Node in node.get_children():
		if part is MeshInstance3D:
			part.set_instance_shader_parameter("flash", 0.8)
			tween.parallel().tween_method(func(v: float) -> void: part.set_instance_shader_parameter("flash", v), 0.8, 0.0, 0.5)


## Its parts are about to move, so it is drawn by itself until it has been still for a while.
func wake(uid: int) -> void:
	_batch.disturb(uid)


## A new movement for a thing, in place of any it is still making.
func move(uid: int) -> Tween:
	_batch.disturb(uid)
	if falling.has(uid) and _tweens.has(uid):
		_tweens[uid].custom_step(1.0)  # It lands first, or what was to happen then never would.
	if _tweens.has(uid):
		_tweens[uid].kill()
		for part: Node in things[uid].get_children():
			if part is MeshInstance3D:
				part.set_instance_shader_parameter("flash", 0.0)
	_tweens[uid] = things[uid].create_tween()
	return _tweens[uid]


## A thing in the hand is left where the hand puts it until it is let go.
func hold(uid: int, on: bool) -> void:
	if on:
		_batch.held[uid] = true
	else:
		_batch.held.erase(uid)
	_batch.disturb(uid)
	var item := sim.by_uid(uid)
	if on and not rising.has(uid) and Joins.joins(item.get("id", "")):  # It comes away from its neighbours, and they close up.
		(things[uid].get_child(0) as MeshInstance3D).mesh = ObjectModels.get_mesh(item.id, FurnitureModels.dye_of(item))
		_shown[uid] = ""
		refresh()
	_ground_things()


## It has gone while it was held.
func release(uid: int) -> void:
	_batch.held.erase(uid)


## Takes a thing out of the picture for a while.
func show_thing(uid: int, on: bool) -> void:
	things[uid].visible = on
	_batch.disturb(uid)
	_ground_things()


## The same, grain by grain.
func melt_thing(uid: int, on: bool) -> void:
	_batch.disturb(uid)
	Melt.turn(things[uid], on, _look)
	_ground_things()


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for item: Dictionary in sim.state.home.items:
		if not _lamp_points.has(item.id):
			_lamp_points[item.id] = ObjectModels.lamp_point(item.id)
		var p: Vector3 = _lamp_points[item.id]
		if p != Vector3.INF and (item.id != BathHouse.ID or BathHouse.is_warm(item)) and sim.is_on(item) and things.has(int(item.uid)) and not rising.has(int(item.uid)):
			p *= House.scale_under(sim, item)
			var beam: Node3D = things[int(item.uid)].get_node_or_null("beam")
			if beam and beam.visible:  # What a lighthouse lights goes round with its beam.
				p = beam.transform * Vector3(0, -1.6, 2.3)
			var w: Vector3 = things[int(item.uid)].global_transform * p
			out.append(Vector4(w.x, w.y, w.z, ObjectModels.lamp_strength(item.id)))
	return out


# --- Company --------------------------------------------------------------------------------------------------


## Whether this place, in the home's own space, is on a seat with a roof.
func roof_over(at: Vector3, sim: Sim) -> bool:
	for uid: int in things:
		if Vector2(things[uid].position.x - at.x, things[uid].position.z - at.z).length() < 0.9:
			var item := sim.by_uid(uid)
			if not item.is_empty() and ObjectModels.roofed(item.id):
				return true
	return false


var _sits_on := -1  ## The thing that whoever is being placed has its place on. On a floor that is hidden, it is out of sight with it.

var listened_to: Array[Node3D] = []  ## Who is talked to up close. They stay in sight, also when what they sit in is left out of the picture for them.


## The middle of where they stand, which stays the same until they go somewhere else.
var parade_tile: Vector2i:
	get: return crablets().middle if crablets() else Vector2i(-99, 0)


static func _seen_from(node: Node3D, watcher: Vector3) -> Vector3:
	return node.transform.affine_inverse() * watcher


## Whether it has been picked up and put somewhere else altogether, rather than having walked.
static func _moved_house(node: Node3D, goal: Vector3) -> bool:
	return node.position.distance_to(goal) > 1.6


func animate(time: float, dt: float, watcher: Vector3, night: bool, crab_is_moving: bool) -> void:
	_batch.step(dt, things)
	lines.step(dt, crab_is_moving)
	ropes.step(dt)
	_drink_for -= dt
	for id: String in animals:
		var node: Node3D = animals[id]
		_sits_on = -1
		match id:
			"crablets":
				(node as Crablets).step(time, dt, watcher, _parade(), crab_is_moving)
			"tree_frog":
				node.visible = _has("water")
				node.position = _find("water") + Vector3(0, _pool(), 0)
				Regulars.live(node.get_child(0), dt, _seen_from(node, watcher), night)
			"hawk_moths":
				node.visible = _has("lamp")
				node.position = _find("lamp")
				var lantern := _lantern()
				if not lantern.is_empty():
					_sits_on = int(lantern.uid)
					node.position = things[_sits_on].position
				for i in node.get_child_count():
					var moth: Node3D = node.get_child(i)
					if night:
						Shore.fly_moth(moth, time, i, 0.55 + 0.1 * i, Vector3(0.1, 1.15, 0))
						Regulars.flutter(moth, dt, true)
					else:
						# By day they could be bark.
						moth.position = Vector3(0.05, 0.45 + i * 0.22, 0.05)
						moth.rotation = Vector3(-PI * 0.5, 0, 0)
						Regulars.flutter(moth, dt, false)
			"water_dragon":
				_bask(node, watcher)
				Regulars.live(node.get_child(0), dt, _seen_from(node, watcher), not night)
			"flying_fox":
				node.transform = _roost()
				node.visible = _sits_on >= 0
				Regulars.live(node.get_child(0), dt, _seen_from(node, watcher), night)
			"gull":
				node.visible = _has("perch") and not Hoard.is_out(sim, night)
				node.position = _perch()
				Regulars.live(node.get_child(0), dt, _seen_from(node, watcher), not night)
			"honeyeater":
				_sing_in(node, dt, watcher, night)
			"penguin":
				_commute(node, dt, watcher, night)
		if things.has(_sits_on) and not things[_sits_on].visible and not listened_to.any(func(who: Variant) -> bool: return is_instance_valid(who) and (who == node or node.is_ancestor_of(who))):
			node.visible = false
	if bartle:
		FolkHabits.live(bartle, "bartle", time, dt, to_global(watcher))
		bartle.step(dt, false)


# --- In world/home_company.gd ---------------------------------------------------------------------------------


func show_animals() -> void:
	company.show_animals()


func _find(tag: String, plant_id := "") -> Vector3:
	return company._find(tag, plant_id)


func _has(tag: String) -> bool:
	return company._has(tag)


func _pool() -> float:
	return company._pool()


func call_to_drink(bowl: Vector2i, seconds: float) -> void:
	company.call_to_drink(bowl, seconds)


func crablets() -> Crablets:
	return company.crablets()


func crablet_tiles() -> Dictionary:
	return company.crablet_tiles()


func _parade() -> Vector2i:
	return company._parade()


func bring_crablets() -> void:
	company.bring_crablets()


func _bask(node: Node3D, watcher: Vector3) -> void:
	company._bask(node, watcher)


func is_basking_on(uid: int) -> bool:
	return company.is_basking_on(uid)


func _perch() -> Vector3:
	return company._perch()


func _lantern() -> Dictionary:
	return company._lantern()


func _sing_in(node: Node3D, dt: float, watcher: Vector3, night: bool) -> void:
	company._sing_in(node, dt, watcher, night)


func _commute(node: Node3D, dt: float, watcher: Vector3, night: bool) -> void:
	company._commute(node, dt, watcher, night)


func _roost() -> Transform3D:
	return company._roost()


func animal_middle(id: String) -> Vector3:
	return company.animal_middle(id)


# --- In world/home_ground.gd ----------------------------------------------------------------------------------


func _show_terrace(id: String) -> void:
	ground._show_terrace(id)


func _show_fringe(id: String) -> void:
	ground._show_fringe(id)


func _show_tufts(id: String) -> void:
	ground._show_tufts(id)


func _show_crust(id: String) -> void:
	ground._show_crust(id)


func _show_sprouts() -> void:
	ground._show_sprouts()


func show_ledge(now: float) -> void:
	ground.show_ledge(now)


func crust_under(origin: Vector3, direction: Vector3) -> String:
	return ground.crust_under(origin, direction)


func rattle(id: String) -> void:
	ground.rattle(id)


func open_terrace(id: String) -> void:
	ground.open_terrace(id)


func show_frost(on: bool) -> void:
	ground.show_frost(on)


func _build_ladder() -> void:
	ground._build_ladder()


func stake_out(tiles: Array) -> void:
	ground.stake_out(tiles)


func rope_off(levels: Array) -> void:
	ground.rope_off(levels)
