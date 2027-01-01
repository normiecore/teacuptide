extends RefCounted
## As long as two people, a third of it sail and a good part of the rest bill.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "sailfish",
	"name": "Sailfish",
	"back": "1d3f78",
	"main": "7f9fc0",
	"low": "f4f5f2",
	"iris": "cfd8dc",
	"eye": Vector3(0.0072, 0.002, 0.056),
	"size": 0.0032,
	"lip": "5f7a94",
	"lips": Vector3(0, -0.0045, 0.072),
	"mouth": 0.0022,
	"line": 0.18,
	"rings": 22,
	"hull": [[-0.084, 0.0034, -0.0034, 0.0030], [-0.062, 0.0070, -0.0070, 0.0050], [-0.024, 0.0125, -0.0130, 0.0085], [0.014, 0.0160, -0.0160, 0.0108], [0.042, 0.0150, -0.0150, 0.0104], [0.060, 0.0105, -0.0110, 0.0080], [0.074, 0.0050, -0.0060, 0.0044], [0.090, 0.0018, -0.0016, 0.0018], [0.128, 0.0006, -0.0006, 0.0007]],
	"top": [{"from": 0.046, "to": -0.050, "high": [0.012, 0.034, 0.046, 0.052, 0.054, 0.052, 0.046, 0.036, 0.022, 0.008], "sweep": 0.008, "color": "23509a", "tip": "3a74bc"}, {"from": -0.058, "to": -0.072, "high": [0.003, 0.006, 0.003], "sweep": 0.006, "color": "23509a"}],
	"under": [{"from": -0.030, "to": -0.050, "high": [0.003, 0.012, 0.004], "sweep": 0.008, "color": "a9bccb"}, {"from": -0.058, "to": -0.072, "high": [0.003, 0.006, 0.003], "sweep": 0.006, "color": "7f95aa"}],
	"tail": {"long": 0.048, "wide": 0.056, "fork": 1.0, "color": "24447a", "tip": "1b3560"},
	"side": [Vector3(0.0100, -0.006, 0.036), Vector3(0.0190, -0.020, 0.008), 0.0045, "2d4f86", "4a6fa4"],
	"low_fin": [Vector3(0, -0.014, 0.036), Vector3(0, -0.036, -0.010), 0.0022, "2d4f86", "2d4f86"],
	"marks": [{"bar": [0.034, 0.030], "wide": 0.0035, "color": "a8cbe4", "from": -0.4, "to": 0.7}, {"bar": [0.018, 0.014], "wide": 0.0035, "color": "a8cbe4", "from": -0.4, "to": 0.7}, {"bar": [0.002, -0.002], "wide": 0.0035, "color": "a8cbe4", "from": -0.4, "to": 0.7}, {"bar": [-0.014, -0.018], "wide": 0.0035, "color": "a8cbe4", "from": -0.4, "to": 0.7}, {"bar": [-0.030, -0.034], "wide": 0.003, "color": "a8cbe4", "from": -0.4, "to": 0.7}],
}]
const ABOUT := {"size": 0.26, "coat": "scale", "speed": 0.6, "gait": "swim", "wave": 0.17, "beat": 1.8, "swims": true, "reach": 0.4, "bends": 0.9}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])
	# Dark spots over the sail.
	for each: Array in [[0.026, 0.55], [0.020, 0.30], [0.010, 0.72], [0.004, 0.42], [-0.006, 0.66], [-0.010, 0.28], [-0.018, 0.50], [-0.026, 0.72], [-0.032, 0.36], [-0.040, 0.55]]:
		a.on("body" if each[0] > 0.012 else "spine_1" if each[0] > -0.030 else "spine_2")
		var top: float = Kit.Reef._at(KINDS[kind].hull, each[0]).x
		a.kit.ball(Vector3(0, top + 0.050 * each[1] * (1.0 - absf(each[0]) * 6.0), each[0] - 0.006), Vector3(0.0021, 0.0020, 0.0020), Color("10234a"), 6, 4)
	a.on("body")


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
