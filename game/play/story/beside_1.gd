extends StoryPart
## What Mr Dace's and Fitch's story needs in code (data/story/beside_1.json): a rod, a tape, a page, a bottle, a chair to turn, a seat
## to leave and a pen. Who is on which beach, and where the seat stands, is in core/chairs.gd. world/rack_view.gd draws the deck and
## what is on it. Each of these may be left in the middle: what was done counts, and it goes on from there.

const ROD := "chairs_rod"
const TAPE := "chairs_tape"
const POST := "chairs_post"
const EDGE := Vector3(20.35, 0, 5.90)  ## Where the player sits down beside him, on the edge of the deck towards the sea, in the landing's space.
const FLOATS := Vector3(17.2, 0.02, 13.5)  ## Where the float lies,
const POSTED := Vector3(17.4, 0.02, 13.0)  ## where the bottle comes down,
const BACK := Vector3(18.6, 0.06, 7.7)  ## and where it comes back to.
const AWAY := Vector3(20.5, 0.02, 30.0)
const LAMP := Vector3(18.25, 0.0, 3.85)  ## Where the lantern stands of an evening.
const FAR := 9.0  ## Metres from the deck at which nobody is looking at a seat on it.
const SPOTS := [Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(0.05, 1.08), Vector2(-1.02, 0.1)]  ## On the deck, from the middle of his chair.
const TIES := 20  ## Pieces the tape is drawn in.

var _rod: Node3D
var _line: Node3D
var _float: Node3D
var _catch: Node3D
var _bite := Bite.new(_nudged)
var _hooked := false
var _pulled := false
var _bottle: Node3D
var _again := false
var _tape: MeshInstance3D
var _taped := PackedVector3Array()
var _taut := 0.0
var _lamp: Node3D
var _look_in := 0.0
var _looked := true  ## The seat has been in sight since it last moved.
var _clock := 0.0
var buns: StoryPart  ## Hetty's half of it.


func _init(main: Node) -> void:
	super(main)
	buns = preload("res://play/story/beside_1_buns.gd").new(main)
	add_child(buns)


func arrives(place: String) -> void:
	buns.arrives(place)


func node_of(who: String) -> Node3D:
	return buns.node_of(who)


func about() -> Array:
	return buns.about()


func bakes_loaf() -> bool:
	return await buns.bakes_loaf()


func _words() -> Dictionary:
	return StoryJobs.words().beside_1


## Long Sand, while the player is on it, or null.
func _beach() -> Shore:
	var on: bool = game.shore != null and game.shore.place == "long_sand" and not game.together.away.on()
	return game.shore if on else null


func _him(shore: Shore) -> PersonModel:
	var he: Variant = shore.people.get("holiday") if shore else null
	return he if is_instance_valid(he) and he.action == "sit" else null


func _deck_y(shore: Shore) -> float:
	return shore.at(Deck.TILE).y


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func step(dt: float) -> void:
	_clock += dt
	buns.step(dt)
	if is_instance_valid(_float):
		_fish(dt)
	_hold_tape(dt)
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.5
	_light()
	_looks_away()


# --- The rod --------------------------------------------------------------------------------------------------------


## The player sits down on the edge, he holds the rod without looking, and whoever bites is drawn in with a touch. Three times.
func fishes() -> bool:
	var shore := _beach()
	var he := _him(shore)
	if he == null:
		return false
	var y := _deck_y(shore)
	game.walker.go([Vector2i(28, 13)] as Array[Vector2i], false)
	for i in 60:
		await _wait(0.2)
		if not game.walker.is_walking():
			break
	if _beach() != shore or not is_instance_valid(he) or game.walker.tile not in RackView.deck_tiles():
		return false
	game.walker.take_seat(Transform3D(Basis(Vector3.UP, 0.0), EDGE + Vector3(0, y - Ashore.LOG_SEAT, 0)), "sit")
	await _wait(0.8)
	_rod = game.look.put_mesh(FishingModels.rod(), shore)
	_line = game.look.put_mesh(SeaCupModels.string(), shore, Vector3.ZERO, false)
	_float = game.look.put_mesh(FishingModels.float_(), shore, Vector3.ZERO, false)
	_float.position = FLOATS
	_float.scale = Vector3.ONE * 1.5  # It lies a good way out.
	var whole := true
	while whole:
		whole = await _one_bite(shore, he)
		if whole and StoryJobs.count(game.sim, ROD) + 1 >= StoryJobs.need(StoryJobs.by_id(ROD)):
			break
		if whole:
			StoryJobs.do(game.sim, ROD, -1, game.clock.now())
			game.save()
	for node: Variant in [_rod, _line, _float, _catch]:
		if is_instance_valid(node):
			node.queue_free()
	_bite.stop()
	_hooked = false
	return whole


func _sits() -> bool:
	return _beach() != null and game.walker._seated


## Where the button for a bite lies: by the float, or by the player if the view is turned so that the float is off the screen.
func _bites_at(shore: Shore) -> Vector3:
	var at := shore.to_global(EDGE.lerp(FLOATS, 0.7) + Vector3(0, 0.3, 0))
	var seen: bool = not game.view.is_position_behind(at) and game.arrange._room().has_point(game.view.unproject_position(at))
	return at if seen else game.person.global_position + Vector3(0, 0.8, 0)


func _one_bite(shore: Shore, he: PersonModel) -> bool:
	_hooked = false
	_pulled = false
	game.sound.effect("plop", 1.2, 0.6)
	_bite.begin(1.2)
	while not _pulled:
		await get_tree().process_frame
		if not _sits() or not is_instance_valid(he):
			return false
		if _hooked and not game.wild._is_shown() and game.hud.toast_text() == "":
			game.wild.ask(shore, _bites_at.bind(shore), [["take", _words().pull, _pull]])
	game.wild.leave()
	game.sound.effect("splash" if game.sound.has("splash") else "plop", 0.9, 0.7)
	var which := StoryJobs.count(game.sim, ROD)
	_catch = _caught(which, shore)
	var from: Vector3 = _float.position
	var to := he.position + Basis(Vector3.UP, he.rotation.y) * Vector3(-0.52, 0.86, 0.36)  # Beside his face, where both of them can have a look.
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		if is_instance_valid(_catch):
			_catch.position = from.lerp(to, k) + Vector3(0, 1.1 * sin(k * PI), 0), 0.0, 1.0, 0.9)
	await t.finished
	if not is_instance_valid(_catch):
		return false
	he.look_at_point(shore.to_global(to), 6.0)
	var said := [false]
	game.story_play._talk("holiday", he, [str(_words().catches[mini(which, 2)])], func() -> void: said[0] = true)
	while not said[0] and is_instance_valid(_catch) and _sits():
		await get_tree().process_frame
	if not is_instance_valid(_catch):
		return false
	if which < 2:  # Back where it was. This rod has no bucket.
		var home_ := create_tween()
		home_.tween_method(func(k: float) -> void:
			if is_instance_valid(_catch):
				_catch.position = to.lerp(from - Vector3(0, 0.3, 0), k) + Vector3(0, 0.9 * sin(k * PI), 0), 0.0, 1.0, 0.8)
		await home_.finished
		game.sound.effect("plop", 0.8, 0.7)
	if is_instance_valid(_catch):
		_catch.queue_free()
	return true


func _caught(which: int, shore: Shore) -> Node3D:
	if which >= 2:
		if "boot" not in Tides.met(game.sim):
			var boot: Node3D = game.look.put_mesh(TideModels.find("boot"), shore)
			boot.scale = Vector3.ONE * 0.8
			return boot
		var m := MeshKit.new(13)
		_tiny_crab(m)
		return game.look.put(m, shore)
	var light: String = game.light_now()
	var can := Fishing.all().filter(func(id: String) -> bool: return Fishing.fits(id, "long_sand", light) and Fishing.longest(id) < 45.0)
	var id: String = can[(which * 5 + 2) % can.size()]
	var fish := Animal.make(game.look, id)
	fish.scale = Vector3.ONE * 0.42 / FishKit.UNIT
	fish.rotation.y = _him(shore).rotation.y + PI * 0.5 if _him(shore) else 0.0  # Side on to whoever looks.
	shore.add_child(fish)
	fish.play("held")
	return fish


## As small as they come, with the float in both claws.
static func _tiny_crab(m: MeshKit) -> void:
	var red := Color("d9694a")
	m.ball(Vector3(0, 0, 0), Vector3(0.075, 0.045, 0.058), red, 12, 7)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.05, 0.01, 0.03), Vector3(s * 0.10, 0.03, 0.08), Vector3(s * 0.04, 0.05, 0.115)], [0.013, 0.015, 0.020], red.lightened(0.1), 6, 4)
		m.tube([Vector3(s * 0.022, 0.035, 0.035), Vector3(s * 0.026, 0.085, 0.045)], [0.006, 0.006], red, 5, 2)
		m.ball(Vector3(s * 0.026, 0.092, 0.047), Vector3.ONE * 0.013, Color("2a2230"), 7, 5)
		for i in 3:
			m.tube([Vector3(s * 0.05, -0.01, -0.035 + i * 0.03), Vector3(s * 0.115, 0.01, -0.05 + i * 0.035), Vector3(s * 0.135, -0.05, -0.055 + i * 0.04)], [0.008, 0.008, 0.005], red.darkened(0.1), 5, 3)
	m.ball(Vector3(0, 0.055, 0.125), Vector3(0.040, 0.050, 0.040), SeaCupModels.BRICK, 9, 7)


func _nudged(how_hard: float) -> void:
	game.buzz(0.3 + 0.7 * how_hard)
	game.sound.effect("plop", 0.75 if how_hard == 1.0 else 1.5, 0.6 if how_hard == 1.0 else 0.2)
	if how_hard == 1.0:
		_hooked = true


func _pull() -> void:
	if _hooked:
		_pulled = true


## The float bobs, dips and, once somebody is on the line, stays down for as long as it takes.
func _fish(dt: float) -> void:
	var shore := _beach()
	var he := _him(shore)
	if he == null or _float.get_parent() != shore:
		return
	if not _hooked:
		_bite.step(dt)
	else:
		_bite.dip = lerpf(_bite.dip, 0.5 + 0.2 * sin(_clock * 2.6), 1.0 - exp(-dt * 6.0))
	var bob := 0.0 if game.view.still else 0.018 * sin(_clock * 1.7)
	var held: bool = is_instance_valid(_catch) and not _catch.is_queued_for_deletion()
	_float.visible = not held
	_line.visible = not held
	_float.position = FLOATS + Vector3(0, bob - 0.16 * _bite.dip, 0)
	var hand := he.position + Vector3(-0.30, 0.78, 0.42)
	var way := FLOATS - hand
	_rod.transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, -0.42 + 0.20 * _bite.dip), hand)
	_stretch(_line, _rod.transform * FishingModels.TIP, _float.position + Vector3(0, 0.17, 0))


static func _stretch(line: Node3D, top: Vector3, low: Vector3) -> void:
	var way := top - low
	line.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(0.45, way.length(), 0.45)), low)


# --- The tape -------------------------------------------------------------------------------------------------------


func _has_tape() -> bool:
	return Story.on and _beach() != null and StoryJobs.is_open(game.sim, StoryJobs.by_id(TAPE)) and is_instance_valid(game.shore.people.get("mapmaker"))


## One end is with Fitch, who knows where that is. The player has the other, wherever they walk.
func _hold_tape(dt: float) -> void:
	if not _has_tape():
		if is_instance_valid(_tape):
			_tape.queue_free()
			_tape = null
		return
	var shore: Shore = game.shore
	if not is_instance_valid(_tape) or _tape.get_parent() != shore:
		_tape = MeshInstance3D.new()
		_tape.material_override = game.look.paint
		_tape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_tape.set_meta("no_shadow", true)
		shore.add_child(_tape)
		_taped.clear()
	_taut = move_toward(_taut, float(game.person.action == "give"), dt * 2.5)
	var into := shore.global_transform.affine_inverse()
	var fitch: Node3D = shore.people.mapmaker
	var a := fitch.position + Basis(Vector3.UP, fitch.rotation.y) * Vector3(0.24, 0.88, 0.40)
	var b: Vector3 = into * game.person.hand(1.0)
	var points := PackedVector3Array()
	for i in TIES + 1:
		var k := float(i) / TIES
		var p := a.lerp(b, k)
		var ground := shore.floor_at(p.x, p.z) + 0.04
		var sag := minf(0.9, a.distance_to(b) * 0.16) * sin(k * PI)
		p.y = maxf(ground, p.y - sag * lerpf(3.0, 0.35, _taut))  # It lies on the sand between them until it is pulled.
		points.append(p)
	if _taped.size() == points.size() and range(points.size()).all(func(i: int) -> bool: return _taped[i].distance_to(points[i]) < 0.004):
		return
	_taped = points
	var side := (b - a).cross(Vector3.UP).normalized() * 0.032
	var m := MeshKit.new(15)
	m.stuff = "cloth"
	for up: bool in [true, false]:
		m.surf(1, TIES, func(u: float, v: float) -> Vector3: return points[roundi(v * TIES)] + side * (1.0 - 2.0 * u), Color("f2cf66"), false, up)
	_tape.mesh = m.mesh()


## Holding still for as long as he needs to read it.
func holds_tape() -> bool:
	var shore := _beach()
	var which: int = game.story_play.spot
	if shore == null or not is_instance_valid(shore.people.get("mapmaker")):
		game.hud.say(_words().no_fitch, 5.0)
		return false
	game.person.look_at_point(shore.people.mapmaker.global_position + Vector3(0, 1.0, 0), 2.5)
	game.person.action = "give"
	game.sound.effect("rope", 1.3, 0.5)
	await _wait(1.9)
	if _beach() != shore:
		return false
	game.story_play.say_all(_words().calls[which])
	await _wait(0.8)
	if game.person.action == "give":
		game.person.action = ""
	return true


# --- Page four ------------------------------------------------------------------------------------------------------


func reads_page() -> bool:
	game.person.action = "pick"
	game.sound.effect("page", 1.0, 0.8)
	await _wait(0.6)
	if game.person.action == "pick":
		game.person.action = ""
	game.hud.open_talk(_words().paper, _words().page, game.hud.close)
	while game.hud.is_open():
		await get_tree().process_frame
	return true


# --- The bottle -----------------------------------------------------------------------------------------------------


func throws() -> bool:
	var shore := _beach()
	if shore == null:
		return false
	var stand := Vector2i(26, 13)
	game.walker.go([stand] as Array[Vector2i], false)
	for i in 60:
		await _wait(0.2)
		if not game.walker.is_walking():
			break
	if _beach() != shore or game.walker.tile != stand:
		return false
	_bottle = game.look.put_mesh(TideModels.find("bottle"), shore)
	_bottle.scale = Vector3.ONE * 0.8
	_bottle.visible = false
	while true:
		if not await _one_throw(shore):
			break
		var n := StoryJobs.count(game.sim, POST) + 1
		if n >= StoryJobs.need(StoryJobs.by_id(POST)):
			_drifts_off()
			return true
		StoryJobs.do(game.sim, POST, -1, game.clock.now())
		game.save()
		if not await _comes_back(shore):
			break
	if is_instance_valid(_bottle):
		_bottle.queue_free()
	return false


func _one_throw(shore: Shore) -> bool:
	var person: PersonModel = game.person
	person.look_at_point(shore.to_global(POSTED), 2.0)
	var way: Vector3 = shore.to_global(POSTED) - person.global_position
	person.rotation.y = atan2(way.x, way.z)
	person.action = "throw"
	await _wait(0.46)
	if _beach() != shore:
		return false
	var from: Vector3 = shore.to_local(person.global_position) + Vector3(0.2, 1.1, 0.3)
	_bottle.visible = true
	game.sound.effect("cloth", 1.4, 0.4)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		if is_instance_valid(_bottle):
			_bottle.position = from.lerp(POSTED, k) + Vector3(0, 1.5 * sin(k * PI), 0)
			_bottle.rotation = Vector3(k * TAU * (0.0 if game.view.still else 1.0), 0.6, 0), 0.0, 1.0, 0.95)
	await t.finished
	if person.action == "throw":
		person.action = ""
	game.sound.effect("plop", 0.8, 0.8)
	await _wait(1.0)
	return _beach() == shore and is_instance_valid(_bottle)


func _comes_back(shore: Shore) -> bool:
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		if is_instance_valid(_bottle):
			_bottle.position = POSTED.lerp(BACK, k) + Vector3(0, 0.05 * sin(_clock * 2.2) * (1.0 - k), 0)
			_bottle.rotation = Vector3(0.15 * sin(_clock * 1.7), 0.6 + k, 0.12 * sin(_clock * 1.3)), 0.0, 1.0, 3.4).set_trans(Tween.TRANS_SINE)
	await t.finished
	if _beach() != shore:
		return false
	game.sound.effect("water", 1.0, 0.4)
	_again = false
	while not _again:
		await get_tree().process_frame
		if _beach() != shore or not is_instance_valid(_bottle) or game.person.position.distance_to(BACK) > FAR:
			return false
		if not game.wild._is_shown() and not game.hud.is_open():
			game.wild.ask(shore, func() -> Vector3: return shore.to_global(BACK + Vector3(0, 0.35, 0)), [["take", _words().again, func() -> void: _again = true]])
	_bottle.visible = false
	return true


func _drifts_off() -> void:
	var gone := _bottle
	_bottle = null
	var t := gone.create_tween()
	t.tween_method(func(k: float) -> void:
		gone.position = POSTED.lerp(AWAY, k) + Vector3(0, 0.05 * sin(k * 40.0), 0)
		gone.rotation = Vector3(0.15 * sin(k * 31.0), 0.6, 0.12 * sin(k * 23.0)), 0.0, 1.0, 26.0)
	t.tween_property(gone, "scale", Vector3.ONE * 0.01, 1.0)
	t.tween_callback(gone.queue_free)


# --- Turning round --------------------------------------------------------------------------------------------------


func turns_chair() -> bool:
	var shore := _beach()
	var he := _him(shore)
	if he == null:
		return false
	game.person.action = "pat"
	game.sound.effect("knock", 0.7, 0.6)
	var from: float = he.rotation.y
	var to := -0.25
	var middle := shore.at(Deck.TILE)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		if not is_instance_valid(he) or not is_instance_valid(shore):
			return
		he.rotation.y = lerp_angle(from, to, k)
		he.position = middle + Basis(Vector3.UP, he.rotation.y) * Vector3(0, -0.02, 0.06)
		var view := RackView.of(shore)
		if view and not view.chairs.is_empty() and is_instance_valid(view.chairs[0]):
			view.chairs[0].rotation.y = he.rotation.y, 0.0, 1.0, 0.1 if game.view.still else 2.4).set_trans(Tween.TRANS_SINE)
	await t.finished
	if game.person.action == "pat":
		game.person.action = ""
	if not is_instance_valid(shore) or _beach() != shore:
		return false
	return true


# --- A seat somebody forgot -----------------------------------------------------------------------------------------


func leaves_seat() -> bool:
	var shore := _beach()
	var can := Chairs.in_bag(game.sim)
	if shore == null or can.is_empty():
		return false
	var pick := [can[0]]
	if can.size() > 1:
		pick[0] = null
		game.hud.open_choice(_words().which, can.slice(0, 5).map(func(one: Array) -> Array: return [Sayings.capital(game.content.name_of(one[0])), func() -> void:
			pick[0] = one
			game.hud.close()]), game.hud.close)
		while game.hud.is_open():
			await get_tree().process_frame
	if pick[0] == null or _beach() != shore:
		return false
	var at := [0]
	var said := [""]
	var seat: Node3D = game.look.put_mesh(ObjectModels.whole(pick[0][0], str(pick[0][1]) if pick[0][1] != null else ""), shore)
	var middle := shore.at(Deck.TILE)
	var put := func() -> void:
		seat.position = middle + Vector3(SPOTS[at[0]].x, 0, SPOTS[at[0]].y)
		game.sound.play("place")
	put.call()
	while said[0] != "leave":
		await get_tree().process_frame
		if _beach() != shore or game.person.position.distance_to(middle) > FAR:
			seat.queue_free()
			return false
		if said[0] == "move":
			said[0] = ""
			at[0] = (at[0] + 1) % SPOTS.size()
			put.call()
		if not game.wild._is_shown() and not game.hud.is_open():
			game.wild.ask(shore, func() -> Vector3: return shore.to_global(middle + Vector3(SPOTS[at[0]].x, 0.9, SPOTS[at[0]].y)), [["put", _words().move, func() -> void: said[0] = "move"], ["keep", _words().leave, func() -> void: said[0] = "leave"]])
	seat.queue_free()
	Chairs.chosen = pick[0][0]
	Chairs.chosen_at = SPOTS[at[0]]
	return true


func did(job: String) -> void:
	if job == "chairs_seat":
		_looked = true
	if job in ["chairs_seat", "chairs_turn"]:
		_show_deck.call_deferred()  # Once what was said at the end of it is kept.


func _show_deck() -> void:
	var shore := _beach()
	if shore:
		RackView.of(shore).show_all(game.sim)


## Nobody sees it move. Whenever somebody has gone off, or looked the other way for a while, it stands a hand nearer.
func _looks_away() -> void:
	if not Story.on or Chairs.seat(game.sim).is_empty() or Favours.is_told(game.sim, "m_chairs_two"):
		return
	var shore := _beach()
	var far := true
	if shore:
		far = game.person.position.distance_to(shore.at(Deck.TILE)) > FAR
	if not far:
		_looked = true
	elif _looked:
		_looked = false
		Chairs.moves(game.sim)
		if shore:
			RackView.of(shore).show_all(game.sim)
		game.save()


# --- The pen --------------------------------------------------------------------------------------------------------


func inks() -> bool:
	var page := InkPage.new(_words().ink, _words().pen_down, game.hud._safe)
	var ended := [""]
	page.finished.connect(func() -> void: ended[0] = "done")
	page.put_down.connect(func() -> void: ended[0] = "out")
	game.hud.hush()
	game.hud.show_page(page)
	game.sound.effect("page", 1.0, 0.8)
	while ended[0] == "" and is_instance_valid(page) and game.shore != null:
		await get_tree().process_frame
	if is_instance_valid(page):
		page.queue_free()
	return ended[0] == "done"


# --- Afterwards -----------------------------------------------------------------------------------------------------


func _is_over() -> bool:
	return Story.on and Favours.is_told(game.sim, "m_chairs_ink")


## A lantern on the corner of the deck, of an evening.
func _light() -> void:
	var shore := _beach()
	var wanted: bool = shore != null and _is_over() and Deck.is_up(game.sim) and game.light_now() in ["dusk", "night"]
	if is_instance_valid(_lamp) and (not wanted or _lamp.get_parent() != shore):
		_lamp.queue_free()
		_lamp = null
	if wanted and not is_instance_valid(_lamp):
		var m := MeshKit.new(14)
		FolkThings.lantern(m)
		_lamp = game.look.put(m, shore, LAMP + Vector3(0, _deck_y(shore) + 0.31, 0))


func _edge_spot(shore: Shore) -> Vector3:
	return Vector3(18.55, _deck_y(shore), EDGE.z)


## There is room for a third, on the edge beside them.
func gap(at: Vector2) -> float:
	var shore := _beach()
	if shore == null:
		return buns.gap(at)
	if _hooked and is_instance_valid(_float):
		var on_it: float = game.screen_gap(shore.to_global(FLOATS), at)
		return on_it * 0.5 if on_it < game.REACH * 2.0 else INF
	if not _is_over() or not Deck.is_up(game.sim):
		return INF
	var near: float = game.screen_gap(shore.to_global(_edge_spot(shore)), at)
	return near if near < game.REACH else INF


func tap(at: Vector2) -> void:
	var shore := _beach()
	if shore == null:
		buns.tap(at)
		return
	if _hooked:
		_pull()
		return
	game.sound.play("step")
	game.walker.go([Vector2i(26, 13)] as Array[Vector2i], false, func() -> void:
		if _beach() == shore:
			game.walker.take_seat(Transform3D(Basis.IDENTITY, _edge_spot(shore) - Vector3(0, Ashore.LOG_SEAT, 0)), "sit"))
