class_name RopePosts
extends RefCounted
## Two posts with a rope between them, and something to ride in: a zipline, which only goes down, or a basket, which goes
## both ways and takes its time. They are made in pairs and put up one at a time, wherever the player likes.
## Two posts belong together by a number they share, `look.ropes: [n]`, in the garden and in the satchel. One with two
## numbers stands halfway on a longer way. Whether a rope can hang between them is looked at afresh every time something
## changes (`ways`), so nothing that is put up later can leave somebody riding through it.
## What draws them and carries people is world/rope_ways.gd.
## For ground that comes with them:
##   RopePosts.why(sim, kind, a, b)             "" if a rope could go from square to square, or what is wrong
##   RopePosts.stand(sim, kind, tiles, now)     puts up a whole way, with a post on each of these squares, for nothing

const ZIP := "zip_post"
const BASKET := "basket_post"
const IDS := [ZIP, BASKET]
const TOP := {ZIP: 3.10, BASKET: 3.55}  ## How high the rope is at a post, in metres.
const NEEDS := {ZIP: 1.95, BASKET: 2.05}  ## Room under the rope, for what hangs on it and a little to spare.
const SHORT := 3.0  ## Metres from post to post, at least,
const LONG := 22.0  ## and at most.
const DROP := 0.55  ## How much lower a zipline has to end.
const SAG := 0.018  ## How deep a rope hangs in the middle, for each metre of it.
const WIDE := 0.42  ## To each side of the rope.
const ENDS := 0.75  ## Metres from a post in which nothing counts. It is let down and drawn up there.
const MOST := 9999  ## The highest number there is.


static func numbers(item: Dictionary) -> Array:
	var look: Variant = item.get("look")
	return look.get("ropes", []) if item.get("id") in IDS and look is Dictionary else []


## Everything of this kind there is, in the garden first. In a house that is the garden outside.
static func _everywhere(sim: Sim) -> Array:
	return Rooms.garden(sim).items + sim.state.bag.stored_items


static func _next(sim: Sim) -> int:
	var most := 0
	for item: Dictionary in _everywhere(sim):
		for n: int in numbers(item):
			most = maxi(most, n)
	if most < MOST:
		return most + 1
	var used := {}
	for item: Dictionary in _everywhere(sim):
		for n: int in numbers(item):
			used[n] = true
	return range(1, MOST + 1).filter(func(n: int) -> bool: return not used.has(n))[0]


## The last few that were made are a pair from now on.
static func tie(sim: Sim, id: String) -> void:
	if id not in IDS:
		return
	var n := _next(sim)
	for i in 2:
		sim.state.bag.stored_items[-1 - i].look = {"ropes": [n]}


## Whether these two are of the same pair, for whoever takes one back with the other.
static func same(a: Dictionary, b: Dictionary) -> bool:
	return a.get("id") not in IDS or numbers(a) == numbers(b)


## The others that hang on the same rope, wherever they are.
static func mates(sim: Sim, post: Dictionary) -> Array:
	return _everywhere(sim).filter(func(i: Dictionary) -> bool: return not is_same(i, post) and i.id == post.id and numbers(i).any(func(n: int) -> bool: return n in numbers(post)))


## Whether somebody can set off from this post.
static func can_ride(sim: Sim, post: Dictionary) -> bool:
	return ways(sim).any(func(w: Dictionary) -> bool: return w.wrong.is_empty() and (is_same(w.a, post) or w.id == BASKET and is_same(w.b, post)))


static func middle(sim: Sim, tile: Vector2i) -> Vector3:
	return Vector3(House.down(tile).x, Shell.top(sim.state, sim.terrace_of(tile)), House.down(tile).y)


static func hangs(from: Vector3, to: Vector3, k: float) -> Vector3:
	return from.lerp(to, k) - Vector3(0, SAG * from.distance_to(to) * 4.0 * k * (1.0 - k), 0)


## How high everything stands that a rope could run into, and what it is: {tile: [metres, id]}. Plants count as grown as they will be.
static func heights(sim: Sim) -> Dictionary:
	var out := {}
	for level: String in sim.levels():
		for tile: Vector2i in sim.tiles_of(level):
			if not House.is_up(tile):
				out[tile] = [Shell.top(sim.state, level), ""]
	for tile: Vector2i in Shell.ridges(sim.state):
		out[tile] = [Shell.ridges(sim.state)[tile], ""]
	for thing: Array in stand_up(sim):
		_raise(sim, out, thing[0], thing[1], thing[2])
	return out


## Everything a rope could run into, as [tile, how high, id].
static func stand_up(sim: Sim) -> Array:
	var out := []
	for item: Dictionary in sim.state.home.items:
		var layer := sim.content.layer_of(item.id)
		if layer in [Content.LAND, Content.SURFACE, Content.RIM, Content.WALL] or item.id in IDS and not numbers(item).is_empty():
			continue
		var high := INF if House.is_house(item) else ObjectModels.height_of(item)
		for cell in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
			out.append([cell, high, item.id])
	for plant: Dictionary in sim.state.home.plants:
		out.append([Sim.tile_of(plant), PlantModels.height(plant.id, 2), plant.id])
	return out


static func _raise(sim: Sim, out: Dictionary, cell: Vector2i, high: float, id: String) -> void:
	var on := House.down(cell)
	var top := Shell.top(sim.state, sim.terrace_of(cell)) + high
	if out.has(on) and top > out[on][0]:
		out[on] = [top, id]


## What is wrong with a rope from one square to another, or "". `near` and `far` are about how long it is, `level` is a zipline
## that wouldn't go down, `ground` and `thing` are in its way. `known` is heights(), for whoever asks about many.
static func why(sim: Sim, kind: String, a: Vector2i, b: Vector2i, known := {}) -> String:
	return look_along(sim, kind, a, b, known).get("why", "")


## The same with what is in the way: {} or {why, id, tile}.
static func look_along(sim: Sim, kind: String, a: Vector2i, b: Vector2i, known := {}) -> Dictionary:
	if sim.terrace_of(a) == "" or sim.terrace_of(b) == "":
		return {"why": "ground", "id": "", "tile": a}
	var from := middle(sim, a)
	var to := middle(sim, b)
	var flat := Vector2(to.x - from.x, to.z - from.z)
	if flat.length() < SHORT:
		return {"why": "near"}
	if flat.length() > LONG:
		return {"why": "far"}
	if kind == ZIP and absf(from.y - to.y) < DROP:
		return {"why": "level"}
	if known.is_empty():
		known = heights(sim)
	from.y += TOP[kind]
	to.y += TOP[kind]
	var aside := Vector3(-flat.y, 0, flat.x).normalized() * WIDE
	var count := ceili(flat.length() * 3.0)
	for i in range(1, count):
		var k := i / float(count)
		if minf(k, 1.0 - k) * flat.length() < ENDS:
			continue
		var p := hangs(from, to, k)
		for s: float in [0.0, -1.0, 1.0]:
			var tile := Vector2i(Vector2(p.x + aside.x * s, p.z + aside.z * s).round())
			if tile != a and tile != b and known.has(tile) and known[tile][0] > p.y - NEEDS[kind]:
				return {"why": "ground" if known[tile][1] == "" else "thing", "id": known[tile][1], "tile": tile}
	return {}


## Every rope there could be: [{n, id, a, b, wrong: look_along()}]. On a zipline `a` is the top. `held` are things in the hand.
static func ways(sim: Sim, held := {}) -> Array:
	var ends := {}
	if Rooms.is_inside(sim):
		return []
	for item: Dictionary in sim.state.home.items:
		if item.id in IDS and not held.has(int(item.uid)):
			for n: int in numbers(item):
				ends.get_or_add(n, []).append(item)
	var out := []
	var known := {}
	for n: int in ends:
		if ends[n].size() < 2 or ends[n][0].id != ends[n][1].id:
			continue
		if known.is_empty():
			known = heights(sim)
		var a: Dictionary = ends[n][0]
		var b: Dictionary = ends[n][1]
		if a.id == ZIP and middle(sim, Sim.tile_of(a)).y < middle(sim, Sim.tile_of(b)).y:
			a = b
			b = ends[n][0]
		out.append({"n": n, "id": a.id, "a": a, "b": b, "wrong": look_along(sim, a.id, Sim.tile_of(a), Sim.tile_of(b), known)})
	return out


## Where else the post in the hand could go, if its other one stands: {tile: true} for each square a rope would reach.
## `mate` is where that stands.
static func reach(sim: Sim, kind: String, mate: Vector2i, tiles: Array, known := heights(sim)) -> Dictionary:
	var out := {}
	for tile: Vector2i in tiles:
		if look_along(sim, kind, mate, tile, known).is_empty():
			out[tile] = true
	return out


## Which side of its square the pole stands on, to be out of the way of its rope: as Rims.SIDES. The rope hangs over the middle.
static func side(sim: Sim, post: Dictionary) -> int:
	var way := Vector2.ZERO
	var others: Array = Rooms.garden(sim).items.filter(func(i: Dictionary) -> bool: return i.id == post.id and not is_same(i, post) and i.has("tile") and numbers(i).any(func(n: int) -> bool: return n in numbers(post)))
	for other: Dictionary in others:
		way += Vector2(Sim.tile_of(other) - Sim.tile_of(post)).normalized()
	if others.size() > 1 and way.length() < 1.2:  # Halfway, so to one side of both.
		way = Vector2(Sim.tile_of(others[0]) - Sim.tile_of(post)).orthogonal()
	return (Rims.side(way) + 2) % 4 if way != Vector2.ZERO else 0


# --- Taking them down -------------------------------------------------------------------------------------------------


## Whether it comes apart into what it was made of. What came with the ground was never made.
static func can_part(sim: Sim, post: Dictionary) -> bool:
	if post.get("id") == Ladders.ID:
		return not (post.get("look") is Dictionary and post.look.has("came"))
	return post.get("id") in IDS and not numbers(post).is_empty() and not post.look.has("came") and mates(sim, post).size() == 1


## Both of them, wherever the other is, and everything they were made of is back in the satchel.
static func take_apart(sim: Sim, post: Dictionary) -> bool:
	if not can_part(sim, post):
		return false
	var back := Either.paid(sim.content, post)
	for one: Dictionary in [post] + mates(sim, post):
		for from: Array in [Rooms.garden(sim).items, sim.state.bag.stored_items]:
			for i in range(from.size() - 1, -1, -1):
				if is_same(from[i], one):
					from.remove_at(i)
	for material: String in back:
		sim.state.bag.materials[material] = int(sim.state.bag.materials.get(material, 0)) + int(back[material])
	sim.dirty = true
	return true


# --- What comes with the ground ---------------------------------------------------------------------------------------


## Something that stands there from the start, as if it had always been there.
static func given(sim: Sim, id: String, tile: Vector2i, now: float) -> Dictionary:
	var item := {"id": id, "from_place": sim.state.crab.get("place", ""), "skin": null, "uid": sim._uid(), "tile": [tile.x, tile.y], "turn": 0, "placed_utc": now, "placed_at": sim.state.crab.get("place", ""), "memory": null}
	sim.state.home.items.append(item)
	sim.dirty = true
	return item


## A way with a post on each of these squares, in order. Returns them, or [] if one couldn't stand there or no rope could go.
static func stand(sim: Sim, kind: String, tiles: Array, now: float) -> Array:
	if kind not in IDS or tiles.size() < 2:
		return []
	for i in tiles.size():
		if not sim.can_place(kind, tiles[i], 0) or i > 0 and why(sim, kind, tiles[i - 1], tiles[i]) != "":
			return []
	var first := _next(sim)
	var out := []
	for i in tiles.size():
		var post := given(sim, kind, tiles[i], now)
		post.look = {"ropes": [first + i - 1, first + i].slice(1 if i == 0 else 0, 1 if i == tiles.size() - 1 else 2), "came": 1}
		out.append(post)
	return out


# --- What comes from elsewhere ----------------------------------------------------------------------------------------


static func _is_well(ropes: Variant) -> bool:
	return ropes is Array and ropes.size() in [1, 2] and ropes.all(func(n: Variant) -> bool: return Mend.is_number(n) and n >= 1 and n <= MOST)


static func tidy(look: Dictionary) -> Dictionary:
	return {"ropes": look.ropes.map(func(n: Variant) -> int: return int(n))} if _is_well(look.get("ropes")) else {}


static func mend(item: Dictionary, said: PackedStringArray) -> void:
	if item.get("id", "") not in IDS or not item.has("look"):
		return
	if not item.get("look") is Dictionary or not _is_well(item.look.get("ropes")):
		said.append("%s.look.ropes" % item.id)
		item.look = {"ropes": []}
	item.look.ropes = item.look.ropes.map(func(n: Variant) -> int: return int(n))
