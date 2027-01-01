class_name DotsRound
extends RefCounted
## Dot's day off (data/story/beside_5.json, "own_round"): four letters to put through four doors by what is written on the front, where
## she spends the day, a towel, and the one that is left. Where she is then is in world/cove_story.gd.

const TOWEL := "story:dot_towel"
## In the order of the doors in the job, and whose each door is.
const FRONTS := ["\"The Oven\"", "\"Both of you, half each\"", "\"Mind the pots\"", "\"Left sock, please forward\""]
const DOORS := ["Hetty's door", "Cyril and Mabel's door", "Maud's door", "Nell's door"]
const IN_HAND := [2, 0, 3, 1]  ## How they lie in the bag.
const BRINGS := "olive"
const COMES_DOWN := Vector2i(8, 1)
const WAITS := 4.0  ## Seconds after Dot has finished until there is somebody behind her.

var game: Node
var part: StoryPart  ## play/story/beside_5.gd
var _kept := ""  ## Where she was the last time anybody looked.
var _on: Node  ## And on which landing.
var _walk: WalksAlong
var _with: WalksAlong  ## Whoever brings the towel.
var _in := -1.0
var _towel: Node3D
var _drawn: Array[Node3D] = []


func _init(main: Node, of: StoryPart) -> void:
	game = main
	part = of


func step(dt: float) -> void:
	if game.shore == null or game.shore.place != CoveStory.PLACE or not game.shore.people.has("postie"):
		_walk = null
		_with = null
		_on = null
		_in = -1.0
		return
	for one: WalksAlong in [_walk, _with]:
		if one:
			one.step(dt)
	if is_instance_valid(_towel):
		_drapes(game.shore.people.postie)
	if _in > 0.0:
		_in -= dt
		if _in <= 0.0:
			_comes_by()
	if game.close.is_on() or game.hud.is_open() or game.hud.has_bubble():
		return
	var how := CoveStory.keeps(game.sim, "postie")
	if _on != game.shore:  # She has been there all the time.
		_on = game.shore
		_kept = how
		_lay_out(how)
	elif how != _kept:
		_kept = how
		_goes(how)


## She walks there, and then does as she does there.
func _goes(how: String) -> void:
	if how not in ["wall", "feet", "door"]:
		_settles()
		return
	_lay_out(how)
	_walk = WalksAlong.new(game, "postie")
	_walk.ahead(CoveStory.AT[how][0] + game.shore._origin, _settles)


func _settles() -> void:
	if _walk:
		_walk.part()
		_walk = null
	if game.shore and game.shore.people.has("postie"):
		FolkModels.today(game.shore.people.postie, "postie", game.sim)
		game.shore.people.postie.minds.clear()
		CoveStory.settle(game.shore, game.sim, "postie")


# --- What lies about ----------------------------------------------------------------------------------------------------


func _lay_out(how: String) -> void:
	for d: Node3D in _drawn:
		if is_instance_valid(d):
			d.queue_free()
	_drawn.clear()
	if how == "feet":
		var m := MeshKit.new(81)
		var x: float = CoveStory.SHOES[0] - 7.5
		var z: float = CoveStory.SHOES[1] - 7.5
		for side: float in [-1.0, 1.0]:
			preload("res://look/models/story/things_beside_5.gd").shoe(m, Transform3D(Basis(Vector3.UP, 0.15 * side), Vector3(x + 0.09 * side, game.shore.floor_at(x, z), z)))
		_drawn.append(game.look.put(m, game.shore))


# --- Four letters -------------------------------------------------------------------------------------------------------


## One of the four doors, and whichever letters are still in the bag. The last needs no asking.
func post_it(door: int) -> bool:
	var gone: Array = StoryJobs.of(game.sim, "dot_round").get("spots", []).map(func(i: Variant) -> int: return int(i))
	var left := IN_HAND.filter(func(i: int) -> bool: return i not in gone)
	var note := ""
	while left.size() > 1:
		var which: int = await part.game.story_play.chooses("Which one is for %s?" % DOORS[door], left.map(func(i: int) -> String: return FRONTS[i]), note)
		if which < 0 or game.shore == null:
			return false
		if left[which] == door:
			break
		game.sound.effect("knock", 1.1, 0.6)
		note = "That one comes back out through the slot."
	await part._with_hands("tie", 0.9, "page")
	return game.shore != null


# --- A towel ------------------------------------------------------------------------------------------------------------


func said(job: String) -> void:
	if job == "dot_evening" and Folk.is_known(game.sim, BRINGS) and not game.sim.seen(TOWEL):
		_in = WAITS


## Down the way from the hill, and up to her from behind.
func _comes_by() -> void:
	var shore: Shore = game.shore
	if game.close.is_on() or game.hud.is_open() or _walk or shore.people.has(BRINGS):
		_in = 2.0
		return
	var dot: PersonModel = shore.people.postie
	var who := FolkModels.today(FolkModels.make(game.look, BRINGS), BRINGS, game.sim)
	shore.add_child(who)
	shore.people[BRINGS] = who
	shore.stands[BRINGS] = COMES_DOWN
	who.position = shore.at(COMES_DOWN)
	_with = WalksAlong.new(game, BRINGS)
	var behind: Vector2i = shore.stands.postie + Vector2i(0, -1)
	if _kept == "wall":
		behind = Vector2i(10, 1)
	_with.ahead(behind + shore._origin, func() -> void:
		if not is_instance_valid(dot) or game.shore != shore:
			return
		who.look_at_point(dot.global_position + Vector3(0, 1.0, 0), 2.0)
		towel_on(dot)
		game.sound.effect("cloth", 1.0, 0.9)
		game.sim.mark_seen(TOWEL)
		game.save()
		game.story_play.say_all(["~ A towel lands on Dot from behind.", "olive: Hair as well.", "postie: Forty times I've been past your pool. Forty-one. And I've never had one."]))


func towel_on(dot: PersonModel) -> void:
	var m := MeshKit.new(82)
	m.usual = "cloth"
	preload("res://look/models/story/things_beside_5.gd").towel(m)
	_towel = game.look.put(m, dot)
	_drapes(dot)


## It goes where her head goes.
func _drapes(dot: PersonModel) -> void:
	_towel.transform = dot.rig.bent(PersonModel.HEAD)
	if dot is FolkPerson:  # Her hands stay down, or they would come through it.
		dot.habit = ""
	dot.gesture = ""
