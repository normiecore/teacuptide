class_name Trying
extends Node
## Seeing at home how something would look before anything is spent on it, or before there is enough for it. It stands there
## pale, goes where the garden is touched, and turns. Then it is made on that very spot, or put away again. Nothing about it
## is saved.

const REACH := 2.2  ## Tiles from a finger to the nearest place where it fits.

var game: Node
var id := ""  ## What is looked at, or "".
var tile := Vector2i.ZERO
var turn := 0
var skin: Variant = null  ## How a house is to look (core/coat.gd), if that was chosen.
var _job := {}  ## The same as something in the hand, for the rules on where it fits.
var _node: Node3D
var _finger := -1
var _pressed := ""  ## "close", "turn", "look", "make", "tray", or "ground" while it is moved.
var _from := Vector2.ZERO
var _out := 0.0
var _layer := Control.new()
var _bold: Font


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	_bold = Paper.font("Alegreya", 700)
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.visible = false
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.draw.connect(_draw)
	game.hud._root.add_child(_layer)
	game.hud._root.move_child(_layer, 1)


## Things that stand on the ground at home. Ground itself, edging and large builds show where they would go already.
func can(what: String) -> bool:
	return game.mode == game.Mode.HOME and not game.rooms.on() and not game.together.away.on() and game.content.objects.has(what) and not Sites.is_site(what) \
			and what != Land.SEED and game.content.layer_of(what) not in [Content.LAND, Content.RIM, Content.WALL]


func open(what: String) -> void:
	close()
	if not can(what):
		return
	id = what
	turn = 0
	skin = null
	_look_for_room()
	if _job.fits.is_empty():
		id = ""
		game.hud.say(game.hands._why_not(_job), 5.0)
		return
	game.arrange.clear()
	game.hands.unpress()
	game.hud.building = true
	_node = Node3D.new()
	game.home.add_child(_node)
	_dress()
	tile = _in_sight()
	_stand(true)
	game.sound.effect("page", 1.1, 0.7)
	game.hud.say(game.words.satchel.try, 5.0)


func _dress() -> void:
	for old: Node in _node.get_children():
		old.queue_free()
	var part: MeshInstance3D = game.look.put_mesh(ObjectModels.whole(id, FurnitureModels.dye_of(Layered.as_made(game.sim, id)) if skin == null else skin), _node)
	part.set_instance_shader_parameter("ghost", 1.0)


## A house is seen whole there, in the roof and the colours it would have.
func _look() -> void:
	_node.visible = false
	game.house_look.open_for(id, skin, _node.global_transform, func(chosen: Variant) -> void:
		if id != "":
			skin = chosen
			_dress())


## What it takes, with another roof if one was chosen.
func _cost() -> Dictionary:
	var out: Dictionary = Either.price(game.sim, id).merged(Layered.wants(game.content, id))
	return out if skin == null else Coat.with_roof(id, out, skin)


func _short() -> Dictionary:
	if skin == null:
		return game.satchel._short_of(id)
	var cost := _cost()
	var out := {}
	for m: String in cost:
		if int(cost[m]) > Carry.at_hand(game.sim, m):
			out[m] = int(cost[m]) - Carry.at_hand(game.sim, m)
	return out


func close() -> void:
	if id == "":
		return
	id = ""
	_finger = -1
	_pressed = ""
	_node.queue_free()
	game.hud.building = false


func step(dt: float) -> void:
	if id != "" and (not can(id) or (game.hud.is_open() or game.hud.framing) and not game.house_look.is_on() or game.hud.cloth.open or game.travel.busy or game.travel.seated or game.crabs.busy()):
		close()
	var away: bool = id == "" or game.house_look.is_on()
	if id != "":
		_node.visible = not away
	_out = lerpf(_out, float(not away), 1.0 - exp(-dt * 13.0))
	if absf(_out - float(not away)) < 0.004:
		_out = float(not away)
	_layer.visible = _out > 0.0
	if _layer.visible:
		game.hud.under = maxf(game.hud.under, _high() * _out)
		_layer.queue_redraw()
	if id != "":
		_node.position = _node.position.lerp(game.home.thing_middle(id, tile, turn, false), 1.0 - exp(-dt * 18.0))
		_node.rotation.y = lerp_angle(_node.rotation.y, -turn * PI * 0.5, 1.0 - exp(-dt * 14.0))


func _look_for_room() -> void:
	_job = {"id": id, "how": "made", "plant": false, "turn": turn, "uid": -1}
	_job.fits = game.hands._places_for(_job)


## The nearest place to the player that shows on the screen.
func _in_sight() -> Vector2i:
	var size: Vector2 = game.view.get_viewport().get_visible_rect().size
	var open := Rect2(Vector2(36, 120), size - Vector2(72, 160.0 + _high()))
	return _nearest(func(t: Vector2i) -> float:
		var middle: Vector3 = game.home.thing_middle(id, t, turn, false)
		var at: Vector3 = game.home.to_global(middle)
		return middle.distance_to(game.person.position) + (30.0 if game.view.is_position_behind(at) or not open.has_point(game.view.unproject_position(at)) else 0.0))


func _nearest(far: Callable) -> Vector2i:
	var best: Vector2i = _job.fits[0]
	var least := INF
	for t: Vector2i in _job.fits:
		var gap: float = far.call(t)
		if gap < least:
			least = gap
			best = t
	return best


func _stand(at_once := false) -> void:
	if at_once:
		_node.position = game.home.thing_middle(id, tile, turn, false)
		_node.rotation.y = -turn * PI * 0.5


# --- Touch ----------------------------------------------------------------------------------------------------------


func takes(event: InputEvent) -> bool:
	if (id == "" or game.house_look.is_on()) and _finger < 0:
		return false
	if event is InputEventScreenTouch and event.pressed:
		if _finger >= 0 or game.fingers_down() > 0:
			return _finger >= 0
		_from = event.position
		_pressed = _spot(event.position)
		if _pressed == "" and _ground(event.position) != null:
			_pressed = "ground"
			_finger = event.index
			_move_to(event.position)
			return true
		if _pressed == "":  # The view is turned from anywhere but the garden.
			return false
		_finger = event.index
		return true
	if event.index != _finger:
		return false
	if event is InputEventScreenDrag:
		if _pressed == "ground":
			_move_to(event.position)
		elif _pressed != "" and event.position.y - _from.y > Tray.PULLED and _from.y > _box().position.y:  # Pulled down out of the way.
			var by := _finger
			close()
			_finger = by  # Until it lets go.
		return true
	_finger = -1
	var on := _pressed
	_pressed = ""
	if id != "" and on == _spot(event.position):
		match on:
			"close":
				game.sound.effect("page", 0.9, 0.6)
				close()
			"turn": _turn()
			"look": _look()
			"make": _make()
	return true


func lose_finger() -> void:
	_finger = -1
	_pressed = ""


func _ground(at: Vector2) -> Variant:
	return game.home.tile_under(game.view.project_ray_origin(at), game.view.project_ray_normal(at))


func _move_to(at: Vector2) -> void:
	var under: Variant = _ground(at)
	if under == null:
		return
	var middle: Vector3 = game.home.tile_middle(under)
	var to := _nearest(func(t: Vector2i) -> float: return game.home.thing_middle(id, t, turn, false).distance_to(middle))
	if to == tile or game.home.thing_middle(id, to, turn, false).distance_to(middle) > REACH:
		return
	tile = to
	game.sound.effect("tap", 1.1, 0.4)
	game.buzz(0.15)


func _turn() -> void:
	var was: Vector3 = game.home.thing_middle(id, tile, turn, false)
	turn = (turn + 1) % 4
	_look_for_room()
	if _job.fits.is_empty():
		turn = (turn + 3) % 4
		_look_for_room()
		game.sound.effect("tap", 0.7, 0.7)
		return
	tile = _nearest(func(t: Vector2i) -> float: return game.home.thing_middle(id, t, turn, false).distance_to(was))
	game.sound.effect("tap", 1.2, 0.6)
	game.buzz(0.2)


func _make() -> void:
	var short: Dictionary = _short()
	if not short.is_empty():
		game.sound.effect("tap", 0.7, 0.7)
		var kind: String = short.keys()[0]
		game.hud.say("That still needs %s. %s" % [Satchel.list(short), game.satchel.where_from(kind)] + game.satchel.or_else(id), 7.0)
		return
	var what := id
	var where := tile
	var way := turn
	var looks: Variant = skin
	close()
	if looks != null:
		Coat.pay_roof(game.sim, what, looks)
	if not game.hands.take_out("made", what, {"turn": way, "skin": looks}):
		if looks != null:
			Coat.pay_roof(game.sim, what, looks, true)
	else:
		Handy.used(game.sim, "made", what)
		game.hands.carrying.tile = where if where in game.hands.carrying.fits else null
		game.hands.let_go()


# --- The tray -------------------------------------------------------------------------------------------------------


func _row() -> float:
	return maxf(46.0, Paper.pt(19) + 22.0)


func _high() -> float:
	return Tray.LIP + Paper.pt(18) + 16.0 + _row() + maxf(12.0, game.hud._safe.y)


func _box() -> Rect2:
	var size := _layer.get_viewport_rect().size
	return Rect2(0, size.y - _high() * _out, size.x, _high() + 20.0)


func _closer() -> Vector2:
	return Tray.closer_at(_box().size.x, _box().position.y)


func _turn_box() -> Rect2:
	var b := _box()
	return Rect2(Tray.PAD, b.position.y + Tray.LIP + Paper.pt(18) + 14.0, (b.size.x - Tray.PAD * 2.0 - 8.0) * (0.24 if Coat.has(id) else 0.36), _row())


func _look_box() -> Rect2:
	var side := _turn_box()
	return Rect2(side.end.x + 8.0, side.position.y, side.size.x * 1.15, side.size.y) if Coat.has(id) else Rect2()


func _make_box() -> Rect2:
	var side := _look_box() if Coat.has(id) else _turn_box()
	return Rect2(side.end.x + 8.0, side.position.y, _box().size.x - Tray.PAD - side.end.x - 8.0, side.size.y)


func _spot(at: Vector2) -> String:
	if _closer().distance_to(at) < Tray.CLOSER + 6.0:
		return "close"
	if _turn_box().has_point(at):
		return "turn"
	if _look_box().has_point(at):
		return "look"
	if _make_box().has_point(at):
		return "make"
	return "tray" if _box().has_point(at) else ""


func _draw() -> void:
	var b := _box()
	Tray.lay(_layer, b)
	Glyphs.closer(_layer, _closer(), "down", _pressed == "close")
	if id == "":
		return
	var about: Dictionary = game.content.objects[id]
	var line := b.position.y + Tray.LIP + Paper.pt(18)
	_layer.draw_string(_bold, Vector2(Tray.PAD + 2.0, line), about.name, HORIZONTAL_ALIGNMENT_LEFT, b.size.x * 0.58, _fit(about.name, 18, b.size.x * 0.58), Cloth.CREAM)
	Tray.cost(_layer, _bold, Vector2(b.size.x * 0.80, line - Paper.pt(6)), b.size.x * 0.32, _cost(), game.hud.thumbs, game.sim.state.bag.materials.merged(Layered.have(game.sim, id)))
	var says: Dictionary = game.words.satchel
	var short: Dictionary = _short()
	if Coat.has(id):
		_button(_look_box(), Arrange.SAYS.coat, "look", false, Cloth.CREAM)
	_button(_turn_box(), says.turn, "turn", false, Cloth.CREAM)
	_button(_make_box(), says.make if short.is_empty() else says.needs % Satchel.list(short), "make", short.is_empty(), Cloth.CREAM if short.is_empty() else Tray.LACKS)


func _button(box: Rect2, words: String, what: String, lit: bool, color: Color) -> void:
	Tray.well(_layer, box, lit, _pressed == what)
	var points := _fit(words, 19, box.size.x - 16.0)
	_layer.draw_string(_bold, Vector2(box.position.x, box.get_center().y + points * 0.33), words, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)


func _fit(words: String, wanted: float, room: float) -> int:
	var points := Paper.pt(wanted)
	while points > 11 and _bold.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room:
		points -= 1
	return points
