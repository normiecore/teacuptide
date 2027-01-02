class_name TableLook
extends Node3D
## What one game for a table looks like, and what a touch on it does. The table (table_play.gd) has the rules, the turns and
## the others. This draws `s` as it is now and asks for a move with table.move(). It stands in the middle of the table with +z
## towards whoever looks at it, so everybody has their own things before them.
##
## A new one has: shown(), spots(), touch(), next(), and what it needs of the rest.

const FAST := 4.0  ## How much quicker everything goes once somebody has touched the table to hurry it.

var table: TablePlay
var s: Dictionary
var me := -1  ## The place I have, or -1 for whoever looks on.
var mine := Node3D.new()  ## What only I see: my hand, and whatever I can choose from. It goes out of sight while I write.
var words: Dictionary

var _moving := []  ## [{node, from, to, t, dur, up, wait, then}]
var _fast := false


func _init() -> void:
	add_child(mine)


## Something has changed. `was` is the game before, or {} when this one has just been put on the table.
func shown(_was: Dictionary) -> void:
	pass


## What can be touched now: [[key, where]], in the space of this.
func spots() -> Array:
	return []


func touch(_key: Variant) -> void:
	pass


## The button that goes with what is chosen, {say, do}, or what to do next, {say}.
func next() -> Dictionary:
	return {}


## A line about what has just been done, or "".
func tells() -> String:
	return ""


## And about how it ended.
func ending() -> String:
	return words.over


## My turn is over, or I have begun to write: nothing is chosen any more.
func let_go() -> void:
	pass


# --- Who sits where ---------------------------------------------------------------------------------------------------


## Turns something that lies before me so that it lies before whoever has that place.
func side(place: int) -> Basis:
	return Basis(Vector3.UP, table.yaw_of(place) - table.yaw_of(me))


## Where the i-th of n things I hold is: over the near edge of the table, leaning towards me, in rows.
func in_hand(i: int, n: int, across: int, step: Vector2, size: float, up := 0.0) -> Transform3D:
	var rows := ceili(float(n) / across)
	var row := i / across
	var in_row := mini(across, n - row * across)
	var flat := Vector3((i % across - (in_row - 1) * 0.5) * step.x, 0, (row - (rows - 1)) * step.y)
	var lean := Basis(Vector3.RIGHT, 0.42)
	return Transform3D(lean.scaled(Vector3.ONE * size), Vector3(0, 0.16, 0.37) + lean * (flat + Vector3(0, up, 0)))


# --- Things that move ---------------------------------------------------------------------------------------------------


func put(mesh: Mesh, to: Node3D = null, at := Transform3D.IDENTITY, shadow := true) -> MeshInstance3D:
	var node: MeshInstance3D = table.game.look.put_mesh(mesh, to if to else self, Vector3.ZERO, shadow)
	node.transform = at
	return node


## Takes it there through the air. `up` is how high it is lifted on the way.
func glide(node: Node3D, to: Transform3D, dur := 0.5, up := 0.06, wait := 0.0, then := Callable()) -> void:
	_moving = _moving.filter(func(g: Dictionary) -> bool: return g.node != node)
	_moving.append({"node": node, "from": node.transform, "to": to, "t": -wait, "dur": dur, "up": up, "then": then})


func is_busy() -> bool:
	return not _moving.is_empty()


func hurry() -> void:
	_fast = true


func step(dt: float) -> void:
	if _moving.is_empty():
		_fast = false
		return
	dt *= FAST if _fast else 1.0
	for g: Dictionary in _moving.duplicate():
		if not is_instance_valid(g.node) or g.node.is_queued_for_deletion():
			_moving.erase(g)
			continue
		g.t += dt
		if g.t < 0.0:
			continue
		var k := clampf(g.t / g.dur, 0.0, 1.0)
		var e := smoothstep(0.0, 1.0, k)
		var at: Transform3D = (g.from as Transform3D).interpolate_with(g.to, e)
		at.origin += Vector3(0, sin(k * PI) * g.up, 0)
		g.node.transform = at
		if k >= 1.0:
			g.node.transform = g.to
			_moving.erase(g)
			if (g.then as Callable).is_valid():
				g.then.call()


# --- Pictures ---------------------------------------------------------------------------------------------------------------


static var _pictures := {}  ## Sticker to its picture, as large as the animal in it.


## A picture of an animal as it lies on the face of a card, which is its underside. It is painted when it is first wanted, and
## comes as soon as it is there.
func picture(id: String, to: Node3D, size := Vector2(0.070, 0.092), way := "") -> void:
	var quad := QuadMesh.new()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.alpha_scissor_threshold = 0.4
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var node: MeshInstance3D = table.room.bare_mesh(quad, paint, to)
	node.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -0.0012, 0))
	node.visible = false
	_hang("animal:%s %s%s" % [id, Wildlife.kind_id(id, 0), way], node, size)


func _hang(key: String, node: MeshInstance3D, size: Vector2) -> void:
	var all: Stickers = table.game.postcards.stickers
	for i in 900:
		if not _pictures.has(key):
			var painted := all.large(key)
			if painted:
				var image := painted.get_image()
				var used := image.get_used_rect()
				if used.has_area():
					image = image.get_region(used)
				image.generate_mipmaps()  # It lies there a good deal smaller.
				_pictures[key] = ImageTexture.create_from_image(image)
		if _pictures.has(key):
			var seen: Texture2D = _pictures[key]
			var fits := minf(size.x / seen.get_width(), size.y / seen.get_height())
			(node.mesh as QuadMesh).size = seen.get_size() * fits
			(node.material_override as StandardMaterial3D).albedo_texture = seen
			node.visible = true
			return
		await get_tree().process_frame
		if not is_instance_valid(node) or not is_inside_tree():
			return
