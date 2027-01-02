extends RoomPastime
## Inside the penguins' cafe at River Mouth (core/cafe.gd). Somebody orders, sits down by the window, and a cup is brought.
## They see the table from their own chair, with whoever sits across from them, and can look round. Nothing in here waits for
## an answer: a cup never goes cold, and everybody can leave at any time.
## Friends join in as they come (friends/alongside.gd). Each phone has a room of its own and shows the others at the same
## chairs in it. Said between phones: {s: my chair, -1 while standing, r: a lot, lower goes first when two took the same
## chair, d: my drink, "" for none, l: what is left in it}, and {clink: true}. From the host to whoever comes: {in: who else
## is sitting in there}.
## Games can be played at their table: play/table/table_play.gd. All this has to do with them is who sits where, who comes over to
## play with somebody who is alone, and that cups and flowers stand out of the way.
## What is kept with the home is in core/cafe.gd.

const UP := 460.0  ## It stands this far over the beach, where nothing else is.
const DOOR_EYE := Vector3(0.45, 1.85, 4.75)  ## The view from the door, on a tall phone,
const DOOR_TO := Vector3(-0.12, 1.06, -0.3)  ## and what it looks at.
const DOOR_WIDE := 78.0
const PAINTS := ["d9543a", "3c8796", "d9a13a", "8a5a86"]  ## The cup of each chair.
const GULL := Vector3(-5.4, 0.37, 1.15)
const SIPS := 4
const TELLS := 1.5
const WIDE := 66.0  ## The view from a chair,
const ACROSS := 1.12  ## From the middle of the table to where that is seen from.
const WIDE_WRITING := 86.0  ## and with the keyboard up, when only the top of the screen is left.
const ROUND := 1.15  ## How far somebody can look to either side.
const SIP_FOR := 3.0

var _far := 1200.0  ## How far one sees outside.
var seat := -1  ## The chair I have, or -1.
var drink := ""  ## What stands before me, or is on its way.
var left := 0  ## Sips.
var _served := false
var _people := {}  ## The regulars who are in: id to PersonModel.
var _told_who: Variant = null  ## Guest: who is in, by the host.
var _times := {}  ## How often each has been spoken to this time.
var _beryl: Animal
var _keith: Animal
var _gull: Animal  ## On the rail of the landing.
var _tray: Node3D
var _front: Node3D
var _cups := {}  ## Chair to the cup on the table.
var _saucers := {}
var _in_hand := {}  ## Whoever is drinking: "me" or an id, to seconds left.
var _friends := {}  ## Id to {s, r, d, l}.
var _round := {}  ## Keith's round: {to: chair, t}.
var _queue := []  ## Chairs he still has to go to.
var _lot := 0
var _again_in := 0.0
var _look := Vector2.ZERO  ## Where I look from my chair, sideways and up.
var _look_to := Vector2.ZERO
var _writes := 0.0
var _pressed := Vector2.INF
var _moved := 0.0
var _day := 1.0
var table: TablePlay
var _flowers: Node3D  ## On my table.
var _box: Node3D  ## With the games.
var _mate := ""  ## Who would play with somebody who is alone: one of the regulars, or "keith".
var _mate_at := -1  ## The chair where they play, or -1.


func _init(main: Node) -> void:
	super(main)
	talks = true


func build() -> void:
	seen_as = "cafe"
	words = Cafe.data.words


# --- The door -----------------------------------------------------------------------------------------------------------


## The part of the beach it stands on, for whoever lives here and for guests alike.
func _river() -> Shore:
	if game.shore == null or game.walker.tile.y < 0:
		return null
	for part: Shore in game.shore.parts():
		if part.place == Cafe.AT:
			return part
	return null


func to_see() -> Vector3:
	var river := _river()
	return river.global_transform * (CafeModels.DOOR + Vector3(0, 0.8, 0)) if river else Vector3.INF


func gap_ashore(at: Vector2) -> float:
	var river := _river()
	if river == null:
		return INF
	var out := INF
	for p: Vector3 in [CafeModels.DOOR + Vector3(0, 0.7, 0), CafeModels.HOUSE + Vector3(-0.3, 1.0, -0.9), CafeModels.HOUSE + Vector3(0, 2.0, 0)]:
		out = minf(out, game.screen_gap(river.global_transform * p, at))
	return out


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH * 1.2:
		return false
	go_to()
	return true


func may_join() -> bool:
	return _river() != null


func go_to() -> void:
	var river := _river()
	if river == null:
		return
	game.sound.play("step")
	var to: Vector2i = CafeModels.BY_DOOR if game.together.others().is_empty() else game.together.company.free_near(CafeModels.BY_DOOR)
	game.walker.go([to] as Array[Vector2i], false, func() -> void:
		if game.walker.tile == to:
			enter(river))


func _door_sound(_out: bool) -> void:
	sound("creak", 0.35, 1.5)
	sound("clink", 0.3, 1.6)  # The bell over it.


func _step_out(shore: Shore) -> void:
	var to: Vector2i = CafeModels.BY_DOOR if game.together.others().is_empty() else game.together.company.free_near(CafeModels.BY_DOOR)
	game.walker.enter(to, shore.at, shore.can_walk)
	game.person.rotation.y = PI


## Beryl speaks, and not Nipper.
func _greeting(_first: bool) -> String:
	return ""


func _came_in(first: bool) -> void:
	var b: Dictionary = Cafe.data.beryl
	var slate := Cafe.special(game.clock.now())
	var ferry: String = Folk.name_of("bartle", game.here_sim()) if Folk.is_known(game.sim, "bartle") else b.nobody_yet
	if Folk.usual_place(game.sim, "bartle") != Cafe.AT:  # He has stopped waiting.
		ferry = b.only_you
	var line: String = b.first.format({"bartle": ferry}) if first else b.special.format({"drink": _small(slate)}) if Cafe.cups(game.sim, slate) == 0 else b.again[int(game.sim.state.visit.number) % b.again.size()]
	_speaks(_beryl, "Beryl", line)


func _speaks(who: Node3D, name_: String, line: String) -> void:
	if who is PersonModel:
		who.look_at_point(_root.global_transform * _eye(), 4.0)
	if line.begins_with("~ "):
		say(line.trim_prefix("~ "), 4.5)
	else:
		say(line, 6.0, name_)


## A drink's name in the middle of a sentence.
func _small(id: String) -> String:
	return Kitchen.about(id).name.to_lower()


# --- Making it ----------------------------------------------------------------------------------------------------------


func _make() -> void:
	_root = Node3D.new()
	_root.name = "cafe"
	game.add_child(_root)
	var look: Look = game.look
	var m := MeshKit.new(41)
	CafeModels.room(m)
	look.put(m, _root, Vector3.ZERO, false)
	m = MeshKit.new(43)
	CafeModels.counter(m)
	look.put(m, _root)
	m = MeshKit.new(44)
	CafeModels.shelves(m)
	CafeModels.hung(m)
	look.put(m, _root, Vector3.ZERO, false)
	m = MeshKit.new(48)
	CafeModels.front(m)
	_front = look.put(m, _root, Vector3.ZERO, false)
	_front.visible = false
	_see_out()
	for at: Vector3 in [CafeModels.TABLE, CafeModels.FAR]:
		look.put_mesh(FurnitureModels.whole("round_table"), _root, at)
		m = MeshKit.new(46)
		CafeModels.flowers(m)
		var vase := look.put(m, _root, at)
		if at == CafeModels.TABLE:
			_flowers = vase
	for i in CafeModels.CHAIRS.size():
		look.put_mesh(FurnitureModels.whole("dining_chair"), _root, CafeModels.chair(i)).rotation.y = CafeModels.CHAIRS[i][1]
	_beryl = Animal.make(look, "little_penguin", 0)
	_root.add_child(_beryl)
	_beryl.position = CafeModels.COUNTER
	_keith = Animal.make(look, "keith", 0)
	_root.add_child(_keith)
	m = MeshKit.new(47)
	CafeModels.tray(m)
	_tray = look.put(m, _root, Vector3.ZERO)
	_put_keith(CafeModels.WAITS, 0.6)
	_gull = Animal.make(look, "gull", 0)
	_root.add_child(_gull)
	_gull.position = GULL
	_gull.rotation.y = 1.9
	_show_people()
	_box = look.put_mesh(TableModels.box(), _root, CafeModels.BOX)
	_box.rotation.y = CafeModels.BOX_YAW
	table = TablePlay.new(self, CafeModels.TABLE + Vector3(0, CafeModels.TOP + 0.002, 0), CafeModels.CHAIRS, _who_plays, _mate_sits)


## The window, with the landing and the other bank. The sun is out there, and the lamps of the room are not.
func _see_out() -> void:
	var m := MeshKit.new(42)
	CafeModels.outside(m)
	var sunny := StandardMaterial3D.new()
	sunny.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sunny.vertex_color_use_as_albedo = true
	sunny.vertex_color_is_srgb = true
	sunny.cull_mode = BaseMaterial3D.CULL_DISABLED
	sunny.disable_fog = true
	sunny.albedo_color = Color.WHITE if _day > 0.5 else Color("4a5688")
	bare_mesh(m.mesh(), sunny, _root)
	var quad := QuadMesh.new()
	quad.size = Vector2(400.0, 42.0)
	var sky := bare_mesh(quad, OldHouseModels.sky([Color("6db4d6"), Color("b4dde2"), Color("f6ecd0")] if _day > 0.5 else [Color("1b2349"), Color("4a4a80"), Color("c98a7c")]), _root)
	sky.position = Vector3(-58.0, 19.0, 0)
	sky.rotation.y = PI * 0.5


func _show_people() -> void:
	for who: String in _people:
		_people[who].queue_free()
	_people.clear()
	var in_: Array = Cafe.regulars(game.sim, game.clock.now()) if not game.together.away.on() else _told_who if _told_who is Array else []
	for i in mini(in_.size(), CafeModels.OTHERS.size()):
		var chair: Array = CafeModels.OTHERS[i]
		var p := FolkModels.make(game.look, in_[i])
		_root.add_child(p)
		if in_[i] == "holiday":  # His own folded chair stays outside, or it lies across the table.
			RackView.set_down(p)
		_sit(p, CafeModels.FAR + (chair[0] as Vector3), chair[1])
		p.cup = true
		_people[in_[i]] = p
	for i in in_.size():
		game.look.put_mesh(FurnitureModels.whole("dining_chair"), _root, CafeModels.FAR + (CafeModels.OTHERS[i][0] as Vector3)).rotation.y = CafeModels.OTHERS[i][1]
	if _mate_at >= 0:  # Made anew while one of them was playing.
		var chair := _mate_at
		_mate_at = -1
		_mate_sits(chair)


func _sit(p: PersonModel, at: Vector3, yaw: float) -> void:
	p.transform = _seat_of(at, yaw, p.scale.x)
	p.action = "sit"


func _seat_of(at: Vector3, yaw: float, size := 1.0) -> Transform3D:
	var turn := Basis(Vector3.UP, yaw)
	return Transform3D(turn.scaled(Vector3.ONE * size), at + turn * Vector3(0, AtTable.seat_height("bartle"), 0.10))


func _who_plays() -> String:
	if _mate_at < 0:
		_mate = _people.keys()[0] if not _people.is_empty() else "keith"
	return _mate


## Whoever plays with somebody who is alone has come over to that chair, or for -1 goes back. Keith plays standing up, on the chair.
func _mate_sits(chair: int) -> void:
	_show_table()
	if chair == _mate_at or not is_instance_valid(_root):
		return
	_who_plays()
	_mate_at = chair
	if _people.has(_mate):
		if on and seat >= 0:
			game.view.blink(CloseUp.HOLD, CloseUp.MELT)
		var i: int = _people.keys().find(_mate)
		var where: Array = CafeModels.CHAIRS[chair] if chair >= 0 else CafeModels.OTHERS[i]
		var at: Vector3 = where[0]
		if chair >= 0:
			at *= 1.14  # A little back, or the cards furthest off would be under a big jumper.
		_sit(_people[_mate], (CafeModels.TABLE if chair >= 0 else CafeModels.FAR) + at, where[1])
		_people[_mate].cup = chair < 0
	elif chair >= 0:
		_speaks(_keith, "", TableGames.data.words.keith[int(game.sim.state.visit.number) % TableGames.data.words.keith.size()])


## Where he stands while he has nothing to carry.
func _keith_waits() -> Array:
	if _mate_at < 0 or _mate != "keith":
		return [CafeModels.WAITS, 0.6]
	var c: Array = CafeModels.CHAIRS[_mate_at]
	var at: Vector3 = CafeModels.TABLE + (c[0] as Vector3) * 0.98 + Vector3(0, CafeModels.ON_CHAIR, 0)  # Or he couldn't see over the edge.
	return [at, c[1]]


## While a game is on, the cups stand at the edge and the flowers have been put away.
func _show_table() -> void:
	if not is_instance_valid(_root):
		return
	_flowers.visible = not table.is_out()
	_box.visible = not table.is_out()
	for chair: int in _cups:
		if chair >= 0:
			_cups[chair].position = _cup_at(chair)
			_saucers[chair].position = _cup_at(chair)


func somebody(who: String) -> Node3D:
	return _people.get(who) if on and is_instance_valid(_people.get(who)) else null


# --- In and out ---------------------------------------------------------------------------------------------------------


func began() -> void:
	_day = 0.0 if game.light_now() in ["dusk", "night"] else 1.0
	seat = -1
	drink = ""
	left = 0
	_served = false
	_times.clear()
	_look = Vector2.ZERO
	_look_to = Vector2.ZERO
	_writes = 0.0
	_pressed = Vector2.INF
	_queue.clear()
	_round = {}
	_lot = randi() % 1000000
	_mate_at = -1
	_make()
	_root.global_transform = game.shore.global_transform.translated(Vector3(0, UP, 0))
	game.look.show_outside(false)
	game.weather.visible = false
	_far = game.view.far
	game.view.far = 240.0  # As far as the sky outside the window. Or looking down at the table would draw the whole beach below.
	game.view.environment.background_color = Color("a9d8e0") if _day > 0.5 else Color("2a2f55")
	game.person.reparent(_root, false)
	game.person.visible = false  # In here it is seen with their own eyes.
	game.walker.enter(CafeModels.ENTRY, CafeModels.at, CafeModels.can_walk)
	game.person.rotation.y = PI
	_busy = false
	game.view.cut()
	_tell()


func _let_go() -> void:
	game.view.far = _far
	if table:
		table.close()
	for who: String in _in_hand.keys():
		_put_down(who)
	game.person.visible = true
	game.person.sipping = false
	game.person.hold_bowl(game.look, null)


func _forget() -> void:
	_people.clear()
	_cups.clear()
	_saucers.clear()
	_queue.clear()
	_round = {}
	_beryl = null
	_keith = null
	_gull = null
	_tray = null
	_front = null
	_flowers = null
	_box = null
	table = null
	seat = -1


func hour() -> float:
	return 12.5 if _day > 0.5 else 0.5


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if is_instance_valid(_root) and _day < 0.5:
		for l: Array in [[CafeModels.TABLE + Vector3(0.1, 1.85, 0.1), 1.5], [CafeModels.FAR + Vector3(-0.1, 1.85, 0.2), 1.4], [Vector3(0.4, 2.0, -1.5), 1.5], [Vector3(0.0, 2.0, 2.2), 1.1]]:
			var at: Vector3 = _root.global_transform * (l[0] as Vector3)
			out.append(Vector4(at.x, at.y, at.z, l[1]))
	return out


# --- What comes next ------------------------------------------------------------------------------------------------------


func next_step() -> Dictionary:
	if _busy or game.walker.is_walking():
		return {}
	var play := table.next_step()
	if not play.is_empty():  # Their cup still answers a touch.
		return play
	if seat >= 0 and _served and left > 0:
		return {} if _in_hand.has("me") else {"say": words.sip, "do": _drink}
	if drink == "":
		return {"say": words.see, "do": _open_menu}
	return {}


func also() -> Dictionary:
	if _busy or seat < 0 or _in_hand.has("me"):
		return {}
	if not table.is_out() and _can_clink():
		return {"say": words.cheers, "do": _clink}
	return table.also()


func _can_clink() -> bool:
	return _served and left > 0 and _friends.values().any(func(f: Dictionary) -> bool: return f.s >= 0 and f.d != "" and f.l > 0)


func _open_menu() -> void:
	if _busy or game.hud.is_open():
		return
	var now: float = game.clock.now()
	var rows := []
	for id: String in Cafe.menu(now, game.sim):
		var called: String = Kitchen.about(id).name
		rows.append([words.special.format({"drink": called}) if id not in Cafe.data.menu else called, _order.bind(id)])
	rows.append([words.away, _open_away])
	rows.append([words.leave, game.hud.close])
	game.hud.open_choice(words.ask, rows)


## One with a lid on, for another seat.
func _open_away() -> void:
	if Cafe.carried(game.sim) >= Cafe.CARRIES:
		game.hud.close()
		say(words.enough_away, 4.5)
		return
	var rows: Array = Cafe.menu(game.clock.now(), game.sim).map(func(id: String) -> Array: return [Kitchen.about(id).name, _take_away.bind(id)])
	rows.append([words.leave, game.hud.close])
	game.hud.open_choice(words.ask_away, rows)


func _take_away(id: String) -> void:
	game.hud.close()
	if Cafe.carried(game.sim) >= Cafe.CARRIES:  # A second touch on the same row.
		return
	Kitchen.give_bowl(game.sim, id)
	sound("clink", 0.4, 1.1)
	say(words.taken.format({"drink": Kitchen.about(id).name}), 4.5)


func _order(id: String) -> void:
	game.hud.close()
	var run := _run
	if seat < 0 and _free_seat() < 0:
		say(words.full, 4.5)
		return
	drink = id
	left = SIPS
	_served = false
	sound("clink", 0.4, 1.3)
	say(words.coming.format({"drink": Kitchen.about(id).name}), 3.0)
	if seat < 0:
		_take_seat(_free_seat(), run)
	else:
		_bring(seat)
	_tell()


## The one with the view first, then across from whoever is there.
func _free_seat() -> int:
	for i in CafeModels.CHAIRS.size():
		if not _friends.values().any(func(f: Dictionary) -> bool: return f.s == i):
			return i
	return -1


func _take_seat(which: int, run: int) -> void:
	_busy = true
	await pause(0.8)
	if run != _run or not on:
		return
	_busy = false
	if _friends.values().any(func(f: Dictionary) -> bool: return f.s == which):  # Somebody was quicker.
		which = _free_seat()
		if which < 0:
			drink = ""
			say(words.full, 4.5)
			_tell()
			return
	seat = which
	sound("place", 0.35, 1.2)
	game.view.blink(CloseUp.HOLD, CloseUp.MELT)
	_sit_me()
	if drink != "":
		_bring(seat)
	_tell()


func _sit_me() -> void:
	var c: Array = CafeModels.CHAIRS[seat]
	game.walker.take_seat(_seat_of(CafeModels.TABLE + (c[0] as Vector3), c[1]), "sit")
	_front.visible = true
	_look = Vector2.ZERO
	_look_to = Vector2.ZERO


# --- Keith ----------------------------------------------------------------------------------------------------------------


func _put_keith(at: Vector3, yaw: float) -> void:
	_keith.position = at
	_keith.rotation.y = yaw


func _bring(to: int) -> void:
	if to not in _queue and _round.get("to", -1) != to:
		_queue.append(to)


func _what_for(chair: int) -> String:
	if chair == seat:
		return drink
	for f: Dictionary in _friends.values():
		if f.s == chair:
			return f.d
	return ""


## From the counter to the table with a cup, and back without a word.
func _step_keith(dt: float) -> void:
	var rest := _keith_waits()
	if _round.is_empty():
		if _queue.is_empty():
			_tray.visible = false
			if _keith.position.distance_to(rest[0]) > 0.01:
				_put_keith(_keith.position.move_toward(rest[0], dt * 0.9), rest[1])
			return
		var to: int = _queue.pop_front()
		if _what_for(to) == "":
			return
		_round = {"to": to, "t": 0.0, "set": false}
		_set_cup(-1, _what_for(to))
	_round.t += dt
	var t: float = _round.t
	var go := smoothstep(0.0, 1.0, clampf((t - 1.2) / 2.2, 0.0, 1.0))
	var home_again := smoothstep(0.0, 1.0, clampf((t - 5.0) / 2.2, 0.0, 1.0))
	var way := CafeModels.SERVES - CafeModels.WAITS
	_keith.position = CafeModels.WAITS + way * (go - home_again)
	var out := atan2(way.x, way.z)
	var at_table := atan2(CafeModels.TABLE.x - CafeModels.SERVES.x, CafeModels.TABLE.z - CafeModels.SERVES.z)
	var turn := 0.6 if t < 1.2 else out if t < 3.4 else at_table if t < 4.4 else out + PI if t < 7.2 else 0.6
	_keith.rotation.y = lerp_angle(_keith.rotation.y, turn, 1.0 - exp(-dt * 7.0))
	var walks := t > 1.2 and t < 3.4 or t > 5.0 and t < 7.2
	_keith.position.y = 0.0 if game.view.still or not walks else 0.02 * absf(sin(t * 9.0))
	_keith.rotation.z = 0.0 if game.view.still or not walks else 0.07 * sin(t * 9.0)
	if not _round.set and t > 4.0:
		_round.set = true
		_set_cup(-1, "")
		_set_cup(_round.to, _what_for(_round.to))
		sound("place_clay", 0.5, 1.3)
		if _round.to == seat and drink != "":
			_served = true
			game.buzz(0.12)
			if not _times.has("keith"):
				_times.keith = 1
				_speaks(_keith, "", Cafe.data.keith[Cafe.cups(game.sim, drink) % Cafe.data.keith.size()])
	_tray.visible = true
	if t > 7.4:
		_round = {}


## The cup at a chair, or on the tray for -1. "" takes it away.
func _set_cup(chair: int, id: String) -> void:
	if _cups.has(chair):
		_cups[chair].queue_free()
		_cups.erase(chair)
	if _saucers.has(chair):
		_saucers[chair].queue_free()
		_saucers.erase(chair)
	if id == "" or not is_instance_valid(_root):
		return
	var m := MeshKit.new(49)
	CafeModels.cup_at(m, Vector3.ZERO, Color(PAINTS[maxi(int(_round.to) if chair < 0 else chair, 0)]), Color(Kitchen.about(id).color), 1.05)
	var cup: MeshInstance3D = game.look.put(m, _tray if chair < 0 else _root, Vector3(0, 0.014, 0.02) if chair < 0 else _cup_at(chair))
	m = MeshKit.new(50)
	CafeModels.saucer(m, 1.05)
	var under: MeshInstance3D = game.look.put(m, _root if chair >= 0 else cup, _cup_at(chair) if chair >= 0 else Vector3.ZERO)
	if chair >= 0:
		_saucers[chair] = under
		cup.rotation.y = CafeModels.CHAIRS[chair][1] + 2.6
	_cups[chair] = cup


func _cup_at(chair: int) -> Vector3:
	var c: Array = CafeModels.CHAIRS[chair]
	var turn := Basis(Vector3.UP, c[1])
	if table and table.is_out():
		return CafeModels.TABLE + turn * CafeModels.ASIDE + Vector3(0, CafeModels.TOP, 0)
	return CafeModels.TABLE + (c[0] as Vector3) * 0.26 + turn * Vector3(-0.14, 0, 0) + Vector3(0, CafeModels.TOP, 0)


# --- Drinking ---------------------------------------------------------------------------------------------------------------


func _drink() -> void:
	if seat < 0 or not _served or left <= 0 or _in_hand.has("me"):
		return
	left -= 1
	_in_hand.me = SIP_FOR
	sound("sip", 0.5)
	sound("pour", 0.15, 1.7)
	game.buzz(0.08)
	_tell()


## For a moment both cups are off the table, and meet over it.
func _clink() -> void:
	share({"clink": true})
	_clinks()


func _clinks() -> void:
	sound("clink", 0.7, 1.15)
	sound("clink", 0.4, 1.5)
	game.buzz(0.2)
	for chair: int in _cups:
		if chair < 0:
			continue
		var cup: Node3D = _cups[chair]
		var rest := _cup_at(chair)
		var middle := CafeModels.TABLE + Vector3(0, CafeModels.TOP + 0.34, 0)
		var t := cup.create_tween()
		t.tween_property(cup, "position", middle + (rest - middle) * Vector3(0.34, 0, 0.34), 0.28).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.25)
		t.tween_property(cup, "position", rest, 0.35)


func _step_cups(dt: float) -> void:
	for who: String in _in_hand.keys():
		_in_hand[who] -= dt
		var chair: int = seat if who == "me" else _friends.get(who, {"s": -1}).s
		if _in_hand[who] <= 0.0:
			_put_down(who)
			if who == "me" and left <= 0:
				_empty()
		elif who == "me" and _cups.has(chair):  # Up to their own mouth, which is where the view is from, and down again.
			var k := sin(PI * clampf(1.0 - _in_hand[who] / SIP_FOR, 0.0, 1.0))
			var eye := _eye()
			_cups[chair].position = _cup_at(chair).lerp(eye + (_cup_at(chair) - eye) * 0.62 + Vector3(0, -0.06, 0), k)
		elif _cups.has(chair):
			_cups[chair].visible = false


func _put_down(who: String) -> void:
	_in_hand.erase(who)
	var chair: int = seat if who == "me" else _friends.get(who, {"s": -1}).s
	if _cups.has(chair):
		_cups[chair].visible = true
		_cups[chair].position = _cup_at(chair)
	if who != "me" and game.together.company.people.has(who):
		var p: PersonModel = game.together.company.people[who].person
		p.sipping = false
		p.hold_bowl(game.look, null)


func _empty() -> void:
	var what := drink
	var with_friend := _friends.values().any(func(f: Dictionary) -> bool: return f.s >= 0)
	drink = ""
	_served = false
	_set_cup(seat, "")
	Outings.did(game.sim, id, game.clock.now(), _friends.keys())
	if Cafe.had(game.sim, what, game.clock.now(), with_friend):
		game.sound.play("found")
		say(words.recipe.format({"drink": _small(what)}), 6.0)
		game.save()
	_tell()


# --- Every frame --------------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not on or not is_instance_valid(_root):
		return
	_beryl.step(dt)
	_keith.step(dt)
	_gull.step(dt)
	for who: String in _people:
		_people[who].step(dt, false)
	_step_keith(dt)
	_tray.transform = _keith.transform * Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, 0.455, 0.01))
	_step_cups(dt)
	table.step(dt)
	_again_in -= dt
	if _again_in <= 0.0:
		_tell()


func _eye() -> Vector3:
	if seat < 0:
		return DOOR_EYE
	var c: Array = CafeModels.CHAIRS[seat]
	var turn := Basis(Vector3.UP, c[1])
	var eye: Vector3 = CafeModels.TABLE + (c[0] as Vector3) + turn * Vector3(-0.10, 1.50, -0.48)
	eye.x = clampf(eye.x, -CafeModels.W + 0.14, CafeModels.W - 0.14)
	return eye


## By the window the wall is close behind, so from there one sees wider, and whoever sits across is as large as from the rest.
func _wide() -> float:
	var flat := _eye() - CafeModels.TABLE
	flat.y = 0.0
	return clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(WIDE) * 0.5) * (ACROSS + 0.62) / (flat.length() + 0.62))), WIDE, 84.0)


## From the door, and then from their own chair. Writing, it draws in a little, so that whoever sits across stays in sight
## over the keyboard. Looking to the side, the eyes come up from the table.
func aims(dt: float) -> bool:
	if not is_instance_valid(_root):
		return false
	_look = _look.lerp(_look_to, 1.0 - exp(-dt * 9.0))
	_writes = move_toward(_writes, float(seat >= 0 and game.hud.keyboard.call() > 40.0), dt * 2.5)
	var w := smoothstep(0.0, 1.0, _writes)
	var eye := _eye()
	var to := DOOR_TO
	if seat >= 0:
		to = CafeModels.TABLE + Basis(Vector3.UP, CafeModels.CHAIRS[seat][1]) * Vector3(0, lerpf(0.98, 0.66, w), 0.6)
	var way := Basis(Vector3.UP, _look.x) * (to - eye)
	way.y = way.y * (1.0 - 0.75 * smoothstep(0.15, 0.9, absf(_look.x)) * (1.0 - w)) + _look.y * way.length()
	var seen := table.aims(eye, eye + way, lerpf(_wide(), WIDE_WRITING, w) if seat >= 0 else DOOR_WIDE)
	game.view.put(dt, _root.global_transform * (seen[0] as Vector3), _root.global_transform * (seen[1] as Vector3), seen[2])
	return true


# --- Touches ------------------------------------------------------------------------------------------------------------------


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_moved += event.relative.length()
		if table.is_out():
			return  # The view rests on the table.
		var most := ROUND if seat >= 0 else 0.45
		_look_to.x = clampf(_look_to.x + event.relative.x * 0.0042, -most, most)
		_look_to.y = clampf(_look_to.y + event.relative.y * 0.0030, -0.35, 0.40)
		return
	if event.pressed:
		_pressed = event.position
		_moved = 0.0
		return
	var was := _pressed
	_pressed = Vector2.INF
	if not event.canceled and was.is_finite() and _moved < 18.0 and was.distance_to(event.position) < 24.0 and not _busy:
		_tap_at(event.position)


func _tap_at(at: Vector2) -> void:
	if table.tap(at):
		return
	if seat >= 0 and not table.is_out() and gap_in(_root, _box.position + Vector3(0, 0.05, 0), at) < game.REACH:
		table.open()
		return
	var near := [[_beryl.position + Vector3(0, 0.3, 0), _touch_beryl], [_keith.position + Vector3(0, 0.3, 0), _touch_keith], [CafeModels.SLATE, _open_menu if drink == "" else Callable()]]
	for who: String in _people:
		near.append([_people[who].position + Vector3(0, 0.8, 0), _touch_regular.bind(who)])
	if seat >= 0 and _cups.has(seat):
		near.append([_cup_at(seat) + Vector3(0, 0.05, 0), _drink])
	var best := Callable()
	var least: float = game.REACH * 1.2
	for one: Array in near:
		var gap := gap_in(_root, one[0], at)
		if (one[1] as Callable).is_valid() and gap < least and not game.view.is_position_behind(_root.global_transform * (one[0] as Vector3)):
			least = gap
			best = one[1]
	if best.is_valid():
		best.call()
		return
	if seat >= 0:
		return
	if gap_in(_root, CafeModels.TABLE + Vector3(0, 0.5, 0), at) < 60.0:
		var free := _free_seat()
		if free < 0:
			say(words.full, 4.5)
		else:
			_take_seat(free, _run)


func _touch_beryl() -> void:
	var n: int = _times.get("beryl", 0)
	_times.beryl = n + 1
	_speaks(_beryl, "Beryl", Cafe.data.beryl.touch[n % Cafe.data.beryl.touch.size()])


func _touch_keith() -> void:
	var n: int = _times.get("keith", 0)
	_times.keith = n + 1
	_speaks(_keith, "", Cafe.data.keith_touch[n % Cafe.data.keith_touch.size()])


func _touch_regular(who: String) -> void:
	var n: int = _times.get(who, 0)
	_times[who] = n + 1
	_speaks(_people[who], Folk.name_of(who, game.here_sim()), Cafe.says(game.sim, who, game.clock.now(), n))


# --- Friends --------------------------------------------------------------------------------------------------------------------


func visit_began() -> void:
	_told_who = null
	for id: String in _friends.keys():
		left_by(id)


func for_newcomer() -> Dictionary:
	return {"in": Cafe.regulars(game.sim, game.clock.now())}


func _tell() -> void:
	_again_in = TELLS
	if on and not game.together.others().is_empty():
		share({"s": seat, "r": _lot, "d": drink if _served else "", "l": left}.merged(table.about()))


func joined(who: String) -> void:
	_friends[who] = {"s": -1, "r": 0, "d": "", "l": 0}
	if not game.together.away.on():  # It is my island, so they meet whoever is in over here.
		share({"in": Cafe.regulars(game.sim, game.clock.now())})
	if on:
		sound("clink", 0.3, 1.6)
		_tell()


func left_by(who: String) -> void:
	if not _friends.has(who):
		return
	_put_down(who)
	var was: int = _friends[who].s
	_friends.erase(who)
	_set_cup(was, "") if was >= 0 and was != seat else null
	if game.together.company.people.has(who):
		var person: PersonModel = game.together.company.people[who].person
		person.action = ""
		game.together.company._appear(game.together.company.people[who])  # Back on the beach, wherever they are there.


## Anything may come from another phone.
func heard(who: String, with: Dictionary) -> void:
	if with.has("in"):
		if with["in"] is Array and game.together.away.on():
			_told_who = with["in"].slice(0, Cafe.MOST_IN).filter(Cafe.is_regular)
			if on:
				_show_people()
		return
	if not _friends.has(who):
		return
	var f: Dictionary = _friends[who]
	if with.has("tb"):
		if table:
			table.heard(with)
		return
	if with.has("tn") and table:
		table.heard(with)
	if Friends.yes(with.get("clink")):
		if on and seat >= 0:
			_clinks()
		return
	var s := clampi(Friends.whole(with.get("s"), -1), -1, CafeModels.CHAIRS.size() - 1)
	var d: String = with.d if with.get("d") is String and with.d in Cafe.drinks() else ""
	var l := clampi(Friends.whole(with.get("l")), 0, SIPS)
	f.r = Friends.whole(with.get("r"))
	if s != f.s:
		if f.s >= 0 and f.s != seat:
			_set_cup(f.s, "")
		f.s = s
		if on and s >= 0:
			sound("place", 0.3, 1.2)
	if s >= 0 and s == seat and on and (f.r < _lot or f.r == _lot and who < "me"):  # Two sat down at the same moment.
		_give_way()
	var drinks: bool = on and d != "" and d == f.d and l < f.l
	if on and s >= 0 and s != seat and (d != f.d or d != "" and not _cups.has(s)):
		_set_cup(s, d)
	f.d = d
	f.l = l
	if drinks and game.together.company.people.has(who):
		_in_hand[who] = SIP_FOR
		var p: PersonModel = game.together.company.people[who].person
		p.hold_bowl(game.look, FoodModels.bowl(d))
		p.sipping = true


func _give_way() -> void:
	var was := seat
	_set_cup(was, "")
	seat = _free_seat()
	if seat < 0:
		game.walker.enter(CafeModels.ENTRY, CafeModels.at, CafeModels.can_walk)
		_front.visible = false
		drink = ""
		_served = false
		say(words.full, 4.5)
	else:
		game.view.blink(CloseUp.HOLD, CloseUp.MELT)
		_sit_me()
		if _served:
			_set_cup(seat, drink)
		elif drink != "":
			_bring(seat)
	_tell()


## A friend who is in here is seen only by whoever is in here too.
func beside(who: String, guest: Company.Guest, _dt: float) -> void:
	if not _friends.has(who):
		return
	var person: PersonModel = guest.person
	person.visible = on
	if not on or not is_instance_valid(_root):
		return
	var s: int = _friends[who].s
	if s < 0:
		person.global_transform = _root.global_transform * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * person.scale.x), CafeModels.STANDS + Vector3(0.45 * (_friends.keys().find(who)), 0, 0))
		return
	var c: Array = CafeModels.CHAIRS[s]
	var size := person.scale.x
	person.global_transform = _root.global_transform * _seat_of(CafeModels.TABLE + (c[0] as Vector3), c[1], size)
	person.action = "sit"
	if seat >= 0:
		person.look_at_point(_root.global_transform * (_eye() if not table.is_out() else CafeModels.TABLE + Vector3(0, CafeModels.TOP, 0)), 1.0)
