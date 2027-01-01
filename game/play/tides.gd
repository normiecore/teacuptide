class_name Tideline
extends Node
## What the tide has brought today: a thing lying on the beach, something out at sea, or a visitor in the garden.
## Which one it is, and what it leaves behind, is in core/tides.gd. What each looks like is in look/models/tide_models.gd.

const CALM := 10.0  ## Quiet seconds at home before something comes by, so it never talks over anything else.
const FLOATS := {"dolphins": 27.0, "jellyfish": 130.0, "flying_fish": 24.0, "paper_boats": 120.0, "falling_stars": 42.0, "rainbow": 80.0}  ## How long each sight lasts.
const HIGH := ["falling_stars", "rainbow"]  ## Seen above the horizon.
const STAYS := ["sandcastle", "footprints", "starfish", "picnic", "fleet", "jar", "clock", "drawing"]  ## Not taken away when they have been looked at.
const SOLID := ["crate", "sandcastle", "picnic"]
const BELLS := 110
const DROPS := 30
const PELICAN_STAYS := 240.0

var game: Node
var page: TidePage
var sea_glow := Vector3.ZERO  ## Light in the water: x, z and strength.
var _find: Node3D  ## What lies on the beach.
var _find_id := ""
var _find_tile := Vector2i(-99, 0)
var _beach: Shore
var _laid := ""  ## Which stop and which tide the beach was last looked over for.
var _busy := false
var _calm := 0.0
var _sight := ""
var _t := -1.0
var _middle := Vector3.ZERO
var _along := Vector3.ZERO  ## The way things go past.
var _out := Vector3.ZERO  ## Away from the island.
var _things: Array[Node3D] = []
var _turned := false
var _back := {}  ## Where the view was before it turned to look.
var _drops: MultiMeshInstance3D
var _drop := PackedVector4Array()  ## Each drop's start and age.
var _next_drop := 0
var _wet := {}
var _butterflies: Node3D
var _flights := []
var _shooed := -9.0
var _pelican: Animal
var _pelican_at := Vector2i(-99, 0)
var _pelican_from := Vector3.ZERO
var _pelican_to := Vector3.ZERO
var _pelican_t := 0.0
var _pelican_way := ""  ## "in", "stay", "hop" or "out".
var _stayed := 0.0
var _met := 0
static var _seen_through: StandardMaterial3D


func _init(main: Node) -> void:
	game = main


func build() -> void:
	var dot := SphereMesh.new()
	dot.radius = 0.12
	dot.height = 0.24
	dot.radial_segments = 6
	dot.rings = 3
	_drops = _many(dot, DROPS, Color("eefaff"))
	_drops.visible = false
	for i in DROPS:
		_drop.append(Vector4(0, 0, 0, 9.0))


## A new visit, or another home.
func begin() -> void:
	_clear_find()
	_laid = ""
	_calm = 0.0
	_met += 1  # Nothing more is said about what came by before.
	_end_sight()
	for guest: Variant in [_butterflies, _pelican]:
		if is_instance_valid(guest):
			guest.queue_free()
	_butterflies = null
	_pelican = null


func step(dt: float) -> void:
	_look_over_beach()
	_catch_light()
	_wait_for_calm(dt)
	if _t >= 0.0:
		_t += dt
		_run(dt)
		if _t > FLOATS[_sight]:
			_end_sight()
	_splashes(dt)
	if is_instance_valid(_butterflies):
		_flutter(dt)
	if is_instance_valid(_pelican):
		_step_pelican(dt)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _said(id: String) -> Dictionary:
	return game.words.tides[id]


# --- On the beach ---------------------------------------------------------------------------------------------------


func _clear_find() -> void:
	if is_instance_valid(_beach) and _find_id in SOLID:
		_beach._blocked.erase(_find_tile)
	if is_instance_valid(_find):
		_find.queue_free()
	_find = null
	_find_id = ""
	_find_tile = Vector2i(-99, 0)


## Lays out what is waiting, once for each stop. It stays put until the crab has moved on.
func _look_over_beach() -> void:
	var sim: Sim = game.sim
	if _busy or sim.is_walking() or game.is_coming_in():
		return
	# Not by when it was drawn, which moves a little each time the phone sets its clock right.
	var stop := "%s %s %s" % [sim.state.crab.place, sim.state.crab.walks, Tides.of(sim).now]
	if stop == _laid:
		# Whoever moves in on that spot was not to know.
		if is_instance_valid(_find) and Tides.waiting(sim, "find") != "" and _on_a_shell(_find_tile):
			_laid = ""
		return
	_clear_find()
	_laid = stop
	var id := Tides.waiting(sim, "find")
	if id == "":
		return
	_beach = game.ashore.land()
	var tile := _spot(_beach, id)
	if tile.x < 0:
		return
	_find_id = id
	_find_tile = tile
	_find = Node3D.new()
	_beach.add_child(_find)
	_find.position = _beach.at(tile)
	if id == "hatchlings":
		for i in 5:
			var one: Node3D = game.look.put_mesh(TideModels.find(id), _find, Vector3([0.0, 0.34, -0.36, 0.16, -0.20][i], 0, [0.0, 0.18, 0.12, -0.34, -0.30][i]))
			Gather.edge(one, game.look)
			one.rotation.y = i * 1.3
	else:
		var laid: MeshInstance3D = game.look.put_mesh(TideModels.find(id), _find)
		if id not in TideModels.DRAWN:
			Gather.edge(laid, game.look)
		_find.rotation.y = 0.5 * sin(hash(stop) % 100)
	var star := Shore._star()
	star.position = Vector3(0, 0.42, 0)
	star.visible = false
	_find.add_child(star)
	if id in SOLID:
		_beach._blocked[tile] = true
	if game.shore == null:
		for node: GeometryInstance3D in _find.find_children("*", "GeometryInstance3D", true, false):
			game.look.set_far(node)


func _on_a_shell(tile: Vector2i) -> bool:
	return game.crabs.lying_at().any(func(t: Vector2i) -> bool: return (t - tile).length_squared() <= 2)


## Somewhere open near where the player steps ashore, the same for the whole of a stop.
func _spot(beach: Shore, id: String) -> Vector2i:
	var free := CrabPlay.free_spots(beach) + CrabPlay.free_spots(beach, 0.6, 14)
	var open := []
	for fits: Callable in [_roomy, _can_pass] if id in SOLID else [func(_beach_there: Shore, _tile: Vector2i) -> bool: return true]:
		for near: Array in free:  # Close by first, further along if that is full.
			if open.is_empty():
				open = near.filter(func(t: Vector2i) -> bool: return not _on_a_shell(t) and fits.call(beach, t))
	return open[hash("%s %s" % [_laid, id]) % open.size()] if not open.is_empty() else Vector2i(-99, 0)


## The same for something else, which never lies where the tide's find is.
func spot_for(beach: Shore, what: String) -> Vector2i:
	for i in 5:
		var tile := _spot(beach, "%s %d" % [what, i])
		if tile.x < 0 or _beach != beach or (tile - _find_tile).length_squared() > 2:
			return tile
	return Vector2i(-99, 0)


func _roomy(beach: Shore, tile: Vector2i) -> bool:
	for x in range(-1, 2):
		for y in range(-1, 2):
			if not beach.can_walk(tile + Vector2i(x, y)):
				return false
	return true


## Whether every side of it can still be walked to with something solid there.
func _can_pass(beach: Shore, tile: Vector2i) -> bool:
	var reached := {}
	var on_foot := Walker.new(null)
	on_foot._middle = beach.at
	on_foot._open = beach.can_walk
	on_foot.find_path(beach.spot("entry"), {}, {tile: true}, reached)
	return CrabPlay.PLACES.all(func(d: Vector2i) -> bool: return reached.has(tile + d))


func _catch_light() -> void:
	if not is_instance_valid(_find) or not _find.has_node("star"):
		return
	var star: Node3D = _find.get_node("star")
	var s := (fposmod(game.time() + 1.7, 3.4) - 1.1) / 0.85
	star.visible = s > 0.0 and s < 1.0 and not _busy and Tides.waiting(game.sim, "find") != ""
	if game.nipper.asks_for("tide") and not _busy and Tides.waiting(game.sim, "find") != "":
		game.nipper.shine(star)
	elif star.visible:
		star.scale = Vector3.ONE * maxf(0.01, sin(s * PI))
	if _find_id == "hatchlings" and not _busy:
		for i in 5:
			(_find.get_child(i) as Node3D).rotation.y += 0.006 * sin(game.time() * (2.0 + i) + i)


## Where it lies, for Nipper.
func tile() -> Vector2i:
	return _find_tile if is_instance_valid(_find) else Vector2i(-99, 0)


## How far a touch is from it, or INF when it is too far or there is nothing.
func gap(at: Vector2) -> float:
	if not is_instance_valid(_find) or _busy or game.shore == null or game.together.away.on():
		return INF
	var away: float = game.screen_gap(_find.global_position + Vector3(0, 0.18, 0), at)
	return away if away < game.REACH * 1.15 else INF


func tap_ashore(at: Vector2) -> bool:
	var away := gap(at)
	if away == INF or game.nipper.touched_by(at) and game.screen_gap(game.nipper.head(), at) < away:
		return false
	for part: Shore in game.shore.parts():
		for node: Node3D in part.pickup_nodes:
			if node.visible and game.screen_gap(node.global_position + Vector3(0, 0.15, 0), at) < away:
				return false
	game.sound.play("tap")
	game.walker.go([_find_tile] as Array[Vector2i], true, _reach)
	return true


func _reach() -> void:
	if _busy or not is_instance_valid(_find) or game.shore == null:
		return
	if Tides.waiting(game.sim, "find") == "":  # Looked at already, and still nice.
		var times := int(Tides.of(game.sim).times.get(_find_id, 1))
		var again: Array = _said(_find_id).again
		game.hud.say(_said(_find_id).first[0] if times < 2 else again[(times - 2) % again.size()], 5.0)  # As it lies there now.
		return
	_busy = true
	var looks_only := _find_id in ["footprints", "hatchlings", "starfish", "picnic", "fleet", "jar", "drawing"]
	if not looks_only:
		game.person.action = "pick"
	await _wait(0.45)
	if game.person.action == "pick":
		game.person.action = ""
	_busy = false
	if not is_instance_valid(_find) or game.shore == null:
		return
	var id := _find_id
	var got := Tides.meet(game.sim, game.clock.now())
	if got.is_empty():
		return
	game.sound.play("grow" if got.first else "pick")
	if got.first:
		game.crabs.sparkle(_find.global_position)
	if got.has("garment"):
		Wardrobe.wear(game.sim, int(got.garment_uid), game.clock.now())
		game.dressing.refresh()
	_leave(id)
	_tell(got)
	game.save()


## What becomes of it once it has been met.
func _leave(id: String) -> void:
	if id in STAYS:
		return
	var node := _find
	if id in SOLID:
		_beach._blocked.erase(_find_tile)
	_find = null
	if node.has_node("star"):
		node.get_node("star").queue_free()
	match id:
		"kite":
			_let_fly(node)
		"hatchlings":
			_to_the_sea(node, _beach)
		_:
			game.into_satchel(node, node.queue_free)


## Up, over the crab and away.
func _let_fly(kite: Node3D) -> void:
	var from := kite.global_position
	var out: Vector3 = Vector3(game.crab.position.x, 0, game.crab.position.z).normalized()
	game.sound.effect("cloth", 1.2, 0.8)
	var t := kite.create_tween()
	t.tween_method(func(k: float) -> void:
		kite.global_position = from + out * 46.0 * k * k + Vector3(1.6 * sin(k * 15.0) * k, 24.0 * pow(k, 0.8), 1.2 * sin(k * 11.0) * k)
		kite.rotation = Vector3(0.7 * smoothstep(0.0, 0.15, k), kite.rotation.y + 0.004, 0.35 * sin(k * 19.0)), 0.0, 1.0, 7.0)
	t.tween_property(kite, "scale", Vector3.ONE * 0.01, 0.4)
	t.tween_callback(kite.queue_free)


## One after another, straight down the sand.
func _to_the_sea(row: Node3D, beach: Shore) -> void:
	var start := row.position
	row.rotation = Vector3.ZERO
	for i in 5:
		var one: Node3D = row.get_child(i)
		var from := one.position
		var t := one.create_tween()
		t.tween_interval([0.2, 0.9, 1.4, 0.5, 3.4][i])
		t.tween_property(one, "rotation:y", 0.0, 0.5)
		t.tween_method(func(z: float) -> void:
			var at := start + from + Vector3(0, 0, z)
			var ground := Shore.tile_height(beach.place, Vector2i(roundi(at.x + 7.5), roundi(at.z + 7.5)))
			one.position = Vector3(from.x + 0.03 * sin(z * 14.0), lerpf(one.position.y, maxf(ground, -0.5) - start.y, 0.12), from.z + z)
			one.rotation.y = 0.16 * sin(z * 14.0), 0.0, 13.0, 13.0)
		t.tween_callback(one.hide)
	row.create_tween().tween_callback(row.queue_free).set_delay(19.0)


## Words for a meeting: a page to read the first time, a line in passing after that. Letters are always read.
func _tell(got: Dictionary) -> void:
	var said := _said(got.id)
	var gaps := {}
	if got.has("dish"):
		gaps.dish = Kitchen.about(got.dish).name.to_lower()
	if got.has("seed"):
		gaps.seed = game.content.name_of(got.seed).to_lower()
	var line: String = (said.first[0] if got.first else said.again[(int(got.time) - 1) % said.again.size()]).format(gaps)
	var lines := [line]
	if got.has("letter"):
		var letters: Array = game.words.tides.letters
		if int(got.letter) >= letters.size():
			lines.append(game.words.tides.old_letter)
		var answer := Tides.answer_to(game.sim, int(got.letter) - 1)
		if not answer.is_empty() and int(got.letter) < letters.size():
			lines.append(answer[1].format({"crab": game.crab_name()}))
		lines.append(letters[int(got.letter) % letters.size()])
	var first_ever: bool = Tides.met(game.sim).size() == 1 and got.first
	if got.first or got.has("letter"):
		var here: int = game.homes
		while here == game.homes and (game.hud.is_open() or game.hud.cloth.open or game.build.on):  # Opened while they bent down for it.
			await get_tree().process_frame
		if here != game.homes:
			return
		game.hud.open_talk(Tides.all()[got.id].name, lines, func() -> void:
			game.hud.close()
			_say_what_came(got)
			if got.has("garment") or got.has("keepsake") or got.has("letter"):
				game.hud.bump()
			if got.has("letter") and not Tides.replies(int(got.letter)).is_empty() and int(got.letter) < game.words.tides.letters.size():
				_offer_reply(int(got.letter)))
	else:
		game.hud.say(line, 5.5)
		_say_what_came(got)
	if first_ever:
		game.nipper.later(game.words.tides.nipper)


## What went into the satchel, by the names it has there, as with everything else that is picked up.
func _say_what_came(got: Dictionary) -> void:
	if got.has("materials"):
		game.hud.got(Satchel.list(got.materials))


## Whether a letter can still be answered: until the next one comes.
func can_reply(letter: int) -> bool:
	return letter + 1 == int(Tides.of(game.sim).letters) and not Tides.replies(letter).is_empty() and Tides.answer_to(game.sim, letter).is_empty()


## From the page of letters, for whoever closed the question or thought of something later.
func write_back(letter: int) -> void:
	game.crabs.close_book()
	if can_reply(letter):
		_offer_reply(letter)


## The bottle can go back with a note in it. P. answers in the next one.
func _offer_reply(letter: int) -> void:
	var options := []
	var could := Tides.replies(letter)
	for i in could.size():
		options.append([could[i][0].format({"crab": game.crab_name()}), func() -> void:
			game.hud.close()
			Tides.reply(game.sim, letter, i)
			game.sound.effect("page", 1.1, 0.5)
			game.hud.say(Sayings.turn(game.sim, "reply"), 5.5)
			game.save()])
	options.append(["Not this time", game.hud.close])
	game.hud.open_choice("Write back to P.?", options)


# --- Seen from home ---------------------------------------------------------------------------------------------------


## Something is out there to be watched.
func is_showing() -> bool:
	return _t >= 0.0


## Whether nothing else is going on.
func _is_quiet() -> bool:
	return (game.mode in [game.Mode.HOME, game.Mode.LOOKING] or game.mode == game.Mode.PROW and game.quiet.resting()) and (not game.travel.seated or game.quiet.resting()) and not game.hud.is_open() and not game.hud.cloth.open and not game.hud.building and not game.hands.busy() \
			and not game.postcards.is_open() and game._whale_t < 0.0 and not game.stories.is_showing() and game.stories.inside < 0 and not game.is_coming_in() \
			and game.hud.toast_text() == "" and not game.walker.is_walking() and game.person.action in ["", "sit", "floor", "lie"] and game.sim.seen("shore")


func _wait_for_calm(dt: float) -> void:
	if _t >= 0.0 or not _is_quiet():
		return
	Tides.send_for(game.sim, game.clock.now())
	var id := Tides.waiting(game.sim)
	if id == "" or Tides.kind_of(id) == "find":
		return
	# With another time of day chosen, what belongs to the night waits for a night to be seen by.
	var when: String = Tides.all()[id].get("when", "")
	if when != "" and (game.light_now() == "night") != (when == "night"):
		return
	var known: bool = id in Tides.met(game.sim)
	if not known and not game.quiet.is_watched():  # What is new waits until somebody looks.
		return
	_calm += dt
	if _calm < CALM or game.travel.untouched < 1.5 or not Tides.kind_of(id) in ["sea", "home"]:
		return
	_calm = 0.0
	var got := Tides.meet(game.sim, game.clock.now())
	if got.is_empty():
		return
	match id:
		"butterflies": _settle_down()
		"pelican": _land()
		_: _begin_sight(id)
	if known and game.quiet.resting():  # An old friend passes without a word.
		game.save()
		return
	_met += 1
	var now := _met
	if got.first:  # After that the player knows what it is.
		game.nipper.say(_said(id).nipper, 0.0, true)
		await _wait(4.6)
	while now == _met and game.hud.toast_text() != "":
		await _wait(0.4)
	if now == _met and not game.hud.is_open() and int(got.time) <= 2:  # Then it is an old friend.
		game.hud.say((_said(id).first[0] if got.first else _said(id).again[(int(got.time) - 1) % _said(id).again.size()]), 6.5, "", true)
	if Tides.met(game.sim).size() == 1 and got.first:
		game.nipper.later(game.words.tides.nipper)
	game.save()


func _begin_sight(id: String) -> void:
	_end_sight()
	_sight = id
	_t = 0.0
	_out = Vector3(game.crab.position.x, 0, game.crab.position.z).normalized()
	_along = Vector3(_out.z, 0, -_out.x)
	_middle = game.crab.position * Vector3(1, 0, 1) + _out * {"dolphins": 58.0, "flying_fish": 56.0, "jellyfish": 62.0, "paper_boats": 56.0}.get(id, 190.0)
	match id:
		"dolphins":
			for i in 3:
				_add("dolphin", Vector3.ONE * (2.0 if i == 2 else 3.0))
		"flying_fish":
			for i in 8:
				_add("fish", Vector3.ONE * (5.0 + 0.6 * (i % 3)))
		"paper_boats":
			for i in 11:
				_add("boat", Vector3.ONE * 5.2)
		"jellyfish":
			_add_many(_bell(), BELLS, Color.WHITE)
			for i in BELLS:
				(_things[0] as MultiMeshInstance3D).multimesh.set_instance_color(i, [Color("7fd8f0"), Color("e0a0f0"), Color("9fb0ff"), Color("8ff0dc")][i % 4])
			game.sound.shimmer(24.0)
		"falling_stars":
			var streak := CylinderMesh.new()
			streak.top_radius = 0.0
			streak.bottom_radius = 0.55
			streak.height = 1.0
			streak.radial_segments = 5
			streak.rings = 1
			_add_many(streak, 7, Color("fff6d8"))
			game.sound.shimmer(18.0)
		"rainbow":
			var bow := MeshInstance3D.new()
			bow.mesh = TideModels.rainbow()
			bow.material_override = _see_through()
			bow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bow.layers = 2
			game.add_child(bow)
			_things.append(bow)
	_run(0.0)
	_turned = game.mode == game.Mode.HOME and not game.quiet.resting()
	game.quiet.watch(_middle, FLOATS[id])
	if _turned:
		var view: View = game.view
		_back = {"turn": view.turn, "tilt": view.tilt, "touched": game.travel.untouched}
		game.turn_towards(_middle)
		view.ease_to({"tilt": View.LIMITS.home[2] - View.SHOTS.home.pitch if id in HIGH else -0.17}, 1.4)


func _add(what: String, size: Vector3) -> void:
	var node: MeshInstance3D = game.look.put_mesh(TideModels.other(what), game, Vector3.ZERO, false)
	node.scale = size
	game.look.set_far(node)
	_things.append(node)


func _many(mesh: Mesh, count: int, color: Color) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.use_colors = color == Color.WHITE
	many.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	paint.vertex_color_use_as_albedo = color == Color.WHITE
	paint.vertex_color_is_srgb = true
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 300, 800))
	node.layers = 2
	game.add_child(node)
	return node


func _add_many(mesh: Mesh, count: int, color: Color) -> void:
	_things.append(_many(mesh, count, color))


static func _see_through() -> StandardMaterial3D:
	if _seen_through == null:
		_seen_through = StandardMaterial3D.new()
		_seen_through.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_seen_through.vertex_color_use_as_albedo = true
		_seen_through.vertex_color_is_srgb = true
		_seen_through.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_seen_through.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _seen_through


## Round on top, frilled at the edge, and lit from inside. Seen from above, just under the surface.
static func _bell() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 12
	var rings := [[0.0, 0.46, Color("ffffff")], [0.30, 0.42, Color("e4e4e4")], [0.62, 0.30, Color("a8a8b4")], [0.86, 0.12, Color("8a8a9c")], [1.0, 0.0, Color("ffffff")], [1.16, -0.10, Color("6a6a88")]]
	for ring: Array in rings:
		for i in around:
			var a := i * TAU / around
			var r: float = ring[0] * (1.0 + (0.09 * sin(a * 6.0) if ring[0] > 0.9 else 0.0))
			st.set_color(ring[2])
			st.add_vertex(Vector3(cos(a) * r, ring[1], sin(a) * r))
	for j in rings.size() - 1:
		for i in around:
			var a := j * around + i
			var b := j * around + (i + 1) % around
			for k: int in [a, b, a + around, b, b + around, a + around]:
				st.add_index(k)
	return st.commit()


func _run(dt: float) -> void:
	var all: float = FLOATS[_sight]
	var here := smoothstep(0.0, 4.0, _t) * (1.0 - smoothstep(all - 5.0, all, _t))
	match _sight:
		"dolphins":
			for i in 3:
				var go := lerpf(-11.0, 14.0, _t / all) - i * 4.4
				var p := fposmod(_t - i * 0.62, 2.6) / 1.5
				_leap(i, _middle + _along * (go + 5.0 * (minf(p, 1.0) - 0.5)) + _out * (i * 4.0), p, 4.4 if i < 2 else 2.7 + 0.5 * sin(_t), _along, 0.95)
		"flying_fish":
			for i in _things.size():
				var p := fposmod(_t * 0.9 - i * 0.47, 3.6) / 2.1
				var from := _middle + _along * (-10.0 + 2.6 * ((i * 5) % 8)) + _out * (6.0 * ((i * 3) % 5) - 8.0)
				_leap(i, from + _along * 15.0 * (minf(p, 1.0) - 0.5), p, 2.6 + 0.4 * (i % 3), _along, 0.35)
		"paper_boats":
			for i in _things.size():
				var go := lerpf(-40.0, 6.0, _t / all) + i * 4.2
				var side := 7.0 * sin(i * 2.4) + 2.5 * sin(go * 0.16)
				var at := _middle + _along * go + _out * side
				_things[i].position = at + Vector3(0, 0.40 + 0.14 * sin(_t * 1.3 + i), 0)
				_things[i].rotation = Vector3(0.07 * sin(_t * 1.1 + i), atan2(_out.x, _out.z) + 0.25 * sin(_t * 0.4 + i), 0.08 * sin(_t * 1.6 + i * 2.0))
				_things[i].scale = Vector3.ONE * maxf(0.01, 5.2 * here)
		"jellyfish":
			var bells: MultiMesh = (_things[0] as MultiMeshInstance3D).multimesh
			for i in BELLS:
				var breath := sin(_t * 1.5 + i * 1.7)
				var a := (fposmod(i * 0.61803, 1.0) - 0.5) * (1.1 if i % 2 else 2.4)
				var far := 30.0 + 92.0 * sqrt(fposmod(i * 0.7548, 1.0)) + 0.8 * sin(_t * 0.23 + i)
				var at: Vector3 = _middle - _out * 62.0 + (_out * cos(a) + _along * sin(a)) * far
				var size := (0.65 + 0.6 * fposmod(i * 0.329, 1.0)) * (1.0 + far / 70.0) * maxf(0.01, here)
				bells.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(size * (1.0 + 0.16 * breath), size * 1.5 * (1.0 - 0.14 * breath), size * (1.0 + 0.16 * breath))),
						at + Vector3(0, 0.04 + 0.05 * breath, 0)))
			sea_glow = Vector3(_middle.x, _middle.z, here * (0.9 + 0.3 * sin(_t * 1.5)))
		"falling_stars":
			var stars: MultiMesh = (_things[0] as MultiMeshInstance3D).multimesh
			for i in stars.instance_count:
				var every := 3.4 + 0.7 * i
				var round_ := floorf((_t + i * 1.3) / every)
				var p := fposmod(_t + i * 1.3, every) / 1.25
				var spin := hash(Vector2(i, round_))
				var wide := (float(spin % 1000) / 1000.0 - 0.5) * 120.0
				var high := 40.0 + float((spin / 1000) % 1000) / 1000.0 * 26.0
				var way := (_along * (1.0 if spin % 2 else -1.0) * 1.0 + Vector3(0, -0.62, 0)).normalized()
				var at := _middle + _along * wide + Vector3(0, high, 0) + way * 46.0 * p
				var on := sin(clampf(p, 0.0, 1.0) * PI) * float(p < 1.0) * here
				stars.set_instance_transform(i, Transform3D(Basis(Quaternion(Vector3.DOWN, way)).scaled_local(Vector3(maxf(0.001, on), maxf(0.001, 15.0 * on), maxf(0.001, on))), at))
		"rainbow":
			_things[0].position = _middle + _out * 40.0 + Vector3(0, -15.0, 0)
			_things[0].rotation.y = atan2(-_out.x, -_out.z)
			_things[0].scale = Vector3(47.0, 52.0, 1.0)
			_see_through().albedo_color = Color(1, 1, 1, here * 0.85)


## One jump out of the water, `p` from 0 to 1. Under the surface the rest of the time.
func _leap(i: int, at: Vector3, p: float, high: float, way: Vector3, lean: float) -> void:
	var node := _things[i]
	var up: bool = p < 1.0 and _t < FLOATS[_sight] - 1.0
	if up != _wet.get(i, false):
		_wet[i] = up
		if _t > 0.0:
			_splash(at * Vector3(1, 0, 1), node.scale.x)
	node.visible = up
	node.position = at + Vector3(0, high * sin(p * PI) - 0.35, 0)
	node.rotation = Vector3(-lean * cos(p * PI), atan2(way.x, way.z), 0.0)


func _splash(at: Vector3, size: float) -> void:
	if _sight == "dolphins":
		game.sound.effect("water", 0.75, 0.22)
	for i in 6:
		_drop[_next_drop] = Vector4(at.x, size, at.z, 0.0)
		_next_drop = (_next_drop + 1) % DROPS


func _splashes(dt: float) -> void:
	var any := false
	for i in DROPS:
		var d := _drop[i]
		if d.w > 1.0:
			continue
		any = true
		d.w += dt / 0.8
		_drop[i] = d
		var a := i * 2.4
		var on := clampf(1.0 - d.w, 0.001, 1.0)
		_drops.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * on), Vector3(d.x + cos(a) * d.w * 0.7 * d.y, 3.0 * d.w * (1.0 - d.w) * (0.5 + 0.25 * (i % 3)) * d.y, d.z + sin(a) * d.w * 0.7 * d.y)))
	_drops.visible = any


func _end_sight() -> void:
	if _t < 0.0:
		return
	_t = -1.0
	sea_glow = Vector3.ZERO
	for node in _things:
		node.queue_free()
	_things.clear()
	_wet.clear()
	# Back to where the view was, for whoever only sat and watched.
	if _turned and game.mode == game.Mode.HOME and game.travel.untouched > FLOATS[_sight] and game.view.can_move():
		game.view.swing(_back.turn, 1.6)
		game.view.ease_to({"tilt": _back.tilt}, 1.6)
	_turned = false


# --- Visitors ---------------------------------------------------------------------------------------------------------


## A touch at home that is meant for one of them.
func tap_home(at: Vector2) -> bool:
	if is_instance_valid(_pelican) and _pelican_way in ["stay", "hop"] and game.screen_gap(_pelican.global_position + Vector3(0, 0.75, 0), at) < game.REACH:
		var touches := int(_pelican.get_meta("touches", 0))
		_pelican.set_meta("touches", touches + 1)
		game.sound.effect("chirp", 0.5, 0.9)
		if touches < _said("pelican").touch.size():
			_pelican.play("habit", true)
			game.hud.say(_said("pelican").touch[touches], 4.0)
		else:
			_take_off()
		return true
	if is_instance_valid(_butterflies) and game.time() - _shooed > 5.0:
		for one: Node3D in _butterflies.get_children():
			if game.screen_gap(one.global_position, at) < 17.0:
				_shooed = game.time()
				for i in _flights.size():
					_fly_on(i, 2.6)
				game.hud.say(_said("butterflies").touch, 4.0)
				return true
	return false


## Where a butterfly could sit: along the washing line, or on what grows, or on whatever there is.
func _perches() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var home: Home = game.home
	for item: Dictionary in game.sim.state.home.items:
		if Sizes.kind(item.id) == "washing_line" and home.things.has(int(item.uid)):
			for i: int in Wardrobe.PEGS[item.id]:
				out.append(home.things[int(item.uid)].transform * (ObjectModels.peg(i, item.id) + Vector3(0.07 * (i % 2), 0.05, 0)))
	for plant: Dictionary in game.sim.state.home.plants:
		if home.things.has(int(plant.uid)) and out.size() < 9:
			out.append(home.things[int(plant.uid)].position + Vector3(0.05, PlantModels.height(plant.id, int(plant.stage)) + 0.03, 0.05))
	while out.size() < 6:
		out.append(home.tile_middle(Vector2i(out.size() % 6, 5)) + Vector3(0.3, 0.05, 0.3))
	return out


func _settle_down() -> void:
	_butterflies = Node3D.new()
	game.home.add_child(_butterflies)
	_flights.clear()
	var perches := _perches()
	for i in 5:
		var one := Node3D.new()
		_butterflies.add_child(one)
		for s in 2:
			var wing: Node3D = game.look.put_mesh(TideModels.other("wing"), one, Vector3.ZERO, false)
			wing.name = ["wing_r", "wing_l"][s]
			wing.scale = Vector3(1.0 - 2.0 * s, 1, 1) * 1.35
		one.position = perches[i] + Vector3(-7.0 + i, 5.0 + 0.6 * i, -6.0)
		_flights.append({"from": one.position, "to": perches[i], "t": -0.12 * i, "long": 4.0, "rest": 6.0 + 2.0 * i, "perch": i})


func _fly_on(i: int, long: float) -> void:
	var perches := _perches()
	var taken := _flights.map(func(f: Dictionary) -> int: return f.perch)
	var free := range(perches.size()).filter(func(k: int) -> bool: return k not in taken)
	var f: Dictionary = _flights[i]
	if not free.is_empty():
		f.perch = free[randi() % free.size()]
	f.from = (_butterflies.get_child(i) as Node3D).position
	f.to = perches[f.perch % perches.size()]
	f.t = -0.06 * i
	f.long = long
	f.rest = randf_range(7.0, 16.0)


func _flutter(dt: float) -> void:
	if game.light_now() == "night":  # They are gone by dark.
		_butterflies.queue_free()
		_butterflies = null
		return
	var time: float = game.time()
	for i in _flights.size():
		var f: Dictionary = _flights[i]
		var one: Node3D = _butterflies.get_child(i)
		f.t += dt / f.long
		var k := smoothstep(0.0, 1.0, clampf(f.t, 0.0, 1.0))
		var flying: bool = f.t < 1.0
		var spot: Vector3 = (f.from as Vector3).lerp(f.to, k)
		if flying:
			spot += Vector3(0.22 * sin(time * 5.0 + i), 0.75 * sin(k * PI) + 0.12 * sin(time * 9.0 + i * 2.0), 0.22 * cos(time * 4.0 + i)) * minf(1.0, 4.0 * k * (1.0 - k))
			var way: Vector3 = f.to - f.from
			one.rotation.y = atan2(way.x, way.z) + 0.6 * sin(time * 2.0 + i)
		one.position = spot
		var open := 1.05 * absf(sin(time * 15.0 + i)) if flying else 0.55 + 0.45 * sin(time * 1.6 + i * 1.3)
		one.get_node("wing_r").rotation.z = open
		one.get_node("wing_l").rotation.z = -open
		if not flying:
			f.rest -= dt
			if f.rest <= 0.0:
				_fly_on(i, 2.2)


func _is_free(tile_: Vector2i) -> bool:
	return game.open_at_home(tile_) and game.walker.tile != tile_ and (tile_ - game.nipper._tile).length_squared() > 1 and not game.crabs.tiles().has(tile_) \
		and not game.crabs.at_home.pals.any(func(p: SmallCrabs.Pal) -> bool: return p.path.has(tile_))  # Nor where one is about to walk past.


## The tile the pelican has, for the smaller ones to go round.
func pelican_tile() -> Dictionary:
	return {_pelican_at: true} if is_instance_valid(_pelican) and _pelican_way != "out" and not game.shore else {}


func _landing_place() -> Vector2i:
	var best := Vector2i(-99, 0)
	var least := INF
	var eye: Vector3 = ((game.home.to_local(game.view.global_position) - game.person.position) * Vector3(1, 0, 1)).normalized()
	for x in 6:
		for y in range(-6, 6):
			var t := Vector2i(x, y)
			var spot: Vector3 = game.home.tile_middle(t)
			var ahead: float = (spot - game.person.position).dot(eye)  # In front of the player, where it can be seen.
			var on: Vector2 = game.view.unproject_position(game.home.to_global(spot))
			var cost := absf(Vector2(t - game.walker.tile).length() - 2.6) - 0.6 * clampf(ahead, -3.0, 3.0) + (0.0 if Rect2(50, 150, 290, 430).has_point(on) else 9.0) + (0.0 if t != _pelican_at else 9.0)
			if _is_free(t) and cost < least:
				least = cost
				best = t
	return best if best.x >= 0 else game.free_tile_near(Vector2i(4, 4))


func _land() -> void:
	_pelican = TideModels.pelican(game.look)
	game.home.add_child(_pelican)
	_pelican_at = _landing_place()
	_pelican_to = game.home.tile_middle(_pelican_at)
	_pelican_from = _pelican_to + Vector3(-13.0, 9.0, -9.0)
	_pelican.position = _pelican_from
	_pelican_way = "in"
	_pelican_t = 0.0
	_stayed = 0.0


func _take_off() -> void:
	_pelican_way = "out"
	_pelican_t = 0.0
	_pelican_from = _pelican.position
	_pelican_to = _pelican_from + Vector3(15.0, 11.0, -12.0)
	game.sound.effect("cloth", 0.7, 0.7)
	game.hud.say(_said("pelican").gone, 4.0)


func _step_pelican(dt: float) -> void:
	_pelican_t += dt
	match _pelican_way:
		"in", "out":
			var long := 3.4
			var k := clampf(_pelican_t / long, 0.0, 1.0)
			var eased := 1.0 - pow(1.0 - k, 2.0) if _pelican_way == "in" else k * k
			_pelican.position = _pelican_from.lerp(_pelican_to, eased)
			var way := _pelican_to - _pelican_from
			_pelican.rotation = Vector3(-0.25 * (1.0 - k) if _pelican_way == "in" else -0.3 * k, atan2(way.x, way.z), 0)
			if k >= 1.0:
				if _pelican_way == "out":
					_pelican.queue_free()
					_pelican = null
					return
				_pelican_way = "stay"
				_pelican.rotation.x = 0.0
				game.sound.effect("plant", 0.8, 0.6)
				game.hands.puff(_pelican.global_position, 0.4)
		"stay":
			_stayed += dt
			var way: Vector3 = game.person.position - _pelican.position
			_pelican.rotation.y = lerp_angle(_pelican.rotation.y, atan2(way.x, way.z), 1.0 - exp(-dt * 0.6))
			if not game.shore and (game.walker.tile == _pelican_at or not game.open_at_home(_pelican_at)):  # Somebody wants the spot.
				_pelican_at = _landing_place()
				_pelican_from = _pelican.position
				_pelican_to = game.home.tile_middle(_pelican_at)
				_pelican_t = 0.0
				_pelican_way = "hop"
			elif _stayed > PELICAN_STAYS and _is_quiet():
				_take_off()
		"hop":
			var k := clampf(_pelican_t / 0.7, 0.0, 1.0)
			_pelican.position = _pelican_from.lerp(_pelican_to, k) + Vector3(0, 0.7 * sin(k * PI), 0)
			if k >= 1.0:
				_pelican_way = "stay"
	if _pelican_way == "stay":
		Regulars.live(_pelican, dt, game.person.position if not game.shore else Vector3(99, 0, 99))
	else:
		_pelican.play("fly")
		_pelican.step(dt)


# --- The page ---------------------------------------------------------------------------------------------------------


func open_page() -> void:
	game.hud.close()
	game.sound.effect("page", 1.0, 0.8)
	page = TidePage.new(game.crabs, game.hud._safe)
	game.crabs.book = page
	game.hud.show_page(page)
	page.stand_among(game.satchel.shelf(), "tides")
