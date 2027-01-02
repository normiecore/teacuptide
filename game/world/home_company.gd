class_name HomeCompany
extends RefCounted
## The animals at home: where each perches, basks or drinks. world/home.gd shows the ground and the things.

## Where the bat hangs from other lines: close to a post, clear of the pictures and flags.
const LINE_ENDS := {"photo_line": Vector3(1.19, 2.08, 0.0), "short_photo_line": Vector3(0.69, 2.08, 0.0), "long_photo_line": Vector3(1.69, 2.08, 0.0), "bunting": Vector3(1.24, 2.07, 0.0)}
## Where the gull's feet go, the best first.
const PERCHES := {"perch_post": Vector3(0, 1.225, 0), "washing_line": Vector3(-1.38, 1.77, 0), "short_washing_line": Vector3(-0.88, 1.77, 0), "long_washing_line": Vector3(-1.88, 1.77, 0), "flag": Vector3(-0.37, 2.62, 0), "scarecrow": Vector3(0.40, 1.10, 0)}

var home: Home
var _basking := -1  ## The flat stone the water dragon has taken.
var _penguin_out := false  ## Away from here with its neighbours.
var _ask_in := 0.0  ## Seconds until it is asked again.
var _asked_when := []  ## What was so then.
var _drink_at := Vector2i.ZERO  ## A bowl with fresh water in it, and how long small animals stay round it.


func _init(of: Home) -> void:
	home = of


func show_animals() -> void:
	var line := crablets()
	for node: Node3D in home.animals.values():
		if node != line:
			node.queue_free()
	home.animals.clear()
	for id: String in home.sim.content.creatures:
		if id == Residents.CRABLETS:
			if Residents.are_here(home.sim):
				if line == null:
					line = Crablets.new(home._look)
					line.home = home
					home.add_child(line)
					for part: GeometryInstance3D in line.find_children("*", "GeometryInstance3D", true, false):
						part.visibility_range_end = 42.0
				home.animals[id] = line
			elif line:
				line.queue_free()
			continue
		var step := home.sim.creature_step(id)
		# On its first look round it is only here for that one visit.
		if step == "" or (step == "passing" and home.sim.state.creatures[id].since_utc < home.sim.state.visit.started_utc):
			continue
		var count: int = {"passing": 1, "visiting": 2, "settled": 4}[step]
		var node := Node3D.new()
		home.add_child(node)
		match id:
			"tree_frog":
				node.add_child(Regulars.make(home._look, "tree_frog"))
			"hawk_moths":
				for i in mini(count, 3):
					node.add_child(Regulars.make(home._look, "hawk_moth", i))
			"water_dragon":
				node.add_child(Regulars.make(home._look, "water_dragon"))
			"flying_fox":
				node.add_child(Regulars.make(home._look, "flying_fox"))
			"gull":
				node.add_child(Regulars.make(home._look, "gull"))
			"honeyeater":
				node.add_child(Regulars.pair(home._look))
				if count == 1:
					node.get_child(0).get_child(1).visible = false
			"penguin":
				node.add_child(Regulars.make(home._look, "little_penguin"))
		for part: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
			part.visibility_range_end = 42.0  # From far along a beach they would be specks.
			if part is Animal and not Kin.settled(home.sim, id).is_empty():
				part.nature = Kin.nature_of(Kin.settled(home.sim, id))
		home.animals[id] = node
	if home.bartle:
		home.bartle.queue_free()
		home.bartle = null
	if Shore.bartle_is_visiting(home.sim):
		home.bartle = FolkModels.make(home._look, "bartle")
		home.add_child(home.bartle)
		home.bartle.position = Vector3(-2.2, 9.35, Home.FRONT + 0.3)
		home.bartle.action = "sit"


func _find(tag: String, plant_id := "") -> Vector3:
	for item: Dictionary in home.sim.state.home.items:
		if tag != "" and tag in home.sim.content.objects.get(item.id, {}).get("tags", []) and home.things.has(int(item.uid)):
			home._sits_on = int(item.uid)
			return home.things[home._sits_on].position
	for plant: Dictionary in home.sim.state.home.plants:
		if plant.id == plant_id and home.things.has(int(plant.uid)):
			return home.things[int(plant.uid)].position
	return Vector3(0, home.height_of("terrace_1"), 2)


## Whether any of these things is there, or one with this tag. Whoever has its place on one is elsewhere meanwhile.
func _has(tag: String) -> bool:
	return home.sim.state.home.items.any(func(i: Dictionary) -> bool: return tag in home.sim.content.objects.get(i.id, {}).get("tags", []) and home.things.has(int(i.uid)))


## How high the water is that _find() finds: a frog in a bird bath sits up there, too.
func _pool() -> float:
	for item: Dictionary in home.sim.state.home.items:
		if "water" in home.sim.content.objects.get(item.id, {}).get("tags", []) and home.things.has(int(item.uid)):
			var high: Variant = FurnitureModels.fact("WATER", item.id)
			return SharedModels.WATER.get(item.id, 0.17) if high == null else high
	return 0.17


func call_to_drink(bowl: Vector2i, seconds: float) -> void:
	_drink_at = bowl
	home._drink_for = seconds


## The four crablets, or null while they aren't here.
func crablets() -> Crablets:
	return home.animals.get(Residents.CRABLETS) as Crablets if is_instance_valid(home.animals.get(Residents.CRABLETS)) else null


## The tiles that are theirs.
func crablet_tiles() -> Dictionary:
	var line := crablets()
	return line.tiles() if line and line.visible else {}


## What the crablets stand near: where the player has put them, a bowl somebody has just splashed in, or else the pigface. They don't climb stairs.
func _parade() -> Vector2i:
	var put: Variant = Residents.stands(home.sim)
	if put != null:
		return put
	if home._drink_for > 0.0 and not House.is_up(_drink_at) and home.sim.item_at(_drink_at).get("id") in ["water_bowl", "tin_bath"]:
		return _drink_at
	for plant: Dictionary in home.sim.state.home.plants:
		if plant.id == "pigface" and not House.is_up(Sim.tile_of(plant)):
			return Sim.tile_of(plant)
	return Vector2i(3, 3)


## The crablets come up the ladder, one behind the other.
func bring_crablets() -> void:
	if crablets():
		crablets().climb_in(_top_of_ladder(), _parade())


## The free tile nearest to where the ladder ends.
func _top_of_ladder() -> Vector2i:
	var best := Vector2i(5, 5)
	var near := INF
	for t: Vector2i in home.sim.tiles_of("terrace_1"):
		var gap := (home.tile_middle(t) - Home.LADDER).length()
		if gap < near and home.sim.is_bare(t):
			near = gap
			best = t
	return best


## The dragon keeps to one stone, away from anybody's feet, with its tail where there is room for it. It waits for the
## only stone while somebody is on it.
func _bask(node: Node3D, watcher: Vector3) -> void:
	if not is_basking_on(_basking) or not home.things.has(_basking):
		var far := -1.0
		_basking = -1
		var wanted := "flat_stone" if home.sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "flat_stone") else "sand_garden"
		for item: Dictionary in home.sim.state.home.items:
			if item.id == wanted and home.things.has(int(item.uid)) and not home._batch.held.has(int(item.uid)):
				var gap := home.rest_of(item).origin.distance_to(watcher)
				if gap > far and gap > 0.62:
					far = gap
					_basking = int(item.uid)
	node.visible = _basking >= 0
	if _basking < 0:
		return
	home._sits_on = _basking
	var tile := Sim.tile_of(home.sim.by_uid(_basking))
	node.position = home.things[_basking].position + Vector3(0, 0.17, 0)
	for d: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		var tail := tile + d
		if home.sim.terrace_of(tail) == home.sim.terrace_of(tile) and home.sim.is_bare(tail):
			node.rotation.y = atan2(-d.x, -d.y)
			return


func is_basking_on(uid: int) -> bool:
	return uid >= 0 and uid == _basking and home.animals.has("water_dragon")


## A perch post if there is one, then the end of the washing line, then whatever else stands high enough.
func _perch() -> Vector3:
	for id: String in PERCHES:
		for item: Dictionary in home.sim.state.home.items:
			if item.id == id and home.things.has(int(item.uid)):
				home._sits_on = int(item.uid)
				return home.things[int(item.uid)].transform * PERCHES[id]
	return _find("perch") + Vector3(0, 1.20, 0)


func _lantern() -> Dictionary:
	for item: Dictionary in home.sim.state.home.items:
		if item.id == "lantern" and home.things.has(int(item.uid)):
			return item
	return {}


## In the first nectar plant there is, both talking at once.
func _sing_in(node: Node3D, dt: float, watcher: Vector3, night: bool) -> void:
	node.visible = false
	for plant: Dictionary in home.sim.state.home.plants:
		if home.sim.is_grown(plant) and "nectar" in home.sim.content.plants.get(plant.id, {}).get("tags", []) and home.things.has(int(plant.uid)):
			node.visible = true
			home._sits_on = int(plant.uid)
			node.position = home.things[int(plant.uid)].position + Vector3(0, ShorePlants.PERCH.get(Crosses.like(plant.id), 1.0), 0)
			break
	for i in 2:
		Regulars.live(node.get_child(0).get_child(i), dt, Home._seen_from(node, watcher), not night)


## By day it is asleep just inside its door. In the evening it stands outside and goes over everything that went wrong.
func _commute(node: Node3D, dt: float, watcher: Vector3, night: bool) -> void:
	var about := [home.sim.state.crab.place, home.sim.is_walking(), home.sim.ashore, night, home.dusk]
	_ask_in -= dt
	if _ask_in <= 0.0 or about != _asked_when:  # That goes through a good part of the stories, so not on every frame.
		_ask_in = 0.5
		_asked_when = about
		_penguin_out = Whereabouts.is_out(home.sim, "penguin", "dusk" if night and home.dusk else "night" if night else "day")
	node.visible = _has("burrow") and not _penguin_out
	for item: Dictionary in home.sim.state.home.items:
		if item.id != "burrow_box" or not home.things.has(int(item.uid)):
			continue
		home._sits_on = int(item.uid)
		var turned := Basis(Vector3.UP, -int(item.turn) * PI * 0.5)
		var front := Sim.tile_of(item) + Vector2i(roundi((turned * Vector3.BACK).x), roundi((turned * Vector3.BACK).z))
		var room := home.sim.terrace_of(front) == home.sim.terrace_of(Sim.tile_of(item)) and home.sim.is_bare(front)
		var goal: Vector3 = home.things[int(item.uid)].position + turned * Vector3(0, 0, 0.86 if night and room else 0.40)
		goal = Shore.out_of_the_way(goal, watcher) if night else goal
		node.position = goal if node.position == Vector3.ZERO or Home._moved_house(node, goal) else node.position.move_toward(goal, 0.02)
		node.rotation.y = turned.get_euler().y
		Regulars.live(node.get_child(0), dt, Home._seen_from(node, watcher), night)
		return


## Where the flying fox holds on: the end of the bar at one end of the washing line.
func _roost() -> Transform3D:
	for item: Dictionary in home.sim.state.home.items:
		if Sizes.kind(item.id) == "washing_line" and home.things.has(int(item.uid)):
			home._sits_on = int(item.uid)
			var line: Node3D = home.things[int(item.uid)]
			return line.transform * Transform3D(Basis(), Vector3(ObjectModels.LINES[item.id][0], 1.557, 0.21))
	for item: Dictionary in home.sim.state.home.items:
		if item.id == "arbour" and home.things.has(int(item.uid)):
			home._sits_on = int(item.uid)
			return home.things[int(item.uid)].transform * Transform3D(Basis(), Vector3(0.72, 1.93, 0.28))
	for id: String in LINE_ENDS:
		for item: Dictionary in home.sim.state.home.items:
			if item.id == id and home.things.has(int(item.uid)):
				home._sits_on = int(item.uid)
				return home.things[int(item.uid)].transform * Transform3D(Basis(), LINE_ENDS[id])
	return Transform3D(Basis(), Vector3(0, -99, 0))


func animal_middle(id: String) -> Vector3:
	var node: Node3D = home.animals[id]
	if id == "flying_fox":
		return node.global_transform * Vector3(0, -0.4, 0)
	if id == "honeyeater":
		return node.global_transform * Vector3(0, 0.12, 0)
	if id == "crablets":
		return (node as Crablets).one("bo").global_transform * Vector3(0, 0.25, 0)
	return node.global_transform * (Vector3(0, 0.3, 0) if node.get_child_count() == 1 else node.get_child(0).position)
