extends RefCounted
## As long as somebody lying down, with a stripe of brass from the eye to the tail.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "yellowtail_kingfish",
	"name": "Yellowtail kingfish",
	"back": "2f5f7c",
	"main": "bfd2d6",
	"low": "f7f7f0",
	"iris": "d9c98a",
	"eye": Vector3(0.0102, 0.003, 0.074),
	"size": 0.0042,
	"lip": "b4c4c4",
	"lips": Vector3(0, -0.0045, 0.105),
	"hull": [[-0.084, 0.0050, -0.0050, 0.0042], [-0.066, 0.0072, -0.0072, 0.0058], [-0.026, 0.0190, -0.0195, 0.0125], [0.012, 0.0250, -0.0255, 0.0165], [0.046, 0.0225, -0.0245, 0.0162], [0.074, 0.0150, -0.0190, 0.0132], [0.092, 0.0075, -0.0135, 0.0095], [0.106, -0.0005, -0.0085, 0.0046]],
	"top": [{"from": 0.034, "to": 0.014, "high": [0.003, 0.007, 0.006, 0.002], "sweep": 0.008, "color": "5a7f8c"}, {"from": 0.008, "to": -0.068, "high": [0.005, 0.017, 0.009, 0.007, 0.006, 0.005, 0.003], "sweep": 0.014, "color": "d2b440"}],
	"under": [{"from": -0.016, "to": -0.068, "high": [0.004, 0.012, 0.008, 0.006, 0.005, 0.003], "sweep": 0.012, "color": "e0c552"}],
	"tail": {"long": 0.056, "wide": 0.052, "fork": 1.0, "color": "e6c238", "tip": "cfa42a"},
	"side": [Vector3(0.0155, -0.008, 0.046), Vector3(0.0255, -0.017, 0.020), 0.006, "dcc873", "eddf9c"],
	"low_fin": [Vector3(0, -0.024, 0.036), Vector3(0, -0.037, 0.016), 0.006, "e0d08a", "efe6b8"],
	"marks": [{"stripe": [[-0.078, 0.06], [-0.02, 0.22], [0.03, 0.26], [0.068, 0.16]], "wide": 0.17, "color": "d8b23a"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
