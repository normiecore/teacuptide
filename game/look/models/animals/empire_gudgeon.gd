extends RefCounted
## The size of a finger, and dressed for an occasion in red and black.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "empire_gudgeon",
	"name": "Empire gudgeon",
	"back": "7a4a34",
	"main": "d8552e",
	"low": "ee7a3a",
	"iris": "e2b45a",
	"eye": Vector3(0.0118, 0.0105, 0.07),
	"size": 0.0062,
	"lip": "c06a45",
	"lips": Vector3(0, -0.004, 0.099),
	"line": 0.55,
	"hull": [[-0.072, 0.0125, -0.0125, 0.0045], [-0.05, 0.0165, -0.0165, 0.007], [-0.015, 0.0225, -0.0225, 0.0115], [0.02, 0.0255, -0.0245, 0.015], [0.048, 0.025, -0.0225, 0.0158], [0.074, 0.0205, -0.017, 0.014], [0.091, 0.011, -0.011, 0.0095], [0.101, 0.001, -0.0055, 0.0045]],
	"top": [{"from": 0.032, "to": 0.006, "high": [0.009, 0.024, 0.02, 0.006], "sweep": 0.012, "color": "d8653a", "tip": "2b2733"}, {"from": 0.0, "to": -0.05, "high": [0.014, 0.022, 0.024, 0.022, 0.008], "sweep": 0.014, "color": "d8653a", "tip": "2b2733"}],
	"under": [{"from": -0.004, "to": -0.048, "high": [0.012, 0.019, 0.021, 0.019, 0.007], "sweep": 0.014, "color": "d8653a", "tip": "2b2733"}],
	"tail": {"long": 0.04, "wide": 0.027, "fork": -1.0, "color": "c98a5f", "tip": "a56a48"},
	"side": [Vector3(0.015, -0.002, 0.044), Vector3(0.03, -0.004, 0.018), 0.01, "e2a273", "f0c79c"],
	"low_fin": [Vector3(0, -0.023, 0.04), Vector3(0, -0.038, 0.022), 0.005, "d8653a", "e89a6a"],
	"marks": [{"spots": [[0.046, 0.24, 0.0048, 0.17]], "color": "26222c"}, {"stripe": [[-0.066, 0.34], [0, 0.42], [0.034, 0.44]], "wide": 0.1, "color": "4f7fa0"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
