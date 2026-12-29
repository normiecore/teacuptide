class_name SandRelief
extends RefCounted
## The shape of the wet sand as a picture of heights, in centimetres above or below smooth sand. Lines are pressed into it
## here, on the processor, a few hundred points at a time, and only what a line touched is worked out and sent on.
##
## A line is a list of whole numbers: 0, then x, y and width of its first point, then for each further one how far x and
## y have moved on, and the width. x and y are in half points of the picture, width in quarters.

const W := 288
const H := 346
const REACH := 2.0  ## How far the pushed-up rim goes, in widths of the groove.
const STEPS := 200  ## In the tables of its shape.
const FAR := 9.0

var picture: ImageTexture
var empty := true
var _image: Image
var _now := PackedFloat32Array()  ## Heights as they are.
var _under := PackedFloat32Array()  ## As they were before the line being drawn.
var _near := PackedFloat32Array()  ## Each point's distance from that line, squared and in its widths.
var _changed := Rect2i()
var _deep := PackedFloat32Array()  ## Tables by that same distance: how deep, how high, and which of the two counts.
var _rim := PackedFloat32Array()
var _in := PackedFloat32Array()
var _grain := RandomNumberGenerator.new()
var _who := "me"  ## Whose line is being pressed in. Several people can each be in the middle of one.
var _others := {}  ## The same for everybody else: who to [_under, _near].


func _init() -> void:
	_image = Image.create_empty(W, H, false, Image.FORMAT_RH)
	picture = ImageTexture.create_from_image(_image)
	for i in STEPS + 2:
		var d := sqrt(float(i) / STEPS) * REACH
		_deep.append(-2.5 * (1.0 - pow(minf(d / 1.05, 1.0), 2.6)))
		_rim.append(0.95 * pow(maxf(0.0, 1.0 - absf(d - 1.24) / (0.42 if d < 1.24 else 0.76)), 1.4))
		_in.append(smoothstep(1.10, 0.82, d))
	clear()


func clear() -> void:
	_now.resize(W * H)
	_now.fill(0.0)
	_under = _now.duplicate()
	_near.resize(W * H)
	_near.fill(FAR)
	_image.fill(Color(0, 0, 0))
	picture.update(_image)
	_changed = Rect2i()
	empty = true
	_others.clear()
	_who = "me"


## Goes on with this person's line.
func turn_to(who: String) -> void:
	if who == _who:
		return
	_others[_who] = [_under, _near]
	_who = who
	if _others.has(who):
		_under = _others[who][0]
		_near = _others[who][1]
		_others.erase(who)
		return
	_under = _now.duplicate()
	_near = PackedFloat32Array()
	_near.resize(W * H)
	_near.fill(FAR)


## Their line is done.
func done(who: String) -> void:
	_others.erase(who)


func height(at: Vector2) -> float:
	var x := int(at.x)
	var y := int(at.y)
	return _now[y * W + x] if x >= 0 and y >= 0 and x < W and y < H else 0.0


## A new line begins. It pushes aside what is there, but never piles sand up in its own groove.
func begin() -> void:
	_under = _now.duplicate()
	_near.fill(FAR)
	empty = false


## Presses in one straight piece. `z` is half the width of the groove, in points of the picture.
func press(a: Vector3, b: Vector3) -> void:
	var wide := maxf(a.z, b.z) * REACH
	var top := clampi(floori(minf(a.y, b.y) - wide), 0, H - 1)
	var end := clampi(ceili(maxf(a.y, b.y) + wide), 0, H - 1)
	var left := clampi(floori(minf(a.x, b.x) - wide), 0, W - 1)
	var right := clampi(ceili(maxf(a.x, b.x) + wide), 0, W - 1)
	if end < top or right < left:
		return
	var dx := b.x - a.x
	var dy := b.y - a.y
	var dz := b.z - a.z
	var long := dx * dx + dy * dy
	var per := 1.0 / long if long > 0.0001 else 0.0
	var scale := STEPS / (REACH * REACH)
	var ax := a.x
	var az := a.z
	for y in range(top, end + 1):
		var py := y + 0.5 - a.y
		var from := left
		var to := right
		if absf(dy) > 6.0:  # Only the stretch of this row the piece comes near.
			var t0 := clampf((py - wide) / dy, 0.0, 1.0)
			var t1 := clampf((py + wide) / dy, 0.0, 1.0)
			from = maxi(left, floori(ax + minf(dx * t0, dx * t1) - wide))
			to = mini(right, ceili(ax + maxf(dx * t0, dx * t1) + wide))
		var k := y * W + from
		var along := py * dy
		for x in range(from, to + 1):
			var px := x + 0.5 - ax
			var t := (px * dx + along) * per
			t = 0.0 if t < 0.0 else (1.0 if t > 1.0 else t)
			var ex := px - dx * t
			var ey := py - dy * t
			var r := az + dz * t
			var q := (ex * ex + ey * ey) / (r * r)
			if q < _near[k]:
				_near[k] = q
				var i := int(q * scale)
				if i < STEPS:
					var was := _under[k]
					var rim := _rim[i]
					var in_ := _in[i]
					var low := _deep[i] * (0.45 + 0.11 * r)
					_now[k] = (was * (1.0 - 0.45 * rim) + rim) * (1.0 - in_) + (was if was < low else low) * in_
			k += 1
	_touch(Rect2i(left, top, right - left + 1, end - top + 1))


## Crumbs that roll off the rim beside a piece of line, the same every time it is drawn.
func crumbs(a: Vector3, b: Vector3, many := 0.5) -> void:
	_grain.seed = int(a.x * 7.0) * 73856093 ^ int(a.y * 7.0) * 19349663 ^ int(b.x * 3.0)
	if _grain.randf() > many:
		return
	var way := Vector2(b.x - a.x, b.y - a.y)
	if way.length() < 0.01:
		way = Vector2.from_angle(_grain.randf() * TAU)
	var side := way.normalized().orthogonal() * (1.0 if _grain.randf() < 0.5 else -1.0)
	for i in _grain.randi_range(1, 3):
		var at := Vector2(a.x, a.y).lerp(Vector2(b.x, b.y), _grain.randf()) + side * a.z * _grain.randf_range(1.45, 2.9)
		bump(at, _grain.randf_range(1.2, 2.5), _grain.randf_range(0.8, 1.6))


## A round lump, or a dent with `high` below 0.
func bump(at: Vector2, r: float, high: float, flat := false) -> void:
	var box := Rect2i(floori(at.x - r), floori(at.y - r), ceili(r * 2.0) + 2, ceili(r * 2.0) + 2).intersection(Rect2i(0, 0, W, H))
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var d := Vector2(x + 0.5 - at.x, y + 0.5 - at.y).length_squared() / (r * r)
			if d < 1.0:
				var k := y * W + x
				var by := high * (1.0 - d * d if flat else 1.0 - d)
				_under[k] += by
				if _near[k] > 1.2:
					_now[k] += by
	_touch(box)


## Presses the underside of a thing into the sand: any number of dents given as [x, y, reach, how deep] round its middle.
func print_of(dents: Array, at: Vector2, turn: float) -> void:
	begin()
	var deepest := {}
	var box := Rect2i(Vector2i(at), Vector2i.ONE)
	for d: Array in dents:
		var p := at + Vector2(d[0], d[1]).rotated(turn)
		var r: float = d[2] * 1.5
		var here := Rect2i(floori(p.x - r), floori(p.y - r), ceili(r * 2.0) + 1, ceili(r * 2.0) + 1).intersection(Rect2i(0, 0, W, H))
		box = box.merge(here) if here.has_area() else box
		for y in range(here.position.y, here.end.y):
			for x in range(here.position.x, here.end.x):
				var q: float = Vector2(x + 0.5 - p.x, y + 0.5 - p.y).length() / float(d[2])
				var k := y * W + x
				var was: Array = deepest.get(k, [0.0, 0.0])
				if q < 1.0:
					was[0] = maxf(was[0], d[3] * (1.0 - pow(q, 4.0)))
				elif q < 1.5:
					was[1] = maxf(was[1], 0.45 * sin((q - 1.0) * TAU))
				deepest[k] = was
	for k: int in deepest:
		var h: Array = deepest[k]
		_now[k] = minf(_now[k], -h[0]) if h[0] > 0.02 else _now[k] + h[1]
	_touch(box)


func _touch(box: Rect2i) -> void:
	for who: String in _others:  # What one presses lies under the line another is still drawing.
		var under: PackedFloat32Array = _others[who][0]
		var near: PackedFloat32Array = _others[who][1]
		_others[who][0] = null
		for y in range(box.position.y, box.end.y):
			for k in range(y * W + box.position.x, y * W + box.end.x):
				if near[k] >= FAR:
					under[k] = _now[k]
		_others[who][0] = under
	_changed = box if not _changed.has_area() else _changed.merge(box)


## Sends what has changed on to be drawn. Once a frame is enough.
func send() -> void:
	var box := _changed.intersection(Rect2i(0, 0, W, H))
	_changed = Rect2i()
	if not box.has_area():
		return
	var part := PackedFloat32Array()
	for y in range(box.position.y, box.end.y):
		part.append_array(_now.slice(y * W + box.position.x, y * W + box.end.x))
	var piece := Image.create_from_data(box.size.x, box.size.y, false, Image.FORMAT_RF, part.to_byte_array())
	piece.convert(Image.FORMAT_RH)
	_image.blit_rect(piece, Rect2i(Vector2i.ZERO, box.size), box.position)
	picture.update(_image)


# --- Lines as lists of whole numbers -------------------------------------------------------------------------------------


static func points_of(line: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var x := 0
	var y := 0
	for i in range(1, line.size() - 2, 3):
		x += int(line[i])
		y += int(line[i + 1])
		out.append(Vector3(x * 0.5, y * 0.5, int(line[i + 2]) * 0.25))
	return out


static func line_of(points: PackedVector3Array) -> Array:
	var out := [0]
	var was := Vector2i.ZERO
	for p in points:
		var at := Vector2i(roundi(p.x * 2.0), roundi(p.y * 2.0))
		out.append_array([at.x - was.x, at.y - was.y, roundi(p.z * 4.0)])
		was = at
	return out


## The same line with fewer points, nowhere more than `off` from where it was.
static func thinned(p: PackedVector3Array, off: float) -> PackedVector3Array:
	if p.size() < 3:
		return p
	var keep := {0: true, p.size() - 1: true}
	var todo := [[0, p.size() - 1]]
	while not todo.is_empty():
		var part: Array = todo.pop_back()
		var a := p[part[0]]
		var b := p[part[1]]
		var way := Vector2(b.x - a.x, b.y - a.y)
		var worst := off
		var at := -1
		for i in range(part[0] + 1, part[1]):
			var to := Vector2(p[i].x - a.x, p[i].y - a.y)
			var t := clampf(to.dot(way) / maxf(way.length_squared(), 0.001), 0.0, 1.0)
			var d := (to - way * t).length() + 0.5 * absf(p[i].z - lerpf(a.z, b.z, t))
			if d > worst:
				worst = d
				at = i
		if at >= 0:
			keep[at] = true
			todo.append([part[0], at])
			todo.append([at, part[1]])
	var out := PackedVector3Array()
	for i in p.size():
		if keep.has(i):
			out.append(p[i])
	return out


## Presses in the piece of a line from its point `i` to the next, bent so that there are no corners.
func curve(p: PackedVector3Array, i: int) -> void:
	var a := p[i]
	var b := p[i + 1]
	var long := maxf(a.distance_to(b), 0.01)
	var out := b - a
	var into := b - a
	if i > 0:
		var l0 := maxf(p[i - 1].distance_to(a), 0.01)
		out = ((a - p[i - 1]) / l0 * long + (b - a) / long * l0) / (l0 + long) * long
	if i + 2 < p.size():
		var l1 := maxf(p[i + 2].distance_to(b), 0.01)
		into = ((b - a) / long * l1 + (p[i + 2] - b) / l1 * long) / (l1 + long) * long
	var bent := Vector2(out.x - into.x, out.y - into.y).length()
	var n := clampi(ceili(sqrt(bent) * 0.75), 1, 12)
	var from := a
	for k in range(1, n + 1):
		var t := float(k) / n
		var t2 := t * t
		var t3 := t2 * t
		var to := a * (2.0 * t3 - 3.0 * t2 + 1.0) + out * (t3 - 2.0 * t2 + t) + b * (3.0 * t2 - 2.0 * t3) + into * (t3 - t2)
		to.z = clampf(to.z, 1.0, 12.0)
		press(from, to)
		from = to
	crumbs(a, b, minf(0.75, long * 0.06))
