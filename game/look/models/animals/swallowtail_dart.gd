extends RefCounted
## A bright silver oval, with fins like drawn bows and a few dark spots along its side.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "swallowtail_dart",
	"name": "Swallowtail dart",
	"back": "6f93a6",
	"main": "d9e2e0",
	"low": "f7f5ea",
	"iris": "c9c3a0",
	"eye": Vector3(0.0118, 0.006, 0.072),
	"size": 0.0055,
	"lip": "cfd2c8",
	"lips": Vector3(0, -0.005, 0.0965),
	"hull": [[-0.078, 0.005, -0.005, 0.003], [-0.058, 0.0095, -0.0095, 0.0048], [-0.025, 0.029, -0.028, 0.0105], [0.012, 0.0375, -0.037, 0.014], [0.045, 0.0335, -0.0335, 0.0145], [0.072, 0.023, -0.0235, 0.0125], [0.089, 0.011, -0.0145, 0.0085], [0.098, 0.0, -0.0085, 0.004]],
	"top": [{"from": 0.018, "to": -0.06, "high": [0.01, 0.046, 0.014, 0.008, 0.006, 0.004], "sweep": 0.026, "color": "8ea7b0", "tip": "4d6470"}],
	"under": [{"from": 0.006, "to": -0.06, "high": [0.01, 0.044, 0.014, 0.008, 0.006, 0.004], "sweep": 0.026, "color": "cfd6cf", "tip": "5d7480"}],
	"tail": {"long": 0.064, "wide": 0.05, "fork": 0.92, "color": "8aa0a8", "tip": "475c68"},
	"side": [Vector3(0.014, -0.004, 0.044), Vector3(0.027, -0.01, 0.016), 0.009, "dcdcc4", "f0ecd8"],
	"low_fin": [Vector3(0, -0.032, 0.036), Vector3(0, -0.042, 0.02), 0.005, "f3efe0", "f3efe0"],
	"marks": [{"spots": [[0.034, 0.25, 0.0036, 0.1], [0.019, 0.24, 0.0041, 0.11], [0.004, 0.22, 0.0042, 0.11], [-0.012, 0.19, 0.0038, 0.11], [-0.027, 0.16, 0.0033, 0.12], [-0.041, 0.13, 0.0026, 0.14]], "color": "3f4b52"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
