class_name Company
extends Node
## The other people at a home, as they are seen: where they walk, what they do and what they say. It is told by
## together.gd, which hears it from their phones, and works the same for a host and for a guest.

const DOES := ["water", "pick", "sit", "floor", "lie", "dig", "hammer", "pat", "tie", "stir", "splash", "hug", "wave", "point", "mend", "swing", "recline"]
const SITS := ["sit", "floor", "lie", "mend", "swing", "recline"]
const SPEAKS := 5.0  ## Seconds a few words stay over a head.
const MOST_WIDE := 236.0  ## Points a line of them is, before it goes on underneath.
const TAIL := 11.0
const HAND := 1.9  ## Metres within which hands can meet.
const EASY := 0.5  ## How finely friends are drawn. Up close nobody can tell, and four people come with each of their beaches.


## Somebody else.
class Guest:
	var id := ""
	var person: PersonModel
	var walker: Walker
	var name: Label
	var words: Label
	var until := 0.0
	var said := -1.0  ## When.
	var stance := {}  ## {a, at, r, eat}
	var seated := false
	var unseen := false  ## They hold the camera of a picture that is being drawn.
	var eats := ""
	var goal := Vector2i.ZERO  ## Where they say they are.
	var wants: Variant = null  ## A tile they have gone to where something still seems to stand. Word of it is on its way.
	var place := 0  ## The garden, the number of the room they are in, or Together.BEACH.
	var between := false  ## On the way up or down, and nowhere until they get there.
	var last := 0  ## The last place they had got to, as the player has heard it.
	var mine := 0  ## The place the player is in.
	var down: bool:  ## Somewhere else than the player, who can't see them.
		get: return between or place != mine
	var above: bool:  ## Up in the garden, with the player on the beach below. They go about there, small and far off.
		get: return not between and place == 0 and mine == Together.BEACH


var game: Node
var people := {}  ## ID to Guest.
var hands := {}  ## Who is led to who leads. "me" is the player.
var _ground: Node3D  ## Where the player is: a Home, which is a garden or a room, or a Shore.
var _layer := Control.new()
var _mine := Label.new()
var _mine_until := 0.0
var _mine_said := -1.0
var _time := 0.0
var _placed: Array[Rect2] = []  ## Where words already are, this frame.
var _placed_names := {}  ## Which name each of those is, by its number.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.hud.add_over(_layer)
	game.hud._root.move_child(_layer, 0)
	_mine = _bubble()


func _label(size: int) -> Label:
	var l := Label.new()
	game.hud._words(l, size)
	l.add_theme_constant_override("outline_size", 7)
	l.add_theme_color_override("font_outline_color", Color(Hud.NIGHT, 0.75))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.visible = false
	_layer.add_child(l)
	return l


## What somebody says, on paper with a tail that points at them, as everything is that is said.
func _bubble() -> Label:
	var l := _label(19)
	l.remove_theme_constant_override("outline_size")
	l.remove_theme_color_override("font_outline_color")
	l.remove_theme_constant_override("shadow_offset_x")
	l.remove_theme_constant_override("shadow_offset_y")
	l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	l.add_theme_color_override("font_color", Bubble.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var paper := Paper.box(Bubble.PAPER, 14, 2)
	paper.border_color = Bubble.RIM
	paper.content_margin_left = 13.0
	paper.content_margin_right = 13.0
	paper.content_margin_top = 6.0
	paper.content_margin_bottom = 7.0
	l.add_theme_stylebox_override("normal", paper)
	l.draw.connect(func() -> void:
		var tip: float = l.get_meta("tip", l.size.x * 0.5)
		var top := l.size.y - 2.0
		l.draw_colored_polygon(PackedVector2Array([Vector2(tip - 8.0, top), Vector2(tip + 8.0, top), Vector2(tip, top + TAIL)]), Bubble.PAPER)
		l.draw_polyline(PackedVector2Array([Vector2(tip - 8.0, top), Vector2(tip, top + TAIL), Vector2(tip + 8.0, top)]), Bubble.RIM, 2.0, true))
	return l


func _write_on(l: Label, words: String) -> void:
	var font := l.get_theme_font("font")
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	var most := minf(MOST_WIDE * maxf(1.0, minf(Paper.text, 1.3)), game.hud._root.get_viewport_rect().size.x - 60.0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide > most else TextServer.AUTOWRAP_OFF
	l.custom_minimum_size.x = most + 26.0 if wide > most else 0.0
	l.text = words
	l.size = Vector2.ZERO


## Seconds it takes to read them, with some to spare.
static func reads_for(words: String) -> float:
	return SPEAKS + maxf(0.0, words.length() - 30) * 0.08


# --- Coming and going ---------------------------------------------------------------------------------------------


## The ground the player is on: the garden, a room or a beach. Whoever was at another home is gone.
func settle(ground: Node3D) -> void:
	clear()
	_ground = ground


# --- The ground ---------------------------------------------------------------------------------------------------


## Where somebody is seen: where the player is, or in the garden above.
func _ground_of(g: Guest) -> Node3D:
	return game.here_home() if g.above else _ground


## As Walker.enter takes them: it looks at whose they are to know what kind of ground it is on.
func _tiles(ground := _ground) -> Array[Callable]:
	return [ground.at, ground.can_walk] if ground is Shore else [ground.tile_middle, game.open_at_home]


func middle(tile: Vector2i) -> Vector3:
	return _tiles()[0].call(tile)


func is_open(tile: Vector2i) -> bool:
	return _tiles()[1].call(tile)


func can_stand(tile: Vector2i, ground := _ground) -> bool:
	return ground.can_walk(tile) if ground is Shore else game.can_stand_at_home(tile)


## Whether the player could see somebody there: not from under a roof or a hill, nor through one.
func _shows(tile: Vector2i, ground: Node3D) -> bool:
	if ground is Shore:
		return (_part_of(tile) == Burrows.PLACE) == (_part_of(game.walker.tile) == Burrows.PLACE)
	return not House.is_up(tile) or ground.houses.shows(tile)


func _part_of(tile: Vector2i) -> String:
	return Shore.part_under(_ground.place, tile)


func clear() -> void:
	for id: String in people.keys():
		remove(id)
	_share()
	hands.clear()
	game.person.holding = null
	_mine_until = 0.0


## The player has gone through a door, or up or down the crab. Everybody comes along to the other side, but only those who are there are seen. Called
## while the place they come from still stands, or they would go with it.
func move_to(ground: Node3D) -> void:
	if ground != _ground and is_instance_valid(_ground) and _ground is Shore:
		_ground.share(false)
	_ground = ground
	for g: Guest in people.values():
		g.mine = game.together.my_place()
		_appear(g)
	for id: String in people:
		if people[id].between:
			let_go(id)


## Somebody has gone from one place to another.
func goes_to(id: String, place: int, between: bool, tile: Vector2i) -> void:
	if not people.has(id):
		return
	var g: Guest = people[id]
	g.place = place
	g.between = between
	g.goal = tile
	g.stance = {}
	_appear(g)


## Stands somebody where they have said they are, or out of sight if that is not here.
func _appear(g: Guest) -> void:
	g.seated = false
	g.wants = null
	var ground := _ground_of(g)
	if g.person.get_parent() != ground:
		g.person.reparent(ground, false)
	g.person.visible = not g.down or g.above
	g.walker.enter(g.goal if g.down or is_open(g.goal) else free_near(_way_in(g), g.id), _tiles(ground)[0], _tiles(ground)[1])


## Where to look for room for somebody who can't stand where they say they are.
func _way_in(g: Guest) -> Vector2i:
	if _ground is Shore:
		return g.goal if Shore.tile_height(_ground.place, g.goal) > 0.0 else _ground.spot("entry")
	if game.here_sim().terrace_of(g.goal) != "":
		return g.goal
	return Vector2i(5, 4) if g.mine == 0 else game.walker.tile


func add(id: String, card: Dictionary, tile := Vector2i(99, 99)) -> void:
	if people.has(id) or not is_instance_valid(_ground):
		return
	var g := Guest.new()
	g.id = id
	g.person = PersonModel.new()
	g.person.build(game.look)
	g.person.scale = Vector3.ONE * 0.95
	g.person.rig.lod_bias = EASY
	_ground.add_child(g.person)
	g.walker = Walker.new(g.person)
	g.walker.ropes = true
	g.goal = tile
	g.mine = game.together.my_place()
	_appear(g)
	g.name = _label(16)
	g.words = _bubble()
	people[id] = g
	dress(id, card)


func dress(id: String, card: Dictionary) -> void:
	if people.has(id):
		people[id].person.looks = HeadModels.tidy(card.get("looks"))
		people[id].person.dress(card.worn, card.rosy)


func remove(id: String) -> void:
	if not people.has(id):
		return
	let_go(id)
	var g: Guest = people[id]
	people.erase(id)
	if is_instance_valid(g.person):
		g.person.queue_free()
	g.name.queue_free()
	g.words.queue_free()


# --- What they do -------------------------------------------------------------------------------------------------


## Where somebody is, or is going.
func tile_of(id: String) -> Vector2i:
	if id != "me" and people[id].wants != null:
		return people[id].wants
	var w: Walker = game.walker if id == "me" else people[id].walker
	return w._path[-1] if not w._path.is_empty() else w.tile


## Everybody's tile but one person's.
func tiles(but := "me") -> Dictionary:
	var out := {}
	for id: String in people:
		if id != but and not people[id].down:
			out[tile_of(id)] = id
	if but != "me":
		out[tile_of("me")] = "me"
	return out


func free_near(tile: Vector2i, but := "me") -> Vector2i:
	var taken := tiles(but)
	for r in 7:
		var ring := []
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var t := tile + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and is_open(t) and not taken.has(t):
					ring.append(t)
		if not ring.is_empty():
			return ring.pick_random()
	return free_near(House.down(tile), but) if _ground is Home and House.is_up(tile) else tile  # The floor has gone.


func walk(id: String, tile: Vector2i) -> void:
	if not people.has(id):
		return
	var g: Guest = people[id]
	g.goal = tile
	g.stance = {}
	if g.place != g.mine and not g.above:  # Seen once one of us goes to the other.
		g.wants = null
		g.walker.tile = tile
		return
	if _ground is Shore and not g.above:  # The ground is the same for everybody, but for a way that has opened on one phone only.
		g.wants = null
		g.seated = false
		if can_stand(tile):
			g.walker.go([tile] as Array[Vector2i], false)
		else:
			g.walker.enter(tile, _tiles()[0], _tiles()[1])
		return
	g.wants = null if can_stand(tile, _ground_of(g)) else tile
	if g.wants != null:
		return
	g.seated = false
	g.walker.go([tile] as Array[Vector2i], false)


## Somebody rides in a basket or down a zipline: {by: [[which, back], ...], t: where they come off}. It came from another phone.
func ride(id: String, with: Dictionary) -> void:
	if not people.has(id) or _ground is not Home or people[id].place != people[id].mine:
		return
	var to: Variant = with.get("t")
	if not (to is Array and to.size() == 2 and to.all(Friends.is_number)):
		return
	var by: Variant = with.get("by")
	if not (by is Array and by.size() in range(1, 9)):
		return
	var legs := []
	for leg: Variant in by:
		if not (leg is Array and leg.size() == 2 and Friends.is_number(leg[0]) and leg[1] is bool) or (_ground as Home).ropes.way(int(leg[0])).is_empty():
			return
		legs.append([int(leg[0]), leg[1]])
	var tile := Vector2i(int(to[0]), int(to[1]))
	if not can_stand(tile):
		return
	var g: Guest = people[id]
	g.goal = tile
	g.stance = {}
	g.wants = null
	g.seated = false
	g.walker.be_carried(legs, tile)


## What stood in their way has gone from this phone, too.
func _catch_up(g: Guest) -> void:
	if g.wants == null or not can_stand(g.wants, _ground_of(g)):
		return
	if g.seated:
		g.walker.tile = g.wants
		g.wants = null
		return
	var does := g.stance
	walk(g.id, g.wants)
	g.stance = does


## `with` came from another phone: {a: what they are doing, at, r, eat}.
func stand(id: String, with: Dictionary) -> void:
	if not people.has(id):
		return
	var does: String = with.a if with.get("a") is String and with.a in DOES else ""
	var at: Variant = with.get("at")
	var where := Vector3.ZERO
	if at is Array and at.size() == 3 and at.all(func(n: Variant) -> bool: return (n is float or n is int) and is_finite(n)):
		where = Vector3(at[0], at[1], at[2]).clamp(Vector3(-12, 0, -20), Vector3(40, 20, 14)) if people[id].place != Together.BEACH else Vector3(at[0], at[1], at[2]).clamp(Vector3(-12, -2, -60), Vector3(28, 20, 14))
	elif does in SITS:
		does = ""
	var turn: Variant = with.get("r")
	people[id].stance = {"a": does, "at": where, "r": fposmod(turn, TAU) if (turn is float or turn is int) and is_finite(turn) else 0.0,
		"eat": with.eat if with.get("eat") is String and Kitchen.dishes().has(with.eat) else ""}


## Whether somebody else sits here, or as good as.
func sits_at(at: Vector3) -> bool:
	return people.values().any(func(g: Guest) -> bool: return not g.down and g.stance.get("a", "") in SITS and (g.stance.at as Vector3).distance_to(at) < 0.6)


func gesture(id: String, what: String) -> void:
	if people.has(id) and Friends.is_gesture(what):
		people[id].person.play(what)


func speak(id: String, words: String) -> void:
	if words == "":
		return
	if id == "me":
		_write_on(_mine, words)
		_mine_said = _time
		_mine_until = _time + reads_for(words)
	elif people.has(id):
		_write_on(people[id].words, words)
		people[id].said = _time
		people[id].until = _time + reads_for(words)


func is_speaking(id: String) -> bool:
	return _time < (_mine_until if id == "me" else people[id].until)


# --- Hands --------------------------------------------------------------------------------------------------------


## Whoever this person holds hands with, or "".
func partner(id: String) -> String:
	if hands.has(id):
		return hands[id]
	for led: String in hands:
		if hands[led] == id:
			return led
	return ""


func let_go(id: String) -> void:
	hands.erase(id)
	for led: String in hands.keys():
		if hands[led] == id:
			hands.erase(led)


func body(id: String) -> PersonModel:
	return game.person if id == "me" else people[id].person


func _join_hands() -> void:
	var want := {}
	for led: String in hands:
		if [led, hands[led]].any(func(id: String) -> bool: return id != "me" and people[id].down):  # On either side of a door.
			continue
		var a := body(led)
		var b := body(hands[led])
		if a.global_position.distance_to(b.global_position) < HAND:
			want[a] = _shoulder(b, a)
			want[b] = _shoulder(a, b)
	for each: PersonModel in [game.person] + people.values().map(func(g: Guest) -> PersonModel: return g.person):
		each.holding = want.get(each)


func _shoulder(of: PersonModel, towards: PersonModel) -> Vector3:
	var side := signf((of.global_transform.affine_inverse() * towards.global_position).x)
	return of.global_transform * Vector3(0.2 * (side if side != 0.0 else 1.0), 0.9, 0)


# --- Touch --------------------------------------------------------------------------------------------------------


## Who is under a point on the screen, or "".
func at(point: Vector2, within := 30.0) -> String:
	var best := ""
	for id: String in people:
		if people[id].down:
			continue
		for high: float in [0.45, 0.9, 1.35]:
			var gap: float = game.screen_gap(people[id].person.global_transform * Vector3(0, high, 0), point)
			if gap < within:
				within = gap
				best = id
	return best


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_time += dt
	for g: Guest in people.values():
		if not is_instance_valid(g.person):
			continue
		if g.place != g.mine and not g.above:
			g.person.visible = false
			continue
		_catch_up(g)
		_hold(g)
		g.walker.step(dt)
		g.person.visible = (not g.down or g.above) and not g.unseen and _shows(g.walker.tile, _ground_of(g))
	_share()
	_join_hands()
	_place_words()


func _share() -> void:
	if is_instance_valid(_ground) and _ground is Shore:
		_ground.share(people.values().any(func(g: Guest) -> bool: return not g.down))


func _hold(g: Guest) -> void:
	if g.walker.is_walking() or not g.walker._hop.is_empty():
		return
	var does: String = g.stance.get("a", "")
	if does not in SITS and g.walker.tile != g.goal and can_stand(g.goal, _ground_of(g)):
		g.seated = false
		g.walker.go([g.goal] as Array[Vector2i], false)
		return
	if does in SITS:
		g.walker.tile = g.goal  # Where they get off again, also if this phone never saw them walk there.
		if not g.seated:
			g.seated = true
			g.person.low_roof = _ground_of(g) is Home and game.here_home().roof_over(g.stance.at, game.here_sim())
			g.walker.take_seat(Transform3D(Basis(Vector3.UP, g.stance.r), g.stance.at), does)
	elif g.seated:
		g.seated = false
		g.walker.get_up()
	else:
		g.person.action = does
		if does != "":
			g.person.rotation.y = lerp_angle(g.person.rotation.y, g.stance.r, 0.2) if g.person.gesture == "" else g.person.rotation.y
		if does in ["hammer", "pat"] and g.person.strike <= 0.0:
			g.person.strike = 1.0
	var eats: String = g.stance.get("eat", "")
	if eats != g.eats:
		g.eats = eats
		g.person.sipping = false
		if eats != "" and Cooking.is_drink(eats):
			Cooking.hold_cup(game.look, g.person, eats)
		else:
			g.person.hold_bowl(game.look, FoodModels.bowl(eats) if eats != "" else null)
			g.person.eating = float(eats != "")


func _place_words() -> void:
	var hidden: bool = game.hud.is_open() and not game.together.chat.is_open() or game.hud.cloth.out > 0.5 or game.hud.framing or game.postcards.is_open()
	_placed.clear()
	_placed_names.clear()
	var nearest := people.values()
	nearest.sort_custom(func(a: Guest, b: Guest) -> bool: return _far(a) < _far(b))
	for g: Guest in nearest:
		var here := not hidden and not g.down and (_ground is Home or g.person.visible)
		g.name.text = game.together._start_name(game.together.called(g.id))
		if game.together.party and game.together.party.is_away(g.id):
			g.name.text += Friends.say("away_row")
		_put(g.name, g.person, 1.72, here, 0.0)
		g.name.self_modulate.a = float(not game.pastimes.is_on() or _is_in_view(g.person))  # With a line out, no names along the edge.
	# Over all the names, so that nobody's name stands on what somebody else says. The newest lies lowest, by the heads.
	var said := [[_mine_said, func() -> void: _put(_mine, game.person, 1.75, not hidden and _time < _mine_until, TAIL)]]
	for g: Guest in nearest:
		said.append([g.said, func() -> void: _put(g.words, g.person, 1.72, g.name.visible and _time < g.until, float(Paper.pt(17)) + TAIL)])
	said.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for one: Array in said:
		one[1].call()


func _is_in_view(who: PersonModel) -> bool:
	var at: Vector3 = who.global_position + Vector3(0, 0.9, 0)
	return not game.view.is_position_behind(at) and game.hud._root.get_viewport_rect().has_point(game.view.unproject_position(at))


## What was said last always shows.
func _newest() -> Label:
	var last := _mine_said
	var its := _mine
	for g: Guest in people.values():
		if g.said > last:
			last = g.said
			its = g.words
	return its


func _far(g: Guest) -> float:
	return game.view.global_position.distance_squared_to(g.person.global_position)


## Over somebody's head, always all on the screen, and above any words already there.
func _put(l: Label, over: PersonModel, high: float, on: bool, up: float) -> void:
	var where: Vector3 = over.global_transform * Vector3(0, high, 0)
	l.visible = on and not game.view.is_position_behind(where)
	if not l.visible:
		return
	l.reset_size()
	var screen: Vector2 = game.hud._root.get_viewport_rect().size
	var p: Vector2 = game.view.unproject_position(where) - Vector2(l.size.x * 0.5, l.size.y + up)
	p = p.clamp(Vector2(8, game.hud._safe.x + 8), (screen - l.size - Vector2(8, 120)).max(Vector2(8, 8)))
	var under := TAIL if l.has_theme_stylebox_override("normal") else 0.0
	for i in _placed.size():
		for other: Rect2 in _placed:
			if other.intersects(Rect2(p, l.size + Vector2(0, under))):
				p.y = other.position.y - l.size.y - under
	var top: float = game.hud._safe.x + 8
	if p.y < top:
		if _placed.any(func(other: Rect2) -> bool: return other.intersects(Rect2(Vector2(p.x, top), l.size))) and l != _newest():
			l.visible = false  # No room over what was said since, or over another name.
			return
		p.y = top
		_names_under(Rect2(p, l.size + Vector2(0, under)))
	l.position = p
	if l.has_theme_stylebox_override("normal"):  # The tail goes on pointing at them, also at the side of the screen.
		l.set_meta("tip", clampf(game.view.unproject_position(where).x - p.x, 20.0, l.size.x - 20.0))
		l.queue_redraw()
	else:
		_placed_names[_placed.size()] = l
	_placed.append(Rect2(p + Vector2(0, 4), l.size - Vector2(0, 8)))  # Letters don't fill the whole line.


## At the top of the screen a bubble has nowhere to go, so the names it would cover go down to where its tail ends, one under
## the other if they would meet there.
func _names_under(bubble: Rect2) -> void:
	var moved: Array[Rect2] = []
	for i: int in _placed_names:
		if _placed[i].intersects(bubble):
			_placed[i].position.y = bubble.end.y + 2.0
			for other in moved:
				if other.intersects(_placed[i]):
					_placed[i].position.y = other.end.y
			moved.append(_placed[i])
			_placed_names[i].position.y = _placed[i].position.y - 4.0
