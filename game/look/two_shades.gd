class_name TwoShades
extends RefCounted
## One dye for the whole of a thing. Where a large part of it is brick or wood, that part takes a second shade that goes with
## the first, so that a coloured rim doesn't lie on a red wall. Rope, cloth, stone, water and leaves stay as they are.

const BRICK := ["tiled_pool", "brick_arch", "kiln", "channel_clay"]
const WOOD := ["workbench", "round_table", "dining_table", "long_dining_table", "dining_chair", "saw_bench", "pergola", "hanging_chair", "swing_bench",
	"tea_tray", "narrow_cabinet", "cabinet", "pantry", "kitchen_counter", "folding_screen", "music_box", "rocking_chair", "drying_rack", "easel"]
const STAIN := 0.66  ## How much of the shade wood takes. The rest is the wood.


## The shade that goes with a colour: the same one deeper, or for one that is deep already a paler one.
static func beside(to: Color) -> Color:
	if to.get_luminance() < 0.22:
		return to.lerp(Color("f0e4cc"), 0.42)
	return Color.from_hsv(to.h, minf(to.s * 1.08 + 0.04, 0.9) if to.s > 0.08 else to.s, to.v * 0.62)


static func has(id: String) -> bool:
	return id in BRICK or id in WOOD


static func repaint(mesh: Mesh, id: String, from: Color, to: Color) -> ArrayMesh:
	var bright := maxf(from.r, maxf(from.g, from.b))
	var hue := Vector3(from.r, from.g, from.b) / bright
	var second := beside(to)
	var brick := id in BRICK
	return Better.repainted(mesh, func(colors: PackedColorArray) -> void:
		for i in colors.size():
			var c := colors[i]
			var top := maxf(c.r, maxf(c.g, c.b))
			if top <= 0.0:
				continue
			var like := 1.0 - smoothstep(0.10, 0.17, (Vector3(c.r, c.g, c.b) / top).distance_to(hue))
			var new := c
			if like < 1.0 and (_is_brick(c) if brick else _is_wood(c)):
				new = second * minf(top / (0.79 if brick else 0.66), 1.35)
				if not brick:
					new = c.lerp(new, STAIN)
			if like > 0.0:
				new = new.lerp(to * minf(top / bright, 1.25), like)
			colors[i] = Color(new, c.a))


static func _is_brick(c: Color) -> bool:
	return (c.h < 0.075 or c.h > 0.98) and c.s > 0.38 and c.v > 0.30


static func _is_wood(c: Color) -> bool:
	return c.h > 0.03 and c.h < 0.135 and c.s > 0.27 and c.s < 0.80 and c.v > 0.22 and not (c.v > 0.90 and c.s > 0.55)
