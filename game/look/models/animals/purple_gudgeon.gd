extends RefCounted
## A small brown gentleman, until the light falls on him sideways.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "purple_gudgeon",
	"name": "Purple-spotted gudgeon",
	"back": "7a5c40",
	"main": "a98760",
	"low": "e8d3a6",
	"iris": "d98a4a",
	"eye": Vector3(0.0118, 0.0105, 0.070),
	"size": 0.0056,
	"mouth": 0.0050, "lip": "b08a66",
	"lips": Vector3(0, -0.003, 0.0985),
	"hull": [[-0.074, 0.0110, -0.0110, 0.0052], [-0.054, 0.0140, -0.0140, 0.0080], [-0.018, 0.0200, -0.0185, 0.0128], [0.016, 0.0225, -0.0205, 0.0158], [0.046, 0.0205, -0.0195, 0.0166], [0.070, 0.0160, -0.0170, 0.0155], [0.087, 0.0095, -0.0130, 0.0125], [0.099, 0.0015, -0.0085, 0.0068]],
	"top": [{"from": 0.036, "to": 0.010, "high": [0.006, 0.015, 0.012, 0.004], "sweep": 0.009, "color": "b98f6a", "tip": "7f4fa8"}, {"from": 0.0, "to": -0.046, "high": [0.007, 0.017, 0.018, 0.015, 0.006], "sweep": 0.014, "color": "b98f6a", "tip": "7f4fa8"}],
	"under": [{"from": -0.008, "to": -0.046, "high": [0.006, 0.014, 0.015, 0.012, 0.004], "sweep": 0.013, "color": "b98f6a", "tip": "7f4fa8"}],
	"tail": {"long": 0.044, "wide": 0.027, "fork": -1.0, "color": "b98f6a", "tip": "8a62b0"},
	"side": [Vector3(0.0152, -0.002, 0.044), Vector3(0.030, -0.004, 0.022), 0.012, "d2b083", "ead6ac"],
	"low_fin": [Vector3(0, -0.019, 0.044), Vector3(0, -0.030, 0.026), 0.006, "d2b083", "ead6ac"],
	"marks": [{"spots": [[-0.05, 0.1, 0.0085, 0.42], [-0.028, 0.1, 0.0090, 0.36], [-0.004, 0.12, 0.0092, 0.34], [0.020, 0.14, 0.0080, 0.30]], "color": "4f4a6a"}, {"rows": [[0.5, -0.054, 0.034, 9], [-0.22, -0.054, 0.034, 9]], "long": 0.0026, "tall": 0.09, "color": "7c4fc0"}, {"rows": [[0.28, -0.048, 0.03, 8], [-0.42, -0.048, 0.03, 8]], "long": 0.0022, "tall": 0.08, "color": "c8452f"}, {"stripe": [[0.044, -0.1], [0.064, 0.02]], "wide": 0.10, "color": "b0402c"}, {"stripe": [[0.044, -0.34], [0.066, -0.20]], "wide": 0.10, "color": "b0402c"}, {"stripe": [[0.044, -0.58], [0.068, -0.44]], "wide": 0.10, "color": "b0402c"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.8}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
