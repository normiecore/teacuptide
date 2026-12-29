extends RefCounted
## What is in the mended finds once they stand at home, and what of them moves: a flower in the bottle, a candle in the jar, water and
## a frog in the helmet, a hand that turns. The finds themselves are drawn in finds.gd and finds_more.gd.

const Finds := preload("res://look/models/home/finds.gd")
const Kitchenware := preload("res://look/models/home/kitchen.gd")
const LAMPS := {"washed_jar": [Vector3(0, 0.26, 0.0), 0.50]}
const STARTS_OFF := {"washed_jar": true}
const SLOTS := {"washed_bottle": [Finds.FLOWER_AT.washed_bottle], "washed_tin": [Finds.THINGS_AT.washed_tin], "diver_boots": Finds.More.FLOWER_AT.diver_boots}  ## Where whatever is kept in one stands. See Holds.
const SEEN := 11.0  ## How far off a hand, a needle or a frog in a window can still be made out, in metres.
const FLAKES := 26

## What turns by itself, drawn apart from the rest of its find: [its name, where, how it is turned at rest].
const TURNS := {"weather_glass": ["hand", Finds.More.HAND_AT, Vector3(-Finds.More.FACE_LEAN, 0, -0.7)], "ship_compass": ["needle", Finds.More.NEEDLE_AT, Vector3(0, 0.42, 0)],
	"musical_box": ["crank", Finds.More.CRANK_AT, Vector3(0.9, 0, 0)]}

static var _small := {}


static func has(id: String) -> bool:
	return id in Shelf.FINDS


## A drawing of its own, made once.
static func _once(key: String, draw: Callable) -> ArrayMesh:
	if not _small.has(key):
		var m := MeshKit.new(hash(key) % 1000)
		draw.call(m)
		_small[key] = m.mesh()
	return _small[key]


## Puts whatever is in a find on `node`, which is the find itself. What moves is a Node3D of its own with a name.
static func dress(node: Node3D, thing: Dictionary, look: Look, sim: Sim) -> void:
	var own: Dictionary = thing.look if thing.get("look") is Dictionary else {}
	if TURNS.has(thing.id) or thing.id == "sea_globe":
		var of: Dictionary = JSON.parse_string(Finds.own_look(thing))
		(node.get_child(0) as MeshInstance3D).mesh = ObjectModels.get_mesh(thing.id, "~" + JSON.stringify(of.merged({"still": false})))
		if TURNS.has(thing.id):
			var turns: Array = TURNS[thing.id]
			var holder := Node3D.new()
			holder.name = turns[0]
			holder.position = turns[1]
			holder.rotation = turns[2]
			holder.set_meta("stays", true)
			node.add_child(holder)
			look.put_mesh(_once(turns[0] + JSON.stringify(of), func(m: MeshKit) -> void:
				m.keep_shape = true
				Callable(Finds.More, turns[0]).call(m, of)), holder, Vector3.ZERO, false)
	match thing.id:
		"washed_bottle", "diver_boots":
			for i in SLOTS[thing.id].size():
				var each: Variant = Holds.on(thing)[i]
				if each != null:
					look.put_mesh(Kitchenware.upright(each.id), node, SLOTS[thing.id][i] - Vector3(0, 0.07, 0), false).rotation.y = i * 2.1
		"washed_tin":
			var each: Variant = Holds.on(thing)[0]
			if each != null:
				var it: Mesh = FoodModels.keepsake(each.id) if each.kind == "keepsake" else PlantModels.gift(each.id)
				var box := it.get_aabb()
				var part := look.put_mesh(it, node, Vector3.ZERO, false)
				part.scale = Vector3.ONE * minf(0.8, minf(0.20 / maxf(box.size.x, 0.01), minf(0.095 / maxf(box.size.z, 0.01), 0.17 / maxf(box.size.y, 0.01))))  # In front of the handle.
				part.position = SLOTS.washed_tin[0] + Vector3(0, 0.008, 0.055) - Vector3(box.get_center().x, box.position.y, box.get_center().z) * part.scale.x
		"washed_radio":  # Shown and hidden by play/home/finds.gd.
			var light := Node3D.new()
			light.name = "light"
			light.position = Finds.More.LIGHT_AT
			light.visible = false
			light.set_meta("stays", true)
			node.add_child(light)
			look.put_mesh(_once("radio_light", func(m: MeshKit) -> void: Finds.More.light(m)), light, Vector3.ZERO, false)
		"washed_jar":
			if sim.is_on(thing):
				look.put_mesh(candle(), node, Finds.CANDLE_AT.washed_jar, false)
		"sea_globe":
			look.put_mesh(_once("island", func(m: MeshKit) -> void:
				m.keep_shape = true
				Finds.More.island(m)), node, Vector3.ZERO, false)
			var sky := Node3D.new()
			sky.name = "snow"
			sky.position = Finds.More.GLOBE
			sky.set_meta("stays", true)
			node.add_child(sky)
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = _once("flake", func(m: MeshKit) -> void:
				m.glow = -2.85
				m.ball(Vector3.ZERO, 0.0050, Color("ffffff"), 5, 3))
			many.instance_count = FLAKES
			var flakes := MultiMeshInstance3D.new()
			flakes.multimesh = many
			flakes.material_override = look.paint
			flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			flakes.visible = false
			sky.add_child(flakes)
		"diver_helmet":
			if own.get("water", false) and own.get("frog", false):
				var home := Node3D.new()
				home.name = "frog"
				home.position = Finds.FROG_AT.diver_helmet + Vector3(0, 0, 0.012)
				home.scale = Vector3.ONE * 0.74  # A small one, or the frame would hide its eyes from above.
				home.set_meta("stays", true)
				node.add_child(home)
				var frog := Animal.make(look, "tree_frog", 0)
				frog.name = "itself"
				home.add_child(frog)
				for part: GeometryInstance3D in frog.find_children("*", "GeometryInstance3D", true, false):
					part.set_meta("no_shadow", true)
					part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part: Node in node.get_children():  # What moves can't be drawn together with the rest of the garden, so it isn't drawn where nobody could tell.
		if part.has_meta("stays"):
			for each: GeometryInstance3D in part.find_children("*", "GeometryInstance3D", true, false):
				each.visibility_range_end = SEEN if part.name != "light" else SEEN * 3.0


## A stub of candle, 0.08 high, and its flame.
static func candle() -> ArrayMesh:
	return _once("candle", func(m: MeshKit) -> void:
		m.tube([Vector3.ZERO, Vector3(0, 0.03, 0), Vector3(0, 0.065, 0)], [0.036, 0.034, 0.033], Color("f0d58a"), 12)
		m.tube([Vector3(0, 0.06, 0), Vector3(0.002, 0.08, 0)], [0.003, 0.003], Color("4a3a30"), 5)
		m.glow = 1.0
		m.ball(Vector3(0, 0.103, 0), Vector3(0.013, 0.028, 0.013), Color("ffe9a0"), 9, 7))


## One puff of steam.
static func puff() -> ArrayMesh:
	return _once("puff", func(m: MeshKit) -> void:
		m.glow = -2.85
		m.ball(Vector3.ZERO, 0.055, Color("ffffff"), 12, 8))


## Flakes going down under the dome, from all of them at 1 to none at 0.
static func snow(flakes: MultiMeshInstance3D, time: float, much: float) -> void:
	flakes.visible = much > 0.0
	for i in FLAKES:
		var k := fposmod(time * (0.16 + 0.012 * (i % 5)) + i * 0.618, 1.0)
		var high := lerpf(0.84, (Finds.More.SEA_AT - Finds.More.GLOBE.y) / Finds.More.GLOBE_R + 0.04, k)
		var out := sqrt(maxf(0.0, 1.0 - high * high)) * (0.20 + 0.66 * fposmod(i * 0.37, 1.0))
		var a := i * 2.4 + time * 0.3
		var big := smoothstep(0.0, 0.1, k) * smoothstep(1.0, 0.9, k) * float(i < ceili(much * FLAKES))
		flakes.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(big, 0.001)), Vector3(cos(a) * out, high, sin(a) * out) * Finds.More.GLOBE_R))
