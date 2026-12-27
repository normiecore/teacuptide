extends SceneTree
## What a field of many plants costs to draw, joined row by row and as a Crowd, in an empty scene without the game.
##   xvfb-run godot --path game --rendering-driver vulkan --rendering-method mobile -s res://tests/crowd_cost.gd -- OUT [beds...] [least=0.005] [dial=4]
## "least" is the finest detail of a Crowd, in metres; fields were drawn with 0.0175. "dial" is what Budget would have turned the detail to.

const KINDS := ["pigface", "sea_daisy", "silver_grass", "paper_daisy"]
const SPACE := 1.0
const ACROSS := 6
const FINE := 0.014
const SIZE := 0.8

var look: Look
var camera := Camera3D.new()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	look = Look.new()
	root.add_child(look)
	await process_frame
	look.set_process(false)
	look.stage.add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	look.stage.size = Vector2i(780, 1688)
	var fine := FINE / SIZE
	for a in args:
		if a.begins_with("dial="):
			look.stage.mesh_lod_threshold = float(a.substr(5))
	var least := fine
	for a in args:
		if a.begins_with("least="):
			least = float(a.substr(6))
	var beds := Array(args.slice(1)).filter(func(a: String) -> bool: return a.is_valid_int()).map(func(a: String) -> int: return a.to_int())
	print("beds  view    way     draws triangles  shadow draws triangles")
	for many: int in beds if not beds.is_empty() else [48, 120, 240]:
		var rows := many / ACROSS
		for way: String in ["none", "rows", "crowd"]:
			var stand := Node3D.new()
			look.stage.add_child(stand)
			if way == "rows":
				for r in rows:
					_row(stand, r, fine)
			elif way == "crowd":
				var c := Crowd.new(look)
				stand.add_child(c)
				for i in many:
					var id := _kind(i)
					c.kind(id, _parts(id), false, least)
					c.put(i, id, _at(i))
			for shot: Array in [["near", Vector3(0.5, 7.5, 9.0), Vector3(0.5, 0, -2.0)], ["inside", Vector3(0.5, 6.0, -rows * 0.4 + 8.0), Vector3(0.5, 0, -rows * 0.4 - 2.0)], ["far", Vector3(0.5, 13.0, 18.0), Vector3(0.5, 0, -6.0)]]:
				camera.look_at_from_position(shot[1], shot[2])
				for i in 3:
					await process_frame
				await RenderingServer.frame_post_draw
				var cost := []
				for kind: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
					cost.append(RenderingServer.viewport_get_render_info(look.stage.get_viewport_rid(), kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
					cost.append(RenderingServer.viewport_get_render_info(look.stage.get_viewport_rid(), kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
				print("%4d  %-6s  %-6s  %4d %8d  %4d %8d" % ([many, shot[0], way] + cost))
				look.stage.get_texture().get_image().save_png("%s/%d_%s_%s.png" % [args[0], many, shot[0], way])
			stand.queue_free()
			await process_frame
	quit()


func _kind(i: int) -> String:
	return KINDS[(i / ACROSS) % 4]


func _at(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(hash(str(i)) % 628) / 100.0).scaled(Vector3.ONE * SIZE), Vector3(i % ACROSS - ACROSS / 2.0 + 0.5, 0.0, -(i / ACROSS)) * SPACE)


static func _parts(id: String) -> Array:
	return PlantModels.without_soil(Better.parts_of(PlantModels.body(id, 2)).slice(0, 2))


## As fields were drawn before.
func _row(into: Node3D, r: int, fine: float) -> void:
	var j := Join.new()
	j.sinks = true
	j.shaded = true
	for i in range(r * ACROSS, (r + 1) * ACROSS):
		j.add_parts(PlantModels.without_soil(Better.parts_of(Nature.simpler(PlantModels.body(_kind(i), 2), fine)).slice(0, 2)), _at(i))
	var node := MeshInstance3D.new()
	node.mesh = j.mesh()
	node.material_override = look.paint
	Look.lighten_shadow(node)
	into.add_child(node)
