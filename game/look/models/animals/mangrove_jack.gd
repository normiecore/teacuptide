extends RefCounted
## Copper red and built like a door, with an underbite.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "mangrove_jack",
	"name": "Mangrove jack",
	"back": "74402f",
	"main": "a8603f",
	"low": "e2a184",
	"iris": "d8923f",
	"eye": Vector3(0.014, 0.01, 0.069),
	"size": 0.006,
	"lip": "a04a35",
	"lips": Vector3(0, -0.0095, 0.103),
	"hull": [[-0.074, 0.01, -0.01, 0.0045], [-0.054, 0.014, -0.0135, 0.0075], [-0.02, 0.029, -0.024, 0.0145], [0.015, 0.0375, -0.027, 0.019], [0.045, 0.035, -0.0265, 0.0192], [0.074, 0.0225, -0.023, 0.016], [0.093, 0.0115, -0.0190, 0.0125], [0.104, -0.001, -0.0140, 0.0066]],
	"top": [{"from": 0.04, "to": -0.056, "high": [0.005, 0.017, 0.019, 0.016, 0.012, 0.015, 0.013, 0.004], "sweep": 0.011, "color": "9a4632", "tip": "5f2a22"}],
	"under": [{"from": -0.018, "to": -0.05, "high": [0.006, 0.018, 0.016, 0.004], "sweep": 0.01, "color": "9a4632", "tip": "5f2a22"}],
	"tail": {"long": 0.038, "wide": 0.034, "fork": 0.18, "color": "93412f", "tip": "55261f"},
	"side": [Vector3(0.0182, -0.006, 0.04), Vector3(0.033, -0.012, 0.006), 0.01, "c9694a", "dd8f6d"],
	"low_fin": [Vector3(0, -0.026, 0.034), Vector3(0, -0.041, 0.012), 0.008, "a34d37", "7a372a"],
	"marks": [{"rows": [[0.6, -0.045, 0.036, 9], [0.34, -0.052, 0.038, 10], [0.08, -0.05, 0.036, 9], [-0.18, -0.045, 0.032, 8], [-0.42, -0.035, 0.028, 7]], "long": 0.0028, "tall": 0.05, "color": "db7f5c"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
