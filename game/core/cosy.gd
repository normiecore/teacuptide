class_name Cosy
extends RefCounted
## What an animal likes about a room: things to lie down on, and things to lie down beside. play/kin.gd takes them there in
## the rooms that are drawn, and play/housemates.gd in a hut or a cottage. Nothing here is saved.

const MOST := 2  ## So many are in one room at a time. A hut is small, and has one.
const NIGHT := ["dusk", "night"]

## Where on a thing somebody lies down, measured from its middle, the best place first.
const ON := {
	"small_rug": [Vector3(0, 0.055, 0)], "large_rug": [Vector3(0.9, 0.055, 0.8), Vector3(-0.9, 0.055, 0.8), Vector3(0, 0.055, -0.6)],
	"small_woven_rug": [Vector3(0, 0.04, 0)], "large_woven_rug": [Vector3(0.9, 0.04, 0.8), Vector3(-0.9, 0.04, 0.8), Vector3(0, 0.04, -0.6)],
	"small_round_rug": [Vector3(0, 0.05, 0)], "large_round_rug": [Vector3(0.7, 0.05, 0.7), Vector3(-0.7, 0.05, 0.7), Vector3(0, 0.05, -0.8)],
	"short_mat": [Vector3(0.45, 0.04, 0.0)], "longest_mat": [Vector3(0.5, 0.04, 0.0), Vector3(1.5, 0.04, 0.0)],
	"wide_bed": [Vector3(0.45, 0.53, -0.40), Vector3(0.45, 0.53, 0.40)], "wide_bed_roll": [Vector3(0.40, 0.15, -0.40), Vector3(0.40, 0.15, 0.40)],
	"long_sofa": [Vector3(0.82, 0.45, 0.08), Vector3(-0.82, 0.45, 0.08), Vector3(0, 0.45, 0.08)],
	"rug": [Vector3(0.5, 0.055, 0.35), Vector3(-0.5, 0.055, 0.35)], "woven_rug": [Vector3(0.5, 0.04, 0.35), Vector3(-0.5, 0.04, 0.35)],
	"round_rug": [Vector3(0.45, 0.05, 0.45), Vector3(-0.45, 0.05, 0.45)], "patchwork": [Vector3(0.5, 0.08, 0.5), Vector3(-0.5, 0.08, -0.5)],
	"picnic_blanket": [Vector3(0.5, 0.05, 0.5), Vector3(-0.5, 0.05, -0.5)], "long_mat": [Vector3(0.0, 0.04, 0.0), Vector3(1.0, 0.04, 0.0)],
	"canopy_bed": [Vector3(0.45, 0.53, 0.0)], "bed": [Vector3(0.45, 0.53, 0.0)], "bed_roll": [Vector3(0.40, 0.15, 0.0)], "armchair": [Vector3(0, 0.45, 0.08)],
	"sofa": [Vector3(0.4, 0.45, 0.08), Vector3(-0.4, 0.45, 0.08)], "button_couch": [Vector3(0.4, 0.45, 0.08), Vector3(-0.3, 0.45, 0.08)], "hoop_chair": [Vector3(0, 0.45, 0.04)],
	"bath_house": [Vector3(0.0, 0.20, 0.56), Vector3(-0.66, 0.20, 0.34), Vector3(0.66, 0.20, 0.34)],  # In the water, in the evening. Nobody goes there on their own from a room.
	"floor_cushion": [Vector3(0, 0.22, 0)], "patchwork_cushion": [Vector3(0, 0.23, 0)],
}
const WARM := ["stove"]  ## Only while they are lit.
const WATER := ["tin_bath", "water_bowl", "fish_bowl", "clay_bowl", "clay_fountain"]

const UP := {"dining_chair": 0.45, "hoop_chair": 0.45, "log_stool": 0.47, "armchair": 0.45}  ## How high somebody sits who eats at a table.

## Who prefers what, the best first. Anybody else goes by the first line.
const USUAL := ["warm", "bed", "sofa", "armchair", "floor_cushion", "patchwork_cushion", "rug"]
const LIKES := {"water_dragon": ["warm", "rug"], "tree_frog": ["water", "floor_cushion", "patchwork_cushion", "rug"]}


static func is_flat(id: String) -> bool:
	return ON.has(id) and (ON[id][0] as Vector3).y < 0.1


## How much an animal of this kind likes a thing, 0 for not at all.
static func liking(animal: String, thing: Dictionary, sim: Sim) -> int:
	var likes: Array = LIKES.get(animal, USUAL)
	var what := "rug" if is_flat(thing.id) else ("bed" if Sizes.kind(thing.id) in ["bed_roll", "canopy_bed"] else Sizes.kind(thing.id))
	if thing.id in WARM:
		what = "warm" if sim.is_on(thing) else ""
	elif thing.id in WATER:
		what = "water"
	return likes.size() - likes.find(what) if what in likes else 0


## What it would go to now, or {}. `room` is the tiles it may be on, and `but` the things that are taken, both {key: true}.
## `pick` is from 0 to 1: usually the best, now and then the next, so that it isn't always in the same place.
static func choose(sim: Sim, animal: String, room: Dictionary, but: Dictionary, pick: float) -> Dictionary:
	var can := []
	for thing: Dictionary in sim.state.home.items:
		if room.has(Sim.tile_of(thing)) and not but.has(int(thing.uid)):
			var much := liking(animal, thing, sim)
			if much > 0 and not Blankets.on(sim, int(thing.uid)).is_empty():
				much += Blankets.LIKED
			if much > 0:
				can.append([much, int(thing.uid), thing])
	if can.is_empty():
		return {}
	can.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or a[0] == b[0] and a[1] < b[1])
	return can[mini(int(pick * pick * can.size()), can.size() - 1)][2]


## Seconds it stays. It is longer after dark.
static func stay(light: String, chance: float, soft := false) -> float:
	return lerpf(45.0, 90.0, chance) * (2.0 if light in NIGHT else 1.0) * (2.0 if soft else 1.0)


## How many there is room for, and one more where a bunch of soft leaves hangs.
static func most(level: String, soft := false) -> int:
	return (1 if level == "room_hut" else MOST) + int(soft)
