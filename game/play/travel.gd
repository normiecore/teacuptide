class_name Travel
extends Node
## Sitting between the crab's eyes, looking along the coast, and showing it a place. The crab looks, answers with its
## body, and goes there. Left alone it goes where it likes.

const SEAT := Vector3(-0.1, 9.72, 4.62)
const EYE_REACH := 66.0  ## Points from either eye that still count as touching it.
const PLACE_REACH := 84.0  ## Points either side of a landmark.
const HIDE_LANDMARK := 62.0  ## A landmark this close is not needed: you are there.

const RISE := 7.0  ## Seconds a landmark takes to come up out of the sea, or to go down.

var game: Node
var seated := false
var busy := false  ## The crab is answering.
var further := ""  ## The place they said they are going to, until they are down on its beach: often one behind it.
var _then := Callable()  ## Called once they stand there.
var untouched := 0.0  ## Seconds since the last touch.
var pointing := ""
var facing_it := false
var announced := ""  ## The place whose name was said as the crab walked in, since the game was opened.
var _up := {}  ## How far each landmark is up.
var _sweep := 0.0
var _tuck := 0.0
var _settle := 0.0
var _own_turn := false  ## They turned the view themselves on this ride, so it stays where they put it.
var _time := 0.0
var _level := 0.0  ## Height of the seat, for the view.
var _felt := 0.0  ## Seconds left of looking round at whoever just touched it.
var _felt_visit := 0  ## The visit in which it last had something said about that.
var _not_now := 0  ## The visit in which somebody would rather sit than give it something.
var _asked := 0  ## Goes up with every trip that is asked for from a beach, so that only the last one goes on.
var _run := 0  ## Goes up when the player leaves the seat, so that what was going on there knows to stop.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	Landmarks.build(game.look, game, game.content.landings())
	for id: String in game.content.landings():
		game.hud.add_name(id, game.content.name_of(id))


# --- Where things are ---------------------------------------------------------------------------------------------


func place() -> String:
	return game.sim.state.crab.place


## Where it is heading right now, or nothing while it rests.
func going() -> String:
	return game.sim.state.crab.next_place if game.sim.is_walking() else ("long_sand" if game.crab_is_moving() else "")


## Where it would go if left alone.
func wish() -> String:
	return game.sim.state.crab.next_place


func ring() -> Array:
	return CrabWalk.beside(game.sim)


func _other(p: String) -> String:
	for q: String in ring():
		if q != p:
			return q
	return place()


## A landmark far off, or the beach itself for the place you are already at.
func spot(p: String, up: float) -> Vector3:
	return Island.landing(p) * Vector3(0, minf(up, 9.0), 0) if p == place() and not game.sim.is_walking() else Landmarks.point(p, up)


## How far round from the way the crab faces a place is.
func bearing(p: String) -> float:
	var d: Vector3 = spot(p, 0.0) - game.crab.position
	return wrapf(atan2(d.x, d.z) - game.crab.yaw(), -PI, PI)


func in_view(within: float) -> String:
	var best := ""
	var near := within
	var facing := wrapf(game.view.global_rotation.y + PI, -PI, PI)
	for p: String in ring() + [place()]:
		var d: Vector3 = spot(p, 0.0) - game.view.global_position
		var gap := absf(wrapf(atan2(d.x, d.z) - facing, -PI, PI))
		if gap < near:
			near = gap
			best = p
	return best


func eye_gap(at: Vector2) -> float:
	return minf(game.screen_gap(game.crab.eye(0), at), game.screen_gap(game.crab.eye(1), at))


## The crab was touched from the garden, somewhere other than its eyes. It is so large that this is mostly a slip of the thumb,
## so it makes no sound and says nothing: a little dust, and both eyes come round to see who it was.
## Its moods have already answered for a claw, a leg, an eye or its face.
func touch_shell(where: Vector3, what := "shell") -> void:
	if what == "face" and offer_present():
		return
	if what not in ["eye", "claw"]:
		game.crab.slow_blink = 1.5
	_felt = 3.0
	game.hands.puff(where, 0.6)


## While a present is what is asked for, its face is where people take it. Returns whether that was the thing to do.
## Whoever would rather not isn't asked again in that visit, and an eye is for sitting by and stroking as always.
func offer_present() -> bool:
	if game.story_play.shows_crab():
		return true
	var gifts: Dictionary = game.sim.state.bag.gifts
	if not game.ideas_on or game.nipper.idea.get("id", "") != "give" or gifts.is_empty() or game.hud.is_open() or game.hands.busy() \
			or _not_now == int(game.sim.state.visit.number):
		return false
	var id: String = game.nipper.idea.get("show", "")
	if not gifts.has(id):
		id = gifts.keys()[0]
	var lines: Dictionary = game.words.steps.present
	var gift: String = game.content.plants.get(id, {}).get("gift", "present")
	game.sound.play("tap")
	game.hud.hush()
	game.hud.open_choice((lines.ask as String).format({"crab": game.sentence_name(), "gift": gift}), [
		[(lines.give as String).format({"gift": gift}), func() -> void:
			game.hud.close()
			if game.sim.state.bag.gifts.has(id):
				game.hands.hold_out(id)],
		[lines.stay if seated else lines.sit, _rather_not]], game.hud.close)
	return true


func _rather_not() -> void:
	_not_now = int(game.sim.state.visit.number)
	if seated:
		game.hud.close()
	else:
		go()


## A hand on its eye or its face, from the seat in front of it. Once a visit there are words for that.
func pet() -> void:
	game.scratch()
	game.buzz(0.25)
	if _felt_visit != int(game.sim.state.visit.number) and game.hud.toast_text() == "":
		_felt_visit = int(game.sim.state.visit.number)
		var lines: Array = game.words.shell
		game.hud.say((lines[_felt_visit % lines.size()] as String).format({"crab": game.sentence_name()}), 3.6)


# --- Every frame --------------------------------------------------------------------------------------------------


func touched() -> void:
	untouched = 0.0


func step(dt: float) -> void:
	untouched += dt
	_time += dt
	_settle -= dt
	_felt -= dt
	for id: String in Landmarks.nodes:
		var far := float(Landmarks.point(id, 0.0).distance_to(game.crab.position) > HIDE_LANDMARK)
		var moved: bool = game.crab_is_moving() and _up.has(id)  # Otherwise nobody saw it there a moment ago.
		if id == Bay.PLACE:  # It doesn't sink: the real one takes its place once that is drawn.
			far = float(Bay.is_open(game.sim) and not game.bank_shells.in_sight())
			moved = false
		_up[id] = move_toward(_up[id], far, dt / RISE) if moved else far
		Landmarks.raise(id, _up[id])
	_name_places(dt)


## What the crab does with its body and eyes when nothing else is asked of it.
func pose(dt: float) -> void:
	var crab: CrabModel = game.crab
	var going_to := going()
	var home: bool = game.mode == game.Mode.HOME
	crab.stare = 1.0 if seated else 0.55
	crab.peek = 1.0 if seated else (0.8 if home else 0.4)
	crab.wander = -1 if facing_it else (1 if game.view.turn > 0.0 else 0) if seated else (0 if home else -1)
	crab.wander_at = game.view.global_position
	for i in 2:
		var to: Vector3 = crab.eye(i) - game.view.global_position
		var ahead := to.dot(-game.view.global_basis.z)
		crab.duck[i] = 2.3 if seated and ahead > 0.0 and to.length() < 7.5 and absf(wrapf(game.view.turn, -PI, PI)) > 1.0 else 0.0
	if seated:
		crab.sit = _tuck
	if busy:
		return
	if going_to != "":
		crab.lean = 0.0
		crab.rise = move_toward(crab.rise, 0.15, dt)
		crab.look_at_point(Landmarks.point(going_to, 14.0), 0.3)
		return
	crab.rise = move_toward(crab.rise, float(game.sim.is_standing(game.clock.now())), dt * 1.25)
	if facing_it:  # It has asked, and waits.
		crab.look_at_point(game.view.global_position, 0.3)
	elif seated:
		# It looks where you look. Leave it alone and its eyes drift back to what it wants.
		var there := in_view(0.30)
		var minds := untouched > 4.5
		var at: Vector3 = game.view.global_position - game.view.global_basis.z * 160.0
		if minds:
			at = Landmarks.point(wish(), 14.0)
		elif there != "":
			at = spot(there, 14.0)
		crab.look_at_point(at, 0.3)
		crab.lean = clampf(bearing(wish() if minds or there == "" else there), -0.34, 0.34) if _tuck <= 0.0 else 0.0
	else:
		crab.lean = clampf(bearing(wish()), -0.22, 0.22)
		if fmod(_time, 11.0) < 7.0 and _felt <= 0.0:
			crab.look_at_point(Landmarks.point(wish(), 14.0), 0.3)
		else:
			crab.look_at_point(game.person.global_position + Vector3(0, 1, 0), 0.3)


func aim(dt: float) -> void:
	var view: View = game.view
	var crab: CrabModel = game.crab
	var going_to := going()
	if _sweep > 0.0 and game.fingers_down() == 0:
		_sweep = maxf(0.0, _sweep - dt)
		view.turn = lerp_angle(bearing(_other(wish())), bearing(wish()), smoothstep(0.0, 1.0, 1.0 - _sweep / 3.2))
	view.shot = "prow"
	if going_to == "" and not busy:
		if _settle > 0.0 and untouched > 0.5:
			view.turn = lerp_angle(view.turn, bearing(place()), 1.0 - exp(-dt * 1.4))
		else:
			_keep_to_coast(dt)
	elif going_to != "" and untouched > 1.5 and not _own_turn and not game.hud.cloth.open and not game.hands.busy():
		# On the move, the view eases round to where you are heading. Not while something is chosen or held out to the
		# crab: its face would slide away from under the finger.
		var shore := Island.landing(going_to).origin - crab.position
		var near: bool = game.sim.walk_progress(game.clock.now()) >= 0.80 or not game.sim.is_walking()
		var to := wrapf(atan2(shore.x, shore.z) - crab.yaw(), -PI, PI) if near else bearing(going_to)
		view.turn = lerp_angle(view.turn, to, 1.0 - exp(-dt * 1.4))
	var base := Transform3D(Basis(Vector3.UP, crab.yaw()), Vector3(crab.position.x, 0, crab.position.z))
	var high: float = game.person.global_position.y
	_level = high if _level == 0.0 or not view.still else lerpf(_level, high, 1.0 - exp(-dt * 0.5))  # Without the crab's bobbing.
	view.follow(dt, crab.yaw(), base * Vector3(0, _level + 1.08, 4.9))
	game.person.rotation.y = lerp_angle(game.person.rotation.y, bearing(pointing) if pointing != "" else clampf(wrapf(view.turn, -PI, PI), -0.7, 0.7), 1.0 - exp(-dt * 7.0))


## Looking stops a little past the last place in view, so a drag never ends up on empty sea.
func _keep_to_coast(dt: float) -> void:
	var side := bearing(place())
	var low := 0.0
	var high := 0.0
	for p: String in ring():
		var gap := wrapf(bearing(p) - side, -PI, PI)
		low = minf(low, gap)
		high = maxf(high, gap)
	var now := wrapf(game.view.turn - side, -PI, PI)
	game.view.turn += (clampf(now, low - 0.15, high + 0.15) - now) * (1.0 - exp(-dt * 9.0))


func _name_places(dt: float) -> void:
	var there := in_view(0.24) if seated and _sweep <= 0.0 and not facing_it else ""
	if going() != "" and seated:
		there = ""
		var d: Vector3 = Landmarks.point(going(), 0.0) - game.view.global_position
		if absf(wrapf(atan2(d.x, d.z) - game.view.global_rotation.y - PI, -PI, PI)) < 0.3:
			there = going()
	for id: String in game.content.landings():
		var top := spot(id, Landmarks.TOP[id] + 1.0)
		var behind: bool = game.view.is_position_behind(top)
		game.hud.set_name_at(id, Vector2.ZERO if behind else game.view.unproject_position(top) - Vector2(0, 8), float(id == there and not behind), dt, top.y < game.view.global_position.y + 3.0)


# --- Coming and going ---------------------------------------------------------------------------------------------


## Something along the coast was touched from the garden: which place, if it was one.
func place_at(at: Vector2) -> String:
	for p: String in ring():
		var low := spot(p, 0.0)
		if game.view.is_position_behind(low) or not Landmarks.nodes[p].visible:
			continue
		var a: Vector2 = game.view.unproject_position(low)
		var b: Vector2 = game.view.unproject_position(spot(p, Landmarks.TOP[p]))
		if absf(at.x - a.x) < _reach(p, 44.0) and at.y < a.y + 20.0 and at.y > b.y - 24.0:
			return p
	return ""


## The bay lies wide on the water, and both its ends answer.
func _reach(p: String, usual: float) -> float:
	return maxf(usual, 110.0) if p == Bay.PLACE else usual


## Sit down and show it a place in one go.
func go_and_show(p: String, to := "", then := Callable()) -> void:
	go(func() -> void:
		_sweep = 0.0
		game.view.turn = bearing(p)
		var run := _run
		await _wait(1.1)
		if run == _run and seated and not busy and going() == "":
			_show(p, to, then))


## Off to any place, from wherever they are: along the coast, down to this beach, on foot from it, or up from it and along
## the coast to another one. Lists, pages and whatever else names a place all come here, and none of them asks first: from a
## beach the crab does, once they sit in front of it. `then` is called once they stand there. Returns false, and does
## nothing, when it can't be done from where they are: while the crab is walking, on a visit, or for a beach it can't be asked
## for yet.
func go_to_place(to: String, then := Callable()) -> bool:
	var stop: String = game.content.landing_of(to)
	if stop == "" or busy or going() != "" or game.together.away.on() or stop != place() and stop not in game.sim.can_go():
		return false
	if game.sim.ashore:
		if game.mode != game.Mode.SHORE:
			return false
		if stop == place():
			game.ashore.walk_on(to, then)
		else:
			_up_and_ask(stop, to, then)
	elif stop == place():
		further = to
		_then = then
		game.ashore.go_down()
	elif seated:
		_show(stop, to, then)
	else:
		go_and_show(stop, to, then)
	return true


## Somewhere else, asked for at the crab from a beach. Before there is a map they are up in the front seat for it, where the
## places can be seen.
func choose_from_beach() -> void:
	game.sound.play("tap")
	if can_map():
		open_map()
	else:
		_up_and(func() -> void:
			facing_it = false
			choose())


## Back to the crab and into the front seat, and there it asks.
func _up_and_ask(stop: String, to: String, then: Callable) -> void:
	_up_and(_ask.bind(stop, to, then))


## Back to the crab and into the front seat, and then this. Whatever they do for themselves on the way calls it off.
func _up_and(what: Callable) -> void:
	_asked += 1
	var mine := _asked
	var up := [false]
	var climb := func() -> void:
		await game.ashore.walk_home()
		up[0] = true
	climb.call()
	while not up[0] and game.mode != game.Mode.HOME:  # Its last seconds are only the crab settling.
		await get_tree().process_frame
	while mine == _asked and game.mode == game.Mode.HOME and game.hud.is_open():  # Somebody had something to say first.
		await get_tree().process_frame
	if mine != _asked or game.shore != null or game.mode != game.Mode.HOME or game.walker.is_walking() or going() != "":
		return
	go(func() -> void:
		_sweep = 0.0
		var run := _run
		busy = true
		_face_it(0.6)
		game.crab.look_at_point(game.view.global_position, 2.0)
		await _wait(1.6)  # Until the view has melted in, and it looks at them.
		if run != _run:
			return
		busy = false
		if going() == "":
			what.call()
		else:
			facing_it = false)


func _ask(stop: String, to: String, then: Callable) -> void:
	var lines: Dictionary = game.words.steps
	var no := func() -> void:
		game.hud.close()
		facing_it = false
	var down: Array = game.together.ashore_with_me()
	game.hud.open_choice((lines.sure if down.is_empty() else lines.sure_ashore as String).format({"place": game.content.place_in(to), "names": Friends.listed(down)}), [
		[lines.set_off, func() -> void:
			game.hud.close()
			facing_it = false
			if seated and not busy and going() == "":
				_show(stop, to, then)],
		[lines.present.stay, no]], no)


## Walk to the front edge and sit down between its eyes.
func go(then := Callable()) -> void:
	game.hud.hush()
	game.hud.close()
	if game.rooms.on():  # Asked at the map in there.
		await game.rooms.leave()
		if game.rooms.on() or game.mode != game.Mode.HOME:
			return
	game.walker.go([game.free_tile_near(Vector2i(2, 5))] as Array[Vector2i], false, func() -> void:
		_sit()
		if then.is_valid():
			then.call())


func _sit() -> void:
	game.set_mode(game.Mode.PROW)
	game.show_shelter(false)
	seated = true
	game.walker._hop.clear()  # Up from a seat right beside it, they are not to be put back on the ground.
	game.view.shot = "prow"
	game.person.action = "sit"
	game.person.position = SEAT
	game.person.rotation.y = 0.0
	game.sound.play("step")
	game.sim.mark_seen("met")
	untouched = 0.0
	_own_turn = false
	if going() == "":
		_sweep = 3.2 if not game.view.still else 0.01  # Just the end of the look along the coast.
		if not game.sim.seen("nudged"):
			game.nipper.say(game.words.steps.seat, 8.0)


func leave(then := Callable()) -> void:
	if not seated:
		return
	seated = false
	_run += 1
	busy = false
	facing_it = false
	_level = 0.0
	pointing = ""
	_tuck = 0.0
	_sweep = 0.0
	game.show_shelter(true)
	game.person.action = ""
	game.walker.enter(game.free_tile_near(Vector2i(2, 5)), game.home.tile_middle, game.open_at_home)
	game.set_mode(game.Mode.HOME)
	if then.is_valid():
		then.call()


func dragged(round_it := true) -> void:
	_sweep = 0.0
	_own_turn = _own_turn or round_it and going() != ""


func tap(at: Vector2, origin: Vector3, ray: Vector3) -> void:
	untouched = 0.0
	if busy:
		return
	var view: View = game.view
	if going() == "":
		for p: String in ring() + [place()]:
			var low := spot(p, 0.0)
			if view.is_position_behind(low):
				continue
			var a := view.unproject_position(low)
			var b := view.unproject_position(spot(p, Landmarks.TOP[p] + 6.0))
			if absf(at.x - a.x) < _reach(p, PLACE_REACH) and at.y < a.y + 26.0 and at.y > b.y - 40.0:
				if p == place():
					_here()
				else:
					_show(p)
				return
	if eye_gap(at) < EYE_REACH:
		if offer_present():
			return
		game.moods.touch(at)
		pet()
		game.crab_button.come_to(at)
		return
	if game.pastimes.named("knitting").tap_worn(at):
		return
	var part: String = game.moods.touch(at)
	if part == "face" and not offer_present():
		pet()
	if part != "":
		return
	if game.nipper.touched_by(at):
		game.nipper.ask()
		return
	if game.screen_gap(game.person.global_position + Vector3(0, 0.6, 0), at) < 40.0:  # Up again.
		game.sound.play("step")
		leave()
		return
	var tile: Variant = game.home.tile_under(origin, ray)
	if tile != null and at.y > view.get_viewport().get_visible_rect().size.y * 0.5:
		leave(func() -> void: game.walker.go([tile] as Array[Vector2i], false))
		return
	var land: Variant = game.ashore.land_under(origin, ray)
	if land != null and game.ashore.coast_under(origin, ray):  # Also the hills over the beach, which is where most people touch.
		if going() == "":
			_here()
		else:
			game.sound.play("tap")
			game.hud.say((game.words.steps.walking as String).format({"crab": game.crab_name()}), 3.0)
		return
	# Sea, sky or a hill. It looks that way, too, and hills get a word about why nobody goes there.
	game.sound.play("tap")
	game.crab.look_at_point(land if land != null else origin + ray * 160.0, 1.6)
	if land != null:
		game.hud.say((game.words.steps.no_beach as String).format({"crab": game.crab_name()}), 3.0)


## The beach they are stopped at was touched from up here. That may mean going down to it, or staying a while.
func _here() -> void:
	game.sound.play("tap")
	var hud: Hud = game.hud
	hud.hush()
	var lines: Dictionary = game.words.steps
	hud.open_choice(game.content.name_of(place()) + ".", [
		[lines.go_down, func() -> void:
			hud.close()
			game.ashore.go_down()],
		[(lines.stay as String).format({"crab": game.crab_name()}), func() -> void:
			hud.close()
			_show(place())]], hud.close)


## The map of the island, from wherever they are (ui/map_view.gd). It is there once a few places have been found: before that
## there would be more dark on it than anything else.
func can_map() -> bool:
	return IslandMap.is_ready(game.sim) and not busy and not game.is_coming_in() \
			and game.mode in [game.Mode.HOME, game.Mode.PROW, game.Mode.SHORE, game.Mode.VISITING]


func open_map() -> void:
	game.hud.hush()
	game.crabs.close_book()
	var lines: Dictionary = game.words.steps.map
	var screen: Vector2 = game.view.get_viewport().get_visible_rect().size
	var guest: bool = game.together.away.on()
	var said: String = lines.walk if (game.here_sim().is_walking() if guest else game.crab_is_moving()) else lines.at
	var here: String = game.sim.here() if game.sim.ashore else place()
	if guest:
		here = game.here_sim().state.crab.place
		here = Shore.part_at(here, game.walker.tile.y) if game.shore else here
	var title: Label = game.hud._line(said.format({"crab": Sayings.capital(game.together.host_name()) + "'s crab" if guest else game.sentence_name(), "place": game.content.name_of(here)}), 21)
	title.add_theme_font_size_override("font_size", mini(Paper.pt(21), 24))  # On one line, or the map is a line shorter.
	var outings: OutingPages = game.together.outing.pages
	var map := MapView.new(game, minf(screen.x - 52.0, 440.0), room_for_map(title))
	map.chosen.connect(_from_map)
	game.hud.open_parts([title, outings.tabs(false), map] if outings.is_ready() else [title, map], game.hud.close)


## How high the map may be, under its title and the row with its two sides.
func room_for_map(title: Label) -> float:
	var screen: Vector2 = game.view.get_viewport().get_visible_rect().size
	var words := title.get_theme_font("font").get_multiline_string_size(title.text, HORIZONTAL_ALIGNMENT_CENTER, minf(screen.x - 52.0, 440.0), title.get_theme_font_size("font_size")).y
	var tabs: float = OutingPages.TABS if game.together.outing.pages.is_ready() else 0.0
	return screen.y * (MapView.MOST + (0.03 if tabs > 0.0 else 0.0)) - words - game.hud._safe.y - 14.0 - 7.0 - Tray.LIP - 8.0 - tabs


func _from_map(to: String) -> void:
	game.sound.play("tap")
	game.hud.close()
	if game.together.away.on():
		game.together.away.go_to_place(to)
		return
	if game.sim.ashore and to == game.sim.here():
		return  # They are there.
	if not go_to_place(to) and going() != "":
		game.hud.say((game.words.steps.map.later as String).format({"crab": game.sentence_name()}), 4.0)


## Every place it can be asked for, in words, for whoever doesn't find them by looking along the coast. Places further in
## that they have been to lie under the beach they are reached from, the one it is stopped at too.
func choose() -> void:
	if busy or not seated or going() != "":
		return
	game.sound.play("tap")
	if can_map():
		open_map()
		return
	game.hud.hush()
	var parts := []
	var here := [place()] if not _known_behind(place()).is_empty() and game.ashore.can_go() else []
	for p: String in here + game.sim.can_go():
		var called: String = game.content.name_of(p)
		parts.append(game.hud._answer(called if p != place() else (game.words.steps.right_here as String).format({"place": called}), _choose.bind(p)))
		var behind := _known_behind(p)
		if not behind.is_empty():
			parts.append(game.hud.further_in(behind.map(func(b: String) -> Array: return [game.content.name_of(b), _choose.bind(b)])))
	game.hud.open_list(game.hud._line((game.words.steps.where_to as String).format({"crab": game.crab_name()})), parts, game.hud.close)


## Only what they have found by themselves: what is still behind a beach is for them to come upon.
func _known_behind(landing: String) -> Array:
	return game.content.further(landing).filter(func(p: String) -> bool: return game.sim.been_to(p))


func _choose(to: String) -> void:
	game.hud.close()
	if seated:
		go_to_place(to)


## Once they are down on a beach: where they meant to go from there and what comes then, or nothing. Asked once.
func came_for() -> Array:
	var to := further
	var then := _then
	further = ""
	_then = Callable()
	return [to, then] if to != "" and game.content.landing_of(to) == place() else []


# --- Showing it a place -------------------------------------------------------------------------------------------


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## You point. It looks at the place, looks at you, and goes.
## `to` is where they are going from that beach, and `then` what comes once they stand there (go_to_place).
func _show(p: String, to := "", then := Callable()) -> void:
	var crab: CrabModel = game.crab
	busy = true
	_own_turn = false
	further = to
	_then = then
	var run := _run
	game.hud.hush()
	_sweep = 0.0
	var by: String = p if p == place() else game.content.way_to(place(), p)  # Further along the coast it still sets out for the next place.
	pointing = by
	game.person.action = "point"
	game.sound.play("tap")
	game.view.turn += wrapf(bearing(by) - game.view.turn, -PI, PI) * 0.55
	_tuck = 0.0
	await _wait(0.35)
	if run != _run:
		return
	crab.look_at_point(spot(by, 14.0), 1.5)
	if p != place():
		crab.lean = clampf(bearing(by), -0.42, 0.42)
	await _wait(0.8)
	if run != _run:
		return
	_face_it(0.6)  # The view comes round to its face, so the answer is seen and not only read.
	crab.look_at_point(game.view.global_position, 1.0)
	await _wait(0.7)
	if run != _run:
		return
	if seated and going() == "":  # It may have set off by itself in the meantime.
		await _answer(p, run)
		if run != _run:
			return
	pointing = ""
	facing_it = false
	game.person.action = "sit"
	untouched = 0.0
	busy = false


## Its face and a raised claw are in the picture from here, whichever way the place is.
func _face_it(seconds: float) -> void:
	facing_it = true
	var to := 0.5  # Measured: the near eye and the whole raised claw are in the picture here.
	game.view.swing(to, seconds)


func _face_place(p: String, seconds: float) -> void:
	facing_it = false
	game.view.swing(bearing(p), seconds)


func _answer(p: String, run: int) -> void:
	var crab: CrabModel = game.crab
	var who: String = game.sentence_name()
	var now: float = game.clock.now()
	if p == place():
		game.sim.ask_to_stay(now)
		crab.look_at_point(game.view.global_position, 2.6)
		game.sound.effect("crab", 0.9, 1.0)
		crab.happy = 3.0
		_tuck = 0.6
		game.hud.say("%s tucks its legs in. It is happy to stay another day." % who, 4.5)
		await _wait(1.6)
		return
	crab.look_at_point(game.view.global_position, 1.4)  # Its eyes stay on you until the claw is down.
	game.sound.effect("crab", 1.0, 1.0)
	await _stamp(run)
	if run != _run:
		return
	var by: String = game.content.way_to(place(), p)
	crab.look_at_point(spot(by, 14.0), 4.0)
	_face_place(by, 1.2)
	if not game.sim.been_to(place()):  # Nobody means to leave a place unseen.
		game.hud.open_choice((game.words.steps.unseen as String).format({"place": game.content.place_in(place())}), [
			[game.words.steps.set_off, func() -> void:
				game.hud.close()
				if going() != "":
					return
				busy = true
				_run += 1
				var mine := _run
				await _off(mine, p)
				if mine == _run:
					busy = false],
			[game.words.steps.look_first, func() -> void:
				game.hud.close()
				game.ashore.go_down()]], game.hud.close)
	else:
		await _off(run, p)


## It gets up and goes.
func _off(run: int, p: String) -> void:
	if not game.sim.go_to(p, game.clock.now()):
		return
	await _wait(0.5)
	if run != _run:
		return
	create_tween().tween_property(game.crab, "rise", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	game.shake(0.6)
	await _wait(0.9)
	if run != _run:
		return
	game.view.turn = wrapf(game.view.turn, -PI, PI)
	game.sim.set_off(game.clock.now())


## One claw up and down. Yes.
func _stamp(run: int) -> void:
	game.crab.tap_side = 0 if facing_it else 1 if wrapf(game.view.turn, -PI, PI) > 0.45 else 0  # The one you can see.
	var t := create_tween()
	t.tween_property(game.crab, "tap_claw", 1.0, 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_interval(0.3)
	t.tween_property(game.crab, "tap_claw", 0.0, 0.16).set_ease(Tween.EASE_IN)
	await _wait(0.8)
	if run != _run:
		return
	game.sound.play("rumble")
	game.knock(1.0)


func arrived() -> void:
	announced = place()
	game.crab.rise = 0.0
	if seated:
		untouched = 0.6
		_settle = 0.0 if _own_turn else 5.0
	_own_turn = _own_turn and further != ""  # Until the last stop they asked for.
