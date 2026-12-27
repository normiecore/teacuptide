class_name Bringing
extends RefCounted
## Giving a plant to somebody with a name. After a few words with them the player can lay out the grown plants in the satchel and
## choose one. The one they would love is planted there and then, and anything else they give back. The rules are in core/brought.gd.

const MODE := "bring"  ## What the satchel is laid out for meanwhile.

var game: Node
var _who := ""  ## Whom the plants are laid out for.
var _here := ""


func _init(main: Node) -> void:
	game = main


## Where somebody is, as core/brought.gd has it, or "" if they aren't about.
func place_of(who: String) -> String:
	var place: String = game.whereabouts.where_is(who)
	return Brought.ICE if who == "ingrid" and place != "" else place


## What can be chosen after talking to them (CloseUp.also).
func offer(whom: Dictionary) -> Array:
	var who: String = whom.who
	if place_of(who) == "long_sand" and StrandNight.is_on(game.sim):  # Nobody lays out a satchel in the middle of that.
		return []
	if not Brought.all().has(who) and who not in Brought.NEVER or not Brought.can_offer(game.sim, who, place_of(who)):
		return []
	return [game.words.wild.bring, _lay_out.bind(who)]


func _lay_out(who: String) -> void:
	game.hud.close()
	_who = who
	_here = place_of(who)
	game.satchel.open(MODE)


## Whoever waits while the player looks through the satchel, or "".
func waits() -> String:
	return _who if _who != "" and game.hud.cloth.open and game.satchel.mode == MODE else ""


func fill(_cloth: Cloth) -> void:
	for id: String in Brought.plants(game.sim):
		game.satchel.add_potted(id)


func act(thing: Dictionary) -> void:
	var who := _who
	_who = ""
	game.hud.cloth.open = false
	game.hud.hush()
	if who == "" or place_of(who) != _here:
		return
	if Brought.give(game.sim, who, _here, thing.id, game.clock.now()):
		_plant(who)
	game.neighbours.answers[who] = Brought.answer(game.sim, who)
	if not game.whereabouts.talk(who):
		game.neighbours.answers.erase(who)


## It stands there from now on.
func _plant(who: String) -> void:
	for area: Shore in game.ashore.land().parts():
		BroughtPlants.show(area, game.sim)
	var node := BroughtPlants.node_of(game.ashore.land(), who)
	if node:
		game.hands.puff(node.global_position + Vector3(0, 0.2, 0), 0.7)
	game.beds.busy_with("sow", "scoop")
	game.buzz(0.4)
	game.hud.bump()
	game.save()


## The word on one that stands there, when it is touched.
func about(what: String) -> Array:
	var who := what.trim_prefix(BroughtPlants.MARK)
	return [Brought.all()[who].get("touched", game.words.wild.theirs).format({"thing": game.content.name_of(Brought.of(game.sim)[who].id), "name": Named.about(who).name})]
