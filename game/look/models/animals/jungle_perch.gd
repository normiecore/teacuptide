extends RefCounted
## Silver, freckled with rust, and carrying two dark flags on its tail.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "jungle_perch",
	"name": "Jungle perch",
	"back": "6d7250",
	"main": "d5d8c4",
	"low": "f6f4e8",
	"iris": "d3b765",
	"eye": Vector3(0.0125, 0.007, 0.072),
	"size": 0.0066,
	"lip": "bdb698",
	"lips": Vector3(0, -0.005, 0.101),
	"hull": [[-0.074, 0.009, -0.009, 0.0042], [-0.054, 0.0125, -0.0125, 0.0068], [-0.02, 0.0245, -0.023, 0.013], [0.015, 0.0305, -0.0275, 0.0165], [0.045, 0.0275, -0.026, 0.0168], [0.072, 0.018, -0.0205, 0.0145], [0.09, 0.0100, -0.0155, 0.0112], [0.101, 0.002, -0.0100, 0.0058]],
	"top": [{"from": 0.036, "to": -0.004, "high": [0.005, 0.018, 0.017, 0.011, 0.005], "sweep": 0.011, "color": "c9c6a6"}, {"from": -0.006, "to": -0.052, "high": [0.01, 0.02, 0.013, 0.004], "sweep": 0.012, "color": "c9c6a6", "tip": "8a3f2c"}],
	"under": [{"from": -0.01, "to": -0.052, "high": [0.008, 0.018, 0.012, 0.004], "sweep": 0.012, "color": "e2dcbf"}],
	"tail": {"long": 0.042, "wide": 0.036, "fork": 0.45, "color": "e6dfc2", "tip": "efe9d3", "lobe": "33262a"},
	"side": [Vector3(0.016, -0.003, 0.042), Vector3(0.03, -0.006, 0.014), 0.009, "dcd8bb", "ece9d4"],
	"low_fin": [Vector3(0, -0.026, 0.034), Vector3(0, -0.038, 0.014), 0.007, "e9e3c8", "f2eed9"],
	"marks": [{"mottle": 26, "seed": 11, "color": "8a4a34", "large": 0.0024}, {"mottle": 18, "seed": 21, "color": "8a4a34", "large": 0.002}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
