extends RefCounted
## Striped like a deckchair, with two tall sails on its back.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "old_wife",
	"name": "Old wife",
	"back": "e2dcc8",
	"main": "efe9d8",
	"low": "f6f2e6",
	"iris": "b98f5a",
	"eye": Vector3(0.011, 0.009, 0.066),
	"size": 0.006,
	"lip": "8f8478",
	"lips": Vector3(0, -0.0105, 0.104),
	"hull": [[-0.068, 0.0095, -0.0095, 0.0036], [-0.052, 0.014, -0.014, 0.0056], [-0.022, 0.041, -0.036, 0.011], [0.01, 0.0535, -0.043, 0.0145], [0.038, 0.045, -0.04, 0.015], [0.062, 0.0265, -0.031, 0.0128], [0.08, 0.0095, -0.022, 0.0088], [0.096, -0.003, -0.0155, 0.0055], [0.105, -0.007, -0.0135, 0.003]],
	"top": [{"from": 0.032, "to": 0.004, "high": [0.01, 0.05, 0.026, 0.008], "sweep": 0.012, "color": "5a4a42", "tip": "3a3032"}, {"from": 0.0, "to": -0.05, "high": [0.052, 0.03, 0.016, 0.01, 0.004], "sweep": 0.026, "color": "d9cdb4", "tip": "a4866c"}],
	"under": [{"from": -0.006, "to": -0.05, "high": [0.036, 0.024, 0.014, 0.008, 0.004], "sweep": 0.022, "color": "d9cdb4", "tip": "a4866c"}],
	"tail": {"long": 0.036, "wide": 0.03, "fork": 0.4, "color": "e3d9c2", "tip": "c9b79a"},
	"side": [Vector3(0.0142, -0.012, 0.038), Vector3(0.026, -0.016, 0.01), 0.008, "e8dfca", "f2ecdc"],
	"low_fin": [Vector3(0, -0.04, 0.034), Vector3(0, -0.07, 0.004), 0.012, "4a3d3a", "2f282c"],
	"marks": [{"bar": [0.058, 0.066], "wide": 0.007, "color": "2f282c", "from": -0.7, "to": 1.0}, {"bar": [0.044, 0.04], "wide": 0.003, "color": "4a3d3a"}, {"bar": [0.026, 0.026], "wide": 0.014, "color": "2f282c"}, {"bar": [0.006, 0.006], "wide": 0.0035, "color": "4a3d3a"}, {"bar": [-0.013, -0.016], "wide": 0.012, "color": "2f282c"}, {"bar": [-0.032, -0.034], "wide": 0.004, "color": "4a3d3a"}, {"bar": [-0.052, -0.052], "wide": 0.007, "color": "2f282c"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 1.0}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
