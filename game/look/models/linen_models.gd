class_name LinenModels
extends RefCounted
## Quilts, a picnic's cloth and a towel as they hang on a line, folded over it with a peg at each end.
## The things they come from are drawn without them by _bed_bare() and the others beside each thing.

const WOOD := Color("e2cfa4")


static func hung(m: MeshKit, id: String) -> void:
	match id:
		"quilt": _over(m, 0.46, 0.72, 0.60, _diamonds.bind(HomeKit.CORAL))
		"thin_quilt": _over(m, 0.44, 0.66, 0.54, _diamonds.bind(HomeKit.SEA))
		"picnic_cloth": _over(m, 0.46, 0.60, 0.50, _checks)
		"bath_towel": _over(m, 0.34, 0.54, 0.42, _towel)


## A cloth over the line, `front` down on this side and `behind` on the other. `color` takes how far across it is and how
## far down in metres, below nothing behind.
static func _over(m: MeshKit, wide: float, front: float, behind: float, color: Callable) -> void:
	var rows := 14
	m.surf(12, rows, func(u: float, v: float) -> Vector3:
		var along := lerpf(-behind, front, v)
		var out := 0.022 * clampf(along / 0.03, -1.0, 1.0)
		var fold := 0.014 * sin(u * 16.0 + 0.6) * smoothstep(0.05, 0.5, absf(along))
		return Vector3((u - 0.5) * wide * (1.0 - 0.05 * absf(along)), 0.016 - maxf(0.0, absf(along) - 0.02), out + fold), func(u: float, v: float, _p: Vector3) -> Color:
			return color.call(u, lerpf(-behind, front, v)), false, true)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * wide * 0.40, 0.012, 0), Vector3(0.03, 0.09, 0.066), WOOD)


static func _diamonds(u: float, down: float, color: Color) -> Color:
	var a := absf(fposmod(u * 3.0, 1.0) - 0.5)
	var b := absf(fposmod(down * 6.5, 1.0) - 0.5)
	if u < 0.05 or u > 0.95:
		return HomeKit.CREAM
	return HomeKit.CREAM if a + b < 0.26 else (HomeKit.GOLD if a + b > 0.80 else color)


static func _checks(u: float, down: float) -> Color:
	var a := int(floorf(u * 6.0)) % 2 != 0
	var b := int(floorf(down * 13.0 + 100.0)) % 2 != 0
	return HomeKit.CORAL if a and b else (HomeKit.CORAL.lerp(HomeKit.CREAM, 0.50) if a or b else HomeKit.CREAM)


static func _towel(_u: float, down: float) -> Color:
	return HomeKit.CREAM if absf(absf(down) - 0.36) < 0.045 else HomeKit.CORAL


## For tests/collect.gd.
static func make_all() -> void:
	for id: String in Linen.PIECES:
		ClothesModels.hung(id)
	for id: String in Linen.FROM:
		ObjectModels.get_mesh(id + "~bare")
