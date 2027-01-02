class_name HouseLook
extends Node
## "Its look" beside a hut or a cottage: the view comes round to its front, and it tries on roofs and colours where it stands
## (play/coat_page.gd). While the tray is open another one stands in for it, so the house itself is as it was until
## something is kept. The same tray shows a house with every stage built that isn't there yet, so that whoever wonders
## whether to build on has seen it in their own garden first. The rules are in core/coat.gd.

const FRONT := 0.5  ## Radians round from straight in front, so that the roof is seen as well.
const PITCH := 0.34
const LOW := 0.34  ## How far down the screen its middle is. The tray takes the rest.

var game: Node
var page: CoatPage
var _thing := {}  ## What is dressed: the house, or a stand-in for one that isn't made yet.
var _uid := -1  ## The house, or -1 if it isn't made yet.
var _errand := -1
var _anchor: Node3D
var _worn: Node3D
var _then := Callable()


func _init(main: Node) -> void:
	game = main


func can(thing: Dictionary) -> bool:
	return not thing.is_empty() and Coat.has(thing.get("id", "")) and game.mode == game.Mode.HOME and not game.rooms.on() and not game.together.away.on() and not game.together.lent.on()


func is_on() -> bool:
	return page != null


func open(thing: Dictionary, finished := false) -> void:
	if not can(thing) or not game.home.things.has(int(thing.get("uid", -1))):
		return
	_uid = int(thing.uid)
	_open(thing, game.home.things[_uid].global_transform.orthonormalized(), finished)


## One that isn't made yet, for play/trying.gd: `at` is where the pale one stands. `then` is called with its skin once it is kept.
func open_for(id: String, skin: Variant, at: Transform3D, then: Callable) -> void:
	_uid = -1
	_then = then
	_open({"id": id, "skin": skin}, at.orthonormalized(), true)


func _open(thing: Dictionary, at: Transform3D, finished: bool) -> void:
	if page != null or game.hud.is_open() or game.hud.cloth.open:
		return
	game.walker.stop()
	_errand = game.walker.errand
	_thing = thing
	page = CoatPage.new(Sites.of(thing.id), game.words.house_look, game.hud._safe)
	page.was = Coat.of(thing)
	page.coat = page.was.duplicate()
	page.grows = Stages.has(game.content, page.id) and not (Stages.is_whole(game.content, thing) and _uid >= 0) or Sites.is_site(thing.id)
	page.finished = (finished or Sites.is_site(thing.id)) and page.grows  # Stakes and string show no colours.
	page.later = _uid < 0
	page.can_roof = Coat.can_reroof(thing)
	page.help = game.words.house_look.try
	page.lacks_for = func(coat: Dictionary) -> Dictionary: return Coat.lacks(game.sim, thing, coat)
	page.asks_for = func(coat: Dictionary) -> Array: return Coat.price(thing, coat)
	page.about = func(of: String) -> String: return "%s %s" % [game.words.home.stuff[of], game.where_from(of)]
	page.list = Satchel.list
	page.done.connect(close)
	page.tried.connect(func() -> void:
		game.sound.effect("tap", 1.2, 0.5)
		_dress())
	page.kept.connect(_keep)
	game.arrange.clear()
	game.hud.hush()
	game.hud.framing = true
	game.hud.show_dial(false)
	_anchor = Node3D.new()
	game.home.add_child(_anchor)
	_anchor.global_transform = at
	game.hud.show_page(page)
	_dress()
	var box := ObjectModels.whole(PartBuilt.shown(page.id, _all())).get_aabb()
	var shape: Vector2 = game.get_viewport().get_visible_rect().size
	var front := _anchor.global_basis.z
	var high := maxf(box.end.y / 0.46, maxf(box.size.x, box.size.z) * 1.16 * shape.y / shape.x)
	game.close.look_at_thing(_anchor, Vector3(box.size.x, box.end.y, box.size.z), {"front": atan2(front.x, front.z) + FRONT, "pitch": PITCH, "high": high, "low": LOW, "keeps": [_uid], "first": true}, func() -> bool: return page != null)


## How many stages it has in all.
func _all() -> int:
	return maxi(1, Stages.of(game.content, page.id).size())


## The one that stands in for it, in what has been chosen so far.
func _dress() -> void:
	if is_instance_valid(_worn):
		_worn.queue_free()
	_worn = Node3D.new()
	_anchor.add_child(_worn)
	for mesh: Mesh in looks(game.content, _thing, page.coat, page.finished):
		game.look.put_mesh(mesh, _worn)
	if _uid >= 0:
		game.home.show_thing(_uid, false)


## What to draw for a house in this look, as far as it is built or finished.
static func looks(content: Content, thing: Dictionary, coat: Dictionary, finished: bool) -> Array:
	var like := thing.duplicate()
	like.skin = Coat.written(thing.id, coat)
	if finished:
		like.id = Sites.of(thing.id)
		like.erase("given")
		like.built = maxi(1, Stages.of(content, like.id).size())
	if Sites.is_site(like.id):
		return [ObjectModels.get_mesh(like.id)] + SiteModels.up(content, like).map(func(piece: Dictionary) -> Mesh: return piece.mesh)
	var out := [ObjectModels.whole(PartBuilt.drawn(like), FurnitureModels.dye_of(like))]
	var so_far: Variant = PartBuilt.up_so_far(content, like) if like.has("given") else null
	if so_far != null:
		out.append(so_far)
	return out


func _keep() -> void:
	var coat := page.coat
	if _uid < 0:
		var then := _then
		close()
		then.call(Coat.written(_thing.id, coat))
		return
	var thing: Dictionary = game.sim.by_uid(_uid)
	var roof: bool = coat.roof != page.was.roof
	if thing.is_empty() or not Coat.put_on(game.sim, thing, coat):
		return
	game.save()
	game.home.refresh()
	var at := _anchor.global_position
	close()
	game.hands.puff(at, 1.1)
	game.sound.effect("knock" if roof else "page", 1.0, 0.8)
	game.sound.shimmer(2.0)
	game.hands.keep_warm(int(thing.uid))


func close() -> void:
	var was := page
	page = null
	if not is_instance_valid(was):
		return
	was.closing = true
	was.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.hud.show_page(null)
	was.create_tween().tween_callback(was.queue_free).set_delay(0.3)
	game.hud.framing = false
	game.hud.show_dial(game.mode != game.Mode.VISITING)
	if _uid >= 0 and game.home.things.has(_uid):
		game.home.show_thing(_uid, true)
	if is_instance_valid(_anchor):
		_anchor.queue_free()
	_anchor = null
	_then = Callable()


func _process(_dt: float) -> void:
	if page != null and (_uid >= 0 and game.sim.by_uid(_uid).is_empty() or game.walker.errand != _errand or game.mode != game.Mode.HOME or game.rooms.on()):
		close()
