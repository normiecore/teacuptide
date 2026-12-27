extends RefCounted
## Olive and bronze, solid, and always about to do something.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "australian_bass",
	"name": "Australian bass",
	"back": "59643f",
	"main": "a3a272",
	"low": "ece4c4",
	"iris": "c98f45",
	"eye": Vector3(0.013, 0.0095, 0.071),
	"size": 0.0056,
	"lip": "8f8c66",
	"lips": Vector3(0, -0.007, 0.1025),
	"hull": [[-0.074, 0.0095, -0.0095, 0.0042], [-0.054, 0.013, -0.013, 0.007], [-0.02, 0.027, -0.0245, 0.0135], [0.015, 0.0345, -0.0285, 0.0175], [0.045, 0.031, -0.027, 0.0178], [0.074, 0.0195, -0.0215, 0.015], [0.092, 0.0108, -0.0172, 0.0118], [0.103, 0.0005, -0.0120, 0.0062]],
	"top": [{"from": 0.036, "to": -0.008, "high": [0.005, 0.018, 0.019, 0.013, 0.005], "sweep": 0.011, "color": "7f8259", "tip": "4a4f36"}, {"from": -0.01, "to": -0.052, "high": [0.009, 0.019, 0.014, 0.004], "sweep": 0.012, "color": "7f8259"}],
	"under": [{"from": -0.016, "to": -0.05, "high": [0.006, 0.018, 0.014, 0.004], "sweep": 0.012, "color": "96905f", "tip": "e9e3cf"}],
	"tail": {"long": 0.04, "wide": 0.034, "fork": 0.42, "color": "7d7d55", "tip": "565a3d"},
	"side": [Vector3(0.017, -0.005, 0.042), Vector3(0.031, -0.009, 0.012), 0.009, "b9b486", "d0cda4"],
	"low_fin": [Vector3(0, -0.027, 0.034), Vector3(0, -0.04, 0.014), 0.007, "b5ab7a", "eee8d4"],
	"marks": [{"rows": [[0.58, -0.045, 0.038, 9], [0.32, -0.052, 0.04, 10], [0.06, -0.05, 0.04, 10], [-0.2, -0.046, 0.034, 9]], "long": 0.0026, "tall": 0.045, "color": "757a50"}, {"spots": [[0.052, 0.22, 0.0036, 0.14]], "color": "4a4c34"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
