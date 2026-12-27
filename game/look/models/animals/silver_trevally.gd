extends RefCounted
## Silver with a yellow line along it, as if it had been signed.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "silver_trevally",
	"name": "Silver trevally",
	"back": "5f8794",
	"main": "d3dcd6",
	"low": "f5f5ec",
	"iris": "dcc06a",
	"eye": Vector3(0.0125, 0.006, 0.07),
	"size": 0.0058,
	"lip": "c4ccc4",
	"lips": Vector3(0, -0.0105, 0.1),
	"hull": [[-0.078, 0.005, -0.005, 0.0036], [-0.062, 0.0075, -0.0075, 0.005], [-0.028, 0.026, -0.027, 0.0118], [0.01, 0.0385, -0.036, 0.0165], [0.042, 0.0355, -0.034, 0.017], [0.07, 0.022, -0.0265, 0.0142], [0.088, 0.009, -0.02, 0.0108], [0.1, -0.003, -0.0145, 0.0058]],
	"top": [{"from": 0.036, "to": 0.012, "high": [0.004, 0.014, 0.011, 0.003], "sweep": 0.01, "color": "8fa7a6"}, {"from": 0.008, "to": -0.064, "high": [0.006, 0.02, 0.011, 0.009, 0.008, 0.006, 0.003], "sweep": 0.013, "color": "d9c455", "tip": "93a08a"}],
	"under": [{"from": 0.0, "to": -0.064, "high": [0.006, 0.018, 0.011, 0.009, 0.007, 0.003], "sweep": 0.013, "color": "e2cd5c"}],
	"tail": {"long": 0.048, "wide": 0.046, "fork": 0.85, "color": "d9c455", "tip": "a89a3e"},
	"side": [Vector3(0.0165, -0.006, 0.042), Vector3(0.027, -0.016, 0.0), 0.007, "e2d58c", "efe7b4"],
	"low_fin": [Vector3(0, -0.033, 0.036), Vector3(0, -0.044, 0.018), 0.006, "eee9cc", "f5f2e0"],
	"marks": [{"stripe": [[-0.072, 0.02], [-0.02, 0.1], [0.045, 0.22]], "wide": 0.16, "color": "ecd45a"}, {"spots": [[0.047, 0.36, 0.0042, 0.13]], "color": "2f3a3e"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.9}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
