extends RefCounted
## Green all the way along, with an orange head that is always about to say something.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "green_moray",
	"name": "Green moray",
	"back": "6f7a34",
	"main": "93994a",
	"low": "b7b468",
	"head": "c98a45",
	"iris": "f0e2b0",
	"eye": Vector3(0.0062, 0.0062, 0.084),
	"size": 0.0034,
	"mouth": 0.005, "lip": "cf9450",
	"lips": Vector3(0, -0.002, 0.104),
	"bends": 8,
	"rings": 28,
	"hull": [[-0.2, 0.004, -0.004, 0.0012], [-0.17, 0.0092, -0.008, 0.003], [-0.11, 0.0128, -0.0112, 0.0062], [-0.04, 0.0148, -0.0132, 0.009], [0.02, 0.0162, -0.0142, 0.0104], [0.052, 0.0165, -0.0138, 0.0106], [0.076, 0.0125, -0.0105, 0.009], [0.094, 0.0065, -0.0078, 0.0062], [0.106, 0.0008, -0.0048, 0.003]],
	"top": [{"from": 0.05, "to": -0.196, "high": [0.002, 0.007, 0.009, 0.0095, 0.0095, 0.009, 0.008, 0.005], "sweep": 0.004, "steps": 16, "color": "7d8638", "tip": "a9ab55"}],
	"under": [{"from": -0.03, "to": -0.196, "high": [0.002, 0.005, 0.006, 0.006, 0.006, 0.004], "sweep": 0.004, "steps": 12, "color": "a3a455"}],
	"tail": {"long": 0.012, "wide": 0.008, "fork": -1.0, "color": "7d8638"},
	"side": [Vector3(0.0092, -0.001, 0.056), Vector3(0.0098, -0.001, 0.052), 0.0012, "7a5a2c", "7a5a2c"],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.9}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
