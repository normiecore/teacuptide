extends RefCounted
## Red-brown, thick-lipped, and usually sitting down.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "red_morwong",
	"name": "Red morwong",
	"back": "7c4a3a",
	"main": "a87058",
	"low": "f6f2ea",
	"iris": "e0b05a",
	"eye": Vector3(0.0118, 0.0165, 0.066),
	"size": 0.0054,
	"mouth": 0.0056, "lip": "e2ab92",
	"lips": Vector3(0, -0.0125, 0.0985),
	"hull": [[-0.076, 0.008, -0.008, 0.0042], [-0.056, 0.0115, -0.0115, 0.0066], [-0.022, 0.0235, -0.021, 0.012], [0.014, 0.04, -0.027, 0.0165], [0.042, 0.045, -0.0285, 0.0172], [0.066, 0.034, -0.0265, 0.0148], [0.086, 0.0155, -0.0225, 0.0115], [0.099, -0.002, -0.0175, 0.0066]],
	"top": [{"from": 0.044, "to": -0.058, "high": [0.006, 0.016, 0.022, 0.017, 0.013, 0.012, 0.011, 0.009, 0.004], "sweep": 0.011, "color": "94594a", "tip": "6e4034"}],
	"under": [{"from": -0.02, "to": -0.05, "high": [0.005, 0.018, 0.011, 0.003], "sweep": 0.013, "color": "b8674a", "tip": "8e4636"}],
	"tail": {"long": 0.044, "wide": 0.036, "fork": 0.7, "color": "a5664f", "tip": "6e4034"},
	"side": [Vector3(0.0165, -0.016, 0.042), Vector3(0.032, -0.036, 0.012), 0.011, "cf8464", "e8b79a"],
	"low_fin": [Vector3(0, -0.027, 0.022), Vector3(0, -0.041, 0.002), 0.008, "b8674a", "8e4636"],
	"marks": [{"bar": [-0.022, -0.030], "wide": 0.008, "color": "d8b49e", "from": -0.2, "to": 0.9}, {"bar": [-0.048, -0.052], "wide": 0.008, "color": "d8b49e", "from": -0.2, "to": 0.9}, {"bar": [0.0, -0.008], "wide": 0.006, "color": "c79a82", "from": -0.1, "to": 0.9}, {"spots": [[0.046, -0.50, 0.0040, 0.16]], "color": "4a2c26"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.8}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])
	# Two pairs of small horns: one before the eyes and one on the snout.
	for s: float in [-1.0, 1.0]:
		a.kit.ball(Vector3(s * 0.0085, 0.0225, 0.0755), Vector3(0.0022, 0.0042, 0.0026), Color("8a5a48"), 6, 4)
		a.kit.ball(Vector3(s * 0.0042, -0.0035, 0.0965), Vector3(0.0018, 0.0030, 0.0020), Color("8a5a48"), 6, 4)


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
