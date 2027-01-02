class_name Beckon
extends Node
## Shows who has something new to say, before anybody touches them. They look over and wave as the player comes near, and a
## small empty bubble with three dots waits over their head: the same paper as the bubble they talk in, so that it needs no
## explaining. Touching it is touching them. Whoever the story is about now has a small teacup in it instead (core/story.gd),
## and comes before the others. Whoever has only everyday words has no dots, and whoever is only passing isn't
## listed at all: what is said on touching those has no tail (see ui/bubble.gd), because it is about them and not from them.
## Anything that can be talked to adds a function to `asks`, which gives [{node, new, touch, who}] for whoever is here now.
## Somebody who was scenery until today simply turns up in that list.

const NEAR := 12.0  ## Metres.
const MOST := 2  ## At once, the nearest first.
const EVERY := 0.5
const WAVES := 7.0
const REACH := 26.0  ## Points round the middle of the small bubble.

var game: Node
var asks: Array[Callable] = []
var marks := BeckonMarks.new()
var _here := []  ## Those with something new who are near enough: {node, touch, up}.
var _look_in := 0.0
var _waved := {}  ## Whoever has already waved on this visit to the place.
var _place: Variant


func _init(main: Node) -> void:
	game = main


func build() -> void:
	asks.append(game.islanders.about)
	asks.append(game.story_play.about)
	asks.append(func() -> Array: return [{"node": game.nipper.body, "new": game.nipper.has_news() or game.story_play.waits("nipper"), "touch": game.nipper.ask, "last": true}])  # Nobody has to look elsewhere for him.
	game.hud.lay_over_cloth(marks)
	marks.get_parent().move_child(marks, 0)


func step(dt: float) -> void:
	if game.shore != _place:
		_place = game.shore
		_waved.clear()
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = EVERY
		_look_round()
	var on := []
	if _may_show():
		for each: Dictionary in _here:
			var at := _spot(each)
			if at != Vector2.INF:
				on.append([at, each.main])
	marks.still = game.view.still
	marks.dark = game.hud.dark
	marks.show_at(on, dt)


func _may_show() -> bool:
	return game.mode in [game.Mode.HOME, game.Mode.SHORE] and not game.hud.is_open() and not game.hud.cloth.open and not game.hud.framing and not game.hud.hushed \
			and not game.hands.busy() and not game.build.on and not game.rooms.on() and not game.crabs.busy() and not game.together.away.on() and not game.crab_is_moving()


func _look_round() -> void:
	_here.clear()
	if not _may_show():
		return
	var me: Vector3 = game.person.global_position
	for ask in asks:
		for each: Dictionary in ask.call():
			if each.new and is_instance_valid(each.node) and not game.scenes.has(each.node) and each.node.is_visible_in_tree() and each.node.global_position.distance_to(me) < NEAR and not _is_behind_walls(each.node):
				each.main = Story.is_about(game.sim, each.get("who", ""))
				_here.append(each)
	_here.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return b.has("last") if a.has("last") != b.has("last") else a.main if a.main != b.main else a.node.global_position.distance_squared_to(me) < b.node.global_position.distance_squared_to(me))
	_here = _here.slice(0, MOST)
	for each: Dictionary in _here:
		var id: int = each.node.get_instance_id()
		if not each.node.has_method("face"):
			each.up = CloseUp.room_of(each.node).end.y - each.node.global_position.y
		elif not _waved.has(id) and each.node.global_position.distance_to(me) < WAVES:
			_waved[id] = true
			each.node.look_at_point(game.person.face(), 3.0)
			if each.node.gesture == "":
				each.node.play("wave")


## Whether the player is in a house and they aren't in there too. Dots would hang on the wall, with nobody under them.
func _is_behind_walls(node: Node3D) -> bool:
	if not game.inside.walls_in():
		return false
	var home: Home = game.here_home()
	return not game.inside.reaches(home.tile_at(home.to_local(node.global_position)))


## Where its small bubble points on the screen.
func _spot(each: Dictionary) -> Vector2:
	if not is_instance_valid(each.node) or not each.node.is_visible_in_tree():  # Gone since the last look round.
		return Vector2.INF
	var top: Vector3 = each.node.face() + Vector3(0, 0.42, 0) if each.node.has_method("face") else each.node.global_position + Vector3(0, each.up, 0)
	if game.view.is_position_behind(top):
		return Vector2.INF
	var at: Vector2 = game.view.unproject_position(top)
	return at if game.get_viewport().get_visible_rect().grow(-20.0).has_point(at) else Vector2.INF


## A touch on one of the small bubbles.
func tap(at: Vector2) -> bool:
	if not _may_show():
		return false
	var who := {}
	var near := REACH
	for each: Dictionary in _here:  # Two may overlap. The nearer one is meant.
		var spot := _spot(each)
		var gap := at.distance_to(spot + BeckonMarks.MIDDLE)
		if spot != Vector2.INF and gap < near:
			near = gap
			who = each
	if who.is_empty() or _lying(at, near, who.has("last")) <= near:
		return false
	game.sound.play("tap")
	who.touch.call()
	return true


## How far a touch is from the nearest thing that may be meant instead. A bubble may hang right in front of one. A plant that
## is ready for something counts as twice as near: it wants one touch and is content, and the bubble stays. Whatever else
## stands behind the paper itself, such as a lantern, can wait: the bubble goes once it has been touched. Nipper is always about
## and often has some small thing to tell, so his never takes a touch that is on a thing itself (`gives_way`).
func _lying(at: Vector2, gap: float, gives_way := false) -> float:
	if game.shore == null:
		if game.sea_lumps.gap_home(at) < gap:
			return 0.0
		var thing: Dictionary = game.hands.thing_at(at)
		if game._is_ready(thing):
			return game.hands.gap_to_thing * 0.5
		if gives_way:
			return 0.0 if game.hands.is_on_it() else game.hands.gap_to_thing
		return INF if gap < BeckonMarks.SIZE.y * 0.5 else game.hands.gap_to_thing
	var near: float = minf(game.tides.gap(at), minf(game.sea_lumps.gap(at), game.plate_finds.gap(at)))
	if is_instance_valid(game.crabs.shell) and game.crabs.shell.visible:
		near = minf(near, game.screen_gap(game.crabs.shell.global_position + Vector3(0, 0.15, 0), at))
	for part: Shore in game.shore.parts():
		for node: Node3D in part.pickup_nodes:
			if node.visible:
				near = minf(near, game.screen_gap(node.global_position + Vector3(0, 0.15, 0), at))
	return near
