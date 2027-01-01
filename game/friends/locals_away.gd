class_name LocalsAway
extends Node
## Whoever lives at a friend's home, as a guest sees them: the animals that go about in the garden, wild ones that have come
## by, people sitting on the crab, and what all of them wear. While the friend is in, their phone says where everybody is
## (`scene`). In a kept copy they go about by themselves. A touch gets a few words (core/locals.gd) and changes nothing for
## anybody. The settled animals and the crablets are drawn by world/home.gd, from the same copy.

const OFTEN := 0.5
const REACH := 28.0  ## Points from the finger.
const SMALL := 24.0

var game: Node
var kin: Critters
var wild: Critters
var seated := {}  ## Who sits on the front edge: {who: PersonModel}.
var _caller: PersonModel
var _caller_who := ""
var _caller_at := Vector2i(-99, 0)
var _home: Home
var _told := {}  ## Where everybody is, as the host's phone last said. {} at a friend's who is out.
var _spoken := {}  ## How often each has been spoken to on this visit.
var _look_in := 0.0
var _wild_shown := 0


func _init(main: Node) -> void:
	game = main


# --- What the host says -------------------------------------------------------------------------------------------


## Where those who can't stay in one place are: kin [[uid, x, y, the nest it lies in]], tea [x, y] for whoever sits at the
## table, and wild [[id, colouring, where, on what]].
static func scene(main: Node) -> Dictionary:
	var out := {"kin": [], "tea": [], "wild": []}
	if is_instance_valid(main.kin.out):
		for one: Critters.One in main.kin.out.ones:
			if one.own.met:
				var to: Vector2i = one.flight.get("tile", one.path[-1] if not one.path.is_empty() else one.tile)
				out.kin.append([int(one.own.uid), to.x, to.y, int(one.seat.get("uid", 0)) if one.spot == "nest" else 0])
	var tea: Vector2i = main.islanders.tea_at()
	if tea.x > -99:
		out.tea = [tea.x, tea.y]
	if is_instance_valid(main.wildlife.at_home):
		for one: Critters.One in main.wildlife.at_home.ones:
			if not one.flight.has("away"):
				out.wild.append([one.id, one.kind, one.spot, one.on])
	return out


## Anything at all may come from another phone.
func hear(with: Dictionary) -> void:
	var out := {"kin": {}, "tea": Vector2i(-99, 0), "wild": []}
	for each: Variant in Friends._list(with.get("kin")).slice(0, Friends.MOST_KIN):
		if each is Array and each.size() == 4:
			out.kin[Friends.whole(each[0])] = [Friends.tile([each[1], each[2]]), Friends.whole(each[3])]
	if with.get("tea") is Array and with.tea.size() == 2:
		out.tea = Friends.tile(with.tea)
	for each: Variant in Friends._list(with.get("wild")).slice(0, AnimalPlay.MOST_AT_HOME * 2):
		if not each is Array or each.size() != 4 or not each[0] is String or not Wildlife.all().has(each[0]) or not each[2] is String or not each[3] is String:
			continue
		var about: Dictionary = Wildlife.all()[each[0]]
		if about.where.any(func(w: Dictionary) -> bool: return w.place == "home" and w.spot == each[2] and w.get("on", "") == each[3]):
			out.wild.append({"id": each[0], "kind": clampi(Friends.whole(each[1]), 0, about.kinds.size() - 1), "spot": each[2], "on": each[3], "count": 1})
	_told = out


# --- Coming and going ---------------------------------------------------------------------------------------------


func began(home: Home) -> void:
	ended()
	_home = home
	kin = _critters()
	wild = _critters()
	game.together.away.pals.clothes = _worn_by
	_look_in = 0.0


## The friend's home goes, and everybody in it.
func ended() -> void:
	_home = null
	kin = null
	wild = null
	_caller = null
	_caller_who = ""
	_caller_at = Vector2i(-99, 0)
	seated.clear()
	_told = {}
	_spoken.clear()
	_wild_shown = 0


## Whoever said where everybody is has come or gone.
func forget() -> void:
	_told = {}
	if kin:
		for one in kin.ones:
			one.given = false


func _critters() -> Critters:
	var c := Critters.new()
	_home.add_child(c)
	c.build(game.look, _home.tile_middle, game.open_at_home)
	c.home = _home
	c.called = game.wildlife._called
	return c


func _sim() -> Sim:
	return game.together.away.sim


## Whether the friend's phone says where everybody is.
func _is_told() -> bool:
	return game.together.away.pal.is_empty()


## Whether that phone moves the animals about. While the friend is in a house theirs rest, and here they go about by themselves.
func _is_led() -> bool:
	return _is_told() and game.together.party != null and game.together.place_of(game.together.party.host) == 0


## They are all in the garden, and the player is in a house.
func _is_out_of_sight() -> bool:
	return game.together.away.room_number() > 0


func is_sitting_at(tile: Vector2i) -> bool:
	return tile == _caller_at


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if _home == null or _is_out_of_sight():
		return
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = OFTEN
		_look_round()
	var up_here: bool = game.shore == null
	for c: Critters in [kin, wild]:
		c.visible = up_here
	if not up_here:
		return
	var led := _is_led()
	for one in kin.ones:
		KinPlay.grow(one)
		if led:
			_follow(one)
		else:
			one.given = false
	var now: Dictionary = game.wildlife._now(game.person.position)
	kin.step(dt, now)
	wild.step(dt, now)
	for who: String in seated:
		_live(seated[who], who, dt)
	if is_instance_valid(_caller):
		_live(_caller, _caller_who, dt)


func _live(p: PersonModel, who: String, dt: float) -> void:
	FolkHabits.live(p, who, game.time(), dt, game.person.global_position)
	p.step(dt, false)


func _look_round() -> void:
	_seat_people()
	_bring_kin()
	_bring_wild()
	_dress()


func _seat_people() -> void:
	var sim := _sim()
	var there: Array = Folk.seats(sim).map(func(seat: Dictionary) -> String: return seat.who)
	for who: String in seated.keys():
		if who not in there:
			seated[who].queue_free()
			seated.erase(who)
	var free := range(1 if is_instance_valid(_home.bartle) else 0, Islanders.SEATS.size())
	for who: String in there:  # In the order they came aboard, as on the host's phone.
		if free.is_empty():
			break
		if not seated.has(who):
			seated[who] = _put_up(who)
			seated[who].action = "sit"
		seated[who].position = Islanders.SEATS[free.pop_front()]
	var caller := Folk.caller(sim)
	var at := Vector2i(-99, 0)
	var was := _caller_at
	_caller_at = at  # So that they are not in their own way.
	if caller != "" and _is_told():
		var told: Vector2i = _told.get("tea", at)
		at = told if game.islanders.is_by_table(told) else at
	elif caller != "":
		at = was if game.islanders.is_by_table(was) else game.islanders.tea_tile()
	if at.x <= -99:
		caller = ""
	if caller != _caller_who and is_instance_valid(_caller):
		_caller.queue_free()
		_caller = null
	if caller != "" and not is_instance_valid(_caller):
		_caller = _put_up(caller)
	_caller_who = caller
	if caller != "" and (at != was or _caller.action == ""):
		game.islanders.sit_down(_caller, at, _home)
	_caller_at = at


func _put_up(who: String) -> PersonModel:
	var p := FolkModels.make(game.look, who)  # As anybody knows them. How they look today tells of a story.
	_home.add_child(p)
	return p


func _bring_kin() -> void:
	var here := {}
	for c: Dictionary in Kin.about(_sim()):
		here[int(c.uid)] = c
	for one in kin.ones.duplicate():
		if not here.has(int(one.own.uid)):
			kin.ones.erase(one)
			one.node.queue_free()
		else:
			one.own = here[int(one.own.uid)]
	kin.shut = _home.crablet_tiles()
	for uid: int in here:
		if (kin.ones + kin._coming).any(func(one: Critters.One) -> bool: return int(one.own.uid) == uid):
			continue
		var one := KinPlay.make(kin, here[uid])
		var told: Variant = _told.get("kin", {}).get(uid)
		one.tile = told[0] if told != null and game.open_at_home(told[0]) else game.free_tile_near(Vector2i(4, 4))
		one.range_ = {one.tile: true}
		kin._coming.append(one)
	if not _is_led():
		for one in kin.ones:
			if one.path.is_empty() and one.flight.is_empty():
				one.range_ = kin._reach(one, kin.shut)


## It goes where the friend's phone has it, and nowhere else.
func _follow(one: Critters.One) -> void:
	one.given = true
	one.wait = maxf(one.wait, 1.0)
	var told: Variant = _told.get("kin", {}).get(int(one.own.uid))
	if told == null or KinPlay._moves(one):
		return
	var nest: Dictionary = _sim().by_uid(told[1]) if told[1] > 0 else {}
	if nest.get("id") == Kin.HOUSE.nest and _home.things.has(told[1]):
		if one.spot != "nest":
			KinPlay.into_nest(kin, one, nest, _home)
		return
	if one.spot == "nest":
		one.spot = "ground"
		one.asleep = false
		one.seat = {}
		one.tile = Vector2i(-99, 0)
	if one.tile == told[0] or not game.open_at_home(told[0]):
		return
	one.range_ = kin._reach(one, kin.shut)
	if not kin._go(one, told[0]):
		KinPlay.hop(kin, one, _home.tile_middle(told[0]))
		one.flight.tile = told[0]
	one.range_ = {told[0]: true}


## The wild ones the friend sees. In a kept copy nobody can say who came by, so nobody does.
func _bring_wild() -> void:
	wild.seats = wild.seats.filter(func(s: Dictionary) -> bool: return Haunts.follow(s, _home))
	for one in wild.ones.duplicate():
		if one.flight.is_empty() and not Haunts.follow(one.seat, _home):
			wild.lose_seat(one)
	var list: Array = _told.get("wild", [])
	if list.hash() == _wild_shown:
		return
	_wild_shown = list.hash()
	var ground := Groundwork.patches(_sim())
	wild.seats = Haunts.home_seats(_home, _sim())
	wild.set_grounds(ground, _home.tile_middle(ground.water[0]).y + 0.02 if ground.has("water") else 0.0)
	wild.show_these(list, _wild_shown, _home.crablet_tiles().merged(_home.room_tiles()), game.free_tile_near(Vector2i(2, 5)), game.together.away.light(), func(_id: String) -> bool: return false)


# --- What they wear -----------------------------------------------------------------------------------------------


func _worn_by(c: Dictionary) -> Dictionary:
	return c.get("worn", {}) if c.has("by") else Wardrobe.on(_sim(), CrabPlay.key(c))


func _dress() -> void:
	var sim := _sim()
	for p in game.together.away.pals.pals:
		game.together.away.pals._dress(p)
	for one in kin.ones:
		game.dressing._show(one.node, Wardrobe.on(sim, Kin.key(one.own)))
	for id: String in _home.animals:
		var c := Kin.settled(sim, id)
		for a: Node in _home.animals[id].find_children("*", "Node3D", true, false):
			if not a is Animal:
				continue
			var who := Outfit.who(a)
			if not c.is_empty():
				a.nature = Kin.nature_of(c)
				game.dressing._show(a, Wardrobe.on(sim, Kin.key(c)))
			if Named.all().has(who) and not Wardrobe.items_on(sim, "named:" + who).is_empty():
				game.dressing._show(a, Wardrobe.on(sim, "named:" + who))
			elif c.is_empty():
				game.dressing._show(a, {})


# --- Touch --------------------------------------------------------------------------------------------------------


## Whether a touch was for one of them. `most` is how near it must be: nearer than to whatever stands beside them.
func tap(at: Vector2, most: float) -> bool:
	var answer := _whose(at, most)
	if not answer.is_valid():
		return false
	answer.call()
	return true


## Whether a touch here would be for one of them.
func has(at: Vector2, most := INF) -> bool:
	return _whose(at, most).is_valid()


## What comes of a touch here, or nothing if it is for nobody. Wild animals are small and everywhere, so they must be
## touched more squarely.
func _whose(at: Vector2, most: float) -> Callable:
	if _home == null or game.shore or _is_out_of_sight():
		return Callable()
	var best := Callable()
	var near := minf(REACH, most)
	for who: String in seated:
		var gap: float = game.screen_gap(seated[who].global_position + Vector3(0, Islanders.ALOFT, 0), at)
		if gap < near:
			near = gap
			best = talk.bind(who, seated[who])
	var others := {_caller_who: _caller, "bartle": _home.bartle}
	for who: String in others:
		if is_instance_valid(others[who]):
			var gap: float = game.screen_gap(others[who].global_position + Vector3(0, 0.6, 0), at)
			if gap < near:
				near = gap
				best = talk.bind(who, others[who])
	var line := _home.crablets()
	for who: String in Residents.LINE if line else []:
		var gap: float = game.screen_gap(line.one(who).global_transform * Vector3(0, 0.2, 0), at)
		if line.one(who).visible and gap < minf(near, SMALL):
			near = gap
			best = talk.bind(who, line.one(who))
	for id: String in Whereabouts.AT_HOME:
		if _home.animals.has(id) and _home.animals[id].visible and _sim().creature_step(id) == "settled":
			var gap: float = game.screen_gap(_home.animal_middle(id), at)
			if gap < near:
				near = gap
				best = talk.bind(Whereabouts.AT_HOME[id], _home.animals[id].get_child(0))
	for c: Critters in [kin, wild]:
		var one := c.nearest(game.screen_gap.bind(at), minf(near, most - 6.0) if c == wild else near)
		if one != null:
			near = game.screen_gap(one.middle(), at)
			best = _touch.bind(one)
	return best


func _touch(one: Critters.One) -> void:
	one.node.play("gentle", true)
	one.gentle_left = 3.0
	one.wait = 4.0
	game.sound.answer(one.id)
	if one.own.get("who", "") != "":
		talk(one.own.who, one.node)
		return
	var n := _count(one.id)
	if one.own.is_empty():
		var says: Array = Wildlife.words_for(one.id, game.together.away.light(), one.kind).lines
		game.hud.say(says[n % says.size()], 4.5)
	else:
		game.hud.say(Locals.about_animal(n, game.together.host_name()), 4.5)


## How often this one was spoken to before, on this visit.
func _count(who: String) -> int:
	_spoken[who] = int(_spoken.get(who, -1)) + 1
	return _spoken[who]


## A few words for a visitor. Nothing is told, given or asked, and only that they have met is kept.
func talk(who: String, node: Node3D) -> void:
	var lines := func() -> Array: return Locals.lines(game.sim, who, _count(who), game.together.host_name())
	var called: String = Kin.data.characters[who].name if who == "little_one" else Named.about(who).name if Named.all().has(who) else Folk.name_of(who, game.sim)
	var line := _home.crablets()
	game.sound.play("chirp")
	game.close.talk(node, called, lines.call(), Callable(), {"who": who, "view": false, "again": func() -> String:
		return lines.call()[0], "ended": func() -> void:
			if is_instance_valid(line):
				line.talking = ""})
	Locals.meet(game.sim, who)
	if line and who in Residents.LINE:
		line.talking = who
		line.faces = game.close.faces(line)
