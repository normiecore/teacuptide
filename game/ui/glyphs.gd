class_name Glyphs
extends RefCounted
## The round glazed buttons with a small thing standing on them, for what kind of thing an idea is, and small plain signs drawn
## like a brush mark, for what a setting is for. Each is drawn round `at` and fits in a circle of radius `r`. They differ in
## shape, so colour is never needed to tell them apart.

const GLAZE := Color("3f8790")  ## Of every round button, the one with the trowel included (play/build_tray.gd).
const FOOT := Color("b98a5c")  ## The bare clay under the glaze.


## Everything here is painted once, into one picture, while the game opens. Drawn from that, all the signs on a cloth cost
## one drawing together, and not five to ten each.
const CELL := 72.0  ## Room for one, in points. The largest is a time of day.
const ACROSS := 8
const SHARP := 3.0
const MARKS := ["sound", "music", "touch", "labels", "ideas", "text", "still", "hand", "down", "right", "left", "ask", "tick", "more", "cloud", "friends", "volume", "nature", "touch_sound", "home", "gift", "out", "map", "tell", "find"]

static var sheet: Texture2D
static var _place := {}


## `pictures` are those from look/thumbs.gd.
static func paint(parent: Node, pictures: Dictionary) -> void:
	if sheet or DisplayServer.get_name() == "headless":
		return
	var jobs := {}
	for kind: String in SignModels.KINDS + ["mind"]:
		var picture: Texture2D = pictures.get("hopes" if kind == "mind" else "sign:" + kind)
		jobs["button:" + kind] = func(on: CanvasItem, at: Vector2) -> void:
			disc(on, at, 20.0)
			if picture:
				on.draw_texture_rect(picture, Rect2(at - Vector2(19.5, 20.0), Vector2.ONE * 39.0), false)
	for what: String in MARKS:
		jobs["mark:" + what] = func(on: CanvasItem, at: Vector2) -> void: _mark(on, what, at, 20.0, Color.WHITE, Cloth.DYE)
	jobs.dot = func(on: CanvasItem, at: Vector2) -> void: on.draw_circle(at, 20.0, Color.WHITE, true, -1.0, true)
	jobs.ring = func(on: CanvasItem, at: Vector2) -> void: on.draw_arc(at, 18.0, 0, TAU, 40, Color.WHITE, 7.0, true)
	jobs.chosen = func(on: CanvasItem, at: Vector2) -> void: on.draw_arc(at, SkyDial.SIZE * 0.5 - 3.0, 0, TAU, 64, Cloth.THREAD, 5.0, true)
	jobs.cog = func(on: CanvasItem, at: Vector2) -> void: disc(on, at, 22.0)
	for way: String in ["down", "up"]:  # At the end of the line at the top (ui/guide_note.gd), which is always on show.
		jobs["opens:" + way] = func(on: CanvasItem, at: Vector2) -> void: _opens(on, at, -1.0 if way == "up" else 1.0)
	jobs.round = func(on: CanvasItem, at: Vector2) -> void: disc(on, at, Tray.CLOSER)
	jobs.build = func(on: CanvasItem, at: Vector2) -> void: _trowel(on, at, pictures.get("build"))
	# The bubble with three dots, in parts, because the paper is another colour at night. See ui/beckon_marks.gd.
	jobs["beckon:rim"] = func(on: CanvasItem, at: Vector2) -> void:
		_beckon(on, at + Vector2(0, 2.0), 3.0, Color(0.02, 0.08, 0.12, 0.16))
		_beckon(on, at, 1.6, Bubble.RIM)
	jobs["beckon:paper"] = func(on: CanvasItem, at: Vector2) -> void: _beckon(on, at, 0.0, Color.WHITE)
	jobs["beckon:dot"] = func(on: CanvasItem, at: Vector2) -> void: on.draw_circle(at, 2.8, Color.WHITE, true, -1.0, true)
	jobs["beckon:cup"] = func(on: CanvasItem, at: Vector2) -> void: _small_cup(on, at)
	jobs.daisy = func(on: CanvasItem, at: Vector2) -> void: Cloth.daisy(on, at)  # On whatever is new.
	var names := jobs.keys() + SkyDial.LIGHTS
	var size := Vector2(ACROSS, ceili(names.size() / float(ACROSS))) * CELL
	var first := _view(parent, size)
	var table := Control.new()
	first.add_child(table)
	for i in names.size():
		_place[names[i]] = Rect2(Vector2(i % ACROSS, i / ACROSS) * CELL * SHARP, Vector2.ONE * CELL * SHARP)
		var middle := (Vector2(i % ACROSS, i / ACROSS) + Vector2(0.5, 0.5)) * CELL
		if not jobs.has(names[i]):
			var dial := SkyDial.new()
			dial.hour = Look.hour_of(names[i])
			dial.position = middle - Vector2.ONE * SkyDial.SIZE * 0.5
			first.add_child(dial)
	table.draw.connect(func() -> void:
		for i in names.size():
			if jobs.has(names[i]):
				jobs[names[i]].call(table, (Vector2(i % ACROSS, i / ACROSS) + Vector2(0.5, 0.5)) * CELL))
	# Soft edges come out mixed with the black of an empty picture. The second pass takes that out again.
	var second := _view(parent, size)
	var clean := TextureRect.new()
	clean.texture = first.get_texture()
	clean.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clean.size = size
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; render_mode blend_disabled; void fragment() { vec4 c = texture(TEXTURE, UV); COLOR = vec4(c.rgb / max(c.a, 0.004), c.a); }"
	clean.material = ShaderMaterial.new()
	clean.material.shader = shader
	second.add_child(clean)
	for i in 2:
		await parent.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = second.get_texture().get_image()
	if picture:
		picture.generate_mipmaps()
		sheet = ImageTexture.create_from_image(picture)
	first.queue_free()
	second.queue_free()


static func _view(parent: Node, size: Vector2) -> SubViewport:
	var view := SubViewport.new()
	view.size = size * SHARP
	view.size_2d_override = size
	view.size_2d_override_stretch = true
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(view)
	return view


## One of the painted things, `scale` times as large as it was painted.
static func put(on: CanvasItem, what: String, at: Vector2, scale := 1.0, color := Color.WHITE) -> void:
	if sheet and _place.has(what):
		on.draw_texture_rect_region(sheet, Rect2(at - Vector2.ONE * CELL * 0.5 * scale, Vector2.ONE * CELL * scale), _place[what], color)


## A round spot with a soft edge. Many of these cost one drawing together, where draw_circle takes one or two for each.
static func dot(on: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	if sheet:
		put(on, "dot", at, r / 20.0, color)
	else:
		on.draw_circle(at, r, color, true, -1.0, true)


## A glazed button with what stands for a kind of idea on it. "mind" is for all of them together.
static func button(on: CanvasItem, what: String, at: Vector2, r: float, faint := 1.0) -> void:
	put(on, "button:" + what, at, r / 20.0, Color(1, 1, 1, faint))


## The button that puts a tray away, or says that something is done.
static func closer(on: CanvasItem, at: Vector2, what: String, down := false) -> void:
	put(on, "round", at, 0.93 if down else 1.0)
	mark(on, what, at, 9.0, Cloth.CREAM, GLAZE)


## A sign by itself.
static func mark(on: CanvasItem, what: String, at: Vector2, r: float, ink: Color, behind: Color) -> void:
	if sheet and _place.has("mark:" + what):
		put(on, "mark:" + what, at, r / 20.0, ink)
	else:
		_mark(on, what, at, r, ink, behind)


## Bare clay below, a cream rim, and glaze that has run a little and caught the light.
static func disc(on: CanvasItem, at: Vector2, r: float) -> void:
	on.draw_circle(at + Vector2(0, r * 0.12), r + 0.5, Color(0.02, 0.06, 0.10, 0.30), true, -1.0, true)
	on.draw_circle(at + Vector2(0, 1.0), r, FOOT, true, -1.0, true)
	on.draw_circle(at, r - 0.4, Cloth.CREAM, true, -1.0, true)
	on.draw_circle(at, r - 2.2, GLAZE.darkened(0.22), true, -1.0, true)
	on.draw_circle(at - Vector2(0, 0.8), r - 3.2, GLAZE, true, -1.0, true)
	on.draw_arc(at, r - 5.0, PI * 1.08, PI * 1.42, 10, Color(1, 1, 1, 0.5), 1.6, true)


## A plain round button, 20 points from its middle to its edge, whose arrow points the way a list opens.
static func _opens(on: CanvasItem, at: Vector2, way: float) -> void:
	on.draw_circle(at, 20.0, Cloth.CREAM, true, -1.0, true)
	on.draw_circle(at, 17.0, GLAZE, true, -1.0, true)
	on.draw_polyline(PackedVector2Array([at + Vector2(-7.3, -3.3 * way), at + Vector2(0, 4.3 * way), at + Vector2(7.3, -3.3 * way)]), Cloth.CREAM, 4.0, true)


## The Build button: a larger disc, with a trowel on it.
static func _trowel(on: CanvasItem, at: Vector2, picture: Texture2D) -> void:
	var r := BuildTray.R
	on.draw_circle(at + Vector2(0, 3), r, Color(0.02, 0.06, 0.10, 0.30), true, -1.0, true)
	on.draw_circle(at + Vector2(0, 1), r - 0.5, FOOT, true, -1.0, true)
	on.draw_circle(at, r - 1.0, Cloth.CREAM, true, -1.0, true)
	on.draw_circle(at, r - 4.0, GLAZE.darkened(0.22), true, -1.0, true)
	on.draw_circle(at - Vector2(0, 1.2), r - 5.5, GLAZE, true, -1.0, true)
	on.draw_arc(at, r - 8.5, PI * 1.08, PI * 1.42, 10, Color(1, 1, 1, 0.5), 2.4, true)
	if picture:
		on.draw_texture_rect(picture, Rect2(at - Vector2.ONE * r * 0.98, Vector2.ONE * r * 1.92), false)


## The shape of a small speech bubble round `at`, with its tail, `grown` points larger all round.
static func _beckon(on: CanvasItem, at: Vector2, grown: float, color: Color) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(13 + int(grown))
	on.draw_style_box(s, Rect2(at - BeckonMarks.SIZE * 0.5, BeckonMarks.SIZE).grow(grown))
	var tip := at - BeckonMarks.MIDDLE
	on.draw_colored_polygon(PackedVector2Array([tip + Vector2(-6 - grown, -12), tip + Vector2(6 + grown, -12), tip + Vector2(0, -2 + grown)]), color)


## A blue teacup on its saucer, to lie in that bubble. Its shape says enough without the colour.
static func _small_cup(on: CanvasItem, at: Vector2) -> void:
	var blue := Color("2b6f9e")
	on.draw_arc(at + Vector2(8.0, -2.6), 3.3, -PI * 0.55, PI * 0.6, 12, blue, 2.0, true)
	var bowl := PackedVector2Array([at + Vector2(-8.5, -7.5), at + Vector2(8.5, -7.5)])
	for i in 9:
		var t := i / 8.0 * PI
		bowl.append(at + Vector2(cos(t) * 8.0 if i in [0, 8] else cos(t) * 7.2, -5.0 + sin(t) * 9.5))
	on.draw_colored_polygon(bowl, blue)
	on.draw_line(at + Vector2(-8.5, -7.3), at + Vector2(8.5, -7.3), Bubble.RIM, 1.6, true)
	on.draw_line(at + Vector2(-10.0, 7.6), at + Vector2(10.0, 7.6), blue, 2.4, true)


## `behind` is the colour it is drawn on, for the holes in it.
static func _mark(on: CanvasItem, what: String, at: Vector2, r: float, ink: Color, behind: Color) -> void:
	var w := maxf(1.6, r * 0.24)
	var p := func(x: float, y: float) -> Vector2: return at + Vector2(x, y) * r
	var dot := func(x: float, y: float, size: float, color := ink) -> void: on.draw_circle(p.call(x, y), size * r, color, true, -1.0, true)
	var line := func(points: Array, wide := w) -> void:
		var out := PackedVector2Array(points.map(func(v: Vector2) -> Vector2: return at + v * r))
		on.draw_polyline(out, ink, wide, true)
		for end: Vector2 in [out[0], out[-1]]:
			on.draw_circle(end, wide * 0.5, ink, true, -1.0, true)
	var shape := func(points: Array, color := ink) -> void:
		var out := PackedVector2Array(points.map(func(v: Vector2) -> Vector2: return at + v * r))
		on.draw_colored_polygon(out, color)
		out.append(out[0])
		on.draw_polyline(out, color, 1.0, true)
	match what:
		"sound":
			shape.call([Vector2(-0.95, -0.30), Vector2(-0.55, -0.30), Vector2(-0.05, -0.78), Vector2(-0.05, 0.78), Vector2(-0.55, 0.30), Vector2(-0.95, 0.30)])
			for size: float in [0.42, 0.80]:
				on.draw_arc(p.call(0.05, 0), r * size, -PI * 0.28, PI * 0.28, 12, ink, w * 0.9, true)
		"music":
			line.call([Vector2(-0.32, 0.60), Vector2(-0.32, -0.66), Vector2(0.70, -0.88), Vector2(0.70, 0.38)], w * 0.95)
			line.call([Vector2(-0.32, -0.46), Vector2(0.70, -0.68)], w)
			dot.call(-0.56, 0.64, 0.30)
			dot.call(0.46, 0.42, 0.30)
		"touch":  # A phone that shakes a little.
			line.call([Vector2(-0.36, -0.80), Vector2(0.36, -0.80), Vector2(0.36, 0.80), Vector2(-0.36, 0.80), Vector2(-0.36, -0.80)], w * 0.9)
			for side: float in [-1.0, 1.0]:
				line.call([Vector2(0.80 * side, -0.42), Vector2(0.80 * side, 0.42)], w * 0.85)
		"labels":
			shape.call([Vector2(-0.95, 0), Vector2(-0.45, -0.58), Vector2(0.95, -0.58), Vector2(0.95, 0.58), Vector2(-0.45, 0.58)])
			dot.call(-0.42, 0, 0.17, behind)
		"ideas":  # A light bulb. Not a star: on a beach that means something to take.
			dot.call(0, -0.26, 0.64)
			shape.call([Vector2(-0.36, 0.14), Vector2(0.36, 0.14), Vector2(0.28, 0.52), Vector2(-0.28, 0.52)])
			line.call([Vector2(-0.22, 0.84), Vector2(0.22, 0.84)], w * 0.9)
		"text":
			line.call([Vector2(-0.98, 0.70), Vector2(-0.42, -0.74), Vector2(0.14, 0.70)], w * 0.9)
			line.call([Vector2(-0.74, 0.24), Vector2(-0.10, 0.24)], w * 0.8)
			on.draw_arc(p.call(0.60, 0.36), r * 0.32, 0, TAU, 18, ink, w * 0.8, true)
			line.call([Vector2(0.94, 0.02), Vector2(0.94, 0.70)], w * 0.8)
		"still":
			for y: float in [-0.52, 0.0, 0.52]:
				var wave := []
				for i in 13:
					wave.append(Vector2(-0.92 + i * 0.153, y + 0.17 * sin(i * TAU / 6.0)))
				line.call(wave, w * 0.85)
		"hand":  # A thumb on a phone's edge.
			line.call([Vector2(-0.52, -0.92), Vector2(0.52, -0.92), Vector2(0.52, 0.92), Vector2(-0.52, 0.92), Vector2(-0.52, -0.92)], w * 0.8)
			dot.call(0.16, 0.50, 0.24)
		"down":
			line.call([Vector2(-0.6, -0.28), Vector2(0, 0.32), Vector2(0.6, -0.28)])
		"right":
			line.call([Vector2(-0.28, -0.6), Vector2(0.32, 0), Vector2(-0.28, 0.6)])
		"tick":
			line.call([Vector2(-0.72, 0.02), Vector2(-0.22, 0.56), Vector2(0.74, -0.56)], w * 1.3)
		"more":
			for x: float in [-0.66, 0.0, 0.66]:
				dot.call(x, 0, 0.21)
		"volume":  # Three grooves, each with its bead somewhere else.
			for row: Array in [[-0.62, 0.35], [0.0, -0.40], [0.62, 0.10]]:
				line.call([Vector2(-0.90, row[0]), Vector2(0.90, row[0])], w * 0.8)
				dot.call(row[1], row[0], 0.27)
		"nature":  # A leaf.
			var edge := func(side: float) -> Array: return range(9).map(func(i: int) -> Vector2: return Vector2(-0.62, 0.62).lerp(Vector2(0.80, -0.80), i / 8.0) + Vector2(1, 1) * 0.40 * side * sin(i * PI / 8.0))
			var back: Array = edge.call(-1.0)
			back.reverse()
			shape.call(edge.call(1.0) + back.slice(1, -1))
			line.call([Vector2(-0.92, 0.92), Vector2(0.30, -0.30)], w * 0.8)
			var rib := func(points: Array) -> void: on.draw_polyline(PackedVector2Array(points.map(func(v: Vector2) -> Vector2: return at + v * r)), behind, w * 0.5, true)
			rib.call([Vector2(-0.56, 0.56), Vector2(0.44, -0.44)])
		"touch_sound":  # Something small has just been touched.
			dot.call(0, 0.40, 0.34)
			for a: float in [-2.45, -1.57, -0.69]:
				line.call([Vector2(0, 0.40) + Vector2.from_angle(a) * 0.62, Vector2(0, 0.40) + Vector2.from_angle(a) * 1.10], w)
		"cloud":
			dot.call(-0.50, 0.20, 0.42)
			dot.call(0.02, -0.16, 0.56)
			dot.call(0.56, 0.22, 0.38)
			shape.call([Vector2(-0.50, 0.10), Vector2(0.56, 0.10), Vector2(0.56, 0.60), Vector2(-0.50, 0.62)])
		"friends":  # Two people, one a little behind.
			for who: Array in [[0.44, -0.30, 0.80], [-0.30, -0.06, 1.0]]:
				var big: float = who[2]
				dot.call(who[0], who[1] - 0.30 * big, 0.32 * big)
				shape.call([Vector2(who[0] - 0.52 * big, 0.78), Vector2(who[0] - 0.40 * big, who[1] + 0.20 * big), Vector2(who[0] + 0.40 * big, who[1] + 0.20 * big), Vector2(who[0] + 0.52 * big, 0.78)])
		"ask":  # A question mark.
			on.draw_arc(p.call(0, -0.40), r * 0.44, -PI * 1.02, PI * 0.42, 18, ink, w, true)
			line.call([Vector2(0.10, 0.02), Vector2(0, 0.36)])
			dot.call(0, 0.84, 0.17)
		"radio":  # A small one with a round mesh, a light and its aerial out.
			line.call([Vector2(0.52, -0.40), Vector2(0.82, -1.02)], w * 0.7)
			shape.call([Vector2(-1.0, -0.40), Vector2(1.0, -0.40), Vector2(1.0, 0.82), Vector2(-1.0, 0.82)])
			dot.call(-0.36, 0.21, 0.40, behind)
			dot.call(-0.36, 0.21, 0.14)
			dot.call(0.54, -0.02, 0.17, behind)
			on.draw_line(p.call(0.28, 0.48), p.call(0.80, 0.48), behind, w * 0.6, true)
		"home":  # A small house, with its door.
			shape.call([Vector2(-1.0, 0.02), Vector2(0, -0.90), Vector2(1.0, 0.02)])
			shape.call([Vector2(-0.68, -0.10), Vector2(0.68, -0.10), Vector2(0.68, 0.82), Vector2(-0.68, 0.82)])
			shape.call([Vector2(-0.20, 0.26), Vector2(0.20, 0.26), Vector2(0.20, 0.82), Vector2(-0.20, 0.82)], behind)
		"out":  # A doorway, and the way through it.
			shape.call([Vector2(-0.92, -0.90), Vector2(0.24, -0.90), Vector2(0.24, 0.86), Vector2(-0.92, 0.86)])
			shape.call([Vector2(-0.62, -0.60), Vector2(-0.06, -0.60), Vector2(-0.06, 0.86), Vector2(-0.62, 0.86)], behind)
			on.draw_line(p.call(-0.34, 0.14), p.call(0.98, 0.14), behind, w * 2.6, true)
			line.call([Vector2(-0.34, 0.14), Vector2(0.92, 0.14)])
			line.call([Vector2(0.52, -0.26), Vector2(0.94, 0.14), Vector2(0.52, 0.54)])
		"map":  # A sheet folded in three, with a way across it.
			shape.call([Vector2(-1.0, -0.62), Vector2(-0.36, -0.82), Vector2(-0.36, 0.60), Vector2(-1.0, 0.80)])
			shape.call([Vector2(-0.28, -0.82), Vector2(0.30, -0.62), Vector2(0.30, 0.80), Vector2(-0.28, 0.60)])
			shape.call([Vector2(0.38, -0.62), Vector2(1.0, -0.82), Vector2(1.0, 0.60), Vector2(0.38, 0.80)])
			for at_: Vector2 in [Vector2(-0.68, 0.36), Vector2(0.0, 0.10), Vector2(0.68, -0.30)]:
				dot.call(at_.x, at_.y, 0.15, behind)
		"find":  # A looking glass.
			on.draw_arc(p.call(-0.20, -0.20), r * 0.58, 0, TAU, 28, ink, w * 1.1, true)
			line.call([Vector2(0.26, 0.26), Vector2(0.86, 0.86)], w * 1.4)
		"tell":  # A speech bubble with its tail.
			shape.call([Vector2(-0.90, -0.68), Vector2(0.90, -0.68), Vector2(0.90, 0.42), Vector2(-0.12, 0.42), Vector2(-0.56, 0.88), Vector2(-0.56, 0.42), Vector2(-0.90, 0.42)])
		"gift":  # A parcel with its ribbon.
			shape.call([Vector2(-0.86, -0.36), Vector2(0.86, -0.36), Vector2(0.86, 0.80), Vector2(-0.86, 0.80)])
			on.draw_line(p.call(0, -0.36), p.call(0, 0.80), behind, w * 0.7, true)
			on.draw_line(p.call(-0.86, 0.10), p.call(0.86, 0.10), behind, w * 0.7, true)
			for side: float in [-1.0, 1.0]:
				line.call([Vector2(0, -0.40), Vector2(0.52 * side, -0.88), Vector2(0.16 * side, -0.92), Vector2(0, -0.40)], w * 0.7)
		"left":
			line.call([Vector2(0.28, -0.6), Vector2(-0.32, 0), Vector2(0.28, 0.6)])
