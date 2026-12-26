extends HomeSet
## Gates that swing, tiles that turn, sand that is raked, a blanket for a picnic, and flags.

const Models := preload("res://look/models/home/ground.gd")
const RAKING := 1.25

var _fluttering := {}  ## Flags still moving: uid to how long they have been.


## A sound that may not have been recorded yet, or the nearest there is.
func _sound(wanted: String, pitch: float, loud: float, instead: String, instead_pitch: float) -> void:
	var there: bool = game.sound.has(wanted)
	game.sound.effect(wanted if there else instead, pitch if there else instead_pitch, loud)


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match thing.id:
		"gate": go_to(thing, _swing.bind(int(thing.uid)))
		"sand_garden": go_to(thing, _rake.bind(int(thing.uid)))
		"bunting": _flutter(thing)
		"mosaic": _turn(thing)
		"round_rug", "small_round_rug", "large_round_rug", "long_mat", "short_mat", "longest_mat": sit(thing)
		"picnic_blanket": sit(thing, func() -> void: game.wash_day.enjoy(thing))
		"hedge":
			game.sound.effect("cloth", 1.3, 0.5)
			return false
		_: return false
	return true


func touch_ground(thing: Dictionary, tile: Vector2i, at: Vector2) -> bool:
	match thing.id:
		"mosaic":
			var away: Vector2i = (game.walker.tile - tile).abs()
			if game.hands.warm_thing().get("uid") == thing.uid or maxi(away.x, away.y) <= 1 and not game.walker.is_walking():
				_turn(thing)
				return true
		"picnic_blanket":
			return _eat_from(thing, at)
	return false


func _turn(thing: Dictionary) -> void:
	used(thing)
	game.hands.keep_warm(int(thing.uid))  # From here it goes on turning, wherever they stand.
	game.hands.turn(thing)


# --- The gate -----------------------------------------------------------------------------------------------------------


## Opens away from whoever is at it, and stays that way.
func _swing(uid: int) -> void:
	var thing: Dictionary = game.sim.by_uid(uid)
	var was := float(own(thing, "open", 0))
	var side: Vector3 = node_of(thing).transform.affine_inverse() * game.person.position
	var to := 0.0 if was != 0.0 else (1.0 if side.z < 0.0 else -1.0)
	game.person.action = "pat"
	keep(thing, "open", int(to))
	var gate := node_of(thing)
	Models.swing(gate, was)
	_sound("creak", 1.1 if to != 0.0 else 0.95, 0.7, "knock", 1.25 if to != 0.0 else 0.85)
	var t := gate.create_tween()
	t.tween_method(func(k: float) -> void: Models.swing(gate, k), was, to, 0.55).set_trans(Tween.TRANS_BACK if to != 0.0 else Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.35).timeout
	if game.person.action == "pat":
		game.person.action = ""


# --- Sand ---------------------------------------------------------------------------------------------------------------


## The rake goes over the sand once, there and back, and leaves the next pattern behind it.
func _rake(uid: int) -> void:
	var thing: Dictionary = game.sim.by_uid(uid)
	var rake := part_of(thing, "rake")
	if rake == null or rake.has_meta("busy"):
		return
	rake.set_meta("busy", true)
	var next := (int(own(thing, "sand", 0)) + 1) % Models.PATTERNS.size()
	var node := node_of(thing)
	var home_at := rake.transform
	# From where the person stands, the handle towards them.
	var from: Vector3 = node.transform.affine_inverse() * game.person.position
	var lie := Basis(Vector3.UP, atan2(from.x, from.z)) * Basis(Vector3.RIGHT, -0.55) * Basis(Vector3.BACK, PI)
	var near := Vector3(from.x, 0, from.z).normalized() * 0.3  # So the handle comes to the hands.
	var over := func(k: float) -> void:
		if not is_instance_valid(rake):
			return
		var up := smoothstep(0.0, 0.16, k) * (1.0 - smoothstep(0.86, 1.0, k))
		var sweep := Vector3(0.42 * sin(k * TAU * 1.5), 0.44, 0.30 * cos(k * TAU * 1.5)) + near
		rake.transform = home_at.interpolate_with(Transform3D(lie, sweep), up)
	var t := rake.create_tween()
	t.tween_method(over, 0.0, 1.0, RAKING)
	var action := "stir"
	game.person.action = action
	for i in 3:
		if not is_instance_valid(node):  # Taken up in the middle of it.
			break
		_sound("rake", 1.0 + 0.06 * i, 0.55, "scoop", 1.35 + 0.1 * i)
		if i == 1:
			game.hands.puff(node.global_position + Vector3(0, 0.1, 0), 0.5)
		await get_tree().create_timer(RAKING / 3.0).timeout
	if game.person.action == action:
		game.person.action = ""
	thing = game.sim.by_uid(uid)
	if thing.is_empty():
		return
	keep(thing, "sand", next)
	say("raked_%d" % next, 2.5)


# --- The blanket --------------------------------------------------------------------------------------------------------


func takes(thing: Dictionary, how: String, id: String) -> bool:
	return thing.id == "picnic_blanket" and how == "dish" and own(thing, "dishes", []).size() < Models.DISHES.size()


func given(thing: Dictionary, how: String, id: String) -> bool:
	if thing.id != "picnic_blanket" or how != "dish":
		return false
	var on: Array = own(thing, "dishes", []).duplicate()
	if on.size() >= Models.DISHES.size():
		say("blanket_full")
		game.hud.bump()  # Back into the satchel it goes.
		return true
	if not Kitchen.take_bowl(game.sim, id):
		return false
	on.append(id)
	keep(thing, "dishes", on)
	used(thing)
	game.hands.thud("picnic_blanket", 0.8)
	return true


## A touch on a bowl takes it up and eats it, sitting down first.
func _eat_from(thing: Dictionary, at: Vector2) -> bool:
	var on: Array = own(thing, "dishes", [])
	var best := -1
	var near := 17.0
	for i in on.size():
		var gap: float = game.screen_gap(node_of(thing).global_transform * (Models.DISHES[i] + Vector3(0, 0.05, 0)), at)
		if gap < near:
			near = gap
			best = i
	if best < 0:
		return false
	var dish: String = on[best]
	var uid := int(thing.uid)
	var up := func() -> void:
		var now: Dictionary = game.sim.by_uid(uid)
		var left: Array = own(now, "dishes", []).duplicate()
		if dish not in left or game.cooking.mouth_full():
			return
		left.erase(dish)
		Kitchen.give_bowl(game.sim, dish)
		keep(now, "dishes", left)
		game.cooking.eat(dish)
	if game.person.action == "floor" and is_on(thing):
		up.call()
	else:
		sit(thing, up)
	return true


# --- Flags --------------------------------------------------------------------------------------------------------------


func _flutter(thing: Dictionary) -> void:
	used(thing)
	_fluttering[int(thing.uid)] = 0.0
	game.sound.effect("cloth", 1.15, 0.8)


func step(dt: float) -> void:
	for uid: int in _fluttering.keys():
		var flags: Node3D = game.home.part_of(uid, "flags")
		_fluttering[uid] += dt
		var t: float = _fluttering[uid]
		if flags == null or t > 2.6:
			if flags:
				flags.rotation.x = 0.0
			_fluttering.erase(uid)
			continue
		flags.rotation.x = 0.75 * sin(t * 8.5) * exp(-t * 1.5) * (1.0 - smoothstep(2.2, 2.6, t))


# --- Putting away -------------------------------------------------------------------------------------------------------


func put_away(thing: Dictionary) -> void:
	_fluttering.erase(int(thing.uid))
	if thing.get("look") == null:
		return
	for dish: String in own(thing, "dishes", []):
		Kitchen.give_bowl(game.sim, dish)
	thing.look.erase("dishes")
	thing.look.erase("open")
	if thing.look.is_empty():
		thing.look = null
