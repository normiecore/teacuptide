class_name Postcards
extends Node
## The camera, and cards made from its pictures. The camera (ui/camera_page.gd) shows the garden, a beach or the whole crab
## through a plain frame, from the player's own eyes (play/own_eyes.gd), and every picture is kept on the phone (play/pictures.gd). A card (ui/postcard.gd, on the screen of
## ui/card_page.gd) is made from one of those, or of one small crab, and is kept among the pictures too. Both go through the
## phone's own share sheet, and nothing leaves the phone unless the player picks where to send it. A card that was begun and
## not kept is there again the next time. Friends in the picture: friends/portrait.gd.

const SLOW := 1.5  ## Seconds of less than a smooth rate that blur on the screen may cost.
const SHARP := 3.5  ## Pixels for each unit of the card, so a card is 1260 by 1680.

var game: Node
var page: CardPage
var stickers: Stickers
var camera: CameraPage
var glass := Glass.new()  ## Its lens, and what that is focused on.
var spotting: Spotting
var lapse: Lapse
var eyes: OwnEyes
var subject := {}  ## Whoever it is focused on, as Spotting.everybody() gives them, {at} for a place on the ground, or {} for whatever is ahead.
var framing := false  ## The world is being looked at through the camera.
var sent := ""  ## Where the last one was written.
var kept := {}  ## The picture taken last (play/pictures.gd).
var stays := false  ## The card in hand is kept while the page turns from a friend's home to the player's own.
var _sharp := Vector3.ZERO
var _slow := 0.0  ## Seconds that the screen has been slow with blur on it.
static var _spared := false  ## It was too slow, so until the game is closed blur is only in the pictures.
var _wave := 0.0
var _greeting := 0.0
var _busy := false
const FAR_OFF := 40.0  ## Metres. Nothing further needs the lens turned any more.
var _far := FAR_OFF  ## How far off what lies in the middle of the picture is,
var _looks := 0  ## and in how many frames that is looked at again.
var _fits := false  ## The lens is to be as long as somebody needs, once the player has got to them.
var _back := Callable()
var _say := Callable()  ## Who is told how sending a picture went.
var _of := {}  ## What the card in hand is made of: {from, picture, before, about, blank, key, crab, view}. `from` is a kept
## picture, `picture` what is on the card, and `key` what an unfinished one of a crab is remembered by.
var _card := {}  ## The card in hand as it is kept in Pictures, once it is.
static var _begun := {}  ## Unfinished cards of crabs, which have no picture on this phone, until the game is closed.

func _init(main: Node) -> void:
	game = main
	stickers = Stickers.new(main)
	spotting = Spotting.new(main)
	lapse = Lapse.new(main)
	eyes = OwnEyes.new(main)
	add_child(lapse)
	add_child(stickers)


func _ready() -> void:
	if game.backup.apple:
		game.backup.apple.happened.connect(_on_apple)


func is_open() -> bool:
	return page != null or camera != null


# --- Opening and closing ----------------------------------------------------------------------------------------------


## The world through the camera, from the player's own eyes. With `before` it stands in front of them, for a picture with them in it.
func open(before := false) -> void:
	if is_open() or game.mode not in [game.Mode.HOME, game.Mode.LOOKING, game.Mode.PROW, game.Mode.SHORE, game.Mode.VISITING]:
		return
	game.hud.close()
	game.hud.hush()
	game.hands.cancel()
	if game.walker.is_walking():  # Or they would get to wherever they were going and begin something in the picture.
		game.walker.stop()
	if game.mode == game.Mode.LOOKING:  # Nobody holds a camera out there.
		game.set_mode(game.Mode.HOME)
	camera = CameraPage.new(game.hud, game.words.pictures, Lenses.owned(game.sim), game.words.journal.none_yet)
	camera.still = game.view.still
	var there: Array = game.pictures.all()
	camera.last = game.pictures.small(there[0]) if not there.is_empty() else null
	camera.wants.connect(_do)
	camera.picks.connect(put_lens)
	camera.slid.connect(slide_to)
	camera.auto.connect(set_auto)
	camera.turns.connect(func() -> void: stand_before(not eyes.before))
	camera.can_turn = game.mode != game.Mode.PROW
	glass = Glass.new()
	_put_as_left(Lenses.last_on(game.sim))
	subject = {}
	_fits = false
	framing = true
	eyes.begin()
	if before:
		eyes.go_before(true)
		_greeting = 0.7
	_suit()
	game.hud.framing = true
	_show_dial()
	game.hud.show_page(camera)
	camera.tell(_how_to_frame())
	game.sim.mark_seen("postcard")
	game.sound.effect("page", 1.0, 0.8)


const THIRD := 3.0  ## How many times as high as somebody the picture is, when the camera is opened on them,
const SMALL := 5.0  ## and how many times at most. To anybody smaller in it the player walks.


## The same, turned to one animal, sharp on it and as long a lens as makes it a third of the picture. Where even the longest leaves it small,
## or something is in the way, the player walks nearer. It goes on with what it does. `node` is its node, as in Critters.One.
## Returns false if the camera can't be opened, or it is nowhere to be seen.
func open_at(node: Node3D) -> bool:
	var who := spotting.of(node)
	if who.is_empty() or is_open():
		return false
	open()
	if camera == null or not framing:
		return false
	_fits = true
	if glass.lens != "long":  # Whatever this shot needs isn't what the player chose, so it isn't remembered either.
		glass.put("kit")
	glass.slid = glass.stops()[-1]
	look_at_them(who)
	camera.hush()  # Its note is open already, and would have the hint lying on it.
	_fit()
	var longest: float = glass.stops()[-1]
	if Glass.high_of(longest) * _gap() > float(who.high) * SMALL or spotting.is_behind(Spotting.middle(who), who, spotting.solid(eyes.eye(), _gap()), eyes.eye()):
		_walk_up(longest * float(who.high) * (SMALL - 1.0) / Glass.FILM)
	return true


## How far whoever it is focused on is from the player's eyes.
func _gap() -> float:
	return maxf(eyes.eye().distance_to(Spotting.middle(subject)), 0.3) if subject.has("node") and Spotting.middle(subject).is_finite() else 10.0


## As long a lens as makes them a third of the picture, or the nearest to it that the player has.
func _fit() -> void:
	var wants := Glass.FILM * _gap() / (float(subject.get("high", 0.3)) * THIRD)
	if wants > glass.stops()[-1] and glass.lens == "kit" and "long" in Lenses.owned(game.sim):
		glass.put("long")
	elif wants < glass.stops()[0] and glass.lens == "long":
		glass.put("kit")
	glass.slid = clampf(wants, glass.stops()[0], glass.stops()[-1])
	_suit()


## On foot to the nearest place that is no further than this from whoever it is focused on, with nothing in between.
func _walk_up(within: float) -> void:
	if game.mode == game.Mode.PROW or not subject.has("node"):
		return
	var at := Spotting.middle(subject)
	var things := spotting.solid(at, maxf(within, _gap()))
	if _gap() <= within and not spotting.is_behind(at, subject, things, eyes.eye()):
		return
	var ends: Array[Vector2i] = []
	var others := []
	var round_ := mini(ceili(within), 6)
	var ground: Node3D = game.shore if game.shore else game.here_home()
	var middle: Vector2i = _tile_at(ground.to_local(at))
	for x in range(-round_ - 1, round_ + 2):
		for y in range(-round_ - 1, round_ + 2):
			var tile := middle + Vector2i(x, y)
			if not (game.shore.can_walk(tile) if game.shore else game.open_at_home(tile)):
				continue
			var there: Vector3 = ground.to_global(game.shore.at(tile) if game.shore else game.here_home().tile_middle(tile)) + Vector3(0, eyes.eye().y - game.person.global_position.y, 0)
			var gap := there.distance_to(at)
			if gap < 0.9 or spotting.is_behind(at, subject, things, there):
				continue
			if gap <= within:
				ends.append(tile)
			elif gap < _gap() - 0.5:
				others.append([gap, tile])
	if ends.is_empty() or not game.walker.has_way(ends):
		others.sort()
		ends.clear()
		for other: Array in others.slice(0, 12):
			if game.walker.has_way([other[1]] as Array[Vector2i]):
				ends.append(other[1])
				break
	if not ends.is_empty():
		game.walker.go(ends, false)


func _tile_at(local: Vector3) -> Vector2i:
	return Vector2i(roundi(local.x + 7.5), roundi(local.z + 7.5)) if game.shore else game.here_home().tile_at(local)


## A picture from this phone, to make a card of. The page it was opened from waits underneath, and `back` shows it again.
func show_card(p: Dictionary, back: Callable) -> void:
	if is_open():
		return
	var lines: Array = p.lines if not p.lines.is_empty() else _filled(game.words.postcards.world, {"crab": game.crab_name()})
	_of = {"from": p, "picture": game.pictures.large(p), "before": game.pictures.before(p), "about": _of_picture(p)}
	var begun := CardDesign.tidy(p.get("draft"))
	_open(CardDesign.fresh(_last_paper(), p.under), begun, lines, back)


## A card that was kept, to change it. It stays one card.
func change_card(p: Dictionary, back: Callable) -> void:
	var was := CardDesign.tidy(p.get("card"))
	if is_open() or was.is_empty():
		return
	var lines: Array = p.lines if not p.lines.is_empty() else _filled(game.words.postcards.world, {"crab": game.crab_name()})
	_of = {"from": p, "picture": game.pictures.from(p), "before": game.pictures.before(p), "about": _of_picture(p), "crab": game.pictures.is_cut_out(p)}
	_open(was, CardDesign.tidy(p.get("draft")), lines, back)
	_card = p


## A picture out of the album. The book it was opened from waits underneath, and `back` shows it again.
func show_caught(card: Dictionary, picture: Texture2D, below: String, back: Callable) -> void:
	if is_open():
		return
	var key := Pictures.key_of(game.sim, card)
	for p: Dictionary in game.pictures.all():
		if p.moment == key and not p.has("card") and game.pictures.is_here(p):
			show_card(p, back)
			return
	_of = {"picture": picture, "key": key, "about": {"place": card.place, "under": below, "lines": [card.words]}}
	_open(CardDesign.fresh(_last_paper(), below), CardDesign.tidy(_begun.get(key)), [card.words] + _filled(game.words.postcards.world, {"crab": game.crab_name()}), back)


## One small crab. `view` is a see-through picture of it that is always being drawn, and `turn` spins it.
func open_crab(view: SubViewport, turn: Callable, called: String, about: String, back: Callable, lines := []) -> void:
	if is_open():
		return
	var words: Dictionary = game.words.postcards
	var said := _filled(lines if not lines.is_empty() else (words.crab_named if called != "" else words.crab), {"name": called})
	var key := "crab:" + called + about
	_of = {"picture": view.get_texture(), "key": key, "crab": true, "view": view, "about": {"place": "home", "under": about, "lines": said}}
	_open(CardDesign.fresh(_last_paper(), about), CardDesign.tidy(_begun.get(key)), said, back)
	page.turned.connect(turn)
	page.tell(game.words.own_cards.hints.turn)
	game.sim.mark_seen("postcard")


func _open(blank: Dictionary, begun: Dictionary, lines: Array, back: Callable) -> void:
	_card = {}
	_back = back
	var about := {"design": begun if not begun.is_empty() else blank, "picture": _of.picture, "before": _of.get("before"), "backdrop": _of.get("crab", false), "turns": _of.has("view"),
		"papers": borders(game.sim), "lines": lines, "stickers": stickers, "sound": game.sound.effect,
		"framed": game.sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id.ends_with("picture_frame"))}
	if not begun.is_empty() and begun != blank:
		about.blank = blank
	page = CardPage.new(game.hud, game.words.own_cards, about)
	page.changed.connect(_remember)
	page.wants.connect(_do)
	var fresh := _fresh_border()
	if fresh != "":
		page.tell(game.words.postcards.fresh[fresh])
	game.hud.add_over(page)
	game.sound.effect("page", 1.0, 0.8)


## What a card says of itself in Pictures, from the picture it is made of.
static func _of_picture(p: Dictionary) -> Dictionary:
	return {"place": p.place, "under": p.under, "lines": p.lines, "with": p.with, "home": p.home, "of_again": GivenCards.line_of(p)}


func _last_paper() -> String:
	var last: Variant = _kept().get("paper")
	return last if last is String and last in borders(game.sim) else "instant"


## Kept at every step, so that a card that was put away half done is as it was. Nothing of it is in Pictures yet.
func _remember() -> void:
	if page == null:
		return
	if _kept().get("paper") != page.design.paper:
		_kept().paper = page.design.paper
		game.sim.dirty = true
	if not _card.is_empty():
		game.pictures.set_draft(_card, page.design)
	elif _of.has("from"):
		game.pictures.set_draft(_of.from, page.design if page.can_undo() else {})
	elif page.can_undo():
		_begun[_of.key] = page.design.duplicate(true)
	else:
		_begun.erase(_of.key)


func close() -> void:
	if stays:
		return
	if camera:
		lapse.stop()
		camera.queue_free()
		camera = null
		framing = false
		subject = {}
		eyes.end()
		Glass.put_on(game.view, {}, 0.0)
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
	_busy = false
	_of = {}
	_card = {}
	stickers.rest()
	var back := _back
	_back = Callable()
	if back.is_valid():
		back.call()


## The papers this player has. Two come from places they have been.
static func borders(sim: Sim) -> Array:
	var out := ["instant", "full", "kraft", "plain", "waves", "rope", "shells", "stars"]
	if sim.been_to("green_pool"):
		out.append("ferns")
	if sim.state.get("berg", {}).get("since_utc") != null or sim.state.events.any(func(e: Dictionary) -> bool: return e.type == "berg"):
		out.append("ice")
	return out


## One of the found papers, the first time it is there to use.
func _fresh_border() -> String:
	var kept := _kept()
	for id: String in borders(game.sim).filter(func(b: String) -> bool: return b in ["ferns", "ice"]):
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


static func _filled(lines: Array, words: Dictionary) -> Array:
	return lines.map(func(l: String) -> String:
		var line := l.format(words)
		return Sayings.capital(line))


## Where and when, or who and when, for a picture taken like this.
func under(lens: Dictionary) -> String:
	var here: String = game.together.portrait.under(_date(game.clock.now()), lens)
	return here if here != "" else "%s, %s" % [_where(), _date(game.clock.now())]


func _how_to_frame() -> String:
	var how: String = Friends.say_in("portrait", "frame") if game.together.portrait.in_company() else game.words.pictures.frame
	return how if game.mode == game.Mode.PROW else how + "\n" + game.words.pictures.walks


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
	if game.mode == game.Mode.HOME:
		stays = false
	if not framing:
		return
	_look_through(dt)
	game.travel.touched()  # Nobody nods off while their picture is being taken.
	if _fits and not game.walker.is_walking():
		_fit()
		_fits = false
	if game.mode in [game.Mode.HOME, game.Mode.SHORE] and not game.crab_is_moving():
		game.crab.look_at_point(game.view.global_position, 0.3)
	var person: PersonModel = game.person
	if eyes.before and _greeting > 0.0 and not game.walker.is_walking():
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


## One finger, or two that slide.
func turned(by: Vector2) -> void:
	if not lapse.is_on():
		_fits = false
		eyes.drag(by)


## The camera stands in front of the player, or is in their hands again.
func stand_before(there: bool) -> void:
	if lapse.is_on() or eyes.before == there:
		return
	game.sound.effect("tap", 1.0, 0.5)
	_look_ahead()
	camera.close_note()
	if there and glass.lens != "kit":  # The others are for somebody else.
		glass.put("kit")
	elif there:
		glass.slid = minf(glass.slid, 50.0)
	else:
		_put_as_left(Lenses.last_on(game.sim))
	_suit()
	eyes.go_before(there)
	_greeting = 0.7 if there else 0.0


## Turns to the camera and waves. Somebody sitting or lying down stays comfortable.
func wave() -> void:
	if game.person.action in ["", "wave"] and not game.walker.is_walking() and game.mode != game.Mode.PROW:
		game.person.action = "wave"
		_wave = 3.2


## A touch while framing: on the ground to stand there, or on yourself, when you are in the picture, to wave. Nothing is picked up or used.
func tap(at: Vector2) -> void:
	if camera == null or lapse.is_on() or not camera.window().has_point(at):
		return
	var who := spotting.at(at, Spotting.REACH, camera.window())
	if not who.is_empty():
		look_at_them(who)
		return
	if game.mode == game.Mode.PROW:
		return
	if eyes.before and game.screen_gap(game.person.global_position + Vector3(0, 0.9, 0), at) < 34.0:
		wave()
		return
	var origin: Vector3 = game.view.project_ray_origin(at)
	var ray: Vector3 = game.view.project_ray_normal(at)
	if glass.goes_to_them() or glass.slid >= Glass.FOLLOWS:  # With a long lens what is touched is far off, and only to be sharp.
		var there: Variant = _ground_under(origin, ray)
		if there != null:
			_focus_on({"at": there})
		return
	var tile: Variant = game.ashore._tile_under(origin, ray)[0] if game.shore else game.here_home().tile_under(origin, ray)
	if tile == null:
		return
	if game.shore == null and not game.open_at_home(tile) or game.shore and not game.shore.can_walk(tile):
		return
	game.sound.play("step")
	_look_ahead()
	game.walker.go([tile] as Array[Vector2i], false)
	_greeting = 0.25


# --- The lens ---------------------------------------------------------------------------------------------------------


func put_lens(which: String) -> void:
	if which == glass.lens or lapse.is_on():
		return
	_put_as_left(which)
	if not eyes.before and not glass.is_on_tripod():
		Lenses.of(game.sim).on = which
		game.sim.dirty = true
	game.sound.effect("tap", 1.0, 0.5)
	if glass.is_on_tripod():
		_look_ahead()
		camera.tell(game.words.pictures.lapse)
	if glass.goes_to_them() and subject.is_empty():  # Somebody is what it is for.
		look_at_them(_somebody())
	_fits = false
	_aim()


## The camera comes up with the lens that was on, as long as it was left. Only what the player slid counts, and only while they
## hold it: not what one shot needed, or a picture with them in it.
func _put_as_left(which: String) -> void:
	glass.put(which, float(Lenses.of(game.sim).at.get(which, 0.0)))


func _somebody() -> Dictionary:
	var all: Array = spotting.everybody() if glass.is_macro() else []
	if all.is_empty() or eyes.before:
		return spotting.at(camera.window().get_center(), INF, camera.window())
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.high < b.high)
	for who: Dictionary in all:
		var there := Spotting.middle(who)
		if there.is_finite() and not game.view.is_position_behind(there) and camera.window().has_point(game.view.unproject_position(there)):
			return who
	return {}


## The slider: how long the lens is, or the aperture or the shutter.
func slide_to(what: String, to: float) -> void:
	if lapse.is_on():
		return
	match what:
		"length":
			var went := glass.goes_to_them()
			glass.slid = to
			if not eyes.before and not glass.is_on_tripod():
				Lenses.of(game.sim).at[glass.lens] = snappedf(to, 0.1)
				game.sim.dirty = true
			_fits = false
			if glass.goes_to_them() == went:
				_suit()
			else:
				_aim()
		"aperture":
			glass.aperture = to
		"time":
			glass.time = to


func set_auto(on: bool) -> void:
	if lapse.is_on():
		return
	game.sound.effect("tap", 1.0, 0.5)
	glass.set_auto(on, game.light_now())


## Two fingers slide the lens. Past its wide end, or its long one, a camera that stands in front of the player goes back or comes nearer.
func zoomed(factor: float) -> void:
	if lapse.is_on():
		return
	var ends := glass.stops()
	var to := clampf(glass.slid / factor, ends[0], ends[-1])
	var left := factor * to / glass.slid
	if absf(to - glass.slid) > 0.0001:
		slide_to("length", to)
		camera.show_length()
	if absf(left - 1.0) > 0.001:
		eyes.pinch(left)


## Somebody was touched: it is focused on them, and what they are is said.
func look_at_them(who: Dictionary) -> void:
	if who.is_empty():
		return
	_focus_on(who)
	var about := spotting.about(who)
	if who.has("id"):
		Wildlife.meet(game.sim, who.id, who.kind, game.clock.now())
		game.sound.answer(who.id)
	if about.is_empty():
		camera.close_note()
	else:
		camera.show_note(about)


func _look_ahead() -> void:
	subject = {}
	glass.on_somebody = false


func _focus_on(what: Dictionary) -> void:
	if what.is_empty():
		return
	subject = what
	glass.on_somebody = true
	if what.has("at"):
		camera.close_note()
	camera.mark()
	_aim()


## A long lens turns after whoever it is focused on, and with the macro the player goes up to them. Otherwise it stays as it was turned.
func _aim() -> void:
	_suit()
	eyes.toward = _where_aimed if glass.goes_to_them() and not subject.is_empty() and not eyes.before else Callable()
	if glass.is_macro() and not eyes.before:
		_walk_up(maxf(glass.works_from(subject.get("high", 0.3)) + OwnEyes.LEANS * 0.5, 1.5))


## The lens itself, as it is slid to.
func _suit() -> void:
	var window := camera.window().size.y
	if window > 1.0:  # Before its first frame the page has no size.
		eyes.high = Glass.high_of(glass.length()) * game.get_viewport().get_visible_rect().size.y / window


## The point that is to be sharp: whoever was touched, the player in front of the camera, or else what lies in the middle of the picture.
## Whoever has gone for good leaves the view where it was.
func _where_sharp() -> Vector3:
	if subject.has("node"):
		var there := Spotting.middle(subject)
		if there.is_finite():
			_sharp = there
			return there
		subject = {"at": _sharp}
	if subject.has("at"):
		_sharp = subject.at
	elif eyes.before:
		_sharp = eyes.eye()
	else:
		_sharp = game.view.global_position + eyes.way() * _far_ahead()
	return _sharp


## Metres to the ground or the house in the middle of the picture. Nothing there is far off.
func _far_ahead() -> float:
	if glass.is_auto() and glass.lens in ["kit", "wide"]:  # It is sharp all through.
		return FAR_OFF
	_looks -= 1
	if _looks <= 0:
		_looks = 10
		var from: Vector3 = game.view.global_position
		var there: Variant = _ground_under(from, eyes.way())
		_far = clampf(from.distance_to(there), 1.0, FAR_OFF) if there != null else FAR_OFF
	return _far


## What the long lens keeps in the middle: all of somebody while they fit in the picture, and more and more their face as it
## comes nearer than that.
func _where_aimed() -> Vector3:
	var there := _where_sharp()
	if not subject.has("node"):
		return there
	var shown: float = Glass.high_of(glass.length()) * game.view.global_position.distance_to(there)
	var high: float = subject.high
	var close := clampf((1.3 - shown / maxf(high, 0.05)) * 1.5, 0.0, 1.0)
	return there + (Vector3.UP * 0.24 + (subject.node as Node3D).global_basis.z.normalized() * 0.3) * high * close


## Every frame: the focus follows whoever it is on, and the screen shows what the picture will be like.
func _look_through(dt: float) -> void:
	var view: View = game.view
	var far := maxf(-(view.get_camera_transform().affine_inverse() * _where_sharp()).z, 0.5)
	glass.sharp_at = far if glass.sharp_at <= 0.0 or view.still else lerpf(glass.sharp_at, far, 1.0 - exp(-dt * 6.0))
	eyes.lean = clampf(eyes.eye().distance_to(_sharp) - glass.works_from(subject.get("high", 0.3)), 0.0, OwnEyes.LEANS) if glass.is_macro() and eyes.toward.is_valid() else 0.0
	_suit()
	var window := camera.window()
	var tall: float = game.get_viewport().get_visible_rect().size.y
	var lens := lens_of(window)
	Glass.put_on(view, lens.get("glass", {}) if not _spares(dt) else _only_light(lens.get("glass", {})), game.look.stage.size.y * window.size.y / tall)
	eyes.middle = 0.5 - window.get_center().y / tall
	eyes.note = 0.1 if camera.has_note() else 0.0  # Nobody is to stand behind their own note.
	camera.before = eyes.before
	camera.glass = glass
	camera.films = lapse.done if lapse.is_on() else -1.0
	camera.pair = glass.pair(game.light_now())
	camera.length = Glass.length_of(lens.high)
	camera.focus = view.unproject_position(_sharp) if not view.is_position_behind(_sharp) else Vector2.INF


static func _only_light(of: Dictionary) -> Dictionary:
	return of.merged({"blur": 0.0}, true)


## A phone that can't keep up with the blur on the screen goes without it there. It is in the picture all the same.
func _spares(dt: float) -> bool:
	if game.view.attributes == null or dt > 0.5:
		return _spared
	_slow = maxf(0.0, _slow + (dt if game.look.rate.call() < (25.0 if game.look.is_halved() else 50.0) else -dt))
	_spared = _spared or _slow > SLOW or game.look.heat >= 2
	return _spared


func _ground_under(origin: Vector3, ray: Vector3) -> Variant:
	var tile: Variant = game.ashore._tile_under(origin, ray)[0] if game.shore else game.here_home().tile_under(origin, ray)
	if tile == null:
		return null
	return (game.shore.global_transform * game.shore.at(tile) if game.shore else game.here_home().to_global(game.here_home().tile_middle(tile))) + Vector3(0, 0.2, 0)


## The page about whoever was touched. Its way back leads here again, with the same lens on the same animal.
func _open_page_of(about: Dictionary) -> void:
	var lens := glass
	var who := subject
	close()
	game.sound.effect("page", 1.0, 0.8)
	var back := func() -> void:
		game.crabs.close_book()
		open()
		if camera:
			glass = lens
			subject = who
			_aim()
	var book := SpottedPage.new(game.crabs, game.hud._safe, about.id, about.kind, back)
	game.crabs.book = book
	game.hud.show_page(book)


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
			if lapse.is_on():
				lapse.stop()
			elif not _busy and game.mode != game.Mode.MOVING:
				if glass.is_on_tripod():
					await _film()
				else:
					await _take()
		"page":
			if not _busy and game.mode != game.Mode.MOVING:
				_open_page_of(camera.note)
		"all":
			if not _busy and game.mode != game.Mode.MOVING:
				close()
				game.pictures.open_page(func() -> void:
					game.crabs.close_book()
					open())
		"close":
			if not _busy:
				game.sound.effect("tap", 1.0, 0.5)
				stays = false
				_back = Callable()
				close()
				game.crabs.close_book()
		"keep":
			if not _busy:
				await _keep()
		"send":
			if not _busy and not _card.is_empty():
				send_plain(_card, page.tell)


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
	var new := FieldJournal.add(game.sim, about.who, kept.id, game.clock.now())
	var says := spotting.count(lens)
	if says == "" and not card.is_empty():
		says = game.album.kept_line(moment)
	elif says == "" and "kept" not in _kept().told:
		_kept().told.append("kept")
		game.sim.dirty = true
		says = game.words.pictures.kept
	says = "\n".join([_in_journal(new), says].filter(func(t: String) -> bool: return t != ""))
	if says != "":
		camera.tell(says)
	game.sound.effect("photo", 1.0, 0.8)
	game.buzz(0.3)
	await _then(lens, kept)


## What is said when somebody is in the Field Journal for the first time, under their full names.
func _in_journal(new: Array) -> String:
	if new.is_empty():
		return ""
	var names := new.slice(0, 3).map(func(one: Array) -> String: return Wildlife.short(one[0], one[1]))
	var words: Dictionary = game.words.journal
	return (words.first if names.size() == 1 else words.first_more).format({"who": Content.listed(names.map(func(n: String) -> String: return n if n == names[0] else Wildlife.inside(n)))})


## The tripod takes a whole day. A touch on the button while it does leaves it at that.
func _film() -> void:
	if game.rooms.on() or game.mode not in [game.Mode.HOME, game.Mode.SHORE] or game.crab_is_moving() or game.together.portrait.in_company():
		camera.tell(game.words.pictures.lapse_not)
		return
	_busy = true
	var here := camera
	_look_ahead()
	_aim()
	glass.set_auto(true, game.light_now())
	camera.close_note()
	camera.hush()
	var lens := lens_of(camera.window())
	lens.erase("glass")  # Sharp all through, and as light as each hour is.
	var about := _about(lens)
	var made := await lapse.make(lens)
	if camera == here:
		_busy = false
	if made.is_empty():
		return
	kept = game.pictures.keep_film(made.picture, made.film, about)
	if camera != here:
		return
	if kept.is_empty():
		camera.tell(game.words.pictures.no_room)
		return
	FieldJournal.add(game.sim, about.who, kept.id, game.clock.now())
	camera.took(ImageTexture.create_from_image(made.picture))
	camera.tell(game.words.pictures.lapse_kept)
	game.sound.effect("photo", 1.0, 0.8)
	game.buzz(0.3)


func _about(lens: Dictionary) -> Dictionary:
	var portrait: Portrait = game.together.portrait
	return {"t": game.clock.now(), "place": game.ashore.part().place if game.shore else "home", "under": under(lens), "lines": lines(), "with": portrait.friends_in(lens), "home": portrait.whose_home(), "who": spotting.seen(lens)}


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
	if not kept.is_empty():
		FieldJournal.add(game.sim, about.who, kept.id, game.clock.now())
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


## What is seen through the frame of the camera: where from, how high the view is a metre away, and how far its middle
## is from straight ahead. The same on a screen of any shape.
func lens_of(window: Rect2) -> Dictionary:
	var shown: Vector2 = game.get_viewport().get_visible_rect().size
	var half := tan(deg_to_rad(game.view.fov) * 0.5)
	var middle := window.get_center() / shown * 2.0 - Vector2.ONE
	var out := {"from": game.view.get_camera_transform(), "high": 2.0 * half * window.size.y / shown.y, "off": Vector2(middle.x * half * shown.x / shown.y, -middle.y * half)}
	var its := glass.now(out.high, game.light_now()) if framing else {}
	if not its.is_empty():
		out.glass = its
	return out


## Draws what the lens sees again, as sharp as the card that is sent. The screen's own picture is not sharp enough to
## enlarge.
func photograph(lens: Dictionary, big := Vector2i((Postcard.WINDOW.size * SHARP).round())) -> Image:
	if DisplayServer.get_name() == "headless":  # A blank one, so that all that follows can be tried.
		return Image.create_empty(int(Postcard.WINDOW.size.x), int(Postcard.WINDOW.size.y), false, Image.FORMAT_RGB8)
	var view: Camera3D = game.view
	var shot := SubViewport.new()
	shot.size = big
	shot.msaa_3d = game.look.stage.msaa_3d  # The same as the screen, so that the phone has nothing new to prepare.
	shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(shot)
	var camera := Camera3D.new()
	shot.add_child(camera)
	camera.environment = view.environment.duplicate()
	Glass.put_on(camera, lens.get("glass", {}), shot.size.y)
	camera.global_transform = lens.from
	camera.set_frustum(lens.high * view.near, lens.off * view.near, view.near, view.far)
	camera.make_current()
	game.look.leave_nothing_out(true)
	get_tree().call_group("crowd", "look_from", camera, float(shot.size.x))
	get_tree().call_group("batches", "suit", lens.high / shot.size.y)
	var open_for: float = lens.get("glass", {}).get("for", 0.0)
	var over := await _all_the_while(shot, open_for) if open_for > 1.0 / 45.0 else null
	if over == null:
		await RenderingServer.frame_post_draw
	get_tree().call_group("crowd", "look_from", null)
	game.look.leave_nothing_out(false)
	var picture := (over if over else shot).get_texture().get_image()
	shot.queue_free()
	if over:
		over.queue_free()
	get_tree().call_group("batches", "suit", 0.0)
	return picture


## A small view of what the lens sees, which stands still, for play/lapse.gd to draw as often as it likes and then to free.
func film_view(lens: Dictionary, size: Vector2i) -> SubViewport:
	var view: Camera3D = game.view
	var shot := SubViewport.new()
	shot.size = size
	shot.msaa_3d = game.look.stage.msaa_3d
	shot.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(shot)
	var its := Camera3D.new()
	shot.add_child(its)
	its.environment = view.environment  # The same one, because its light changes as the day goes by.
	its.global_transform = lens.from
	its.set_frustum(lens.high * view.near, lens.off * view.near, view.near, view.far)
	its.make_current()
	return shot


## A slow shutter: as many frames of the world as go by while it is open, one laid over the other, so that what moves is smeared
## just as far as it went.
func _all_the_while(shot: SubViewport, seconds: float) -> SubViewport:
	var over := SubViewport.new()
	over.size = shot.size
	over.disable_3d = true
	over.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	over.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(over)
	var sheet := TextureRect.new()
	sheet.texture = shot.get_texture()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.add_child(sheet)
	shot.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await RenderingServer.frame_post_draw
	var many := clampi(roundi(seconds * maxf(Engine.get_frames_per_second(), 30.0)), 3, 8)
	for i in many:
		sheet.modulate.a = 1.0 / (i + 1)
		over.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
	return over


## The card goes in Pictures, or takes the place of the one it was.
func _keep() -> void:
	_busy = true
	var here := page
	var of := _of
	page.choose(-1)
	var design: Dictionary = page.design.duplicate(true)
	var image: Image = await page.compose()
	var from: Image = null
	if of.has("view") and DisplayServer.get_name() != "headless":
		from = (of.view as SubViewport).get_texture().get_image() if is_instance_valid(of.view) else null
	elif not of.has("from") and of.picture:
		from = of.picture.get_image()
	if page != here:  # Put away while it was being painted. What was made is still there the next time.
		return
	_busy = false
	var p: Dictionary = game.pictures.keep_card(image, design, of.about, _card, of.get("from", {}), from, of.get("crab", false)) if image else {}
	if p.is_empty():
		page.tell(game.words.pictures.no_room)
		return
	if of.has("from") and of.from != p:
		game.pictures.set_draft(of.from, {})
	elif of.has("key"):
		_begun.erase(of.key)
	_card = p
	game.sound.effect("photo", 1.1, 0.6)
	page.show_kept()


## A card as a picture, with nobody there to make it: one that a friend gave.
func paint(design: Dictionary, picture: Texture2D) -> Image:
	if DisplayServer.get_name() == "headless":
		return Image.create_empty(int(Postcard.CARD.x), int(Postcard.CARD.y), false, Image.FORMAT_RGB8)
	var view := CardPage.new_view()
	var card := Postcard.new()
	card.stickers = stickers
	card.design = design
	card.picture = picture
	view.add_child(card)
	add_child(view)
	await stickers.ready_for(design)
	card.queue_redraw()
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := view.get_texture().get_image()
	view.queue_free()
	if page == null:
		stickers.rest()
	if out:
		out.convert(Image.FORMAT_RGB8)
	return out


## A picture or a card, as it is kept. `say` is told how it went.
func send_plain(p: Dictionary, say: Callable) -> void:
	game.sound.effect("page", 1.1, 0.8)
	_say = say
	_hand_over(game.pictures.film_of(p) if game.pictures.has_film(p) else game.pictures.path_of(p))


func _hand_over(file: String) -> void:
	sent = file
	if game.backup.apple and game.backup.apple.ask("share", {"image": sent}):
		return
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(FileAccess.get_file_as_bytes(sent), sent.get_file(), "video/quicktime" if sent.ends_with(".mov") else "image/jpeg")
		_tell(game.words.postcards.saved)


func _tell(text: String) -> void:
	if _say.is_valid():
		_say.call(text)


func _on_apple(event: Dictionary) -> void:
	if event.e == "shared" and event.get("done", false):
		_tell(game.words.postcards.in_photos if "SaveToCameraRoll" in str(event.get("to", "")) else game.words.postcards.sent)
	elif event.e == "share_failed":
		_tell(game.words.postcards.trouble)
