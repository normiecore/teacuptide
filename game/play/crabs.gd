class_name CrabPlay
extends Node
## What the player does with the small crabs: meeting one on a beach, petting, carrying and feeding those at home, putting
## out a bigger shell and watching them move house, and opening the book. The rules are in core/crabs.gd, how they behave
## by themselves is in world/small_crabs.gd, and the book is ui/crab_book.gd.

const BAR := [7, 11, 14, 11, 16, 14]  ## All the music-box crab remembers.
const OWN_ANSWER := {"teacup": "tip", "stargazer": "point", "reed": "proud", "thimble": "proud", "fernlet": "sway", "musicbox": "play",
	"bottle": "glint", "thistle": "back", "little_giant": "copy", "mudpie": "dig"}  ## What some do besides, once they know you.
const BETWEEN := 25.0  ## Seconds of quiet before a second line moves house in one visit. It takes over the picture.
const CALM := 1.2
const PLACES := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]

var game: Node
var rules: Crabs:
	get: return game.sim.crabs
var at_home: SmallCrabs
var ashore: SmallCrabs
var shell: Node3D  ## The one on this beach that is not empty.
var spare: Node3D  ## A bigger one lying empty.
var book: CrabBook
var _shell_tile := Vector2i(-99, 0)
var _spare_tile := Vector2i(-99, 0)
var _here: Dictionary = {}  ## Who is waiting.
var _where := ""  ## The place they count as living at: this beach, or the iceberg aground beside it.
var _on_beach: Shore
var _part: Shore  ## The part of it the player is in, or the place further in. The shells above are the ones lying here.
var _others := {}  ## What lies in the parts they are not in: Shore to [who, shell, its tile, spare, its tile].
var _scene := false  ## Somebody is coming out, or moving house.
var _run := 0
var _hurry := false
var _pressed: SmallCrabs.Pal
var _pressed_for := 0.0
var _tick := 0.0
var _named := {}  ## Tiles with an animal that has a name on. They stay a while, so once a second is often enough to ask.
var _moved_on := -1  ## The visit in which a line last moved house, and the home it was in.
var _moved_at := {}
var _calm := 0.0
var _greeted := {}  ## Who has been introduced since the game was opened.
var _was_out := false
var _notes := []  ## Still to be played: [in how many seconds, semitones, loudness].
var _stars: Array[MeshInstance3D] = []
var _star_t := 9.0
var _star_at := Vector3.ZERO
var moving := CrabMoving.new(self)  ## When they change shells in a line.
var helping := CrabHelping.new(self)  ## When they water, and bring things home.
var meeting := CrabMeeting.new(self)  ## When one comes out of a shell on a beach.
var settled := CrabSettled.new(self)  ## The one on a beach who used to live at home.
var _chosen: Callable  ## Who hears which one goes back, while the book asks that.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	for i in 7:
		var star := Shore._star()
		game.add_child(star)
		_stars.append(star)


## Tiles with one of them on, for Nipper to go round.
func tiles() -> Dictionary:
	var group := ashore if game.shore else at_home
	return group.tiles() if group and is_instance_valid(group) else {}


## A scene is playing that nothing else should talk over.
func busy() -> bool:
	return _scene


func say(what: String, fill := {}) -> String:
	return (game.words.small_crabs[what] as String).format(fill)


func sentence(text: String) -> String:
	return Sayings.capital(text)


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_play_notes(dt)
	_animate_stars(dt)
	if not game.sim.seen("water"):
		return
	_find_ground()
	_learn_shapes()
	_tick -= dt
	if _tick <= 0.0:
		_tick = 1.0
		_every_second()
	var walker: Walker = game.walker
	var on_beach: bool = game.shore != null
	var here := {"person": game.person.position, "tile": walker.tile, "ahead": walker.way_ahead(), "walking": walker.is_walking(),
		"action": game.person.action, "seated": game.person.action in PersonModel.SEATS, "light": game.light_now(),
		"crab_moving": game.crab_is_moving(), "drowsy": game.crab.drowsy, "music": game.sound.tune_playing(),
		"taken": game.nipper.tiles().merged(game.nipper._crablets()).merged(game.tides.pelican_tile()).merged(_named), "named": _named,
		"stood": game.nipper.tiles(false).merged(game.nipper._crablets()).merged(game.tides.pelican_tile()), "nipper": game.nipper.place(), "roam": game.mode != game.Mode.MOVING and not _scene}
	for group: SmallCrabs in [at_home, ashore]:
		if group:
			group.still = game.view.still
	if at_home:
		var away := here
		if on_beach or game.mode == game.Mode.MOVING:
			away = here.merged({"person": Vector3(99, 0, 99), "tile": Vector2i(-99, 0), "ahead": {}, "walking": false, "action": "", "seated": false,
				"taken": {}, "stood": {}, "named": {}, "nipper": {}, "roam": false}, true)
		at_home.step(game.time(), dt, away)
		helping.step(dt)
	if ashore:
		ashore.step(game.time(), dt, here if on_beach else here.merged({"roam": false, "ahead": {}, "nipper": {}, "stood": {}, "named": {}}, true))
	settled.step(dt)
	_rock(dt)
	if _pressed and game.hud.is_open():  # What has just opened hears of that finger now, and not the garden.
		unpress()
	if _pressed:
		_pressed_for += dt
		if _pressed_for > Hands.HOLD:
			_lift(_pressed)
	if not on_beach and _was_out and game.mode == game.Mode.HOME:
		_was_out = false
		_come_home()
	elif on_beach:
		_was_out = true


## Keeps up with which home and beach there are. Both are rebuilt or left behind by others.
func _find_ground() -> void:
	if at_home == null or not is_instance_valid(at_home) or at_home.home != game.home:
		at_home = SmallCrabs.new()
		game.home.add_child(at_home)
		at_home.build(game.look, rules, game.home.tile_middle, game.open_at_home, _way_home, game.home)
		at_home.rung = _rung
		at_home.clothes = worn_by
		at_home.games = CrabGames.new(at_home)
		_greeted.clear()
		_show_home()
	var beach: Shore = game.ashore.land() if game.shore or game.mode == game.Mode.MOVING and not game.together.away.on() else null
	if beach != _on_beach:
		if _scene and _on_beach == null:  # Off ashore while they were moving house. They start afresh from what the rules say.
			cancel()
		_leave_beach()
		if beach and game.take_turn():
			_dress_beach(beach)
	if _part and not _scene and game.ashore.part() and game.ashore.part() != _part:
		_turn_to(game.ashore.part())
	if ashore and game.shore and ashore.pals.is_empty() and not _scene and not game.sim.crabs.companion().is_empty() and not _shown_companion:
		_shown_companion = true
		var c := rules.companion()
		var p := ashore.add(c, ashore.free_near(game.walker.tile, null, 1))
		p.node.position = game.person.position + Vector3(0, 0.6, 0)
		ashore.hop_to(p, game.shore.at(p.tile), 0.5)
		rules.be_kind(c, game.clock.now())  # Going for a walk together.
		_show_home()


var _shown_companion := false
var _to_learn: Array[Mesh] = []
var _shapes := {}  ## Mesh to TriangleMesh, for what stands near the shells of this beach. Let go of on leaving it.


func _way_home(from: Vector2i, ends: Dictionary, avoid: Dictionary) -> Array[Vector2i]:
	return game.walker.find_path(from, ends, avoid)


## Round the shells that wait on the beach, or whoever comes along would stop in front of one for good.
func _way_ashore(from: Vector2i, ends: Dictionary, avoid: Dictionary) -> Array[Vector2i]:
	return game.walker.find_path(from, ends, avoid.merged({_shell_tile: true, _spare_tile: true}))


func _show_home() -> void:
	at_home.flower = _flower()
	var away := _walking_with()
	at_home.show_these(rules.out().filter(func(c: Dictionary) -> bool: return int(c.uid) != away and int(c.uid) not in game.rack.away()) + game.together.visiting_crabs(), Vector2i(3, 4))


## What one of ours has on. A friend's phone says what theirs wears.
func worn_by(c: Dictionary) -> Dictionary:
	return c.get("worn", {}) if c.has("by") else Wardrobe.on(game.sim, key(c))


## What it is called where clothes are kept.
static func key(c: Dictionary) -> String:
	return "crab:%d" % int(c.uid)


func _walking_with() -> int:
	return int(ashore.pals[0].c.uid) if ashore and is_instance_valid(ashore) and not ashore.pals.is_empty() else -1


## The colour of whatever flowers most at home, for the garden crab.
func _flower() -> Color:
	var count := {}
	var best := ""
	for plant: Dictionary in game.sim.state.home.plants:
		count[plant.id] = int(count.get(plant.id, 0)) + 1
		if best == "" or count[plant.id] > count[best]:
			best = plant.id
	return Color({"moonflower": "f6f0ff", "pigface": "dc5fa4", "morning_glory": "9a6fd0", "sea_spinach": "cfe39a", "taro": "e8c25a", "ginger": "d8405e"}.get(best, "f3a0b4"))


func _every_second() -> void:
	_named = game.whereabouts.tiles()
	if at_home and game.shore == null and not _scene:
		_show_home()
	if _on_beach:
		for p in ashore.pals:
			ashore._dress(p)
	var still: bool = game.mode == game.Mode.HOME and not game.hud.is_open() and not game.hud.cloth.open and not game.build.on and not game.hands.busy() \
			and not game.chores.busy() and not game.walker.is_walking() and game._close_for <= 0.0 and not _scene and not game.travel.seated
	_calm = _calm + 1.0 if still else 0.0
	if _calm < CALM:
		return
	var ready := rules.ready_shell(game.clock.now())
	if ready >= 0 and game.home.things.has(ready) and _calm >= CALM + (BETWEEN if _moved_on == int(game.sim.state.visit.number) and is_same(_moved_at, game.sim.state) else 0.0):
		_moved_on = int(game.sim.state.visit.number)
		_moved_at = game.sim.state
		move_house(ready)
		return
	if not rules.found.is_empty() and _calm > 3.0 and game.nipper.has_been_quiet():
		var who := rules.by_uid(rules.found.uid)
		var p := at_home.find_pal(int(rules.found.uid))
		if p == null:
			rules.found = {}
		elif not p.held and p.perch.is_empty() and at_home.games.game == "" and helping.works.is_empty():  # Or it keeps until then.
			p.path.clear()
			at_home.set_pose(p, "admire", 5.0)
			at_home.face_us(p)
			sparkle(p.node.global_position)
			game.nipper.sometime(say("kept", {"name": sentence(rules.name_of(who)), "thing": game.words.small_crabs.kept_things[rules.found.what]}))
			rules.found = {}


# --- Tunes and stars ----------------------------------------------------------------------------------------------


func tune(notes: Array, gap := 0.16, loud := 0.6) -> void:
	for i in notes.size():
		_notes.append([i * gap, notes[i], loud])


func _play_notes(dt: float) -> void:
	for n: Array in _notes.duplicate():
		n[0] -= dt
		if n[0] <= 0.0:
			game.sound.effect("note", pow(2.0, n[1] / 12.0), n[2])
			_notes.erase(n)


func _rung(p: SmallCrabs.Pal, _what: String) -> void:
	if game.screen_gap(p.middle(), Vector2(195, 400)) < 420.0:
		tune(BAR, 0.24, 0.22)
		game.caption("tune", {"name": sentence(rules.name_of(p.c))})


func sparkle(at: Vector3) -> void:
	_star_t = 0.0
	_star_at = at


func _animate_stars(dt: float) -> void:
	if _star_t >= 1.6:
		return
	_star_t += dt
	for i in _stars.size():
		var k := (_star_t - i * 0.09) / 0.9
		_stars[i].visible = k > 0.0 and k < 1.0
		var a := i * 2.4 + _star_t
		_stars[i].global_position = _star_at + Vector3(cos(a) * (0.35 + 0.35 * k), 0.25 + 0.7 * k + 0.1 * (i % 3), sin(a) * (0.35 + 0.35 * k))
		_stars[i].scale = Vector3.ONE * maxf(0.01, 0.55 * sin(clampf(k, 0.0, 1.0) * PI))


# --- The beach ----------------------------------------------------------------------------------------------------


func _leave_beach() -> void:
	_run += 1
	for node: Node in [ashore, shell, spare] + _others.values().map(func(o: Array) -> Node: return o[1]) + _others.values().map(func(o: Array) -> Node: return o[3]):
		if node and is_instance_valid(node):
			node.queue_free()
	settled.leave()
	_others.clear()
	_part = null
	ashore = null
	shell = null
	spare = null
	_on_beach = null
	_to_learn.clear()
	_shapes.clear()
	_shown_companion = false
	_scene = false


func _dress_beach(beach: Shore) -> void:
	_on_beach = beach
	ashore = SmallCrabs.new()
	beach.add_child(ashore)
	ashore.build(game.look, rules, beach.at, _open_ashore, _way_ashore)
	ashore.rung = _rung
	ashore.clothes = worn_by
	if rules.abroad.is_empty():  # The day's new one is where they land, before it is anywhere further in.
		rules.waiting_at(beach.place, game.clock.now(), game.light_now())
	for part in beach.parts():
		if part != beach and rules.abroad.is_empty():
			_lay(part)
			_others[part] = [_here, shell, _shell_tile, spare, _spare_tile, _where]
	_lay(beach)
	settled.lay(beach)


## Makes the shells lying in one part of the beach the ones that are rocking, looked for and met.
func _turn_to(part: Shore) -> void:
	if part == _part or not _others.has(part):  # A friend's crab may have come to another beach a moment ago.
		return
	if shell:
		(shell.get_node("star") as Node3D).visible = false
	_others[_part] = [_here, shell, _shell_tile, spare, _spare_tile, _where]
	var there: Array = _others[part]
	_others.erase(part)
	_part = part
	_here = there[0]
	shell = there[1]
	_shell_tile = there[2]
	spare = there[3]
	_spare_tile = there[4]
	_where = there[5]


## Puts out whoever is waiting in one part, and any empty shell.
func _lay(beach: Shore) -> void:
	_part = beach
	shell = null
	spare = null
	_where = rules.abroad.key if not rules.abroad.is_empty() else "iceberg" if beach.berg and (rules.earned_at("iceberg") != "" or rules.still_waits("iceberg")) else beach.place
	_here = rules.waiting_at(_where, game.clock.now(), game.light_now())
	_shell_tile = Vector2i(-99, 0)
	_spare_tile = Vector2i(-99, 0)
	var spots := shell_spots(beach, int(_here.from_utc))
	if _where == "iceberg":
		_put_shell(Iceberg.SHELL)
	elif not spots.is_empty():
		_put_shell(spots[0])
	if _here.get("shell", "") != "" and spots.size() > 1:
		_spare_tile = spots[1]
		spare = Node3D.new()
		beach.add_child(spare)
		spare.position = beach.at(_spare_tile)
		spare.rotation.y = randf() * TAU
		spare.set_meta("place", _where)  # Who waits here may change while it lies there.
		game.look.put_mesh(ObjectModels.get_mesh(_here.shell), spare)
		Contact.under(spare, Vector2(0.42, 0.42), 0.75)


## The shell of whoever is waiting, on this tile.
func _put_shell(tile: Vector2i) -> void:
	if _here.kind == "" or not SmallCrabModels.has(_here.kind):
		return
	_shell_tile = tile
	shell = Node3D.new()
	_on_beach.add_child(shell)
	shell.position = _on_beach.at(_shell_tile)
	shell.rotation.y = randf() * TAU
	var turns := Node3D.new()
	turns.name = "shell"
	shell.add_child(turns)
	var mesh: MeshInstance3D = game.look.put_mesh(SmallCrabModels.get_mesh(_here.kind, "little", "", int(_here.glaze), "shell"), turns)
	mesh.transform = SmallCrabFigure.shut_shell("little")
	Gather.edge(mesh, game.look)  # Some are the colour of the sand they lie on.
	Contact.under(shell, Vector2(0.28, 0.26), 0.75)
	var star := Shore._star()
	shell.add_child(star)


## Somebody has just sat on the iceberg, warm. Whoever lives there comes to see, at once.
func someone_on_the_ice() -> void:
	rules.saw("iceberg_warm")
	if _on_beach == null or _on_beach.berg == null or _scene or _where == "iceberg" or rules.earned_at("iceberg") == "":
		return
	if shell and is_instance_valid(shell):
		shell.queue_free()  # That one is still there next time.
	shell = null
	_where = "iceberg"
	_here = rules.waiting_at(_where, game.clock.now(), game.light_now())
	_put_shell(Iceberg.SHELL)
	if shell:
		shell.scale = Vector3.ONE * 0.01
		shell.create_tween().tween_property(shell, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		sparkle(shell.global_position)


## Where one crab's shell and an empty one lie, on the beach being looked at.
func lying_at() -> Array:
	return [_shell_tile, _spare_tile].filter(func(t: Vector2i) -> bool: return t.x > -90)


## Free tiles near where you step ashore that can be walked to, with nothing else on them and none under the big crab's
## claws (they rest over the sand level with the entry and beyond): those close by, then those further along. `climb` is
## the highest step on the way, and `far` how many there may be. With somebody standing on the only easy way up, it looks
## over a higher one and further in.
static func free_spots(beach: Shore, climb := 0.4, far := 9) -> Array:
	var taken := {}
	for p: Array in Shore.SPOTS[beach.place].pickups:
		taken[Vector2i(p[0], p[1]) + beach._origin] = true
	for t: Array in Shore.OUT_OF_SIGHT.get(beach.place, []):
		taken[Vector2i(t[0], t[1]) + beach._origin] = true
	for what: String in Shore.SPOTS[beach.place]:
		if what != "pickups":
			var near := 0 if ["prints_", "vane_", "patch_"].any(what.begins_with) else 1  # Marks in the sand, where to stand by a pole, and what grows there.
			for x in range(-near, near + 1):
				for y in range(-near, near + 1):
					taken[beach.spot(what) + Vector2i(x, y)] = true
	var entry := beach.spot("entry")
	# Outwards from the entry, one step at a time, the way a person would walk.
	var steps := {entry: 0}
	var queue: Array[Vector2i] = [entry]
	var out := []
	var further := []
	var open := {}  # Each tile is asked about by all its neighbours.
	var can_walk := func(t: Vector2i) -> bool:
		if not open.has(t):
			open[t] = beach.can_walk(t)
		return open[t]
	while not queue.is_empty():
		var here: Vector2i = queue.pop_front()
		if steps[here] >= far:  # Nothing beyond is wanted.
			break
		for d in PLACES:
			var t: Vector2i = here + d
			if steps.has(t) or not can_walk.call(t) or absf(beach.at(t).y - beach.at(here).y) > climb:
				continue
			steps[t] = steps[here] + 1
			queue.append(t)
			if steps[t] >= 3 and steps[t] <= far and t.y < entry.y and not taken.has(t) and not Iceberg.has(t) and PLACES.all(func(e: Vector2i) -> bool: return can_walk.call(t + e)):
				(out if steps[t] <= 5 else further).append(t)
	if out.is_empty() and further.is_empty() and climb < 0.6:
		return free_spots(beach, 0.6, 14)
	return [out, further]


## Two of those, one for each shell, that stay the same until somebody new moves in.
static func shell_spots(beach: Shore, seed_value: int) -> Array:
	var free := free_spots(beach)
	var out: Array = free[0]
	if out.size() < 4:
		out.append_array(free[1])
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s %d" % [beach.place, seed_value])
	for i in range(out.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var was: Vector2i = out[i]
		out[i] = out[j]
		out[j] = was
	if not out.is_empty():  # The second is not beside the first.
		var first: Vector2i = out[0]
		var other := out.filter(func(t: Vector2i) -> bool: return (t - first).length_squared() > 5)
		return [first] + other.slice(0, 1)
	return out


func _open_ashore(tile: Vector2i) -> bool:
	return _on_beach.can_walk(tile) and tile != _shell_tile and tile != _spare_tile and tile != settled.tile \
			and not _others.values().any(func(o: Array) -> bool: return tile in [o[2], o[4]])


## It rocks now and then, as if someone inside were turning over, and catches the light.
func _rock(_dt: float) -> void:
	if shell == null or _scene:
		return
	var t: float = game.time()
	var mesh: Node3D = shell.get_node("shell")
	var wake := fposmod(t, 3.4)
	var k := sin(wake * 15.0) * 0.16 * maxf(0.0, 1.0 - wake / 0.9)
	var meant: bool = game.nipper.idea.get("id", "") == "shell" and game.ideas_on  # Being talked about, it gives itself away: two small hops.
	mesh.rotation = Vector3(k * 0.6, 0, k) * (1.8 if meant else 1.0)
	mesh.position.y = 0.14 * absf(sin(wake * 9.0)) * float(wake < 0.7) if meant else 0.0
	var star: MeshInstance3D = shell.get_node("star")
	var s := (wake - 1.1) / 0.85
	star.visible = s > 0.0 and s < 1.0 and not game.close.has_view()
	if meant and not game.close.has_view():
		game.nipper.shine(star)
	elif star.visible:
		star.scale = Vector3.ONE * maxf(0.01, sin(s * PI))


## Where somebody is waiting to be found, for Nipper.
func waiting_tile() -> Vector2i:
	return _shell_tile


## While somebody is being met, a touch only moves that along. Returns whether it did.
func hurry() -> bool:
	_hurry = _hurry or _scene
	return _scene


## How far a touch on the beach is from the nearest of these, or INF.
func gap_ashore(at: Vector2) -> float:
	if ashore == null:
		return INF
	var best: float = game.REACH * 1.15
	for nodes: Array in _others.values() + [[_here, shell, _shell_tile, spare]]:
		for node: Node3D in [nodes[1], nodes[3]]:
			if node and node.is_visible_in_tree():
				best = minf(best, game.screen_gap(node.global_position + Vector3(0, 0.16, 0), at))
	var p := _pal_at(at, minf(best, 34.0))
	if p:
		return game.screen_gap(p.middle(), at)
	return best if best < game.REACH * 1.15 else INF


## Whether a touch on the beach was for one of these.
func tap_ashore(at: Vector2) -> bool:
	if hurry():
		return true
	if ashore == null:
		return false
	var best: float = game.REACH * 1.15
	var to := Vector2i(-99, 0)
	var then: Callable
	var where: Shore
	var lying := _others.duplicate()
	lying[_part] = [_here, shell, _shell_tile, spare, _spare_tile]
	for part: Shore in lying:
		for i: int in [1, 3]:
			var node: Node3D = lying[part][i]
			if node:
				var gap: float = game.screen_gap(node.global_position + Vector3(0, 0.16, 0), at)
				if gap < best:
					best = gap
					where = part
					to = lying[part][i + 1]
					then = _meet if i == 1 else _take_shell
	# Something lying nearer to the finger goes before any of them.
	var lying_near := INF
	for part in _on_beach.parts():
		for node in part.pickup_nodes:
			if node.visible:
				lying_near = minf(lying_near, game.screen_gap(node.global_position + Vector3(0, 0.15, 0), at))
		for id: String in part.patches:  # Nor may a shell behind a wild plant take the touches meant for what it bears.
			if part.patches[id].gift.visible:
				lying_near = minf(lying_near, game.screen_gap(part.patch_middle(id), at))
		for who: String in part.people:  # Nor one beside somebody the touch on them.
			if part.people[who].visible:
				lying_near = minf(lying_near, game.screen_gap(part.people[who].global_position + Vector3(0, 0.8, 0), at))
	lying_near = minf(lying_near, minf(minf(game.tides.gap(at), minf(game.sea_lumps.gap(at), game.plate_finds.gap(at))), game.whereabouts.gap(at)))
	var p := _pal_at(at, minf(minf(best, 34.0), lying_near))
	if p:
		pet(p)
		return true
	if where == null or lying_near < best:
		return false
	game.sound.play("tap")
	game.walker.go([to] as Array[Vector2i], true, func() -> void:
		_turn_to(where)  # It may lie just past where one part ends and the next begins.
		then.call())
	return true


func _take_shell() -> void:
	if spare == null:
		return
	var id := rules.take_shell(spare.get_meta("place"))
	if id == "":
		return
	var node := spare
	spare = null
	_spare_tile = Vector2i(-99, 0)
	game.person.action = "pick"
	var here: int = game.homes
	await _wait(0.45)
	if here != game.homes or not is_instance_valid(node):
		if is_instance_valid(node):
			node.queue_free()
		return
	if game.person.action == "pick":
		game.person.action = ""
	game.sound.play("pick")
	game.into_satchel(node, node.queue_free)
	game.hud.say(say("found_" + id), 5.0)


# --- Company at home ----------------------------------------------------------------------------------------------


func _pal_at(at: Vector2, within := 28.0) -> SmallCrabs.Pal:
	var group := ashore if game.shore else at_home
	var best: SmallCrabs.Pal = null
	if group and is_instance_valid(group):
		for p in group.pals:
			var gap: float = game.screen_gap(p.middle(), at)
			if gap < within and p.node.visible and (game.shore or not game.hands.hides(p.middle()) and not game.home.covers(game.view.global_position, p.middle())):
				within = gap
				best = p
	return best


## Whether one of them is nearer to a touch than this many points.
func is_touched(at: Vector2, within: float) -> bool:
	return _pal_at(at, within) != null


## Whether a finger is on one of them, claws and all, and not on the ground beside it.
func is_on_one(at: Vector2) -> bool:
	return _pal_at(at, _wide_at(at, 30.0)) != null


## How far the nearest of them reaches from its middle on the screen, in points, up to `most`.
func _wide_at(at: Vector2, most: float) -> float:
	var near := _pal_at(at, most)
	if near == null:
		return most
	var side: Vector3 = game.view.global_basis.x * WIDE * near.size()
	return clampf(game.view.unproject_position(near.middle()).distance_to(game.view.unproject_position(near.middle() + side)), LEAST, most)


const WIDE := 0.30  ## Metres from the middle of a crab to its claws, for one of full size,
const LEAST := 16.0  ## and how near in points a touch may always be, however far off it is.


## Whether a touch at home was for one of them. `thing` is what else is under the finger.
func tap_home(at: Vector2, thing: Dictionary) -> bool:
	if _scene:
		_hurry = true
		return true
	var within := 30.0
	if thing.is_empty():  # Ground all round it. Only a touch on the crab itself is for the crab, or nobody could walk past a few of them.
		within = _wide_at(at, within)
	if not thing.is_empty() and game.home.things.has(int(thing.uid)):
		within = minf(within, game.screen_gap(game.home.things[int(thing.uid)].global_position + Vector3(0, 0.25, 0), at))
	var p := _pal_at(at, within)
	if p == null:
		return false
	pet(p)
	return true


## It knows at once. If you are near enough you crouch down to it as well.
func pet(p: SmallCrabs.Pal) -> void:
	var c := p.c
	if int(c.uid) < 0:
		return
	if c.has("by"):  # A friend's.
		game.together.pet_visitor(p)
		return
	if helping.touch(p):
		return
	var group: SmallCrabs = game.housemates.crabs if game.rooms.on() else game.rack.crab if int(c.uid) in game.rack.away() else (ashore if game.shore else at_home)
	var first: bool = c.get("extra_day", "") != Crabs.day_of(game.clock.now())
	rules.be_kind(c, game.clock.now())
	if group == at_home:
		game.together.petted(p)
	if group.games:
		group.games.leave(p)
	p.path.clear()
	p.next = {}
	p.squash = 1.0
	if not game.close.is_on() or game.close.node != p.node:
		var lines := _words_of(p)
		game.close.talk(p.node, sentence(rules.name_of(c)), lines, Callable(), {"who": "crab:%d" % int(c.uid), "view": false, "ended": func() -> void: p.stay = false,
			"again": func() -> String:
				if is_instance_valid(p.node):
					pet(p)
				return _words_of(p)[-1]})
	p.stay = game.close.is_on()
	group.face_us(p)
	_answer(group, p, first)
	game.arrange.beside_somebody(p.node, key(c), key(c))
	game.buzz(0.2)
	game.sound.effect("chirp", 0.85 + 0.5 * fposmod(hash(c.kind) * 0.618, 1.0), 0.8)
	match c.kind:
		"bell": tune([24], 0.1, 0.5)
		"musicbox": tune(BAR, 0.22, 0.4)
	var person: PersonModel = game.person
	if person.action == "" and not game.walker.is_walking() and p.perch.is_empty() and p.node.position.distance_to(person.position) < 1.7:
		game.walker._turn_to(p.node.position, 1.0)
		person.action = "pat"
		person.strike = 1.0
		var errand: int = game.walker.errand
		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			if person.action == "pat" and errand == game.walker.errand and not _scene:
				person.action = "")


## What there is to say about it now. `says` in the data is what it says itself, one after another.
func _words_of(p: SmallCrabs.Pal) -> Array:
	var c := p.c
	var uid := int(c.uid)
	var kind: Dictionary = rules.kinds[c.kind]
	var times: int = _greeted.get(uid, 0)
	_greeted[uid] = times + 1
	var says: Array = kind.get("says", [])
	var out := []
	if times == 0:
		out.append(Sayings.TOLD + (say("called", {"name": c.name, "kind": Content.a(kind.name)}).trim_suffix(".") + ". " if c.name != "" else "") + kind.habit)
	elif says.is_empty() or times % 2 == 0:
		if int(c.for_uid) >= 0:
			out.append(Sayings.TOLD + say("chosen", {"name": sentence(rules.name_of(c)), "when": _when(c.ready_utc)}))
		elif rules.wants_shell(c):
			out.append(Sayings.TOLD + say("wants", {"name": sentence(rules.name_of(c))}))
		elif says.is_empty():
			out.append(Sayings.TOLD + (kind.habit if times % 2 == 0 else kind.look))
	if not says.is_empty():
		out.append(says[times % says.size()])
	return out


## What it does when it is touched depends on its kind and on how well it knows you: it hides, peeps out, leans into the
## finger, or comes and puts its claws up on your shoe.
func _answer(group: SmallCrabs, p: SmallCrabs.Pal, first: bool) -> void:
	var close := rules.closeness(p.c)
	match CrabWays.ease(p.c.kind, close):
		0: group.act(p, [["hide", 1.5], ["peep", 2.8], ["shy", 1.8], ["", 2.0]])
		1: group.act(p, [["peep", 1.3], ["shy", 1.4], ["peer", 2.6], ["", 1.5]])
		2:
			group.act(p, [["finger", 2.6], ["", 2.0]] if p.c.kind not in OWN_ANSWER else [["finger", 1.4], [OWN_ANSWER[p.c.kind], 2.6]])
			get_tree().create_timer(1.8).timeout.connect(_glad.bind(p, 1.3 if first else 0.0))
		3:
			var near: bool = p.perch.is_empty() and p.node.position.distance_to(game.person.position) < 7.0
			var last := ["come", 6.0] if near else [OWN_ANSWER.get(p.c.kind, "peer"), 3.0]
			group.act(p, [["finger", 2.0], ["", 1.2 if first else 0.1], last])
			if first:
				get_tree().create_timer(2.0).timeout.connect(_glad.bind(p, 1.1))


## It may have gone off to the nook meanwhile, or the home been closed.
func _glad(p: SmallCrabs.Pal, much: float) -> void:
	if is_instance_valid(p.node):
		p.joy = maxf(p.joy, much)


func _when(at: Variant) -> String:
	return Guide.in_words((float(at) - game.clock.now()) / 3600.0, game.clock.local_hour()) if at != null else "soon"


## The nook, and shells left lying about at home. True if it was one of those.
func touch_thing(thing: Dictionary) -> bool:
	match thing.id:
		Crabs.NOOK:
			game.home.pop(int(thing.uid), 0.10, false)
			open_book("mine")
			return true
		"shell_smooth", "shell_ridged":
			game.home.pop(int(thing.uid), 0.10, false)
			game.hands.touched(thing.id)
			var line := rules.line_for(int(thing.uid))
			if House.is_up(Sim.tile_of(thing)):
				game.hud.say(say("shell_up"), 5.0)
			elif game.rooms.on():
				game.hud.say(say("shell_indoors"), 5.0)
			elif line.is_empty():
				var change: bool = rules.out().any(rules.wants_shell)
				game.hud.say(say("shell_wait" if change else "shell_idle"), 5.0)
			else:
				game.hud.say(say("shell_one" if line.size() == 1 else "shell_line",
						{"name": sentence(rules.name_of(line[0])), "count": line.size(), "when": _when(line[0].ready_utc)}), 5.0)
			return true
	return false


## The bell rings once when you come home.
func _come_home() -> void:
	_show_home()
	for p in at_home.pals:
		if p.c.kind == "bell":
			await _wait(1.2)
			tune([24], 0.1, 0.55)
			if is_instance_valid(at_home) and p in at_home.pals:
				p.joy = 0.6
			return


## A bell has been rung, and all of ours that are out come to see. Returns how many.
func call_all() -> int:
	var n := 0
	if at_home == null or game.shore or _scene:
		return n
	for p in at_home.pals:
		if p.held or p.stay or p.c.has("by"):
			continue
		at_home.games.leave(p)
		at_home.come(p, {"for": 5.0, "pose": "peer"})
		at_home.look_at_person(p, 7.0)
		n += 1
	return n


# --- Lifting and feeding ------------------------------------------------------------------------------------------


## A finger has landed. True if it is on one of them.
func press(at: Vector2) -> bool:
	if _scene:  # Nothing is lifted meanwhile, least of all the shell they are all waiting for.
		return true
	if at_home == null or game.shore:
		return false
	var thing: Dictionary = game.hands.thing_at(at)
	var within := 28.0
	if not thing.is_empty() and game.home.things.has(int(thing.uid)):
		within = minf(within, game.screen_gap(game.home.things[int(thing.uid)].global_position + Vector3(0, 0.25, 0), at))
	_pressed = _pal_at(at, within)
	_pressed_for = 0.0
	if _pressed and _pressed.c.has("by"):  # A friend's crab is petted, not lifted.
		_pressed = null
		return true
	if _pressed:
		_pressed.stay = true
		_pressed.squash = 0.5
	return _pressed != null


func unpress() -> void:
	if _pressed:
		_pressed.stay = false
	_pressed = null


func _lift(p: SmallCrabs.Pal) -> void:
	unpress()
	game.forget_tap()
	at_home.games.leave(p)
	helping.leave(p)
	at_home.put_down(p)
	p.held = true
	p.path.clear()
	p.next = {}
	p.perch = {}
	p.hop = {}
	at_home.set_pose(p, "held", 99.0)
	game.hands.carrying = {"id": "crab", "how": "crab", "plant": false, "pal": p, "uid": -1}
	game.hud.hush()
	game.sound.effect("chirp", 1.3, 0.7)
	game.buzz(0.3)


## Called while one is in the hand.
func carry(job: Dictionary, dt: float) -> void:
	if job.has("line"):  # Pim, Bo, Dilly and Tuck, all at once.
		game.residents.carry(job, dt)
		return
	var p: SmallCrabs.Pal = job.pal
	if not is_instance_valid(p.node):
		game.hands.carrying = {}
		return
	var at: Vector3 = game.hands._point_over_ground(game.hands.finger - Vector2(0, Hands.ABOVE * 0.8))
	p.node.position = p.node.position.lerp(at + Vector3(0, 0.75, 0), 1.0 - exp(-dt * 13.0))
	job.at = at


func let_go(job: Dictionary) -> void:
	if job.has("line"):  # Pim, Bo, Dilly and Tuck, all at once.
		game.residents.let_go(job)
		return
	var p: SmallCrabs.Pal = job.pal
	if not is_instance_valid(p.node):
		return
	p.held = false
	at_home.set_pose(p, "", 4.0)
	var at: Vector3 = job.get("at", p.node.position)
	for item: Dictionary in game.sim.state.home.items:
		if item.id != Crabs.NOOK or not game.home.things.has(int(item.uid)):
			continue
		var nook: Node3D = game.home.things[int(item.uid)]
		# Held over it, or simply dropped on it as it looks on the screen.
		if nook.position.distance_to(at) < 0.75 or game.screen_gap(nook.global_position + Vector3(0, 0.3, 0), game.hands.finger - Vector2(0, Hands.ABOVE * 0.8)) < 36.0:
			rules.set_out(p.c, false)
			at_home.remove(p)
			game.home.pop(int(item.uid), 0.14)
			game.sound.effect("place", 1.2, 0.6)
			game.buzz(0.3)
			game.hud.say(say("rests", {"name": sentence(rules.name_of(p.c))}), 4.0)
			return
	var best := p.tile
	var least := INF
	for level: String in game.sim.state.home.terraces:
		for t: Vector2i in game.sim.tiles_of(level):
			var gap: float = game.home.tile_middle(t).distance_to(at)
			if gap < least and at_home.is_free(t, p):
				least = gap
				best = t
	p.tile = best
	at_home.hop_to(p, game.home.tile_middle(best), 0.12, 0.24)
	p.joy = 0.4
	rules.be_kind(p.c, game.clock.now())
	game.sound.effect("step", 1.3, 0.7)


## The finger was taken away, for a call or another home. It is back where it was picked up.
func put_back(job: Dictionary) -> void:
	if job.has("line"):  # Pim, Bo, Dilly and Tuck, all at once.
		game.residents.put_back(job)
		return
	var p: SmallCrabs.Pal = job.pal
	if not is_instance_valid(p.node):
		return
	p.held = false
	at_home.set_pose(p, "", 4.0)
	if not at_home.is_free(p.tile, p):
		p.tile = at_home.free_near(p.tile, p)
	at_home.hop_to(p, game.home.tile_middle(p.tile), 0.12, 0.24)


## Something picked was held out and let go here. True if one of them took it.
## One of ours that something is held over, or null.
func under(at: Vector2, finger: Vector2) -> SmallCrabs.Pal:
	if game.rooms.on() or at_home == null or game.shore:
		return null
	var p := _pal_at(at, 46.0)
	if p == null:
		p = _pal_at(finger, 40.0)
	return null if p == null or p.c.has("by") else p


func fed(plant_id: String, at: Vector2, finger: Vector2) -> bool:
	if game.rooms.on():  # Whoever came in is asked by play/housemates.gd.
		return false
	var p := under(at, finger)
	return p != null and feed(at_home, p, plant_id)


## How far one of ours is from where something was let go, or INF.
func gap_to(at: Vector2, finger: Vector2) -> float:
	var p := under(at, finger)
	return INF if p == null else minf(game.screen_gap(p.middle(), at), game.screen_gap(p.middle(), finger))


## Gives it to one of a group, here or in a house. False if it isn't for them.
func feed(group: SmallCrabs, p: SmallCrabs.Pal, plant_id: String) -> bool:
	if not rules.feed(p.c, plant_id, game.clock.now()):
		return false
	if group.games:
		group.games.leave(p)
	group.eat(p, PlantModels.gift(plant_id))
	p.joy = 1.0
	p.squash = 0.6
	group.face(p, game.person.position)
	game.sound.effect("chirp", 1.15, 0.8)
	game.munch(3, 1.5, 0.35)
	game.buzz(0.3)
	game.hud.say(say("eats_%d" % (randi() % 3), {"name": sentence(rules.name_of(p.c)), "gift": game.content.plants.get(plant_id, {}).get("gift", "flower")}), 4.0)
	return true


# --- Moving house -------------------------------------------------------------------------------------------------


## Two of the small crabs come to see what is being done at a tile in the garden. Returns them.
func come_and_look(tile: Vector2i, seconds: float) -> Array[SmallCrabs.Pal]:
	var out: Array[SmallCrabs.Pal] = []
	if at_home == null or not is_instance_valid(at_home) or game.rooms.on() or game.together.away.on():
		return out
	var near := at_home.pals.filter(func(p: SmallCrabs.Pal) -> bool: return not p.held and p.rides == null and p.perch.is_empty() and not p.c.has("by"))
	near.sort_custom(func(a: SmallCrabs.Pal, b: SmallCrabs.Pal) -> bool: return (a.tile - tile).length_squared() < (b.tile - tile).length_squared())
	for p: SmallCrabs.Pal in near.slice(0, 2):
		at_home.games.leave(p)
		if at_home.go(p, at_home.free_near(tile, p, 1), {"face": game.home.tile_middle(tile), "pose": "peer", "for": seconds}):
			out.append(p)
	return out


## Two of the others come over to see somebody grow.
func _watch(at: Vector3, tile: Vector2i, line: Array) -> void:
	var others := at_home.pals.filter(func(p: SmallCrabs.Pal) -> bool: return p not in line and not p.held and p.node.position.distance_to(at) < 6.0)
	for p: SmallCrabs.Pal in others.slice(0, 2):
		at_home.go(p, at_home.free_near(tile, p, 2), {"pose": "peer", "for": 9.0, "face": at})
		at_home.look_at_spot(p, at + Vector3(0, 0.3, 0), 14.0)


# --- Going back, and home again -----------------------------------------------------------------------------------


## The beach one goes back to, as words say it.
func beach_name(c: Dictionary) -> String:
	var at := rules.beach_of(c)
	return say("ice") if at == "iceberg" else game.content.place_in(at) if game.content.places.has(at) else CrabBook.FAR.get(at, "its beach")


## One that was along on this walk has gone back, so it walks along no more.
func walked_off(c: Dictionary) -> void:
	var p := ashore.find_pal(int(c.uid)) if ashore and is_instance_valid(ashore) else null
	if p:
		ashore.remove(p)
	if at_home and is_instance_valid(at_home) and game.shore == null:
		_show_home()


## One of those on the beaches is asked home. When there is no room, the book asks who goes instead. `then` hears whether it comes.
func ask_home(c: Dictionary, then := Callable()) -> void:
	if not rules.is_full():
		_comes_home(c, {}, then)
		return
	ask_who_goes(rules.name_of(c), func(goes: Dictionary) -> void:
		if goes.is_empty():
			if then.is_valid():
				then.call(false)
			return
		_comes_home(c, goes, then))


func _comes_home(c: Dictionary, instead: Dictionary, then: Callable) -> void:
	var came := rules.ask_home(c, instead)
	if not instead.is_empty():
		walked_off(instead)
	elif at_home and is_instance_valid(at_home) and game.shore == null:
		_show_home()
	game.save()
	if came:
		game.sound.effect("chirp", 1.1, 0.8)
		var words := {"name": sentence(rules.name_of(c))}
		if not instead.is_empty():
			words.merge({"other": rules.name_of(instead), "place": beach_name(instead)})
		if book == null:
			game.hud.say(say("asked" if instead.is_empty() else "asked_for", words), 5.0)
	if then.is_valid():
		then.call(came)


# --- The book -----------------------------------------------------------------------------------------------------


func open_book(page := "kinds") -> void:
	game.hud.close()
	game.sim.mark_seen("crab_book")
	game.sound.effect("page", 1.0, 0.8)
	book = CrabBook.new(self, page, game.hud._safe)
	game.hud.show_page(book)
	book.stand_among(game.satchel.shelf(), "book")


## Asks who goes back, to make room for somebody called `coming`. `then` hears who, or {} if the book was closed without.
func ask_who_goes(coming: String, then: Callable) -> void:
	open_book("mine")
	book.show_who_goes(coming)
	_chosen = then


## `goes` is who was chosen in the book.
func close_book(goes := {}) -> void:
	if book and is_instance_valid(book):
		book.queue_free()
	book = null
	game.hud.show_page(null)
	if at_home and game.shore == null:
		_show_home()
	if game.sim.dirty:
		game.save()
	if _chosen.is_valid():
		var then := _chosen
		_chosen = Callable()
		then.call(goes)


## Something else has happened, such as coming back after hours away.
func cancel() -> void:
	unpress()
	_run += 1
	if _scene:
		_scene = false
		game._close_for = 0.0
		game.view.zoom = 1.0
	close_book()
	if at_home and is_instance_valid(at_home):
		at_home.queue_free()
	at_home = null


# --- In play/crab_moving.gd -----------------------------------------------------------------------------------


func move_house(shell_uid: int) -> void:
	await moving.move_house(shell_uid)


func clear_view(middle: Vector3, way: Vector3) -> float:
	return moving.clear_view(middle, way)


func _tile_at(p: SmallCrabs.Pal) -> Vector2i:
	return moving._tile_at(p)


func looks_in(on: Vector2i) -> Vector2i:
	return moving.looks_in(on)


func _slide(p: SmallCrabs.Pal, to: Vector3, secs: float, high: float, run: int, by: Array[Vector3] = []) -> void:
	moving._slide(p, to, secs, high, run, by)


func _line_way(tile: Vector2i, n: int) -> Array[Vector2i]:
	return moving._line_way(tile, n)


# --- In play/crab_meeting.gd ----------------------------------------------------------------------------------


func _wait(seconds: float) -> void:
	await meeting._wait(seconds)


func _pause(seconds: float) -> void:
	await meeting._pause(seconds)


func _meet() -> void:
	await meeting._meet()


func _learn_shapes() -> void:
	meeting._learn_shapes()


func _hidden(at: Vector3, yaw: float, near: Array) -> int:
	return meeting._hidden(at, yaw, near)


func _bring(p: SmallCrabs.Pal, run: int) -> void:
	meeting._bring(p, run)
