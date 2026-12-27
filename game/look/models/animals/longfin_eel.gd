extends RefCounted
## A long olive thought, going round a rock.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "longfin_eel",
	"name": "Longfin eel",
	"back": "5c5a3a",
	"main": "857f52",
	"low": "d8cfa4",
	"iris": "c9a35a",
	"eye": Vector3(0.0058, 0.0048, 0.082),
	"size": 0.0034,
	"lip": "8a8058",
	"lips": Vector3(0, -0.0025, 0.103),
	"bends": 8,
	"rings": 28,
	"hull": [[-0.2, 0.002, -0.002, 0.001], [-0.17, 0.0052, -0.0048, 0.0026], [-0.11, 0.0088, -0.0082, 0.0058], [-0.04, 0.0108, -0.0102, 0.0084], [0.02, 0.0116, -0.011, 0.0094], [0.055, 0.0108, -0.0106, 0.0094], [0.08, 0.008, -0.0088, 0.0078], [0.096, 0.0038, -0.0064, 0.0056], [0.105, 0.0, -0.004, 0.0026]],
	"top": [{"from": 0.018, "to": -0.196, "high": [0.002, 0.006, 0.0075, 0.008, 0.008, 0.008, 0.007, 0.005], "sweep": 0.004, "steps": 16, "color": "6b6642"}],
	"under": [{"from": -0.05, "to": -0.196, "high": [0.002, 0.006, 0.007, 0.007, 0.006, 0.005], "sweep": 0.004, "steps": 12, "color": "a59b6a"}],
	"tail": {"long": 0.014, "wide": 0.008, "fork": -1.0, "color": "6b6642"},
	"side": [Vector3(0.0092, -0.001, 0.056), Vector3(0.019, -0.001, 0.04), 0.006, "8f8757", "b0a673"],
	"marks": [{"mottle": 30, "seed": 4, "color": "47452c", "large": 0.0055}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.5, "bends": 1.9}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
