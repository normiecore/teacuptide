class_name Hands
extends Node
## Pressing, lifting, carrying, dropping and turning things. Everything here is about weight.

const HOLD := 0.26  ## Seconds a finger rests on a thing before it comes loose.
const ABOVE := 74.0  ## How far above the finger a carried thing hangs, so the thumb never hides it.
const WARM := 8.0  ## Seconds a touch or a drop is remembered. Its tokens go sooner, unless they ask something (play/arrange.gd, _stays).
const NUDGE := 2.6  ## Tiles. How far something long may move over to have room side on.
const RUN := 1.0  ## Seconds more, without moving, after which a piece of fence brings the whole run.
const STILL := 12.0  ## Points a finger may move in that time.
const STAYED := 24.0  ## Points within which something held is let go where it was, in the tray or in the garden. A finger trembles a little.
const SWAPS := 0.2  ## Seconds something is held over another before that one hops to where it would go. Passing over it does nothing.
const ASTRAY := 1.6  ## Metres. With nothing free this near, what was carried goes back to where it stood.
const LITTLE := 0.3  ## How high a thing comes off the ground under a finger that is still, in metres. Carried, it hangs higher.
const EDGE := 44.0  ## Points from a side of the screen within which the view slides that way while something is carried.
const SLIDE := 430.0  ## How fast it slides at the very edge, in points a second.
const MATTER := {"hut": "wood", "cottage": "stone", "perch_post": "wood", "small_pond": "stone", "burrow_box": "wood", "shell_chime": "wood", "arbour": "wood",
	"low_wall": "stone", "steps": "stone", "little_boat": "wood", "keepsake_shelf": "wood", "low_shelf": "wood", "tall_shelf": "wood", "wide_shelf": "wood", "tea_dresser": "wood", "tarp_shelter": "wood", "bench": "wood", "short_bench": "wood", "long_bench": "wood", "lantern": "stone", "washing_line": "wood", "short_washing_line": "wood", "long_washing_line": "wood", "water_bowl": "stone",
	"flat_stone": "stone", "path": "stone", "fence": "wood", "pot": "stone", "rug": "cloth", "small_rug": "cloth", "large_rug": "cloth", "table": "wood", "long_table": "wood", "hammock": "cloth",
	"sewing_basket": "cloth", "knitting_basket": "cloth", "mending_tray": "wood", "fire_ring": "stone",
	"sandcastle": "earth", "driftwood_arch": "wood", "lantern_string": "wood", "feast_table": "wood", "small_sandcastle": "wood", "small_driftwood_arch": "wood",
	"small_lantern_string": "wood", "small_feast_table": "wood", "parcel": "cloth", "guest_book": "wood", "patchwork": "cloth", "patchwork_cushion": "cloth",
	"crab_nook": "wood", "shell_smooth": "stone", "shell_ridged": "stone", "half_shell": "stone", "deep_bell": "wood", "humming_shell": "stone", "tin_bath": "metal", "big_teapot": "stone", "ferry_bucket": "wood", "first_cup": "stone", "door_lamp": "metal", "doorstep_shell": "stone"}
const RIGHT_OVER := 40.0  ## How near on the screen a present is right over somebody.
const SMALL := ["gift", "dye", "dish", "keepsake", "garment"]  ## Small things out of the satchel, carried to someone or something.
const FACE_LIFT := 4.4
const FACE_ON := 0.62  ## The view's turn from which the crab's face can be seen under the garden's edge.
const FACING := 3.4  ## Seconds the view stays on its face after a present, to see how it was taken.
const HEAVY := {"stone": 1.0, "wood": 0.8, "metal": 0.8, "earth": 0.4, "cloth": 0.35}

var game: Node
var carrying := {}  ## What is in the hand: id, how, plant, turn, uid, node and where it hangs. Empty if nothing.
var finger := Vector2.ZERO
var _press := -1
var _press_for := 0.0
var _warm := -1
var _warm_for := 0.0
var _pivot := {}  ## What was last turned where it stands: {uid, tile, turn, about}. All its turns go round the same middle.
var warmed := 0  ## How many times something has been set down or finished.
var _patch := Node3D.new()  ## The dark patch where a carried thing will land.
var free: FreeSquares  ## And every square near it that it could stand on.
var water: WaterSquares  ## And those that it would water.
var _patches: Array[Node3D] = []  ## The same for whatever goes along with it.
var _sliding := Vector2.ZERO
var _other := {}  ## Another finger, while one is carrying: {index, at, for}.
var _dust: Array[MeshInstance3D] = []
var _dust_t := 9.0
var _dust_at := Vector3.ZERO
var _dust_size := 1.0
var _put_at := -99.0  ## When something from the satchel was last in the hand.
var _facing := 0.0
var _faced_from := INF  ## The turn the view goes back to afterwards.


func _init(main: Node) -> void:
	game = main
	free = FreeSquares.new(main)
	water = WaterSquares.new(main)


func build() -> void:
	Contact.under(_patch, Vector2(0.62, 0.62), 0.9)
	_patch.visible = false
	game.add_child(_patch)
	for i in 14:
		var m := MeshKit.new(i)
		if i % 2:
			m.ball(Vector3.ZERO, Vector3(0.075, 0.06, 0.07), Color("8a6a50"), 6, 4, 0.1)
		else:
			m.blade(Vector3(0, -0.06, 0), Vector3(0.05, 0.2, 0), 0.05, Color("5f8a45"), Color("b3ca74"), 0.2, 0.0)
		_dust.append(game.look.put(m, game, Vector3.ZERO, false))
		_dust[-1].visible = false


static func matter(id: String) -> String:
	var later: Variant = FurnitureModels.fact("MATTER", id)
	return later if later != null else MATTER.get(id, "earth")


func busy() -> bool:
	return not carrying.is_empty()


## Whether this thing is in the hand, by itself or along with others.
func holds(uid: int) -> bool:
	return busy() and (int(carrying.uid) == uid or carrying.get("riders", []).any(func(r: Dictionary) -> bool: return r.uid == uid))


## Which floor of a house is looked into while something is carried: the one it was on, or else the player's.
func is_high() -> bool:
	var tile: Vector2i = game.walker.tile
	if carrying.get("how", "") == "move" and not game.sim.by_uid(int(carrying.uid)).is_empty():
		tile = Sim.tile_of(game.sim.by_uid(int(carrying.uid)))
	return House.is_up(tile)


## How far the garden is held up the screen, in metres at the usual zoom. It moves up out of the way of the satchel, and
## stays there until what came out of it is let go, or the ground would slide away under the finger just as somebody
## aims. A present goes to the crab's face, which hangs in front of the garden, so that comes up a little further.
func lift_view() -> float:
	if game.close.has_view():
		return 0.0
	if carrying.get("how", "") in ["gift", "dish"] or _facing > 0.0:
		return FACE_LIFT
	if game.hud.cloth.open or carrying.get("how", "") in ["seed", "potted", "stored", "made", "keepsake", "dye", "garment"]:
		_put_at = game.time()
	return 2.6 if game.time() - _put_at < 1.2 else 0.0  # The picture stays put until what was let go has landed.


# --- Pressing -----------------------------------------------------------------------------------------------------


## How far the last touch asked about was from the thing it met, in points, or INF if it only met the ground there.
var gap_to_thing := INF
var _met: Array[MeshInstance3D] = []  ## What that touch met, if it met a thing itself and not only the ground near one.


## The thing under a touch: by what you can see of it first, then by the ground it stands on. One that is touched itself is
## what is meant, unless the middle of something in front of it is nearer to the finger.
func thing_at(at: Vector2) -> Dictionary:
	var sim: Sim = game.here_sim()
	var home: Home = game.here_home()
	var origin: Vector3 = game.view.project_ray_origin(at)
	var ray: Vector3 = game.view.project_ray_normal(at)
	var tile: Variant = home.tile_under(origin, ray)
	var best := {}
	var near := 26.0
	var met := {}
	var near_met := INF
	var gaps := {}  # Whatever is within reach, with how near it is and how far from the eye.
	var inv := home.global_transform.affine_inverse()
	var shut: Array = home.houses.hit(inv * origin, (inv.basis * ray).normalized())  # Nothing is touched through a roof.
	var far: float = shut[0]
	_met = []
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		var layer: int = game.content.layer_of(thing.id)
		if layer in [Content.GROUND, Content.LAND, Content.SURFACE, Content.HOUSE]:
			continue
		var node: Node3D = home.things[int(thing.uid)]
		if not node.visible or not game.inside.reaches(Sim.tile_of(thing)):
			continue
		var points: Array[Vector3] = ObjectModels.touch_points(thing.id)
		if thing.has("stage"):
			points = [Vector3(0, PlantModels.height(thing.id, int(thing.stage)) * 0.5, 0)]
		var skin: Array[MeshInstance3D] = []
		skin.assign(node.get_children().filter(func(part: Node) -> bool: return part is MeshInstance3D and part.visible))
		var reached := Ashore.along(skin, origin, ray)
		var gap := INF
		var away := INF
		for point in points:
			var place := node.global_transform * point
			if game.screen_gap(place, at) < gap:
				gap = game.screen_gap(place, at)
				away = origin.distance_to(place)
		if reached < far:
			far = reached
			met = thing
			_met = skin
			near_met = gap
		if gap < (near if layer != Content.RIM else 11.0):  # Edging is thin, and whatever is in the bed is wanted more often.
			gaps[thing.uid] = [thing, gap, away]
	if not met.is_empty():
		best = met
		near = near_met
	for one: Array in gaps.values():
		if one[1] < near and one[2] < far:
			best = one[0]
			near = one[1]
	gap_to_thing = near if not best.is_empty() else INF
	if best.is_empty() and tile != null and (shut.size() < 2 or shut[1] != tile):
		if not UnderGlass.is_overhead(sim, tile):  # Beneath pots that hang there is only the ground.
			best = sim.plant_at(tile)
			if best.is_empty():
				best = sim.item_at(tile)
		if best.is_empty():
			best = sim.item_at(tile, true)
		if best.is_empty():
			best = Land.at(sim, tile)
			if Groundwork.is_drawn(best):  # That changes with the Build button, and is never in the hand.
				best = {}
	return best


## Whether the last touch asked about was on a thing itself, and not only near one.
func is_on_it() -> bool:
	return not _met.is_empty()


## Whether the thing that was touched last stands in front of somewhere, and so hides it.
func hides(place: Vector3) -> bool:
	var eye: Vector3 = game.view.global_position
	return _met.all(is_instance_valid) and Ashore.along(_met, eye, eye.direction_to(place)) < eye.distance_to(place) - 0.3


## It dips the moment the finger lands. The ground never does, however it was laid: a touch there only walks.
func press(at: Vector2) -> void:
	var thing := thing_at(at)
	if thing.is_empty():
		return
	_press = int(thing.uid)
	_press_for = 0.0
	if not is_underfoot(thing.id):
		_squash(_press, 0.07, 0.09)


## Laid grass and boards, paths, and the edging that lies along them.
func is_underfoot(id: String) -> bool:
	var layer: int = game.content.layer_of(id)
	return layer == Content.LAND or layer == Content.GROUND and not ObjectModels.is_seat(id) or layer == Content.RIM and not Rims.stands(id)


func unpress() -> void:
	game.holding.unpress()
	if _press >= 0 and not is_underfoot(game.sim.by_uid(_press).get("id", "")):
		_squash(_press, 0.0, 0.18)
	_press = -1


func _squash(uid: int, amount: float, seconds: float) -> void:
	if game.home.things.has(uid):
		game.home.move(uid).tween_property(game.home.things[uid], "scale", Vector3(1.0 + amount * 0.5, 1.0 - amount, 1.0 + amount * 0.5), seconds).set_ease(Tween.EASE_OUT)


func step(dt: float) -> void:
	_warm_for -= dt
	_animate_dust(dt)
	_look_away(dt)
	if _press >= 0 and game.hud.is_open():  # What has just opened hears of that finger now, and not the garden.
		unpress()
	if _press >= 0:
		_press_for += dt
		if _press_for > HOLD:
			var thing: Dictionary = game.sim.by_uid(_press)
			_press = -1
			if game.content.layer_of(thing.get("id", "")) == Content.LAND and not Land.can_lift(game.sim, thing):
				game.forget_tap()
				game.sound.effect("tap", 0.7, 0.7)
				game.hud.say(game.words.hints.land_used if Land.is_bare(game.sim, thing) else game.words.hints.land_full, 4.0)
			elif not thing.is_empty() and game.uses.pick_up(thing, finger):
				game.forget_tap()
			elif not thing.is_empty():
				game.forget_tap()
				game.chores.finish_now(int(thing.uid))
				lift({"id": thing.id, "how": "move", "thing": thing, "plant": thing.has("stage"), "turn": int(thing.get("turn", 0)), "uid": int(thing.uid), "by_hold": true}, game.home.things[int(thing.uid)])
	if busy():
		_carry(dt)
		if carrying.has("by_itself"):
			_go_to_face(dt)
	else:
		_patch.visible = false
		_show_patches([])
		_sliding = Vector2.ZERO
	free.step(carrying, dt)
	water.step(carrying, dt)


# --- Lifting ------------------------------------------------------------------------------------------------------


## Something from the satchel is in the hand at once. `how` is seed, stored, made, or one of SMALL. It can be `like`
## another that stands there already: turned the same way, and in its colour if it is made new.
func take_out(how: String, id: String, like := {}) -> bool:
	if how == "made":
		if not game.sim.make(id, like.get("other", false) if like.has("id") else null):  # Another like it is of the same.
			return false
		if like.get("skin") != null:
			for i in int(game.content.objects[id].get("gives", 1)):
				game.sim.state.bag.stored_items[-1 - i].skin = like.skin
	var node := Node3D.new()
	game.home.add_child(node)
	var fresh: bool = how in ["made", "stored"] and game.sim.is_fresh(id)
	var mesh: Mesh
	match how:
		"seed": mesh = PlantModels.body(id, 0, true)
		"potted": mesh = PlantModels.body(id, int(MakeSpace.next_potted(game.sim, id).stage))
		"gift", "dye": mesh = PlantModels.gift(Tea.plant_of(id)) if id != Wardrobe.OWN else ObjectModels.whole("water_bowl", "")
		"dish": mesh = FoodModels.bowl(id)
		"garment": mesh = game.dressing.in_hand(int(id))
		"keepsake": mesh = FoodModels.keepsake(id)
		_: mesh = SewingModels.stored(game.sim, id) if SewingModels.has(id) else ObjectModels.whole(PartBuilt.shown(id, Stages.built(game.sim.next_stored(id))), FurnitureModels.dye_of(game.sim.next_stored(id)))
	var part: MeshInstance3D = game.look.put_mesh(mesh, node)
	if fresh:  # Pale, like unfired clay, until it has been put together.
		part.set_instance_shader_parameter("ghost", 1.0)
	var inv: Transform3D = game.home.global_transform.affine_inverse()
	var at := finger - Vector2(0, ABOVE)
	node.position = inv * (game.view.project_ray_origin(at) + game.view.project_ray_normal(at) * game.view.focus_distance * 0.8)
	lift({"id": id, "how": how, "plant": how in ["seed", "potted"], "turn": int(like.get("turn", 0)), "uid": -1, "fresh": fresh}, node)
	return true


## A present given with the button in the satchel: it goes to the crab's face by itself.
func hold_out(id: String) -> void:
	finger = game.view.get_viewport().get_visible_rect().size * Vector2(0.5, 0.72)
	if take_out("gift", id):
		carrying.by_itself = 0.0


func _go_to_face(dt: float) -> void:
	carrying.by_itself += dt
	if carrying.by_itself > 0.3 and not game.view.is_position_behind(game.crab.face()):
		finger = finger.lerp(game.view.unproject_position(game.crab.face()) + Vector2(0, ABOVE * 0.6), 1.0 - exp(-dt * 7.0))
	if carrying.by_itself > 1.15:
		hand_over()


## Something on its way to the crab by itself is given now. Nothing else can be touched while it is in the hand.
func hand_over() -> void:
	if carrying.has("by_itself"):
		carrying.face = true
		carrying.stow = false
		let_go()


func lift(job: Dictionary, node: Node3D) -> void:
	game.on_walls.lifted(job)
	carrying = job
	job.node = node
	job.at = node.position
	job.from = finger
	job.off = node.position - _point_over_ground(finger - Vector2(0, ABOVE))
	job.seen = game.view.shot
	job.settles = 0.0
	job.last = node.position
	job.swing = Vector3.ZERO
	job.up = 0.0
	job.stow = false
	job.tile = null
	job.fits = []
	job.can_stow = job.how != "move" or not job.plant or not game.sim.is_first_visit()
	job.moved = 0.0
	job.held = 0.0
	job.riders = []
	_other = {}
	if job.how == "move":
		game.home.hold(job.uid, true)
		if job.has("crew"):  # Several that were chosen: just those, whatever else stands on them.
			_bring(job, job.crew, false)
		elif not job.plant:
			_bring(job, [job.thing])
	if job.how not in SMALL:
		job.fits = _places_for(job)
		if job.fits.is_empty() and job.how != "move" and _can_turn(job):  # There may be room for it side on.
			var as_made: int = job.turn
			job.turn = (as_made + 1) % 4
			job.fits = _places_for(job)
			if job.fits.is_empty():
				job.turn = as_made
	if not job.plant and game.content.layer_of(job.id) == Content.LAND:
		game.home.stake_out(job.fits)
	game.space.begin(job)
	game.hud.eager = job.can_stow
	game.hud.hush()
	if game.chores._errand != game.walker.errand:  # Whoever is at work keeps at it.
		game.walker.stop()
	# It comes loose: a small stretch, some earth, and it swings free.
	var t: Tween = game.home.move(job.uid) if job.uid >= 0 else node.create_tween()
	t.tween_property(node, "scale", Vector3(0.93, 1.12, 0.93), 0.10)
	t.tween_property(node, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	game.sound.effect("pick", 1.0, 0.8)
	game.buzz(0.3)
	if job.how in ["gift", "dish"] and game.mode == game.Mode.HOME and game.view.can_move() and not game.rooms.on():
		_faced_from = game.view.turn if _faced_from == INF else _faced_from
		game.view.swing(FACE_ON, 0.7)
	if job.how == "move":
		puff(game.home.to_global(node.position + _up(job.get("on_wall", false))), 0.55)
		game.sim.mark_seen("lifted")


## What comes along with a thing. `crew` is the thing itself and the rest of its run, which go together or not at all.
## What stands on a rug or a path goes too if there is room for all of it, and otherwise stays. Pots keep their plants.
## Each rider is {uid, node, at, loose, k}: `at` is its place seen from the thing in the hand, `loose` whether it may
## stay behind, and `k` how far it has been lifted.
func _bring(job: Dictionary, crew: Array, rest_too := true) -> void:
	var sim: Sim = game.sim
	var before := {}
	for rider: Dictionary in job.riders:
		before[rider.uid] = rider.k
	job.crew = crew
	job.on = Groups.standing_on(sim, crew) if rest_too else []
	job.riders = []
	var rest: Transform3D = game.home.rest_of(job.thing).affine_inverse()
	for thing: Dictionary in crew + job.on:
		var loose: bool = Groups._has(job.on, thing)
		var all := [thing] if int(thing.uid) != job.uid else []
		if game.content.is_planter(thing.id):
			for cell: Vector2i in Groups.cells(sim, thing):
				all.append_array(sim.plants_at(cell))
		for one: Dictionary in all:
			var uid := int(one.uid)
			game.chores.finish_now(uid)
			game.home.hold(uid, true)
			job.riders.append({"uid": uid, "node": game.home.things[uid], "at": rest * game.home.rest_of(one), "loose": loose,
				"k": before.get(uid, 1.0 if int(thing.uid) == job.uid else 0.0)})
	job.way = Groups.in_the_way(sim, crew)
	job.way_all = Groups.in_the_way(sim, crew + job.on)


## Where each of these goes when the thing in the hand is let go on a tile.
func _moves_to(job: Dictionary, things: Array, tile: Vector2i) -> Array:
	return things.map(func(t: Dictionary) -> Dictionary: return Groups.along(game.sim, job.thing, t, tile, job.turn))


## The finger has stayed where it was, so the whole run is wanted.
func _lift_run(job: Dictionary) -> void:
	var run := Groups.run_of(game.sim, job.thing)
	if run.size() < 2:
		return
	_bring(job, run)
	job.fits = _places_for(job)
	game.sound.effect("tap", 1.4, 1.0)
	game.buzz(0.7)


func _size_of(job: Dictionary) -> Vector2i:
	return Vector2i.ONE if job.plant else game.content.size_of(job.id, int(job.get("turn", 0)))


## A friend has left something while a thing is in the hand.
func look_again() -> void:
	if busy() and carrying.how not in SMALL and carrying.how != "crab":
		carrying.fits = _places_for(carrying)
		game.space.begin(carrying)


## Everywhere it could go. Worked out once for each way it is turned, because hardly anything else moves while it is
## carried. See look_again. Afterwards job.whole has the tiles where there is room for what stands on it, too, and job.across
## those where it would stand half in a room and half out.
func _places_for(job: Dictionary) -> Array:
	var out := []
	var crew: Array = job.get("crew", [])
	job.whole = {}
	job.across = {}
	if job.get("hangs", false) or job.get("on_wall", false):
		job.walls = game.on_walls.places(int(job.uid), job.id)
		if not job.has("hangs"):
			job.rims = job.walls
			return job.walls.map(func(p: Array) -> Vector2i: return p[0])
	if not job.plant and crew.size() < 2 and game.content.layer_of(job.id) == Content.RIM:
		job.rims = _lines_for(job)
		for one: Array in job.rims:
			if one[0] not in out:
				out.append(one[0])
		return out
	for level: String in game.sim.levels():
		for t: Vector2i in game.sim.tiles_of(level) if job.plant else game.sim.tiles_for(job.id, level):
			if House.is_up(t) != is_high() and (House.is_up(t) or not House.at(game.sim, t).is_empty()):  # The other floor is out of sight.
				continue
			if game.together.is_building_on_any(_would_cover(job, crew, t)):
				continue
			if crew.size() > 1:
				if not Groups.fits(game.sim, job.way, _moves_to(job, crew, t)):
					continue
			elif not (game.sim.can_plant(t, job.uid, job.id) if job.plant else game.sim.can_place(job.id, t, job.turn, job.uid)):
				continue
			out.append(t)
			if not job.plant and House.is_across(game.sim, game.sim.cells(job.id, t, job.turn)):
				job.across[t] = true
			if not job.get("on", []).is_empty() and Groups.fits(game.sim, job.way_all, _moves_to(job, crew + job.on, t)):
				job.whole[t] = true
	job.swaps = _swaps_for(job, crew, out)
	out.append_array(job.swaps.keys())
	return out


## The tiles where something stands that would change places with what is in the hand, and what that is: {tile: uid}.
func _swaps_for(job: Dictionary, crew: Array, free: Array) -> Dictionary:
	var out := {}
	if job.get("how") != "move" or crew.size() > 1:
		return out
	var way: Dictionary = {} if job.plant else job.way
	for other: Dictionary in game.sim.state.home.plants if job.plant else game.sim.state.home.items:
		var t := Sim.tile_of(other)
		if t in free or out.has(t) or House.is_up(t) != is_high() and (House.is_up(t) or not House.at(game.sim, t).is_empty()):
			continue
		if not Groups.swapped(game.sim, job.thing, job.turn, other, way).is_empty() and not game.together.is_building_on_any(_would_cover(job, crew, t)):
			out[t] = int(other.uid)
	return out


## Whatever would change places with what is in the hand hops over to where that stood, and back again if it is carried on.
func _show_swap(job: Dictionary, dt: float) -> void:
	var carried: bool = not job.has("by_hold") or job.moved > STAYED  # Held where it is, it is only over a neighbour because it is seen above the finger.
	var over: int = job.get("swaps", {}).get(job.tile, -1) if job.tile != null and not job.stow and carried else -1
	job.over_for = job.get("over_for", 0.0) + dt if over == job.get("over", -1) else 0.0
	job.over = over
	if not job.get("aside", {}).is_empty() and job.aside.of != over:
		_nobody_aside(job)
	elif over >= 0 and job.get("aside", {}).is_empty() and job.over_for > SWAPS:
		_step_aside(job, game.sim.by_uid(over))
		game.sound.effect("tap", 1.2, 0.5)
		game.buzz(0.15)
	if job.get("aside", {}).is_empty():
		return
	job.aside.k = minf(1.0, job.aside.k + dt / 0.28)
	var k := smoothstep(0.0, 1.0, job.aside.k)
	for one: Array in job.aside.nodes:  # Every frame, because the home puts everything back in its place now and then.
		if game.home.things.has(one[0]):
			game.home.things[one[0]].position = one[1].lerp(one[2], k) + Vector3(0, sin(k * PI) * 0.5, 0)


func _step_aside(job: Dictionary, other: Dictionary) -> void:
	if other.is_empty():
		return
	var there := other.duplicate()
	there.tile = job.thing.tile
	var by: Vector3 = game.home.rest_of(there).origin - game.home.rest_of(other).origin
	job.aside = {"of": int(other.uid), "k": 0.0, "nodes": []}
	for one: Dictionary in _with_plants(other):
		game.home.hold(int(one.uid), true)
		job.aside.nodes.append([int(one.uid), game.home.things[int(one.uid)].position, game.home.rest_of(one).origin + by])


## A pot takes along what grows in it.
func _with_plants(thing: Dictionary) -> Array:
	var out := [thing]
	if not thing.has("stage") and game.content.is_planter(thing.id):
		for cell: Vector2i in Groups.cells(game.sim, thing):
			out.append_array(game.sim.plants_at(cell))
	return out


func _glide(uid: int, to: Vector3) -> void:
	var node: Node3D = game.home.things.get(uid)
	if node == null:
		return
	var t: Tween = game.home.move(uid)
	game.home.falling[uid] = true  # Nothing that shakes it stops it on the way.
	var from := node.position
	t.tween_method(func(k: float) -> void: node.position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.5, 0), 0.0, 1.0, 0.28).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: game.home.falling.erase(uid))


## Every line edging could lie on, as [tile, which side of it].
func _lines_for(job: Dictionary) -> Array:
	var out := []
	var known := [Rims.all(game.sim), game.sim.standing()]
	var walls: Dictionary = House.plan(game.sim).sides
	var inner := Inner.is_wall(job.id)
	for level: String in game.sim.levels():
		for t: Vector2i in game.sim.tiles_of(level):
			if House.is_up(t) != is_high() and (House.is_up(t) or not House.at(game.sim, t).is_empty()):  # The other floor is out of sight.
				continue
			for side in 4:
				# A line between two tiles is only counted from one of them.
				if walls.get(Rims.line(t, side), [t, side, "open"])[2] != "open":  # It would take the place of the wall.
					continue
				if inner and not Inner.is_inside(game.sim, t, side):
					continue
				if job.id == Ladders.ID and not Ladders.is_rise(Ladders.rise(game.sim, t, side)):
					continue
				if (side == 0 or side == 3 or game.sim.terrace_of(t + Rims.SIDES[side]) != level) and Rims.fits(game.sim, t, side, job.uid, known):
					out.append([t, side])
	return out


## The middle of a side of a tile.
func rim_at(tile: Vector2i, side: int) -> Vector3:
	return game.home.tile_middle(tile) + Vector3(Rims.SIDES[side].x, 0, Rims.SIDES[side].y) * 0.5


## The tiles it would stand on there, with the rest of its run.
func _would_cover(job: Dictionary, crew: Array, tile: Vector2i) -> Array:
	if crew.size() < 2:
		if job.plant:
			return [tile]
		return game.sim.cells(job.id, tile, job.turn)
	var out := []
	for m: Dictionary in _moves_to(job, crew, tile):
		out.append_array(game.sim.cells(m.thing.id, m.tile, m.turn))
	return out


# --- Carrying -----------------------------------------------------------------------------------------------------


func _carry(dt: float) -> void:
	var job := carrying
	if job.how == "crab":
		game.crabs.carry(job, dt)
		_patch.visible = false
		return
	if job.how == "move":  # It is made afresh if a friend waters it, or it grows, in the hand.
		job.node = game.home.things[int(job.uid)]
		for rider: Dictionary in job.get("riders", []):
			rider.node = game.home.things[rider.uid]
	var node: Node3D = job.node
	if job.how in SMALL:
		_carry_gift(dt)
		return
	_slide_view(dt)
	job.held += dt
	if job.held > RUN and not job.has("asked"):
		job.asked = true
		if job.how == "move" and not job.plant and not job.has("rims") and game.content.layer_of(job.id) != Content.LAND and job.moved < STILL and Groups.joins(game.content, job.id):
			_lift_run(job)
	var hang := _point_over_ground(finger - Vector2(0, ABOVE))
	job.moved = maxf(job.moved, finger.distance_to(job.from))
	if job.seen != game.view.shot:  # Inside a house the whole room comes into view now. Under a finger that is still, the thing stays where it stood.
		job.seen = game.view.shot
		job.settles = 0.8
	if job.settles > 0.0:
		job.settles -= dt
		if job.moved < STILL:
			job.off = job.at - hang
	if job.how == "move":  # It starts where it stood, and comes to the finger as the finger moves.
		hang += job.off * (1.0 - smoothstep(10.0, 90.0, job.moved))
	var half := Vector2(_size_of(job) - Vector2i.ONE) * 0.5
	var best: Variant = null
	var score := INF
	var wall: Array = game.on_walls.over(job)
	node = job.node
	if not wall.is_empty():
		best = wall
	for one: Array in job.get("rims", []) if not job.on_wall else []:  # It turns itself to lie along the nearest line.
		var p := rim_at(one[0], one[1])
		var s: float = Vector2(p.x - hang.x, p.z - hang.z).length() + absf(p.y - hang.y) * 0.8 - (0.08 if one[0] == job.tile and one[1] == job.turn else 0.0)
		if s < score:
			score = s
			best = one
	if best != null:
		job.turn = best[1]
		best = best[0]
	var aloft: Variant = _pot_overhead(job) if job.plant else null
	if aloft != null:
		best = aloft
	for t: Vector2i in job.fits if not job.has("rims") and not job.on_wall and aloft == null else []:
		var p: Vector3 = game.home.tile_middle(t) + Vector3(half.x, 0, half.y)
		var s: float = Vector2(p.x - hang.x, p.z - hang.z).length() + absf(p.y - hang.y) * 0.8 + game.space.cost(job, t) + (game.space.LAST if job.across.has(t) else 0.0)
		if s < score:
			score = s
			best = t
	if job.how == "move" and score > ASTRAY and best != null and not job.has("rims") and not job.on_wall and crew_of(job) < 2 and Sim.tile_of(job.thing) in job.fits:
		best = Sim.tile_of(job.thing)
	job.tile = best
	job.stow = job.can_stow and game.hud.satchel_has(finger)
	game.space.over(job)
	_show_swap(job, dt)
	job.up = lerpf(job.up, 1.0, 1.0 - exp(-dt * 10.0))
	var rest := hang
	if not wall.is_empty():
		rest = game.on_walls.rest(best, job.turn) - Vector3(Rims.SIDES[job.turn].x, 0, Rims.SIDES[job.turn].y) * OnWalls.OUT
	elif best != null:
		rest = game.home.thing_middle(job.id, best, job.turn, job.plant).lerp(hang, 0.45) if aloft == null else game.home.soil_at(best)
	_swing(job, rest, dt)
	node.position = job.at + Vector3(0, (0.04 if job.on_wall else lerpf(LITTLE, 0.85, smoothstep(STAYED, STAYED * 2.0, job.moved)) if job.has("by_hold") else 0.85) * job.up + 0.03 * sin(Time.get_ticks_msec() * 0.003), 0)
	var yaw := node.rotation.y if job.plant else lerp_angle(node.rotation.y, -job.turn * PI * 0.5, 1.0 - exp(-dt * 12.0))
	node.rotation = Vector3(job.swing.x, yaw, job.swing.z)
	if job.up > 0.9:
		node.scale = node.scale.lerp(Vector3.ONE * (0.55 if job.stow else 1.0), 1.0 - exp(-dt * 12.0))
	var all_go: bool = best != null and job.whole.has(best) and not job.stow
	for rider: Dictionary in job.riders:
		rider.k = lerpf(rider.k, float(all_go or not rider.loose), 1.0 - exp(-dt * 11.0))
		var to: Transform3D = node.transform * rider.at
		rider.node.transform = to if rider.k > 0.99 else game.home.rest_of(game.sim.by_uid(rider.uid)).interpolate_with(to, rider.k)
	_show_patches(_moves_to(job, job.crew.slice(1), best) if _shows_run(job) else [])
	_patch.visible = best != null and not job.stow and not job.on_wall
	if _patch.visible:
		var size := _size_of(job)
		var to: Vector3 = game.home.to_global(game.home.thing_middle(job.id, best, job.turn, job.plant) + Vector3(0, 0.02, 0))
		_patch.global_position = _patch.global_position.lerp(to, 1.0 - exp(-dt * 24.0)) if job.get("shown", false) else to
		job.shown = true
		_patch.global_rotation = Vector3(0, game.crab.yaw(), 0)
		_patch.scale = Vector3(size.x, 1, size.y)
		if job.has("rims"):
			_patch.global_position = game.home.to_global(rim_at(best, job.turn) + Vector3(0, 0.02, 0))
			_patch.scale = Vector3(1.0, 1, 0.3) if int(job.turn) % 2 == 0 else Vector3(0.3, 1, 1.0)


func crew_of(job: Dictionary) -> int:
	return job.get("crew", []).size()


func _shows_run(job: Dictionary) -> bool:
	return job.tile != null and not job.stow and job.get("crew", []).size() > 1


func _show_patches(moves: Array) -> void:
	while _patches.size() < moves.size():
		_patches.append(Node3D.new())
		Contact.under(_patches[-1], Vector2(0.62, 0.62), 0.9)
		game.add_child(_patches[-1])
	for i in _patches.size():
		var on := i < moves.size()
		if on:
			var m: Dictionary = moves[i]
			var size: Vector2i = game.content.size_of(m.thing.id, m.turn)
			var to: Vector3 = game.home.to_global(game.home.thing_middle(m.thing.id, m.tile, m.turn, false) + Vector3(0, 0.02, 0))
			_patches[i].global_position = _patches[i].global_position.lerp(to, 0.35) if _patches[i].visible else to
			_patches[i].global_rotation = Vector3(0, game.crab.yaw(), 0)
			_patches[i].scale = Vector3(size.x, 1, size.y)
		_patches[i].visible = on


## A finger held near a side of the screen slides the view that way, faster the nearer it is, so that something can be
## carried to another terrace. The top is higher up for a finger, because the thing hangs above it.
func _slide_view(dt: float) -> void:
	var size: Vector2 = game.view.get_viewport().get_visible_rect().size
	var way := Vector2.ZERO
	if game.mode == game.Mode.HOME and carrying.moved > 20.0 and not game.hud.satchel_has(finger) and game.view.can_move():
		var top := ABOVE + 60.0
		way.x = clampf((finger.x - size.x + EDGE) / EDGE, 0.0, 1.0) - clampf((EDGE - finger.x) / EDGE, 0.0, 1.0)
		way.y = clampf((finger.y - size.y + EDGE) / EDGE, 0.0, 1.0) - clampf((top - finger.y) / (top - 40.0), 0.0, 1.0)
	if way == Vector2.ZERO:
		if _sliding != Vector2.ZERO:  # At once, with nothing left to ease out.
			game.view.slide = game.view._slide
		_sliding = Vector2.ZERO
		return
	_sliding = _sliding.lerp(way * SLIDE, 1.0 - exp(-dt * 6.0))
	game.view.drag(-_sliding * dt)


## A second finger while the first is carrying: a tap turns what is in the hand.
func other_finger(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	if event.pressed:
		_other = {"index": event.index, "at": event.position, "since": carrying.get("held", 0.0)}
		return
	var tap: bool = _other.get("index") == event.index and event.position.distance_to(_other.at) < 24.0 and carrying.get("held", 0.0) - _other.since < 0.5
	_other = {}
	if tap:
		turn_in_hand()


func _can_turn(job: Dictionary) -> bool:
	return not (job.how in SMALL or job.how == "crab" or job.plant or job.has("rims") or job.get("on_wall", false) or game.content.layer_of(job.id) == Content.LAND)


func turn_in_hand() -> void:
	var job := carrying
	if job.is_empty() or not _can_turn(job):
		return
	for i in 4:  # Past any way round for which there is no room at all.
		job.turn = (int(job.turn) + 1) % 4
		job.fits = _places_for(job)
		game.space.begin(job)
		if not job.fits.is_empty():
			break
	job.asked = true
	game.sound.effect("tap", 1.1, 0.8)
	game.buzz(0.3)


func _swing(job: Dictionary, rest: Vector3, dt: float) -> void:
	job.at = job.at.lerp(rest, 1.0 - exp(-dt * 13.0))
	var speed: Vector3 = (job.at - job.last) / maxf(dt, 0.001)
	job.last = job.at
	job.swing = job.swing.lerp(Vector3(clampf(speed.z * 0.05, -0.32, 0.32), 0, clampf(-speed.x * 0.05, -0.32, 0.32)), 1.0 - exp(-dt * 9.0))


## Where a touch falls on the home, in the home's own space. Off the edge, it stays at the edge.
func _point_over_ground(at: Vector2) -> Vector3:
	var inv: Transform3D = game.home.global_transform.affine_inverse()
	var o: Vector3 = inv * game.view.project_ray_origin(at)
	var d: Vector3 = (inv.basis * game.view.project_ray_normal(at)).normalized()
	var best := Vector3.ZERO
	var off := INF
	for level: String in game.sim.levels():
		if level.begins_with("above_") and not is_high():
			continue
		var top: float = game.home.height_of(level)
		var sloping := Slope.kind(game.sim.state, level) != "" and d.y < -0.02
		var p: Vector3 = o + d * (game.home.meets(level, o, d, 0.85) if sloping else (top + 0.85 - o.y) / minf(d.y, -0.02))
		var r: Rect2i = Content.rect_of(level)
		if level.begins_with("above_"):
			for tile: Vector2i in game.sim.tiles_of(level):
				r = r.expand(tile).expand(tile + Vector2i.ONE) if r.has_area() else Rect2i(tile, Vector2i.ONE)
		for tile: Vector2i in Content.land_tiles(level, game.sim.state.home.terraces) if carrying.get("id") == Land.BOARDS else Land.map(game.sim).keys():
			if Land.level_at(game.sim, tile) == level:
				r = r.expand(tile).expand(tile + Vector2i.ONE)
		if Content.PATCHES.has(level) and carrying.get("id") != Land.BOARDS:  # The nearest piece of it, or it would hang over what lies between them.
			var on := Vector2(p.x + 3.3, p.z + 6.0 - Home.FRONT)
			var near := func(a: Rect2i) -> float: return on.distance_squared_to(on.clamp(Vector2(a.position), Vector2(a.end)))
			r = Content.PATCHES[level].reduce(func(a: Rect2i, b: Rect2i) -> Rect2i: return b if near.call(b) < near.call(a) else a)
		var low := Home.at(r.position)
		var high := Home.at(r.end - Vector2i.ONE)
		var past := 0.5 if sloping else 0.9  # A slope goes up to the next piece of ground, and would reach over it.
		var kept := Vector3(clampf(p.x, low.x - past, high.x + past), top, clampf(p.z, low.z - past, high.z + past))
		if sloping:
			kept.y += Slope.at(game.sim, level, Vector2(kept.x + 3.3, kept.z + 6.0 - Home.FRONT))
		# How far it is from the ground itself. Just past the edge of a higher part, the row below that is in sight, and is what they mean.
		var gap := Vector2(p.x - clampf(p.x, low.x - 0.5, high.x + 0.5), p.z - clampf(p.z, low.z - 0.5, high.z + 0.5)).length()
		if gap < off - 0.01 or (gap < 0.01 and kept.y > best.y):
			off = gap
			best = kept
	return best


func _carry_gift(dt: float) -> void:
	var job := carrying
	var node: Node3D = job.node
	var at := finger - Vector2(0, ABOVE * 0.6)
	var far: float = 8.0 if game.travel.seated else game.view.focus_distance * 0.7
	var inv: Transform3D = game.home.global_transform.affine_inverse()
	job.up = lerpf(job.up, 1.0, 1.0 - exp(-dt * 10.0))
	_swing(job, inv * (game.view.project_ray_origin(at) + game.view.project_ray_normal(at) * far), dt)
	node.position = job.at
	node.rotation = Vector3(job.swing.x, node.rotation.y + dt * 0.4, job.swing.z)
	job.stow = game.hud.satchel_has(finger)
	job.face = (job.how in ["gift", "dish"] or job.how == "keepsake" and game.story_play.would_show(job.id)) and not game.rooms.on() and not _is_over_somebody(job, at) and (near_face(at) or thing_at(at).is_empty() and (near_face(finger) or _on_crab(finger) and thing_at(finger).is_empty()))
	var near_to: float = clampf(far / 14.0, 0.5, 1.0)  # Close to, it needs no help to be seen.
	node.scale = node.scale.lerp(Vector3.ONE * (0.8 if job.stow else (2.2 if job.face else 1.8)) * near_to, 1.0 - exp(-dt * 12.0))
	if job.how in ["garment", "dye"]:
		game.dressing.held_over(at, finger, node)
	if job.how in ["gift", "dish"]:
		game.crab.look_at_point(node.global_position, 0.4)
		game.crab.wander = -1
	_patch.visible = false


## The pot that hangs where the finger is, which stands over quite other ground than it seems to.
func _pot_overhead(job: Dictionary) -> Variant:
	var near := 46.0
	var out: Variant = null
	for t: Vector2i in job.fits:
		if UnderGlass.is_overhead(game.sim, t):
			var gap: float = game.screen_gap(game.home.to_global(game.home.soil_at(t)), finger - Vector2(0, ABOVE))
			if gap < near:
				near = gap
				out = t
	return out


## Once a present has been taken, or not, the view goes back to where it was, unless the player has turned it since.
func _look_away(dt: float) -> void:
	if _faced_from == INF or carrying.get("how", "") in ["gift", "dish"]:
		return
	_facing -= dt
	if _facing > 0.0 and game.mode == game.Mode.HOME and not game.hud.cloth.open:
		return
	_facing = 0.0
	if game.mode == game.Mode.HOME and absf(wrapf(game.view.turn - FACE_ON, -PI, PI)) < 0.02:
		game.view.swing(_faced_from, 1.1)
	_faced_from = INF


## Anywhere on the crab will do for a present. Only the garden on its back is something else, and what stands in it.
func _on_crab(at: Vector2) -> bool:
	if game.travel.seated:  # Right beside its eye, which may be out of the picture. There is nobody else up here.
		return true
	if game.mode != game.Mode.HOME:
		return false
	var origin: Vector3 = game.view.project_ray_origin(at)
	var ray: Vector3 = game.view.project_ray_normal(at)
	return game.home.tile_under(origin, ray) == null and game.ashore.crab_along(origin, ray) < INF


## Whether a present is right over somebody else who would have it, and nearer to them than to the giant crab's face. Over
## somebody who wants nothing the face still counts, but not the rest of the crab, which is behind everything.
func _is_over_somebody(job: Dictionary, at: Vector2) -> bool:
	if game.mode != game.Mode.HOME:
		return false
	var face := minf(game.travel.eye_gap(at), game.screen_gap(game.crab.face(), at))
	var gap: float = minf(game.crabs.gap_to(at, finger), game.kin.gap_to(at, finger)) if job.how == "gift" else game.screen_gap(game.person.global_transform * Vector3(0, 1.0, 0), at)
	if gap < minf(RIGHT_OVER, face):
		return true
	if near_face(at):
		return false
	var over := func(place: Vector3) -> bool: return minf(game.screen_gap(place, at), game.screen_gap(place, finger)) < RIGHT_OVER
	return game.nipper.body.visible and over.call(game.nipper.head()) or _animals_about().any(over) \
		or job.how == "dish" and minf(game.crabs.gap_to(at, finger), game.kin.gap_to(at, finger)) < RIGHT_OVER


## Where the animals at home are: those with a name, and whoever is only passing through.
func _animals_about() -> Array:
	var out: Array = game.home.animals.keys().filter(func(id: String) -> bool: return game.home.animals[id].visible).map(game.home.animal_middle)
	if is_instance_valid(game.wildlife.at_home) and game.mode == game.Mode.HOME:
		for one: Critters.One in game.wildlife.at_home.ones:
			if one.spot != "air":
				out.append(one.node.global_position + Vector3(0, one.size * 0.4, 0))
	return out


func near_face(at: Vector2) -> bool:
	return game.travel.eye_gap(at) < 80.0 or game.screen_gap(game.crab.face(), at) < 90.0


# --- Letting go ---------------------------------------------------------------------------------------------------


func let_go() -> void:
	var job := carrying
	carrying = {}
	game.hud.eager = false
	game.home.stake_out([])
	if job.how == "crab":
		game.crabs.let_go(job)
		return
	if job.stow or job.tile == null or job.get("aside", {}).get("of", -2) != job.get("swaps", {}).get(job.tile, -1):
		_nobody_aside(job)
	if job.has("tray") and finger.distance_to(job.from) < STAYED:
		carrying = job
		lay_down()
		game.satchel.come_back(job.tray)
		return
	if job.has("by_hold") and job.moved <= STAYED and int(job.turn) == int(job.thing.get("turn", 0)):
		_settle(job)
		return
	if job.has("tray"):
		game.satchel.used(job.tray.thing)
	if job.how in SMALL:
		_let_go_gift(job)
		return
	if job.stow or job.tile == null:
		_put_back(job)
		return
	if job.how == "stored" and not job.get("set_down", false) and job.id in Shelf.CLAY + Shelf.LATER and _on_a_shelf(job):
		return
	game.on_walls.settle(job)
	var sim: Sim = game.sim
	var now: float = game.clock.now()
	var thing := {}
	var shuffled: Dictionary = game.space.clear(job)
	match job.how:
		"potted": thing = MakeSpace.set_down(sim, job.id, job.tile, now)
		"seed": thing = sim.plant_seed(job.id, job.tile, now)
		"move": thing = job.thing if _move(job) else {}
		_: thing = sim.place_stored(job.id, job.tile, job.turn, now)
	if thing.is_empty():
		_put_back(job)
		return
	_release(job)
	var node: Node3D = job.node
	var from := node.transform
	for rider: Dictionary in job.riders:
		rider.from = rider.node.position
	if job.how != "move":
		node.queue_free()
	game.home.refresh()
	var fresh: bool = job.get("fresh", false)
	for one: Array in job.get("swapped", []):  # On from where it had got to when this was let go.
		if game.home.things.has(one[0]):
			game.home.things[one[0]].position = one[1]
			_glide(one[0], game.home.rest_of(sim.by_uid(one[0])).origin)
	game.space.shuffle(shuffled)
	game.space.keep(shuffled, thing)
	if job.id == Land.SEED:
		_spread(thing, fresh)
	else:
		_drop(thing, from, job.riders, fresh, job.how == "seed")
	_make_room()
	if job.how in ["made", "stored"]:
		game.arrange.set_down(thing, job.how, fresh)
	elif job.how in ["seed", "potted"]:  # Nothing lies beside what was only just planted. A touch on it brings Move and Dig up.
		_warm_for = 0.0
		game.arrange.something_new()
		game.satchel.planted(job.how, thing)
	elif job.has("by_hold"):
		game.arrange.dropped(thing)
	if House.is_up(job.tile):
		game.kin.set_down_upstairs(thing)


## It was held and never carried anywhere: back on its own spot, and what can be done with it comes up beside it.
func _settle(job: Dictionary) -> void:
	_release(job)
	_nobody_aside(job)
	for rider: Dictionary in job.riders:
		rider.from = rider.node.position
	var from: Transform3D = job.node.transform
	game.home.refresh()
	_drop(job.thing, from, job.riders)
	if game.arrange.held(job.thing):
		if job.plant:
			game._call(job.thing)
	elif job.plant and game.mode == game.Mode.HOME:  # Nothing to choose from, so it was a slow touch.
		game._tend(job.thing)


## Grass over boards. They stay where they are, and so does whatever stands on them.
func _spread(square: Dictionary, fresh: bool) -> void:
	var uid := int(square.uid)
	_warm = uid
	_warm_for = WARM
	warmed += 1
	thud(square.id, 0.8)
	puff(game.home.things[uid].global_position, 0.7)
	game.buzz(0.4)
	if fresh:
		_hand_over.call_deferred(uid, true)


## With everything that goes along. Where it all was is kept for a while, so that it can be put back.
func _move(job: Dictionary) -> bool:
	var sim: Sim = game.sim
	var other: Dictionary = sim.by_uid(int(job.get("swaps", {}).get(job.tile, -1)))
	if not other.is_empty():
		return _swap(job, other)
	var things: Array = job.crew + (job.on if job.whole.has(job.tile) else []) if job.has("crew") else [job.thing]
	var before := things.map(func(t: Dictionary) -> Dictionary: return {"uid": int(t.uid), "tile": Sim.tile_of(t), "turn": int(t.get("turn", 0)), "id": t.id})
	if things.size() == 1:
		job.thing.id = job.id
		if not sim.move_thing(job.thing, job.tile, job.turn):
			job.thing.id = before[0].id
			return false
		if Shelf.fit_in(sim, job.thing) > 0:
			game.hud.say(game.words.home.shelf_smaller, 5.0)
			game.hud.bump()
	else:
		var moves := _moves_to(job, things, job.tile)
		if not Groups.fits(sim, Groups.in_the_way(sim, things), moves):
			return false
		Groups.move(sim, moves)
	game.arrange.moved(before)
	if job.plant:
		sim.mark_seen("dug")
	return true


## Each goes where the other was, with all that is on it, and Undo puts both back.
func _swap(job: Dictionary, other: Dictionary) -> bool:
	var moves := Groups.swapped(game.sim, job.thing, job.turn, other, Groups.in_the_way(game.sim, [job.thing]))
	if moves.is_empty():
		return false
	var before := moves.map(func(m: Dictionary) -> Dictionary:
		return {"uid": int(m.thing.uid), "tile": Sim.tile_of(m.thing), "turn": int(m.thing.get("turn", 0)), "id": m.thing.id, "swap": true})
	for one: Dictionary in _with_plants(other):
		game.chores.finish_now(int(one.uid))
	job.swapped = _with_plants(other).map(func(one: Dictionary) -> Array: return [int(one.uid), game.home.things[int(one.uid)].position])
	for one: Array in job.get("aside", {}).get("nodes", []):
		game.home.hold(one[0], false)
	job.aside = {}
	Groups.move(game.sim, moves)
	game.arrange.moved(before)
	if job.plant:
		game.sim.mark_seen("dug")
	return true


## From the foot of a drawing to the middle of what hangs in it.
func _up(on_wall: bool) -> Vector3:
	return Vector3(0, Hanging.EYE if on_wall else 0.0, 0)


## Whoever stands where a thing has just come to be steps off it. If it lies on the way to what they are doing, they find
## another way.
func _make_room() -> void:
	if not game.walker.is_way_open() and not game.walker.sidle():
		game.chores.step_aside(game.free_tile_near(game.walker.next_tile()))


func _release(job: Dictionary) -> void:
	for uid: int in [int(job.uid)] + job.get("riders", []).map(func(r: Dictionary) -> int: return r.uid):
		if uid >= 0:
			game.home.hold(uid, false)


## It falls, lands with its own sound, squashes a little, and what stands near it shakes.
func _drop(thing: Dictionary, from: Transform3D, riders: Array, fresh := false, sown := false) -> void:
	var uid := int(thing.uid)
	var node: Node3D = game.home.things[uid]
	var to: Vector3 = game.home.rest_of(thing).origin
	var lean := from.basis.get_euler()
	var heavy: float = HEAVY[matter(thing.id)] * (0.3 if Hanging.is_on_wall(game.sim, thing) else 1.0)
	node.position = from.origin
	node.rotation.x = lean.x
	node.rotation.z = lean.z
	_warm = uid
	_warm_for = WARM
	warmed += 1
	var t: Tween = game.home.move(uid)
	game.home.falling[uid] = true
	node.scale = Vector3.ONE
	t.tween_property(node, "position", to, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(node, "rotation:x", 0.0, 0.13)
	t.parallel().tween_property(node, "rotation:z", 0.0, 0.13)
	for rider: Dictionary in riders:
		var part: Node3D = game.home.things[rider.uid]
		var at: Transform3D = game.home.rest_of(game.sim.by_uid(rider.uid))
		part.transform = Transform3D(at.basis, rider.from)
		game.home.move(rider.uid).tween_property(part, "position", at.origin, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if fresh:
		for part in node.get_children():
			if part is MeshInstance3D:
				part.set_instance_shader_parameter("ghost", 1.0)
	t.tween_callback(_landed.bind(thing, to, heavy, riders))
	# On the next frame, because what comes next moves the thing itself.
	if fresh or sown:
		t.tween_callback(func() -> void: _hand_over.call_deferred(uid, fresh))
		return
	t.tween_property(node, "scale", Vector3(1.0 + 0.10 * heavy, 1.0 - 0.16 * heavy, 1.0 + 0.10 * heavy), 0.06)
	t.tween_property(node, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _landed(thing: Dictionary, to: Vector3, heavy: float, riders := []) -> void:
	game.home.falling.erase(int(thing.uid))
	for rider: Dictionary in riders:  # Before they are shaken, which would stop them short.
		var with: Dictionary = game.sim.by_uid(rider.uid)
		if not with.is_empty() and game.home.things.has(rider.uid) and not holds(rider.uid):
			game.home.things[rider.uid].transform = game.home.rest_of(with)
	thud(thing.id, 1.0)
	var on_wall := Hanging.is_on_wall(game.sim, thing)
	puff(game.home.to_global(to + _up(on_wall)), 0.25 if on_wall else 0.7 + 0.5 * heavy)
	game.knock(heavy)
	game.buzz(heavy)
	for uid: int in game.home.things:
		if uid != int(thing.uid) and not game.home.falling.has(uid):
			var gap: float = game.home.things[uid].position.distance_to(to)
			if gap < 2.3:
				game.home.pop(uid, 0.05 * heavy * (1.0 - gap / 2.3) + 0.01, false)


## From here it is put together, or planted, piece by piece.
func _hand_over(uid: int, build_it: bool) -> void:
	var thing: Dictionary = game.sim.by_uid(uid)
	if thing.is_empty() or not game.home.things.has(uid) or (busy() and int(carrying.uid) == uid):
		return
	if build_it:
		game.chores.build(thing)
	else:
		game.chores.sow(thing)


## No longer than this from now, unless it is touched again.
func cool(seconds: float) -> void:
	_warm_for = minf(_warm_for, seconds)


## Its tokens lie beside it for a while from now.
func keep_warm(uid: int) -> void:
	_warm = uid
	_warm_for = WARM
	warmed += 1


## A plant that stands where it is comes loose, as if it had been held, and is in the hand.
func pull_up(plant: Dictionary) -> void:
	var uid := int(plant.uid)
	game.chores.finish_now(uid)
	lift({"id": plant.id, "how": "move", "thing": plant, "plant": true, "turn": 0, "uid": uid}, game.home.things[uid])


## Out of the ground and into the satchel, exactly as it is, with its earth.
func dig_up(plant: Dictionary) -> void:
	_dig([plant])


## It and all that stand in line with it. Undo brings the whole row back.
func dig_row(plant: Dictionary) -> void:
	_dig([plant] + game.arrange.in_line(plant))


func _dig(plants: Array) -> void:
	var out := []  # What went, for Undo: {kept, tile, stood}.
	for plant: Dictionary in plants:
		game.chores.finish_now(int(plant.uid))
		var flying := Node3D.new()
		game.add_child(flying)
		game.look.put_mesh(PlantModels.body(plant.id, int(plant.stage)), flying)
		flying.global_transform = game.home.global_transform * game.home.rest_of(plant)
		puff(flying.global_position, 0.7)
		var stood: Vector3 = game.home.rest_of(plant).origin + Vector3(0, 0.3, 0)
		var tile := Sim.tile_of(plant)
		MakeSpace.lift_out(game.sim, plant, game.clock.now())
		out.append({"kept": game.sim.state.bag.potted.back(), "tile": tile, "stood": stood})
		game.into_satchel(flying, flying.queue_free)
	game.sound.effect("scoop", 0.95, 0.8)
	game.buzz(0.4)
	game.home.refresh()
	var could := func(one: Dictionary) -> bool: return MakeSpace.could_put_back(game.sim, one.kept, one.tile)
	game.arrange.offer_undo(func() -> Vector3: return game.home.to_global(out[0].stood), func() -> void:
		var back := out.filter(func(one: Dictionary) -> bool: return MakeSpace.put_back(game.sim, one.kept, one.tile, game.clock.now()))
		if back.is_empty():
			game.hud.say(game.words.hints.undo_not, 4.0)
			return
		game.home.refresh()
		for one: Dictionary in back:
			puff(game.home.to_global(one.stood), 0.5)
		game.sound.effect("pick", 0.9, 0.7), func() -> bool: return out.any(could))
	game.arrange.dug()
	if game.sim.seen("dug"):
		var many := {}  # Each kind once, with how many: "3 Taro".
		for plant: Dictionary in plants:
			many[plant.id] = int(many.get(plant.id, 0)) + 1
		game.hud.got("\n".join(many.keys().map(func(id: String) -> String: return ("%d %s" % [many[id], game.content.name_of(id)]) if many[id] > 1 else str(game.content.name_of(id)))))
	else:
		game.hud.say(game.words.hints.dug % str(game.content.name_of(plants[0].id)).to_lower(), 5.0)
	game.sim.mark_seen("dug")


## Into the satchel, or back to where it was if it does not belong there.
func _put_back(job: Dictionary) -> void:
	_release(job)
	_nobody_aside(job)
	var node: Node3D = job.node
	for rider: Dictionary in job.riders:
		rider.node.transform = game.home.rest_of(game.sim.by_uid(rider.uid))
	if job.how == "move" and job.stow and job.id == Friends.PARCEL:
		game.together.unwrap(job.thing)  # A parcel put in the satchel is opened on the way.
	elif job.how == "move" and job.stow and job.plant:
		MakeSpace.lift_out(game.sim, job.thing, game.clock.now())
		game.sim.mark_seen("dug")
	elif job.how == "move" and job.stow and job.crew.all(func(t: Dictionary) -> bool: return game.arrange.can_stow(t) and not Sites.is_site(t.id) and not game.content.is_planter(t.id)):
		node.scale = Vector3.ONE
		node.rotation = Vector3.ZERO
		game.arrange.put_away(job.crew)
		return
	elif job.how == "move" and job.stow:
		for thing: Dictionary in job.crew:
			game.furniture.put_away(thing)
			game.sim.put_away(thing)
	elif job.how == "made":
		game.sim.unmake(job.id)
	if job.how != "move":
		node.queue_free()
	else:
		node.scale = Vector3.ONE
		node.rotation = Vector3.ZERO
	game.home.refresh()
	if not job.plant and game.content.layer_of(job.id) == Content.LAND:  # Nobody stays where there is nothing to stand on.
		_make_room()
	if job.stow or job.how != "move":
		game.hud.bump()
		game.sound.effect("pick", 1.0, 0.9)
	if (job.fits.is_empty() or job.on_wall and job.tile == null) and not job.stow:
		game.hud.say(_why_not(job), 5.0)
	elif job.how != "move" and not job.stow:
		game.hud.say(game.words.hints.no_ground_made if job.how == "made" else game.words.hints.no_ground, 4.0)


## Whatever had hopped over goes back to where it stands.
func _nobody_aside(job: Dictionary) -> void:
	for one: Array in job.get("aside", {}).get("nodes", []):
		game.home.hold(one[0], false)
		var thing: Dictionary = game.sim.by_uid(one[0])
		if not thing.is_empty():
			_glide(one[0], game.home.rest_of(thing).origin)
	job.aside = {}


## Why nothing in the hand fits anywhere, and what would help.
func _why_not(job: Dictionary) -> String:
	if job.get("on_wall", false):
		return game.on_walls.why_not(job.id)
	if Inner.is_wall(job.id):
		return game.content.said.inner.no_house
	var hints: Dictionary = game.words.hints
	if game.rooms.on() or is_high():  # What belongs in the garden, and how it can come in all the same.
		if job.plant:
			return hints.indoors_pot
		if House.is_too_big(job.id):
			return hints.indoors_house
		if game.content.layer_of(job.id) in [Content.LAND, Content.SURFACE] or job.id == Land.SEED:
			return hints.indoors_ground
	if job.plant and job.id in Cuttings.IN_WATER:
		return game.words.cuttings.water
	if job.id == Land.SEED:
		return hints.no_boards if Land.map(game.sim).is_empty() else hints.all_sown
	if job.id == Land.BOARDS:
		return hints.land_all if Land.map(game.sim).size() < Land.MOST else game.build.no_more_ground()
	var size := _size_of(job)
	if size != Vector2i.ONE and _has_gap():  # There are free squares, which is why they would wonder.
		return hints.no_gap.format({"wide": mini(size.x, size.y), "long": maxi(size.x, size.y)})
	if not game.rooms.on() and Land.can_grow(game.sim) and (Groundwork.is_known(game.sim) or game.sim.stored_count(Land.BOARDS) > 0):
		return hints.no_room_boards
	return hints.no_room


## Whether one square is free at all, where they are.
func _has_gap() -> bool:
	return game.sim.levels().any(func(level: String) -> bool:
		return game.sim.tiles_of(level).any(func(t: Vector2i) -> bool: return House.is_up(t) == is_high() and game.sim.can_place("stool", t, 0)))


func _let_go_gift(job: Dictionary) -> void:
	var node: Node3D = job.node
	if not job.stow and game.together.hand_to(job, [finger - Vector2(0, ABOVE * 0.6), finger]):
		node.queue_free()
		return
	if job.get("face", false) and not job.stow:
		if job.how == "keepsake":
			node.queue_free()
			game.story_play.shows_crab.call_deferred()
			return
		_facing = FACING if _faced_from != INF else 0.0
		if job.how == "dish":
			game.give_dish(job.id)
		else:
			game.give(job.id)
		var t := node.create_tween().set_parallel()
		t.tween_property(node, "global_position", game.crab.face(), 0.35).set_ease(Tween.EASE_IN)
		t.tween_property(node, "scale", Vector3.ONE * 0.2, 0.35).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(node.queue_free)
		return
	node.queue_free()
	var at := finger - Vector2(0, ABOVE * 0.6)
	if not job.stow and _use_small(job, at):
		return
	game.hud.bump()
	game.sound.effect("pick", 1.0, 0.7)
	if not job.stow and job.how == "dye":
		game.hud.say(game.dressing.why_not_dyed(job.id, at), 3.0)
	elif not job.stow and job.how == "keepsake":
		game.hud.say(game.words.home.table_first, 4.0)
	elif not job.stow:
		var reach := 44.0 if thing_at(at).is_empty() else minf(44.0, gap_to_thing)  # Not for whoever is only standing beside what was meant.
		var small := func(where: Vector3) -> bool: return minf(game.screen_gap(where, at), game.screen_gap(where, finger)) < reach
		if job.how == "gift" and game.mode == game.Mode.HOME and game.dressing.is_for_dyeing(job.id, at):
			game.hud.say(Wardrobe.words().dye_there, 5.0)
		elif game.nipper.body.visible and small.call(game.nipper.head()):
			game.nipper.say(game.words.nipper.not_me)
		elif _animals_about().any(small) or job.how == "dish" and minf(game.crabs.gap_to(at, finger), game.kin.gap_to(at, finger)) < reach:
			game.nipper.say(game.words.nipper.not_them)
		elif game.mode == game.Mode.HOME:
			game.hud.say(game.uses.not_there(job.how, job.id, finger), 5.0)
		else:
			game.hud.say(game.words.hints.give % game.crab_name(), 4.0)


## Food over a mouth is eaten, a flower from the basket dyes what it lands on, and a table holds one of anything.
func _use_small(job: Dictionary, at: Vector2) -> bool:
	if job.how == "garment":
		return game.dressing.drop_garment(int(job.id), at, finger)
	if job.how in ["dye", "gift"] and game.wash_day.flower(job.id, at, finger):
		return true
	if job.how == "dye":
		return game.dressing.drop_dye(job.id, at) or game.arrange.dye_at(job.id, [at, finger])
	if job.how == "gift":  # Whoever is nearer gets it, small crab or not.
		var first: Array = [game.crabs, game.kin]
		if game.kin.gap_to(at, finger) < game.crabs.gap_to(at, finger):
			first.reverse()
		if first.any(func(whose: Node) -> bool: return whose.fed(job.id, at, finger)):
			return true
	if game.mode != game.Mode.HOME:
		return false
	for where: Vector2 in [at, finger]:
		var under := thing_at(where)
		if job.how == "keepsake" and under.get("id") not in Shelf.TABLES and game.uses.given(under, job.how, job.id):  # Rather than a table near it.
			return true
		var table: Dictionary = under if under.get("id") in Shelf.TABLES and game.uses.takes(under, job.how, job.id) else game.uses.table_at(where, job.how)
		if not table.is_empty():
			return game.uses.lay(table, job.how, job.id)
		if not under.is_empty() and not under.has("stage") and (game.uses.given(under, job.how, job.id) or game.furniture.given(under, job.how, job.id)):
			return true
	if job.how == "gift" and game.arrange.dye_at(job.id, [at, finger]):
		return true
	if job.how == "dish" and game.screen_gap(game.person.global_transform * Vector3(0, 1.0, 0), at) < 60.0:
		game.cooking.eat(job.id)
		return true
	return false


## Something else has happened, such as coming back after hours away. Whatever is in the hand goes back.
func cancel() -> void:
	game.arrange.clear()
	game.chores.finish_all()
	_warm_for = 0.0
	unpress()
	lay_down()


## A pot let go over a shelf with a free place stands there, and not on the ground behind it.
func _on_a_shelf(job: Dictionary) -> bool:
	var pot: Dictionary = game.sim.next_stored(job.id)
	if not Shelf.is_for_show(pot):
		return false
	for where: Vector2 in [finger - Vector2(0, ABOVE), finger]:
		var under := thing_at(where)
		if under.get("id") in Shelf.POTS_ON and game.uses.lay(under, "stored", Sim.look_key(pot)):
			job.node.queue_free()
			return true
	return false


## The hand is empty again, and what was in it is where it came from.
func lay_down() -> void:
	if busy():
		var job := carrying
		carrying = {}
		game.hud.eager = false
		game.home.stake_out([])
		if job.how == "crab":
			game.crabs.put_back(job)
			return
		job.stow = job.how != "move"
		if job.how in SMALL:
			job.node.queue_free()
		else:
			_put_back(job)


# --- Turning ------------------------------------------------------------------------------------------------------


## It is still being thought about.
func stay_warm() -> void:
	_warm_for = WARM


func warm_thing() -> Dictionary:
	return game.sim.by_uid(_warm) if _warm_for > 0.0 else {}


## A quarter round. Something long that has no room side on just where it stands moves over a little to where it has.
func turn(thing: Dictionary) -> void:
	var uid := int(thing.uid)
	var from := Sim.tile_of(thing)
	if _pivot.get("uid") != uid or _pivot.tile != from or _pivot.turn != int(thing.turn):
		_pivot = {"uid": uid, "about": Vector2(from) + Vector2(game.content.size_of(thing.id, int(thing.turn)) - Vector2i.ONE) * 0.5}
	for i in 3:
		var to_turn := (int(thing.turn) + 1 + i) % 4
		var tile: Variant = game.sim.room_turned(thing, to_turn, _pivot.about, NUDGE)
		if tile != null:
			var node: Node3D = game.home.things[uid]
			var was := node.rotation.y
			var stood := node.position
			var grows: Array = game.sim.cells(thing.id, from, int(thing.turn)).reduce(func(all: Array, t: Vector2i) -> Array: return all + game.sim.plants_at(t), []) if game.content.is_planter(thing.id) else []
			var offs := grows.map(func(p: Dictionary) -> Vector3: return game.home.things[int(p.uid)].position - stood)
			game.sim.move_thing(thing, tile, to_turn)
			_pivot.merge({"tile": tile, "turn": to_turn}, true)
			game.home.refresh()
			var to := node.rotation.y
			var stands := node.position
			for j in grows.size():
				_swing_round(game.home.things[int(grows[j].uid)], int(grows[j].uid), offs[j], stands, wrapf(to - was, -PI, PI))
			node.rotation.y = was
			node.position = stood
			var swing: Tween = game.home.move(uid).set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			swing.tween_property(node, "rotation:y", was + wrapf(to - was, -PI, PI), 0.22)
			swing.tween_property(node, "position", stands, 0.22)
			node.scale = Vector3.ONE
			_warm_for = WARM
			thud(thing.id, 0.6)
			_make_room()
			if i > 0:
				game.hud.say(game.words.hints.no_room_turned, 3.5)
			return
	game.home.pop(uid, 0.05)
	game.sound.effect("tap", 0.7, 0.7)
	game.hud.say(game.words.hints.no_room_turn, 5.0)


## What grows in a planter goes round with it.
func _swing_round(plant: Node3D, uid: int, off: Vector3, middle: Vector3, by: float) -> void:
	plant.position = middle + off
	game.home.move(uid).tween_method(func(k: float) -> void: plant.position = middle + off.rotated(Vector3.UP, by * k), 0.0, 1.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Sound and earth ----------------------------------------------------------------------------------------------


func thud(id: String, loud: float) -> void:
	match matter(id):
		"stone": game.sound.effect("place_stone", 1.0, loud)
		"wood": game.sound.effect("place", randf_range(0.94, 1.04), loud)
		"cloth": game.sound.effect("place_cloth", 1.0, loud)
		"metal": game.sound.effect("place_metal", 1.0, loud)
		_: game.sound.effect("plant", randf_range(0.95, 1.05), loud)


## A touch on something that stands there.
func touched(id: String) -> void:
	if not TouchSounds.touched(game.sound, id):
		thud(id, 0.45)


func puff(at: Vector3, size: float) -> void:
	if game.rooms.on():  # There is no earth on these floors.
		return
	_dust_t = 0.0
	_dust_at = at
	_dust_size = size


func _animate_dust(dt: float) -> void:
	if _dust_t >= 1.0:
		return
	_dust_t += dt * 2.1
	for i in _dust.size():
		_dust[i].visible = _dust_t < 1.0
		var a := i * 2.4
		var r := _dust_size * (0.45 + 0.65 * sqrt(_dust_t) * (0.6 + 0.4 * sin(i * 7.0)))
		_dust[i].global_position = _dust_at + Vector3(cos(a) * r, 0.05 + 1.5 * _dust_size * _dust_t * (1.0 - _dust_t) * (0.5 + 0.5 * absf(sin(i * 3.0))), sin(a) * r)
		_dust[i].rotation = Vector3(_dust_t * 5.0 + i, a, i)
		_dust[i].scale = Vector3.ONE * maxf(0.01, 1.0 - _dust_t * _dust_t)
