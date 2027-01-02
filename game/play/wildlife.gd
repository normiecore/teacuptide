class_name AnimalPlay
extends Node
## Meeting animals: who is put out where, what is said when one is touched, and what comes of keeping still beside it.
## Who comes is decided in core/wildlife.gd, and what they do by themselves is in world/critters.gd.
## Nothing here ever asks for anything. An animal that isn't noticed is simply there, and nobody announces one: seen from
## close by it goes in the book without a word.

const PLACES := 60  ## Tiles are never further out to sea than this.

const BETWEEN := 22.0  ## Seconds of quiet after something was said about an animal. It is a calm island.
const ARRIVING := 30.0  ## Seconds.
var _crumbs := false  ## Somebody is to come for them.
const MOST_AT_HOME := 6
var game: Node
var page: AnimalBook
var naming: AnimalName
var ashore := {}  ## Shore to its Critters.
var at_home: Critters
var on_ice: Critters
var going_by: GoingBy
var _home: Home
var _shown := {}  ## Critters to what they were laid out for.
var _laid := 0  ## How the garden was laid out when it was last looked at.
var _patches := {}  ## Pieces of drawn ground there were when it was last looked at.
var _came := {}  ## Grounds that somebody has already come for on this visit.
var _look_in := 0.0  ## Seconds until it is looked at again.
var _landing := ""  ## Whose list it is that has yet to find places, before it counts who came.
var _ask_in := 0.0  ## Seconds until it is asked again where the animals with a name are, ashore.
var _drawn := {}  ## Who is about, by place, visit and light, so that looking twice gives the same.
var _still := 0.0  ## Seconds the player has not moved.
var _was_at := Vector3.ZERO
var _glances := {}  ## Seconds that each of the regulars not met yet has been in view.
var _landed := -99.0  ## When somebody last came ashore.
var _was_ashore := false
var _spoke := -99.0  ## When something was last said about an animal.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	going_by = GoingBy.new(game)
	naming = AnimalName.new(game)
	add_child(going_by)


## A new visit, or another home.
func begin() -> void:
	_drawn.clear()
	_came.clear()
	_shown.clear()
	for beach: Variant in ashore:
		if is_instance_valid(ashore[beach]):
			ashore[beach].queue_free()
	ashore.clear()
	if is_instance_valid(at_home):
		at_home.queue_free()
	at_home = null
	_spoke = game.time() - BETWEEN + 8.0  # Nipper has the first word.
	going_by.begin()


func weather() -> String:
	return game.weather.kind if "weather" in game and game.weather else "clear"


func step(dt: float) -> void:
	_look_who_stands_still(dt)
	if (game.shore != null) != _was_ashore:
		_was_ashore = not _was_ashore
		_landed = game.time()
	_look_after_home(dt)
	_look_after_shore(dt)
	if not game.rooms.on():
		going_by.step(dt)
		_look_round(dt)


## The part of it that goes on at a friend's: whoever is about on their beach.
func step_ashore(dt: float) -> void:
	_look_who_stands_still(dt)
	_look_after_shore(dt)


func _look_who_stands_still(dt: float) -> void:
	var person: Vector3 = game.person.global_position
	_still = _still + dt if person.distance_to(_was_at) < 0.004 and not game.walker.is_walking() else 0.0
	_was_at = person


## Those with a place of their own count as met too, once they have been seen from close by.
func _look_round(dt: float) -> void:
	var here := []
	if game.shore:
		for beach: Shore in game.shore.parts():
			for id: String in beach.animals:
				here.append([id, beach.animal_middle(id)])
	elif game.mode == game.Mode.HOME:
		for id: String in game.home.animals:
			if game.home.animals[id].visible:
				here.append([id, game.home.animal_middle(id)])
	for each: Array in here:
		if not Regulars.IDS.has(each[0]):
			continue
		var id: String = Regulars.IDS[each[0]]
		if Wildlife.has_met(game.sim, id):
			continue
		var near: bool = (each[1] as Vector3).distance_to(game.person.global_position) < Regulars.NEAR and game.view.is_position_in_frustum(each[1])
		if near and not game.shore:  # Whoever moved in at home was introduced by arriving.
			Wildlife.meet(game.sim, id, 0, game.clock.now())
			continue
		_glances[id] = maxf(0.0, float(_glances.get(id, 0.0)) + (dt if near else -dt))
		if _glances[id] > 1.4:
			saw(id, 0)


# --- Ashore -------------------------------------------------------------------------------------------------------


func _look_after_shore(dt: float) -> void:
	var out: Shore = game.shore if game.shore else (game.ashore.land() if game.mode == game.Mode.MOVING and not game.together.away.on() else null)
	if out == null:
		_leave_ice()
		if not ashore.is_empty():
			for beach: Variant in ashore:
				if is_instance_valid(ashore[beach]):
					ashore[beach].queue_free()
					_shown.erase(ashore[beach])
			ashore.clear()
		return
	for beach: Shore in ashore.keys():
		if beach not in out.parts():  # They went through a hill and came out behind another landing.
			ashore[beach].queue_free()
			_shown.erase(ashore[beach])
			ashore.erase(beach)
	if game.mode == game.Mode.MOVING and not game.ashore.is_dressed():  # The beach first, and then whoever is on it.
		return
	for beach: Shore in out.parts():
		if not ashore.has(beach):
			ashore[beach] = _settle_in(beach)
	_look_after_ice(out, dt)
	_ask_in -= dt
	if _ask_in <= 0.0:  # The animals with a name are put out after them now and then, and go about.
		_ask_in = 1.0
		for beach: Shore in ashore:
			ashore[beach].shut = game.whereabouts.tiles_at(beach.place)
	var busy := false  # One part of the beach after the other, so that no frame has to wait for both.
	for beach: Shore in ashore:
		var c: Critters = ashore[beach]
		if not busy:
			_lay_out(beach, c)
		busy = busy or not c.all_here()
		c.visible = not game.shore or not game.ashore.is_hidden(beach)
		c.step(dt, _now(game.person.position if game.shore else Vector3(99, 0, 99)))


func _leave_ice() -> void:
	if is_instance_valid(on_ice):
		_shown.erase(on_ice)
		on_ice.queue_free()
	on_ice = null


## Penguins ride in on an iceberg.
func _look_after_ice(beach: Shore, dt: float) -> void:
	if beach.berg == null:
		_leave_ice()
		return
	if not is_instance_valid(on_ice) or on_ice.get_parent() != beach:
		on_ice = Critters.new()
		beach.add_child(on_ice)
		on_ice.apart = 2
		on_ice.build(game.look, Iceberg.at, Iceberg.can_walk)
		on_ice.noted = _noted
		on_ice.befriended = _befriended
		on_ice.called = _called
	var light: String = game.light_now()
	if not _shown.has(on_ice):
		_shown[on_ice] = "ice"
		on_ice.show_these(Wildlife.about(game.sim, "iceberg", light), hash(int(game.sim.state.visit.number)), Haunts.keep_off_ice(), Vector2i(-1, 13), light, func(id: String) -> bool: return Wildlife.is_friendly(game.sim, id))
	on_ice.step(dt, _now(game.person.position if game.shore else Vector3(99, 0, 99)))


func _settle_in(beach: Shore) -> Critters:
	var c := Critters.new()
	beach.add_child(c)
	var open := beach.can_walk
	var front: Node = beach
	while front.get_parent() is Shore:
		front = front.get_parent()
	if front != beach:  # Ground behind a beach knows nothing of what stands on the beach, which does.
		open = func(t: Vector2i) -> bool: return beach.can_walk(t) and (t.y < beach._origin.y + Shore.SIZE or (front as Shore).can_walk(t))
	c.build(game.look, beach.at, open)
	c.floor_at = beach.floor_at
	c.seats = Haunts.of(beach)
	var wet := Haunts.water(beach)
	c.set_water(wet[0], wet[1])
	c.noted = _noted
	c.befriended = _befriended
	c.called = _called
	return c


## The player has put something out ashore, or taken it in. Whoever sat on what is gone goes elsewhere.
func new_seats(beach: Shore) -> void:
	for on: Shore in ashore:
		if not is_instance_valid(on) or on != beach and on.aside != beach:
			continue
		var c: Critters = ashore[on]
		var had: Array = c.seats.filter(func(s: Dictionary) -> bool: return s.has("own"))
		c.seats = Haunts.of(on)
		c.unseat(had)
		for one: Critters.One in c.ones:
			if one.seat.has("own") and one.seat in had and one.seat not in c.seats and one.flight.is_empty():
				c.lose_seat(one)


func sits_on(beach: Shore, id: String) -> bool:
	return ashore.keys().any(func(on: Shore) -> bool: return is_instance_valid(on) and (on == beach or on.aside == beach) \
			and ashore[on].ones.any(func(one: Critters.One) -> bool: return one.seat.get("own", "") == id and not one.flight.has("away")))


## Puts out whoever is about, once for each visit and time of day. While somebody is there to see it, nobody comes or goes.
func _lay_out(beach: Shore, c: Critters) -> void:
	var light: String = game.light_now()
	var swampy: bool = beach.place == Swamp.PLACE and Swamp.is_up(game.sim)  # Then others live there.
	var key := "%s %d %s" % [beach.place + ("~swamp" if swampy else ""), int(game.sim.state.visit.number), light]
	if _shown.get(c, "") == key or _shown.has(c) and not (c.ones.is_empty() and c.all_here()) and game.shore and _in_sight(c):
		return
	var first := not _drawn.has(key)
	if first:
		_drawn[key] = Wildlife.about(game.sim, beach.place, light, weather(), c.seat_count(), -1, func(what: String) -> bool: return what == "swamp" and swampy)
		Wildlife.landed(game.sim, _drawn[key])
		var most := Wildlife.room(game.sim, beach.place)  # Nothing is said until there really are so many.
		if _drawn[key].size() >= most and Links.fuller(game.sim, beach.place, most) and not game.sim.seen("fuller"):
			game.sim.mark_seen("fuller")
			game.nipper.later_here(game.words.links.fuller)
	_shown[c] = key
	c.show_these(_drawn[key], hash(key), Haunts.keep_off(beach, game), beach.spot("entry"), light, func(id: String) -> bool: return Wildlife.is_friendly(game.sim, id))


func _in_sight(c: Critters) -> bool:
	return c.ones.any(func(one: Critters.One) -> bool: return game.view.is_position_in_frustum(one.node.global_position) and one.node.global_position.distance_to(game.view.global_position) < 24.0)


func _now(person: Vector3) -> Dictionary:
	return {"person": person, "tile": game.walker.tile, "ahead": game.walker.way_ahead() if game.walker.is_walking() else {}, "still_for": _still, "camera": game.view, "in_front": game.close.is_in_front if game.close.has_view() else Callable()}


## Who can be seen on this beach, or in the garden, for the giant crab to look at.
func in_sight() -> Array:
	var groups: Array = ashore.values() if game.shore else [at_home]
	var out := []
	for c: Variant in groups:
		if is_instance_valid(c) and c.is_visible_in_tree():
			out.append_array(c.ones.map(func(one: Critters.One) -> Node3D: return one.node))
	if game.shore == null:
		out.append_array(game.kin.seen())
	return out


## Animals nobody has met yet that are in sight, for the player's own person to notice first.
func strangers() -> Array:
	var c: Critters = ashore.get(game.ashore.part()) if game.shore else at_home
	if not is_instance_valid(c) or not c.is_visible_in_tree():
		return []
	return c.ones.filter(func(one: Critters.One) -> bool: return not Wildlife.has_met(game.sim, one.id)).map(func(one: Critters.One) -> Node3D: return one.node)


# --- At home ------------------------------------------------------------------------------------------------------


func _look_after_home(dt: float) -> void:
	if _home != game.home or not is_instance_valid(at_home):
		if is_instance_valid(at_home):
			at_home.queue_free()
		_home = game.home
		at_home = Critters.new()
		_home.add_child(at_home)
		at_home.build(game.look, _home.tile_middle, game.open_at_home)
		at_home.home = _home
		at_home.noted = _noted
		at_home.befriended = _befriended
		at_home.called = _called
	at_home.visible = game.shore == null and not game.rooms.on()
	if game.shore or game.rooms.on() or game.mode in [game.Mode.WAKING, game.Mode.NAMING, game.Mode.LOADING] or not game.sim.seen("water"):
		return
	var light: String = game.light_now()
	var key := "home %d %s" % [int(game.sim.state.visit.number), light]
	if _shown.get(at_home, "") != key:
		at_home.seats = Haunts.home_seats(_home, game.sim)
		_patches = _ground()
		at_home.set_grounds(_patches, _pond())
		if not _drawn.has(key) and game.sim.is_first_visit():
			_drawn[key] = []
		elif not _drawn.has(key):
			_drawn[key] = Wildlife.about(game.sim, "home", light, weather(), at_home.seat_count(), Wildlife.HOW_MANY.home + mini(_patches.size(), 2) + int(Workshop.OF.any(func(of: String) -> bool: return Workshop.is_fed(game.sim, of))) + int(at_home.seats.any(func(s: Dictionary) -> bool: return s.kind.ends_with("_door"))) + int(Kitchen.does(game.sim, "sweet", game.clock.now())), _grows)
			_crumbs = false  # They are among these.
			_landing = key
		_shown[at_home] = key
		_laid = 0
		var list: Array = _drawn[key]
		var entry: Vector2i = game.free_tile_near(Vector2i(2, 5))
		at_home.others = _others()
		at_home.elsewhere = at_home.roomier(entry, _garden())
		at_home.show_these(list, hash(key), _not_for_them().merged(at_home.others), entry, light, func(id: String) -> bool: return Wildlife.is_friendly(game.sim, id))
	if _landing != "" and at_home.has_placed():  # Only whoever found somewhere to be has come.
		Wildlife.landed(game.sim, _drawn.get(_landing, []).filter(func(a: Dictionary) -> bool: return at_home.has_placed(a.id)))
		_landing = ""
	_look_at_crumbs(light)
	_keep_up(dt)
	naming.step(dt)
	at_home.step(dt, _now(game.person.position))


## Every square of the garden on foot, but for rooms.
func _garden() -> Array:
	var out := []
	for level: String in game.sim.state.home.terraces:
		out.append_array(Content.tiles_in(level))
	out.append_array(Land.map(game.sim).keys())
	return out.filter(func(t: Vector2i) -> bool: return not _home.is_in_room(t))


## Where the small crabs, Nipper and the animals who live here are. Visitors make way for the first two. Those who live here
## make way for visitors (play/kin.gd), so there they only don't choose the same place.
func _others() -> Dictionary:
	var out := {}
	if is_instance_valid(game.kin.out):
		for one: Critters.One in game.kin.out.ones:
			out[one.tile] = false
			if not one.path.is_empty():
				out[one.path[-1]] = false
	return game.crabs.tiles().merged(game.nipper.tiles()).merged(out)


## The garden is moved about while they are in it. Whoever sits on something goes along with it, and whoever stands where
## something is put down makes room.
func _keep_up(dt: float) -> void:
	at_home.seats = at_home.seats.filter(func(s: Dictionary) -> bool: return Haunts.follow(s, _home))
	for one in at_home.ones:
		var on := int((one.flight.get("seat", one.seat) as Dictionary).get("uid", -1))
		one.node.visible = not _home.things.has(on) or _home.things[on].visible  # With the floor it stands on.
		if one.flight.has("seat"):
			if not Haunts.follow(one.flight.seat, _home):
				at_home.lose_seat(one)
		elif not one.flight.has("away") and not Haunts.follow(one.seat, _home):
			at_home.lose_seat(one)
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.4
	at_home.others = _others()
	var laid := hash([game.sim.state.home.items, game.sim.state.home.plants, _home.parade_tile])
	if laid == _laid:
		return
	_laid = laid
	at_home.shut = _not_for_them()
	_look_at_ground()
	for one in at_home.ones + at_home._coming:
		if one.spot in Critters.SWIMS:
			continue
		for t: Vector2i in one.range_:
			if not at_home.shut.has(t) and not game.open_at_home(t):
				at_home.shut[t] = true


## Height of the pond, in the garden's own space.
func _pond() -> float:
	return _home.tile_middle(_patches.water[0]).y + 0.02 if _patches.has("water") else 0.0


## The first time on a visit that a piece of ground is large enough, somebody who likes it comes at once.
func _look_at_ground() -> void:
	var had := _patches
	_patches = _ground()
	if _patches == had:
		return
	at_home.set_grounds(_patches, _pond())
	for ground: String in _patches:
		if had.has(ground) or _came.has(ground):
			continue
		_came[ground] = true
		var here: Array = (at_home.ones + at_home._coming + at_home._due).map(func(one: Critters.One) -> String: return one.id)
		var who := Wildlife.who_comes_for(game.sim, ground, game.light_now(), weather(), here, hash([ground, game.sim.state.save_id, int(game.sim.state.visit.number)]))
		if who.is_empty() or here.size() >= MOST_AT_HOME:
			continue
		at_home.add_one(who, _not_for_them(), Wildlife.is_friendly(game.sim, who.id), game.light_now())
		if Wildlife.has_met(game.sim, who.id) and not game.sim.seen("came_" + ground):  # Somebody new comes without a word.
			game.sim.mark_seen("came_" + ground)
			var words: Dictionary = Wildlife._data.words
			game.nipper.sometime((words.came as String).format({"name": Wildlife.everyday(who.id, who.kind), "ground": words.short[ground]}))


## Something sweet or baked has just been eaten, here or away. Whoever comes does so once the player is in the garden.
func crumbs() -> void:
	_crumbs = true


func _look_at_crumbs(light: String) -> void:
	if not _crumbs:
		return
	_crumbs = false
	if not Kitchen.does(game.sim, "sweet", game.clock.now()):
		return
	var here: Array = (at_home.ones + at_home._coming + at_home._due).map(func(one: Critters.One) -> String: return one.id)
	var who := Wildlife.who_comes_for_crumbs(game.sim, light, weather(), at_home.seat_count(), _grows, here, hash([game.sim.state.save_id, int(game.clock.now())]))
	if not who.is_empty() and here.size() <= MOST_AT_HOME:
		at_home.add_one(who, _not_for_them(), Wildlife.is_friendly(game.sim, who.id), light)


## Where the small ones line up, and inside rooms.
func _not_for_them() -> Dictionary:
	return _home.crablet_tiles().merged(_home.room_tiles())


## The pieces of drawn ground that wild animals come for, but for what of them is inside a room.
func _ground() -> Dictionary:
	var out := Groundwork.patches(game.sim)
	for ground: String in out.keys():
		out[ground] = out[ground].filter(func(t: Vector2i) -> bool: return not _home.is_in_room(t))
		if out[ground].is_empty():
			out.erase(ground)
	return out


## Somebody else is hoped for at home, so who is about there is settled once more.
func ask_again() -> void:
	for key: String in _drawn.keys():
		if key.begins_with("home "):
			_drawn.erase(key)
	_shown.erase(at_home)


## Whether something grows or stands in the garden: its name, or one of its tags.
func _grows(what: String) -> bool:
	if what.begins_with("on:"):
		return _patches.has(what.trim_prefix("on:"))
	if what.begins_with("feeder:"):
		return Workshop.is_fed(game.sim, what.trim_prefix("feeder:"))
	var state: Dictionary = game.sim.state.home
	return state.plants.any(func(p: Dictionary) -> bool: return int(p.stage) >= 2 and (p.id == what or what in game.content.plants.get(p.id, {}).get("tags", []))) \
			or state.items.any(func(i: Dictionary) -> bool: return i.id == what or what in game.content.objects.get(i.id, {}).get("tags", []))


# --- What comes of it ---------------------------------------------------------------------------------------------


## Whether there is room for a line of words just now.
func _quiet_enough() -> bool:
	return game.hud.toast_text() == "" and not game.hud.is_open() and not game.postcards.is_open() and game.time() - _spoke > BETWEEN \
			and not game.nipper.has_something_to_say() and game.nipper.leaves_room()


## The first moments on a beach belong to Nipper and to looking about. Only an animal that somebody walks up to speaks then.
func _arriving() -> bool:
	return game.shore != null and game.time() - _landed < ARRIVING


## It has been seen properly.
func _noted(one: Critters.One) -> bool:
	return saw(one.id, one.kind)


## It goes in the book, and that is all. What there is to say about it is said when it is touched.
func saw(id: String, kind: int) -> bool:
	Wildlife.meet(game.sim, id, kind, game.clock.now())
	return true


## It came close, or did its small thing for somebody it trusts.
func _befriended(one: Critters.One) -> void:
	_call(one.id, 0.8)
	if not Wildlife.is_friendly(game.sim, one.id) and _quiet_enough() and not _arriving():
		Wildlife.befriend(game.sim, one.id, game.clock.now())
		if not Wildlife.has_met(game.sim, one.id):
			Wildlife.meet(game.sim, one.id, one.kind, game.clock.now())
		game.hud.say(Wildlife.words_for(one.id, game.light_now(), one.kind).gentle, 5.5)
		game.sound.shimmer(2.0)
		game.hud.bump()
		_spoke = game.time()
		game.save()


func _called(one: Critters.One) -> void:
	if one.node.global_position.distance_to(game.person.global_position) < 14.0:
		_call(one.id, 0.6)


func _call(id: String, loud: float) -> void:
	if game.sound.has_method("creature"):
		game.sound.creature(id, loud)


## A call from some way off, fainter the further it is.
func call_from(id: String, at: Vector3, loud: float) -> void:
	_call(id, loud * clampf(1.3 - at.distance_to(game.view.global_position) / 70.0, 0.25, 1.0))


# --- Touches ------------------------------------------------------------------------------------------------------


## As at home, a touch gives its name and what can be done (play/animal_name.gd), and what it has to say is for a finger that is held.
## Whoever has a story or something to ask is not among these, and speaks at a touch.
func tap_ashore(at: Vector2) -> bool:
	var found := _under(at)
	if found.is_empty():
		return tap_passing(at)
	naming.touch(found[1], found[2])
	return true


## What a finger held on one of them brings, or an empty Callable if something else is nearer.
func held_ashore(at: Vector2) -> Callable:
	var found := _under(at)
	if found.is_empty():
		return Callable()
	for each: Array in game.ashore._under_finger(at, game.view.project_ray_origin(at), game.view.project_ray_normal(at)).slice(0, 1):
		if float(each[0]) < float(found[0]) - 0.5:
			return Callable()
	return func() -> void:
		game.sim.mark_seen("held_animal")
		if is_instance_valid(found[1].node):
			_touch(found[1], found[2])


## The same for those that only go by, far out or high up. Anything on the beach comes before them.
func tap_passing(at: Vector2) -> bool:
	return going_by.tap(at)


func gap_ashore(at: Vector2) -> float:
	var found := _under(at)
	return INF if found.is_empty() else found[0]


## The nearest to a touch on a beach: [how far, who, among whom], or nothing.
func _under(at: Vector2) -> Array:
	var best := []
	for where: Critters in ashore.values() + ([on_ice] if is_instance_valid(on_ice) else []):
		if not where.is_visible_in_tree():
			continue
		var one: Critters.One = where.nearest(game.screen_gap.bind(at), best[0] if best else game.REACH * 1.1)
		if one:
			best = [game.screen_gap(one.middle(), at), one, where]
	return best


## Somebody who only looks in at home never takes a touch away from what can be used under it. A touch on the animal itself
## gives its name (play/animal_name.gd); held, they have their words. `most` is how near the touch must be: nearer to the
## animal than to whatever stands beside it.
func tap_home(at: Vector2, most: float) -> bool:
	var one := visitor_at(at, most)
	if one:
		naming.touch(one, at_home)
		return true
	return at_home != null and at_home.visible and not naming.is_in_the_way() and going_by.tap(at)


## Whoever looks in at home and has a finger on them, or null. `most` as above.
func visitor_at(at: Vector2, most: float) -> Critters.One:
	if at_home == null or not at_home.visible or naming.is_in_the_way():
		return null
	var best: Critters.One = null
	for one in at_home.ones:
		var gap: float = game.screen_gap(one.middle(), at) if one.node.is_visible_in_tree() else INF
		if gap < most and naming.is_on(one.node, at) and not game.hands.hides(one.middle()):
			most = gap
			best = one
	return best


## What a finger held on somebody who looks in at home brings, or an empty Callable. Those who live here answer a touch.
func held_at(at: Vector2) -> Callable:
	if at_home == null or not at_home.is_visible_in_tree():
		return Callable()
	game.hands.thing_at(at)
	var one := at_home.nearest(game.screen_gap.bind(at), minf(game.REACH * 0.75, game.hands.gap_to_thing - 12.0))
	if one:
		return func() -> void:
			game.sim.mark_seen("held_animal")
			_touch(one, at_home)
	for id: String in _home.animals:
		if is_on(id, at) and (Kin.settled(game.sim, id).is_empty() or not game.whereabouts.is_somebody(id)):
			return _held_regular.bind(id)
	return game.kin.held_at(at)


func _held_regular(called: String) -> void:
	game.sim.mark_seen("held_animal")
	regular(_home.animals[called], called, Sayings.turn(game.sim, "touch " + called, game.words.creatures_home[called][game.sim.creature_step(called)]))
	game.kin.offer_settled(called)


## Whether a touch is on one of those with a place of its own, and not on what it sits on.
func is_on(id: String, at: Vector2) -> bool:
	return id != Residents.CRABLETS and _home.animals[id].visible and game.screen_gap(_home.animal_middle(id), at) < minf(game.REACH * 0.75, game.hands.gap_to_thing - 12.0) \
			and not game.hands.hides(_home.animal_middle(id))


## A line about it, for whoever touches one.
func tell(id: String, kind: int) -> void:
	Wildlife.meet(game.sim, id, kind, game.clock.now())
	var says := Wildlife.line(game.sim, id, game.light_now(), kind)
	var its := Wildlife.everyday(id, kind)
	game.hud.say(says if says.containsn(its) else "%s. %s" % [its, says], 5.5)
	game.sound.answer(id)
	_spoke = game.time()


## One of the regulars was touched. What is said about it is up to whoever noticed the touch.
func touched(called: String) -> void:
	if Regulars.IDS.has(called):
		Wildlife.meet(game.sim, Regulars.IDS[called], 0, game.clock.now())
		game.sound.answer(Regulars.IDS[called])


## One of those with a place of its own was touched, and this is what there is to say about it.
func regular(node: Node3D, called: String, line: String) -> void:
	touched(called)
	var its: String = Wildlife.everyday(Regulars.IDS[called], 0) if Regulars.IDS.has(called) else game.content.creatures[called].name if game.content.creatures.has(called) else ""
	game.close.talk(node, its, [Sayings.TOLD + line], Callable(), {"who": called, "view": false})


## In a bubble over its head. The view stays as it is: it only comes in to those who speak. Whoever is on the wing gets a line at the foot of the screen.
func _meet_up_close(one: Critters.One, where: Critters, its := "") -> bool:
	if one.spot in ["air", "flit"] or not one.flight.is_empty() or one.node.global_position.distance_to(game.person.global_position) > CloseUp.FAR:
		return false
	var id := one.id
	var kind := one.kind
	Wildlife.meet(game.sim, id, kind, game.clock.now())
	var next := func() -> String:
		_call(id, 0.7)
		var more := Wildlife.talk(game.sim, id, game.light_now(), kind)
		return more[-1]
	game.close.talk(one.node, its if its != "" else Wildlife.everyday(id, kind), Wildlife.talk(game.sim, id, game.light_now(), kind), Callable(),
			{"again": next, "who": id, "view": false, "ended": func() -> void: one.held = false})
	where.hold(one, game.close.faces(where))
	game.sound.answer(id)
	_spoke = game.time()
	return true


## Says something about it, and strolls over if it is a way off. Never right up to it: that is for the animal to decide.
func _touch(one: Critters.One, where: Critters) -> void:
	one.noted = true
	if not _meet_up_close(one, where):
		tell(one.id, one.kind)
	_walk_up(one, where)


func _walk_up(one: Critters.One, where: Critters) -> void:
	var person: Vector3 = game.person.position
	var there := one.node.position
	var gap := Vector2(there.x - person.x, there.z - person.z).length()
	if gap < 3.2 or one.spot == "air":
		return
	var best := Vector2i(-99, 0)
	var least := INF
	var middle: Vector2i = Shore.tile_under(there.x, there.z) if game.shore else game.walker.tile
	for x in range(-4, 5):
		for y in range(-4, 5):
			var t: Vector2i = middle + Vector2i(x, y)
			var p: Vector3 = (game.shore as Shore).at(t) if game.shore else _home.tile_middle(t)
			var off := Vector2(p.x - there.x, p.z - there.z).length()
			if off < 1.8 or off > 3.4 or not (game.shore.can_walk(t) if game.shore else game.open_at_home(t)):
				continue
			var cost: float = off + 0.5 * Vector2(p.x - person.x, p.z - person.z).length() + 6.0 * game.close.blocks(where.to_global(p))
			if cost < least:
				least = cost
				best = t
	if best.x > -90:
		game.walker.go([best] as Array[Vector2i], false, func() -> void:
			if is_instance_valid(one.node):
				var to: Vector3 = one.node.position - game.person.position
				game.person.rotation.y = atan2(to.x, to.z))


# --- The book -----------------------------------------------------------------------------------------------------


## The page about one kind, with the whole book behind it.
func open_page_of(id: String, kind: int) -> void:
	AnimalBook.tab = Wildlife.all()[id].tab
	open_page()
	page.show_kind(id, kind)


func open_page() -> void:
	game.hud.close()
	game.postcards.spotting.look_back()
	game.sound.effect("page", 1.0, 0.8)
	page = KinBook.new(game.crabs, game.hud._safe)
	game.crabs.book = page
	game.hud.show_page(page)
	page.stand_among(game.satchel.shelf(), "animals")


## Something of the sea or sky goes by. See GoingBy.
func passing(kind := "") -> bool:
	return going_by.pass_by(kind)
