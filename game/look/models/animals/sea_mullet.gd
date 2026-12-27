extends RefCounted
## A silver torpedo with a blunt nose and a very small mouth, mostly seen in midair.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "sea_mullet",
	"name": "Sea mullet",
	"back": "6c7f82",
	"main": "c3cbc6",
	"low": "f2f1e8",
	"iris": "cdb878",
	"eye": Vector3(0.0135, 0.004, 0.074),
	"size": 0.0056,
	"lip": "b9b3a4",
	"lips": Vector3(0, -0.004, 0.099),
	"hull": [[-0.08, 0.008, -0.008, 0.0042], [-0.055, 0.012, -0.012, 0.0075], [-0.015, 0.0195, -0.0205, 0.014], [0.025, 0.0215, -0.0225, 0.0165], [0.055, 0.019, -0.0205, 0.0165], [0.08, 0.013, -0.016, 0.0145], [0.093, 0.007, -0.011, 0.0105], [0.101, 0.001, -0.006, 0.005]],
	"top": [{"from": 0.018, "to": 0.0, "high": [0.006, 0.019, 0.011, 0.003], "sweep": 0.009, "color": "8c9896"}, {"from": -0.026, "to": -0.048, "high": [0.006, 0.016, 0.01, 0.003], "sweep": 0.011, "color": "8c9896"}],
	"under": [{"from": -0.024, "to": -0.05, "high": [0.006, 0.016, 0.01, 0.003], "sweep": 0.011, "color": "d3d3c2"}],
	"tail": {"long": 0.042, "wide": 0.034, "fork": 0.62, "color": "84928f", "tip": "5c6b6a"},
	"side": [Vector3(0.0165, 0.003, 0.044), Vector3(0.03, 0.004, 0.018), 0.008, "a3aca6", "c2c8bf"],
	"low_fin": [Vector3(0, -0.021, 0.02), Vector3(0, -0.032, 0.004), 0.006, "ece6d2", "ece6d2"],
	"marks": [{"stripe": [[-0.072, 0.42], [0, 0.44], [0.042, 0.44]], "wide": 0.05, "color": "8b9b9b"}, {"stripe": [[-0.072, 0.22], [0, 0.24], [0.042, 0.24]], "wide": 0.05, "color": "8b9b9b"}, {"stripe": [[-0.072, 0.02], [0, 0.04], [0.042, 0.04]], "wide": 0.05, "color": "8b9b9b"}, {"stripe": [[-0.072, -0.18], [0, -0.16], [0.042, -0.16]], "wide": 0.05, "color": "8b9b9b"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
