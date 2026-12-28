class_name ShelfView
extends Node
## A shelf, a cabinet or a table seen from close by, with a ring in each free place and what could go there on the tray.
## A touch on something in the tray puts it in the brighter ring, a touch on another ring makes that the next, and a touch
## on something that stands there takes it back. A touch anywhere else, or a pull on the tray, ends it.
## The view comes from CloseUp, so it melts in, holds still and goes back to just how the player had it.

const RING := 19.0  ## Points.
const REACH := 34.0  ## Points from a place that a touch is still for it.
const FAR_REACH := 30.0  ## The same in the garden, where things are small.
const HOLD_REACH := 13.0  ## The same for a finger that rests on a table: right on what lies there, or the table comes up.
const FRAMES := {  # How far down it looks, how much of the world is seen from top to bottom, and how large the thing is.
	"keepsake_shelf": [0.26, 3.1, Vector3(1.0, 1.2, 0.4)], "cabinet": [0.24, 4.8, Vector3(1.9, 1.35, 0.4)], "table": [0.72, 2.6, Vector3(0.9, 0.6, 0.8)], "long_table": [0.72, 3.9, Vector3(1.9, 0.6, 0.8)],
	"narrow_cabinet": [0.24, 3.8, Vector3(1.0, 1.35, 0.4)], "one_wall_shelf": [0.12, 2.6, Vector3(1.0, 2.5, 0.4)], "three_wall_shelf": [0.12, 3.6, Vector3(1.0, 2.5, 0.4)],
	"low_shelf": [0.26, 4.4, Vector3(1.9, 0.75, 0.4)], "tall_shelf": [0.22, 4.1, Vector3(1.0, 1.66, 0.4)], "wide_shelf": [0.24, 4.8, Vector3(1.9, 1.2, 0.4)],
	"captains_chest": [1.12, 4.3, Vector3(1.8, 0.7, 0.7)],
	"low_table": [0.72, 2.4, Vector3(0.9, 0.4, 0.8)], "hung_keepsake_shelf": [0.12, 3.1, Vector3(1.0, 2.5, 0.4)]}
const TO_FIND := ["k_sea_glass", "k_paper_boat", "k_spoon", "k_kite_bow", "k_button", "k_key", "k_glass_float", "k_old_mitten", "k_blue_feather", "k_ice_bell"]  ## What a free place may show the shape of. Never what lies in a hidden spot.
const LOW := 0.36  ## How far down the screen its middle is, to leave room for the tray.

var game: Node
var _uid := -1
var _place := -1  ## Where the next goes, if the player has said.
var _anchor: Node3D  ## Stands where the thing does, because that is made afresh whenever something is put there.
var _layer := Control.new()
static var _shade: StandardMaterial3D
var _shades := {}  ## Place: [find, node], the shapes of what is still to be found.
var _shown := 0.0
var _time := 0.0


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.draw.connect(_draw)
	_layer.visible = false
	game.hud._root.add_child(_layer)
	game.hud._root.move_child(_layer, 1)


func is_on() -> bool:
	return _uid >= 0


func thing() -> Dictionary:
	return game.sim.by_uid(_uid) if is_on() else {}


func open(on: Dictionary) -> void:
	game.satchel.open("shelf")
	if not game.hud.cloth.open:  # Something else came first.
		return
	_uid = int(on.uid)
	_place = -1
	game.satchel.fill()
	var node: Node3D = game.home.things[_uid]
	if is_instance_valid(_anchor):
		_anchor.queue_free()
	_anchor = Node3D.new()
	node.get_parent().add_child(_anchor)
	_anchor.global_transform = node.global_transform.orthonormalized()
	var frame: Array = FRAMES[on.id]
	var front := _anchor.global_basis.z
	game.close.look_at_thing(_anchor, frame[2], {"front": atan2(front.x, front.z) if on.id not in Shelf.TABLES else INF, "pitch": frame[0], "high": frame[1], "low": LOW, "keeps": [_uid], "first": true}, _stays)
	_say_what()


func _stays() -> bool:
	return is_on()


func _say_what() -> void:
	var on := thing()
	var any := Shelf.places(on).size() > _free().size()
	if _choices().is_empty():
		game.hud.say(game.words.home.take_back if any else game.words.home.nothing_to_put, 5.0)
	elif _free().is_empty():
		game.hud.say(game.words.home.shelf_full, 4.0)
	else:
		game.hud.say(game.words.home.shelf_both if any else game.words.home.shelf_pick, 5.0)


func _free() -> Array:
	var on := thing()
	return range(Shelf.places(on).size()).filter(func(i: int) -> bool: return Shelf.at(on, i).is_empty())


## Everything in the satchel that has a place here now: [kind, id]. A dish or a flower only while its own place is free.
func _choices() -> Array:
	var on := thing()
	var sim: Sim = game.sim
	var out: Array = (sim.state.bag.keepsakes + Plates.at_tray(sim)).map(func(id: String) -> Array: return ["keepsake", id])
	if on.get("id") in Shelf.POTS_ON:
		out.append_array(Shelf.pots_in_satchel(sim).map(func(pot: Array) -> Array: return ["stored", pot[0], pot[1]]))
	if Shelf.takes(on, 0, "dish"):
		for id: String in sim.state.kitchen.dishes:
			out.append(["dish", id])
		for id: String in sim.state.bag.gifts:
			if int(sim.state.bag.gifts[id]) > 0:
				out.append(["gift", id])
	return out


func fill(cloth: Cloth) -> void:
	for each: Array in _choices():
		match each[0]:
			"dish": game.satchel.add_dish(each[1])
			"keepsake": game.furniture.sets.dining.add_find(cloth, each[1])
			"gift": game.satchel.add_gift(each[1])
			"stored": game.satchel.add_pot(each[1], each[2])
	cloth.piles = []
	cloth.note = game.words.home.nothing_more


func act(choice: Dictionary) -> void:
	var on := thing()
	var place := _next(choice.kind)
	if place >= 0:
		game.furniture.sets.dining.off_the_tray(choice.id)
	if place < 0 or not Shelf.set_at(game.sim, on, place, choice.kind, choice.get("key", choice.id)):
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(game.words.home.shelf_full, 4.0)
		return
	_place = -1
	game.home.refresh()
	game.hands.thud(on.id, 0.6)
	game.satchel.fill()
	game.hud.hush()


## Where one of this kind goes next.
func _next(kind: String) -> int:
	return _place if Shelf.takes(thing(), _place, kind) else Shelf.first_free(thing(), kind)


## A touch over the tray. Returns whether it was for the shelf, or else all of this ends.
func tap(at: Vector2) -> bool:
	var on := thing()
	if on.is_empty() or game.view.is_leaving():
		return is_on()
	var place := place_at(on, at, REACH)
	if place < 0:
		return game.hands.thing_at(at).get("uid", -1) == on.uid  # Beside the places, but still on the shelf.
	if Shelf.at(on, place).is_empty():
		_place = place
		if _shades.has(place):
			game.hud.say(game.words.home.still_to_find, 4.0)
		game.sound.effect("tap", 1.2, 0.6)
		return true
	take(on, place)
	_place = place
	game.satchel.fill()
	return true


## Off its place and into the satchel, with a word about it.
func take(on: Dictionary, place: int) -> void:
	var from := _spot(on, place)
	var was := Shelf.take_at(game.sim, on, place)
	if was.is_empty():
		return
	game.home.refresh()
	game.sound.play("pick")
	var node := Node3D.new()
	game.add_child(node)
	game.look.put_mesh(FoodModels.bowl(was.id) if was.kind == "dish" else FoodModels.keepsake(was.id) if was.kind == "keepsake" else PotteryModels.of(was.thing) if was.kind == "stored" else PlantModels.gift(was.id), node)
	node.global_position = from
	game.into_satchel(node, node.queue_free)
	if was.kind == "keepsake":
		game.hud.say(SeaFinds.about_keepsake(game.sim, game.words, was.id), 4.0)


func _spot(on: Dictionary, place: int) -> Vector3:
	return game.home.things[int(on.uid)].global_transform * (Shelf.places(on)[place] as Vector3)


## The place nearest a point on the screen, or -1. With `full`, only one that has something in it.
func place_at(on: Dictionary, at: Vector2, reach := FAR_REACH, full := false) -> int:
	if on.is_empty() or not game.home.things.has(int(on.uid)):
		return -1
	var best := -1
	var near := reach
	for i in Shelf.places(on).size():
		if full and Shelf.at(on, i).is_empty():
			continue
		var gap: float = game.screen_gap(_spot(on, i) + Vector3(0, 0.12, 0), at)
		if gap < near:
			near = gap
			best = i
	return best


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_time += dt
	if is_on() and (not game.hud.cloth.open or game.satchel.mode != "shelf" or thing().is_empty() or not game.home.things.has(_uid)):
		_end()
	var there: bool = is_on() and not game.view.is_leaving() and game.view.held < 0.5
	if there:
		_show_shades()
	_shown = move_toward(_shown, float(there), dt * 4.0)
	_layer.visible = _shown > 0.0 and is_on()
	if _layer.visible:
		_layer.queue_redraw()


## In each free place the faint shape of something they haven't found: always the same one in the same place, until it is.
func _show_shades() -> void:
	var on := thing()
	var want := {}
	if on.id in Shelf.POTS_ON and FRAMES[on.id][0] < 0.5 and not game.together.away.on():
		var next := _next("keepsake")
		for place: int in _free():
			if place != next and place < TO_FIND.size() and not Berg.has_keepsake(game.sim, TO_FIND[place]):
				want[place] = TO_FIND[place]
	for place: int in _shades.keys():
		if want.get(place) != _shades[place][0] or not is_instance_valid(_shades[place][1]):
			if is_instance_valid(_shades[place][1]):
				_shades[place][1].queue_free()
			_shades.erase(place)
	for place: int in want:
		if _shades.has(place):
			continue
		if _shade == null:
			_shade = StandardMaterial3D.new()
			_shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			_shade.albedo_color = Color(0.05, 0.13, 0.12, 0.62)
		var node := MeshInstance3D.new()
		node.mesh = FoodModels.keepsake(want[place])
		node.material_override = _shade
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_anchor.add_child(node)
		node.transform = Shelf.stand(on, Shelf.places(on)[place], node.mesh.get_aabb())
		_shades[place] = [want[place], node]


func _drop_shades() -> void:
	for place: int in _shades:
		if is_instance_valid(_shades[place][1]):
			_shades[place][1].queue_free()
	_shades = {}


## At once, for when they go somewhere else.
func finish() -> void:
	if is_on():
		_end()
		game.close.finish()


func _end() -> void:
	if not thing().is_empty():
		game.hands.keep_warm(_uid)  # What else can be done with it lies beside it, such as another size.
	_uid = -1
	_drop_shades()
	if game.satchel.mode == "shelf":
		game.hud.cloth.open = false
	if is_instance_valid(_anchor):  # The view leaves from it, and then it is no longer needed.
		_anchor.create_tween().tween_callback(_anchor.queue_free).set_delay(1.0)
	_anchor = null


func _draw() -> void:
	var on := thing()
	if on.is_empty() or not game.home.things.has(_uid):
		return
	var kind := "keepsake" if on.id not in Shelf.TABLES or not game.sim.state.bag.keepsakes.is_empty() or not Plates.at_tray(game.sim).is_empty() else "stored" if not Shelf.pots_in_satchel(game.sim).is_empty() and Shelf.first_free(on, "stored") >= 0 else "dish"
	var next := _next(kind)
	for place: int in _free():
		var at := _spot(on, place) + Vector3(0, 0.10, 0)
		if game.view.is_position_behind(at):
			continue
		_ring(game.view.unproject_position(at), place == next, _shades.has(place))


## A free place: a thin cream ring. The next to be filled is full of glaze and has a plus, so that it differs in more than colour.
func _ring(at: Vector2, next: bool, shape := false) -> void:
	var r := RING * (1.0 + 0.35 * maxf(0.0, Paper.text - 1.0)) * (1.0 + (0.04 * sin(_time * 2.6) if next and not game.view.still else 0.0))
	if shape and not next:  # The shape says as much, and can be seen better by itself.
		return
	_layer.draw_circle(at + Vector2(0, 1.5), r, Color(0.02, 0.06, 0.10, 0.22 * _shown), true, -1.0, true)
	_layer.draw_circle(at, r, Color(Tray.LIT, (0.92 if next else 0.30) * _shown), true, -1.0, true)
	_layer.draw_arc(at, r, 0.0, TAU, 40, Color(Tray.RIM, (1.0 if next else 0.75) * _shown), 2.6 if next else 1.8, true)
	if next:
		for way: Vector2 in [Vector2(r * 0.42, 0), Vector2(0, r * 0.42)]:
			_layer.draw_line(at - way, at + way, Color(Tray.RIM, _shown), 3.0, true)
