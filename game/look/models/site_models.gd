class_name SiteModels
extends RefCounted
## A large thing that has only been begun: corner stakes with string between them and a slate with a chalk drawing, then
## as many of its own pieces as have been paid for.

const WOOD := Color("b98f66")
const STRING := Color("f1e7d2")


static func draw(m: MeshKit, id: String, size: Vector2) -> void:
	var half := size * 0.5 - Vector2(0.16, 0.16)
	m.part(0, "post")
	for x: float in [-half.x, half.x]:
		for z: float in [-half.y, half.y]:
			m.stick(Vector3(x, -0.05, z), Vector3(x * 1.01, 0.46, z * 1.01), 0.04, m.vary(WOOD), 7)
			m.ball(Vector3(x * 1.01, 0.47, z * 1.01), 0.052, Color("d9694a"), 8, 6)
	m.part(1, "rope")
	var corners := [Vector3(-half.x, 0.36, -half.y), Vector3(half.x, 0.36, -half.y), Vector3(half.x, 0.36, half.y), Vector3(-half.x, 0.36, half.y)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		m.tube([a, (a + b) * 0.5 - Vector3(0, 0.05, 0), b], [0.013, 0.013, 0.013], STRING, 5, 8)
	for i in 6:  # A few pegs of ribbon on the front string.
		var x := lerpf(-half.x, half.x, (i + 0.5) / 6.0)
		m.box(Vector3(x, 0.29 + 0.03 * absf(i - 2.5) / 2.5, half.y), Vector3(0.07, 0.10, 0.012), [Color("d9694a"), Color("e2b45c"), Color("3f8790")][i % 3], Vector3.ZERO, 0.004)


## How many of the thing's own pieces are up, by how much has been put in.
static func up(content: Content, site: Dictionary) -> Array:
	var shown := PartBuilt.shown(Sites.of(site.id), 1)
	var all := CoatModels.pieces(shown, site.skin) if Coat.has(site.id) and Coat.is_one(site.get("skin")) else ObjectModels.pieces(shown)
	var share := Sites.share(content, site)
	return all.slice(0, mini(floori(share * all.size() + 0.35) if share > 0.0 else 0, all.size() - 1))
