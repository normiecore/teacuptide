extends RefCounted
## Bands of night blue and white, yellow fins, and the manners of a librarian.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "blue_devil",
	"name": "Eastern blue devil",
	"back": "24398c",
	"main": "2f4db0",
	"low": "5a78c8",
	"iris": "e8ddb0",
	"eye": Vector3(0.0128, 0.0125, 0.068),
	"size": 0.0060,
	"mouth": 0.0052, "lip": "5a78c8",
	"lips": Vector3(0, -0.006, 0.0985),
	"hull": [[-0.070, 0.0130, -0.0130, 0.0052], [-0.052, 0.0175, -0.0175, 0.0084], [-0.018, 0.0270, -0.0260, 0.0140], [0.016, 0.0325, -0.0305, 0.0172], [0.046, 0.0290, -0.0285, 0.0174], [0.070, 0.0205, -0.0230, 0.0152], [0.087, 0.0110, -0.0165, 0.0118], [0.099, 0.0000, -0.0105, 0.0062]],
	"top": [{"from": 0.044, "to": -0.052, "high": [0.006, 0.013, 0.013, 0.014, 0.016, 0.024, 0.036, 0.010], "steps": 14, "sweep": 0.024, "color": "2f4db0", "tip": "a8c4f0"}],
	"under": [{"from": -0.006, "to": -0.050, "high": [0.006, 0.014, 0.022, 0.034, 0.008], "steps": 10, "sweep": 0.024, "color": "2f4db0", "tip": "a8c4f0"}],
	"tail": {"long": 0.050, "wide": 0.030, "fork": -1.0, "color": "f0c93c", "tip": "f8e48a"},
	"side": [Vector3(0.0166, -0.004, 0.042), Vector3(0.033, -0.008, 0.018), 0.012, "f0c93c", "f8e48a"],
	"low_fin": [Vector3(0, -0.029, 0.034), Vector3(0, -0.054, 0.006), 0.007, "24398c", "a8c4f0"],
	"marks": [{"bar": [0.046, 0.042], "wide": 0.0085, "color": "eef3f6", "from": -0.8, "to": 0.93}, {"bar": [0.020, 0.014], "wide": 0.0085, "color": "eef3f6", "from": -0.8, "to": 0.93}, {"bar": [-0.008, -0.014], "wide": 0.0085, "color": "eef3f6", "from": -0.8, "to": 0.93}, {"bar": [-0.036, -0.042], "wide": 0.0085, "color": "eef3f6", "from": -0.8, "to": 0.93}, {"rows": [[0.2, 0.060, 0.082, 3], [-0.25, 0.058, 0.080, 3]], "long": 0.0022, "tall": 0.08, "color": "9ec0f4"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.6}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
