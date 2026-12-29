class_name FlowerBench
extends Node
## Arranging flowers at the workbench: the pot stands on it, seen close, and play/arranging.gd lies over the screen. The rules
## are in core/arranging.gd, and play/home/craft.gd has this beside the bench. What stands in the pot is saved with every
## touch, so there is no halfway: stepping back leaves it as it is.

const Models := preload("res://look/models/home/craft.gd")
const SEEN := [2.0, 0.48]  ## As in play/home/craft.gd.
const SMALL := 0.62  ## How large a pot stands on the bench and on a table.
const LOOKS := 1.0  ## Seconds between two looks at whether there is all it takes.
const FULL_TURN := 0.012

var game: Node
var set_of: HomeSet
var page: ArrangingPage
var _bench := {}
var _item := {}  ## What is being arranged, in the satchel or at home.
var _before := []  ## What stood in it when they began.
var _on: Node3D  ## It, on the bench.
var _pot: MeshInstance3D
var _stems: MeshInstance3D
var _held: MeshInstance3D  ## And what is in the finger.
var _fresh := true  ## Something has changed since it was drawn.
var _turned := 0.0
var _left := 0.0


func _init(from: HomeSet) -> void:
	set_of = from
	game = from.game


func new_home() -> void:
	_bench = {}
	_item = {}


func step(dt: float) -> void:
	if page != null:
		_arrange(dt)
	_left -= dt
	if _left <= 0.0:
		_left = LOOKS
		if game.sim.state.has("flowers") and not game.together.away.on():
			Arranging.notice(game.sim)
			if not game.sim.seen("flowers_told") and Arranging.can(game.sim) and game.mode == game.Mode.HOME:
				game.sim.mark_seen("flowers_told")
				game.nipper.later(set_of.line("fl_come"))


# --- The way in ---------------------------------------------------------------------------------------------------


## Whether this is a bench to arrange flowers at.
func offers(thing: Dictionary) -> bool:
	return thing.get("id") == Arranging.BENCH and not game.together.away.on() and Arranging.can(game.sim)


## A touch on a pot at home that has something in it, or could have. Returns whether that was all it was.
func touch(pot: Dictionary) -> bool:
	if not Arranging.holds_any(pot) and HomeSet.own(pot, "flower") == null:
		return false
	var can := []
	if Arranging.can(game.sim) and not bench().is_empty():
		can.append(["flowers", arrange.bind(int(pot.uid))])
	can.append(["take", func() -> void: set_of.go_to(pot, _take_all.bind(int(pot.uid)))])
	game.arrange.ask(pot, can)
	return true


## The nearest workbench that is here, in this room or out in the garden.
func bench() -> Dictionary:
	var best := {}
	for item: Dictionary in game.sim.state.home.items:
		if item.id == Arranging.BENCH and game.home.things.has(int(item.uid)):
			if best.is_empty() or game.home.things[int(item.uid)].position.distance_to(game.person.position) < game.home.things[int(best.uid)].position.distance_to(game.person.position):
				best = item
	return best


## Everything that stands in it goes back into the satchel.
func _take_all(uid: int) -> void:
	var pot: Dictionary = game.sim.by_uid(uid)
	if pot.is_empty():
		return
	var from: Vector3 = game.home.things[uid].to_global(Vector3(0, Arranging.mouth(pot.id, pot.look).x + 0.25, 0))
	var out := Arranging.empty(game.sim, pot)
	Bouquets.sweep(game.sim, pot)
	game.home.refresh()
	game.sound.play("pick")
	for i in mini(out.size(), 5):
		_fly(out[i], from + Vector3(0, 0.06 * i, 0))
	game.save()


func _fly(id: String, from: Vector3) -> void:
	var flying := Node3D.new()
	game.add_child(flying)
	game.look.put_mesh(PlantModels.gift(id) if game.content.plants.has(id) else FoodModels.keepsake(id) if id in Arranging.FINDS else PatchModels.gift(id) if id in Materials.FOUND else Scenery.pickup(id).mesh(), flying).scale = Vector3.ONE * 0.6
	flying.global_position = from
	game.into_satchel(flying, flying.queue_free)


## Arranges what is in a pot that stands at home, at the nearest bench.
func arrange(uid: int) -> void:
	var there := bench()
	if not there.is_empty():
		set_of.go_to(there, func() -> void: begin(int(there.uid), game.sim.by_uid(uid)), false)


func open(thing: Dictionary) -> void:
	set_of.go_to(thing, func() -> void: begin(int(thing.uid), {}, true), false)


# --- At the bench -------------------------------------------------------------------------------------------------


## `pot` is one that stands at home, or {} to choose one from the satchel.
func begin(uid: int, pot := {}, returns := false) -> void:
	var at: Dictionary = game.sim.by_uid(uid)
	if at.is_empty() or page != null or game.hud.is_open() or game.hud.cloth.open:  # What was opened on the way comes first.
		return
	_bench = at
	var node := set_of.node_of(at)
	page = ArrangingPage.new(game.hud._safe)
	set_of._look_at_work(at, node.to_global(Models.BENCH + Vector3(0, -0.02, 0)), SEEN, func() -> bool: return page != null, {"without": [int(pot.uid)]} if not pot.is_empty() else {})
	var side: float = game.close.side_of(node)
	_on = Node3D.new()
	node.add_child(_on)
	_on.position = Models.BENCH
	_on.scale = Vector3.ONE * SMALL
	_turned = side
	_on.rotation.y = side
	_pot = _part()
	_stems = _part()
	_held = _part()
	page.said = game.content.said.craft
	page.returns = returns
	page.counts = func(id: String) -> int: return Arranging.have(game.sim, id)
	page.picture = func(id: String) -> Texture2D: return game.hud.thumbs.get("gift:" + id if game.content.plants.has(id) else id)
	page.project = func(p: Vector3) -> Vector2: return game.view.unproject_position(_on.to_global(p))
	page.ray = func(at_point: Vector2) -> Array:
		var from: Vector3 = _on.to_local(game.view.project_ray_origin(at_point))
		return [from, (_on.to_local(game.view.project_ray_origin(at_point) + game.view.project_ray_normal(at_point)) - from).normalized()]
	page.buttons = func(on: Control, buttons: Array) -> void: game.arrange.draw_for(on, buttons, [], 1.0)
	page.put = func(stems: Array) -> bool: return Arranging.set_stems(game.sim, _item, stems)
	page.kept.connect(_keep)
	page.done.connect(leave)
	page.back.connect(_back)
	page.chosen.connect(func(i: int) -> void: _take(page.pots[i].item))
	page.turned.connect(func(by: float) -> void: _turned += by * FULL_TURN)
	page.extra.connect(_dress)
	page.moved.connect(func() -> void: _fresh = true)
	page.placed.connect(_went_in)
	page.lifted.connect(_came_out)
	_learn()
	game.hud.hush()
	game.hud.framing = true
	game.hud.show_dial(false)
	game.hud.show_page(page)
	if pot.is_empty():
		_choose()
	else:
		page.swaps = false
		_take(pot)


func _part() -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.material_override = game.look.joined  # Finer marks than other things have, for being so close.
	_on.add_child(part)
	return part


## What the page may offer, as far as they have come.
func _learn() -> void:
	page.most = Arranging.most(game.sim)
	page.total = Arranging.count(game.sim)
	page.steps = Arranging.ahead(game.sim)


## Lays out the pots in the satchel. One that was being arranged is done with.
func _choose() -> void:
	_finish()
	_item = {}
	page.begin([], page.rim)
	page.choosing = true
	page.pots = Arranging.pots(game.sim).map(func(item: Dictionary) -> Dictionary:
		var dye := FurnitureModels.dye_of(item)
		return {"item": item, "name": (game.content.name_of(item.id) as String).trim_prefix("Clay ").capitalize(), "picture": func() -> Texture2D: return game.satchel.picture_of(item.id, dye)})
	page.help = set_of.line("fl_no_pot") if page.pots.is_empty() else page.says_about() if page.most < 9 else ""
	page.extras = []
	if Arranging.knows(game.sim, Arranging.PAPER):  # It needs no pot at all.
		page.help = page.says_about() if page.most < 9 else ""
		page.pots.push_front({"item": {}, "name": "Bouquet", "picture": func() -> Texture2D: return game.satchel.picture_of(Bouquets.ID, "")})
	_fresh = true
	if page.pots.size() == 1 and not page.has_meta("chose"):  # Nothing to choose from.
		_take(page.pots[0].item)
	page.set_meta("chose", true)


## From the pot to the others, or from those to everything that can be done here.
func _back() -> void:
	if not page.choosing and page.pots.size() > 1:
		_choose()
		return
	var uid := int(_bench.uid)
	leave()
	set_of.back_to(uid)


## This one is on the bench now.
func _take(item: Dictionary) -> void:
	if item.is_empty():
		item = Bouquets.begin(game.sim)
	_item = item
	var loose := Bouquets.is_one(item)
	page.extras = ["paper", "bow"] if loose else []
	if not item.get("look") is Dictionary:
		item.look = Pottery.tidy(Models.SOME_VASE)
	Arranging.open_up(item)
	if item.get("look", {}).get("full", false):  # The water goes on the flowers.
		item.look.erase("full")
	_before = Arranging.stems(item).duplicate(true)
	var offered := Arranging.offered(game.sim)
	page.ids = offered.filter(func(id: String) -> bool: return Arranging.have(game.sim, id) > 0 or _before.any(func(s: Dictionary) -> bool: return s.id == id))
	page.begin(_before, Arranging.mouth(item.id, item.look))
	_learn()
	page.help = set_of.line("fl_nothing" if page.ids.is_empty() else "fl_again" if not _before.is_empty() else "fl_bouquet" if loose else "fl_start")
	_pot.mesh = BouquetModels.wrapping(item.look) if loose else PotteryModels.shell_of(item.id, item.look)
	_fresh = true
	game.sound.effect("place_clay", 1.1, 0.5)
	var t := _on.create_tween()
	t.tween_property(_on, "scale", Vector3.ONE * SMALL, 0.22).from(Vector3.ONE * SMALL * 0.88).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _arrange(dt: float) -> void:
	var node := set_of.node_of(_bench) if not _bench.is_empty() else null
	if node == null or not is_instance_valid(page) or not is_instance_valid(_on) or not game.close.is_at_work() or game.mode != game.Mode.HOME or not _is_there():
		leave()
		return
	_on.rotation.y = lerp_angle(_on.rotation.y, _turned, 1.0 - exp(-dt * 14.0))
	if _fresh:
		_fresh = false
		_draw()


## The next kind of paper there is enough for, or the next bow.
func _dress(what: String) -> void:
	var all := Bouquets.papers(game.sim, _item) if what == "paper" else Bouquets.bows(_item)
	var now := Bouquets.paper(_item) if what == "paper" else Bouquets.bow(_item)
	var next: String = all[(all.find(now) + 1) % all.size()]
	if all.size() < 2 or not (Bouquets.put_paper(game.sim, _item, next) if what == "paper" else Bouquets.tie(game.sim, _item, next)):
		page.help = set_of.line("fl_%s_none" % what)
		game.sound.effect("tap", 0.8, 0.5)
		return
	page.help = set_of.line("fl_%s_%s" % [what, next] if what == "paper" or next in ["", Bouquets.PLAIN] else "fl_bow_dyed")
	_pot.mesh = BouquetModels.wrapping(_item.look)
	game.sound.effect("rustle", 1.2 if what == "paper" else 1.5, 0.7)
	game.buzz(0.15)


## Whether what is being arranged is still where it was.
func _is_there() -> bool:
	if _item.is_empty():
		return true
	return is_same(game.sim.by_uid(int(_item.uid)), _item) if _item.has("uid") else game.sim.state.bag.stored_items.any(func(i: Dictionary) -> bool: return is_same(i, _item))


func _draw() -> void:
	_pot.visible = not _item.is_empty()
	var loose := Bouquets.is_one(_item)
	_stems.mesh = ArrangementModels.stems(page.rim, Arranging.tidy(page.standing()), loose) if not _item.is_empty() else null
	_held.mesh = ArrangementModels.stems(page.rim, [page.held], loose) if not page.held.is_empty() and not page.over_tray() else null


func _went_in(at: Vector3) -> void:
	game.sound.effect("plant", 1.3 + randf() * 0.12, 0.6)
	game.buzz(0.15)
	if page.help == "" and not game.sim.seen("flowers_turned"):
		page.help = set_of.line("fl_turn")
		game.sim.mark_seen("flowers_turned")
	elif page.help == "" and page.stems.size() > 1 and not game.sim.seen("flowers_cut"):
		page.help = set_of.line("fl_cut")
		game.sim.mark_seen("flowers_cut")
	var part := _stems
	if is_instance_valid(part) and not game.view.still:  # The others nod.
		var t := part.create_tween()
		t.tween_property(part, "rotation:x", 0.0, 0.5).from(0.03 * signf(at.x + 0.01)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _came_out(_id: String) -> void:
	game.sound.play("pick")
	game.hud.bump()


## Counts what is new in it. Called whenever they are done with one, however they leave.
func _finish() -> Array:
	if _item.is_empty() or not _is_there():
		return []
	var news := Arranging.finish(game.sim, _item, _before)
	if Bouquets.is_one(_item):  # The flower whose colour it had may have come out.
		if Bouquets.bow(_item) not in Bouquets.bows(_item):
			Bouquets.tie(game.sim, _item, Bouquets.PLAIN)
		Bouquets.sweep(game.sim, _item)
	_before = Arranging.stems(_item).duplicate(true)
	return news


## Off the bench and into the satchel, or back where it stood.
func _keep() -> void:
	if _item.is_empty():
		return
	var item := _item
	var news := _finish()
	var from := _on.global_position
	var at_home := item.has("uid")
	var held := Arranging.holds_any(item)
	leave()
	if not held and Bouquets.is_one(item):  # Nothing was made.
		return
	set_of.used({"id": Arranging.BENCH})
	game.sound.effect("make", 1.0, 0.8)
	game.buzz(0.4)
	if not at_home:
		game.hands.puff(from, 0.4)
		var flying := Node3D.new()
		game.add_child(flying)
		game.look.put_mesh(ArrangementModels.mesh(item.id, item.look), flying).scale = Vector3.ONE * SMALL
		flying.global_position = from
		var t := flying.create_tween()
		t.tween_property(flying, "global_position", from + Vector3(0, 0.22, 0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.25)
		t.tween_callback(func() -> void: game.into_satchel(flying, flying.queue_free))
	if not news.is_empty():
		set_of.say("fl_opens_" + news[0].id, 6.0)
	elif held:
		set_of.say("fl_back" if at_home else "fl_tied" if Bouquets.is_one(item) else "fl_kept", 4.0)
	game.save()


func keep_work() -> void:
	_finish()


## Steps back. What stands in the pot stays in it.
func leave() -> void:
	_finish()
	var was := page
	page = null
	_bench = {}
	_item = {}
	_before = []
	if is_instance_valid(_on):
		_on.queue_free()
	_on = null
	if is_instance_valid(was):
		was.closing = true
		was.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game.hud.show_page(null)
		was.create_tween().tween_callback(was.queue_free).set_delay(0.3)
	game.home.refresh()
	game.hud.framing = false
	game.hud.show_dial(game.mode != game.Mode.VISITING)
	game.close.stop_work()
