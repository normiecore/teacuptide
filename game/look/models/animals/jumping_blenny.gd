extends RefCounted
## It lives in the water, on the whole.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "jumping_blenny",
	"name": "Eastern jumping blenny",
	"back": "76805a",
	"main": "a4a878",
	"low": "e4e2c4",
	"iris": "c9a45a",
	"eye": Vector3(0.0092, 0.0168, 0.074),
	"size": 0.0060,
	"mouth": 0.0046, "lip": "a8a67c",
	"lips": Vector3(0, -0.0035, 0.0975),
	"hull": [[-0.080, 0.0058, -0.0058, 0.0036], [-0.056, 0.0085, -0.0085, 0.0060], [-0.018, 0.0120, -0.0120, 0.0095], [0.016, 0.0145, -0.0145, 0.0125], [0.046, 0.0160, -0.0155, 0.0142], [0.070, 0.0165, -0.0150, 0.0138], [0.087, 0.0115, -0.0125, 0.0108], [0.098, 0.0010, -0.0090, 0.0060]],
	"top": [{"from": 0.056, "to": 0.040, "high": [0.005, 0.010, 0.009, 0.003], "sweep": 0.006, "color": "b4b688"}, {"from": 0.034, "to": 0.000, "high": [0.005, 0.012, 0.013, 0.011, 0.004], "sweep": 0.008, "color": "b4b688", "tip": "8c5a3c"}, {"from": -0.004, "to": -0.062, "high": [0.005, 0.012, 0.012, 0.011, 0.009, 0.003], "sweep": 0.011, "color": "b4b688", "tip": "8c5a3c"}],
	"under": [{"from": 0.004, "to": -0.062, "high": [0.004, 0.009, 0.009, 0.009, 0.008, 0.003], "sweep": 0.010, "color": "c8c89c"}],
	"tail": {"long": 0.034, "wide": 0.018, "fork": -0.6, "color": "b4b688", "tip": "7d7a54"},
	"side": [Vector3(0.0132, -0.006, 0.046), Vector3(0.034, -0.015, 0.024), 0.013, "c8c89c", "e8e6c8"],
	"low_fin": [Vector3(0, -0.015, 0.054), Vector3(0, -0.026, 0.038), 0.004, "c8c89c", "e8e6c8"],
	"marks": [{"bar": [0.036, 0.034], "wide": 0.0085, "color": "4c5238", "from": 0.1, "to": 0.93}, {"bar": [0.014, 0.012], "wide": 0.0085, "color": "4c5238", "from": 0.1, "to": 0.93}, {"bar": [-0.008, -0.010], "wide": 0.0085, "color": "4c5238", "from": 0.1, "to": 0.93}, {"bar": [-0.030, -0.032], "wide": 0.0085, "color": "4c5238", "from": 0.1, "to": 0.93}, {"bar": [-0.052, -0.054], "wide": 0.0075, "color": "4c5238", "from": 0.1, "to": 0.93}, {"rows": [[-0.15, -0.056, 0.04, 10]], "long": 0.0020, "tall": 0.08, "color": "f4f2e0"}, {"stripe": [[0.072, 0.35], [0.088, -0.1]], "wide": 0.16, "color": "6d4a30"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.2}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
