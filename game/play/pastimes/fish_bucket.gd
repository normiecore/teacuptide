extends Pastime
## The small bucket once it is home. It stands beside the cup's rod with whoever was caught ashore going round in it. A touch
## holds it over the old barnacle, and a button tips them down, one after another. From then on they live in the crab's
## shell. Nobody has to: they are as well in the bucket for as long as somebody likes.

const FOOT := Vector3(-3.02, 9.66, 1.30)  ## In the home, on the grass behind the rod.
const LIFT := 0.9  ## Seconds until it is over the barnacle,
const EACH := 0.75  ## for each to go in,
const BACK := 1.0  ## and until it is on the grass again.

var _node: FishingModels.Bucket
var _shown := -1
var _t := 0.0
var _gone := 0
var _names := PackedStringArray()
var _flying: Array = []  ## [animal, from, seconds].
var _tipping := false  ## Not before the button has been touched.
var _done := false


func begin() -> void:
	_shown = -1


## It is out while the rod is along, and for as long as somebody is in it.
func is_here() -> bool:
	return Guide.cup_is_out(game.sim) and (Fishing.is_along(game.sim) or not Fishing.bucket(game.sim).is_empty())


func _what() -> int:
	return hash([Fishing.bucket(game.sim), Fishing.vessel(game.sim)])


func _show() -> void:
	var fish := Fishing.bucket(game.sim)
	if not is_instance_valid(_node):
		_node = FishingModels.Bucket.new(game.look)
		_node.position = FOOT
		game.home.add_child(_node)
		_shown = -1
	var now := _what()
	if now != _shown:
		_shown = now
		_node.fill(fish, Fishing.vessel(game.sim))


func step(dt: float) -> void:
	var out: bool = is_here() and game.shore == null
	if not out and not on:
		if is_instance_valid(_node):
			_node.queue_free()
			_node = null
		return
	if not on or not is_instance_valid(_node):
		_show()
	_node.stir(dt)
	if on:
		_tip(dt)


func gap_to(at: Vector2) -> float:
	if not is_instance_valid(_node) or not is_here():
		return INF
	var middle: Vector3 = _node.global_position + Vector3(0, 0.2, 0)
	return INF if is_hidden(middle) else game.screen_gap(middle, at) / 26.0


func tap_home(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var near := gap_to(at)
	if near > 1.0 or near > minf(game.pastimes.named("cup").gap_to(at), game.pastimes.named("sea_room").gap_to(at)):
		return false
	if not game.is_sure():
		return true
	if Fishing.known_in_bucket(game.sim).is_empty() and Fishing.offer(game.sim) == "" and game.pastimes.named("open_sea").is_open():
		game.pastimes.named("open_sea").start()  # The rod is along already, and this is where it would go.
	elif Fishing.known_in_bucket(game.sim).is_empty() and Fishing.offer(game.sim) == "":
		game.sound.effect("clay", 1.2, 0.5)
		game.hud.say(game.words.fishing[["empty", "empty_pail", "empty_tub"][Fishing.vessel(game.sim)]], 4.0)
	else:
		start()
	return true


# --- Over the edge ----------------------------------------------------------------------------------------------------


func began() -> void:
	_t = 0.0
	_gone = 0
	_done = false
	_tipping = false
	_names.clear()
	var mouth: Vector3 = game.pastimes.named("sea_room").mouth()
	var boards := Land.map(game.sim).keys().any(func(t: Vector2i) -> bool: return t.x < 0 and t.y in [0, 1, 2, 3])
	look_from = {"at": func() -> Vector3: return game.home.to_global(mouth + Vector3(0.55, 0.85, 0)), "yaw": -1.15 if boards else -2.45, "pitch": 0.42, "distance": 6.0, "fov": 50.0, "lift": 0.0}


func next_step() -> Dictionary:
	if _tipping:
		return {}
	if Fishing.known_in_bucket(game.sim).is_empty():
		return _larger()
	return {"say": game.words.fishing.tip, "do": func() -> void:
		_tipping = true
		game.sound.effect("water", 1.2, 0.4)}


func also() -> Dictionary:
	if _tipping or Fishing.known_in_bucket(game.sim).is_empty():
		return {}
	var gear := Fishing.offer(game.sim)
	if (gear == "" or not Fishing.needs(game.sim, gear).is_empty()) and not Fishing.for_pot(game.sim).is_empty():
		return {"say": game.words.fishing.pot, "do": _one_for_pot}
	return _larger()


func _one_for_pot() -> void:
	var those := Fishing.for_pot(game.sim)
	if those.size() == 1:
		_put_by(those[0])
		return
	var words: Dictionary = game.words.fishing
	var options := those.map(func(f: Dictionary) -> Array: return [words.swap.format({"name": Wildlife.short(f.id, 0), "cm": int(f.cm)}), func() -> void:
		game.hud.close()
		_put_by(f)])
	options.append(["Back", game.hud.close])
	game.hud.open_choice(words.pot_which, options, game.hud.close)


func _put_by(fish: Dictionary) -> void:
	if _tipping or not Fishing.put_by(game.sim, fish):
		return
	game.sound.effect("rustle", 1.1, 0.6)
	game.save()
	_node.fill(Fishing.bucket(game.sim), Fishing.vessel(game.sim))
	_shown = _what()
	var said: String = game.words.fishing.pot_kept.format({"name": Wildlife.short(fish.id, 0)})
	if Fishing.known_in_bucket(game.sim).is_empty() and Fishing.offer(game.sim) == "":
		leave.call_deferred()
		game.hud.say.call_deferred(said, 5.0)
	else:
		say(said, 5.0)


## What fishing has shown to be missing can be made right here: something larger, a net or a better rod, one at a time.
func _larger() -> Dictionary:
	var gear := Fishing.offer(game.sim)
	return {"say": game.words.fishing.gear[gear].make, "do": _make.bind(gear)} if gear != "" else {}


func _make(gear: String) -> void:
	var words: Dictionary = game.words.fishing.gear[gear]
	var short := Fishing.needs(game.sim, gear)
	if not Fishing.make(game.sim, gear):
		var kind: String = short.keys()[0]
		game.sound.effect("tap", 0.7, 0.7)
		var missing := Content.listed(short.keys().map(func(m: String) -> String: return _count(m, short[m])))
		say("%s %s" % [words.takes.format({"what": missing}), game.where_from(kind)], 7.0)
		return
	game.sound.effect("make", 1.0, 0.8)
	game.save()
	var made: String = words.made.format({"crab": game.crab_name()})
	say(made, 7.0)
	if gear in ["pail", "tub"]:
		_node.fill(Fishing.bucket(game.sim), Fishing.vessel(game.sim))
		_shown = _what()
		if not game.view.still:
			_node.scale = Vector3.ONE * 0.7
			_node.create_tween().tween_property(_node, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if Fishing.known_in_bucket(game.sim).is_empty() and Fishing.offer(game.sim) == "":
		leave.call_deferred()
		game.hud.say.call_deferred(made, 7.0)


func _count(kind: String, n: int) -> String:
	return "%d %s" % [n, game.words.fishing.pieces[kind][0 if n == 1 else 1]]


func _tip(dt: float) -> void:
	if _done:
		return
	_t += dt
	if not _tipping:
		_t = minf(_t, LIFT)  # Held there, level, until somebody says so.
	var fish := Fishing.known_in_bucket(game.sim)
	var mouth: Vector3 = game.pastimes.named("sea_room").mouth()
	var over := mouth + Vector3(0.42, 0.55, 0)
	var last := LIFT + EACH * (_gone + fish.size())
	if game.view.still and not _tipping:
		_node.position = over
		return
	if game.view.still:
		while not Fishing.known_in_bucket(game.sim).is_empty():
			_let_in(0)
		_end()
		return
	var a := smoothstep(0.0, LIFT, _t)
	var b := smoothstep(last + 0.25, last + 0.25 + BACK, _t)
	var lean := smoothstep(LIFT, LIFT + 0.3, _t) * (1.0 - smoothstep(last, last + 0.4, _t))
	_node.position = FOOT.lerp(over, a).lerp(FOOT, b) + Vector3(0, 0.55 * sin(a * PI) + 0.45 * sin(b * PI), 0)
	_node.rotation.z = 1.15 * lean
	if not fish.is_empty() and _t >= LIFT + EACH * (_gone + 0.55):
		var one := Animal.make(game.look, fish[0].id)
		one.play("run")
		one.scale = Vector3.ONE * clampf(float(fish[0].cm) * 0.006, 0.14, 0.34) / FishKit.UNIT
		game.home.add_child(one)
		_flying.append([one, _node.transform * Vector3(-0.17, _node.tall(), 0), 0.0])
		_let_in(0)
		_node.fill(Fishing.bucket(game.sim), Fishing.vessel(game.sim))
		_shown = _what()
	for each: Array in _flying.duplicate():
		each[2] += dt
		var k: float = each[2] / 0.42
		var fishy: Animal = each[0]
		fishy.position = (each[1] as Vector3).lerp(mouth, minf(k, 1.0)) + Vector3(0, 0.22 * sin(minf(k, 1.0) * PI), 0)
		fishy.rotation = Vector3(lerpf(-0.7, 1.3, minf(k, 1.0)), -PI * 0.5, 0)
		fishy.pace = 1.0
		fishy.step(dt)
		if k >= 1.0:
			fishy.queue_free()
			_flying.erase(each)
	if _t >= last + 0.25 + BACK:
		game.sound.effect("clay", 1.0, 0.5)
		_end()


func _let_in(i: int) -> void:
	var known := Fishing.known_in_bucket(game.sim)
	var f := Fishing.let_go(game.sim, Fishing.bucket(game.sim).find(known[i]))
	_gone += 1
	var called: String = Wildlife.short(f.id, 0)
	if called not in _names:
		_names.append(called)
	game.pastimes.named("sea_room").let_in(f.id, f.place, f.light)


func _end() -> void:
	_done = true
	var words: Dictionary = game.words.fishing
	var told: Dictionary = Fishing.of(game.sim).told
	var who := AnimalBook._list(Array(_names)) if _names.size() > 0 else ""
	var first: bool = not told.has("tipped")
	told.tipped = true
	leave.call_deferred()
	(func() -> void: game.hud.say(words.tipped.format({"who": who, "crab": game.crab_name()}) if first else words.tipped_again.format({"who": who}), 7.0 if first else 4.0)).call_deferred()


## Called away halfway, they all get there just the same.
func ended() -> void:
	while _tipping and not Fishing.known_in_bucket(game.sim).is_empty():
		_let_in(0)
	for each: Array in _flying:
		each[0].queue_free()
	_flying.clear()
	look_from = {}
	if is_instance_valid(_node):
		_node.position = FOOT
		_node.rotation = Vector3.ZERO
		_node.scale = Vector3.ONE
	_shown = -1


func way_out() -> String:
	return game.words.what_next.out
