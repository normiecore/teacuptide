extends RefCounted
## Long and neat, with a pointed snout for rooting in the sand, and yellow fins underneath.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "sand_whiting",
	"name": "Sand whiting",
	"back": "b3a883",
	"main": "d6d3bd",
	"low": "f4f0e2",
	"iris": "d9c07a",
	"eye": Vector3(0.0098, 0.0075, 0.066),
	"size": 0.0052,
	"lip": "d8bfa6",
	"lips": Vector3(0, -0.005, 0.1015),
	"hull": [[-0.08, 0.0065, -0.0065, 0.0035], [-0.055, 0.0095, -0.0095, 0.006], [-0.015, 0.0165, -0.0165, 0.0115], [0.025, 0.0195, -0.0185, 0.014], [0.055, 0.0165, -0.0155, 0.013], [0.078, 0.0105, -0.0115, 0.0095], [0.094, 0.0035, -0.008, 0.006], [0.102, -0.001, -0.0065, 0.0032]],
	"top": [{"from": 0.04, "to": 0.004, "high": [0.006, 0.024, 0.017, 0.004], "sweep": 0.012, "color": "cfcbb0"}, {"from": 0.0, "to": -0.062, "high": [0.013, 0.011, 0.009, 0.004], "sweep": 0.01, "color": "cfcbb0"}],
	"under": [{"from": -0.01, "to": -0.06, "high": [0.013, 0.01, 0.008, 0.003], "sweep": 0.01, "color": "efd36a"}],
	"tail": {"long": 0.034, "wide": 0.027, "fork": 0.45, "color": "c9c39f", "tip": "a39a74"},
	"side": [Vector3(0.0128, -0.004, 0.04), Vector3(0.024, -0.008, 0.014), 0.008, "e6d28a", "efe2b0"],
	"low_fin": [Vector3(0, -0.0165, 0.034), Vector3(0, -0.03, 0.016), 0.006, "efd36a", "f3dd84"],
	"marks": [{"stripe": [[-0.07, 0.0], [0, 0.02], [0.05, 0.05]], "wide": 0.13, "color": "efeede"}, {"spots": [[0.041, -0.18, 0.0035, 0.16]], "color": "4b4640"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
