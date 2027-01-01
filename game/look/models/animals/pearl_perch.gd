extends RefCounted
## Silver-grey and deep in the body, with thin rows of gold-brown and one dark blotch behind the fin on its back.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "pearl_perch",
	"name": "Pearl perch",
	"back": "8d9a9c",
	"main": "ccd3d0",
	"low": "f3f1e8",
	"iris": "e3c878",
	"eye": Vector3(0.0128, 0.0105, 0.068),
	"size": 0.0074,
	"lip": "b9b8ae",
	"lips": Vector3(0, -0.0030, 0.1000),
	"hull": [[-0.074, 0.0085, -0.0085, 0.0042], [-0.054, 0.0125, -0.0125, 0.0068], [-0.020, 0.0330, -0.0290, 0.0130], [0.018, 0.0420, -0.0345, 0.0170], [0.050, 0.0345, -0.0300, 0.0168], [0.076, 0.0205, -0.0215, 0.0135], [0.092, 0.0095, -0.0145, 0.0098], [0.101, 0.0020, -0.0085, 0.0056]],
	"top": [{"from": 0.036, "to": -0.056, "high": [0.004, 0.008, 0.012, 0.015, 0.018, 0.024, 0.022, 0.012, 0.004], "sweep": 0.014, "color": "9aa3a0", "tip": "7d8788"}],
	"under": [{"from": -0.012, "to": -0.056, "high": [0.005, 0.017, 0.018, 0.010, 0.003], "sweep": 0.012, "color": "a9b0ab"}],
	"tail": {"long": 0.044, "wide": 0.036, "fork": 0.45, "color": "a3aba7", "tip": "87918f"},
	"side": [Vector3(0.0160, -0.006, 0.042), Vector3(0.0290, -0.010, 0.012), 0.009, "c9c7b4", "e2decb"],
	"low_fin": [Vector3(0, -0.032, 0.040), Vector3(0, -0.053, 0.012), 0.008, "a9b0ab", "c4c8c0"],
	"marks": [{"rows": [[0.62, -0.046, 0.044, 13], [0.40, -0.050, 0.046, 14], [0.18, -0.054, 0.046, 14], [-0.04, -0.054, 0.044, 14], [-0.26, -0.050, 0.040, 13], [-0.46, -0.044, 0.034, 11]], "long": 0.0019, "tall": 0.040, "color": "b98f4c"}, {"spots": [[0.046, 0.30, 0.0062, 0.15]], "color": "9aa2a0"}, {"spots": [[0.0465, 0.30, 0.0050, 0.12]], "color": "fffaf0"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.3, "swims": true, "reach": 0.4, "bends": 0.8}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])
	# The dark blotch under the end of the back fin.
	a.on("spine_2")
	for s: float in [-1.0, 1.0]:
		a.kit.ball(Kit.Reef._skin(KINDS[kind].hull, -0.041, 0.60, s), Vector3(0.0022, 0.0046, 0.0066), Color("33393b"), 8, 4)
	a.on("body")


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
