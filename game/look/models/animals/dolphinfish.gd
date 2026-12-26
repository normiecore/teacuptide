extends RefCounted
## Blue and green and gold all at once, with a tall forehead and one long fin from there to the tail.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "dolphinfish",
	"name": "Dolphinfish",
	"back": "1f8fa0",
	"main": "7cc06a",
	"low": "f2d24e",
	"iris": "f6e6a0",
	"eye": Vector3(0.0092, 0.001, 0.076),
	"size": 0.0046,
	"lip": "b8c46a",
	"lips": Vector3(0, -0.0085, 0.100),
	"line": 0.42,
	"hull": [[-0.088, 0.0042, -0.0042, 0.0034], [-0.066, 0.0085, -0.0085, 0.0050], [-0.026, 0.0165, -0.0170, 0.0090], [0.014, 0.0235, -0.0225, 0.0118], [0.050, 0.0295, -0.0240, 0.0125], [0.076, 0.0290, -0.0210, 0.0110], [0.093, 0.0190, -0.0160, 0.0080], [0.102, 0.0050, -0.0110, 0.0044]],
	"top": [{"from": 0.082, "to": -0.078, "high": [0.004, 0.019, 0.021, 0.019, 0.017, 0.014, 0.012, 0.010, 0.007, 0.004], "sweep": 0.010, "color": "1d6fae", "tip": "2f9fc0"}],
	"under": [{"from": -0.004, "to": -0.078, "high": [0.003, 0.009, 0.007, 0.006, 0.005, 0.003], "sweep": 0.008, "color": "cfcf5a"}],
	"tail": {"long": 0.060, "wide": 0.054, "fork": 1.0, "color": "e8cf4a", "tip": "c9b23e"},
	"side": [Vector3(0.0112, -0.006, 0.046), Vector3(0.0215, -0.015, 0.018), 0.006, "7fb9c4", "d9dc80"],
	"low_fin": [Vector3(0, -0.021, 0.040), Vector3(0, -0.036, 0.012), 0.006, "3f8fa6", "e0d06a"],
	"marks": [{"mottle": 26, "seed": 5, "large": 0.0016, "color": "2a7fb4"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.45, "gait": "swim", "wave": 0.17, "beat": 1.6, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
