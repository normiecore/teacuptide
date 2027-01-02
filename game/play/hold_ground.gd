class_name HoldGround
extends Node
## Holding bare ground at home for half a second: the square under the finger fills with light, and Plant, Place, Make and
## Ground lie beside it, only those that fit there. What is chosen goes on that square, with no second step. The finger may
## let go, or slide onto a button and let go there.
## It is a shortcut and never the only way, because nobody can see that ground can be held. Nipper mentions it once.
## Only bare ground: a thing that is touched itself still lifts sooner than this (Hands.HOLD), and so do boards laid by hand.
## Grass sown on them is ground like any other, with one button more, to put that square away again.
## Ashore a touch on an empty bed asks for a seed already, so there is nothing to hold there.
## The trays "place" and "ground" are laid out here as well, and `keep_in_sight` is for anybody whose tray is about somewhere.

const LONG := 0.5  ## Seconds. Longer than a tap may last (main.TAP_TIME), so that a slow tap still walks.
const SHOWS := 0.14  ## And when the light begins, so that no tap flickers.
const CLEAR := 16.0  ## Points round the finger in which nothing may stand. Further off is ground, as for a tap (CrabPlay.LEAST).
const NEAR := 26.0  ## A thing lifts from this far off its middle (Hands.thing_at), unless the finger is nearer the middle of a bare square.
const PLACE := "place"
const GROUND := "ground"
const LIGHT := Color("fff0c4")

var game: Node
var aim: Variant = null  ## The square that a tray is about. What is made, planted or put out goes there (Arrange.put_near).
var _press := {}  ## {tile, for}: a finger rests there. {says, for}: on somebody who looks in at home.
var _finger := -1  ## The one that brought the buttons up and hasn't let go.
var _lit: Variant = null  ## The square that has light on it,
var _light := 0.0  ## how much of it there is,
var _full := 0.0  ## and how far it is filled.
var _glow: Node3D
var _rim: MeshInstance3D
var _fill: MeshInstance3D
var _opens := false  ## A tray is being laid out for it just now.
var _sight := Callable()  ## What has to stay in view over the tray that is open: gives its place in the world, or INF.


func _init(main: Node) -> void:
	game = main


# --- The finger ---------------------------------------------------------------------------------------------------


## A finger has landed. True if it is on bare ground, and then nothing near it is lifted.
func press(at: Vector2) -> bool:
	_press = {}
	if lies_open() and game.arrange.ready() and not game.rooms.on():
		var says: Callable = game.wildlife.held_at(at)
		if says.is_valid():
			_press = {"says": says, "for": 0.0}
			return true
	var tile: Variant = bare_at(at)
	if tile == null or offers(tile).is_empty():
		return false
	_press = {"tile": tile, "for": 0.0}
	return true


## A finger has landed on a beach. Held on an animal, it brings its words, as at home.
func press_ashore(at: Vector2) -> bool:
	_press = {}
	var says: Callable = game.wildlife.held_ashore(at) if lies_open() else Callable()
	if says.is_valid():
		_press = {"says": says, "for": 0.0}
	return says.is_valid()


## The same while the seeds are out for the next one: held, a bare square gets that one, with the tray still open.
func press_next(at: Vector2, kind: String, id: String) -> void:
	_press = {}
	var tile: Variant = _bed_at(at)
	if tile == null:
		tile = bare_at(at, true)
	if tile != null and game.sim.can_plant(tile, -1, id):
		_press = {"tile": tile, "for": 0.0, "next": {"kind": kind, "id": id}}


func unpress() -> void:
	_press = {}


## The bare square that is touched, or null.
func bare_at(at: Vector2, over_tray := false) -> Variant:
	if game.mode != game.Mode.HOME or not game.arrange.ready() or game.travel.seated or game.crabs.busy() or not over_tray and not lies_open():
		return null
	var thing: Dictionary = game.hands.thing_at(at)
	var gap: float = INF if thing.is_empty() else game.hands.gap_to_thing
	if game.hands.is_on_it() or gap < CLEAR:
		return null
	var origin: Vector3 = game.view.project_ray_origin(at)
	var ray: Vector3 = game.view.project_ray_normal(at)
	var tile: Variant = game.home.tile_under(origin, ray)
	if tile == null or not game.inside.reaches(tile) or not is_bare(tile) or game.arrange.is_waiting() or _somebody_at(at):
		return null
	if gap < NEAR and gap < game.screen_gap(game.home.to_global(game.home.tile_middle(tile)), at):  # Just over a thing, and the square behind it is hardly meant.
		return null
	var inv: Transform3D = game.home.global_transform.affine_inverse()
	return null if game.home.houses.hit(inv * origin, (inv.basis * ray).normalized()).size() > 1 else tile


## The square of a garden bed that is touched, or null. Two plants have room on it, so one may grow there already.
func _bed_at(at: Vector2) -> Variant:
	var tile: Variant = game.home.tile_under(game.view.project_ray_origin(at), game.view.project_ray_normal(at)) if game.mode == game.Mode.HOME else null
	return tile if tile != null and GardenBed.is_one(game.content, game.sim.item_at(tile).get("id", "")) else null


## Whether nothing else is going on that a hold would get in the way of.
func lies_open() -> bool:
	return not game.hands.busy() and not game.hud.is_open() and not game.hud.cloth.open and not game.hud.building and not game.hud.framing and not game.travel.busy and not game.together.away.on()


## Nothing stands, grows or lies there. Ground that was drawn with Build is ground.
func is_bare(tile: Vector2i) -> bool:
	var sim: Sim = game.sim
	if sim.terrace_of(tile) == "" or not sim.item_at(tile).is_empty() or not sim.item_at(tile, true).is_empty() or not sim.plant_at(tile).is_empty():
		return false
	var laid := Land.at(sim, tile)
	return (laid.is_empty() or Groundwork.is_drawn(laid) or laid.id == Land.LAWN) and not House.is_stair(sim, tile) and not game.together.is_building_on(tile) and (game.rooms.on() or not game.sea_lumps.lies_on(tile))


## Whether a finger is on somebody and not on the ground they stand on.
func _somebody_at(at: Vector2) -> bool:
	if not game.rooms.on():
		if game.crabs.is_on_one(at) or game.residents.is_touched(at, CLEAR):
			return true
		if game.home.animals.values().any(func(one: Node3D) -> bool: return one.visible and game.screen_gap(game.home.animal_middle(game.home.animals.find_key(one)), at) < CLEAR):
			return true
		if game.home.bartle and game.screen_gap(game.home.bartle.global_position + Vector3(0, 0.7, 0), at) < 24.0:
			return true
	if game.screen_gap(game.person.global_position + Vector3(0, 0.9, 0), at) < 24.0:
		return true
	if game.nipper.body.is_visible_in_tree() and game.screen_gap(game.nipper.head(), at) < CLEAR:
		return true
	var kin: KinPlay = game.housemates if game.rooms.on() else game.kin
	return is_instance_valid(kin.out) and kin.out.visible and kin.out.nearest(kin._gap.bind(at), CLEAR) != null


## Whether a touch belongs to the finger that brought the buttons up. It may slide onto one of them, and never turns the view.
func takes(event: InputEvent) -> bool:
	if _finger < 0:
		return false
	if event is InputEventScreenTouch and event.pressed:  # A second one. Both turn the view from here on.
		_finger = -1
		return false
	if event.index != _finger:
		return false
	game.arrange.hover(event.position if event is InputEventScreenDrag else Vector2.INF)
	if event is InputEventScreenTouch:
		_finger = -1
		game._touches.erase(event.index)
		game.arrange.press_at(event.position)
	return true


## Whether the finger that brought the buttons up is still there.
func is_down() -> bool:
	return _finger >= 0


func lose_finger() -> void:
	_finger = -1
	_press = {}


func step(dt: float) -> void:
	if not _press.is_empty():
		if _press.has("next"):
			_step_next(dt)
		elif game.fingers_down() != 1 or not lies_open():
			_press = {}
		else:
			_press.for += minf(dt, 0.1)  # One slow frame is no hold.
			if _press.for >= LONG and _press.has("says"):
				var says: Callable = _press.says
				_press = {}
				game.forget_tap()
				game.buzz(0.4)
				says.call()
			elif _press.for >= LONG:
				open(_press.tile, game._touches.keys()[0])
	if aim != null and not game.hud.cloth.open and not game.hands.busy():
		aim = null
	_step_light(dt)
	_step_sight(dt)


func _step_next(dt: float) -> void:
	if not game.hud.cloth.open or game.hands.busy():
		_press = {}
		return
	_press.for += minf(dt, 0.1)
	if _press.for < LONG:
		return
	var press := _press
	_press = {}
	game.satchel.spend_finger()
	game.buzz(0.4)
	if game.sim.can_plant(press.tile, -1, press.next.id):
		_from_above(press.tile)
		if game.hands.take_out(press.next.kind, press.next.id):
			_let_go_on([press.tile, 0])


## The buttons for one square.
func open(tile: Vector2i, finger := -1) -> void:
	_press = {}
	_finger = finger
	game.forget_tap()
	game.sim.mark_seen("held_ground")
	game.moods.let_go()
	game.hud.note.held = ""
	game.sound.effect("tap", 1.2, 0.6)
	game.buzz(0.4)
	game.hud.hush()
	game.arrange.lay_beside({"key": "ground:%s" % tile, "offers": offers(tile), "rect": _rect_of.bind(tile), "tile": tile})


## What can be done there, as Arrange.lay_beside wants it.
func offers(tile: Vector2i) -> Array:
	var out := []
	var seed := _seed_for(tile)
	if not seed.is_empty():
		out.append(["plant", _plant.bind(tile, seed), {"picture": _picture_of(seed)}])
	if not _to_place(tile).is_empty():
		out.append(["put", _open_tray.bind(PLACE, tile)])
	if game.sim.seen("made"):
		out.append(["craft", _open_tray.bind("making", tile)])
	if _can_draw(tile):
		out.append(["ground", _open_tray.bind(GROUND, tile)])
	var laid := Land.at(game.sim, tile)
	if laid.get("id") == Land.LAWN and not Groundwork.is_drawn(laid) and Land.can_lift(game.sim, laid):
		out.append(["stow", func() -> void: game.arrange.put_away([laid])])
	return out


# --- Plant --------------------------------------------------------------------------------------------------------


## What was planted last, of what is in the satchel and grows here, as {kind, id}. {"kind": ""} if none of that was ever
## planted, and {} for nothing.
func _seed_for(tile: Vector2i) -> Dictionary:
	var sim: Sim = game.sim
	var there := {}
	for plant: Dictionary in sim.state.bag.get("potted", []):
		there[plant.id] = "potted"
	for id: String in sim.state.bag.seeds:
		if int(sim.state.bag.seeds[id]) > 0:
			there[id] = "seed"
	for id: String in there.keys():
		if not sim.can_plant(tile, -1, id):
			there.erase(id)
	if there.is_empty():
		return {}
	var grown: Array = sim.state.home.plants
	for i in range(grown.size() - 1, -1, -1):  # The newest is last.
		if there.has(grown[i].id):
			return {"kind": there[grown[i].id], "id": grown[i].id}
	return {"kind": ""}


func _picture_of(seed: Dictionary) -> Texture2D:
	return null if seed.kind == "" else game.satchel.face_of(seed.kind, seed.id)[0]


func _plant(tile: Vector2i, seed: Dictionary) -> void:
	if seed.kind == "" or not game.sim.can_plant(tile, -1, seed.id):  # Nothing planted yet, so there is nothing to go by.
		_open_tray("", tile)
		return
	game.satchel.used(seed)
	game.satchel.mode = ""
	game.satchel.into = -1
	_from_above(tile)
	if game.hands.take_out(seed.kind, seed.id):
		_let_go_on([tile, 0])


# --- Place --------------------------------------------------------------------------------------------------------


## Where one of these would stand to cover a square: [its tile, how it is turned], or [] if it can't.
func place_for(id: String, tile: Vector2i, first := 0) -> Array:
	var sim: Sim = game.sim
	if sim.content.layer_of(id) in [Content.LAND, Content.RIM, Content.WALL, Content.SURFACE, Content.HOUSE]:
		return []
	for i in 2:
		var turn := (first + i) % 4
		var best := []
		var least := INF
		var size: Vector2i = sim.content.size_of(id, turn)
		for x in size.x:
			for y in size.y:
				var at := tile - Vector2i(x, y)
				var off := (Vector2(x, y) - Vector2(size - Vector2i.ONE) * 0.5).length()
				if off < least and sim.can_place(id, at, turn) and not game.together.is_building_on_any(sim.cells(id, at, turn)) and not House.is_across(sim, sim.cells(id, at, turn)):
					least = off
					best = [at, turn]
		if not best.is_empty():
			return best
	return []


## One of each thing in the satchel that would stand there, by how it looks.
func _to_place(tile: Vector2i) -> Dictionary:
	var out := {}
	var fits := {}
	for item: Dictionary in game.sim.state.bag.stored_items:
		if not game.content.objects.has(item.id):
			continue
		if not fits.has(item.id):
			fits[item.id] = not place_for(item.id, tile).is_empty()
		if fits[item.id]:
			out.get_or_add(Sim.look_key(item), []).append(item)
	return out


## What comes out of the satchel falls from over the square, wherever the finger is.
func _from_above(tile: Vector2i) -> void:
	game.hands.finger = game.view.unproject_position(game.home.to_global(game.home.tile_middle(tile))) + Vector2(0, Hands.ABOVE * 0.4)


## Puts what is in the hand down there.
func _let_go_on(where: Array) -> void:
	var job: Dictionary = game.hands.carrying
	job.tile = where[0]
	job.turn = where[1]
	job.set_down = true  # Not onto a shelf that happens to lie under the finger.
	game.hands.let_go()


## Whatever Arrange.put_near has in the hand goes on the square a tray was about, or as near as it fits. False without one.
func take_there() -> bool:
	var job: Dictionary = game.hands.carrying
	if aim == null or job.is_empty() or job.has("rims") or job.get("on_wall", false):
		return false
	var where: Array = [aim, 0] if job.plant and game.sim.can_plant(aim, -1, job.id) else [] if job.plant else place_for(job.id, aim, int(job.turn))
	if where.is_empty():
		return false
	aim = null
	_let_go_on(where)
	return true


## Any tray that is laid out is about nowhere in particular, unless it was asked for here.
func forget() -> void:
	if not _opens:
		aim = null


# --- The trays ----------------------------------------------------------------------------------------------------


func _open_tray(mode: String, tile: Vector2i) -> void:
	_opens = true
	aim = tile
	if mode == "":
		game.satchel.open_to_plant()
	else:
		game.satchel.open(mode)
	_opens = false
	if not game.hud.cloth.open:
		aim = null
	else:
		keep_in_sight(func() -> Vector3: return game.home.to_global(game.home.tile_middle(tile)) if aim == tile else Vector3.INF)


func fill(mode: String, cloth: Cloth) -> void:
	if aim == null:
		return
	if mode == PLACE:
		cloth.piles = []  # It takes no wood.
		var piles := _to_place(aim)
		for key: String in piles:
			_add_stored(cloth, key, piles[key])
		return
	for id: String in Groundwork.choices(game.sim):
		if Groundwork.what_is(game.sim, aim) == id:
			continue
		var bill := Groundwork.bill(game.sim, id, aim)
		var thing := {"kind": "ground", "id": id, "picture": game.satchel.picture_of(Groundwork.picture_of(id)), "name": BuildTray.NAMES.get(id, ""), "under": Satchel.list(bill.cost), "cost": bill.cost}
		if not bill.short.is_empty():
			thing.short = Satchel.list(bill.short) + " more"
			thing.from = bill.short.keys()[0]
		cloth.things.append(thing)


func _add_stored(cloth: Cloth, key: String, pile: Array) -> void:
	var id: String = pile[0].id
	var dye := FurnitureModels.dye_of(pile[0])
	cloth.things.append({"kind": "stored", "id": id, "key": key, "picture": game.satchel.picture_of(id, dye), "under": "" if pile.size() == 1 else str(pile.size()),
		"name": Satchel.SHORT_NAMES.get(game.content.name_of(id), game.content.name_of(id))})
	if dye != "":
		cloth.things[-1].paint = id + ":" + dye


## Something on one of those trays was touched, and is done at once.
func act(mode: String, thing: Dictionary) -> void:
	var tile: Variant = aim
	game.hud.cloth.open = false
	game.hud.hush()
	if tile == null:
		return
	if mode == GROUND:
		draw_ground(thing.id, tile)
		return
	var where := place_for(thing.id, tile)
	if where.is_empty():
		game.hud.say(game.words.hints.no_room, 4.0)
		return
	game.satchel.used(thing)
	game.sim.pick_stored(thing.key)
	_from_above(tile)
	if game.hands.take_out("stored", thing.id, {"turn": where[1]}):
		_let_go_on(where)


# --- Ground -------------------------------------------------------------------------------------------------------


## Whether the ground of this one square can be something else.
func _can_draw(tile: Vector2i) -> bool:
	return Groundwork.is_known(game.sim) and not House.is_up(tile) and House.at(game.sim, tile).is_empty() and not Content.ROOM_RECTS.has(game.sim.terrace_of(tile))


## One square becomes this, as with Build, and Undo lies beside it.
func draw_ground(what: String, tile: Vector2i) -> void:
	var sim: Sim = game.sim
	var before := BuildUndo.look(sim)
	var why := Groundwork.change(sim, what, tile, game.clock.now())
	if why != "":
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(game.words.hints.land_full, 4.0)  # What is too dear can't be chosen, so something has come to stand there.
		return
	House.settle(sim)
	game.build.undo.keep(sim, before)
	game.on_walls.sweep()
	sim.mark_seen("ground_drawn")
	game.home.refresh()
	game.save()
	game.build.show_drawn([tile] as Array[Vector2i], what)
	var step: Dictionary = game.build.undo.last(sim)
	game.arrange.offer_undo(func() -> Vector3: return game.home.to_global(game.home.tile_middle(tile) + Vector3(0, 0.1, 0)), game.build.go_back, func() -> bool: return game.build.undo.is_last(sim, step))


# --- What is seen -------------------------------------------------------------------------------------------------


func _rect_of(tile: Vector2i) -> Rect2:
	var middle: Vector3 = game.home.tile_middle(tile)
	var out := Rect2()
	for c: Vector2 in [Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(0.45, 0.45), Vector2(-0.45, 0.45)]:
		var p: Vector3 = game.home.to_global(middle + Vector3(c.x, 0, c.y))
		if game.view.is_position_behind(p):
			return Rect2()
		var at: Vector2 = game.view.unproject_position(p)
		out = Rect2(at, Vector2.ONE * 0.01) if out.size == Vector2.ZERO else out.expand(at)
	return out


## The square under a finger, the one the buttons are beside and the one a tray is about are lit. The light comes and goes softly.
func _step_light(dt: float) -> void:
	var want: Variant = _press.get("tile") if not _press.is_empty() and _press.for > SHOWS else game.arrange.beside_tile() if _press.is_empty() else null
	if want == null and _press.is_empty():
		want = aim
	if want != null and want != _lit:
		_lit = want
		_light = 0.0
		_full = 0.0
	var on := want != null
	_light = move_toward(_light, float(on), dt * (5.0 if on else 3.0))
	if on:
		_full = 1.0 if _press.is_empty() else smoothstep(SHOWS, LONG, _press.for)
	if _lit == null or _light <= 0.0:
		_lit = null
		if is_instance_valid(_glow):
			_glow.visible = false
		return
	if not is_instance_valid(_glow):
		_build_glow()
	if _glow.get_parent() != game.home:
		_glow.reparent(game.home, false)
	_glow.visible = true
	var in_bed := GardenBed.is_one(game.content, game.sim.item_at(_lit).get("id", ""))
	_glow.position = (game.home.thing_middle("taro", _lit, 0, true) if in_bed else game.home.tile_middle(_lit)) + Vector3(0, 0.045, 0)
	_fill.scale = Vector3.ONE * (0.25 + 0.75 * _full if not game.view.still else 1.0)
	(_rim.material_override as StandardMaterial3D).albedo_color.a = 0.95 * _light
	(_fill.material_override as StandardMaterial3D).albedo_color.a = (0.42 if _press.is_empty() else 0.62 * (_full if game.view.still else 1.0)) * _light


func _build_glow() -> void:
	_glow = Node3D.new()
	game.home.add_child(_glow)
	_rim = sheet(true)
	_fill = sheet(false)
	_glow.add_child(_rim)
	_glow.add_child(_fill)


## A square with round corners: a line round it, or the whole of it.
static func sheet(line: bool) -> MeshInstance3D:
	var n := 64
	var image := Image.create(n, n, true, Image.FORMAT_RGBA8)
	for x in n:
		for y in n:
			var p := (Vector2(x + 0.5, y + 0.5) / n - Vector2(0.5, 0.5)).abs()
			var d := (p - Vector2(0.36, 0.36)).max(Vector2.ZERO).length() - 0.10 + minf(maxf(p.x - 0.36, p.y - 0.36), 0.0)  # How far outside it is.
			image.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - absf(d + 0.02) / 0.028, 0.0, 1.0) if line else clampf(-d / 0.03, 0.0, 1.0)))
	image.generate_mipmaps()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.disable_receive_shadows = true
	paint.albedo_texture = ImageTexture.create_from_image(image)
	paint.albedo_color = Color(LIGHT, 0.0)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(1.0, 1.0)
	var part := MeshInstance3D.new()
	part.mesh = sheet
	part.material_override = paint
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


## For a tray that is about somewhere or somebody: the view moves along just far enough that they aren't behind it, once,
## together with everything else that makes room for a tray. `where` gives the place in the world, or INF once it is over.
func keep_in_sight(where: Callable) -> void:
	_sight = where


func _step_sight(_dt: float) -> void:
	if not _sight.is_valid():
		return
	var view: View = game.view
	var at: Vector3 = _sight.call() if game.hud.cloth.open and game.mode == game.Mode.HOME else Vector3.INF
	if at == Vector3.INF or game.fingers_down() > 0:  # Whoever turns the view themselves has it as they want it.
		_sight = Callable()
		return
	if not view.can_move() or view.is_position_behind(at) or view.slide.distance_to(view._slide) > 0.02:  # It is still on its way.
		return
	var size: Vector2 = view.get_viewport().get_visible_rect().size
	var deep := -(view.global_transform.affine_inverse() * at).z
	var lift: float = (1.5 if game.rooms.on() else maxf(game.hands.lift_view(), game.hud.lift_view())) * view.zoom
	var comes := (view.v_offset + lift) * size.y / (2.0 * deep * tan(deg_to_rad(view.fov) * 0.5))  # So much further up it will be once the tray is out.
	var under: float = view.unproject_position(at).y - comes - (size.y - game.hud.cloth.height() - game.hud._safe.y - 46.0)
	if under > 4.0:
		view.drag(Vector2(0, -under))
