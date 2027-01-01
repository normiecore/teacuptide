class_name Islanders
extends Node
## Talking to the people of the island, what they hand over, and whoever is sitting on the crab for a while. What is said
## next is in core/folk.gd. Where people stand on a beach is in world/passers.gd.

## On the front edge of the shell with their legs hanging, or on the ground beside the player.
const SEATS := [Vector3(-2.2, 9.35, Home.FRONT + 0.3), Vector3(-0.75, 9.35, Home.FRONT + 0.3), Vector3(0.7, 9.35, Home.FRONT + 0.3)]  ## Bartle takes the first when he visits.
const NEAR_LADDER := Vector2i(5, 5)
const CLAW := [Vector3(0.62, 0, -0.35), Vector3(-0.62, 0, -0.4)]  ## Beside the player on the claw.
const NEWS := ["first", "parcel", "thanks", "off", "moment", "choice", "ride", "ask", "lenses"]  ## What Folk.next gives that hasn't been heard yet and matters. The rest is company.
const ONE_STEP := 3.0  ## Metres from the claw within which somebody gets on with one step.
const ALOFT := 0.7  ## Middle of somebody sitting, above their seat.

var game: Node
var seated := {}  ## Who is sitting up here, or on their way up to it: {who: PersonModel}.
var _seat_of := {}  ## Which of SEATS each has.
var _new := {}  ## Whoever got on down on the beach, and is still to be seen coming up: {who: true}.
var _lifted := {}  ## Whoever stands on the claw beside the player: {who: [PersonModel, from, t]}.
var _home: Home
var _off := {}  ## Whoever is on their way down: {who: Walker}.
var _leaving := {}  ## The same, until they are out of sight: {who: PersonModel}.
var _going := {}  ## Whoever got off by themselves and is about to get up and go, while the player can see it: {who: seconds}.
var _climbs := {}  ## Whoever is on the ladder: {who: [Climbing, what follows]}.
var _sits := {}  ## Whoever has just come up and is sitting down: {who: Walker}.
var _along: Walker  ## Whoever is walking over to the crab, on a beach.
var _said_here := {}  ## Rides whose stop has been pointed out this visit.
var _look_in := 0.0
var _caller: PersonModel  ## Whoever has dropped in for tea.
var _caller_who := ""
var _caller_at := Vector2i(-99, 0)


func _init(main: Node) -> void:
	game = main


func begin() -> void:
	_said_here.clear()
	_new.clear()
	_along = null
	for line: String in Folk.take_news(game.sim):
		game.nipper.later(fill(line))
	var today: Dictionary = Folk.of(game.sim).today
	_going.clear()
	for id: String in today.keys():
		if id.begins_with("off "):
			today.erase(id)
			if not game.sim.is_walking():
				_going[id.trim_prefix("off ")] = 3.0 + 9.0 * _going.size()  # One after another.
	refresh()
	if Folk.caller(game.sim) != "" and _caller != null and not today.has("caller"):  # Once a visit, however often the game is put down.
		today.caller = 1
		game.nipper.sometime(Sayings.turn(game.sim, "caller").format({"who": Folk.name_of(Folk.caller(game.sim), game.sim).get_slice(",", 0).get_slice(" the ", 0)}))


func step(dt: float) -> void:
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 0.5
		refresh()
		_point_out()
	var near: Variant = game.person.global_position if game.shore == null and game.person.is_visible_in_tree() else null
	for who: String in seated:
		if _climbs.has(who) or _off.has(who):
			continue
		if _sits.has(who):
			_sits[who].step(dt)
			if not _sits[who]._hop.is_empty():
				continue
			_sits.erase(who)
		FolkHabits.live(seated[who], who, game.time(), dt, near)
		seated[who].step(dt, false)
	for who: String in _climbs.keys():
		var climb: Array = _climbs[who]
		if (climb[0] as Climbing).step(dt):
			_climbs.erase(who)
			if is_instance_valid(climb[0].person):
				climb[1].call()
	_lift(dt)
	for who: String in _going.keys():
		if game.shore != null or game.sim.is_walking() or not seated.has(who):
			_going.erase(who)
		elif game.mode == game.Mode.HOME:
			_going[who] -= dt
			if _going[who] <= 0.0:
				_going.erase(who)
				_see_off(who)
	if is_instance_valid(_caller):
		FolkHabits.live(_caller, _caller_who, game.time(), dt, near)
		_caller.step(dt, false)
	for who: String in _off.keys():
		_off[who].step(dt)
	for who: String in _going:
		if game.ashore.land().people.has(who):
			game.ashore.land().people[who].visible = false
	for who: String in _leaving.keys():  # Nobody is met on the beach before they are down.
		var gone: bool = not is_instance_valid(_leaving[who])
		if game.ashore.land().people.has(who):
			game.ashore.land().people[who].visible = gone
		if gone:
			_leaving.erase(who)
	if _along:
		if is_instance_valid(_along.person):
			_along.step(dt)
		else:
			_along = null


# --- On the crab --------------------------------------------------------------------------------------------------------


## Everyone who should be sitting up here is, and nobody else. Whoever has just been given a seat comes up with the player.
func refresh() -> void:
	if game.home == null or game.together.away.on() or game.rooms.on():
		return
	if game.home != _home:
		_home = game.home
		_caller = null
		seated.clear()
		_seat_of.clear()
		_climbs.clear()
		_sits.clear()
		_off.clear()
		_leaving.clear()
	_seat_caller()
	for who: String in seated:  # Bartle has come for the day, and that is his place.
		if is_instance_valid(_home.bartle) and _seat_of[who] == 0 and seated[who].action == "sit":
			_seat_of[who] = _free_seats()[0]
			seated[who].position = SEATS[_seat_of[who]]
	var there: Array = Folk.seats(game.sim).map(func(seat: Dictionary) -> String: return seat.who) + _going.keys()
	for who: String in seated.keys():
		if who not in there:
			if is_instance_valid(seated[who]) and not _leaving.has(who):
				seated[who].queue_free()
				_off.erase(who)
				_climbs.erase(who)
			_sits.erase(who)
			seated.erase(who)
			_seat_of.erase(who)
	for who: String in there:
		if seated.has(who) or _leaving.has(who) or game.shore != null or _lifted.has(who) or _new.has(who) and game.mode == game.Mode.MOVING:
			continue
		var free := _free_seats()
		if free.is_empty():
			continue
		var p := FolkModels.today(FolkModels.make(game.look, who), who, game.sim)
		_home.add_child(p)
		p.position = SEATS[free[0]]
		seated[who] = p
		_seat_of[who] = free[0]
		if _new.has(who) and game.mode == game.Mode.HOME:
			_come_up(who, SEATS[free[0]])
		else:
			p.action = "sit"
		_new.erase(who)
		for beach: Shore in game.ashore.shores.values() if not _going.has(who) else []:  # Nobody is up here and still down there, or on a beach they left by a door.
			if beach.people.has(who):
				beach.people[who].queue_free()
				beach.people.erase(who)
				beach.stands.erase(who)


func _free_seats() -> Array:
	return range(SEATS.size()).filter(func(i: int) -> bool:
		return not (i == 0 and is_instance_valid(_home.bartle)) and i not in _seat_of.values())


## On the ground beside a table, facing it. If something is put down where they sit, they move along.
func _seat_caller() -> void:
	var who := Folk.caller(game.sim)
	if game.tea_guests.has(who):  # They have been asked to the table.
		who = ""
	var at := _caller_at
	_caller_at = Vector2i(-99, 0)  # So that they are not in their own way.
	if who != "" and who == _caller_who and is_instance_valid(_caller) and is_by_table(at):
		_caller_at = at
		return
	if is_instance_valid(_caller):
		_caller.queue_free()
	_caller = null
	_caller_who = ""
	if who == "":
		return
	_caller_at = tea_tile()
	if _caller_at.x <= -99:
		return
	_caller_who = who
	_caller = FolkModels.today(FolkModels.make(game.look, who), who, game.sim)
	_home.add_child(_caller)
	sit_down(_caller, _caller_at, _home)


## Where whoever has come for tea sits, or a tile far from everything.
func tea_at() -> Vector2i:
	return _caller_at


## The best place by a table, in the garden the player is in.
func tea_tile() -> Vector2i:
	var out := Vector2i(-99, 0)
	var best := INF
	for x in range(Content.GARDEN.position.x, Content.GARDEN.end.x):
		for y in range(Content.GARDEN.position.y, Content.GARDEN.end.y):
			var tile := Vector2i(x, y)
			if game.open_at_home(tile) and tile != game.walker.tile and tile not in game.walker._path and not _table_by(tile).is_empty():
				var far := Vector2(tile - Vector2i(3, 5)).length()  # Near the front, where the player comes up.
				if far < best:
					best = far
					out = tile
	return out


func is_by_table(tile: Vector2i) -> bool:
	return game.open_at_home(tile) and not _table_by(tile).is_empty()


## On the ground beside the table, facing it.
func sit_down(p: PersonModel, tile: Vector2i, home: Home) -> void:
	p.position = home.tile_middle(tile)
	var table := _table_by(tile)
	var cells: Array = game.here_sim().cells(table.id, Sim.tile_of(table), int(table.turn))
	var way := (Vector2(cells[0]) + Vector2(cells[-1])) * 0.5 - Vector2(tile)
	p.rotation.y = atan2(way.x, way.y)
	p.action = "floor"
	p.set("cup", true)


func _table_by(tile: Vector2i) -> Dictionary:
	for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var item: Dictionary = game.here_sim().item_at(tile + step)
		if not item.is_empty() and "table" in game.content.objects.get(item.id, {}).get("tags", []) and game.here_sim().terrace_of(tile + step) == game.here_sim().terrace_of(tile):
			return item
	return {}


## Whether somebody is sitting on this tile.
func is_sitting_at(tile: Vector2i) -> bool:
	return tile == _caller_at or game.tea_guests.is_sitting_at(tile)


## Nipper says when it is somebody's stop.
func _point_out() -> void:
	if game.mode != game.Mode.HOME or game.rooms.on() or game.crab_is_moving():
		return
	for seat: Dictionary in Folk.seats(game.sim):
		if Folk.has_landed(game.sim, seat) and seated.has(seat.who) and not _said_here.has(seat.id):
			_said_here[seat.id] = true
			game.nipper.later(fill(Folk.rides()[seat.id].here))


func tap_home(at: Vector2) -> bool:
	if game.rooms.on():
		return false
	if is_instance_valid(_caller) and game.screen_gap(_caller.global_position + Vector3(0, 0.6, 0), at) < game.REACH and not game.hands.hides(_caller.global_position + Vector3(0, 0.6, 0)):
		game.sound.play("tap")
		game.known.seek.up_to(_caller, talk.bind(_caller_who, "home"))
		return true
	for who: String in seated:
		if game.screen_gap(seated[who].global_position + Vector3(0, ALOFT, 0), at) < game.REACH:
			game.sound.play("tap")
			game.known.seek.up_to(seated[who], talk.bind(who, "aboard"))
			return true
	return false


## Up, along the edge and down the ladder.
func _see_off(who: String) -> void:
	var p: PersonModel = seated[who]
	seated.erase(who)
	_seat_of.erase(who)
	_sits.erase(who)
	p.action = ""
	var w := Walker.new(p)
	_off[who] = w
	_leaving[who] = p
	var seat := p.transform
	w.enter(_clear_tile_near(Vector2i(clampi(roundi(p.position.x + 2.8), 0, 5), 5)), game.home.tile_middle, func(t: Vector2i) -> bool: return game.open_at_home(t) and t != game.walker.tile)
	p.transform = seat
	w.take_seat(seat, "")  # From where they sat up to their feet.
	var ladder := _clear_tile_near(NEAR_LADDER)
	w.go([ladder] as Array[Vector2i], false, func() -> void:
		p.play("wave")
		await get_tree().create_timer(1.4).timeout
		if not is_instance_valid(p):
			return
		w.stop()
		_off.erase(who)
		_climbs[who] = [Climbing.down(p), func() -> void:
			p.queue_free()
			if game.shore == null and game.mode != game.Mode.MOVING and not game.sim.is_walking():  # Going ashore has laid the beach out already.
				game.ashore.dress()])


## Whoever has just got on steps onto the claw after the player and goes up with it. It puts them down on its own leg, by
## the ladder, once the player is off: only one of them is carried all the way to the garden.
func _lift(dt: float) -> void:
	if game.mode == game.Mode.MOVING and game.ashore.riding:
		for who: String in _new:
			var p: PersonModel = game.ashore.land().people.get(who)
			if not Folk.is_aboard(game.sim, who) or _lifted.has(who) or p == null or _lifted.size() >= CLAW.size() or p.global_position.distance_to(game.person.global_position) > ONE_STEP:  # Whoever is still on the way over comes up by the ladder, a little later.
				continue
			_along = null
			p.reparent(game)
			p.action = ""
			game.ashore.land().people.erase(who)
			game.ashore.land().stands.erase(who)
			_lifted[who] = [p, p.global_position, 0.0]
	for i in _lifted.size():
		var who: String = _lifted.keys()[i]
		var on: Array = _lifted[who]
		var p: PersonModel = on[0]
		on[2] = minf(1.0, float(on[2]) + dt / 0.5)
		var to: Vector3 = game.crab.on_claw(game.ashore.STAND + CLAW[i])
		p.global_position = (on[1] as Vector3).lerp(to, smoothstep(0.0, 1.0, on[2])) + Vector3(0, sin(float(on[2]) * PI) * 0.45, 0)
		p.global_rotation = Vector3(0, game.crab.yaw(), 0)
		p.step(dt, false)
	if not _lifted.is_empty() and (game.crab.offer < 0.2 and game.mode != game.Mode.MOVING or game.shore != null):
		for on: Array in _lifted.values():
			on[0].queue_free()
		_lifted.clear()


## Up the ladder, over to a seat, and down on it. Everybody who gets on comes up like this, whatever beach or door they came
## from. For whoever is given a seat while the player is at home, or comes home with them.
func _come_up(who: String, seat: Vector3) -> void:
	var p: PersonModel = seated[who]
	_climbs[who] = [Climbing.up(p), func() -> void:
		var w := Walker.new(p)
		_off[who] = w
		var by := _clear_tile_near(Vector2i(5, 5))
		w.enter(by, game.home.tile_middle, func(t: Vector2i) -> bool: return game.open_at_home(t) and t != game.walker.tile)
		p.position = Climbing.EDGE
		w.go([_clear_tile_near(Vector2i(clampi(roundi(seat.x + 2.8), 0, 5), 5))] as Array[Vector2i], false, func() -> void:
			w.take_seat(Transform3D(Basis(), seat), "sit")
			_off.erase(who)
			_sits[who] = w)]


## A free tile that the player isn't on or about to cross.
func _clear_tile_near(tile: Vector2i) -> Vector2i:
	for step: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i(1, -1), Vector2i(-1, -1), Vector2i(2, 0), Vector2i(-2, 0)]:
		if game.open_at_home(tile + step) and not game.walker.way_ahead().has(tile + step):
			return tile + step
	return game.free_tile_near(tile)


# --- Talking ------------------------------------------------------------------------------------------------------------


func talk(who: String, where := "beach") -> void:
	var jetty: Pastime = game.pastimes.named("jetty")
	if who == "nell" and jetty.is_next():
		jetty.meet()
		return
	var person: PersonModel = game.shore.people.get(who) if game.shore else null
	if person:
		var way: Vector3 = game.person.position - person.position
		person.rotation.y = atan2(way.x, way.z)
	if _cast(who).get("node") and game.story_play.talk(who, _cast(who).node):
		return
	var what := Folk.next(game.sim, who, where)
	var there: Node3D = _cast(who).get("node")
	if Story.on and there and what.kind not in NEWS and what.say.all(func(l: String) -> bool: return _mark(l) == ""):  # Only company.
		game.close.in_passing(there, Folk.name_of(who, game.sim), what.say.map(fill), {"cast": who_says, "who": who})
		_heard(who, what, where)
		return
	if what.kind == "off" and game.story_play.may_show(Story.film(game.sim, Folk.rides()[what.id])):
		_gets_off(who, what, where)
		return
	var tell := _play.bind(who, what.say, _heard.bind(who, what, where))
	if what.has("tender"):  # Something sad. They ask first.
		_play(who, what.tender, func() -> void:
			game.hud.open_choice(Folk.name_of(who, game.sim), [["Go on", tell], ["Another day", func() -> void:
				Folk.put_off(game.sim, what.id)
				game.hud.close()]], game.hud.close))
	else:
		tell.call()


## Lines one after another, with a new name over them whenever somebody else speaks.
func _play(who: String, lines: Array, done: Callable) -> void:
	if lines.is_empty():
		done.call()
		return
	var whom: Node3D = _cast(who).get("node")
	if whom:
		talks_to(who, whom, Folk.name_of(who, game.sim), lines.map(func(line: String) -> String:
			var said := fill(line.substr(_mark(line).length()))
			var speaker := _speaker(who, line)
			return Sayings.TOLD + said if speaker == "" else said if speaker == who else speaker + ": " + said), done)
		return
	var speaker := _speaker(who, lines[0])
	var group := []
	for line: String in lines:
		if _speaker(who, line) != speaker:
			break
		group.append(fill(line.substr(_mark(line).length())))
	game.sound.voice(speaker, group[0], "", 0.5)  # Only heard: whoever is here has the closer view.
	var called := "" if speaker == "" else ("Nipper" if speaker == "nipper" else Folk.name_of(speaker, game.sim))
	game.hud.open_talk(called, group, _play.bind(who, lines.slice(group.size()), done))


## Where somebody is and what they are called, or {} if they are nowhere to be seen.
func _cast(who: String) -> Dictionary:
	var inside: Node3D = game.pastimes.now.somebody(who) if game.pastimes.now else null
	if inside:
		return {"node": inside, "name": Folk.name_of(who, game.sim)}
	var visits: Variant = game.home.bartle if who == "bartle" and game.shore == null else null
	var there: Variant = game.nipper.body if who == "nipper" else visits if is_instance_valid(visits) else seated.get(who, _caller if who == _caller_who else (game.shore.people.get(who) if game.shore else null))
	if Story.on and not is_instance_valid(there) and game.shore == null:
		there = game.story_play.guest(who)
	if not is_instance_valid(there) or not there.is_visible_in_tree():
		return {}
	return {"node": there, "name": "Nipper" if who == "nipper" else Folk.name_of(who, game.sim)}


## Whose line it is, for the closer view: as above, but somebody who isn't in sight is still known, and only heard.
func who_says(who: String) -> Dictionary:
	var there := _cast(who)
	if there.is_empty() and (who == "nipper" or Folk.people().has(who)):
		return {"node": null, "name": "Nipper" if who == "nipper" else Folk.name_of(who, game.sim)}
	return there


## They look between the player and the view, so that their face can be seen.
func talks_to(who: String, whom: Node3D, called: String, lines: Array, after: Callable) -> void:
	game.close.talk(whom, called, lines, after, {"cast": who_says, "who": who, "view": not game.pastimes.is_on()})
	if whom is PersonModel and whom.action == "" and game.shore and not game.pastimes.is_on():
		whom.rotation.y = game.close.faces(whom.get_parent())


## The "nell: " or ": " at the start of a line that is not the speaker's own, or "".
static func _mark(line: String) -> String:
	var end := line.find(": ")
	return line.left(end + 2) if end == 0 or end > 0 and (line.left(end) == "nipper" or Folk.people().has(line.left(end))) else ""


static func _speaker(who: String, line: String) -> String:
	var mark := _mark(line)
	return who if mark == "" else mark.trim_suffix(": ")


## With the names the player has given put in.
func fill(line: String) -> String:
	return line.format({"crab": game.crab_name(), "you": Friends.me(game.sim)})


func _heard(who: String, what: Dictionary, where: String) -> void:
	var shore: Shore = game.shore
	var got := Folk.heard(game.sim, who, what, game.clock.now())
	game.hud.close()
	match what.kind:
		"choice":
			if what.asks.id == "c_lamp":
				game.ashore.ask_lamp()
			else:
				game.stories.ask(what.asks.id)
		"ride":
			game.hud.open_choice(what.asks.question, [["There's room", _come_aboard.bind(who, what.id)], ["Another day", func() -> void: _play(who, what.asks.no, game.hud.close)]])
		"moment":
			if what.has("asks"):
				game.hud.open_choice(what.asks.question, what.asks.options.map(func(o: Dictionary) -> Array: return [o.label, _answer.bind(who, what.id, o)]))
		"lenses", "list":
			_which_list(who, what.asks)
		"off":
			if seated.has(who):
				_see_off(who)
	_hand_over(who, got)
	if what.kind == "ask" and shore:
		game.sound.effect("page", 1.1, 0.5)
	game.save()
	if what.kind == "moment" and Story.on and (Folk.moments()[what.id].has("film") or Folk.moments()[what.id].has("then")):
		_goes_on(who, what.id, where)


## Somebody gets off, and the view is taken for it. Kept first, whatever calls the player away. Then they are both down on the sand.
func _gets_off(who: String, what: Dictionary, where: String) -> void:
	_heard(who, what, where)
	game.story_play.begin_scene(Story.film(game.sim, Folk.rides()[what.id]), func(_was_shown: bool) -> void:
		if game.ashore.can_go():
			game.ashore.go_down())


## After something of the main story was told: a scene, if it has one, what is said once that is over, and whatever follows at once.
func _goes_on(who: String, moment: String, where: String) -> void:
	var m: Dictionary = Folk.moments()[moment]
	game.story_play.begin_scene(Story.film(game.sim, m), func(_was_shown: bool) -> void:
		_play(who, m.get("closes", []), func() -> void:
			game.hud.close()
			if m.has("then") and Folk.next(game.sim, who, where).id == m.then:
				talk(who, where)))


## With a list open, whether to go on with it comes first.
func _which_list(who: String, said: Dictionary, others := false) -> void:
	var another := [said.later, game.hud.close]
	if Lenses.open_list(game.sim) != "" and not others:
		var on := [[said.go_on, game.hud.close]]
		if not Lenses.to_pick(game.sim).is_empty():
			on.append([said.change, _which_list.bind(who, said, true)])
		game.hud.open_choice(said.how, on, game.hud.close)
		return
	game.postcards.spotting.count_old_ones()
	game.hud.open_choice(said.question, Lenses.to_pick(game.sim).map(func(id: String) -> Array: return [Favours.all()[id].label, _picks.bind(who, id)]) + [another], game.hud.close)


func _picks(who: String, list: String) -> void:
	var said := Folk.picks(game.sim, list, game.clock.now())
	game.wildlife.ask_again()
	_play(who, said.say, func() -> void:
		game.hud.close()
		_hand_over(who, said.got))
	game.sound.effect("page", 1.1, 0.5)
	game.save()


## With a list open, whether to go on with it comes first.
func _which_list(who: String, said: Dictionary, others := false) -> void:
	var another := [said.later, game.hud.close]
	if Lenses.open_list(game.sim) != "" and not others:
		var on := [[said.go_on, game.hud.close]]
		if not Lenses.to_pick(game.sim).is_empty():
			on.append([said.change, _which_list.bind(who, said, true)])
		game.hud.open_choice(said.how, on, game.hud.close)
		return
	game.postcards.spotting.count_old_ones()
	game.hud.open_choice(said.question, Lenses.to_pick(game.sim).map(func(id: String) -> Array: return [Favours.all()[id].label, _picks.bind(who, id)]) + [another], game.hud.close)


func _picks(who: String, list: String) -> void:
	var said := Folk.picks(game.sim, list, game.clock.now())
	game.wildlife.ask_again()
	_play(who, said.say, func() -> void:
		game.hud.close()
		_hand_over(who, said.got))
	game.sound.effect("page", 1.1, 0.5)
	game.save()


func _answer(who: String, moment: String, option: Dictionary) -> void:
	var got := Folk.answer(game.sim, moment, option, game.clock.now())
	_play(who, option.reply, func() -> void:
		game.hud.close()
		_hand_over(who, got))
	game.save()


## They walk over to the crab and wait there, and come up when the player does.
func _come_aboard(who: String, ride: String) -> void:
	Folk.board(game.sim, ride)
	_new[who] = true
	game.save()
	_play(who, Folk.rides()[ride].yes, func() -> void:
		game.hud.close()
		game.sound.play("crab")
		game.crab.happy = 2.0
		var shore: Shore = game.shore
		if shore == null or not shore.people.has(who):
			return
		var from := shore.spot(who)
		_along = Walker.new(shore.people[who])
		var step_up := shore.spot("entry")  # Kept free, or the player could not get to the claw.
		_along.enter(from, shore.at, func(t: Vector2i) -> bool: return shore.can_walk(t) and t != step_up or t == from)
		_along.go([step_up + Vector2i(1, -1)] as Array[Vector2i], true)
		if _along.is_walking():
			shore.stands[who] = _along._path[-1])  # Where they are to be found from now on.


## Everybody who can be talked to here, for play/beckon.gd.
func about() -> Array:
	var out := []
	var here := {}
	if game.shore:
		for who: String in game.shore.people:
			here[who] = ["beach", game.ashore.go_and_talk.bind(who)]
	else:
		for who: String in seated:
			if _climbs.has(who) or _off.has(who):  # Nobody is called over from a ladder.
				continue
			here[who] = ["aboard", game.known.seek.up_to.bind(seated[who], talk.bind(who, "aboard"))]
		if _caller_who != "":
			here[_caller_who] = ["home", game.known.seek.up_to.bind(_caller, talk.bind(_caller_who, "home"))]
		if is_instance_valid(game.home.bartle):
			out.append({"node": game.home.bartle, "new": Folk.next(game.sim, "bartle", "home").kind in NEWS, "who": "bartle", "touch": game.known.seek.up_to.bind(game.home.bartle, talk.bind("bartle", "home"))})
	for who: String in here:
		var there := _cast(who)
		if not there.is_empty():
			out.append({"node": there.node, "new": Folk.next(game.sim, who, here[who][0]).kind in NEWS or game.story_play.waits(who), "who": who, "touch": here[who][1]})
	return out


# --- Handing over -------------------------------------------------------------------------------------------------------


## A small parcel goes from their hands to the satchel, and a line says what was in it. `by` is an animal who gives it.
func _hand_over(who: String, got: Dictionary, by: Node3D = null) -> void:
	if got.is_empty():
		return
	for kind: String in got:
		var said := _what_it_is(kind, got[kind])
		if said != "":
			game.hud.say(said, 5.0)
	if got.has("pattern"):
		return
	var from: Node3D = by if by else seated.get(who, game.shore.people.get(who) if game.shore else (_caller if who == _caller_who else null))
	if from == null:
		game.hud.bump()
		return
	if from is PersonModel:
		from.play("bow")
	var node: Node3D = game.look.put(parcel(), game, from.global_position + Vector3(0, 0.9 if from is PersonModel else 0.4, 0))
	game.sound.play("pick")
	game.into_satchel(node, node.queue_free)


func _what_it_is(kind: String, id: String) -> String:
	var words: Dictionary = game.words.handed
	match kind:
		"thing": return words.thing.format({"thing": game.content.name_of(id)})
		"garment": return words.garment.format({"thing": Wardrobe.garments()[id].name})
		"dish": return words.dish.format({"thing": Kitchen.about(id).name})
		"seed": return (words.cutting if Cuttings.is_one(id) else words.seed).format({"thing": game.content.name_of(id).to_lower()})
		"keepsake": return game.words.keepsakes.get(id, "")
		"cup": return words.cup
		"lens": return words.tripod if id == "tripod" else words.lens.format({"thing": Glass.LENSES[id].name})
	return ""


## Brown paper and string, whatever is in it.
static func parcel() -> MeshKit:
	var m := MeshKit.new(94)
	m.box(Vector3.ZERO, Vector3(0.34, 0.20, 0.24), Color("c89f6a"), Vector3.ZERO, 0.02)
	m.box(Vector3.ZERO, Vector3(0.35, 0.21, 0.025), Color("f3ead8"), Vector3.ZERO, 0.0)
	m.box(Vector3.ZERO, Vector3(0.025, 0.21, 0.25), Color("f3ead8"), Vector3.ZERO, 0.0)
	return m
