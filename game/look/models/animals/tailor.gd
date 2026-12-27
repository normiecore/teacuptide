extends RefCounted
## Sea green above and silver below, with a jaw that means what it says.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "tailor",
	"name": "Tailor",
	"back": "4f8078",
	"main": "b9cfc9",
	"low": "f3f3ea",
	"iris": "d8c98a",
	"eye": Vector3(0.0112, 0.006, 0.073),
	"size": 0.0052,
	"lip": "9fb5ae",
	"lips": Vector3(0, -0.006, 0.104),
	"hull": [[-0.08, 0.0065, -0.0065, 0.0035], [-0.056, 0.0105, -0.0105, 0.006], [-0.015, 0.0215, -0.0215, 0.012], [0.025, 0.0255, -0.025, 0.0148], [0.055, 0.0225, -0.0225, 0.0145], [0.08, 0.0145, -0.0175, 0.0115], [0.096, 0.0078, -0.0140, 0.0090], [0.105, 0.001, -0.0105, 0.0052]],
	"top": [{"from": 0.032, "to": 0.008, "high": [0.005, 0.012, 0.009, 0.003], "sweep": 0.006, "color": "7fa39b"}, {"from": 0.004, "to": -0.062, "high": [0.01, 0.02, 0.01, 0.007, 0.004], "sweep": 0.016, "color": "7fa39b", "tip": "52756f"}],
	"under": [{"from": -0.004, "to": -0.062, "high": [0.008, 0.018, 0.01, 0.007, 0.004], "sweep": 0.016, "color": "c9d6cd"}],
	"tail": {"long": 0.046, "wide": 0.037, "fork": 0.72, "color": "8a9f80", "tip": "4a625a"},
	"side": [Vector3(0.014, -0.003, 0.04), Vector3(0.026, -0.007, 0.014), 0.008, "a9c0b4", "c9d8cc"],
	"low_fin": [Vector3(0, -0.022, 0.034), Vector3(0, -0.033, 0.018), 0.006, "eef0e4", "eef0e4"],
	"marks": [{"spots": [[0.041, 0.0, 0.003, 0.16]], "color": "2f4a48"}, {"stripe": [[-0.075, 0.03], [0, 0.08], [0.045, 0.16]], "wide": 0.045, "color": "6f958c"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
