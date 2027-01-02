class_name CartSide
extends RefCounted
## What lies and stands along the loop of the crab carts (world/cart_loop.gd): sand with two ruts in it, grass, posts with
## flags, and the stall at the far end. Nobody gets near it but by cart, so it is made when they climb up and goes again after.

const PART := 16.0  ## Metres in one mesh.
const FLAGS := 10.5  ## Metres from one post to the next.


static func pieces(look: Look, root: Node3D) -> Array[Callable]:
	var out: Array[Callable] = []
	var n := ceili(CartLoop.long() / PART)
	var each := CartLoop.long() / n
	for i in n:  # From where the cart waits.
		var from := CartLoop.START - 8.0 + i * each
		out.append(_part.bind(look, root, from, from + each, i))
	return out


static func _part(look: Look, root: Node3D, from: float, to: float, which: int) -> void:
	var m := MeshKit.new(12 + which)
	_ground(m, from, to)
	_beside(m, from, to)
	look.put(m, root, Vector3.ZERO, false).name = "cart_road"


static func _ground(m: MeshKit, from: float, to: float) -> void:
	m.stuff = "sand"
	var wide := CartLoop.HALF
	m.surf(14, ceili((to - from) / CartLoop.GAP), func(u: float, v: float) -> Vector3:
		var s := lerpf(from, to, v)
		var x := (u * 2.0 - 1.0) * (wide + 0.6)
		var at := CartLoop.at(s, x)
		if absf(x) > wide:
			at.y = minf(at.y, CartLoop.ground(at) - 0.12)
		return at, func(u: float, _v: float, p: Vector3) -> Color:
			var x := absf((u * 2.0 - 1.0) * (wide + 0.6))
			return Color("f0d9a4").lerp(Color("cda468"), 0.5 * exp(-pow((absf(x - 1.35)) / 0.2, 2.0)) + 0.08 * sin(p.x * 1.3 + p.z)).lerp(Color("a9a05a"), smoothstep(wide - 0.3, wide + 0.5, x)), false, false)
	m.stuff = ""


static func is_free(s: float, u: float) -> bool:
	var long := CartLoop.long()
	return not (u > 0.0 and absf(wrapf(s - CartLoop.COUNTER, -long * 0.5, long * 0.5)) < 3.4)


static func _beside(g: MeshKit, from: float, to: float) -> void:
	var s := from
	while s < to:
		for side: float in [-1.0, 1.0]:
			if g.rng.randf() < 0.45 or not is_free(s, side):
				continue
			var at := CartLoop.beside(s, side * (CartLoop.HALF + g.rng.randf_range(0.35, 1.1)))
			if at.y < 0.5:
				continue
			g.tuft(at, 6, g.rng.randf_range(0.3, 0.7), Color("8d8a48"), Color("d6cf83"), 0.05, 0.5)
			if g.rng.randf() < 0.33:
				g.daisy(at + Vector3(0.2, 0.35, 0.1), 0.12, [Color("e86f8f"), Color("f6efe0")][g.rng.randi() % 2], Color("f0b93f"))
		s += 1.0
	for k in range(ceili(from / FLAGS), ceili(to / FLAGS)):
		var on := k * FLAGS
		var out := -signf(CartLoop.bend(on)) if absf(CartLoop.bend(on)) > 0.01 else 1.0  # On the outside of the bend.
		if not is_free(on, out):
			continue
		var at := CartLoop.beside(on, out * (CartLoop.HALF + 0.55))
		if at.y < 0.4:
			continue
		g.stuff = "wood"
		g.stick(at + Vector3(0, -0.4, 0), at + Vector3(0, 1.3, 0), 0.045, Color("9a7a58"), 7)
		g.stuff = "cloth"
		var d := CartLoop.ahead(on)
		g.surf(5, 3, func(u: float, v: float) -> Vector3: return at + Vector3(0, 1.28 - v * 0.34 - (0.5 - v) * u * 0.38, 0) - d * u * 0.62, [Color("d9563f"), Color("f0b93f"), Color("4fa3a0")][posmod(k, 3)])
		g.stuff = ""


## Beside the track, its front half turned to whoever comes.
static func stall_at() -> Transform3D:
	var s := CartLoop.COUNTER
	var out := -CartLoop.across(s) - CartLoop.ahead(s) * 1.3
	var at := CartLoop.at(s, CartLoop.HALF + 0.9)
	at.y = maxf(CartLoop.ground(at), CartLoop.at(s).y - 0.05)
	return Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), at)
