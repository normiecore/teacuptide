extends RefCounted
## A deep silver plate of a fish, with yellow fins below and strong opinions about oysters.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "yellowfin_bream",
	"name": "Yellowfin bream",
	"back": "8d9079",
	"main": "cfd0bd",
	"low": "f3f0e2",
	"iris": "d9b64f",
	"eye": Vector3(0.0135, 0.012, 0.068),
	"size": 0.0062,
	"lip": "c9b9a0",
	"lips": Vector3(0, -0.0095, 0.099),
	"hull": [[-0.072, 0.0085, -0.0085, 0.004], [-0.054, 0.0125, -0.0125, 0.0065], [-0.022, 0.031, -0.027, 0.0135], [0.015, 0.043, -0.031, 0.018], [0.045, 0.04, -0.03, 0.018], [0.072, 0.0265, -0.025, 0.015], [0.089, 0.0145, -0.0205, 0.0118], [0.1, 0.001, -0.0135, 0.0062]],
	"top": [{"from": 0.044, "to": -0.056, "high": [0.005, 0.017, 0.018, 0.015, 0.013, 0.013, 0.011, 0.004], "sweep": 0.012, "color": "a9a88e", "tip": "77765f"}],
	"under": [{"from": -0.014, "to": -0.052, "high": [0.005, 0.019, 0.014, 0.01, 0.003], "sweep": 0.013, "color": "edc843"}],
	"tail": {"long": 0.042, "wide": 0.037, "fork": 0.55, "color": "c9b85a", "tip": "5f5b45"},
	"side": [Vector3(0.0172, -0.008, 0.04), Vector3(0.031, -0.014, 0.004), 0.009, "e2d59a", "f0e7bb"],
	"low_fin": [Vector3(0, -0.029, 0.034), Vector3(0, -0.045, 0.012), 0.008, "edc843", "f3d565"],
	"marks": [{"rows": [[0.55, -0.045, 0.04, 9], [0.28, -0.05, 0.04, 10], [0.02, -0.05, 0.036, 9], [-0.24, -0.045, 0.03, 8]], "long": 0.003, "tall": 0.022, "color": "a7a892"}, {"spots": [[0.041, -0.10, 0.0038, 0.11]], "color": "4a473d"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
