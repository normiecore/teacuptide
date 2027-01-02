class_name TeaGuests
extends HomeSet
## Company for tea. Once a cup has been poured at a table (play/tea_table.gd), a touch on an empty chair there, or the button
## beside the table, lays out who could come. They walk the last few steps, sit down, and stay until they are thanked for
## coming, the table is cleared or the player goes out. A touch fills their cup again. Nobody asks for anything, and
## nothing runs out. Who may come and what they say is in core/tea_party.gd. An animal who lives at home is itself, borrowed
## from play/kin.gd or play/housemates.gd and given back afterwards.

const SEAT := "tea_guests"
const STEPS := 5  ## How far off somebody who comes from elsewhere is first seen.
const WALKS := 0.95  ## How far the slowest get in a second when there is tea.
const SIPS := [9.0, 19.0]  ## Seconds between one sip and the next.
const TELLS_AFTER := 2.6  ## Seconds after a sip before somebody speaks.
const ANIMALS := "res://look/models/at_table.gd"


class Guest:
	var kind := ""  ## "kin", "named" or "folk".
	var id := ""
	var name := ""
	var node: Node3D
	var place := -1  ## At the table, or -1 for standing by.
	var chair := -1  ## Its uid, or -1 for somebody who sits beside the table.
	var tile := Vector2i(-99, 0)  ## Where that is.
	var came_from := Vector2i.ZERO
	var walker: Walker  ## For people. Animals walk with NeighbourSpots.
	var one: Critters.One  ## What was borrowed of somebody who lives here,
	var among: Critters  ## and from where.
	var there := false  ## Has sat down.
	var leaves := false
	var next := 0.0
	var sips := 0
	var since := 0.0  ## Seconds since the last sip.
	var noticed := false
	var size := 1.0  ## What their node is scaled by, once they are quite here.


var guests: Array[Guest] = []
var _table := -1
var _home: Home
var _spots: NeighbourSpots
var _place := -1  ## The one whose chair was touched.
var _spoke := false  ## Somebody has told something over this pot.
var _tea: Object
var _look_in := 0.0
var _smell_in := 2.0


func _init(main: Node) -> void:
	game = main
	set_name = SEAT


func _ready() -> void:
	game.furniture.sets[SEAT] = self
	game.beckon.asks.append(about)


func new_home() -> void:
	part()


## Whoever is here, by who they are.
func has(who: String) -> bool:
	return guests.any(func(g: Guest) -> bool: return g.id == who)


func is_sitting_at(tile: Vector2i) -> bool:
	return guests.any(func(g: Guest) -> bool: return g.there and g.chair < 0 and g.tile == tile)


func words(key: String) -> String:
	return TeaParty.data.says[key]


# --- The table --------------------------------------------------------------------------------------------------------


func _tea_table() -> Dictionary:
	if _tea == null or game.shore != null or game.here_sim() != game.sim:
		return {}
	var table: Dictionary = _tea.table()
	return game.sim.by_uid(int(table.uid)) if table.has("uid") else {}


func _is_tea_table(thing: Dictionary) -> bool:
	return not thing.is_empty() and not _tea_table().is_empty() and int(thing.get("uid", -1)) == int(_tea_table().uid)


## Places with a chair that nobody has taken.
func _free(table: Dictionary) -> Array:
	var mine: int = game.furniture.sets.dining._sits_at(table)
	return range(Holds.ROOM[table.id]).filter(func(p: int) -> bool:
		return p != mine and not Meals.chair_at(game.sim, table, p).is_empty() and not guests.any(func(g: Guest) -> bool: return g.place == p))


## For play/arrange.gd: what lies beside the table while there is tea on it.
func offers(thing: Dictionary) -> Array:
	if not _is_tea_table(thing):
		return []
	var out := []
	if not _free(thing).is_empty():
		out.append(["ask", ask.bind(-1)])
	if guests.any(func(g: Guest) -> bool: return not g.leaves):
		out.append(["bye", thank_all])
	return out


func _on_poured(table: Dictionary, _blend: String) -> void:
	if int(table.uid) != _table:
		part()
	_table = int(table.uid)
	_spoke = false
	for g in guests:
		g.noticed = false
		g.sips = 0
	game.hands.keep_warm(_table)


## Lays out who could come. `place` is the one whose chair was touched, or -1 for any.
func ask(place := -1) -> void:
	var table := _tea_table()
	if table.is_empty():
		return
	_place = place
	if _friends_are_over():
		game.hud.say(words("friends"), 4.0)
		return
	if _free(table).is_empty():
		game.hud.say(words("no_chair"), 4.0)
		return
	lay_out()
	game.hud.say(words("ask") if not _can_come().is_empty() else words("nobody"), 4.0)


## Then the chairs are for them. They couldn't see an animal on one.
func _friends_are_over() -> bool:
	return game.together.hosting() and not game.together.others().is_empty()


func _can_come() -> Array:
	return TeaParty.can_come(game.sim, game.clock.now()).filter(func(who: Dictionary) -> bool:
		return not has(who.id) and (who.kind != "kin" or not _is_carrying(int(who.id))))


func fill(cloth: Cloth) -> void:
	var table := _tea_table()
	if table.is_empty():
		return
	cloth.piles = []
	if _place >= 0:
		var chair := Meals.chair_at(game.sim, table, _place)
		if not chair.is_empty():
			cloth.things.append({"kind": "seat", "id": str(int(chair.uid)), "picture": game.satchel.picture_of(chair.id), "under": "", "name": words("seat")})
	for who: Dictionary in _can_come():
		_paint(who)
		cloth.things.append({"kind": "guest", "id": who.id, "picture": game.hud.thumbs.get(SEAT + who.id), "under": "", "name": (who.name as String).get_slice(" the ", 0), "who": who})


func act(choice: Dictionary) -> void:
	game.hud.cloth.open = false
	if choice.kind == "seat":
		var chair: Dictionary = game.sim.by_uid(int(choice.id))
		if not chair.is_empty():
			sit(chair)
	else:
		invite(choice.who, _place)


## A small picture of somebody, painted the first time they are among those who could come.
func _paint(who: Dictionary) -> void:
	var key: String = SEAT + who.id
	if game.hud.thumbs.has(key) or DisplayServer.get_name() == "headless":
		return
	var holder := Node3D.new()
	var node := _draw(who.kind, who.id)
	holder.add_child(node)
	var size := 1.0
	var middle := 1.15
	if node is Animal:
		node.step(0.6)
		var box: AABB = node.transform * node.box_now()
		size = maxf(box.size.length() * 0.72, 0.05)
		middle = box.get_center().y
	await Thumbs.add(game.hud.thumbs, game.look, self, key, [[], size, middle / 0.42, holder], null)
	if game.hud.cloth.open and game.satchel.mode == "home:" + SEAT:
		game.satchel.fill()


# --- Coming -----------------------------------------------------------------------------------------------------------


func _draw(kind: String, id: String) -> Node3D:
	if kind == "folk":
		return FolkModels.today(FolkModels.make(game.look, id), id, game.sim)
	if kind == "kin":
		var c := Kin.by_uid(game.sim, int(id))
		var a := Regulars.make(game.look, c.id, Kin.colouring(c))
		a.scale *= KinPlay.SIZE[c.age]
		a.young = KinPlay.YOUNG[c.age]
		return a
	var small := Animal.kinds("crablet").find_custom(func(k: Dictionary) -> bool: return k.id == id)
	return Regulars.make(game.look, "crablet", small) if small > 0 else Regulars.make(game.look, NeighbourSpots.model(id))


## Somebody is asked, and comes. Returns whether there was room.
func invite(who: Dictionary, place := -1) -> bool:
	var table := _tea_table()
	if table.is_empty() or has(who.id) or _free(table).is_empty():
		return false
	_table = int(table.uid)
	_open_up()
	var g := Guest.new()
	g.kind = who.kind
	g.id = who.id
	g.name = who.name
	var across := Meals.across(table)
	var there := {}
	for other in guests:
		there[other.id] = other.place
	g.place = TeaParty.place_for(game.sim, g.id, _free(table), there, across, place)
	var gives := TeaParty.gives_way(g.id, g.place, there, across)
	g.node = _borrow(g)
	var drawn := g.node == null
	if drawn:
		g.node = _draw(g.kind, g.id)
	_find_seat(g, table)
	if g.tile.x <= -99:
		game.hud.say(words("no_chair"), 4.0)
		if drawn:
			g.node.free()
		return false
	_fetch(g)
	guests.append(g)
	_go_to_seat(g)
	for other in guests:
		if other.id == gives:
			_stand_by(other, table)
	game.sound.effect("knock" if game.rooms.on() else "page", 1.3, 0.3)
	return true


func _open_up() -> void:
	if _home != game.home or not is_instance_valid(_spots):
		_home = game.home
		_spots = NeighbourSpots.new()
		_home.add_child(_spots)
		_spots.build(game.look, _home.tile_middle, game.open_at_home)


## The chair at their place, or a tile by the table for whoever is no good on chairs or would rather stand.
func _find_seat(g: Guest, table: Dictionary) -> void:
	g.chair = -1
	g.tile = Vector2i(-99, 0)
	if g.place >= 0 and _fits_on_chair(g):
		g.chair = int(Meals.chair_at(game.sim, table, g.place).uid)
		g.tile = Meals.seat_tile(game.sim, table, g.place)
		return
	var by := Meals.seat_tile(game.sim, table, maxi(g.place, 0))
	var least := INF
	for cell: Vector2i in game.sim.cells(table.id, Sim.tile_of(table), int(table.turn)):
		for x in range(-1, 2):
			for y in range(-1, 2):
				var t := cell + Vector2i(x, y)
				var gap := Vector2(t - by).length() + (0.6 if x != 0 and y != 0 else 0.0)
				if gap < least and game.open_at_home(t) and _home.can_cross(cell, Vector2i(x, y)) and game.sim.terrace_of(t) == game.sim.terrace_of(cell) and t != game.walker.tile \
						and not guests.any(func(o: Guest) -> bool: return o != g and o.tile == t):
					least = gap
					g.tile = t


func _at_table() -> GDScript:
	return load(ANIMALS) if ResourceLoader.exists(ANIMALS) else null


func _fits_on_chair(g: Guest) -> bool:
	return g.kind == "folk" or _at_table() == null or _at_table().on_chair(g.node)


## The animal itself, if it lives here and is about, or null.
func _borrow(g: Guest) -> Node3D:
	if g.kind != "kin":
		return null
	var from: KinPlay = game.housemates if game.rooms.on() else game.kin
	g.one = from._one_of(int(g.id))
	return g.one.node if g.one != null and is_instance_valid(g.one.node) else null


## Puts them a few steps off, or takes them from where they are if they live here.
func _fetch(g: Guest) -> void:
	if g.one != null:
		var from: KinPlay = game.housemates if game.rooms.on() else game.kin
		g.among = from.out
		from.out.ones.erase(g.one)
		from._errand.erase(int(g.id))
		g.came_from = _home.tile_at(g.node.position)
		if not game.open_at_home(g.came_from):
			g.came_from = game.free_tile_near(g.came_from)
		_spots.put(g.id, g.came_from, g.node.rotation.y, g.node)
		g.size = g.node.scale.x
		return
	if g.kind == "kin" and game.rooms.on():
		game.housemates._wait = game.housemates._wait.filter(func(c: Dictionary) -> bool: return int(c.uid) != int(g.id) or not c.has("from"))
	g.came_from = _way_in(g.tile)
	_hide_others(g)
	if g.kind == "folk":
		_home.add_child(g.node)
		g.walker = Walker.new(g.node)
		g.walker.enter(g.came_from, _home.tile_middle, func(t: Vector2i) -> bool: return game.open_at_home(t) and t != game.walker.tile)
	else:
		_spots.add_child(g.node)
		_spots.put(g.id, g.came_from, 0.0, g.node)
	g.size = g.node.scale.x
	if not game.view.still:
		var big := g.node.scale
		g.node.scale = big * 0.05
		g.node.create_tween().tween_property(g.node, "scale", big, 0.35).set_trans(Tween.TRANS_SINE)


## A tile a few steps short of the seat, on the way from the door or the front of the shell.
func _way_in(to: Vector2i) -> Vector2i:
	var door: Vector2i = game.rooms.room.door_tile() if game.rooms.on() else Vector2i(3, 5)
	door = game.free_tile_near(door)
	var ends := {}
	for t in _round(to):
		ends[t] = true
	var way := _spots._feet.find_path(door, ends)
	return way[way.size() - STEPS] if way.size() > STEPS and way[way.size() - STEPS] != game.walker.tile else door


## The open tiles from which somebody can get onto one that may be taken up by a chair.
func _round(to: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(-1, 2):
		for y in range(-1, 2):
			var t := to + Vector2i(x, y)
			if t != to and game.open_at_home(t) and _home.can_cross(t, -Vector2i(x, y)) and game.sim.terrace_of(t) == game.sim.terrace_of(to):
				out.append(t)
	return out


## Nobody is at the table and somewhere else as well.
func _hide_others(g: Guest) -> void:
	if g.kind == "named":
		for s: NeighbourSpots in game.whereabouts._all():
			s.take_away(g.id)
	if game.rooms.on():
		return
	var nodes := []
	var creature := g.id
	if g.kind == "kin":
		creature = Kin.by_uid(game.sim, int(g.id)).get("creature", "")
	for called: String in Whereabouts.AT_HOME:
		if Whereabouts.AT_HOME[called] == g.id:
			creature = called
	nodes.append(game.home.animals.get(creature))
	if g.kind == "folk":
		nodes.append(game.home.bartle if g.id == "bartle" else null)
		var land: Shore = game.ashore.land()
		nodes.append(land.people.get(g.id) if land else null)
	elif Residents.LINE.has(g.id) and game.home.crablets():
		nodes.append(game.home.crablets().one(g.id))
	for node: Variant in nodes:
		if is_instance_valid(node):
			node.visible = false


func _show_others(g: Guest) -> void:
	if game.shore != null or game.home == null or game.rooms.on():
		return
	if g.kind == "folk":
		var land: Shore = game.ashore.land()
		for node: Variant in [game.home.bartle if g.id == "bartle" else null, land.people.get(g.id) if land else null]:
			if is_instance_valid(node):
				node.visible = true
	elif Residents.LINE.has(g.id) and game.home.crablets():
		game.home.crablets().one(g.id).visible = true
	game.home.show_animals()


func _go_to_seat(g: Guest) -> void:
	g.there = false
	var sits := _sit_down.bind(g)
	if g.walker:
		g.walker.go([g.tile] as Array[Vector2i], g.chair >= 0, sits)
		return
	if g.chair < 0:
		if not _spots.go(g.id, g.tile, sits, _pace(g)):
			_spots.along(g.id, [_home.tile_middle(g.tile)], "go", g.tile, sits, _pace(g))
		return
	var best := Vector2i(-99, 0)
	var least := INF
	var here := _home.tile_at(g.node.position)
	for t in _round(g.tile):
		var gap := Vector2(t - here).length()
		if gap < least and t != game.walker.tile:
			least = gap
			best = t
	var up := func() -> void: _spots.along(g.id, [_seat_of(g).origin], "go", NeighbourSpots.NOWHERE, sits, _pace(g))
	if best.x <= -99 or not _spots.go(g.id, best, up, _pace(g)):
		up.call()


## Even a slow one doesn't take half a minute over five steps.
func _pace(g: Guest) -> float:
	return maxf(1.0, WALKS / maxf(float(g.node.about.get("speed", 0.4)) * g.size, 0.05))


## Where somebody sits, in the home's own space.
func _seat_of(g: Guest) -> Transform3D:
	var table: Dictionary = game.sim.by_uid(_table)
	var chair: Dictionary = game.sim.by_uid(g.chair)
	var rest := _home.rest_of(chair)
	if g.kind == "folk":
		var seat: Array = ObjectModels.seat(chair.id)
		return Transform3D(_home.way_out(chair) * Basis(Vector3.UP, seat[1]), rest.origin + _home.way_out(chair) * (seat[0] as Vector3))
	var way := -Meals.side(game.sim, table, g.place)
	var high: float = _at_table().seat_height(g.node) if _at_table() else Cosy.UP[chair.id]
	return Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)), rest.origin + Vector3(0, high, 0))


func _sit_down(g: Guest) -> void:
	var table: Dictionary = game.sim.by_uid(_table)
	if g.leaves or table.is_empty() or g not in guests:
		return
	if g.chair >= 0:
		if not _has_seat(g, table):
			_leave(g)
			return
		if Meals.tuck_in(game.sim, table, g.place):
			_home.refresh()
		_home.pop(g.chair, 0.03, false)
	if g.walker and g.chair >= 0:
		g.walker.take_seat(_seat_of(g), "sit")
	elif not g.walker:
		var cells: Array = game.sim.cells(table.id, Sim.tile_of(table), int(table.turn))
		var way := (Vector2(cells[0]) + Vector2(cells[-1])) * 0.5 - Vector2(g.tile)
		_spots.ones[g.id].yaw = _seat_of(g).basis.get_euler().y if g.chair >= 0 else atan2(way.x, way.y)
	if g.node.has_method("sit_at_table"):
		g.node.sit_at_table(true)
	elif g.kind == "folk":
		g.node.set("cup", true)
	if g.place >= 0 and _tea.has_method("lift"):  # They have it in front of them, or in their hand.
		_tea.lift(g.place, true)
	g.there = true
	g.next = 2.5
	g.since = 0.0


func _has_seat(g: Guest, table: Dictionary) -> bool:
	return g.chair < 0 or int(Meals.chair_at(game.sim, table, g.place).get("uid", -1)) == g.chair and Meals.seat_tile(game.sim, table, g.place) == g.tile


## Off the chair, and beside the table instead.
func _stand_by(g: Guest, table: Dictionary) -> void:
	_get_up(g)
	g.place = -1
	_find_seat(g, table)
	if g.tile.x <= -99:
		_leave(g)
	else:
		_go_to_seat(g)


func _get_up(g: Guest) -> void:
	if g.there and g.place >= 0 and _tea.has_method("lift"):
		_tea.lift(g.place, false)
	g.there = false
	if g.node.has_method("sit_at_table"):
		g.node.sit_at_table(false)
	elif g.kind == "folk":
		g.node.set("cup", false)


# --- Going ------------------------------------------------------------------------------------------------------------


## Goodbye to one of them, or to everybody.
func thank(who: String) -> void:
	for g in guests.duplicate():
		if g.id == who:
			_leave(g)


func thank_all() -> void:
	for g in guests.duplicate():
		_leave(g)


func _leave(g: Guest) -> void:
	if g.leaves:
		return
	g.leaves = true
	_get_up(g)
	var gone := _gone.bind(g)
	var to := g.came_from if game.open_at_home(g.came_from) else game.free_tile_near(g.came_from) as Vector2i
	if g.walker:
		g.node.play("wave")
		g.walker.go([to] as Array[Vector2i], false, gone)
		return
	var from := g.tile
	if g.chair >= 0:
		var round_it := _round(g.tile).filter(func(t: Vector2i) -> bool: return t != game.walker.tile)
		from = round_it[0] if not round_it.is_empty() else to
	_spots.along(g.id, [_home.tile_middle(from)], "go", from, func() -> void:
		if g.one != null or not _spots.go(g.id, to, gone, _pace(g)):
			gone.call(), _pace(g))


func _gone(g: Guest) -> void:
	if g not in guests:
		return
	if g.one != null or game.view.still:
		_let_go(g)
		return
	var t := g.node.create_tween()
	t.tween_property(g.node, "scale", g.node.scale * 0.05, 0.3)
	t.tween_callback(_let_go.bind(g))


## They are no longer a guest. Whoever lives here goes on with what they were about.
func _let_go(g: Guest) -> void:
	if g not in guests:
		return
	guests.erase(g)
	if is_instance_valid(_spots):
		if _spots.has(g.id):
			_spots.ones[g.id].mine = true if g.one == null else false
		_spots.ones.erase(g.id)
	if g.one != null and is_instance_valid(g.among) and is_instance_valid(g.node):
		var one := g.one
		one.tile = _home.tile_at(g.node.position)  # If something stands there, it gets out by itself.
		one.range_ = {one.tile: true}
		one.path.clear()
		one.past = {}
		one.flight = {}
		one.on_step = {}
		one.seat = {}
		one.spot = "ground"
		one.asleep = false
		one.act = "rest"
		one.wait = 2.0
		one.yaw = g.node.rotation.y
		one.node.lod_bias = 1.0
		one.node.play("rest")
		g.among.ones.append(one)
	elif is_instance_valid(g.node):
		g.node.queue_free()
	_show_others(g)


## At once: the player goes out, or another home is opened.
func part() -> void:
	for g in guests.duplicate():
		if is_instance_valid(g.node) and is_instance_valid(_home):
			if g.node.has_method("sit_at_table"):
				g.node.sit_at_table(false)
			_let_go(g)
	guests.clear()
	if is_instance_valid(_spots):
		_spots.queue_free()
	_spots = null
	_table = -1


# --- Every frame ------------------------------------------------------------------------------------------------------


func _process(_dt: float) -> void:
	if not guests.is_empty() and (game.shore != null or game.home != _home or game.crab_is_moving()):
		part()


func step(dt: float) -> void:
	if _tea == null:
		_tea = game.get("tea")
		if _tea:
			_tea.poured.connect(_on_poured)
	_smell_in -= dt
	if _smell_in <= 0.0:
		_smell_in = 2.0
		_follow_the_smell()
	if guests.is_empty():
		return
	var table := _tea_table()
	if is_instance_valid(_spots):
		_spots.keep_off = {game.walker.tile: true}
		_spots.step(dt, Vector3(99, 0, 99))
	_look_in -= dt
	var look := _look_in <= 0.0
	if look:
		_look_in = 0.5
		if table.is_empty() or int(table.uid) != _table:
			thank_all()
	for g in guests.duplicate():
		if g.walker:
			g.walker.step(dt)
		if look and not g.leaves:
			_hide_others(g)
			if not _has_seat(g, table):
				_leave(g)
		if g.there and not g.leaves:
			_drink(g, dt)


## Somebody who was cooked the right thing at the penguins' cafe comes by themselves when it stands beside the tea, once a day.
func _follow_the_smell() -> void:
	var table := _tea_table()
	if table.is_empty() or not _is_quiet() or _friends_are_over():
		return
	var now: float = game.clock.now()
	for place: int in Holds.ROOM.get(table.id, 0):  # While the player goes in or out it can be the cottage, which holds nothing.
		var who := TeaParty.comes_for(game.sim, Meals.dish_at(table, place).get("id", ""), now)
		if who == "" or has(who) or not invite({"kind": TeaParty.kind_of(who), "id": who, "name": TeaParty.name_of(game.sim, who)}):
			continue
		TeaParty.came_for(game.sim, who, now)
		game.hud.say(words("smelt").format({"name": TeaParty.name_of(game.sim, who), "dish": Kitchen.about(Meals.dish_at(table, place).id).name.to_lower()}), 4.5)
		return


func _drink(g: Guest, dt: float) -> void:
	g.next -= dt
	g.since += dt
	if g.next <= 0.0 and not game.close.is_on():
		g.next = randf_range(SIPS[0], SIPS[1])
		if g.place < 0 or not _tea.cup_at(g.place) or _tea.sip(g.place):
			g.sips += 1
			g.since = 0.0
			if g.node.has_method("sip"):
				g.node.sip()
	if g.sips == 0 or g.since < TELLS_AFTER or not _is_quiet():
		return
	if not _spoke and _is_with_them() and _tell(g):
		return
	if not g.noticed:
		g.noticed = true
		_notice(g)


## Whether the player sits at this table. Somebody who stands about may be on their way to something else, so for them a
## story waits under its mark until it is touched.
func _is_with_them() -> bool:
	var table := _tea_table()
	return not table.is_empty() and game.furniture.sets.dining._sits_at(table) >= 0


## Whether the player has a moment, so that nobody talks over anything.
func _is_quiet() -> bool:
	return game.mode == game.Mode.HOME and not game.hud.is_open() and not game.hud.cloth.open and not game.close.is_on() and not game.walker.is_walking() \
			and not game.hands.busy() and not game.cooking.is_eating() and game.hud.toast_text() == ""


func _notice(g: Guest) -> void:
	var table: Dictionary = game.sim.by_uid(_table)
	var what := TeaParty.notices(game.sim, g.id, {"blend": _tea.blend(), "dish": _dish_by(g, table), "flowers": _flowers_by(g)})
	TeaParty.has_come(game.sim, g.id)
	if what == "":
		return
	var lines: Array = TeaParty.data.notices[what]
	game.hud.say((lines[absi(hash(g.id)) % lines.size()] as String).format({"name": g.name}), 4.5)


func _dish_by(g: Guest, table: Dictionary) -> bool:
	return range(Holds.ROOM[table.id]).any(func(p: int) -> bool: return g.place >= 0 and (p == g.place or TeaParty.is_beside(p, g.place, Meals.across(table))) and not Meals.dish_at(table, p).is_empty())


func _flowers_by(g: Guest) -> bool:
	return game.sim.state.home.items.any(func(i: Dictionary) -> bool:
		return "vase" in game.content.objects.get(i.id, {}).get("tags", []) and i.get("holds") != null and node_of(i) != null and node_of(i).position.distance_to(g.node.position) < 1.6)


# --- Touching and talking ---------------------------------------------------------------------------------------------


func _guest_at(at: Vector2, thing: Dictionary, near: float) -> Guest:
	var best: Guest = null
	var least := minf(game.REACH * 0.75, near)
	for g in guests:
		if g.leaves:
			continue
		if g.there and g.chair >= 0 and int(thing.get("uid", -1)) == g.chair:
			return g
		var gap: float = game.screen_gap(g.node.global_position + Vector3(0, 0.7 if g.kind == "folk" else 0.25, 0), at)
		if gap < least:
			least = gap
			best = g
	return best


## A touch on a guest or on an empty chair at the table with tea on it. Returns whether it was one.
func tap(at: Vector2, thing: Dictionary, near: float) -> bool:
	var g := _guest_at(at, thing, near)
	if g:
		touch_guest(g)
		return true
	var table := _tea_table()
	if table.is_empty() or _friends_are_over() or thing.get("id", "") not in Meals.CHAIRS:
		return false
	for place: int in _free(table):
		if int(Meals.chair_at(game.sim, table, place).uid) == int(thing.uid):
			game.sound.play("tap")
			ask(place)
			return true
	return false


## Their cup is filled again, and they say something if they have the words.
func touch_guest(g: Guest) -> void:
	game.sound.play("tap")
	if not g.there:
		return
	if g.place >= 0:
		_tea.top_up(g.place)
	g.next = minf(g.next, 3.0)
	if g.sips > 0 and not _spoke and _tell(g):
		return
	var after := _offer_bye.bind(g)
	match g.kind:
		"named":
			var words_ := Named.small_talk(game.sim, g.id, TeaParty.TABLE)
			if words_ != "":
				Named.heard(game.sim, g.id, words_)
				_talk(g, [words_], after)
				return
		"folk":
			var line := Folk.table_talk(game.sim, g.id)
			if line.is_empty():
				g.node.play("wave")
			else:
				_talk(g, line, after)
				return
		"kin":
			_spots.ones[g.id].mood = "glad"
	after.call()


func _offer_bye(g: Guest) -> void:
	var by: Dictionary = game.sim.by_uid(g.chair if g.chair >= 0 else _table)
	if g in guests and not g.leaves and not by.is_empty():
		game.hands.keep_warm(int(by.uid))
		game.arrange.ask(by, [["bye", thank.bind(g.id)]])
		var over := func() -> Variant: return _over(g)
		game._called = {"uid": int(by.uid), "left": game.NAMED, "name": g.name, "at": over}


## A little above their head, for their name, or null once they have gone.
func _over(g: Guest) -> Variant:
	if g not in guests or not is_instance_valid(g.node):
		return null
	return g.node.global_position + Vector3(0, 1.75 if g.kind == "folk" else 0.75, 0)


func _has_to_tell(g: Guest) -> Dictionary:
	return TeaParty.tells(game.sim, g.id, _tea.blend(), game.clock.now(), guests.map(func(o: Guest) -> String: return o.id)) if g.kind != "kin" else {}


func _tell(g: Guest) -> bool:
	var what := _has_to_tell(g)
	if what.is_empty():
		return false
	_spoke = true
	g.noticed = true
	_talk(g, what.lines, func() -> void:
		TeaParty.heard(game.sim, g.id, game.clock.now())
		TeaParty.has_come(game.sim, g.id)
		game.save())
	return true


func _talk(g: Guest, lines: Array, done: Callable) -> void:
	var said := lines.map(game.islanders.fill)
	var end := func() -> void:
		game.hud.close()
		done.call()
	if g.kind == "folk":
		game.close.talk(g.node, g.name, said, end, {"cast": game.islanders.who_says, "who": g.id})
	else:
		game.close.talk(g.node, g.name, said, end, {"cast": game.neighbours._who, "who": g.id})


## For play/beckon.gd: whoever has something to tell over this tea.
func about() -> Array:
	return guests.filter(func(g: Guest) -> bool: return g.there and not g.leaves and g.kind != "kin").map(func(g: Guest) -> Dictionary:
		return {"node": g.node, "new": g.sips > 0 and not _spoke and not _has_to_tell(g).is_empty(), "touch": touch_guest.bind(g)})


func _is_carrying(uid: int) -> bool:
	return game.kin._loads.has(uid) or game.housemates._loads.has(uid)
