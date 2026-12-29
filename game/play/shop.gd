class_name ShopPlay
extends Node
## Swapping things for Doris's old furniture, by touching the piece itself. The rules are in core/shop.gd, and
## world/shop_view.gd draws it.

const LOOKS := 1.0  ## Seconds between two looks at whether they have come in.

var game: Node
var _look := 0.0
var _what := ""  ## The piece that is being looked at up close, or Shop.STONE.
var _with := ""  ## The material they have chosen for it.
var _tiles := {}
var _says: Label
var _yes: Button


func _init(main: Node) -> void:
	game = main


## That of the hall the player is in, or null.
func view() -> ShopView:
	if game.shore == null or not game.sim.ashore or game.sim.here() != Shop.PLACE or game.together.away.on():
		return null
	return ShopView.of(game.ashore.part())


## A landing has just been laid out.
func lay_out(shore: Shore) -> void:
	for part: Shore in shore.parts():
		if part.place == "grass_shoulder" and Shop.is_open(game.sim):
			ShopView.put_sign(part)
		elif part.place == Shop.PLACE and part.extras.has("rooms"):
			var v := ShopView.of(part)
			if v == null:
				v = ShopView.on(part)
			v.show_all(game.sim)


func step(dt: float) -> void:
	if _what != "" and not game.close.is_at_work():
		_what = ""
	_look -= dt
	if _look > 0.0 or game.shore == null or game.mode != game.Mode.SHORE:
		return
	_look = LOOKS
	var v := view()
	if v == null or not Shop.is_open(game.sim) or _what != "":
		return
	if Shop.of(game.sim).back:
		var drawn := Shop.come_in(game.sim, game.clock.now())
		if not drawn.is_empty():
			var all: Array = drawn.map(func(id: String) -> String: return _named(id))
			var last: String = all.pop_back()
			game.hud.say(str(game.words.shop.drawn if all.is_empty() else game.words.shop.drawn_more).format({"thing": last if all.is_empty() else ", ".join(all) + " and the " + last}), 6.0)
		game.save()
	if not game.walker.is_walking():
		v.show_all(game.sim)
		ShopView.put_sign(game.shore)


func _named(id: String) -> String:
	return "" if id == Shop.STONE else str(game.content.name_of(id)).to_lower()


func _stuff(m: String, n: int) -> String:
	var it: String = game.words.home.stuff_where.what[m]
	return it.trim_suffix("s") if n == 1 and m in ["shells", "reeds"] else it


# --- Touch --------------------------------------------------------------------------------------------------------------


## The nearest to a touch: [what, how far, where in the world].
func _under(at: Vector2) -> Array:
	var best := ["", game.REACH * 1.2, Vector3.ZERO]
	if game.shore == null or game.together.away.on():
		return best
	var seen := func(what: String, there: Vector3) -> void:
		var away: float = game.screen_gap(there, at) if there.distance_to(game.person.global_position) < CloseUp.FAR else INF
		if away < best[1]:
			best.assign([what, away, there])  # What a lambda is given it can fill, not replace.
	var v := view()
	if v:
		for i in v.pieces.size():
			if is_instance_valid(v.pieces[i]):
				var points: Variant = FurnitureModels.fact("TOUCH", Shop.standing(game.sim)[i])
				for p: Vector3 in points if points is Array else [Vector3(0, ObjectModels.height(Shop.standing(game.sim)[i]) * 0.5, 0)]:
					seen.call(str(i), v.pieces[i].to_global(p))
		if v.stones:
			seen.call(Shop.STONE, v.stones.to_global(Vector3(0, 0.2, 0)))
	elif game.sim.here() == "grass_shoulder" and is_instance_valid(game.shore.extras.get("shop_sign")):
		seen.call("sign", game.shore.extras.shop_sign.to_global(Vector3(0.55, 1.24, 0)))
	return best


func gap(at: Vector2) -> float:
	var found := _under(at)
	return found[1] if found[0] != "" else INF


func tap(at: Vector2) -> bool:
	var found := _under(at)
	if found[0] == "":
		return false
	game.sound.play("tap")
	if found[0] == "sign":
		game.hud.say(game.words.shop.sign, 5.0)
		return true
	var part: Shore = game.ashore.part()
	var tiles: Array[Vector2i] = []
	if found[0] == Shop.STONE:
		tiles.assign([Vector2i(8, 9) + part._origin])
	else:
		tiles.assign(ShopView.TILES[int(found[0])].map(func(t: Vector2i) -> Vector2i: return t + part._origin))
	game.walker.go(tiles, found[0] != Shop.STONE, _open.bind(found[0]))
	return true


# --- Swapping -----------------------------------------------------------------------------------------------------------


func _open(which: String) -> void:
	var v := view()
	if v == null or game.mode != game.Mode.SHORE:
		return
	var sim: Sim = game.sim
	var what: String = Shop.STONE if which == Shop.STONE else Shop.standing(sim)[int(which)]
	var node: Node3D = v.stones if what == Shop.STONE else v.pieces[int(which)] if which.is_valid_int() else null
	if what == "" or not is_instance_valid(node):
		return
	var to: Vector3 = node.global_position - game.person.global_position
	game.person.rotation.y = atan2(to.x, to.z)
	var w: Dictionary = game.words.shop
	if Shop.left(sim) < 1:
		game.hud.say(w.wet, 6.0)
		return
	var takes := Shop.takes(sim, what)
	if takes.is_empty():
		_say_short(what)
		return
	_what = what
	_with = ""
	var tall: float = 0.4 if what == Shop.STONE else ObjectModels.height(what)
	game.close.work_at(node, node.global_position + Vector3(0, tall * 0.5, 0), game.person.global_position, {"high": maxf(1.9, tall * 2.0), "low": 0.36, "pitch": 0.42}, func() -> bool: return _what != "")
	_tray(takes)


## They have too little for it, here or altogether.
func _say_short(what: String) -> void:
	var w: Dictionary = game.words.shop
	var home := Shop.at_home(game.sim, what)
	if not home.is_empty():
		Carry.want(game.sim, {home[0]: Shop.price(what, home[0])}, "shop")
		var n := Shop.price(what, home[0])
		game.hud.say(str(w.at_home_stone if what == Shop.STONE else w.at_home).format({"thing": _named(what), "n": n, "stuff": _stuff(home[0], n)}), 6.0)
		return
	game.hud.say(str(w.too_few_stone if what == Shop.STONE else w.too_few).format({"thing": _named(what), "n": Shop.price(what, "shells")}), 6.0)


func _tray(takes: Array) -> void:
	var w: Dictionary = game.words.shop
	_tiles = {}
	for m: String in takes:
		var t := GiftPage.Tile.new()
		t.line = {"kind": "material", "id": m}
		t.have = Carry.at_hand(game.sim, m)
		t.face = func() -> Texture2D: return game.satchel.face_of("material", m)[0]
		t.name_text = game.satchel.face_of("material", m)[1]
		t.pressed.connect(_choose.bind(m))
		_tiles[m] = t
	_says = game.hud._line(str(w.choose_stone if _what == Shop.STONE else w.choose).format({"thing": _named(_what)}), 18)
	_yes = game.hud._answer(w.swap, _swap, 21)
	_yes.disabled = true
	_yes.modulate.a = 0.45
	game.hud.open_parts([_says, game.hud._side_by_side(_tiles.values(), 4), _yes], _close)


func _choose(m: String) -> void:
	if _what == "" or not is_instance_valid(_says):
		return
	_with = m
	game.sound.play("tap")
	for each: String in _tiles:
		_tiles[each].chosen = Shop.price(_what, each) if each == m else 0
		_tiles[each].queue_redraw()
	var n := Shop.price(_what, m)
	var left := Carry.at_hand(game.sim, m) - n
	var w: Dictionary = game.words.shop
	_says.text = str(w.wants).format({"n": n, "stuff": _stuff(m, n), "left": left})
	_yes.disabled = false
	_yes.modulate.a = 1.0


func _close() -> void:
	_what = ""
	game.hud.close()
	game.close.stop_work()


func _swap() -> void:
	var v := view()
	var what := _what
	var i := Shop.standing(game.sim).find(what)
	if v == null or _with == "" or not Shop.swap(game.sim, what, _with):
		_close()
		return
	var first: bool = not game.sim.seen("shop_swapped")
	game.sim.mark_seen("shop_swapped")
	_close()
	game.person.action = "pick"
	var flies: MeshInstance3D = game.look.put_mesh(ShopModels.stones(), v, ShopView.STONES, false) if what == Shop.STONE else v.let_go(i)
	v.show_all(game.sim)
	game.into_satchel(flies, flies.queue_free)
	game.sound.play("pick")
	if what == Shop.STONE:
		game.hud.got(Satchel.list({"stone": Shop.STONES}))
		if first:
			game.hud.say(str(game.words.shop.pressed_stone).format({"stuff": _stuff(_with, 2)}), 5.0)
	else:
		var w: Dictionary = game.words.shop
		game.hud.say(str(w.pressed if first else w.done).format({"thing": _named(what), "stuff": _stuff(_with, 2)}), 5.0)
	game.save()
	await get_tree().create_timer(0.35).timeout
	if game.person.action == "pick":
		game.person.action = ""
