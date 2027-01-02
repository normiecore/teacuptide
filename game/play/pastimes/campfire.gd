extends Pastime
## Music round the fire in the Middle. Whoever sits down has evening at once, lights the fire, and has a marimba, a drum or a harp
## before them. Every touch falls on the beat and in tune (core/fire_band.gd). Lift the finger, and what was played goes round by
## itself, so that there is time to write to each other. Animals come out of the dark one at a time and join in, and are quiet
## when nobody plays. Somebody from the island may sit down with a player who is alone. Tunes can be kept, and something bakes
## in the coals.
##
## Everybody sits on a stone of the ring for all the others. On their own phone each of them looks from the side the path comes
## from, with their instrument before them, so that the fire and everybody else are in view. It is the same view for all.
##
## Said between phones: {s, n, r} which seat, which instrument, and a number for two who sit down at once, now and then again.
## {n, b, t, l}: a note, of which instrument, its slot over there, and whether it only goes round. {keeps: eight steps}: a
## tune I have just kept, for them to keep too. Host: {bars, who}: how long it has gone on, and the animals, for who comes later.

const SEATS := [5, 0, 1, 4, 2, 3]  ## Of Middle.STONES, in the order they are taken: first those seen from the front.
const SOMEBODYS := 4  ## And the one an islander takes.
const LOW := 0.42  ## How far over somebody's feet they sit, as in ashore.gd.
const STONE := 0.34
const MINE := [Vector3(0, 0, 4.75), Vector3(0, 0, 4.75), Vector3(0, 0, 5.35)]  ## Where the player's own instrument stands for them, from the fire.
const EYE := Vector3(0, 3.5, 8.8)
const TO := Vector3(0, 0.35, -0.3)
const WRITING := Vector3(0, -2.6, 0.6)  ## Lower, so that the fire is over the keyboard.
const WIDE := 67.0
const SIZES := [1.15, 1.45, 1.05]  ## Of the player's own, larger for a thumb.
const OFF := [0.60, 0.50, 0.50]  ## How far before its player each stands.
const REACHES := [150.0, 100.0, 130.0]  ## Points from the middle of the screen to the last note, at least.
const TELLS := 5.0
const FAR := 16.0  ## Metres from where it can no longer be heard, for whoever isn't at it.
const QUIET := FireBand.BAR  ## Slots without a note after which the animals are still.
const WALKS := 1.5
const RINGS := 20
const FLIES := 46
const EMBERS := 24

static var words: Dictionary = FireBand.data.words

var seat := -1  ## Of Middle.STONES.
var plays := FireBand.MARIMBA
var bars := 0  ## With somebody playing, since it was lit.
var _root: Node3D  ## Where the fire is, in the space of the beach.
var _burn := 0.0
var _time := 0.0  ## In slots.
var _slot := 0
var _played := []  ## By me: [slot, note, instrument].
var _melody := []  ## By the others.
var _round := {}
var _due := []  ## Notes of friends and my own, still to sound: [slot, who, instrument, note, loud].
var _last_note := -INF
var _in_this_bar := false
var _friends := {}  ## Id to {s, n, r, shift}.
var _kits := {}  ## Who plays ("me", an id, or "islander") to {n, s, node, b, left, age}.
var _mine: Node3D
var _pieces: Array[MeshInstance3D] = []
var _struck: Array[float] = []
var _grows := 1.0
var _animals := []  ## {id, node, t, home, from}.
var _coming := []  ## Ids.
var _told_who: Variant = null
var _somebody := {}  ## The islander: {id, body, t, goes, said}.
var _flames: MeshInstance3D
var _paint: ShaderMaterial
var _sparks: MultiMesh
var _spark := []
var _flies: MultiMesh
var _rings: MultiMesh
var _ring := []
var _coals: MeshInstance3D
var _taken := false
var _beats := 0.0  ## How far the flames jump with the drum.
var _down := false
var _on_note := -1
var _own: Variant = null  ## The player's own light, to give back.
var _writes := 0.0
var _again_in := 0.0
var _lot := 0
var _offered := {}  ## {notes, by}: a friend has kept this.
var _tune := []  ## What would be kept now.
var _look_in := 0.0


# --- Where it is -------------------------------------------------------------------------------------------------------


func _init(main: Node) -> void:
	super(main)
	talks = true


func _part() -> Shore:
	if game.shore == null:
		return null
	for part: Shore in game.shore.parts():
		if part.place == Middle.PLACE:
			return part
	return null


static func _centre(shore: Shore) -> Vector3:
	var at := preload("res://world/dress/middle.gd").RING
	return Vector3(at.x, shore.floor_at(at.x, at.z), at.z)


func _tile_of(stone: int) -> Vector2i:
	return Vector2i(Middle.STONES[stone][0], Middle.STONES[stone][1]) + _part()._origin


func _ground(x: float, z: float) -> Vector3:
	var at := _root.position
	return Vector3(x, game.shore.floor_at(at.x + x, at.z + z) - at.y, z)


## Where somebody of that size sits, in the space of the fire.
func _seat_at(stone: int, size := 1.0) -> Transform3D:
	var at: Vector3 = game.shore.at(_tile_of(stone)) - _root.position
	return Transform3D(Basis(Vector3.UP, atan2(-at.x, -at.z)), at + Vector3(0, STONE - LOW * size, 0))


## And what they play, before them.
func _stand_at(stone: int, n: int) -> Transform3D:
	var at := _seat_at(stone)
	var before: Vector3 = at.origin + at.basis.z * float(OFF[n])
	return Transform3D(at.basis.rotated(Vector3.UP, PI), _ground(before.x, before.z))


func to_see() -> Vector3:
	if _part() == null:
		return Vector3.INF
	return game.shore.to_global(_centre(game.shore) + Vector3(0, 0.3, 0))


func gap_ashore(at: Vector2) -> float:
	if game.shore == null or game.ashore.part().place != Middle.PLACE or game.view.is_position_behind(to_see()):
		return INF
	return game.screen_gap(to_see(), at)


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH * 1.2:
		return false
	go_to()
	return true


func may_join() -> bool:
	return _part() != null


func go_to() -> void:
	if _part() == null:
		return
	var shore: Shore = game.shore
	game.sound.play("step")
	game.walker.go([_tile_of(_free_seat())] as Array[Vector2i], true, func() -> void:
		if may_begin(shore) and _part() != null:
			start())


func _free_seat() -> int:
	for s: int in SEATS:
		if not _friends.values().any(func(f: Dictionary) -> bool: return f.s == s) and not (_somebody.has("body") and s == SOMEBODYS):
			return s
	return SEATS[-1]


# --- Beginning and ending -----------------------------------------------------------------------------------------------


func began() -> void:
	_open()
	_lot = randi() % 1000000
	seat = _free_seat()
	_played.clear()
	_round = {}
	_offered = {}
	_tune = []
	_down = false
	_taken = false
	_writes = 0.0
	plays = clampi(Friends.whole(kept().get("plays")), 0, FireBand.NOTES.size() - 1)
	_sit_me()
	_own = null
	if not game.together.away.on() and game.light_now() != "night":
		_own = game.light_override
		game.light_goes("night")
	game.sound.stop_tune()
	look_from = {}
	game.view.blink(CloseUp.HOLD, CloseUp.MELT)
	_tell()
	if not game.sim.seen("campfire"):
		game.sim.mark_seen("campfire")
		say(words.first, 5.0, "Nipper")


func _sit_me() -> void:
	var at := _seat_at(seat)
	game.walker.take_seat(Transform3D(at.basis, _root.position + at.origin), "sit")
	game.person.visible = false  # It is seen with their own eyes.
	_take_up(plays)


func ended() -> void:
	_due = _due.filter(func(d: Array) -> bool: return d[1] != "me")
	_down = false
	seat = -1
	_round = {}
	game.person.visible = true
	game.walker.get_up()
	if is_instance_valid(_mine):
		_mine.queue_free()
	_mine = null
	_pieces.clear()
	_kits.erase("me")
	if not _somebody.is_empty():
		_somebody.goes = true
	if _own != null and game.light_override == "night" and not game.together.away.on():
		game.light_goes(_own)
	_own = null
	game.view.blink(CloseUp.HOLD, CloseUp.MELT)
	game.view.cut()


## The hour it is for whoever sits at a friend's fire.
func hour_there(theirs: float) -> float:
	return Look.hour_of("night") if on else theirs


## The light of the flames, for main.gd and away.gd.
func lights() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if _burn > 0.0 and is_instance_valid(_root) and _root.is_inside_tree():
		var beat := 0.0 if game.view.still else 0.07 * sin(_time * 0.9) + 0.05 * sin(_time * 1.9 + 1.0)
		var at := _root.global_position + Vector3(0, 0.9, 0)
		out.append(Vector4(at.x, at.y, at.z, 1.5 * _burn * (1.0 + beat + 0.14 * _beats)))
		out.append(Vector4(at.x, at.y + 1.2, at.z, 0.8 * _burn * (1.0 + beat)))
	return out


func _open() -> void:
	if is_instance_valid(_root) and _root.get_parent() == game.shore:
		return
	_clear()
	_root = Node3D.new()
	game.shore.add_child(_root)
	_root.position = _centre(game.shore)
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://look/shaders/flame.gdshader")
	_flames = bare_mesh(PassingModels.bare("flames"), _paint, _root)
	_flames.scale = Vector3.ZERO
	var bright := ShaderMaterial.new()
	bright.shader = load("res://look/shaders/passing.gdshader")
	_sparks = _many(PassingModels.bare("ember"), EMBERS, bright)
	_flies = _many(PassingModels.bare("ember"), FLIES, bright)
	var thin := TorusMesh.new()
	thin.inner_radius = 0.94
	thin.outer_radius = 1.0
	thin.rings = 26
	thin.ring_segments = 4
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.vertex_color_use_as_albedo = true
	light.vertex_color_is_srgb = true
	_rings = _many(thin, RINGS, light, true)
	_coals = game.look.put_mesh(CampfireModels.parcels(), _root, Vector3(0.05, 0.10, 0.44), false)
	_coming = FireBand.company(game.sim, game.clock.now()) if _told_who == null or not game.together.away.on() else _told_who


func _many(mesh: Mesh, count: int, paint: Material, colours := false) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = colours
	many.mesh = mesh
	many.instance_count = count
	many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.custom_aabb = AABB(Vector3(-9, -2, -9), Vector3(18, 14, 18))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node)
	return many


func _clear() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_mine = null
	_pieces.clear()
	_kits.clear()
	_animals.clear()
	_somebody = {}
	_ring.clear()
	_spark.clear()
	_due.clear()
	_melody.clear()
	_burn = 0.0
	_last_note = -INF
	_in_this_bar = false
	bars = 0


# --- What comes next ------------------------------------------------------------------------------------------------------


func next_step() -> Dictionary:
	if _down or _time - _last_touch() < 5.0 and not _played.is_empty():
		return {}
	if bars >= FireBand.BAKED_AT and not _taken:
		return {"say": words.take, "do": _take_out}
	if not _offered.is_empty():
		return {"say": Friends.say_in("campfire", "keep_theirs", {"name": game.together.called(_offered.by)}), "do": _keep.bind(_offered.notes)}
	if not _tune.is_empty():
		return {"say": words.keep, "do": _keep.bind(_tune)}
	if _played.is_empty():
		return {"say": words.how[FireBand.INSTRUMENTS[plays]]}
	return {}


func also() -> Dictionary:
	return {} if _down else {"say": words.swap[FireBand.INSTRUMENTS[(plays + 1) % FireBand.INSTRUMENTS.size()]], "do": _swap}


func _last_touch() -> float:
	return -INF if _played.is_empty() else float(_played[-1][0])


func _swap() -> void:
	plays = (plays + 1) % FireBand.INSTRUMENTS.size()
	kept().plays = plays
	_take_up(plays)
	sound("place", 0.3, 1.2)
	_tell()


func _keep(notes: Array) -> void:
	_offered = {}
	var with: Array = _friends.keys()
	var hummed := FireBand.keep(game.sim, notes, game.clock.now(), with)
	_tune = []
	share({"keeps": notes})
	game.buzz(0.2)
	say(words.hummed if hummed else words.kept, 3.5)
	for i in notes.size():  # And once more, for the keeping.
		if notes[i] != HomeTune.QUIET:
			_due.append([ceilf(_time) + 2 + i * 2, "kept", FireBand.HARP, mini(notes[i], FireBand.NOTES[FireBand.HARP] - 1), 0.35])


func _take_out() -> void:
	_taken = true
	var new := FireBand.take_out(game.sim, game.clock.now())
	sound("clink", 0.3, 0.8)
	sound("cloth", 0.4, 1.2)
	game.buzz(0.15)
	_puff(12)
	say(words.recipe.format({"dish": str(Kitchen.about(FireBand.data.bakes).name).to_lower()}) if new else words.again, 5.5)


# --- A touch ----------------------------------------------------------------------------------------------------------------


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		if _down:
			_touch(event.position, false)
		return
	_down = false
	if event.pressed:
		_on_note = -1
		if _tap_over(event.position):
			return
		_down = true
		_touch(event.position, true)


## The islander, or the fire itself. Everything lower on the screen is the instrument.
func _tap_over(at: Vector2) -> bool:
	if not is_instance_valid(_root):
		return true
	if _somebody.get("sits", false) and gap_in(_root, _somebody.body.position + Vector3(0, 0.85, 0), at) < game.REACH:
		_speaks()
		return true
	if gap_in(_root, Vector3(0, 0.4, 0), at) < game.REACH:
		_puff(14)
		_beats = 1.0
		sound("knock", 0.2, 1.9)
		return true
	return gap_in(_root, _mine.position + Vector3(0, 0.6, 0), at) > 400.0 or at.y < game.get_viewport().get_visible_rect().size.y * 0.45


## The nearest note to the finger. What lies on the screen is spread wider than it is drawn, so that a thumb finds each.
func _touch(at: Vector2, fresh: bool) -> void:
	var b := _under(at)
	if b == _on_note and not fresh or plays == FireBand.DRUM and not fresh:
		return
	_on_note = b
	_strike(b)


func _under(at: Vector2) -> int:
	if plays == FireBand.DRUM:
		var middle: Vector2 = game.view.unproject_position(_mine.to_global(Vector3(0, 0.6, 0)))
		var edge: Vector2 = game.view.unproject_position(_mine.to_global(Vector3(0.33, 0.6, 0)))
		return int(at.distance_to(middle) > absf(edge.x - middle.x) * 0.62)
	var count: int = FireBand.NOTES[plays]
	var first: Vector2 = game.view.unproject_position(_mine.to_global(CampfireModels.struck(plays, 0)))
	var last: Vector2 = game.view.unproject_position(_mine.to_global(CampfireModels.struck(plays, count - 1)))
	var middle := (first.x + last.x) * 0.5
	var half := maxf((last.x - first.x) * 0.5, REACHES[plays])
	return clampi(roundi((at.x - middle + half) / (half * 2.0) * (count - 1)), 0, count - 1)


func _strike(b: int) -> void:
	var slot := FireBand.slot_for(_time)
	if _played.any(func(n: Array) -> bool: return n[0] == slot and n[1] == b and n[2] == plays):
		return
	_played.append([slot, b, plays])
	while _played.size() > 64:
		_played.pop_front()
	_round = FireBand.round_of(_played)
	_offered = {}
	_hit("me", plays, b)  # Under the finger at once. What is heard may wait for the beat.
	game.buzz(0.06)
	if slot <= _time:
		_sounds("me", plays, b, 1.0, false)
	else:
		_due.append([slot, "me", plays, b, 1.0])
	share({"n": plays, "b": b, "t": slot})


# --- What is heard ------------------------------------------------------------------------------------------------------------


func _sounds(who: String, n: int, b: int, loud: float, show := true) -> void:
	if not on:
		loud *= clampf(1.0 - game.person.global_position.distance_to(_root.global_position) / FAR, 0.0, 1.0)
	match n:
		FireBand.DRUM: game.sound.effect("drum", [1.0, 1.5][b], loud * [0.8, 0.5][b])
		_: game.sound.effect(["wood", "", "pluck"][n], pow(2.0, HomeTune.SCALE[b] / 12.0), loud * 0.72)
	if who != "kept":
		_last_note = _time
		_in_this_bar = true
		if who not in ["me", "islander"] and n != FireBand.DRUM:
			_melody.append([roundi(_time), b, n])
			while _melody.size() > 40:
				_melody.pop_front()
	if show:
		_hit(who, n, b)


func _hit(who: String, n: int, b: int) -> void:
	if n == FireBand.DRUM:
		_beats = 1.0
	var kit: Dictionary = _kits.get(who, {})
	if kit.is_empty() or kit.n != n:
		return
	kit.b = b
	kit.age = 0.0
	kit.left = not kit.left
	if who == "me" and b < _struck.size():
		_struck[b] = 0.0
	var node: Node3D = kit.node
	_ring.append([node.transform * (CampfireModels.struck(n, b) + Vector3(0, 0.03, 0)), 0.0, (0.42 if n != FireBand.DRUM else [0.7, 0.45][b]) * node.scale.x, CampfireModels.color_of(n, b)])


func _tick(slot: int) -> void:
	var bar := floori(float(slot) / FireBand.BAR)
	var at := posmod(slot, FireBand.BAR)
	if at == 0:
		_new_bar()
	if on and not _down:
		for n: Array in FireBand.again(_round, slot, _is_writing()):
			_sounds("me", n[1], n[0], n[2])
			share({"n": n[1], "b": n[0], "t": slot, "l": true})
	if slot - _last_note > QUIET:
		return
	var last := FireBand.tune_of(_played if _played.size() > 0 and _played[-1][0] > slot - FireBand.BAR * 3 else _melody)
	for a: Dictionary in _animals:
		if a.t < 1.0:
			continue
		var does := FireBand.plays(a.id, bar, at, last)
		if not does.is_empty():
			var loud: float = does.loud * (1.0 if on else clampf(1.0 - game.person.global_position.distance_to(_root.global_position) / FAR, 0.0, 1.0))
			if game.sound.has(does.sound):
				game.sound.effect(does.sound, does.pitch, loud)
			a.age = 0.0
			_ring.append([a.home + Vector3(0, 0.3, 0), 0.0, 0.55, Color("d8ecb0")])
	_islander_plays(bar, at)


func _new_bar() -> void:
	if _in_this_bar:
		bars += 1
		_in_this_bar = false
		if bars == FireBand.BAKED_AT and on:
			Outings.did(game.sim, id, game.clock.now(), _friends.keys())
	while _animals.size() < _coming.size() and bars >= FireBand.COMES_AT[_animals.size()]:
		_comes(_coming[_animals.size()])
	if on and bars >= 2 and _somebody.is_empty() and game.together.others().is_empty():
		_islander_comes()


func _is_writing() -> bool:
	return game.hud.keyboard.call() > 40.0


# --- Every frame ---------------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	var lit := on or not _friends.is_empty()
	if not is_instance_valid(_root) or _root.get_parent() != game.shore:
		if not lit or _part() == null:
			if _root != null:
				_clear()
			return
		_open()
	if not lit and _burn <= 0.0:
		_clear()
		return
	_burn = move_toward(_burn, float(lit), dt / 1.6)
	_time += minf(dt, 0.25) / FireBand.SLOT
	while _slot < floori(_time):
		_slot += 1
		_tick(_slot)
	for d: Array in _due.duplicate():
		if d[0] <= _time:
			_due.erase(d)
			_sounds(d[1], d[2], d[3], d[4], d[1] != "me")
	if on:
		_again_in -= dt
		if _again_in <= 0.0:
			_tell()
		if game.sound.tune_playing():
			game.sound.stop_tune()
		_look_in -= dt
		if _look_in <= 0.0:
			_look_in = 0.5
			var tune := FireBand.tune_of(_played if not FireBand.tune_of(_played).is_empty() else _melody)
			_tune = [] if tune.is_empty() or FireBand.is_kept(game.sim, tune) else tune
	if _burn > 0.0:
		game.sound.keep("fire", 0.35 * _burn * (1.0 if on else clampf(1.0 - game.person.global_position.distance_to(_root.global_position) / FAR, 0.0, 1.0)))
	_burns(dt)
	_step_kits(dt)
	_step_animals(dt)
	_step_islander(dt)
	_draw_rings(dt)


func _burns(dt: float) -> void:
	_beats = move_toward(_beats, 0.0, dt * 3.0)
	_paint.set_shader_parameter("tall", 0.35 + 0.5 * _beats * float(not game.view.still))
	_paint.set_shader_parameter("lively", 0.0 if game.view.still else 1.0)
	_flames.scale = Vector3.ONE * 1.75 * maxf(_burn, 0.001)
	_flames.position.y = 0.05
	_coals.visible = not _taken
	if randf() < dt * 5.0 * _burn:
		_puff(1)
	var kept_ := []
	for s: Array in _spark:
		s[2] += dt
		if s[2] < s[3]:
			s[1] = (s[1] as Vector3) * exp(-dt * 0.5) + Vector3(sin(_time * 0.6 + s[3] * 30.0), 0.5, cos(_time * 0.5 + s[3] * 40.0)) * dt * 0.8
			s[0] += s[1] * dt
			kept_.append(s)
	_spark = kept_
	_sparks.visible_instance_count = _spark.size()
	for i in _spark.size():
		var s: Array = _spark[i]
		var k: float = s[2] / s[3]
		_sparks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.0005 + 0.026 * smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.5, 1.0, k)))), s[0]))
	_flies.visible_instance_count = FLIES if _burn > 0.0 and (on or game.light_now() == "night") else 0
	for i in _flies.visible_instance_count:
		var a := i * 1.7
		var t := _time * FireBand.SLOT if not game.view.still else 0.0
		var glow := pow(maxf(0.0, sin(t * 1.1 + i * 2.1)), 3.0) * _burn
		_flies.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.0005 + 0.032 * glow)), Vector3(cos(a) * (3.4 + fposmod(i * 1.37, 3.6)) + 0.4 * sin(t * 0.6 + i), 0.7 + fposmod(i * 0.73, 2.6) + 0.2 * sin(t + i), -absf(sin(a)) * (2.0 + fposmod(i * 1.37, 4.0)) + 1.0)))


func _puff(count: int) -> void:
	for i in count:
		if _spark.size() >= EMBERS:
			return
		var a := randf() * TAU
		_spark.append([Vector3(cos(a) * 0.2, 0.5, sin(a) * 0.2), Vector3(cos(a) * 0.3, randf_range(1.2, 2.3), sin(a) * 0.3), 0.0, randf_range(1.3, 2.8)])


func _draw_rings(dt: float) -> void:
	for r: Array in _ring:
		r[1] += dt / 0.65
	_ring = _ring.filter(func(r: Array) -> bool: return r[1] < 1.0).slice(-RINGS)
	_rings.visible_instance_count = _ring.size()
	for i in _ring.size():
		var r: Array = _ring[i]
		var size: float = r[2] * (0.35 + 0.65 * sqrt(r[1]))
		_rings.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), r[0] + Vector3(0, 0.3 * r[1], 0)))
		_rings.set_instance_color(i, Color(r[3], 0.7 * (1.0 - r[1])))


# --- Whoever plays ---------------------------------------------------------------------------------------------------------------


## The player's own, before the eye.
func _take_up(n: int) -> void:
	if is_instance_valid(_mine):
		_mine.queue_free()
	_pieces.clear()
	_struck.clear()
	_mine = game.look.put_mesh(CampfireModels.bare(n), _root, _ground(MINE[n].x, MINE[n].z))
	_mine.scale = Vector3.ONE * SIZES[n]
	_grows = 0.0
	if n != FireBand.DRUM:
		for i: int in FireBand.NOTES[n]:
			_pieces.append(game.look.put_mesh(CampfireModels.piece(n, i), _mine, Vector3.ZERO, false))
			_struck.append(9.0)
	else:
		_struck = [9.0, 9.0]
	_kits.me = {"n": n, "s": seat, "node": _mine, "b": 0, "left": false, "age": 9.0}


func _kit_for(who: String, stone: int, n: int) -> void:
	_drop_kit(who)
	if stone < 0 or not is_instance_valid(_root):
		return
	var node: MeshInstance3D = game.look.put_mesh(CampfireModels.instrument(n), _root)
	node.transform = _stand_at(stone, n)
	_kits[who] = {"n": n, "s": stone, "node": node, "b": 0, "left": false, "age": 9.0}


func _drop_kit(who: String) -> void:
	if _kits.has(who) and who != "me":
		_kits[who].node.queue_free()
		_kits.erase(who)


func _step_kits(dt: float) -> void:
	for who: String in _kits:
		var kit: Dictionary = _kits[who]
		kit.age += dt
		if kit.n == FireBand.DRUM:
			var k := exp(-kit.age * 10.0) * float(not game.view.still)
			var size: float = SIZES[kit.n] if who == "me" else 1.0
			kit.node.scale = Vector3(1.0 + 0.03 * k, 1.0 - 0.05 * k, 1.0 + 0.03 * k) * size
	if not is_instance_valid(_mine):
		return
	_grows = minf(1.0, _grows + dt * 4.0)
	if _grows < 1.0:
		_mine.scale = Vector3.ONE * SIZES[plays] * (0.6 + 0.4 * smoothstep(0.0, 1.0, _grows))
	for i in _pieces.size():
		_struck[i] += dt
		var k := exp(-_struck[i] * 8.0)
		if plays == FireBand.MARIMBA:
			_pieces[i].position.y = -0.05 * k * cos(_struck[i] * 30.0)
		else:
			_pieces[i].position.x = 0.018 * k * sin(_struck[i] * 70.0) * float(not game.view.still)


## Both hands of somebody who plays, in their own space. One comes down on the note, and the other waits over the next.
func _hands_of(body: PersonModel, who: String) -> void:
	if not _kits.has(who):
		body.grip = [] as Array[Vector3]
		return
	var kit: Dictionary = _kits[who]
	var me := body.global_transform.affine_inverse() * (kit.node as Node3D).global_transform
	var down := exp(-kit.age * 9.0)
	var count: int = FireBand.NOTES[kit.n]
	var on_it := me * (CampfireModels.struck(kit.n, kit.b) + Vector3(0, 0.05 + 0.20 * (1.0 - down), 0.04))
	var over := me * (CampfireModels.struck(kit.n, posmod(kit.b + count / 2, count)) + Vector3(0, 0.27, 0.06))
	if kit.n == FireBand.HARP:  # From both sides of it.
		on_it = me * (CampfireModels.struck(kit.n, kit.b) + Vector3(0, 0.0, 0.03 + 0.09 * (1.0 - down)))
		over = me * (Vector3(0.0, 0.62, 0.20))
	var hands: Array[Vector3] = [on_it, over]
	if on_it.x > over.x:
		hands.reverse()
	body.grip = hands


# --- The animals --------------------------------------------------------------------------------------------------------------------


func _comes(which: String) -> void:
	var it := FireBand.animal(which)
	if it.is_empty() or not Animal.exists(which):
		_coming.erase(which)
		return
	var node := Animal.make(game.look, which)
	_root.add_child(node)
	var home := _ground(it.at[0], it.at[1])
	if it.get("stone", false):
		game.look.put_mesh(CampfireModels.perch(), _root, home)
	if it.has("high"):
		home.y = float(it.high) if it.get("flies", false) else home.y + float(it.high)
	var from := _ground(it.from[0], it.from[1])
	if it.get("flies", false):
		from.y = maxf(from.y, 0.0) + 5.0
	node.scale = Vector3.ONE * float(it.size)
	_animals.append({"id": which, "node": node, "t": 0.0, "home": home, "from": from, "flies": it.get("flies", false), "age": 9.0, "long": maxf(1.6, home.distance_to(from) / WALKS)})


func _step_animals(dt: float) -> void:
	for a: Dictionary in _animals:
		var node: Animal = a.node
		var was := node.position
		a.age += dt
		a.t = minf(1.0, a.t + dt / a.long)
		var k := smoothstep(0.0, 1.0, a.t)
		var at: Vector3 = (a.from as Vector3).lerp(a.home, k)
		if not a.flies and a.t < 1.0:
			at.y = maxf(_ground(at.x, at.z).y, lerpf(at.y, a.home.y, smoothstep(0.8, 1.0, k)))
		var to: Vector3 = ((a.home - a.from) as Vector3) * Vector3(1, 0, 1) if a.t < 0.9 else -(a.home as Vector3) * Vector3(1, 0, 1)
		var yaw := atan2(to.x, to.z)
		if node.since == 0.0 and a.t <= dt:
			node.rotation.y = yaw
		node.rotation.y = lerp_angle(node.rotation.y, yaw, 1.0 - exp(-dt * 5.0))
		if a.t >= 1.0 and not game.view.still:  # A small hop on its own beat.
			at.y += 0.11 * sin(clampf(a.age / 0.32, 0.0, 1.0) * PI)
		node.scale = Vector3.ONE * float(FireBand.animal(a.id).size)
		node.near = node.to_local(_root.to_global(Vector3(0, 0.8, 0)))
		node.position = at
		node.play(("fly" if a.flies else "go") if a.t < 1.0 else "habit" if a.age < 1.2 else "rest")
		node.step(dt, was.distance_to(at) if a.t < 1.0 else 0.0)


# --- Somebody from the island ----------------------------------------------------------------------------------------------------------


func _islander_comes() -> void:
	var who := FireBand.islander(game.sim, game.clock.now())
	if who == "":
		_somebody = {"none": true}
		return
	var body := FolkModels.make(game.look, who)
	_root.add_child(body)
	body.position = _ground(6.2, -0.9)
	_somebody = {"id": who, "body": body, "sits": false, "goes": false, "said": 0}


func somebody(who: String) -> Node3D:
	return _somebody.body if who != "" and _somebody.get("id", "") == who and is_instance_valid(_somebody.body) else null


func _speaks() -> void:
	var lines: Array = FireBand.data.islanders[_somebody.id]
	_somebody.body.look_at_point(_root.to_global(EYE), 4.0)
	say(lines[_somebody.said % lines.size()], 5.0, Folk.name_of(_somebody.id, game.here_sim()))
	_somebody.said += 1


func _step_islander(dt: float) -> void:
	if not _somebody.has("body"):
		return
	var body: PersonModel = _somebody.body
	if not _friends.is_empty():
		_somebody.goes = true  # There are others now, and it is somebody's seat.
	var seat_ := _seat_at(SOMEBODYS, body.scale.x)
	var to: Vector3 = seat_.origin if not _somebody.goes else _ground(6.2, -0.9)
	var far := (to - body.position) * Vector3(1, 0, 1)
	if _somebody.sits and not _somebody.goes:
		body.transform = Transform3D(seat_.basis.scaled(Vector3.ONE * body.scale.x), seat_.origin)
		body.action = "sit"
		_hands_of(body, "islander")
		body.step(dt, false)
		return
	if _somebody.sits:
		_somebody.sits = false
		body.action = ""
		body.grip = [] as Array[Vector3]
		_drop_kit("islander")
	if far.length() < 0.35:
		if _somebody.goes:
			body.queue_free()
			_somebody = {"none": true}
			return
		_somebody.sits = true
		_kit_for("islander", SOMEBODYS, FireBand.DRUM if plays != FireBand.DRUM else FireBand.MARIMBA)
		_speaks()
		return
	var on_ := body.position + far.normalized() * minf(far.length(), dt * WALKS)
	body.position = _ground(on_.x, on_.z)
	body.rotation.y = lerp_angle(body.rotation.y, atan2(far.x, far.z), 1.0 - exp(-dt * 8.0))
	body.step(dt, true)


## They keep the beat under a tune, and put a tune over a beat. Every fourth bar they leave room.
func _islander_plays(bar: int, at: int) -> void:
	if not _somebody.get("sits", false) or not _kits.has("islander"):
		return
	var was: int = _kits.islander.n
	var want := FireBand.DRUM if plays != FireBand.DRUM else FireBand.MARIMBA
	if was != want and at == 0:
		_kit_for("islander", SOMEBODYS, want)
	elif was != want:
		return
	var rests := bar % 4 == 3
	if want == FireBand.DRUM:
		if at == 0 or not rests and at in [6, 8, 12, 14]:
			_quietly(FireBand.DRUM, int(at in [6, 12, 14]))
	elif not rests and at in [0, 4, 6, 8, 12]:
		_quietly(FireBand.MARIMBA, [[2, 3, 4, 3, 2], [1, 2, 3, 2, 0], [4, 5, 4, 3, 2]][bar % 4][[0, 4, 6, 8, 12].find(at)])


func _quietly(n: int, b: int) -> void:
	var since := _last_note  # It goes on only for as long as the player does.
	var heard_ := _in_this_bar
	_sounds("islander", n, b, 0.55)
	_last_note = since
	_in_this_bar = heard_


# --- The view -----------------------------------------------------------------------------------------------------------------------------


func aims(dt: float) -> bool:
	if not is_instance_valid(_root):
		return false
	_writes = move_toward(_writes, float(_is_writing()), dt * 2.0)
	game.view.put(dt, _root.to_global(EYE), _root.to_global(TO.lerp(WRITING, smoothstep(0.0, 1.0, _writes))), WIDE)
	return true


# --- Friends --------------------------------------------------------------------------------------------------------------------------------


func visit_began() -> void:
	_told_who = null
	for who: String in _friends.keys():
		left_by(who)


func for_newcomer() -> Dictionary:
	return {"bars": bars, "who": _coming} if is_instance_valid(_root) else {"bars": 0, "who": FireBand.company(game.sim, game.clock.now())}


func _tell() -> void:
	_again_in = TELLS
	if on and not game.together.others().is_empty():
		share({"s": seat, "n": plays, "r": _lot})


func joined(who: String) -> void:
	_friends[who] = {"s": -1, "n": 0, "r": 0, "shift": null}
	if not game.together.away.on():  # It is my island, so the animals are those who know me.
		share(for_newcomer())
	if on:
		_tell()


func left_by(who: String) -> void:
	_friends.erase(who)
	_drop_kit(who)
	_due = _due.filter(func(d: Array) -> bool: return d[1] != who)
	if _offered.get("by", "") == who:
		_offered = {}
	if game.together.company.people.has(who):
		game.together.company.people[who].person.grip = [] as Array[Vector3]


## Anything may come from another phone.
func heard(who: String, with: Dictionary) -> void:
	if with.has("who"):
		if game.together.away.on() and who == game.together.party.host and FireBand.is_list_of_them(with.who):
			_told_who = with.who
			if is_instance_valid(_root) and _animals.is_empty():
				_coming = _told_who.duplicate()
				bars = maxi(bars, clampi(Friends.whole(with.get("bars")), 0, 9999))
		return
	if not _friends.has(who):
		return
	var f: Dictionary = _friends[who]
	if with.has("keeps"):
		var notes := HomeTune.tidy(with.keeps)
		if on and HomeTune.count(notes) >= FireBand.LEAST and not FireBand.is_kept(game.sim, notes):
			_offered = {"notes": notes, "by": who}
		return
	if with.has("t"):
		var note_ := FireBand.heard(with)
		if note_.is_empty() or not is_instance_valid(_root) or _due.size() > 64:
			return
		f.shift = FireBand.shift_for(f.shift, note_.t, _time)
		_due.append([note_.t + f.shift, who, note_.n, note_.b, 0.5 if note_.l else 0.8])
		return
	var s := Friends.whole(with.get("s"), -1)
	var n := clampi(Friends.whole(with.get("n")), 0, FireBand.NOTES.size() - 1)
	if s < 0 or s >= Middle.STONES.size():
		return
	f.r = Friends.whole(with.get("r"))
	if s != f.s or n != f.n or not _kits.has(who):
		f.s = s
		f.n = n
		_kit_for(who, s, n)
	if on and s == seat and (f.r < _lot or f.r == _lot and who < "me"):  # Two sat down at the same moment.
		seat = _free_seat()
		_sit_me()
		_tell()


func beside(who: String, guest: Company.Guest, _dt: float) -> void:
	if not _friends.has(who) or not is_instance_valid(_root):
		return
	if not _kits.has(who) and _friends[who].s >= 0:
		_kit_for(who, _friends[who].s, _friends[who].n)
	if guest.seated and not guest.walker.is_walking():
		_hands_of(guest.person, who)
	else:
		guest.person.grip = [] as Array[Vector3]
