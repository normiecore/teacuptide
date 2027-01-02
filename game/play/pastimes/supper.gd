extends "res://play/pastimes/cafe.gd"
## Cooking supper together at the penguins' cafe (core/supper.gd has the rules, data/supper.json the words). The room is the
## cafe's, of an evening. One asks for it on the list of outings.
## Each phone holds how things stand and does to it whatever it hears of. The one who has been here longest tells the others
## now and then how it stands there, which settles it if two did something in the same moment. That one alone also says when
## the bowl has come to the table and when it is empty. When they go, the next one does.
## Said between phones: {r: my number, s: how it stands, only from whoever leads}, {r, a: what I did, x: with what}, and
## {r, other: true}, for would you hold up something else. Nobody's own things are named before they hold them up.

const SAYS_SO := 1.5
const WALK := 2.6
const MEAL := 4.5
const SHY := 2.2  ## Before Keith holds up the first thing.
const COOK_FROM := Vector3(-0.12, 2.15, 3.15)  ## Over the heads at the table to the two behind the counter.
const COOK_TO := Vector3(-0.06, 0.52, -0.9)
const TABLE_FROM := Vector3(1.05, 1.72, 2.85)
const TABLE_TO := Vector3(-0.45, 0.82, -0.25)
const ALL_FROM := Vector3(0.95, 2.25, 3.9)
const ALL_TO := Vector3(-0.15, 0.70, 0.1)

var state := {}
var _lots := {}  ## Friend to the number of theirs.
var _own := {}  ## Half to what I took from my satchel for it: {what} while it is in the pot.
var _t := 0.0  ## Seconds since this part began.
var _heard_lead := 0.0
var _folk := {}  ## Who has come: id to PersonModel or Animal.
var _seats: Node3D  ## Tables and chairs as they stand now.
var _shown := ""  ## What the tables and the wall were last made for.
var _spoon: Node3D
var _steam: Node3D
var _setting: Node3D
var _bowl: Node3D
var _bowls: Node3D
var _held := {}  ## Half to what floats in front of whoever holds it up.
var _said := ""
var _spin := 0.0
var _view_was := ""
var _mine := 0.0  ## Since I last did something.
var _keith_had := 0
var _told_how := false
var _asked := false
var _paged := false


func build() -> void:
	seen_as = Supper.ID
	words = Supper.data.words
	talks = true


# It has no door of its own: one comes in by the cafe's.
func gap_ashore(_at: Vector2) -> float:
	return INF


func tap_ashore(_at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	return false


func to_see() -> Vector3:
	return game.pastimes.named("cafe").to_see()


func hour() -> float:
	return 0.5


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if is_instance_valid(_root):
		for at: Vector3 in [Vector3(-1.0, 2.0, 0.7), Vector3(1.1, 2.0, 0.3), Vector3(0.1, 2.0, -1.5), Vector3(0.0, 2.1, 2.2)]:
			var p: Vector3 = _root.global_transform * at
			out.append(Vector4(p.x, p.y, p.z, 1.5))
	return out


# --- The room -------------------------------------------------------------------------------------------------------------


func _make() -> void:
	_day = 0.0
	_root = Node3D.new()
	_root.name = "supper"
	game.add_child(_root)
	var look: Look = game.look
	for one: Array in [[41, CafeModels.room, false], [43, CafeModels.counter, true], [44, func(m: MeshKit) -> void:
			CafeModels.shelves(m)
			CafeModels.hung(m), false], [50, SupperModels.pot, true]]:
		var m := MeshKit.new(one[0])
		(one[1] as Callable).call(m)
		look.put(m, _root, Vector3.ZERO, one[2])
	_see_out()
	_spoon = _put(SupperModels.spoon, SupperModels.POT, false)
	_steam = _put(SupperModels.steam, SupperModels.POT, false)
	_steam.visible = false
	_setting = Node3D.new()
	_root.add_child(_setting)


func _put(draw: Callable, at: Vector3, shadow := true, to: Node3D = null) -> MeshInstance3D:
	var m := MeshKit.new(47)
	draw.call(m)
	return game.look.put(m, to if to else _root, at, shadow)


func _cloth() -> Color:
	return Color(Supper.data.cloths[int(state.look[1])][1])


## Everything that follows from how things stand, when it has changed.
func _show() -> void:
	var sits: bool = state.p == Supper.SITS
	var now := "%s %s %s" % [sits, state.who, state.look]
	if now != _shown:
		_shown = now
		if is_instance_valid(_seats):
			_seats.queue_free()
		for who: String in _folk:
			_folk[who].queue_free()
		_folk.clear()
		_seats = Node3D.new()
		_root.add_child(_seats)
		if sits:
			for i in 2:
				game.look.put_mesh(FurnitureModels.whole("dining_table"), _seats, SupperModels.LONG + Vector3(0, 0, -0.42 + 0.84 * i))
		else:
			game.look.put_mesh(FurnitureModels.whole("round_table"), _seats, SupperModels.TABLE)
			_put(CafeModels.flowers, SupperModels.TABLE + SupperModels.FLOWERS, true, _seats)
		var wall := MeshKit.new(51)
		SupperModels.plates(wall, int(state.look[2]))
		if int(state.look[0]) >= 0:
			SupperModels.flags(wall, _cloth())
		if int(state.look[2]) > 0:
			game.look.put(wall, _seats, Vector3.ZERO, false)
		if int(state.look[0]) >= 0:
			_hang(Supper.data.names[int(state.look[0])])
	var n: int = Supper.GUESTS if sits else int(state.i) + 1
	for i in n:
		var who: String = state.who[i][0]
		if not _folk.has(who):
			_folk[who] = _bring_in(who, (SupperModels.ROUND if sits else SupperModels.SEATS)[i], Vector3.ZERO if sits else SupperModels.TABLE)
	if sits:
		for i in state.lots.size():
			var c: Array = SupperModels.ROUND[Supper.GUESTS + i]
			if not _seats.has_meta("chair_%d" % i):
				_seats.set_meta("chair_%d" % i, true)
				game.look.put_mesh(FurnitureModels.whole("dining_chair"), _seats, c[0]).rotation.y = c[1]
	_show_setting()
	_show_bowls(sits)
	for half in 2:
		_show_held(half)


func _bring_in(who: String, seat_: Array, from: Vector3) -> Node3D:
	var at: Vector3 = from + (seat_[0] as Vector3)
	game.look.put_mesh(FurnitureModels.whole("dining_chair"), _seats, at).rotation.y = seat_[1]
	if who in FolkModels.ALL:
		var p := FolkModels.make(game.look, who)
		_root.add_child(p)
		if who == "holiday":
			RackView.set_down(p)
		_sit(p, at, seat_[1])
		if p is FolkPerson:
			p.at_table = true
		return p
	var a := Animal.make(game.look, _model_of(who), 0)
	_root.add_child(a)
	a.position = at + Vector3(0, AtTable.seat_height(a), 0)
	a.rotation.y = seat_[1]
	a.sit_at_table(true)
	return a


func _model_of(who: String) -> String:
	return "little_penguin" if who == "beryl" else who


func _hang(called: String) -> void:
	var at := Label3D.new()
	at.text = called
	at.font = Paper.font("Alegreya", 700)
	at.font_size = 64
	at.pixel_size = 0.0027
	at.modulate = Color("4a2f22")
	at.outline_size = 0
	at.shaded = false
	var wide: float = at.font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * at.pixel_size + 0.26
	var board := _put(SupperModels.board.bind(wide), SupperModels.SIGN, false, _seats)
	at.position = Vector3(0, 0, 0.036)
	board.add_child(at)


func _show_setting() -> void:
	var n: int = state.laid if state.p == Supper.READY else Supper.LAYS if state.p in [Supper.CARRY, Supper.EATS, Supper.TOLD] else 0
	var want := "%d %d" % [n, state.i]
	if _setting.get_meta("for", "") == want:
		return
	_setting.set_meta("for", want)
	for c in _setting.get_children():
		c.queue_free()
	if n > 0:
		_setting.transform = _place(int(state.i))
		_put(SupperModels.laid.bind(n, _cloth()), Vector3.ZERO, false, _setting)


## The middle of a setting on the round table, turned to whoever sits there.
func _place(i: int) -> Transform3D:
	var c: Array = SupperModels.SEATS[i]
	return Transform3D(Basis(Vector3.UP, c[1] + PI), SupperModels.TABLE + (c[0] as Vector3) * 0.40 + Vector3(0, CafeModels.TOP, 0))


## The bowls of those who have eaten, each at its own place.
func _show_bowls(sits: bool) -> void:
	var want := "%s %s %s" % [sits, state.ate, [state.p in [Supper.EATS, Supper.TOLD], Supper.dish(state), state.i]]
	if is_instance_valid(_bowls):
		if _bowls.get_meta("for") == want:
			return
		_bowls.queue_free()
	_bowls = Node3D.new()
	_bowls.set_meta("for", want)
	_root.add_child(_bowls)
	var there := {}
	for a: Array in state.ate:
		there[a[0]] = a[1]
	if state.p in [Supper.EATS, Supper.TOLD]:
		there[Supper.guest(state)] = Supper.dish(state)
	for i in Supper.GUESTS:
		var who: String = state.who[i][0]
		if not there.has(who) or there[who] == "" or not _folk.has(who) or not sits and i == state.i and state.p < Supper.EATS:
			continue
		var at := _place(i).origin
		if sits:
			var c: Array = SupperModels.ROUND[i]
			at = (c[0] as Vector3) + Basis(Vector3.UP, c[1]) * Vector3(0, CafeModels.TOP, 0.52)
		game.look.put_mesh(FoodModels.bowl(there[who]), _bowls, at, false)
	if sits:
		for i in state.lots.size():
			var c: Array = SupperModels.ROUND[Supper.GUESTS + i]
			var of: Array = state.ate[i % state.ate.size()] if not state.ate.is_empty() else []
			if not of.is_empty() and i < 3:
				game.look.put_mesh(FoodModels.bowl(of[1]), _bowls, (c[0] as Vector3) + Basis(Vector3.UP, c[1]) * Vector3(0, CafeModels.TOP, 0.52), false)


func _show_held(half: int) -> void:
	var what: String = state.up[half] if state.p == Supper.COOK else ""
	var was: Node3D = _held.get(half)
	if is_instance_valid(was):
		if was.get_meta("what") == what:
			return
		was.queue_free()
	_held.erase(half)
	if what == "":
		return
	var holds := Node3D.new()
	holds.set_meta("what", what)
	_root.add_child(holds)
	var mesh: Mesh = PlantModels.gift(what)
	var node: MeshInstance3D = game.look.put_mesh(mesh, holds, Vector3.ZERO, false)
	var box := mesh.get_aabb()
	node.scale = Vector3.ONE * (0.38 / maxf(0.08, maxf(box.size.x, maxf(box.size.y, box.size.z))))
	node.position = -box.get_center() * node.scale.x
	_held[half] = holds


# --- In and out -------------------------------------------------------------------------------------------------------------


func began() -> void:
	_lots.clear()
	_own.clear()
	_folk.clear()
	_held.clear()
	_shown = ""
	_said = ""
	_view_was = ""
	_t = 0.0
	_mine = 0.0
	_heard_lead = 0.0
	_told_how = false
	_asked = false
	_paged = false
	_moved = 0.0
	_look = Vector2.ZERO
	_look_to = Vector2.ZERO
	_lot = 1 + randi() % 900000000
	note_from_now()
	_make()
	_root.global_transform = game.shore.global_transform.translated(Vector3(0, UP, 0))
	game.look.show_outside(false)
	game.weather.visible = false
	game.view.environment.background_color = Color("2a2f55")
	_keith = Animal.make(game.look, "keith", 0)
	_root.add_child(_keith)
	_beryl = Animal.make(game.look, "little_penguin", 0)
	_root.add_child(_beryl)
	_beryl.position = Vector3(1.50, 0, 0.75)
	_beryl.rotation.y = -1.9
	game.person.reparent(_root, false)
	game.walker.enter(CafeModels.ENTRY, CafeModels.at, CafeModels.can_walk)
	var coming: Array = game.together.outing.still_coming(Supper.ID)
	var late: bool = not game.together.alongside.at(Supper.ID).is_empty()
	state = Supper.fresh(game.sim, 1 + randi() % 400000000 + (500000000 if late else 0), _lot, late or not coming.is_empty(), game.clock.now())  # The evening with the lower number goes on, so nobody who comes late takes it over.
	_busy = false
	_show()
	game.view.cut()
	_tell()


func _came_in(first: bool) -> void:
	var line: String = words.first if first else words.ours[Supper.evenings(game.sim) % words.ours.size()] if state.look[0] >= 0 else words.again[Supper.evenings(game.sim) % words.again.size()]
	_over("beryl", line)


func _let_go() -> void:
	_give_back()
	if state.get("p", 0) == Supper.SITS and not _paged:
		_leave_page()
	game.person.visible = true
	game.person.action = ""
	game.person.hold_bowl(game.look, null)
	for who: String in _friends:
		if game.together.company.people.has(who):
			var p: PersonModel = game.together.company.people[who].person
			p.action = ""
			p.hold_bowl(game.look, null)


func _forget() -> void:
	super()
	state = {}
	_folk.clear()
	_held.clear()
	_seats = null
	_bowls = null
	_bowl = null
	_setting = null
	_spoon = null
	_steam = null


func _leave_page() -> void:
	_paged = true
	note_pictures()
	var with: Array = _friends.keys().map(func(id_: String) -> String: return game.together.called(id_))
	Outings.leave_page(game.sim, Supper.ID, game.clock.now(), with, [], taken)
	Outings.pages(game.sim)[-1]["came"] = state.ate.filter(func(a: Array) -> bool: return a[2]).map(func(a: Array) -> Array: return [a[0], a[1]])


# --- Who does what ------------------------------------------------------------------------------------------------------------


func _half() -> int:
	return Supper.half_of(state, _lot) if not state.is_empty() else -1


func _leads() -> bool:
	return not state.is_empty() and state.lots[0] == _lot


func _alone() -> bool:
	return Supper.KEITH in state.cooks


## Keith, unless it is he who is hungry.
func _helper() -> String:
	return "beryl" if Supper.guest(state) == "keith" else "keith"


func _called(who: String) -> String:
	return Supper.name_of(who, game.here_sim())


func _name_of_lot(lot: int) -> String:
	if lot == Supper.KEITH:
		return _called(_helper())
	for id_: String in _lots:
		if _lots[id_] == lot:
			return game.together.called(id_)
	return ""


func _what(x: String) -> String:
	var gift := Kitchen.word_for(game.content, x)
	return {"taro": "taro", "ginger": "ginger", "coconut": "coconut", "pandanus": "pandanus", "sea_spinach": "sea spinach", "coast_rosemary": "rosemary"}.get(x, gift)


func _capital(x: String) -> String:
	return Sayings.capital(_what(x))


## I do something, here at once and then on the other phones.
func _act(what: String, x := "") -> void:
	if state.is_empty() or _leaving:
		return
	_mine = 0.0
	if _does(_lot, what, x):
		share({"r": _lot, "a": what, "x": x})


## Whoever it was, this is what comes of it here.
func _does(lot: int, what: String, x := "") -> bool:
	var was: int = state.p
	if not Supper.act(state, lot, what, x):
		return false
	match what:
		"hold":
			sound("place", 0.3, 1.3)
		"put":
			sound("plop", 0.5) if game.sound.has("plop") else sound("pour", 0.3, 1.2)
			if lot == _lot:
				_take_from_home()
			elif on and state.p == Supper.COOK:
				say(words["in"].format({"name": _name_of_lot(lot), "what": _what(state.pot[Supper.half_of(state, lot)])}), 3.0)
		"out":
			if lot == _lot:
				_give_back()
		"stir":
			_spin += TAU * 1.5
			sound("pour", 0.25, 0.8)
		"lay":
			sound("place_clay", 0.4, 1.3)
		"take":
			sound("clink", 0.35, 1.1)
	if state.p != was:
		_enters()
	_show()
	return true


func _enters() -> void:
	_t = 0.0
	game.hud.hush()
	if state.p == Supper.READY:
		_own.clear()  # What went in is eaten.
	if state.p == Supper.TOLD:
		_has_eaten()
	if state.p == Supper.SITS:
		_all_sit()
	if state.p == Supper.COOK:
		_said = ""
		_keith_had = 0


func _has_eaten() -> void:
	var new := Supper.learn(game.sim, state, game.clock.now())
	_over(Supper.guest(state), Supper.says(state))
	var right := Supper.missing(state) == ""
	if right:
		game.sound.play("found")
		game.buzz(0.15)
	var who: Node3D = _folk.get(Supper.guest(state))
	if right and who is PersonModel:
		who.be_glad(3.0)
	if new != "":
		var run := _run
		await pause(5.0)
		if run == _run and on:
			say(words.recipe.format({"dish": Kitchen.about(new).name}), 4.0)
	game.save()


func _all_sit() -> void:
	Supper.done(game.sim, state)
	Outings.did(game.sim, Supper.ID, game.clock.now(), _friends.keys())
	if _leads():
		state.look = Supper.look_of(game.sim)
	_leave_page()
	game.save()
	var run := _run
	await pause(2.5)
	if run != _run or not on:
		return
	if _may_name() and state.look[0] < 0:
		_ask_name()
	else:
		say(words.plate, 4.5)


## It is the home of whoever began that the evenings are kept in, and theirs to name.
func _may_name() -> bool:
	return _leads() and Supper.evenings(game.sim) >= Supper.OURS and state.p == Supper.SITS


func _ask_name() -> void:
	var rows: Array = range(Supper.data.names.size()).map(func(i: int) -> Array: return [Supper.data.names[i], _ask_cloth.bind(i)])
	rows.append([words.not_now if state.look[0] < 0 else words.keep_name, game.hud.close])
	game.hud.open_choice(_quoted("beryl", words.three) if state.look[0] < 0 else words.change, rows, Callable(), "", 2)


func _ask_cloth(called: int) -> void:
	var rows: Array = range(Supper.data.cloths.size()).map(func(i: int) -> Array: return [Supper.data.cloths[i][0], _name_it.bind(called, i)])
	rows.append(["Back", _ask_name])
	game.hud.open_choice(words.cloth, rows, Callable(), "", 2)


func _name_it(called: int, cloth: int) -> void:
	game.hud.close()
	Supper.call_it(game.sim, called, cloth)
	state.look = Supper.look_of(game.sim)
	state.v += 1
	_show()
	_tell()
	game.save()
	sound("place", 0.5)
	_over("beryl", words.called.format({"name": Supper.data.names[called]}))


## What is my own leaves the satchel when it goes into the pot, and comes back if I take it out again.
func _take_from_home() -> void:
	var half := _half()
	if half < 0:
		return
	var x: String = state.pot[half]
	if x not in Supper.shelf(state, half) + Supper.by_cart(game.sim, state, half) and Kitchen.held(game.sim, x) > 0:
		game.sim.give_away(x)
		_own[half] = x


func _give_back() -> void:
	for half: int in _own:
		game.sim.state.bag.gifts[_own[half]] = int(game.sim.state.bag.gifts.get(_own[half], 0)) + 1
		game.sim.dirty = true
	_own.clear()


# --- What comes next ------------------------------------------------------------------------------------------------------------


func next_step() -> Dictionary:
	if _busy or state.is_empty() or _leaving:
		return {}
	var half := _half()
	match int(state.p):
		Supper.OPEN:
			var coming: Array = game.together.outing.still_coming(Supper.ID)
			return {"say": words.wait.format({"name": game.together.called(coming[0])})} if not coming.is_empty() else {"say": words.shelf, "do": _act.bind("begin")}
		Supper.COOK:
			if half < 0:
				return {}
			if state.pot[half] != "":
				return {}
			if state.up[half] == "":
				return {"say": words.shelf, "do": _open_shelf}
			if _alone():
				return {"say": words.put_both, "do": _put_both} if state.up[1 - half] != "" else {}
			return {"say": words.put, "do": _act.bind("put")}
		Supper.READY:
			if state.stir >= Supper.STIRS and state.laid >= Supper.LAYS:
				return {"say": words.carry, "do": _act.bind("take")}
			return {"say": words[_job()], "do": _work.bind(_job())}
		Supper.TOLD:
			if _t < 1.5:
				return {}
			if Supper.missing(state) != "":
				return {"say": words.once_more, "do": _act.bind("again")}
			return _onwards()
	return {}


func also() -> Dictionary:
	if _busy or state.is_empty() or _leaving:
		return {}
	var half := _half()
	match int(state.p):
		Supper.OPEN:
			if not game.together.outing.still_coming(Supper.ID).is_empty():
				return {"say": words.without, "do": _act.bind("begin")}
		Supper.COOK:
			if half < 0:
				return {}
			if state.pot[half] != "":
				return {"say": words.out, "do": _act.bind("out")}
			if _alone() and state.up[1 - half] != "" and state.up[half] != "":
				return {"say": words.shelf, "do": _open_shelf}
			if not _alone() and state.up[half] != "":
				return {"say": words.shelf, "do": _open_shelf}
		Supper.READY:
			var left: Array = ["stir", "lay"].filter(func(j: String) -> bool: return _is_left(j) and j != _job())
			if not left.is_empty():
				return {"say": words[left[0]], "do": _work.bind(left[0])}
		Supper.TOLD:
			if _t >= 1.5 and Supper.missing(state) != "":
				return _onwards()
		Supper.SITS:
			if _may_name() and state.look[0] >= 0 and _t > 6.0:
				return {"say": words.change, "do": _ask_name}
	return {}


func _onwards() -> Dictionary:
	return {"say": words.sit if state.i >= Supper.GUESTS - 1 else words.next, "do": _act.bind("next")}


func _is_left(job: String) -> bool:
	return state.stir < Supper.STIRS if job == "stir" else state.laid < Supper.LAYS


## The first who cooked stirs and the second lays the table, unless that is done. Whoever didn't cook lays it too.
func _job() -> String:
	var mine := "stir" if _half() == 0 or _alone() else "lay"
	return mine if _is_left(mine) else "lay" if mine == "stir" else "stir"


## Alone, whoever has the other half does the other thing meanwhile.
func _work(job: String) -> void:
	_act(job)
	if _alone():
		var other := "lay" if job == "stir" else "stir"
		if _is_left(other):
			_act_for_keith(other)


func _act_for_keith(what: String, x := "") -> void:
	if _does(Supper.KEITH, what, x):
		share({"r": _lot, "k": what, "x": x})


func _put_both() -> void:
	_act("put")
	_act_for_keith("put")


func _open_shelf() -> void:
	if _busy or game.hud.is_open() or _half() < 0:
		return
	var half := _half()
	var rows := []
	for x: String in Supper.shelf(state, half):
		rows.append([words.thing.format({"what": _capital(x), "taste": Supper.taste_of(x)}), _hold.bind(x)])
	for x: String in Supper.by_cart(game.sim, state, half):
		rows.append([words.from_cart.format({"what": _capital(x), "taste": Supper.taste_of(x)}), _hold.bind(x)])
	for x: String in Supper.brought(game.sim, state, half):
		rows.append([words.from_home.format({"what": _what(x), "taste": Supper.taste_of(x)}), _hold.bind(x)])
	var line: String = Supper.wish(state).say
	game.hud.open_choice(_quoted(Supper.guest(state), line), rows, game.hud.close)


func _quoted(who: String, line: String) -> String:
	return line.trim_prefix("~ ") if line.begins_with("~ ") else "%s: “%s”" % [_called(who), line]


func _hold(x: String) -> void:
	game.hud.close()
	_act("hold", x)
	if _alone() and state.up[1 - _half()] == "":
		_keith_holds()


## He holds up one thing after another, as often as he is asked.
func _keith_holds() -> void:
	var half := 1 - _half()
	var on_it: Array = Supper.shelf(state, half)
	_keith_had += 1
	_act_for_keith("hold", on_it[_keith_had % on_it.size()])
	say(words.holds.format({"name": _called(_helper()), "what": _what(state.up[half]), "taste": Supper.taste_of(state.up[half])}), 3.5)


func _ask_other() -> void:
	share({"r": _lot, "other": true})
	sound("tap", 0.4)


# --- Every frame --------------------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not on or not is_instance_valid(_root) or state.is_empty():
		return
	_t += dt
	_mine += dt
	_heard_lead += dt
	note_pictures()
	if _leads():
		_lead()
	elif _heard_lead > 6.0 and not _lots.values().has(state.lots[0]):  # Whoever led has gone without a word.
		_does(state.lots[0], "go")
	if state.p == Supper.COOK and _alone() and _half() >= 0 and state.up[1 - _half()] == "" and state.pot[1 - _half()] == "" and _t > SHY and _said != "" and _mine > 7.0:
		_keith_holds()
	_speak_up()
	var near := 1.0 - exp(-dt * 6.0)
	_spin = lerpf(_spin, 0.0, 1.0 - exp(-dt * 2.2))
	_spoon.rotation.y = _spin
	_steam.visible = state.p in [Supper.READY, Supper.CARRY] or state.p == Supper.EATS
	_steam.scale = Vector3.ONE * (1.0 if game.view.still else 1.0 + 0.05 * sin(_t * 2.1))
	for who: String in _folk:
		if _folk[who] is Animal:
			_folk[who].step(dt)
		else:
			_folk[who].step(dt, false)
			_folk[who].look_at_point(_root.global_transform * (_looks_to(who)), 0.5)
	_keep_staff(dt)
	_stand(game.person, _lot, near)
	for half: int in _held:
		var lot: int = state.cooks[half]
		var at: Vector3 = SupperModels.COOKS[half] + Vector3(0, 1.28 if lot == Supper.KEITH else 1.74, 0.16)
		_held[half].position = at + Vector3(0, 0.0 if game.view.still else 0.015 * sin(_t * 2.0 + half), 0)
		_held[half].visible = lot == Supper.KEITH or lot == _lot or _lots.values().has(lot)
	_again_in -= dt
	if _again_in <= 0.0:
		_tell()


## What only one phone may say: that the bowl has come to the table, and that it is empty.
func _lead() -> void:
	if state.p == Supper.CARRY and _t > WALK:
		_act("there")
	elif state.p == Supper.EATS and _t > MEAL:
		_act("eaten")
	elif state.p == Supper.OPEN and game.together.outing.still_coming(Supper.ID).is_empty() and _t > (4.0 if _friends.size() > 0 else 1.0):
		_act("begin")
	for lot: int in state.lots.duplicate():
		if lot != _lot and not _lots.values().has(lot):
			_act_for(lot, "go")


func _act_for(lot: int, what: String) -> void:
	if _does(lot, what):
		_tell()


func _looks_to(who: String) -> Vector3:
	if state.p == Supper.SITS:
		return Vector3(-0.15, 1.1, 0.5)
	if state.p in [Supper.CARRY, Supper.EATS, Supper.TOLD]:
		return _beside_table() + Vector3(0, 1.1, 0)
	return Vector3(0.1, 1.2, -2.2) if who != Supper.guest(state) else Vector3(0.3, 1.5, 1.6)


## The one who has come says how they are, once Beryl has had her say. Before the first dish, how it is done.
func _speak_up() -> void:
	if state.p != Supper.COOK or _busy or game.hud.is_open():
		return
	var key := "%d %d" % [state.i, state.ate.size()]
	if _said == key or _t < (5.5 if state.i == 0 and state.ate.is_empty() else 1.2):
		return
	_said = key
	_over(Supper.guest(state), Supper.wish(state).say)
	if not _told_how and Supper.evenings(game.sim) == 0:
		_told_how = true
		var run := _run
		await pause(5.5)
		if run == _run and on and state.p == Supper.COOK:
			say(words.how_alone if _alone() else words.how, 6.0)


## Words over whoever says them. What somebody only does has no name to it.
func _over(who: String, line: String) -> void:
	var node := _body(who)
	if line.begins_with("~ ") or not is_instance_valid(node):
		say(line.trim_prefix("~ "), 5.0)
		return
	game.hud.say(line, (2.6 + line.length() * 0.06) * maxf(1.0, Paper.text), _called(who), true, [], _head.bind(who))


func _body(who: String) -> Node3D:
	return _folk.get(who, _beryl if who == "beryl" else _keith if who == "keith" else null)


## Where the bubble points, for as long as they are in here.
func _head(who: String) -> Vector2:
	var node := _body(who) if on else null
	return game.scenes.over(node) if is_instance_valid(node) and node.visible else Vector2.INF


func _keep_staff(dt: float) -> void:
	var busy_: String = _helper() if _alone() and state.p != Supper.SITS else ""
	for who: String in ["keith", "beryl"]:
		var a: Animal = _keith if who == "keith" else _beryl
		a.visible = not _folk.has(who)
		if not a.visible:
			continue
		var at := Vector3(1.35, 0, -0.55) if who == "keith" else Vector3(1.50, 0, 0.75)
		var yaw := -0.5 if who == "keith" else -1.9
		if busy_ == who:
			at = (SupperModels.COOKS[Supper.half_of(state, Supper.KEITH)] as Vector3) + Vector3(0, 0.52, 0.02)
			yaw = 0.0
		if a.position.distance_to(at) > 0.01:
			a.position = at
			a.rotation.y = yaw
		a.step(dt)


# --- Where everybody stands ---------------------------------------------------------------------------------------------------------


func _beside_table() -> Vector3:
	return SupperModels.TABLE + [Vector3(0.55, 0, -0.95), Vector3(0.85, 0, -0.55), Vector3(0.35, 0, -1.0)][state.i]


func _spot(lot: int) -> Transform3D:
	var half := Supper.half_of(state, lot)
	if state.p == Supper.SITS:
		var c: Array = SupperModels.ROUND[Supper.GUESTS + maxi(0, state.lots.find(lot))]
		return _seat_of(c[0], c[1])
	if lot == state.by and state.p in [Supper.CARRY, Supper.EATS, Supper.TOLD]:
		var from := Vector3(1.25, 0, -1.25)
		var to := _beside_table()
		var k := smoothstep(0.0, 1.0, clampf(_t / (WALK - 0.3), 0.0, 1.0)) if state.p == Supper.CARRY else 1.0
		var way := to - from
		var there: Vector3 = SupperModels.TABLE + (SupperModels.SEATS[state.i][0] as Vector3) - to
		return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) if k < 0.97 else atan2(there.x, there.z)), from + way * k)
	if half >= 0:
		return Transform3D(Basis(Vector3.UP, [0.32, -0.32][half]), SupperModels.COOKS[half])
	var others: Array = state.lots.filter(func(l: int) -> bool: return l not in state.cooks)
	return Transform3D(Basis(Vector3.UP, -0.5), SupperModels.HELPS[clampi(others.find(lot), 0, 1)])


func _stand(p: PersonModel, lot: int, _near: float) -> void:
	var size: float = p.scale.x
	var at := _spot(lot)
	p.visible = true
	p.global_transform = _root.global_transform * Transform3D(at.basis.scaled(Vector3.ONE * size), at.origin)
	var half := Supper.half_of(state, lot)
	var carries: bool = state.p == Supper.CARRY and lot == state.by
	p.action = "sit" if state.p == Supper.SITS else "offer" if state.p == Supper.COOK and half >= 0 and state.up[half] != "" else ""
	var bowl: String = Supper.dish(state) if carries else ""
	if p.get_meta("supper", "") != bowl:
		p.set_meta("supper", bowl)
		p.hold_bowl(game.look, FoodModels.bowl(bowl) if bowl != "" else null)
	if state.p == Supper.COOK and half >= 0:
		p.look_at_point(_root.global_transform * ((SupperModels.COOKS[1 - half] as Vector3) + Vector3(0, 1.1, 0.2)) if state.up[1 - half] != "" else _root.global_transform * (SupperModels.TABLE + Vector3(0, 1.1, 0)), 0.4)
	elif lot == state.by and state.p in [Supper.EATS, Supper.TOLD] and _folk.has(Supper.guest(state)):
		p.look_at_point(_folk[Supper.guest(state)].global_position + Vector3(0, 0.9, 0), 0.4)


func beside(who: String, guest: Company.Guest, _dt: float) -> void:
	if not _friends.has(who):
		return
	guest.person.visible = false
	if on and is_instance_valid(_root) and _lots.has(who) and _lots[who] in state.lots:
		_stand(guest.person, _lots[who], 1.0)


# --- The view -------------------------------------------------------------------------------------------------------------------------


func aims(dt: float) -> bool:
	if not is_instance_valid(_root) or state.is_empty():
		return false
	var which := "all" if state.p == Supper.SITS else "table" if state.p in [Supper.CARRY, Supper.EATS, Supper.TOLD] else "cook"
	if which != _view_was:
		if _view_was != "":
			game.view.blink(CloseUp.HOLD, CloseUp.MELT)
		_view_was = which
		_look = Vector2.ZERO
		_look_to = Vector2.ZERO
	_look = _look.lerp(_look_to, 1.0 - exp(-dt * 9.0))
	_writes = move_toward(_writes, float(game.hud.keyboard.call() > 40.0), dt * 2.5)
	var eye: Vector3 = {"all": ALL_FROM, "table": TABLE_FROM, "cook": COOK_FROM}[which]
	var to: Vector3 = {"all": ALL_TO, "table": TABLE_TO, "cook": COOK_TO}[which]
	var way := Basis(Vector3.UP, _look.x) * (to - eye)
	way.y += (_look.y - 0.30 * smoothstep(0.0, 1.0, _writes)) * way.length()
	game.view.put(dt, _root.global_transform * eye, _root.global_transform * (eye + way), 76.0 if which == "all" else 66.0)
	return true


func touched(event: InputEvent) -> void:
	super(event)
	_look_to.x = clampf(_look_to.x, -0.35, 0.35)
	_look_to.y = clampf(_look_to.y, -0.2, 0.2)


func _tap_at(at: Vector2) -> void:
	var near := []
	for who: String in _folk:
		near.append([_folk[who].position + Vector3(0, 0.8 if _folk[who] is PersonModel else 0.3, 0), _touch.bind(who)])
	for who: String in ["keith", "beryl"]:
		var a: Animal = _keith if who == "keith" else _beryl
		if a.visible:
			near.append([a.position + Vector3(0, 0.3, 0), _touch.bind(who)])
	if state.p == Supper.COOK and _half() >= 0:
		near.append([(SupperModels.COOKS[1 - _half()] as Vector3) + Vector3(0, 0.9, 0), _touch_other])
		near.append([SupperModels.POT + Vector3(0, 0.15, 0), _touch_pot])
	elif state.p == Supper.READY:
		near.append([SupperModels.POT + Vector3(0, 0.15, 0), _touch_pot])
		near.append([SupperModels.TABLE + Vector3(0, CafeModels.TOP, 0), _touch_table])
	var best := Callable()
	var least: float = game.REACH * 1.2
	for one: Array in near:
		var gap := gap_in(_root, one[0], at)
		if gap < least and not game.view.is_position_behind(_root.global_transform * (one[0] as Vector3)):
			least = gap
			best = one[1]
	if best.is_valid():
		best.call()


func _touch(who: String) -> void:
	if who == _helper() and _alone() and state.p == Supper.COOK and _half() >= 0 and not _folk.has(who):
		_touch_other()
	elif state.p == Supper.SITS or not _folk.has(who):
		_over(who, Supper.data.people[who].sits)
	elif who == Supper.guest(state):
		_over(who, Supper.says(state) if state.p == Supper.TOLD else Supper.wish(state).say)
	else:
		for a: Array in state.ate:
			if a[0] == who:
				say(words.dish.format({"dish": Kitchen.about(a[1]).name, "who": _called(who)}), 3.5)


## Whoever has the other half is asked to hold up something else.
func _touch_other() -> void:
	if _alone():
		if state.pot[1 - _half()] == "":
			_keith_holds()
	elif state.pot[1 - _half()] == "":
		_ask_other()
		say(words.asked.format({"name": _name_of_lot(state.cooks[1 - _half()])}), 3.0)


func _touch_pot() -> void:
	if state.p == Supper.READY and _is_left("stir"):
		_work("stir")
	elif next_step().has("do") and state.p == Supper.COOK:
		next_step().do.call()


func _touch_table() -> void:
	if state.p == Supper.READY and _is_left("lay"):
		_work("lay")


# --- Friends ----------------------------------------------------------------------------------------------------------------------------


func for_newcomer() -> Dictionary:
	return {}


func _tell() -> void:
	_again_in = SAYS_SO
	if on and not state.is_empty() and not game.together.others().is_empty():
		share({"r": _lot, "s": state} if _leads() else {"r": _lot})


func joined(who: String) -> void:
	_friends[who] = {"s": -1}
	if on:
		sound("clink", 0.3, 1.6)
		_tell()


func left_by(who: String) -> void:
	if not _friends.has(who):
		return
	_friends.erase(who)
	var lot: int = _lots.get(who, -1)
	_lots.erase(who)
	if on and not state.is_empty() and lot in state.lots:
		_does(lot, "go")
	if game.together.company.people.has(who):
		var g: Company.Guest = game.together.company.people[who]
		g.person.action = ""
		g.person.hold_bowl(game.look, null)
		g.person.set_meta("supper", "")
		game.together.company._appear(g)


## Anything may come from another phone.
func heard(who: String, with: Dictionary) -> void:
	if not on or state.is_empty() or not _friends.has(who):
		return
	var lot := Friends.whole(with.get("r"))
	if lot <= 0 or lot == _lot:
		return
	if _lots.get(who, 0) != lot:
		_lots[who] = lot
	if with.has("s"):
		_hear_state(lot, Supper.read(with.s))
	elif Friends.yes(with.get("other")):
		if _half() >= 0 and state.p == Supper.COOK:
			say(words.asks.format({"name": game.together.called(who)}), 4.0)
	elif with.get("a") is String or with.get("k") is String:
		var x: String = with.x if with.get("x") is String else ""
		if with.get("k") is String:
			if with.k in ["hold", "put", "stir", "lay"]:
				_does(Supper.KEITH, with.k, x)
		elif with.a not in ["come", "go"]:
			_does(lot, with.a, x)
	if _leads() and lot not in state.lots and not with.has("s"):
		if Supper.act(state, lot, "come"):
			_show()
			_tell()


## Two who each began an evening become one: the one with the lower number goes on. Otherwise whoever leads is right.
func _hear_state(lot: int, theirs: Dictionary) -> void:
	if theirs.is_empty() or theirs.lots[0] != lot:
		return
	if _leads():
		if theirs.n > state.n:
			if Supper.act(state, lot, "come"):
				_show()
			_tell()
			return
		_give_back()
	elif lot != state.lots[0]:
		return
	elif theirs.v < state.v and _heard_lead < 3.0 and theirs.n == state.n:
		return
	_heard_lead = 0.0
	var was: int = state.p
	var same: bool = theirs.n == state.n
	state = theirs
	if not same or state.p != was:
		if same and state.p in [Supper.TOLD, Supper.SITS]:
			_enters()
		else:
			_t = 0.0
			_said = "" if state.p == Supper.COOK else _said
	_show()
