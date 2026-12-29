extends HomeSet
## The glass garden: what goes into it (core/glass_garden.gd), and what a touch on it brings. Mist comes up on the glass, a drop
## runs down it, and now and then somebody very small looks out. All of that is there for a few seconds and then gone, so
## a jar nobody touches costs nothing. The hanging garden is touched as every other pot is (play/uses.gd).

const Models := preload("res://look/models/home/hung.gd")
const LASTS := 5.2
const RUNS := [0.7, 2.5]  ## When the drop begins to run, and when it is down.
const LOOKS := [2.3, 5.0]  ## And while somebody looks out.
const EVERY := 3  ## Touches to a visitor.

var _for := -1
var _on := {}  ## The jar with mist on it: {uid, t, root, mist, drop, who}.
var _touched := {}  ## Jar to how often it was touched since the home was opened.


func new_home() -> void:
	_on = {}
	_touched = {}
	_for = -1


func finish() -> void:
	_clear()


func put_away(thing: Dictionary) -> void:
	if _on.get("uid", -1) == int(thing.uid):
		_clear()


func touch(thing: Dictionary, _at: Vector2) -> bool:
	if thing.id != GlassGarden.ID:
		return false
	if GlassGarden.plant(thing) != "":
		go_to(thing, _breathe.bind(thing))
	elif GlassGarden.choices(game.sim).is_empty():
		say("jar_none", 6.0)
		game.hands.keep_warm(int(thing.uid))
	else:
		go_to(thing, choose.bind(thing), false)
	return true


## What lies beside a jar besides Turn and Put away.
func offers(thing: Dictionary) -> Array:
	if thing.get("id") != GlassGarden.ID:
		return []
	var out := []
	if GlassGarden.plant(thing) != "":
		out.append(["replant", go_to.bind(thing, choose.bind(thing), false)])
	if not GlassGarden.heap_for(game.sim, thing).is_empty():
		out.append(["feed", go_to.bind(thing, _feed.bind(thing), false)])
	return out


## Says so if this plant would outgrow a pot that hangs.
func is_too_tall(id: String, pot: Dictionary) -> bool:
	if GardenBed.refuses(game.content, pot, id):
		say("too_large", 6.0, {"plant": game.content.name_of(id)})
		return true
	if not UnderGlass.hangs(game.content, pot) or not UnderGlass.too_tall(game.content, id):
		return false
	say("too_tall", 6.0, {"plant": game.content.name_of(id)})
	return true


# --- What goes into it ------------------------------------------------------------------------------------------------


func choose(thing: Dictionary) -> void:
	if still(thing).is_empty():
		return
	_for = int(thing.uid)
	lay_out()
	say("jar_choose", 5.0)


func fill(cloth: Cloth) -> void:
	var jar: Dictionary = game.sim.by_uid(_for)
	if jar.is_empty():
		return
	for each: Array in GlassGarden.choices(game.sim):
		match each[0]:
			"potted": game.satchel.add_potted(each[1])
			"seed": game.satchel.add_seed(each[1])
			"gift": game.satchel.add_gift(each[1])
	if GlassGarden.plant(jar) != "":
		cloth.things.push_front({"kind": "back", "id": "back", "picture": game.hud.thumbs.get("satchel"), "under": game.content.name_of(GlassGarden.plant(jar)).to_lower(), "name": "Take out"})


func act(choice: Dictionary) -> void:
	var jar: Dictionary = game.sim.by_uid(_for)
	game.hud.cloth.open = false
	if jar.is_empty() or node_of(jar) == null:
		return
	if choice.kind == "back":
		_take_out(jar)
	else:
		_plant(jar, choice.kind, choice.id)


func _plant(jar: Dictionary, kind: String, id: String) -> void:
	if not GlassGarden.put(game.sim, jar, kind, id):
		return
	used(jar)
	_clear()
	gesture("pat", 0.6)
	game.sound.effect("dig" if game.sound.has("dig") else "place", 1.3, 0.6)
	game.buzz(0.2)
	game.home.refresh()
	game.arrange.changed(jar, func() -> void:
		if not still(jar).is_empty():
			_take_out(still(jar)))
	say("jar_in")


func _take_out(jar: Dictionary) -> void:
	var was := GlassGarden.take(game.sim, jar)
	if was.is_empty():
		return
	_clear()
	game.sound.play("pick")
	game.home.refresh()
	game.hud.bump()
	say("jar_out")


func _feed(jar: Dictionary) -> void:
	if not GlassGarden.enrich(game.sim, jar):
		return
	_clear()
	gesture("pat", 0.6)
	game.sound.effect("rustle" if game.sound.has("rustle") else "place", 0.9, 0.7)
	game.home.refresh()
	say("jar_rich", 5.0)


func takes(thing: Dictionary, how: String, id: String) -> bool:
	return thing.id == GlassGarden.ID and how == "gift" and GlassGarden.plant(thing) == "" and id in GlassGarden.SMALL


func given(thing: Dictionary, how: String, id: String) -> bool:
	if thing.id != GlassGarden.ID or how != "gift":
		return false
	if takes(thing, how, id):
		_plant(thing, how, id)
	else:
		game.hud.bump()
		if id in GlassGarden.SMALL:
			choose(thing)
		else:
			say("jar_no")
	return true


# --- Mist -------------------------------------------------------------------------------------------------------------


## It faces whoever is looking, whichever way the jar was turned.
func _breathe(jar: Dictionary) -> void:
	_clear()
	var uid := int(jar.uid)
	game.hands.keep_warm(uid)  # Putting something else in it lies beside it.
	_touched[uid] = _touched.get(uid, 0) + 1
	gesture("pat", 0.5)
	game.sound.effect("clink", 1.25, 0.35)
	game.buzz(0.1)
	var node := node_of(jar)
	var root := Node3D.new()
	node.add_child(root)
	root.set_meta("stays", true)
	var eye: Vector3 = node.global_transform.affine_inverse() * game.view.global_position
	root.rotation.y = atan2(eye.x, eye.z)
	_on = {"uid": uid, "t": 0.0, "root": root, "mist": game.look.put_mesh(Models.mist(), root, Vector3.ZERO, false), "drop": game.look.put_mesh(Models.drop(), root, Vector3.ZERO, false), "who": null, "dripped": false}
	_on.drop.visible = false
	if _touched[uid] % EVERY == 0:
		var who: String = ["crab", "beetle"][(_touched[uid] / EVERY + uid) % 2]
		_on.who = game.look.put_mesh(Models.somebody(who), root, Vector3.ZERO, false)
		_on.who.visible = false
		_on.name = who
	_step_mist(0.0)


func step(dt: float) -> void:
	if not _on.is_empty():
		_step_mist(dt)


func _step_mist(dt: float) -> void:
	if not is_instance_valid(_on.root) or game.hands.holds(int(_on.uid)):
		_clear()
		return
	_on.t += dt
	var t: float = _on.t
	var there := smoothstep(0.0, 0.5, t) * smoothstep(LASTS, LASTS - 1.6, t)
	_on.mist.visible = there > 0.01
	_on.mist.scale = Vector3.ONE * lerpf(0.94, 1.0, there)  # Behind the panes, they are gone.
	var k := clampf((t - RUNS[0]) / (RUNS[1] - RUNS[0]), 0.0, 1.0)
	_on.drop.visible = k > 0.0 and k < 1.0
	_on.drop.position = Models.way_down(k * k * (0.55 + 0.45 * k))
	if k >= 1.0 and not _on.dripped:
		_on.dripped = true
		game.sound.effect("tap", 1.6, 0.3)
	if _on.who != null:
		var up := smoothstep(LOOKS[0], LOOKS[0] + 0.45, t) * smoothstep(LOOKS[1], LOOKS[1] - 0.35, t)
		_on.who.visible = up > 0.01
		_on.who.position = Vector3(-0.092, lerpf(0.165, 0.222, up), 0.128)
		_on.who.rotation.y = -0.25 + 0.55 * sin((t - LOOKS[0]) * 1.9)
		if up > 0.5 and _on.has("name") and not game.sim.seen("said:jar_" + _on.name):
			game.sim.mark_seen("said:jar_" + _on.name)
			say(_on.name, 4.5)
	if t >= LASTS:
		_clear()


func _clear() -> void:
	if is_instance_valid(_on.get("root")):
		_on.root.queue_free()
	_on = {}
