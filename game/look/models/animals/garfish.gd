extends RefCounted
## A silver ribbon with a beak dipped in red paint.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "garfish",
	"name": "Garfish",
	"back": "5f8f8a",
	"main": "dfe6df",
	"low": "f6f5ec",
	"iris": "d8cf9e",
	"eye": Vector3(0.0062, 0.0025, 0.066),
	"size": 0.0044,
	"mouth": 0.0016, "lip": "9fb7ae",
	"lips": Vector3(0, -0.0008, 0.0850),
	"hull": [[-0.092, 0.004, -0.004, 0.0024], [-0.062, 0.007, -0.007, 0.0045], [-0.02, 0.0095, -0.01, 0.007], [0.025, 0.0098, -0.0105, 0.0078], [0.055, 0.0085, -0.009, 0.0072], [0.076, 0.004, -0.0065, 0.005], [0.086, -0.0012, -0.005, 0.0022], [0.105, -0.0022, -0.0046, 0.0012], [0.124, -0.003, -0.0042, 0.0008]],
	"rings": 20,
	"top": [{"from": -0.04, "to": -0.078, "high": [0.004, 0.011, 0.007, 0.005, 0.003], "sweep": 0.01, "color": "9fb7ae"}],
	"under": [{"from": -0.042, "to": -0.078, "high": [0.004, 0.01, 0.007, 0.005, 0.003], "sweep": 0.01, "color": "dfe5da"}],
	"tail": {"long": 0.034, "wide": 0.022, "fork": 0.7, "color": "8fada4", "tip": "60827b"},
	"side": [Vector3(0.0074, 0.001, 0.046), Vector3(0.017, 0.004, 0.026), 0.005, "cbd8ce", "e2e9df"],
	"low_fin": [Vector3(0, -0.0098, -0.018), Vector3(0, -0.015, -0.032), 0.004, "e6eae0", "e6eae0"],
	"marks": [{"stripe": [[-0.088, 0.1], [0, 0.1], [0.05, 0.1]], "wide": 0.2, "color": "f9fbf4"}, {"bar": [0.119, 0.119], "wide": 0.016, "color": "d8553c", "from": -1.0, "to": 1.0}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
