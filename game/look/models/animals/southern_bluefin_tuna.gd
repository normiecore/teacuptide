extends RefCounted
## Longer than most people, dark blue above and silver below, with a row of small yellow fins down to the tail.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "southern_bluefin_tuna",
	"name": "Southern bluefin tuna",
	"back": "173a66",
	"main": "9fb6c4",
	"low": "f1f4f1",
	"iris": "d6dde0",
	"eye": Vector3(0.0125, 0.0015, 0.073),
	"size": 0.0042,
	"lip": "6d8596",
	"lips": Vector3(0, -0.0055, 0.1035),
	"line": 0.30,
	"rings": 20,
	"hull": [[-0.086, 0.0034, -0.0034, 0.0044], [-0.070, 0.0060, -0.0060, 0.0056], [-0.036, 0.0200, -0.0195, 0.0140], [0.006, 0.0305, -0.0300, 0.0215], [0.044, 0.0275, -0.0280, 0.0210], [0.074, 0.0165, -0.0195, 0.0150], [0.093, 0.0065, -0.0125, 0.0092], [0.105, -0.0010, -0.0085, 0.0044]],
	"top": [{"from": 0.036, "to": 0.004, "high": [0.018, 0.015, 0.009, 0.004], "sweep": 0.008, "color": "2c5480"}, {"from": -0.002, "to": -0.020, "high": [0.004, 0.024, 0.003], "sweep": 0.022, "color": "6f8a8e", "tip": "d9b93c"},
		{"from": -0.030, "to": -0.036, "high": [0.001, 0.0065, 0.001], "sweep": 0.010, "color": "efc534"}, {"from": -0.042, "to": -0.048, "high": [0.001, 0.0060, 0.001], "sweep": 0.010, "color": "efc534"}, {"from": -0.054, "to": -0.060, "high": [0.001, 0.0052, 0.001], "sweep": 0.010, "color": "efc534"}, {"from": -0.065, "to": -0.071, "high": [0.001, 0.0044, 0.001], "sweep": 0.010, "color": "efc534"}],
	"under": [{"from": -0.008, "to": -0.026, "high": [0.004, 0.023, 0.003], "sweep": 0.022, "color": "b9c4c2", "tip": "d9c56a"},
		{"from": -0.035, "to": -0.041, "high": [0.001, 0.0060, 0.001], "sweep": 0.010, "color": "efc534"}, {"from": -0.047, "to": -0.053, "high": [0.001, 0.0054, 0.001], "sweep": 0.010, "color": "efc534"}, {"from": -0.059, "to": -0.065, "high": [0.001, 0.0046, 0.001], "sweep": 0.010, "color": "efc534"}],
	"tail": {"long": 0.044, "wide": 0.058, "fork": 1.0, "color": "33547a", "tip": "8d8f58"},
	"side": [Vector3(0.0205, -0.003, 0.044), Vector3(0.0330, -0.009, 0.008), 0.0055, "2c5480", "3d6690"],
	"low_fin": [Vector3(0, -0.0275, 0.040), Vector3(0, -0.041, 0.018), 0.005, "9fb0b8", "c5cfd0"],
	"marks": [{"stripe": [[-0.086, 0.0], [-0.076, 0.0], [-0.064, 0.0]], "wide": 0.55, "color": "f0c63a", "steps": 5}, {"rows": [[-0.42, -0.040, 0.046, 10], [-0.60, -0.030, 0.044, 9]], "long": 0.0020, "tall": 0.045, "color": "fbfcf7"}],
}]
const ABOUT := {"size": 0.24, "coat": "scale", "speed": 0.6, "gait": "swim", "wave": 0.17, "beat": 1.9, "swims": true, "reach": 0.4, "bends": 0.7}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
