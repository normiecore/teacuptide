class_name TamsGoes
extends RefCounted
## Tam, who is only back for a bit (data/story/beside_5.json, "own_tam"): round the beach, up the hill with the lamp, three things to try, and somewhere
## to not know in. Where Tam stands for it is in world/cove_story.gd.

const Things := preload("res://look/models/story/things_beside_5.gd")
const WHO := "tam"
const IN_HAND := Transform3D(Basis.IDENTITY, Vector3(0.10, 0.46, 0.34))
const FAR := 9  ## Steps round the beach.
const PLACES := ["Hetty's", "Maud's", "Up the hill with Edie"]
const LOOKS := ["tam: That rock used to be over there. I'm not even going to ask.", "tam: That wasn't there either. Or I was facing the other way."]

var game: Node
var part: StoryPart  ## play/story/beside_5.gd
var _with := {}  ## {who: WalksAlong}
var _arms := Armful.new()
var _carries := false
var _dough: Node3D
var _out := -1.0


func _init(main: Node, of: StoryPart) -> void:
	game = main
	part = of


func step(dt: float) -> void:
	if game.shore == null:
		_with.clear()
		_lay_down()
		return
	for who: String in _with:
		_with[who].step(dt)
	if _carries:
		_arms.step(dt, game, game.person.action != "", IN_HAND, 1.0, Vector2(0.4, 0.0))
	if _out >= 0.0 and is_instance_valid(_dough):
		_out += dt
		_gets_out()


func _come(who: String) -> WalksAlong:
	if not game.shore.people.has(who):
		return null
	if not _with.has(who) or not _with[who].is_here():
		_with[who] = WalksAlong.new(game, who)
	return _with[who]


func _let_go() -> void:
	for who: String in _with:
		_with[who].part()
	_with.clear()


func _lay_down() -> void:
	if _carries:
		_carries = false
		var was := _arms.let_go(game.person)
		if is_instance_valid(was):
			was.queue_free()


## Tam goes to a tile of this part of the land, and the player waits for it. Not for ever.
func _goes(who: String, to: Vector2i) -> void:
	var one := _come(who)
	if one == null:
		return
	var there := [false]
	one.ahead(to + game.ashore.part()._origin, func() -> void: there[0] = true)
	var left := 9.0
	while not there[0] and left > 0.0 and one.is_here():
		await part._for(0.2)
		left -= 0.2


# --- Round the beach ----------------------------------------------------------------------------------------------------


## Wherever the player goes. Once they have been far enough, it has been shown.
func show_round() -> bool:
	var shore: Shore = game.shore
	var tam := _come(WHO)
	if tam == null:
		return false
	tam.follow()
	var last: Vector2i = game.walker.tile
	var gone := 0
	var idle := 0.0
	while gone < FAR and idle < 25.0:
		await part._for(0.2)
		if game.shore != shore or not tam.is_here():
			_let_go()
			return false
		idle += 0.2
		if game.walker.tile != last:
			last = game.walker.tile
			idle = 0.0
			gone += 1
			if gone in [3, 7]:
				game.story_play.say_all([LOOKS[int(gone == 7)]])
	_let_go()
	return gone >= FAR


# --- Up the hill --------------------------------------------------------------------------------------------------------


## It gets dark, the player goes ahead with the lamp, and the two of them come behind.
func up_the_hill() -> bool:
	var shore: Shore = game.shore
	var land: Shore = game.ashore.part()
	var tam := _come(WHO)
	if tam == null:
		return false
	if not shore.people.has("mapmaker"):
		_fetch("mapmaker")
	var dad := _come("mapmaker")
	if game.light_now() not in ["dusk", "night"]:
		game.light_goes("dusk")
	var m := MeshKit.new(84)
	preload("res://look/models/story/things_beside_4.gd").lamp(m, Vector3.ZERO, 1.0)
	_arms.hold(game.look.put(m, shore))
	_carries = true
	var top: Vector2i = land.spot("way_on") - land._origin if Shore.SPOTS.get(land.place, {}).has("way_on") else Vector2i(7, 3)
	tam.pace = 0.7
	if dad:
		dad.pace = 0.7
		dad.ahead(land.stands.get(WHO, tam.walker.tile - land._origin) + land._origin)
	tam.follow()
	if dad:
		dad.follow()
	var ok: bool = await part._walk([top], land.place, true)
	var left := 7.0
	while ok and left > 0.0 and game.shore == shore and tam.is_walking():
		await part._for(0.25)
		left -= 0.25
	_lay_down()
	_let_go()
	return ok and game.shore == shore


## Fitch isn't on this beach today, so he comes along it to where Tam is.
func _fetch(who: String) -> void:
	var shore: Shore = game.shore
	var p := FolkModels.today(FolkModels.make(game.look, who), who, game.sim)
	shore.add_child(p)
	var near: Vector2i = shore.spot(WHO)
	for off: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(0, 1)]:
		if shore.can_walk(near + off) and near + off != game.walker.tile:
			near += off
			break
	shore.people[who] = p
	shore.stands[who] = near - shore._origin
	p.position = shore.at(near)


# --- Three goes ---------------------------------------------------------------------------------------------------------


func _put(draw: Callable, at: Vector3) -> Node3D:
	var m := MeshKit.new(85)
	draw.call(m)
	return game.look.put(m, game.shore, at)


func _facing(who: String, at: Vector3) -> void:
	var p: PersonModel = game.shore.people[who]
	var to: Vector3 = at - p.position
	p.rotation.y = atan2(to.x, to.z)


## The dough is on a board between the two of them. It rises, and then it goes.
func bread() -> bool:
	var shore: Shore = game.shore
	_goes(WHO, Vector2i(5, 6))
	if not await part._walk([Vector2i(5, 8), Vector2i(6, 7)], CoveStory.PLACE):
		_let_go()
		return false
	await _goes(WHO, Vector2i(5, 6))
	var spot := shore.at(Vector2i(5, 6)) + Vector3(0.10, 0, 0.75)
	spot.y = shore.floor_at(spot.x, spot.z)
	var board := _put(Things.trestle, spot)
	_dough = _put(Things.dough, spot + Vector3(0, Things.BOARD, 0))
	_facing(WHO, spot)
	game.person.look_at_point(shore.to_global(spot), 6.0)
	var tam: PersonModel = shore.people[WHO]
	for i in 3:
		tam.action = "pat"
		game.person.action = "give" if not PersonModel.GESTURE_FOR.has("give") else ""
		game.sound.effect("pad", 0.9, 0.8)
		await part._for(1.3)
		if game.shore != shore:
			return false
		_dough.scale = Vector3.ONE * (1.25 + 0.28 * i)
	tam.action = ""
	game.person.action = ""
	game.story_play.say_all(["tam: Is it meant to do that?"])
	_out = 0.0
	await part._for(3.4)
	_out = -1.0
	if game.shore != shore:
		return false
	_let_go()
	_clear_later([board, _dough])
	return true


## Over the edge, and slowly away along the ground.
func _gets_out() -> void:
	var k := clampf(_out / 3.2, 0.0, 1.0)
	var over := smoothstep(0.0, 0.35, k)
	var at := _dough.position
	at.x -= 0.006 + 0.004 * over
	var low: float = game.shore.floor_at(at.x, at.z)
	at.y = lerpf(at.y, low, 0.12 * over)
	_dough.position = at
	_dough.scale = Vector3(1.8 + 0.5 * k, 1.8 - 0.75 * k, 1.8 + 0.35 * k) * (1.0 + 0.04 * sin(_out * 7.0))


func _clear_later(all: Array) -> void:
	await part._for(20.0)
	for one: Variant in all:
		if is_instance_valid(one):
			one.queue_free()


func pots() -> bool:
	var shore: Shore = game.shore
	_goes(WHO, Vector2i(10, 7))
	if not await part._walk([Vector2i(9, 8), Vector2i(9, 7)], CoveStory.PLACE):
		_let_go()
		return false
	await _goes(WHO, Vector2i(10, 7))
	var spot := shore.at(Vector2i(9, 7)) + Vector3(0.55, 0, 0.55)
	spot.y = shore.floor_at(spot.x, spot.z)
	var pot := _put(Things.sulky_pot, spot)
	_facing(WHO, spot)
	game.person.look_at_point(shore.to_global(spot), 5.0)
	var tam: PersonModel = shore.people[WHO]
	for i in 2:
		pot.position = spot + Vector3(0, 0.30, 0)
		game.person.action = "pat"
		tam.action = "water"
		game.sound.effect("water", 1.0, 0.7)
		await part._for(1.9)
		if game.shore != shore:
			return false
		pot.position = spot
		game.person.action = ""
		game.sound.effect("atplace_clay", 1.0, 0.7)
		await part._for(0.5)
	tam.action = ""
	_let_go()
	_clear_later([pot])
	return true


func towels() -> bool:
	var shore: Shore = game.shore
	var tam: PersonModel = shore.people.get(WHO)
	for i in 2:
		game.person.action = "pat"
		if tam:
			tam.action = "pat"
		game.sound.effect("cloth", 1.0 - 0.1 * i, 0.9)
		await part._for(1.3)
		if game.shore != shore:
			return false
	game.person.action = ""
	if tam:
		tam.action = ""
	return true


# --- Somewhere to not know in -------------------------------------------------------------------------------------------


func where_to() -> bool:
	var which: int = await part._choose("Where would you not know?", PLACES, "")
	if which < 0:
		return false
	StoryJobs.answer(game.sim, "tam_place", which)
	game.sim.mark_seen(CoveStory.HELPS_AT % which)
	return true
