class_name Tales
extends RefCounted
## The rules of the small stories: the odd sock, what the gull leaves, and three rare sights. Saved in state.tales.

const HOUR := 3600.0
const DAY := 86400.0
const ODD := ["k_spoon", "k_key", "k_button"]  ## What the gull leaves first, in this order. After that, something useful.
const FLOWERS := 5  ## Moonflowers in bloom before the sea answers them.
const ROUND := ["long_sand", "river_mouth", "green_pool", "grass_shoulder", "sounding_caves", "washing_cove"]  ## All of these have to be known first. What lies further in can wait.
const OTHER_AFTER := 14.0 * DAY


static func ensure(sim: Sim) -> void:
	of(sim)


static func of(sim: Sim) -> Dictionary:
	if not sim.state.has("tales"):
		sim.state.tales = {}
	sim.state.tales.merge({"sock": "", "sock_visit": 0, "sock_line": -1, "gull_visit": 0, "gull_news": null, "sung_utc": 0.0, "looked_walk": -1})
	return sim.state.tales


## Things that happen once at the start of a visit.
static func new_visit(sim: Sim, now: float) -> void:
	_gull(sim, now)


## The giant crab has come to another beach. Whoever hung the sock before setting off finds its fellow beside it.
static func landed(sim: Sim) -> void:
	if of(sim).sock == "hung":
		of(sim).sock_visit = mini(int(of(sim).sock_visit), int(sim.state.visit.number) - 1)


## Call about once a second while the game is open.
static func step(sim: Sim, now: float) -> void:
	if sim.ashore or now - float(sim.state.visit.started_utc) < 25.0:
		return
	if sim.is_walking():
		_other_shell(sim, now)
		return
	_flowers(sim, now)
	_song(sim, now)


# --- The sock ---------------------------------------------------------------------------------------------------------


## "" is still on the line in Washing Cove, then "held", "hung" at home, and "pair" once it has been found.
static func take_sock(sim: Sim) -> bool:
	if of(sim).sock != "":
		return false
	of(sim).sock = "held"
	sim.dirty = true
	return true


static func hang_sock(sim: Sim, line := -1) -> bool:
	if of(sim).sock != "held":
		return false
	of(sim).sock = "hung"
	of(sim).sock_visit = int(sim.state.visit.number)
	of(sim).sock_line = line
	sim.dirty = true
	return true


## How many hang on the line at home. The other one is there the next time you come. Once worn they are clothes like any others.
static func socks_at_home(sim: Sim) -> int:
	match of(sim).sock:
		"hung": return 2 if int(sim.state.visit.number) > int(of(sim).sock_visit) else 1
		"pair": return 0 if Wardrobe.has(sim, "odd_socks") else 2
	return 0


## The washing line here that they hang on, or any other here once that one is gone. {} while they hang behind another door.
static func line_of(sim: Sim) -> Dictionary:
	var own := func(i: Dictionary) -> bool: return Sizes.kind(i.id) == "washing_line" and int(i.uid) == int(of(sim).sock_line)
	var other := {}
	for item: Dictionary in sim.state.home.items:
		if own.call(item):
			return item
		if Sizes.kind(item.id) == "washing_line" and other.is_empty():
			other = item
	return {} if other.is_empty() or Rooms.items(sim).any(own) else other


static func find_pair(sim: Sim, now: float) -> bool:
	if of(sim).sock != "hung" or socks_at_home(sim) < 2:
		return false
	of(sim).sock = "pair"
	return sim.find_secret("s_sock", now)


## Takes the pair off the line and puts it on. From then on it is in the wardrobe.
static func wear_pair(sim: Sim, now: float) -> bool:
	if of(sim).sock != "pair" or Wardrobe.has(sim, "odd_socks"):
		return false
	Wardrobe.wear(sim, int(Wardrobe.find(sim, "odd_socks", now).uid), now)
	return true


# --- The gull ---------------------------------------------------------------------------------------------------------


## Once a visit it helps itself to one ripe fruit and pays for it. The plant bears again within hours, so nobody loses by it.
static func _gull(sim: Sim, now: float) -> void:
	var t := of(sim)
	if sim.creature_step("gull") != "settled" or int(t.gull_visit) == int(sim.state.visit.number):
		return
	for plant: Dictionary in sim.state.home.plants:
		if "fruit" in sim.content.plants.get(plant.id, {}).get("tags", []) and sim.has_gift(plant, now):
			t.gull_visit = int(sim.state.visit.number)
			plant.gift_ready_utc = now + minf(6.0, sim.content.plants[plant.id].bear_hours) * HOUR
			var odd: Array = ODD.filter(func(id: String) -> bool: return not Berg.has_keepsake(sim, id))
			var left: String = odd[0] if not odd.is_empty() else ["driftwood", "stone", "fibre"][sim.rng.randi() % 3]
			if odd.is_empty():
				sim.state.bag.materials[left] = int(sim.state.bag.materials.get(left, 0)) + 2
				sim.state.bag.material_sources[left] = "washing_cove"
			else:
				sim.state.bag.keepsakes.append(left)
				sim._event("found", left, now)
			t.gull_news = {"took": plant.id, "left": left}
			sim.dirty = true
			return


## What it took and left, told once.
static func gull_news(sim: Sim) -> Dictionary:
	var news: Variant = of(sim).gull_news
	of(sim).gull_news = null
	return news if news != null else {}


# --- Rare sights ------------------------------------------------------------------------------------------------------


static func _seen(sim: Sim, id: String, now: float) -> void:
	if not sim.state.wonders.has(id):
		sim.state.wonders[id] = now
		sim._event("wonder", id, now)
	sim.dirty = true
	sim.happened.emit("wonder", id)


static func flowers_open(sim: Sim) -> int:
	return sim.state.home.plants.filter(func(p: Dictionary) -> bool: return p.id == "moonflower" and sim.is_grown(p)).size()


static func _flowers(sim: Sim, now: float) -> void:
	if not sim.by_night or sim.state.visit.get("flowers_rolled", false) or flowers_open(sim) < FLOWERS or not sim.content.wonders.has("answering_lights"):
		return
	sim.state.visit.flowers_rolled = true
	if not sim.state.wonders.has("answering_lights") or sim.rng.randf() < 0.2:
		_seen(sim, "answering_lights", now)


static func _song(sim: Sim, now: float) -> void:
	var t := of(sim)
	var landed := float(sim.state.crab.arrived_utc)
	if sim.state.crab.place != "sounding_caves" or float(t.sung_utc) == landed or not has_chime(sim) or not sim.content.wonders.has("cave_song"):
		return
	t.sung_utc = landed
	if not sim.state.wonders.has("cave_song") or sim.rng.randf() < 0.4:
		_seen(sim, "cave_song", now)


## Hung in a house counts too: that is at home as well.
static func has_chime(sim: Sim) -> bool:
	return Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id == "shell_chime")


static func _other_shell(sim: Sim, now: float) -> void:
	var t := of(sim)
	var walk := int(sim.state.crab.walks)
	var along := sim.walk_progress(now)
	if int(t.looked_walk) == walk or along < 0.22 or along > 0.6 or now - float(sim.state.created_utc) < OTHER_AFTER or not sim.content.wonders.has("other_shell"):
		return
	if not ROUND.all(sim.been_to):
		return
	t.looked_walk = walk
	if not sim.state.wonders.has("other_shell") or sim.rng.randf() < 0.12:
		_seen(sim, "other_shell", now)


## `sung_utc` is when the crab landed at the stop it last sang for, so the two have to move alike.
static func shift(sim: Sim, by: float) -> void:
	if float(of(sim).sung_utc) != 0.0:
		of(sim).sung_utc = float(of(sim).sung_utc) + by
