class_name Haunts
extends RefCounted
## Where animals can be in each place: the seats that are there for them, the water, and what they keep off.
## A seat is {kind, at, yaw}: what it is, where feet go in the landing's own space (for a pool, the middle of its surface) and
## which way to face. Kinds: post bough ledge rock pool flowers reeds pad mud log bower hollow wrack.
## Places note their own in world/dress in a constant called SEATS, {place: [[kind, at, yaw], ...]}. Those here are for the rest.

const SEATS := {
	"long_sand": [["rock", Vector3(6.5, 0.85, 3.5), -0.4], ["rock", Vector3(-5.5, 0.64, 2.5), 0.5], ["log", Vector3(-1.5, 0.83, 2.5), 0.2], ["log", Vector3(-2.5, 0.77, 2.5), -0.3]],
	"river_mouth": [["post", Vector3(-2.5, 3.07, 3.5), 0.4]],
	"green_pool": [["bough", Vector3(2.6, 4.45, -15.6), 0.4], ["bower", Vector3(4.5, 0.95, -4.5), -0.6]],
}
const POOL := "green_pool"
const FAR_ROWS := 3  ## Rows of open sea past the edge of the grid that swimmers may use.
const FLOWERS := {"moonflower": 0.75, "banksia": 0.95, "pigface": 0.30, "finger_lime": 0.80, "passionfruit": 0.9, "flax_lily": 0.7, "ginger": 0.9,
	"sea_daisy": 0.27, "fan_flower": 0.24, "paper_daisy": 0.31, "beach_glory": 0.26, "coast_rosemary": 0.78, "grass_tree": 0.8, "boronia": 0.72, "white_boronia": 0.72, "beach_hibiscus": 1.72, "tea_tree": 1.60}
const IN_FRONT := {"coast_rosemary": 0.32, "beach_hibiscus": 0.66, "tea_tree": 0.30}  ## How far forward, where the honeyeaters have the top.

## What there is to sit on in the garden: [kind, where on the thing, which way to face]. bowl is the rim of a fish bowl, basin the
## water in a rock pool, up to the ankles. A shelter has a sill at its
## door, which only those who would live there use. A hive has a flower's worth of coming and going in front of its door.
const ON_THINGS := {"perch_post": [["perch", Vector3(0, 1.225, 0), 0.6]], "washing_line": [["perch", Vector3(-1.38, 1.77, 0), 0.6], ["perch", Vector3(1.38, 1.77, 0), 0.6]],
	"short_washing_line": [["perch", Vector3(-0.88, 1.77, 0), 0.6], ["perch", Vector3(0.88, 1.77, 0), 0.6]], "long_washing_line": [["perch", Vector3(-1.88, 1.77, 0), 0.6], ["perch", Vector3(1.88, 1.77, 0), 0.6]],
	"fish_bowl": [["bowl", Vector3(-0.31, 0.755, -0.10), 1.26]], "rock_pool": [["basin", Vector3(-0.17, 0.135, -0.15), 0.5]], "beehive": [["flowers", Vector3(0.16, 0.66, 0.50), PI]],
	"reed_nest": [["nest_door", Vector3(0, 0.655, 0.36), 0.2]], "bark_hollow": [["hollow_door", Vector3(0, 0.735, 0.38), 0.2]], "sandstone_bank": [["bank_door", Vector3(-0.17, 0.515, 0.33), 0.2]]}

## The same on a grown plant. A mangrove in the pond has mud between its roots, and a root to fish from.
const ON_PLANTS := {"mangrove": [["basin", Vector3(0.10, 0.02, 0.20), 0.5], ["bowl", Vector3(-0.21, 0.56, 0.10), 0.9]]}


static func seat(kind: String, at: Vector3, yaw := 0.0) -> Dictionary:
	return {"kind": kind, "at": at, "yaw": yaw}


static func of(beach: Shore) -> Array:
	var out := []
	var path := "res://world/dress/%s.gd" % beach.place
	var own: Dictionary = (load(path) as GDScript).get_script_constant_map() if ResourceLoader.exists(path) else {}
	for s: Array in (own.SEATS if own.has("SEATS") else SEATS).get(beach.place, []):
		if s.size() > 3 and int(beach.extras.get("step", 0)) < int(s[3]) or s[0] == "reeds" and SwampView.look(beach) == 2:  # The swamp has its own.
			continue
		out.append(seat(s[0], s[1], s[2] if s.size() > 2 else 0.0))
	if beach.place == Dunes.PLACE:
		out.append_array(SwampView.seats(beach))
	out.append_array(beach.own_seats)
	return out + of(beach.aside) if beach.aside else out


## Water tiles of this part, to how far from dry land each is, and the height of its surface.
static func water(beach: Shore) -> Array:
	if beach.place == Dunes.PLACE:
		return SwampView.water(beach)
	var origin: Vector2i = Shore.ORIGIN.get(beach.place, Vector2i.ZERO)
	var wet := {}
	var rows := Shore.SIZE + (0 if Shore.OUTER.has(beach.place) else FAR_ROWS)
	for y in rows:
		for x in Shore.SIZE:
			var t := Vector2i(x, y) + origin
			if Shore.tile_height(beach.place, t) < Shore.WADE and not beach._blocked.has(t):
				wet[t] = 0
	var edge := wet.keys().filter(func(t: Vector2i) -> bool:
		return Critters.AROUND.any(func(d: Vector2i) -> bool: return Shore.tile_height(beach.place, t + d) > 0.0))
	var step := 1
	while not edge.is_empty() and step < 9:
		var next := {}
		for t: Vector2i in edge:
			wet[t] = step
		for t: Vector2i in edge:
			for d in Critters.AROUND:
				if wet.get(t + d, -1) == 0:
					next[t + d] = true
		edge = next.keys()
		step += 1
	for t: Vector2i in wet.keys():
		if wet[t] == 0:
			wet.erase(t)
	for s: Dictionary in of(beach):  # Posts stand in it here and there.
		if s.kind == "post":
			wet.erase(Shore.tile_under(s.at.x, s.at.z))
	return [wet, Shore.pool_at() if beach.place == POOL else 0.0]


## Tiles that belong to something else: things to pick up, people and what they stand beside, animals with a name, and shells with
## somebody in.
static func keep_off(beach: Shore, game: Node) -> Dictionary:
	var out := {}
	var spots: Dictionary = Shore.SPOTS[beach.place]
	var origin: Vector2i = Shore.ORIGIN.get(beach.place, Vector2i.ZERO)
	for what: String in spots:
		if what.begins_with("patch_") or what == "carts":  # Small enough to sit beside. The cart stands past the end of the beach, and the herons need its wet corner.
			out[beach.spot(what)] = true
		elif what == "pickups":
			for p: Array in spots.pickups:
				out[Vector2i(p[0], p[1]) + origin] = true
		elif what != "front_door" and not what.begins_with("vane_"):  # Only somewhere to stand. An animal there makes room.
			for d: Vector2i in [Vector2i.ZERO] + Critters.AROUND:
				out[beach.spot(what) + d] = true
				if what == "pool_frogs":  # The second one sits on the next leaf.
					out[beach.spot(what) + Vector2i(1, -1) + d] = true
	for y in Shore.SIZE:  # Bridges and jetties are for getting across.
		for x in Shore.SIZE:
			if Shore.LAYOUTS[beach.place][y][x] == "=":
				out[Vector2i(x, y) + origin] = true
	for t: Vector2i in game.crabs.lying_at():
		for d: Vector2i in [Vector2i.ZERO] + Critters.AROUND:
			out[t + d] = true
	return out.merged(game.whereabouts.tiles_at(beach.place))  # Only the tile itself: whoever is large looks for room all round by themselves.


## Seats in the garden: flowers in bloom, and what else stands there to sit on, unless one of the regulars has it already.
static func home_seats(home: Home, sim: Sim) -> Array:
	var out := []
	for plant: Dictionary in sim.state.home.plants:
		if int(plant.stage) >= 2 and FLOWERS.has(Crosses.like(plant.id)) and home.things.has(int(plant.uid)):
			out.append(_on_thing("flowers", plant, home, Vector3(0, FLOWERS[Crosses.like(plant.id)], IN_FRONT.get(plant.id, 0.0)), randf() * TAU))
	for plant: Dictionary in sim.state.home.plants:
		if sim.is_grown(plant) and home.things.has(int(plant.uid)):
			for s: Array in ON_PLANTS.get(plant.id, []):
				out.append(_on_thing(s[0], plant, home, s[1], s[2]))
	for item: Dictionary in sim.state.home.items:
		if not ON_THINGS.has(item.id) or not home.things.has(int(item.uid)):
			continue
		for s: Array in ON_THINGS[item.id]:
			var at: Vector3 = home.things[int(item.uid)].transform * (s[1] as Vector3)
			var taken := home.animals.has("gull") and home._perch().distance_to(at) < 0.4 or home.animals.has("flying_fox") and home._roost().origin.distance_to(at) < 0.8
			if not taken:
				out.append(_on_thing(s[0], item, home, s[1], s[2]))
	return out


static func _on_thing(kind: String, thing: Dictionary, home: Home, on: Vector3, yaw: float) -> Dictionary:
	return seat(kind, home.things[int(thing.uid)].transform * on, yaw + home.things[int(thing.uid)].rotation.y).merged({"uid": int(thing.uid), "on": on, "turn": yaw})


## Things in the garden are lifted, moved and put away. Moves this seat along, and says whether it is still there.
static func follow(seat_: Dictionary, home: Home) -> bool:
	if not seat_.has("uid"):
		return true
	var on: Node3D = home.things.get(seat_.uid)
	if on == null:
		return false
	seat_.yaw = on.rotation.y + float(seat_.turn)
	seat_.at = on.transform * (seat_.on as Vector3) + seat_.get("off", Vector3.ZERO)
	return true


## The ice: everything but the seal's place, what is lying there and where a small crab may be.
static func keep_off_ice() -> Dictionary:
	var out := {Iceberg.BESIDE_SEAL: true, Iceberg.SHELL: true, Iceberg.INGRID: true, Iceberg.BESIDE_INGRID: true, Iceberg.CHAIR: true}
	for t: Vector2i in Iceberg.FINDS:
		out[t] = true
	return out
