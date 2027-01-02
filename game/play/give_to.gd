class_name GiveTo
extends RefCounted
## Give, for something picked: who it is for. The giant crab, the small crabs and whichever animals here eat that are laid out on
## the tray, and whoever is chosen is walked up to and given it. With nobody else about the giant crab gets it at once. Pulling
## it out of the satchel onto somebody still works (play/hands.gd). Nothing here says what anybody loves best: that is found out
## by trying. The words are in data/words.json, under "giving".

const MODE := "who"
const FOOD := "food"  ## The other way round: somebody was touched, and this is what there is for them.
const CRAB := "crab"

var game: Node
var plant := ""  ## What is being given.
var _painting := {}
var whom := ""  ## Or who it is for.
var line := {}  ## What is being given, if it was held in the satchel (play/hold_menu.gd): {kind, id, key}. Then friends and neighbours who want it are here too.


func _init(main: Node) -> void:
	game = main


## Everybody here who could be given this, whoever has asked for something to eat first: [{who, name, no}]. `no` is for somebody
## who has asked for food and doesn't eat this.
func everybody(id: String) -> Array:
	var hungry := []
	var out := []
	if not game.rooms.on():
		out.append({"who": CRAB, "name": game.crab_name()})
	for pal: SmallCrabs.Pal in _crabs():
		out.append({"who": CrabPlay.key(pal.c), "name": Sayings.capital(game.crabs.rules.name_of(pal.c))})
	for c: Dictionary in _animals():
		var asks := Kin.wish(game.sim, c) == "food"
		if id in Kin.likes(c):
			(hungry if asks else out).append({"who": "kin:%d" % int(c.uid), "name": Sayings.capital(Kin.called(c))})
		elif asks:
			out.append({"who": "kin:%d" % int(c.uid), "name": Sayings.capital(Kin.called(c)), "no": true})
	return hungry + out


## Whether to ask at all: not for the first present, which Nipper has just asked for, nor from the seat by the crab's eyes.
func asks(id: String) -> bool:
	if game.travel.seated or game.mode != game.Mode.HOME or game.nipper.idea.get("id", "") == "give" and game.ideas_on:
		return false
	return everybody(id).any(func(e: Dictionary) -> bool: return e.who != CRAB)


## What the button says. "" where there is nobody to give it to.
func says(id: String) -> String:
	if asks(id):
		return game.words.giving.give
	return "" if game.rooms.on() else game.words.satchel.give % game.crab_name()


func open(id: String) -> void:
	plant = id
	line = {}
	game.satchel.open(MODE)
	game.hud.say((game.words.giving.who as String).format({"gift": _gift()}), 5.0)


## Whether anybody who is here could have this, for the button over a thing that is held.
func can_give(t: Dictionary) -> bool:
	return _all_for(t).any(func(e: Dictionary) -> bool: return not e.get("no", false) and not e.has("place"))


func open_thing(t: Dictionary) -> void:
	line = {"kind": t.kind, "id": t.id}.merged({"key": t.key} if t.has("key") else {})
	plant = t.id
	game.satchel.open(MODE)
	game.hud.say((game.words.throw.who as String).format({"what": str(t.name).to_lower()}), 5.0)


## Everybody who could have it: whoever eats it, a friend who is visiting, and the neighbours who have asked for it. Those who
## are somewhere else come last, with the `place`.
func _all_for(t: Dictionary) -> Array:
	var out := everybody(t.id) if t.kind == "gift" and game.mode == game.Mode.HOME and not game.travel.seated else []
	if game.together.hosting() and game.mode == game.Mode.HOME and LettingGo.refuses(game.sim, t) == "" and Friends.can_be_given(game.content, {"kind": t.kind, "id": t.id}):
		for id: String in game.together.others():
			out.append({"who": "friend:" + id, "name": game.together.called(id)})
	var away := []
	for who: String in _asked(t):
		if who == "little_one" or not out.any(func(e: Dictionary) -> bool: return e.who == "folk:" + who):
			var here: bool = is_instance_valid(game.story_play.node_of(who))
			var one: Dictionary = game.known.seek.one_of(who)
			if here and (who == "little_one" or not one.is_empty()):
				out.append({"who": "folk:" + who, "name": one.get("name", "The little one")})
			elif not one.is_empty() and game.content.places.has(one.place):
				away.append({"who": "folk:" + who, "name": one.name, "place": game.content.place_in(one.place)})
	return out + away


## The neighbours who have asked for this very thing (core/story_jobs.gd).
func _asked(t: Dictionary) -> Array:
	var kinds := {"stored": ["thing:" + t.id], "gift": ["gift:" + t.id, "fruit"], "dish": ["dish:" + t.id, "dish"], "material": [t.id]}
	var wants: Array = kinds.get(t.kind, [])
	if t.kind == "gift" and not Kitchen.is_fruit(game.content, t.id):
		wants.erase("fruit")
	var out := []
	for job: Dictionary in StoryJobs.open(game.sim):
		if job.get("who") is String and StoryJobs.of(game.sim, job.id).get("asked", false) and (job.get("takes", {}).keys() + job.get("or", {}).keys() if job.get("or") is Dictionary else job.get("takes", {}).keys()).any(func(what: String) -> bool: return what in wants) and job.who not in out:
			out.append(job.who)
	return out


func fill(cloth: Cloth) -> void:
	for each: Dictionary in _all_for(line.merged({"name": ""})) if not line.is_empty() else everybody(plant):
		var thing := {"kind": "who", "id": each.who, "picture": _picture(each.who), "name": each.name, "under": ""}
		if each.get("no", false):
			thing.short = game.words.giving.no
			thing.under = thing.short
		if each.has("place"):
			thing.short = "at " + each.place
			thing.under = thing.short
			thing.place = each.place
		cloth.things.append(thing)


# --- Somebody first, and then what ------------------------------------------------------------------------------------


## Whether food can be held out to them at all: to small crabs of the player's own, and to animals that have been met.
func could_feed(who: String) -> bool:
	return _crab(who) != null or not _eats(who).is_empty()


func _eats(who: String) -> Array:
	var c := _animal(who)
	return Kin.likes(c) if not c.is_empty() else []


## What there is in the satchel that they eat. It says nothing of what anybody loves best.
func _food_for(who: String) -> Array:
	var gifts: Dictionary = game.sim.state.bag.gifts
	var eats: Variant = null if _crab(who) != null else _eats(who)
	return gifts.keys().filter(func(id: String) -> bool: return int(gifts[id]) > 0 and (eats == null or id in eats))


func has_for(who: String) -> bool:
	return not _food_for(who).is_empty()


func _name_of(who: String) -> String:
	var pal := _crab(who)
	return Sayings.capital(game.crabs.rules.name_of(pal.c) if pal != null else Kin.called(_animal(who)))


## In the middle of a sentence: "the biscuit crab" until it has a name.
func _called(who: String) -> String:
	var pal := _crab(who)
	if pal == null:
		return Kin.called(_animal(who))
	return pal.c.name if pal.c.name != "" else "the " + (game.crabs.rules.name_of(pal.c) as String).to_lower()


func open_for(who: String) -> void:
	if not could_feed(who):
		_gone(who)
		return
	if not has_for(who):
		game.hud.say((game.words.giving.none as String).format({"name": _called(who)}), 5.0)
		return
	whom = who
	game.satchel.open(FOOD)
	game.hud.say((game.words.giving.what as String).format({"name": _called(who)}), 5.0)
	game.holding.keep_in_sight(func() -> Vector3: return _middle_of(who) if game.satchel.mode == FOOD else Vector3.INF)


func fill_food(cloth: Cloth) -> void:
	cloth.piles = []  # It takes no wood.
	for id: String in _food_for(whom):
		game.satchel.add_gift(id)


func act_food(thing: Dictionary) -> void:
	plant = thing.id
	act({"id": whom})


func _middle_of(who: String) -> Vector3:
	var pal := _crab(who)
	if pal != null:
		return pal.middle()
	var c := _animal(who)
	if c.is_empty():
		return Vector3.INF
	var one := _kin()._one_of(int(c.uid))
	return one.middle() if one != null else game.home.to_global(game.home.animal_middle(c.creature))


## Somebody was chosen.
func act(thing: Dictionary) -> void:
	game.hud.cloth.open = false
	game.hud.hush()
	if thing.id.begins_with("friend:"):
		if game.together.giving.give_to(thing.id.trim_prefix("friend:"), line.duplicate()):
			game.save()
		return
	if thing.id.begins_with("folk:"):
		_go_to_neighbour(thing.id.trim_prefix("folk:"))
		return
	if int(game.sim.state.bag.gifts.get(plant, 0)) < 1:
		return
	if thing.id == CRAB:
		game.hands.hold_out(plant)
		return
	var where: Variant = _tile_of(thing.id)
	if where == null:
		_gone(thing.id)
		return
	game.sound.effect("step", 1.0, 0.6)
	game.walker.go([where] as Array[Vector2i], true, _hand_over.bind(thing.id, plant))


## `short` was touched: they don't eat that, which they would show by handing it back.
func refuse(thing: Dictionary) -> void:
	if thing.has("place"):
		game.hud.say((game.words.throw.away as String).format({"name": thing.name, "place": thing.place}), 5.0)
		return
	game.hud.say((game.words.giving.not_that as String).format({"name": thing.name}), 5.0)


## Painted the first time it is wanted (ui/faces.gd), and the tray is laid out again with it.
func _face(who: String) -> Texture2D:
	var has := Faces.picture(game.hud.thumbs, who)
	if has == null and not _painting.has(who):
		_painting[who] = true
		_paint_face(who)
	return has


func _paint_face(who: String) -> void:
	await Faces.paint(game, who, game.hud.cloth)
	_painting.erase(who)
	if Faces.picture(game.hud.thumbs, who) != null and game.hud.cloth.open and game.satchel.mode == MODE:
		game.satchel.fill()


## They take it themselves once they are spoken to, and say what they have to say.
func _go_to_neighbour(who: String) -> void:
	var node: Node3D = game.story_play.node_of(who)
	if not is_instance_valid(node):
		game.hud.say((game.words.giving.gone as String).format({"name": game.words.giving.somebody}), 4.0)
	elif who == "little_one":
		game.known.seek.up_to(node, game.story_play.talk.bind(who, node))
	else:
		game.known.seek.go_to(game.known.seek.one_of(who))


func _hand_over(who: String, id: String) -> void:
	if game.mode != game.Mode.HOME or int(game.sim.state.bag.gifts.get(id, 0)) < 1:
		return
	var pal := _crab(who)
	var c := _animal(who)
	if pal == null and c.is_empty():
		_gone(who)
		return
	_reach_out()
	if pal != null:
		game.crabs.feed(_group(), pal, id)
		game.save()
	else:
		_kin()._eat(c, id, _kin()._one_of(int(c.uid)))


## The arm goes out to whoever it is.
func _reach_out() -> void:
	var person: PersonModel = game.person
	if person.action != "":
		return
	person.action = "pat"
	person.strike = 1.0
	var errand: int = game.walker.errand
	person.get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if is_instance_valid(person) and person.action == "pat" and errand == game.walker.errand:
			person.action = "")


func _gone(who: String) -> void:
	var c := Kin.by_uid(game.sim, int(who.get_slice(":", 1))) if who.begins_with("kin:") else {}
	game.hud.say((game.words.giving.gone as String).format({"name": Sayings.capital(Kin.called(c)) if not c.is_empty() else game.words.giving.somebody}), 4.0)


func _gift() -> String:
	return game.content.plants.get(plant, {}).get("gift", "flower")


# --- Who is here ----------------------------------------------------------------------------------------------------


func _kin() -> KinPlay:
	return game.housemates if game.rooms.on() else game.kin


func _group() -> SmallCrabs:
	return game.housemates.crabs if game.rooms.on() else game.crabs.at_home


## The small crabs that are out here, but not a friend's.
func _crabs() -> Array:
	var group := _group()
	if group == null or not is_instance_valid(group):
		return []
	return group.pals.filter(func(p: SmallCrabs.Pal) -> bool: return not p.held and not p.c.has("by"))


func _crab(who: String) -> SmallCrabs.Pal:
	for p: SmallCrabs.Pal in _crabs():
		if CrabPlay.key(p.c) == who:
			return p
	return null


## The animals that can be seen here and have been met.
func _animals() -> Array:
	var from := _kin()
	if not is_instance_valid(from.out):
		return []
	var out := from.out.ones.filter(func(one: Critters.One) -> bool: return one.own.met).map(func(one: Critters.One) -> Dictionary: return one.own)
	if not game.rooms.on():
		for id: String in game.home.animals:
			var c := Kin.settled(game.sim, id)
			if not c.is_empty() and game.home.animals[id].visible and c not in out:
				out.append(c)
	return out


func _animal(who: String) -> Dictionary:
	for c: Dictionary in _animals():
		if "kin:%d" % int(c.uid) == who:
			return c
	return {}


## Where to walk to, or null if they have gone.
func _tile_of(who: String) -> Variant:
	var pal := _crab(who)
	if pal != null:
		return pal.tile
	var c := _animal(who)
	if c.is_empty():
		return null
	var one := _kin()._one_of(int(c.uid))
	return one.tile if one != null else game.home.tile_at(game.home.animal_middle(c.creature))


func _picture(who: String) -> Texture2D:
	if who == CRAB:
		var key := "face:giant"
		if not game.hud.thumbs.has(key) and DisplayServer.get_name() != "headless":
			_paint_crab(key)
		return game.hud.thumbs.get(key)
	if who.begins_with("kin:"):
		var c := Kin.by_uid(game.sim, int(who.get_slice(":", 1)))
		return game.dressing.face_of({"who": who, "kind": c.id})
	if who.begins_with("folk:") or who.begins_with("friend:"):
		return _face(who)
	return game.dressing.face_of({"who": who, "kind": ""})


func _paint_crab(key: String) -> void:
	var mesh := Sculpt.mesh("crab_shell")
	if mesh == null:
		return
	await Thumbs.add(game.hud.thumbs, game.look, game.dressing, key, [[mesh], mesh.get_aabb().size.length() * 0.8, mesh.get_aabb().get_center()], null)
	if game.hud.cloth.open and game.satchel.mode == MODE:
		game.satchel.fill()
