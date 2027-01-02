class_name Pastime
extends Node
## One small, unhurried thing to do with a thumb. It has no end, no score and no reward, and while nobody touches the
## screen nothing in it may run out, get away or be lost. Someone who looks up at the news and back finds it as it was.
##
## Each is one script in this folder, named in Pastimes.ALL, and keeps to its own files. It is begun by touching the
## thing itself. While it is being done every touch comes to touched(), and the view goes where `look_from` says.

var game: Node
var id := ""  ## The name of its file.
var on := false  ## Whether it is being done now.
## Where the view is while it is being done: {at, yaw, pitch, distance, fov, lift}. `at` is a point in the world, or a
## Callable that gives one. `yaw` is measured from the way the crab faces, or the beach when ashore. Changing it moves
## the view gently. Add "cut": true to go there behind a short blink instead.
var look_from := {}
var talks := false  ## Nobody needs their hands for long, so friends who are here can write while it goes on: the speech button is there.

var taken := []  ## Ids of the pictures taken since note_from_now(), for a page about an outing.
var _last_taken: Variant = null


func _init(main: Node) -> void:
	game = main


## Once, when the game starts: models that are always there. Keep it quick.
func build() -> void:
	pass


## A home has been opened or a new visit has begun. Read what was kept: Calm.part(game.sim, id).
func begin() -> void:
	pass


func note_from_now() -> void:
	taken = []
	_last_taken = game.postcards.kept.get("id")


func note_pictures() -> void:
	var last: Variant = game.postcards.kept.get("id")
	if last != _last_taken:
		_last_taken = last
		if last is String:
			taken.append(last)


## Every frame, whether or not it is being done.
func step(_dt: float) -> void:
	pass


## A thing in the garden was touched. Returns whether it belongs to this.
func use(_thing: Dictionary) -> bool:
	return false


## A touch in the garden that is not on a thing. Returns whether it was meant for this.
func tap_home(_at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	return false


## Whether the garden, a house or the big crab stands before something out past the garden's edge.
func is_hidden(place: Vector3) -> bool:
	var eye: Vector3 = game.view.global_position
	return game.here_home().covers(eye, place) or game.ashore.crab_along(eye, eye.direction_to(place)) < eye.distance_to(place) - 0.6


## How far from a touch on a beach the thing lies that begins it, on the screen. Whatever is nearer to the finger, an
## animal or Nipper, goes first.
func gap_ashore(_at: Vector2) -> float:
	return INF


## Where on the beach that is, for the player's own person to turn their head to, or INF.
func to_see() -> Vector3:
	return Vector3.INF


## The same on a beach.
func tap_ashore(_at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	return false


## A touch while the player rests, on something passing by. It does not wake anything else.
func tap_resting(_at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	return false


## What Nipper says when he is asked and nothing needs doing: {say, at (a point to turn to, if any)}, or nothing.
func idea() -> Dictionary:
	return {}


## Something he can set down beside a resting player, once ever: an id from content.json, or "".
func brings() -> String:
	return ""


## The movement this wants now, for a mark that shows it to whoever doesn't know (play/hints.gd): {id, path: points on the
## screen from where a finger goes down to where it lifts}. One point is a finger that stays. With `any`, a movement any
## way at all counts as having understood. Nothing while a touch will do, or while there is nothing to do.
func trail() -> Dictionary:
	return {}


## What somebody can do now, always on show low on the screen (Pastimes._step_next). With `do` it is a button: {say, do}, and
## `calls` has it swell while it matters most. Without, it is a line that says which movement is wanted, for as long as
## that is new to them: {say, id of its trail}. `after` is how many seconds of nothing happening it waits, for places
## where looking round comes first. The words are in words.json under "steps". Nothing while something happens by itself.
func next_step() -> Dictionary:
	return {}


## Something else that can be done now, on a quieter button over that one: {say, do}, or nothing. It never leaves, and it is
## never the only thing there is to do.
func also() -> Dictionary:
	return {}


## Whether they sit there with a hand free and a view. Then a drink from the satchel is offered where also() would be.
func sits() -> bool:
	return false


## What the way out is called. It never does anything else.
func way_out() -> String:
	return game.words.what_next.get(id, {}).get("out", game.words.what_next.out)


## A step by its name in words.json.
func step_of(which: String, do := Callable(), more := {}) -> Dictionary:
	var out := {"say": game.words.what_next[id][which]}
	if do.is_valid():
		out.do = do
	out.merge(more)
	return out


## Points on the screen, given as parts of its width and height.
func across(points: Array) -> PackedVector2Array:
	var size: Vector2 = game.get_viewport().get_visible_rect().size
	return PackedVector2Array(points.map(func(p: Array) -> Vector2: return size * Vector2(p[0], p[1])))


## Somebody who came along into it and can be talked to there, or null.
func somebody(_who: String) -> Node3D:
	return null


# --- While it is being done -----------------------------------------------------------------------------------------


func start() -> void:
	game.pastimes.start(self)


func leave() -> void:
	game.pastimes.leave()


## Whether it can begin now that they have walked up to it on this beach. Words may have opened on the way, or a small crab
## come out, and those come first.
func may_begin(shore: Shore) -> bool:
	return shore != null and game.shore == shore and (game.mode == game.Mode.SHORE or game.mode == game.Mode.VISITING and id in Pastimes.AT_A_FRIENDS) and not game.hud.is_open() and not game.crabs.busy()


## Walk up to it on this beach, and begin.
func walk_and_start(tile: Vector2i, shore: Shore) -> void:
	game.sound.play("step")
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if may_begin(shore):
			start())


## The button in the corner. Somewhere that needs a page turned on the way out does that here.
func back() -> void:
	leave()


## Whether it holds the view itself this frame, with game.view.put(), instead of by `look_from`.
func aims(_dt: float) -> bool:
	return false


## Whether it is somewhere up on the island, from where all of it can be seen.
func sees_far() -> bool:
	return false


## The hour to light it by. Only somewhere that never sees the sky has one of its own.
func hour() -> float:
	return -1.0


## The lights there, for a place with an hour of its own: where each is in the world, and how bright.
func lamps() -> Array[Vector4]:
	return []


## It has just begun. Set look_from here, and how the person sits or stands.
func began() -> void:
	pass


## Put everything back where it belongs. Also called when the phone was away for hours, so it must work at any moment.
func ended() -> void:
	pass


## Every touch and drag, in points, while it is being done: InputEventScreenTouch and InputEventScreenDrag of one finger.
## Its index can be any number. One that ends `canceled` was taken away by the phone, as for a call: nobody asked for
## anything, so it only puts down what it held.
func touched(_event: InputEvent) -> void:
	pass


## A line under the picture. Few and short: most of the time there should be none.
func say(text: String, seconds := 0.0, who := "") -> void:
	game.hud.say(text, seconds, who, true)


## A short sound, if there is such a recording yet.
func sound(what: String, loud := 0.6, pitch := 1.0) -> void:
	if game.sound.has(what):
		game.sound.effect(what, pitch, loud)


## A note of the scale, in semitones. 12 is the recording as it is.
func note(semitones: int, loud: float) -> void:
	game.sound.effect("note", pow(2.0, (semitones - 12) / 12.0), loud)


## Wait this long. Whoever waits must look afterwards whether it is still being done.
func pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## How far a touch is, on the screen, from a point given as it lies in this room.
func gap_in(room: Node3D, p: Vector3, at: Vector2) -> float:
	return game.screen_gap(room.global_transform * p, at)


## A mesh with a material of its own that throws no shadow.
func bare_mesh(mesh: Mesh, paint: Material, to: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(node)
	return node


## All of the story in here has been seen. Nell's waits for it, so it counts however they left: by the door, or because
## the phone was put away or closed. `after` is what Nipper says about it.
func count_told(step: String, after := "") -> void:
	if game.sim.seen(step):
		return
	if not Story.may_tell(game.sim, step):  # Found early: it is told when the story comes to it.
		Story.saw(game.sim, step)
		return
	game.sim.mark_seen(step)
	_remembers.call_deferred(step, after)  # Once they are out and the view is back: this is called in the middle of going.


## What a room remembers, where the story has a scene of it.
func _remembers(step: String, after: String) -> void:
	var its := Story.part_of(step) if Story.on else -1
	game.story_play.begin_scene(Story.about(its).get("room_scene", ""), func(_was_shown: bool) -> void:
		if after != "":
			game.nipper.later(after))


## Something it keeps with the home.
func kept() -> Dictionary:
	return Calm.part(game.sim, id)


# --- With friends -----------------------------------------------------------------------------------------------------
# For those in Alongside.SHARED. What comes from another phone can be anything, so heard() looks at every part of it.


## I have opened my home, or stand in a friend's.
func visit_began() -> void:
	pass


## Walk over and join in, and whether that can be done now.
func go_to() -> void:
	pass


func may_join() -> bool:
	return true


## "" if it can be gone to, or why not, in words for the player: nobody has built the boat yet. Asked before anybody sets off
## for it (friends/outing.gd), wherever they stand.
func can_go() -> String:
	return ""


## The same as go_to(), for somebody who comes late to a friend who is at it already. Where there is a way to sit down beside
## them at once, this is it.
func join(_id: String) -> void:
	go_to()


## Tells the others who are here something I did in it. Nothing happens while I am alone.
func share(with: Dictionary, sure := true) -> void:
	game.together.alongside.tell(id, with, "", sure)


## Host: what a friend who comes now has to know of it, or nothing.
func for_newcomer() -> Dictionary:
	return {}


## A friend has begun it, or stopped.
func joined(_who: String) -> void:
	pass


func left_by(_who: String) -> void:
	pass


## A friend did something in it.
func heard(_who: String, _with: Dictionary) -> void:
	pass


## A friend who is at it and can be seen, every frame, after their body has moved.
func beside(_who: String, _guest: Company.Guest, _dt: float) -> void:
	pass
