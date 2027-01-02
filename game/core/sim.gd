class_name Sim
extends RefCounted
## The rules of the game. Knows nothing about how anything looks, and is always told what time it is.
## Times are UTC seconds. `state` is exactly what gets saved.

## Something worth showing or playing a sound for. `kind` is one of: grown, stage, creature, arrived, standing,
## left, terrace, wonder, choice, secret, pattern.
signal happened(kind: String, id: String)

const HOUR := 3600.0
const DAY := 86400.0
const VISIT_GAP := 2.0 * HOUR  ## Away for longer than this and coming back counts as a new visit.
## What is already in a new home: [thing, tile across, tile towards the face].
const LEFT_BEHIND := [["tarp_shelter", 0, 0], ["washing_line", 3, 0], ["rug", 3, 2], ["lantern", 5, 2]]
const NO_GAME_BEFORE := 1767225600.0  ## The start of 2026. A clock that says less is a flat phone's that has yet to find the time.
const SNAPSHOTS := 40
const STAND_UP := 60.0  ## The crab stands this long before it goes, so there is time to step off.

var content: Content
var crabs: Crabs  ## The small ones. Their rules are in core/crabs.gd.
var state := {}
var rng := RandomNumberGenerator.new()
var ashore := false
var others_ashore := false  ## A friend is down on the beach while their host is somewhere else. Never saved.
var had := {}  ## What was owned when the satchel was last looked into ashore. It isn't saved. See core/carry.gd.
var walked_in := ""  ## The place further in from the landing, while the player is there.
var side_door := {}  ## While somebody is in a house with a second door: {room, tile}. See House.side_door().
var outdoors := {}  ## The garden, while the player is in a room and that stands in state.home. See core/rooms.gd.
var shells_glow := false  ## Halves of a shell are lit while a friend is home. See core/visits.gd.
var on_ice := false  ## Whether the player stands on the iceberg.
var out_on_ice := false  ## Whether they are on it at all, walking too.
var came_across := {}  ## Who has come onto the ice on this visit, by id. They stay for the rest of it.
var by_night := false  ## Whether it is dark where the player is, by their own clock. Some places are cold then.
var by_dusk := false  ## Whether the sun is going down there. For whoever comes out in the evening, and not for cold or tides.
var lines_wait := false  ## A message waits on the pager. Told by play/home/island.gd for the flag on the postbox. Not saved.
var dirty := false
var away_for := 0.0  ## Seconds between the last visit and this one. Not saved.
var last_came_utc := 0.0  ## When the visit before this one began. Not saved.
var _standing_told := false


func _init(c: Content, seed_value := 0) -> void:
	content = c
	crabs = Crabs.new(self)
	if seed_value:
		rng.seed = seed_value
	else:
		rng.seed = randi() << 32 | randi()  # As random as the game, and the same again in a test that sets its seed.


# --- Starting and coming back ---------------------------------------------------------------------------------


func start_new(now: float) -> void:
	var areas := ["beach", "forest", "headland"]
	state = {
		"save_version": 1, "content_version": 1, "save_id": "%08x%08x" % [rng.randi(), rng.randi()],
		"created_utc": now, "last_seen_utc": now, "steps_seen": [], "player": {"look": "look_01"},
		"visit": {"started_utc": now, "number": 1, "creature_stepped": false},
		"crab": {
			"name": "", "seed": rng.randi() % 100000, "favourite_area": areas[rng.randi() % 3],
			"place": "long_sand", "state": "resting", "arrived_utc": now, "leaves_utc": now + _own_stay(),
			"rest_until_utc": now, "asked_to_stay_until_utc": null, "walk_started_utc": null,
			"next_place": null, "whims": {}, "last_visit_utc": {"long_sand": now}, "walks": 0, "nudges": {},
			"nudged_this_stop": false, "stay_asked_this_stop": false, "scratches": 0, "gifts": 0,
		},
		"home": {"terraces": ["terrace_1"], "items": [], "plants": [], "next_uid": 1},
		"bag": {
			"materials": {"driftwood": 0, "stone": 0, "fibre": 0}, "seeds": {}, "gifts": {}, "keepsakes": [],
			"stored_items": [], "material_sources": {}, "seed_sources": {},
		},
		"creatures": {}, "places": {}, "people": {}, "choices": {}, "secrets": [], "wonders": {}, "events": [],
		"home_snapshots": [], Moving.IN_TIME: true,
	}
	# The one plant that is already here. It flowers within two minutes of its first drink.
	_add_plant("pigface", Vector2i(2, 3), "long_sand", now)
	state.home.plants[0].stage_ready_utc = null
	_leave_belongings(now)
	Then.keep(self, now)
	_furnish(now)
	_choose_heading(now)
	if Story.on:  # It gets up once it has a name, and goes past somebody who knows it (play/story/part_0.gd).
		mark_seen(Story.NEW)
		state.crab.merge({"place": "washing_cove", "next_place": "long_sand", "last_visit_utc": {"washing_cove": now}}, true)
	dirty = true


## Whoever lived here before left a few things behind, so it is a home from the first minute.
func _leave_belongings(now: float) -> void:
	for l: Array in LEFT_BEHIND:
		state.home.items.append({"id": l[0], "from_place": "long_sand", "skin": null, "uid": _uid(), "tile": [l[1], l[2]], "turn": 0,
			"placed_utc": now, "placed_at": "long_sand", "memory": "here_before"})
	var tree := _add_plant("lilly_pilly", Vector2i(0, 3), "river_mouth", now)
	tree.stage = 1
	tree.cared_this_stage = true
	tree.memory = "here_before"


## What each part of home life keeps in the save. A home from before there was any gets it here.
func _furnish(now: float) -> void:
	Wardrobe.ensure(self, now)
	Kitchen.ensure(self)
	Tea.ensure(self)
	Berg.ensure(self)
	Tales.ensure(self)
	Tides.ensure(self)
	Friends.ensure(self)
	PlayerId.ensure(self)
	Calm.ensure(self)
	Knitted.ensure(Calm.part(self, "knitting"))
	Favours.ensure(self)
	Folk.ensure(self)
	Patterns.ensure(self)
	Wildlife.ensure(self)
	Colours.ensure(self)
	Rooms.ensure(self)
	Cups.ensure(self)
	Hopes.ensure(self)
	Bond.ensure(self)
	Links.ensure(self)
	Crosses.ensure(self)
	Revive.ensure(self, Dunes.PLACE)
	Fields.ensure(self)
	Raising.ensure(self)
	Shop.ensure(self)
	Swamp.ensure(self)
	Unfold.ensure(self)
	Sleep.ensure(self)
	Ledge.ensure(self)
	Shell.ensure(self)
	Fruits.ensure(self)
	Fishing.ensure(self)
	SeaFinds.ensure(self)
	Swap.ensure(self)
	Wild.ensure(self)
	Cuttings.ensure(self)
	WildFruit.ensure(self)
	Brought.ensure(self)
	MakeSpace.ensure(self)
	Kin.ensure(self)
	Named.ensure(self)
	Hoard.ensure(self)
	Layouts.ensure(self)
	Album.ensure(self)
	Lenses.ensure(self)
	Handy.ensure(self)
	Either.ensure(state)
	Weaving.ensure(state)
	HomeTune.ensure(self)
	Recent.ensure(self)
	Carry.ensure(self)
	Washed.ensure(self)
	Blankets.gather(self)  # Once the rooms are known.
	Firing.ensure(self)
	Arranging.ensure(self)
	Post.ensure(self)
	Story.ensure(self)  # Last, because it goes by all the rest.


## A home started before anything was left behind gets whatever it lacks, in the satchel. Returns how many things.
func hand_over_belongings() -> int:
	mark_seen("packed")
	var given := 0
	for l: Array in LEFT_BEHIND:
		var id: String = l[0]
		if stored_count(id) == 0 and not Rooms.items(self).any(func(i: Dictionary) -> bool: return i.id == id):
			state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null, "memory": "here_before"})
			given += 1
	dirty = true
	return given


## The first visit moves faster, so that everything can be tried once in one sitting. After that, real time.
func is_first_visit() -> bool:
	return int(state.visit.number) == 1


## Nobody has woken up here yet, and nothing goes on without them: the first morning is still to come.
func sleep_on(saved: Dictionary, now: float) -> void:
	state = saved
	_furnish(now)
	_shift_pending(now - state.last_seen_utc)
	state.merge({"created_utc": now, "last_seen_utc": now}, true)
	state.visit.started_utc = now
	resume(state, now)


func resume(saved: Dictionary, now: float) -> void:
	state = saved
	ashore = false
	walked_in = ""
	_furnish(now)
	var last: float = state.last_seen_utc
	away_for = maxf(0.0, now - last)
	var number := int(state.visit.number)
	if now < last:
		_shift_pending(now - last)
	elif now - last >= VISIT_GAP:
		last_came_utc = float(state.get("visit", {}).get("started_utc", 0.0))
		state.visit = {"started_utc": now, "number": int(state.get("visit", {}).get("number", 0)) + 1,
			"creature_stepped": false}
	_bring_back(now)  # A home from before this was done may still hold such dates.
	_advance_crab(now, true)
	if int(state.visit.number) != number:
		came_across.clear()
	Berg.step(self, now, int(state.visit.number) != number)
	_advance_plants(now)
	_check_creatures(now)
	if int(state.visit.number) != number:
		_snapshot(now)  # Once everything has grown and whoever was to leave has left, or it would show the home of a month ago.
		Tales.new_visit(self, now)
		Cups.new_visit(self, now)
		Bond.new_visit(self, now)
		Tides.new_visit(self, now)
		Folk.new_visit(self, now)
		Favours.new_visit(self)
	crabs.tick(now)
	Revive.look_after(self, now)
	Fields.look_after(self, now)
	Rack.look_after(self, now)
	Workshop.step(self, now)
	Kin.step(self, now)
	Ledge.step(self, now, away_for >= VISIT_GAP)  # Before the rest: there is always something else to learn, and then it would never have its turn.
	Story.step(self, now)
	Patterns.step(self, now)
	state.last_seen_utc = now
	dirty = true


## Call about once a second while the game is open. After some minutes in which nobody looked, `was_away` is true: the giant
## crab then goes on as it does by itself, and doesn't tell of every step of the way.
func tick(now: float, was_away := false) -> void:
	var room := Rooms.step_out(self)
	if now < state.last_seen_utc:
		_shift_pending(now - state.last_seen_utc)
	_advance_crab(now, was_away)
	_advance_plants(now)
	_check_creatures(now)
	_check_wonders(now)
	Tales.step(self, now)
	Berg.step(self, now, false)
	crabs.tick(now)
	Kin.step(self, now)
	Ledge.step(self, now, was_away)  # As in resume.
	Story.step(self, now)
	Patterns.step(self, now)
	Fruits.step(self)
	SeaFinds.step(self, now)
	Cups.step(self, now)
	Fleece.step(self, now)
	Hopes.step(self)
	Bond.step(self, now)
	Links.step(self, now)
	Crosses.step(self, now)
	Revive.look_after(self, now)
	Fields.look_after(self, now)
	Rack.look_after(self, now)
	Workshop.step(self, now)
	Rooms.step_in(self, room)
	state.last_seen_utc = now


## The phone's clock went backwards. Keep every wait as long as it was, and undo nothing.
func _shift_pending(by: float) -> void:
	var stay := Calm.stay(self)
	for plant: Dictionary in Rooms.plants(self):
		for key: String in ["stage_ready_utc", "gift_ready_utc"]:
			if plant[key] != null:
				plant[key] += by
	for key: String in ["arrived_utc", "leaves_utc", "rest_until_utc", "asked_to_stay_until_utc", "walk_started_utc"]:
		if state.crab.get(key) != null:
			state.crab[key] += by
	state.visit.started_utc += by
	for place: Dictionary in state.places.values():
		place.refills_utc += by
	Patches.shift(self, by)
	Patterns.shift(self, by)
	for creature: Dictionary in state.creatures.values():
		creature.since_utc += by
	Wardrobe.shift(self, by)
	Kitchen.shift(self, by)
	Holds.shift(self, by)
	Firing.shift(self, by)
	Berg.shift(self, by)
	Cups.shift(self, by)
	Bond.shift(self, by)
	Links.shift(self, by)
	Crosses.shift(self, by)
	Revive.shift(self, by)
	Fields.shift(self, by)
	Raising.shift(self, by)
	Rack.shift(self, by)
	Swamp.shift(self, by)
	Unfold.shift(self, by)
	Story.shift(self, by)
	Sleep.shift(self, by)
	Ledge.shift(self, by)
	SeaFinds.shift(self, by)
	Workshop.shift(self, by)
	Refine.shift(self, by)
	BathHouse.shift(self, by)
	Salt.shift(self, by)
	Tales.shift(self, by)
	Tides.shift(self, by)
	Visits.shift(self, by)
	Wildlife.shift(self, by)
	Kin.shift(self, by)
	Calm.moved(self, stay)
	crabs.shift(by)
	_bring_back(state.last_seen_utc + by, by)


## What happened while the clock was ahead comes back with it, or whatever comes some days after would wait for that date.
## What happened before that keeps its own date, and so does everything while a flat phone has the time quite wrong.
func _bring_back(now: float, by := 0.0) -> void:
	if now < NO_GAME_BEFORE:
		return
	if state.created_utc > now:
		state.created_utc = minf(state.created_utc + by, now)
	for dates: Dictionary in [state.crab.last_visit_utc, Tides.of(self).seen_utc, Tides.of(self).last_utc, state.cups_utc, state.cups_due_utc] + Favours.dates(self) + [Lenses.of(self).shot_utc] + Named.dates(self):
		for id: String in dates:
			if dates[id] > now:
				dates[id] = minf(dates[id] + by, now)
	for shot: Dictionary in state.home_snapshots:
		if shot.t > now:
			shot.t = minf(shot.t + by, now)
	for event: Dictionary in state.events:
		if event.t > now:
			event.t = minf(event.t + by, now)


func seen(step: String) -> bool:
	return step in state.steps_seen


func mark_seen(step: String) -> void:
	if not seen(step):
		state.steps_seen.append(step)
		dirty = true


func _event(kind: String, id: String, now: float) -> void:
	state.events.append({"t": now, "type": kind, "id": id})
	dirty = true


## A plan of the home about once a week, for looking back. Over the years they thin out, evenly, or they would soon be most
## of the save. The first and the last always stay.
func _snapshot(now: float) -> void:
	var plans: Array = state.home_snapshots
	if not plans.is_empty() and now - plans[-1].t < 7 * DAY:
		return
	Then.keep(self, now)
	while plans.size() > SNAPSHOTS:
		var least := 1
		for i in range(2, plans.size() - 1):
			if plans[i + 1].t - plans[i - 1].t < plans[least + 1].t - plans[least - 1].t:
				least = i
		plans.remove_at(least)


# --- The crab -------------------------------------------------------------------------------------------------


func is_walking() -> bool:
	return state.crab.state == "walking"


func is_standing(now: float) -> bool:
	return not is_walking() and state.crab.leaves_utc - now <= STAND_UP


func walk_progress(now: float) -> float:
	if not is_walking():
		return 0.0
	return clampf((now - state.crab.walk_started_utc) / walk_seconds(), 0.0, 1.0)


const PASSING := 25.0  ## Seconds it stops at a place on the way to one further along.


# --- Tiles ----------------------------------------------------------------------------------------------------


func terrace_of(tile: Vector2i) -> String:
	if House.is_up(tile):
		return House.level_up(tile, state.home.terraces) if House.floors(self).has(tile) else ""
	for id: String in state.home.terraces:  # Asked hundreds of times a frame.
		if Content.has_tile(id, tile):
			return id
	if Land.at(self, tile).is_empty():
		return ""
	var level := Land.level_at(self, tile)
	return level if level in state.home.terraces else ""


## Everywhere with tiles: the terraces that are open, and the floors above them.
func levels() -> Array:
	var out: Array = state.home.terraces.duplicate()
	for tile: Vector2i in House.floors(self):
		if terrace_of(tile) not in out:
			out.append(terrace_of(tile))
	return out


## Every tile of a terrace, with what has been laid beside it.
func tiles_of(level: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if level.begins_with("above_"):
		out.assign(House.floors(self).keys().filter(func(t: Vector2i) -> bool: return terrace_of(t) == level))
		return out
	out.assign(Content.tiles_in(level))
	for tile in Content.land_tiles(level, state.home.terraces):
		if terrace_of(tile) == level:
			out.append(tile)
	return out


## The same for one thing: squares of ground go where there is none yet.
func tiles_for(id: String, level: String) -> Array[Vector2i]:
	return Content.land_tiles(level, state.home.terraces) if content.layer_of(id) == Content.LAND else tiles_of(level)


func cells(id: String, tile: Vector2i, turn: int) -> Array[Vector2i]:
	var size := content.size_of(id, turn)
	var out: Array[Vector2i] = []
	for x in size.x:
		for y in size.y:
			out.append(tile + Vector2i(x, y))
	return out


static func tile_of(thing: Dictionary) -> Vector2i:
	return Vector2i(int(thing.tile[0]), int(thing.tile[1]))


## The cells of a thing in the order they have when it is not turned, along x first, wherever they are now.
func own_cells(id: String, tile: Vector2i, turn: int) -> Array[Vector2i]:
	var size := content.size_of(id, 0)
	var turned := content.size_of(id, turn)
	var middle := Vector2(turned - Vector2i.ONE) * 0.5
	var out: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			var p := Vector2(x, y) - Vector2(size - Vector2i.ONE) * 0.5
			for i in turn % 4:
				p = Vector2(-p.y, p.x)
			out.append(tile + Vector2i((p + middle).round()))
	return out


## What stands on a tile, or lies there. Squares of ground are found with Land.at(), and rims have their own core/rims.gd.
func item_at(tile: Vector2i, ground := false) -> Dictionary:
	var layer := Content.GROUND if ground else Content.SOLID
	var widest := content.widest()
	for item: Dictionary in state.home.items:
		var from: Array = item.tile  # Read here and not by tile_of(), which would cost more than all the rest.
		var over := Vector2i(tile.x - int(from[0]), tile.y - int(from[1]))
		if over.x < 0 or over.y < 0 or over.x >= widest or over.y >= widest:  # Asked many times a frame, so most things are passed over quickly.
			continue
		var size := content.size_of(item.id, int(item.turn)) if over != Vector2i.ZERO else Vector2i.ONE
		if over.x < size.x and over.y < size.y and content.layer_of(item.id) == layer:
			return item
	return {}


## All that item_at and plant_at would find, for whoever asks about many tiles at once: [tile to what stands or grows
## there, tile to what lies flat there].
func standing() -> Array:
	var solid := {}
	var flat := {}
	for item: Dictionary in state.home.items:
		if Groundwork.is_drawn(item):
			continue
		var layer := content.layer_of(item.id)
		if item.has("tile") and (layer == Content.SOLID or layer == Content.GROUND):
			for cell in cells(item.id, tile_of(item), int(item.turn)):
				(solid if layer == Content.SOLID else flat)[cell] = item
	for plant: Dictionary in state.home.plants:
		if plant.has("tile") and not solid.has(tile_of(plant)):
			solid[tile_of(plant)] = plant
	return [solid, flat]


func plant_at(tile: Vector2i) -> Dictionary:
	for plant: Dictionary in state.home.plants:
		var at: Array = plant.tile  # Read here for the same reason as in item_at().
		if int(at[0]) == tile.x and int(at[1]) == tile.y:
			return plant
	return {}


## All that grows on a tile: two in a garden bed (core/garden_bed.gd), one anywhere else.
func plants_at(tile: Vector2i) -> Array:
	return state.home.plants.filter(func(plant: Dictionary) -> bool: return int(plant.tile[0]) == tile.x and int(plant.tile[1]) == tile.y)


func by_uid(uid: int) -> Dictionary:
	for thing: Dictionary in state.home.items + state.home.plants:
		if int(thing.uid) == uid:
			return thing
	return {}


## Rugs and paths may lie under other things, but not under a plant, in a pot or out of it. A pot may hold one plant.
## Otherwise it is one thing to a tile.
func can_place(id: String, tile: Vector2i, turn: int, ignore_uid := -1) -> bool:
	match content.layer_of(id):
		Content.LAND: return Land.fits(self, id, tile, ignore_uid)
		Content.RIM: return Inner.fits(self, tile, turn, ignore_uid) if Inner.is_wall(id) else Ladders.fits(self, tile, turn, ignore_uid) if id == Ladders.ID else Rims.fits(self, tile, turn, ignore_uid)
		Content.SURFACE: return Groundwork.fits(self, id, tile, ignore_uid)
		Content.HOUSE: return House.fits(self, tile, ignore_uid)
		Content.WALL: return Hanging.fits(self, tile, turn, ignore_uid, id)
	var ground := content.is_ground(id)
	var level := terrace_of(tile)
	if Content.ROOM_RECTS.has(level) and House.is_too_big(id):
		return false
	for cell in cells(id, tile, turn):
		if level == "" or terrace_of(cell) != level or not takes(id, cell):
			return false
		var there := item_at(cell, ground)
		if not there.is_empty() and int(there.uid) != ignore_uid:
			return false
		if not plant_at(cell).is_empty() and not (ignore_uid >= 0 and there.get("uid", -2) == ignore_uid) and not (ground and content.is_planter(item_at(cell).get("id", ""))):  # A rug goes under a pot, whatever grows in that.
			return false
	return Rims.under(self, cells(id, tile, turn)).is_empty()


## Whether the place itself would have such a thing, whatever stands there now: no pond, no stairs, and no
## house inside a house.
func takes(id: String, tile: Vector2i) -> bool:
	return not Groundwork.is_wet(self, tile) and not House.is_stair(self, tile) and (House.at(self, tile).is_empty() or not House.is_too_big(id))


## Whether nothing stands or grows here and it is dry. Rugs and paths don't count.
func is_bare(tile: Vector2i) -> bool:
	return item_at(tile).is_empty() and plant_at(tile).is_empty() and not Groundwork.is_wet(self, tile)


## Whether a plant can stand here. `id` matters for what grows in water, which goes into a pond and nowhere else.
func can_plant(tile: Vector2i, ignore_uid := -1, id := "") -> bool:
	var item := item_at(tile)
	if id in Cuttings.IN_WATER:
		return Groundwork.is_wet(self, tile) and item.is_empty() and (plant_at(tile).is_empty() or int(plant_at(tile).uid) == ignore_uid)
	if terrace_of(tile) == "" or item.is_empty() and not (item_at(tile, true).is_empty() and Groundwork.takes_roots(self, tile)):  # A pot may stand on a rug.
		return false
	if UnderGlass.hangs(content, item) and UnderGlass.too_tall(content, id if id != "" else by_uid(ignore_uid).get("id", "")):
		return false
	if not item.is_empty() and not UnderGlass.is_bed(self, item, tile) or item.is_empty() and (House.is_up(tile) or House.is_stair(self, tile) or Content.ROOM_RECTS.has(terrace_of(tile))):
		return false
	if GardenBed.is_one(content, item.get("id", "")):
		return not GardenBed.refuses(content, item, id if id != "" else by_uid(ignore_uid).get("id", "")) \
				and plants_at(tile).filter(func(p: Dictionary) -> bool: return int(p.uid) != ignore_uid).size() < GardenBed.EACH
	var plant := plant_at(tile)
	return plant.is_empty() or int(plant.uid) == ignore_uid


func _uid() -> int:
	var uid := int(state.home.next_uid)
	state.home.next_uid = uid + 1
	return uid


# --- Tending --------------------------------------------------------------------------------------------------


func is_grown(plant: Dictionary) -> bool:
	return int(plant.stage) >= int(content.rules.growth_stages)


func has_gift(plant: Dictionary, now: float) -> bool:
	return is_grown(plant) and plant.gift_ready_utc != null and plant.gift_ready_utc <= now


func can_care(plant: Dictionary) -> bool:
	return content.plants.has(plant.id) and not is_grown(plant) and not plant.cared_this_stage


# --- Making and placing ---------------------------------------------------------------------------------------


## Things of one kind that look the same are one pile in the satchel. This tells the piles apart.
static func look_key(item: Dictionary) -> String:
	var own: Dictionary = item.get("look", {}) if item.get("look") != null else {}
	return item.id + ("" if item.get("skin") == null else ":" + str(item.skin)) + ("" if own.is_empty() else ":%x" % hash(own)) + (":room %d" % int(item.room) if Rooms.has_room(item) else "") + (":other" if item.get("other", false) else "") + (":%s" % ",".join(item.woven) if item.has("woven") else "") \
			+ (":built %d %s" % [Stages.built(item), item.get("given", {})] if item.has("built") or item.has("given") else "") \
			+ (":of %x" % hash(Layered.own_look(item)) if item.has("parts") else "")


# --- Ashore ---------------------------------------------------------------------------------------------------


## Warm from what they wear or have eaten. A lit fire warms as well, but only while sitting at it.
func is_warm(now: float) -> bool:
	return Wardrobe.is_warm(self) or Kitchen.is_hot(self, now)


## How much there is in what lies there. A home saved a while ago may still have smaller ones.
static func heap(spot: Dictionary) -> int:
	return int(spot.get("n", 1))


## Whether the next filling of a beach holds this material. All but the very first also bring what comes later (see pickups).
func _washes_up(place: String, kind: String) -> bool:
	return int(content.places[place].spots.get(kind, 0)) > 0 or state.places.has(place) and kind in content.places[place].get("later", [])


## The next landing with a beach full of things to pick up, or "": the one the player has been away from longest.
func full_nearby(now: float) -> String:
	var full := content.neighbours(state.crab.place).filter(func(p: String) -> bool: return now >= float(state.places.get(p, {}).get("refills_utc", 0.0)) or Guide.left_lying(self, p) >= Guide.ENOUGH)
	full.sort_custom(func(a: String, b: String) -> bool: return float(state.places.get(a, {}).get("refills_utc", 0.0)) < float(state.places.get(b, {}).get("refills_utc", 0.0)))
	return "" if full.is_empty() else full[0]


func go_ashore(now: float) -> bool:
	if is_walking():
		return false
	Carry.go_ashore(self)
	Shop.went_ashore(self)
	ashore = true
	pickups(state.crab.place, now)
	_leave_extras(state.crab.place, now)
	state.places[state.crab.place].visits = int(state.places[state.crab.place].visits) + 1
	for further: String in content.further(state.crab.place):
		pickups(further, now)
	mark_seen("shore")
	return true


## Where the player is: further in, or wherever the crab is.
func here() -> String:
	return walked_in if walked_in != "" else state.crab.place


func been_to(place: String) -> bool:
	return int(state.places.get(place, {}).get("visits", 0)) > 0


## On foot to the next place along, or to one further in. Returns whether it is the first time ever. On the way back
## out it only says where they are.
func walk_in(now: float, to := "") -> bool:
	var ways := content.further(state.crab.place)
	var place: String = to if to != "" else (ways[0] if not ways.is_empty() else "")
	if not ashore or place not in ways or walked_in == place:
		return false
	var back := walked_in != "" and ways.find(place) < ways.find(walked_in)
	walked_in = place
	var first := not been_to(place)  # Also on the way out, for whoever came in by a door further in.
	if back and not first:
		return false
	state.places[place].visits = int(state.places[place].visits) + 1
	if first:
		_event("place", place, now)
	dirty = true
	if place == Swamp.PLACE:
		Swamp.came(self, now)
	# Rain goes up the first time there is a frog at home to have told the others. Later, now and then.
	if place == "green_pool" and content.wonders.has("rising_rain") and creature_step("tree_frog") == "settled":
		var known: bool = state.wonders.has("rising_rain")
		if not known or rng.randf() < 0.15:
			if not known:
				state.wonders["rising_rain"] = now
				_event("wonder", "rising_rain", now)
			happened.emit("wonder", "rising_rain")
	return first


func walk_out() -> void:
	walked_in = ""


## Through a door to a place behind another landing (core/ways.gd). The crab has walked round meanwhile, and rests there.
## Returns whether they have never been to that place.
func come_out(at: String, now: float) -> bool:
	var landing := content.landing_of(at)
	if not ashore or landing == "" or is_walking():
		return false
	if landing != state.crab.place:
		state.crab.next_place = landing
		state.crab.walk_started_utc = now
		_arrive(now)
	walked_in = ""
	for place: String in [landing] + content.further(landing):
		pickups(place, now)
	dirty = true
	return walk_in(now, at) if at != landing else false


## With `was_away`, days may have gone by with the phone put down on the beach.
func come_home(now: float, was_away := false) -> void:
	Carry.come_home(self)
	ashore = false
	walked_in = ""
	_advance_crab(now, was_away)
	_bring_crablets(now)


func talk(person: String) -> int:
	var known: Dictionary = state.people.get(person, {"talks": 0})
	known.talks = int(known.talks) + 1
	state.people[person] = known
	dirty = true
	return known.talks


func choose(choice: String, option: String, now: float) -> void:
	if state.choices.has(choice):
		return
	state.choices[choice] = option
	_event("choice", choice, now)
	happened.emit("choice", choice)


## Whether a choice was made in this very visit. Whoever it was made with stays where they are until the next one.
func has_just_chosen(choice: String) -> bool:
	return state.events.any(func(e: Dictionary) -> bool:
		return e.type == "choice" and e.id == choice and e.t >= state.visit.started_utc)


func find_secret(id: String, now: float) -> bool:
	if id in state.secrets:
		return false
	state.secrets.append(id)
	state.bag.keepsakes.append(id)
	_event("secret", id, now)
	happened.emit("secret", id)
	return true


# --- In core/placing.gd ---------------------------------------------------------------------------------------


func goes_under(item: Dictionary, tile: Vector2i) -> bool:
	return Placing.goes_under(self, item, tile)


func room_turned(thing: Dictionary, turn: int, about: Vector2, reach: float) -> Variant:
	return Placing.room_turned(self, thing, turn, about, reach)


func can_make(id: String, other: Variant = null) -> bool:
	return Placing.can_make(self, id, other)


func make(id: String, other: Variant = null) -> bool:
	return Placing.make(self, id, other)


func unmake(id: String) -> void:
	Placing.unmake(self, id)


func stored_count(id: String) -> int:
	return Placing.stored_count(self, id)


func is_fresh(id: String) -> bool:
	return Placing.is_fresh(self, id)


func pick_stored(key: String) -> Dictionary:
	return Placing.pick_stored(self, key)


func next_stored(id: String) -> Dictionary:
	return Placing.next_stored(self, id)


func _take_stored(id: String) -> Dictionary:
	return Placing._take_stored(self, id)


func place_stored(id: String, tile: Vector2i, turn: int, now: float) -> Dictionary:
	return Placing.place_stored(self, id, tile, turn, now)


func was_made(id: String, now: float, by_hand := true) -> void:
	Placing.was_made(self, id, now, by_hand)


func move_thing(thing: Dictionary, tile: Vector2i, turn: int) -> bool:
	return Placing.move_thing(self, thing, tile, turn)


func put_away(item: Dictionary, from: Dictionary = state.home) -> void:
	Placing.put_away(self, item, from)


func is_on(item: Dictionary) -> bool:
	return Placing.is_on(self, item)


func switch(item: Dictionary) -> bool:
	return Placing.switch(self, item)


func set_on(table: Dictionary, kind: String, id: String) -> bool:
	return Placing.set_on(self, table, kind, id)


func take_held(table: Dictionary) -> Dictionary:
	return Placing.take_held(self, table)


func things_placed() -> int:
	return Placing.things_placed(self)


# --- In core/growing.gd ---------------------------------------------------------------------------------------


func _stage_seconds(id: String) -> float:
	return Growing._stage_seconds(self, id)


func _add_plant(id: String, tile: Vector2i, from: String, now: float) -> Dictionary:
	return Growing._add_plant(self, id, tile, from, now)


func plant_seed(id: String, tile: Vector2i, now: float) -> Dictionary:
	return Growing.plant_seed(self, id, tile, now)


func unplant(plant: Dictionary) -> bool:
	return Growing.unplant(self, plant)


func care(plant: Dictionary, now: float) -> bool:
	return Growing.care(self, plant, now)


func pick(plant: Dictionary, now: float) -> Dictionary:
	return Growing.pick(self, plant, now)


func give_away(plant_id: String) -> bool:
	return Growing.give_away(self, plant_id)


func give_gift(plant_id: String) -> bool:
	return Growing.give_gift(self, plant_id)


func give_dish(dish: String) -> bool:
	return Growing.give_dish(self, dish)


func _advance_plants(now: float) -> void:
	Growing._advance_plants(self, now)


# --- In core/gathering.gd -------------------------------------------------------------------------------------


func pickups(place: String, now: float) -> Array:
	return Gathering.pickups(self, place, now)


func _leave_extras(place: String, now: float) -> void:
	Gathering._leave_extras(self, place, now)


func new_seed(areas: Array, place := "") -> String:
	return Gathering.new_seed(self, areas, place)


func plant_places(id: String) -> Array:
	return Gathering.plant_places(self, id)


func take(place: String, index: int, now := -1.0) -> String:
	return Gathering.take(self, place, index, now)


func has_lying(place: String, kind: String, now: float) -> bool:
	return Gathering.has_lying(self, place, kind, now)


func where_is(kind: String, now: float) -> Dictionary:
	return Gathering.where_is(self, kind, now)


func _more_at(place: String, kind: String, now: float) -> float:
	return Gathering._more_at(self, place, kind, now)


# --- In core/arrivals_at_home.gd ------------------------------------------------------------------------------


func creature_step(id: String) -> String:
	return ArrivalsAtHome.creature_step(self, id)


func needs_met(id: String) -> bool:
	return ArrivalsAtHome.needs_met(self, id)


func _bring_crablets(now: float) -> void:
	ArrivalsAtHome._bring_crablets(self, now)


func _check_creatures(now: float) -> void:
	ArrivalsAtHome._check_creatures(self, now)


func _check_wonders(now: float) -> void:
	ArrivalsAtHome._check_wonders(self, now)


# --- In core/crab_walk.gd -------------------------------------------------------------------------------------


func _own_stay() -> float:
	return CrabWalk._own_stay(self)


func _score(place: String, now: float) -> float:
	return CrabWalk._score(self, place, now)


func _choose_heading(now: float) -> void:
	CrabWalk._choose_heading(self, now)


func walk_seconds() -> float:
	return CrabWalk.walk_seconds(self)


func skip_walk(now: float) -> bool:
	return CrabWalk.skip_walk(self, now)


func turn_back(now: float) -> bool:
	return CrabWalk.turn_back(self, now)


func bound_for() -> String:
	return CrabWalk.bound_for(self)


func walk_left(now: float) -> float:
	return CrabWalk.walk_left(self, now)


func can_go() -> Array:
	return CrabWalk.can_go(self)


func go_to(place: String, now: float) -> bool:
	return CrabWalk.go_to(self, place, now)


func set_off(now: float) -> void:
	CrabWalk.set_off(self, now)


func ask_to_stay(now: float) -> void:
	CrabWalk.ask_to_stay(self, now)


func scratch() -> void:
	CrabWalk.scratch(self)


func mood(now: float, light: String) -> String:
	return CrabWalk.mood(self, now, light)


func _depart(at: float) -> void:
	CrabWalk._depart(self, at)


func _arrive(at: float) -> void:
	CrabWalk._arrive(self, at)


func _advance_crab(now: float, was_away: bool) -> void:
	CrabWalk._advance_crab(self, now, was_away)
