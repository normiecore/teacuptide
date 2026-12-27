class_name BedPlay
extends Node
## The six oldest hollows in the dunes, worked together as each row of the circle is (play/field.gd): planting in them, looking after what grows there, and seeing the place come back.
## The rules are in core/revive.gd, and world/dunes.gd draws it.

const PLACE := "dunes"
const PICKS := "all"  ## What Pick does here: all six.
const SOWS := "sow_rest"  ## And for putting the same seed in all of them.

var game: Node
var _spot := ""  ## The hollow that the satchel was opened for.
var _look := 0.0


func _init(main: Node) -> void:
	game = main


func _is_here() -> bool:
	return game.shore != null and game.ashore.part().place == PLACE


## Whether the player is by an empty hollow that this would grow in.
func has_room(id: String) -> bool:
	return _is_here() and Revive.suits(game.sim, PLACE, id) and Dunes.PLOTS.any(func(spot: String) -> bool: return not Revive.planted(game.sim, PLACE).has(spot))


## The one a touch is on and how far it is from it, or ["", INF].
func _under(at: Vector2) -> Array:
	var best := ["", game.REACH * 1.1]
	if _is_here():
		for spot: String in Dunes.PLOTS:
			var away: float = game.screen_gap(_middle(spot), at)
			if away < best[1]:
				best = [spot, away]
	return best if best[0] != "" else ["", INF]


func gap(at: Vector2) -> float:
	return _under(at)[1]


func _middle(spot: String) -> Vector3:
	var there: Shore = game.ashore.part()
	var high := 0.1
	var p: Dictionary = Revive.planted(game.sim, PLACE).get(spot, {})
	if game.content.plants.has(p.get("id", "")):
		high = minf(PlantModels.height(p.id, Revive.stage(game.sim, p, game.clock.now())) * 0.5, 0.7)
	return there.to_global(there.at(there.spot(spot)) + Vector3(0, high, 0))


func tap(at: Vector2) -> bool:
	var found: String = _under(at)[0]
	if found == "":
		return false
	game.sound.play("tap")
	game.walker.go([game.ashore.part().spot(found)] as Array[Vector2i], true, _use.bind(found))
	return true


func _use(spot: String) -> void:
	if not _is_here():
		return
	var sim: Sim = game.sim
	var now: float = game.clock.now()
	var words: Dictionary = game.words.beds
	var p: Dictionary = Revive.planted(sim, PLACE).get(spot, {})
	if p.is_empty():
		_spot = spot
		if _things().is_empty():
			var any: bool = not sim.state.bag.seeds.is_empty() or not sim.state.bag.potted.is_empty()
			game.hud.say(words.windy if any else words.none, 6.0)
			return
		game.satchel.open("bed")
		game.hud.say(words.choose, 4.0)
	elif not game.content.plants.has(p.id):  # From a newer build.
		game.hud.say(words.growing, 5.0)
	elif is_ripe(PLACE, spot):
		game.sound.play("tap")  # Pick all lies beside it.
	elif Revive.can_water(sim, PLACE, spot, now):
		for each: String in Revive.planted(sim, PLACE):
			Revive.water(sim, PLACE, each, now)
		busy_with("water", "water")
		_after()
	else:
		var fast := Fields.pace(sim, PLACE, p.id) > 1.0
		game.hud.say(words.picked if Revive.stage(sim, p, now) == 2 else game.words.fields.fast if fast else words.growing, 6.0)
		game.sound.effect("plant", 1.0, 0.5)
	if game.content.plants.has(p.get("id", "")):
		game.wild.touched_bed(self, game.ashore.part(), spot)


## What could go in, for the satchel laid out for it: [[kind, id]].
func _things() -> Array:
	var bag: Dictionary = game.sim.state.bag
	var out := []
	for id: String in game.content.plants:
		if not Revive.suits(game.sim, PLACE, id):
			continue
		if int(bag.seeds.get(id, 0)) > 0:
			out.append(["seed", id])
		if MakeSpace.potted(game.sim, id) > 0:
			out.append(["potted", id])
	return out


func fill(_cloth: Cloth) -> void:
	for each: Array in _things():
		if each[0] == "seed":
			game.satchel.add_seed(each[1])
		else:
			game.satchel.add_potted(each[1])


func act(thing: Dictionary) -> void:
	game.hud.cloth.open = false
	game.hud.hush()
	var now: float = game.clock.now()
	if not _is_here():
		return
	if not Revive.put_in(game.sim, PLACE, _spot, thing.kind, thing.id, now):
		return
	busy_with("sow", "scoop")
	_after()
	game.wild.touched_bed(self, game.ashore.part(), _spot)


## A moment of digging, watering or picking, and its sound.
func busy_with(what: String, heard: String) -> void:
	game.person.action = what
	if game.sound.has(heard):
		game.sound.effect(heard, 1.0, 0.8)
	await get_tree().create_timer(0.9).timeout
	if game.person.action == what:
		game.person.action = ""


# --- For the button beside a plant (play/wild.gd), as in play/field.gd ------------------------------------------------------


func middle(_place: String, spot: String) -> Vector3:
	return _middle(spot)


func plant_at(_place: String, spot: String) -> Array:
	var p: Dictionary = Revive.planted(game.sim, PLACE).get(spot, {})
	var now: float = game.clock.now()
	return [p.id, Revive.stage(game.sim, p, now), Revive.waits(game.sim, PLACE, spot, now)] if game.content.plants.has(p.get("id", "")) else []


func is_ripe(_place: String, spot: String) -> bool:
	return Revive.has_gift(game.sim, PLACE, spot, game.clock.now())


## More of the same seed, and another bed for it.
func can_sow_on(_place: String, spot: String) -> bool:
	var id: String = Revive.planted(game.sim, PLACE).get(spot, {}).get("id", "")
	return int(game.sim.state.bag.seeds.get(id, 0)) > 0 and Revive.suits(game.sim, PLACE, id) and Dunes.PLOTS.any(func(s: String) -> bool: return not Revive.planted(game.sim, PLACE).has(s))


func sow_on(_place: String, spot: String) -> void:
	if Revive.sow_all(game.sim, PLACE, Dunes.PLOTS, spot, Revive.planted(game.sim, PLACE)[spot].id, game.clock.now()).is_empty():
		return
	busy_with("sow", "scoop")
	_after()


func pick_ripe(_place: String, _spot: String) -> void:
	game.field.gathered(Revive.pick_all(game.sim, PLACE, game.clock.now()), _middle)
	_after()


func dig(_place: String, spot: String) -> Dictionary:
	var was: Dictionary = Revive.planted(game.sim, PLACE).get(spot, {})
	if Revive.dig_up(game.sim, PLACE, spot, game.clock.now()) == "":
		return {}
	_after()
	return {"was": was, "potted": game.sim.state.bag.potted.back()}


func undo(_place: String, spot: String, step_: Dictionary) -> bool:
	if not Fields.undo_dig(game.sim, Revive.planted(game.sim, PLACE), spot, step_.was, step_.potted):
		return false
	_after()
	return true


func _after() -> void:
	game.shore.inland.show_revive(game.sim, game.clock.now(), true)
	game.save()


## The rules look after it wherever the player is. Here it is seen, and said the first time.
func step(dt: float) -> void:
	_look -= dt
	if _look > 0.0 or not _is_here():
		return
	_look = 1.0
	game.shore.inland.show_revive(game.sim, game.clock.now(), true)
	if Swamp.is_up(game.sim) and not game.sim.seen("swamp"):
		game.sim.mark_seen("swamp")
		game.nipper.later_here(game.words.beds.swamp)
	var at := Revive.step(game.sim, PLACE)
	if at > 0 and not game.sim.seen("revived:%d" % at):
		for i in range(1, at + 1):
			game.sim.mark_seen("revived:%d" % i)
		game.nipper.later_here(game.words.beds.steps[at - 1])
