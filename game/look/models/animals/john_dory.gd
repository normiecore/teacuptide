extends RefCounted
## Mostly face, with a thumbprint on its side and streamers on its back.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "john_dory",
	"name": "John dory",
	"back": "8f8b62",
	"main": "c9c290",
	"low": "e6e0bc",
	"iris": "dcb95a",
	"eye": Vector3(0.0085, 0.026, 0.056),
	"size": 0.0068,
	"mouth": 0.0052, "lip": "b8ae7c",
	"lips": Vector3(0, 0.007, 0.0985),
	"hull": [[-0.074, 0.006, -0.006, 0.0028], [-0.058, 0.012, -0.012, 0.0045], [-0.03, 0.041, -0.04, 0.0085], [0.005, 0.054, -0.053, 0.011], [0.036, 0.05, -0.049, 0.0118], [0.062, 0.037, -0.034, 0.0108], [0.084, 0.022, -0.013, 0.0085], [0.099, 0.012, 0.0, 0.0046]],
	"top": [{"from": 0.034, "to": -0.008, "high": [0.012, 0.05, 0.04, 0.05, 0.028, 0.03, 0.01], "steps": 14, "sweep": 0.02, "color": "a39c6e", "tip": "7d774f"}, {"from": -0.012, "to": -0.058, "high": [0.006, 0.013, 0.012, 0.004], "sweep": 0.008, "color": "ddd6ac"}],
	"under": [{"from": -0.008, "to": -0.058, "high": [0.012, 0.012, 0.012, 0.004], "sweep": 0.008, "color": "ddd6ac"}],
	"tail": {"long": 0.034, "wide": 0.018, "fork": -1.0, "color": "cfc898", "tip": "8f8860"},
	"side": [Vector3(0.0112, -0.006, 0.034), Vector3(0.021, -0.004, 0.016), 0.007, "ddd6ac", "eee9cc"],
	"low_fin": [Vector3(0, -0.047, 0.034), Vector3(0, -0.082, 0.0), 0.012, "8f8860", "5f5a40"],
	"marks": [{"stripe": [[-0.06, 0.35], [0.0, 0.5], [0.05, 0.4]], "wide": 0.1, "color": "a79f6e"}, {"stripe": [[-0.06, -0.3], [0.0, -0.45], [0.045, -0.4]], "wide": 0.1, "color": "a79f6e"}, {"spots": [[0.006, 0.04, 0.0155, 0.27]], "color": "f1ecd4"}, {"spots": [[0.006, 0.04, 0.0125, 0.22]], "color": "3a3836"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.7}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
