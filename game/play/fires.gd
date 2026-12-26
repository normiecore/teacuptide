class_name Fires
extends Node
## Pieces from the wheel in the fire ring and the kiln: they go in, wait there where they can be seen, and come out one at a
## time when somebody opens it. The rules are in core/firing.gd, and play/home/craft.gd has this beside the wheel.

const Yard := preload("res://look/models/home/yard.gd")
const LOOKS := 0.5  ## Seconds between two looks at what is done.
const SHOWN := 1.9  ## Seconds a piece is held up when its glaze is new, and when it isn't.
const AGAIN := 0.55

var game: Node
var set_of: HomeSet  ## The set whose lines are said.
var _left := 0.0
var _opening := {}  ## The kind of fire that is being opened, to true.
var _seen_as := {}  ## The kind of fire to what stood at it when its pieces were last laid out.


func _init(from: HomeSet) -> void:
	set_of = from
	game = from.game


func new_home() -> void:
	_opening.clear()
	_seen_as.clear()


func step(dt: float) -> void:
	_left -= dt
	if _left > 0.0 or game.together.away.on():
		return
	_left = LOOKS
	var fires: Array = game.sim.state.pottery.fires
	if fires.is_empty() and _seen_as.is_empty():
		return
	var now: float = game.clock.now()
	if not fires.is_empty() and Firing.rescue(game.sim, now) > 0:
		set_of.say("fire_gone", 5.0)
		game.save()
	for kind: String in Firing.FIRES:
		_lay_out(kind)
	if game.mode != game.Mode.HOME or game.hud.is_open() or not _opening.is_empty():
		return
	for entry: Dictionary in fires:
		if Firing.is_done(game.sim, entry, now) and not entry.get("told", false) and not a_fire(entry.fire).is_empty():
			for other: Dictionary in Firing.ready(game.sim, entry.fire, now):
				other.told = true
			game.sim.dirty = true
			set_of.say("fire_done_" + entry.fire, 5.0)
			game.sound.effect("clink", 0.8, 0.5)
			return


## The fire of a kind that is here, in this room or out in the garden, or {}.
func a_fire(kind: String) -> Dictionary:
	for item: Dictionary in game.sim.state.home.items:
		if item.id == Firing.FIRES[kind] and game.home.things.has(int(item.uid)):
			return item
	return {}


## Grey with ash until somebody opens the fire, so that nobody knows yet what has come of it.
func _lay_out(kind: String) -> void:
	var inside := Firing.inside(game.sim, kind)
	var at := a_fire(kind)
	if inside.is_empty() or at.is_empty() or _opening.has(kind):
		if _seen_as.has(kind) and not _opening.has(kind):
			_seen_as.erase(kind)
			if not at.is_empty():
				_clear(at)
		return
	var node: Node3D = game.home.things[int(at.uid)]
	var done := Firing.ready(game.sim, kind, game.clock.now()).size()
	var looks := "%d %d %d" % [int(at.uid), inside.size(), done]
	if _seen_as.get(kind) == looks and node.has_node("firing"):
		return
	_seen_as[kind] = looks
	_clear(at)
	var holder := Node3D.new()
	holder.name = "firing"
	node.add_child(holder)
	for i in inside.size():
		var part: MeshInstance3D = game.look.put_mesh(covered(inside[i].item), holder)
		part.position = place_of(kind, i)
		part.scale = Vector3.ONE * _small(inside[i].item)
	if done > 0:  # Its ash is cold, and there is a thread of steam.
		game.hands.puff(node.to_global(Vector3(0, 0.5, 0)), 0.3)


func _clear(at: Dictionary) -> void:
	var old: Node = game.home.things[int(at.uid)].get_node_or_null("firing")
	if old:
		old.name = "gone"
		old.queue_free()


static func place_of(kind: String, i: int) -> Vector3:
	if kind == "kiln":
		return Vector3(-0.24 + 0.24 * (i % 3), 0.0, 0.62 + 0.20 * (i / 3))
	return Vector3.FORWARD.rotated(Vector3.UP, 0.55 + i * TAU / 6.0) * 0.52


static func _small(item: Dictionary) -> float:
	var size := PotteryModels.size_of(item.id, item.look)
	return 0.24 / maxf(size.x * 2.0, size.y)


static func covered(item: Dictionary) -> ArrayMesh:
	var look: Dictionary = item.look.duplicate()
	look.ware = Glazes.RAW
	for key: String in ["over", "over_glaze", "lines", "wax"]:
		look.erase(key)
	return PotteryModels.made(item.id, look)


## A piece goes from the wheel to its fire, if that can be seen from here.
func goes_in(entry: Dictionary, from: Vector3) -> void:
	var at := a_fire(entry.fire)
	if at.is_empty():
		return
	var flying := Node3D.new()
	game.add_child(flying)
	game.look.put_mesh(covered(entry.item), flying)
	flying.global_position = from
	flying.scale = Vector3.ONE * 0.6
	var to: Vector3 = game.home.things[int(at.uid)].to_global(place_of(entry.fire, Firing.inside(game.sim, entry.fire).size() - 1))
	var t := flying.create_tween()
	t.tween_method(func(k: float) -> void: flying.global_position = from.lerp(to, k) + Vector3(0, 0.9 * sin(k * PI), 0), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(flying, "scale", Vector3.ONE * _small(entry.item), 0.9)
	t.tween_callback(flying.queue_free)
	t.tween_callback(game.sound.effect.bind("place_clay", 0.9, 0.6))


# --- Opening it -------------------------------------------------------------------------------------------------------


func is_ready(thing: Dictionary) -> bool:
	var kind := Firing.kind_of(thing.get("id", ""))
	return kind != "" and not game.together.away.on() and not Firing.ready(game.sim, kind, game.clock.now()).is_empty()


## A touch on a fire with something done in it opens it, and is for nothing else until that is out. Returns whether it was.
func touch(thing: Dictionary) -> bool:
	var kind := Firing.kind_of(thing.get("id", ""))
	if _opening.has(kind):
		return true
	if not is_ready(thing):
		return false
	set_of.go_to(thing, _open.bind(kind, int(thing.uid)), false)
	return true


func _open(kind: String, uid: int) -> void:
	if _opening.has(kind):
		return
	var here: int = game.homes
	_opening[kind] = true
	set_of.gesture("pick", 0.7)
	game.sound.effect("place_clay", 0.7, 0.8)
	var i := 0
	while here == game.homes and game.home.things.has(uid):
		var ready := Firing.ready(game.sim, kind, game.clock.now())
		if ready.is_empty():
			break
		var node: Node3D = game.home.things[uid]
		var entry: Dictionary = ready[0]
		var news := Firing.take(game.sim, entry, game.clock.now())  # It is theirs before it is shown, whatever happens next.
		var holder := node.get_node_or_null("firing")
		if holder and holder.get_child_count() > i:
			holder.get_child(i).visible = false
		await _hold_up(entry.item, node.to_global(place_of(kind, i)), news)
		i += 1
	if here != game.homes:
		return
	_opening.erase(kind)
	_seen_as.erase(kind)
	if game.home.things.has(uid):
		_clear({"uid": uid})
		_lay_out(kind)
	game.save()


## The ash falls off, and there it is.
func _hold_up(item: Dictionary, from: Vector3, news: Array) -> void:
	var flying := Node3D.new()
	game.add_child(flying)
	var part: MeshInstance3D = game.look.put_mesh(covered(item), flying)
	var small := _small(item)
	part.scale = Vector3.ONE * small
	flying.global_position = from
	var up := from + Vector3(0, 0.95, 0)
	var t := flying.create_tween()
	t.tween_property(flying, "global_position", up, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		part.mesh = PotteryModels.made(item.id, item.look)
		part.material_override = game.look.joined
		game.hands.puff(up, 0.35)
		game.sound.effect("clink" if news.is_empty() else "make", 1.0, 0.8)
		game.buzz(0.4 if not news.is_empty() else 0.2))
	t.tween_property(part, "scale", Vector3.ONE * small * 2.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(flying, "rotation:y", TAU * 0.8, SHOWN if not news.is_empty() else AGAIN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not news.is_empty():
		var about: Dictionary = Glazes.all()[news[0]]
		var stuff: Dictionary = game.content.said.craft
		game.hud.say((stuff.new_glaze as String).format({"name": about.name, "ash": stuff["of_" + about.ash], "shore": stuff["of_" + about.shore]}), 5.0)
	await t.finished
	game.into_satchel(flying, flying.queue_free)
