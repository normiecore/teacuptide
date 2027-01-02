extends Pastime
## Out in the boat from the garden (core/sail_boat.gd). It is let down to the sea beside the crab, and goes to wherever the
## water is touched: round the crab with the oars, and with a sail out to where it is deep, where a line can be let down.
## The view is from further out still, so home is behind the boat all the way. Nothing here runs out or asks for anything.
## Left alone for a while with no line out, the boat drifts a little by itself, and "Row home" is there at any moment. If the crab
## sets off meanwhile, the boat is on a rope and comes along.
## Up to three friends go out together, each with a line of their own (play/boat_company.gd). Whoever goes alone is joined by
## somebody from the island, or by their small crab. Now and then somebody comes up beside the boat (play/boat_visitors.gd).
##
## Everything is reckoned from the crab: `_a` is how far round it the boat is, from straight out to sea, and `_r` how far off.

const Models := preload("res://look/models/home/boat.gd")
const NEAR := 15.5  ## Metres from the middle of the crab,
const ROWS := 27.0  ## as far as somebody rows,
const DEEP := 38.0  ## where it begins to be deep,
const SAILS := 58.0  ## and as far as anybody sails.
const ROUND := 1.35  ## Radians to either side. Behind that is the beach.
const ROWING := 1.5  ## Metres a second,
const SAILING := 3.0
const STROKE := 0.42  ## Strokes a second.
const FROM := 14.5  ## Metres from the eye to the boat.
const WIDER := 6.5  ## And so many more while the whale is there.
const LIFTS := 2.6  ## How far down the view looks while somebody writes, so that the boat stays over the keyboard.
const LOOKS := 1.2  ## How far round one can look, in radians.
const FLIES := 1.0  ## Seconds the float is in the air,
const LANDS := 0.9  ## and a fish on its way to their hands.
const OUT_THERE := 2.2  ## Metres from the boat to the float.
const DRIFTS_AFTER := 25.0
const DRIFTS := 0.35  ## Metres a second, and no oar moves.
const COUNTS := 40.0  ## Seconds out there that make it an outing.
const SAYS := [16.0, 80.0]  ## When whoever came along says something.
const PULLS := 2.0  ## Seconds until whoever came along lends a hand with a net.
const CALLED := {"driftwood": "wood", "fibre": "long grass", "glass": "sea glass", "shells": "shells"}
const HANDS_OFF := 45.0  ## After this long untouched a nudge is only seen.

enum { FREE, CASTING, OUT, LANDING, HELD }

var stage := FREE
var held := {}  ## Who is in their hands: {id, cm, place, light}.
var sea_glow := Vector3.ZERO  ## Where the water shines at night: x, z and how much. main.gd hands it to the sea.
var _who := {}  ## Who is at the other end: {id, cm}.
var _uid := -1
var _thing := {}
var _root: Node3D  ## In the world, not in the home, which rises and falls as the crab breathes.
var _boat: Node3D
var _sail: Node3D
var _oars: Array[Node3D] = []
var _rod: MeshInstance3D
var _line: MeshInstance3D
var _float: MeshInstance3D
var _rings: MeshInstance3D
var _fish: Animal
var _bite := Bite.new(_nudged)
var _hooked := false
var _again := 0.0
var _splash := 9.0
var _bend := 0.0
var _a := 0.0
var _r := NEAR
var _to := Vector2(0.0, NEAR)  ## Where it is going: round and off.
var _speed := 0.0
var _heading := 0.0
var _stroke := 0.0
var _swing := 0.45  ## How far the sail is let out.
var _look := 0.0
var _t := 0.0
var _clock := 0.0
var _idle := 0.0
var _from := Vector3.ZERO
var _pressed := Vector2.ZERO
var _slid := 0.0
var _said_along := false
var _was_deep := false
var company: BoatCompany
var visitors: BoatVisitors
var finds: BoatFinds
var _wants := -1  ## What the boat is going over to, because I touched it.
var _hidden := -1  ## The boat in the garden that isn't to be seen while it is out.
var _quiet := 0.0  ## Seconds since anybody wanted the boat to go anywhere.
var _drifting := false
var _drift_way := 1.0
var _writes := 0.0
var _out_for := 0.0
var _was_with := {}  ## Who was in it too, by the names I know them by.
var _saw := {}
var _helped := ""
var _waits_said := -9.0
var _mate: PersonModel
var _mate_id := ""
var _said := 0
var _pal: SmallCrabFigure


# Rowing over to P. on her crab (core/gladys_near.gd).
const GLADYS_OFF := 28.0  ## Metres from where the boat sets out to the middle of the other crab.
const BERTH := Vector3(6.6, 0.0, 12.2)  ## Where the boat lies to beside her, in the space of her back.
const BOW := Vector3(0.84, 0.45, 0.0)  ## Where P. sits, and the third of three friends.
const ASTERN := Vector3(-0.80, 0.45, 0.0)
const AHEAD := Vector3(0.12, 0.45, 0.04)
const PAL := Vector3(0.95, 0.93, 0.0)  ## Where a small crab stands.
const FOUR := [Vector3(1.14, 1.0, 0.0), Vector3(0.92, 0.94, 0.27), Vector3(0.92, 0.94, -0.27), Vector3(0.62, 0.90, 0.42)]  ## Where the four from the line sit in the bow, Pim in front.
const MORE := 3  ## How many strokes Pim makes it more than there were.
var _gladys: Gladys
var _p: PersonModel
var _has_p := false
var _climbs := false
var _four: Array[Animal] = []
var _counted := 0
var _listens := -1.0  ## Seconds left beside her at most, until Pim has said how many strokes it was. Below 0 before that.


func _init(main: Node) -> void:
	super(main)
	talks = true
	company = BoatCompany.new(self)


func words_of(key: String) -> String:
	return game.content.said.boat[key]


# --- Beginning and ending ---------------------------------------------------------------------------------------------


## Called once somebody stands beside it, and it can go (play/home/boat.gd).
func go_out(thing: Dictionary) -> void:
	_uid = int(thing.uid)
	start()


func began() -> void:
	var with_them := not company.people.is_empty()
	if not with_them or _thing.is_empty():
		_thing = game.here_sim().by_uid(_uid)
	if _thing.is_empty() or not game.here_home().things.has(int(_thing.uid)):
		leave.call_deferred()
		return
	_uid = int(_thing.uid)
	company.get_in()
	if not is_instance_valid(_root):
		_make()
	_hide(true)
	game.walker.stop()
	game.walker._hop.clear()
	game.walker._seated = true  # Off the tiles until they are home again.
	stage = FREE
	_look = 0.0
	_idle = 0.0
	_quiet = 0.0
	_wants = -1
	_out_for = 0.0
	_was_with = {}
	_saw = {}
	note_from_now()
	_helped = ""
	_writes = 0.0
	_seat_now = Vector3.INF
	_said_along = false
	_was_deep = false
	_has_p = false
	_climbs = false
	if not with_them:
		_set_out()
	game.view.blink()
	_look_out()
	sound("splash", 0.6, 0.8)
	sound("creak", 0.5, 0.9)
	game.buzz(0.4)
	company.tell()
	var built := SailBoat.built(_thing)
	if _gladys:
		pass
	elif not _told("boat"):
		say(words_of("first"), 6.0)
	elif built >= SailBoat.SAIL and not _told("boat_sail"):
		say(words_of("sail"), 6.0)
	elif built >= SailBoat.LANTERN and light() == "night" and not _told("boat_night"):
		say(words_of("night"), 6.0)


## Away from the crab, for whoever is the first in it.
func _set_out() -> void:
	company.placed = true
	_a = -0.35
	_r = _nearest() + 1.0
	_to = Vector2(0.15, minf(_nearest() + 5.0, _furthest()))
	_speed = 0.0
	_heading = _abeam()
	if not game.together.in_company() and GladysNear.is_near(game.sim):
		_gladys = Gladys.new()
		_root.add_child(_gladys)
		_gladys.build(game.look)
		_gladys.lie(game.crab, _nearest() + GLADYS_OFF)
		_gladys.step(0.02)
		_a = -0.12
		_r = _nearest() + 4.0
		_to = Vector2(_a, _r)
		_p = FolkModels.make(game.look, "p")
		_root.add_child(_p)
		_p.position = _gladys.foot()
		_p.rotation.y = _gladys.crab.yaw()
		_sit_four()
	elif not game.together.in_company():
		_bring_somebody()


## Whether this was said before. It has been from now on.
func _told(what: String) -> bool:
	var told: Dictionary = Fishing.of(game.sim).told
	var was := told.has(what)
	told[what] = true
	if not was:
		game.sim.dirty = true
	return was


## At any moment: whoever is in their hands goes down the barnacle or back in the sea, and the boat onto its cradle.
func ended() -> void:
	if not held.is_empty() and Fishing.can_go_in(held):
		game.pastimes.named("sea_room").let_in(held.id, held.place, held.light)
	_drop_fish()
	_bite.stop()
	stage = FREE
	look_from = {}
	game.view.further_off = 0.0
	if _out_for > COUNTS and not _gladys:
		Outings.did(game.sim, id, game.clock.now(), _was_with.keys())
		if not _was_with.is_empty() or not taken.is_empty():  # Going out to fish alone leaves none, or the book would be full of it.
			Outings.leave_page(game.sim, id, game.clock.now(), _was_with.values(), _saw.keys(), taken.duplicate())
	_gladys = null
	_p = null
	_four.clear()
	_take_home()
	_send_mate_home()
	if company.people.is_empty():
		_put_back()
	else:
		for node: Node3D in [_rod, _line, _float]:
			node.visible = false
	game.view.blink()
	game.person.action = ""
	game.person.rotation = Vector3.ZERO
	if not game.shore and game.together.my_place() == 0:
		game.walker.enter(game.together.company.free_near(game.walker.tile) if game.together.in_company() else game.walker.tile, game.here_home().tile_middle, game.open_at_home)
	if not game.together.away.on():
		if not Fishing.is_along(game.sim) and Fishing.is_open(game.sim):
			game.pastimes.named("cup").on_foot()
		if game.home.things.has(_uid):
			game.hands.keep_warm(_uid)
	_uid = -1
	if _has_p:
		_has_p = false
		game.islanders._new["p"] = true
		GladysNear.comes_to_tea(game.sim)
		game.save()


## Nobody is out in it any more.
func _put_back() -> void:
	sea_glow = Vector3.ZERO
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_boat = null
	visitors = null
	finds = null
	_oars.clear()
	_hide(false)
	company.placed = false


## The boat in the garden is out of sight for as long as it is at sea. A home that is laid out again meanwhile brings it back.
func _hide(yes: bool) -> void:
	if yes:
		_hidden = int(_thing.uid)
	if _hidden >= 0 and game.here_home().things.has(_hidden) and game.here_home().things[_hidden].visible == yes:
		game.here_home().show_thing(_hidden, not yes)
	if not yes:
		_hidden = -1


## Somebody from the island comes along, or a small crab, in turn.
func _bring_somebody() -> void:
	var n := Outings.times(game.sim, id)
	var could: Array = BoatVisitors.data.aboard.keys().filter(func(who: String) -> bool: return Folk.is_known(game.sim, who) and not Folk.is_aboard(game.sim, who) and Folk.caller(game.sim) != who)
	var c: Dictionary = game.sim.crabs.companion()
	if not could.is_empty() and (n % 2 == 1 or c.is_empty()):
		_mate_id = could[floori(n / 2.0) % could.size()]
		_said = 0
		_mate = FolkModels.make(game.look, _mate_id)
		_root.add_child(_mate)
	elif not c.is_empty():
		_pal = SmallCrabFigure.new()
		_root.add_child(_pal)
		_pal.dress(game.look, c.kind, c.age, str(c.get("shell", "smooth")), int(c.get("glaze", 0)), game.crabs._flower(), c.get("keeps", []), {}, game.crabs.worn_by(c))
		_pal.calm = true
		_pal.pose = "sit"


func _send_mate_home() -> void:
	for node: Node3D in [_mate, _pal]:
		if is_instance_valid(node):
			node.queue_free()
	_mate = null
	_mate_id = ""
	_pal = null


func _with_mate(dt: float) -> void:
	if (_mate or _pal) and company.aboard().size() > 1:  # Their place is taken, and there is somebody to talk to.
		game.view.blink()
		_send_mate_home()
	if _pal:
		_pal.step(dt, _clock, _boat.transform * PAL, _boat.rotation.y + PI * 0.5)
	if _mate == null:
		return
	_mate.action = "sit"
	_mate.global_transform = Transform3D(Basis(Vector3.UP, faces(1)).scaled(Vector3.ONE * _mate.scale.x), _boat.transform * _spots()[1])
	var seen := visitors.sight()
	_mate.look_at_point(seen if seen != Vector3.INF else game.person.face(), 0.4)
	_mate.step(dt, false)
	var lines: Array = BoatVisitors.data.aboard[_mate_id]
	if _said < SAYS.size() and _out_for > SAYS[_said] and stage == FREE:
		say(lines[(_said + floori(Outings.times(game.sim, id) / 2.0)) % lines.size()], 6.0, Folk.name_of(_mate_id, game.sim))
		_mate.talking = 2.5
		_said += 1


func _make() -> void:
	_root = Node3D.new()
	_root.name = "sailing"
	_oars.clear()
	game.add_child(_root)
	_boat = Node3D.new()
	_root.add_child(_boat)
	game.look.put_mesh(Models.afloat("hull", _thing), _boat)
	if SailBoat.built(_thing) >= SailBoat.SAIL:
		_sail = Node3D.new()
		_sail.position = Vector3(Models.MAST.x, 0, 0)
		_boat.add_child(_sail)
		game.look.put_mesh(Models.afloat("sail", _thing), _sail, Vector3(-Models.MAST.x, 0, 0))
	else:
		_sail = null
	for side in 2:
		var oar := Node3D.new()
		_boat.add_child(oar)
		game.look.put_mesh(Models.afloat("oar", _thing), oar, Vector3.ZERO, false)
		_oars.append(oar)
	var strong := Fishing.has(game.sim, "strong")
	_rod = game.look.put_mesh(FishingModels.rod(strong, strong), _root, Vector3.ZERO, false)
	_line = game.look.put_mesh(SeaCupModels.string(), _root, Vector3.ZERO, false)
	_float = game.look.put_mesh(FishingModels.float_(), _root, Vector3.ZERO, false)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 3.2
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/cup_rings.gdshader")
	_rings = bare_mesh(plane, paint, _root)
	visitors = BoatVisitors.new(self)
	_root.add_child(visitors)
	finds = BoatFinds.new(self)
	_root.add_child(finds)


func _drop_fish() -> void:
	held = {}
	if is_instance_valid(_fish):
		_fish.queue_free()
	_fish = null


# --- Where it is ------------------------------------------------------------------------------------------------------


## The light and the crab of whoever lives here.
func light() -> String:
	return game.together.away.light() if game.together.away.on() else game.light_now()


func walks() -> bool:
	return game.here_sim().is_walking() if game.together.away.on() else game.crab_is_moving()


func _nearest() -> float:
	return NEAR + 1.6 * minf(float(game.crab.grown), 4.0)


func _furthest() -> float:
	if _gladys:
		return _nearest() + GLADYS_OFF
	return SAILS if SailBoat.built(_thing) >= SailBoat.SAIL and not walks() else maxf(ROWS, _nearest() + 6.0)


func is_deep() -> bool:
	return _r >= DEEP - 0.5


## The way from the crab to the boat, as an angle in the world.
func _way() -> float:
	return atan2(game.crab.position.x, game.crab.position.z) + _a


static func _towards(angle: float) -> Vector3:
	return Vector3(sin(angle), 0, cos(angle))


func here() -> Vector3:
	return Vector3(game.crab.position.x, 0, game.crab.position.z) + _towards(_way()) * _r


## Side on to whoever looks, whichever way round is nearer.
func _abeam() -> float:
	var way := _way() + PI * 0.5
	return way if absf(wrapf(way - _heading, -PI, PI)) < PI * 0.5 else way + PI


func _go(round_: float, off: float) -> void:
	if stage != FREE:
		return
	var busy := company.fishes()
	if busy != "":
		if _clock - _waits_said > 5.0:
			_waits_said = _clock
			say(words_of("waits").format({"name": Sayings.capital(game.together.called(busy))}), 3.0)
		return
	_look = 0.0
	sound("splash", 0.25, 1.2)
	if company.is_mine():
		_sail_to(round_, off)
	else:
		share({"go": [snappedf(round_, 0.001), snappedf(off, 0.01)]})


## Somebody else aboard touched the water, and I have the helm.
func asked_to_go(who: String, round_: float, off: float) -> void:
	if not on or stage in [CASTING, OUT, LANDING] and _idle < HANDS_OFF or company.fishes(who) != "":
		return
	_sail_to(round_, off)


func _sail_to(round_: float, off: float) -> void:
	_quiet = 0.0
	_drifting = false
	_to = Vector2(clampf(round_, -ROUND, ROUND), clampf(off, _nearest(), _furthest()))
	if game.view.still:  # The next view melts in, and nobody is carried there.
		game.view.blink()
		_a = _to.x
		_r = _to.y
		_heading = _abeam()


func _further() -> void:
	_go(_a * 0.6, DEEP + 8.0)


func _closer() -> void:
	_go(_a * 0.6, _nearest() + 6.0)


## Along the crab to the other side of it.
func _round_it() -> void:
	_go(-0.95 if _to.x > 0.0 else 0.95, minf(_r, ROWS))


func _can_fish() -> bool:
	return SailBoat.built(_thing) >= SailBoat.SAIL and is_deep() and Fishing.is_open(game.sim) and not walks() \
			and (light() != "night" or SailBoat.built(_thing) >= SailBoat.LANTERN)


# --- One line after another -------------------------------------------------------------------------------------------


func _go_to(which: int) -> void:
	stage = which
	_t = 0.0
	company.tell()


func _cast() -> void:
	if stage != FREE or not _can_fish():
		return
	_who = Fishing.plan(game.sim, Fishing.DEEP, 0, light(), game.clock.now(), int(Fishing.of(game.sim).n))
	if company.is_mine():
		_to = Vector2(_a, _r)
	_look = 0.0
	_hooked = false
	_splash = 9.0
	_bite.stop()
	_go_to(CASTING)
	_look_at_line()
	game.sound.effect("rope", 0.9, 0.5)


func _nudged(how_hard: float) -> void:
	_splash = 0.0 if how_hard == 1.0 else 0.55
	if how_hard == 1.0:
		_hooked = true
	if _idle > HANDS_OFF:
		return
	game.buzz(0.3 + 0.7 * how_hard)
	if how_hard == 1.0:
		_again = 0.16
		sound("plop", 0.7, 0.7)
		game.sound.effect("rope", 0.8, 0.5)
	else:
		sound("plop", 0.2, 1.4)


func _pull() -> void:
	_idle = 0.0
	if stage != OUT:
		return
	game.sound.effect("rope", 1.12, 0.45)
	if not _hooked or _who.is_empty():
		_after()
		return
	if _bite.in_time():
		_who = Fishing.quicker(game.sim, _who, Fishing.DEEP, 0, light(), game.clock.now(), int(Fishing.of(game.sim).n))
		game.buzz(0.6)
	held = {"id": _who.id, "cm": _who.cm, "place": Fishing.DEEP, "light": light()}
	_bite.stop()
	_splash = 0.0
	sound("splash", clampf(0.4 + float(held.cm) * 0.003, 0.4, 0.9), 1.1 - minf(0.35, float(held.cm) * 0.002))
	_fish = Animal.make(game.look, held.id)
	_fish.play("run")
	_fish.scale = Vector3.ONE * maxf(float(held.cm) * 0.01, 0.20) / FishKit.UNIT
	_root.add_child(_fish)
	_from = _float.position
	_go_to(LANDING)
	_look_at_catch()


## The great ones are never lifted. They come up beside the boat, and are looked at there.
func _is_great() -> bool:
	return not Fishing.can_go_in(held)


func _show() -> void:
	_go_to(HELD)
	_fish.play("held" if not _is_great() else "go")
	var got := Fishing.caught(game.sim, held, game.clock.now())
	var words: Dictionary = game.words.fishing
	var met_now: bool = int(Wildlife.of(game.sim).lines.get(held.id, -1)) < 0
	var said := Wildlife.line(game.sim, held.id)
	if got.first:
		game.sound.play("arrive")
	elif got.largest and not met_now:
		said = words.largest
	var long := words.long.format({"name": Wildlife.short(held.id, 0), "cm": int(held.cm)}) as String
	say("%s %s" % [said, words.cm.format({"cm": int(held.cm)})] if met_now else "%s %s" % [long, said], 7.0)


func _bring() -> void:
	if stage != HELD or not Fishing.can_go_in(held):
		return
	game.pastimes.named("sea_room").let_in(held.id, held.place, held.light)
	say(game.words.fishing.sea_in, 4.0)
	_drop_fish()
	_after()


func _free() -> void:
	if stage != HELD:
		return
	sound("plop", 0.8, 0.8)
	_drop_fish()
	_splash = 0.0
	_after()


func _after() -> void:
	_bite.stop()
	_go_to(FREE)
	_look_out()


# --- Over to the other crab -------------------------------------------------------------------------------------------


func somebody(who: String) -> Node3D:
	if who in Residents.LINE and not _four.is_empty():
		return _four[Residents.LINE.find(who)]
	return _p if who == "p" and is_instance_valid(_p) else null


## The berth beside her, as how far round and how far off.
func _berth() -> Vector2:
	var at: Vector3 = _gladys.crab.back.to_global(BERTH) - game.crab.position
	return Vector2(wrapf(atan2(at.x, at.z) - atan2(game.crab.position.x, game.crab.position.z), -PI, PI), Vector2(at.x, at.z).length())


func _over() -> void:
	var to := _berth()
	_go(to.x, to.y)


## The four from the line come along in the bow, if they live here. They are told to sit still, and Pim counts.
func _sit_four() -> void:
	_counted = 0
	_listens = -1.0
	_stroke = 0.0
	if not Residents.are_here(game.sim):
		return
	for i in Residents.LINE.size():
		var one := CreatureModels.crablet(game.look, Residents.LINE[i])
		_boat.add_child(one)
		one.position = FOUR[i]
		one.rotation.y = PI * 0.5
		_four.append(one)
	game.story_play.say_all([StoryJobs.words().beside_6.still])


func _count_strokes(dt: float) -> void:
	for one in _four:
		one.step(dt, game.view.still)
	if _listens < 0.0:
		_counted = maxi(1, ceili(_stroke / TAU))
	_listens = maxf(0.0, _listens - dt) if _listens >= 0.0 else -1.0


## Beside her the strokes are added up, before P. climbs in. Returns whether that is over.
func _has_added_up() -> bool:
	if _four.is_empty():
		return true
	if _listens < 0.0:
		_listens = 14.0
		game.story_play.say_all(StoryJobs.words().beside_6.count.map(func(line: String) -> String: return line.format({"n": _counted, "more": _counted + MORE})))
		return false
	return _listens == 0.0 or not game.story_play.is_saying()


func _with_gladys(dt: float) -> void:
	_gladys.step(dt, game.view.still)
	if not _four.is_empty():
		_count_strokes(dt)
	var to := _berth()
	if not _climbs and absf(_r - to.y) < 0.7 and absf(_a - to.x) * _r < 0.9 and not game.close.is_on() and _has_added_up():
		_climbs = true
		_climb_in()
	if _has_p:
		_p.action = "sit"
		_p.global_transform = Transform3D(Basis(Vector3.UP, _boat.rotation.y - PI * 0.5), _boat.transform * BOW)
	elif not _climbs:
		_p.position = _gladys.foot()
		_p.look_at_point(_boat.position + Vector3(0, 1.0, 0), 0.5)
	_p.step(dt, false)


func _climb_in() -> void:
	var words: Dictionary = StoryJobs.words().beside_6
	var from := _p.position
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		if is_instance_valid(_p) and is_instance_valid(_boat):
			_p.position = from.lerp(_boat.transform * BOW, k) + Vector3(0, 0.5 * sin(k * PI), 0), 0.0, 1.0, 1.6 if not game.view.still else 0.1)
	await t.finished
	if not on or not is_instance_valid(_p):
		return
	_has_p = true
	sound("creak", 0.5, 1.0)
	game.islanders._play("p", [words.climbs, words.rowed] + ([words.answered] if GladysNear.has_answered(game.sim) else []), game.hud.close)


func next_step() -> Dictionary:
	if _gladys:
		if _has_p:
			return {"say": StoryJobs.words().beside_6.home, "do": leave} if not game.hud.is_open() and not game.close.is_on() else {}
		return {"say": StoryJobs.words().beside_6.out, "do": _over} if not _climbs and _to.distance_to(_berth()) > 0.3 else {}
	match stage:
		FREE:
			if _can_fish():
				return {"say": words_of("cast"), "do": _cast}
			if is_deep():
				return {"say": words_of("in"), "do": _closer}
			if _furthest() > DEEP and Vector2(_a * _r, _r).distance_to(Vector2(_to.x * _r, _to.y)) < 1.5:
				return {"say": words_of("out"), "do": _further}
			return {"say": words_of("round" if _sail else "row"), "do": _round_it}
		OUT:
			if _bite.in_time():
				return step_of("pull", _pull, {"calls": true})
			return step_of("in", _pull) if _hooked else step_of("reel", _pull)
		HELD:
			return {"say": words_of("keep"), "do": _bring} if Fishing.can_go_in(held) else step_of("free", _free)
	return {}


func also() -> Dictionary:
	if stage == HELD and Fishing.can_go_in(held):
		return step_of("free", _free)
	if stage == FREE and not _gladys:
		if company.wants_hands() != "" and company.wants_hands() != _helped and Fishing.is_open(game.sim):
			return {"say": words_of("net"), "do": _lend_hands}
		if _can_fish():
			return {"say": words_of("in"), "do": _closer}
	return {}


## Nobody lifts a great one alone. Whoever holds the net has caught it too.
func _lend_hands() -> void:
	_helped = company.wants_hands()
	if _helped == "":
		return
	Fishing.caught(game.sim, company.people[_helped].line.fish.merged({"place": Fishing.DEEP, "light": light()}), game.clock.now())
	game.person.play("cheer")
	sound("splash", 0.5, 0.9)
	game.buzz(0.6)
	say(words_of("both"), 5.0)


func cheer() -> void:
	var all: Array = [game.person] if on else []
	for who: String in company.people:
		if game.together.company.people.has(who):
			all.append(game.together.company.people[who].person)
	for person: PersonModel in all:
		person.play("cheer")


# --- Touches ----------------------------------------------------------------------------------------------------------


func touched(event: InputEvent) -> void:
	_idle = 0.0
	if event is InputEventScreenDrag:
		_slid = maxf(_slid, event.position.distance_to(_pressed))
		if _slid > game.TAP_SLIP and stage in [FREE, OUT]:  # A look round.
			_look = clampf(_look - event.relative.x * 0.006, -LOOKS, LOOKS)
	elif event.pressed:
		_pressed = event.position
		_slid = 0.0
	elif not event.canceled and _slid <= game.TAP_SLIP:
		if stage in [FREE, OUT] and not _hooked and not _gladys and _touch_something(event.position):
			return
		if stage == OUT:
			_pull()
		elif stage == FREE:
			_steer(event.position)


## Something floating past, or whoever came up beside the boat. Returns whether the touch was for them.
func _touch_something(at: Vector2) -> bool:
	var n := finds.nearest(at, game.REACH * 1.2)
	if n >= 0:
		_scoop(n)
		return true
	if visitors.is_touched(at):
		share({"t": 1})
		visitors.answer()
		return true
	return false


func _scoop(n: int) -> void:
	if finds.is_full():
		say(words_of("laden_all" if company.aboard().size() > 1 else "laden"), 4.0)
		return
	if not finds.in_reach(n):
		if stage == FREE:
			_wants = n
			var to := finds.place(n)
			_go(to.x, to.y)
		else:
			say(words_of("too_far"), 3.0)
		return
	var what := "u" if not finds.is_net(n) else "p" if finds.holder(n) != "" else "o"
	if what == "p" and finds.holder(n) == "me" and (_mate or _pal or company.aboard().size() > 1):
		game.sound.effect("rope", 1.0, 0.4)  # It takes somebody else.
		if company.aboard().size() > 1:
			say(words_of("two"), 3.0)
		return
	if did(what, n, "me"):
		_wants = -1
		share({what: n})
		game.buzz(0.4)


## Somebody aboard took hold of something, pulled it in or scooped it up.
func did(what: String, n: int, who: String) -> bool:
	if finds == null or not finds.do(what, n, who):
		return false
	match what:
		"o":
			game.sound.effect("rope", 0.9, 0.5)
			sound("splash", 0.3)
			if who != "me" and on:
				say(words_of("pull").format({"name": Sayings.capital(game.together.called(who))}), 4.0)
		"p":
			sound("splash", 0.7, 0.8)
			game.sound.effect("rope", 0.75, 0.5)
			cheer()
		"u": sound("plop", 0.6, 1.1)
	return true


## What floats past, and whoever reaches for it.
func _find(dt: float) -> void:
	for n: int in finds.step(dt):
		if finds.holder(n) != "me":  # They have gone home with it in their hands.
			if finds._there[n].held > BoatFinds.HOLDS + 4.0:
				did("p", n, "me")
		elif did("p", n, "me"):
			share({"p": n})
	for n: int in finds.all():  # Whoever came along pulls as well.
		if finds.is_net(n) and finds.holder(n) == "me" and (_mate or _pal) and finds._there[n].held > PULLS:
			did("p", n, "mate")
	if _wants >= 0 and stage == FREE:
		if _wants not in finds.all():
			_wants = -1
		elif finds.in_reach(_wants):
			_scoop(_wants)
			_wants = -1
	if not finds.all().is_empty() and _out_for > 12.0 and stage == FREE and not _gladys and not _told("boat_finds"):
		say(words_of("finds"), 6.0)


## Everybody has all of it.
func _take_home() -> void:
	if finds == null or finds.got.is_empty():
		return
	var bag: Dictionary = game.sim.state.bag
	var many := {}
	for kind: String in finds.got:
		many[kind] = many.get(kind, 0) + 1
		bag.materials[kind] = int(bag.materials.get(kind, 0)) + 1
		bag.material_sources.get_or_add(kind, game.sim.state.crab.place)
	finds.got.clear()
	game.sim.dirty = true
	say(words_of("brought").format({"things": Content.listed(many.keys().map(func(kind: String) -> String: return CALLED[kind]))}), 6.0)


func _steer(at: Vector2) -> void:
	_wants = -1
	var ray: Vector3 = game.view.project_ray_normal(at)
	var eye: Vector3 = game.view.project_ray_origin(at)
	if ray.y > -0.01:  # The sky, or home on the skyline: in that direction, and nearer.
		_go(_a, _nearest())
		return
	var to: Vector3 = eye + ray * (eye.y / -ray.y) - game.crab.position
	var out := atan2(game.crab.position.x, game.crab.position.z)
	_splash = 0.0
	_ring_at = Vector3(to.x + game.crab.position.x, 0, to.z + game.crab.position.z)
	_go(wrapf(atan2(to.x, to.z) - out, -PI, PI), Vector2(to.x, to.z).length())


var _ring_at := Vector3.ZERO  ## Where the water was touched last.


# --- Where the view is ------------------------------------------------------------------------------------------------


## Counted from the way the crab faces, as every view at home is.
func _yaw() -> float:
	var round_ := lerpf(0.88, 1.08, clampf((_r - _nearest() - 4.0) / 12.0, 0.0, 1.0)) * PI if _gladys else 0.0  # Towards the other crab, over the boat.
	return wrapf(_way() + round_ - game.crab.yaw(), -PI, PI)


func _look_out() -> void:
	look_from = {"at": func() -> Vector3: return here() + Vector3(0, 1.1 - LIFTS * smoothstep(0.0, 1.0, _writes), 0), "yaw": _yaw(), "pitch": 0.34 if not _gladys else 0.24, "distance": FROM, "fov": 56.0, "lift": 2.5}


func _look_at_line() -> void:
	look_from = {"at": func() -> Vector3: return here() + _towards(_way()) * 0.8 + Vector3(0, 1.0, 0), "yaw": _yaw(), "pitch": 0.29, "distance": 8.6, "fov": 54.0, "lift": 0.7}


func _look_at_catch() -> void:
	var great := _is_great()
	look_from = {"at": func() -> Vector3: return _seat() + Vector3(0, 0.62, 0) if not great else here() + _towards(_way()) * 0.9 + Vector3(0, 0.6, 0), "yaw": _yaw() + 0.35, "pitch": 0.20 if not great else 0.34,
		"distance": 4.3 if not great else 3.2 + float(held.cm) * 0.014, "fov": 46.0, "lift": 0.12}


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not on:
		_watch(dt)
		return
	if not is_instance_valid(_root):
		return
	_clock += dt
	_t += dt
	_idle += dt
	_quiet += dt
	_out_for += dt
	_splash += dt
	_hide(true)
	note_pictures()
	if visitors.now != "":
		_saw[visitors.now] = true
	for who: String in company.people:
		if who not in _was_with:
			_was_with[who] = game.together.called(who)
	if _gladys and game.together.in_company():  # A friend has come, and somebody should be at home.
		leave.call_deferred()
		return
	if company.seat_of("me") < 0:  # Two got in at the same moment, and there is one place.
		say(words_of("full"), 4.0)
		leave.call_deferred()
		return
	if walks():
		_to.y = minf(_to.y, _furthest())
		if stage in [CASTING, OUT] and not _hooked:
			_after()
		if not _said_along:
			_said_along = true
			say(words_of("along").format({"Crab": game.sentence_name()}) if not game.together.away.on() else words_of("along_theirs"), 6.0)
	company.tell_on(dt)
	if company.is_mine():
		if not company.people.is_empty() and company.has_lines() or visitors.now != "":
			if _drifting:
				_drifting = false
				_to = Vector2(_a, _r)
		if not company.people.is_empty() and company.fishes() != "" and not _drifting:
			_to = Vector2(_a, _r)
		_drift()
		_move(dt)
		if not _gladys:
			visitors.look_out(dt, _r)
			finds.look_out(dt)
	else:
		_drifting = false
		company.follow(dt)
		if stage == OUT and Vector2((_to.x - _a) * _r, _to.y - _r).length() > 4.0:
			_after()
	visitors.step(dt)
	_float_along(dt)
	_find(dt)
	match stage:
		CASTING: _fly()
		OUT: _wait(dt)
		LANDING: _lift(dt)
		HELD: _hold(dt)
	if _gladys:
		_with_gladys(dt)
	_row(dt)
	_crew(dt)
	_with_mate(dt)
	_draw(dt)
	_writes = move_toward(_writes, float(game.hud.keyboard.call() > 40.0), dt * 1.5)
	game.view.further_off = WIDER * visitors.wide()
	game.view.turn = wrapf(_yaw() - (look_from.yaw if stage != LANDING and stage != HELD else look_from.yaw - 0.35), -PI, PI) + _look
	if is_deep() and not _was_deep:
		_was_deep = true
		if not _told("boat_deep"):
			say(words_of("deep"), 5.0)


## Friends are out in it and I am not: it goes by, with them in it.
func _watch(dt: float) -> void:
	var there: bool = not company.people.is_empty() and game.together.my_place() == 0
	if not there:
		if is_instance_valid(_root) or _hidden >= 0 and game.together.my_place() == 0:
			_put_back()
		return
	if not is_instance_valid(_root):
		_thing = boat_here()
		if _thing.is_empty():
			return
		_make()
		for node: Node3D in [_rod, _line, _float, _rings]:
			node.visible = false
	_clock += dt
	_root.visible = company.follow(dt)
	if not _root.visible:
		return
	_hide(true)
	visitors.step(dt)
	_float_along(dt)
	finds.step(dt)
	_row(dt)


## With nobody touching anything and no line out, it goes on by itself, slowly, one way and then the other.
func _drift() -> void:
	if _quiet < DRIFTS_AFTER or _idle < DRIFTS_AFTER and company.people.is_empty() or stage != FREE or game.view.still or walks() or _gladys or visitors.now != "" or company.has_lines():
		return
	if not _drifting:
		_drifting = true
		_drift_way = 1.0 if randf() < 0.5 else -1.0
	if absf(_a) > 0.8:
		_drift_way = -signf(_a)
	_to = Vector2(_a + _drift_way * 1.2 / _r, _to.y)


func _move(dt: float) -> void:
	var gap := Vector2((_to.x - _a) * _r, _to.y - _r)
	var off := gap.length()
	var top := DRIFTS if _drifting else SAILING if _sail else ROWING
	var want := 0.0
	var way := _abeam()
	if off > 0.4:
		var there := _way()
		var course := _towards(there) * gap.y + _towards(there + PI * 0.5) * gap.x
		way = atan2(course.x, course.z)
		want = minf(top, 0.25 + off * 0.45) * clampf(cos(wrapf(way - _heading, -PI, PI)), 0.12, 1.0)
	_speed = lerpf(_speed, want, 1.0 - exp(-dt * 0.9))
	_heading = lerp_angle(_heading, way, 1.0 - exp(-dt * (0.75 if off > 0.4 else 0.5)))
	if off > 0.05:
		var by := gap / off * minf(off, _speed * dt)
		_a += by.x / _r
		_r += by.y


func _float_along(dt: float) -> void:
	var calm := 0.3 if game.view.still else 1.0
	var up := 0.022 * sin(_clock * 1.15) * calm
	_boat.position = here() + Vector3(0, up + visitors.swell() - Models.WATER, 0)
	var heel := 0.05 * clampf(_speed / SAILING, 0.0, 1.0) if _sail else 0.0
	_boat.rotation = Vector3((0.020 * sin(_clock * 0.8)) * calm, _heading - PI * 0.5, 0)
	_boat.rotate_object_local(Vector3.RIGHT, (0.028 * sin(_clock * 1.05) + heel) * calm)
	if _sail:  # Let out to the side away from whoever looks, so that nobody is behind it.
		var side := 1.0 if _boat.basis.z.dot(_towards(_way())) >= 0.0 else -1.0
		_swing = lerpf(_swing, -side * (0.62 if stage == FREE else 0.95), 1.0 - exp(-dt * 1.6))
		_sail.rotation.y = _swing + 0.03 * sin(_clock * 0.9) * calm
	if light() == "night" and SailBoat.built(_thing) >= SailBoat.LANTERN:
		sea_glow = Vector3(_boat.position.x, _boat.position.z, 0.75)
	else:
		sea_glow = Vector3.ZERO


## The lantern at the stern, for the light on the sea and on the boat: where, and how bright.
func lights() -> Array[Vector4]:
	if not is_instance_valid(_boat) or not _root.visible or SailBoat.built(_thing) < SailBoat.LANTERN:
		return []
	var at: Vector3 = _boat.global_transform * Models.LIGHT
	return [Vector4(at.x, at.y, at.z, 1.1)]


## Whether I have the oars.
func _is_rowing() -> bool:
	return _sail == null and stage == FREE and _mine() == 0


func _mine() -> int:
	return maxi(company.seat_of("me"), 0)


func _is_alone() -> bool:
	return company.people.is_empty()


## Where they sit, in the order they got in. The first has the oars, or the sail.
func _spots() -> Array:
	if _is_alone() and _mate == null:
		return [Models.STERN, Models.BENCH, BOW] if _sail else [Models.BENCH, Models.STERN, BOW]
	return [ASTERN, AHEAD, BOW] if _sail else [Models.BENCH, ASTERN, BOW]  # With room for two hats.


## Turned to the line, their feet need room.
func seat_at(which: int, busy: bool) -> Vector3:
	return _boat.transform * (_spots()[which] as Vector3) - (_towards(_way()) * 0.20 if busy else Vector3.ZERO)


var _seat_now := Vector3.INF  ## In the boat. Whoever gets another place moves over to it.


func _seat() -> Vector3:
	if _seat_now == Vector3.INF:
		return seat_at(_mine(), stage != FREE)
	return _boat.transform * _seat_now


## Which way somebody there looks: ahead at the stern, and the others back at them, a little out to sea.
func faces(which: int) -> float:
	if _sail == null and which == 0:
		return _boat.rotation.y - PI * 0.5
	if _is_alone() and _mate == null:
		return _heading
	return lerp_angle(_heading if (_spots()[which] as Vector3).x < 0.0 else _heading + PI, _way(), 0.5)


func float_by(which: int) -> Vector3:
	return seat_at(which, false) * Vector3(1, 0, 1) + _towards(_way() + BoatLine.SIDE) * BoatLine.OUT


func _row(dt: float) -> void:
	var going := _going()
	if not game.view.still:
		_stroke += dt * TAU * STROKE * going
	for i in 2:
		var side := i * 2.0 - 1.0
		if _sail:  # They lie along the boat.
			_oars[i].transform = Transform3D(Basis(Vector3.UP, side * 0.03), Vector3(0.38, 0.735, side * 0.20))
			continue
		var swing := 0.50 * cos(_stroke) * going
		var dip := lerpf(0.10, 0.34 if sin(_stroke) > 0.0 else 0.02, going * smoothstep(0.0, 0.35, absf(sin(_stroke))))
		var blade := Vector3(sin(swing), -dip, side * cos(swing)).normalized()
		var lock: Vector3 = Models.LOCK * Vector3(1, 1, side)
		_oars[i].transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, -blade)), lock)
	if _sail == null and going > 0.3 and fposmod(_stroke, TAU) < dt * TAU * STROKE * going:
		sound("splash", 0.16, 1.35)


func _going() -> float:
	return 0.0 if _speed < DRIFTS + 0.03 and not _gladys else clampf(_speed / 0.6, 0.0, 1.0)


## Somebody rows, or sits at the stern and steers, or turns to the line.
func _crew(dt: float) -> void:
	var person: PersonModel = game.person
	if person.action not in ["sit"]:
		person.action = "sit"
	var at: Vector3 = _boat.transform.affine_inverse() * seat_at(_mine(), stage != FREE)
	_seat_now = at if _seat_now == Vector3.INF or game.view.still else _seat_now.lerp(at, 1.0 - exp(-dt * 5.0))
	var turn := faces(_mine()) if stage == FREE else _way()
	var was: float = person.global_rotation.y
	person.global_transform = Transform3D(Basis(Vector3.UP, lerp_angle(was, turn, 1.0 - exp(-dt * 6.0))), _seat())
	pose(person, _mine(), stage, stage in [LANDING, HELD] and _is_great())
	var seen := visitors.sight()
	if stage == FREE and seen != Vector3.INF:
		person.look_at_point(seen, 0.4)
	elif stage == FREE and not _is_rowing() and _is_alone() and _mate == null:
		person.look_at_point(here() + _towards(_heading) * 6.0 + Vector3(0, 1.2, 0), 0.4)
	elif stage in [CASTING, OUT]:
		person.look_at_point(_float.position, 0.4)
	elif stage in [LANDING, HELD]:
		person.look_at_point(_fish.position, 0.4)


## Their hands: on the oars, on a rod or under a fish.
func pose(person: PersonModel, which: int, at_what: int, great: bool) -> void:
	var rows := _sail == null and which == 0 and at_what == FREE
	var hands: Array[Vector3] = []
	if rows:
		for oar in _oars:
			hands.append(person.global_transform.affine_inverse() * (_boat.transform * (oar.transform * Vector3(0.36, 0, 0))))
	elif at_what in [CASTING, OUT]:
		hands = [Vector3(-0.03, 0.62, 0.26), Vector3(0.10, 0.72, 0.36)]
	elif at_what in [LANDING, HELD] and not great:
		hands = [Vector3(-0.15, 0.66, 0.38), Vector3(0.15, 0.66, 0.38)]
	if hands.is_empty():
		return
	for i in hands.size():
		person._hand[int(hands[i].x > 0.0) if rows else i] = hands[i]
	if rows:
		person._chest = Vector3(0.16 - 0.20 * sin(_stroke + PI * 0.5) * -_going(), 0, 0)
	person._bend()
	person.rig.show_pose()


func _float_at() -> Vector3:
	return here() + _towards(_way() + 0.35) * OUT_THERE if _is_alone() else float_by(_mine())


func _tip() -> Vector3:
	return _rod.transform * (FishingModels.FAR_TIP if Fishing.has(game.sim, "strong") else FishingModels.TIP)


func _fly() -> void:
	var k := clampf((_t - 0.35) / (FLIES - 0.35), 0.0, 1.0) if not game.view.still else 1.0
	_float.position = _tip().lerp(_float_at(), k) + Vector3(0, 0.9 * sin(k * PI) - 0.35 * (1.0 - k), 0)
	if k >= 1.0:
		_splash = 0.0
		sound("plop", 0.6, 1.1)
		_bite.begin(2.2)
		_go_to(OUT)


func _wait(dt: float) -> void:
	if not _who.is_empty() and not (_hooked and _bite.stage in [Bite.LEAVING, Bite.AWAY]):
		_bite.step(dt)
	elif _hooked:  # On the line, and patient about it.
		_bite._since += dt
		_bite.near = 1.0
		_bite.dip = lerpf(_bite.dip, 0.45 + 0.20 * sin(_clock * 2.6), 1.0 - exp(-dt * 6.0))
		_bite.round += dt * 0.8
	if _again > 0.0:
		_again -= dt
		if _again <= 0.0 and _idle < HANDS_OFF:
			game.buzz(0.8)
	var bob := 0.0 if game.view.still else 0.02 * sin(_clock * 1.7)
	_float.position = _float_at() + Vector3(0, bob - 0.16 * _bite.dip, 0)


## In both hands, side on to whoever looks, or for a great one alongside, with its back out of the water.
func _held_at() -> Vector3:
	if _is_great():
		return here() + _towards(_way()) * (0.95 + float(held.cm) * 0.0012) + Vector3(0, 0.05, 0)
	return _seat() + _towards(_way()) * 0.42 + Vector3(0, 0.74, 0)


func _lift(dt: float) -> void:
	var k := clampf(_t / LANDS, 0.0, 1.0) if not game.view.still else 1.0
	_fish.position = _from.lerp(_held_at(), smoothstep(0.0, 1.0, k)) + Vector3(0, (1.2 if not _is_great() else 0.5) * sin(k * PI), 0)
	_fish.rotation = Vector3(lerpf(-1.0, 0.0, k), _way() + PI * 0.5, 0)
	_fish.step(dt)
	_float.position = _fish.position
	if k >= 1.0:
		if _is_great():
			_splash = 0.0
			sound("splash", 0.8, 0.8)
		_show()


func _hold(dt: float) -> void:
	_fish.position = _held_at() + (Vector3(0, 0.03 * sin(_clock * 1.3), 0) if _is_great() else Vector3.ZERO)
	_fish.rotation = Vector3(0, _way() + PI * 0.5, 0.05 * sin(_clock * 1.4))
	_fish.pace = 1.0
	_fish.step(dt)


## The rod, the line and the rings on the water.
func _draw(dt: float) -> void:
	var fishing := stage in [CASTING, OUT]
	_rod.visible = fishing
	_line.visible = fishing
	_float.visible = fishing
	if fishing:
		var up := 0.55
		if stage == CASTING:
			up = 1.5 if _t < 0.35 else 0.35
		else:
			up = 0.50 - 0.25 * _bite.dip
		_bend = lerpf(_bend, up, 1.0 - exp(-dt * 9.0))
		var hand: Vector3 = game.person.hand(1.0)
		_rod.transform = Transform3D(Basis(Vector3.UP, _way() + (0.35 if _is_alone() else BoatLine.SIDE)) * Basis(Vector3.RIGHT, -_bend + 0.17), hand + _towards(_way()) * 0.06)
		var low := _float.position + Vector3(0, 0.17, 0)
		var line := _tip() - low
		if line.length() > 0.01:
			_line.transform = Transform3D(Basis(Quaternion(Vector3.UP, line.normalized())) * Basis.from_scale(Vector3(0.45, line.length(), 0.45)), low)
	var afloat := float(stage == OUT)
	_rings.visible = stage == OUT or _splash < 1.3
	if not _rings.visible:
		return
	var at := _ring_at if stage == FREE else _float_at() if stage in [CASTING, OUT, LANDING] else _held_at()
	_rings.position = Vector3(at.x, 0.035, at.z)
	_rings.scale = Vector3.ONE * (0.8 if stage == FREE else lerpf(0.7, 1.7, clampf(float(_who.get("cm", 40.0)) / 160.0, 0.0, 1.0)))
	var paint: ShaderMaterial = _rings.material_override
	paint.set_shader_parameter("now", _clock if not game.view.still else 0.0)
	paint.set_shader_parameter("splash", _splash)
	paint.set_shader_parameter("amount", maxf(afloat, clampf(1.3 - _splash, 0.0, 1.0)))
	paint.set_shader_parameter("afloat", afloat)
	var r := lerpf(1.45, 0.42, smoothstep(0.0, 1.0, _bite.near))
	paint.set_shader_parameter("visitor", Vector4(cos(_bite.round) * r, sin(_bite.round) * r, _bite.round, smoothstep(0.05, 0.45, _bite.near) * afloat))


# --- With friends -----------------------------------------------------------------------------------------------------


## The boat in the garden where I am, or nothing.
func boat_here() -> Dictionary:
	for item: Dictionary in game.here_sim().state.home.items:
		if item.get("id") == SailBoat.ID and SailBoat.built(item) > 0:
			return item
	return {}


func is_out() -> bool:
	return not company.people.is_empty()


func can_go() -> String:
	var thing := boat_here()
	if thing.is_empty():
		return words_of("none" if not game.together.away.on() else "none_theirs")
	if game.together.away.on() and not game.together.is_together():
		return words_of("theirs").format({"host": Sayings.capital(game.together.host_name())})
	if not on and not company.has_room():
		return words_of("full")
	if is_out():
		return ""
	var no := SailBoat.stops(thing, light(), walks())
	return words_of(no if no != "walking" or not game.together.away.on() else "walking_theirs").format({"Crab": game.sentence_name()}) if no != "" else ""


func may_join() -> bool:
	return can_go() == ""


func go_to() -> void:
	var why := can_go()
	if why != "":
		game.hud.say(why, 5.0)
		return
	if is_out():
		join("")
		return
	var thing := boat_here()
	game.walker.go(game.here_sim().cells(thing.id, Sim.tile_of(thing), int(thing.turn)), true, func() -> void:
		if not on and may_join() and game.mode in [game.Mode.HOME, game.Mode.VISITING] and not game.hud.is_open():
			_uid = int(thing.uid)
			start())


## It is at sea already. They are aboard as the view melts in.
func join(_who: String) -> void:
	if on or can_go() != "":
		return
	_uid = int(boat_here().uid)
	start()


func visit_began() -> void:
	for who: String in company.people.keys():
		company.went(who)


func joined(who: String) -> void:
	company.came(who)


func left_by(who: String) -> void:
	company.went(who)


func heard(who: String, with: Dictionary) -> void:
	company.heard(who, with)


func beside(who: String, guest: Company.Guest, dt: float) -> void:
	company.beside(who, guest, dt)
