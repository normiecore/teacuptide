extends HomeSet
## The bench opens "Make", the easel paints what can be seen, the loom weaves a rug a stripe at a time, and at the
## potter's wheel the player shapes a pot of their own. The rules for pots are in core/pottery.gd, the page in play/potting.gd.

const Models := preload("res://look/models/home/craft.gd")
const SPIN := 5.5  ## Radians a second.
const PAINTING := 2.0  ## Seconds.
const WEAVING := 0.75
const FIND := Vector3(-0.13, 0, 0.02)  ## From where things are made, to where something from the sea lies: clear of the boat.
const PLATES := Vector3(-0.15, 0, 0.02)  ## The same for the tray with a broken plate.
const SEEN := {"make": [2.4, 0.34], "find": [1.9, 0.30], "clay": [1.8, 0.30], "loom": [4.6, 0.30]}  ## How much of the world each is seen with, from top to bottom, and how far down it looks.
const FIND_AIM := 0.10

var potting: Potting
var fires: Fires  ## What has gone from the wheel into the fire ring or the kiln.
var flowers: FlowerBench  ## Arranging, at the workbench.
var clay: ClayTouches  ## Cups, jugs, jars, teapots and fountains, once they stand somewhere.
var picking: BenchJobs  ## Everything that can be done at the bench, to choose from.
var making: Making
var cleaning: Cleaning  ## The same bench, with something from the sea on it.
var _side := 0.0  ## Which side of the bench it is seen from.
var wanted := ""  ## What the next touch on a bench is for, when it was a touch on something else, such as a find lying beside it.
var _bench := {}  ## The workbench stood at.
var _just := {}  ## What was made there last, for Put back: {items, job, of, flying}.
var _piece: Node3D  ## What is being made, on the bench.
var _turned := 0.0
var _pot := {}  ## The wheel sat at.
var _pot_part: MeshInstance3D
var _open := 1.0
var _wobble := 0.0
var _whirl := 0.0
var _spun := 0.0  ## How far a finger has turned it since the last frame.
var _extra: MeshInstance3D  ## Handles, lids and lines on the clay.
var _heard := 0.0
var _seated := false
var _redraw := false
var _tilted := 0.0  ## How far down the clay is looked at.
var _slowing := {}  ## Wheels nobody is at any more, uid to how fast they still go.
var _web := {}  ## The loom being worked at.
var _rows := 0.0  ## How much of the newest stripe there is.
var _weaving := false
var _easel := {}
var _easel_at := ""  ## The painting going on.
var _easel_t := 0.0


func _ready() -> void:
	Models.sim = game.sim
	fires = Fires.new(self)
	add_child(fires)
	flowers = FlowerBench.new(self)
	add_child(flowers)
	clay = ClayTouches.new(self)
	add_child(clay)


func new_home() -> void:
	fires.new_home()
	flowers.new_home()
	clay.new_home()


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match Hanging.of(thing.id):
		"workbench":
			go_to(thing, _to_bench.bind(int(thing.uid), wanted), false)
			return true
		"easel":
			if _easel_t > 0.0:
				return true
			go_to(thing, _at_easel.bind(int(thing.uid)))
			return true
		"painting" when Hanging.is_on_wall(game.sim, thing):
			go_to(thing, _look_closer.bind(thing))
			return true
		"painting":
			keep(thing, "hung", not own(thing, "hung", false))
			game.sound.effect("place", 1.25, 0.7)
			return true
		"loom":
			_to_loom(thing)
			return true
		"potters_wheel":
			if own(thing, "clay") == null and not Pottery.can_pay(game.sim):
				say("no_clay")
				return true
			game.uses.sit(thing, _begin.bind(int(thing.uid)))
			return true
		"clay_vase":
			_vase(thing)
			return true
		"clay_pot", "bouquet":
			return flowers.touch(thing)
		"clay_bowl" when game.furniture.sets.boxes.touch_brine(thing):
			return true
		"clay_bowl" when flowers.touch(thing):
			return true
		"clay_bowl":
			go_to(thing, func() -> void:
				game.kin.at_bowl(int(thing.uid))
				if Salt.can_fill(game.sim, still(thing)):  # Sea water lies beside it.
					game.hands.keep_warm(int(thing.uid)))
			return true
		"clay_plate":
			_spin(thing)
			return true
		"clay_nest":
			go_to(thing, game.kin.at_nest.bind(int(thing.uid)))
			return true
	return clay.touch(thing)


## Everybody straightens a picture that was straight already.
func _look_closer(thing: Dictionary) -> void:
	gesture("pat", 0.5)
	game.sound.effect("knock", 1.5, 0.35)
	var node := node_of(thing)
	var t: Tween = game.home.move(int(thing.uid)).set_trans(Tween.TRANS_SINE)
	var middle := Vector3(0, Hanging.EYE, 0)
	var stands: Vector3 = game.home.rest_of(thing).origin
	var lean := func(a: float) -> void:
		node.rotation.z = a
		node.position = stands + node.basis.orthonormalized() * -middle + middle
	for swing: Array in [[0.0, 0.05, 0.2], [0.05, -0.03, 0.24], [-0.03, 0.0, 0.2]]:
		t.tween_method(lean, swing[0], swing[1], swing[2])
	if not game.sim.seen("said:closer"):
		game.sim.mark_seen("said:closer")
		game.hud.say(game.content.said.walls.closer, 4.0)


func step(dt: float) -> void:
	fires.step(dt)
	flowers.step(dt)
	clay.step(dt)
	for uid: int in _slowing.keys():
		_slowing[uid] -= dt * 2.2
		var head: Node3D = game.home.part_of(uid, "head")
		if _slowing[uid] <= 0.0 or head == null:
			_slowing.erase(uid)
		else:
			head.rotation.y += _slowing[uid] * dt
	if not _pot.is_empty():
		_turn_wheel(dt)
	if not _bench.is_empty():
		_at_bench(dt)
	if not _web.is_empty():
		_weave(dt)
	if _easel_t > 0.0:
		_paint(dt)


## A sound that lasts as long as it is asked for, if there is one of that name.
func _hum(name: String) -> void:
	if game.sound.has(name):
		game.sound.keep(name)


# --- The view -----------------------------------------------------------------------------------------------------


## Brings the view in to some work, `at` in the world, as whoever does it sees it. See CloseUp.work_at.
func _look_at_work(thing: Dictionary, at: Vector3, seen: Array, stays: Callable, more := {}) -> void:
	var how := {"high": seen[0], "pitch": seen[1], "keeps": [game.together.lent.number_of(thing)]}
	how.merge(more, true)
	game.close.work_at(node_of(thing), at, game.person.global_position, how, stays)


# --- The wheel ----------------------------------------------------------------------------------------------------


func _begin(uid: int) -> void:
	var wheel := still({"uid": uid})
	var lent := uid == Lent.NUMBER
	if wheel.is_empty() or potting != null or game.hud.is_open() or game.hud.cloth.open:  # What was opened on the way comes first.
		return
	_open = 1.0 if own(wheel, "clay") != null else 0.0
	if own(wheel, "clay") == null:
		keep(wheel, "clay", Pottery.tidy({}))
		wheel.look.open = 0.0
		game.home.refresh()
	_pot = wheel
	_seated = false
	_slowing.erase(uid)
	game.sound.effect("clay", 0.9, 0.7)
	potting = Potting.new(Pottery.tidy(own(wheel, "clay")), Pottery.colours(game.sim), game.hud._safe, ([] if lent else _fires_there()) + Wares.known(game.sim), Wares.newest(game.sim))
	potting.flowers = game.hud.thumbs
	potting.said = game.content.said.craft
	potting.has = game.sim.state.bag.materials
	potting.lumps = Firing.lumps(game.sim)
	potting.price = func(look: Dictionary, what: String) -> Dictionary: return Firing.price(game.sim, what, look)
	potting.knows = func(id: String) -> bool: return Glazes.knows(game.sim, id)
	potting.around = _round_the_clay
	potting.ways = [Firing.TWO, Firing.DRAW, Firing.WAX].filter(func(way: String) -> bool: return Firing.knows(game.sim, way))
	potting.steps = Firing.ahead(game.sim, Firing.LADDER.size()) if potting.lumps > 0 and not lent else []
	potting.spun.connect(func(by: float) -> void: _spun += by * 0.012)
	potting.place = func(y: float) -> Vector2: return game.view.unproject_position(node_of(_pot).to_global(Models.HEAD + Vector3(0, y, 0)))
	potting.changed.connect(_changed)
	potting.felt.connect(_felt)
	potting.done.connect(_leave)
	potting.with_book = not lent
	potting.book_wanted.connect(_open_glazes)
	potting.kept.connect(_keep_pot)
	potting.asked.connect(func(m: String, need: int) -> void: _tell_of(m, need, potting, _leave))
	potting.turned_into.connect(_says_what)
	potting.could = Pottery.MAKES.keys().filter(func(what: String) -> bool: return (what != "nest" or Kin.makes_for(game.sim)) and Firing.knows(game.sim, what))  # Nobody else needs a nest.
	var was: Variant = own(wheel, "makes")
	if was is String and Pottery.MAKES.has(was):
		potting.makes = was
	potting.shapes = Pottery.shapes(own(wheel, "shapes"))
	var wanted := Kin.wants_made(game.sim)
	if wanted != "" and not lent:
		potting.make(wanted)
		_says_what()
	else:
		potting.picking = potting.could.size() > 1 and potting.is_bare()
		if not game.sim.seen("potted"):
			potting.help = line("shape")
	_paint_wares()
	game.hud.hush()
	game.hud.framing = true
	game.hud.show_dial(false)
	game.hud.show_page(potting)
	_tilted = INF
	_see_clay()


## The glaze book over the wheel. Back is to the same clay, and Close to the world, where the clay waits on the wheel.
func _open_glazes() -> void:
	var page := GlazePage.new(game.crabs, game.hud._safe, func() -> void: _back_from_glazes())
	potting.visible = false
	game.sound.effect("page", 1.0, 0.8)
	if potting.shown.begins_with(Potting.FIRE) and potting.shown.trim_prefix(Potting.FIRE) in Glazes.fires():
		page._turn_to(potting.shown.trim_prefix(Potting.FIRE))
	game.crabs.book = page
	game.hud.show_page(page)
	page.tree_exiting.connect(func() -> void:
		if is_instance_valid(potting) and not potting.visible:
			_leave.call_deferred())


## The card of a material over the wheel or the bench. The page beneath waits, and Back or a touch beside the card is to it.
## At something a friend has lent there is none: what it says of the way there is about their own home.
func _tell_of(material: String, need: int, page: Control, leave: Callable) -> bool:
	if material not in Materials.ALL or game.mode != game.Mode.HOME:
		return false
	page.visible = false
	game.cards.open(material, "", _lay_back.bind(page), false, [], need, leave)
	return true


func _lay_back(page: Control) -> void:
	if is_instance_valid(page) and not page.visible and not page.closing:
		page.visible = true


## The card may have been shut by something else, such as somebody at the door.
func _uncover(page: Control) -> void:
	if is_instance_valid(page) and not page.visible and game.hud._sheet == null and game.crabs.book == null:
		_lay_back(page)


func _back_from_glazes() -> void:
	potting.visible = true
	game.crabs.close_book()
	game.hud.lay_open(potting)


## The fires as kinds of their own at the wheel, once there is any mixing. Without one at home the fire ring is still shown,
## and says what is missing.
func _fires_there() -> Array:
	if not Firing.knows(game.sim, Firing.MIX):
		return []
	var there := Firing.there(game.sim)
	return (there if not there.is_empty() else ["ring"]).map(func(fire: String) -> Dictionary: return {"id": Potting.FIRE + fire, "name": line("short_" + fire)})


## How far round the clay, from 0 to 1, something is that lies so far to the right of the side that faces the camera.
func _round_the_clay(phi: float) -> float:
	var head := part_of(_pot, "head")
	var back: Vector3 = game.view.global_basis.z
	back.y = 0.0
	var way := back.normalized().rotated(Vector3.UP, phi)
	var on := head.global_basis.inverse() * way
	return atan2(on.z, on.x) / TAU


## A plate is seen from higher up, or the pattern on it wouldn't show.
func _see_clay() -> void:
	if _tilted == potting.tilt():
		return
	_tilted = potting.tilt()
	var node := node_of(_pot)
	var seat := -node.global_basis.x  # They may still be on the way to it.
	_look_at_work(_pot, node.to_global(Models.HEAD + Vector3(0, 0.02, 0)), [SEEN.clay[0], _tilted], func() -> bool: return potting != null, {"front": atan2(seat.x, seat.z)})


## The small pictures of what can go on the clay, one at a time while they shape it.
func _paint_wares() -> void:
	var page := potting
	var ids := [Wares.PLAIN]
	for kind: Dictionary in page.kinds:
		if kind.id.begins_with(Potting.FIRE):
			continue
		ids.append_array(kind.get("wares", []).map(func(w: Dictionary) -> String: return w.id))
	for what: String in page.shapes_shown():
		if not is_instance_valid(page):
			return
		await Thumbs.add_shape(game.hud.thumbs, game.look, game, what)
	for id: String in ids:
		if not is_instance_valid(page):
			return
		await Thumbs.add_ware(game.hud.thumbs, game.look, game, id)


func _says_what() -> void:
	potting.help = line("for_" + potting.makes) if game.sim.seen("potted") or potting.makes != "pot" else line("shape")
	_redraw = true
	_see_clay()


func _changed() -> void:
	_redraw = true


func _felt(moved: float) -> void:
	_wobble = minf(1.0, _wobble + moved * 9.0)
	_heard += moved
	game.travel.touched()
	if _heard > 0.030:
		_heard = 0.0
		game.sound.effect("clay", 0.85 + 0.5 * Pottery.height(potting.rings) / Pottery.TALL + randf_range(-0.04, 0.04), 0.45)
		game.buzz(0.05)


func _turn_wheel(dt: float) -> void:
	var node := node_of(_pot)
	var on := is_on(_pot)
	_seated = _seated or on
	_uncover(potting)
	if node == null or not is_instance_valid(potting) or _seated and not on or not game.close.is_at_work() or not may_go_on():  # Called away.
		_leave()
		return
	var head: Node3D = part_of(_pot, "head")
	if head == null:
		return
	if potting.tool == "":
		_hum("wheel")
	_whirl = lerpf(_whirl, SPIN if potting.tool == "" else 0.0, 1.0 - exp(-dt * (3.0 if potting.tool == "" else 9.0)))  # It stands still to be drawn on.
	head.rotation.y = fposmod(head.rotation.y + _whirl * dt + _spun, TAU)
	_spun = 0.0
	var depth: float = maxf(0.6, -(game.view.global_transform.affine_inverse() * node.to_global(Models.HEAD)).z)
	potting.scale_to = 2.0 * depth * tan(deg_to_rad(game.view.fov) * 0.5) / potting.get_viewport_rect().size.y
	if _open < 1.0 and (_redraw or _open > 0.0):  # The first touch opens the lump.
		_open = minf(1.0, _open + dt / 0.5)
		_redraw = true
	if not is_instance_valid(_pot_part):
		_pot_part = game.together.lent.my_clay(head) if int(_pot.uid) == Lent.NUMBER else head.get_node_or_null("clay")
		if _pot_part:
			_pot_part.material_override = game.look.joined  # Finer marks than other things have, for being so close.
			_redraw = true
	if _pot_part == null:
		return
	if _redraw:
		_redraw = false
		var looks := potting.looks()
		var tiles := potting.makes == "tiles"
		_pot_part.mesh = _wet(looks, potting.makes, {"open": _open, "sides": 40, "before": potting.before, "poured": potting.poured})
		if not is_instance_valid(_extra):
			_extra = MeshInstance3D.new()
			_pot_part.add_child(_extra)
			_extra.material_override = game.look.joined
		_extra.mesh = null if tiles or _open < 1.0 else _joins_on(looks, potting.makes)
	_wobble = maxf(0.0, _wobble - dt * 2.4)
	var sway := 0.0045 * _wobble
	_pot_part.position = Models.HEAD * Vector3(0, 1, 0) + Vector3(sway * sin(game.time() * 21.0), 0, sway * cos(game.time() * 17.0))
	_pot_part.scale = Vector3(1.0 + sway, 1.0 - sway * 2.0, 1.0 + sway) * (0.46 if potting.makes == "tiles" else 1.0)
	_hands(node)


## The clay on the wheel.
static func _wet(looks: Dictionary, makes: String, more: Dictionary) -> Mesh:
	return ClayParts.tile(looks) if makes == "tiles" else PotteryModels.clay(looks, {"plate": makes == "plate", "flat": 1.0, "glow": PotteryModels.WET, "lip": ClayParts.LIP if makes == "jug" else 0.0}.merged(more, true))


## And its handles, lid and whatever else there is, or null.
static func _joins_on(looks: Dictionary, makes: String) -> Mesh:
	var more: Mesh = ClayParts.on(makes, looks, 1.0)
	if makes == "fountain":
		var rest := ClayParts.fountain(looks, 1.0)
		more = rest if more == null else ClothesModels.joined([more, rest])
	return more


## All of it in one, for somebody who looks on.
static func clay_mesh(looks: Dictionary, makes: String) -> Mesh:
	var clay := _wet(looks, makes, {"open": 1.0, "sides": 20})
	var more: Mesh = null if makes == "tiles" else _joins_on(looks, makes)
	return clay if more == null else ClothesModels.joined([clay, more])


## Both hands go to the sides of the clay, where the finger is or about the middle. PersonModel has no pose for this yet: when
## it gets "sit:pat", this can go, and the seat can ask for that.
func _hands(node: Node3D) -> void:
	var person: PersonModel = game.person
	if person.action != "sit":
		return
	var now := potting.drawn()
	var tall := Pottery.height(now)
	var y := clampf(now[clampi(roundi(potting._grip), 0, Pottery.RINGS - 1)][0] if potting._down and potting._on == "clay" else tall * 0.55, 0.06, tall)
	var wide := Pottery.wide_at(Pottery.outline(now, 24), y) + 0.02
	person._lean.x = lerpf(person._lean.x, 0.20, 0.5)  # Leaning in, as anybody does.
	person._chest.x = lerpf(person._chest.x, 0.34, 0.5)
	person._bend()
	var to_chest := (person.rig.global_transform * person.rig.of(PersonModel.CHEST)).affine_inverse()
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var at: Vector3 = to_chest * node.to_global(Models.HEAD + Vector3(-0.55 * wide, y, side * wide * 0.90))
		person._hand[i] = person._hand[i].lerp(at, 0.4)
		person._pole[i] = Vector3(side, -0.35, -0.5)
	person._bend()
	person.rig.show_pose()
	person.look_at_point(node.to_global(Models.HEAD + Vector3(0, y, 0)), 0.3)


func keep_work() -> void:
	flowers.keep_work()
	if is_instance_valid(potting) and not still(_pot).is_empty():
		_pot.look.merge({"clay": potting.clay(), "makes": potting.makes, "shapes": potting.shapes, "open": 1.0 if _open > 0.0 else 0.0}, true)
		game.sim.dirty = true


## Gets up. The clay waits on the wheel just as it is.
func _leave() -> void:
	var wheel := _pot
	var page := potting
	_pot = {}
	potting = null
	_pot_part = null
	if is_instance_valid(page):
		if not page.visible and game.crabs.book is GlazePage:  # Called away with the glaze book open.
			game.crabs.close_book()
		page.closing = true
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game.hud.show_page(null)
		page.create_tween().tween_callback(page.queue_free).set_delay(0.3)
		if not still(wheel).is_empty():
			wheel.look.open = 1.0 if _open > 0.0 else 0.0
			wheel.look.makes = page.makes
			wheel.look.shapes = page.shapes
			keep(wheel, "clay", page.clay())
		if page.shaped:
			game.sim.mark_seen("potted")
	_slowing[int(wheel.uid)] = _whirl
	_whirl = 0.0
	game.hud.framing = false
	game.hud.show_dial(game.mode != game.Mode.VISITING)
	if not _seated or game.person.action == "sit":  # Or they would still sit down.
		game.walker.stop()
	game.close.stop_work()


# --- The bench ----------------------------------------------------------------------------------------------------


## Everything the bench can do lies there to choose from. `job` is what they came to make, and `of` what it is made of: then
## that lies ready at once. So does something from the sea that is still to be rubbed clean.
func _to_bench(uid: int, job := "", of := "") -> void:
	var bench := still({"uid": uid})
	if bench.is_empty() or picking != null or making != null or cleaning != null or game.hud.is_open() or game.hud.cloth.open:
		return
	_bench = bench
	game.hud.hush()
	game.hud.framing = true
	game.hud.show_dial(false)
	if uid != Lent.NUMBER:
		SeaFinds.put_down(game.sim)  # Whoever comes to the bench with it in their arms has brought it.
	if job == "" and "find" in _jobs() and not SeaFinds.is_clean(SeaFinds.lump(game.sim)):
		job = "find"
	if job == "find" and "find" not in _jobs() or job == "":
		_to_pick()
	else:
		_open_job(job, of)


## Over to a bench to make one thing, for the line at the top. The page opens with it ready to make.
func go_and_make(uid: int, job: String, of: String) -> void:
	var bench: Dictionary = game.sim.by_uid(uid)
	if not bench.is_empty():
		go_to(bench, _to_bench.bind(uid, job, of), false)


## What can be done here. The jobs that aren't of the workshop have a page of their own, and each is opened in _open_job(). At
## somebody else's bench there is only what goes into the satchel. The rest belongs to their own.
func _jobs(bench := _bench) -> Array:
	if int(bench.get("uid", 0)) == Lent.NUMBER:
		return Workshop.jobs(game.sim)
	var out := Workshop.jobs(game.sim)
	if _flowers_soon() or flowers.offers(bench):
		out.append("flowers")
	if SeaFinds.in_bag(game.sim):
		out.append("find")
	if Plates.any_to_mend(game.sim):
		out.append("plate")
	return out


func _flowers_soon() -> bool:
	return not game.together.away.on() and not Opens.waits(game.sim, Opens.FLOWERS).is_empty()


## A plate is mended with the tray stood on the bench: the same page and the same plate as at the tray in the garden.
func _to_plate() -> void:
	var bench := _bench
	var from_front := absf(_side) < PI * 0.5
	used(bench)
	_leave_bench()
	game.pastimes.named("mending").start_at(int(bench.uid), Models.BENCH + PLATES, 0.0 if from_front else PI)


func _to_flowers() -> void:
	var uid := int(_bench.uid)
	_leave_bench()
	flowers.begin(uid, {}, true)
	if flowers.page:
		flowers.page.set("_shown", 1.0)


## From the flowers back to everything that can be done here.
func back_to(uid: int) -> void:
	var bench := still({"uid": uid})
	if bench.is_empty() or game.hud.is_open():
		return
	_bench = bench
	game.hud.framing = true
	game.hud.show_dial(false)
	_to_pick()
	picking.set("_shown", 1.0)


func _open_job(job: String, of := "") -> void:
	match job:
		"flowers": _to_flowers()
		"plate": _to_plate()
		"find": _to_find()
		_: _to_make(job, of)


## From one tray to another without stepping back from the bench. The tray doesn't come up a second time.
func _to_job(job: String) -> void:
	if picking and job == picking.shadow and job != "":
		picking.help = "%s. %s" % [BenchJobs.LONG.get(job, BenchJobs.NAMES[job]), Opens.line(game.sim, game.words, job)]
		game.sound.effect("tap", 0.8, 0.5)
		return
	if job not in ["flowers", "plate"]:  # Those put the page away themselves.
		_put_page_away()
	_open_job(job)
	if making or cleaning:
		(making if making else cleaning).set("_shown", 1.0)


## Back, from one thing to all of them.
func _to_all() -> void:
	_put_page_away()
	_to_pick()
	picking.set("_shown", 1.0)


func _to_pick() -> void:
	_see_bench(Vector3(0, 0.16, 0), SEEN.make)
	_piece = Node3D.new()  # Nothing lies on the bench until something is chosen.
	node_of(_bench).add_child(_piece)
	picking = BenchJobs.new(_jobs(), game.hud._safe, "flowers" if int(_bench.uid) != Lent.NUMBER and _flowers_soon() else "")
	var lump := SeaFinds.lump(game.sim)
	if not lump.is_empty() and SeaFinds.is_clean(lump):
		picking.names.find = game.content.name_of(lump.id)
		CleaningStage.paint(game, lump.id, false)
	picking.picture = _picture_of_job
	picking.done.connect(_leave_bench)
	picking.picked.connect(_to_job)
	game.hud.show_page(picking)


func _picture_of_job(job: String) -> Texture2D:
	match job:
		"find":
			var lump := SeaFinds.lump(game.sim)
			return game.hud.thumbs.get("bare:" + str(lump.get("id")) if SeaFinds.is_clean(lump) else "lump")
		"flowers": return game.satchel.picture_of(Bouquets.ID)
		"plate": return game.satchel.picture_of("clay_plate")
	var kinds := Workshop.materials(game.sim, job)
	return null if kinds.is_empty() else game.satchel.picture_of(Workshop.thing_of(job, kinds[0]))


func _see_bench(at: Vector3, seen: Array) -> void:
	var node := node_of(_bench)
	_look_at_work(_bench, node.to_global(Models.BENCH + at), seen, func() -> bool: return picking != null or making != null or cleaning != null)
	_side = game.close.side_of(node)


## Whatever came out of the sea lies on the bench, to be cleaned and mended.
func _to_find() -> void:
	_see_bench(FIND + Vector3(0, FIND_AIM, 0), SEEN.find)
	var stage := CleaningStage.new(game, SeaFinds.lump(game.sim), _side)
	stage.position = Models.BENCH + FIND
	node_of(_bench).add_child(stage)
	_piece = stage
	cleaning = Cleaning.new(game, stage, game.hud._safe)
	cleaning.done.connect(_leave_bench)
	cleaning.back.connect(_to_all)
	cleaning.set_out.connect(func() -> void:
		var thing: Dictionary = cleaning.made
		_leave_bench()
		game.sim.pick_stored(Sim.look_key(thing))
		if game.hands.take_out("stored", thing.id):
			game.arrange.put_near(-1))
	game.hud.show_page(cleaning)


func _to_make(job: String, of := "") -> void:
	var bench := _bench
	var node := node_of(bench)
	_see_bench(Vector3(0, 0.16, 0), SEEN.make)
	var kept: Variant = own(bench, "last")
	var offers := {}
	for each: String in Workshop.jobs(game.sim):
		offers[each] = Workshop.materials(game.sim, each)
	if not offers.has(job):  # What it takes hasn't been found yet.
		_to_pick()
		return
	var look := Workshop.tidy(kept, job)
	if of in offers[job]:
		look.of = of
	elif not Workshop.has_enough(game.sim, job, look.of) or look.of not in offers[job]:  # What there is enough of, if there is.
		var enough: Array = offers[job].filter(func(m: String) -> bool: return Workshop.has_enough(game.sim, job, m))
		if not enough.is_empty():
			look.of = enough[0]
	making = Making.new(look, offers, Pottery.colours(game.sim), game.hud._safe)
	making.stuff = game.words.cards.stuff
	making.flowers_held = Soap.scents(game.sim)
	making.also = func() -> Array: return [game.hud.thumbs.get("gift:" + Soap.OF), int(game.sim.state.bag.gifts.get(Soap.OF, 0))]
	making.choose(job)
	making.counts = func(of: String) -> int: return int(game.sim.state.bag.materials.get(of, 0))
	making.picture = func(of: String) -> Texture2D: return game.hud.thumbs.get(of)
	making.place = func() -> Vector2: return game.view.unproject_position(node_of(_bench).to_global(Models.BENCH + Vector3(0, 0.30, 0)))
	making.changed.connect(_on_bench.bind(true))
	making.done.connect(_leave_bench)
	making.made.connect(_make)
	making.asked.connect(func(m: String, need: int) -> void: _tell_of(m, need, making, _leave_bench))
	making.back.connect(_to_all)
	making.unmade.connect(_unmake)
	making.buttons = func(on: Control, buttons: Array) -> void: game.arrange.draw_for(on, buttons, [], 1.0)
	making.turned.connect(func(by: float) -> void: _turned += by * 0.012)
	_piece = Node3D.new()
	node.add_child(_piece)
	_piece.position = Models.BENCH
	_turned = _side + 0.35  # Its front to the player, whichever side that is.
	_piece.rotation.y = _turned
	_on_bench(false)
	making.help = game.content.said.workshop["job_" + making.job]
	game.hud.show_page(making)


## What it looks like so far. `anew` when the player has just changed something.
func _on_bench(anew: bool) -> void:
	for old in _piece.get_children():
		old.queue_free()
	var channel := making.job == "channel"
	if making.job == "feeder":
		game.look.put_mesh(FurnitureModels.SETS.workshop.own_mesh("feeder", "%s,%s,%s,0,0" % [making.look.of, making.look.paint, making.look.mark]), _piece)
	elif making.job == Soap.ID:
		game.look.put_mesh(FurnitureModels.SETS.boxes.bars(making.look.paint), _piece)
	else:
		var id := Workshop.thing_of(making.job, making.look.of)
		game.look.put_mesh(ObjectModels.get_mesh(id + ("~straight" if channel else ""), making.look.paint), _piece)
		for part: String in FurnitureModels.moves(id):
			game.look.put_mesh(ObjectModels.get_mesh(id + "__" + part, making.look.paint), _piece)
	_piece.scale = Vector3.ONE * (0.85 if channel else 0.30 if making.job == "glasshouse" else 0.62)
	if not anew:
		return
	making.help = game.content.said.workshop["of_%s_%s" % [making.look.of, making.job]]
	if making.job == "feeder" and making.look.mark == "" and making.look.paint != "":
		making.help = game.content.said.workshop.turn_it
	if making.job == Soap.ID and making.look.paint != "":
		making.help = game.content.said.workshop.soap_scent.format({"flower": game.content.name_of(making.look.paint).to_lower()})
	game.sound.effect("place", 1.15 + randf() * 0.1, 0.5)
	var t := _piece.create_tween()
	t.tween_property(_piece, "scale", _piece.scale, 0.22).from(_piece.scale * 0.88).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _at_bench(dt: float) -> void:
	var node := node_of(_bench)
	if node == null or not is_instance_valid(making if making else cleaning if cleaning else picking) or not is_instance_valid(_piece) or game.walker.is_walking() or not game.close.is_at_work() or not may_go_on():
		_leave_bench()
		return
	if making:
		_uncover(making)
		_piece.rotation.y = lerp_angle(_piece.rotation.y, _turned, 1.0 - exp(-dt * 12.0))
	var to: Vector3 = node.global_position - game.person.global_position
	game.person.global_rotation.y = lerp_angle(game.person.global_rotation.y, atan2(to.x, to.z), 1.0 - exp(-dt * 8.0))
	game.person.look_at_point(node.to_global(Models.BENCH + Vector3(0, 0.2, 0)), 0.3)


func _make() -> void:
	var said: Dictionary = game.content.said.workshop
	var of: String = making.look.of
	var got := Workshop.make(game.sim, making.job, making.look)
	if got.is_empty() and making.job == Soap.ID and not Soap.has_coconut(game.sim):
		making.help = said.soap_coconut
		game.sound.effect("tap", 0.8, 0.5)
		return
	if got.is_empty():
		var n: int = Workshop.COST[making.job] - making.counts.call(of)
		if n > 0 and _tell_of(of, Workshop.COST[making.job], making, _leave_bench):
			return
		var from := Materials.home_of(of)
		var where: String = game.where_from(of) if from == "" or game.sim.been_to(from) else ""
		making.help = where if where != "" else said.short.format({"n": n, "what": game.words.cards.stuff[of].to_lower()})  # The button says how much.
		game.sound.effect("tap", 0.8, 0.5)
		return
	used(_bench)
	_just = {"items": got, "job": making.job, "of": of, "flying": []}
	making.can_undo = true
	var from := _piece.global_position + Vector3(0, 0.15, 0)
	for i in got.size():
		var flying := Node3D.new()
		game.add_child(flying)
		_just.flying.append(flying)
		flying.global_position = from
		var part: Node3D = game.look.put_mesh(ObjectModels.get_mesh(got[i].id, FurnitureModels.dye_of(got[i])), flying)
		part.scale = _piece.scale
		var t := flying.create_tween()
		t.tween_property(flying, "global_position", from + Vector3(0, 0.20, 0), 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.15 + 0.12 * i)
		t.tween_callback(func() -> void: game.into_satchel(flying, flying.queue_free))
	making.help = said["kept_" + making.job]
	making.flowers_held = Soap.scents(game.sim)  # That flower may have been the last.
	making.choose(making.job)
	gesture("hammer", 0.8)
	game.sound.effect("make", 1.0, 0.8)
	game.hands.puff(from, 0.4)
	game.buzz(0.4)
	game.save()


## Until the player steps away or makes the next thing, what was made last can be what it was made of again.
func _unmake() -> void:
	var just := _just
	_just = {}
	making.can_undo = false
	if just.is_empty() or not Workshop.unmake(game.sim, just.job, just.of, just.items):
		return
	for flying: Variant in just.flying:
		if is_instance_valid(flying):
			flying.queue_free()
	making.help = game.content.said.workshop.unmade.format({"n": Workshop.COST[just.job], "what": game.words.home.stuff_where.what[just.of]}) if just.job != Soap.ID else game.content.said.workshop.unmade_soap
	making.flowers_held = Soap.scents(game.sim)
	making.choose(making.job)
	game.hud.bump()
	game.sound.effect("pick", 0.9, 0.7)
	game.buzz(0.2)
	game.save()


## The page fades, and what lay on the bench goes with it.
func _put_page_away() -> void:
	var page: Control = making if making else cleaning if cleaning else picking
	if is_instance_valid(making) and not still(_bench).is_empty():
		keep(_bench, "last", making.look.merged({"job": making.job}))
	if is_instance_valid(cleaning) and not cleaning.made.is_empty():
		used(_bench)
	_just = {}
	picking = null
	making = null
	cleaning = null
	if is_instance_valid(_piece):
		_piece.queue_free()
	_piece = null
	if is_instance_valid(page):
		page.set("closing", true)
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game.hud.show_page(null)
		page.create_tween().tween_callback(page.queue_free).set_delay(0.3)


## Steps back. What was chosen last is there next time.
func _leave_bench() -> void:
	_put_page_away()
	_bench = {}
	game.hud.framing = false
	game.hud.show_dial(game.mode != game.Mode.VISITING)
	game.close.stop_work()


## Off the wheel and into the satchel.
func _keep_pot() -> void:
	var from := node_of(_pot).to_global(Models.HEAD)
	var wheel := _pot
	var makes := potting.makes
	var clay := potting.clay()
	var into_fire := Firing.needs(clay)
	potting.help = _why_not(clay, makes, into_fire)
	var price: Dictionary = Firing.price(game.sim, makes, clay)
	for m: String in Firing.lacks(game.sim, price):
		if _tell_of(m, int(price[m]), potting, _leave):
			potting.help = ""
			return
	if potting.help != "":
		game.sound.effect("tap", 0.8, 0.5)
		return
	var entry := Firing.put_in(game.sim, clay, makes, game.clock.now()) if into_fire != "" else {}
	var pot: Dictionary = Pottery.fire(game.sim, clay, makes) if into_fire == "" else entry.item
	var flying := Node3D.new()
	game.add_child(flying)
	game.look.put_mesh(PotteryModels.made(pot.id, pot.look), flying).scale = Vector3.ONE / (Pottery.NEST_GROWS if makes == "nest" else Pottery.GROWS)
	flying.global_position = from
	_open = 0.0
	used(wheel)
	_leave()
	wheel.look.erase("clay")
	for part: String in ["open", "makes", "shapes"]:
		wheel.look.erase(part)
	game.sim.dirty = true
	game.home.refresh()
	if into_fire != "":
		flying.queue_free()
		fires.goes_in(entry, from)
		game.sound.effect("clay", 0.8, 0.8)
		game.buzz(0.3)
		say(("in_the_%s" if not fires.a_fire(into_fire).is_empty() else "in_the_%s_outside") % into_fire, 6.0, {"crab": game.crab_name()})
		game.save()
		return
	game.sound.effect("make", 1.0, 0.8)
	game.hands.puff(from, 0.4)
	game.buzz(0.4)
	var t := flying.create_tween()
	t.tween_property(flying, "global_position", from + Vector3(0, 0.22, 0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.25)
	t.tween_callback(func() -> void: game.into_satchel(flying, flying.queue_free))
	if pot.id not in ["clay_pot", "clay_vase", "clay_bowl", "clay_plate", "clay_nest"]:
		say("kept_" + makes)
		return
	say({"clay_pot": "kept_pot", "clay_vase": "kept_vase", "clay_bowl": "kept_bowl", "clay_plate": "kept_plate", "clay_nest": "kept_nest"}[pot.id])


## What stands in the way of keeping it, in words, or "".
func _why_not(clay: Dictionary, makes: String, into_fire: String) -> String:
	var lacks := Firing.lacks(game.sim, Firing.price(game.sim, makes, clay))
	if lacks.has("stone"):
		return line("no_clay")
	if makes == "nest" and lacks.has("fibre") and into_fire == "":
		return line("no_grass")
	for m: String in lacks:
		return line("lacks").format({"n": lacks[m], "what": line("of_" + m) if line("of_" + m) != "" else m, "where": game.where_from(m)})
	if into_fire != "" and into_fire not in Firing.there(game.sim):
		return line("no_" + into_fire)
	if into_fire != "" and not Firing.has_room(game.sim, into_fire):
		return line("full_" + into_fire)
	return ""


## Round once on its foot, and it settles.
func _spin(plate: Dictionary) -> void:
	var node := node_of(plate)
	if node == null:
		return
	var was := node.rotation.y
	var t := node.create_tween()
	t.tween_property(node, "rotation:y", was + TAU, 1.1).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "rotation:y", was, 0.0)
	used(plate)


# --- A vase -------------------------------------------------------------------------------------------------------


## Takes the flower out, or offers the flowers there are.
func _vase(vase: Dictionary) -> void:
	if flowers.touch(vase):
		return
	if Arranging.can(game.sim) and not flowers.bench().is_empty():
		game.arrange.ask(vase, [["flowers", flowers.arrange.bind(int(vase.uid))], ["add", _fill_vase.bind(vase)]])
		return
	_fill_vase(vase)


func _fill_vase(vase: Dictionary) -> void:
	go_to(vase, func() -> void:
		if game.sim.state.bag.gifts.keys().any(func(id: String) -> bool: return PotteryModels.FLOWERS.has(Crosses.like(id)) and int(game.sim.state.bag.gifts[id]) > 0):
			_filling = int(vase.uid)
			_web = {}
			lay_out()
		else:
			say("empty_vase"))


var _filling := -1  ## The vase a flower is being chosen for.


func takes(thing: Dictionary, how: String, id: String) -> bool:
	return thing.id == "clay_vase" and how == "gift" and PotteryModels.FLOWERS.has(Crosses.like(id)) and own(thing, "flower") == null and not Arranging.holds_any(thing)


func given(thing: Dictionary, how: String, id: String) -> bool:
	if thing.id != "clay_vase" or how != "gift" or not PotteryModels.FLOWERS.has(Crosses.like(id)) or own(thing, "flower") != null or Arranging.holds_any(thing) or not game.sim.give_away(id):
		return false
	if thing.get("look") == null:
		thing.look = Pottery.tidy(Models.SOME_VASE)
	keep(thing, "flower", id)
	game.sound.effect("plant", 1.3, 0.7)
	return true


func put_away(thing: Dictionary) -> void:
	if thing.id == "clay_vase" and own(thing, "flower") != null:  # One flower alone goes back. What was arranged stays in its pot.
		Arranging.empty(game.sim, thing)
	for busy: Dictionary in [_pot, _web, _easel]:
		if not busy.is_empty() and int(busy.uid) == int(thing.uid):
			if busy == _pot:
				_leave()
			elif busy == _web:
				_step_back()
			else:
				_easel_t = 0.0
				_easel = {}


# --- The loom -----------------------------------------------------------------------------------------------------


## Up to the front of it, where the cloth is made, or to wherever there is room.
func _to_loom(loom: Dictionary) -> void:
	var ahead := node_of(loom).basis.z
	var way := Vector2i(roundi(ahead.x), roundi(ahead.z))
	var before: Array[Vector2i] = []
	for cell: Vector2i in game.sim.own_cells(loom.id, Sim.tile_of(loom), int(loom.turn)):
		var tile := cell + way
		if game.open_at_home(tile) and game.home.can_cross(tile, -way) and game.sim.terrace_of(tile) == game.sim.terrace_of(cell):
			before.append(tile)
	var at_loom := func() -> void:
		var node := node_of(loom)
		if still(loom).is_empty() or node == null:
			return
		var to: Vector3 = node.position - game.person.position
		game.person.rotation.y = atan2(to.x, to.z)
		_filling = -1
		_web = loom
		_rows = 1.0
		lay_out()
		var front := node.global_basis.z
		_look_at_work(loom, node.to_global(Vector3(0, 0.62, 0)), SEEN.loom, func() -> bool: return not _web.is_empty(), {"front": atan2(front.x, front.z), "low": 0.36})
		if Models.stripes_of(loom.get("look")).is_empty() and not game.sim.seen("wove"):
			say("weave")
	if before.is_empty() or game.walker.tile not in before and game.walker.find_path(game.walker.tile, {before[0]: true, before[-1]: true}).is_empty():
		go_to(loom, at_loom, false)
	else:
		game.walker.go(before, false, at_loom)


func fill(cloth: Cloth) -> void:
	if _filling >= 0:
		for id: String in game.sim.state.bag.gifts:
			if PotteryModels.FLOWERS.has(Crosses.like(id)) and int(game.sim.state.bag.gifts[id]) > 0:
				game.satchel.add_gift(id)
		return
	var stripes: Array = Models.stripes_of(_web.get("look"))
	if not stripes.is_empty():
		var rug := {"kind": "take", "id": "woven_rug", "picture": game.satchel.picture_of("woven_rug", "~" + ",".join(stripes)), "paint": "woven_rug:~" + ",".join(stripes),
			"name": "Take it off", "under": Satchel.list({"fibre": 2})}
		var short := 2 - int(game.sim.state.bag.materials.get("fibre", 0))
		if short > 0:
			rug.short = Satchel.list({"fibre": short}) + " more"
			rug.from = "fibre"
		cloth.things.append(rug)
		var keep_it := {"kind": "cloth", "id": Weaving.CLOTH, "picture": game.satchel.picture_of(Weaving.CLOTH), "name": "Keep as cloth", "under": _takes(Weaving.cost_of(stripes.size(), game.sim))}
		if not Weaving.can_keep(game.sim, stripes.size()):
			var lacks := int(Weaving.cost_of(stripes.size()).fibre) - Carry.at_hand(game.sim, "fibre")
			keep_it.short = Satchel.list({"fibre": lacks}) + " more"
			keep_it.from = "fibre"
		cloth.things.append(keep_it)
		cloth.things.append({"kind": "unpick", "id": stripes[-1], "picture": _wool(stripes[-1]), "name": "Unpick", "under": "the last one"})
	if stripes.size() < 5:
		for id: String in Pottery.colours(game.sim):
			if id != "":
				cloth.things.append({"kind": "stripe", "id": id, "picture": _wool(id), "name": "White" if id == Pottery.WHITE else Dressing._first_up(_colour_name(id)), "under": "wool"})


func _takes(cost: Dictionary) -> String:
	if cost.has(Tailoring.WOOL):
		return Sayings.rows(game.words.scarves.rows.format({"n": cost[Tailoring.WOOL]}))
	return "%d cotton" % int(cost[Fleece.COTTON]) if cost.has(Fleece.COTTON) else Satchel.list(cost)


func _colour_name(id: String) -> String:
	return Satchel.SHORT_NAMES.get(game.content.name_of(id), game.content.name_of(id))


## A ball of wool in this colour, for the cloth.
func _wool(id: String) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	var key := "wool:" + id
	if not pictures.has(key) and not pictures.is_empty():
		var m := MeshKit.new(3)
		var color := Pottery.colour(id)
		m.glow = -2.6
		m.ball(Vector3(0, 0.27, 0), 0.25, color.darkened(0.12), 16, 11)
		for i in 9:  # Wound every way.
			var turn := Basis.from_euler(Vector3(i * 0.9, i * 1.7, i * 0.4))
			m.tube(range(17).map(func(k: int) -> Vector3: return Vector3(0, 0.27, 0) + turn * Vector3(cos(k * TAU / 16.0), sin(k * TAU / 16.0), 0.10 * (i % 3 - 1)) * 0.25), range(17).map(func(_k: int) -> float: return 0.021), m.vary(color, 0.05), 5, 24)
		_draw_wool(key, m.mesh())
	return pictures.get(key)


func _draw_wool(key: String, mesh: Mesh) -> void:
	await Thumbs.add(game.hud.thumbs, game.look, self, key, [[mesh], 0.72, 0.62], null)
	if game.hud.cloth.open and game.satchel.mode == "home:" + set_name:
		game.satchel.fill()


func act(choice: Dictionary) -> void:
	if choice.kind == "gift":
		var vase: Dictionary = game.sim.by_uid(_filling)
		if not vase.is_empty():
			given(vase, "gift", choice.id)
		_filling = -1
		game.hud.cloth.open = false
		return
	if _web.is_empty() or still(_web).is_empty():
		return
	var stripes: Array = Models.stripes_of(_web.get("look")).duplicate()
	match choice.kind:
		"stripe":
			stripes.append(choice.id)
			keep(_web, "stripes", stripes)
			_rows = 0.0
			_weaving = true
			game.sim.mark_seen("wove")
			used(_web)
			game.hud.hush()
			game.sound.effect("cloth", 1.1, 0.6)
			if stripes.size() == 5:
				say("no_room", 3.0)
		"unpick":
			stripes.pop_back()
			keep(_web, "stripes", stripes)
			_rows = 1.0
			_weaving = false
			game.sound.effect("rope", 1.2, 0.6)
		"take":
			_take_rug(stripes)
			return
		"cloth":
			_keep_cloth(stripes)
			return
	game.satchel.fill()
	game.hud.cloth.slide = 0.0 if stripes.size() == 1 and choice.kind == "stripe" else clampf(game.hud.cloth.slide, 0.0, game.hud.cloth.widest())


func _take_rug(stripes: Array) -> void:
	var bag: Dictionary = game.sim.state.bag
	if int(bag.materials.get("fibre", 0)) < 2:
		return
	bag.materials.fibre = int(bag.materials.fibre) - 2
	bag.stored_items.append({"id": "woven_rug", "from_place": bag.material_sources.get("fibre", game.sim.state.crab.place), "skin": null, "look": {"stripes": stripes}})
	_web.look.erase("stripes")
	_comes_off(ObjectModels.get_mesh("woven_rug", "~" + ",".join(stripes)))
	say("kept_rug", 3.0)


## The web is cut from the loom and folded: a piece of cloth for every stripe.
func _keep_cloth(stripes: Array) -> void:
	var known: bool = game.sim.seen("made:cloth")
	var n := Weaving.keep(game.sim, _web, stripes)
	if n == 0:
		return
	_comes_off(FurnitureModels.SETS.yard.pile(Weaving.CLOTH))
	say("kept_cloth", 5.0 if known else 7.0)


func _comes_off(mesh: Mesh) -> void:
	var flying := Node3D.new()
	game.add_child(flying)
	game.look.put_mesh(mesh, flying)
	flying.global_position = node_of(_web).to_global(Vector3(0, 0.7, 0.35))
	flying.global_basis = node_of(_web).global_basis.orthonormalized() * Basis(Vector3.RIGHT, 1.25)
	flying.scale = Vector3.ONE * 0.6
	game.sim.dirty = true
	game.home.refresh()
	game.hud.cloth.open = false
	game.sound.effect("cloth", 0.85, 0.9)
	game.into_satchel(flying, flying.queue_free)


## The shuttle goes across once for every row, and the row is there behind it.
func _weave(dt: float) -> void:
	var node := node_of(_web)
	if node == null or not game.hud.cloth.open or game.satchel.mode != "home:" + set_name:
		_step_back()
		return
	if not _weaving:
		return
	_hum("weave")
	var before := int(_rows * Models.ROWS_EACH)
	_rows = minf(1.0, _rows + dt / WEAVING)
	var stripes: Array = Models.stripes_of(_web.get("look"))
	var cloth: MeshInstance3D = node.get_node_or_null("cloth")
	if cloth and (int(_rows * Models.ROWS_EACH) != before or _rows <= dt / WEAVING + 0.001):
		cloth.mesh = Models.on_loom(stripes, _rows)
		if int(_rows * Models.ROWS_EACH) % 2:
			game.sound.effect("tap", 0.8 + 0.06 * stripes.size(), 0.4)
	var shuttle := part_of(_web, "shuttle")
	if shuttle:
		var across := pingpong(_rows * Models.ROWS_EACH, 1.0)
		var y: float = Models.WEB.position.y + 0.05 + (stripes.size() - 1 + _rows) * Models.WEB.size.y * 0.86 / 5.0
		var rest: Vector3 = Models.MOVES.loom.shuttle
		shuttle.position = Models._on_web(lerpf(0.60, -0.60, smoothstep(0.0, 1.0, across)), y, 0.12)
		if _rows >= 1.0:
			shuttle.position = Models._on_web(rest.x, y, 0.10)
	game.person.action = "stir" if _rows < 1.0 else ""
	if _rows >= 1.0:
		_weaving = false
		game.sound.effect("pluck", pow(2.0, [0, 4, 7, 9, 12][clampi(stripes.size() - 1, 0, 4)] / 12.0), 0.4)


func _step_back() -> void:
	if _weaving and node_of(_web) and node_of(_web).has_node("cloth"):
		node_of(_web).get_node("cloth").mesh = Models.on_loom(Models.stripes_of(_web.get("look")), 1.0)
	_weaving = false
	_web = {}
	if game.person.action == "stir":
		game.person.action = ""
	game.close.stop_work()


# --- The easel ----------------------------------------------------------------------------------------------------


func _at_easel(uid: int) -> void:
	var easel: Dictionary = game.sim.by_uid(uid)
	if easel.is_empty() or _easel_t > 0.0:
		return
	if own(easel, "painting") != null:
		_take_down(easel)
		return
	var image: Image = await _view()
	if still(easel).is_empty() or node_of(easel) == null or not is_inside_tree():
		return
	_easel_at = Paintings.add(game.sim, image, game.clock.now())
	_easel = easel
	_easel_t = PAINTING
	keep(easel, "painting", _easel_at)
	_show_painted(0.0)
	game.person.action = "paint"


## What the player sees, as a small picture wider than it is high.
func _view() -> Image:
	if DisplayServer.get_name() == "headless":  # Nothing is drawn there, so it is made up.
		var made := Image.create(48, 36, false, Image.FORMAT_RGB8)
		for y in 36:
			for x in 48:
				made.set_pixel(x, y, Color.from_hsv(fposmod(0.55 - y * 0.008, 1.0), 0.4 + 0.01 * x, 0.9 - 0.01 * y))
		return made
	var small := SubViewport.new()
	small.size = Vector2i(192, 144)
	small.render_target_update_mode = SubViewport.UPDATE_ONCE
	small.world_3d = game.view.get_world_3d()
	add_child(small)
	var eye := Camera3D.new()
	eye.environment = game.view.environment
	eye.near = game.view.near
	eye.far = game.view.far
	eye.fov = 40.0
	small.add_child(eye)
	eye.global_transform = game.view.global_transform
	eye.global_position += eye.global_basis.z * maxf(0.0, 1.0 - game.view.zoom) * View.SHOTS[game.rooms.shot()].distance  # A step back, for a view and not a lawn.
	eye.rotate_object_local(Vector3.RIGHT, 0.12)
	game.look.leave_nothing_out(true)
	game.crab.leave_nothing_out()
	get_tree().call_group("crowd", "look_from", eye, float(small.size.x))
	get_tree().call_group("batches", "suit", 2.0 * tan(deg_to_rad(eye.fov) * 0.5) / small.size.y)
	await RenderingServer.frame_post_draw
	get_tree().call_group("crowd", "look_from", null)
	game.look.leave_nothing_out(false)
	get_tree().call_group("batches", "suit", 0.0)
	var image := small.get_texture().get_image()
	small.queue_free()
	image.convert(Image.FORMAT_RGB8)
	image.adjust_bcs(1.22, 1.0, 0.82)  # Out in the light, paint is darker than it was in the tin.
	return image


func _show_painted(much: float) -> void:
	var node := node_of(_easel)
	if node and node.has_node("picture"):
		node.get_node("picture").mesh = Models.begun(game.sim, _easel_at, much)


func _paint(dt: float) -> void:
	if still(_easel).is_empty() or node_of(_easel) == null:
		_easel_t = 0.0
		return
	var before := _easel_t
	_easel_t -= dt
	if int(before * 14.0) != int(_easel_t * 14.0) or _easel_t <= 0.0:
		_show_painted(1.0 - maxf(0.0, _easel_t) / PAINTING)
		if int(before * 7.0) != int(_easel_t * 7.0):
			game.sound.effect("tap", randf_range(1.2, 1.6), 0.25)
	if _easel_t <= 0.0:
		game.home.pop(int(_easel.uid), 0.06)
		game.sound.effect("make", 1.1, 0.6)
		if game.person.action == "paint":
			game.person.action = ""
		_easel = {}


func finish() -> void:
	if _easel_t > 0.0:
		_show_painted(1.0)
		_easel_t = 0.0
		_easel = {}


func _take_down(easel: Dictionary) -> void:
	var id: String = own(easel, "painting", "")
	var flying := Node3D.new()
	game.add_child(flying)
	game.look.put_mesh(Paintings.mesh(game.sim, id, Models.CANVAS.x, Models.CANVAS.y), flying)
	flying.global_transform = node_of(easel).global_transform * Models.canvas()
	easel.look.erase("painting")
	game.sim.state.bag.stored_items.append({"id": "painting", "from_place": game.sim.state.crab.place, "skin": null, "look": {"painting": id}})
	game.sim.dirty = true
	game.home.refresh()
	game.sound.play("pick")
	game.into_satchel(flying, flying.queue_free)
	say("took_down", 2.6)
