extends RefCounted
## As flat as a plate on its edge, with one tall spine and a fan of skin below.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "leatherjacket",
	"name": "Leatherjacket",
	"back": "8a7a4c",
	"main": "b9a56c",
	"low": "dccf9e",
	"iris": "d9a844",
	"eye": Vector3(0.0095, 0.021, 0.055),
	"size": 0.0056,
	"mouth": 0.0032, "lip": "c9b684",
	"lips": Vector3(0, -0.003, 0.1),
	"hull": [[-0.07, 0.009, -0.009, 0.0032], [-0.05, 0.015, -0.014, 0.0052], [-0.018, 0.038, -0.034, 0.0095], [0.012, 0.047, -0.05, 0.012], [0.038, 0.041, -0.046, 0.0125], [0.064, 0.026, -0.03, 0.0108], [0.086, 0.01, -0.0145, 0.0075], [0.1, 0.001, -0.007, 0.0042]],
	"top": [{"from": 0.056, "to": 0.046, "high": [0.004, 0.034, 0.006], "sweep": 0.006, "color": "7a6a40", "tip": "5f5232"}, {"from": 0.0, "to": -0.058, "high": [0.006, 0.017, 0.015, 0.012, 0.004], "sweep": 0.01, "color": "d8c88e", "tip": "efe4b4"}],
	"under": [{"from": 0.030, "to": -0.004, "high": [0.004, 0.016, 0.026, 0.028, 0.012], "sweep": 0.016, "color": "a08c54", "tip": "6d5e38"}, {"from": -0.008, "to": -0.058, "high": [0.006, 0.016, 0.014, 0.011, 0.004], "sweep": 0.01, "color": "d8c88e", "tip": "efe4b4"}],
	"tail": {"long": 0.044, "wide": 0.026, "fork": -1.0, "color": "c0ab6c", "tip": "8a7440"},
	"side": [Vector3(0.0118, -0.004, 0.044), Vector3(0.024, -0.004, 0.028), 0.008, "d8c88e", "efe4b4"],
	"marks": [{"mottle": 18, "seed": 6, "color": "7a5f38", "large": 0.0085}, {"mottle": 12, "seed": 11, "color": "8f8a4a", "large": 0.005}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.8}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])
	# The top ray of the tail runs out into a thread.
	a.on("spine_3")
	a.kit.tube([Vector3(0, 0.017, -0.100), Vector3(0, 0.022, -0.116), Vector3(0, 0.021, -0.134)], [0.0012, 0.0009, 0.0004], Color("8a7440"), 4, 5)
	a.on("body")


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
