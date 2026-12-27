extends RefCounted
## A small quick one with a yellow tail, who has never been anywhere alone.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "yellowtail_scad",
	"name": "Yellowtail scad",
	"back": "67855e",
	"main": "d5dcca",
	"low": "f6f5ea",
	"iris": "d9c98a",
	"eye": Vector3(0.0088, 0.004, 0.071),
	"size": 0.0062,
	"lip": "c3cbb4",
	"lips": Vector3(0, -0.004, 0.1005),
	"hull": [[-0.08, 0.0042, -0.0042, 0.0032], [-0.062, 0.0062, -0.0062, 0.0048], [-0.022, 0.0165, -0.017, 0.0095], [0.014, 0.0215, -0.0225, 0.0125], [0.046, 0.0205, -0.0215, 0.0125], [0.072, 0.0145, -0.017, 0.0105], [0.09, 0.0068, -0.0115, 0.0075], [0.101, 0.0, -0.007, 0.0042]],
	"top": [{"from": 0.036, "to": 0.014, "high": [0.004, 0.014, 0.01, 0.003], "sweep": 0.01, "color": "a3ae84"}, {"from": 0.008, "to": -0.068, "high": [0.005, 0.012, 0.008, 0.006, 0.005, 0.003], "sweep": 0.009, "color": "c9c26a"}],
	"under": [{"from": -0.002, "to": -0.068, "high": [0.005, 0.011, 0.008, 0.006, 0.005, 0.003], "sweep": 0.009, "color": "e6dfa4"}],
	"tail": {"long": 0.044, "wide": 0.036, "fork": 0.8, "color": "ecc83c", "tip": "d6a92c"},
	"side": [Vector3(0.0118, -0.004, 0.045), Vector3(0.0215, -0.008, 0.012), 0.006, "ece5b4", "f5f0d0"],
	"low_fin": [Vector3(0, -0.021, 0.036), Vector3(0, -0.031, 0.018), 0.005, "f0ecd2", "f5f2e0"],
	"marks": [{"stripe": [[-0.076, 0.02], [-0.02, 0.05], [0.02, 0.25], [0.05, 0.34]], "wide": 0.09, "color": "9db08c"}, {"spots": [[0.05, 0.3, 0.0038, 0.15]], "color": "333b34"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.1}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
