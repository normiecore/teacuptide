class_name TouchSounds
## What a thing at home sounds like when it is touched, and when somebody sits down in it. Whatever isn't named here sounds
## of what it is made of (Hands.matter), or its use makes a sound of its own, as a bell does.

## Id to a sound, its pitch and how loud. A few answer with a sound nothing else has, so that a room can be told by ear.
const TOUCHED := {
	# Drawers, doors and lids.
	"cabinet": ["drawer", 1.0, 0.6], "dresser": ["drawer", 0.92, 0.6], "writing_box": ["drawer", 1.15, 0.5], "old_case": ["lid", 0.8, 0.6], "captains_chest": ["lid", 0.75, 0.5],
	"pantry": ["jar", 0.95, 0.55], "spark_jar": ["jar", 1.15, 0.5], "candle_jars": ["jar", 1.2, 0.4], "big_teapot": ["lid", 0.9, 0.6],
	"tea_box": ["lid", 0.95, 0.5], "tune_box": ["lid", 1.35, 0.4], "soap": ["place", 1.4, 0.3], "tile_island": ["place", 1.2, 0.4],
	# Dishes.
	"tea_dresser": ["cup", 1.0, 0.5], "tea_tray": ["cup", 1.08, 0.5], "plate_rack": ["bowl", 1.12, 0.5], "dining_table": ["bowl", 1.05, 0.45], "tiled_table": ["bowl", 1.0, 0.45], "round_table": ["bowl", 1.12, 0.45], "long_dining_table": ["bowl", 0.98, 0.45], "dish_cupboard": ["bowl", 1.2, 0.5], "kitchen_counter": ["bowl", 0.95, 0.5],
	"clay_bowl": ["bowl", 0.9, 0.5], "clay_plate": ["bowl", 1.2, 0.5], "mending_tray": ["clink", 1.0, 0.6], "bottle_tree": ["clink", 0.85, 0.6],
	# Clay and glass.
	"pot": ["place_clay", 1.0, 0.45], "clay_pot": ["place_clay", 1.06, 0.45], "clay_vase": ["place_clay", 1.18, 0.45], "bouquet": ["rustle", 1.2, 0.5], "clay_nest": ["place_clay", 0.94, 0.45], "clay_great_jar": ["place_clay", 0.7, 0.55],
	"clay_cup": ["cup", 1.0, 0.5], "clay_jug": ["place_clay", 1.24, 0.4], "clay_jar": ["lid", 1.1, 0.5], "clay_teapot": ["lid", 1.25, 0.45],
	"flower_stand": ["place_clay", 1.25, 0.4], "potters_wheel": ["clay", 1.0, 0.5], "glasshouse": ["clink", 0.7, 0.5], "large_glasshouse": ["clink", 0.62, 0.5], "glass_garden": ["clink", 1.3, 0.35], "hanging_garden": ["creak", 1.1, 0.4], "glasshouse_frame": ["clink", 0.78, 0.5],
	"pot_lamp": ["place_clay", 1.12, 0.4], "coloured_window": ["clink", 1.05, 0.5],
	"sail_boat": ["creak", 0.8, 0.7],
	# From the sea.
	"washed_bottle": ["clink", 0.95, 0.5], "washed_jar": ["jar", 1.1, 0.4], "washed_tin": ["lid", 1.2, 0.5], "diver_helmet": ["lid", 0.7, 0.6], "copper_kettle": ["lid", 1.0, 0.5], "ship_lamp": ["lid", 0.9, 0.4],
	"clockwork_crab": ["tap", 1.3, 0.5], "diver_boots": ["place", 0.8, 0.5], "sea_globe": ["clink", 1.1, 0.4], "musical_box": ["lid", 1.3, 0.4], "weather_glass": ["clink", 0.8, 0.4], "concertina": ["cloth", 0.8, 0.5], "ship_compass": ["clink", 1.2, 0.3], "washed_radio": ["tap", 1.1, 0.4],
	# Baskets and what is woven.
	"sewing_basket": ["basket", 1.0, 0.6], "knitting_basket": ["basket", 0.94, 0.6], "peg_basket": ["basket", 1.1, 0.6], "reed_nest": ["basket", 0.85, 0.6],
	"loom": ["weave", 1.0, 0.8], "fruit_garland": ["rustle", 1.15, 0.8],
	# Cloth, rope and paper.
	"bed": ["cloth", 0.9, 0.7], "canopy_bed": ["cloth", 0.86, 0.7], "scarecrow": ["cloth", 1.05, 0.7], "parasol": ["flap", 0.95, 0.8], "tarp_shelter": ["flap", 0.85, 0.8], "bunting": ["flap", 1.15, 0.7],
	"flag": ["flap", 1.0, 0.8], "pinwheel": ["flap", 1.35, 0.6], "rope_swing": ["rope", 1.0, 0.6], "swing_bench": ["rope", 0.94, 0.6], "rope_walk": ["rope", 0.86, 0.7], "net_bed": ["rope", 0.8, 0.6], "hanging_bridge": ["rope", 1.1, 0.6], "awning": ["flap", 0.8, 0.8], "drying_rack": ["rope", 1.15, 0.5], "hammock": ["rope", 0.92, 0.6],
	"hanging_chair": ["rope", 1.05, 0.6], "bookcase": ["page", 0.95, 0.9], "map_table": ["page", 0.9, 0.9],
	# Workshop and garden.
	"workbench": ["sand_wood", 1.0, 0.9], "storehouse": ["knock", 0.9, 0.5], "saw_bench": ["creak", 1.1, 0.6], "kiln": ["place_clay", 0.8, 0.5], "water_wheel": ["creak", 0.85, 0.5], "pergola": ["rustle", 1.0, 0.9], "easel": ["brush", 1.0, 0.9], "beehive": ["hum", 1.0, 1.0], "barrow": ["creak", 0.9, 0.8], "bark_hollow": ["knock", 0.8, 0.6],
	"feeder": ["scoop", 1.25, 0.5], "leaf_heap": ["rustle", 0.85, 0.9], "trellis": ["rustle", 1.08, 0.9], "arbour": ["rustle", 0.92, 0.9], "hedge": ["rustle", 1.0, 1.0],
	# Sand.
	"sandcastle": ["pat", 0.95, 0.5], "small_sandcastle": ["pat", 1.05, 0.5], "sandpit": ["pat", 0.9, 0.5],
	# Whatever lies in a heap.
	"loose_pile": ["knock", 1.05, 0.5],
}
## Sitting or lying down, once the player has got there.
const SAT := {"wood": ["creak", 1.0, 0.7], "cloth": ["cloth", 0.9, 0.7]}
const SAT_IN := {
	"rocking_chair": ["creak", 0.85, 1.0], "little_boat": ["creak", 0.8, 0.9], "rope_swing": ["rope", 0.9, 0.7], "swing_bench": ["rope", 0.84, 0.7], "net_bed": ["rope", 0.78, 0.7], "hanging_bridge": ["rope", 0.96, 0.7], "hanging_chair": ["rope", 0.95, 0.7],
	"bath_house": ["water", 0.9, 0.7], "hammock": ["rope", 0.85, 0.7], "deck_chair": ["cloth", 1.05, 0.7], "bed": ["cloth", 0.85, 0.8], "canopy_bed": ["cloth", 0.82, 0.8],
}


static func touched(sound: Sound, id: String) -> bool:
	return _make(sound, TOUCHED.get(id, []))


static func sat(sound: Sound, id: String) -> void:
	_make(sound, SAT_IN.get(id, SAT.get(Hands.matter(id), [])))


static func _make(sound: Sound, one: Array) -> bool:
	if one.is_empty() or not sound.has(one[0]):
		return false
	sound.effect(one[0], one[1], one[2])
	return true
