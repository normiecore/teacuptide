extends RefCounted
## Red-brown, thick-lipped, and usually sitting down.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "red_morwong",
	"name": "Red morwong",
	"back": "8e4636",
	"main": "b8674a",
	"low": "ecd6c0",
	"iris": "e0b05a",
	"eye": Vector3(0.0118, 0.0165, 0.066),
	"size": 0.0054,
	"mouth": 0.0056, "lip": "e2ab92",
	"lips": Vector3(0, -0.0125, 0.0985),
	"hull": [[-0.076, 0.008, -0.008, 0.0042], [-0.056, 0.0115, -0.0115, 0.0066], [-0.022, 0.0235, -0.021, 0.012], [0.014, 0.04, -0.027, 0.0165], [0.042, 0.045, -0.0285, 0.0172], [0.066, 0.034, -0.0265, 0.0148], [0.086, 0.0155, -0.0225, 0.0115], [0.099, -0.002, -0.0175, 0.0066]],
	"top": [{"from": 0.044, "to": -0.058, "high": [0.006, 0.016, 0.022, 0.017, 0.013, 0.012, 0.011, 0.009, 0.004], "sweep": 0.011, "color": "a5563f", "tip": "7a3a2e"}],
	"under": [{"from": -0.02, "to": -0.05, "high": [0.005, 0.018, 0.011, 0.003], "sweep": 0.013, "color": "b8674a", "tip": "8e4636"}],
	"tail": {"long": 0.044, "wide": 0.036, "fork": 0.7, "color": "b8674a", "tip": "7a3a2e"},
	"side": [Vector3(0.0165, -0.016, 0.042), Vector3(0.032, -0.036, 0.012), 0.011, "cf8464", "e8b79a"],
	"low_fin": [Vector3(0, -0.027, 0.022), Vector3(0, -0.041, 0.002), 0.008, "b8674a", "8e4636"],
	"marks": [{"bar": [0.022, 0.014], "wide": 0.013, "color": "8a4233", "from": -0.2, "to": 1.0}, {"bar": [-0.018, -0.026], "wide": 0.013, "color": "8a4233", "from": -0.2, "to": 1.0}, {"rows": [[-0.36, -0.045, 0.036, 9]], "long": 0.0032, "tall": 0.07, "color": "f1dfcb"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.8}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
