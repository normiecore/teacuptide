class_name WildPlay
extends Node
## What can be done with a plant that grows ashore by itself. A touch does nothing to it: small buttons lie beside it for a
## few seconds, as at home (play/arrange.gd): pick from it, dig it up, or clear it, with Undo afterwards. Where it stood is bare ground
## that a touch offers to let grow again. Nothing says any of this before somebody has touched one.
## A plant in a bed out there has its name and its buttons in the same way (`touched_bed`): play/field.gd and play/beds.gd.
## Anything else out there that a touch would use something up for asks with `ask`.
## A tree that is too big to dig up may have a cutting to spare (`touched_tree`, core/cuttings.gd).
## Big palms and pandanus have a fruit to pick (`touched_fruit`, core/wild_fruit.gd).
## The rules are in core/wild.gd.

const STAY := 5.0  ## Seconds the buttons lie there, with the name and when it is ripe. Longer with larger words.
const UNDO := 9.0
const FROM_FAR := 8.0  ## For what is across the picture from where a thumb rests.
const GONE := -9.0  ## They were sent away, and go at once. Otherwise they fade.
const FAR := 7.0  ## Metres from the plant at which they go.
const GROUND := 0.75  ## Bare ground is small, and a touch beside it is for a walk.

var game: Node
var tokens: Array[Dictionary] = []  ## {kind, says, at, press}
var _area: Shore
var _id := ""
var _bed: Node  ## Whose bed `_id` is, field or beds, or nobody's for a wild plant.
var _tree := {}  ## Or the big tree it is: {id, place, foot, high}, where `foot` is in the world. One with something to pick has `fruit`: its name in WildFruit.TREES.
var _asks := {}  ## Something else that asks first: {where: its place in the world, offers: [[kind, says, what it does]]}.
var _left := 0.0
var _out := 0.0  ## 0 is gone, 1 is there.
var _for := []  ## The bare ground that the satchel is open for, and what is to go there: [Shore, id, what].
var outdoors: OutdoorPlay
var company: BeachCompany  ## Whoever has come to sit by something of the player's.
var _undo := {}  ## The step that Undo takes back, while that is what lies there.
var _held := {}  ## A finger on one: {finger, i, from}.
var _look_in := 0.0
var _layer := Control.new()


func _init(main: Node) -> void:
	game = main
	outdoors = OutdoorPlay.new(main)
	company = BeachCompany.new(main)


func _ready() -> void:
	add_child(company)
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.draw.connect(_draw)
	_layer.visible = false
	game.hud._root.add_child(_layer)
	game.hud._root.move_child(_layer, 1)  # Words and the satchel lie over them.


## At home a plant can't be dug up on the first visit either.
func _may(area: Shore, id: String) -> bool:
	return not game.sim.is_first_visit() and Wild.kind_of(game.sim, area.place, id) != ""


# --- On the ground ------------------------------------------------------------------------------------------------


## Bare ground and what is coming up on it, whenever a place is laid out.
func lay_out(area: Shore) -> void:
	var gone := Wild.gone_at(game.sim, area.place)
	area.clear_trees((gone + Wild.own_at(game.sim, area.place).keys()).filter(func(id: String) -> bool: return Wild.is_tree(area.place, id)).map(area.spot))
	show_fruit(area)
	outdoors.lay_out(area)
	for id: String in gone:
		if not Outdoors.thing(game.sim, area.place, id).is_empty() and not Wild.is_young(game.sim, area.place, id):
			continue
		var tile := area.spot(id)
		var node := Node3D.new()
		area._stands_there.add_child(node)
		node.position = area.at(tile) + Vector3(0, Outdoors.lift(game.sim, area.place, id), 0)
		if not Wild.is_young(game.sim, area.place, id):
			game.look.put_mesh(PatchModels.bare_ground(), node, Vector3.ZERO, false)
			continue
		var kind := Wild.kind_of(game.sim, area.place, id)
		if kind == Wild.GRASS:
			game.look.put_mesh(PatchModels.stem(kind), node, Vector3.ZERO, false).scale = Vector3.ONE * 0.6
		else:
			var body := PlantModels.body(kind, Wild.stage(game.sim, area.place, id, game.clock.now()))
			var own := Wild.is_own(game.sim, area.place, id)
			game.look.put_mesh(body if own else PatchModels.unplanted(body), node)  # Dug earth at its foot says whose it is.
			if not own:
				game.look.put_mesh(PatchModels.rough(), node, Vector3.ZERO, false)
		area.patch_tiles[tile] = true  # Nobody walks through it.


func _middle(area: Shore, id: String) -> Vector3:
	return area.patch_middle(id) if area.patches.has(id) else area.to_global(area.at(area.spot(id)) + Vector3(0, 0.12, 0))


func _under(at: Vector2) -> Array:
	var best := ["", game.REACH * GROUND]
	if game.shore != null and not game.sim.is_first_visit():
		var area: Shore = game.ashore.part()
		for id: String in Wild.gone_at(game.sim, area.place):
			var away: float = game.ashore._gap_to(_middle(area, id), at)
			var cloth := outdoors.cloth_middle(area, id)
			if cloth != Vector3.INF:  # Its cloth is as much of it as the hamper.
				away = minf(away, game.ashore._gap_to(cloth, at))
			if away < best[1]:
				best = [id, away]
	return best if best[0] != "" else ["", INF]


func gap(at: Vector2) -> float:
	return _under(at)[1]


func tap(at: Vector2) -> bool:
	var id: String = _under(at)[0]
	if id == "":
		return false
	var area: Shore = game.ashore.part()
	if outdoors.is_by(area, id):  # They sit there already.
		game.sound.play("tap")
		touched(area, id)
		return true
	game.sound.play("step")
	game.walker.go([area.spot(id)] as Array[Vector2i], true, _look_at.bind(area, id))
	return true


func _look_at(area: Shore, id: String) -> void:
	if not _is_here(area) or id not in Wild.gone_at(game.sim, area.place):
		return
	if not Outdoors.thing(game.sim, area.place, id).is_empty() and not Wild.is_own(game.sim, area.place, id):
		_undo = {}
		outdoors.touched(area, id)
		touched(area, id)
		return
	var kind := Wild.kind_of(game.sim, area.place, id)
	var said := "coming" if Wild.is_young(game.sim, area.place, id) else "bare"
	if Wild.is_own(game.sim, area.place, id):
		touched(area, id)
		return
	game.hud.say(game.words.wild[said + ("_grass" if kind == Wild.GRASS else "")].format({"thing": game.content.name_of(kind).to_lower()}), 5.0)
	touched(area, id)


# --- The buttons --------------------------------------------------------------------------------------------------


## A flower or a leaf to pick is never taken by a touch alone. The player goes there, and chooses.
func ask_patch(area: Shore, id: String) -> bool:
	game.sound.play("step")
	game.walker.go([area.spot(id)] as Array[Vector2i], true)
	_undo = {}
	_bed = null
	_tree = {}
	_asks = {}
	_show(area, id, STAY)
	return true


## The same for whatever else a touch would use something up for. `where` gives its place in the world, `offers` are
## [kind, words, what it does]. `far` is for what is large enough to be touched from anywhere.
func ask(area: Shore, where: Callable, offers: Array, far := false) -> void:
	_undo = {}
	_bed = null
	_tree = {}
	_asks = {"where": where, "offers": offers, "far": far}
	_show(area, "", FROM_FAR if far else STAY)


## The next touch was for something else.
func leave() -> void:
	if _undo.is_empty():
		_left = GONE


func _is_shown() -> bool:
	return _id != "" or not _asks.is_empty()


func _is_ripe(area: Shore, id: String) -> bool:
	return area.patches.has(id) and area.patches[id].gift.visible and game.content.plants.has(area.patches[id].kind)


## The player stands beside it and has just picked from it, or seen that there is nothing to pick.
func touched(area: Shore, id: String) -> void:
	if not _is_here(area) or not _may(area, id):
		return
	_undo = {}
	_bed = null
	_tree = {}
	_asks = {}
	_show(area, id, STAY)


## The player has just watered or picked a plant in a bed, or touched one that has something to pick or wants nothing.
func touched_bed(whose: Node, area: Shore, id: String) -> void:
	_undo = {}
	_asks = {}
	_bed = whose
	_tree = {}
	_show(area, id, STAY)


## The player has just gone up to a big tree or bush, `what` in Cuttings.AT, whose foot is there in the world. Says what is
## to be had from it, and returns "" or, while the place doesn't let go of any yet, a word about that.
func touched_tree(area: Shore, what: String, foot: Vector3, high: float) -> String:
	var place: String = Shore.BESIDE.get(area.place, area.place)
	var id := Cuttings.at(place, what)
	if id == "" or game.sim.is_first_visit():
		return ""
	if not Cuttings.is_open(game.sim, place):
		return game.words.cuttings.before
	_undo = {}
	_bed = null
	_asks = {}
	var in_land: Vector3 = area.landing().to_local(foot)
	_tree = {"id": id, "place": place, "foot": foot, "high": high, "spot": Cuttings.tree_on(area.place, Shore.tile_under(in_land.x, in_land.z) - area._origin)}
	_show(area, id, STAY)
	if not game.sim.seen("cutting") and game.hud.toast_text() == "":
		game.hud.say(game.words.cuttings.first, 5.0)
	return ""


## The player has just gone up to a tile that a big tree with something to pick stands on. Returns whether it has buttons
## or a name beside it now.
func touched_fruit(area: Shore, tile: Vector2i) -> bool:
	var place: String = Shore.BESIDE.get(area.place, area.place)
	var tree: String = area.bears_on.get(tile, "")
	var id := WildFruit.on(game.sim, place, tree)
	if id == "" or not game.sim.seen("made"):  # The first evening is measured out by hand.
		return false
	_undo = {}
	_bed = null
	_asks = {}
	var land: Shore = area.landing()
	_tree = {"id": id, "place": place, "foot": land.to_global(land.at(_tile_of(area, tree))), "high": 3.0, "spot": "", "fruit": tree, "cut": Cuttings.at(place, area.kinds.get(tile, "")) == id}
	_show(area, id, STAY)
	if not game.sim.seen("wild_fruit") and game.hud.toast_text() == "":
		game.hud.say(game.words.wild_fruit["cut" if _tree.cut else "first"], 5.0)
	return true


## On the shared grid.
func _tile_of(area: Shore, tree: String) -> Vector2i:
	return Cuttings.tile_of(tree) + (Vector2i.ZERO if Shore.BESIDE.has(area.place) else area._origin)


## Whoever draws that tree: the place, or the rest of a long beach.
func _bearer(area: Shore, tree: String) -> Shore:
	for each: Shore in area.landing().grounds():
		if each.bears.has(tree) and Shore.BESIDE.get(each.place, each.place) == Shore.BESIDE.get(area.place, area.place):
			return each
	return area


## Every tree of a place with its fruit on or off, as it is now.
func show_fruit(area: Shore) -> void:
	var bare := WildFruit.bare(game.sim, area.place, game.clock.now())
	area.show_fruit(bare)
	if area.aside:
		area.aside.show_fruit(bare)


## One comes down from up there into the satchel.
func _pick_fruit(area: Shore, id: String) -> void:
	var step_ := WildFruit.take(game.sim, _tree.place, _tree.fruit, game.clock.now())
	if step_.is_empty():
		_forget()
		return
	var on := _bearer(area, _tree.fruit)
	var flying := Node3D.new()
	game.add_child(flying)
	game.look.put_mesh(PlantModels.gift(id), flying)
	flying.global_position = area.landing().to_global(on.bears[_tree.fruit][1]) if on.bears.has(_tree.fruit) else _tree.foot + Vector3(0, 1.5, 0)
	game.into_satchel(flying, flying.queue_free)
	on.show_fruit(WildFruit.bare(game.sim, _tree.place, game.clock.now()))
	game.beds.busy_with("pick", "pick")
	game.buzz(0.4)
	game.sim.mark_seen("wild_fruit")
	game.hud.got(Sayings.capital(game.content.plants[id].gift))
	game.save()
	_undo = step_
	_show(area, id, UNDO)


func _show(area: Shore, id: String, seconds: float) -> void:
	_area = area
	_id = id
	_left = seconds
	_held = {}
	tokens.clear()
	var kinds := []
	if not _undo.is_empty():
		kinds = ["undo"]
	elif _tree.has("fruit"):
		if WildFruit.is_ripe(game.sim, _tree.place, _tree.fruit, game.clock.now()):
			kinds = ["pick"]
		if _tree.cut and Cuttings.is_ready(game.sim, _tree.place, id, game.clock.now()):
			kinds.append("cut")
	elif not _tree.is_empty():
		if Cuttings.is_ready(game.sim, _tree.place, _tree.id, game.clock.now()):
			kinds.append("cut")
		if _tree.spot != "":
			kinds.append("clear")
	elif not _asks.is_empty():
		for offer: Array in _asks.offers:
			tokens.append({"kind": offer[0], "says": offer[1], "do": offer[2], "at": Vector2.INF, "press": 0.0})
	elif _bed:
		kinds = ["all", "dig"] if _bed.is_ripe(area.place, id) else ["sow", "dig"] if _bed.can_sow_on(area.place, id) else ["dig"]
	elif not Outdoors.thing(game.sim, area.place, id).is_empty() and not Wild.is_own(game.sim, area.place, id):
		kinds = outdoors.offers(area, id)
	elif Wild.is_young(game.sim, area.place, id):
		kinds = ["dig" if Wild.is_own(game.sim, area.place, id) else "clear"]
	elif Wild.is_gone(game.sim, area.place, id):
		kinds = ["back"] if Wild.can_put_back(game.sim, area.place, id) else ["grow"]
		if not Wild.could_plant(game.sim, area.place, id).is_empty():
			kinds.append("plant")
		if not Outdoors.could_put(game.sim, area.place, id).is_empty():
			kinds.append("put")
	else:
		if _is_ripe(area, id):
			kinds.append("pick")
		if Wild.is_own(game.sim, area.place, id):
			kinds.append("dig")
			for kind: String in kinds:
				tokens.append({"kind": kind, "says": game.words.wild[kind], "at": Vector2.INF, "press": 0.0})
			return
		if _may(area, id):
			kinds.append_array(["clear"] if Wild.kind_of(game.sim, area.place, id) == Wild.GRASS else ["dig", "clear"])
	for kind: String in kinds:
		tokens.append({"kind": "back" if kind == "undo" else kind, "says": game.words.cuttings.cut if kind == "cut" else game.words.wild[_bed.PICKS if kind == "all" else _bed.SOWS if kind == "sow" else kind], "at": Vector2.INF, "press": 0.0})


## Whether what they are at is a big tree, for as long as its buttons or its name lie there.
func is_at_tree() -> bool:
	return not _tree.is_empty()


## Whether it is a big tree that has just been gone up to.
func has_tree() -> bool:
	return not _tree.is_empty() and _left > STAY - 0.5


## Of the plant that has buttons beside it, if it stands in a bed.
func plant_name() -> String:
	var grows: Array = _bed.plant_at(_area.place, _id) if _bed else []
	return "" if grows.is_empty() else game.content.name_of(grows[0])


func _is_here(area: Shore) -> bool:
	return game.shore != null and is_instance_valid(area) and (game.ashore.part() == area or not _asks.is_empty() and area in game.shore.parts() or not _tree.is_empty() and area in game.shore.grounds())


func _is_calm() -> bool:
	return game.mode == game.Mode.SHORE and (not game.hud.is_open() or not _asks.is_empty() and game.hud.has_bubble()) and not game.hud.cloth.open and not game.hud.framing and not game.hands.busy() \
			and not game.crabs.busy() and not game.close.has_view()


func step(dt: float) -> void:
	outdoors.step(dt)
	company.step(dt)
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 1.0
		_look_after()
	if not _is_shown():
		return
	if not is_instance_valid(_area) or not _is_here(_area):
		if not (is_instance_valid(_area) and game.shore and _area in game.shore.parts() and game.walker.is_walking() and _left > 0.0):
			_forget()  # Else they are on the way over from the next part of the land.
		return
	if _held.is_empty() and not (game.walker.is_walking() and _left > 0.0):  # Not on the way there.
		_left -= dt / maxf(1.0, Paper.text / Paper.NORMAL)
	var middle: Vector3 = _asks.where.call() if not _asks.is_empty() else _tree.foot + Vector3(0, 0.8, 0) if not _tree.is_empty() else _bed.middle(_area.place, _id) if _bed else _middle(_area, _id)
	var here: bool = _left > 0.0 and _is_calm() and (_asks.get("far", false) or middle.distance_to(game.person.global_position) < FAR) and not game.view.is_position_behind(middle) and _place(dt)
	_out = move_toward(_out, float(here), dt * (5.0 if here else 1.6 if _left <= 0.0 and _left > GONE * 0.5 else 4.0))
	_layer.visible = _out > 0.0
	if _out <= 0.0 and _left <= 0.0:
		_forget()
	_layer.queue_redraw()


func _forget() -> void:
	_id = ""
	_bed = null
	_tree = {}
	_area = null
	_undo = {}
	_asks = {}
	_held = {}
	_out = 0.0
	tokens.clear()
	_layer.visible = false


## What has grown up again is a plant like any other from then on.
func _look_after() -> void:
	if game.shore == null or not game.ashore.is_dressed() or game.walker.is_walking():
		if game.mode == game.Mode.HOME and not game.sim.is_walking():
			return
	if game.shore and game.ashore.is_dressed():
		for area: Shore in game.shore.parts():
			show_fruit(area)
	for place: String in Wild.look_after(game.sim, game.clock.now()):
		for area: Shore in game.ashore.land().parts():
			if area.place == place:
				game.ashore._lay_out(area)


func _what_stands() -> Rect2:
	if not _tree.is_empty():  # As much of it as is beside the player. The rest may be off the top of the screen.
		var low: Vector2 = game.view.unproject_position(_tree.foot)
		return Rect2(low, Vector2.ZERO).expand(game.view.unproject_position(_tree.foot + Vector3(0, minf(_tree.high, 1.5), 0))).grow_individual(26, 0, 26, 8.0 + (Paper.pt(40) if _tree.has("fruit") else 0))
	if not _asks.is_empty():
		return Rect2(game.view.unproject_position(_asks.where.call()), Vector2.ZERO).grow_individual(26, 20, 26, 20)
	if _bed:
		var grows: Array = _bed.plant_at(_area.place, _id)
		var mid: Vector3 = _bed.middle(_area.place, _id)
		var half: float = 0.1 if grows.is_empty() else PlantModels.height(grows[0], grows[1]) * 0.5
		var low: Vector2 = game.view.unproject_position(mid - Vector3(0, minf(half, 0.7), 0))
		return Rect2(low, Vector2.ZERO).expand(game.view.unproject_position(mid + Vector3(0, half, 0))).grow_individual(26, 0, 26, 8)
	var foot := _area.to_global(_area.at(_area.spot(_id)))
	var kind := Wild.kind_of(game.sim, _area.place, _id)
	var high: float = PatchModels.high(kind) if _area.patches.has(_id) else 0.35
	var thing := Outdoors.thing(game.sim, _area.place, _id)
	if not thing.is_empty():
		high = ObjectModels.height(thing.id) + (high if Wild.is_own(game.sim, _area.place, _id) else 0.0)
	var a: Vector2 = game.view.unproject_position(foot)
	var b: Vector2 = game.view.unproject_position(foot + Vector3(0, high, 0))
	return Rect2(a, Vector2.ZERO).expand(b).grow_individual(26, 0, 26, 8)


## Under it, or over it, or low on the screen, and rather not over the player.
func _place(dt: float) -> bool:
	var rect := _what_stands()
	var room: Rect2 = game.arrange._room()
	if not room.intersects(rect):
		return false
	var r: float = Arrange.SIZE * game.arrange._scale()
	var wide := 0.0
	for token in tokens:
		wide = maxf(wide, game.arrange._bold.get_string_size(token.says, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(15)).x + 10.0)
	wide = maxf(wide, Arrange.GAP * game.arrange._scale())
	var under := float(Paper.pt(17))
	var person: Vector2 = game.view.unproject_position(game.person.global_position + Vector3(0, 0.8, 0))
	var half := wide * tokens.size() * 0.5
	var best := Vector2.INF
	var least := INF
	for each: Array in [[Vector2(rect.get_center().x, rect.end.y + r + 8.0), 0.0], [Vector2(rect.end.x + half + 6.0, rect.get_center().y), 25.0],
			[Vector2(rect.position.x - half - 6.0, rect.get_center().y), 30.0], [Vector2(rect.get_center().x, rect.position.y - r - under - Paper.pt(40)), 45.0]]:
		var at := Vector2(clampf(each[0].x, room.position.x + half, room.end.x - half), clampf(each[0].y, room.position.y + r, room.end.y - r - under))
		var takes := Rect2(at - Vector2(half, r), Vector2(half * 2.0, r * 2.0 + under))
		var cost: float = each[1] + at.distance_to(each[0]) + (60.0 if takes.grow(12.0).has_point(person) else 0.0) + (80.0 if takes.intersects(rect.grow(-6.0)) else 0.0)
		if cost < least:
			least = cost
			best = at
	for i in tokens.size():
		var to := best + Vector2(wide * (i - (tokens.size() - 1) * 0.5), 0)
		tokens[i].at = to if tokens[i].at == Vector2.INF or _out <= 0.0 else tokens[i].at.lerp(to, 1.0 - exp(-dt * 12.0))
		tokens[i].press = move_toward(tokens[i].press, 0.0, dt * 5.0) if _held.get("i", -1) != i else 1.0
	return true


func _draw() -> void:
	var words := []
	if not _tree.is_empty() and _undo.is_empty():
		var rect := _what_stands()
		var top := Vector2(rect.get_center().x, maxf(rect.position.y - Paper.pt(40), game.arrange._room().position.y - 20.0))
		var bears := _tree.has("fruit")
		if bears:  # At its foot, so that what hangs in it can be seen.
			top.y = rect.end.y - Paper.pt(24)
		var left: float = (WildFruit.back_at(game.sim, _tree.place, _tree.fruit) if bears else Cuttings.back_at(game.sim, _tree.place, _tree.id)) - game.clock.now()
		words = [[top, game.content.name_of(_tree.id), 18], [top + Vector2(0, Paper.pt(19)), (game.words.wild_fruit if bears else game.words.cuttings).next.format({"when": Guide.in_words(left / 3600.0, game.clock.local_hour())}) if left > 0.0 else game.words.wild.wild, 15]]
		game.arrange.draw_for(_layer, tokens.filter(func(t: Dictionary) -> bool: return t.at != Vector2.INF), words, _out)
		return
	var grows: Array = _bed.plant_at(_area.place, _id) if _bed and _undo.is_empty() else []
	if not grows.is_empty():
		var rect := _what_stands()
		var top := Vector2(rect.get_center().x, maxf(rect.position.y - Paper.pt(40), game.arrange._room().position.y - 20.0))
		words = [[top, plant_name(), 18]]
		if grows[2] > 0.0:
			words.append([top + Vector2(0, Paper.pt(19)), (game.words.beds.more if grows[1] == 2 else game.words.beds.bigger).format({
				"gift": game.content.plants[grows[0]].gift, "when": Guide.in_words(grows[2] / 3600.0, game.clock.local_hour())}), 15])
		for word: Array in words:  # Whole on the screen, also at the edge and with large words.
			var half: float = game.arrange._bold.get_string_size(word[1], HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(word[2])).x * 0.5 + 8.0
			word[0].x = clampf(word[0].x, half, maxf(half, _layer.get_viewport_rect().size.x - half))
	elif not _bed and _tree.is_empty() and _asks.is_empty() and _undo.is_empty() and (_area.patches.has(_id) or Wild.is_young(game.sim, _area.place, _id)):  # Whose it is: nobody's.
		var kind := Wild.kind_of(game.sim, _area.place, _id)
		var rect := _what_stands()
		var top := Vector2(rect.get_center().x, maxf(rect.position.y - Paper.pt(40), game.arrange._room().position.y - 20.0))
		words = [[top, game.words.wild.grass if kind == Wild.GRASS else game.content.name_of(kind), 18],
			[top + Vector2(0, Paper.pt(19)), _how_it_is(), 15]]
	elif not _bed and _tree.is_empty() and _asks.is_empty() and _undo.is_empty() and not Outdoors.thing(game.sim, _area.place, _id).is_empty():
		var rect := _what_stands()
		words = [[Vector2(rect.get_center().x, maxf(rect.position.y - Paper.pt(24), game.arrange._room().position.y)), game.content.name_of(Outdoors.thing(game.sim, _area.place, _id).id), 18]]
	game.arrange.draw_for(_layer, tokens.filter(func(t: Dictionary) -> bool: return t.at != Vector2.INF), words, _out)


## Under the name of a plant that isn't in a bed.
func _how_it_is() -> String:
	var now: float = game.clock.now()
	if not Wild.is_own(game.sim, _area.place, _id):
		return game.words.wild.wild if _area.patches.has(_id) else game.words.wild.young
	var left: float = Wild.up_at(game.sim, _area.place, _id) - now
	return game.words.wild.yours if left <= 0.0 else game.words.wild.growing.format({"when": Guide.in_words(left / 3600.0, game.clock.local_hour())})


# --- Touch --------------------------------------------------------------------------------------------------------


func token_at(at: Vector2) -> int:
	if _out > 0.5:
		for i in tokens.size():
			if tokens[i].at != Vector2.INF and tokens[i].at.distance_to(at) <= Arrange.SIZE * game.arrange._scale() + 1.0:
				return i
	return -1


## Whether a touch belongs to a button. One that slides was meant for the view and is handed on.
func takes(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.pressed:
		if not _held.is_empty():
			_hand_on()
			return false
		if not _is_shown() or game.fingers_down() > 0 or not _is_calm() or token_at(event.position) < 0:
			return false
		_held = {"finger": event.index, "i": token_at(event.position), "from": event.position}
		return true
	if _held.get("finger") != event.index:
		return false
	if event is InputEventScreenDrag:
		if event.position.distance_to(_held.from) > Arrange.SLIP:
			_hand_on()
			return false
		return true
	var i: int = _held.i
	_held = {}
	if i < tokens.size() and tokens[i].has("do"):
		var what: Callable = tokens[i]["do"]
		game.hud.hush()
		_forget()
		what.call()
	elif i < tokens.size():
		_act(tokens[i].kind)
	return true


func _hand_on() -> void:
	game._touches[_held.finger] = _held.from
	game._touch_from = _held.from
	game.forget_tap()
	_held = {}


func lose_finger() -> void:
	_held = {}


func _act(kind: String) -> void:
	var area := _area
	var id := _id
	var now: float = game.clock.now()
	var sim: Sim = game.sim
	game.hud.hush()
	if not _undo.is_empty():
		var step_ := _undo
		_undo = {}
		if _tree.has("fruit") and step_.has("kind"):
			if WildFruit.undo(sim, step_):
				_bearer(area, _tree.fruit).show_fruit(WildFruit.bare(sim, _tree.place, now))
				game.beds.busy_with("sow", "pick")
				game.save()
				_show(area, id, STAY * 0.5)
			else:
				game.hud.say(game.words.wild.undo_not, 4.0)
				_forget()
			return
		if not _tree.is_empty():
			if Cuttings.undo(sim, step_):
				game.beds.busy_with("sow", "pick")
				game.save()
				_show(area, id, STAY * 0.5)
			else:
				game.hud.say(game.words.cuttings.undo_not, 4.0)
				_forget()
			return
		if _bed:
			if _bed.undo(area.place, id, step_):
				game.beds.busy_with("sow", "pick")
				game.hands.puff(_bed.middle(area.place, id), 0.5)
				_show(area, id, STAY * 0.5)
			else:
				game.hud.say(game.words.wild.undo_not, 4.0)
				_forget()
			return
		if _is_on(area, id):
			_step_off(area, id)
		if Wild.undo(sim, step_):
			game.beds.busy_with("sow", "pick")
			_again(area, id)
		else:
			game.hud.say(game.words.wild.undo_not, 4.0)
			_forget()
		return
	if kind == "clear" and not _tree.is_empty():  # From here on it is a spot like any other.
		id = _tree.spot
		_tree = {}
		_take(area, id, kind)
		return
	match kind:
		"cut":
			_cut(area, id)
		"pick" when _tree.has("fruit"):
			_pick_fruit(area, id)
		"pick":
			_forget()
			game.walker.go([area.spot(id)] as Array[Vector2i], true, game.ashore._take_patch.bind(area, id))
		"all":
			_bed.pick_ripe(area.place, id)
			touched_bed(_bed, area, id)
		"sow":
			_bed.sow_on(area.place, id)
			touched_bed(_bed, area, id)
		"dig", "clear":
			if _bed:
				_take(area, id, kind)
				return
			game.walker.go([area.spot(id)] as Array[Vector2i], true, func() -> void:  # They may still be on the way.
				if _is_here(area) and not Wild.is_gone(sim, area.place, id):
					_take(area, id, kind))
		"plant", "put", "lay":
			_choose(area, id, kind)
		"turn", "take", "eat", "stow":
			_forget()
			_undo = outdoors.act(kind, area, id)
			game.beds.busy_with("sow", "scoop")
			game.ashore._lay_out(area)
			game.save()
			if kind != "eat":
				_show(area, id, UNDO if not _undo.is_empty() else STAY)
		"grow", "back":
			_step_off(area, id)
			var done := Wild.put_back(sim, area.place, id, now) if kind == "back" else Wild.let_grow(sim, area.place, id, now)
			if done:
				game.beds.busy_with("sow", "scoop")
				_again(area, id)


# --- One of the player's own --------------------------------------------------------------------------------------


## The satchel, laid out with what could go into the bare ground, stand on it, or lie on a table there: "plant", "put" or "lay".
func _choose(area: Shore, id: String, what: String) -> void:
	_forget()
	_for = [area, id, what]
	game.satchel.open("wild")
	game.hud.say(game.words.wild["choose" if what == "plant" else "choose_food" if what == "lay" and Outdoors.use(Outdoors.thing(game.sim, area.place, id)) == Outdoors.PICNIC else "choose_" + what], 4.0)


func fill(_cloth: Cloth) -> void:
	if _for.is_empty() or not is_instance_valid(_for[0]):
		return
	if _for[2] == "put":
		for each: Array in Outdoors.could_put(game.sim, _for[0].place, _for[1]):
			if each[0] in ["made", "lacks"]:  # What there is enough for at home says so.
				game.satchel._add_one_made(each[1])
			else:
				game.satchel.add_pot(each[1], each[2])
		return
	if _for[2] == "lay":
		for each: Array in outdoors.could_lay(Outdoors.thing(game.sim, _for[0].place, _for[1])):
			match each[0]:
				"dish": game.satchel.add_dish(each[1])
				"gift": game.satchel.add_gift(each[1])
				"keepsake": game.satchel.add_keepsake(each[1])
		return
	for each: Array in Wild.could_plant(game.sim, _for[0].place, _for[1]):
		if each[0] == "seed":
			game.satchel.add_seed(each[1])
		else:
			game.satchel.add_potted(each[1])


func act(thing: Dictionary) -> void:
	game.hud.cloth.open = false
	game.hud.hush()
	if _for.is_empty() or not is_instance_valid(_for[0]) or not _is_here(_for[0]):
		return
	var area: Shore = _for[0]
	var id: String = _for[1]
	var what: String = _for[2]
	_for = []
	if what == "lay":
		if Placing.set_on(game.sim, Outdoors.thing(game.sim, area.place, id), thing.kind, thing.id):
			game.hands.thud("table", 0.6)
			_again(area, id)
		return
	_step_off(area, id)
	var step_ := Outdoors.put(game.sim, area.place, id, thing.kind, thing.get("key", thing.id), game.clock.now()) if what == "put" else Wild.plant(game.sim, area.place, id, thing.kind, thing.id, game.clock.now())
	if step_.is_empty():
		return
	game.beds.busy_with("sow", "scoop")
	if what == "put":
		game.hands.thud(step_.put.id, 0.7)
	_again(area, id)
	_undo = step_
	_show(area, id, UNDO)


## It is standing there again, or beginning to.
func _again(area: Shore, id: String) -> void:
	game.hands.puff(_middle(area, id), 0.5)
	game.ashore._lay_out(area)
	game.save()
	_show(area, id, STAY * 0.5)


## A piece of a big tree goes into the satchel, and the tree stays as it is.
func _cut(area: Shore, id: String) -> void:
	var step_ := Cuttings.take(game.sim, _tree.place, id, game.clock.now())
	if step_.is_empty():
		_forget()
		return
	var flying := Node3D.new()
	game.add_child(flying)
	game.look.put_mesh(PatchModels.unplanted(PlantModels.body(id, 0)), flying)
	flying.global_position = _tree.foot + Vector3(0, 1.0, 0)
	game.into_satchel(flying, flying.queue_free)
	game.beds.busy_with("pick", "pick")
	game.buzz(0.4)
	game.sim.mark_seen("cutting")
	game.hud.got(game.words.cuttings.got % game.content.name_of(id))
	game.save()
	_undo = step_
	_show(area, id, UNDO)


## It goes into the satchel, whole or as what is left of it.
func _take(area: Shore, id: String, how: String) -> void:
	var sim: Sim = game.sim
	var now: float = game.clock.now()
	var grows: Array = _bed.plant_at(area.place, id) if _bed else []
	var kind: String = grows[0] if not grows.is_empty() else Wild.kind_of(sim, area.place, id)
	var stage: int = grows[1] if not grows.is_empty() else Wild.stage(sim, area.place, id, now) if Wild.is_young(sim, area.place, id) else 2
	var from: Vector3 = _bed.middle(area.place, id) if _bed else _middle(area, id)
	var step_: Dictionary = _bed.dig(area.place, id) if _bed else Wild.dig_up(sim, area.place, id, now) if how == "dig" else Wild.clear(sim, area.place, id, now)
	if step_.is_empty():
		_forget()
		return
	var called: String = game.content.name_of(kind)
	var got: Dictionary = step_.get("got", {})
	if how == "dig" or not got.is_empty():
		var flying := Node3D.new()
		game.add_child(flying)
		game.look.put_mesh(PlantModels.body(kind, stage) if how == "dig" else (PatchModels.gift(kind) if got.has("materials") or got.has("gifts") else Scenery.pickup("seed").mesh()), flying)
		flying.global_position = from
		game.into_satchel(flying, flying.queue_free)
	game.hands.puff(from, 0.7)
	game.beds.busy_with("sow" if how == "dig" else "pick", "scoop" if how == "dig" else "pick")
	game.buzz(0.4)
	if how == "dig":
		if sim.seen("dug"):
			game.hud.got(called)
		else:
			game.hud.say(game.words.hints.dug % called.to_lower(), 5.0)
		sim.mark_seen("dug")
	elif got.has("materials"):
		game.hud.got(Satchel.list({kind: got.materials}))
	elif got.has("gifts"):
		var gift: String = game.content.plants[kind].gift
		game.hud.got("%s, and a seed" % (Sayings.capital(gift)))
	elif got.has("seeds"):
		game.hud.got(game.words.cuttings.got % called if Cuttings.is_one(kind) else "%s seed" % called)
	if not _bed:
		game.ashore._lay_out(area)
	game.save()
	_undo = step_
	_show(area, id, UNDO)


func _is_on(area: Shore, id: String) -> bool:
	return game.walker.tile == area.spot(id)


## Nobody stands where a plant is about to.
func _step_off(area: Shore, id: String) -> void:
	if not _is_on(area, id):
		return
	var on: Vector2i = area.spot(id)
	for off: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
		if game.shore.can_walk(on + off):
			game.walker.go([on + off] as Array[Vector2i], false)
			return
