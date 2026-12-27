extends RefCounted
## Long as a doorstep and bronze as a bell, with a row of pearls along its side.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "mulloway",
	"name": "Mulloway",
	"back": "7d7a62",
	"main": "c3bda4",
	"low": "efe9da",
	"iris": "caa766",
	"eye": Vector3(0.0118, 0.0085, 0.073),
	"size": 0.0048,
	"lip": "b9a68e",
	"lips": Vector3(0, -0.0065, 0.1035),
	"hull": [[-0.08, 0.008, -0.008, 0.004], [-0.056, 0.011, -0.011, 0.0065], [-0.015, 0.022, -0.02, 0.0125], [0.025, 0.0275, -0.023, 0.0158], [0.055, 0.0255, -0.0215, 0.0152], [0.08, 0.017, -0.0185, 0.0125], [0.096, 0.0095, -0.0145, 0.0102], [0.105, 0.0015, -0.0100, 0.0060]],
	"top": [{"from": 0.042, "to": 0.006, "high": [0.006, 0.021, 0.017, 0.012, 0.004], "sweep": 0.01, "color": "9a917a"}, {"from": 0.004, "to": -0.066, "high": [0.007, 0.012, 0.012, 0.011, 0.007, 0.003], "sweep": 0.007, "color": "9a917a"}],
	"under": [{"from": -0.02, "to": -0.044, "high": [0.005, 0.015, 0.01, 0.003], "sweep": 0.012, "color": "b9a98c"}],
	"tail": {"long": 0.04, "wide": 0.026, "fork": -1.0, "color": "9d927a", "tip": "857a63"},
	"side": [Vector3(0.0148, -0.005, 0.042), Vector3(0.027, -0.01, 0.012), 0.009, "c0ab88", "d6c6a4"],
	"low_fin": [Vector3(0, -0.022, 0.036), Vector3(0, -0.036, 0.016), 0.006, "d0bd9a", "dccdae"],
	"marks": [{"rows": [[0.36, -0.06, 0.046, 12]], "long": 0.002, "tall": 0.055, "color": "fbf8ec"}, {"spots": [[0.043, -0.05, 0.0034, 0.15]], "color": "37322c"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.8}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
