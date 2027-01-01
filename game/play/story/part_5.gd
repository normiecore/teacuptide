extends StoryPart
## What only the last part of the main story needs (core/story.gd): Bartle's cases beside him on the crab, the rain on the washing, the
## day after everybody was busy, and what comes up with the cup. Everything else in it is a job in data/story/jobs_5.json.

const Things := preload("res://look/models/story/things_5.gd")
const SIGN := "somebody_sign"
const BOARD := "m_board"
const FREE := "story:free_day"  ## Seen while everybody is here for the day.
const LUGGAGE := "story:luggage"
const LABEL := "story:label"
const KEPT := "k_label"
## Who comes up for the day, and how far along the garden they would like to stand.
const GUESTS := ["nell", "bartle", "baker", "walter", "marram", "sid", "nettle"]
const PLACES := [Vector2i(1, 4), Vector2i(2, 4), Vector2i(4, 3), Vector2i(0, 3), Vector2i(3, 2), Vector2i(5, 3), Vector2i(1, 2)]

var _look_in := 0.0
var _cases: Node3D
var _here := {}  ## Who is in the garden for the day: {who: Node3D}.
var _home: Node3D
var _label: Node3D  ## On the cup.
var _brings := false


func step(dt: float) -> void:
	for who: String in _here:
		var one: Node3D = _here[who]
		if not is_instance_valid(one):
			continue
		if one is PersonModel:
			FolkHabits.live(one, who, game.time(), dt, game.person.global_position if game.shore == null else null)
			one.step(dt, false)
		else:
			Regulars.live(one, dt, Vector3.INF)
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.5
	_luggage()
	_rain()
	if _is_morning():
		_they_come()
	_guests()


func _is_at_home() -> bool:
	return game.mode == game.Mode.HOME and game.shore == null and not game.rooms.on() and not game.together.away.on()


# --- Four cases ---------------------------------------------------------------------------------------------------------


## They stand by the edge from when he comes aboard. Once he has thought of his slippers they can be looked into, and are drawn with the jobs.
func _luggage() -> void:
	var sim: Sim = game.sim
	var aboard := Story.has_begun(sim, 5) and Folk.is_aboard(sim, "bartle") and not Favours.is_told(sim, "m_slippers")
	if aboard and not sim.seen(LUGGAGE):
		sim.mark_seen(LUGGAGE)
	if aboard and is_instance_valid(_cases) and _cases.get_parent() == game.home:
		return
	if is_instance_valid(_cases):
		_cases.queue_free()
	_cases = null
	if not aboard or game.home == null:
		return
	var m := MeshKit.new(5)
	for spot: Array in StoryJobs.by_id("shoes").spots:
		m.xf = Transform3D(Basis(), game.story_play._at(game.home, spot))
		Things.case(m, 0.0)
	m.xf = Transform3D.IDENTITY
	_cases = game.look.put(m, game.home)


## It slides the tip of one claw under the largest of them, down on the sand.
func up_to_it() -> void:
	var him: Node3D = game.story_play.node_of("bartle")
	var crab: CrabModel = game.crab
	if him:
		crab.look_at_point(him.global_position, 4.0)
		game.person.look_at_point(crab.global_position + Vector3(0, 2.0, 0), 3.0)
	game.sound.play("crab")
	crab.happy = 2.0
	await get_tree().create_timer(2.8).timeout


# --- Rain on the washing ------------------------------------------------------------------------------------------------


func _rain() -> void:
	if game.shore and game.shore.place == "washing_cove" and StoryJobs.is_open(game.sim, StoryJobs.by_id("wet_washing")):
		game.weather.comes_on()
	_take_in()


const TWO := [0, 0, 1, 2, 2]  ## Which of the three armfuls each thing on the line goes with, from the left.


## What has been taken in isn't on the line, until the player has been somewhere else. Bartle stops under the last of it.
func _take_in() -> void:
	var washing: Pastime = game.pastimes.named("washing")
	var kept := StoryJobs.of(game.sim, "wet_washing")
	if kept.is_empty() or washing == null or game.shore == null or game.shore.place != "washing_cove":
		return
	var hung: Array = washing._hung.filter(is_instance_valid)
	hung.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.x < b.global_position.x)
	var is_in: bool = not kept.get("left", false)
	for i in hung.size():
		hung[i].visible = not (is_in and (i < hung.size() - 1 or Favours.is_told(game.sim, "m_wet_1")) and kept.get("spots", []).any(func(k: Variant) -> bool: return int(k) == TWO[mini(i, TWO.size() - 1)]))


## Somebody has waited for the oven by the door. And everybody who is out of doors runs for the line.
func did(job: String) -> void:
	if job == "stove_lit":
		Whereabouts.ask_again = true
		if game.shore and game.shore.place == "washing_cove":
			Passers._windows(game.shore, game.sim)
	if job != "wet_washing" or game.shore == null:
		return
	for who: String in game.shore.people:
		var one: Variant = game.shore.people[who]
		if is_instance_valid(one) and one is PersonModel and one.action == "" and who != "bartle":
			one.play("cheer")


# --- The morning after --------------------------------------------------------------------------------------------------


func _is_morning() -> bool:
	return _is_at_home() and not Favours.is_told(game.sim, BOARD) and Story.has_begun(game.sim, 5) and not game.sleeping.is_on() and not game.hud.is_open() and not game.close.is_on() \
			and not game.sim.is_walking() and not game.hands.busy() and Deeds.met(game.sim, Folk.moments()[BOARD].after)


## Kept first. Then the sign stands by the ladder, if there is room, and everybody is there.
func _they_come() -> void:
	var sim: Sim = game.sim
	var now: float = game.clock.now()
	Favours.tell(sim, BOARD, now)
	sim.mark_seen(FREE)
	Favours.hand_over(sim, {"thing": SIGN}, "nell", now)
	_put_up()
	_guests()
	game.save()
	game.story_play.begin_scene("sign", func(was_shown: bool) -> void:
		var lines: Array = Folk.moments()[BOARD].say
		game.story_play.say_all(lines.slice(lines.size() - 1) if was_shown else lines.map(_told)))


## Her own words in front of everybody, as those who talk over the world are given theirs.
static func _told(line: String) -> String:
	return "~ " + line.trim_prefix(": ") if line.begins_with(": ") else line if line.begins_with("nipper: ") else "nell: " + line


func _put_up() -> void:
	var best := Vector2i(-99, 0)
	for x in range(0, 6):
		for y in range(2, 6):
			var tile := Vector2i(x, y)
			if tile == Islanders.NEAR_LADDER or tile == game.walker.tile or game.walker.way_ahead().has(tile) or not game.sim.can_place(SIGN, tile, 0):
				continue
			if (tile - Islanders.NEAR_LADDER).length_squared() < (best - Islanders.NEAR_LADDER).length_squared():
				best = tile
	var item: Dictionary = game.sim.place_stored(SIGN, best, 0, game.clock.now()) if best.x > -99 else {}
	if item.is_empty():  # A full garden. It is in the satchel, and the player finds it a place.
		return
	item.memory = "given"
	game.home.refresh()
	game.home.pop(int(item.uid), 0.12)


## They stay until a night has gone by, or something has come up with the cup.
func _is_free_day() -> bool:
	var sim: Sim = game.sim
	return sim.seen(FREE) and not sim.is_walking() and Favours.is_told(sim, BOARD) and Named.nights(sim, float(Favours.of(sim).told[BOARD]), game.clock.now()) < 1


func _guests() -> void:
	if not _is_at_home() or not _is_free_day():
		if _is_at_home() or game.home != _home:
			for who: String in _here:
				if is_instance_valid(_here[who]):
					_here[who].queue_free()
			_here.clear()
		return
	if _home == game.home and not _here.is_empty():
		return
	_home = game.home
	_here.clear()
	var taken := {game.walker.tile: true, Islanders.NEAR_LADDER: true}
	for i in GUESTS.size():
		var who: String = GUESTS[i]
		var is_folk := Folk.people().has(who)
		if not (Folk.is_known(game.sim, who) if is_folk else Named.is_met(game.sim, who)) or is_folk and Folk.caller(game.sim) == who:
			continue
		var tile := _free_near(PLACES[i], taken)
		if tile.x <= -99:
			continue
		taken[tile] = true
		var one: Node3D = FolkModels.today(FolkModels.make(game.look, who), who, game.sim) if is_folk else Regulars.make(game.look, NeighbourSpots.model(who))
		game.home.add_child(one)
		one.position = game.home.tile_middle(tile)
		one.rotation.y = (i * 1.7 - 1.2) * 0.35
		_here[who] = one


func _free_near(tile: Vector2i, taken: Dictionary) -> Vector2i:
	for r in 4:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var t := tile + Vector2i(x, y)
				if not taken.has(t) and game.open_at_home(t):
					return t
	return Vector2i(-99, 0)


func node_of(who: String) -> Node3D:
	var one: Variant = _here.get(who)
	return one if is_instance_valid(one) and one.is_visible_in_tree() else null


func _nearest(at: Vector2) -> Array:
	var best := [INF, ""]
	for who: String in _here:
		var one := node_of(who)
		var off: float = game.screen_gap(one.global_position + Vector3(0, 0.5, 0), at) if one else INF
		if off < best[0] and off < game.REACH:
			best = [off, who]
	return best


func gap(at: Vector2) -> float:
	return _nearest(at)[0]


func tap(at: Vector2) -> void:
	var who: String = _nearest(at)[1]
	var one := node_of(who)
	if one:
		game.sound.play("tap")
		game.known.seek.up_to(one, func() -> void:
			if is_instance_valid(one) and not game.story_play.talk(who, one) and not one is PersonModel:
				one.play("rest"))


# --- What comes up with the cup -----------------------------------------------------------------------------------------


## Nobody is in it this time, and something is tied to its handle.
func ties_on(cup: Node3D) -> bool:
	if not Favours.is_told(game.sim, BOARD) or game.sim.seen(LABEL):
		return false
	_brings = true
	if not is_instance_valid(_label):
		var m := MeshKit.new(7)
		m.xf = Transform3D(Basis(Vector3.UP, 1.9).scaled(Vector3.ONE * 7.0), Vector3(3.05, -1.9, 0))  # Towards whoever looks over the edge.
		Things.label(m)
		m.xf = Transform3D.IDENTITY
		m.tube([Vector3(3.05, 1.62, 0.24), Vector3(3.12, 1.0, 0.15), Vector3(3.05, 0.1, 0.0)], [0.10, 0.07, 0.07], Color("6f8a4a"), 6, 6)
		_label = game.look.put(m, cup)
	return true


## It is up. Kept first, then seen, then read.
func label_comes() -> void:
	if not _brings:
		return
	_brings = false
	var sim: Sim = game.sim
	sim.mark_seen(LABEL)
	Favours.hand_over(sim, {"keepsake": KEPT}, "", game.clock.now())
	game.save()
	game.story_play.begin_scene("label", func(was_shown: bool) -> void:
		if is_instance_valid(_label):
			var it := _label
			_label = null
			game.into_satchel(it, it.queue_free)
		game.story_play.say_all(game.words.label.after if was_shown else game.words.label.seen + game.words.label.after))
