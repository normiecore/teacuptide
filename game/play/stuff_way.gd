class_name StuffWay
extends RefCounted
## From the card of a material to where it comes from: the beach or the place further in, the thing at home that makes it, or
## the page where that is built. Where to get it in words is main.gd's where_from(). This is the button under those words,
## and there is none where a touch could do nothing, such as while the crab is walking.

var game: Node


func _init(main: Node) -> void:
	game = main


## {says, go}, or {} if there is nowhere to go for it now.
func to(kind: String) -> Dictionary:
	if game.together.away.on() or game.where_from(kind) == "" or game.mode not in [game.Mode.HOME, game.Mode.PROW, game.Mode.SHORE]:
		return {}
	if kind in Materials.MADE or kind == Salt.ID:
		return _to_maker(kind)
	var where: Dictionary = game.sim.where_is(kind, game.clock.now())
	var says: String = game.words.quest.there
	match where.how:
		"later", "heading", "":
			return {}
		"down_here":
			return {"says": says, "go": _over_to.bind(kind)} if game.mode == game.Mode.SHORE else {}
	if not _can_go(where.place):
		return {}
	return {"says": says, "go": _off_to.bind(where.place, kind)}


## Whether the crab can be asked for it, or it is the beach they are at. As travel.go_to_place() decides it.
func _can_go(place: String) -> bool:
	var stop: String = game.content.landing_of(place)
	return stop != "" and not game.travel.busy and game.travel.going() == "" and (stop == game.travel.place() or stop in game.sim.can_go())


func _off_to(place: String, kind: String) -> void:
	if game.rooms.on():
		await game.rooms.leave()
	game.travel.go_to_place(place, _over_to.bind(kind))


## On foot to the nearest of it that lies here. Whatever they do meanwhile comes first.
func _over_to(kind: String) -> void:
	if game.shore == null or not game.sim.ashore or game.hud.is_open() or game.walker.is_walking():
		return
	var tile: Variant = lies_at(kind)
	if tile != null:
		game.walker.go([tile] as Array[Vector2i], true)


## The nearest square with some of it in this part of the shore, or null.
func lies_at(kind: String) -> Variant:
	var area: Shore = game.ashore.part()
	var all: Array = []
	var patch := Patches.giving(game.sim, area.place, kind)
	if patch != "" and Patches.back_at(game.sim, area.place, patch) <= game.clock.now():
		all.append(area.spot(patch))
	var spots: Array = game.sim.state.places.get(area.place, {}).get("spots", [])
	for i in spots.size():
		if not spots[i].taken and spots[i].kind == kind:
			all.append(area.pickup_tile(i))
	var best: Variant = null
	for tile: Vector2i in all:
		if best == null or Vector2(tile - game.walker.tile).length() < Vector2(best - game.walker.tile).length():
			best = tile
	return best


## What is made at home: the thing that makes it if that stands here, or else the page where it is built or taken out.
func _to_maker(kind: String) -> Dictionary:
	if game.mode != game.Mode.HOME or game.rooms.on():
		return {}
	var how: String = game.sim.where_is(kind, game.clock.now()).how
	var maker := Salt.BOWL if kind == Salt.ID else Refine.FIRST if how == "made_storehouse" else Refine.maker_of(kind)
	var here := Names.at_home(game.sim, maker)
	if not here.is_empty() and how not in ["salt_make", "made_storehouse"]:
		return {"says": game.words.cards.show, "go": func() -> void:
			if not game.showing.thing(int(here.uid)):
				game.nipper.point_out(int(here.uid))}
	if how == "made_satchel":
		return {"says": game.words.cards.have.out, "go": game.satchel.open.bind("", maker)}
	if how in ["made_to_make", "made_storehouse"] and maker in game.satchel._known():
		return {"says": game.words.quest.make, "go": game.satchel.open.bind("making", maker)}
	return {}
