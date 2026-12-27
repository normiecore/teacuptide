class_name SitePlay
extends Node
## Putting things into something large that has been begun. The rules are in core/sites.gd.

var game: Node


func _init(main: Node) -> void:
	game = main


func touch(site: Dictionary) -> void:
	var sim: Sim = game.sim
	var uid := int(site.uid)
	game.walker.go(sim.cells(site.id, Sim.tile_of(site), int(site.turn)), true, func() -> void:
		var here := sim.by_uid(uid)
		if here.is_empty() or not Sites.is_site(here.id):
			return
		var id := Sites.of(here.id)
		var went := Sites.put_in(sim, here, game.clock.now())
		if went.is_empty():
			game.hud.say(_told("wants", id, Sites.wants(sim, here)), 4.5)
			return
		game.person.action = "hammer"
		for i in 3:
			game.sound.effect("knock", randf_range(0.9, 1.1), 0.8)
			await get_tree().create_timer(0.32).timeout
		if game.person.action == "hammer":
			game.person.action = ""
		if not game.home.things.has(uid):
			return
		game.home.refresh()
		game.hands.puff(game.home.things[uid].global_position, 1.1)
		game.hands.thud(here.id, 1.0)
		if not Sites.is_site(here.id):
			game.sound.shimmer(3.0)
			game.hud.say(_told("done", id, {}), 6.0)
			game.stages.touched(here)  # If more can be built on to it.
		else:
			game.hud.say(_told("more", id, Sites.wants(sim, here)), 4.5)
		game.save())


func _told(which: String, id: String, wants: Dictionary) -> String:
	return (game.words.sites[which] as String).format({"thing": game.content.name_of(id).to_lower(), "wants": Satchel.list(wants)})
