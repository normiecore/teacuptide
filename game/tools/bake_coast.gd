extends SceneTree
## Works out the shape of the sea floor once, so that the game doesn't have to while it starts. Writes look/tex/coast.png:
## a square of twice Look.SEA_HALF metres with the island in the middle.
##   Red: height of the sea floor, from -4 m to +1 m. Green: how far it is to the water's edge, from -4 m (on land) to +12 m.
##   Blue: what lies on the bottom. 0 is sand, about a half is weed, 1 is reef.
## Run it again after any change to Island.ground() or to Shore.LAYOUTS, and then once with --import:
## godot --headless --path game -s res://tools/bake_coast.gd
## With -- bay at the end it makes look/tex/coast_bay.png instead, of the sandbanks out at sea (core/bay.gd).

static var N := 1024
static var half := Look.SEA_HALF
static var middle := Vector2.ZERO
static var bay := false
const REACH := 12.0  ## Furthest distance to the edge that is kept.
const TILES := 8.0  ## Half the width of a landing.

var _landings: Array = []


func _initialize() -> void:
	var began := Time.get_ticks_msec()
	bay = "bay" in OS.get_cmdline_user_args()
	if bay:
		N = 512
		half = Bay.SEA_HALF
		middle = Bay.SEA_MID
	for place: String in Island.ORDER:
		_landings.append([place, Island.landing(place).affine_inverse()])
	var per := half * 2.0 / N
	var height := PackedFloat32Array()
	height.resize(N * N)
	for j in N:
		for i in N:
			height[j * N + i] = _height(_at(i), _at(j))
	print("heights after %d ms" % (Time.get_ticks_msec() - began))
	# Every place where two neighbours lie on different sides of the edge has the edge between them.
	var far := PackedFloat32Array()
	far.resize(N * N)
	far.fill(REACH * REACH)
	var span := int(REACH / per)
	for j in range(1, N - 1):
		for i in range(1, N - 1):
			var dry := height[j * N + i] > 0.0
			for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				if (height[(j + step.y) * N + i + step.x] > 0.0) == dry:
					continue
				var a := Vector2(_at(i), _at(j))
				var b := Vector2(_at(i + step.x), _at(j + step.y))
				for k in 7:
					var mid := (a + b) * 0.5
					if (_height(mid.x, mid.y) > 0.0) == dry:
						a = mid
					else:
						b = mid
				var edge := (a + b) * 0.5
				for y in range(maxi(0, j - span), mini(N, j + span + 1)):
					var dz := _at(y) - edge.y
					for x in range(maxi(0, i - span), mini(N, i + span + 1)):
						var dx := _at(x) - edge.x
						var d := dx * dx + dz * dz
						if d < far[y * N + x]:
							far[y * N + x] = d
	print("edges after %d ms" % (Time.get_ticks_msec() - began))
	for k in N * N:
		far[k] = sqrt(far[k]) * (-1.0 if height[k] > 0.0 else 1.0)
	# Square tiles make square corners. Smoothing the distance rounds them, and leaves a straight shore where it is.
	for turn in 2:
		far = _soften(far)
	for k in N * N:  # The floor slopes down from every edge, so that the glaze thins out towards it.
		if far[k] > 0.0:
			height[k] = maxf(minf(height[k], -0.05), -(0.05 + 0.50 * far[k])) if far[k] < 8.5 else height[k]
	height = _soften(height)
	var patch := FastNoiseLite.new()
	patch.seed = 5
	patch.frequency = 0.075
	patch.fractal_octaves = 3
	var bytes := PackedByteArray()
	bytes.resize(N * N * 3)
	for j in N:
		for i in N:
			var k := j * N + i
			var h := height[k]
			var lies := 0.0
			if h < 0.0 and h > Island.SEA_FLOOR + 0.02:
				var n := patch.get_noise_2d(_at(i), _at(j)) * 1.6
				var weed := smoothstep(0.05, 0.35, n) * smoothstep(1.4, 2.6, far[k])
				var reef := smoothstep(0.05, 0.35, patch.get_noise_2d(_at(i) * 1.3 + 400.0, _at(j) * 1.3) * 1.6) * smoothstep(3.0, 5.0, far[k])
				lies = maxf(weed * 0.5, reef)
			bytes[k * 3] = int(clampf((h + 4.0) / 5.0, 0.0, 1.0) * 255.0 + 0.5)
			bytes[k * 3 + 1] = int(clampf((far[k] + 4.0) / 16.0, 0.0, 1.0) * 255.0 + 0.5)
			bytes[k * 3 + 2] = int(lies * 255.0 + 0.5)
	var file := ProjectSettings.globalize_path("res://look/tex/coast%s.png" % ("_bay" if bay else ""))
	Image.create_from_data(N, N, false, Image.FORMAT_RGB8, bytes).save_png(file)
	print("coast.png: %d KB in %d ms" % [FileAccess.get_file_as_bytes(file).size() / 1024, Time.get_ticks_msec() - began])
	quit()


static func _at(i: int) -> float:
	return ((i + 0.5) / N * 2.0 - 1.0) * half


func _height(x: float, z: float) -> float:
	if bay:
		return Bay.ground(x + middle.x, z + middle.y)
	var r := sqrt(x * x + z * z)
	if r > 172.0:
		return Island.SEA_FLOOR
	if r < 100.0:
		return 1.0
	var h := Island.ground(x, z)
	if r > Island.SHORE_AT - 12.0 and r < Island.SHORE_AT + 12.0:
		for l: Array in _landings:
			var p: Vector3 = l[1] * Vector3(x, 0, z)
			if p.x > -TILES and p.x < Shore.wide(l[0]) - TILES and absf(p.z) < TILES:
				var tile := Vector2i(floori(p.x + TILES), floori(p.z + TILES))
				if tile.x < Shore.SIZE and Shore.LAYOUTS[l[0]][tile.y][tile.x] == "=":  # The water goes on under a jetty.
					return -1.0
				return Shore.tile_height(l[0], tile)
	return h


static func _soften(from: PackedFloat32Array) -> PackedFloat32Array:
	var out := from.duplicate()
	for j in range(1, N - 1):
		for i in range(1, N - 1):
			var k := j * N + i
			var near := from[k - 1] + from[k + 1] + from[k - N] + from[k + N]
			var corner := from[k - N - 1] + from[k - N + 1] + from[k + N - 1] + from[k + N + 1]
			out[k] = from[k] * 0.25 + near * 0.125 + corner * 0.0625
	return out
