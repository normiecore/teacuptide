extends RefCounted
## Red all over with gold edges to its scales, and an eye made for very little light.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "nannygai",
	"name": "Nannygai",
	"back": "c23a26",
	"main": "e8684a",
	"low": "f3c1a6",
	"iris": "e2442c",
	"eye": Vector3(0.0136, 0.0085, 0.070),
	"size": 0.0098,
	"lip": "d8583e",
	"mouth": 0.0050,
	"lips": Vector3(0, -0.0045, 0.1000),
	"hull": [[-0.078, 0.0070, -0.0070, 0.0036], [-0.056, 0.0110, -0.0110, 0.0062], [-0.020, 0.0275, -0.0260, 0.0125], [0.018, 0.0350, -0.0325, 0.0165], [0.050, 0.0310, -0.0300, 0.0170], [0.076, 0.0200, -0.0225, 0.0140], [0.092, 0.0095, -0.0155, 0.0102], [0.101, 0.0010, -0.0100, 0.0058]],
	"top": [{"from": 0.036, "to": -0.050, "high": [0.006, 0.013, 0.016, 0.017, 0.022, 0.021, 0.012, 0.004], "sweep": 0.012, "color": "d8452c", "tip": "f07a4c"}],
	"under": [{"from": -0.008, "to": -0.052, "high": [0.006, 0.017, 0.016, 0.009, 0.003], "sweep": 0.012, "color": "e05a38", "tip": "f28a5a"}],
	"tail": {"long": 0.052, "wide": 0.044, "fork": 0.9, "color": "d8452c", "tip": "f07a4c"},
	"side": [Vector3(0.0158, -0.006, 0.042), Vector3(0.0285, -0.012, 0.014), 0.008, "f0a584", "f8d0b0"],
	"low_fin": [Vector3(0, -0.031, 0.038), Vector3(0, -0.050, 0.014), 0.008, "e0573a", "f08a60"],
	"marks": [{"stripe": [[-0.060, 0.62], [0.0, 0.66], [0.046, 0.58]], "wide": 0.055, "color": "f2b25a"}, {"stripe": [[-0.064, 0.38], [0.0, 0.42], [0.050, 0.36]], "wide": 0.055, "color": "f2b25a"}, {"stripe": [[-0.066, 0.12], [0.0, 0.16], [0.050, 0.12]], "wide": 0.055, "color": "f4bd6c"}, {"stripe": [[-0.066, -0.14], [0.0, -0.12], [0.046, -0.12]], "wide": 0.055, "color": "f6c980"}, {"stripe": [[-0.062, -0.38], [0.0, -0.38], [0.040, -0.36]], "wide": 0.055, "color": "f8d798"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.9}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
