class_name Giving
extends RefCounted
## Presents in a visit: handing one over, what happens when the line drops on the way, and unwrapping. friends/together.gd holds it.

var together: Together
var page: GiftPage  ## What is in a parcel, and what goes into one.
var _unopened := []  ## Parcels a host has given the player in this visit, whose page hasn't been open yet.
var _offered := {}  ## Parcels after which the player has been shown the way to give something back.
var game: Node:
	get: return together.game


func _init(of: Together) -> void:
	together = of
	page = GiftPage.new(self)


## `mine` is out of the player's own satchel. Returns whether there was one to give.
func _give(to: String, gift: Dictionary, with: Dictionary, mine: bool) -> bool:
	var sent := Friends.send_off(game.sim, gift) if mine else {}
	if mine and sent.is_empty():
		return false
	if mine:
		Fruits.sent(game.sim, Presents.lines(gift))
		gift = sent.gift  # With what belongs to each thing: something made together keeps its names.
	var n := together.party._gift_n + 1  # Known beforehand, because the answer can come before present() returns.
	together._giving[n] = {"gift": gift, "mine": mine, "to": to, "why": with.get("why", ""), "sent": sent}
	together.party.present(to, gift, with)
	return true


## A guest pulls something up out of the satchel. It is wrapped and left where they stand.
func leave_gift(thing: Dictionary, index: int) -> void:
	var gift := {"kind": thing.kind, "id": thing.id}
	if thing.has("key"):
		gift.key = thing.key
	var why := why_not(thing)
	if why != "":
		game.hud.cloth.refuse(index)
		together.say(why, {}, 5.0)
		return
	if not together.away.pal.is_empty() and Friends.can_be_given(game.content, gift) and Friends.held(game.sim, gift) > 0:
		together.neighbours.leave_gift(gift, index)
		return
	if together.party == null or not Friends.can_be_given(game.content, gift) or Friends.held(game.sim, gift) < 1:
		game.hud.cloth.refuse(index)
		return
	give_to(together.party.host, gift)


## Why something in the satchel can't be given, as an id of what is said about it, or "".
func why_not(thing: Dictionary) -> String:
	var item := {}
	if thing.kind == "stored" and thing.has("key"):
		for each: Dictionary in game.sim.state.bag.stored_items:
			if Sim.look_key(each) == thing.key:
				item = each
				if Presents.stays(game.sim, "stored", thing.id, each) == "":
					break
	return Presents.stays(game.sim, thing.kind, thing.id, item)


## One thing or many, out of the player's satchel and to somebody in this visit. Returns whether it is on its way.
func give_to(id: String, gift: Dictionary) -> bool:
	var hosting := together.hosting()
	if not _give(id, gift, {"why": "gift"} if hosting else {"tile": [game.walker.tile.x, game.walker.tile.y], "why": "parcel"}, true):
		return false
	game.hud.cloth.open = false
	game.sound.effect("page", 1.2, 0.7)
	if not hosting:
		game.person.action = ""
	return true


## Something held out to somebody and let go over them. Returns whether it was taken for them.
func hand_to(job: Dictionary, points: Array) -> bool:
	if not together.hosting() or job.how not in ["gift", "dish"]:
		return false
	for point: Vector2 in points:
		var id := together.company.at(point, 46.0)
		if id != "":
			return _give(id, {"kind": job.how, "id": job.id}, {"why": "gift"}, true)
	return false


## The other phone has it, or never will.
func _answered(n: int, ok: bool) -> void:
	if not together._giving.has(n):
		return
	var given: Dictionary = together._giving[n]
	var is_too_new := together._too_new.erase(given.to)
	together._giving.erase(n)
	if not given.mine:
		if not ok and not is_too_new and together.party and not together.party.is_over():
			_owe(given.to, given.gift, given.why)
		return
	Friends.settle(game.sim, given.sent, ok)
	if ok:
		game.save()
	var thing := Friends.thing_name(game.content, given.gift)
	if not ok and is_too_new:
		together.say("too_new", {"host": _name_now(given.to)}, 5.0)
		return
	if not ok and _is_out_of_reach(given.to):  # That they have gone is said this very moment, so this waits its turn.
		game.nipper.later(Friends.say("gift_back"))
		return
	match given.why:
		"parcel":
			if ok:
				together.say("left_gift", {"host": _name_now(given.to)})
			else:
				together.say("no_room", {"host": _name_now(given.to)}, 5.0)
		"gift":
			if ok:
				together.say("gave", {"name": _name_now(given.to), "thing": thing})
			else:
				together.say("no_room_there", {"host": _name_now(given.to)}, 5.0)
		"pot":
			if ok:
				game.hud.say("In goes the %s." % thing, 2.5)
			else:
				together.say("pot_full", {"host": _name_now(given.to), "thing": thing}, 5.0)


## Nobody said no: the visit is over, or they are gone from it.
func _is_out_of_reach(id: String) -> bool:
	return together.party == null or together.party.is_over() or not together.party.people.has(id)


## A copy, a cushion or a bowl waits for them here. Nobody cheers over a blanket any more by then, so the cushion is just given.
func _owe(to: String, gift: Dictionary, why: String) -> void:
	if not is_same(together._owed_at, game.sim.state):  # Another home was open here before.
		together._owed.clear()
		together._owed_at = game.sim.state
	together._owed.get_or_add(to, []).append([gift, {"why": "" if why == "sewn" else why}])


## They do have it, though we had given up on them. `home` is the one it was given from.
func _arrived_after_all(to: String, gift: Dictionary, with: Dictionary, home: Dictionary) -> void:
	if together._owed.has(to):
		together._owed[to] = together._owed[to].filter(func(owed: Array) -> bool: return not is_same(owed[0], gift))
	if with.get("why") not in ["parcel", "gift", "pot"] or not is_same(home, game.sim.state) or not Friends.let_go(game.sim, gift):
		return
	game.save()
	var text := together._start_name(Friends.say("gave", {"name": _name_now(to), "thing": Friends.thing_name(game.content, gift)}))
	if together._turning:
		together._waiting_text = (together._waiting_text + " " + text).strip_edges()
	elif together._waiting_text != "" and game.hud.toast_text() == together._waiting_text:
		game.hud.say(together._waiting_text + " " + text, 6.0)
	else:
		game.hud.say(text, 4.0)


func _name_now(id: String) -> String:
	return together.called(id) if together.party and together.party.people.has(id) else str(together._last_names.get(id, together._parting_names.get(id, "your friend")))


## Something somebody hands over. Returns whether there was somewhere to put it. Called once for each present.
func _take(from: String, gift: Dictionary, with: Dictionary) -> bool:
	var why := str(with.get("why", ""))
	if why == "bowl" and Friends._is(gift.get("kind"), "dish") and Friends.is_too_new(game.content, gift):
		gift = {"kind": "dish", "id": "pot_luck"}  # Nobody who put something in the pot goes without.
	if not Friends.can_be_given(game.content, gift):
		if Friends.is_too_new(game.content, gift):
			together.party.tell("too_new", {}, from)  # Said before the answer, so they know why.
		return false
	var thing := Friends.thing_name(game.content, gift)
	if not together.hosting():
		if from != together.party.host:
			return false
		var from_game := _is_from_the_game(gift)
		if why == "gift" or not from_game:
			if _wrap_up(from, gift):
				return true
			if not from_game:
				return false
		Friends.receive(game.sim, gift)
		game.hud.bump()
		match why:
			"copy": game.hud.say(Friends.say("build_copy"), 5.0)
			"sewn": pass  # The blanket says it.
			"bowl": together.say("pot_done", {"dish": Kitchen.about(gift.id).name}, 5.0)
			_: together.say("given", {"name": together.called(from), "thing": thing})
		return true
	if why == "pot":
		return together._into_pot(from, gift)
	var at := _outside(from)
	var parcel := Friends.leave_parcel(game.sim, gift, at, together._card(from).name, game.clock.now(), _in_use())
	if parcel.is_empty():
		return false
	together.guests.did(from, "parcel")
	if together.my_place() == 0:  # What a hand holds in a room has its places there.
		game.hands.look_again()
	game.home.refresh()
	game.home.pop(int(parcel.uid), 0.25)
	if game.shore == null and together.my_place() == 0:
		game.hands.thud(Friends.PARCEL, 0.8)
	together.say("parcel_from" if together.my_place() == 0 else "parcel_outside", {"name": together.called(from)}, 4.5)
	return true


## Where in the garden somebody is. From a room, that is the doorstep of its house. Parcels always stand in the garden.
func _outside(id: String) -> Vector2i:
	if not together.company.people.has(id):
		return Vector2i(4, 4)
	var place: int = together.place_of(id)
	if place == 0:
		var g: Company.Guest = together.company.people[id]
		return g.goal if g.down else together.company.tile_of(id)
	for house: Dictionary in game.sim.state.home.items:
		if int(house.get("room", 0)) == place:
			return game.stories.doorstep(house)
	return Vector2i(4, 4)


## Tiles in the garden where somebody stands or something is being built.
func _in_use() -> Dictionary:
	var out := {}
	for id: String in together.company.people:
		if together.place_of(id) == 0:
			out[_outside(id)] = id
	if together.my_place() == 0:
		out[together.company.tile_of("me")] = "me"
	for tile in together._site_cells() if not together.site.is_empty() else []:
		out[tile] = "site"
	return out


## The host opens one, today or any other day.
func open_parcel(item: Dictionary) -> void:
	game.walker.go([Sim.tile_of(item)] as Array[Vector2i], true, func() -> void: unwrap(item))


## What a host's game hands out by itself: a bowl from the pot, or a little one of what was built. Only that, and what can be
## picked, goes straight into the satchel. Anything else is a parcel, and there can't be many of those.
func _is_from_the_game(gift: Dictionary) -> bool:
	return gift.kind in ["gift", "dish"] or gift.kind == "stored" and (gift.id == Friends.CUSHION or Friends.builds().any(func(b: Dictionary) -> bool: return b.copy == gift.id))


## What a host gives stands in the player's own garden from the start, as a parcel. So it is safe whatever happens to the visit,
## and what isn't taken now is there later. Its page opens as soon as nothing else is. Without room there it goes into the satchel.
func _wrap_up(from: String, gift: Dictionary) -> bool:
	var parcel := Friends.leave_parcel(game.sim, gift, Vector2i(4, 4), together._card(from).name, game.clock.now())
	if parcel.is_empty():
		return false
	game.home.refresh()
	game.save()
	_unopened.append(parcel)
	return true


## Every frame of a visit, and after it.
func step() -> void:
	if _unopened.is_empty() or game.hud.is_open() or game.hud.cloth.open or game.hands.busy() or game.postcards.is_open() or together._turning:
		return
	var parcel: Dictionary = _unopened.pop_front()
	if together.away.on() and game.sim.state.home.items.has(parcel):
		page.open(parcel, true)


## A touch on a parcel shows what is in it, and the player takes what they like.
func unwrap(item: Dictionary) -> void:
	if not game.sim.state.home.items.has(item) or page.is_up():
		return
	if Friends.is_too_new(game.content, item.get("gift")):
		together.say("parcel_later")
		return
	page.open(item)


## Takes what was chosen, by its place among what is in the parcel. `elsewhere` when the parcel stands in the player's garden
## and they are at a friend's.
func take_out(item: Dictionary, wanted: Array, elsewhere := false) -> void:
	var name := Friends.name_of(str(item.get("from", "")))
	var here := "_home" if elsewhere else ""
	var node: Node3D = game.home.things.get(int(item.uid)) if not elsewhere else null
	var at: Vector3 = node.global_position + Vector3(0, 0.4, 0) if node else game.person.global_position + Vector3(0, 0.6, 0)
	var whole := wanted.size() == Presents.lines(item.get("gift")).size()
	if wanted.is_empty() and not whole:
		together.say("parcel_none" + here)
		return
	var taken := Presents.take_out(game.sim, item, wanted)
	game.home.refresh()
	game.save()
	if taken.is_empty():  # It couldn't be read.
		return
	if Fruits.from_afar(game.sim, taken) != "" and not game.sim.seen("fruit_from_afar"):
		game.sim.mark_seen("fruit_from_afar")
		game.nipper.later(game.words.fruits.afar)
	game.crabs.sparkle(at)
	game.crabs.tune([0, 4, 7, 12], 0.09, 0.4)
	game.sound.effect("gift", 1.0, 0.8)
	game.buzz(0.4)
	for i in mini(taken.size(), 4):
		var mesh := _mesh_of(taken[i])
		if mesh:
			var flying := Node3D.new()
			game.add_child(flying)
			game.look.put_mesh(mesh, flying)
			flying.global_position = at + Vector3(0.25 * (i % 2), 0.2 * i, 0)
			flying.scale = Vector3.ONE * (0.6 if taken[i].kind == "stored" else 1.0)
			game.into_satchel(flying, flying.queue_free)
	var says := Friends.say("parcel_all", {"name": name})
	if not whole:
		says = Friends.say("parcel_some" + here)
	elif taken.size() == 1 and Presents.many(taken[0]) == 1:
		says = Friends.say("parcel_open", {"thing": together._start_name(Friends.thing_name(game.content, taken[0])), "name": name})
	says = together._start_name(says)
	var back := _way_back(item, elsewhere) if not _offered.has(int(item.uid)) else Callable()  # Asked once for each parcel, even if it is emptied bit by bit.
	if back.is_valid():
		_offered[int(item.uid)] = true
		var giver := _who_gave(item, elsewhere)
		if giver != "":  # In company it waits beside the satchel and goes by itself, so that nothing is in the way.
			game.hud.say(says, 5.0)
			together.answers.offer(giver, Friends.say("give_back"), back)
			return
		game.hud.open_choice(says, [[Friends.say("give_back"), back], ["Close", game.hud.close]])
	else:
		game.hud.say(says, 5.0)


## Who in this visit a parcel came from, or "".
func _who_gave(item: Dictionary, elsewhere: bool) -> String:
	var from := str(item.get("from", ""))
	if elsewhere:
		return together.party.host if together.is_together() and together._card(together.party.host).name == from else ""
	var here := together.others().filter(func(id: String) -> bool: return together._card(id).name == from) if together.hosting() else []
	return here[0] if here.size() == 1 else ""


## How something could go back to whoever a parcel came from: opens the wrapping for them. Not valid when there is no way
## just now: they aren't known here, their last parcel hasn't been found yet, or the satchel holds nothing to give.
func _way_back(item: Dictionary, elsewhere: bool) -> Callable:
	if not Presents.in_satchel(game.sim).any(func(l: Dictionary) -> bool: return l.why == ""):
		return Callable()
	var from := str(item.get("from", ""))
	var here := _who_gave(item, elsewhere)
	if elsewhere:  # From the host, whose guest the player still is.
		return page._wrap_for.bind("") if here != "" else Callable()
	if here != "":
		return page._wrap_for.bind(here)
	if not Visits.on() or together.away.on():
		return Callable()
	var known := Visits.friends(game.sim).filter(func(p: Dictionary) -> bool: return int(p.uid) == int(item.pal) if item.has("pal") else p.name == from)
	if known.size() != 1 or not Visits.can_leave_gift(known[0]):
		return Callable()
	return together.neighbours._send_gift.bind(known[0])


func _mesh_of(gift: Dictionary) -> Mesh:
	if gift.get("look") is Dictionary and Arranging.is_holder(gift):
		return PotteryModels.made(gift.id, gift.look)
	match gift.kind:
		"gift": return PlantModels.gift(gift.id)
		"seed", "potted": return PlantModels.body(gift.id, 0)
		"dish": return FoodModels.bowl(gift.id)
		"stored": return ObjectModels.get_mesh(gift.id, FurnitureModels.SANDSTONE if FurnitureModels.dye_of(gift) == FurnitureModels.SANDSTONE else "")
	return null
