class_name SceneProp
extends Node3D
## A thing in a scene that takes the view (play/scene_view.gd) that moves by itself when it is told to: {"does": "bend"}.
## What it looks like is in ViewThings. Like anybody else in a scene it is told what to do and is asked where it is every frame.

## What each can do: {what: how long it takes}. At rest it is as it was made, and what it has done it stays.
const CAN := {"fig_branch": {"bend": 1.6}, "leaf": {"fall": 2.6}, "suds": {"grow": 0.5}, "bath_water": {"sink": 4.5, "rise": 3.0}, "spring_water": {"sink": 5.0}, "glow": {"speak": 3.4}, "raft": {"lift": 6.6, "join": 1.6}}
const BRIGHT := ["steamed", "daylight", "crests"]  ## As light as they are painted, whatever falls on them.

var gaze := Vector3.INF
var mood := ""
var thing := ""
var doing := ""
var t := 0.0
var _body: Node3D
var _deep := 0.0
var _light: Material


static func moves(id: String) -> bool:
	return CAN.has(id) or id in BRIGHT


func _init(look: Look, how: Dictionary) -> void:
	thing = how.thing
	_deep = float(how.get("deep", 0.12))
	_body = look.put_mesh(ViewThings.mesh(thing), self)
	if thing in BRIGHT:
		var plain := StandardMaterial3D.new()
		plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		plain.vertex_color_use_as_albedo = true
		plain.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shine(ViewThings.mesh(thing), plain)
	if thing == "spring_water":
		var wet := ShaderMaterial.new()
		wet.shader = load("res://look/shaders/spring_water.gdshader")
		wet.set_shader_parameter("warm", 1.0)
		_shine(SpringModels.water(), wet)
	elif thing == "glow":
		var card := QuadMesh.new()
		card.size = Vector2(2.6, 1.9)
		_light = (load("res://play/pastimes/boathouse.gd") as GDScript)._glow()
		_shine(card, _light)
		_body.scale = Vector3.ONE * 0.75
	elif thing == "suds":
		_body.scale = Vector3.ONE * 0.001


func _shine(mesh: Mesh, paint: Material) -> void:
	_body.queue_free()
	_body = MeshInstance3D.new()
	_body.mesh = mesh
	_body.material_override = paint
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_body)


func play(what: String) -> void:
	if CAN.get(thing, {}).has(what):
		doing = what
		t = 0.0


func step(dt: float, _gone := 0.0) -> void:
	if doing == "":
		return
	t += dt
	var k := clampf(t / float(CAN[thing][doing]), 0.0, 1.0)
	match doing:
		"bend":  # It gives a little, holds, and then goes a good deal further than it should.
			_body.rotation.z = -0.05 * smoothstep(0.0, 0.25, k) - 0.20 * smoothstep(0.5, 1.0, k)
		"fall":
			_body.position = Vector3(0.10 * sin(t * 4.0), -1.5 * k * k * 0.6 - 0.5 * k, 0.06 * cos(t * 3.1) - 0.06)
			_body.rotation = Vector3(0.5 * sin(t * 4.0), t * 1.4, 0.6 * cos(t * 4.0))
		"grow":
			_body.scale = Vector3.ONE * maxf(0.001, k)
		"speak":  # It moves a little as the voice comes.
			_body.scale = Vector3.ONE * (0.75 + sin(k * PI) * (0.28 + 0.09 * sin(t * 9.0) * sin(t * 3.7)))
		"lift":  # Up it comes, one end goes down, it is put right, and it goes over to where it belongs.
			_body.position = Vector3(0.52 * smoothstep(4.3, 6.0, t), 0.64 * smoothstep(0.3, 2.0, t) - 0.03 * smoothstep(6.0, 6.3, t), 0)
			_body.rotation.z = 0.15 * smoothstep(1.7, 2.8, t) * smoothstep(4.2, 3.2, t)
		"join":  # The last gap. It is the crab that comes over to it, but that is as seen from the crab.
			_body.position = Vector3(0.52 + 0.14 * smoothstep(0.1, 1.0, k), 0.61 + 0.02 * sin(k * PI), 0)
		"sink":
			_body.position.y = -_deep * smoothstep(0.0, 1.0, k)
		"rise":
			_body.position.y = _deep * smoothstep(0.0, 1.0, k)
