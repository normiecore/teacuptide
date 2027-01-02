class_name Ashore
extends Node
## Going down to the beach and back. The crab turns, wades in, and lowers its small claw as a step. The beach is
## always there to see from the garden, so nothing has to be hidden while it happens.

const BurrowsDress := preload("res://world/dress/burrows.gd")
const CLAW_X := 3.6  ## Where the claw comes down, measured from the crab's middle.
const CLAW_Z := 13.2
const HIGH := Vector3(-6.6, 7.3, 5.8)  ## The claw held up to the front of the garden, in metres, as the crab faces.
const STAND := Vector3(0, 0.62, 1.15)  ## Where the player stands on the claw, in the claw's own space.
const MiddleDress := preload("res://world/dress/middle.gd")
const STONE_SEAT := 0.34  ## How high the flat stones in the Middle are.
const Plug := preload("res://play/pastimes/plug.gd")
const LONGEST := 14.0  ## Seconds a walk home by itself lasts at most.
const POOL_WIDE := 1.25  ## How far from the middle of a rock pool, in metres, a touch is on it.
const LOG_SEAT := 0.42  ## How far below the top of a log somebody sitting on it is.
const BIT := 15.0  ## How near a touch has to be to a shell or a bit of weed. They lie close together, so not far.
const TOO_HIGH := 3.0  ## Metres above the player from which nobody can have a look at anything, such as a tree on a cave.
const NEAR_BY := 4.0  ## Metres from which somebody can have a look at it.
const LOW := {"rock": 0.3, "log": 0.3, "pan": 0.0, "swamp": 0.0, "plot": 0.0, "stone_seat": 0.4, "mound": 0.6, "fence": 0.8, "burrow_bed": 0.5, "burrow_table": 0.5}  ## How high these take a touch. Anything else is taken for a trunk.
const SEEN_FROM := 95.0  ## A beach is drawn when the crab is this near,
const BAY_FROM := 175.0  ## and the bay, which has no hills to hide behind, from further off.
const CROWN := {"quince": 0.95}  ## How far from the middle of its fruit, in metres, a touch is on a tree. Nuts and pandanus hang in one small bunch:
const BUNCH := 0.4
const RIGHT_ON := 14.0  ## Points from something seen between the fruit at which a touch is for that, and not for the tree.

var game: Node
var shores := {}  ## Every beach in this build, made once.
var near := 0.0  ## 0 is where the crab rests, 1 is close in, facing the land.
var riding := false
var _run := 0  ## Goes up when a trip is cut short, so an old one knows to stop.
var _moves := {}  ## What is being eased somewhere now, by name. A new move stops the last one of its kind.
var _down := 0.0  ## How far the claw has come down, 0 to 1.
var _to_dress: Array[Callable] = []  ## What is still to be done to lay out the beach, one piece of work each frame.
var _dressed := ""
var _shaded := ""  ## Where the player was when the places of a tall hill were last told to throw shadows, or not.
var _left := 0  ## Things still lying about.
var _heavy := false  ## Whether the satchel was too heavy when last something went in.
var _patted := -99.0  ## When the giant crab was last touched from down here.
var _looked := 0
var _looked_in := 0  ## How often a hand has been in a rock pool.
var _pools_of := {}  ## The middles of the rock pools of each place.
var _patted_at := Vector2.ZERO
var _meant := Vector3.ZERO  ## The foot of the tree or rock that was touched last, in the world,
var _means := false  ## whether they are still on their way there or busy with it,
var _stands := 0.0  ## and how far it stands up for that. See _step_meant().
var _stood := 0.0
const HILL := 0.3  ## Metres of ground over a line of sight that hide what lies on it.
const PAST := 60.0  ## Points between a touch and where they can walk to, from which it was meant to go on.
const RIVER_ENDS := 6.0  ## How far down the beach at River Mouth the water is still the river.
var _told := {}  ## How often a kind of small thing has been spoken of on this visit.
var _hook_star: MeshInstance3D
var _wants := []  ## Kinds of things that an animal is waiting for.
var _wants_in := 0.0
var _grow_in := 0.0
var _lying := 0.0  ## Seconds since one was picked up.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	for id: String in game.content.landings():
		var shore := Shore.new()
		game.add_child(shore)
		await shore.build(game.look, id, game.content.further(id).size())
		shore.set_far(true)
		shores[id] = shore
		await Cover.breath()


## Kinds of loose things that the guide or an animal is waiting for.
func wanted() -> Array:
	return _wants


## The angle a landing is first seen from. The headland is seen from the sea side, because everything on it stands on a slope.
## Whoever stands further in keeps the angle of that place.
func shot() -> String:
	if game.shore and walked_in() != "":
		return shot_in(walked_in())
	if game.here_sim().state.crab.place == Bay.PLACE:
		return Bay.PLACE
	return "cliff" if game.here_sim().state.crab.place in ["sounding_caves", "grass_shoulder"] else "shore"


func land() -> Shore:
	return shores[game.here_sim().state.crab.place]


## Which place further in the player is in, or "": on their own island, or on a friend's.
func walked_in() -> String:
	return game.together.away.walked_in if game.together.away.on() else game.sim.walked_in


func _here() -> String:
	return walked_in() if walked_in() != "" else str(land().place)


## The place the player is standing in: the beach, or what lies further in.
func part() -> Shore:
	var shore: Shore = game.shore
	if shore and walked_in() != "":
		for further: Shore in shore.parts():
			if further.place == walked_in():
				return further
	return shore


## Whether none of a place is drawn just now: the rooms in the hill for whoever is outside, and the slope for whoever is inside.
func is_hidden(area: Shore) -> bool:
	var inside: bool = walked_in() == Burrows.PLACE
	return inside and area == game.shore or not inside and area.place == Burrows.PLACE


## Puts out what is lying about and who is there. Called when the crab arrives and when the player steps off.
func dress() -> void:
	_begin_dressing()
	while not _to_dress.is_empty():
		_dress_next()


## The same, over the next frames: people, shells and the way across are too much for one.
func _begin_dressing() -> void:
	_dressed = game.sim.state.crab.place
	Swamp.settle(game.sim)
	_to_dress.clear()
	for shore: Shore in land().parts():
		_to_dress.append(_lay_out.bind(shore))
		_to_dress.append(_bring_life.bind(shore))
		for i in shore.still_to_grow():
			_to_dress.append(shore.grow_next)
		_to_dress.append(_finish.bind(shore))
	land().set_far(game.shore == null)


func _dress_next() -> void:
	(_to_dress.pop_front() as Callable).call()


## Whether the beach is as it should be, or some of it is still to come.
func is_dressed() -> bool:
	return _to_dress.is_empty() and _dressed == game.sim.state.crab.place


## The hill behind Washing Cove is so tall that what stands far up it would be drawn once more, for shadows nobody sees, while
## the player looks out to sea below it. So only the place they are in and those next to it throw any. It changes as
## they pass from one to the next, when the view turns as well.
func _shade_the_hill() -> void:
	var here := _here()
	if land().place != "washing_cove" or game.shore == null or not is_dressed():
		_shaded = ""
	elif _shaded != here:
		_shaded = here
		var all: Array[Shore] = land().parts()
		var at := all.find(part())
		for i in range(1, all.size()):
			for node: Node in all[i].get_children():
				if not node is Shore:
					game.look.set_casting(node, absi(i - at) <= 1)


func _bring_life(shore: Shore) -> void:
	shore.show_life(game.sim)


func _finish(shore: Shore) -> void:
	shore.show_revive(game.sim, game.clock.now())
	game.wild.show_fruit(shore)  # Trees that have only just come up bear, too.
	game.field.lay_out(shore)
	game.rack.lay_out(shore)
	game.shop.lay_out(shore)
	if land().is_far:  # What has just been put there is as far off as the rest, and throws no shadow that anyone sees.
		shore.set_far(true)


## What lies about at a part of the beach, and what grows there to be picked.
func _lay_out(shore: Shore) -> void:
	var now: float = game.clock.now()
	var growing := {}
	var there := Patches.at_tide(game.sim, shore.place, now)
	for id: String in there:
		growing[id] = [there[id], Patches.is_ready(game.sim, shore.place, id, now), Wild.is_own(game.sim, shore.place, id), Outdoors.lift(game.sim, shore.place, id), Fleece.has_tuft(game.sim, shore.place, id)]
	shore.goes_far = game.sim.seen("made")
	var loose: Array = game.sim.pickups(shore.place, now)
	shore.show_pickups(loose, growing, int(game.sim.state.places[shore.place].get("lies", 0)), Washed.lying(game.sim, shore.place))
	game.wild.lay_out(shore)


## Whether anything lies here to be picked up, and nobody has picked any of it yet.
func _shown_lying() -> bool:
	return not part().pickup_nodes.is_empty() and part().pickup_nodes.all(func(n: Node3D) -> bool: return n.visible)


## What was picked has grown back, and once a beach is bare the sea has brought more, also for somebody who never left.
func _grow_back() -> void:
	var now: float = game.clock.now()
	for shore: Shore in land().parts():
		FarSand.show_tide(shore, Wildlife.tide(now))
		var there := Patches.at_tide(game.sim, shore.place, now)
		if game.mode == game.Mode.SHORE and _to_dress.is_empty() and not game.walker.is_walking() and shore.patches.keys().any(func(id: String) -> bool: return shore.patches[id].kind != there.get(id, "")):
			_lay_out(shore)  # The tide has turned, and left something else.
		for id: String in shore.patches:
			shore.set_patch(id, Patches.is_ready(game.sim, shore.place, id, now))
	var here := part()
	if game.mode == game.Mode.SHORE and _to_dress.is_empty() and not game.walker.is_walking() and not here.pickup_nodes.is_empty() \
			and Guide.left_lying(game.sim, here.place) == 0 and now >= float(game.sim.state.places[here.place].refills_utc):
		_lay_out(here)


func step(dt: float) -> void:
	_step_meant(dt)
	var at: Vector3 = game.crab.position
	for id: String in shores:
		shores[id].visible = Island.landing(id).origin.distance_to(at) < (BAY_FROM if id == Bay.PLACE else SEEN_FROM) or shores[id] == game.shore  # Whoever walks on along the coast still belongs to it.
	if not game.sim.is_walking() and _dressed != game.sim.state.crab.place:
		_begin_dressing()
	while game.mode == game.Mode.SHORE and not _to_dress.is_empty():  # Nobody walks about on half a beach.
		_dress_next()
	if not _to_dress.is_empty() and game.take_turn():
		_dress_next()
	if land().visible:
		var left := Guide.left_lying(game.sim, part().place) if game.shore else 0
		_lying = _lying + dt if left == _left else 0.0
		if left != _left or _wants_in <= 0.0:
			_wants = Guide.wanted_kinds(game.sim) if game.sim.seen("made") else []
			_wants_in = 1.0
		_wants_in -= dt
		_grow_in -= dt
		if _grow_in <= 0.0:
			_grow_in = 1.0
			_grow_back()
		_left = left
		# While one certain thing is asked for, only that shines. See asks_for in play/nipper.gd.
		var busy: bool = game.nipper.asks_for("shell") or game.nipper.asks_for("tide") or game.crabs.busy() or game.hud.is_open() or game.mode != game.Mode.SHORE  # Never over somebody being met, or a talk.
		if not busy and _shown_lying() and game.mode == game.Mode.SHORE and not game.scene_view.is_on() and not game.sim.seen("lies:" + part().place):
			game.sim.mark_seen("lies:" + part().place)
			part().life.greet(game.time())
		for shore: Shore in land().parts():
			shore.glimmer(game.time(), _lying if shore == part() and not busy and not game.close.has_view() and not game.scene_view.is_on() else 0.0, _wants, game.less_motion())
		land().animate(game.time(), dt, game.person.position if game.shore else Vector3(99, 0, 99))
	_mark_hook()
	_shade_the_hill()
	if game.mode == game.Mode.SHORE:
		_keep_place()
	_roof_over()
	if riding:
		game.person.global_position = game.crab.on_claw(STAND)
		game.person.global_rotation = Vector3(0, game.crab.yaw(), 0)


## The hill's roof is off while the player is under it, and then nothing of the slope in front of it is drawn.
func _roof_over() -> void:
	for shore: Shore in shores.values():
		for part: Shore in shore.drawn():
			if part.place == Burrows.PLACE:
				var inside: bool = game.shore == shore and walked_in() == part.place
				Burrows.cover(part, not inside)
				shore.show_outside(not inside)


## Which place they are in, by the ground they stand on. A step or two over an edge isn't yet somewhere else, so that
## nobody who stops there has the view turn to and fro.
func _keep_place() -> void:
	if game.close.has_view():  # Nobody turns away from somebody who is talking. It is looked at again when they have finished.
		return
	var shore := land()
	if shore.inland == null:
		return
	var y: int = game.walker.tile.y if game.walker.tile.x < Shore.SIZE else maxi(game.walker.tile.y, 0)  # Up on the terraces they are still on the landing.
	var out: float = (shore.transform.basis.inverse() * -game.view.global_basis.z).z
	for part: Shore in shore.parts():
		if part != shore:
			part.show_trees(y <= Shore.ORIGIN[part.place].y + Shore.SIZE + 4 or out < 0.72)
	shore.show_details(y <= 6)
	if game.close.has_view():  # The view is theirs until the talk is over.
		return
	var here := _here()
	var in_at := Shore.part_at(shore.place, y + 1)  # Two rows in.
	var out_at := Shore.part_at(shore.place, y)
	var ways: Array = game.content.further(shore.place)
	if in_at != here and ways.find(in_at) > ways.find(here):
		_walk_in(in_at)
	elif out_at != here and ways.find(out_at) < ways.find(here):
		_walk_in(out_at)


## Over the edge between a beach and a place behind it, or between two of those. The view comes round to face the way
## they are going.
func _walk_in(to: String) -> void:
	if game.together.away.on():  # Nothing of a friend's island counts as the player's own.
		game.together.away.walked_in = to if to != land().place else ""
		game.view.reframe(shot())
		return
	if to == land().place:
		game.sim.walk_out()
		game.view.reframe(shot())
		return
	var first: bool = game.sim.walk_in(game.clock.now(), to)
	game.view.reframe(shot_in(to))
	if first:
		_first_time(to)
	game.save(true)


func _first_time(to: String) -> void:
	game.hud.say(game.words.arrive[to], 4.5)
	game.nipper.later_here(game.words.nipper[shot_in(to)], to)
	game.sound.play("arrive")


## The angle a place on foot is seen from.
static func shot_in(to: String) -> String:
	return "pool" if to == "green_pool" else to


## Through a door (core/ways.gd) and out at another place, behind another landing. The picture is held on the way, and
## melts into the other side.
func go_through(way: String) -> void:
	if game.mode != game.Mode.SHORE or not game.content.places.has(game.sim.here()):
		return
	var to: Array = Ways.other_end(way, game.sim.here())
	_run += 1
	var run := _run
	game.hud.hush()
	game.set_mode(game.Mode.MOVING)
	game.sound.effect(Ways.ALL[way].sound, 0.8, 0.8)
	game.view.blink(0.9)
	await _wait(0.3)
	if run != _run:
		return
	var old: Shore = game.shore
	var first: bool = game.sim.come_out(to[0], game.clock.now())
	near = 0.45
	var shore := land()
	if old != shore:
		old.set_far(true)
		game.shore = shore
		game.person.reparent(shore)
		game.chill.place()
	_begin_dressing()
	while not _to_dress.is_empty():
		_dress_next()
	if part().place == Burrows.PLACE and Ways.is_open(game.sim, "hill"):  # Else the rooms behind it can't be stood in yet.
		Burrows.open_door(part(), true)
		shore._find_cut_off()
	shore.set_far(false)
	_roof_over()
	var pose: Array = pose(game.crab_pose())
	game.crab.jump_to(pose[0], pose[1])
	_told.clear()
	var door: Vector2i = part().spot(to[1])
	var at := door
	for d: Vector2i in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:  # Beside it, facing away.
		if not shore.can_walk(at) or at == door and shore.can_walk(door + d):
			at = door + d
	game.walker.enter(at, shore.at, shore.can_walk)
	var away := at - door
	game.person.rotation.y = atan2(away.x, away.y)
	game.person.scale = Vector3.ONE * 0.95
	game.set_mode(game.Mode.SHORE)
	game.view.rebase(shore.rotation.y)
	game.view.shot = shot() if to[0] == shore.place else shot_in(to[0])
	game.view.recentre()
	game.island.seen_from(shore.place)
	if first:
		_first_time(to[0])
	elif way == "hill" and not game.sim.seen("through_" + way):
		game.hud.say(Named.about("doris").things.through.trim_prefix("~ "), 5.0)
	game.sim.mark_seen("through_" + way)
	game.save(true)


## Rain that goes up. It waits until the player has had a look round.
func rain() -> void:
	await _wait(6.0)
	if game.shore == null or game.sim.walked_in != "green_pool":
		return
	game.shore.inland.start_rain()
	game.sound.shimmer(40.0)
	await _wait(4.0)
	if game.sim.walked_in != "":
		game.hud.say(Sayings.next(game.sim, "rain", game.words.rain), 6.0)
		game.nipper.later_here(game.words.nipper.rain, game.sim.walked_in)


## The crab's place and heading, part of the way in to the beach.
func pose(at_rest: Array) -> Array:
	if near <= 0.0:
		return at_rest
	var close := pose_at(game.sim.state.crab.place)
	return [(at_rest[0] as Vector3).lerp(close[0], smoothstep(0.1, 1.0, near)), lerp_angle(at_rest[1], close[1], smoothstep(0.0, 0.6, near))]


## Close in off a landing, facing the land.
func pose_at(landing: String) -> Array:
	var here := Island.landing(landing)
	var beach: Shore = shores[landing]
	var step_at := beach.at(beach.spot("entry"))
	return [here * Vector3(step_at.x - CLAW_X, 0, step_at.z + CLAW_Z), here.basis.get_euler().y + PI]


## Where the tip of the claw is held.
func claw_at() -> Vector3:
	var crab: CrabModel = game.crab
	var from := Transform3D(Basis(Vector3.UP, crab.yaw()), Vector3(crab.position.x, 0, crab.position.z)) * HIGH
	var to := land().transform * (land().at(land().spot("entry")) + Vector3(0, 0.45, 0))
	return from.lerp(to, _down)


## Somebody needs the view over the water, and says from now on how near the crab is. It may still be on its way.
func stay_there() -> void:
	if _moves.has("near"):
		(_moves.near as Tween).kill()


func reset() -> void:
	_run += 1
	for move: Tween in _moves.values():
		move.kill()
	near = 0.0
	riding = false
	_down = 0.0
	game.crab.offer = 0.0
	game.crab.settling = 0.7
	_dressed = ""


# --- Down ---------------------------------------------------------------------------------------------------------


func can_go() -> bool:
	return not game.crab_is_moving() and game.shore == null


func go_down() -> void:
	if not can_go():
		game.hud.say("%s is still walking. You can go ashore when it stops." % game.sentence_name())
		return
	if game.rooms.on():  # Asked for on a page in there.
		await game.rooms.leave()
		if game.rooms.on() or game.mode != game.Mode.HOME:
			return
	if not game.sim.go_ashore(game.clock.now()):
		return
	_run += 1
	_told.clear()
	var run := _run
	var crab: CrabModel = game.crab
	var person: PersonModel = game.person
	game.travel.leave()
	game.hud.close()
	game.hud.hush()
	game.set_mode(game.Mode.MOVING)
	_begin_dressing()
	land().set_far(false)
	game.walker.go([game.free_tile_near(Vector2i(0, 5))] as Array[Vector2i], false, func() -> void: person.rotation.y = 0.0)
	crab.settling = 2.2
	crab.sit = 0.75
	_ease("near", 1.0, 2.7, Tween.TRANS_SINE)
	await _wait(0.5)
	if run != _run:
		return
	game.view.recentre()
	game.view.shot = "claw"
	await _wait(1.3)
	if run != _run:
		return
	_down = 0.0
	_ease("offer", 1.0, 0.8, Tween.TRANS_SINE)
	await _wait(0.95)
	while run == _run and game.walker.is_walking():
		await get_tree().process_frame
	if run != _run:
		return
	await _hop(func() -> Vector3: return crab.on_claw(STAND), 0.34, 0.5)
	if run != _run:
		return
	riding = true
	game.sound.effect("step", 0.8, 1.0)
	await _wait(0.2)
	if run != _run:
		return
	# Down in a little over a second, slow to start and heavy at the end.
	_ease("_down", 1.0, 1.2, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
	await _wait(1.14)
	if run != _run:
		return
	game.knock(0.9)
	game.buzz(0.8)
	game.sound.play("rumble")
	game.hands.puff(land().transform * (land().at(land().spot("entry")) + Vector3(0, 0, 0.6)), 1.3)
	await _wait(0.4)
	if run != _run:
		return
	riding = false
	var entry: Vector2i = land().spot("entry")
	var to: Vector3 = land().transform * land().at(entry)
	await _hop(func() -> Vector3: return to, 0.42, 0.45)
	if run != _run:
		return
	game.sound.play("step")
	game.shore = land()
	person.reparent(land())
	person.scale = Vector3.ONE * 0.95
	game.walker.enter(entry, land().at, land().can_walk)
	game.view.rebase(land().rotation.y)
	game.set_mode(game.Mode.SHORE)
	_ease("offer", 0.0, 1.2, Tween.TRANS_SINE)
	crab.sit = 0.0
	crab.settling = 0.7
	_ease("near", 0.45, 3.0, Tween.TRANS_SINE)
	if int(game.sim.state.places[land().place].visits) == 1:
		if game.travel.announced != land().place:  # Those who watched it walk in have just read this.
			game.hud.say(game.words.arrive[land().place])
	elif not game.ideas_on and Tides.waiting(game.sim, "find") != "":  # Nipper isn't there to say so.
		game.hud.say(game.words.tides.find, 5.0)
	game.save(true)
	_go_on_in(run)


## Who meant to go to a place from here walks on to it. A touch on the ground calls it off, as on every walk.
func _go_on_in(run: int) -> void:
	var meant: Array = game.travel.came_for()
	if meant.is_empty():
		return
	await _wait(1.0)
	if run == _run and game.mode == game.Mode.SHORE and not game.walker.is_walking() and not game.hud.is_open():
		walk_on(meant[0], meant[1])


## On foot to a place that can be reached from this beach, or back down to it, and then `then`.
func walk_on(to: String, then := Callable()) -> void:
	if game.sim.here() == to:
		if then.is_valid():
			then.call()
		return
	game.walker.go(game.hopes._tiles_of(to), false, func() -> void:
		if then.is_valid():
			then.call())


# --- Up -----------------------------------------------------------------------------------------------------------


## Back to the crab, as "Go home" and a touch on it ask for. Somebody with too much to carry has to walk there, slowly and by
## itself, and a touch on the ground stops them on the way. It never lasts longer than LONGEST: the rest is passed over.
func walk_home() -> void:
	if game.mode != game.Mode.SHORE:
		return
	if game.walker.pace >= 1.0:
		await go_up()
		return
	game.hud.close()
	game.hud.hush()
	var entry: Vector2i = land().spot("entry")
	var way: Array[Vector2i] = game.walker.find_path(game.walker.tile, {entry: true}, {}, {}, true)
	var from := _skip_to(way)
	if from > 0:
		_run += 1
		var run := _run
		game.view.blink(0.5)
		await _wait(0.25)
		if run != _run or game.mode != game.Mode.SHORE:
			return
		game.walker.enter(way[from], land().at, land().can_walk)
	var there := [false]
	game.walker.go([entry] as Array[Vector2i], false, func() -> void: there[0] = true)
	var errand: int = game.walker.errand
	while not there[0] and game.walker.errand == errand and game.mode == game.Mode.SHORE:
		await get_tree().process_frame
	if there[0] and game.mode == game.Mode.SHORE:
		await go_up()


## How much of the way home nobody has to watch: all but the last seconds, and whatever is under a hill.
func _skip_to(way: Array[Vector2i]) -> int:
	var left: float = LONGEST * Walker.SPEED * game.walker.pace
	for i in range(way.size() - 1, 0, -1):
		left -= Vector2(way[i] - way[i - 1]).length()
		if left < 0.0 or game.sim.here() == Burrows.PLACE and way[i - 1].y < 0:
			return i
	return 0


func go_up() -> void:
	if game.mode != game.Mode.SHORE:
		return
	_run += 1
	var run := _run
	var crab: CrabModel = game.crab
	var person: PersonModel = game.person
	game.hud.close()
	game.hud.hush()
	game.set_mode(game.Mode.MOVING)
	var deep: bool = game.walker.tile.y < -Shore.SIZE or game.sim.here() == Burrows.PLACE
	game.sim.walk_out()
	game.view.reframe("shore")
	game.sound.play("crab")
	crab.settling = 2.2
	crab.sit = 0.75
	_down = 1.0
	_ease("near", 1.0, 1.8, Tween.TRANS_SINE)
	if deep:  # A long way in, or under a hill, where nobody would see them walk. Nobody has to watch all of the way back.
		game.view.blink(0.5)
		await _wait(0.25)
		if run != _run:
			return
		game.walker.enter(land().spot("entry") + Vector2i(0, -3), land().at, land().can_walk)
	game.walker.go([land().spot("entry")] as Array[Vector2i], false)
	await _wait(1.0)
	if run != _run:
		return
	_ease("offer", 1.0, 0.9, Tween.TRANS_SINE, Tween.EASE_IN)
	await _wait(0.88)
	if run != _run:
		return
	game.knock(0.6)
	game.sound.play("rumble")
	while run == _run and game.walker.is_walking():
		await get_tree().process_frame
	if run != _run:
		return
	await _hop(func() -> Vector3: return crab.on_claw(STAND), 0.4, 0.5)
	if run != _run:
		return
	riding = true
	game.sound.effect("step", 0.8, 1.0)
	game.view.rebase(crab.yaw())
	game.view.recentre()
	game.view.shot = "claw"
	game.shore = null
	person.reparent(game.home)
	person.scale = Vector3.ONE * 0.95
	await _wait(0.25)
	if run != _run:
		return
	_ease("_down", 0.0, 1.3, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
	await _wait(1.35)
	if run != _run:
		return
	riding = false
	var tile: Vector2i = game.free_tile_near(Vector2i(0, 5))
	await _hop(func() -> Vector3: return game.home.to_global(game.home.tile_middle(tile)), 0.36, 0.5)
	if run != _run:
		return
	game.sound.play("step")
	game.walker.enter(tile, game.home.tile_middle, game.open_at_home)
	_home_again()
	game.set_mode(game.Mode.HOME)
	game.furniture.sets.yard.arrive(tile)
	_ease("offer", 0.0, 0.8, Tween.TRANS_SINE)
	crab.sit = 0.0
	_ease("near", 0.0, 3.4, Tween.TRANS_SINE)
	game.save(true)
	await _wait(3.4)
	if run == _run:
		crab.settling = 0.7


func _home_again(was_away := false) -> void:
	land().set_far(true)
	game.sim.come_home(game.clock.now(), was_away)
	game.home.refresh()
	game.home.show_animals()


## Straight home without the walk, when hours have gone by with the phone away.
func leave_now() -> void:
	var out: bool = game.shore != null or game.mode == game.Mode.MOVING
	reset()
	if not out:
		return
	if game.person.get_parent() != game.home:
		game.person.reparent(game.home, false)
	game.shore = null
	game.walker.enter(game.free_tile_near(Vector2i(2, 4)), game.home.tile_middle, game.open_at_home)
	_home_again(true)
	game.furniture.sets.yard.arrive(game.walker.tile)


# --- Moving about -------------------------------------------------------------------------------------------------


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _ease(what: String, to: float, seconds: float, curve: Tween.TransitionType, way := Tween.EASE_IN_OUT) -> void:
	if _moves.has(what):
		_moves[what].kill()
	_moves[what] = create_tween()
	_moves[what].tween_property(game.crab if what == "offer" else self, what, to, seconds).set_trans(curve).set_ease(way)


## A jump to somewhere that may itself be moving.
func _hop(to: Callable, seconds: float, high: float) -> void:
	var person: PersonModel = game.person
	var from := person.global_position
	var run := _run
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		if run != _run:  # Called off since the last frame, and stood somewhere else already.
			return
		t = minf(1.0, t + get_process_delta_time() / seconds)
		var goal: Vector3 = to.call()
		person.global_position = from.lerp(goal, smoothstep(0.0, 1.0, t)) + Vector3(0, sin(t * PI) * high, 0)
		var way := goal - from
		if Vector2(way.x, way.z).length() > 0.3:
			person.global_rotation = Vector3(0, atan2(way.x, way.z), 0)


# --- What is under a touch ----------------------------------------------------------------------------------------


## How far along a ray the crab is, by the shape it really has, or INF. Whatever can be seen past it can be touched.
func crab_along(origin: Vector3, ray: Vector3) -> float:
	return game.crab.touched(origin, ray).get("along", INF)


## How far along a ray the first of these parts is, by the shape they really have, or INF.
static func along(parts: Array[MeshInstance3D], origin: Vector3, ray: Vector3) -> float:
	var best := INF
	for part in parts:
		var inv := part.global_transform.affine_inverse()
		var from := inv * origin
		var way := inv.basis * ray
		if part.get_aabb().intersects_ray(from, way) != null:
			var hit: Dictionary = part.mesh.generate_triangle_mesh().intersect_ray(from, way.normalized())
			if not hit.is_empty():
				best = minf(best, from.distance_to(hit.position) / way.length())
	return best


## Whether a touch from the beach is on the crab. `sand` is how far away the ground under it is. With no ground there, near
## the crab or on the home it carries is close enough. Nobody can touch it through a hill or a roof.
func on_crab(origin: Vector3, ray: Vector3, sand: float) -> bool:
	if walked_in() == Burrows.PLACE:
		return false
	var there := crab_along(origin, ray)
	if there < sand:
		return not _behind_a_hill(origin, ray, there)
	var middle: Vector3 = game.crab.position + Vector3(0, 6.0, 0)
	var along := (middle - origin).dot(ray)
	return sand == INF and along > 0.0 and (origin + ray * along).distance_to(middle) < 8.0 and not _behind_a_hill(origin, ray, along)


## Whether the island comes between, well before this far along a ray. Close to the end doesn't count: the crab stands in it.
func _behind_a_hill(origin: Vector3, ray: Vector3, far: float) -> bool:
	var along := 1.0
	while along < far - 3.0:
		var p := origin + ray * along
		if game.island.height(p.x, p.z) > maxf(p.y, 0.0) + HILL:
			return true
		along += 0.5 + along * 0.015
	return false


## Whether a tap from the garden falls on the beach or the sand behind it.
func beach_under(origin: Vector3, ray: Vector3) -> bool:
	if not can_go() or ray.y > -0.01 or crab_along(origin, ray) < INF:
		return false
	var p := land().transform.affine_inverse() * (origin + ray * ((0.4 - origin.y) / ray.y))
	return absf(p.x) < 22.0 and p.z > -40.0 and p.z < 8.5


## Whether a touch is anywhere on this stretch of coast. The sand seen from the garden runs on well past the beach, and
## anyone asked to touch the shore will touch the part they can see. While the crab walks, it says to wait.
func coast_under(origin: Vector3, ray: Vector3) -> bool:
	var p: Variant = land_under(origin, ray)
	if p != null and game.here_sim().state.crab.place == Bay.PLACE:
		return p.z > Bay.NEAR or not can_go()
	return p != null and (absf(wrapf(atan2(p.x, p.z) - Island.angle_of(land().place), -PI, PI)) < TAU / 10.0 or not can_go())


## Where a touch meets the land, or null for the sea, the sky and the crab. It feels its way along, so a touch on a hill
## means the hill and not whatever lies behind it.
func land_under(origin: Vector3, ray: Vector3) -> Variant:
	if crab_along(origin, ray) < INF:
		return null
	var far := 1.0
	while far < 320.0:
		var p := origin + ray * far
		var ground: float = game.island.height(p.x, p.z)
		if ground > 0.0 and ground >= p.y:
			return p
		if p.y < 0.0:
			return null
		far += 0.5 + far * 0.015
	return null


## The middle of the beach, for the name over it.
func beach_middle() -> Vector3:
	return land().transform * Vector3(0, 1.5, 2.0)


# --- On the beach -------------------------------------------------------------------------------------------------


## Whatever lies nearest to the finger gets the touch, whoever it belongs to: a shell doesn't answer for the bell beside
## it, nor a bell for the shell. Only where there is nothing to be meant is it about the ground, the crab or the sea.
func tap(at: Vector2, origin: Vector3, ray: Vector3) -> void:
	if game.crabs.hurry():
		return
	game.wild.leave()
	game.arrange.leave_beside()
	game._called = {}
	_means = false
	var shore: Shore = game.shore
	var sim: Sim = game.sim
	for one: Array in _under_finger(at, origin, ray):
		if one[2].call():
			return
	var hit := _tile_under(origin, ray)
	if shore.place == "river_mouth" and hook_gap(at) < game.REACH:
		game.hud.say(game.words.hook.lit if "s_hook" in sim.state.secrets else game.words.hook.below, 5.0)
		sim.mark_seen("hook")
		return
	if game.screen_gap(game.person.global_position + Vector3(0, 0.8, 0), at) < 26.0:  # Yourself. The view settles behind you.
		game.sound.play("tap")
		game.view.recentre()
		if game.person.action == "":
			game.person.play("wave")
	elif on_crab(origin, ray, hit[1]) or hit[0] == null and game.time() - _patted < 8.0 and at.distance_to(_patted_at) < 60.0:
		_touch_crab(at, origin, ray)  # It moves as it leans in, so the same spot counts twice.
	elif shore.place == Moving.PLACE and game.sim.walked_in in ["", "far_sand"] and game.new_shell.tap(origin, ray, hit[1]):
		return
	elif shore.place == Bay.PLACE and game.bank_shells.tap(origin, ray, hit[1]):
		return
	elif _in_round_door(at):  # Anywhere in the opening, not only on the step: through it lies the hill, too steep to climb.
		game.sound.play("step")
		game.walker.go([through_from(shore.spot("burrow_door"))] as Array[Vector2i], false)
	elif shore.place == "grass_shoulder" and sim.walked_in == "" and _touch_old_shell(shore, origin, ray, hit):
		return
	elif _bare_patch(at) != "":
		var bare := _bare_patch(at)
		game.sound.play("step")
		game.walker.go([part().spot(bare)] as Array[Vector2i], true, _still_growing.bind(part(), bare))
	elif not _sight_under(at, hit[1], origin).is_empty():
		var sight := _sight_under(at, hit[1], origin)
		game.sound.play("step")
		game.walker.go([sight[2]] as Array[Vector2i], false, _say_about.bind(sight[0], sight[1]))
	elif _standing_at(at) != null and not shore.is_cut_off(_standing_at(at)):
		var standing: Vector2i = _standing_at(at)
		game.sound.play("step")
		_mean(standing)
		game.walker.go([standing] as Array[Vector2i], true, _look_at.bind(standing))
	elif hit[0] != null and shore.is_cut_off(hit[0]):
		_walk_towards(at)
	elif hit[0] != null and not _bit_under(at, hit[1], origin).is_empty():
		var bit := _bit_under(at, hit[1], origin)
		game.sound.play("step")
		game.walker.go([hit[0]] as Array[Vector2i], true, _put_back.bind(bit[0], bit[1]))
	elif hit[0] != null and _is_round_door(hit[0]):
		game.sound.play("step")
		game.walker.go([through_from(hit[0])] as Array[Vector2i], false)
	elif hit[0] != null:
		game.sound.play("step")
		if not shore.can_walk(hit[0]):
			_mean(hit[0])
		game.walker.go([hit[0]] as Array[Vector2i], not shore.can_walk(hit[0]), _look_at.bind(hit[0]))
	elif land_under(origin, ray) != null:
		_walk_towards(at)
	elif sim.walked_in != "" and ray.y < 0.0:
		game.sound.effect("water", 1.3, 0.5)
		_in_the_river(origin, ray)
	else:
		# The sea or the sky. The crab looks that way, too, and comes back into view if it was behind you.
		game.sound.effect("water" if ray.y < 0.0 else "tap", 1.3, 0.5)
		game.crab.look_at_point(origin + ray * (origin.y / -ray.y if ray.y < -0.02 else 160.0), 1.6)
		if not game.view.is_position_in_frustum(game.crab.position + Vector3(0, 6.0, 0)):
			look_for_crab()
		if ray.y < 0.0 and not about_the_sea():
			_in_the_river(origin, ray)


## Everything a touch could be meant for, the nearest first: [how far, what to do]. What to do returns whether it did.
## Something new to touch ashore is one line here.
func _under_finger(at: Vector2, origin: Vector3, ray: Vector3) -> Array:
	var shore: Shore = game.shore
	var reach: float = game.REACH
	var out := []
	var add := func(gap: float, most: float, what: Callable) -> void:
		if gap < most:
			out.append([gap, out.size(), what])
	var here: Array[Shore] = shore.parts()
	here = here.filter(func(area: Shore) -> bool: return not is_hidden(area))  # Nothing on the hill overhead, and nothing under it.
	var tree := _fruit_under(at)
	if not tree.is_empty():
		add.call(reach * 0.8, INF, _go_to_standing.bind(tree[1]))  # Whoever stands there, or something small in front of it, goes first.
	# What lies behind it answers only for a finger right on it, and not through the leaves.
	var behind := func(there: Vector3) -> bool: return not tree.is_empty() and there.distance_to(origin) > tree[0] and (is_in_leaves(game.view.unproject_position(there), tree) or _gap_to(there, at) > RIGHT_ON)
	for area: Shore in here:
		var spots: Array = game.sim.state.places[area.place].spots
		for i in spots.size():
			if not spots[i].taken and not behind.call(area.pickup_nodes[i].global_position + Vector3(0, 0.15, 0)):
				add.call(_gap_to(area.pickup_nodes[i].global_position + Vector3(0, 0.15, 0), at), reach, _go_and.bind(area.pickup_tile(i), _take.bind(area, i)))
		var rarer := area.life.find()
		if rarer and not behind.call(rarer.global_position + Vector3(0, 0.15, 0)):
			add.call(_gap_to(rarer.global_position + Vector3(0, 0.15, 0), at), reach, _go_and.bind(area.life.find_tile(), _take_find.bind(area)))
		for id: String in area.patches:
			if area.patches[id].gift.visible and not behind.call(area.patch_middle(id)):
				add.call(_gap_to(area.patch_middle(id), at), reach, game.wild.ask_patch.bind(area, id) if game.content.plants.has(area.patches[id].kind) else _go_and.bind(area.spot(id), _take_patch.bind(area, id)))
	var loose := not out.is_empty()
	if shore in here:  # Everybody belongs to the landing, also who stands further in.
		for who: String in shore.people:
			if shore.people[who].visible:
				add.call(_gap_to_person(shore.people[who], at), reach * 1.2, _talk_to.bind(who))
	for area: Shore in here:
		for id: String in area.animals:
			if area.animals[id].visible:
				add.call(_gap_to(area.animal_middle(id), at), reach * 1.2, _look_at_animal.bind(area, id))
		if Shore.SECRETS.has(area.place) and Shore.SECRETS[area.place] not in game.sim.state.secrets:
			add.call(_secret_gap(area, at), reach * 1.2, _go_and.bind(area.spot("secret"), _find.bind(area)))
	for area: Shore in here:
		for pool: Vector3 in _pools(area):
			if game.pastimes.named("fishing").has_pool(pool):
				continue
			add.call(_gap_to_pool(area, pool, at, origin, ray), reach * 1.2, _look_in.bind(area, pool))
	add.call(game.tides.gap(at), INF, game.tides.tap_ashore.bind(at))
	add.call(game.sea_lumps.gap(at), INF, game.sea_lumps.tap_ashore.bind(at))
	add.call(game.plate_finds.gap(at), INF, game.plate_finds.tap_ashore.bind(at))
	if not is_asked_for(at):  # A small crab may sit in the very tuft of grass.
		add.call(game.crabs.gap_ashore(at), INF, game.crabs.tap_ashore.bind(at))
	add.call(game.whereabouts.gap(at), reach * 1.2, game.whereabouts.tap.bind(at, reach * 1.2))
	add.call(game.scenes.gap(at), reach * 1.2, game.scenes.tap.bind(at))
	add.call(game.whereabouts.gap_young(at), INF, game.whereabouts.tap_young.bind(at))
	add.call(game.wildlife.gap_ashore(at), INF, game.wildlife.tap_ashore.bind(at))
	add.call(game.stories.gap_ashore(at), INF, game.stories.tap_ashore.bind(at))
	add.call(game.new_shell.gap(at), reach, game.new_shell.tap_queue)
	add.call(game.story_play.gap(at), INF, game.story_play.tap.bind(at))
	add.call(game.beds.gap(at), INF, game.beds.tap.bind(at))
	add.call(game.field.gap(at), INF, game.field.tap.bind(at))
	add.call(game.rack.gap(at), INF, game.rack.tap.bind(at))
	add.call(game.crabs.settled.gap(at), INF, game.crabs.settled.tap)
	add.call(game.shop.gap(at), INF, game.shop.tap.bind(at))
	add.call(game.wild.gap(at), INF, game.wild.tap.bind(at))
	add.call(game.pastimes.gap_ashore(at), reach * 1.3, game.pastimes.tap_ashore.bind(at, origin, ray))
	if game.sim.walked_in == "":  # The ice is a long way off from further in.
		add.call(game.chill.gap_to_find(at), reach * 1.2, game.chill.tap.bind(at, origin, ray))
	if not loose and game.nipper.touched_by(at):  # He waits beside what he is pointing out, and must not be in its way.
		add.call(game.screen_gap(game.nipper.head(), at), INF, _ask_nipper)
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
	# After all of those: whoever only flies past, a touch that was part of looking round, and the ice itself.
	for what: Callable in [game.wildlife.tap_passing.bind(at), game.pastimes.tap_ashore.bind(at, origin, ray), game.chill.tap.bind(at, origin, ray)]:
		out.append([INF, out.size(), what])
	return out


## Whether anything here answers to a touch at this place on the screen.
func has_under(at: Vector2) -> bool:
	return _under_finger(at, game.view.project_ray_origin(at), game.view.project_ray_normal(at)).any(func(one: Array) -> bool: return one[0] < INF)


## Whether what the line at the top sends somebody to pick up is under their finger. Then the touch is for that.
func is_asked_for(at: Vector2) -> bool:
	var idea: Dictionary = game.nipper.idea
	var area := part()
	if idea.get("at", "") == "pickup":
		var spots: Array = game.sim.state.places[area.place].spots
		for i in spots.size():
			if not spots[i].taken and spots[i].kind.begins_with(idea.get("kind", "")) and _gap_to(area.pickup_nodes[i].global_position + Vector3(0, 0.15, 0), at) < game.REACH:
				return true
	var patch: String = idea.get("at", "").trim_prefix("spot:")
	return area.patches.has(patch) and area.patches[patch].gift.visible and _gap_to(area.patch_middle(patch), at) < game.REACH


## How far a touch is from something on this beach, on the screen, or INF for what is too far off to be what is meant:
## seen from the Middle, a shell down on the sand is a dot.
func _gap_to(there: Vector3, at: Vector2) -> float:
	return game.screen_gap(there, at) if there.distance_to(game.person.global_position) < CloseUp.FAR else INF


## The same from the whole of somebody. Close by they are as tall as a hand, and a touch on a face is a touch on them. Away
## from their middle, something small right under the finger goes first: a jug held beside somebody is a touch on the jug.
func _gap_to_person(who: Node3D, at: Vector2) -> float:
	var middle := _gap_to(who.global_position + Vector3(0, 0.8, 0), at)
	var foot: Vector3 = who.global_position + Vector3(0, 0.3, 0)
	var top: Vector3 = who.global_position + Vector3(0, 1.45, 0)
	if middle == INF or game.view.is_position_behind(foot) or game.view.is_position_behind(top):
		return middle
	var body := at.distance_to(Geometry2D.get_closest_point_to_segment(at, game.view.unproject_position(foot), game.view.unproject_position(top)))
	return minf(middle, maxf(body, game.REACH * 0.75))


## The middles of the rock pools on this beach. The one with a plug in it has more to it, and answers for itself.
func _pools(area: Shore) -> Array[Vector3]:
	if not _pools_of.has(area.place):
		var out: Array[Vector3] = []
		for seat: Dictionary in Haunts.of(area):
			if seat.kind == "pool" and not (area.place == Plug.PLACE and seat.at.distance_to(Plug.POOL) < 1.0):
				out.append(seat.at)
		_pools_of[area.place] = out
	return _pools_of[area.place]


## From anywhere on its water, as wide as it looks. What lies in it or beside it is nearer than its middle, and goes first.
func _gap_to_pool(area: Shore, pool: Vector3, at: Vector2, origin: Vector3, ray: Vector3) -> float:
	var middle: Vector3 = area.global_transform * pool
	if ray.y > -0.02 or part() != area:  # Not from further in, where it is only a glint.
		return INF
	var on := origin + ray * ((middle.y - origin.y) / ray.y)
	if on.distance_to(middle) > POOL_WIDE or crab_along(origin, ray) < on.distance_to(origin):
		return INF
	return minf(game.screen_gap(middle, at), game.REACH)


## A hand in the water, and a word about who is in it. Nothing is caught here, so the second time it says where that is.
func _look_in(area: Shore, pool: Vector3) -> bool:
	var best := Vector2i.ZERO
	var near := INF
	for y in range(area.first_row(), Shore.SIZE):
		for x in Shore.wide(area.place):
			var gap := area.at(Vector2i(x, y)).distance_to(pool)
			if gap < near and area.can_walk(Vector2i(x, y)):
				near = gap
				best = Vector2i(x, y)
	if near == INF:
		return false
	game.sound.play("step")
	game.walker.go([best] as Array[Vector2i], false, func() -> void:
		if game.shore == null:
			return
		var middle: Vector3 = area.global_transform * pool
		var way: Vector3 = middle - game.person.global_position
		game.person.rotation.y = atan2(way.x, way.z) - game.shore.rotation.y
		game.person.action = "pick"
		game.sound.effect("water", 1.4, 0.5)
		game.hands.puff(middle, 0.5)
		if _looked_in == 0 or not about_the_sea():
			game.hud.say(game.words.steps.pools[_looked_in % game.words.steps.pools.size()], 5.0)
		_looked_in += 1
		await _wait(0.8)
		if game.person.action == "pick":
			game.person.action = "")
	return true


## Somebody who tries the water may be looking for something to catch. Once, Nipper says where that is and since when.
func about_the_sea() -> bool:
	if not game.ideas_on or game.sim.seen("about_the_sea") or not game.sim.seen("nipper") or game.hud.toast_text() != "":
		return false
	game.sim.mark_seen("about_the_sea")
	var cup: Pastime = game.pastimes.named("cup")
	if not cup.kept().get("seen", []).is_empty():  # They know.
		return false
	game.hud.say(game.words.steps.about_the_sea[1 if cup._is_here() else 0], 6.0, "Nipper")
	return true


func _go_and(tile: Vector2i, then: Callable) -> bool:
	game.walker.go([tile] as Array[Vector2i], true, then)
	return true


func _talk_to(who: String) -> bool:
	go_and_talk(who)
	return true


func _ask_nipper() -> bool:
	if not game.nipper.lead():
		game.nipper.ask()
	return true


func _look_at_animal(area: Shore, id: String) -> bool:
	return look_at_animal(area, id, area.animals[id])


## `node` is whoever is there to be looked at, who may be somebody that the plain one only stood in for.
func look_at_animal(area: Shore, id: String, node: Node3D) -> bool:
	if id == Residents.CRABLETS:
		game.residents.look_ashore()
		return true
	var lines: Array = game.words.creatures_ashore[id]
	var kept: Dictionary = game.sim.state.places[area.place]
	var looks := int(kept.get("looks", 0))
	game.wildlife.regular(node, id, lines[looks % lines.size()])
	kept.looks = looks + 1
	return true


## The giant crab fills half the picture, and whoever touches it may only want to say hello. So a touch is always a pat: it
## looks at the player, and the way home and the way to somewhere else lie beside the finger for a while.
func _touch_crab(at: Vector2, origin: Vector3, ray: Vector3) -> void:
	_patted = game.time()
	_patted_at = at
	game.crab.slow_blink = 1.5
	game.sound.play("tap")
	game.hud.say((game.words.steps.leans_in as String).format({"crab": game.crab_name()}), 3.0)
	var crab: CrabModel = game.crab
	crab.look_at_point(game.person.face(), 3.0)
	var along := crab_along(origin, ray)
	var on := crab.to_local(origin + ray * minf(along, origin.distance_to(crab.position)))  # It has leaned away from a finger that is beside it now.
	game.wild.ask(part(), func() -> Vector3: return crab.to_global(on), [["home", game.words.steps.go_home, walk_home]] + ([["map", game.words.steps.where_button, game.travel.choose_from_beach]] if not game.sim.can_go().is_empty() else []), true)


func _go_to_standing(tile: Vector2i) -> bool:
	game.sound.play("step")
	_mean(tile)
	game.walker.go([tile] as Array[Vector2i], true, _look_at.bind(tile))
	return true


## The big tree with something to pick whose crown is under the finger, the nearest to the eye, as [how far away it is, its
## tile, where the middle of its fruit is in the picture and how wide that is], or nothing. Long grass behind a quince took every
## touch on the fruit.
func _fruit_under(at: Vector2) -> Array:
	var found := []
	if not game.sim.seen("made"):  # Nothing is picked from one before that (Wild.touched_fruit).
		return found
	for area: Shore in game.shore.grounds():
		if is_hidden(area):
			continue
		for id: String in area.bears:
			var kind := WildFruit.on(game.sim, Shore.BESIDE.get(area.place, area.place), id)
			if id in area._bare or kind == "":
				continue
			var middle: Vector3 = area.landing().to_global(area.bears[id][1])
			var away: float = middle.distance_to(game.view.global_position)
			if game.view.is_position_behind(middle) or middle.distance_to(game.person.global_position) > CloseUp.FAR or not found.is_empty() and found[0] < away:
				continue
			var wide: float = game.view.unproject_position(middle).distance_to(game.view.unproject_position(middle + game.view.global_basis.x * CROWN.get(kind, BUNCH)))
			var off: Vector2 = at - game.view.unproject_position(middle)
			if Vector2(off.x, off.y * (2.2 if off.y > 0.0 else 1.0)).length() > wide:  # Under the leaves one sees through to the ground.
				continue
			var tile: Vector2i = game.wild._tile_of(area, id)
			if not game.shore.is_cut_off(tile) and not _has_sunk(middle):
				found = [away, tile, game.view.unproject_position(middle), wide]
	return found


## The fruit hangs under the leaves, and between it one sees through to the ground. Above it nothing can be seen.
func is_in_leaves(at: Vector2, tree: Array) -> bool:
	return at.y < tree[2].y - tree[3] * 0.1 and at.distance_to(tree[2]) < tree[3]


## Whether a tree is out of the way just now, because the player is behind it. The same sum as in look/shaders/paint.gdshader.
func _has_sunk(tree: Vector3) -> bool:
	var eye: Vector3 = game.view.global_position
	var ray: Vector3 = game.person.global_position + Vector3(0, 0.8, 0) - eye
	var flat := Vector2(ray.x, ray.z)
	var along := Vector2(tree.x - eye.x, tree.z - eye.z).dot(flat) / maxf(flat.length_squared(), 0.01)
	var over := eye + ray * along
	return along > -0.3 and along < 0.94 and over.y < 10.5 and Vector2(tree.x - over.x, tree.z - over.z).length() < 3.0


## The rock or tree a touch is on, or null. A tree counts all the way up its trunk.
func _standing_at(at: Vector2) -> Variant:
	var best := 30.0
	var found: Variant = null
	for part: Shore in game.shore.grounds():
		for tile: Vector2i in part.kinds:
			var foot: Vector3 = game.shore.global_transform * game.shore.at(tile) + Vector3(0, 0.3, 0)
			var top: Vector3 = foot + Vector3(0, LOW.get(part.kinds[tile], 2.6), 0)
			if game.view.is_position_behind(foot) or game.view.is_position_behind(top):
				continue
			var wide := 1.7 if part.kinds[tile] in ["rock", "log"] else 1.0  # Rocks are broad, and trunks are not.
			var gap := at.distance_to(Geometry2D.get_closest_point_to_segment(at, game.view.unproject_position(foot), game.view.unproject_position(top))) / wide
			if gap < best:
				best = gap
				found = tile
	return found


func _mean(tile: Vector2i) -> void:
	_meant = game.shore.global_transform * game.shore.at(tile)
	_means = true
	for part: Shore in game.shore.grounds():  # One that bears is as wide as several tiles, and has one foot.
		if part.bears.has(part.bears_on.get(tile, "")):
			var foot: Vector2 = part.bears[part.bears_on[tile]][0]
			_meant = part.landing().to_global(Vector3(foot.x, 0, foot.y))


## A tree the player touched stays up while they walk to it and while its buttons lie there. Every other one between them and
## the camera sinks out of the way (Look.keep_clear), which this one did too, fruit and all, for whoever went round behind it.
func _step_meant(dt: float) -> void:
	_means = _means and game.shore != null and (game.walker.is_walking() or game.wild.is_at_tree())
	_stands = move_toward(_stands, float(_means), dt * 3.0)
	if _stands != _stood:
		_stood = _stands
		game.look.keep_standing(_meant, _stands)


func go_and_talk(who: String) -> void:
	var here: Shore = game.shore
	game.walker.go([here.spot(who)] as Array[Vector2i], true, func() -> void:
		if game.shore == here and here.people.has(who):
			game.islanders.talk(who))


## A log and a seat of stone are good for sitting, so that is what a touch on them does. Touching anywhere else gets up again.
func _sit_on_log(tile: Vector2i) -> void:
	for part: Shore in game.shore.parts():
		if part.kinds.get(tile, "") == "stone_seat":
			var stone := part.at(tile)
			var to_ring := MiddleDress.RING - stone
			game.walker.take_seat(Transform3D(Basis(Vector3.UP, atan2(to_ring.x, to_ring.z)), stone + Vector3(0, STONE_SEAT - LOG_SEAT, 0)), "sit")
			return
		if part.kinds.get(tile, "") != "log":
			continue
		var best := {}
		for seat: Dictionary in Haunts.of(part):
			if seat.kind == "log" and not game.together.company.sits_at(seat.at - Vector3(0, LOG_SEAT, 0)) and (best.is_empty() or seat.at.distance_to(game.person.position) < best.at.distance_to(game.person.position)):
				best = seat
		if not best.is_empty() and best.at.distance_to(game.person.position) < 2.5:
			game.walker.take_seat(Transform3D(Basis(Vector3.UP, best.yaw), best.at - Vector3(0, LOG_SEAT, 0)), "sit")


## A word about what stands there, once you are beside it. Never over somebody else's words, but what can be picked or cut
## there is offered all the same.
func _look_at(tile: Vector2i) -> void:
	if game.shore:
		_sit_on_log(tile)
	if game.shore == null:
		return
	for part: Shore in game.shore.grounds():
		if game.help_yourself.touch(part.kinds.get(tile, "")):
			return
		var lines: Array = game.words.steps.look_at.get(part.kinds.get(tile, ""), [])
		if not lines.is_empty():
			if game.wild.touched_fruit(part, tile):  # What lies beside it says enough.
				return
			var foot: Vector3 = game.shore.global_transform * game.shore.at(tile)
			_say_with(lines, game.wild.touched_tree(part, _tree_on(part, tile), foot, LOW.get(part.kinds[tile], 2.6)))
			return


## A line about something, and what else there is to say of it. What has buttons beside it now says enough.
func _say_with(lines: Array, more: String) -> void:
	if game.wild.has_tree() or game.hud.toast_text() != "":
		return
	game.hud.say(lines[_looked % lines.size()] + ("" if more == "" else " " + more), 0.0 if more == "" else 6.0)
	_looked += 1


## What stands on a tile, by the name it has in Cuttings.AT. The bushes in the Middle are of several sorts.
func _tree_on(area: Shore, tile: Vector2i) -> String:
	if area.place == Middle.PLACE and area.kinds.get(tile) == "bush":
		for bush: Array in Middle.BUSHES:
			if Vector2i(bush[0], bush[1]) + area._origin == tile:
				return bush[2]
	return area.kinds.get(tile, "")


## What a touch is on that is only there to be looked at, as [what, where in the world, the tile to see it from], or
## nothing. What nobody can get near doesn't count: the touch then goes as far that way as it can.
func _sight_under(at: Vector2, ground: float, origin: Vector3) -> Array:
	var best := INF
	var found := []
	for area: Shore in game.shore.grounds():
		if is_hidden(area):
			continue
		for sight: Array in area.sights:
			var foot: Vector3 = area.global_transform * (sight[1] as Vector3)
			var top: Vector3 = area.global_transform * (sight[2] as Vector3)
			var away := foot.distance_to(origin)
			if foot.y - game.person.global_position.y > TOO_HIGH or foot.distance_to(game.person.global_position) > CloseUp.FAR or away - ground > 3.0 or game.view.is_position_behind(foot) or game.view.is_position_behind(top):
				continue
			var gap := at.distance_to(Geometry2D.get_closest_point_to_segment(at, game.view.unproject_position(foot), game.view.unproject_position(top)))
			if gap < best and gap < sight[3]:
				var from: Variant = _seen_from(foot)
				if from != null:
					best = gap
					found = [sight[0], foot, from]
	return found


## The nearest tile to stand on beside something, or null when all of them are too far off.
func _seen_from(there: Vector3) -> Variant:
	var here: Vector3 = game.shore.to_local(there)
	var middle := Shore.tile_under(here.x, here.z)
	var least := NEAR_BY
	var found: Variant = null
	for x in range(-4, 5):
		for y in range(-4, 5):
			var t := middle + Vector2i(x, y)
			var on: Vector3 = game.shore.at(t)
			var gap := Vector2(on.x - here.x, on.z - here.z).length()
			if gap < least and game.shore.can_walk(t):
				least = gap
				found = t
	return found


func _say_about(what: String, there: Vector3) -> void:
	if game.shore == null:
		return
	var way: Vector3 = there - game.person.global_position
	game.person.rotation.y = atan2(way.x, way.z) - game.shore.rotation.y
	if game.help_yourself.touch(what):
		return
	var lines: Array = game.neighbours.bringing.about(what) if what.begins_with(BroughtPlants.MARK) else game.words.steps.look_at[what]
	if game.hud.toast_text() == "":
		_say_with(lines, game.wild.touched_tree(part(), what, there, 2.2))


## The small thing a touch is right on, as [what, where in the world], or nothing. `ground` is how far away the sand
## under the touch is: there are so many of them that one behind a dune or a rock must not answer.
func _bit_under(at: Vector2, ground: float, origin: Vector3) -> Array:
	var best := BIT
	var found := []
	for area: Shore in game.shore.grounds():
		for bit: Array in area.bits:
			var there: Vector3 = area.global_transform * (bit[1] as Vector3)
			var gap: float = game.screen_gap(there, at)
			if gap < best and absf(there.distance_to(origin) - ground) < 1.0:
				best = gap
				found = [bit[0], there]
	return found


## Shells and weed look as if they could be taken. They are picked up, looked at and put back, with a word about it the
## first times, so that anyone who tries learns that these stay here.
func _put_back(what: String, there: Vector3) -> void:
	if game.shore == null:
		return
	var here: Shore = game.shore
	game.person.action = "pick"
	game.sound.play("tap")
	var lines: Array = game.words.steps.bits[what]
	var often := int(_told.get(what, 0))
	if often < lines.size() and game.hud.toast_text() == "":
		game.hud.say(lines[often])
		_told[what] = often + 1
	await _wait(0.6)
	if game.person.action == "pick":
		game.person.action = ""
	if game.shore == here:
		game.hands.puff(there, 0.5)


## As far that way as there is ground to walk on. Turning round to the crab instead would look like a mistake.
func _walk_towards(at: Vector2) -> void:
	var shore: Shore = game.shore
	var best := Vector2i.ZERO
	var near := INF
	var unseen := {}  # The rooms under a hill are no way to get up it.
	for area: Shore in shore.parts():
		if is_hidden(area):
			unseen[area.place] = true
	for y in range(shore.first_row(), Shore.SIZE):
		for x in Shore.wide(shore.place):
			var t := Vector2i(x, y)
			if shore.can_walk(t) and not unseen.has(Shore.part_under(shore.place, t)):
				var gap: float = game.screen_gap(shore.global_transform * shore.at(t), at)
				if gap < near:
					near = gap
					best = t
	if near < INF and best == game.walker.tile:  # As far as it goes. Turn and look instead.
		game.sound.play("tap")
		var way: Vector3 = game.view.global_basis * Vector3(at.x - game.view.get_viewport().get_visible_rect().size.x * 0.5, 0, 0).normalized() - game.view.global_basis.z
		game.person.rotation.y = atan2(way.x, way.z) - shore.rotation.y
		_no_further(true)
	elif near < INF:
		game.sound.play("step")
		game.walker.go([best] as Array[Vector2i], false, _no_further.bind(false) if near > PAST else Callable())


## Why nobody walks on from here, though it looks as if they could, and how else to get about. It is said once on a visit
## for each place, and again to whoever stands at the edge and still wants to go on.
func _no_further(asked: bool) -> void:
	if game.shore == null or game.hud.toast_text() != "":
		return
	var here := _here()
	if not asked and _told.has("edge:" + here):
		return
	_told["edge:" + here] = 1
	var lines: Dictionary = game.words.steps.no_further
	game.hud.say((lines.get(here, lines.any) as String).format({"crab": game.crab_name()}), 5.0)


## The river and the pool, where a touch only splashes. It says that there is nothing to catch, and where there is.
func _in_the_river(origin: Vector3, ray: Vector3) -> void:
	if game.hud.toast_text() != "" or game.shore.place != "river_mouth" or ray.y > -0.02:
		return
	var on: Vector3 = game.shore.global_transform.affine_inverse() * (origin + ray * (origin.y / -ray.y))
	if on.z > RIVER_ENDS:
		return
	var lines: Array = game.words.steps.river
	var often := int(_told.get("river", 0))
	_told["river"] = often + 1
	game.hud.say(lines[often % lines.size()], 5.0)


## Further on from a doorway on foot, to where the next place begins, or the tile itself. Stopping in the doorway looked
## as if the door didn't work.
func through_from(from: Vector2i) -> Vector2i:
	for y in range(from.y, from.y - 14, -1):
		for x: int in [0, -1, 1, -2, 2, -3, 3]:
			var t := Vector2i(from.x + x, y)
			if Shore.part_at(game.shore.place, y + 1) != game.sim.here() and game.shore.can_walk(t):
				return t
	return from


func _is_round_door(tile: Vector2i) -> bool:
	return game.sim.here() == "grass_shoulder" and Vector2(tile - (game.shore as Shore).spot("burrow_door")).length() < 1.1


## The old shell is as big as a house, so a touch anywhere on its side is a touch on it.
func _touch_old_shell(shore: Shore, origin: Vector3, ray: Vector3, hit: Array) -> bool:
	if hit[0] != null and [hit[0].x, hit[0].y] in Headland.STAIR:
		return false
	var back := shore.global_transform.affine_inverse()
	if Headland.shell_along(back * origin, (back.basis * ray).normalized()) >= hit[1]:
		return false
	if "s_old_shell" in game.sim.state.secrets:
		game.stories.go_to("shell")
	else:
		game.walker.go([shore.spot("secret")] as Array[Vector2i], true, _find.bind(shore))
	return true


func _secret_gap(area: Shore, at: Vector2) -> float:
	return game.screen_gap(area.global_transform * (area.at(area.spot("secret")) + Vector3(0, 0.3 if area.place == "green_pool" else 0.0, 0)), at)


## How far a touch is from the lamp hook on the dead tree.
func hook_gap(at: Vector2) -> float:
	return game.screen_gap(shores.river_mouth.transform * Shore.HOOK, at)


## While the hook is what Nipper means, a light catches it. It hangs out past the garden's edge, where nobody looks.
func _mark_hook() -> void:
	var on: bool = game.mode == game.Mode.HOME and game.ideas_on and game.nipper.idea.get("id", "") == "hook"
	if on and _hook_star == null:
		_hook_star = Shore._star()
		_hook_star.position = Shore.HOOK
		shores.river_mouth.add_child(_hook_star)
	if _hook_star:
		var t := fposmod(game.time(), 1.8) / 1.2
		var still: bool = game.less_motion()
		_hook_star.visible = on and (still or t < 1.0)
		if _hook_star.visible:
			_hook_star.scale = Vector3.ONE * (1.4 if still else maxf(0.01, sin(t * PI)) * 2.0)


## The place in the garden nearest to the hook, while the crab rests beside it.
func hook_tile() -> Vector2i:
	var hook: Vector3 = game.home.to_local(shores.river_mouth.transform * Shore.HOOK)
	var best := Vector2i(5, 4)
	var near_to := INF
	for x in 6:
		for y in 6:
			var gap: float = game.home.tile_middle(Vector2i(x, y)).distance_to(hook)
			if gap < near_to and game.open_at_home(Vector2i(x, y)):
				near_to = gap
				best = Vector2i(x, y)
	return best


## A touch on the hook from the garden, where it is level with a front door. Returns whether there was one to touch.
func touch_hook(at: Vector2) -> bool:
	var sim: Sim = game.sim
	if game.crab_is_moving() or sim.state.crab.place != "river_mouth" or not sim.content.secrets.has("s_hook") or hook_gap(at) > game.REACH * 1.2:
		return false
	if "s_hook" in sim.state.secrets:
		game.hud.say(game.words.hook.lit, 4.0)
		return true
	game.walker.go([hook_tile()] as Array[Vector2i], false, func() -> void:
		var hook: Vector3 = game.home.to_local(shores.river_mouth.transform * Shore.HOOK)
		var way: Vector3 = hook - game.person.position
		game.person.rotation.y = atan2(way.x, way.z)
		game.person.action = "pick"
		var here: int = game.homes
		await _wait(0.8)
		if here != game.homes:
			return
		if game.person.action == "pick":
			game.person.action = ""
		_found("s_hook", shores.river_mouth))
	return true


## A touch on the water brings the view round to where the crab is waiting.
func look_for_crab() -> void:
	game.turn_towards(game.crab.position)


## The tile a ray meets first and how far away it is.
func _tile_under(origin: Vector3, ray: Vector3) -> Array:
	var shore: Shore = game.shore
	var inv := shore.transform.affine_inverse()
	var o := inv * origin
	var d := inv.basis * ray
	var near_to := INF
	var found: Variant = null
	if d.y >= 0.0:
		return [null, INF]
	for y in range(shore.first_row(), Shore.SIZE):
		for x in Shore.wide(shore.place):
			var h := Shore.tile_height(shore.place, Vector2i(x, y))
			if h < Shore.WADE:
				continue
			var t := (h - o.y) / d.y
			var p := o + d * t
			if t < near_to and absf(p.x - x + 7.5) <= 0.5 and absf(p.z - y + 7.5) <= 0.5:
				near_to = t
				found = Vector2i(x, y)
	return [found, near_to]


## Something went into the satchel. When that made it too heavy, a word says so at once, and Nipper explains it one time.
func _went_in() -> void:
	game.fill_satchel()
	var heavy := Carry.is_heavy(game.sim)
	if heavy and not _heavy:
		game.hud.got(game.words.steps.satchel_heavy)
		game.hud.bump()
		if not game.nipper.voice._was_told("full"):
			game.nipper.voice.knows("full")
			game.nipper.voice.knows("full_up")
			game.nipper.later(game.words.guide.full.say)
	_heavy = heavy


func _take(area: Shore, index: int) -> void:
	game.person.action = "pick"
	await _wait(0.35)
	if game.person.action == "pick":
		game.person.action = ""
	if game.shore == null:
		return
	var kind: String = game.sim.take(area.place, index, game.clock.now())
	var many := Sim.heap(game.sim.state.places[area.place].spots[index])
	if kind == "":
		return
	var node: Node3D = area.pickup_nodes[index]
	game.into_satchel(node, node.hide)
	game.sound.play("pick")
	var named: String = {"driftwood": "Wood", "fibre": "Long grass"}.get(kind, kind.capitalize())
	if game.sim.state.places[area.place].spots[index].get("stew") == true:
		named = (game.words.meal.find as String).format({"what": named})
	game.hud.got("%s seed" % game.content.name_of(kind.trim_prefix("seed:")) if kind.begins_with("seed:") else (Satchel.list({kind: many}) if many > 1 else named))
	_went_in()


## The rarer thing among it. Its name and how rare it is are said, as for a small crab.
func _take_find(area: Shore) -> void:
	game.person.action = "pick"
	await _wait(0.35)
	if game.person.action == "pick":
		game.person.action = ""
	if game.shore == null or not is_instance_valid(area):
		return
	var node := area.life.find()
	var got := Washed.take(game.sim, area.place, game.clock.now())
	if got.is_empty():
		return
	if node:
		game.into_satchel(node, node.hide)
	game.sound.play("pick")
	_lying = 0.0
	if got.id in Washed.BITS:
		game.hud.got(Satchel.list({got.id: 1}))
		_went_in()
		return
	game.sound.effect("note", 1.5, 0.4)
	game.hud.say((game.words.steps.washed_up as String).format({"name": Satchel.KEPT[got.id], "rarity": (game.crabs.rules.rarity_names[got.rarity] as String).to_lower(), "says": game.words.keepsakes[got.id]}), 6.0)
	game.save()


## From something that grows back. What is taken flies into the satchel, and the rest stays.
func _take_patch(area: Shore, id: String) -> void:
	game.person.action = "pick"
	await _wait(0.35)
	if game.person.action == "pick":
		game.person.action = ""
	if game.shore == null or not area.patches.has(id):
		return
	var got := Patches.take(game.sim, area.place, id, game.clock.now())
	if Favours.is_lost(got.get("kind", "")):  # Another one to work out.
		game.nipper._helped.erase("hope_lost")
	if got.is_empty():
		return
	var tuft := Fleece.take_tuft(game.sim, area.place, id)
	var gift: Node3D = area.patches[id].gift
	var flies: MeshInstance3D = game.look.put_mesh(PatchModels.gift(got.kind), area, gift.position, false)
	flies.rotation = gift.rotation
	area.set_patch(id, false)
	game.into_satchel(flies, flies.queue_free)
	game.sound.play("pick")
	_lying = 0.0
	if Favours.is_lost(got.kind):
		game.hud.say(Favours.all()[got.kind].find, 6.0)
		game.save()
	elif game.content.plants.has(got.kind):
		var gift_name: String = game.content.plants[got.kind].gift
		game.hud.got("%s%s" % [Sayings.capital(gift_name), ", and a seed" if got.seed else ""])
	elif got.kind in Materials.SPECIAL:
		game.hud.say(game.words.home.stuff[got.kind], 6.0)
		game.save()
	else:
		game.hud.got(Satchel.list({got.kind: got.n}))
		_went_in()
	var came := Fleece.of_heads(got.kind, int(got.get("n", 1)))
	came[Knitted.WOOL] = tuft
	game.pastimes.wool_came(came)
	game.wild.touched(area, id)


## The one a touch is on that has nothing to give yet, or "".
func _bare_patch(at: Vector2) -> String:
	for id: String in part().patches:
		if not part().patches[id].gift.visible and game.screen_gap(part().patch_middle(id), at) < game.REACH:
			return id
	return ""


func _still_growing(area: Shore, id: String) -> void:
	game.wild.touched(area, id)
	var from: Vector2i = game.walker.tile
	for i in 40:  # Somebody may be speaking. The answer comes after that, unless the player has gone on.
		if game.shore == null or game.hud.toast_text() == "":
			break
		await _wait(0.2)
	if game.shore == null or not is_instance_valid(area) or game.walker.tile != from or game.hud.toast_text() != "" or not area.patches.has(id):
		return
	var said: Dictionary = game.words.steps.patch
	var lines: Array = said.get("boat" if id == "patch_boat" else area.patches[id].kind, said.plant)
	game.hud.say(lines[0])


func _find(area: Shore) -> void:
	var digging := area.place == "long_sand"
	game.person.action = "dig" if digging else "pick"
	game.sound.play("dig" if digging else "pick")
	await _wait(1.6 if digging else 0.9)
	if game.person.action in ["dig", "pick"]:
		game.person.action = ""
	if game.shore and game.mode == game.Mode.SHORE:  # Or on the way home already, and it keeps until next time.
		_found(Shore.SECRETS[area.place], area)


## Told once the hands are free. By then they may be on the way home, and it keeps until next time.
func _found(id: String, area: Shore) -> void:
	var here: int = game.homes
	var mode: int = game.mode
	var shore: Shore = game.shore
	while here == game.homes and (game.hud.is_open() or game.hud.cloth.open or game.hands.busy() or game.crabs.busy()):
		await get_tree().process_frame
	if here != game.homes or mode != game.mode or shore != game.shore:
		return
	if not game.sim.find_secret(id, game.clock.now()):
		return
	area.show_life(game.sim)
	game.sound.play("grow")
	var finder: PersonModel = game.person
	if id in ["s_teapot", "s_steps", "s_hook"]:  # Held up, so that it can be seen.
		finder.hold_bowl(game.look, FoodModels.keepsake(id))
		finder.look_at_point(game.view.global_position, 3.0)
	game.hud.open_talk("", game.words.teapot if id == "s_teapot" else game.words.secrets[id], func() -> void:
		game.hud.close()
		finder.hold_bowl(game.look, null)
		game.hud.bump()
		game.nipper.later(game.words.nipper["teapot" if id == "s_teapot" else id])
		if id == "s_teapot":  # What the whole island is about, from the first beach on.
			game.sim.mark_seen("told:question")
			game.nipper.later(game.words.nipper.question)
		game.stories.after(id))


func ask_lamp() -> void:
	var said: Dictionary = game.words.choices.c_lamp
	game.hud.open_choice(said.ask, [
		[said.options[0], _choose_lamp.bind("lit")], [said.options[1], _choose_lamp.bind("dark")], ["Decide another day", game.hud.close]])


func _choose_lamp(option: String) -> void:
	game.hud.close()
	game.sim.choose("c_lamp", option, game.clock.now())
	game.shore.show_life(game.sim)
	game.sound.play("grow")
	var bartle: PersonModel = game.shore.people.get("bartle")
	if bartle:  # He looks round at it, whatever time it is.
		var way: Vector3 = game.shore.lamp_position() - bartle.position
		bartle.rotation.y = atan2(way.x, way.z)
		bartle.look_at_point(game.shore.to_global(game.shore.lamp_position()), 6.0)
		if option == "lit":
			bartle.play("wave")
	var said: Dictionary = game.words.choices.c_lamp
	game.hud.say(said.results[1] if option == "dark" else said.by_day if game.light_now() == "day" else said.results[0], 5.0)


func _in_round_door(at: Vector2) -> bool:
	var middle: Vector3 = game.shore.to_global(BurrowsDress.WAY_IN + Vector3(0, BurrowsDress.UP, 0))
	return game.sim.here() == "grass_shoulder" and middle.distance_to(game.person.global_position) < CloseUp.FAR and on_round(middle, BurrowsDress.ROUND, at)


## Whether a touch is on something round, this wide from its middle.
func on_round(middle: Vector3, wide: float, at: Vector2) -> bool:
	var view: View = game.view
	return not view.is_position_behind(middle) and view.unproject_position(middle).distance_to(at) < view.unproject_position(middle).distance_to(view.unproject_position(middle + view.global_basis.x * wide))
