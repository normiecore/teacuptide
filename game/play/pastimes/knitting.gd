extends Pastime
## Knitting: a scarf for the crab, or a garment for anybody. A thumb held down anywhere knits, row after row; let go and the needles rest. Two quick
## touches, or a long hold, and they go on by themselves until the next one. A ball of wool changes the colour. Whatever
## has been knitted is on the crab afterwards, every stripe where it was made. A scarf has the length that was chosen for it,
## which can be changed; a garment has as many rows as its pattern. Rows can be taken back one by one. There can be several
## pieces: play/scarf_tray.gd shows them. There is only the wool that was collected (core/knitted.gd), and the needles rest when a ball is empty.
## Kept: what core/scarves.gd says, and {wool: the ball in use, shown: whether the crab has had its first look at itself}.

const BASKET := Fleece.BASKET
const PART := "knitting"  ## Its turn in core/unfold.gd.
const SETTLED := 20.0  ## Seconds. Not the moment somebody opens their home.
const LONG_HOLD := 4.0  ## Held this long, the needles go on when the thumb is lifted.
const TWICE := 0.38  ## Two touches within this do the same.
const QUICK := 0.28  ## A touch shorter than this is not meant for knitting.
const SHORT := 0.40  ## On the small scarf at the side, a touch asks about it, and one held longer than this knits like anywhere else.
const LAP := 27  ## Rows that can be seen before the rest is in the basket.
const WIDE := 0.50  ## Of the piece on the lap, in the person's own space.
const TALL := 0.034  ## Of one row.
## The way of the knitting from the needles over the shins and into the basket, seen from the side: height and depth.
const WAY := [Vector2(0.785, 0.415), Vector2(0.72, 0.47), Vector2(0.645, 0.52), Vector2(0.56, 0.575), Vector2(0.49, 0.66), Vector2(0.475, 0.75),
	Vector2(0.53, 0.82), Vector2(0.592, 0.87), Vector2(0.60, 0.935), Vector2(0.53, 1.0), Vector2(0.44, 1.03)]
const AGAIN := 0.45  ## Held this long, Undo goes on by itself,
const EACH := 0.13  ## a row every so often.
const BACK := 0.10  ## How much further than a tile from the basket they sit.
const SITS := 0.23  ## How far below its tile somebody sitting on the ground is.

var _scarf: CrabScarf
var _theirs: Variant = null  ## The friend's scarf that is on it now, and null at home. See _friends_scarf.
var _uid := -1
var _phase := ""  ## "knit", "wear" while the crab is given a scarf, or "try" while the one on the needles is only seen on it.
var tray: ScarfTray
var _side_view: ScarfSide
var _shown_side := []  ## What it shows.
var _undone := []  ## The wools of rows taken back, for as long as nothing has been knitted since.
var _pressing := 0.0  ## How long Undo or Redo has been held.
var _cut_off := false  ## The scarf was taken back or finished, so the crab has to be dressed again.
var _down := false
var _held := 0.0
var _own := false  ## The needles go by themselves.
var _since_tap := 9.0
var _began_on := ""  ## What the finger came down on: "", "wool" or "end".
var _was_own := false
var _going := 0.0  ## Eases in and out of knitting, 0 to 1.
var _beat := 0.0  ## How far into this stitch.
var _drop := 0.0  ## A finished row slipping down off the needles, from -1 to 0.
var _time := 0.0
var _mixed := {}  ## Rows begun in another wool: row to [that wool, stitches of it]. Only for the lap.
var _side := Vector3(0, 0, 1)
var _table: Array = []  ## The way in even steps: [point, along, out] at every centimetre.
var _new_rows := 0  ## Since the crab last had it tried on.
var _wear_due := false
var _wear_at := 0.0  ## Not before this time.
var _wear_t := 0.0
var _glad := false

# Only while it is being done.
var _work: Node3D  ## The basket with its balls apart.
var _balls: Array[MeshInstance3D] = []
var _in_basket := []  ## The wool of each.
var _lap: Node3D  ## Needles and knitting, on the person.
var _piece: MultiMeshInstance3D
var _shade: MeshInstance3D
var _shade_rows := -1
var _needles: Array[MeshInstance3D] = []
var _thread: MeshInstance3D
var _laid := false  ## The knitting lies as it should, and need not be put in place again.
var _x := 0.0  ## Where along the row the needles meet.
var _look_in := SETTLED
var _in := ""  ## The home it was counting in.


func _init(main: Node) -> void:
	super(main)
	tray = ScarfTray.new(main, self)
	game.sim.happened.connect(func(kind: String, what: String) -> void:
		if kind == "thanks":
			_say_thanks(what.get_slice("|", 0), what.get_slice("|", 1))
			_say_taught(what.get_slice("|", 2), what.get_slice("|", 1)))


func build() -> void:
	_side_view = ScarfSide.new()
	_side_view.visible = false
	game.hud.add_over(_side_view)


func begin() -> void:
	_undone.clear()
	_wear_due = _wear_due and worn() and not kept().get("shown", false)  # The one it was for may be in another home.
	if _scarf == null or not is_instance_valid(_scarf):
		_scarf = null
		if game.crab.eye(0).distance_to(game.crab.eye(1)) < 0.5:  # Not standing yet, so there is nothing to measure. See step().
			return
		_scarf = CrabScarf.new()
		_scarf.build(game.look, game.crab)
	_put_on()


## The crab wears what there is, and a friend's what it has there.
func _put_on() -> void:
	if _scarf == null:
		return
	_theirs = _friends_scarf()
	_scarf.show_rows(Knitted.read(_theirs) if _theirs is String else Scarves.worn(kept()).get("runs", []))
	_new_rows = 0
	_cut_off = false


## What the crab wears where the player is a guest, in the letters of core/knitted.gd, or null at home.
func _friends_scarf() -> Variant:
	return game.together.away.sim.state.get("giant_scarf", "") if game.together.away.on() else null


## Also at a friend's, where nobody knits.
func step_scarf(dt: float) -> void:
	if is_instance_valid(_scarf):
		_scarf.step(dt, game.view.still)
		if not is_same(_friends_scarf(), _theirs):
			_put_on()


# --- Wool that comes by itself ----------------------------------------------------------------------------------------


## Something to spin has gone into the satchel: {material: rows}. The same number as everywhere, and how far that is with what
## somebody is collecting for.
func came(got: Dictionary) -> void:
	var says: Dictionary = game.words.scarves
	var lines := PackedStringArray()
	for of: String in got:
		if int(got[of]) > 0:
			lines.append(says.came.format({"what": Knitted.material(of).name, "n": int(got[of])}))
	if lines.is_empty():
		return
	var wish := Fleece.wish(game.sim)
	if not wish.is_empty():
		lines.append(says.toward.format({"what": Dressing.short_name(Wardrobe.about(wish.what).name), "have": wish.have, "rows": wish.need}))
	elif not kept().get("told_wool", false):  # Once, or nobody would know what the number is of.
		kept().told_wool = true
		game.nipper.later(says.first_wool)
	game.hud.got("\n".join(lines))


## What there is altogether, for whoever touches the wool in the satchel.
func tell_all() -> String:
	var many := {}
	var k := kept()
	for of: Dictionary in Knitted.materials():
		many[of.id] = Knitted.raw(k, of.id)
	for key: String in Knitted.balls(k):
		many[Knitted.spun_of(key)] += Knitted.ball(k, key)
	many[Fleece.COTTON] += Fleece.in_heads(game.sim)
	var parts := many.keys().filter(func(of: String) -> bool: return many[of] > 0).map(func(of: String) -> String: return "%s %d" % [(Knitted.material(of).name as String).to_lower(), many[of]])
	return Sayings.rows(game.words.scarves.in_all.format({"n": Fleece.have(game.sim), "list": Content.listed(parts, "and")}))


## Somebody has had their present for a while, and has left something for it.
func _say_thanks(of: String, who: String) -> void:
	game.nipper.later((game.words.scarves.thanks as String).format({"name": Sayings.capital(game.dressing.name_of(who)), "what": (Knitted.material(of).name as String).to_lower(), "n": Fleece.THANKS.get(of, 0)}))


## And their pattern with it, the first time.
func _say_taught(id: String, who: String) -> void:
	if id == "":
		return
	var says: Dictionary = game.words.scarves
	tray.taught_now(id)
	game.nipper.later((says.taught as String).format({"name": Sayings.capital(game.dressing.name_of(who)), "what": str(Wardrobe.about(id).name).to_lower(), "says": says.teach[id].says}))


# --- What is kept -----------------------------------------------------------------------------------------------------


func _runs() -> Array:
	return kept().get_or_add("runs", [])


func rows() -> int:
	return Scarves.rows(kept())


## Whether the crab has one on, whichever it is.
func worn() -> bool:
	return not Scarves.worn(kept()).is_empty()


## It is as long as it was meant to be, and waits to be finished.
func is_full() -> bool:
	return Scarves.is_full(kept())


func wool() -> String:
	var now: String = str(kept().get("wool", "ginger"))
	return now if Wardrobe.dyes().has(Knitted.dye_of(now)) and Knitted.is_material(Knitted.spun_of(now)) else "ginger"


## Rows left on the ball in use.
func on_ball() -> int:
	return Knitted.ball(kept(), wool())


## Whether the piece on the needles is a scarf for the crab.
func is_scarf() -> bool:
	return Scarves.is_scarf(kept())


# --- In the garden ----------------------------------------------------------------------------------------------------


func brings() -> String:
	return BASKET if int(game.sim.state.visit.number) >= 3 or Unfold.knows(game.sim, PART) else ""


## Whoever plays on and never rests would never get it, so it has a turn of its own as well.
func _bring_it() -> void:
	if not game.pastimes.unasked or not Unfold.knows(game.sim, PART) or BASKET in Calm.of(game.sim).brought or Fleece.has_basket(game.sim):
		return
	if game.mode == game.Mode.HOME and game.pastimes.now == null and not Rooms.is_inside(game.sim) and not game.walker.is_walking() and not game.hud.is_open() \
			and not game.hud.cloth.open and not game.hands.busy() and not game.close.is_on() and not game.quiet.resting() and not game.nipper.has_something_to_say():
		game.pastimes.bring_now(self)


func idea() -> Dictionary:
	var one := basket()
	if one.get("id") != BASKET:  # He never points at the sewing basket for its wool.
		return {}
	return {"say": "There's always another row in that basket. No hurry about it." if rows() > 0 else "Somebody left a basket of wool. As far as I know, the crab has never had a scarf.",
		"at": game.home.to_global(game.home.rest_of(one).origin)}


## Where they would sit to knit at home.
func basket() -> Dictionary:
	return Fleece.basket(game.sim)


func use(thing: Dictionary) -> bool:
	if thing.id != BASKET:
		return false
	if game.together.away.on():  # Somebody else's.
		return true
	begin_at(thing)
	return true


## At either basket.
func begin_at(thing: Dictionary) -> void:
	var k := kept()
	if Scarves.all(k).is_empty() and Knitted.total(k) == 0 and int(k.get("goal", Scarves.FIRST)) == Scarves.FIRST and not k.has("wears"):  # The first time, it just begins.
		k.goal = Scarves.FIRST
		sit_down(thing)
	else:
		tray.open(int(thing.uid))


## Walks up to the basket and knits.
func sit_down(thing: Dictionary) -> void:
	var tile := Sim.tile_of(thing)
	var d := _best_side(tile)
	var uid := int(thing.uid)
	game.walker.go([tile + d] as Array[Vector2i], false, func() -> void:
		if game.sim.by_uid(uid).is_empty() or Sim.tile_of(game.sim.by_uid(uid)) != tile or game.mode != game.Mode.HOME or game.hud.is_open():
			return
		_uid = uid
		_side = Vector3(d.x, 0, d.y)
		_phase = "knit"
		start())


# --- The scarf on the crab ----------------------------------------------------------------------------------------------


## How far a touch is from the turns round its eyes, if they can be seen. The ends and the tail are too long to answer.
func gap_to_worn(at: Vector2) -> float:
	if _scarf == null or not is_instance_valid(_scarf) or not _scarf.is_worn() or game.together.away.on():
		return INF
	var eye: Vector3 = game.view.global_position
	var least := INF
	for i in range(0, _scarf.way.size(), 3):
		var p: Vector3 = _scarf.way[i]
		if p.y < 0.75 or p.z < -1.2:
			continue
		var world: Vector3 = _scarf.to_global(_scarf.now(i))
		if game.view.is_position_behind(world):
			continue
		var gap: float = game.screen_gap(world, at)
		if gap < least and game.ashore.crab_along(eye, eye.direction_to(world)) > eye.distance_to(world) - 0.7 and not game.home.covers(eye, world):
			least = gap
	return least


## A touch on what it wears asks what to do with it. A present held out goes first, and so does an eye.
func tap_worn(at: Vector2) -> bool:
	if gap_to_worn(at) > _thick_on_screen() or game.travel.eye_gap(at) < 26.0 or game.nipper.idea.get("id", "") == "give" and game.ideas_on:
		return false
	game.sound.play("tap")
	tray.open(-1, Scarves.id_of(Scarves.worn(kept())))
	return true


## Half the height of the band on the screen, and never less than a thumb needs.
func _thick_on_screen() -> float:
	var middle_: Vector3 = _scarf.to_global(_scarf.middle)
	return maxf(16.0, game.screen_gap(middle_ + game.view.global_basis.y * CrabScarf.WIDE * 0.5, game.view.unproject_position(middle_)))


## Only at home. Ashore a touch on the crab is about going home, whatever it wears (play/ashore.gd).
func tap_home(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	return tap_worn(at)


## Which side of the basket to sit on: free, with the home behind and nothing tall before.
func _best_side(tile: Vector2i) -> Vector2i:
	var best := Vector2i(0, -1)
	var most := -INF
	var level: String = game.sim.terrace_of(tile)
	var r: Rect2i = Content.TERRACE_RECTS.get(level, Content.TERRACE_RECTS.terrace_1)
	var middle := Vector2(r.get_center()) - Vector2(tile) - Vector2(0.5, 0.5)
	for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
		var seat := tile + d
		if game.sim.terrace_of(seat) != level:
			continue
		var score := 0.35 * Vector2(d).dot(middle) + (0.8 if d == Vector2i(0, -1) else 0.0)
		if not game.open_at_home(seat) or not game.home.can_cross(tile, d):
			score -= 50.0
		if not game.open_at_home(tile - d) and r.has_point(tile - d):
			score -= 1.5
		if score > most:
			most = score
			best = d
	return best


# --- Beginning and ending ---------------------------------------------------------------------------------------------


func began() -> void:
	if _phase == "wear":
		_begin_wearing()
		return
	_undone.clear()
	_shown_side = []
	if on_ball() <= 0:
		var there := Knitted.next_ball(kept(), wool())
		if there != "":
			kept().wool = there
	_down = false
	_own = false
	_held = 0.0
	_since_tap = 9.0
	_going = 0.0
	_drop = 0.0
	_mixed.clear()
	var home: Home = game.home
	var node: Node3D = home.things[_uid]
	var turned := atan2(-_side.x, -_side.z)  # The way they face, over the basket.
	var seat: Vector3 = home.tile_middle(Sim.tile_of(game.sim.by_uid(_uid)) + Vector2i(roundi(_side.x), roundi(_side.z)))
	game.walker.take_seat(Transform3D(Basis(Vector3.UP, turned), seat + _side * BACK - Vector3(0, SITS, 0)), "floor")
	home.hold(_uid, true)
	home.rising[_uid] = true
	home.show_thing(_uid, false)
	_set_out(node.position, node.rotation.y, turned)
	# From before them, because it is their hands that knit.
	var way: Array = game.close.clearest(_eye_on(), turned + 0.16 + game.crab.yaw(), 0.33, 3.2)
	look_from = {"at": _eye_on, "yaw": wrapf(way[0] - game.crab.yaw(), -PI, PI), "pitch": way[1], "distance": 3.2, "fov": 40.0, "lift": 0.0, "keeps": [_uid]}
	if not kept().get("told", false):
		kept().told = true
		say("Hold anywhere and they knit. Let go and they rest. Any wool you fancy.", 7.0, "Nipper")


func _eye_on() -> Vector3:
	return game.person.global_transform * Vector3(0.0, 0.67, 0.42)


## Everything for the hands, where the basket stands.
func _set_out(at: Vector3, from_yaw: float, to_yaw: float) -> void:
	var look: Look = game.look
	_work = Node3D.new()
	game.home.add_child(_work)
	_work.position = at
	_work.rotation.y = from_yaw
	if game.view.still:
		_work.rotation.y = to_yaw
	else:
		_work.create_tween().tween_property(_work, "rotation:y", from_yaw + wrapf(to_yaw - from_yaw, -PI, PI), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	look.put_mesh(KnittingModels.get_mesh("basket"), _work)
	_balls.clear()
	_lay_balls()
	_lap = Node3D.new()
	game.person.add_child(_lap)
	_needles.clear()
	for i in 2:
		_needles.append(look.put_mesh(KnittingModels.get_mesh("needle"), _lap))
	_piece = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = KnittingModels.get_mesh("stitch")
	many.instance_count = (LAP + 1) * KnittingModels.ACROSS
	many.custom_aabb = AABB(Vector3(-0.4, 0.2, 0.2), Vector3(0.8, 0.8, 0.9))
	_piece.multimesh = many
	_piece.material_override = KnittingModels.matt(look)
	_piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lap.add_child(_piece)
	_shade = look.put_mesh(ArrayMesh.new(), _lap)
	_shade.material_override = _piece.material_override
	_shade_rows = -1
	_thread = look.put_mesh(ArrayMesh.new(), _lap, Vector3.ZERO, false)
	_measure_way()
	_laid = false
	_x = _meets()
	_lay_stitches()


## The wool there is, as much of it as the basket holds, with the ball in use among it. The rest is on the tray.
func _lay_balls() -> void:
	for ball in _balls:
		ball.queue_free()
	_balls.clear()
	var there := Knitted.balls(kept())
	if there.size() > KnittingModels.LIES.size() and there.find(wool()) >= KnittingModels.LIES.size():
		there.erase(wool())
		there.push_front(wool())
	_in_basket = there.slice(0, KnittingModels.LIES.size())
	for i in _in_basket.size():
		var ball: MeshInstance3D = game.look.put_mesh(KnittingModels.ball_of(_in_basket[i], i), _work, KnittingModels.LIES[i], false)
		ball.scale = Vector3.ONE * _size_of(_in_basket[i])
		_balls.append(ball)


## A ball gets smaller as it is used up.
func _size_of(key: String) -> float:
	return clampf(0.55 + 0.45 * pow(Knitted.ball(kept(), key) / 60.0, 0.5), 0.55, 1.05)


func ended() -> void:
	_side_view.visible = false
	if _phase in ["wear", "try"]:
		_end_wearing()
		return
	_down = false
	_own = false
	var home: Home = game.home
	home.rising.erase(_uid)
	home.hold(_uid, false)
	if home.things.has(_uid):
		home.show_thing(_uid, true)
	for node: Node3D in [_work, _lap]:
		if node and is_instance_valid(node):
			node.queue_free()
	_work = null
	_lap = null
	_balls.clear()
	_in_basket.clear()
	_needles.clear()
	game.walker.stop()
	if (_new_rows > 0 or _cut_off) and is_scarf():
		if worn() and not kept().get("shown", false):
			_wear_due = true  # It is put round it in step(), if somebody is there to see.
		else:
			_put_on()
	_phase = ""
	game.sim.dirty = true


# --- Touches ----------------------------------------------------------------------------------------------------------


## A thumb that stays down.
func trail() -> Dictionary:
	return {"id": "knitting", "path": across([[0.5, 0.60]])} if _phase == "knit" and not _own and not is_full() else {}


func next_step() -> Dictionary:
	if _phase == "try":
		return step_of("wear", wear_this) if not Scarves.is_worn(kept(), kept()) else {}
	if _phase != "knit":
		return {}
	if is_full():
		return step_of("finish", finish, {"calls": true})
	if on_ball() <= 0:
		return _next_wool()
	return step_of("rest", func() -> void: _own = false) if _own else step_of("knit", func() -> void: _own = true)


## The ball is empty: another, or more to be spun, or a word about where wool is.
func _next_wool() -> Dictionary:
	var there := Knitted.next_ball(kept(), wool())
	if there != "":
		return step_of("ball", func() -> void: _take(there))
	for of: String in Knitted.open_materials(kept()):
		if Fleece.raw(game.sim, of) > 0:
			return step_of("spin", func() -> void:
				var basket_uid := _uid
				leave()
				tray.open(basket_uid, "raw:" + of))
	return step_of("lay_by", func() -> void:
		leave()
		_wear_at = game.time() + 7.0  # It is put on the crab once that can have been read.
		game.hud.say(game.words.scarves.find_wool, 7.0))


## After a look at it on the crab, back to the needles.
func back() -> void:
	if _phase == "try":
		_back_to_knitting()
	else:
		leave()


func way_out() -> String:
	return game.words.what_next.knitting.back if _phase == "try" else super()


func touched(event: InputEvent) -> void:
	if _phase == "try":
		return
	if _phase == "wear":
		if event is InputEventScreenTouch and event.pressed and _wear_t > 2.0:
			leave()
		return
	if not event is InputEventScreenTouch:
		return
	if event.pressed:
		_down = true
		_held = 0.0
		_was_own = _own
		_began_on = _side_view.at(event.position) if _side_view.visible else ""
		_side_view.pressed = _began_on
		_pressing = 0.0
		var ball := _ball_at(event.position) if _began_on == "" else -1
		if _began_on in ["undo", "redo"]:
			_own = false
			_step_back(_began_on)
		elif _began_on == "whole":
			pass
		elif ball >= 0:
			_began_on = "wool"
			_take(_in_basket[ball])
		elif _end_gap(event.position) < 30.0:
			_began_on = "end"
		if _began_on == "":
			_own = false
	else:
		_down = false
		_side_view.pressed = ""
		if event.canceled:
			return
		if _began_on == "whole":
			if _held <= SHORT and _side_view.at(event.position) == "whole":
				_ask()
			return
		if _began_on in ["undo", "redo"]:
			return
		if _began_on == "" and _held < QUICK:
			if _since_tap < TWICE and not _was_own and not is_full():
				_own = true
			_since_tap = 0.0 if not _was_own else 9.0
		elif _began_on == "end" and _held < QUICK:
			_ask()
		elif _held > LONG_HOLD and not is_full():
			_own = true


func _ball_at(at: Vector2) -> int:
	var best := -1
	var near := 40.0
	for i in _balls.size():
		var gap: float = game.screen_gap(_balls[i].global_position, at)
		if gap < near and _balls[i].visible:  # One that is used up isn't there to be touched.
			near = gap
			best = i
	return best


func _end_gap(at: Vector2) -> float:
	return game.screen_gap(_work.global_transform * KnittingModels.END_AT, at)


## Another ball of wool, from this stitch on.
func _take(to: String) -> void:
	if to == wool():
		return
	if _stitches() > 0 and not _mixed.has(rows()):
		_mixed[rows()] = [wool(), _stitches()]
	kept().wool = to
	game.hud.say(Sayings.capital(tray._wool_name(to, true)) + ".", 2.0)  # Two colours can look alike to somebody.
	if to not in _in_basket and _work != null:
		_lay_balls()
	_laid = false
	game.sim.dirty = true
	sound("cloth", 0.35, 1.25)


# --- The whole scarf ----------------------------------------------------------------------------------------------------


## A row back, or one of those put back.
func _step_back(what: String) -> void:
	var mine := kept()
	if what == "redo":
		if _undone.is_empty() or not Knitted.knit_row(mine, _undone[-1]):
			return
		mine.stitches = 0
		_undone.pop_back()
		_new_rows += 1
		_drop = -1.0
	elif _stitches() > 0:  # First what there is of this row.
		mine.stitches = 0
		_mixed.erase(rows())
	else:
		var of := Knitted.take_back(mine)
		if of == "":
			return
		if of not in _in_basket and _in_basket.size() < KnittingModels.LIES.size():
			_lay_balls()
		_undone.append(of)
		_mixed.erase(rows())
		_drop = 0.6
	mine.done = false
	_beat = 0.0
	_cut_off = true
	_laid = false
	_shade_rows = -1
	sound("cloth", 0.3, 1.35 if what == "undo" else 1.15)
	game.sim.dirty = true


## Everything that can be done with the scarf on the needles, in one place.
func _ask() -> void:
	_own = false
	if not is_scarf():  # It has as many rows as its pattern, and is finished once they are all there.
		game.sound.play("tap")
		say(tell(kept()), 5.0)
		return
	var says: Dictionary = game.words.scarves
	var crab: String = game.crab_name()
	var hud: Hud = game.hud
	var parts := []
	if rows() > 0:
		parts.append([says.finish, func() -> void:
			hud.close()
			finish()])
		parts.append([says.see.format({"crab": crab}), func() -> void:
			hud.close()
			_try_on()])
	parts.append([says.length, func() -> void: ask_length(func(goal: int) -> void:
		kept().goal = goal
		kept().done = false
		game.sim.dirty = true)])
	if worn():
		parts.append([says.off_who.format({"crab": crab}), func() -> void:
			hud.close()
			take_off()])
	game.sound.play("tap")
	hud.open_choice(tell(kept()), parts, hud.close)


## How far a scarf is, in words.
func tell(piece: Dictionary) -> String:
	var says: Dictionary = game.words.scarves
	var about := {"rows": Scarves.rows(piece), "goal": Scarves.goal(piece)}
	if piece.get("done", false):
		return Sayings.rows(says.tell_done.format(about))
	if about.goal == 0:
		return Sayings.rows(says.tell_open.format(about))
	if Scarves.is_full(piece):
		return says.tell_full.format(about)
	var n := Scarves.minutes(Scarves.left(piece))
	about.time = says.minute if n == 1 else says.minutes.format({"n": n})
	return says.tell_left.format(about)


## The lengths there are, but none shorter than what is knitted already.
func ask_length(then: Callable, least := -1) -> void:
	var says: Dictionary = game.words.scarves
	var hud: Hud = game.hud
	var options := []
	for size_: Array in Scarves.SIZES:
		if int(size_[1]) > (rows() if least < 0 else least):
			options.append([says[size_[0]].format({"rows": size_[1], "n": Scarves.minutes(size_[1])}), func() -> void:
				hud.close()
				then.call(int(size_[1]))])
	options.append([says.open, func() -> void:
		hud.close()
		then.call(0)])
	hud.open_choice(says.how_long, options, hud.close)


## Off the needles and round the crab.
func finish() -> void:
	if rows() == 0:
		return
	var mine := kept()
	if not is_scarf():
		_finish_garment()
		return
	var opened := Knitted.count(mine, mine)
	mine.done = true
	mine.stitches = 0
	leave()
	dress(Scarves.id_of(mine))
	if not opened.is_empty():
		game.nipper.later(tell_opened(opened))


## Off the needles and onto the tray, where it can be put on or given to somebody.
func _finish_garment() -> void:
	var made := Knitted.finish(game.sim, kept(), game.clock.now())
	if made.is_empty():
		return
	leave()
	game.sound.shimmer(1.4)
	game.buzz(0.4)
	var item: Dictionary = made.item
	tray.open_at("%s:%d" % ["blanket" if item.id == Blankets.ID else "garment", int(item.uid)], made.opened)
	var line: String = game.words.scarves.is_made.format({"what": Wardrobe.about(item.id).name, "rows": Scarves.rows(item)})
	say((line + " " + tell_opened(made.opened)).strip_edges(), 8.0)
	game.save()


## What a finished piece has opened, and for a new wool where it turns up.
func tell_opened(opened: Array) -> String:
	var says: Dictionary = game.words.scarves
	var out := PackedStringArray()
	for step: Dictionary in opened:
		if step.kind == "pattern":
			out.append(says.opens.format({"what": Wardrobe.about(step.id).name}))
		else:
			out.append(says.opens_wool.format({"what": Knitted.material(step.id).name, "where": Knitted.material(step.id).where}))
	return " ".join(out)


## This one goes on the crab, with a look at it if there is time for that.
func dress(id: int) -> void:
	Scarves.wear(kept(), id)
	game.sim.dirty = true
	_wear_due = false
	if game.mode == game.Mode.HOME and not game.pastimes.is_on():
		_phase = "wear"
		start()
	else:
		_put_on()
		say(game.words.scarves.told_on, 3.0, "Nipper")


func take_off() -> void:
	Scarves.take_off(kept())
	_put_on()
	sound("cloth", 0.5)
	say(game.words.scarves.told_off, 4.0, "Nipper")
	game.sim.dirty = true


# --- Knitting ---------------------------------------------------------------------------------------------------------


func _stitches() -> int:
	return clampi(int(kept().get("stitches", 0)), 0, KnittingModels.ACROSS - 1)


func step(dt: float) -> void:
	if _scarf == null:
		begin()
	else:
		step_scarf(dt)
	if _wear_due and not on:
		_try_wearing()
	if not on:
		if _in != game.sim.state.save_id:
			_in = game.sim.state.save_id
			_look_in = SETTLED
		_look_in -= dt
		if _look_in <= 0.0:
			_look_in = 1.0
			_bring_it()
		return
	_time += dt
	if _phase in ["wear", "try"]:
		_wear(dt)
		return
	_show_side()
	if _down and _began_on in ["undo", "redo"]:
		_pressing += dt
		if _pressing > AGAIN:
			_pressing -= EACH
			_step_back(_began_on)
	if _down:
		_held += dt
	_since_tap += dt
	if not game.walker.is_seated() or _lap == null:
		return
	var knits: bool = (_down and (_began_on in ["", "wool"] and _held > 0.10 or _began_on == "whole" and _held > SHORT) or _own) and not is_full() and on_ball() > 0 and not game.hud.is_open() and game.person.action == "floor"
	_going = move_toward(_going, float(knits), dt * 3.0)
	if _going > 0.0:
		_beat += dt * Scarves.PACE * smoothstep(0.0, 1.0, _going)
		while _beat >= 1.0:
			_beat -= 1.0
			_stitch()
	(_piece.material_override as ShaderMaterial).set_shader_parameter("lamps", game.look._lamps_sent)
	_drop = lerpf(_drop, 0.0, 1.0 - exp(-dt * 9.0))
	_x = lerpf(_x, _meets(), 1.0 - exp(-dt * 7.0))
	_hold_needles()
	if _going > 0.0 or absf(_drop) > 0.002 or not _laid:  # At rest there is nothing to move.
		_laid = _going <= 0.0 and absf(_drop) <= 0.002
		_lay_stitches()
	_draw_thread()
	for i in _balls.size():
		var chosen: bool = _in_basket[i] == wool()
		_balls[i].visible = Knitted.ball(kept(), _in_basket[i]) > 0
		var up: float = KnittingModels.LIES[i].y + (0.055 if chosen else 0.0)
		_balls[i].position.y = lerpf(_balls[i].position.y, up, 1.0 - exp(-dt * 6.0))
		if chosen and not game.view.still:
			_balls[i].rotate_object_local(Vector3(0.3, 1.0, 0.2).normalized(), dt * 0.7 * _going)
			_balls[i].position.x = KnittingModels.LIES[i].x + 0.006 * sin(_time * 2.3) * _going


## One stitch goes from one needle to the other.
func _stitch() -> void:
	var mine := kept()
	if is_full():
		return
	_undone.clear()
	var done := _stitches() + 1
	var tone: float = 1.0 + 0.05 * (done % 2) + randf_range(-0.02, 0.02)
	if game.sound.has("needles"):
		sound("needles", 0.35, tone)
	else:
		sound("tap", 0.10, tone * 1.7)
	if done < KnittingModels.ACROSS:
		mine.stitches = done
		return
	mine.stitches = 0
	if not Knitted.knit_row(mine, wool()):
		_own = false
		return
	var ball := _in_basket.find(wool())
	if ball >= 0:
		_balls[ball].scale = Vector3.ONE * _size_of(wool())
	if is_full():
		_own = false
		say(game.words.scarves.told_full if is_scarf() else game.words.scarves.told_blanket if mine.get("what") == Blankets.ID else game.words.scarves.told_all, 6.0, "Nipper")
	elif on_ball() <= 0:
		_own = false
		game.sound.effect("cloth", 1.4, 0.5)
		say(_used_up(), 5.0)
	_new_rows += 1
	_laid = false
	_drop = -1.0
	if _new_rows % 6 == 0:
		game.sim.dirty = true


## What to say when a ball has come to its end, which depends on what else there is.
func _used_up() -> String:
	var says: Dictionary = game.words.scarves
	if Knitted.next_ball(kept(), wool()) != "":
		return says.ball_empty
	if Knitted.open_materials(kept()).any(func(of: String) -> bool: return Fleece.raw(game.sim, of) > 0):
		return says.loose_left
	return Sayings.rows(says.all_empty.format({"n": Scarves.left(kept())})) if Scarves.left(kept()) > 0 else says.none_left


## What stands beside the knitting is only drawn again when it has changed.
func _show_side() -> void:
	var says: Dictionary = game.words.scarves
	var out: Control = game.pastimes._button
	_side_view.visible = not game.hud.is_open()
	var now := [rows(), Scarves.goal(kept()), wool(), _stitches() > 0 or rows() > 0, not _undone.is_empty(), Paper.text, _side_view.pressed, out.position, _side_view.size, _runs().size(), kept().get("what", "")]
	var tags := _tags()
	if tags != _side_view.tags:  # They move with the view, which the picture beside it doesn't.
		_side_view.tags = tags
		_side_view.queue_redraw()
	if now == _shown_side:
		return
	_shown_side = now
	var left := Scarves.left(kept())
	_side_view.low = out.position + out.size * 0.5
	_side_view.top = game.hud._safe.x + 58.0
	_side_view.undo_on = now[3]
	_side_view.redo_on = now[4]
	_side_view.words = says
	_side_view.number = str(left if left > 0 else rows())
	_side_view.says = says.to_go if left > 0 else says.is_full if left == 0 else says.so_far
	_side_view.time = says["min"].format({"n": Scarves.minutes(left)}) if left > 0 else ""
	_side_view.show_piece(kept(), wool())


## How many rows are left on each ball, over it.
func _tags() -> Array:
	var out := []
	for i in _balls.size():
		var at: Vector3 = _balls[i].global_position + Vector3(0, 0.02, 0)
		if _balls[i].visible and not game.view.is_position_behind(at):
			out.append([(game.view.unproject_position(at) + Vector2(0, 5)).round(), Knitted.ball(kept(), _in_basket[i]), _in_basket[i] == wool()])
	return out


## Rows go there and back, so every other one is made from the other side.
func _place_in_row(i: int, row: int) -> int:
	return i if row % 2 == 0 else KnittingModels.ACROSS - 1 - i


func _across(i: float) -> float:
	return ((i + 0.5) / KnittingModels.ACROSS - 0.5) * WIDE


func _meets() -> float:
	var row := rows()
	return _across(_place_in_row(_stitches(), row))


func _measure_way() -> void:
	_table.clear()
	var c := Curve2D.new()
	for i in WAY.size():
		var pull: Vector2 = (WAY[mini(i + 1, WAY.size() - 1)] - WAY[maxi(i - 1, 0)]) / 6.0
		c.add_point(WAY[i], -pull, pull)
	c.bake_interval = 0.005
	for i in ceili((LAP + 2) * TALL / 0.01) + 2:
		var a := c.sample_baked(i * 0.01)
		var b := c.sample_baked(i * 0.01 + 0.01)
		var along := Vector3(0, b.x - a.x, b.y - a.y)
		along = along.normalized() if along.length() > 0.001 else Vector3(0, -1, 0)
		_table.append([Vector3(0, a.x, a.y), along, Vector3.RIGHT.cross(along) * -1.0])


## The wool of a stitch on the lap.
func _wool_at(row: int, i: int, of: String) -> String:
	if _mixed.has(row):
		var first: Array = _mixed[row]
		if (i if row % 2 == 0 else KnittingModels.ACROSS - 1 - i) < int(first[1]):
			of = first[0]
	return KnittingModels.at_stitch(row, i, of) if is_scarf() else of


## Puts every stitch where it is now: the row on the needles, and those below it down the way into the basket.
func _lay_stitches() -> void:
	var across := KnittingModels.ACROSS
	var all := rows()
	var runs := _runs()
	var done := _stitches()
	var buffer := PackedFloat32Array()
	buffer.resize((LAP + 1) * across * 16)
	var wide := WIDE / across
	var run := runs.size() - 1
	var left := int(runs[run][1]) if run >= 0 else 0
	var paints := {}
	for each: String in KnittingModels.WOOL + [wool()]:
		paints[each] = KnittingModels.colour(each)
	for each: Array in _mixed.values():
		paints[each[0]] = KnittingModels.colour(each[0])
	for each: Array in runs:  # One this build doesn't know.
		if not paints.has(each[0]):
			paints[each[0]] = KnittingModels.colour(each[0])
	for r in LAP + 1:
		var row := all - r
		if row < 0:
			break
		var of := wool()
		if r > 0:
			while left <= 0 and run > 0:
				run -= 1
				left = int(runs[run][1])
			left -= 1
			of = runs[run][0]
		var s := maxf(0.0, r + (_drop if r > 0 else 0.0)) * TALL
		var spot: Array = _table[mini(int(s / 0.01), _table.size() - 1)]
		var after: Array = _table[mini(int(s / 0.01) + 1, _table.size() - 1)]
		var at: Vector3 = (spot[0] as Vector3).lerp(after[0], fmod(s, 0.01) / 0.01)
		var up: Vector3 = -spot[1] * TALL * 0.95
		var out: Vector3 = spot[2]
		var narrow := 1.0 - 0.40 * smoothstep(0.45, 0.82, s)
		var thick := out * wide * 1.05
		for i in across:
			var k := (r * across + i) * 16
			var big := 1.0
			if r == 0:
				var nth := i if row % 2 == 0 else across - 1 - i
				if nth > done:
					continue
				if nth == done:
					big = smoothstep(0.45, 0.95, _beat) if _going > 0.0 else 0.0
					if big <= 0.01:
						continue
			var x := _across(i) * narrow
			# A little round across the lap, and not quite even, as made by hand.
			var bulge := out * (0.030 * (1.0 - pow(absf(x) / (WIDE * 0.5), 2.0)))
			var q := at + bulge
			var c: Color = paints[_wool_at(row, i, of)]
			var w := 0.035 * sin(row * 12.9 + i * 78.2)
			buffer[k] = wide * narrow * big
			buffer[k + 1] = up.x * big
			buffer[k + 2] = thick.x * big
			buffer[k + 3] = x
			buffer[k + 4] = wide * w
			buffer[k + 5] = up.y * big
			buffer[k + 6] = thick.y * big
			buffer[k + 7] = q.y
			buffer[k + 8] = 0.0
			buffer[k + 9] = up.z * big
			buffer[k + 10] = thick.z * big
			buffer[k + 11] = q.z
			buffer[k + 12] = c.r + w * 0.5
			buffer[k + 13] = c.g + w * 0.5
			buffer[k + 14] = c.b + w * 0.5
			buffer[k + 15] = 1.0
	_piece.multimesh.buffer = buffer
	# A cloth behind the stitches, in their own colours in shade, so that nothing shows through between them.
	var seen := mini(all, LAP)
	if all != _shade_rows:
		_shade_rows = all
		var m := MeshKit.new(1)
		if seen > 0:
			var behind := PackedColorArray()
			var at_run := runs.size() - 1
			var rest := int(runs[at_run][1])
			for r in seen + 1:
				behind.append((paints[runs[at_run][0]] as Color).darkened(0.35))
				rest -= 1
				if rest <= 0 and at_run > 0:
					at_run -= 1
					rest = int(runs[at_run][1])
			m.glow = KnittingModels.MATT
			m.surf(6, seen, func(u: float, v: float) -> Vector3:
				var s := v * seen * TALL
				var t: Array = _table[mini(int(s / 0.01), _table.size() - 1)]
				var x := (u - 0.5) * WIDE * 0.97 * (1.0 - 0.40 * smoothstep(0.45, 0.82, s))
				return t[0] + Vector3(x, 0, 0) + t[2] * (0.030 * (1.0 - pow(absf(x) / (WIDE * 0.5), 2.0)) - 0.006),
				func(_u: float, v: float, _p: Vector3) -> Color: return behind[mini(roundi(v * seen), seen)], false, false)
		_shade.mesh = m.mesh()


## The needles cross where the next stitch is. One stays, the other goes in, round and out again. The hands follow.
func _hold_needles() -> void:
	var person: PersonModel = game.person
	var p := _beat
	var go := _going
	var into := smoothstep(0.0, 0.28, p) * smoothstep(1.0, 0.72, p) * go
	var circle := Vector3(sin(p * TAU) * 0.010, cos(p * TAU) * 0.008, 0) * go
	var still_ := Vector3(0, 0.004 * sin(_time * 1.6), 0)
	var meet := Vector3(_x, 0.797, 0.437) + still_
	var tips := [meet + Vector3(0.034, 0.030 + 0.006 * into, 0.004), meet + Vector3(-0.022 - 0.022 * into, 0.026 + 0.012 * (1.0 - into), 0.022) + circle]
	var hands := [Vector3(_x * 0.50 - 0.245, 0.728, 0.375) + still_, Vector3(_x * 0.50 + 0.245, 0.730, 0.380) + circle * 0.8 + Vector3(-0.012 * into, 0, 0) + still_]
	for i in 2:
		var tip: Vector3 = tips[i]
		var way_ := (tip - (hands[i] as Vector3) - Vector3(0, 0.012, 0.02)).normalized()
		var side := way_.cross(Vector3(0, 0, 1)).normalized()
		_needles[i].transform = Transform3D(Basis(side, way_, side.cross(way_)), tip - way_ * KnittingModels.NEEDLE)
	# Hands of their own for this. Sitting on the ground they would lean on it.
	if person.action == "floor" and "_hand" in person and person.has_method("_bend"):
		var from_ground := person.rig.of(PersonModel.CHEST).affine_inverse()
		for i in 2:
			person._hand[i] = from_ground * (hands[i] as Vector3)
			person._pole[i] = Vector3(-0.9 if i == 0 else 0.9, -0.55, -0.35)
		person._nod.x = lerpf(person._nod.x, 0.16, 0.5)
		person._bend()
		person.rig.show_pose()
	person.look_at_point(person.global_transform * Vector3(_x, 0.74, 0.45), 0.3)


## The wool from its ball over the rim to the needles.
func _draw_thread() -> void:
	var i := _in_basket.find(wool())
	_thread.visible = i >= 0 and _balls[i].visible
	if not _thread.visible:
		return
	var from: Vector3 = _lap.global_transform.affine_inverse() * (_balls[i].global_transform.origin + Vector3(0, 0.07, 0))
	var to: Vector3 = _needles[1].transform * Vector3(0, KnittingModels.NEEDLE - 0.05, 0.012)
	var out := 0.09 if from.x >= -0.05 else 0.05
	var middle_ := from.lerp(to, 0.62) + Vector3(out, 0.008 * sin(_time * 5.0) * _going - 0.06, 0.05)
	var m := MeshKit.new(1)
	m.glow = KnittingModels.MATT
	m.tube([from, from.lerp(middle_, 0.4) + Vector3(out * 0.5, 0.06, 0.02), middle_, to], [0.0095, 0.0095, 0.0095, 0.0095], KnittingModels.colour(wool()).darkened(0.06), 5, 14)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = m.points
	a[Mesh.ARRAY_NORMAL] = m.normals
	a[Mesh.ARRAY_COLOR] = m.colors
	a[Mesh.ARRAY_TEX_UV2] = m.extras
	a[Mesh.ARRAY_INDEX] = m.indices
	var mesh := _thread.mesh as ArrayMesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


# --- The first time it gets it ----------------------------------------------------------------------------------------


const WINDS := 4.5  ## Seconds for the scarf to go round.


func _try_wearing() -> void:
	if game.pastimes.is_on() or game.mode != game.Mode.HOME or game.hud.is_open() or game.together.away.on():
		if not game.pastimes.is_on() and game.mode in [game.Mode.PROW, game.Mode.LOOKING, game.Mode.SHORE]:
			_wear_due = false
			_put_on()
		return
	if game.hud.cloth.open or game.time() < _wear_at:
		return
	if game.travel.untouched > 20.0:  # New things wait until somebody looks.
		return
	_wear_due = false
	_phase = "wear"
	start()


func _begin_wearing() -> void:
	if _phase == "wear":
		kept().shown = true
	_put_on()
	_wear_t = 0.0
	_glad = false
	_scarf.wind(1.0 if game.view.still else 0.0)
	look_from = {"at": func() -> Vector3: return game.crab.eyes_position() - Vector3(0, 2.5, 0), "yaw": -0.42, "pitch": 0.13, "distance": 18.0, "fov": 40.0, "lift": 0.0}
	game.view.blink()
	game.travel.busy = true  # So that it looks where it is told to.
	game.crab.duck.fill(0.0)


func wear_this() -> void:
	Scarves.wear(kept(), Scarves.id_of(kept()))
	game.crab.happy = 3.0
	game.sound.play("crab")
	game.sim.dirty = true


## A look at it on the crab as far as it is, whatever the crab wears otherwise.
func _try_on() -> void:
	ended()
	_wear_due = false
	_phase = "try"
	_begin_wearing()
	_scarf.show_rows(_runs())
	_scarf.wind(1.0)
	_wear_t = WINDS + 0.8


func _back_to_knitting() -> void:
	_end_wearing()
	_put_on()
	if game.home.things.has(_uid):
		_phase = "knit"
		began()
	else:
		leave()


func _wear(dt: float) -> void:
	_wear_t += dt
	var crab: CrabModel = game.crab
	var k := clampf((_wear_t - 0.8) / WINDS, 0.0, 1.0)
	if not game.view.still:
		_scarf.wind(smoothstep(0.0, 1.0, k))
	if k < 1.0:
		crab.look_at_point(_scarf.wound_to(smoothstep(0.0, 1.0, k)), 0.3)
	elif _wear_t < WINDS + 3.2:  # Down at itself, one side and the other.
		crab.look_at_point(_scarf.wound_to(0.02 if _wear_t < WINDS + 2.0 else 0.98), 0.3)
	else:
		crab.look_at_point(game.view.global_position, 0.3)
		if not _glad:
			_glad = true
			crab.happy = 3.0
			game.sound.play("crab")
	if _wear_t > WINDS + 7.0 and _phase == "wear":
		leave()


func _end_wearing() -> void:
	game.travel.busy = false
	if _scarf and is_instance_valid(_scarf):
		_scarf.wind(1.0)
		if _phase == "try":
			_put_on()
	if _phase == "wear" and not kept().get("told_off", false):  # The first time, how it comes off again.
		kept().told_off = true
		game.nipper.later(game.words.scarves.told_finished)
	_phase = ""
	game.view.blink()
