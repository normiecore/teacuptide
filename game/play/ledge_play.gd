class_name LedgePlay
extends Node
## More ground at home, by touch. Old crust that is loose comes off. New shell that buds on several sides says where it is,
## and one button beside it grows it there. Grown, it says what it would take, and the button lays whatever the satchel has
## of that. The rules are in core/old_crust.gd and core/ledge.gd.

const CRUST_SCENE := "old_crust"  ## In data/scenes.json.
const LEDGE_SCENE := "ledge_comes_up"
const LIFT_SCENE := "neighbours_lift"
const LIFTED := "story:lifted"  ## The neighbours have brought a side up. A page of the story waits for it.

var game: Node


func _init(main: Node) -> void:
	game = main


## The two terraces under old crust. Loose, it comes off from where somebody stands beside it.
func touch_crust(id: String) -> void:
	var sim: Sim = game.sim
	game.home.rattle(id)
	game.sound.play("knock")
	if not OldCrust.is_loose(sim, OldCrust.next(sim)):
		game.nipper.say(Guide.says_of_room(sim, game.words) if Growths.on() else game.nipper._fill(game.words.guide.terrace.stuck, {"words": Guide.more_room(sim)}))
		return
	game.walker.go(_beside(OldCrust.next(sim)), false, func() -> void:
		var loose := OldCrust.next(sim)
		if not OldCrust.is_loose(sim, loose):
			return
		game.person.action = "dig"
		if Growths.on():  # Years of it, and whoever is aboard lends a claw.
			game.crabs.come_and_look(game.walker.tile, 6.0)
			for i in 3:
				game.sound.play("dig")
				await get_tree().create_timer(0.8).timeout
		else:
			game.sound.play("dig")
			await get_tree().create_timer(0.8).timeout
		if game.person.action == "dig":
			game.person.action = ""
		if game.sim == sim and OldCrust.clear(sim, loose, game.clock.now()):
			game.save()
			if loose != Growths.SUMMIT and SceneView.may_show(CRUST_SCENE):
				game.scene_view.begin(CRUST_SCENE))


func touch(id: String) -> void:
	var sim: Sim = game.sim
	game.sound.play("knock")
	if Ledge.is_budding(sim.state):
		if game.growth.side != "":  # They are on their way up already.
			return
		_say("bud", id)
		game.arrange.offer("here", middle.bind(id), _choose.bind(id))
		return
	if Ledge.extent(sim.state, game.clock.now()) < 1.0:
		_say("coming", id)
		return
	if not sim.state.ledge.seen:
		sim.state.ledge.seen = true
		sim.dirty = true
	if Growths.on():
		_say("bare", id)
		game.arrange.offer("rake", middle.bind(id), _lay.bind(id))
		return
	var wants := Ledge.wants(sim)
	var short: Array = wants.keys().filter(func(m: String) -> bool: return int(sim.state.bag.materials.get(m, 0)) < int(wants[m]))
	_say("is" if sim.state.ledge.given.is_empty() else "still", id, "" if short.is_empty() else game.where_from(short[0]))
	if Ledge.can_give(sim):
		game.arrange.offer("give", middle.bind(id), _lay.bind(id))


func _choose(id: String) -> void:
	if game.growth.is_lifted():
		game.sim.mark_seen(LIFTED)
		if not _show_lift(id):
			game.growth.lift(id)
		return
	var shown := shows_ledge(game.sim)  # Asked first: once it is chosen, it is the next one's turn.
	var is_slope: bool = Growths.on() and Growths.of_side(game.sim) == Growths.SLOPE and Named.did(game.sim, "walter", "moved") > 0
	if Ledge.choose(game.sim, id, game.clock.now()):
		game.save()
		if shown and game.scene_view.begin(LEDGE_SCENE):
			return
		game.sound.play("rumble")
		game.buzz(0.3)
		if is_slope:
			game.story_play.parts[3].slope_came()


## The scene in which friends lift it. It is garden before the scene begins, so nothing is lost if the game is closed in it.
func _show_lift(id: String) -> bool:
	if not SceneView.may_show(LIFT_SCENE) or not game.scene_view.can_begin(LIFT_SCENE) or not Ledge.choose(game.sim, id, game.clock.now()):
		return false
	game.growth.show_side(1.0)
	Ledge.give(game.sim, game.clock.now())
	game.save()
	return game.scene_view.begin(LIFT_SCENE)


## Whether a scene shows how the next side comes up. It is the first, and the crab lies low in the scene and not before.
static func shows_ledge(sim: Sim) -> bool:
	return Growths.on() and Growths.of_side(sim) == Growths.LEDGE and Ledge.nth(sim) == 0 and SceneView.may_show(LEDGE_SCENE)


func _say(which: String, id: String, more := "") -> void:
	var text: String = game.words.ledge[which].format({"where": game.content.terraces[id].where, "wants": Satchel.list(Ledge.wants(game.sim)), "crab": game.crab_name(), "squares": game.sim.content.terraces[id].tiles})
	game.hud.say((Sayings.capital(text) + " " + more).strip_edges(), 7.0)


func middle(id: String) -> Vector3:
	var r: Rect2i = Content.TERRACE_RECTS[id]
	return game.home.to_global((Home.at(r.position, game.home.height_of(id)) + Home.at(r.end - Vector2i.ONE, game.home.height_of(id))) * 0.5)


## Somebody walks to the edge of it, and it is laid from there.
func _lay(id: String) -> void:
	game.walker.go(_beside(id), false, func() -> void:
		if Growths.on():
			await _rake(id)
			return
		var went := Ledge.give(game.sim, game.clock.now()) if Ledge.at(game.sim.state) == id else {}
		if went.is_empty():
			return
		game.save()
		if Ledge.at(game.sim.state) == id:  # Some of it, and it can be had back.
			_say("more", id)
			game.arrange.offer_undo(middle.bind(id), func() -> void:
				Ledge.take_back(game.sim, went)
				game.save()
				game.hud.say(game.words.ledge.back, 4.0))
		else:
			game.sound.shimmer(3.0)
		game.person.action = "hammer"
		for i in 3:
			game.sound.effect("knock", randf_range(0.9, 1.1), 0.8)
			await get_tree().create_timer(0.32).timeout
		if game.person.action == "hammer":
			game.person.action = "")


## Sand and weed come off, and it is garden.
func _rake(id: String) -> void:
	game.person.action = "dig"
	for i in 3:
		game.sound.play("dig")
		await get_tree().create_timer(0.7).timeout
	if game.person.action == "dig":
		game.person.action = ""
	if Ledge.at(game.sim.state) == id:
		Ledge.give(game.sim, game.clock.now())
		game.save()
		game.sound.shimmer(3.0)


## One square of that, for whoever only wants to go and look.
func stand(id: String) -> Vector2i:
	var by := _beside(id)
	return by[by.size() / 2] if not by.is_empty() else game.walker.tile


## The ground that is there already and nearest to it.
func _beside(id: String) -> Array[Vector2i]:
	var r: Rect2i = Content.TERRACE_RECTS[id]
	var least := 1000
	var out: Array[Vector2i] = []
	for level: String in Rooms.garden(game.sim).terraces:
		for t: Vector2i in game.sim.tiles_of(level):
			if not game.open_at_home(t):
				continue
			var off := maxi(maxi(r.position.x - t.x, t.x - r.end.x + 1), 0) + maxi(maxi(r.position.y - t.y, t.y - r.end.y + 1), 0)
			if off < least:
				least = off
				out.clear()
			if off == least:
				out.append(t)
	return out
