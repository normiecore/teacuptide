class_name Weather
extends Node3D
## The weather round the crab, and the few small things that drift in the air at each place.
## What it is like comes from the date, the hour and the place alone, so everybody who looks at the same hour finds the
## same. It is settled when the player or the crab arrives, and again when the hour changes. A shower passes and does not
## come twice in one hour.
## Nothing begins or changes while somebody is ashore, except that a shower goes on and ends there.
## The time of year makes each kind more or less likely (core/season.gd). Some winter showers are storms: more cloud, a gale
## with leaves in it, and always a rainbow after one by day. A storm harms nothing.
## The sky, the sea and the paint look after themselves from g_wet, g_cover and g_wind. Here are only the rain, the mist,
## the drifting things and the rainbow: never more than three drawings at once.

signal changed(kind: String)

const KINDS := ["clear", "cloudy", "breeze", "mist", "shower"]
## Out of a hundred hours. What is left is clear. Mist keeps to the early morning and the night.
const SHARE := {"cloudy": 15.0, "breeze": 8.0, "mist": 16.0, "shower": 6.0}
const SHARE_AT := {"grass_shoulder": {"breeze": 18.0}, "river_mouth": {"shower": 11.0}}
## How much cloud, wind and mist belong to each.
const COVER := {"clear": 0.0, "cloudy": 0.8, "breeze": 0.3, "mist": 0.35, "shower": 0.9}
## How many times likelier each is in the middle of summer and of winter. Half way between, both count half.
const IN_SUMMER := {"cloudy": 0.6, "breeze": 1.4, "mist": 0.6, "shower": 0.4}
const IN_WINTER := {"cloudy": 1.4, "breeze": 0.8, "mist": 1.1, "shower": 1.6}
const STORMS := 0.45  ## Of the showers in the middle of winter.
const FIRST_DAY := 86400.0  ## A new home has clear weather for this long.
const COME := 45.0  ## Seconds that any change takes, so that the light never jumps.
const COMES_ON := 15.0  ## The same for rain the story brings, which people have to run from.
const DRY := 240.0  ## Seconds until the ground is dry again.
const BOW := 80.0  ## Seconds a rainbow stays.

const GRID := Vector2i(40, 48)  ## Tiles in the picture of the ground that the rain falls on.
const STEP := 0.05  ## Every tile's height is a whole number of these.
const FEW := 60  ## Tiles looked at in one frame.

## What can be in the air: how many, the box of air it crosses, which way it goes, and how it moves.
const DRIFTS := {
	"seeds": {"count": 110, "box": Vector3(24, 2.4, 20), "from": Vector3(-12, 0.6, -9), "way": Vector3(1.5, 0, 0.35), "wobble": 0.35, "tumble": 0.35, "groups": 10},
	"petals": {"count": 34, "box": Vector3(22, 6.5, 20), "from": Vector3(-11, 0.1, -24), "way": Vector3(0.22, -0.42, 0.10), "wobble": 0.7, "tumble": 1.1, "groups": 0},
	"dust": {"count": 110, "box": Vector3(14, 3.4, 11), "from": Vector3(-6.5, 0.4, -8), "way": Vector3(0.05, 0.06, 0.03), "wobble": 0.3, "tumble": 0.5, "groups": 0, "twinkle": 1.0, "shine": 3.0},
	"foam": {"count": 30, "box": Vector3(24, 0.05, 17), "from": Vector3(-12, 0.07, -7), "way": Vector3(1.1, 0, -0.45), "wobble": 0.12, "tumble": 1.5, "groups": 7, "hop": 0.10},
	"bubbles": {"count": 16, "box": Vector3(15, 5.0, 11), "from": Vector3(-7.5, 0.8, -5), "way": Vector3(0.20, 0.34, 0.12), "wobble": 0.45, "tumble": 0.0, "groups": 5, "face": 1.0},
	"clocks": {"count": 26, "box": Vector3(24, 3.6, 24), "from": Vector3(-12, 0.7, -13), "way": Vector3(0.55, 0, 0.3), "wobble": 0.5, "tumble": 0.0, "groups": 6, "face": 1.0},
	"blossom": {"count": 22, "box": Vector3(22, 4.4, 22), "from": Vector3(-10, 10.0, -14), "way": Vector3(0.65, -0.16, 0.35), "wobble": 0.6, "tumble": 1.0, "groups": 5},
	"wattle": {"count": 40, "box": Vector3(22, 4.4, 22), "from": Vector3(-10, 10.0, -14), "way": Vector3(0.5, -0.12, 0.28), "wobble": 0.5, "tumble": 0.8, "groups": 5},
	"leaves": {"count": 54, "box": Vector3(30, 4.2, 26), "from": Vector3(-15, 0.4, -13), "way": Vector3(3.1, -0.10, 0.9), "wobble": 0.55, "tumble": 2.1, "groups": 7},
}
static var DRIFT_AT := Places.with("drift", {"long_sand": "foam", "river_mouth": "clocks", "green_pool": "petals", "dunes": "seeds", "grass_shoulder": "seeds", "sounding_caves": "dust", "washing_cove": "bubbles", "home": "blossom"})

static var want_storm := false  ## The shower that must come is a storm.
static var want := ""  ## A kind that must come, for tests and pictures.

var game: Node
var kind := "clear"
var rain := 0.0  ## How hard it is raining, 0 to 1.
var wet := 0.0
var cover := 0.0
var wind := 1.0
var mist := 0.0
var stormy := false  ## The shower is a storm.
var _place := ""
var _hour := 0  ## The hour the weather was settled in.
var _rained := ""  ## The hour and place whose shower is over.
var _luck := RandomNumberGenerator.new()  ## The same for everybody in that hour.
var _t := 0.0
var _left := 0.0  ## Seconds of the shower still to come, from when it has begun in earnest.
var _comes_on := false  ## This shower may begin over somebody who is ashore.
var _bow_due := false
var _bow_t := -1.0
var _water_in := 0.0
var _green := 9.0
var _shown := [-1.0, -1.0, -1.0]
var _rain_node: MeshInstance3D
var _rain_paint := ShaderMaterial.new()
var _mist_node: MeshInstance3D
var _mist_paint := ShaderMaterial.new()
var _bow_node: MeshInstance3D
var _bow_paint := ShaderMaterial.new()
var _air: MeshInstance3D
var _air_paint := ShaderMaterial.new()
var _air_kind := ""
var _air_at := ""  ## The place it is hung up in.
var _air_on := 0.0
var _air_meshes := {}
var _open := 1.0  ## 0 under a roof, where no rain falls.
var _ground := PackedByteArray()
var _ground_for := ""
var _ground_next := 0
var _ground_picture: ImageTexture


func _init(main: Node) -> void:
	game = main


# --- What it is like --------------------------------------------------------------------------------------------------


## The number of an hour, by the player's own clock.
static func hour_at(utc: float) -> int:
	return floori((utc + GameClock.zone()) / 3600.0)


static func _luck_of(what: String, hour: int, place: String) -> RandomNumberGenerator:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash("%s %d %s" % [what, hour, place])
	luck.randi()
	return luck


static func kind_at(hour: int, place: String) -> String:
	var at := posmod(hour, 24)
	var roll := _luck_of("weather", hour, place).randf() * 100.0
	var summer := 0.5 + 0.5 * Season.warmth(hour * 3600.0)
	for kind_: String in ["shower", "breeze", "cloudy", "mist"]:
		if kind_ == "mist" and at >= 8 and at < 20:
			continue
		roll -= float(SHARE_AT.get(place, {}).get(kind_, SHARE[kind_])) * lerpf(IN_WINTER[kind_], IN_SUMMER[kind_], summer)
		if roll < 0.0:
			return kind_
	return "clear"


## Whether a shower in that hour is a storm. Only in the colder half of the year.
static func is_storm(hour: int, place: String) -> bool:
	return _luck_of("storm", hour, place).randf() < STORMS * smoothstep(0.1, 0.8, -Season.warmth(hour * 3600.0))


## What belongs in the air of a place at that time of year.
static func drift_of(place: String, utc: float) -> String:
	if place == "home" and Season.within(utc, Season.WATTLE) > 0.0:
		return "wattle"
	return DRIFT_AT.get(place, "")


## What drifts in the air there, or "". Not on every visit.
static func drift_at(hour: int, place: String) -> String:
	return drift_of(place, hour * 3600.0) if _luck_of("air", hour, place).randf() < 0.5 else ""


func is_raining() -> bool:
	return rain > 0.05


## At the start of a visit it is simply like this already, before anybody has seen it otherwise.
func begin() -> void:
	_place = ""
	_settle()
	_jump()


func _settle() -> void:
	_place = game.here_sim().state.crab.place
	_hour = hour_at(game.clock.now())
	_luck = _luck_of("shower", _hour, _place)
	_become(want if want != "" else _expected(game.clock.now(), _place))


func _expected(at: float, place: String) -> String:
	if at - float(game.sim.state.get("created_utc", 0.0)) < FIRST_DAY:
		return "clear"
	var out := kind_at(hour_at(at), place)
	return "clear" if out == "shower" and _rained == "%d %s" % [hour_at(at), place] else out


## What it will be that many real minutes from now, where the crab will be by then. A shower lasts only a few minutes;
## this tells the hour it belongs to.
func next_kind(minutes: float) -> String:
	var now: float = game.clock.now()
	var at := now + maxf(minutes, 0.0) * 60.0
	var sim: Sim = game.here_sim()
	var crab: Dictionary = sim.state.crab
	var leaves: float = crab.walk_started_utc if sim.is_walking() else maxf(crab.leaves_utc, now)
	var place: String = crab.next_place if crab.next_place and at >= leaves + sim.walk_seconds() else crab.place
	if place == _place and hour_at(at) == _hour:
		return "clear" if kind == "shower" and want == "" and at > now + _left + COME * 2.0 else kind
	return want if want != "" else _expected(at, place)


## It comes on to rain wherever the player is, because the story says so. Nothing happens if it rains already.
func comes_on() -> void:
	if not _comes_on and (kind != "shower" or rain == 0.0):
		_become("shower")
		_comes_on = true


func _become(to: String) -> void:
	_comes_on = false
	if to == "shower":
		_left = _luck.randf_range(180.0, 360.0) - COME
		stormy = _storm_due()
		_bow_due = _luck.randf() < 0.6 or stormy
	else:
		stormy = false
	if to == kind:
		return
	kind = to
	changed.emit(kind)


## Everything as it will be once the change is over, except that a shower has not begun yet.
func _jump() -> void:
	cover = _cover_of(kind)
	wind = 1.0
	mist = float(kind == "mist")
	game.look.gloom = 0.0
	rain = 0.0
	wet = 0.0
	_bow_t = -1.0
	_air_on = 0.0


## For pictures: whatever is wanted, at its height. "bow" is the rainbow after a shower.
func show_now(what: String) -> void:
	want = "clear" if what == "bow" else what
	_place = game.here_sim().state.crab.place
	_become(want)
	_jump()
	_t = 30.0
	if _air_wanted() != "":
		_hang_up(_air_wanted(), _ground_name())
		_air_on = 1.0
	if want == "breeze" or stormy:
		wind = _breeze()
	game.look.gloom = float(stormy)
	if want == "shower":
		rain = 1.0
		wet = 1.0
	if what == "bow":
		wet = 0.7
		_start_bow()
		_bow_t = 30.0
	_ground_for = ""
	while not _look_at_ground():
		pass


## Clouds from the kettle never bring one.
func _storm_due() -> bool:
	if want != "":
		return want_storm
	return is_storm(_hour, _place) and _expected(game.clock.now(), _place) == "shower"


func _cover_of(what: String) -> float:
	if stormy:
		return 1.0
	return COVER[what] + (0.2 * _luck_of("cover", _hour, _place).randf() if what in ["clear", "breeze"] else 0.0)


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_t += dt
	var ashore: bool = game.shore != null
	var here: String = game.here_sim().state.crab.place
	if (here != _place or want == "" and hour_at(game.clock.now()) != _hour) and not ashore and not game.sim.is_walking():
		_settle()
	if kind != "shower" and rain == 0.0 and want == "" and not ashore and game.mode in [game.Mode.HOME, game.Mode.LOOKING] and not game.together.away.on() and Links.rained(game.sim):
		_become("shower")  # Clouds from the kettle, which have followed it home.
		game.nipper.later(game.words.links.rain)
	var rate := dt / (COMES_ON if _comes_on else COME)
	cover = move_toward(cover, _cover_of(kind), rate)
	mist = move_toward(mist, float(kind == "mist"), rate)
	var still: bool = game.less_motion()
	wind = move_toward(wind, _breeze() if (kind == "breeze" or stormy) and not still else 1.0, rate)
	_turn_vanes(dt)
	_shower(dt, ashore)
	_dry(dt)
	_tell_shaders()
	game.look.gloom = move_toward(game.look.gloom, float(stormy and rain > 0.0), rate)
	_show_rain(dt, still)
	_tint_grass()
	_show_mist()
	_show_air(dt, still)
	_show_bow(dt)


## Long slow gusts, never faster than the sea can follow.
func _breeze() -> float:
	return 1.52 + 0.17 * sin(_t * 0.13) + 0.11 * sin(_t * 0.071 + 1.0)


func _shower(dt: float, ashore: bool) -> void:
	var on := kind == "shower" and _left > 0.0 and cover > 0.6 and (rain > 0.0 or not ashore or _comes_on)
	if on and rain == 0.0:
		game.caption("rain")
	rain = move_toward(rain, float(on), dt / (COMES_ON if _comes_on and on else COME))
	if kind != "shower" or rain < 1.0 and on:
		return
	_left -= dt if on else 0.0
	if _left <= 0.0 and want != "shower":
		if rain < 0.35 and _bow_due:
			_bow_due = false
			if game.light_now() != "night" and not _tide_has_the_sky():
				_start_bow()
		if rain == 0.0:
			_rained = "%d %s" % [_hour, _place]
			_become("clear")
	if rain > 0.6:
		_water_plants(dt)


func _dry(dt: float) -> void:
	if rain > wet:
		wet = move_toward(wet, rain, dt / 60.0)
	elif rain < 0.3:
		wet = move_toward(wet, 0.0, dt / DRY)


## Rain waters the garden, one plant after another, exactly as a watering can does.
func _water_plants(dt: float) -> void:
	_water_in -= dt
	if _water_in > 0.0 or game.together.away.on():
		return
	_water_in = 4.0
	for plant: Dictionary in Rooms.garden(game.sim).plants:
		if game.sim.can_care(plant) and not game.chores.has(int(plant.uid)) and game.sim.care(plant, game.clock.now()):
			game.home.refresh()
			if game.shore == null and not game.rooms.on():
				game.home.pop(int(plant.uid), 0.10, false)
			return


func _tell_shaders() -> void:
	game.sound.rain = rain
	game.sound.wind = clampf((wind - 1.0) / 0.8, 0.0, 1.0)
	var now := [wet, cover, wind]
	for i in 3:
		if not is_equal_approx(_shown[i], now[i]):
			_shown[i] = now[i]
			RenderingServer.global_shader_parameter_set(["g_wet", "g_cover", "g_wind"][i], now[i])


## Greener or drier wild grass. It moves so little in a day that nobody sees it change.
func _tint_grass() -> void:
	var now := snappedf(Season.green(game.clock.now()), 0.01)
	if now != _green:
		_green = now
		RenderingServer.global_shader_parameter_set("g_green", now)


# --- The ground the rain falls on -------------------------------------------------------------------------------------


## The space that the ground's tiles stand in, and the low corner of the picture of it.
func _floor() -> Node3D:
	return game.shore if game.shore else game.here_home()


func _corner() -> Vector3:
	return Vector3(-20.0, -1.0, -28.0) if game.shore else Vector3(-23.3, 9.0, -31.7)


## Reads the height of a few more tiles. True when it knows them all.
func _look_at_ground() -> bool:
	var what: String = game.shore.place if game.shore else "home"
	if what != _ground_for:
		_ground_for = what
		_ground_next = 0
		_ground.resize(GRID.x * GRID.y * 2)
		_ground.fill(0)
	if _ground_next >= GRID.x * GRID.y:
		return true
	var from := _corner()
	for i in range(_ground_next, mini(_ground_next + FEW, GRID.x * GRID.y)):
		var x := from.x + i % GRID.x + 0.5
		var z := from.z + i / GRID.x + 0.5
		var lies := -99.0  # Where a drop lands, and where the air begins.
		var air := from.y
		if game.shore:
			var h: float = game.shore.floor_at(x, z)
			air = maxf(h, 0.0)
			var tiles: bool = game.shore.inside(x, z)
			if h < 0.0 and (tiles or z > 8.0):
				lies = Shore.pool_at() if tiles and (z < -8.0 or game.shore.place == "sounding_caves" and z < 0.0) else 0.02
			elif tiles and not game.shore.is_blocked(Vector3(x, 0, z)) and not (game.shore.place == "sounding_caves" and z < 0.0):
				lies = h
		else:
			var tile := Vector2i(roundi(x + 2.8), roundi(z + 5.5 - Home.FRONT))
			if game.open_at_home(tile):
				lies = game.here_home().tile_middle(tile).y
		_ground[i * 2] = clampi(roundi((lies - from.y) / STEP), 0, 255)
		_ground[i * 2 + 1] = clampi(roundi((air - from.y) / STEP), 0, 255)
	_ground_next += FEW
	if _ground_next < GRID.x * GRID.y:
		return false
	var image := Image.create_from_data(GRID.x, GRID.y, false, Image.FORMAT_RG8, _ground)
	if _ground_picture:
		_ground_picture.update(image)
	else:
		_ground_picture = ImageTexture.create_from_image(image)
	for paint: ShaderMaterial in [_rain_paint, _air_paint]:
		paint.set_shader_parameter("ground", _ground_picture)
		paint.set_shader_parameter("corner", Vector2(from.x, from.z))
		paint.set_shader_parameter("low", from.y)
	_hang_drips()
	return true


## The rain leans the way that the wind blows, and a vane points to where it comes from, never quite still.
func _turn_vanes(dt: float) -> void:
	for vane: Node3D in get_tree().get_nodes_in_group("wind_vanes"):
		if vane.is_visible_in_tree():
			var time: float = game.time()
			var house: Node3D = vane.get_parent()
			var from := PI - 0.4 - house.rotation.y + (0.10 + 0.22 * (wind - 1.0)) * (sin(time * 0.7) + 0.5 * sin(time * 1.9))
			vane.rotation.y = lerp_angle(vane.rotation.y, from, 1.0 - exp(-dt * 1.5 * wind))


## The eaves of whatever has a roof, for the last drops of a shower.
func _hang_drips() -> void:
	var ends := _eaves()
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	for i in 6:
		var pair: Array = ends[i % ends.size()] if not ends.is_empty() else [Vector3.ZERO, Vector3.ZERO, -99.0]
		a.append(Vector4(pair[0].x, pair[0].y, pair[0].z, pair[2]))
		b.append(Vector4(pair[1].x, pair[1].y, pair[1].z, pair[2]))
	_rain_paint.set_shader_parameter("edge_a", a)
	_rain_paint.set_shader_parameter("edge_b", b)


func _eaves() -> Array:
	var out := []
	if game.shore:
		return out
	var home: Home = game.here_home()
	for item: Dictionary in game.here_sim().state.home.items:
		var edges: Array = {
			"tarp_shelter": [[Vector3(-0.96, 2.03, 0.88), Vector3(0.96, 2.03, 0.88)], [Vector3(-0.96, 1.24, -0.94), Vector3(0.96, 1.24, -0.94)]],
			"hut": [[Vector3(-1.28, 1.78, 1.26), Vector3(1.28, 1.78, 1.26)], [Vector3(-1.28, 1.78, -1.26), Vector3(1.28, 1.78, -1.26)]],
			"cottage": [[Vector3(-1.78, 1.76, 1.34), Vector3(1.78, 1.76, 1.34)], [Vector3(-1.78, 1.76, -1.34), Vector3(1.78, 1.76, -1.34)]],
		}.get(item.id, [])
		var at := home.rest_of(item).translated_local(Vector3(0, BuildModels.lift(item), 0))
		for e: Array in edges:
			out.append([at * (e[0] as Vector3), at * (e[1] as Vector3), at.origin.y - BuildModels.lift(item) + 0.02])
	return out


# --- Rain -------------------------------------------------------------------------------------------------------------


func _show_rain(dt: float, still: bool) -> void:
	var on := rain > 0.0 or wet > 0.45
	if on and _rain_node == null:
		_rain_node = _node(rain_mesh(), _rain_paint, "rain")
	if _rain_node:
		_rain_node.visible = on
	if not on:
		if _air_on == 0.0 and _air_wanted() == "":  # It is read afresh the next time that anything falls or drifts.
			_ground_for = ""
		return
	var known := _look_at_ground()
	var under: bool = game.shore != null and (game.shore.place == "sounding_caves" and game.walker.tile.y < 8 or game.ashore.walked_in() == Burrows.PLACE \
			or game.shore.inland != null and game.shore.inland.is_raining())  # Drops falling up and down at once would be a muddle.
	_open = move_toward(_open, 0.0 if under else 1.0, dt / 1.5)
	var storm: float = game.look.gloom
	var much := rain * _open * (0.5 if still else 1.0 + storm)
	var view: View = game.view
	var space := _floor().global_transform
	_rain_paint.set_shader_parameter("amount", much)
	_rain_paint.set_shader_parameter("drip", smoothstep(0.4, 0.8, wet) * float(known))
	_rain_paint.set_shader_parameter("about", view.global_position - view.global_basis.z * 15.5)
	_rain_paint.set_shader_parameter("here", space.affine_inverse() * (game.person.global_position as Vector3))
	_rain_paint.set_shader_parameter("space", space)
	_rain_paint.set_shader_parameter("lean", Vector2(0.17, 0.07) * wind * (1.0 + 0.7 * storm))


func _node(mesh: Mesh, paint: ShaderMaterial, shader: String) -> MeshInstance3D:
	paint.shader = load("res://look/shaders/%s.gdshader" % shader)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.custom_aabb = AABB(Vector3(-600, -60, -600), Vector3(1200, 300, 1200))
	game.look.set_far(node)
	add_child(node)
	return node


## Strokes, rings with the drops they knock up, rings at sea, and drips. UV is what it is and when it joins in.
static func rain_mesh() -> ArrayMesh:
	var m := Bits.new(3)
	for i in 500:  # Those above 1 only fall in a storm.
		m.start(0.0, (i + 0.5) / 230.0 if i < 230 else 1.0 + (i - 229.5) / 270.0)
		m.drop()
	for i in 64:
		m.start(1.0, (i + 0.5) / 64.0)
		m.ring(12)
		m.again(2.0)
		for j in 3:
			m.drop(j * 2.0)
	for i in 56:
		m.start(3.0, (i + 0.5) / 56.0)
		m.ring(12)
	for i in 30:
		m.start(4.0, (i + 0.5) / 30.0)
		m.drop()
	return m.mesh()


# --- Mist -------------------------------------------------------------------------------------------------------------


func _show_mist() -> void:
	if mist > 0.0 and _mist_node == null:
		_mist_node = _node(mist_mesh(), _mist_paint, "mist")
	if _mist_node:
		_mist_node.visible = mist > 0.0
		_mist_paint.set_shader_parameter("amount", mist * 1.02)


## Low banks that lie well outside the crab's walk at sea, and in the bays inside it.
static func mist_mesh() -> ArrayMesh:
	var m := Bits.new(11)
	for i in 5:
		# Round each landing: how far round and out from the middle, how long and how high. Beside the crab as seen from the
		# beach, further out, where the garden looks down on the water, and in the bays to either side.
		var fleet := [[-0.12, 214.0, 62.0, 4.4], [0.17, 255.0, 90.0, 6.0], [-0.52, 146.0, 34.0, 2.6], [0.50, 146.0, 32.0, 2.3]]
		for j in fleet.size():
			var f: Array = fleet[j]
			var way: float = i * TAU / 5.0 + f[0]
			m.bank(Vector2(sin(way), cos(way)) * float(f[1]), 0.0, f[2], f[3], 0.5 * fposmod((i * 4 + j) * 0.618, 1.0))
	return m.mesh()


# --- What drifts ------------------------------------------------------------------------------------------------------


## What should be in the air where the player is.
func _air_wanted() -> String:
	if kind == "mist" or kind == "shower" and not (stormy and rain > 0.0) or game.together.away.on():
		return ""
	var shore: Shore = game.shore
	if shore == null and game.mode not in [game.Mode.HOME, game.Mode.LOOKING, game.Mode.WAKING, game.Mode.NAMING]:
		return ""
	var where: String = game.ashore.part().place if shore else "home"
	if where == Burrows.PLACE:
		return ""
	if (kind == "breeze" or stormy) and where not in ["sounding_caves", "grass_shoulder"]:
		return "leaves"
	if want != "":
		return drift_of(where, game.clock.now())
	return drift_at(_hour, where)


func _show_air(dt: float, still: bool) -> void:
	var to := _air_wanted()
	var at := "" if to == "" else _ground_name()
	if _air_on == 0.0 and to != "":
		_hang_up(to, at)
	var ready := to != "" and to == _air_kind and at == _air_at
	if ready:
		ready = _look_at_ground()
	_air_on = move_toward(_air_on, 0.0 if not ready else 1.0, dt / (12.0 if ready else 1.5))
	if _air == null:
		return
	_air.visible = _air_on > 0.0
	if _air.visible:
		_air.global_transform = _floor().global_transform
		_air_paint.set_shader_parameter("amount", _air_on * 1.1 * (0.5 if still else 1.0))


func _ground_name() -> String:
	return game.shore.place if game.shore else "home"


func _hang_up(what: String, at: String) -> void:
	if what == _air_kind and at == _air_at:
		return
	if _air == null:
		_air = _node(null, _air_paint, "drift")
	_air_kind = what
	_air_at = at
	var d: Dictionary = DRIFTS[what]
	if not _air_meshes.has(what):
		_air_meshes[what] = drift_mesh(what)
	_air.mesh = _air_meshes[what]
	var from: Vector3 = d.from
	if what == "leaves" and at == "home":
		from.y = 10.2
	var home_low := 9.0 if at == "home" else 0.0  # At home the ground is a crab's height up, and the same everywhere.
	_air_paint.set_shader_parameter("box", d.box)
	_air_paint.set_shader_parameter("from_", from - Vector3(0, home_low, 0))
	_air_paint.set_shader_parameter("way", d.way)
	for name_: String in ["wobble", "tumble"]:
		_air_paint.set_shader_parameter(name_, d[name_])
	for name_: String in ["face", "twinkle", "hop"]:
		_air_paint.set_shader_parameter(name_, d.get(name_, 0.0))
	_air_paint.set_shader_parameter("shine", d.get("shine", 0.6))
	_air.custom_aabb = AABB(from - Vector3.ONE, d.box + Vector3(2, 6, 2))


static func drift_mesh(what: String) -> ArrayMesh:
	var d: Dictionary = DRIFTS[what]
	var m := Bits.new(hash(what) % 1000)
	for i in d.count:
		m.start(0.0, fposmod(i * 0.618, 1.0) * 0.95)
		if d.groups > 0:  # Loose groups with clear air between them.
			var g: int = i % int(d.groups)
			var middle := Vector2(fposmod(g * 0.754 + 0.13, 1.0), fposmod(g * 0.569 + 0.37, 1.0))
			m.own.r = fposmod(middle.x + m.rng.randfn(0.0, 0.045), 1.0)
			m.own.b = fposmod(middle.y + m.rng.randfn(0.0, 0.045), 1.0)
		m.call("_" + what, i)
	return m.mesh()


# --- The rainbow ------------------------------------------------------------------------------------------------------


func _tide_has_the_sky() -> bool:
	return Tides.waiting(game.sim) == "rainbow" or game.tides._t >= 0.0 or game.stories.is_showing() or game._whale_t >= 0.0


## Far off behind what the player is looking at, a little to the left, so that its right foot comes down in the picture.
## Never in front of a low sun: a rainbow stands opposite it.
func _start_bow() -> void:
	if _bow_node == null:
		_bow_node = _node(rainbow_mesh(), _bow_paint, "rainbow")
	var view: View = game.view
	var way := atan2(-view.global_basis.z.x, -view.global_basis.z.z) + 0.115
	var sun: Vector3 = game.look.sun_at
	if absf(angle_difference(way, atan2(sun.x, sun.z))) < deg_to_rad(75.0) and Vector2(sun.x, sun.z).length() > 0.5 * sun.length():
		way = atan2(-sun.x, -sun.z)
	_bow_node.position = Vector3(view.global_position.x, 0, view.global_position.z) + Vector3(sin(way), 0, cos(way)) * 540.0 + Vector3(0, -8, 0)
	_bow_node.rotation.y = way + PI
	_bow_node.scale = Vector3(112, 112, 1)
	_bow_t = 0.0


func _show_bow(dt: float) -> void:
	if _bow_t < 0.0:
		if _bow_node:
			_bow_node.visible = false
		return
	_bow_t += dt
	_bow_node.visible = true
	_bow_paint.set_shader_parameter("to_", smoothstep(0.0, 9.0, _bow_t))
	_bow_paint.set_shader_parameter("from_", smoothstep(BOW - 9.0, BOW, _bow_t))
	if _bow_t > BOW:
		_bow_t = -1.0


static func rainbow_mesh() -> ArrayMesh:
	var m := Bits.new(1)
	var bands := [Color("d4513f"), Color("ee9240"), Color("f4d45c"), Color("74b469"), Color("4b98c9"), Color("7c62b4")]
	for i in 96:
		for j in bands.size():
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				m.mark = Vector2((i + c.x) / 96.0, 1.0 - 0.0185 * (j + c.y))
				m.point(Vector3(cos(m.mark.x * PI), sin(m.mark.x * PI), 0) * m.mark.y, Vector3.BACK, bands[j])
	return m.mesh()


# --- Small shapes -----------------------------------------------------------------------------------------------------


## Puts many small shapes into one mesh. Every point carries its shape's own four random numbers and its marks.
class Bits:
	var rng := RandomNumberGenerator.new()
	var own := Color()
	var mark := Vector2.ZERO
	var _st := SurfaceTool.new()

	func _init(seed_value: int) -> void:
		rng.seed = seed_value
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)

	func start(kind_: float, joins: float) -> void:
		own = Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		mark = Vector2(kind_, joins)

	func again(kind_: float) -> void:
		mark.x = kind_

	func point(p: Vector3, n := Vector3.UP, c := Color.WHITE) -> void:
		_st.set_custom(0, own)
		_st.set_uv(mark)
		_st.set_normal(n)
		_st.set_color(c)
		_st.add_vertex(p)

	func face(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
		var n := (b - a).cross(c - a).normalized()
		for p: Vector3 in [a, b, c]:
			point(p, n, color)

	func mesh() -> ArrayMesh:
		return _st.commit()

	## x is across, y along, and z above 0.5 marks the light side. `turn_` tells the drops of one splash apart.
	func drop(turn_ := 0.0) -> void:
		for side: float in [-1.0, 1.0]:
			var z := turn_ + (0.75 if side < 0.0 else 0.25)
			for p: Array in [[0.0, 1.0], [side, 0.22], [0.0, 0.0]]:
				point(Vector3(p[0], p[1], z if turn_ == 0.0 else turn_ + 0.75))

	## y is 0 on the inner edge and 1 on the outer.
	func ring(sides: int) -> void:
		for i in sides:
			var a := Vector2.from_angle(i * TAU / sides)
			var b := Vector2.from_angle((i + 1) * TAU / sides)
			for p: Vector3 in [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(a.x, 1, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, 1, b.y), Vector3(a.x, 1, a.y)]:
				point(p)

	## A bank of mist: six long flat lumps side by side, and three on their backs.
	func bank(at: Vector2, base: float, long: float, high: float, comes: float) -> void:
		var out := Vector3(at.x, 0, at.y).normalized()
		var along := Vector3(out.z, 0, -out.x)
		for i in 9:
			var top := i >= 6
			var u := (i - 7.0) * 0.5 if top else (i / 5.0 * 2.0 - 1.0)
			u += rng.randf_range(-0.12, 0.12)
			var wide := long * (rng.randf_range(0.10, 0.16) if top else rng.randf_range(0.19, 0.25) * (1.0 - 0.45 * absf(u)))
			var tall := high * (rng.randf_range(0.45, 0.7) if top else rng.randf_range(0.5, 0.72) * (1.0 - 0.4 * absf(u)))
			var side := 0.0 if top else (1.0 if i % 2 else -1.0) * rng.randf_range(0.04, 0.09) * long
			var middle := Vector3(at.x, base + (high * 0.4 if top else 0.0), at.y) + along * u * long * 0.35 + out * side
			own = Color(middle.x, middle.y, middle.z, comes + absf(u) * 0.05)
			mark = Vector2(wide, tall)
			_st.set_uv2(Vector2(comes, base))
			_dome(Color(rng.randf_range(0.5, 0.75), 0, 0))

	## Half a ball, one metre across the middle, open below.
	func _dome(marks: Color) -> void:
		for i in 11:
			var a := Vector2.from_angle(i * TAU / 11.0)
			var b := Vector2.from_angle((i + 1) * TAU / 11.0)
			var low := [Vector3(a.x, -0.05, a.y), Vector3(b.x, -0.05, b.y)]
			var up := [Vector3(a.x * 0.72, 0.69, a.y * 0.72), Vector3(b.x * 0.72, 0.69, b.y * 0.72)]
			for p: Vector3 in [low[0], up[1], up[0], low[0], low[1], up[1], up[0], up[1], Vector3.UP]:
				point(p, Vector3.UP, marks)

	func _cup(long: float, wide: float, bend: float, inside: Color, tip: Color) -> void:
		var a := Vector3(-long * 0.5, 0, 0)
		var b := Vector3(long * 0.5, bend * 0.5, 0)
		var m := Vector3(long * 0.08, -bend, 0)
		var l := Vector3(long * 0.10, bend * 0.4, -wide * 0.5)
		var r := Vector3(long * 0.10, bend * 0.4, wide * 0.5)
		face(a, m, l, inside)
		face(a, r, m, inside.lightened(0.08))
		face(m, b, l, tip)
		face(m, r, b, tip.lightened(0.10))

	func _petals(i: int) -> void:
		var c: Color = [Color("d8489a"), Color("e98bbd"), Color("f6d9e6")][i % 3]
		_cup(0.19, 0.13, 0.05, c.darkened(0.1), c)

	func _blossom(i: int) -> void:
		var c: Color = [Color("ee7f8e"), Color("f7e3d2"), Color("f0a48c")][i % 3]
		_cup(0.20, 0.14, 0.05, c.darkened(0.1), c)

	## Wattle: a loose golden ball.
	func _wattle(i: int) -> void:
		_gem([0.065, 0.05, 0.08][i % 3], [Color("f7c52e"), Color("fbd95a"), Color("eeb021")][i % 3])

	func _leaves(i: int) -> void:
		var c: Color = [Color("c9a13c"), Color("7f9a3e"), Color("b8603a"), Color("dcc070")][i % 4]
		_cup(0.46, 0.19, 0.08, c, c.darkened(0.12))

	## Grass seed: a dark grain with a long pale plume.
	func _seeds(_i: int) -> void:
		var k := Color("8a4a26")
		var c := Color("fffbea")
		face(Vector3(-0.27, 0, 0), Vector3(-0.14, 0.036, 0), Vector3(-0.14, -0.036, 0), k)
		face(Vector3(-0.14, 0.036, 0), Vector3(-0.03, 0, 0), Vector3(-0.14, -0.036, 0), k)
		for a: float in [0.0, 1.2, 2.4]:
			var o := Vector3(0, cos(a), sin(a)) * 0.095
			face(Vector3(-0.06, 0, 0), Vector3(0.32, 0, 0) + o, Vector3(0.19, 0, 0) - o * 0.4, c)

	## Dandelion: a grain on a thread under a star of fine hairs.
	func _clocks(_i: int) -> void:
		var hair := Color("fffaf0")
		var top := Vector3(0, 0.05, 0)
		for i in 9:
			var a := PI * (-0.10 + 1.20 * i / 8.0)
			var tip := top + Vector3(cos(a), sin(a), 0) * 0.12
			var side := Vector3(-sin(a), cos(a), 0) * 0.011
			face(top, tip - side, tip + side, hair)
		face(top + Vector3(-0.006, 0, 0), top + Vector3(0.006, 0, 0), Vector3(0, -0.11, 0), hair.darkened(0.25))
		face(Vector3(-0.017, -0.10, 0), Vector3(0.017, -0.10, 0), Vector3(0, -0.17, 0), Color("6e4a2c"))

	## A bright rim that changes colour as it goes round, and the window it reflects. The middle is left out.
	func _bubbles(_i: int) -> void:
		var hues := [Color("f7a8d8"), Color("fbe6a6"), Color("8fe6d8"), Color("8fb8fa"), Color("d7a4f4")]
		var from := rng.randi() % 5
		for i in 20:
			var a := Vector2.from_angle(i * TAU / 20.0)
			var b := Vector2.from_angle((i + 1) * TAU / 20.0)
			var t := i / 4.0
			var c: Color = hues[(from + int(t)) % 5].lerp(hues[(from + int(t) + 1) % 5], fposmod(t, 1.0))
			var thick := 0.90 - 0.05 * sin(i * TAU / 20.0 + 0.7)
			for p: Vector2 in [a, b, a * thick, b, b * thick, a * thick]:
				point(Vector3(p.x, p.y, 0) * 0.17, Vector3.BACK, c)
		for i in 4:
			var a := Vector2.from_angle(2.0 + i * 0.19)
			var b := Vector2.from_angle(2.0 + (i + 1) * 0.19)
			for p: Vector2 in [a * 0.76, b * 0.76, a * 0.60, b * 0.76, b * 0.60, a * 0.60]:
				point(Vector3(p.x, p.y, 0.01) * 0.17, Vector3.BACK, Color("ffffff"))

	func _gem(size: float, c: Color) -> void:
		for y: float in [-1.0, 1.0]:
			for i in 4:
				var a := Vector2.from_angle(i * TAU / 4.0)
				var b := Vector2.from_angle((i + 1) * TAU / 4.0)
				face(Vector3(0, y, 0) * size, Vector3(a.x, 0, a.y) * size * 0.7, Vector3(b.x, 0, b.y) * size * 0.7, c)

	func _dust(i: int) -> void:
		_gem(0.07, [Color("9ff2ea"), Color("fff2c8"), Color("bfa8f4")][i % 3])

	func _foam(i: int) -> void:
		_gem(0.055 if i % 3 else 0.085, Color("fbfaf2"))


## Whether what is in the air is drawn. Seen from close to the ground it is as large as a hand.
func drifts(on: bool) -> void:
	if is_instance_valid(_air):
		_air.layers = int(on)
