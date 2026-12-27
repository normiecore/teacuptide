class_name SharedPot
extends RefCounted
## One pot for everybody in a visit: each puts something in, and all eat. friends/together.gd holds it.

const POT_WAITS := 8.0  ## Seconds after the last thing before a shared pot is cooked.

var together: Together
var _put_in := {}  ## Whoever has something in the pot. They have a bowl of it, also if they are gone when it is ready.
var _put_at := {}  ## The home it is in.
var game: Node:
	get: return together.game


func _init(of: Together) -> void:
	together = of


## Whether friends have put things in the pot that is waiting. Then the host's own go in with them.
func sharing_pot() -> bool:
	return together._pot_shared and not game.cooking.pot.is_empty()


## Nobody is owed a bowl of a pot that was emptied, or of one in another home.
func step() -> void:
	if not _put_in.is_empty() and (game.cooking.pot.is_empty() and not game.cooking.busy() or not is_same(_put_at, game.sim.state)):
		_put_in.clear()


func _into_pot(from: String, gift: Dictionary) -> bool:
	var fires: Array = game.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "fire_ring" and game.sim.is_on(i))
	var cooking: Cooking = game.cooking
	if fires.is_empty() or gift.kind != "gift" or not Kitchen.is_edible(game.content, gift.id) or game.shore or together.my_place() != 0 or cooking.busy() or cooking.pot.size() >= Kitchen.MOST:
		return false
	if cooking.pot.is_empty() or not together._pot_shared and not game.hud.cloth.open:
		cooking.pot.clear()
		cooking._fire = int(fires[0].uid)
	if not game.home.things.has(cooking._fire):  # The one it began on has been put away.
		cooking._fire = int(fires[0].uid)
	cooking.jam = false  # It is a dish for all of them now.
	together._pot_shared = true
	_put_in[from] = true
	_put_at = game.sim.state
	together.guests.did(from, "pot")
	Friends.receive(game.sim, gift)
	cooking.pot.append(gift.id)
	cooking._toss(gift.id, cooking.pot.size(), together.company.people[from].person if together.company.people.has(from) else null)
	if game.hud.cloth.open and game.satchel.mode == "cooking":
		game.satchel._pull = -1  # A finger already down on the cloth would come up on something else.
		game.hud.cloth.held = -1
		game.satchel.fill()
	var thing := "some " + game.content.plants[gift.id].gift as String
	together.say("pot_in", {"name": together.called(from), "thing": thing}, 3.0)
	for id: String in together.others():
		if id != from:
			together.party.tell("pot", {"name": together.called(from), "id": gift.id}, id)
	together._pot_wait = POT_WAITS if cooking.pot.size() < Kitchen.MOST else 1.2
	return true


func _cook_together() -> void:
	if not sharing_pot() or game.cooking.busy():
		return
	if game.hud.cloth.open:  # The host is still choosing, or has a hand in the satchel.
		together._pot_wait = 2.0
		return
	game.cooking.start(false)
	together._pot_shared = game.cooking.busy()


## Friends have put something in and it is time to go. Nobody goes home without their bowl.
func _serve_now() -> void:
	if sharing_pot() and not game.cooking.busy():
		game.cooking.start(false)
	if together._pot_shared and game.cooking.busy():
		served(game.cooking._dish)


## The host is about to go into a house. What friends have put in is cooked now, and everybody has their bowl when it is done,
## wherever they are by then.
func going_in() -> void:
	if sharing_pot() and not game.cooking.busy():
		game.cooking.start(false)
	together._pot_shared = together._pot_shared and game.cooking.busy()  # Nobody misses their bowl if the visit ends before it is done.
	together._pot_wait = 0.0


## A pot is ready. Whoever is here gets a bowl.
func served(dish: String) -> void:
	together._pot_shared = false
	together._pot_wait = 0.0
	var here := together.others() if together.hosting() else []
	for id: String in here:
		together._give(id, {"kind": "dish", "id": dish}, {"why": "bowl"}, false)
	for id: String in _put_in:
		if id not in here:
			together._owe(id, {"kind": "dish", "id": dish}, "bowl")
	_put_in.clear()


## A guest at the fire.
func open_pot(fire: Dictionary) -> void:
	if not together.away.pal.is_empty():
		together.say("pot_out", {"host": together.host_name()})
		return
	game.walker.go([Sim.tile_of(fire)] as Array[Vector2i], true, func() -> void:
		if together.party == null or not together.away.on():
			return
		var now := together.away.sim.by_uid(int(fire.uid))
		if now.is_empty() or not together.away.sim.is_on(now):
			together.say("fire_out")
		elif not together.company.people.has(together.party.host) or together.company.people[together.party.host].down or together.my_place() != 0:
			together.say("pot_out", {"host": together.called(together.party.host)})
		elif Kitchen.larder(game.sim).is_empty():
			together.say("pot_empty")
		else:
			game.satchel.open("pot"))
