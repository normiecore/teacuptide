extends RefCounted
## Dark as wet slate on top, white below, with two pairs of wings and the lower half of its tail the longer one.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "flying_fish",
	"name": "Flying fish",
	"back": "24406e",
	"main": "a9c3d8",
	"low": "f8f8f4",
	"iris": "e6e2c8",
	"eye": Vector3(0.0098, 0.003, 0.080),
	"size": 0.0066,
	"lip": "8fa6b8",
	"lips": Vector3(0, -0.0015, 0.105),
	"line": 0.20,
	"hull": [[-0.076, 0.0055, -0.0055, 0.0042], [-0.056, 0.0085, -0.0085, 0.0060], [-0.020, 0.0135, -0.0150, 0.0108], [0.020, 0.0160, -0.0180, 0.0138], [0.055, 0.0155, -0.0170, 0.0138], [0.080, 0.0125, -0.0130, 0.0112], [0.096, 0.0080, -0.0085, 0.0080], [0.106, 0.0020, -0.0045, 0.0040]],
	"top": [{"from": -0.028, "to": -0.066, "high": [0.004, 0.014, 0.009, 0.004], "sweep": 0.012, "color": "7f98ae"}],
	"under": [{"from": -0.036, "to": -0.066, "high": [0.003, 0.009, 0.004], "sweep": 0.010, "color": "dfe8ea"}],
	"tail": {"long": 0.052, "wide": 0.038, "fork": 0.9, "color": "7f98ae", "tip": "4f6c8c"},
	"side": [Vector3(0.0130, 0.007, 0.052), Vector3(0.0980, 0.022, -0.012), 0.022, "3d5f92", "e6eef2"],
	"low_fin": [Vector3(0, -0.013, -0.014), Vector3(0, -0.020, -0.046), 0.009, "c9d8e0", "eef3f4"],
	"marks": [{"stripe": [[-0.070, 0.10], [-0.01, 0.16], [0.05, 0.14], [0.075, 0.08]], "wide": 0.10, "color": "dfe9ee"}],
}]
const ABOUT := {"size": 0.18, "coat": "scale", "speed": 0.5, "gait": "swim", "wave": 0.17, "beat": 2.0, "swims": true, "reach": 0.4, "bends": 0.9}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
