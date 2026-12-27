extends RefCounted
## Every scale catches the light separately, and it has one red spot, like a wax seal.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "rainbowfish",
	"name": "Rainbowfish",
	"back": "7c8a5c",
	"main": "8fc0c4",
	"low": "f2e3bd",
	"iris": "e6d79a",
	"eye": Vector3(0.0112, 0.006, 0.074),
	"size": 0.0066,
	"lip": "b9c0a4",
	"lips": Vector3(0, 0.0005, 0.099),
	"hull": [[-0.072, 0.009, -0.009, 0.0038], [-0.052, 0.014, -0.015, 0.006], [-0.018, 0.027, -0.03, 0.0105], [0.015, 0.032, -0.0345, 0.013], [0.044, 0.0265, -0.0295, 0.0132], [0.07, 0.0165, -0.0195, 0.0115], [0.088, 0.0085, -0.0105, 0.008], [0.1, 0.003, -0.003, 0.004]],
	"top": [{"from": 0.018, "to": 0.002, "high": [0.006, 0.019, 0.014, 0.004], "sweep": 0.01, "color": "d9c07a", "tip": "c4432f"}, {"from": -0.002, "to": -0.052, "high": [0.012, 0.015, 0.016, 0.018, 0.006], "sweep": 0.012, "color": "d9c07a", "tip": "c4432f"}],
	"under": [{"from": 0.012, "to": -0.052, "high": [0.009, 0.015, 0.016, 0.017, 0.019, 0.006], "sweep": 0.012, "color": "d9c07a", "tip": "c4432f"}],
	"tail": {"long": 0.038, "wide": 0.029, "fork": 0.42, "color": "e0b069", "tip": "c4553a"},
	"side": [Vector3(0.0132, 0.0, 0.048), Vector3(0.025, 0.001, 0.022), 0.007, "dfe0c4", "eef0de"],
	"low_fin": [Vector3(0, -0.031, 0.026), Vector3(0, -0.041, 0.01), 0.006, "e6cf96", "d98a5a"],
	"marks": [{"stripe": [[-0.066, 0.56], [0, 0.5800000000000001], [0.044, 0.6000000000000001]], "wide": 0.055, "color": "cf6a3f"}, {"stripe": [[-0.066, 0.3], [0, 0.32], [0.044, 0.33999999999999997]], "wide": 0.055, "color": "cf6a3f"}, {"stripe": [[-0.066, -0.2], [0, -0.18000000000000002], [0.044, -0.16]], "wide": 0.055, "color": "cf6a3f"}, {"stripe": [[-0.066, -0.44], [0, -0.42], [0.044, -0.4]], "wide": 0.055, "color": "cf6a3f"}, {"stripe": [[-0.068, 0.04], [0, 0.07], [0.046, 0.1]], "wide": 0.11, "color": "35606e"}, {"spots": [[0.06, 0.2, 0.0046, 0.19]], "color": "d3392c"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
