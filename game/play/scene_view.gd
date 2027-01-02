class_name SceneView
extends Node
## A scene that takes the view: one of the big moments of the story. The player can't walk or touch anything while it is on,
## and can skip it from its first second. They are data/scenes.json, under "views". The small scenes, where everybody is free
## to walk about, are play/scenes.gd.
##
##   game.scene_view.begin("whose_hand", func() -> void: ...)
##
## Whoever begins one saves what it changes BEFORE that, so that skipping it, closing the game or a flat battery leaves the
## same home as watching it. This never touches the home. It has actors of its own, and those who live there are only not
## drawn meanwhile, so that watching it again is the same as the first time.
##
## A scene is {"id", "place", "cast", "shots"}, with "past": true for one from long ago, with faded colours and white edges, and "light" for an
## hour of its own.
## Anybody may be "aboard": then all their points are in tiles of the first garden. "plates": [0, 1] in an act lets the old crust slide
## off, and "side": [0, 1] brings up the side that was chosen, in "in" seconds (play/growth_play.gd). "side_to" turns that side to the beach.
## "aboard": "side" counts from the middle of the new side: [along it, out, height]. In an act it takes somebody up there from the beach, with "stands".
## "lift" of a scene, above 1, paints a dark place of the past lighter: 1 is as it is, 2 for a boathouse of tarred boards.
## "past_now": true or false on a shot overrides that for as long as it lasts. "place" is one ashore, wherever the player is, or "set:NAME" (world/scene_sets.gd), which can be shown
## from anywhere. `cast` is {who: {model, kind, size, young, at, yaw}}, `at` in the place's own tiles, and with a third number so
## much over the ground. "model" is an animal, "nell" or anybody else of FolkModels.ALL, "young_nell" with "tall", "young_bartle", "player" (with "wears" for other clothes than today's), "small_crab"
## (SceneCrab, with "shell"), "thing" with "thing" (ViewThings), or "string" with "from" and "to". "with" says whose hands hold it.
## "name" is what the words of somebody without one are said under, and "shows" which parts of an animal are seen: {"splint": 0}.
## Some things move by themselves (SceneProp). "hides" of a scene is what the place has of its own (Shore.extras) that isn't drawn meanwhile.
## A point to go to may have a third number too, and then they climb up to it or down.
## "joint" on a thing with "with" is the one it is worn on. "slides" is for a thing that goes without turning, "hops" for somebody whose "goes" have heights.
## "scenery" is a thing that others sit on or stand in, so that no test minds how close they are.
## "hides" on a scene are things of the beach (Shore.extras) that it has of its own, and so aren't drawn.
## A shot is
##   {"frame": one of FRAMES, "on": [who, ...], "for": seconds, "join": "cut" or "melt", "acts": [...]}
## and may have "says" with "who"; "from", in degrees, the side it is seen from; "up", how steeply it looks down; "share", how much
## of the picture's height they take; "low", how far down it their middle is; "past", over whose shoulder. With words it lasts at least
## as long as they take to read. With "picture": true the picture that the scene leaves in Pictures is of this shot, and else of the last one.
## The scene's "title" stands under it.
## "model": "crab" is the giant crab itself, with the home on it, brought to where the scene wants it ("at", "yaw", and "pace" if it walks).
## It can "do" rest, wave (with "claw" 0 or 1 in the cast), sit, sleep, lie (asleep and over on one side), stand (on tiptoe), half (its eyes halfway shut),
## shut, peep (one eye open), shift (its weight, once) and shake (like a wet dog, for four seconds), and it "looks", "stands" and "turns" as anybody does,
## and has moods. "rise" of a shot lifts its words that many metres, for an animal that is up on its hind legs. "touches": [x, y, height] brings its smaller claw down to that point, slowly, until it does something else. "pace" in an act sets it walking the way it faces, or stops it at 0.
## "model": "giant" is that crab again with a figure of its own and no home on it (SceneGiant), of any "size", for the past and for what it carries.
## "model": "nipper" with "aboard": true stands in that home, on the lantern if there is one. A shot with "about": "crab" or "home" has its
## "eye" and "to" measured from the crab, in metres, or in the tiles of the first garden. "new_side": true has it seen from the side that has come:
## the points are then for one on the left, and turned over for one on the right. "fov" is how wide it sees.
## "if" on somebody in the cast, or on a shot, are conditions as in core/deeds.gd: who hasn't been met isn't there, and what isn't known isn't said.
## "place" takes them all somewhere else from that shot on, and "light" to another hour. "eye" and "to", two points, put the view exactly there instead, and "of": "hands" looks at what somebody is doing.
##   near       one or two faces. `from` is measured from the way the first of `on` looks at the start of the shot
##   wide       all of them and where they are. `from` is measured from the way the place faces
##   over       past the shoulder of `past`, to the first of `on`
##   following  goes along with whoever moves, at the same distance and from the same side
##   still      as wide, and nobody moves
## An act is {"at": seconds into the shot, or nothing for how it is when the shot begins, "who": id} and one or more of
##   "stands": [x, y], there from now on, "goes": [[x, y], ...] with "pace" (a third number is a height, for who flies), "does": what it plays, "mood": one of Face.MOODS, "looks": who, [x, y], "lens" or "", "turns": who, [x, y], degrees, or "out" from the new side,
##   "with": in whose hands it is from now on, or "", "gone": true or false,
##   "hat": whether they have it on. In the cast "on": "head" keeps what is "with" somebody there and not in their hands,
##   and "eye", "with" the giant crab, on one of its eyes.
##   "neck": how far the head turns at most, for two close together. SceneGaps in tests/ says when they go into each other
##
## The view never sweeps, and never goes dark: a shot is cut to, or the picture melts. With less movement every shot is one still
## picture, everybody already where they were going, and they all melt.

signal shown(id: String, shot: int)  ## A shot has begun. -1 is over, or skipped.

const MORE := ["parts_2_3", "parts_4_5", "beside", "beside_late", "opening_night"]  ## Files in data/views, each an array of scenes, beside those in data/scenes.json.
const WINGS := ["gull", "sid"]  ## Who flies to a height. Anybody else climbs or steps up there.
const FRAMES := ["near", "wide", "over", "following", "still"]
const FOV := 34.0
const MELT := 1.2  ## Seconds.
const HOLD := 0.1  ## Before that, for what has to be made ready behind the old picture.
const SHARE := {"near": 0.42, "wide": 0.22, "over": 0.34, "following": 0.30, "still": 0.22}
const UP := {"near": 0.10, "wide": 0.22, "over": 0.20, "following": 0.14, "still": 0.22}
const LOW := 0.58  ## How far down the picture their middle is, to leave room for words over it.
const OFF_GROUND := 0.3  ## Metres the view keeps over it.
const TURN := 6.0
const CRAB_FEELS := {"glad": "delighted", "proud": "delighted", "curious": "curious", "wary": "curious", "surprised": "startled", "tired": "sleepy", "shy": "blissful", "sad": "sad", "cross": "wincing"}
const ON_LANTERN := 1.24  ## Metres up, where Nipper stands on one.
const NEAR := 0.5  ## What is closer than this isn't drawn, in the rest of the game.
const SOONEST := 0.25  ## Seconds into a shot before a touch goes on, so that one touch too many doesn't.
const READS := [1.6, 0.06]  ## Seconds for any words, and for each letter.

static var _all := []
var _on_board := {}  ## Who of the cast is on the crab, and whether their points are those of the new side.
var _growing := {}
var game: Node
var now := {}  ## The scene that is on, or {}.
var shot := -1
var actors := {}  ## {who: Node3D}
var _held := {}  ## {what: whose hands it is in}
var _strings := {}  ## {what: [from, to, how long]}
var _crab := ""  ## Who in the cast is the giant crab, if it is in the scene.
var _crab_was := {}  ## How it was before.
var _crab_does := ""
var _crab_for := 0.0  ## Seconds it has been doing that.
var _crab_pace := 0.0
var _crab_touches := Vector3.INF
var _crab_reach := 0.0
var _crab_last := Vector3.ZERO
var _crab_at_once := false
var _crab_gone := 0.0  ## Metres it has walked since the scene began.
var _then := Callable()  ## What comes once the old picture is kept.
var _waits := 0
var _light := ""
var _place := ""  ## Where the shot is. Most scenes stay where they began.
var _glaze: ShaderMaterial
var _past := 0.0  ## How far the picture is painted as the past.
var clock := 0.0  ## Seconds into the shot.
var _hurried := false  ## The next shot comes because of a touch, so it melts in.
var _pictured := false  ## It has left its picture, or is to leave none.
var _stage: Node3D
var _lent: Shore  ## A place ashore where the player isn't, while a scene plays there.
var _done := Callable()
var _left := 0.0
var _acts := []  ## Those of this shot still to come.
var _goes := {}  ## {who: [points still to go, metres a second]}
var _turns := {}  ## {who: yaw}
var _looks := {}  ## {who: what}
var _eye := Vector3.ZERO
var _to := Vector3.ZERO
var _off := Vector3.ZERO  ## From whoever is followed to the view.
var _aim_off := Vector3.ZERO
var _hidden: Array[Node3D] = []
var _layer: CanvasLayer
var _bubble: Bubble
var _speaks := ""
var _was := {}
var _shot_before := ""
var _framed := []  ## The view that was made up on the spot, if it was such a one, and how far it let the player go.


func _init(main: Node) -> void:
	game = main


static func all() -> Array:
	if _all.is_empty():
		_all = Scenes.data.get("views", []).duplicate()
		for name in MORE:
			if FileAccess.file_exists("res://data/views/%s.json" % name):
				_all.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://data/views/%s.json" % name)))
	return _all


static func by_id(id: String) -> Dictionary:
	for s: Dictionary in all():
		if s.id == id:
			return s
	return {}


## Whether a scene takes the place of the words somebody would say. Not before the whole of the new story is in.
static func may_show(id: String) -> bool:
	return Story.on and not by_id(id).is_empty()


func is_on() -> bool:
	return not now.is_empty()


## Where whoever is looked at stands, for what must not hide them.
func middle() -> Vector3:
	return _to


func can_begin(id: String) -> bool:
	var s := by_id(id)
	if is_on() or s.is_empty() or game.together.away.on():
		return false
	return SceneSets.has(s.place) or _is_there(s.place) or _place_ashore(s.place) != null and not game.crab_is_moving() and game.mode in [game.Mode.HOME, game.Mode.SHORE]


## The scene without the people and shots that don't belong in this home.
func _for_this_home(s: Dictionary) -> Dictionary:
	var fits := func(what: Dictionary) -> bool: return Deeds.met(game.sim, what.get("if", []))
	if s.shots.all(func(each: Dictionary) -> bool: return not each.has("if")) and s.cast.values().all(func(how: Dictionary) -> bool: return not how.has("if")):
		return s
	var out := s.duplicate(true)
	for who: String in s.cast:
		if not fits.call(s.cast[who]):
			out.cast.erase(who)
	out.shots = out.shots.filter(fits)
	for each: Dictionary in out.shots:
		each.on = each.on.filter(func(who: String) -> bool: return out.cast.has(who))
		each.acts = each.get("acts", []).filter(func(a: Dictionary) -> bool: return out.cast.has(a.who))
		for a: Dictionary in each.acts:  # Nor does anybody look at them.
			for what: String in ["looks", "turns", "with"]:
				if a.get(what) is String and s.cast.has(a[what]) and not out.cast.has(a[what]):
					a.erase(what)
	return out


## False if it can't be shown from where the player is. Then `done` has not been called. `again`: somebody watches it once more,
## and it leaves no second picture.
func begin(id: String, done := Callable(), again := false) -> bool:
	if not can_begin(id):
		return false
	var s := _for_this_home(by_id(id))
	game.close.finish()
	game.quiet.wake_at_once()
	game.scenes.stop()
	game.hud.hush()
	if game.walker.is_walking():
		game.walker.stop()
	now = s
	shot = -1
	_pictured = again
	_done = done
	_was = game.view.kept()
	_shot_before = game.view.shot
	_framed = [game.view.framed, game.view.reach]
	_light = game.light_override
	_place = ""
	_past = 0.0
	_on_board.clear()
	_growing.clear()
	for each: Dictionary in s.shots:
		for a: Dictionary in each.get("acts", []):
			for what: String in ["plates", "side"]:
				if a.has(what) and not _growing.has(what):  # Until the scene comes to it.
					_growing[what] = [float(a[what][0]), float(a[what][0]), 0.0, 0.0]
	_grow(0.0)
	_lay_over()
	if _glaze:
		_show_past()
	_once_kept(_open)
	return true


func _open() -> void:
	var s := now
	if s.has("light"):
		game.light_override = s.light
	_go_to(s.place)
	for who: String in s.cast:
		_enter(who, s.cast[who])
	_next()
	if _crab != "":
		_put_crab()
		var beside := _stage.get_node_or_null("Beside") as Node3D  # What the crab lies against is on the side with nothing new.
		if beside and _way_of_side() > 0:
			beside.scale.x = -1.0
			beside.position.x = 2.0 * (actors[_crab] as Node3D).position.x


## Does this once the picture of how it looks now has been kept, which takes two frames. Or the old picture, as it melts, would
## already have everybody where they stand in the next.
func _once_kept(what: Callable) -> void:
	game.view.blink(1.0, MELT)
	_then = what
	_waits = 2


## One goes into Pictures, without the words that lie over it. `scene` on it says which scene it is of.
func _take_picture() -> void:
	var about := {"t": game.clock.now(), "scene": now.id, "under": now.get("title", "")}
	var glaze: ShaderMaterial = _glaze.duplicate() if _glaze and _past > 0.5 else null
	var screen: Vector2 = game.get_viewport().get_visible_rect().size
	var shape := Postcard.WINDOW.size
	var seen := shape * minf(screen.x / shape.x, screen.y / shape.y)
	var picture: Image = await game.postcards.photograph(game.postcards.lens_of(Rect2((screen - seen) * 0.5, seen)))
	if glaze and picture and DisplayServer.get_name() != "headless":
		picture = await _painted(picture, glaze)
	game.pictures.keep(picture, about)


## A picture of the past, painted as the scene is.
func _painted(picture: Image, glaze: ShaderMaterial) -> Image:
	var sheet := SubViewport.new()
	sheet.size = picture.get_size()
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	var under := TextureRect.new()
	under.texture = ImageTexture.create_from_image(picture)
	sheet.add_child(under)
	var over := ColorRect.new()
	over.size = sheet.size
	over.material = glaze
	sheet.add_child(over)
	add_child(sheet)
	await RenderingServer.frame_post_draw
	var out := sheet.get_texture().get_image()
	sheet.queue_free()
	return out


## Over at once. The home is as it would be after watching it, because all of that was saved before.
func skip() -> void:
	if is_on() and _then != _end:  # Asked for again each frame, it would never come to it.
		_once_kept(_end)


## A touch anywhere but on Skip goes on to what comes next, as it does when somebody talks. What was still to happen in this shot
## has happened by then. Touches while one picture melts into the next are let go by, or the melts would pile up.
func hurry() -> void:
	if not is_on() or shot < 0 or _then.is_valid() or game.view.held > 0.3 or game.view.is_leaving() or clock < SOONEST:
		return
	for a: Dictionary in _acts:
		_act(a)
	_acts.clear()
	_hurried = true
	_once_kept(_end if shot + 1 >= now.shots.size() else _next)


## Another home is about to open: what this one was showing ends here, and nothing follows from it.
func leave() -> void:
	if is_on():
		_done = Callable()
		_end()


## The ground that they stand on, and everybody with it.
func _go_to(place: String) -> void:
	var before := _stage
	_give_back()
	if before:
		_go_inside(false)
	_place = place
	if SceneSets.has(place):
		_stage = SceneSets.make(game.look, place)
		game.add_child(_stage)
		_stage.position = SceneSets.AT
		_go_inside(SceneSets.is_inside(place))
	else:
		if not _is_there(place):
			_lend(_place_ashore(place))
		_stage = Node3D.new()
		_area().add_child(_stage)
	for who: String in actors:
		if actors[who].get_parent() == before:
			actors[who].reparent(_stage, false)
	if before:
		before.queue_free()


func _is_there(place: String) -> bool:
	return game.shore != null and game.ashore.part().place == place


## The place of that name ashore, or null.
func _place_ashore(place: String) -> Shore:
	for landing: Shore in game.ashore.shores.values():
		for each: Shore in landing.parts():
			if each.place == place:
				return each
	return null


## Where a scene ashore plays.
func _area() -> Shore:
	return _lent if _lent else game.ashore.part()


## The player isn't there, so the crab is shown waiting off that beach, and nobody but those of the scene is about.
func _lend(area: Shore) -> void:
	_lent = area
	var landing: Shore = game.ashore.shores[Shore.landing_of(area.place)]
	for each: Shore in landing.parts():
		for i in each.still_to_grow():
			each.grow_next()
		each.show_revive(game.sim, game.clock.now())
	if landing != game.shore:
		landing.set_far(false)
	landing.visible = true
	_put_crab()


func _give_back() -> void:
	if _lent == null:
		return
	var landing: Shore = game.ashore.shores[Shore.landing_of(_lent.place)]
	_lent = null
	if landing != game.shore:
		landing.set_far(true)
	if _crab == "":
		_put_crab()


## The landing that is seen although the player isn't there, or "".
func seen_ashore() -> String:
	return Shore.landing_of(_lent.place) if _lent else ""


## Whether the scene that is on has a place made for it, and not one of the island's.
func on_set() -> bool:
	return is_on() and _stage != null and SceneSets.has(_place)


func _go_inside(on: bool) -> void:
	game.look.show_outside(not on)
	game.weather.visible = not on
	if not on:
		return
	game.view.environment.background_color = Color("050403")


## What shines in it, for the game.
func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for l: Array in SceneSets.lamps(_place):
		var at := _stage.to_global(Vector3(l[0], l[1], l[2]))
		out.append(Vector4(at.x, at.y, at.z, l[3]))
	return out


func _enter(who: String, how: Dictionary) -> void:
	var a := _make(who, how)
	a.scale *= float(how.get("size", 1.0))
	if how.get("aboard", false):
		game.home.add_child(a)
		_on_board[who] = str(how.aboard) == "side"
		a.position = _place_of(who, how.at) if how.has("at") else _on_lantern()
	else:
		_stage.add_child(a)
		a.position = _point(how.get("at", [0, 0]), how.get("level", []))
	a.rotation.y = deg_to_rad(float(how.get("yaw", 0.0)))
	actors[who] = a
	a.visible = not how.get("gone", false)
	if how.get("with", "") is String and how.get("with", "") != "":
		_held[who] = how.with
	_feel(a, how.get("mood", ""))
	_play(a, how.get("does", "rest"))


func _make(who: String, how: Dictionary) -> Node3D:
	match how.model:
		"crab":
			_crab = who
			_crab_does = ""
			_crab_gone = 0.0
			_crab_pace = float(how.get("pace", 0.0))
			_crab_at_once = true
			_crab_touches = Vector3.INF
			_crab_reach = 0.0
			_crab_was = {"side": game.crab.tap_side}
			return Node3D.new()
		"nipper":
			return CreatureModels.nipper(game.look)
		"pim", "bo", "dilly", "tuck":
			var one := CreatureModels.crablet(game.look, how.model)
			one.scale = Vector3.ONE * 1.15
			return one
		"young_nell":
			return FolkModels.young_nell(game.look, float(how.get("tall", 0.56)))
		"young_bartle":
			return FolkModels.young_bartle(game.look)
		"player":
			var p := PersonModel.new()
			p.build(game.look)
			p.looks = game.person.looks
			p.dress(how.get("wears", game.dressing.worn_now()))
			return p
		"small_crab":
			return SceneCrab.new(game.look, how)
		"giant":
			return SceneGiant.new(game.look, how)
		"thing":
			if SceneProp.moves(how.thing):
				return SceneProp.new(game.look, how)
			var node := Node3D.new()
			game.look.put_mesh(ViewThings.mesh(how.thing), node)
			return node
		"string":
			_strings[who] = [how.from, how.to, float(how.get("long", 1.0))]
			var node := MeshInstance3D.new()
			node.mesh = ImmediateMesh.new()
			node.material_override = game.look.paint
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			return node
	if how.model in FolkModels.ALL:
		return FolkModels.make(game.look, how.model)
	var a := Regulars.make(game.look, how.model, int(how.get("kind", 0)))
	a.young = float(how.get("young", 0.0))
	for what: String in how.get("shows", {}):  # Such as a splint, or none.
		a.set_meta(what, float(how.shows[what]))
	return a


## `level` is another point whose ground the height is over, for what hangs on a house.
func _point(at: Array, level := []) -> Vector3:
	var over := float(at[2]) if at.size() > 2 else 0.0
	if not level.is_empty():
		return Vector3(_point(at).x, _point(level).y + over, _point(at).z)
	if on_set():
		return Vector3(float(at[0]), SceneSets.floor_at(_place, float(at[0]), float(at[1])) + over, float(at[1]))
	var area := _area()
	var from: Vector2i = Shore.ORIGIN.get(area.place, Vector2i.ZERO)
	var p := Vector3(float(at[0]) + from.x - 7.5, 0, float(at[1]) + from.y - 7.5)
	return Vector3(p.x, area.floor_at(p.x, p.z) + over, p.z)


func _floor(x: float, z: float) -> float:
	return SceneSets.floor_at(_place, x, z) if on_set() else _area().floor_at(x, z)


# --- The giant crab ------------------------------------------------------------------------------------------------------


func has_crab() -> bool:
	return is_on() and _crab != ""


## Whether the scene says where the crab is.
func puts_crab() -> bool:
	return has_crab() or _lent != null


## Where it stands and which way it faces, for the game, in place of where the home says that it is.
func crab_pose() -> Array:
	if _crab == "":
		return game.ashore.pose_at(seen_ashore())
	var at: Node3D = actors[_crab]
	var yaw := at.global_rotation.y
	return [Vector3(at.global_position.x, 0, at.global_position.z) + Vector3(sin(yaw), 0, cos(yaw)) * _crab_gone, yaw]


func _put_crab() -> void:
	var pose: Array = crab_pose() if puts_crab() else game.ashore.pose(game.crab_pose())
	game.crab.jump_to(pose[0], pose[1])
	game._light_yaw = pose[1]


## Called by the game after the crab has its own moods, and before it moves.
func pose_crab(dt: float) -> void:
	if not has_crab() or shot < 0:
		return
	_crab_for += dt
	if not is_still() and not game.view.is_leaving():
		_crab_gone += dt * _crab_pace
	_crab_reach = move_toward(_crab_reach, float(_crab_touches != Vector3.INF), 1.0 if _crab_at_once else dt / 2.2)
	_hold_crab()
	if _crab_at_once:  # So it was before anybody looked.
		_crab_at_once = false
		_put_crab()
		var pose := crab_pose()
		game.crab.settling = 4.0
		for i in 24:
			game.crab.step(0.12, pose[0], pose[1])
		game.crab.settling = 0.7


func _hold_crab() -> void:
	var crab: CrabModel = game.crab
	var still := is_still()
	crab.lean = 0.0
	crab.drowsy = false
	crab.asleep = 0.0
	crab.sit = 0.0
	crab.rise = 0.0
	crab.tap_claw = 0.0
	crab.waving = 0.0
	crab.heel = 0.0
	crab.happy = 0.0
	crab.wander = -1
	crab.feeling = CRAB_FEELS.get(actors[_crab].get_meta("mood", ""), "content")
	match _crab_does:
		"wave":  # Slowly, because the claw is as long as a house.
			crab.tap_side = int(now.cast[_crab].get("claw", 1))
			crab.tap_claw = 1.0 if still else smoothstep(0.0, 1.3, _crab_for)
			crab.waving = 0.0 if still else smoothstep(1.0, 1.6, _crab_for)
			crab.happy = 0.5
		"sit":
			crab.sit = 0.6
		"sleep":
			crab.sit = 1.0
			crab.asleep = 1.0
		"lie":
			crab.sit = 1.0
			crab.asleep = 1.0
			crab.heel = -0.16 if _way_of_side() > 0 else 0.16  # On the side where the new shell is to come.
		"stand":
			crab.rise = 1.0
		"half":
			crab.asleep = 0.5
		"shut":
			crab.asleep = 1.0
		"peep":
			crab.asleep = 1.0
			crab.peeping = 1
		"shift":
			crab.heel = 0.0 if still else 0.055 * sin(clampf(_crab_for / 2.4, 0.0, 1.0) * PI)
		"shake":
			crab.heel = 0.0 if still else 0.24 * sin(_crab_for * 5.0) * smoothstep(0.0, 0.5, _crab_for) * smoothstep(4.0, 2.8, _crab_for)
	if _crab_touches != Vector3.INF:
		crab.offer_at = _crab_touches / CrabModel.SIZE
		_crab_last = crab.offer_at
	elif _crab_reach > 0.0:
		crab.offer_at = _crab_last
	crab.offer = smoothstep(0.0, 1.0, _crab_reach)
	crab.lift = 0.0
	if _crab_does != "peep":
		crab.peeping = -1
	var at := _looked_at(_crab)
	crab.stare = float(at != Vector3.INF)
	if at != Vector3.INF:
		crab.look_at_point(at, 0.3)


## Which way is out from the side that has come, as the crab faces.
func _way_out() -> Vector3:
	var middle := Home._bounds(Ledge.at(game.sim.state)).get_center()
	return Vector3.FORWARD if Ledge.at(game.sim.state) == "terrace_4" else Vector3(signf(middle.x), 0, 0)


## The side of the home that came last: -1 or 1, and 0 when there is none, or the growths aren't in the game.
func _way_of_side() -> int:
	return game.growth.way_of_side() if "growth" in game and game.growth.has_method("way_of_side") else 0


## On the lantern, or on a free bit of ground where the first one stood.
func _on_lantern() -> Vector3:
	var lantern: Dictionary = game.home._lantern()
	if not lantern.is_empty():
		return game.home.things[int(lantern.uid)].position + Vector3(0, ON_LANTERN, 0)
	return game.home.tile_middle(game.free_tile_near(Vector2i(5, 2)))


## Where in the space they are drawn in. Those at home count in tiles of the first garden, [x, y, height].
func _place_of(who: String, at: Array) -> Vector3:
	if who not in _on_board:
		return _point(at)
	if _on_board[who]:
		return _on_side(at)
	var p := Home.at(Vector2i.ZERO) + Vector3(float(at[0]), 0, float(at[1]))
	return Vector3(p.x, _floor_of(who, p.x, p.z) + (float(at[2]) if at.size() > 2 else 0.0), p.z)


## On the side that has come: [along it, out from its middle, height], in the home.
func _on_side(at: Array) -> Vector3:
	var id := Ledge.at(game.sim.state)
	var middle := Home._bounds(id).get_center()
	var out := _way_out()
	var high := float(at[2]) if at.size() > 2 else 0.0
	return Vector3(middle.x, game.home.height_of(id) + high, middle.y) + Vector3(absf(out.z), 0, absf(out.x)) * float(at[0]) + out * float(at[1])


## From the beach up into the home, between two pictures.
func _go_aboard(who: String, where: Variant) -> void:
	_on_board[who] = str(where) == "side"
	actors[who].reparent(game.home, false)
	_goes.erase(who)


func _floor_of(who: String, x: float, z: float) -> float:
	if who not in _on_board:
		return _floor(x, z)
	if _on_board[who]:
		return game.home.height_of(Ledge.at(game.sim.state))
	var zero := Home.at(Vector2i.ZERO)
	var level: String = game.sim.terrace_of(Vector2i(roundi(x - zero.x), roundi(z - zero.z)))
	return game.home.height_of(level if level != "" else "terrace_1") + 0.02


## Whether the home's newest ground is shown as it comes: {"plates" or "side": [from, to, how long, seconds so far]}.
func _grow(dt: float) -> void:
	for what: String in _growing:
		var g: Array = _growing[what]
		g[3] += dt
		_show_grown(what, lerpf(g[0], g[1], smoothstep(0.0, 1.0, clampf(g[3] / maxf(g[2], 0.01), 0.0, 1.0))))


func _show_grown(what: String, share: float) -> void:
	var growth: Node = game.get("growth")
	if growth:
		growth.call("show_" + what, share)


## A point of a shot, in the world.
func _view_point(at: Array, s: Dictionary) -> Vector3:
	match s.get("about", ""):
		"crab":
			var pose := crab_pose()
			var over := -1.0 if s.get("new_side", false) and _way_of_side() > 0 else 1.0
			return Transform3D(Basis(Vector3.UP, pose[1]), pose[0]) * Vector3(float(at[0]) * over, float(at[2]), float(at[1]))
		"home":
			var middle_of := Home.at(Vector2i.ZERO, game.home.height_of("terrace_1") + float(at[2]))
			return game.home.to_global(middle_of + Vector3(float(at[0]), 0, float(at[1])))
		"side":  # [along it, out from it, height], from the middle of the side that has come, wherever that is.
			return game.home.to_global(_on_side(at))
		"nipper":
			return actors["nipper"].global_position + game.home.global_basis.orthonormalized() * Vector3(float(at[0]), float(at[2]), float(at[1]))
	return _stage.to_global(_point(at, s.get("level", [])))


# --- Shot by shot --------------------------------------------------------------------------------------------------------


func _next() -> void:
	shot += 1
	if shot >= now.shots.size():
		_end()
		return
	var s: Dictionary = now.shots[shot]
	clock = 0.0
	_finish_moves()
	if s.get("place", _place) != _place:
		_go_to(s.place)
	if s.has("light"):
		game.light_override = s.light
	_acts = s.get("acts", []).duplicate()
	_speaks = s.get("who", "")
	var words: String = game.islanders.fill(s.says) if s.has("says") else ""
	_left = maxf(float(s.get("for", 3.0)), (READS[0] + words.length() * READS[1]) * maxf(1.0, Paper.text) if words != "" else 0.0)
	while not _acts.is_empty() and not _acts[0].has("at"):  # So it was before anybody looked.
		_act(_acts.pop_front())
	for who: String in _turns:
		actors[who].rotation.y = _turns[who]
	if is_still():  # One picture of how the shot ends.
		for a: Dictionary in _acts:
			_act(a)
		_grow(0.0)
		_acts.clear()
		_finish_moves()
		for i in 40:
			_pose(0.05)
	elif shot == 0 or s.frame == "still" or s.has("place") or s.get("join", "cut") == "melt" and _goes.is_empty():  # Already at it when the picture comes.
		for i in 12 if not _goes.is_empty() else 30:
			_pose(0.05)
	_say(words)
	_aim(s)
	if _glaze and shot > 0 and not is_still() and not _hurried and s.get("join", "cut") == "cut":
		_past = float(_is_past())
		_show_past()
	if shot == 0 or is_still() or _hurried or s.get("join", "cut") == "melt":
		game.view.blink(HOLD, MELT)
	_hurried = false
	if not game.view.is_leaving():  # The view was put for this frame before they moved.
		aims(0.0)
	shown.emit(now.id, shot)


func _is_past() -> bool:
	return now.shots[shot].get("past_now", now.get("past", false))


func _show_past() -> void:
	_glaze.set_shader_parameter("much", smoothstep(0.0, 1.0, _past))
	_glaze.set_shader_parameter("lift", now.get("lift", 1.0))
	_layer.get_child(0).visible = _past > 0.0  # Or the whole screen is read once more for nothing.


func is_still() -> bool:
	return game.view.still


func _say(words: String) -> void:
	if _bubble:
		_bubble.queue_free()
		_bubble = null
	if words == "":
		return
	_bubble = Bubble.new(_name(_speaks))
	_bubble.at = _head
	_bubble.still = is_still()
	_bubble.waits = game.view.is_leaving
	_layer.add_child(_bubble)
	_bubble.put(words)
	_bubble.modulate.a = 0.0
	if actors.has(_speaks) and not is_still() and "talking" in actors[_speaks]:
		actors[_speaks].talking = 0.6 + words.length() * 0.04
	var mood: String = now.shots[shot].get("mood", "")
	if actors.has(_speaks):
		mood = actors[_speaks].mood if "mood" in actors[_speaks] else actors[_speaks].get_meta("mood", "")
	game.sound.voice(_speaks, words, mood, 1.0)


func _name(who: String) -> String:
	if now.cast.get(who, {}).has("name"):
		return now.cast[who].name
	if Named.all().has(who):
		return str(Named.about(who).name)
	return str(game.sim.content.people.get(who, {}).get("name", ""))


func _head() -> Vector2:
	var node: Node3D = actors.get(_speaks)
	if node == null:
		return Vector2.INF
	var box := CloseUp.room_of(node)
	var at := Vector3(box.get_center().x, box.end.y + float(now.shots[shot].get("rise", 0.0)), box.get_center().z)
	return Vector2.INF if game.view.is_position_behind(at) else game.view.unproject_position(at)


func step(dt: float) -> void:
	if not is_on():
		return
	if _then.is_valid():
		_waits -= 1
		if _waits <= 0:
			var what := _then
			_then = Callable()
			what.call()
		return
	if not is_instance_valid(_stage) or not on_set() and _area() == null:  # The ground went from under it.
		_end()
		return
	_hide_others()
	if _bubble:
		var size: Vector2 = _bubble.get_viewport_rect().size
		_bubble.modulate.a = move_toward(_bubble.modulate.a, 0.0 if game.view.is_leaving() else 1.0, dt * 5.0)
		_bubble.lay(Rect2(16.0, 72.0 + game.hud.note.top, size.x - 32.0, size.y - 178.0 - game.hud.note.top), dt)
	if game.view.is_leaving():
		return
	clock += dt
	if not _pictured and clock > _left * 0.6 and (now.shots[shot].get("picture", false) or shot + 1 == now.shots.size()):
		_pictured = true
		_take_picture()
	if _glaze:  # The old picture melts, and its colours with it.
		var goes: bool = shot + 1 == now.shots.size() and not is_still() and clock > _left - MELT * 0.6  # Its white edges go before it is over, or they would jump away.
		_past = move_toward(_past, float(_is_past() and not goes), dt / (MELT * (0.5 if goes else 0.8)))
		_show_past()
	if not is_still():
		while not _acts.is_empty() and float(_acts[0].get("at", 0.0)) <= clock:
			_act(_acts.pop_front())
		_grow(dt)
		if now.shots[shot].frame != "still":
			_pose(dt)
	if clock >= _left:
		if shot + 1 >= now.shots.size():
			_once_kept(_end)
		elif is_still() or now.shots[shot + 1].get("join", "cut") == "melt":
			_once_kept(_next)
		else:
			_next()


func _act(a: Dictionary) -> void:
	var who: String = a.who
	var node: Node3D = actors[who]
	if who == _crab:
		_crab_at_once = _crab_at_once or not a.has("at") or is_still()
		_crab_pace = float(a.get("pace", _crab_pace))
		if a.has("touches"):
			_crab_touches = _spot(a.touches)
		elif a.has("does"):
			_crab_touches = Vector3.INF
	if a.has("aboard"):
		_go_aboard(who, a.aboard)
	if a.has("stands"):
		node.position = _place_of(who, a.stands)
		if who == _crab:
			_crab_gone = 0.0
		if node is SceneCrab:
			node.settle()
	if a.has("side_to"):  # The new side towards the beach.
		var out := _way_out()
		node.rotation.y = atan2(-out.x, out.z) + PI if out.z != 0.0 else out.x * PI * 0.5
	for what: String in ["plates", "side"]:
		if a.has(what):
			_growing[what] = [float(a[what][0]), float(a[what][1]), 0.0 if is_still() else float(a.get("in", 2.0)), 0.0]
	if a.has("gone"):
		node.visible = not a.gone
	if a.has("with"):
		_held[who] = a.with
	if a.has("mood"):
		_feel(node, a.mood)
	if a.has("does"):
		_play(node, a.does)
	if a.has("hat"):
		node.rig.stretch(node.rig.names.hat, Vector3.ONE * (1.0 if a.hat else 0.001))
	if a.has("neck"):
		node.neck = a.neck
	if a.has("looks"):
		_looks[who] = a.looks
	if a.has("turns"):
		if a.turns is float or a.turns is int:
			_turns[who] = deg_to_rad(float(a.turns))
		elif a.turns is String and a.turns == "out":
			_turns[who] = atan2(_way_out().x, _way_out().z)
		else:
			var way := _spot(a.turns) - node.global_position
			_turns[who] = atan2(way.x, way.z) - _stage.global_rotation.y
	if a.has("goes"):
		_goes[who] = [a.goes.map(func(p: Array) -> Vector3: return _place_of(who, p)), float(a.get("pace", 1.0))]


func _feel(node: Node3D, mood: String) -> void:
	if "mood" in node:
		node.mood = mood
	else:
		node.set_meta("mood", mood)


## People have gestures, which end by themselves, and things they go on doing.
func _play(node: Node3D, what: String) -> void:
	if _crab != "" and node == actors.get(_crab):
		_crab_does = what
		_crab_for = 0.0
		return
	if node is NipperModel:
		if what == "wave":
			node.wave(2.0)
		return
	if node is PersonModel:
		if PersonModel.GESTURE_FOR.has(what):
			node.play(what)
		else:
			node.action = {"rest": "", "go": ""}.get(what, what)
	elif node.has_method("play"):
		node.play(what)


func _spot(what: Variant) -> Vector3:
	return _stage.to_global(_point(what)) if what is Array else (actors[what] as Node3D).global_position


## Whoever is still on the way when a shot ends is there when the next begins.
func _finish_moves() -> void:
	for who: String in _goes:
		var to: Array = _goes[who][0]
		if not to.is_empty():
			var from: Vector3 = to[-2] if to.size() > 1 else actors[who].position
			actors[who].position = to[-1]
			if now.cast[who].has("slides"):
				continue
			_turns[who] = atan2(to[-1].x - from.x, to[-1].z - from.z)
			_play(actors[who], "rest")
			if actors[who] is SceneCrab:
				actors[who].settle()
	_goes.clear()
	for who: String in _turns:
		actors[who].rotation.y = _turns[who]
	_turns.clear()


func _pose(dt: float) -> void:
	for who: String in actors:
		var a: Node3D = actors[who]
		if _held.get(who, "") != "" or _strings.has(who):
			continue
		var gone := 0.0
		if _goes.has(who):
			gone = _go_on(a, who, dt)
		elif _turns.has(who):
			a.rotation.y = lerp_angle(a.rotation.y, _turns[who], 1.0 - exp(-dt * (TURN if who != _crab else 0.6)))
		if a is PersonModel:
			_pose_person(a, who, dt, gone > 0.0)
		elif a is NipperModel:
			if _looked_at(who) != Vector3.INF:
				a.look_at_point(_looked_at(who), 0.5)
			a.step(dt)
		elif a.has_method("step"):
			a.gaze = _looked_at(who)
			a.step(dt, gone / a.scale.x)
	for what: String in _held:
		if _held[what] != "":
			_carry(actors[what], actors[_held[what]], now.cast[what])
	for what: String in _strings:
		_draw_string(actors[what].mesh, _strings[what])


func _looked_at(who: String) -> Vector3:
	var at: Variant = _looks.get(who, "")
	if at is String and at == "":
		return Vector3.INF
	if at is String and at == "lens":
		return _eye
	if at is Array:
		return _stage.to_global(_point(at)) + Vector3(0, 0.35 if at.size() < 3 else 0.0, 0)
	return _face_of(actors[at])


func _face_of(node: Node3D) -> Vector3:
	if node is PersonModel:
		return node.face()
	return node.global_position + Vector3(0, 0.35 if node is Animal else CloseUp.room_of(node).size.y * 0.6, 0)


func _pose_person(p: PersonModel, who: String, dt: float, walks: bool) -> void:
	var at := _looked_at(who)
	if at != Vector3.INF:
		p.look_at_point(at, 0.5)
	match p.get_meta("mood", ""):
		"glad": p.be_glad(0.3)
		"surprised": p.be_amazed(0.3)
	p.step(dt, walks)


## Between both hands, turned the way they face.
func _carry(what: Node3D, whose: Node3D, how: Dictionary) -> void:
	if how.has("joint"):  # Worn, on one of its joints.
		what.global_transform = whose.global_transform * (whose as Animal).of((whose as Animal).names[how.joint])
		return
	if whose is Animal and how.has("on") and (whose as Animal).names.has(how.on):  # Worn, on one of its joints.
		what.global_transform = whose.global_transform * (whose as Animal).of((whose as Animal).names[how.on])
		return
	var at: Vector3 = whose.global_position
	if whose is PersonModel:
		at = whose.face() if str(how.get("on", "")) == "head" else (whose.hand(-1.0) + whose.hand(1.0)) * 0.5
	if str(how.get("on", "")) == "eye":  # On the giant crab's eye, towards whoever looks.
		var eye: Vector3 = game.crab.eye(1)
		var to_us: Vector3 = (game.view.global_position - eye).normalized()
		what.look_at_from_position(eye + to_us * float(how.get("out", 0.8)), game.view.global_position, Vector3.UP, true)
		return
	var off: Array = how.get("off", [0, 0, 0])
	what.global_position = at + whose.global_basis.orthonormalized() * Vector3(off[0], off[1], off[2])
	what.global_rotation.y = whose.global_rotation.y + deg_to_rad(float(how.get("yaw", 0.0)))


## Tight when they are as far apart as it is long, and on the ground between them when they aren't.
func _draw_string(mesh: ImmediateMesh, how: Array) -> void:
	var from: Node3D = actors[how[0]]
	var to: Node3D = actors[how[1]]
	var a := _stage.to_local(from.hand(1.0) if from is PersonModel else from.global_position)
	var b := _stage.to_local(to.global_position + Vector3(0, 0.10, 0) * to.scale.x)
	var slack := maxf(0.0, how[2] - a.distance_to(b))
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var side := (b - a).cross(Vector3.UP).normalized() * 0.006
	for i in 17:
		var k := i / 16.0
		var p := a.lerp(b, k)
		p.y = maxf(p.y - slack * 1.4 * sin(k * PI), _floor(p.x, p.z) + 0.012)
		for s: float in [-1.0, 1.0]:
			mesh.surface_set_color(Color("f2ead8"))
			mesh.surface_set_normal(Vector3.UP)
			mesh.surface_set_uv(Vector2(k, s))
			mesh.surface_add_vertex(p + side * s + Vector3(0, 0.005 * s, 0))
	mesh.surface_end()


## A third number in "goes" is a height: a bird goes up to it, and what is under the ground comes out.
func _go_on(a: Node3D, who: String, dt: float) -> float:
	var to: Array = _goes[who][0]
	var how: Dictionary = now.cast[who]
	var over := a.position.y - _floor_of(who, a.position.x, a.position.z)
	var high: float = to[0].y - _floor_of(who, to[0].x, to[0].z)
	var rises := not how.has("slides") and not how.has("hops") and (maxf(over, high) > 0.05 or minf(over, high) < -0.02)
	var off := Vector2(to[0].x - a.position.x, to[0].z - a.position.z)
	var all := Vector3(off.x, high - over if rises else 0.0, off.y)
	var by := all.limit_length(float(_goes[who][1]) * dt)
	var x := a.position.x + by.x
	var z := a.position.z + by.z
	if how.has("slides"):
		a.position = Vector3(x, a.position.y, z)
	elif how.has("hops"):  # Up on a seat, or down from one, as it goes.
		over = lerpf(over, to[0].y - _floor_of(who, to[0].x, to[0].z), clampf(by.length() / maxf(off.length(), 0.001), 0.0, 1.0))
		a.position = Vector3(x, _floor_of(who, x, z) + over, z)
	else:
		a.position = Vector3(x, _floor_of(who, x, z) + (over + by.y if rises else 0.0), z)
	if not a is PersonModel and not a is SceneCrab and not how.has("slides"):
		_play(a, "fly" if high > 0.3 and now.cast[who].model in WINGS else "go")
	if off.length() > 0.02 and not how.has("slides"):
		a.rotation.y = lerp_angle(a.rotation.y, atan2(off.x, off.y), 1.0 - exp(-dt * TURN))
	if all.length() <= by.length() + 0.001:
		to.pop_front()
		if to.is_empty():
			_goes.erase(who)
			if a is Animal:
				a.play("rest")
	return Vector2(by.x, by.z).length()


# --- The view --------------------------------------------------------------------------------------------------------------


## Set by who is in it and how large they are, so that nothing here is in metres.
func _aim(s: Dictionary) -> void:
	var box := AABB()
	for who: String in s.on:
		var its := _room(actors[who], s)
		box = box.merge(its) if box.has_volume() else its
	var shape: Vector2 = game.get_viewport().get_visible_rect().size
	var wide := maxf(box.size.x, box.size.z)
	var high := box.size.y / float(s.get("share", SHARE[s.frame]))
	if s.on.size() > 1 and not s.has("share"):
		high = maxf(high, wide * 1.3 * shape.y / shape.x)
	var far := high / (2.0 * tan(deg_to_rad(FOV) * 0.5))
	var first: Node3D = actors[s.on[0]]
	var yaw := deg_to_rad(float(s.get("from", 0.0)))
	match s.frame:
		"near", "following":
			yaw += first.global_rotation.y
		"over":
			var back: Vector3 = actors[s.past].global_position - first.global_position
			yaw += atan2(back.x, back.z)
			far = maxf(far, Vector2(back.x, back.z).length() + CloseUp.room_of(actors[s.past]).size.y * 2.2)
		_:
			yaw += _stage.global_rotation.y
	var up := float(s.get("up", UP[s.frame]))
	_to = box.get_center()
	_eye = _to + Vector3(sin(yaw) * cos(up), sin(up), cos(yaw) * cos(up)) * far
	if s.frame == "over":  # A little over the top of their head, so that it stands low in the picture, whichever of the two is higher up.
		var theirs := CloseUp.room_of(actors[s.past])
		var top := Vector3(theirs.get_center().x, theirs.end.y, theirs.get_center().z)
		var flat := Vector2(top.x - _to.x, top.z - _to.z).length()
		_eye.y = lerpf(_to.y, top.y + theirs.size.y * (up + 0.15), far * cos(up) / maxf(flat, 0.1))
	if s.has("eye"):
		_eye = _view_point(s.eye, s)
		_to = _view_point(s.to, s)
		_off = _eye - first.global_position
		_aim_off = _to - first.global_position
		return
	_eye.y = maxf(_eye.y, _ground(_eye) + OFF_GROUND)
	_eye.y += _over_banks(_eye, Vector3(_to.x, box.position.y + 0.06, _to.z))
	_to.y += high * (float(s.get("low", LOW)) - 0.5)
	_off = _eye - first.global_position
	_aim_off = _to - first.global_position


## Somebody in the view: all of an animal, and of a person in a near shot the head and shoulders, or the hands.
func _room(node: Node3D, s: Dictionary) -> AABB:
	if node is PersonModel and s.frame == "near":
		if s.get("of", "") == "hands":
			return AABB((node.hand(-1.0) + node.hand(1.0)) * 0.5, Vector3.ZERO).grow(0.24 * node.scale.x)
		var at: Vector3 = node.face()
		var big := 0.34 * node.scale.x
		return AABB(at - Vector3(big, big * 1.9, big), Vector3(big * 2.0, big * 3.1, big * 2.0))
	return CloseUp.room_of(node)


## How much higher it must be for no bank to hide their feet.
func _over_banks(eye: Vector3, foot: Vector3) -> float:
	var up := 0.0
	for i in range(3, 20):  # Right at their feet the ground is always as high as they are.
		var k := i / 20.0
		up = maxf(up, (_ground(foot.lerp(eye, k)) + 0.05 - lerpf(foot.y, eye.y, k)) / k)
	return up


func _ground(at: Vector3) -> float:
	var here := _stage.to_local(at)
	return _stage.to_global(Vector3(here.x, _floor(here.x, here.z), here.z)).y


## Called by the game for every frame in which it aims the view. True while this does it.
func aims(dt: float) -> bool:
	if not is_on() or shot < 0:
		return false
	var s: Dictionary = now.shots[shot]
	if s.frame == "following" and not is_still():  # Level, because a hop would shake it.
		var at: Vector3 = actors[s.on[0]].global_position
		_eye = _eye.lerp(at + _off, 1.0 - exp(-dt * 12.0))
		if not s.has("eye"):
			_eye.y = maxf(_eye.y, _ground(_eye) + OFF_GROUND)
		_to = _to.lerp(at + _aim_off, 1.0 - exp(-dt * 12.0))
	elif s.has("about"):  # It goes along with the crab.
		_eye = _view_point(s.eye, s)
		_to = _view_point(s.to, s)
	if not game.view.put(dt, _eye, _to, float(s.get("fov", FOV))):
		game.view.near = clampf(_eye.distance_to(_to) * 0.2, 0.03, NEAR)  # Something the size of a button is seen from very close by.
	return true


# --- What lies over it, and the end -----------------------------------------------------------------------------------------


## Nothing under it can be touched. Skip ends it, and a touch anywhere else goes on to the next shot.
func _lay_over() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 50
	add_child(_layer)
	var catch := Control.new()
	catch.set_anchors_preset(Control.PRESET_FULL_RECT)
	catch.mouse_filter = Control.MOUSE_FILTER_STOP
	catch.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenTouch and not e.pressed and not e.canceled and not e.long_press:
			hurry())
	_layer.add_child(catch)
	if now.get("past", false) or now.shots.any(func(s: Dictionary) -> bool: return s.get("past_now", false)):
		var glaze := ColorRect.new()
		glaze.set_anchors_preset(Control.PRESET_FULL_RECT)
		glaze.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var painted := ShaderMaterial.new()
		painted.shader = load("res://look/shaders/past.gdshader")
		painted.set_shader_parameter("brush", game.look.brush)
		painted.set_shader_parameter("much", 0.0)
		glaze.material = painted
		_glaze = painted
		_layer.add_child(glaze)
		_layer.move_child(glaze, 0)
	var b := Paper.button("Skip", skip, true)
	b.theme = Paper.theme()
	b.name = "Skip"
	b.custom_minimum_size = Vector2(76, 44)
	b.modulate.a = 0.85
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	var clear: float = game.hud.note.top
	b.offset_top += clear
	b.offset_bottom += clear
	catch.add_child(b)
	game.hud.visible = false


func _hide_others() -> void:
	if game.nipper.body.visible and (not on_set() or actors.has("nipper")):
		game.nipper.body.visible = false
		_hidden.append(game.nipper.body)
	if on_set() and _on_board.is_empty():
		return
	var there: Array[Node3D] = game.close.who_is_about()
	if on_set():
		there.append(game.home.crablets())
		for each in there:
			if is_instance_valid(each) and each.visible and each not in actors.values():
				each.visible = false
				_hidden.append(each)
		return
	_let_it_rain(false)
	for what: String in now.get("hides", []):  # What the scene has a copy of that moves.
		var own: Variant = _area().extras.get(what)
		if own is Node3D and own.visible:
			own.visible = false
			_hidden.append(own)
	for what: String in now.get("hides", []):
		there.append(game.ashore.shores[Shore.landing_of(_area().place)].extras.get(what))
	for group: Node in _area().find_children("*", "NeighbourSpots", false, false):
		there.append(group)
	for each in there:
		if is_instance_valid(each) and each.visible and each.get_parent() != _stage:
			each.visible = false
			_hidden.append(each)


## Drops are made for a view from far off. Close to somebody's face each is as large as an egg.
func _let_it_rain(on: bool) -> void:
	var drops: Variant = _area().get("_rain") if _area() else null
	if drops is MultiMeshInstance3D:
		drops.layers = 1 if on else 0


func _end() -> void:
	_let_it_rain(true)
	var id: String = now.id
	if on_set():
		_go_inside(false)
	game.light_override = _light
	now = {}
	shot = -1
	_then = Callable()
	_hurried = false
	for what: String in _growing:
		_show_grown(what, 1.0)
	for each in _hidden:
		if is_instance_valid(each):
			each.visible = true
	_hidden.clear()
	for who: String in actors:
		if is_instance_valid(actors[who]) and actors[who].get_parent() != _stage:
			actors[who].queue_free()
	actors.clear()
	_goes.clear()
	_turns.clear()
	_looks.clear()
	_acts.clear()
	_held.clear()
	_strings.clear()
	_glaze = null
	_bubble = null
	if is_instance_valid(_stage):
		_stage.queue_free()
	_stage = null
	_give_back()
	_layer.queue_free()
	game.hud.visible = true
	game.travel.untouched = minf(game.travel.untouched, 0.0)  # Whatever waited to ask something gives them a moment first.
	if _crab != "":
		_crab = ""
		game.crab.waving = 0.0
		game.crab.heel = 0.0
		game.crab.rise = 0.0
		game.crab.offer = 0.0
		game.crab.asleep = 0.0
		game.crab.peeping = -1
		game.crab.tap_claw = 0.0
		game.crab.tap_side = _crab_was.side
		var pose: Array = game.ashore.pose(game.crab_pose())
		game.crab.jump_to(pose[0], pose[1])
		game._light_yaw = game.crab_pose()[1]
	game.view.near = NEAR
	game.view.unframe(_shot_before, _was)
	if _shot_before == "framed":  # Or there would be nothing to look with.
		game.view.framed = _framed[0]
		game.view.reach = _framed[1]
	game.view.blink(HOLD, MELT)
	shown.emit(id, -1)
	var then := _done
	_done = Callable()
	if then.is_valid():
		then.call()
