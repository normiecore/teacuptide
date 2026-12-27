extends RefCounted
## Grey, neat and barred, with a small mouth for a large amount of weed.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "luderick",
	"name": "Luderick",
	"back": "6d777c",
	"main": "a3adb0",
	"low": "e4e6e0",
	"iris": "c9b77a",
	"eye": Vector3(0.0128, 0.008, 0.071),
	"size": 0.0054,
	"mouth": 0.0036, "lip": "b0b4b0",
	"lips": Vector3(0, -0.0065, 0.1),
	"hull": [[-0.074, 0.0095, -0.0095, 0.0045], [-0.054, 0.0145, -0.0145, 0.0072], [-0.022, 0.03, -0.03, 0.0138], [0.014, 0.038, -0.0355, 0.0175], [0.044, 0.0345, -0.033, 0.0172], [0.07, 0.024, -0.026, 0.0145], [0.088, 0.013, -0.018, 0.011], [0.1, 0.001, -0.0105, 0.0058]],
	"top": [{"from": 0.044, "to": -0.056, "high": [0.004, 0.012, 0.013, 0.012, 0.012, 0.013, 0.011, 0.004], "sweep": 0.011, "color": "7f898c", "tip": "5b6266"}],
	"under": [{"from": -0.016, "to": -0.054, "high": [0.005, 0.014, 0.012, 0.009, 0.003], "sweep": 0.011, "color": "8d9698", "tip": "5b6266"}],
	"tail": {"long": 0.042, "wide": 0.034, "fork": 0.3, "color": "8d9698", "tip": "5b6266"},
	"side": [Vector3(0.0168, -0.006, 0.04), Vector3(0.03, -0.012, 0.014), 0.008, "a3adb0", "c6ccca"],
	"low_fin": [Vector3(0, -0.032, 0.03), Vector3(0, -0.046, 0.008), 0.008, "8d9698", "6d777c"],
	"marks": [{"bar": [0.044, 0.044], "wide": 0.0036, "color": "5b6266", "from": -0.35, "to": 0.93}, {"bar": [0.033, 0.033], "wide": 0.0036, "color": "5b6266", "from": -0.35, "to": 0.93}, {"bar": [0.023, 0.023], "wide": 0.0036, "color": "5b6266", "from": -0.35, "to": 0.93}, {"bar": [0.012, 0.012], "wide": 0.0036, "color": "5b6266", "from": -0.35, "to": 0.93}, {"bar": [0.002, 0.002], "wide": 0.0036, "color": "5b6266", "from": -0.35, "to": 0.93}, {"bar": [-0.009, -0.009], "wide": 0.0036, "color": "5b6266", "from": -0.35, "to": 0.93}, {"bar": [-0.019, -0.019], "wide": 0.0036, "color": "5b6266", "from": -0.35, "to": 0.93}, {"bar": [-0.030, -0.030], "wide": 0.0036, "color": "5b6266", "from": -0.35, "to": 0.93}, {"bar": [-0.040, -0.040], "wide": 0.0036, "color": "5b6266", "from": -0.35, "to": 0.93}, {"bar": [-0.051, -0.051], "wide": 0.0036, "color": "5b6266", "from": -0.35, "to": 0.93}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
