extends RefCounted
## Not a salmon. Long, quick and speckled, and always one of hundreds.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "australian_salmon",
	"name": "Australian salmon",
	"back": "46707a",
	"main": "c9d5d2",
	"low": "f6f6ee",
	"iris": "e0c878",
	"eye": Vector3(0.0102, 0.005, 0.074),
	"size": 0.0050,
	"lip": "bcc8c4",
	"lips": Vector3(0, -0.005, 0.1015),
	"hull": [[-0.08, 0.0062, -0.0062, 0.0036], [-0.06, 0.0095, -0.0095, 0.0060], [-0.024, 0.0205, -0.0205, 0.0118], [0.014, 0.0265, -0.0265, 0.0150], [0.046, 0.0245, -0.0255, 0.0148], [0.072, 0.0165, -0.0200, 0.0120], [0.09, 0.0075, -0.0135, 0.0085], [0.102, -0.001, -0.0085, 0.0044]],
	"top": [{"from": 0.038, "to": -0.058, "high": [0.004, 0.017, 0.013, 0.008, 0.007, 0.007, 0.006, 0.003], "sweep": 0.010, "color": "7f999c", "tip": "2f3f46"}],
	"under": [{"from": -0.018, "to": -0.056, "high": [0.004, 0.012, 0.008, 0.006, 0.003], "sweep": 0.010, "color": "c9d5d2"}],
	"tail": {"long": 0.050, "wide": 0.044, "fork": 0.8, "color": "7f999c", "tip": "2f3f46"},
	"side": [Vector3(0.0142, -0.006, 0.046), Vector3(0.027, -0.013, 0.012), 0.008, "f0c93c", "f6dc72"],
	"low_fin": [Vector3(0, -0.025, 0.034), Vector3(0, -0.037, 0.014), 0.006, "dfe5e0", "f0f2ec"],
	"marks": [{"rows": [[0.62, -0.05, 0.05, 11], [0.42, -0.045, 0.045, 9], [0.8, -0.03, 0.045, 7]], "long": 0.0024, "tall": 0.07, "color": "b59a45"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.1}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
