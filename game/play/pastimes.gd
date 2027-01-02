class_name Pastimes
extends Node
## Keeps the small quiet things to do in play/pastimes/ together: passes touches on to them, holds the view and the
## words while one is being done, and has its buttons: what comes next, in the middle under a thumb, the way out in the
## satchel's place, and the camera across from it. They never change places, and each says what it does.

const ALL := ["passing", "cup", "sea_room", "mending", "stars", "stones", "string", "shell", "plug", "sand", "knitting", "hearth", "chamber", "frogs", "bath", "lamps", "boathouse", "cafe", "coast_path", "campfire", "carts", "supper", "bucket", "perch", "vanes", "house", "doors", "prints", "hut", "lookout", "benches", "washing", "cupboard", "jetty", "drift", "flag", "ice_seat", "kayak", "kite", "ways", "hill", "stage", "song", "warm", "nurse", "suds", "lodging", "fish_bucket", "fishing", "open_sea", "sailing", "giant", "wave", "raise"]  ## In the order they are asked about a touch: a bubble floats in front of everything.
const AT_A_FRIENDS := ["fishing", "lookout", "benches", "stones", "sand", "stars", "cup", "hearth", "kayak", "cafe", "coast_path", "campfire", "carts", "supper", "sailing", "kite"]  ## What a guest can do at somebody else's, with something of their own or with nothing.
const INDOORS := ["mending"]
const LEAVE := 54.0  ## Size of the button that ends it.
const NEXT := 54.0  ## Height of the one for what comes next.
const ALSO := 46.0  ## And of the quieter one over it, for something else that can be done.
const BESIDE := 108.0  ## Kept clear for the other one on both sides, so that it stays in the middle for either hand.
const CREAM := Color("fff4dc")
const CAMERA := 50.0  ## Of the round button that takes a picture without stopping anything.
const SEEN_FOR := 1.5  ## Seconds that picture lies over the button.
const NONE := -99

static var unasked := true  ## A test that must not be interrupted keeps what would come by itself away.

var game: Node
var all: Array[Pastime] = []
var now: Pastime
var _button := Control.new()
var _shown := {}  ## The view being shown, to notice when it changes.
var _way: ClearWay  ## What stands between that and what is done, left out of the picture.
var _to_clear := false
var _asked := -1
var _before := {}
var _press := 0.0
var _finger := NONE  ## The one that is listened to.
var _last := Vector2.ZERO  ## And where it was last.
var _on_button := false
var _on_cog := false
var _next := Control.new()
var _step := {}  ## What is on it: see Pastime.next_step().
var _wanted := ""  ## What it is to say, and for how long nothing has happened since.
var _still_for := 0.0
var _press_next := 0.0
var _on_next := false
var _calls := 0.0
var _also := Control.new()
var _other := {}  ## What is on the one over it: see Pastime.also().
var _press_also := 0.0
var _on_also := false
var _bold: Font
var _said_out := ""  ## While it fades.
var _camera := Control.new()
var _on_camera := false
var _press_camera := 0.0
var _on_speech := false
var _new: Texture2D  ## The picture just taken, for a moment.
var _new_for := 0.0


func _init(main: Node) -> void:
	game = main
	_way = ClearWay.new(main)
	for each: String in ALL:
		var path := "res://play/pastimes/%s.gd" % each
		if ResourceLoader.exists(path):
			var one: Pastime = (load(path) as GDScript).new(main)
			one.id = each
			all.append(one)
			add_child(one)


func build() -> void:
	_button.size = Vector2.ONE * LEAVE
	_button.pivot_offset = _button.size * 0.5
	_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button.modulate.a = 0.0
	_button.draw.connect(_draw_button)
	game.hud.add_over(_button)
	_bold = Paper.font("Alegreya", 700)
	_next.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_next.modulate.a = 0.0
	_next.visible = false
	_next.draw.connect(_draw_next)
	game.hud.add_over(_next)
	_also.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_also.modulate.a = 0.0
	_also.visible = false
	_also.draw.connect(_draw_also)
	game.hud.add_over(_also)
	_camera.size = Vector2.ONE * CAMERA
	_camera.pivot_offset = _camera.size * 0.5
	_camera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camera.modulate.a = 0.0
	_camera.visible = false
	_camera.draw.connect(_draw_camera)
	game.hud.add_over(_camera)
	for each in all:
		await Cover.breath()
		each.build()


func begin() -> void:
	for each in all:
		each.begin()


func named(id: String) -> Pastime:
	for each in all:
		if each.id == id:
			return each
	return null


func is_on() -> bool:
	return now != null


func step(dt: float) -> void:
	for each in all:
		each.step(dt)
	_step_view(dt)


## The same in a room, for the ones done at a workbench, which can stand in there.
func step_indoors(dt: float) -> void:
	for id: String in INDOORS:
		named(id).step(dt)
	_step_view(dt)


## The same at a friend's, for the few that can be done there.
func step_away(dt: float) -> void:
	for id: String in AT_A_FRIENDS:
		named(id).step(dt)
	named("knitting").step_scarf(dt)
	named("string").keep_white()
	_step_view(dt)


func _step_view(dt: float) -> void:
	if _way.is_on() and not _shown.has("keeps") and not game.view.is_leaving():
		_way.bring_back()
	_press = move_toward(_press, 0.0, dt * 3.5)
	# It stays faintly there, so nobody has to look for the way out.
	var want := 0.0 if now == null or _is_covered() else (1.0 if game.travel.untouched < 8.0 else 0.6)
	_button.modulate.a = move_toward(_button.modulate.a, want, dt * 2.5)
	_button.visible = _button.modulate.a > 0.0
	if _button.visible:
		_button.position = _middle() - _button.size * 0.5
		_button.scale = Vector2.ONE * (1.0 - 0.14 * sin(_press * PI))
		_button.queue_redraw()
	_step_next(dt)
	_step_also(dt)
	_step_camera(dt, want)


## Something from the satchel can be chosen up on a shell in the bay. The fingers are that tray's then, and no button lies over it.
func _is_covered() -> bool:
	return game.hud.is_open() or game.hud.cloth.open


## The button or line for what comes next. One gives way to another by fading, never by changing under a finger.
func _step_next(dt: float) -> void:
	var step_: Dictionary = {} if now == null or _is_covered() else now.next_step()
	if not step_.is_empty() and not step_.has("do") and step_.has("id") and game.hints.knows(step_.id):
		step_ = {}
	var says: String = step_.get("say", "")
	if says != _wanted:
		_wanted = says
		_still_for = 0.0
	_still_for = _still_for + dt if _finger == NONE else 0.0
	var due: bool = says != "" and (_still_for >= float(step_.get("after", 0.0)) or _next.modulate.a > 0.0 and _step.get("say", "") == says)
	if due and (_next.modulate.a <= 0.0 or _step.get("say", "") == says):
		if _step.get("say", "") != says:
			_calls = 0.0
		_step = step_
	else:
		due = false
	_press_next = move_toward(_press_next, 0.0, dt * 3.5)
	_next.modulate.a = move_toward(_next.modulate.a, float(due), dt * 5.0)
	_next.visible = _next.modulate.a > 0.0
	if not _next.visible:
		return
	_calls = _calls + dt if _step.get("calls", false) else 0.0
	var screen := _next.get_viewport_rect().size
	var points := _points()
	var wide := _bold.get_string_size(_step.say, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + (44.0 if _step.has("do") else 0.0)
	_next.size = Vector2(maxf(wide, 128.0 if _step.has("do") else 0.0), NEXT)
	_next.pivot_offset = _next.size * 0.5
	_next.position = Vector2((screen.x - _next.size.x) * 0.5, _middle().y - NEXT * 0.5)
	var swell := 0.0 if game.view.still else 0.07 * absf(sin(_calls * 5.0))
	_next.scale = Vector2.ONE * (1.0 + swell - 0.08 * sin(_press_next * PI))
	_next.queue_redraw()


## The one over it, for as long as there is something else to do.
func _step_also(dt: float) -> void:
	var want: Dictionary = {} if now == null or _is_covered() else now.also()
	if want.is_empty() and now != null and not _is_covered() and now.sits() and game.cooking.may_sip():
		want = {"say": game.words.steps.drink_button, "do": func() -> void: game.cooking.eat(game.cooking.to_drink())}
	var due: bool = not want.is_empty() and (_also.modulate.a <= 0.0 or _other.get("say", "") == want.say)
	if due:
		_other = want
	_press_also = move_toward(_press_also, 0.0, dt * 3.5)
	_also.modulate.a = move_toward(_also.modulate.a, float(due), dt * 5.0)
	_also.visible = _also.modulate.a > 0.0
	game.hud.lifted = maxf((ALSO + 12.0) * _also.modulate.a, _over_speech())
	if not _also.visible:
		return
	var screen := _also.get_viewport_rect().size
	var wide := _bold.get_string_size(_other.say, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(17)).x + 38.0
	_also.size = Vector2(maxf(wide, 108.0), ALSO)
	_also.pivot_offset = _also.size * 0.5
	_also.position = Vector2((screen.x - _also.size.x) * 0.5, _middle().y - NEXT * 0.5 - 12.0 - ALSO)
	_also.scale = Vector2.ONE * (1.0 - 0.08 * sin(_press_also * PI))
	_also.queue_redraw()


## The camera, once somebody has had it out of the satchel. A touch takes what is on the screen, and what is being done goes on.
func _step_camera(dt: float, want: float) -> void:
	_press_camera = move_toward(_press_camera, 0.0, dt * 3.5)
	_new_for = move_toward(_new_for, 0.0, dt)
	if _new_for <= 0.0:
		_new = null
	_camera.modulate.a = move_toward(_camera.modulate.a, want if game.sim.seen("postcard") else 0.0, dt * 2.5)
	_camera.visible = _camera.modulate.a > 0.0
	if not _camera.visible:
		return
	var middle := _middle()
	_camera.position = Vector2(_camera.get_viewport_rect().size.x - middle.x, middle.y) - _camera.size * 0.5
	_camera.scale = Vector2.ONE * (1.0 - 0.14 * sin(_press_camera * PI))
	_camera.queue_redraw()


## Where the speech button goes: over the camera, a thumb away from the way out.
func place_to_talk(size: float) -> Vector2:
	var middle := _middle()
	return Vector2(_camera.get_viewport_rect().size.x - middle.x, middle.y - CAMERA * 0.5 - 14.0 - size * 0.5) - Vector2.ONE * size * 0.5


## How far long words have to go up to stand over that button. Short ones fit beside it.
func _over_speech() -> float:
	var button: Control = game.together._button
	var screen := _camera.get_viewport_rect().size
	if now == null or not now.talks or not button.visible or game.hud.words_width() < screen.x - 2.0 * (button.position.x + button.size.x + 8.0 if button.position.x < screen.x * 0.5 else screen.x - button.position.x + 8.0):
		return 0.0
	return maxf(0.0, screen.y - game.hud._safe.y - 114.0 - button.position.y + 8.0) * button.modulate.a


func _snap() -> void:
	_press_camera = 1.0
	var picture: Texture2D = await game.postcards.snap()
	if picture:
		_new = picture
		_new_for = SEEN_FOR


## Smaller for a long one in large words, rather than under the way out.
## Wool, or anything else that is spun, has just been collected: {material: rows}.
func wool_came(got: Dictionary) -> void:
	named("knitting").came(got)


func _points() -> int:
	var points := Paper.pt(20)
	var room: float = _next.get_viewport_rect().size.x - BESIDE * 2.0 - (44.0 if _step.has("do") else 0.0)
	var wide := _bold.get_string_size(_step.say, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	return points if wide <= room else maxi(13, floori(points * room / wide))


## Where the satchel is otherwise.
func _middle() -> Vector2:
	return game.hud.satchel.position + game.hud.satchel.size * 0.5 - Vector2(0, 8)


# --- Beginning and ending -------------------------------------------------------------------------------------------


func start(which: Pastime) -> void:
	if now == which:
		return
	if now:
		leave()
	game.quiet.wake(false)
	game.hands.unpress()  # A finger that is still down holds nothing in the garden any more.
	game.crabs.unpress()
	game.hud.close()
	game.hud.hush()
	_before = {"turn": game.view.turn, "tilt": game.view.tilt, "zoom": game.view.zoom, "shot": game.view.shot}
	now = which
	now.on = true
	_finger = NONE
	_shown = {}
	game.set_mode(game.Mode.PASTIME)
	now.began()


func leave() -> void:
	if now == null:
		return
	var was := now
	now = null
	was.on = false
	was.ended()
	game.hud.hush()
	game.hud.hushed = game.quiet.hushes()  # Or whatever is said on the way out is kept back.
	game.set_mode(game.Mode.VISITING if game.together.away.on() else game.Mode.SHORE if game.shore else game.Mode.HOME)
	if game.shore:
		game.view.shot = game.ashore.shot()
	if not game.shore:  # The garden as they had it.
		game.view.turn = _before.get("turn", 0.0)
		game.view.tilt = _before.get("tilt", 0.0)
		game.view.zoom = _before.get("zoom", 1.0)
	game.view.pace = 1.3
	if _shown.has("keeps"):  # What was left out comes back behind the old picture.
		game.view.blink(CloseUp.HOLD, CloseUp.MELT)
	_shown = {}
	_to_clear = false
	game.sim.dirty = true


## The view for whatever is being done. One with `keeps`, the uids of what belongs to it, melts in, goes round the giant crab, and has whatever
## else stands before it left out, as CloseUp does.
func aim(dt: float) -> void:
	if now.aims(dt):
		return
	var from := now.look_from
	if from.is_empty():
		return
	var at: Vector3 = from.at.call() if from.at is Callable else from.at
	if from != _shown:
		if from.get("cut", false) and not _shown.is_empty():
			game.view.blink()
		_shown = from.duplicate()
		_to_clear = from.has("keeps")
		if _to_clear:
			game.view.blink(CloseUp.HOLD, CloseUp.MELT)
		game.view.frame(from)
	game.view.follow(dt, game.shore.rotation.y if game.shore else game.rooms.room.rotation.y if game.rooms.on() else game.crab.yaw(), at)
	if _to_clear and not game.view.is_leaving():
		_to_clear = false
		_way.bring_back()
		_way.hide(game.view.global_position, at, 2.0 * float(from.distance) * tan(deg_to_rad(from.fov) * 0.5), from.lift, game.person.global_position.y, from.keeps, game.close.who_is_about([game.person]))


# --- Touches ----------------------------------------------------------------------------------------------------------


func takes(event: InputEvent) -> bool:
	if now == null or _is_covered():
		return false
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return false
	var ends: bool = event is InputEventScreenTouch and not event.pressed
	if _finger == NONE and event is InputEventScreenTouch and event.pressed:
		_finger = event.index
		_on_button = _has_button(event.position)
		_on_next = not _on_button and _has_next(event.position)
		_on_also = not _on_button and not _on_next and _has_also(event.position)
		_on_camera = not _on_button and not _on_next and not _on_also and _has_camera(event.position)
		_on_cog = game.hud.cog_has(event.position)
		_on_speech = now.talks and not _on_button and not _on_next and not _on_also and not _on_camera and game.together.button_has(event.position)
	elif event.index != _finger:  # One thumb is all it takes, and all it listens to.
		return true
	_last = event.position
	if ends:
		_finger = NONE
	if _on_cog:  # Settings can always be reached.
		_on_cog = not ends
		return false
	if _on_button:
		_on_button = not ends
		if ends and _has_button(event.position):
			_press = 1.0
			game.sound.play("tap")
			now.back()
		return true
	if _on_next:
		_on_next = not ends
		if ends and not event.canceled and _has_next(event.position):
			_press_next = 1.0
			_still_for = 0.0
			_step.do.call()
		return true
	if _on_also:
		_on_also = not ends
		if ends and not event.canceled and _has_also(event.position):
			_press_also = 1.0
			game.sound.play("tap")
			_other.do.call()
		return true
	if _on_speech:
		_on_speech = not ends
		if ends and not event.canceled and game.together.button_has(event.position):
			game.together.tap(event.position)
		return true
	if _on_camera:
		_on_camera = not ends
		if ends and not event.canceled and _has_camera(event.position):
			_snap()
		return true
	now.touched(event)
	return true


## The phone has taken the finger away. Whatever it held is put down where it was, and a button is not pressed.
func lose_finger() -> void:
	var held := _finger != NONE and now != null and not _on_button and not _on_cog and not _on_next and not _on_also and not _on_camera and not _on_speech
	_finger = NONE
	_on_button = false
	_on_next = false
	_on_also = false
	_on_camera = false
	_on_speech = false
	_on_cog = false
	if held:
		var up := InputEventScreenTouch.new()
		up.position = _last
		up.canceled = true
		now.touched(up)


func _has_button(at: Vector2) -> bool:
	return _button.visible and Rect2(_button.position, _button.size).grow(12).has_point(at)


func _has_camera(at: Vector2) -> bool:
	return _camera.modulate.a > 0.3 and Rect2(_camera.position, _camera.size).grow(6).has_point(at)


## Only while it is a button, and is there to be seen.
func _has_next(at: Vector2) -> bool:
	return _next.modulate.a > 0.5 and _step.has("do") and _step.get("say", "") == _wanted and Rect2(_next.position, _next.size).grow(6).has_point(at)


func _has_also(at: Vector2) -> bool:
	return _also.modulate.a > 0.5 and now != null and now.also().get("say", "") == _other.get("say", "-") and Rect2(_also.position, _also.size).grow(4).has_point(at)


func use(thing: Dictionary) -> bool:
	if game.rooms.on():  # The basket and the bucket want the garden round them.
		if thing.get("id") == Fleece.BASKET:  # Sewing can be done anywhere, and says that knitting can't.
			game.dressing.touch_basket(thing)
			return true
		if thing.get("id") == "ferry_bucket":
			game.hud.say(game.words.quiet.bucket_indoors % game.crab_name())
			return true
		return thing.get("id") == "mending_tray" and named("mending").use(thing)  # It leads to a workbench, wherever that is.
	return all.any(func(p: Pastime) -> bool: return p.use(thing))


func tap_home(at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	return _begun(all.any(func(p: Pastime) -> bool: return p.tap_home(at, origin, ray)))


## A guest's touch on somebody else's beach.
func tap_away(at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	var near := AT_A_FRIENDS.map(named)
	near.sort_custom(func(a: Pastime, b: Pastime) -> bool: return a.gap_ashore(at) < b.gap_ashore(at))
	return near.any(func(p: Pastime) -> bool: return p.tap_ashore(at, origin, ray))


## And in their garden.
func tap_there(at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	return AT_A_FRIENDS.any(func(id: String) -> bool: return named(id).tap_home(at, origin, ray))


func gap_ashore(at: Vector2) -> float:
	return all.reduce(func(least: float, p: Pastime) -> float: return minf(least, p.gap_ashore(at)), INF)


## The nearest to the finger goes first. Two of them can stand close together.
func tap_ashore(at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	var order := range(all.size()).map(func(i: int) -> Array: return [all[i].gap_ashore(at), i])
	order.sort()
	if not game.is_sure() and order[0][0] <= game.REACH:
		return true
	return _begun(order.any(func(o: Array) -> bool: return all[o[1]].tap_ashore(at, origin, ray)))


## Nobody waits in the garden for somebody who is busy with one of these.
func _begun(did: bool) -> bool:
	if did:
		game.together.alone_again()
	return did


func tap_resting(at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	return all.any(func(p: Pastime) -> bool: return p.tap_resting(at, origin, ray))


# --- Nipper -----------------------------------------------------------------------------------------------------------


## What he says when nothing needs doing and he is asked: another quiet thing each time, or the line he always had.
func suggest(usual: String) -> String:
	var ideas := all.map(func(p: Pastime) -> Dictionary: return p.idea()).filter(func(i: Dictionary) -> bool: return not i.is_empty())
	_asked += 1
	if ideas.is_empty() or _asked % (ideas.size() + 1) == 0:
		return usual
	var one: Dictionary = ideas[_asked % (ideas.size() + 1) - 1]
	if one.has("at"):
		game.turn_towards(one.at)
	return one.say


## Sets one new thing down beside someone who has been sitting a while. Returns what he says about it once they are back.
func bring() -> String:
	var sim: Sim = game.sim
	var given: Array = Calm.of(sim).brought
	for each in all:
		var what := each.brings()
		if what == "" or what in given or not sim.content.objects.has(what):
			continue
		var tile: Vector2i = game.quiet.beside_player(what)
		return "" if tile.x < -90 else _set_down(each, what, tile)
	return ""


## The same for somebody who is up and about, once its turn has come. Without a free place beside them it goes into the
## satchel, so that a full garden never keeps it from anybody.
func bring_now(each: Pastime) -> void:
	var what := each.brings()
	if what == "" or what in Calm.of(game.sim).brought:
		return
	var tile: Vector2i = game.quiet.beside_player(what)
	if tile.x > -90:
		game.nipper.later(_set_down(each, what, tile))
		return
	Calm.of(game.sim).brought.append(what)
	_put_in_satchel(what)
	game.sim.dirty = true


func _set_down(each: Pastime, what: String, tile: Vector2i) -> String:
	var sim: Sim = game.sim
	Calm.of(sim).brought.append(what)
	_put_in_satchel(what)
	var item := sim.place_stored(what, tile, 0, game.clock.now())
	item.memory = "brought"
	game.home.refresh()
	game.home.pop(int(item.uid), 0.12)
	return each.idea().get("say", "")


func _put_in_satchel(what: String) -> void:
	game.sim.state.bag.stored_items.append({"id": what, "from_place": game.sim.state.crab.place, "skin": null, "memory": "brought"})


# --- The button -------------------------------------------------------------------------------------------------------


## A bar of glazed clay with what it does on it, or only the words.
func _draw_next() -> void:
	var box := Rect2(Vector2.ZERO, _next.size)
	var points := _points()
	var wide := _bold.get_string_size(_step.say, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var at := Vector2((box.size.x - wide) * 0.5, box.size.y * 0.5 + points * 0.31)
	if _step.has("do"):
		_glaze(_next, 0.16)
	else:
		_next.draw_string_outline(_bold, at, _step.say, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 8, Color(Hud.NIGHT, 0.75))
	_next.draw_string(_bold, at, _step.say, HORIZONTAL_ALIGNMENT_LEFT, -1, points, CREAM)


## Smaller and darker, so that the other is the one to press.
func _draw_also() -> void:
	_glaze(_also, 0.42)
	var points := Paper.pt(17)
	var wide := _bold.get_string_size(_other.say, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	_also.draw_string(_bold, Vector2((_also.size.x - wide) * 0.5, _also.size.y * 0.5 + points * 0.31), _other.say, HORIZONTAL_ALIGNMENT_LEFT, -1, points, CREAM)


## The bar itself.
func _glaze(on: Control, dark: float) -> void:
	var box := Rect2(Vector2.ZERO, on.size)
	var round_ := int(on.size.y * 0.5)
	on.draw_style_box(Tray._plain(Color(0.02, 0.06, 0.10, 0.28), round_ + 1), box.grow_individual(1, -1, 1, 4))
	on.draw_style_box(Tray._plain(Tray.CLAY, round_), box.grow_individual(0, 0, 0, 1.5))
	on.draw_style_box(Tray._plain(Tray.RIM, round_), box)
	on.draw_style_box(Tray._plain(Glyphs.GLAZE.darkened(dark + 0.14), round_ - 2), box.grow(-2.5))
	on.draw_style_box(Tray._plain(Glyphs.GLAZE.darkened(dark), round_ - 3), box.grow_individual(-3.5, -3.0, -3.5, -5.5))
	on.draw_arc(Vector2(round_, round_), round_ - 8.0, PI * 1.08, PI * 1.42, 10, Color(1, 1, 1, 0.45), 2.0, true)


## The small camera in the corner across from the way out.
func _draw_camera() -> void:
	var c := Vector2.ONE * CAMERA * 0.5
	Glyphs.disc(_camera, c, CAMERA * 0.5)
	var thumb: Texture2D = game.hud.thumbs.get("postcard")
	if thumb:
		_camera.draw_texture_rect(thumb, Rect2(c - Vector2.ONE * CAMERA * 0.36, Vector2.ONE * CAMERA * 0.72), false)
	var points := Paper.pt(15)
	var says: String = game.words.pictures.camera
	var at := Vector2(c.x - _bold.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x * 0.5, CAMERA + 2.0 + points * 1.05)
	_camera.draw_string_outline(_bold, at, says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 6, Color(Hud.NIGHT, 0.75))
	_camera.draw_string(_bold, at, says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, CREAM)
	if _new:
		var k := 1.0 if game.view.still else smoothstep(0.0, 0.3, _new_for)
		var shown := Vector2(72.0, 72.0 * _new.get_height() / _new.get_width()) * lerpf(0.4, 1.0, k)
		var on := Rect2(Vector2(c.x - shown.x * 0.5, lerpf(c.y, -74.0, k) - shown.y), shown)
		_camera.draw_rect(on.grow(2.5), Color(CREAM, k))
		_camera.draw_texture_rect(_new, on, false, Color(1, 1, 1, k))


## A small footprint path home: a disc like the one for settings, with an arrow that turns back.
func _draw_button() -> void:
	var c := Vector2.ONE * LEAVE * 0.5
	var r := LEAVE * 0.5
	_button.draw_circle(c + Vector2(0, 2), r + 1.0, Color(0.02, 0.06, 0.10, 0.28), true, -1.0, true)
	_button.draw_circle(c, r, CREAM, true, -1.0, true)
	_button.draw_circle(c, r - 2.5, Cloth.DYE, true, -1.0, true)
	var line := PackedVector2Array()
	for i in 17:
		var a := lerpf(-PI * 0.5, PI * 0.5, i / 16.0)
		line.append(c + Vector2(3.0 + cos(a) * 9.0, -1.0 + sin(a) * 7.5))
	line.insert(0, c + Vector2(-8.0, -8.5))
	line.append(c + Vector2(-6.0, 6.5))
	_button.draw_polyline(line, CREAM, 3.4, true)
	_button.draw_colored_polygon(PackedVector2Array([c + Vector2(-15.0, -8.5), c + Vector2(-6.5, -15.0), c + Vector2(-6.5, -2.0)]), CREAM)
	var says := now.way_out() if now else _said_out
	_said_out = says
	var points := Paper.pt(15)
	var at := Vector2(c.x - _bold.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x * 0.5, LEAVE + points * 1.05)
	_button.draw_string_outline(_bold, at, says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 6, Color(Hud.NIGHT, 0.75))
	_button.draw_string(_bold, at, says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, CREAM)
