extends RefCounted
## Yellow, armoured and round, with a small lamp on each side of its chin.
## Drawn by look/fish_kit.gd from these numbers.

const FROM := ["reef_fish", "res://look/fish_kit.gd"]
const Kit := preload("res://look/fish_kit.gd")
const KINDS := [{
	"id": "pineapplefish",
	"name": "Pineapplefish",
	"back": "e0aa2c",
	"main": "f0c743",
	"low": "f7de86",
	"iris": "f3e3b0",
	"eye": Vector3(0.0148, 0.013, 0.068),
	"size": 0.0074,
	"mouth": 0.0046, "lip": "3f3a30",
	"lips": Vector3(0, -0.0135, 0.0955),
	"hull": [[-0.066, 0.008, -0.008, 0.0045], [-0.052, 0.014, -0.014, 0.0085], [-0.026, 0.036, -0.036, 0.0185], [0.006, 0.0475, -0.046, 0.0235], [0.038, 0.0445, -0.0425, 0.0235], [0.064, 0.0325, -0.034, 0.02], [0.084, 0.0165, -0.0255, 0.0148], [0.097, 0.0, -0.017, 0.0075]],
	"top": [{"from": 0.032, "to": -0.002, "high": [0.016, 0.02, 0.022, 0.01], "sweep": 0.014, "color": "e8bd48", "tip": "fff0c0"}, {"from": -0.014, "to": -0.046, "high": [0.005, 0.014, 0.011, 0.003], "sweep": 0.009, "color": "f3d982"}],
	"under": [{"from": -0.016, "to": -0.046, "high": [0.005, 0.013, 0.01, 0.003], "sweep": 0.009, "color": "f3d982"}],
	"tail": {"long": 0.034, "wide": 0.022, "fork": 0.15, "color": "f3d982", "tip": "e0aa2c"},
	"side": [Vector3(0.0225, -0.008, 0.036), Vector3(0.036, -0.012, 0.014), 0.009, "f3d982", "fbeebc"],
	"low_fin": [Vector3(0, -0.042, 0.026), Vector3(0, -0.062, 0.004), 0.005, "fff0c0", "e8bd48"],
	"marks": [{"bar": [0.048, 0.048], "wide": 0.0024, "color": "33302a", "from": -0.86, "to": 0.9}, {"bar": [0.034, 0.034], "wide": 0.0024, "color": "33302a", "from": -0.86, "to": 0.9}, {"bar": [0.020, 0.020], "wide": 0.0024, "color": "33302a", "from": -0.86, "to": 0.9}, {"bar": [0.006, 0.006], "wide": 0.0024, "color": "33302a", "from": -0.86, "to": 0.9}, {"bar": [-0.008, -0.008], "wide": 0.0024, "color": "33302a", "from": -0.86, "to": 0.9}, {"bar": [-0.022, -0.022], "wide": 0.0024, "color": "33302a", "from": -0.86, "to": 0.9}, {"bar": [-0.036, -0.036], "wide": 0.0024, "color": "33302a", "from": -0.86, "to": 0.9}, {"stripe": [[-0.05, 0.66], [0.0, 0.66], [0.056, 0.66]], "wide": 0.055, "color": "33302a"}, {"stripe": [[-0.05, 0.36], [0.0, 0.36], [0.056, 0.36]], "wide": 0.055, "color": "33302a"}, {"stripe": [[-0.05, 0.06], [0.0, 0.06], [0.056, 0.06]], "wide": 0.055, "color": "33302a"}, {"stripe": [[-0.05, -0.24], [0.0, -0.24], [0.056, -0.24]], "wide": 0.055, "color": "33302a"}, {"stripe": [[-0.05, -0.54], [0.0, -0.54], [0.056, -0.54]], "wide": 0.055, "color": "33302a"}, {"spots": [[0.0815, -0.72, 0.0052, 0.17]], "color": "ff9a4a"}, {"spots": [[0.0815, -0.72, 0.0032, 0.11]], "color": "a8fff0"}],
}]
const ABOUT := {"size": 0.22, "coat": "scale", "speed": 0.4, "gait": "swim", "wave": 0.17, "beat": 1.4, "swims": true, "reach": 0.4, "bends": 0.5}


static func build(a: Animal, kind: int) -> void:
	Kit.build(a, KINDS[kind])


static func act(a: Animal, what: String, t: float) -> void:
	Kit.act(a, what, t)
