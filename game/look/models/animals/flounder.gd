extends RefCounted
## A plate that watches you. Both eyes have come round to the top.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "flounder",
	"name": "Smalltooth flounder",
	"back": "8d7650",
	"main": "9b8359",
	"low": "f2ecdc",
	"iris": "d6b46a",
	"eye": Vector3(0.0085, 0.0095, 0.07),
	"size": 0.0052,
	"mouth": 0.0034, "lip": "a48c62",
	"lips": Vector3(0, 0.0, 0.0975),
	"line": 0.1,
	"hull": [[-0.075, 0.0035, -0.0035, 0.009], [-0.055, 0.0055, -0.005, 0.018], [-0.02, 0.0085, -0.007, 0.04], [0.015, 0.0098, -0.0078, 0.047], [0.045, 0.0095, -0.0075, 0.041], [0.07, 0.008, -0.0068, 0.027], [0.088, 0.0052, -0.005, 0.0145], [0.099, 0.0015, -0.003, 0.0055]],
	"tail": {"long": 0.036, "wide": 0.006, "fork": -1.0, "color": "a48c62"},
	"side": [Vector3(0.018, 0.0085, 0.036), Vector3(0.026, 0.017, 0.014), 0.005, "b39a6c", "cdb88c"],
	"marks": [{"mottle": 20, "seed": 8, "color": "6f5a3a", "large": 0.005}, {"spots": [[0.018, 0.72, 0.008, 0.16], [-0.022, 0.74, 0.007, 0.16]], "color": "e6d6a8"}, {"spots": [[0.018, 0.72, 0.005, 0.1], [-0.022, 0.74, 0.0044, 0.1]], "color": "3f3022"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.35}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])
	# Down the middle: a dark blotch where the line along it straightens, and one more ringed spot towards the tail.
	var hull: Array = KINDS[kind].hull
	for each: Array in [[0.026, 0.0052, "4a3925"], [-0.040, 0.0062, "e6d6a8"], [-0.040, 0.0038, "3f3022"]]:
		var high: float = Kit.Reef._at(hull, each[0]).x
		a.kit.ball(Vector3(0, high, each[0]), Vector3(each[1], 0.0014 if each[1] > 0.006 else 0.0018, each[1]), Color(each[2]), 9, 4)
	# The long fin on either edge, and a tail that lies flat like the rest.
	var frill := func(_v: float, h: float) -> Color: return Color("a48c62").lerp(Color("cdb88c"), h)
	for s: float in [-1.0, 1.0]:
		var foot := []
		var edge := []
		for at: Array in [[0.074, 0.022, 0.004], [0.045, 0.039, 0.014], [0.012, 0.045, 0.019], [-0.022, 0.037, 0.018], [-0.052, 0.018, 0.013], [-0.07, 0.010, 0.004]]:
			foot.append(Vector3(s * at[1], 0.0, at[0]))
			edge.append(Vector3(s * (at[1] + at[2]), -0.001, at[0] - 0.006))
		Kit.Reef._fin(a.kit, foot, edge, 12, frill, 0.0024, Vector3.UP)
	Kit.Reef._fin(a.kit, [Vector3(-0.008, 0, -0.07), Vector3(0, 0, -0.068), Vector3(0.008, 0, -0.07)], [Vector3(-0.022, 0, -0.1), Vector3(-0.012, 0, -0.112), Vector3(0, 0, -0.116), Vector3(0.012, 0, -0.112), Vector3(0.022, 0, -0.1)], 8, frill, 0.0024, Vector3.UP)


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
