extends RefCounted
## The colour of wet sand and wet rock, and flat enough on top to be stood on.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "frillgoby",
	"name": "Cocos frillgoby",
	"back": "7d6a50",
	"main": "a8936f",
	"low": "e2d6b8",
	"iris": "c89a4a",
	"eye": Vector3(0.0098, 0.0148, 0.068),
	"size": 0.0056,
	"mouth": 0.0056, "lip": "a48c68",
	"lips": Vector3(0, -0.0015, 0.0975),
	"hull": [[-0.076, 0.0080, -0.0080, 0.0046], [-0.054, 0.0105, -0.0105, 0.0074], [-0.018, 0.0140, -0.0135, 0.0120], [0.016, 0.0158, -0.0150, 0.0158], [0.046, 0.0155, -0.0150, 0.0182], [0.070, 0.0135, -0.0140, 0.0184], [0.087, 0.0085, -0.0110, 0.0145], [0.098, 0.0010, -0.0075, 0.0078]],
	"top": [{"from": 0.034, "to": 0.012, "high": [0.006, 0.013, 0.011, 0.004], "sweep": 0.008, "color": "b8a37c", "tip": "e4d6b0"}, {"from": 0.004, "to": -0.044, "high": [0.006, 0.013, 0.013, 0.012, 0.004], "sweep": 0.012, "color": "b8a37c", "tip": "e4d6b0"}],
	"under": [{"from": -0.004, "to": -0.044, "high": [0.005, 0.010, 0.010, 0.009, 0.003], "sweep": 0.011, "color": "c9b78e"}],
	"tail": {"long": 0.036, "wide": 0.020, "fork": -1.0, "color": "b8a37c", "tip": "8a7655"},
	"side": [Vector3(0.0168, -0.001, 0.042), Vector3(0.036, -0.005, 0.022), 0.013, "c9b78e", "ece2c4"],
	"low_fin": [Vector3(0, -0.0145, 0.050), Vector3(0, -0.0215, 0.030), 0.006, "c9b78e", "ece2c4"],
	"marks": [{"bar": [0.036, 0.036], "wide": 0.0100, "color": "5f4d37", "from": 0.35, "to": 0.93}, {"bar": [0.015, 0.015], "wide": 0.0100, "color": "5f4d37", "from": 0.35, "to": 0.93}, {"bar": [-0.007, -0.007], "wide": 0.0100, "color": "5f4d37", "from": 0.35, "to": 0.93}, {"bar": [-0.029, -0.029], "wide": 0.0100, "color": "5f4d37", "from": 0.35, "to": 0.93}, {"bar": [-0.051, -0.051], "wide": 0.0100, "color": "5f4d37", "from": 0.35, "to": 0.93}, {"rows": [[-0.12, -0.056, 0.036, 6]], "long": 0.0058, "tall": 0.17, "color": "6d5a40"}, {"rows": [[-0.05, 0.052, 0.078, 4], [-0.35, 0.050, 0.074, 4]], "long": 0.0018, "tall": 0.07, "color": "f2ead2"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.7}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
