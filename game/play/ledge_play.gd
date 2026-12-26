class_name LedgePlay
extends Node
## The bare shell that the giant crab has grown. A touch says what it is and what it would take, and one button beside it
## lays whatever the satchel has of that. The rules are in core/ledge.gd.

var game: Node


func _init(main: Node) -> void:
	game = main


func touch(id: String) -> void:
	var sim: Sim = game.sim
	game.sound.play("knock")
	if Ledge.extent(sim.state, game.clock.now()) < 1.0:
		_say("coming", id)
		return
	var first: bool = not sim.state.ledge.seen
	if first:
		sim.state.ledge.seen = true
		sim.dirty = true
	var wants := Ledge.wants(sim)
	var short: Array = wants.keys().filter(func(m: String) -> bool: return int(sim.state.bag.materials.get(m, 0)) < int(wants[m]))
	_say("is" if sim.state.ledge.given.is_empty() else "still", id, "" if short.is_empty() else game.where_from(short[0]))
	if Ledge.can_give(sim):
		game.arrange.offer("give", _middle.bind(id), _lay.bind(id))


func _say(which: String, id: String, more := "") -> void:
	var text: String = game.words.ledge[which].format({"where": game.content.terraces[id].where, "wants": Satchel.list(Ledge.wants(game.sim)), "crab": game.crab_name()})
	game.hud.say((Sayings.capital(text) + " " + more).strip_edges(), 7.0)


func _middle(id: String) -> Vector3:
	var r: Rect2i = Content.TERRACE_RECTS[id]
	return game.home.to_global((Home.at(r.position, id) + Home.at(r.end - Vector2i.ONE, id)) * 0.5)


## Somebody walks to the edge of it, and it is laid from there.
func _lay(id: String) -> void:
	game.walker.go(_beside(id), false, func() -> void:
		var went := Ledge.give(game.sim, game.clock.now()) if Ledge.at(game.sim.state) == id else {}
		if went.is_empty():
			return
		game.save()
		if Ledge.at(game.sim.state) == id:  # Some of it, and it can be had back.
			_say("more", id)
			game.arrange.offer_undo(_middle.bind(id), func() -> void:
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
