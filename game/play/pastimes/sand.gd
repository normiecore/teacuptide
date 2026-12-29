extends Pastime
## Drawing in wet sand. On two beaches the sea has left a smooth patch, with a stick beside it and a few things to press
## into it. What is drawn stays for as long as the crab does, however often the game is closed. Only the sea takes it: a
## touch on its edge lets one wave come up, and when the crab has moved on, the tide has been over it.
##
## Kept: {stop, at, lines, things, left}. `left` is there while shells the sea gave for a drawing lie on the sand. `lines` is everything pressed into the sand in order, each a list of whole numbers that
## begins with what it is: 0 a line (see SandRelief), 1 the print of a thing, 2 small footprints, 3 a ring of shells.
##
## Friends draw in the same sand, each with a stick, and the home it belongs to keeps it. Said between phones: draw {p, new}
## as somebody draws, points as x, y and width; {l} a line that is finished or a print, as it is kept; lay {t, at} a thing put
## down; {v} a wave; and {all, things} from the host. Nobody whose Apple Account may not send messages sees or sends any of it.

enum { LINE, PRINT, FEET, RING }

const SIZE := SandModels.SIZE
const PER := SandRelief.W / SandModels.SIZE.x  ## Points of the picture in a metre.
## Where the corner of the drawing is on each beach, the tile somebody sits on beside it, the tiles nobody walks on, and
## how high the sand is from the land to the sea, as [metres from the corner, height].
const PLACES := {
	"long_sand": {"corner": Vector2(-4.47, 3.86), "seat": Vector2i(4, 10), "sits": Vector2(0.80, -1.30), "beside": [Vector2(1.75, -1.30), Vector2(-0.15, -1.30)], "keep_off": [[3, 12], [4, 12], [5, 12], [3, 13], [4, 13], [5, 13]],
		"slope": [[2.0, 0.112], [2.8, 0.045], [3.0, 0.014], [3.5, 0.010], [3.62, -0.08]]},
	"washing_cove": {"corner": Vector2(1.15, 2.92), "seat": Vector2i(9, 9), "sits": Vector2(0.50, -1.30), "beside": [Vector2(1.45, -1.30), Vector2(-0.45, -1.30)], "keep_off": [[9, 11], [10, 11], [9, 12], [10, 12]],
		"slope": [[2.0, 0.112], [2.8, 0.045], [3.0, 0.014], [3.5, 0.010], [3.62, -0.08]]},
}
const SAND := {"long_sand": Color("f8d29a"), "washing_cove": Color("f6e2c6")}  ## The colour of the sand around it, from tools/make_ground.py.
const FROM := Vector2(-0.66, -0.60)  ## How far the sheet of sand goes past the drawing.
const TO := Vector2(2.86, 3.64)
const EDGE := 9.0  ## A line stays this far inside the picture.
const SEA := 2.72  ## The edge of the sea at rest, in metres from the corner.
const WET := 0.34  ## How far above that the sand never dries.
const TOUCH := 30.0  ## Points round a thing in which a finger picks it up.
const RUN := 1.25  ## Seconds a wave takes to come up,
const BACK := 1.45  ## when it begins to go back,
const OVER := 3.3  ## and when it has gone.
const MOST := 12000  ## Letters the lines may take up in a save.
const LONGEST := 1201  ## Numbers in one line: 400 points.
const ENOUGH := 2  ## Lines in a drawing before the sea gives anything for it.
const AWAY := 3600.0  ## How long somebody small needs to find a drawing.
## Where the things lie before anyone has moved them: across, towards the sea, and turn.
const LYING := [[1.40, -0.20, 3.5], [1.68, -0.34, 2.2], [2.08, -0.46, 0.5], [2.06, -0.14, 0.9], [1.46, -0.52, -0.25]]
const LEFT := [Vector2(0.36, 0.60), Vector2(0.54, 0.70), Vector2(0.68, 0.58)]  ## Where the sea leaves its shells, as shares of the drawing.
const STICK := [Vector2(0.17, 1.42), Vector2(0.05, 0.42)]  ## Its tip, and where its other end points.
## What each thing leaves in the sand: dents as [across, along, reach, how deep], in points of the picture.
const PRINTS := [
	[[0, -9, 5, 1.0], [-7, 2, 5, 1.3], [-3.5, 4, 5, 1.5], [0, 5, 5, 1.6], [3.5, 4, 5, 1.5], [7, 2, 5, 1.3], [-9, 6, 3.5, 1.2], [-3, 10, 3.6, 1.5], [3, 10, 3.6, 1.5], [9, 6, 3.5, 1.2]],
	[[0, 0, 10, 1.7], [7, -3, 7.5, 1.6], [-4, 4, 7, 1.2]],
	[[-15, 0, 7, 1.7], [-8, 0, 6, 1.6], [-1, 0, 5, 1.4], [5, 0, 4, 1.2], [11, 0, 3, 1.0], [16, 0, 2.4, 0.8]],
	[[-4, 0, 9, 1.8], [4, 0, 9, 1.8], [0, 0, 10, 2.0]],
	[[-24, 0, 2, 0.6], [-18, 1, 2, 0.6], [-12, 3, 4, 0.7], [-5, 5, 5, 0.8], [3, 6, 5.5, 0.8], [11, 6, 5, 0.8], [19, 4, 4, 0.7], [25, 2, 2.4, 0.5]],
]

var relief := SandRelief.new()
var _sheets := {}  ## By place.
var _paints := {}
var _place := ""  ## Where the drawing is now, or "" when the crab is not at one of these beaches.
var _set := Node3D.new()  ## The stick and what lies beside it.
var _stick: MeshInstance3D
var _things: Array[Node3D] = []
var _ring: MultiMeshInstance3D
var _left := Node3D.new()  ## The shells the sea has left.
var _todo: Array = []  ## Kept lines that have still to be pressed in.
var _pressed_in := 0  ## What is in the picture, to tell whether it has to be drawn again.
var _check := 0.0
var _hour_check := false
var _for := 0.0
# The finger.
var _hold := ""  ## What it does: draw, thing, sea or nothing.
var _finger := Vector2.ZERO  ## On the sand, in metres from the corner.
var _from := Vector2.ZERO
var _thing := -1
var _pen := Vector2.ZERO  ## Where the tip is, in points of the picture. It follows the finger and takes its corners off.
var _width := 5.0
var _line := PackedVector3Array()
var _pressed := 0  ## How many pieces of it are in the sand.
var _ending := false
# The stick: 0 lying, 1 in the hand.
var _held := 0.0
var _rest := 9.0  ## Seconds since it last drew.
var _tip := Vector3.ZERO
var _lean := Vector2.ZERO
var _wave := -1.0  ## Seconds into a wave.
var _wiped := false
var _reached := SEA - WET
var _theirs := {}  ## At a friend's, what is in their sand. It is never kept here.
var _before := false  ## Something was in it when the player came.
var _sits := Vector2.ZERO
var _others := {}  ## Friends who draw: id to {line, pressed, pen, held, rest, tip, stick}.
var _sent := 0  ## How much of the line has been told.
var _send_wait := 0.0
var _lift: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]


func build() -> void:
	for place: String in PLACES:
		var shore: Shore = game.ashore.shores.get(place)
		if shore == null:
			continue
		var paint := SandModels.paint(game.look)
		var tile := Shore.tile_under(PLACES[place].corner.x + 1.0, PLACES[place].corner.y + 1.0)
		var color := MeshKit.new().vary((SAND[place] as Color).lerp(Color("cdb287"), 0.20 if tile.y < 12 else 0.30), 0.0)
		var sheet: MeshInstance3D = game.look.put_mesh(SandModels.sheet(_high.bind(place), color, FROM, TO), shore, Vector3(PLACES[place].corner.x, 0, PLACES[place].corner.y), false)
		sheet.name = "wet_sand"
		sheet.material_override = paint
		sheet.set_meta("no_shadow", true)
		game.look.set_far(sheet)
		_sheets[place] = sheet
		_paints[place] = paint
		paint.set_shader_parameter("drawn", 0.0)
		paint.set_shader_parameter("relief", relief.picture)
		for t: Array in PLACES[place].keep_off:
			shore.block(Vector2i(t[0], t[1]))
	add_child(_set)
	_stick = game.look.put_mesh(SandModels.stick(), _set)
	for id: String in SandModels.THINGS:
		var node := Node3D.new()
		_set.add_child(node)
		game.look.put_mesh(SandModels.thing(id), node)
		_things.append(node)
	_ring = MultiMeshInstance3D.new()
	_ring.multimesh = MultiMesh.new()
	_ring.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_ring.multimesh.mesh = SandModels.small_shell()
	_ring.material_override = game.look.paint
	_ring.visible = false
	_set.add_child(_ring)
	for i in LEFT.size():
		var shell: MeshInstance3D = game.look.put_mesh(SandModels.small_shell(), _left)
		shell.scale = Vector3.ONE * (1.9 - 0.2 * i)
		shell.rotation.y = i * 2.1
	_left.add_child(Shore._star())
	_left.visible = false
	_set.add_child(_left)
	_set.visible = false


## How high the sand is at (across, towards the sea) from the corner. 
func _high(p: Vector2, place: String) -> float:
	var slope: Array = PLACES[place].slope
	var y: float = slope[-1][1]
	for i in slope.size() - 1:
		if p.y <= slope[i + 1][0]:
			y = lerpf(slope[i][1], slope[i + 1][1], clampf(inverse_lerp(slope[i][0], slope[i + 1][0], p.y), 0.0, 1.0))
			break
	# Out in the water its end is as ragged as the foam, so that nobody sees where it stops.
	var corner: Vector2 = PLACES[place].corner
	if p.y < 2.4:  # It lies on the ground as that is, a little smoother, and never below any part of it.
		var ground := 0.0
		var top := 0.0
		for i in 25:
			var here := minf(Ground.height(place, corner.x + p.x + (i % 5 - 2) * 0.09, corner.y + p.y + (i / 5 - 2) * 0.09), 0.27)
			ground += here / 25.0
			top = maxf(top, here)
		y = maxf(y, lerpf(ground, top, 0.6) + 0.014)
	return y


# --- What is kept -----------------------------------------------------------------------------------------------------


func begin() -> void:
	if _place != "" and _pressed_in == _all_of_it():  # Another visit begins while somebody sits beside it: it is there already.
		_hour_check = true
		return
	if _place != "":  # The next home may have nothing to do with this beach.
		_paints[_place].set_shader_parameter("drawn", 0.0)
	_place = ""
	_check = 0.0
	_look_after()


func kept() -> Dictionary:
	return _theirs if game.together.away.on() else super()


func _stop() -> String:
	return Calm.stay(game.here_sim())


## Everything that is drawn and where, as one number.
func _all_of_it() -> int:
	return hash([_stop(), JSON.stringify(kept().get("lines", []).map(func(line: Array) -> PackedInt32Array: return PackedInt32Array(line))), str(kept().get("things", {}))])


## Where the crab is resting, and whether the drawing belongs to this stay.
func _look_after() -> void:
	var sim: Sim = game.here_sim()
	var place: String = sim.state.crab.place if not sim.is_walking() and (game.together.away.on() or not game.is_coming_in()) and _sheets.has(sim.state.crab.place) else ""
	if game.together.away.on() and not game.together.is_together():  # Nobody is there to draw with, or to keep it.
		place = ""
	if place == "" and _place == "" and not kept().has("stop"):
		return
	var mine := kept()
	if place != "" and mine.get("stop", "") != _stop():
		mine.clear()
		mine.merge({"stop": _stop(), "at": game.clock.now(), "lines": [], "things": {}})
	if place == _place:
		return
	if _place != "":
		_paints[_place].set_shader_parameter("drawn", 0.0)
	_place = place
	_todo.clear()
	relief.clear()
	_wave = -1.0
	_ring.visible = false
	if _place == "":
		_set.visible = false
		return
	mine.lines = (mine.get("lines", []) as Array).map(func(line: Array) -> Array: return line.map(func(n: Variant) -> int: return int(n)))
	_paints[_place].set_shader_parameter("drawn", 1.0)
	_todo = mine.lines.duplicate()
	_pressed_in = 0
	_hour_check = true
	_set.get_parent().remove_child(_set)
	_sheets[_place].add_child(_set)
	for i in _things.size():
		_lay(i)
	_held = 0.0
	_show_left()


func _show_left() -> void:
	_left.visible = kept().has("left")
	for i in LEFT.size():
		_left.get_child(i).position = _on_sand(LEFT[i] * SIZE, 0.012)
	_left.get_node("star").position = _on_sand(LEFT[1] * SIZE, 0.14)


## They glint one breath in four, as whatever lies on a beach does.
func _glint() -> void:
	var star: Node3D = _left.get_node("star")
	var t := fposmod(_for, 3.6) / 0.85
	star.visible = game.view.still or t < 1.0
	star.scale = Vector3.ONE * (0.45 if game.view.still else maxf(0.01, 0.6 * sin(t * PI)))


func _take_left() -> void:
	kept().erase("left")
	_left.visible = false
	var n := Links.take_shells(game.sim, _place, game.clock.now())
	sound("pick", 0.5, 1.1)
	game.hud.got(game.words.links.shells % n)
	game.save()


func _thing_at(i: int) -> Array:
	var at: Array = kept().get("things", {}).get(str(i), [])
	return [Vector2(at[0], at[1]) * 0.5 / PER, at[2] * 0.01] if at.size() == 3 else [Vector2(LYING[i][0], LYING[i][1]), LYING[i][2]]


func _lay(i: int) -> void:
	var at := _thing_at(i)
	_things[i].position = _on_sand(at[0], 0.0)
	_things[i].rotation = Vector3(0, at[1], 0)


## A point on the sand from the corner of the drawing, in the sheet's own space.
func _on_sand(p: Vector2, up: float) -> Vector3:
	var corner: Vector2 = PLACES[_place].corner
	var y := maxf(_high(p, _place), Shore.tile_height(_place, Shore.tile_under(corner.x + p.x, corner.y + p.y)))
	return Vector3(p.x, y + up, p.y)


## Keeps a line. When there are too many, the oldest are kept more roughly, and in the end let go.
func _keep_line(line: Array, by := "me") -> void:
	if by == "me" and _may_share():
		share({"l": line})
	var mine := kept()
	mine.lines.append(line)
	mine.at = game.clock.now()
	game.sim.dirty = true
	_make_room(mine.lines)
	_pressed_in = _all_of_it()


static func _make_room(lines: Array) -> void:
	var size := JSON.stringify(lines).length()
	for off: float in [2.0, 5.0]:
		for i in lines.size() - 1:
			if size <= MOST:
				return
			if lines[i][0] == LINE and lines[i].size() > 10:
				var was := JSON.stringify(lines[i]).length()
				lines[i] = SandRelief.line_of(SandRelief.thinned(SandRelief.points_of(lines[i]), off))
				size += JSON.stringify(lines[i]).length() - was
	while size > MOST and lines.size() > 1:
		size -= JSON.stringify(lines.pop_front()).length() + 1


## Presses kept lines in again, for as long as there is time for in one frame.
func _press_kept(msec := 5.0) -> void:
	var until := Time.get_ticks_usec() + int(msec * 1000.0)
	while not _todo.is_empty() and Time.get_ticks_usec() < until:
		_press_in(_todo.pop_front())
	if _pressed_in == 0 and _todo.is_empty():
		_pressed_in = _all_of_it()
	relief.send()


func _press_in(line: Array) -> void:
	relief.turn_to("kept")
	match int(line[0]):
		LINE:
			var p := SandRelief.points_of(line)
			relief.begin()
			if p.size() == 1:
				relief.press(p[0], p[0])
				relief.crumbs(p[0], p[0], 0.9)
			for i in p.size() - 1:
				relief.curve(p, i)
		PRINT:
			relief.print_of(PRINTS[line[1]], Vector2(line[2], line[3]) * 0.5, -line[4] * 0.01)
		FEET:
			relief.begin()
			var middle := Vector2(line[1], line[2]) * 0.5
			var reach := Vector2(line[3], line[4]) * 0.5
			var a: float = line[5] * 0.01
			var i := 0
			while a < line[5] * 0.01 + 4.4:
				var out := Vector2.from_angle(a)
				var p := middle + out * reach
				var way := (out.orthogonal() * reach).normalized() * -1.0
				for side: float in [-1.0, 1.0]:
					for toe: float in [-2.6, 0.0, 2.6]:
						relief.bump(p + way.orthogonal() * side * (4.6 + absf(toe) * -0.4 + (0.7 if i % 2 else 0.0)) + way * (toe + side), 1.35, -1.5, true)
				a += 9.0 / (out.orthogonal() * reach).length()
				i += 1
		RING:
			_show_ring(line)


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_check -= dt
	if _check <= 0.0:
		_check = 1.0
		_look_after()
		if on:
			_make_nipper_room()
	if _place == "" or game.shore == null and game.ashore.near <= 0.0:
		_set.visible = false
		return
	if not _set.visible:
		_set.visible = true
		_hour_check = true
		_cast(on)
	if not _todo.is_empty():
		_press_kept()
	elif _hour_check and game.shore and not on and not game.together.away.on():
		_hour_check = false
		_somebody_was_here()
	_for += dt
	if _left.visible:
		_glint()
	_draw_on(dt)
	_tell_line(dt)
	_move_things(dt)
	_move_stick(dt)
	_move_sea(dt)
	relief.send()
	if on and game.shore:
		_clear_view()
	_paints[_place].set_shader_parameter("lamps", game.look._lamps_sent)


## Lying about, the small things are too flat for anyone to miss their shadows. From close by they are not.
func _cast(shadows: bool) -> void:
	for node: GeometryInstance3D in _set.find_children("*", "GeometryInstance3D", true, false):
		node.layers = 1
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Beginning and ending ---------------------------------------------------------------------------------------------


func idea() -> Dictionary:
	if _place == "" or game.shore != game.ashore.shores[_place]:
		return {}
	return {"say": "The sand by the water's gone smooth. There's a stick, too.", "at": _middle()}


func _middle() -> Vector3:
	return _sheets[_place].global_transform * Vector3(SIZE.x * 0.5, 0.12, 1.10)


func tap_ashore(_at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	if _place == "" or game.shore != game.ashore.shores[_place] or ray.y > -0.02 or game.ashore.crab_along(origin, ray) < INF:
		return false
	var p := _ground(origin, ray)
	if not Rect2(Vector2.ZERO, SIZE).grow_individual(0.12, 0.25, 0.12, 0.1).has_point(p):
		return false
	go_to()
	return true


func may_join() -> bool:
	return _place != "" and game.shore == game.ashore.shores[_place] and _free_seat() != Vector2.INF


## Where nobody sits yet, beside the sand.
func _free_seat() -> Vector2:
	for at: Vector2 in [PLACES[_place].sits] + PLACES[_place].beside:
		if not game.together.company.sits_at(_seat(at).origin):
			return at
	return Vector2.INF


func _seat(at: Vector2) -> Transform3D:
	var corner: Vector2 = PLACES[_place].corner + at
	return Transform3D(Basis.IDENTITY, Vector3(corner.x, game.shore.floor_at(corner.x, corner.y), corner.y) + ObjectModels.SEATS["rug:sit"][0])


func go_to() -> void:
	if not may_join():
		game.hud.say(Friends.say_in("alongside", "sand_full"), 3.0)
		return
	game.sound.play("step")
	var shore: Shore = game.shore
	var seat: Vector2i = PLACES[_place].seat
	game.walker.go([seat] as Array[Vector2i], not shore.can_walk(seat), func() -> void:
		if may_begin(shore) and may_join():
			start())


## He likes to look on from beside the drawing, but not from on top of the shells.
func _make_nipper_room() -> void:
	if _place == "" or game.shore == null or game.nipper.body.get_parent() != game.shore:
		return
	var corner: Vector2 = PLACES[_place].corner
	var him: Vector3 = game.nipper.body.position
	if Rect2(-0.4, -1.0, SIZE.x + 0.8, SIZE.y + 1.0).has_point(Vector2(him.x, him.z) - corner) and game.nipper._path.is_empty():
		game.nipper.stand_back(Vector3(corner.x + 1.4, 0, corner.y + 0.9), Vector3(corner.x + 0.6, 0, corner.y + 20.0))


## From straight above, a tree beside the sand would be in the way, so it sinks as those in front of a player do. And
## nothing glimmers to be picked up while somebody is drawing.
func _clear_view() -> void:
	var here: Transform3D = _sheets[_place].global_transform
	game.look.keep_clear(here * Vector3(SIZE.x * 0.5, 2.0, -4.0), here * Vector3(SIZE.x * 0.5, 0.5, 1.6), true)
	for node: Node3D in (game.shore as Shore).pickup_nodes:
		if node.has_node("star"):
			node.get_node("star").visible = false


func began() -> void:
	_for = 0.0
	_hold = ""
	_press_kept(1000.0)
	_cast(true)
	_sits = _free_seat()
	game.walker.take_seat(_seat(_sits if _sits != Vector2.INF else PLACES[_place].sits), "floor")
	look_from = {"at": _middle, "yaw": PI, "pitch": 1.27, "distance": 7.5, "fov": 40.0, "lift": 0.0}
	if not game.sim.seen("sand"):
		game.sim.mark_seen("sand")
		say("Draw what you like. When you've seen enough of it, touch the sea.", 6.0, "Nipper")


func ended() -> void:
	if _place == "":
		return
	_finish_line()
	if _hold == "thing":
		_put_down()
	_hold = ""
	_rest = 9.0
	_cast(false)
	if game.walker.is_seated() and game.person.action in ["", "floor"]:
		game.walker.stop()


# --- The finger -------------------------------------------------------------------------------------------------------


## Where a line of sight meets the sand, in metres from the corner of the drawing.
func _ground(origin: Vector3, ray: Vector3) -> Vector2:
	var inv: Transform3D = _sheets[_place].global_transform.affine_inverse()
	var o := inv * origin
	var d := inv.basis * ray
	var p := Vector2.ZERO
	var y := 0.12
	for i in 3:
		var t := (y - o.y) / minf(d.y, -0.01)
		p = Vector2(o.x + d.x * t, o.z + d.z * t)
		y = _high(p.clamp(Vector2.ZERO, SIZE), _place)
	return p


## A line in the sand, for as long as there is nothing in it.
func trail() -> Dictionary:
	if _place == "" or _for < 1.0 or _wave >= 0.0 or not kept().get("lines", []).is_empty():
		return {}
	var path := PackedVector2Array()
	for i in 21:
		var p := SIZE * Vector2(0.30 + 0.40 * i / 20.0, 0.50 + 0.10 * sin(i / 20.0 * TAU))
		var at: Vector3 = _sheets[_place].global_transform * _on_sand(p, 0.0)
		if game.view.is_position_behind(at):
			return {}
		path.append(game.view.unproject_position(at))
	return {"id": "sand", "path": path, "any": true}


func next_step() -> Dictionary:
	if _place == "" or _wave >= 0.0 or _hold != "":
		return {}
	if kept().get("lines", []).is_empty():
		return step_of("draw", Callable(), {"id": "sand"})
	return step_of("wash", let_wave) if _may_wash() else {}


func touched(event: InputEvent) -> void:
	if _place == "":
		return
	var view: View = game.view
	_finger = _ground(view.project_ray_origin(event.position), view.project_ray_normal(event.position))
	if event is InputEventScreenTouch:
		if event.pressed:
			_from = event.position
			_take_hold(event.position)
		else:
			match _hold:
				"sea":
					if not event.canceled:
						_ask_wave()
				"draw": _ending = true
				"thing": _put_down()
			_hold = ""
	elif _hold == "sea" and event.position.distance_to(_from) > 24.0:  # Pulling the wave up does as well as touching it.
		_hold = "none"
		_ask_wave()
	elif _hold == "out" and _inside(_finger):
		_put_pen()


func _inside(p: Vector2) -> bool:
	return Rect2(Vector2.ZERO, SIZE).grow(0.10).has_point(p)


func _take_hold(at: Vector2) -> void:
	_hold = "none"
	if _for < 0.5:  # The view has only just set off.
		return
	if _finger.y > SEA - 0.04:
		_hold = "sea"
		return
	if _wave >= 0.0:
		return
	if _left.visible and LEFT.any(func(p: Vector2) -> bool: return game.screen_gap(_sheets[_place].global_transform * _on_sand(p * SIZE, 0.0), at) < TOUCH):
		_take_left()
		return
	var best := TOUCH
	for i in _things.size():
		var gap: float = game.screen_gap(_things[i].global_position, at)
		if gap < best:
			best = gap
			_thing = i
			_hold = "thing"
	if _hold == "thing":
		_finish_line()
		_leave_print(_thing)
		sound("pick", 0.35, 1.2)
	elif _inside(_finger):
		_put_pen()
	else:
		_hold = "out"


# --- Drawing ----------------------------------------------------------------------------------------------------------


func _put_pen() -> void:
	_finish_line()
	_hold = "draw"
	_ending = false
	_pen = _in_picture(_finger)
	_width = 5.8
	_line = PackedVector3Array([Vector3(_pen.x, _pen.y, _width)])
	_pressed = 0
	_sent = 0
	relief.turn_to("me")
	relief.begin()


func _in_picture(p: Vector2) -> Vector2:
	return (p * PER).clamp(Vector2(EDGE, EDGE), Vector2(SandRelief.W - EDGE, SandRelief.H - EDGE))


## The tip goes after the finger, and presses the line in behind it. Slowly makes a broad line, and quickly a fine one.
func _draw_on(dt: float) -> void:
	if _line.is_empty():
		return
	_rest = 0.0
	if _hold == "draw" and not _inside(_finger):  # Off the edge the line is over, and it goes on where the finger comes back.
		_ending = true
		_hold = "out"
		_finger = _finger.clamp(Vector2.ZERO, SIZE)
	var to := _in_picture(_finger) if _hold in ["draw", "", "out"] else _pen
	var was := _pen
	_pen = _pen.lerp(to, 1.0 - exp(-dt * (30.0 if _ending else 20.0)))
	var speed := _pen.distance_to(was) / maxf(dt, 0.001)
	_width = lerpf(_width, lerpf(5.8, 3.5, smoothstep(30.0, 560.0, speed)), 1.0 - exp(-dt * 11.0))
	var last := _line[-1]
	var gone := Vector2(last.x, last.y).distance_to(_pen)
	var pieces := clampi(int(gone / 14.0), 1, 6)
	if gone > 4.5:
		for i in range(1, pieces + 1):
			_line.append(last.lerp(Vector3(_pen.x, _pen.y, _width), float(i) / pieces))
	relief.turn_to("me")
	while _pressed < _line.size() - 2:
		relief.curve(_line, _pressed)
		_pressed += 1
	if speed > 25.0:
		game.sound.keep("sand", clampf(speed / 1500.0, 0.04, 0.22))
	if _ending and _pen.distance_to(to) < 1.0:
		_finish_line()


func _finish_line() -> void:
	if _line.is_empty():
		return
	relief.turn_to("me")
	var last := _line[-1]
	if Vector2(last.x, last.y).distance_to(_pen) > 1.5 and _line.size() > 1:
		_line.append(Vector3(_pen.x, _pen.y, _width))
	if _line.size() == 1:
		relief.press(last, last)
		relief.crumbs(last, last, 0.9)
	while _pressed < _line.size() - 1:
		relief.curve(_line, _pressed)
		_pressed += 1
	var line := SandRelief.line_of(SandRelief.thinned(_line, 0.6))
	if line.size() > LONGEST:
		line = SandRelief.line_of(SandRelief.thinned(_line, 2.5)).slice(0, LONGEST)
	_keep_line(line)
	_line = PackedVector3Array()
	_ending = false


# --- Shells, a pebble and a feather -----------------------------------------------------------------------------------


func _leave_print(i: int) -> void:
	var at := _thing_at(i)
	var p: Vector2 = at[0] * PER
	if not Rect2(12, 12, SandRelief.W - 24, SandRelief.H - 24).has_point(p):
		return
	var line := [PRINT, i, roundi(p.x * 2.0), roundi(p.y * 2.0), roundi(at[1] * 100.0)]
	_press_in(line)
	_keep_line(line)


func _put_down() -> void:
	var p := Vector2(_things[_thing].position.x, _things[_thing].position.z).clamp(Vector2(-0.10, -0.52), Vector2(SIZE.x + 0.10, SEA - 0.16))
	kept().things[str(_thing)] = [roundi(p.x * PER * 2.0), roundi(p.y * PER * 2.0), roundi(_things[_thing].rotation.y * 100.0)]
	kept().at = game.clock.now()
	game.sim.dirty = true
	_pressed_in = _all_of_it()
	if _may_share():
		share({"t": _thing, "at": kept().things[str(_thing)]})
	_thing = -1
	sound("place", 0.35, 1.25)


## What the finger holds hangs a little above the sand and swings after it. What it lets go of settles.
func _move_things(dt: float) -> void:
	for i in _things.size():
		var node := _things[i]
		var held := i == _thing and _hold == "thing"
		_lift[i] = lerpf(_lift[i], 1.0 if held else 0.0, 1.0 - exp(-dt * (12.0 if held else 9.0)))
		if held:
			var p := Vector2(node.position.x, node.position.z).lerp(_finger.clamp(Vector2(-0.1, -0.5), Vector2(SIZE.x + 0.1, SEA - 0.1)), 1.0 - exp(-dt * 18.0))
			var by := p - Vector2(node.position.x, node.position.z)
			node.position = _on_sand(p, 0.10 * _lift[i])
			node.rotation.x = lerpf(node.rotation.x, clampf(by.y * 6.0, -0.35, 0.35), 1.0 - exp(-dt * 10.0))
			node.rotation.z = lerpf(node.rotation.z, clampf(-by.x * 6.0, -0.35, 0.35), 1.0 - exp(-dt * 10.0))
		elif _lift[i] > 0.0:
			if _lift[i] < 0.004:
				_lift[i] = 0.0
			var at := _thing_at(i)
			var sinks := 0.010 if Rect2(Vector2.ZERO, SIZE).has_point(at[0]) else 0.0
			node.position = node.position.lerp(_on_sand(at[0], 0.10 * _lift[i] - sinks), 1.0 - exp(-dt * 16.0))
			node.rotation = Vector3(node.rotation.x * 0.8, at[1], node.rotation.z * 0.8)


## In the hand it leans back towards whoever is drawing and trails a little. After a while it is laid down again.
func _move_stick(dt: float) -> void:
	_rest += dt
	var up := float(on and _rest < 1.8 and _wave < 0.0)
	_held = move_toward(_held, up, dt * (4.0 if up > 0.0 else 1.5))
	var k := smoothstep(0.0, 1.0, _held)
	var drawing := not _line.is_empty()
	var pen := _pen / PER
	var tip := _on_sand(pen, -0.018 if drawing else 0.05 + 0.03 * smoothstep(0.0, 1.0, _rest))
	if _held <= 0.0 or drawing and _tip.distance_to(tip) > 0.6:
		_tip = tip
	_tip = _tip.lerp(tip, 1.0 - exp(-dt * 40.0))
	var pull := (_finger - pen).limit_length(0.25) if drawing else Vector2.ZERO
	_lean = _lean.lerp(pull, 1.0 - exp(-dt * 9.0))
	var lying := _on_sand(STICK[0], 0.028)
	var along := _on_sand(STICK[1], 0.030) - lying
	var stands := Vector3(-0.42 - _lean.x * 0.9, 1.0, -0.46 - _lean.y * 0.9)
	var dir := along.normalized().slerp(stands.normalized(), k)
	var side := dir.cross(Vector3(0, 0, 1)).normalized()
	_stick.basis = Basis(side, dir, side.cross(dir))
	_stick.position = lying.lerp(_tip, k) + Vector3(0, 0.22 * sin(k * PI), 0)


# --- The sea ----------------------------------------------------------------------------------------------------------


## At a friend's the sea waits for them, unless all of it was drawn since the player came.
func _may_wash() -> bool:
	return not game.together.away.on() or not _before or game.together.party != null and game.together.party.host in game.together.alongside.at("sand")


func _ask_wave() -> void:
	if _may_wash():
		let_wave()
	else:
		say(Friends.say_in("alongside", "sand_theirs", {"host": game.together.host_name()}), 4.0)


## One wave comes up over all of it, and goes back.
func let_wave(by := "me") -> void:
	if _wave >= 0.0:
		return
	if by == "me":
		share({"v": true})
	_before = false
	_finish_line()
	_wave = 0.0
	_wiped = false
	_rest = 9.0
	sound("water", 0.5, 0.45)


func _move_sea(dt: float) -> void:
	var paint: ShaderMaterial = _paints[_place]
	var still: bool = game.view.still
	var idle := SEA if still else SEA + 0.045 * sin(_for * 0.75) + 0.02 * sin(_for * 1.9 + 1.0)
	var front := idle
	var cover := 0.0
	if _wave >= 0.0:
		_wave += dt
		var high := smoothstep(0.0, 1.0, _wave / RUN) if still else 1.0 - pow(1.0 - clampf(_wave / RUN, 0.0, 1.0), 2.2)
		high *= 1.0 - smoothstep(BACK, OVER, _wave)
		if still:
			cover = high
		else:
			front = lerpf(idle, -0.30, high)
		_ring.position.y = -0.14 * smoothstep(0.4, 1.3, _wave)  # The small shells go with it.
		if _wave > (RUN + BACK) * 0.5 and not _wiped:
			_wiped = true
			_smooth()
		if _wave >= OVER:
			_wave = -1.0
	_reached = minf(_reached + dt * (0.04 if _wave >= 0.0 else 0.35), SEA - WET)
	_reached = minf(_reached, front)
	paint.set_shader_parameter("front", front)
	paint.set_shader_parameter("reached", _reached)
	paint.set_shader_parameter("quiet_sea", cover)


## All of it gone. What lay in it stays where it was, washed clean.
func _smooth() -> void:
	_todo.clear()
	relief.clear()
	_ring.visible = false
	for one: Dictionary in _others.values():
		one.line = PackedVector3Array()
	if not game.together.away.on() and kept().lines.size() >= ENOUGH and Links.leaves_shells(game.sim, game.clock.now()):
		kept().left = true
		_show_left()
		if not game.sim.seen("sand_shells"):
			game.sim.mark_seen("sand_shells")
			say(game.words.links.sand)
	kept().lines = []
	kept().at = game.clock.now()
	game.sim.dirty = true
	_pressed_in = _all_of_it()
	sound("water", 0.3, 0.7)


# --- Somebody small ---------------------------------------------------------------------------------------------------


## Now and then a drawing that was left alone for an hour or more has been found by somebody.
func _somebody_was_here() -> void:
	var mine := kept()
	var gone: float = game.clock.now() - float(mine.get("at", 0.0))
	if mine.lines.is_empty() or gone < AWAY:
		return
	mine.at = game.clock.now()
	game.sim.dirty = true
	if randf() < 0.6:
		var ringed: bool = mine.lines.any(func(line: Array) -> bool: return line[0] == RING)
		add_from_somebody(randi() % (2 if ringed else 3))  # Only one ring can be shown.


## 0 is footprints round it, 1 another smile, 2 a ring of shells.
func add_from_somebody(which: int) -> void:
	var lines: Array = kept().lines
	var new := []
	if which == 0:
		var box := Rect2()
		for line: Array in lines:
			if line[0] == LINE:
				for p in SandRelief.points_of(line):
					box = Rect2(p.x, p.y, 0, 0) if box == Rect2() else box.expand(Vector2(p.x, p.y))
		var middle := box.get_center() if box != Rect2() else Vector2(SandRelief.W, SandRelief.H) * 0.5
		var reach := box.size * 0.62 + Vector2(20, 20)
		reach = reach.clamp(Vector2(46, 46), Vector2(SandRelief.W * 0.5 - 14, SandRelief.H * 0.5 - 14))
		middle = middle.clamp(reach + Vector2(12, 12), Vector2(SandRelief.W, SandRelief.H) - reach - Vector2(12, 12))
		new = [[FEET, roundi(middle.x * 2), roundi(middle.y * 2), roundi(reach.x * 2), roundi(reach.y * 2), randi_range(60, 200)]]
	else:
		var r := 27.0 if which == 1 else 32.0
		var at := _clear_spot(r)
		if which == 1:  # The sea is up and the left is where x is more.
			for s: float in [-1.0, 1.0]:
				new.append(SandRelief.line_of(PackedVector3Array([Vector3(at.x + s * 8.5, at.y + 9.0, 3.0)])))
			var smile := PackedVector3Array()
			for i in 7:
				var a := lerpf(-1.15, 1.15, i / 6.0)
				smile.append(Vector3(at.x + sin(a) * 19.0, at.y + 7.0 - cos(a) * 19.0, 2.5 + 0.8 * cos(a)))
			new.append(SandRelief.line_of(smile))
		else:
			new = [[RING, roundi(at.x * 2), roundi(at.y * 2), 48, 8]]
	for line: Array in new:
		_press_in(line)
		_keep_line(line)


## The emptiest place in the drawing, with room for something this big.
func _clear_spot(r: float) -> Vector2:
	var best := Vector2(SandRelief.W * 0.5, SandRelief.H * 0.5)
	var least := INF
	for j in 9:
		for i in 7:
			var p := Vector2(lerpf(r + 12.0, SandRelief.W - r - 12.0, i / 6.0), lerpf(r + 12.0, SandRelief.H - r - 14.0, j / 8.0))
			var full := p.distance_to(Vector2(SandRelief.W, SandRelief.H) * 0.5) * 0.004
			for a in 12:
				for out: float in [0.3, 0.7, 1.1]:
					full += absf(relief.height(p + Vector2.from_angle(a * TAU / 12.0) * r * out))
			for node in _things:
				full += 9.0 * float(p.distance_to(Vector2(node.position.x, node.position.z) * PER) < r + 18.0)
			if full < least:
				least = full
				best = p
	return best


func _show_ring(line: Array) -> void:
	var many: MultiMesh = _ring.multimesh
	many.instance_count = line[4]
	for i in many.instance_count:
		var a := i * TAU / many.instance_count
		var p: Vector2 = Vector2(line[1], line[2]) * 0.5 / PER + Vector2.from_angle(a) * (line[3] * 0.5 / PER) * (1.0 + 0.06 * sin(i * 2.6))
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI * 0.5 - a + 0.3 * sin(i * 4.1)).scaled(Vector3.ONE * (0.86 + 0.14 * sin(i * 1.9))), _on_sand(p, -0.004)))
	_ring.position.y = 0.0
	_ring.visible = true


# --- With friends -----------------------------------------------------------------------------------------------------


## A drawing can say something, so it goes by the same rule of Apple's as writing does.
func _may_share() -> bool:
	return game.together.chat.is_allowed()


func visit_began() -> void:
	if game.together.away.on():
		_theirs = {"stop": _stop(), "at": game.clock.now(), "lines": [], "things": {}}
		_before = false
		begin()


func for_newcomer() -> Dictionary:
	return {"all": kept().get("lines", []), "things": kept().get("things", {})} if _place != "" and _may_share() else {}


## What the player draws, as they draw it.
func _tell_line(dt: float) -> void:
	_send_wait -= dt
	if _send_wait > 0.0 or _sent >= _line.size() or not _may_share():
		return
	_send_wait = 0.15
	var p := []
	for i in range(_sent, mini(_line.size(), _sent + 60)):
		p.append_array([roundi(_line[i].x * 2.0), roundi(_line[i].y * 2.0), roundi(_line[i].z * 4.0)])
	share({"p": p, "new": _sent == 0})
	_sent = mini(_line.size(), _sent + 60)


func left_by(id: String) -> void:
	if _others.has(id):
		if is_instance_valid(_others[id].stick):
			_others[id].stick.queue_free()
		_others.erase(id)
		relief.done(id)


func joined(id: String) -> void:
	if not _others.has(id):
		_others[id] = {"line": PackedVector3Array(), "pressed": 0, "pen": Vector2.ZERO, "held": 0.0, "rest": 9.0, "tip": Vector3.ZERO, "stick": game.look.put_mesh(SandModels.stick(), _set)}
		_others[id].stick.visible = false


## A line or a print as it could have been drawn here, or nothing.
static func fit(line: Variant, all := false) -> Array:
	if not line is Array or line.size() < 4 or line.size() > LONGEST or not line.all(Friends.is_number):
		return []
	var out: Array = line.map(func(n: Variant) -> int: return clampi(Friends.whole(n), -4000, 4000))
	match int(out[0]):
		LINE:
			if out.size() % 3 != 1:
				return []
			var points := SandRelief.points_of(out)
			for i in points.size():
				points[i] = Vector3(clampf(points[i].x, EDGE, SandRelief.W - EDGE), clampf(points[i].y, EDGE, SandRelief.H - EDGE), clampf(points[i].z, 1.0, 8.0))
			return SandRelief.line_of(points)
		PRINT:
			return out if out.size() == 5 and out[1] >= 0 and out[1] < PRINTS.size() and Rect2(0, 0, SandRelief.W * 2, SandRelief.H * 2).has_point(Vector2(out[2], out[3])) else []
		FEET:
			return out if all and out.size() == 6 and out[3] >= 20 and out[4] >= 20 else []
		RING:
			return [RING, out[1], out[2], clampi(out[3], 10, 200), clampi(out[4], 1, 12)] if all and out.size() == 5 else []
	return []


func heard(id: String, with: Dictionary) -> void:
	if not _may_share():
		return
	var away: bool = game.together.away.on()
	var is_host: bool = away and game.together.party != null and id == game.together.party.host
	if with.get("all") is Array:
		if is_host:
			_theirs = {"stop": _stop(), "at": game.clock.now(), "lines": with.all.slice(0, 2000).map(fit.bind(true)).filter(func(l: Array) -> bool: return not l.is_empty()), "things": {}}
			for i in _things.size():
				if with.get("things") is Dictionary and Friends.is_point(with.things.get(str(i)), 3):
					_theirs.things[str(i)] = _fit_thing(with.things[str(i)])
			_before = not _theirs.lines.is_empty()
			begin()
		return
	if _place == "" or game.together.place_of(id) != Together.BEACH and not is_host:
		return
	if with.get("v") is bool:
		if away or not game.together.away.on() and (on or not kept().get("lines", []).is_empty()):
			let_wave(id)
	elif with.has("l"):
		var line := fit(with.l, is_host)
		if line.is_empty() or _wave >= 0.0:
			return
		var had: bool = _others.has(id) and not _others[id].line.is_empty()
		if line[0] == LINE and had:
			_go_on(id, true)
		else:
			_press_in(line)
		_keep_line(line, id)
	elif with.get("p") is Array and _others.has(id):
		var one: Dictionary = _others[id]
		if with.p.size() % 3 != 0 or with.p.size() > 180 or not with.p.all(Friends.is_number) or _wave >= 0.0:
			return
		if Friends.yes(with.get("new")):
			_go_on(id, true)
			relief.turn_to(id)
			relief.begin()
		elif one.line.is_empty():
			return
		for i in range(0, with.p.size(), 3):
			if one.line.size() < 2000:
				one.line.append(Vector3(clampf(Friends.number(with.p[i]) * 0.5, EDGE, SandRelief.W - EDGE), clampf(Friends.number(with.p[i + 1]) * 0.5, EDGE, SandRelief.H - EDGE), clampf(Friends.number(with.p[i + 2]) * 0.25, 1.0, 8.0)))
		_go_on(id, false)
	elif with.has("t") and Friends.is_point(with.get("at"), 3):
		var i := Friends.whole(with.t, -1)
		if i >= 0 and i < _things.size() and not (_hold == "thing" and _thing == i):
			kept().get_or_add("things", {})[str(i)] = _fit_thing(with.at)
			game.sim.dirty = true
			_pressed_in = _all_of_it()
			_lift[i] = 0.8


static func _fit_thing(at: Array) -> Array:
	return [clampi(Friends.whole(at[0]), -40, int(SIZE.x * PER * 2.0) + 40), clampi(Friends.whole(at[1]), -150, int(SEA * PER * 2.0)), clampi(Friends.whole(at[2]), -700, 700)]


## Presses in what is new of a friend's line, and with `ends` all of it.
func _go_on(id: String, ends: bool) -> void:
	var one: Dictionary = _others[id]
	var line: PackedVector3Array = one.line
	if line.is_empty():
		return
	relief.turn_to(id)
	if ends and line.size() == 1:
		relief.press(line[0], line[0])
		relief.crumbs(line[0], line[0], 0.9)
	while one.pressed < line.size() - (1 if ends else 2):
		relief.curve(line, one.pressed)
		one.pressed += 1
	one.pen = Vector2(line[-1].x, line[-1].y)
	one.rest = 0.0
	if ends:
		one.line = PackedVector3Array()
		one.pressed = 0


## Their stick, where their line has got to. It lies down with the player's own when they stop for a while.
func beside(id: String, _guest: Company.Guest, dt: float) -> void:
	if not _others.has(id) or _place == "":
		return
	var one: Dictionary = _others[id]
	one.rest += dt
	one.held = move_toward(one.held, float(one.rest < 1.8 and _wave < 0.0), dt * 3.0)
	one.stick.visible = one.held > 0.0
	if not one.stick.visible:
		return
	var to := _on_sand(one.pen / PER, -0.018 if not one.line.is_empty() else 0.06)
	one.tip = to if one.tip == Vector3.ZERO or one.held < 0.1 else one.tip.lerp(to, 1.0 - exp(-dt * 12.0))
	var dir := Vector3(0.42, 1.0, -0.46).normalized()
	var side := dir.cross(Vector3(0, 0, 1)).normalized()
	one.stick.basis = Basis(side, dir, side.cross(dir)).scaled(Vector3.ONE * maxf(0.02, smoothstep(0.0, 1.0, one.held)))
	one.stick.position = one.tip
