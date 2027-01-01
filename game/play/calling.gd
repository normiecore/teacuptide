class_name Calling
extends RefCounted
## Saying what a thing is when it is touched: its name, for how long, and what a touch does. main.gd holds it.

var game: Node


func _init(of: Node) -> void:
	game = of


## Whatever is touched at home has its name over it for a while. A plant keeps it longer, because seedlings look much alike.
func _call(thing: Dictionary) -> void:
	if thing.has("stage") and game.content.plants.has(thing.id) or game.content.objects.has(thing.get("id", "")):
		game._called = {"uid": int(thing.uid), "left": Hands.WARM if thing.has("stage") else game.NAMED}


## What has just been put down says what a touch does, until one of its kind has been touched once. In no other way does a
## touch depend on when it comes: it always does what the thing is for, and turning is a token beside it.
func introduce(thing: Dictionary) -> void:
	if thing.id in RopePosts.IDS and not RopePosts.can_ride(game.sim, thing):
		return
	if game.words.touches.has(thing.id) and not game.sim.seen("touched:" + Sizes.kind(thing.id)):
		game._called = {"uid": int(thing.uid), "left": Hands.WARM, "does": game.words.hints.touch_to % game.words.touches[thing.id]}


## Its name, and under it that it can be held, until somebody has held something and seen the buttons that brings.
func says_hold(thing: Dictionary) -> void:
	_call(thing)
	if game._called.get("uid") != int(thing.uid) or game.sim.seen(Arrange.HELD):
		return
	var said: Dictionary = game.words.hints
	if not thing.has("stage"):
		if game.arrange.ready():
			game._called.merge({"left": Hands.WARM, "does": said.hold_thing}, true)
		return
	var offers: Array = game.arrange.for_plant(thing).map(func(o: Array) -> String: return o[0])
	if not offers.is_empty():
		game._called.does = said.hold_both if "pick" in offers and "dig" in offers else said.hold_pick if "pick" in offers else said.hold_dig


## What a tap walks to before it is about the thing itself: a path, and edging along a bed.
func thing_to_walk_on(thing: Dictionary) -> bool:
	return game.content.is_ground(thing.id) or game.content.layer_of(thing.id) == Content.RIM and not Rims.stands(thing.id)


## Such a thing gives its name the first time only, or a stroll along a path would be one name after another.
func _call_once(thing: Dictionary) -> void:
	if not game.sim.seen("named:" + thing.id):
		game.sim.mark_seen("named:" + thing.id)
		_call(thing)


func called_uid() -> int:
	return int(game._called.uid) if game._called.get("left", 0.0) > 0.0 else -1


## Where that name goes, as Hud.show_labels wants it: {name: a point on the screen}. Nothing while something is in the hand.
## For somebody who was looked for (play/finding.gd) `at` gives the point over them.
func _called_at() -> Dictionary:
	if game._called.is_empty() or game.mode != game.Mode.HOME and not (game.mode == game.Mode.SHORE and game._called.has("at")) or game._called.left <= 0.0 or game.hands.busy():
		return {}
	if game._called.has("at"):
		var over: Variant = game._called.at.call()
		return {} if over == null or game.view.is_position_behind(over) else {game._called.name: game.view.unproject_position(over)}
	var thing: Dictionary = game.sim.by_uid(game._called.uid)
	if thing.is_empty() or not game.home.things.has(game._called.uid) or not game.home.things[game._called.uid].is_visible_in_tree():
		return {}
	var high := PlantModels.height(thing.id, int(thing.stage)) if thing.has("stage") else ObjectModels.height_of(thing)
	var top: Vector3 = game.home.things[game._called.uid].global_position + Vector3(0, high + 0.1, 0)
	return {} if game.view.is_position_behind(top) else {game.content.name_of(thing.id): game.view.unproject_position(top)}


## The name of what was touched last, and nothing else. All there is to label in a room.
func label_called(dt: float) -> Dictionary:
	if not game._called.is_empty():
		game._called.left -= dt
	return _called_at()


## What a touch on it does, while its name is there to say so: {name: words}.
func _does() -> Dictionary:
	return {game._called.get("name", game.content.name_of(game.sim.by_uid(game._called.uid).get("id", ""))): game._called.does} if game._called.has("does") and not _called_at().is_empty() else {}


## Words that say to touch something are touched themselves, too, and must not lead to whatever stands behind them.
func _says_what_to_do_at(at: Vector2) -> bool:
	return not _does().is_empty() and game.hud.label_rect(_does().keys()[0]).grow(6).has_point(at)


## Whoever has been down knows the way, and at home the words would only lie across the view. The beach is touched itself.
func names_the_way_down() -> bool:
	return game.hud.labels_on and not game.sim.seen("shore")


## Where its name goes: over the bowl too, while there is one.
func _over_satchel() -> Vector2:
	return game.hud.satchel.position + Vector2(46, 4 - (MealSign.SIZE + 8.0) * game.hud.meal.modulate.a)


func _label_things(dt: float) -> void:
	var at := label_called(dt)
	if game.hands.carrying.get("how") in ["gift", "dish"] and not game.view.is_position_behind(game.crab.face()):
		at[game.crab_name()] = game.view.unproject_position(game.crab.face()) + Vector2(0, 12)  # Which crab is meant is never in doubt.
	elif game.nipper.points_at_crab() and not game.view.is_position_behind(game.crab.eyes_position()):
		at[game.crab_name()] = game.view.unproject_position(game.crab.eyes_position() + Vector3(0, 1.4, 0))
	if game.hud.labels_on and game.mode == game.Mode.HOME:
		if names_the_way_down() and game.ashore.can_go() and not game.view.is_position_behind(game.ashore.beach_middle()):
			at["Go ashore"] = game.view.unproject_position(game.ashore.beach_middle())
		at["Satchel"] = _over_satchel()
		if game.build.is_shown():
			at["Build"] = game.build.middle() - Vector2(0, 34)
	elif game.hud.labels_on and game.mode == game.Mode.SHORE:
		at["Satchel"] = _over_satchel()
	game.inside.name_ways(at)
	game.hud.way_home.says = game.words.steps.go_home if game.mode == game.Mode.SHORE else game.inside.way_out()
	game.hud.way_home.mark = "home" if game.mode == game.Mode.SHORE else "out"
