class_name Postcards
extends Node
## The camera, and cards made from its pictures. The camera (ui/camera_page.gd) shows the garden, a beach or the whole crab
## through a plain frame, and every picture is kept on the phone (play/pictures.gd). A card (ui/postcard.gd, on the screen of
## ui/postcard_page.gd) is made from one of those, or shows one small crab. Both go through the phone's own share sheet, and
## nothing leaves the phone unless the player picks where to send it. Friends in the picture: friends/portrait.gd.

const SHARP := 3.5  ## Pixels for each unit of the card, so a card is 1260 by 1680.
const CLOSER := 20  ## So many moments in the album for a closer look.
const NEAR := 0.5  ## How much nearer that is.
const FAR := 1.25  ## How much further back than usual the camera can go, out of doors,
const FARTHEST := 2.3  ## or as far as it takes for the tallest thing at home to fit, up to this.
const LOW := 0.04  ## The lowest it can look from there, nearly level.
static var FILE := "user://%s postcard.jpg" % GameName.text()

var game: Node
var page: PostcardPage
var camera: CameraPage
var framing := false  ## The world is being looked at through the camera.
var sent := ""  ## Where the last one was written.
var kept := {}  ## The picture taken last (play/pictures.gd).
var stays := false  ## The card in hand is kept while the page turns from a friend's home to the player's own.
var _lines := []
var _line := 0
var _wave := 0.0
var _greeting := 0.0
var _busy := false
var _held_up := false  ## Whether the view has been told that the camera is up.
var _before: Texture2D  ## The place in this picture as it was before anything grew there.
var _back := Callable()
var _say := Callable()  ## Who is told how sending a plain picture went.
var _crab_view: SubViewport


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	if game.backup.apple:
		game.backup.apple.happened.connect(_on_apple)


func is_open() -> bool:
	return page != null or camera != null


# --- Opening and closing ----------------------------------------------------------------------------------------------


## The world through the camera, from wherever the player is.
func open() -> void:
	if is_open() or game.mode not in [game.Mode.HOME, game.Mode.LOOKING, game.Mode.PROW, game.Mode.SHORE, game.Mode.VISITING]:
		return
	game.hud.close()
	game.hud.hush()
	game.hands.cancel()
	if game.walker.is_walking():  # Or they would get to wherever they were going and begin something in the picture.
		game.walker.stop()
	camera = CameraPage.new(game.hud, game.words.pictures)
	camera.still = game.view.still
	var there: Array = game.pictures.all()
	camera.last = game.pictures.small(there[0]) if not there.is_empty() else null
	camera.wants.connect(_do)
	framing = true
	game.hud.framing = true
	_show_dial()
	game.hud.show_page(camera)
	camera.tell(_how_to_frame())
	game.sim.mark_seen("postcard")
	_greeting = 0.7
	game.sound.effect("page", 1.0, 0.8)


## A picture from this phone on a card, with an edge and words. The page it was opened from waits underneath, and `back` shows
## it again.
func show_card(p: Dictionary, back: Callable) -> void:
	if is_open():
		return
	_lines = (p.lines if not p.lines.is_empty() else _filled(game.words.postcards.world, {"crab": game.crab_name()})).duplicate()
	page = _make(false)
	_back = back
	page.card.picture = game.pictures.large(p)
	page.card.under = p.under
	_before = game.pictures.before(p)
	page.card.before = _before
	page.answers_touch(_before != null)
	var fresh := _fresh_border()
	page.tell(game.words.postcards.fresh[fresh] if fresh != "" else game.words.postcards.then_now if _before else game.words.postcards.taken)
	game.hud.add_over(page)
	game.sound.effect("page", 1.0, 0.8)


## A picture out of the album, to send. The book it was opened from waits underneath, and `back` shows it again.
func show_caught(card: Dictionary, picture: Texture2D, below: String, back: Callable) -> void:
	if is_open():
		return
	_lines = [card.words] + _filled(game.words.postcards.world, {"crab": game.crab_name()})
	page = _make(false)
	_back = back
	page.card.picture = picture
	page.card.under = below
	page.tell(game.words.postcards.taken)
	game.hud.add_over(page)
	game.sound.effect("page", 1.0, 0.8)


## One small crab. `view` is a see-through picture of it that is always being drawn, and `turn` spins it.
func open_crab(view: SubViewport, turn: Callable, called: String, about: String, back: Callable, lines := []) -> void:
	if is_open():
		return
	var words: Dictionary = game.words.postcards
	_lines = _filled(lines if not lines.is_empty() else (words.crab_named if called != "" else words.crab), {"name": called})
	page = _make(true)
	_crab_view = view
	_back = back
	page.card.backdrop = true
	page.card.picture = view.get_texture()
	page.card.under = about
	page.turned.connect(turn)
	page.tell(words.turn)
	game.hud.add_over(page)
	game.sim.mark_seen("postcard")
	game.sound.effect("page", 1.0, 0.8)


func _make(turns: bool) -> PostcardPage:
	var last: Dictionary = game.sim.state.get("postcards", {})
	var ids := borders(game.sim)
	var made := PostcardPage.new(game.hud, ids, turns)
	made.card.border = last.get("border", "plain") if last.get("border", "") in ids else ids[0]
	_line = 0
	made.card.words = _lines[0]
	made.card.friend_code = game.together.neighbours.code_text()
	made.words_touched.connect(_next_words)
	made.picture_touched.connect(_turn_back)
	made.border_chosen.connect(_choose_border)
	made.wants.connect(_do)
	return made


func close() -> void:
	if stays:
		return
	if camera:
		camera.queue_free()
		camera = null
		framing = false
		_busy = false
		game.hud.framing = false
		_show_dial()
		game.hud.show_page(null)
		if game.person.action == "wave":
			game.person.action = ""
	if page == null:
		return
	page.queue_free()
	page = null
	_before = null
	_busy = false
	_crab_view = null
	var back := _back
	_back = Callable()
	if back.is_valid():
		back.call()


## The borders this player has. Two come from places they have been.
static func borders(sim: Sim) -> Array:
	var out := ["plain", "waves", "rope", "shells", "stars"]
	if sim.been_to("green_pool"):
		out.append("ferns")
	if sim.state.get("berg", {}).get("since_utc") != null or sim.state.events.any(func(e: Dictionary) -> bool: return e.type == "berg"):
		out.append("ice")
	return out


## One of the found borders, the first time it is there to use.
func _fresh_border() -> String:
	var kept := _kept()
	for id: String in borders(game.sim).slice(5):
		if id not in kept.told:
			kept.told.append(id)
			game.sim.dirty = true
			return id
	return ""


func _kept() -> Dictionary:
	var state: Dictionary = game.sim.state
	if not state.has("postcards"):
		state.postcards = {"border": "plain", "told": []}
	return state.postcards


func _choose_border(id: String) -> void:
	page.card.border = id
	_kept().border = id
	game.sim.dirty = true
	game.sound.effect("tap", 1.0, 0.5)


func _next_words() -> void:
	_line = (_line + 1) % _lines.size()
	page.card.words = _lines[_line]
	game.sound.effect("tap", 1.1, 0.5)


static func _filled(lines: Array, words: Dictionary) -> Array:
	return lines.map(func(l: String) -> String:
		var line := l.format(words)
		return Sayings.capital(line))


## Where and when, or who and when, for a picture taken like this.
func under(lens: Dictionary) -> String:
	var here: String = game.together.portrait.under(_date(game.clock.now()), lens)
	return here if here != "" else "%s, %s" % [_where(), _date(game.clock.now())]


## Step 3 of the album: with enough moments in it a card can be held closer, for very small animals. It is said once.
func _look_closer() -> bool:
	return framing and game.mode != game.Mode.VISITING and Album.count(game.sim) >= CLOSER


func _how_to_frame() -> String:
	if _look_closer() and "closer" not in _kept().told:
		_kept().told.append("closer")
		game.sim.dirty = true
		return game.words.postcards.fresh.closer
	return Friends.say_in("portrait", "frame") if game.together.portrait.in_company() else game.words.pictures.frame


## A friend's home has the friend's light, so there is no dial there.
func _show_dial() -> void:
	game.hud.show_dial(game.mode != game.Mode.VISITING)


func _where() -> String:
	if game.sim.is_walking() and game.shore == null:
		return "Out along the coast"
	var place: String = game.ashore.part().place if game.shore else game.sim.state.crab.place
	return game.content.name_of(place)


static func _date(at: float) -> String:
	var d := Time.get_date_dict_from_unix_time(int(at + GameClock.zone()))
	return "%d %s %d" % [d.day, CrabBook.MONTHS[d.month], d.year]


# --- While framing ----------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	game.album.step(dt)
	if framing != _held_up:  # It goes back to as near, as far and as high as usual when the camera is put away.
		_held_up = framing
		game.view.let_go_further(NEAR if framing and _look_closer() else 1.0, _how_far() if framing else 1.0, LOW if framing and not game.rooms.on() else 1.0)
	if game.mode == game.Mode.HOME:
		stays = false
	if not framing:
		return
	game.travel.touched()  # Nobody nods off while their picture is being taken.
	if game.mode in [game.Mode.HOME, game.Mode.LOOKING, game.Mode.SHORE] and not game.crab_is_moving():
		game.crab.look_at_point(game.view.global_position, 0.3)
	var person: PersonModel = game.person
	if _greeting > 0.0 and not game.walker.is_walking():
		_greeting -= dt
		if _greeting <= 0.0:
			wave()
	if _wave > 0.0:
		_wave -= dt
		if person.action == "wave":
			var away: Vector3 = game.view.global_position - person.global_position
			var face: float = atan2(away.x, away.z) - (person.get_parent() as Node3D).global_rotation.y
			person.rotation.y = lerp_angle(person.rotation.y, face, 1.0 - exp(-dt * 7.0))
			if _wave <= 0.0:
				person.action = ""


## How much further back it can go than two fingers usually bring it: a little, or as far as the tallest thing at home needs.
func _how_far() -> float:
	if game.rooms.on() or game.close.has_view():
		return 1.0
	if game.shore or game.mode not in [game.Mode.HOME, game.Mode.VISITING] or not game.view.can_move():
		return FAR
	var top := -INF
	for uid: int in game.here_home().things:
		var thing: Node3D = game.here_home().things[uid]
		for part: Node in thing.find_children("*", "VisualInstance3D", true, false) + [thing]:
			if part is VisualInstance3D and not part is Light3D:
				top = maxf(top, ((part as VisualInstance3D).global_transform * (part as VisualInstance3D).get_aabb()).end.y)
	var tall: float = (top - game.person.global_position.y) * 2.0 + 2.0  # The view is on the player, so as much lies below them as above.
	var high: float = lens_of(camera.window()).high
	return clampf(tall / high / (float(game.view.want().distance) * float(game.view.limits()[1])), FAR, FARTHEST)


## Turns to whoever is holding the camera and waves. Somebody sitting or lying down stays comfortable.
func wave() -> void:
	if game.person.action in ["", "wave"] and not game.walker.is_walking() and game.mode != game.Mode.PROW:
		game.person.action = "wave"
		_wave = 3.2


## A touch while framing: on yourself to wave, or on the ground to stand somewhere else. Nothing is picked up or used.
func tap(at: Vector2) -> void:
	if camera == null or not camera.window().has_point(at):
		return
	if game.mode == game.Mode.PROW or game.mode == game.Mode.LOOKING:
		return
	if game.screen_gap(game.person.global_position + Vector3(0, 0.9, 0), at) < 34.0:
		wave()
		return
	var origin: Vector3 = game.view.project_ray_origin(at)
	var ray: Vector3 = game.view.project_ray_normal(at)
	var tile: Variant = game.ashore._tile_under(origin, ray)[0] if game.shore else game.here_home().tile_under(origin, ray)
	if tile == null:
		return
	if game.shore == null and not game.open_at_home(tile) or game.shore and not game.shore.can_walk(tile):
		return
	game.sound.play("step")
	game.walker.go([tile] as Array[Vector2i], false)
	_greeting = 0.25


# --- Taking and sending -----------------------------------------------------------------------------------------------


func _do(what: String) -> void:
	if not is_open():  # Put away, though its buttons are there until the end of the frame.
		return
	match what:
		"back":
			game.sound.effect("tap", 1.0, 0.5)
			stays = false
			close()
		"take":
			if not _busy and game.mode != game.Mode.MOVING:
				await _take()
		"all":
			if not _busy and game.mode != game.Mode.MOVING:
				close()
				game.pictures.open_page(func() -> void:
					game.crabs.close_book()
					open())
		"send":
			if not _busy:
				await _send()


## Takes it and keeps it. The camera stays up for another.
func _take() -> void:
	_busy = true
	var here := camera
	var lens := lens_of(camera.window())
	game.together.portrait.taken(lens)
	var moment: Dictionary = game.album.seen(lens)
	var about := _about(lens)
	about.again = DrawnAgain.line(game, lens)
	var picture: Image = await photograph(lens)
	var card := {}
	if not moment.is_empty() and picture:
		card = game.album.keep(moment, picture)
		about.lines.push_front(card.words)
		about.moment = Pictures.key_of(game.sim, card)
		game.pictures.has_moment(card)
	kept = game.pictures.keep(picture, about)
	if camera != here:  # Put away while the picture was being drawn. It is kept all the same.
		return
	_busy = false
	if kept.is_empty():
		camera.tell(game.words.pictures.no_room)
		return
	camera.took(ImageTexture.create_from_image(picture))
	if not card.is_empty():
		camera.tell(game.album.kept_line(moment))
	elif "kept" not in _kept().told:
		_kept().told.append("kept")
		game.sim.dirty = true
		camera.tell(game.words.pictures.kept)
	game.sound.effect("photo", 1.0, 0.8)
	game.buzz(0.3)
	await _then(lens, kept)


func _about(lens: Dictionary) -> Dictionary:
	var portrait: Portrait = game.together.portrait
	return {"t": game.clock.now(), "place": game.ashore.part().place if game.shore else "home", "under": under(lens), "lines": lines(), "with": portrait.friends_in(lens), "home": portrait.whose_home()}


## One of what is on the screen while something is being done (play/pastimes.gd), without stopping it. It has no line to be
## drawn again from: that knows places and who is there, and not what is in their hands.
func snap() -> Texture2D:
	if _busy or is_open():
		return null
	_busy = true
	var screen: Vector2 = game.get_viewport().get_visible_rect().size
	var shape := Postcard.WINDOW.size
	var seen := shape * minf(screen.x / shape.x, screen.y / shape.y)
	var at := (screen - seen) * 0.5
	if not game.view.is_position_behind(game.person.global_position):  # The player too, if they are on the screen at all.
		var foot: Vector2 = game.view.unproject_position(game.person.global_position)
		var head: Vector2 = game.view.unproject_position(game.person.global_transform * Vector3(0, 1.6, 0))
		if head.y > 0.0 and head.y < screen.y and head.x > 0.0 and head.x < screen.x:
			at.y = minf(maxf(at.y, minf(foot.y + 12.0, screen.y) - seen.y), head.y - 12.0)
			at = at.clamp(Vector2.ZERO, screen - seen)
	var lens := lens_of(Rect2(at, seen))
	game.together.portrait.taken(lens)
	var about := _about(lens)
	var picture: Image = await photograph(lens)
	_busy = false
	kept = game.pictures.keep(picture, about)
	if kept.is_empty():
		game.hud.say(game.words.pictures.no_room, 4.0, "", true)
		return null
	game.sound.effect("photo", 1.0, 0.8)
	game.buzz(0.3)
	if "kept" not in _kept().told:
		_kept().told.append("kept")
		game.sim.dirty = true
		game.hud.say(game.words.pictures.kept, 4.0, "", true)
	return ImageTexture.create_from_image(picture)


## A place that has come back is drawn once more as it was found, for a card with then and now on it. The old view is held
## on the screen meanwhile, so nobody sees the world change.
func _then(lens: Dictionary, of: Dictionary) -> void:
	if game.shore == null or Revive.step(game.sim, game.ashore.part().place) == 0:
		return
	_busy = true
	var place: Shore = game.ashore.part()
	game.view.blink(0.5, 0.2)
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(place) or game.ashore.part() != place:
		_busy = false
		return
	var gone: Array[Node3D] = []
	for who: Node3D in [game.person, game.nipper.body]:
		if who and who.visible:
			gone.append(who)
			who.hide()
	Dunes.as_found(place, true)
	var picture: Image = await photograph(lens)
	for who in gone:
		if is_instance_valid(who):
			who.show()
	if is_instance_valid(place):
		Dunes.as_found(place, false)
	_busy = false
	game.pictures.keep_before(of, picture)


## What a card made from a picture taken here can say.
func lines() -> Array:
	var out: Array = game.together.portrait.lines()
	var words: Dictionary = game.words.postcards
	return out if not out.is_empty() else _filled(words.world if game.shore == null else words.shore, {"crab": game.crab_name()})


## A touch on the picture: with how it was, or only as it is.
func _turn_back() -> void:
	if _before == null or _busy:
		return
	page.card.before = null if page.card.before else _before
	game.sound.effect("page", 1.1, 0.6)


## What is seen through the frame of the camera: where from, how high the view is a metre away, and how far its middle
## is from straight ahead. The same on a screen of any shape.
func lens_of(window: Rect2) -> Dictionary:
	var shown: Vector2 = game.get_viewport().get_visible_rect().size
	var half := tan(deg_to_rad(game.view.fov) * 0.5)
	var middle := window.get_center() / shown * 2.0 - Vector2.ONE
	return {"from": game.view.get_camera_transform(), "high": 2.0 * half * window.size.y / shown.y, "off": Vector2(middle.x * half * shown.x / shown.y, -middle.y * half)}


## Draws what the lens sees again, as sharp as the card that is sent. The screen's own picture is not sharp enough to
## enlarge.
func photograph(lens: Dictionary) -> Image:
	if DisplayServer.get_name() == "headless":  # A blank one, so that all that follows can be tried.
		return Image.create_empty(int(Postcard.WINDOW.size.x), int(Postcard.WINDOW.size.y), false, Image.FORMAT_RGB8)
	var view: Camera3D = game.view
	var shot := SubViewport.new()
	shot.size = Vector2i((Postcard.WINDOW.size * SHARP).round())
	shot.msaa_3d = game.look.stage.msaa_3d  # The same as the screen, so that the phone has nothing new to prepare.
	shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(shot)
	var camera := Camera3D.new()
	shot.add_child(camera)
	camera.environment = view.environment
	camera.global_transform = lens.from
	camera.set_frustum(lens.high * view.near, lens.off * view.near, view.near, view.far)
	camera.make_current()
	game.look.leave_nothing_out(true)
	get_tree().call_group("crowd", "look_from", camera, float(shot.size.x))
	get_tree().call_group("batches", "suit", lens.high / shot.size.y)
	await RenderingServer.frame_post_draw
	get_tree().call_group("crowd", "look_from", null)
	game.look.leave_nothing_out(false)
	var picture := shot.get_texture().get_image()
	shot.queue_free()
	get_tree().call_group("batches", "suit", 0.0)
	return picture


## The whole card as a picture.
func compose() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var stand := SubViewport.new()
	stand.size = Vector2i(Postcard.CARD * SHARP)
	stand.size_2d_override = Vector2i(Postcard.CARD)
	stand.size_2d_override_stretch = true
	stand.disable_3d = true
	stand.msaa_2d = Viewport.MSAA_4X
	stand.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(stand)
	var copy := Postcard.new()
	for what: String in ["border", "words", "under", "friend_code", "picture", "before", "backdrop"]:
		copy.set(what, page.card.get(what))
	stand.add_child(copy)
	await RenderingServer.frame_post_draw
	var out := stand.get_texture().get_image()
	stand.queue_free()
	if out:
		out.convert(Image.FORMAT_RGB8)
	return out


func _send() -> void:
	_busy = true
	var here := page
	var card: Image = await compose()
	if page != here:
		return
	_busy = false
	game.sound.effect("page", 1.1, 0.8)
	if card and card.save_jpg(FILE, 0.92) != OK:
		page.tell(game.words.postcards.trouble)
		return
	_say = page.tell
	_hand_over(ProjectSettings.globalize_path(FILE))


## A picture as it was taken, with nothing round it. `say` is told how it went.
func send_plain(p: Dictionary, say: Callable) -> void:
	game.sound.effect("page", 1.1, 0.8)
	_say = say
	_hand_over(game.pictures.path_of(p))


func _hand_over(file: String) -> void:
	sent = file
	if game.backup.apple and game.backup.apple.ask("share", {"image": sent}):
		return
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(FileAccess.get_file_as_bytes(sent), sent.get_file(), "image/jpeg")
		_tell(game.words.postcards.saved)


func _tell(text: String) -> void:
	if _say.is_valid():
		_say.call(text)


func _on_apple(event: Dictionary) -> void:
	if event.e == "shared" and event.get("done", false):
		_tell(game.words.postcards.in_photos if "SaveToCameraRoll" in str(event.get("to", "")) else game.words.postcards.sent)
	elif event.e == "share_failed":
		_tell(game.words.postcards.trouble)
