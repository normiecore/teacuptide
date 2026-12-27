extends RefCounted
## A box, with a fish in it. Only the fins and the eyes come out.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "boxfish",
	"name": "Eastern smooth boxfish",
	"back": "c79a48",
	"main": "ecd489",
	"low": "f7f1de",
	"iris": "e8b84a",
	"eye": Vector3(0.0188, 0.0190, 0.056),
	"size": 0.0070,
	"mouth": 0.0042, "lip": "e2b9a0",
	"lips": Vector3(0, -0.0125, 0.0905),
	"hull": [[-0.068, 0.0060, -0.0060, 0.0042], [-0.052, 0.0095, -0.0095, 0.0070], [-0.038, 0.0270, -0.0300, 0.0210], [-0.008, 0.0440, -0.0360, 0.0300], [0.026, 0.0460, -0.0360, 0.0310], [0.056, 0.0320, -0.0330, 0.0260], [0.076, 0.0090, -0.0270, 0.0165], [0.091, -0.0060, -0.0190, 0.0068]],
	"top": [{"from": -0.030, "to": -0.050, "high": [0.006, 0.018, 0.015, 0.003], "sweep": 0.013, "color": "f3e6bc"}],
	"under": [{"from": -0.030, "to": -0.050, "high": [0.006, 0.017, 0.014, 0.003], "sweep": 0.013, "color": "f3e6bc"}],
	"tail": {"long": 0.036, "wide": 0.021, "fork": -1.0, "color": "f3e6bc", "tip": "e4cf96"},
	"side": [Vector3(0.0290, -0.004, 0.034), Vector3(0.044, -0.004, 0.016), 0.010, "f3e6bc", "faf3dc"],
	"marks": [{"mottle": 16, "seed": 4, "color": "8a5a26", "large": 0.0062}, {"mottle": 14, "seed": 19, "color": "a8702e", "large": 0.0046}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.3}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
