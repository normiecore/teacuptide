class_name GarmentShape
extends RefCounted
## A knitted garment laid out flat, as a small picture: for its pattern on the tray, for a finished one in its own colours,
## for how far one has come beside the knitting, and as a vague shadow while it is still to be learnt. The rows run up from
## the bottom, as they are knitted. Every new pattern needs its outline here, in spans().

const SIDE := 148  ## Points across a picture on the tray.
const LARGE := 2  ## It is drawn this much larger first, and made smaller, which is what smooths its edges.
const SHADOW := Color(0.80, 0.93, 0.92, 0.30)
const CREAM := "moonflower"
const MOST := 140  ## Pictures that are kept.
## The lowest and the highest point of each, of a picture 1 high.
const REACH := {"knit_cowl": [0.24, 0.78], "knit_hat": [0.18, 0.84], "knit_bobble": [0.12, 0.74], "knit_shawl": [0.16, 0.82], "knit_jumper": [0.10, 0.90], "knit_ears": [0.14, 0.78], "knit_long_cap": [0.12, 0.84],
	"knit_poncho": [0.14, 0.86], "knit_lace": [0.18, 0.84], "knit_patterned": [0.10, 0.90], "knit_cable": [0.10, 0.90],
	"knit_collar": [0.20, 0.82], "knit_flat_cap": [0.30, 0.72], "knit_pockets": [0.08, 0.92], "knit_robe": [0.06, 0.93], "knit_blanket": [0.12, 0.88]}
const COLLAR := [[-0.80, 0.30, -0.72], [-0.44, 0.08, -0.36], [0.0, 0.0, 0.0], [0.44, 0.08, 0.36], [0.80, 0.30, 0.72]]  ## The points of a collar: how far to the side, how high, and where they join it.
const POM := {"knit_bobble": Vector3(0.0, 0.80, 0.24), "knit_long_cap": Vector3(0.56, 0.78, 0.18)}  ## Across, up and how thick.

static var _kept := {}


## The oldest makes room, once there are many.
static func _keep(key: String, picture_: Texture2D) -> void:
	while _kept.size() >= MOST:
		_kept.erase(_kept.keys()[0])
	_kept[key] = picture_


## Where it lies at a height: [from, to] pairs, with 0 in the middle and 1 at the edge. `t` is 0 in the first row, 1 in the last.
static func spans(id: String, t: float) -> Array:
	match id:
		"knit_cowl":
			var half := 0.84 - 0.16 * pow(absf(t * 2.0 - 1.0), 5.0) - 0.07 * t
			return [[-half, half]]
		"knit_hat", "knit_bobble", "knit_ears":
			var half := 0.76 if t < 0.24 else 0.69 * sqrt(maxf(0.0, 1.0 - pow((t - 0.24) / 0.77, 2.4)))
			return [[-half, half]]
		"knit_long_cap":
			var up := clampf((t - 0.2) / 0.8, 0.0, 1.0)
			var half := 0.62 if t < 0.2 else 0.56 * pow(1.0 - up, 0.85) + 0.05
			var lean := 0.56 * up * up
			return [[lean - half, lean + half]]
		"knit_shawl":
			var half := 0.95 * pow(t, 0.8)
			var open := 0.24 * maxf(0.0, t - 0.78) / 0.22
			return [[-half, -open], [open, half]] if open > 0.0 else [[-half, half]]
		"knit_poncho", "knit_lace":
			if t > 0.88:
				return [[-0.25, 0.25]]
			var half := lerpf(0.95, 0.27, pow(t / 0.88, 1.15))
			if id == "knit_lace" and t < 0.09:  # Scallops along the hem.
				var out := []
				for i in 6:
					var middle := (i - 2.5) / 3.0 * 0.93
					var wide := 0.155 * sqrt(1.0 - pow(1.0 - t / 0.09, 2.0))
					out.append([middle - wide, middle + wide])
				return out
			return [[-half, half]]
		"knit_flat_cap":
			if t >= 0.24:  # Low, and sloping down to its peak.
				var up := (t - 0.24) / 0.76
				return [[lerpf(-0.66, 0.10, pow(up, 1.5)) - 0.10 * sin(up * PI), 0.12 + 0.80 * pow(maxf(0.0, 1.0 - pow(up, 2.6)), 0.5)]]
			var brim := t / 0.24
			return [[-0.60 - 0.34 * sqrt(brim), lerpf(-0.22, 0.05, brim)]] + ([[lerpf(-0.22, 0.05, brim), 0.86]] if brim > 0.35 else [])
		"knit_collar":
			if t > 0.52:
				var half := lerpf(0.90, 0.40, pow((t - 0.52) / 0.48, 0.8))
				var open := 0.27 * sqrt(maxf(0.0, 1.0 - pow((t - 1.0) / 0.22, 2.0)))
				return [[-half, -open], [open, half]] if open > 0.0 else [[-half, half]]
			var out := []
			for tip: Array in COLLAR:  # Its points, each as wide as it can be where they meet.
				var up := (t - float(tip[1])) / (0.52 - float(tip[1]))
				if up > 0.0:
					var middle := lerpf(tip[0], tip[2], up)
					out.append([middle - 0.18 * up, middle + 0.18 * up])
			return out
		"knit_pockets":
			if t < 0.70:
				return [[-0.62, -0.14], [0.14, 0.62]]
			var up := (t - 0.70) / 0.30
			var half := 0.62 * sqrt(1.0 - up * up)
			var open := 0.14 * sqrt(maxf(0.0, 1.0 - pow(up / 0.42, 2.0)))
			return [[-half, -open], [open, half]] if open > 0.0 else [[-half, half]]
		"knit_robe":
			var half := lerpf(0.60, 0.36, minf(1.0, t / 0.52)) if t < 0.52 else lerpf(0.36, 0.44, (t - 0.52) / 0.32) if t < 0.84 else lerpf(0.44, 0.20, (t - 0.84) / 0.16)
			if t < 0.34 or t > 0.90:
				return [[-half, half]]
			var out := lerpf(0.94, 0.40, clampf((t - 0.40) / 0.50, 0.0, 1.0)) if t > 0.40 else 0.94 - (0.40 - t) * 1.4
			var within := lerpf(0.62, 0.44, clampf((t - 0.34) / 0.34, 0.0, 1.0))
			return [[-out, -within], [-half, half], [within, out]] if t < 0.68 else [[-maxf(out, half), maxf(out, half)]]
		"knit_blanket":
			if t < 0.075 or t > 0.925:  # Tassels at both ends.
				return range(8).map(func(i: int) -> Array: return [(i - 3.5) * 0.205 - 0.055, (i - 3.5) * 0.205 + 0.055])
			return [[-0.80, 0.80]]
	# A jumper: the body, and a sleeve on each side that hangs down and out.
	if t > 0.91:
		return [[-0.25, 0.25]]
	var half := 0.47 if t < 0.8 else lerpf(0.50, 0.30, (t - 0.8) / 0.11)
	if t < 0.16 or t > 0.86:
		return [[-half, half]]
	var out := lerpf(0.97, 0.36, clampf((t - 0.20) / 0.66, 0.0, 1.0)) if t > 0.20 else 0.97 - (0.20 - t) * 3.0
	var within := lerpf(0.68, 0.47, clampf((t - 0.16) / 0.46, 0.0, 1.0))
	if t < 0.62:
		return [[-out, -within], [-half, half], [within, out]]
	return [[-maxf(out, half), maxf(out, half)]]


## A picture of it. `made` of `all` rows are there and in their own colours; those to come are pale, in the wool that is in use.
static func picture(id: String, runs: Array, made: int, all: int, side: int, wool := CREAM) -> Image:
	var big := side * LARGE
	var out := Image.create_empty(big, big, false, Image.FORMAT_RGBA8)
	var reach: Array = REACH.get(id, REACH.knit_jumper)
	var from := roundi(float(reach[0]) * big)
	var high := roundi((float(reach[1]) - float(reach[0])) * big)
	var stitch: String = Wardrobe.about(id).get("knit", {}).get("stitch", "")
	var ends := []
	var sum := 0
	for run: Array in runs:
		sum += int(run[1])
		ends.append(sum)
	var at := 0
	var rim := maxi(2, roundi(big * 0.012))
	for i in high:
		var t := (i + 0.5) / high
		var row := mini(int(t * all), all - 1)
		while at < runs.size() - 1 and row >= int(ends[at]):
			at += 1
		var there := row < made and not runs.is_empty()
		var c := _colour(KnittingModels.colour(runs[at][0] if there else wool), there)
		var line := big - 1 - from - i
		var dark := Color(c.darkened(0.30), c.a)
		if fposmod(t * 26.0, 1.0) < 0.28:  # A hint of rows, few enough to be seen at this size.
			c = Color(c.darkened(0.09), c.a)
		for span: Array in spans(id, t):
			var x := roundi((float(span[0]) * 0.5 + 0.5) * big)
			var wide := roundi((float(span[1]) - float(span[0])) * 0.5 * big)
			if wide <= 0:
				continue
			out.fill_rect(Rect2i(x, line, wide, 1), dark)
			if i >= rim and i < high - rim and wide > rim * 2:
				out.fill_rect(Rect2i(x + rim, line, wide - rim * 2, 1), c)
	_details(out, id, stitch, runs, made, all, from, high, wool)
	out.resize(side, side, Image.INTERPOLATE_LANCZOS)
	return out


static func _colour(c: Color, there: bool) -> Color:
	return c if there else Color(c.lerp(Tray.RIM, 0.35), 0.42)


## What makes one pattern different from another that has the same outline.
static func _details(out: Image, id: String, stitch: String, runs: Array, made: int, all: int, from: int, high: int, wool: String) -> void:
	var big := out.get_width()
	var colour_at := func(t: float) -> Color:
		var row := int(t * all)
		if row >= made or runs.is_empty():
			return _colour(KnittingModels.colour(wool), false)
		for run: Array in runs:
			row -= int(run[1])
			if row < 0:
				return KnittingModels.colour(run[0])
		return KnittingModels.colour(runs[-1][0])
	if POM.has(id):
		var pom: Vector3 = POM[id]
		_disc(out, Vector2(pom.x * 0.5 + 0.5, 1.0 - pom.y) * big, pom.z * 0.5 * big, colour_at.call(0.99))
	if id == "knit_ears":
		for s: float in [-1.0, 1.0]:
			_disc(out, Vector2(0.5 + s * 0.24, 0.245) * big, 0.095 * big, colour_at.call(0.9))
	if id == "knit_cowl":  # The way in, over the head.
		for i in roundi(high * 0.2):
			var t := i / (high * 0.2)
			var half := 0.29 * sqrt(maxf(0.0, 1.0 - pow(t * 2.0 - 1.0, 2.0))) * big
			var c: Color = colour_at.call(0.8 + 0.2 * t)
			out.fill_rect(Rect2i(roundi(big * 0.5 - half), big - 1 - from - roundi(high * 0.77) - i, roundi(half * 2.0), 1), Color(c.darkened(0.5), c.a))
	var at_ := func(x: float, t: float) -> Vector2: return Vector2((x * 0.5 + 0.5) * big, big - 1 - from - t * high)
	var last: Color = colour_at.call(0.97)
	match id:
		"knit_collar":
			for tip: Array in COLLAR:
				_disc(out, at_.call(tip[0], float(tip[1]) + 0.015), 0.055 * big, last)
				_disc(out, at_.call(float(tip[0]) - 0.02, float(tip[1]) + 0.035), 0.034 * big, Color(last.lightened(0.16), last.a))
		"knit_flat_cap":
			_line(out, at_.call(-0.72, 0.25), at_.call(0.88, 0.25), 0.010 * big, Color(colour_at.call(0.25).darkened(0.34), last.a))
			_disc(out, at_.call(0.20, 0.99), 0.026 * big, last)
		"knit_pockets":
			for s: float in [-1.0, 1.0]:
				var c: Color = colour_at.call(0.93)
				var from_ := at_.call(s * 0.38 - 0.23, 0.30) as Vector2
				var to := at_.call(s * 0.38 + 0.23, 0.04) as Vector2
				out.fill_rect(Rect2i(Vector2i(from_), Vector2i(to - from_)), Color(c.darkened(0.34), c.a))
				out.fill_rect(Rect2i(Vector2i(from_), Vector2i(to - from_)).grow(-roundi(big * 0.010)), Color(c.darkened(0.06), c.a))
				out.fill_rect(Rect2i(Vector2i(from_), Vector2i(roundi(to.x - from_.x), roundi(big * 0.045))), Color(last.darkened(0.20), last.a))
				_disc(out, at_.call(s * 0.38, 0.235), 0.022 * big, Color(Color("a9744a"), last.a))
		"knit_robe":
			var c: Color = colour_at.call(0.91)
			var edge := Color(c.darkened(0.30), c.a)
			for s: float in [1.0, -1.0]:
				_line(out, at_.call(s * 0.20, 0.975), at_.call(-s * 0.03, 0.56), 0.036 * big, edge)
				_line(out, at_.call(s * 0.20, 0.975), at_.call(-s * 0.03, 0.56), 0.026 * big, c)
			_line(out, at_.call(-0.05, 0.50), at_.call(-0.05, 0.02), 0.006 * big, Color(colour_at.call(0.2).darkened(0.34), c.a))
			_line(out, at_.call(-0.34, 0.52), at_.call(0.34, 0.52), 0.026 * big, Color(last.darkened(0.30), last.a))
			_line(out, at_.call(-0.34, 0.52), at_.call(0.34, 0.52), 0.018 * big, last)
			for s: float in [-1.0, 1.0]:
				_line(out, at_.call(0.05, 0.51), at_.call(0.05 + s * 0.09, 0.27 + s * 0.02), 0.021 * big, Color(last.darkened(0.30), last.a))
				_line(out, at_.call(0.05, 0.51), at_.call(0.05 + s * 0.09, 0.27 + s * 0.02), 0.013 * big, last)
	var step := roundi(big * 0.018)
	match stitch:
		"cable":
			for i in range(roundi(high * 0.08), roundi(high * 0.86), 2):
				var t := float(i) / high
				var c: Color = colour_at.call(t)
				for x: float in [-0.13, 0.0, 0.13]:
					for s: float in [-1.0, 1.0]:
						out.fill_rect(Rect2i(roundi(big * (0.5 + x + s * 0.026 * sin(t * 24.0))), big - 1 - from - i, step, 2), Color(c.darkened(0.34 if s < 0.0 else 0.16), c.a))
		"two_colour":
			for band: float in [0.18, 0.40, 0.62, 0.78]:
				var c: Color = colour_at.call(band)
				var other := Color((c.darkened(0.45) if c.get_luminance() > 0.6 else c.lerp(Color("fff4dc"), 0.75)), c.a)
				for n in range(-5, 6):
					for up in 2:
						var x := roundi(big * (0.5 + n * 0.042)) + (step if up else 0)
						out.fill_rect(Rect2i(x - step / 2, big - 1 - from - roundi(high * band) - up * step * 2, step, step * 2), other)
		"lace":
			for line in range(1, 8):
				var t := line * 0.1 + 0.04
				var span: Array = spans(id, t)[0]
				for n in range(-8, 9):
					var x := n * 0.115 + (0.0575 if line % 2 else 0.0)
					if x > float(span[0]) + 0.08 and x < float(span[1]) - 0.08:
						_disc(out, Vector2((x * 0.5 + 0.5) * big, big - 1 - from - t * high), step * 0.9, Color(0, 0, 0, 0))


static func _line(out: Image, from: Vector2, to: Vector2, r: float, c: Color) -> void:
	var many := maxi(1, ceili(from.distance_to(to) / maxf(1.0, r * 0.3)))
	for i in many + 1:
		_disc(out, from.lerp(to, float(i) / many), r, c)


static func _disc(out: Image, middle: Vector2, r: float, c: Color) -> void:
	for y in range(-ceili(r), ceili(r) + 1):
		var half := sqrt(maxf(0.0, r * r - y * y))
		out.fill_rect(Rect2i(roundi(middle.x - half), roundi(middle.y) + y, roundi(half * 2.0), 1), c)


## A piece on the tray: finished, or as far as it is.
static func tile(id: String, runs := [], made := 0, all := 1) -> Texture2D:
	var key := "%s %s %d %d" % [id, runs, made, all]
	if not _kept.has(key):
		_keep(key, ImageTexture.create_from_image(picture(id, runs, made, all, SIDE)))
	return _kept[key]


## Its pattern, in wool nobody has dyed.
static func pattern(id: String) -> Texture2D:
	return tile(id, [[CREAM, 1]], 1, 1)


## Only its outline, and that not sharp: there is something, and it isn't known yet.
static func shadow(id: String) -> Texture2D:
	var key := "shadow " + id
	if not _kept.has(key):
		_keep(key, soften(picture(id, [[CREAM, 1]], 1, 1, SIDE)))
	return _kept[key]


static func shadow_of_ball() -> Texture2D:
	if not _kept.has("shadow of a ball"):
		_keep("shadow of a ball", soften(ball(CREAM, true).get_image()))
	return _kept["shadow of a ball"]


## The shadow of any picture. Another craft can use it for its own.
static func soften(from: Image) -> Texture2D:
	var image := from.duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			image.set_pixel(x, y, Color(SHADOW, SHADOW.a * minf(1.0, image.get_pixel(x, y).a * 1.5)))
	var side := image.get_width()
	for part: int in [2, 4, 8, 4, 2, 1]:  # In halves, there and back, so that no steps are left in it.
		image.resize(side / part, side / part, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(image)


## A ball of wool, or loose wool nobody has spun yet.
static func ball(key: String, spun: bool) -> Texture2D:
	var called := "%s %s" % [key, spun]
	if not _kept.has(called):
		var big := SIDE * LARGE
		var out := Image.create_empty(big, big, false, Image.FORMAT_RGBA8)
		var c := KnittingModels.colour(key)
		if spun:
			_disc(out, Vector2(0.5, 0.56) * big, 0.33 * big, c.darkened(0.28))
			_disc(out, Vector2(0.5, 0.56) * big, 0.31 * big, c)
			for way: float in [-0.7, 0.5]:  # Threads wound round it, two ways.
				for n in range(-4, 5):
					for i in 60:
						var a := lerpf(-1.0, 1.0, i / 59.0)
						var p := Vector2(a * sqrt(maxf(0.0, 1.0 - pow(n / 5.0, 2.0))), n / 5.0 + 0.13 * (1.0 - a * a)).rotated(way) * 0.29
						if way > 0.0 and p.x + p.y < 0.02:
							continue
						_disc(out, (Vector2(0.5, 0.56) + p) * big, big * 0.007, Color(c.darkened(0.22), 1.0))
		else:
			for tuft: Array in [[0.34, 0.62, 0.17], [0.64, 0.64, 0.18], [0.50, 0.46, 0.20], [0.48, 0.68, 0.17], [0.30, 0.50, 0.11], [0.70, 0.48, 0.12]]:
				_disc(out, Vector2(tuft[0], tuft[1]) * big, float(tuft[2]) * big, c.darkened(0.16))
			for tuft: Array in [[0.33, 0.60, 0.14], [0.63, 0.62, 0.15], [0.49, 0.44, 0.17], [0.48, 0.65, 0.12], [0.70, 0.46, 0.08]]:
				_disc(out, Vector2(tuft[0], tuft[1]) * big, float(tuft[2]) * big, c)
		out.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
		_keep(called, ImageTexture.create_from_image(out))
	return _kept[called]
