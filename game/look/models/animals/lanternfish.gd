extends RefCounted
## No longer than a finger, dark silver, with a row of small lights along its side.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "lanternfish",
	"name": "Barnard's lanternfish",
	"back": "2a3442",
	"main": "5f7387",
	"low": "a9bac4",
	"iris": "c9d6d8",
	"eye": Vector3(0.0118, 0.0055, 0.078),
	"size": 0.0108,
	"lip": "4a5a6a",
	"lips": Vector3(0, -0.0050, 0.0985),
	"line": 0.25,
	"hull": [[-0.082, 0.0055, -0.0055, 0.0034], [-0.060, 0.0085, -0.0085, 0.0050], [-0.022, 0.0165, -0.0170, 0.0095], [0.016, 0.0225, -0.0225, 0.0130], [0.050, 0.0225, -0.0225, 0.0145], [0.076, 0.0185, -0.0185, 0.0135], [0.092, 0.0110, -0.0130, 0.0100], [0.100, 0.0010, -0.0090, 0.0056]],
	"top": [{"from": 0.026, "to": -0.012, "high": [0.006, 0.020, 0.016, 0.010, 0.003], "sweep": 0.012, "color": "6a7d8c", "tip": "8fa1ab"}, {"from": -0.040, "to": -0.050, "high": [0.002, 0.007, 0.002], "sweep": 0.006, "color": "6a7d8c"}],
	"under": [{"from": -0.008, "to": -0.046, "high": [0.005, 0.015, 0.010, 0.006, 0.003], "sweep": 0.012, "color": "6a7d8c", "tip": "8fa1ab"}],
	"tail": {"long": 0.044, "wide": 0.036, "fork": 0.9, "color": "62757f", "tip": "8fa1ab"},
	"side": [Vector3(0.0138, -0.008, 0.044), Vector3(0.0250, -0.015, 0.006), 0.005, "7f929e", "a4b4bb"],
	"low_fin": [Vector3(0, -0.0215, 0.026), Vector3(0, -0.034, 0.006), 0.006, "7f929e", "a4b4bb"],
	"marks": [{"rows": [[-0.68, -0.070, 0.062, 13]], "long": 0.0040, "tall": 0.17, "color": "2f8fa8"}, {"rows": [[-0.68, -0.070, 0.062, 13]], "long": 0.0026, "tall": 0.11, "color": "c9fff0", "glow": 1.0}, {"spots": [[0.030, 0.10, 0.0030, 0.12], [0.048, -0.16, 0.0030, 0.12], [-0.010, 0.02, 0.0028, 0.11], [-0.058, 0.30, 0.0028, 0.20], [0.012, -0.30, 0.0028, 0.12], [0.088, -0.20, 0.0028, 0.14]], "color": "c9fff0", "glow": 1.0}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.8, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
