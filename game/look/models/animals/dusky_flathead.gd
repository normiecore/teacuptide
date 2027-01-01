extends RefCounted
## A flat, brown, patient fish that was sand until a moment ago.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "dusky_flathead",
	"name": "Dusky flathead",
	"back": "8b7455",
	"main": "a58d68",
	"low": "f0e8d6",
	"iris": "cfae6e",
	"eye": Vector3(0.01, 0.01, 0.07),
	"size": 0.0046,
	"lip": "9a8260",
	"lips": Vector3(0, -0.004, 0.108),
	"line": 0.15,
	"hull": [[-0.082, 0.005, -0.005, 0.004], [-0.058, 0.0075, -0.007, 0.0075], [-0.015, 0.0115, -0.0095, 0.015], [0.022, 0.0135, -0.01, 0.0215], [0.05, 0.013, -0.0095, 0.0265], [0.078, 0.01, -0.008, 0.025], [0.097, 0.005, -0.0065, 0.0165], [0.11, 0.0, -0.005, 0.006]],
	"top": [{"from": 0.036, "to": 0.006, "high": [0.005, 0.019, 0.014, 0.004], "sweep": 0.01, "color": "9c8562", "tip": "6d583f"}, {"from": 0.0, "to": -0.066, "high": [0.012, 0.012, 0.01, 0.004], "sweep": 0.007, "color": "9c8562"}],
	"under": [{"from": -0.006, "to": -0.064, "high": [0.009, 0.009, 0.008, 0.003], "sweep": 0.007, "color": "d9cdb2"}],
	"tail": {"long": 0.034, "wide": 0.02, "fork": -1.0, "color": "b8a37c", "tip": "a08a66"},
	"side": [Vector3(0.022, -0.003, 0.036), Vector3(0.046, -0.004, 0.012), 0.014, "9c8562", "c2ad86"],
	"low_fin": [Vector3(0, -0.0095, 0.034), Vector3(0, -0.014, 0.004), 0.01, "c7b48e", "d8c8a6"],
	"marks": [{"mottle": 16, "seed": 5, "color": "6b5439", "large": 0.005}, {"mottle": 14, "seed": 9, "color": "d0bb93", "large": 0.0024}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.8}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])
	# The tail says which flathead it is: a dark blotch in the upper half, and blue along the bottom.
	a.on("spine_3")
	a.kit.ball(Vector3(0, 0.0075, -0.106), Vector3(0.0021, 0.0062, 0.0078), Color("2f2823"), 8, 5)
	a.kit.ball(Vector3(0, -0.0125, -0.104), Vector3(0.0021, 0.0042, 0.0095), Color("6f9cc4"), 8, 5)
	a.on("body")


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
