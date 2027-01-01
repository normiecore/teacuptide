extends StoryPart
## The town on the hill: who is at the table in the square, slates carried up from the gate, three drafts of a letter, listening from
## the lane, a round of the houses, breakfast, and the cards that come afterwards. What is said is in data/story/jobs_beside_5.json,
## and where everybody stands in world/hill_story.gd.

const Things := preload("res://look/models/story/things_beside_5.gd")
const FIRST := "the_way_up"  ## The scene that takes the view, and the small one that plays where that can't be shown.
const SMALL := "ht_breakfast"
const IN_ARMS := Transform3D(Basis.IDENTITY, Vector3(0, 0.50, 0.38))
const REACHES := 1.9  ## Metres from the stack at which slates are put down on it.
const ROUND := [3, 4, 7]  ## The houses where somebody's things are, in the order she goes round them,
const BOARD := "hill_board"  ## Seen if it was planks that the player brought to the table.
const CARDS := 7
const MAIL := "hill_mail_%d"  ## Seen once a card has come, and the other once it has been taken out of its box.
const GOT := "hill_got_%d"
const NEAR_TABLE := {"keyholder": Vector2i(10, 11), "roofer": Vector2i(9, 11), "pianist": Vector2i(9, 13)}  ## Where they come to the table, on the grid of the town.
const TUNE := [0, 4, 7, 4, 5, 9, 7, 5, 4, 7, 12, 11, 9, 7, 5]  ## Wenna's four bars, without the last note.
const LOUD := [0.55, 0.30, 0.12]  ## From where the donkey stands first, and then farther off.
## Three tries at a letter. The line that has to go is always the second.
const DRAFTS := [["It's stopped raining.", "There's a bucket.", "The donkey's well."], ["I've been up to look.", "There's a small bucket.", "The donkey's well."], ["It's dry up there. It's very dry.", "There isn't a bucket, but there could be.", "The donkey's well."]]

signal _picked(which: int)

var carries := false  ## Ten slates are in the player's arms.
var _arms := Armful.new()
var _along: WalksAlong  ## Gus on the path, or Edie on her round.
var _diners: Array[WalksAlong] = []
var _his: Node3D  ## The ten in Gus's own arms.
var _said := {}  ## What has been said on the way this time.
var _landed: Node
var _shown := ""
var _drawn: Array[Node3D] = []
var _look_in := 0.0
var _open_now := []  ## Houses whose doors stand open at this moment.
var _touched := -1  ## The house whose door was just touched.

var _round: DotsRound
var _tam: TamsGoes


func _ready() -> void:
	_round = DotsRound.new(game, self)
	_tam = TamsGoes.new(game, self)


## One of the four letters, at the door that was touched.
func post_it() -> bool:
	return await _round.post_it(game.story_play.spot)


func show_round() -> bool:
	return await _tam.show_round()


func up_the_hill() -> bool:
	return await _tam.up_the_hill()


func bread() -> bool:
	return await _tam.bread()


func pots() -> bool:
	return await _tam.pots()


func towels() -> bool:
	return await _tam.towels()


func where_to() -> bool:
	return await _tam.where_to()


func said(job: String) -> void:
	_round.said(job)


func step(dt: float) -> void:
	_round.step(dt)
	_tam.step(dt)
	if game.shore == null:
		if carries:
			_drop()
		_let_all_go()
		_landed = null
		return
	if carries:
		_arms.step(dt, game, game.person.action != "" or game.pastimes.is_on(), IN_ARMS, 1.0, Vector2(0.5, 0.0))
	if _along:
		_along.step(dt)
	for one: WalksAlong in _diners:
		if one.is_here():
			one.step(dt)
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.25
	var town := _part(Hill.TOWN)
	if town == null:
		return
	if game.shore != _landed:
		_landed = game.shore
		_comes_by()
	_lay_out(town)
	_first_seen()
	if carries:
		_on_the_way(town)


func arrives(place: String) -> void:
	if place == "washing_cove" and game.shore and game.shore.place == place and Hill.is_open(game.sim):
		_bring_up()
	if carries and place not in [Hill.PATH, "hill_terraces", Hill.TOWN]:
		_drop()
		game.story_play.say_all(["~ The slates go back on the heap at the gate."])


## The part of the land with that name, if the player is at Washing Cove.
func _part(place: String) -> Shore:
	for area: Shore in game.shore.parts() if game.shore else []:
		if area.place == place:
			return area
	return null


## A point on the grid of a part, in the space of the whole landing.
func _at(place: String, spot: Array) -> Vector3:
	return game.story_play._at(_part(place), spot)


## Somebody new has come home up there while the player was on the hill. They are there the next time, without another day.
func _bring_up() -> void:
	var sim: Sim = game.sim
	Folk.guests_at(sim, Hill.TOWN)
	var up: Array = Folk.of(sim).about[Hill.TOWN]
	var new := Folk.people().keys().filter(func(who: String) -> bool: return who not in up and Folk._is_in_town(sim, who))
	if not new.is_empty():
		up.append_array(new)
		sim.dirty = true
		Passers._town(game.shore, sim)


# --- The first time up there --------------------------------------------------------------------------------------------


func _first_seen() -> void:
	var sim: Sim = game.sim
	if sim.here() != Hill.TOWN or game.walker.tile.y > Shore.ORIGIN[Hill.TOWN].y + 14 or Folk.is_known(sim, Hill.KEEPS) or Scenes.is_seen(sim, SMALL) or game.hud.is_open() or game.close.is_on():
		return
	if not SceneView.may_show(FIRST) or not game.scene_view.can_begin(FIRST):
		return
	Scenes.saw(sim, SMALL)  # First, so that whoever skips it or closes the game has seen it too.
	game.save()
	game.story_play.begin_scene(FIRST, func(_was: bool) -> void:
		if game.shore and game.shore.people.has(Hill.KEEPS):
			game.ashore.go_and_talk(Hill.KEEPS))


# --- What can be seen ---------------------------------------------------------------------------------------------------


## The slates at both ends, the player's place at the table, and a card in its box. Made again only when something has changed.
func _lay_out(town: Shore) -> void:
	var on_view: bool = game.scene_view.is_on()
	var table: Node3D = game.story_play._drawn.get(Hill.TOWN, {}).get("mesh")
	if is_instance_valid(table):
		table.visible = not on_view  # The scene has its own.
	var sim: Sim = game.sim
	var n := StoryJobs.count(sim, "hill_slates")
	var open := StoryJobs.is_done(sim, "hill_slates") or StoryJobs.is_open(sim, StoryJobs.by_id("hill_slates"))
	var at_gate := 4 - n - int(carries) - int(n > 0 or _his != null) if open else 0
	var at_step := n + int(n > 0) if open else 0
	var key := "%d %d %d %s %s %s" % [town.get_instance_id(), at_gate, at_step, StoryJobs.is_done(sim, "hill_breakfast"), sim.seen(BOARD), _card() > 0]
	if key == _shown and not _drawn.any(func(d: Node3D) -> bool: return not is_instance_valid(d)):
		return
	_shown = key
	for d: Node3D in _drawn:
		if is_instance_valid(d):
			d.queue_free()
	_drawn.clear()
	var m := MeshKit.new(77)
	if at_gate > 0:
		Things.slates(m, Transform3D(Basis.IDENTITY, _at(Hill.PATH, HillStory.HEAP)), at_gate)
	if _card() > 0:
		Things.envelope(m, _at(Hill.PATH, [Hill.BOXES.x, Hill.BOXES.y]) + Vector3(0, 1.07, 0.20))
	_put(m, _part(Hill.PATH))
	_block(Hill.PATH, HillStory.HEAP, at_gate > 0)
	_block(Hill.TOWN, HillStory.STACK, at_step > 0)
	m = MeshKit.new(78)
	if at_step > 0:
		Things.slates(m, Transform3D(Basis.IDENTITY, _at(Hill.TOWN, HillStory.STACK)), at_step)
	if StoryJobs.is_done(sim, "hill_breakfast"):
		Things.own_place(m, Transform3D(Basis.IDENTITY, _at(Hill.TOWN, HillStory.TABLE)), sim.seen(BOARD))
	_put(m, town)


## Nobody walks through a heap of slates.
func _block(place: String, spot: Array, is_there: bool) -> void:
	var on := _part(place)
	if is_there:
		on._blocked[_tile(_tile_of(spot), place)] = true
	else:
		on._blocked.erase(_tile(_tile_of(spot), place))


static func _tile_of(spot: Array) -> Vector2i:
	return Vector2i(roundi(spot[0]), roundi(spot[1]))


func _put(m: MeshKit, on: Shore) -> void:
	if m.points.is_empty():
		return
	_drawn.append(game.look.put(m, on))


# --- Touches ------------------------------------------------------------------------------------------------------------


## What is this part's own: [where, what]. The heap at the gate, the stack by his step, and the player's place at the table.
func _own() -> Array:
	var town := _part(Hill.TOWN)
	if town == null or game.scene_view.is_on():
		return []
	var out := []
	var here: String = game.sim.here()
	if here == Hill.TOWN and StoryJobs.is_done(game.sim, "hill_breakfast"):
		out.append([_at(Hill.TOWN, HillStory.TABLE) + Things.seat_at(game.sim.seen(BOARD)) * 0.6 + Vector3(0, HillTable.TOP, 0), "sit"])
	if carries and here in [Hill.TOWN, "hill_terraces"]:
		out.append([_at(Hill.TOWN, HillStory.STACK) + Vector3(0, 0.2, 0), "down"])
	if not carries and here == Hill.PATH and _is_carrying_on():
		out.append([_at(Hill.PATH, HillStory.HEAP) + Vector3(0, 0.2, 0), "up"])
	return out


## Whether slates are still to be carried, and the player has said they would.
func _is_carrying_on() -> bool:
	return StoryJobs.is_open(game.sim, StoryJobs.by_id("hill_slates")) and StoryJobs.of(game.sim, "hill_slates").get("asked", false)


func _nearest(at: Vector2) -> Array:
	var best := [INF, ""]
	for d: Array in _own():
		var to: Vector3 = game.shore.to_global(d[0])
		var off: float = INF if game.view.is_position_behind(to) else game.screen_gap(to, at)
		if off < best[0] and off < game.REACH * 1.2:
			best = [off, d[1]]
	return best


func gap(at: Vector2) -> float:
	return _nearest(at)[0]


func tap(at: Vector2) -> void:
	game.sound.play("step")
	match _nearest(at)[1]:
		"up": take_slates()
		"down": _walk([_tile_of(HillStory.STACK)], Hill.TOWN, true)
		"sit": _sit_down()


## A letter box or a door was touched and the player stands before it (play/pastimes/hill.gd). Returns whether the story had
## something there.
func at(what: String) -> bool:
	if what == "boxes" and _card() > 0:
		_take_card()
		return true
	if not what.begins_with("door_") or not Hill.is_posted(game.sim, int(what.trim_prefix("door_"))):
		return false
	var house := int(what.trim_prefix("door_"))
	if house in _open_now:
		_touched = house
		return true
	for one: Array in [[3, "hill_cup"], [4, "hill_bed"]]:
		if house == one[0] and StoryJobs.is_open(game.sim, StoryJobs.by_id(one[1])):
			_face_door(house)
			game.story_play._do(StoryJobs.by_id(one[1]), 0, _part(Hill.TOWN))
			return true
	return false


## Houses whose doors stand open though nobody has come home to them.
func ajar() -> Array:
	return HillStory.ajar(game.sim) + _open_now


func did(job: String) -> void:
	match job:
		"hill_slates":
			if _along:
				_lay_down_his()
				_along.ahead(_tile(Hill.HOME.roofer[1]), _let_go_along)
		"hill_breakfast":
			_call_to_table(false)


# --- Getting about ------------------------------------------------------------------------------------------------------


func _tile(t: Vector2i, place := Hill.TOWN) -> Vector2i:
	return t + Shore.ORIGIN.get(place, Vector2i.ZERO)


## The player goes there. False if they were called away, which breaks off whatever it was for.
func _walk(tiles: Array, place: String, beside := false) -> bool:
	var there := [false]
	var to: Array[Vector2i] = []
	for t: Vector2i in tiles:
		to.append(_tile(t, place))
	game.walker.go(to, beside, func() -> void: there[0] = true)
	var errand: int = game.walker.errand
	var idle := 0  # It says so a frame or two after the last step.
	while not there[0]:
		await get_tree().process_frame
		idle = 0 if game.walker.is_walking() else idle + 1
		if not there[0] and (game.shore == null or game.walker.errand != errand or idle > 5):
			return false
	return true


func _for(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _with_hands(what: String, seconds: float, sound := "") -> void:
	game.person.action = what
	if sound != "":
		game.sound.effect(sound, 1.0, 0.8)
	await _for(seconds)
	if is_instance_valid(game.person) and game.person.action == what:
		game.person.action = ""


func _face_door(house: int) -> void:
	game.person.rotation.y = Hill._houses()[house][2] + PI


## Until what was to be said has been, but not for ever.
func _heard() -> void:
	var left := 12.0
	while left > 0.0 and (not game.story_play._lines.is_empty() or game.hud.toast_text() != ""):
		await _for(0.2)
		left -= 0.2


func _let_go_along() -> void:
	if _along:
		_along.part()
	_along = null


func _let_all_go() -> void:
	_let_go_along()
	_diners.clear()
	_open_now = []
	HillStory.ear = 0


func _with_me(who: String) -> bool:
	if _along and _along.is_here() and _along.who == who:
		return true
	_let_go_along()
	if game.shore == null or not game.shore.people.has(who):
		return false
	_along = WalksAlong.new(game, who)
	return true


# --- A letter -----------------------------------------------------------------------------------------------------------


func _choose(question: String, answers: Array, note: String) -> int:
	var options := []
	for i in answers.size():
		options.append([answers[i], func() -> void: _picked.emit(i)])
	game.hud.open_choice(question, options, func() -> void: _picked.emit(-1), note)
	var which: int = await _picked
	game.hud.close()
	return which


## Three tries lie on the table, and in each one line has to go.
func letter() -> bool:
	var words := ["I thought that was the good bit.", "It was only a small one.", "Well. There could."]
	var note := ""
	for i in DRAFTS.size():
		while true:
			var which := await _choose("Which line has to go?", DRAFTS[i], note)
			if which < 0:
				return false
			if which == 1:
				break
			note = "Edie: Leave the donkey in. He is well." if which == 2 else "Edie: That one's true."
		game.sound.effect("page", 1.0, 0.7)
		note = "Edie: " + words[i]
	game.story_play.say_all(["keyholder: " + words[-1]])
	return true


# --- Forty slates -------------------------------------------------------------------------------------------------------


## Ten of them, from the heap at the gate. It counts once they are up at his step, so this never does.
func take_slates() -> bool:
	if carries or game.person.laden:
		game.hud.say("Your arms are full. Put that down first.", 3.0)
		return false
	if not _with_me("roofer"):
		return false
	_along.follow()
	if not await _walk([_tile_of(HillStory.HEAP)], Hill.PATH, true) or carries:
		return false
	game.person.look_at_point(game.shore.to_global(_at(Hill.PATH, HillStory.HEAP)), 1.0)
	await _with_hands("pat", 0.9, "atplace_stone")
	if game.shore == null:
		return false
	_take_up()
	return false


func _take_up() -> void:
	carries = true
	_said = {}
	_arms.hold(_ten(game))
	if StoryJobs.count(game.sim, "hill_slates") == 0 and _his == null and _along:
		_his = _ten(_along.person)
		_his.transform = IN_ARMS
		_along.person.laden = true
	_on_his_way(0)


func _ten(on: Node3D) -> Node3D:
	var m := MeshKit.new(79)
	Things.ten(m, Transform3D.IDENTITY)
	return game.look.put(m, on)


func _lay_down_his() -> void:
	if is_instance_valid(_his):
		_his.queue_free()
	_his = null
	if _along and is_instance_valid(_along.person):
		_along.person.laden = false


func _drop() -> void:
	carries = false
	var was := _arms.let_go(game.person)
	if is_instance_valid(was):
		was.queue_free()
	_lay_down_his()


const ON_THE_WAY := [
	[["roofer: Mine's the first on the left, at the top.", "roofer: Not flat. On the edge. Anybody'd think you'd never carried a slate."], ["roofer: I could see my roof from the boat. I thought, that doesn't look wet."]],
	[[], ["roofer: I laid these steps. They'd only a roofer to ask. I said, it's a roof you walk on, that's all."]],
	[[], ["roofer: You've stopped carrying them flat."]]]


## What he says as they set off, and half way.
func _on_his_way(where: int) -> void:
	if _said.has(where):
		return
	_said[where] = true
	game.story_play.say_all(ON_THE_WAY[mini(StoryJobs.count(game.sim, "hill_slates"), 2)][where])


func _on_the_way(_town: Shore) -> void:
	if game.sim.here() == "hill_terraces":
		_on_his_way(1)
	var stack := _at(Hill.TOWN, HillStory.STACK)
	var off: Vector3 = game.person.position - stack
	if Vector2(off.x, off.z).length() < REACHES:
		_put_down()


func _put_down() -> void:
	_drop()
	game.sound.effect("atplace_stone", 0.9, 0.9)
	_with_hands("pat", 0.8)
	game.story_play._after(StoryJobs.by_id("hill_slates"), StoryJobs.do(game.sim, "hill_slates", -1, game.clock.now()), null)


# --- Listening from the lane --------------------------------------------------------------------------------------------


## The donkey goes from place to place along the lane, the player goes with him, and she plays the same four bars each time.
func listen() -> bool:
	for i in HillStory.LANE.size():
		HillStory.ear = i
		var at: Array = HillStory.LANE[i]
		if not await _walk([Vector2i(roundi(at[0]), roundi(at[1]))], Hill.TOWN, true):
			return _stops_listening()
		var donkey: Node3D = game.scenes.node_of("donkey")
		if donkey:
			game.person.look_at_point(donkey.global_position + Vector3(0, 0.8, 0), 2.0)
		game.story_play.say_all([["pianist: Say when."], ["pianist: And there?"], ["pianist: And there?"]][i])
		await _for(1.2)
		for k in TUNE.size():
			game.sound.effect("note", 0.5 * pow(2.0, TUNE[k] / 12.0), LOUD[i])
			await _for(0.56 if k % 4 == 3 else 0.28)
			if game.shore == null or game.sim.here() != Hill.TOWN:
				return _stops_listening()
		await _for(0.8)
	game.story_play.say_all(["~ The donkey lifts his head. You say when."])
	await _heard()
	_stops_listening()
	return true


func _stops_listening() -> bool:
	HillStory.ear = 0
	return false


# --- Round the houses ---------------------------------------------------------------------------------------------------


## She goes ahead to each door and unlocks it, the player fetches what is there, and she locks it again.
func go_round() -> bool:
	if not _with_me(Hill.KEEPS):
		return false
	var job := StoryJobs.by_id("hill_things")
	for i in range(StoryJobs.count(game.sim, job.id), ROUND.size()):
		var house: int = ROUND[i]
		if not await _to_door(house, i == ROUND.size() - 1):
			_open_now = []
			_let_go_along()
			return false
		if i == ROUND.size() - 1:
			break
		game.story_play._after(job, StoryJobs.do(game.sim, job.id, -1, game.clock.now()), null)
		await _heard()
	_let_go_along()
	return true


func _to_door(house: int, is_last: bool) -> bool:
	var there := [false]
	_along.ahead(_tile(Hill.BESIDE[house]), func() -> void: there[0] = true)
	if not await _walk([Hill.BESIDE[house]], Hill.TOWN, true):
		return false
	var left := 15.0
	while not there[0] and left > 0.0 and _along and _along.is_here():
		await _for(0.2)
		left -= 0.2
	_open_now = [house]
	_touched = -1
	game.sound.effect("atdoor", 1.0, 0.7)
	left = 9.0  # Somebody who doesn't touch the door goes in all the same.
	while _touched != house and left > 0.0:
		await _for(0.1)
		left -= 0.1
		if game.shore == null or game.sim.here() != Hill.TOWN:
			return false
	if _touched != house and not await _walk([Hill.STEPS[house]], Hill.TOWN):
		return false
	_face_door(house)
	await _with_hands("tie", 0.9, "pad")
	if game.shore == null or _along == null or not _along.is_here():
		return false
	_along.person.rotation.y = Hill._houses()[house][2] + PI
	_open_now = []
	_along.person.action = "tie"
	game.sound.effect("atdoor", 0.8, 0.7)
	await _for(3.0 if is_last else 1.0)
	if _along and is_instance_valid(_along.person):
		_along.person.action = ""
	return true


# --- Breakfast ----------------------------------------------------------------------------------------------------------


func another_place() -> void:
	if StoryJobs.pays(game.sim, StoryJobs.by_id("hill_breakfast")).has("planks"):
		game.sim.mark_seen(BOARD)
		await _with_hands("hammer", 1.1, "atplace")
	else:
		await _with_hands("pat", 1.1, "atplace_clay")


## Whoever is up here comes and sits down, or has been sitting there a while.
func _call_to_table(at_once: bool) -> void:
	_let_go_along()
	_diners.clear()
	for who: String in NEAR_TABLE:
		if not game.shore.people.has(who):
			continue
		var one := WalksAlong.new(game, who)
		var seat := _seat(HillTable.SEATS[who][0], HillTable.SEATS[who][1])
		_diners.append(one)
		if at_once:
			one.walker.enter(_tile(NEAR_TABLE[who]), game.shore.at, one._is_open)
			one.walker.take_seat(seat, "sit")
		else:
			one.ahead(_tile(NEAR_TABLE[who]), func() -> void: one.walker.take_seat(seat, "sit"))


func _seat(at: Vector3, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), _at(Hill.TOWN, HillStory.TABLE) + at + Vector3(0, HillTable.SEAT, 0))


func _sit_down() -> void:
	if await _walk([Vector2i(8, 12)], Hill.TOWN, true):
		game.walker.take_seat(_seat(Things.seat_at(game.sim.seen(BOARD)), PI * 0.5), "sit")


# --- Afterwards ---------------------------------------------------------------------------------------------------------


## The player has come ashore at the foot of the hill. There may be a card at the gate, one at a time, and breakfast.
func _comes_by() -> void:
	var sim: Sim = game.sim
	_diners.clear()
	if not StoryJobs.is_done(sim, "hill_breakfast"):
		return
	if HillStory.is_breakfast(sim, game.clock.now()):
		_call_to_table(true)
	for n in range(1, CARDS + 1):
		if not sim.seen(MAIL % n):
			sim.mark_seen(MAIL % n)
			return
		if not StoryJobs.is_done(sim, "hill_card_%d" % n):
			return


## Which card is in its box, or 0.
func _card() -> int:
	for n in range(1, CARDS + 1):
		if game.sim.seen(MAIL % n) and not game.sim.seen(GOT % n):
			return n
	return 0


func _take_card() -> void:
	game.sim.mark_seen(GOT % _card())
	game.sound.play("found")
	game.hud.say("A card, and it's for Edie.", 5.0)
	game.save()
	_with_hands("tie", 0.8, "page")
