extends Node3D
## Runs the game: loads or starts a home, keeps the scene matching the rules, and turns touches into actions.
## The rules are in core/sim.gd. How things look is in look/ and world/. What the player does by hand is in play/:
## travel.gd (the crab and where it goes), hands.gd (lifting and dropping), satchel.gd, ashore.gd and nipper.gd (the guide).

const TOGETHER := Opening.TOGETHER  ## Has to be here, in the script that is read first. See opening.gd.
const TAP_TIME := 0.45  ## Seconds.
const TAP_SLIP := 14.0  ## Points a finger may slide and still be a tap.
const SURE_SLIP := 8.0  ## The same for a tap that takes the player somewhere else. See is_sure().
const TURNING := 0.6  ## Seconds after the view was turned by hand in which the next touch is most likely more of that.
const AGAIN := 0.3  ## Seconds after a tap in which a second touch near it may slide to zoom, for one thumb.
const READING := 0.6  ## Seconds a page has been open before the world behind it slows down, so that it has come in.
const A_MOMENT := 120.0  ## Seconds without the game that are no different from sitting still in it.
const A_WHILE := 1800.0  ## And after which whatever was going on is over. Up to then the player carries on where they were.
const NAMED := 3.5  ## Seconds a thing that was touched has its name over it.
const REACH := 32.0  ## How near a tap must be to a thing, in points.

enum Mode { LOADING, WAKING, NAMING, HOME, PROW, LOOKING, SHORE, MOVING, VISITING, PASTIME }

var clock := GameClock.new()
var content := Content.new()
var sim := Sim.new(content)
var _day_noted := false
var save_file := SaveFile.new()
var days := DayRecord.new()  ## What changed each day, on this phone only.
var words: Dictionary
var mode := Mode.LOADING
var look := Look.new()
var view := View.new()
var island := Island.new()
var crab := CrabModel.new()
var home := Home.new()
var shore: Shore  ## The beach the player is on, or null while on the crab.
var person := PersonModel.new()
var walker := Walker.new(person)
var hud := Hud.new()
var cover := Cover.new()
var sound := Sound.new()
var feel := Feel.new(self)
var travel := Travel.new(self)
var hands := Hands.new(self)
var satchel := Satchel.new(self)
var ashore := Ashore.new(self)
var nipper := Nipper.new(self)
var noticing := Noticing.new(self)
var hints := Hints.new(self)
var chores := Chores.new(self)
var arrange := Arrange.new(self)
var holding := HoldGround.new(self)
var on_walls := OnWalls.new(self)
var dressing := Dressing.new(self)
var wash_day := WashDay.new(self)
var cooking := Cooking.new(self)
var uses := Uses.new(self)
var furniture := Furniture.new(self)
var tea := TeaTable.new(self)
var chill := Chill.new(self)
var crabs := CrabPlay.new(self)
var residents := ResidentPlay.new(self)
var stories := Stories.new(self)
var rooms := Indoors.new(self)
var backup := Backup.new(self)
var keeper := Keeper.new(self)
var postcards := Postcards.new(self)
var album := AlbumPlay.new(self)
var pictures := Pictures.new(self)
var silly := SillyPlay.new(self)
var gauge := Gauge.new(self)
var counts := Counts.new(self)
var walk_mark := WalkMark.new(self)
var tell_us := TellUs.new(self)
var newer := Newer.new(self)
var tides := Tideline.new(self)
var sea_lumps := SeaLumps.new(self)
var plate_finds := PlateFinds.new(self)
var quiet := Quiet.new(self)
var sleeping := Sleeping.new(self)
var pastimes := Pastimes.new(self)
var islanders := Islanders.new(self)
var wildlife := AnimalPlay.new(self)
var kin := KinPlay.new(self)
var housemates := Housemates.new(self)
var together := Together.new(self)
var crab_button := CrabButton.new(self)
var turn_button := CrabButton.new(self, true)
var moods := CrabMoods.new(self)  ## The giant crab's.
var cups := CupPlay.new(self)
var sites := SitePlay.new(self)
var ledge := LedgePlay.new(self)
var growth := GrowthPlay.new(self)
var new_shell := NewShell.new(self)
var moving_day := MovingDay.new(self)
var towing := Towing.new(self)
var bank_shells := BankShells.new(self)
var stages := StagePlay.new(self)
var tunes := TunePlay.new(self)
var hopes := HopePlay.new(self)
var arrivals := Arrivals.new(self)
var known := KnownPlay.new(self)
var cards := NameCard.new(self)
var showing := LookIn.new(self)
var inside := InsideView.new(self)
var bond := BondPlay.new(self)
var beds := BedPlay.new(self)
var field := FieldPlay.new(self)
var rack := RackPlay.new(self)
var shop := ShopPlay.new(self)
var wild := WildPlay.new(self)
var links := LinkPlay.new(self)
var space := SpacePlay.new(self)
var surroundings := Surroundings.new(self)
var build := BuildTray.new(self)
var trying := Trying.new(self)
var help_yourself := HelpYourself.new(self)
var weather := Weather.new(self)
var close := CloseUp.new(self)
var shelf := ShelfView.new(self)
var beckon := Beckon.new(self)
var story_play := StoryPlay.new(self)
var scenes := ScenePlay.new(self)
var scene_view := SceneView.new(self)
var neighbours := NamedTalk.new(self)
var whereabouts := Whereabouts.new(self)
var tea_guests := TeaGuests.new(self)
var going_back := GoingBack.new(self)

var _last_pick := {}  ## What came off the plant picked last. See Growing.unpick.
var light_override := ""  ## Set by the hammock, the sky dial or the animal book, until the game is closed. Who is about goes by it. Nothing grows or is told by it.
var ideas_on := true  ## Nipper's ideas and the line at the top.
var _sweep_from := 0.0  ## The hour the light is moving on from, after a touch on the dial.
var _sweep := 1.0
var _rested := ""  ## The time of day somebody has slept or rested until, or "".
var _time := 0.0
var _tick_in := 0.0
var _reading_for := 0.0
var _save_in := 0.0
var _leaving := false  ## One home is being changed for another.
var homes := 0  ## Goes up each time that happens, so that what was being done in the last one knows to stop.
var _touch_from := Vector2.ZERO
var _hurrying := -1  ## The finger whose touch brought the view to where it was going.
var _turned_at := -9.0  ## When the view was last turned by hand.
var _touch_from_turn := 9.0  ## Seconds between that and this touch.
var _turn_taken := -1
var _touch_for := 0.0  ## Seconds the finger has been down. One slow frame counts for little, or a stutter would swallow the tap.
var _touches := {}
var _slid := 0.0
var _holder := 0  ## The finger that is carrying something. Safari numbers its touches from anywhere, not from 0.
var _pair := []  ## Where two fingers last were: middle, distance apart, angle.
var _pair_moved := false
var _twisted := 0.0
var _words_until := -9.0  ## When a sheet of words was last open.
var _stepped := false  ## This pinch has already changed the scene. It must end before another change.
var _pinched := 0.0
var _page := 0.0
var _page_to := 0.0
var _set_out := -1  ## See _wide_shell().
var _approach := 0.0  ## Metres left of the first walk in to Long Sand.
var _whale: MeshInstance3D
var _whale_t := -1.0
var _whale_hidden := false  ## Only its shadow goes over.
var _drops: Array[MeshInstance3D] = []
var _called := {}  ## The thing touched last, whose name is over it: {uid, left}.
var _drop_t := -1.0
var _woken := false  ## The first touch has been made.
var _watered := false
var _shake := 0.0
var _tapped_at := Vector2.INF  ## Where the last quick tap was, and when.
var _tapped := -9.0
var _zooms := false  ## This touch came so soon after a tap in the same spot that sliding it zooms.
var _knock := 0.0
var _light_yaw := 0.0
var _shades := [true, true]  ## Whether the home and the crab throw shadows just now.
var _wished := []
var _captioned := {}
var _close_on := Vector3.INF  ## The one changed thing the view starts on after some hours away.
var _close_for := 0.0
var _nudges := 0  ## How often the seedling has been shown to somebody who touched something else.
var _said_going := ""  ## Where the crab has just been said to be going.
var _catching_up := false  ## What happened while nobody was here is being worked out. Nipper tells it, once.
var _sea_asked := 0
var _looked_at := {}  ## How many times each thing has been tapped, to tell something else each time.
var _bridge: JavaScriptObject
var _bridge_calls := []
var whale := WhalePasses.new(self)  ## The whale that passes, and drops of water.
var first := FirstTouch.new(self)  ## The first seedling, and asking for names.
var calling := Calling.new(self)  ## The thing whose name is up.
var choices := SettingsChoices.new(self)  ## What each choice in Settings does.


func _ready() -> void:
	words = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
	days.keep_out = func(folder: String) -> void:
		if backup and backup.apple and backup.apple.has_method("keep_out_of_backup"):
			backup.apple.keep_out_of_backup(folder)
	if OS.get_name() == "Android":
		HomeCopies.say_instead(words, words.android)
	save_file.build = build_name()
	content.give_words(words)
	StoryJobs.give_words(words.guide)
	Story.give_words(words.guide)
	add_child(cover)
	add_child(feel)
	add_child(look)
	look.stage.add_child(view)
	view.keep = look.keep_picture
	view.environment = Look.environment()
	view.near = 0.5
	view.far = 1200.0
	for part: Node in [hud, sound, travel, hands, sleeping, satchel, ashore, nipper, noticing, hints, chores, arrange, holding, on_walls, build, trying, help_yourself, dressing, wash_day, cooking, uses, furniture, tea, chill, crabs, residents, stories, rooms, backup, keeper, postcards, gauge, counts, walk_mark, newer, tides, sea_lumps, plate_finds, islanders, wildlife, kin, housemates, quiet, pastimes, together, moods, cups, sites, stages, ledge, growth, new_shell, moving_day, bank_shells, tunes, hopes, arrivals, bond, links, beds, field, rack, shop, wild, space, surroundings, close, shelf, beckon, scenes, scene_view, story_play, whereabouts, neighbours, album, pictures, tea_guests, silly, going_back]:
		add_child(part)
	hud.lay_over_cloth(satchel.menu)
	add_child(known)
	add_child(tell_us)
	sim.happened.connect(_on_happened)
	sound.heard.connect(_caption_call)
	scene_view.shown.connect(sound.scene)
	add_child(inside)
	_connect_page()
	gauge.opening("engine and scripts")
	await cover.begin(self)
	await _build()
	cover.end()
	_start()
	gauge.opening("the home")
	gauge.opened()
	newer.begin()


func _build() -> void:
	look.light_scene(12.0, view, 30.0, 0.0)
	hud.thumbs = await Thumbs.make(look, content, self)
	gauge.opening("small pictures")
	await Thumbs.prepare(look, self)
	await Glyphs.paint(self, hud.thumbs)
	gauge.opening("getting ready to paint")
	hud.satchel.texture = hud.thumbs.get("satchel")
	add_child(island)
	await island.build(look)
	await get_tree().process_frame
	add_child(crab)
	await Cover.breath()
	crab.build(look)
	await Cover.breath()
	_whale = CreatureModels.whale(look)
	_whale.visible = false
	look.set_far(_whale)
	add_child(_whale)
	add_child(weather)
	await Cover.breath()
	person.build(look)
	await Cover.breath()
	person.scale = Vector3.ONE * 0.95
	walker.eye = func() -> Vector3: return person.get_parent().to_local(view.global_position)
	hud.player_head = _player_head
	walker.others = whereabouts.tiles
	for i in 10:
		var drop := MeshKit.new(i)
		drop.ball(Vector3.ZERO, 0.05, Color("cdeef4"), 6, 4)
		_drops.append(look.put(drop, self, Vector3.ZERO, false))
		_drops[-1].visible = false
	travel.build()
	await Cover.breath()
	gauge.opening("the island and the crab")
	hands.build()
	await ashore.build()
	gauge.opening("beaches")
	nipper.build()
	hints.build()
	cooking.build()
	chill.build()
	crabs.build()
	await Cover.breath()
	stories.build()
	tides.build()
	wildlife.build()
	await Cover.breath()
	await pastimes.build()
	await Cover.breath()
	together.build()
	beckon.build()
	scenes.build()
	neighbours.build()
	close.also.append(dressing.offer)
	dressing.cast.append(neighbours.node_of)
	dressing.cast.append(residents.node_of)
	beckon.asks.append(residents.about)
	hud.add_over(crab_button)
	hud.add_over(turn_button)
	await get_tree().process_frame


func _start(begin_again := false) -> void:
	var now := clock.now()
	save_file.deleted = backup.bin.untils()
	var saved := {} if begin_again else save_file.read()
	if not saved.is_empty() and not Mend.home(saved, content, now).is_empty():
		save_file.keep_as_it_was()
	if begin_again:  # Nothing was read, so how the last reading went is not about this home.
		save_file.went = SaveFile.Went.WELL
	keeper.opened(saved)
	backup.opened(saved)
	if saved.is_empty():
		var before := sim.state
		var chosen: Dictionary = before.get("options", {}) if begin_again else {}
		sim.start_new(now)
		if begin_again:
			PlayerId.same_player(before, sim.state)
			Along.hand_on(before, sim.state, content)
		if not chosen.is_empty():  # Whoever turned the sound off or the words up still wants that.
			sim.state.options = chosen
	elif "water" not in saved.steps_seen:
		sim.sleep_on(saved, now)
	else:
		_set_dark()
		var away: float = now - saved.last_seen_utc  # Resuming puts it to now.
		var changed := _changed_since(saved, func() -> void: sim.resume(saved, now))
		_build_home()
		_start_close(changed)
		moods.opened(away)
	backup.bin.opened()
	if not sim.seen("water"):
		_build_home()
	hud.labels_on = option("labels", false)
	sound.on = option("sound", true)
	sound.music_on = option("music", true)
	for part: String in Sound.PARTS:
		sound.set_loudness(part, float(option("loud_" + part.to_lower(), 1.0)))
	feel.on = option("touch", true)
	ideas_on = option("ideas", true)
	apply_wishes()
	ashore.reset()
	chill.place()
	var pose := crab_pose()
	crab.jump_to(pose[0], pose[1])
	_light_yaw = pose[1]
	view.cut()
	if OS.get_name() == "Android":
		print("The home is open")  # scripts/try-in-emulator.sh waits for this.
	if not sim.seen("water"):
		_wake_up()
	else:
		set_mode(Mode.HOME)
	arrivals.begin()
	nipper.begin()
	if _close_for > 0.0:
		_nipper_aside()
	stories.begin()
	tides.begin()
	sea_lumps.begin()
	plate_finds.begin()
	pastimes.begin()
	weather.begin()
	islanders.begin()
	whereabouts.begin()
	wildlife.begin()
	kin.begin()
	housemates.begin()
	silly.begin()
	album.begin()
	pictures.begin()
	cups.begin()
	bond.begin()
	if sim.seen("water") and not sim.seen("nipper"):
		_meet_nipper()
	cover.lift()
	if _bridge:
		_bridge.shellboundReady()


## How large the words are and how much the view moves. Until the player chooses here, it goes by what they have asked
## of their phone.
func text_size() -> float:
	return Paper.wanted(float(option("text", gauge.phone.get("text", 1.0))))


func less_motion() -> bool:
	return option("still", gauge.phone.get("less_motion", false))


## Whether the view flies in to whoever is talked to. Usually it melts, and with less movement it always does.
func talks_by_zoom() -> bool:
	return option("zoom", false) and not less_motion()


## Where the player's head is on the screen, or nothing when it can't be seen.
func _player_head() -> Rect2:
	if not person.is_visible_in_tree():
		return Rect2()
	var middle: Vector3 = person.global_transform * Vector3(0, 1.2, 0)
	if view.is_position_behind(middle):
		return Rect2()
	var at := view.unproject_position(middle)
	var r := at.distance_to(view.unproject_position(middle + view.global_basis.x * 0.32))
	return Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0)


func wishes_changed() -> bool:
	return _wished != [text_size(), less_motion()]


func apply_wishes() -> void:
	_wished = [text_size(), less_motion()]
	view.still = less_motion()
	hud.still = less_motion()
	FolkHabits.still = view.still
	hud.left_hand = option("hand", false)
	hud.note.low = option("quests_low", false)
	hud.note.tucked = option("tucked", false)
	look.want(int(option("rate", 0)))
	hud._layout()
	if Paper.text != text_size():
		Paper.text = text_size()
		hud.resize_words()


## Something that can only be heard, put into words for whoever plays without sound.
func caption(what: String, about := {}) -> void:
	if sound.is_heard("Nature") and sound.is_heard("Small") or hud.toast_text() != "" or hud.is_open() or postcards.is_open() or _time - _captioned.get(what, -99.0) < 90.0:
		return
	_captioned[what] = _time
	hud.say((words.captions[what] as String).format(about), 4.0)


## An animal calls, far off. Told far less often than it is heard, so that reading stays as restful as listening.
func _caption_call(_what: String, said: String) -> void:
	if sound.is_heard("Nature") or said == "" or hud.toast_text() != "" or hud.is_open() or postcards.is_open() or _time - _captioned.get("call", -999.0) < 240.0:
		return
	_captioned["call"] = _time
	hud.say(said, 4.0)


## A setting kept with the save.
func option(what: String, usual: Variant) -> Variant:
	return sim.state.get("options", {}).get(what, usual)


func _build_home() -> void:
	nipper.step_off()
	person.get_parent().remove_child(person) if person.get_parent() else null
	for old in crab.back.get_children():
		old.free()
	home = Home.new()
	crab.back.add_child(home)
	home.build(look, sim)
	home.show_animals()
	home.animate(_time, 0.0, Vector3(99, 0, 99), false, false)  # The dragon has its stone before anybody is stood somewhere.
	home.add_child(person)
	dressing.refresh()
	Walker.among = among_at_home
	Walker.over = over_at_home
	walker.ropes = true
	walker.enter(free_tile_near(Vector2i(5, 5)), home.tile_middle, open_at_home)


## Someone whose home was begun before Nipper came. He turns up once, with anything that home never had.
func _meet_nipper() -> void:
	await get_tree().create_timer(2.6).timeout
	while not sim.seen("nipper") and (mode != Mode.HOME or hud.is_open() or hud.cloth.open or hands.busy()):  # He waits until they are done.
		await get_tree().create_timer(1.0).timeout
	if sim.seen("nipper"):
		return
	sim.mark_seen("nipper")
	nipper.body.visible = true
	nipper.arrive()
	var given := sim.hand_over_belongings()
	close.talk(nipper.body, "Nipper", words.nipper.met, func() -> void:
		if given > 0:
			nipper.later(words.nipper.packed)
			hud.bump()
		if sim.state.crab.name == "":
			ask_name(func() -> void: pass, words.nipper.met_unnamed), {"who": "nipper"})


## The first thing anyone sees: someone asleep on a rug in a small garden, and a crab in a teacup waiting for them.
func _wake_up() -> void:
	_woken = false
	_watered = false
	_nudges = 0
	mode = Mode.WAKING
	_approach = 0.0 if sim.seen(Story.NEW) else 30.0  # With the story it begins beside the village, and walks there like any other time.
	crab.sit = 1.0
	crab.drowsy = true
	var pose := crab_pose()
	crab.jump_to(pose[0], pose[1])
	light_override = "dawn"  # Everybody's first morning is a morning.
	walker.enter(Vector2i(4, 3), home.tile_middle, open_at_home)
	person.rotation.y = 0.9
	person.action = "lie"
	person.position.y += ObjectModels.SEATS.rug[0].y
	view.shot = "look"  # Where home is can be seen before anybody is in it. Then it is in play/first_touch.gd.
	view.recentre()
	view.cut()
	travel.touched()
	hud.show_satchel(false)
	hud.show_dial(false)


## What changed while the player was away, for the view to start on. One thing only: a new animal, then
## something ready to pick, then something that has grown. Returns {animal}, {uid} or nothing.
## Nipper is told about the first, because nobody was here to see them happen.
func _changed_since(before: Dictionary, bring_up_to_date: Callable) -> Dictionary:
	var was: float = before.last_seen_utc
	var steps := {}
	for id: String in before.creatures:
		steps[id] = before.creatures[id].step
	var stages := {}
	for plant: Dictionary in before.home.plants:
		stages[int(plant.uid)] = [int(plant.stage), plant.gift_ready_utc]
	_catching_up = true
	bring_up_to_date.call()
	_catching_up = false
	var now := clock.now()
	var first := {}
	nipper.news.clear()
	for id: String in sim.state.creatures:
		if content.creatures.has(id) and sim.state.creatures[id].step != steps.get(id, "") and id != Residents.CRABLETS:  # Those say who they are themselves.
			nipper.news.append(words.nipper.news.animal + words.creatures_home[id][sim.state.creatures[id].step])
			if first.is_empty():
				first = {"animal": id}
	if not first.is_empty():
		return first
	var grown := {}
	for plant: Dictionary in sim.state.home.plants:
		var then: Array = stages.get(int(plant.uid), [0, null])
		if sim.has_gift(plant, now) and (then[1] == null or then[1] > was):
			return {"uid": int(plant.uid)}
		if int(plant.stage) > then[0]:
			grown = {"uid": int(plant.uid)}
	return grown


## Begins close to what changed, then eases out to the whole home. A touch skips it.
func _start_close(changed: Dictionary) -> void:
	_close_for = 0.0
	if changed.is_empty():
		return
	_close_on = Vector3.INF
	if changed.has("uid"):
		_close_on = home.things[changed.uid].position + Vector3(0, 0.5, 0)
	elif home.animals.has(changed.animal):
		home.animate(_time, 0.0, Vector3(99, 0, 99), light_now() in ["dusk", "night"], false)
		_close_on = home.to_local(home.animal_middle(changed.animal))
	if _close_on != Vector3.INF:
		_close_for = 4.0  # Long enough to take in and reach for. Any touch moves on.
		# Nobody stands in front of it.
		walker.enter(free_tile_near(Vector2i(5, 5) if _close_on.x < 0.0 else Vector2i(0, 4)), home.tile_middle, open_at_home)


## Nor does he.
func _nipper_aside() -> void:
	var yaw: float = View.SHOTS.close.yaw + view.turn
	nipper.stand_back(_close_on, _close_on + Vector3(sin(yaw), 0, cos(yaw)), true)


func crab_name() -> String:
	return sim.state.crab.name if sim.state.crab.name != "" else "the giant crab"


## Where the nearest wood, stone or grass is, in words, and how to get to it.
func where_from(kind: String) -> String:
	if Materials.SPECIAL.has(kind) and not Stages.is_wanted(sim, kind):  # It has been found.
		return ""
	if sim.ashore and int(sim.state.bag.materials.get(kind, 0)) > Carry.at_hand(sim, kind):
		return words.home.stuff_at_home
	var where := sim.where_is(kind, clock.now())
	var said: Dictionary = words.home.stuff_where
	var next: String = " " + said.made_next if where.how == "made_unknown" and furniture.sets.yard.page == null else ""  # Not while they are looking at it.
	var maker := Refine.FIRST if where.how == "made_storehouse" else Refine.maker_of(kind)
	return next.insert(0, said[where.how] as String).format({"maker": "The " + content.name_of(maker).to_lower() if maker != "" else "", "tab": satchel.tab_of(maker), "there_is": said.there_is[kind], "what": said.what[kind], "crab": crab_name(), "place": content.place_in(where.place), "when": where.when})


## The same, for the start of a sentence.
func sentence_name() -> String:
	return Sayings.capital(crab_name())


func version_text() -> String:
	var version: String = ProjectSettings.get_setting("application/config/version")
	return "Version %s (%s)" % [version, build_name()]


## The build scripts write build.txt. It is absent when running from the editor.
func build_name() -> String:
	return FileAccess.get_file_as_string("res://build.txt").strip_edges() if FileAccess.file_exists("res://build.txt") else "dev"


# --- Every frame ----------------------------------------------------------------------------------------------


## For large pieces of work that can wait a frame or two, such as laying out a beach: true for whoever asks first in a frame.
func take_turn() -> bool:
	if _turn_taken == Engine.get_process_frames():
		return false
	_turn_taken = Engine.get_process_frames()
	return true


## Whether the player is in the satchel, Settings or a page, and the world is only what lies behind it. It is drawn half
## as often then, and not at all under a page that hides it, which is worked out a third as often. That saves battery, and
## the page itself stays smooth. Not while somebody talks, or while anything out there is being moved.
func _is_background() -> bool:
	return hud.is_reading() and mode in [Mode.HOME, Mode.PROW, Mode.LOOKING, Mode.SHORE] and _touches.is_empty() \
			and not hands.busy() and not postcards.is_open() and not hud.building


func _process(dt: float) -> void:
	_touch_for += minf(dt / maxf(Engine.time_scale, 0.01), 0.1)
	_reading_for = _reading_for + dt if _is_background() else 0.0
	look.behind = 0 if _reading_for < READING else (2 if look.covered else 1)
	dt = look.due(dt)
	if dt <= 0.0:
		return
	dt = minf(dt, 0.1)
	_time += dt
	if hud.is_open():
		_words_until = _time
	walker.waits = hud.comes_first()
	if _pair_moved:
		_pair_moved = false
		if _touches.size() == 2 and mode not in [Mode.LOADING, Mode.MOVING]:
			_two_fingers()
	_page = move_toward(_page, _page_to, dt * 1.7)
	look.set_page(_page)
	if mode == Mode.LOADING:
		return
	_tick_in -= dt
	_save_in -= dt
	if _tick_in <= 0.0:
		_tick_in = 1.0
		if not together.away.on():
			_tick()
	for well: bool in save_file.news():
		_saved(well)
	if sim.dirty and _save_in <= 0.0 and not save_file.is_writing():
		save(true)
	together.step(dt)
	together.outing.step_always(dt)
	towing.step(dt)
	new_shell.step(dt)
	moving_day.step(dt)
	bank_shells.step(dt)
	weather.step(dt)
	walker.pace = 1.0 if together.away.on() else Carry.pace(sim)
	person.burden = (1.0 - walker.pace) / (1.0 - Carry.SLOWEST)
	sleeping.step(dt)
	if together.away.on():
		sea_lumps.set_aside()
		together.away.step(dt)
		together.lent.work(dt)
		return
	if rooms.on():
		sea_lumps.set_aside()
		rooms.step(dt)
		return
	growth.step(dt)
	_move_crab(dt)
	if not hud.is_covered():  # What they went to do must not begin under a page, or on top of it.
		walker.step(dt)
	ashore.step(dt)
	travel.step(dt)
	shelf.step(dt)
	close.step(dt)
	beckon.step(dt)
	_aim_view(dt)
	_leave_out_hidden()
	crab.leave_out_unseen(view)
	look.leave_out_sky(view)
	hands.step(dt)
	chores.step(dt)
	arrange.step(dt)
	holding.step(dt)
	on_walls.step(dt)
	build.step(dt)
	trying.step(dt)
	cooking.step(dt)
	furniture.step(dt)
	tea.step(dt)
	chill.step(dt)
	crabs.step(dt)
	residents.step(dt)
	stories.step(dt)
	tides.step(dt)
	sea_lumps.step(dt)
	plate_finds.step(dt)
	pastimes.step(dt)
	quiet.step(dt)
	islanders.step(dt)
	whereabouts.step(dt)
	scenes.step(dt)
	scene_view.step(dt)
	story_play.step(dt)
	counts.step(dt)
	walk_mark.step(dt)
	wildlife.step(dt)
	kin.step(dt)
	silly.step(dt)
	dressing.step(dt)
	help_yourself.step(dt)
	wash_day.step(dt)
	tunes.step(dt)
	links.step(dt)
	beds.step(dt)
	field.step(dt)
	rack.step(dt)
	shop.step(dt)
	wild.step(dt)
	nipper.step(dt)
	arrivals.step(dt)
	noticing.step(dt)
	hints.step(dt)
	postcards.step(dt)
	crab_button.step(dt)
	turn_button.step(dt)
	showing.step(dt)
	var hour := shown_hour(dt)
	hud.dial.hour = hour
	hud.dial.own = light_override == ""
	var own_hour: float = pastimes.now.hour() if pastimes.now else -1.0
	look.light_scene(own_hour if own_hour >= 0.0 else hour, view, view.focus_distance, _light_yaw - 0.95)
	if travel.seated or view.shot == "vista" or quiet.sees_far():
		look.see_far()
	look.set_veil(maxf(view.veil, quiet.veil), view.held)
	_cut_shadows()
	look.set_lamps(_lamps(), view.middle())
	hud.dark = look.night
	if Engine.get_process_frames() % 10 == 0:
		hud.no_sky = _land_behind(hud.hint_at()) or (mode == Mode.SHORE and sim.walked_in == "green_pool")  # The pool has rock all round.
	_look_into_houses(mode == Mode.HOME)
	home.dusk = light_now() == "dusk"
	home.animate(_time, dt, person.position if shore == null else Vector3(99, 0, 99), light_now() in ["dusk", "night"], crab_is_moving())
	_animate_whale(dt)
	_animate_drops(dt)
	_guide()
	_label_things(dt)
	surroundings.step(dt, ashore.part().place if shore else "sea", light_now(), crab_is_moving())


## Opens the roof over whoever is in a room, at home or at a friend's. `up_here` is whether they are in the garden at all.
func _look_into_houses(up_here: bool) -> void:
	var at := here_home()
	var on := inside.looks_in(crabs.looks_in(walker.tile))
	at.houses.how = build.house_view() if build.on else (HouseView.INSIDE if hands.busy() else HouseView.WHOLE)
	at.houses.high = build.is_high() if build.on else (hands.is_high() if hands.busy() else House.is_up(on))
	at.show_inner(on, at.to_local(view.global_position), build.on or on_walls.wants_low())
	at.look_in(on if up_here and not build.on else Vector2i(-99, 0), at.to_local(view.global_position))


## From a beach the garden's shadows fall where nobody can see them, and from further inland so do the crab's. Each of
## them would be drawn all the same.
func _cut_shadows() -> void:
	var ashore_now := mode == Mode.SHORE and view.settled()
	var want := [not (ashore_now or mode == Mode.SHORE and not _shades[0]), not (ashore_now and sim.walked_in != "" and walker.tile.y < -3)]
	if want[0] != _shades[0]:
		look.set_casting(home, want[0])
	if want[1] != _shades[1]:
		look.set_casting(crab, want[1])  # The home is on its back, so that goes along.
		if want[1] and not want[0]:
			look.set_casting(home, false)
	_shades = want


func time() -> float:
	return _time


## The hour the light is showing. After a touch on the dial it runs forward through the day to the next one.
func shown_hour(dt: float) -> float:
	if postcards.lapse.is_on():
		return postcards.lapse.hour()
	if sleeping.is_on():
		return sleeping.hour()
	var to := Look.hour_of(light_override) if light_override != "" else clock.light_hour()
	if _sweep >= 1.0:
		return to
	_sweep = minf(1.0, _sweep + dt / 2.4)
	return fposmod(_sweep_from + fposmod(to - _sweep_from, 24.0) * smoothstep(0.0, 1.0, _sweep), 24.0)


## Morning, day, evening, night, and round again. The player's own time of day is one of the four.
func turn_light() -> void:
	hud.dial.touched()
	set_light(SkyDial.LIGHTS[(SkyDial.LIGHTS.find(light_now()) + 1) % 4])


## The light moves on by itself to this time of day, or back to the clock's with "".
func light_goes(to: String) -> void:
	_sweep_from = hud.dial.hour
	_sweep = 0.0
	light_override = to
	home.show_animals()


func light_says() -> String:
	if pastimes.now and pastimes.now.hour() >= 0.0:  # Down there it is always the same hour.
		return words.lights[light_now()] + words.lights.inside
	var own := GameClock.light_at(clock.light_hour())
	return words.lights[light_now()] + (words.lights.own if light_now() == own else words.lights.other)


func set_light(next: String) -> void:
	light_goes("" if next == GameClock.light_at(clock.light_hour()) else next)
	sound.play("tap")
	hud.show_light(light_now(), light_says())
	sim.mark_seen("sky")


## Told to the rules, which have no clock of their own.
func _set_dark() -> void:
	var light := GameClock.light_at(clock.light_hour())
	# A long summer evening is still an evening after eight, so nobody who comes then has to wait for winter to hear a story.
	sim.by_night = light == "night" or GameClock.light_at(clock.local_hour()) == "night"
	sim.by_dusk = light == "dusk"
	if _rested != "":
		sim.by_night = _rested == "night"
		sim.by_dusk = _rested == "dusk"


func light_now() -> String:
	return light_override if light_override != "" else GameClock.light_at(clock.light_hour())


func crab_is_moving() -> bool:
	return sim.is_walking() or (_approach > 0.0 and mode not in [Mode.WAKING, Mode.NAMING])


## The very first walk in to Long Sand, before anything has been landed on.
func is_coming_in() -> bool:
	return _approach > 0.0


## Seconds until the first walk in is over, or a little less: it slows down at the end.
func coming_in_for() -> float:
	return _approach / 1.5


func _tick() -> void:
	var now := clock.now()
	if is_behind():
		_come_back(now)
		return
	_set_dark()
	if now - sim.state.last_seen_utc > A_MOMENT:
		_carry_on(now)
	else:
		sim.tick(now)
	home.refresh()
	cooking.tick()
	chill.place()
	dressing.refresh()  # Rosy cheeks fade when the meal has worn off.


## Whether the game was away for so long that whatever was going on is over, and the player begins at home again.
func is_behind() -> bool:
	return clock.now() - sim.state.last_seen_utc > (A_WHILE if sim.seen("water") else A_MOMENT)


## A message was answered or a call taken with the game still open. Time catches up, and the player is where they were, in
## the same light, with the same page open. Of a walk the giant crab took meanwhile only the end is told.
func _carry_on(now: float) -> void:
	backup.opened(sim.state)  # Another phone may have played on.
	backup.bin.opened()
	var crab_now: Dictionary = sim.state.crab
	var was := [crab_now.place, sim.is_walking(), crab_now.next_place]
	var stood := crab_pose()
	sim.tick(now, true)
	if sim.is_walking():
		if was != [crab_now.place, true, crab_now.next_place]:
			_on_happened("left", crab_now.next_place)
	elif was[1] or was[0] != crab_now.place:
		_on_happened("arrived", crab_now.place)
	var pose := crab_pose()
	if stood[0].distance_to(pose[0]) > 1.0 and not shore:
		crab.jump_to(pose[0], pose[1])
		view.cut()
	sim.dirty = true


## The phone was put away for longer with the game still open.
func _come_back(now: float) -> void:
	var state := sim.state
	backup.opened(state)
	backup.bin.opened()
	if not sim.seen("water"):  # If only the name is missing, Nipper asks for it at home.
		sim.sleep_on(state, now)
		return
	rooms.out_now()
	light_override = ""
	_rested = ""
	hands.cancel()
	build.close()
	trying.close()
	crabs.cancel()
	quiet.wake(false)
	pastimes.leave()
	travel.leave()
	bond.cancel()
	ashore.leave_now()
	postcards.close()
	together.neighbours.keep_link()
	hud.close()
	look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS  # It rests under the credits and the privacy page.
	hud.hush()
	walker.enter(free_tile_near(walker.tile), home.tile_middle, open_at_home)  # Up from any seat, and nowhere to go.
	_set_dark()
	moods.opened(now - state.last_seen_utc)
	var changed := _changed_since(state.duplicate(true), func() -> void: sim.resume(state, now))
	home.refresh()
	home.show_animals()
	_start_close(changed)
	stories.begin()
	tides.begin()
	sea_lumps.begin()
	plate_finds.begin()
	pastimes.begin()
	islanders.begin()
	whereabouts.begin()
	cups.begin()
	bond.begin()
	_approach = 0.0  # It has long walked in, and may even have gone on from there.
	wildlife.begin()
	kin.begin()
	housemates.begin()
	silly.begin()
	album.begin()
	pictures.begin()
	var pose := crab_pose()
	crab.jump_to(pose[0], pose[1])
	set_mode(Mode.HOME)
	view.cut()
	weather.begin()


func crab_pose() -> Array:
	var c: Dictionary = sim.state.crab
	if scene_view.puts_crab():
		return scene_view.crab_pose()
	if pastimes.now and pastimes.now.has_method("crab_at"):  # It walks along with them.
		var beside: Array = pastimes.now.crab_at()
		if not beside.is_empty():
			return beside
	if _approach > 0.0:
		var a := Island.angle_of("long_sand") - _approach / Island.DOCK_AT
		return [Vector3(sin(a), 0, cos(a)) * Island.DOCK_AT, a + PI * 0.5]
	return Island.crab_pose(c.place, c.next_place if sim.is_walking() else "", sim.walk_progress(clock.now()), _wide_shell())


## How large its shell was when it last stood still. One that grows on the way goes on as it set out, or it would leap.
func _wide_shell() -> int:
	if _set_out < 0 or not sim.is_walking():
		_set_out = Grown.of(Rooms.garden(sim).terraces, sim.state)
	return _set_out


func _move_crab(dt: float) -> void:
	if crab_is_moving() and _approach > 0.0 and not scene_view.is_on():
		_approach = maxf(0.0, _approach - dt * 1.5 * clampf(_approach / 4.0, 0.25, 1.0))
		if _approach == 0.0:
			hud.say(words.arrive.long_sand)
			travel.arrived()
	var rest := crab_pose()
	_light_yaw = lerp_angle(_light_yaw, rest[1], 1.0 - exp(-dt * 3.0))
	var pose: Array = rest if scene_view.puts_crab() else ashore.pose(rest)
	var now := clock.now()
	if mode not in [Mode.WAKING, Mode.NAMING]:
		var asleep: bool = not crab_is_moving() and not sim.is_standing(now) and (now < sim.state.crab.rest_until_utc or light_now() == "night")
		crab.drowsy = asleep and mode in [Mode.HOME, Mode.LOOKING] and travel.untouched > 12.0  # A touch wakes it.
		if mode in [Mode.HOME, Mode.LOOKING] and ashore.near <= 0.0:
			crab.sit = 1.0 if growth.is_low() else 0.35 if crab.drowsy else 0.0
		travel.pose(dt)
		if mode in [Mode.SHORE, Mode.MOVING]:
			crab.lean = 0.0
			crab.stare = 1.0
			crab.wander = -1
			crab.look_at_point(person.global_position + Vector3(0, 1, 0), 0.3)
	else:
		crab.lean = 0.0
		if mode == Mode.NAMING:
			crab.stare = 1.0
			crab.look_at_point(view.global_position, 0.3)
	if mode not in [Mode.WAKING, Mode.NAMING]:
		moods.step(dt)
	crab.offer_at = ashore.claw_at() / CrabModel.SIZE
	crab.keep_clear(view.global_position, -view.global_basis.z, person.global_position + Vector3(0, 0.8, 0), mode == Mode.SHORE and crab.offer <= 0.0)
	if pastimes.now and pastimes.now.has_method("pose_crab"):  # It may have something of its own to look at.
		pastimes.now.pose_crab(crab)
	if new_shell.on():
		fit_shell(new_shell.sim, new_shell.home, now)
	else:
		fit_shell(here_sim(), here_home(), together.away.now() if here_sim() != sim else now)
	scene_view.pose_crab(dt)
	crab.step(dt, pose[0], pose[1])
	look.water.set_shader_parameter("feet", crab.feet())
	look.water.set_shader_parameter("crab", Vector2(crab.position.x, crab.position.z))
	island.show_floor(crab.position.z > Bay.NEAR)


## The shell is as large as the garden on it, at home and at a friend's.
func fit_shell(whose: Sim, garden: Home, now: float) -> void:
	crab.grow(Shell.nth(whose.state) + 1.0 if Shell.has_moved(whose.state) else Grown.amount(Rooms.garden(whose).terraces, whose.state, now), Shell.paint(whose.state), Shell.body(whose.state))
	view.grown = ceili(crab.grown)
	garden.show_ledge(now)


## Height of the ground in the world, for the camera.
func _floor_under(at: Vector3) -> float:
	if not shore:
		return island.height(at.x, at.z)
	var here := shore.to_local(at)
	return shore.floor_at(here.x, here.z)


## How high the camera must look over at a point in the world.
func _look_over(at: Vector3) -> float:
	var here := shore.to_local(at)
	return shore.sight_floor(here.x, here.z)


## The parts of the island that hills hide from here aren't drawn.
func _leave_out_hidden() -> void:
	if scene_view.seen_ashore() != "":
		island.seen_from(scene_view.seen_ashore())
	elif pastimes.is_on() and pastimes.now.sees_far():
		island.seen_from("")
	elif mode in [Mode.SHORE, Mode.PASTIME, Mode.VISITING] and shore:
		island.seen_from(shore.place)
	elif (mode == Mode.HOME and not crab_is_moving() or mode == Mode.VISITING and not here_sim().is_walking()) and view.shot in ["home", "close"] and view.settled():
		island.seen_from_home(here_sim().state.crab.place, view.looks_down() and not postcards.eyes.on)
	else:
		island.seen_from("")


func _aim_view(dt: float) -> void:
	var base := Transform3D(Basis(Vector3.UP, crab.yaw()), Vector3(crab.position.x, 0, crab.position.z))
	if walker.is_walking() and not hands.busy():  # Setting off brings the player back to the middle.
		view.slide = view.slide.lerp(Vector3.ZERO, 1.0 - exp(-dt * 2.5))
	view.keep_out = Vector4(crab.position.x, 6.0, crab.position.z, 9.5 + minf(crab.grown, 4.0)) if shore else Vector4.ZERO
	view.ground = _floor_under
	view.sight = _look_over if shore else Callable()
	view.raise(-maxf(maxf(hands.lift_view(), hud.lift_view()), build.lift_view()) * view.zoom if mode == Mode.HOME else -hud.lift_for_words() * view.zoom if mode == Mode.VISITING and shore == null else 0.0, dt)
	inside.step(dt)
	if postcards.eyes.aims(dt) or scene_view.aims(dt) or sleeping.aims(dt) or quiet.aims(dt) or close.aims(dt):
		pass
	elif mode == Mode.PASTIME:
		pastimes.aim(dt)
	elif travel.seated:
		travel.aim(dt)
	elif bank_shells.on():
		bank_shells.aim(dt)
	elif shore:
		view.follow(dt, shore.rotation.y, shore.transform * (person.position + Vector3(0, 0.9, 0)))
	elif view.shot == "lift":
		view.follow(dt, crab.yaw(), person.global_position + Vector3(0, 0.9, 0))
	elif view.shot == "claw":
		view.follow(dt, crab.yaw(), base * Vector3(-2.0, 4.6, 7.0))
	elif mode == Mode.LOOKING:
		if _touches.is_empty():
			view.turn += dt * 0.012 if not view.still else 0.0
		view.follow(dt, crab.yaw(), base * Vector3(0, 7.5, 0))
	elif mode == Mode.NAMING:
		view.follow(dt, crab.yaw(), base * Vector3(0, 8.6, 6.5))
	elif mode == Mode.WAKING and view.shot == "look":  # Until somebody wakes up: the whole crab, with the garden on it.
		view.follow(dt, crab.yaw(), base * Vector3(0, 7.5, 0))
	elif mode == Mode.WAKING:
		view.follow(dt, crab.yaw(), base * Vector3(-0.2, 9.9, 1.4))
	elif _close_for > 0.0:
		view.shot = "close"
		view.follow(dt, crab.yaw(), home.to_global(_close_on))
		_close_for -= dt
		if _close_for <= 0.0:
			_open_out(1.5)
	elif inside.is_on():
		view.follow(dt, crab.yaw(), inside.focus())
	else:
		# Between the player and the middle of their terrace, and all the way to the player when close.
		var r: Rect2i = Content.TERRACE_RECTS.get(here_sim().terrace_of(House.down(walker.tile)), Content.TERRACE_RECTS.terrace_1)
		var middle := here_home().to_global((here_home().tile_middle(r.position) + here_home().tile_middle(r.end - Vector2i.ONE)) * 0.5)
		if House.is_up(walker.tile):
			middle.y += HouseView.STOREY
		if Content.PATCHES.has(here_sim().terrace_of(walker.tile)):  # That can wind round the whole shell.
			middle = person.global_position
		var there := middle.lerp(person.global_position, 1.0 if here_home().ropes.is_riding(person) else clampf(1.5 - view.zoom, 0.5, 1.0))
		view.follow(dt, crab.yaw(), showing.focus(dressing.look_at_them(there + Vector3(0, 0.4, 0), dt)))
	inside.settle(dt)
	view.pace = lerpf(view.pace, 2.2, 1.0 - exp(-dt * 0.8))
	var close_to: bool = close.has_view() and is_instance_valid(close.node)
	var seen := close.node.global_position + Vector3(0, 0.4, 0) if close_to else shore.transform * (person.position + Vector3(0, 0.7, 0)) if shore else Vector3.ZERO
	RenderingServer.global_shader_parameter_set("g_feet", Vector4(person.global_position.x, person.global_position.y, person.global_position.z, float(person.is_visible_in_tree() or postcards.eyes.on)))
	look.keep_clear(view.position, seen, close_to or view.shot in Places.ALL or view.shot in ["shore", "pool", "dunes", "middle", "burrows", "frogs", "lamps", "vanes", "hut", "behind", "cliff", "cave"] or view.shot == "framed" and view.framed.get("clear", false))
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - dt)
		view.position += Vector3(sin(_time * 31.0), sin(_time * 37.0 + 1.0), 0) * 0.07 * minf(_shake, 1.0)
	if _knock > 0.0:
		_knock = maxf(0.0, _knock - dt * 5.0)
		view.position.y -= 0.10 * _knock * sin(_knock * 9.0)


## From close on one thing out to the whole home.
func _open_out(pace: float) -> void:
	_close_for = 0.0
	if view.shot == "close":
		view.recentre()
		view.shot = "home"
		view.pace = pace


## One sharp drop of the camera, for something heavy landing.
func knock(how_hard: float) -> void:
	_knock = how_hard if not view.still else 0.0


func shake(seconds: float) -> void:
	_shake = seconds if not view.still else 0.0


## A small tap in the hand. When to ask for one, and how hard, is at the top of play/feel.gd.
func buzz(how_hard: float) -> void:
	feel.tap(how_hard)


func _lamps() -> Array[Vector4]:
	if scene_view.on_set():
		return scene_view.lamps()
	if pastimes.now and pastimes.now.hour() >= 0.0:
		return pastimes.now.lamps()
	var out := home.lamps()
	out.append_array(shore_lamps(sim))
	out.append_array(pastimes.named("sailing").lights())
	out.append_array(pastimes.named("kayak").lights())
	out.append_array(pastimes.named("campfire").lights())
	pastimes.named("hearth").flicker(out)
	var glow := Vector3.ZERO
	if sim.state.choices.get("c_lamp") == "dark":
		var river := Island.landing("river_mouth") * Vector3(1.0, 0, 6.0)
		glow = Vector3(river.x, river.z, 1.0)
	if stories.sea_glow != Vector3.ZERO:
		glow = stories.sea_glow
	elif tides.sea_glow != Vector3.ZERO:
		glow = tides.sea_glow
	if pastimes.named("sailing").sea_glow != Vector3.ZERO:
		glow = pastimes.named("sailing").sea_glow
	look.water.set_shader_parameter("glow_at", glow)
	return out


## What burns on the beach, in this home or in the friend's they are at.
func shore_lamps(sim: Sim) -> Array[Vector4]:
	var out: Array[Vector4] = []
	if shore and shore.place == "river_mouth" and sim.state.choices.get("c_lamp") == "lit":
		var p := shore.transform * shore.lamp_position()
		out.append(Vector4(p.x, p.y, p.z, 1.6))
	if sim.state.crab.place == "river_mouth" and "s_hook" in sim.state.secrets:
		var p: Vector3 = ashore.land().transform * (Shore.HOOK + Vector3(0, -0.3, 0.12))
		out.append(Vector4(p.x, p.y, p.z, 1.2))
	if shore:
		for part: Shore in shore.parts().slice(1):
			out.append_array(part.lamps())
	if shore:
		for part: Shore in shore.parts():
			for l: Vector4 in part.own_lamps:
				var there := part.global_transform * Vector3(l.x, l.y, l.z)
				out.append(Vector4(there.x, there.y, there.z, l.w))
		out.append_array(stories.lamps())
		out.append_array(pastimes.named("lamps").lights())
	if shore and shore.place == "washing_cove":
		out.append_array(shore.lamps())
	out.append_array(new_shell.lamps())
	return out


# --- What the player is doing ---------------------------------------------------------------------------------


func set_mode(to: Mode) -> void:
	if [mode, to] in [[Mode.HOME, Mode.LOOKING], [Mode.LOOKING, Mode.HOME]]:
		view.zoom = 1.0
		view.tilt = 0.0
		view.slide = Vector3.ZERO
	elif to not in [mode, Mode.MOVING]:
		view.recentre()
	mode = to
	_leave_out_hidden()
	travel.touched()
	hud.show_dial(to not in [Mode.WAKING, Mode.NAMING, Mode.LOADING, Mode.VISITING])
	hud.show_satchel(to in [Mode.HOME, Mode.SHORE, Mode.VISITING] or (to == Mode.PROW and not sim.state.bag.gifts.is_empty()))
	match to:
		Mode.HOME:
			view.shot = "close" if _close_for > 0.0 else rooms.shot()
			if _close_for > 0.0:
				view.turn = crabs.clear_view(_close_on, Vector3.ZERO)  # Not from behind a tree.
				_nipper_aside()
		Mode.VISITING:
			view.shot = "home"
		Mode.NAMING:
			view.shot = "crab"
		Mode.LOOKING:
			view.shot = "look"
		Mode.SHORE:
			view.shot = ashore.shot()


## The home the player is standing in, and the rules that go with it: their own, or a friend's.
func here_sim() -> Sim:
	return together.away.sim if together.away.on() else sim


func here_home() -> Home:
	return together.away.home if together.away.on() else home


func open_at_home(tile: Vector2i) -> bool:
	return is_clear_but_for_plants(tile) and (here_sim().plant_at(tile).is_empty() or UnderGlass.is_overhead(here_sim(), tile))


## What somebody on foot can pass although it is not open: a plant (Walker.PLANT), one with a trunk (Walker.TREE) or a pot
## (Walker.POT). 0 if it is open, or anything else is in the way.
func among_at_home(tile: Vector2i) -> int:
	var item := here_sim().item_at(tile)
	if not item.is_empty() and content.is_planter(item.id) and content.size_of(item.id, 0) == Vector2i.ONE:
		return Walker.POT if _is_free_ground(tile) else 0
	var plant := here_sim().plant_at(tile)
	if plant.is_empty() or not is_clear_but_for_plants(tile) or UnderGlass.hangs(content, item):
		return 0
	var tags: Array = content.plants.get(plant.id, {}).get("tags", [])
	return Walker.TREE if int(plant.stage) > 0 and ("tree" in tags or plant.id == "banana") else Walker.PLANT


## What stepping over whatever is on a tile counts as (Walker.over). Low things come first, and a house or a tall machine only
## where there is nothing else.
func over_at_home(tile: Vector2i) -> int:
	var at := here_sim()
	if at.terrace_of(tile) == "" or House.is_stair(at, tile):
		return 0
	var item := at.item_at(tile)
	if item.is_empty():
		return 30
	return Walker.SQUEEZE if content.size_of(item.id, 0) == Vector2i.ONE else 10 + roundi(10.0 * clampf(ObjectModels.height(item.id), 0.0, 3.0))


func is_clear_but_for_plants(tile: Vector2i) -> bool:
	if not _is_free_ground(tile):
		return false
	var at := here_sim()
	var item := at.item_at(tile)
	return item.is_empty() or item.id == "flat_stone" and not here_home().is_basking_on(int(item.uid)) or at.goes_under(item, tile)


func _is_free_ground(tile: Vector2i) -> bool:
	var at := here_sim()
	return not (at == sim and sea_lumps.lies_on(tile) or at.terrace_of(tile) == "" or Groundwork.is_wet(at, tile) or House.is_stair(at, tile) or together.is_building_on(tile) or (islanders.is_sitting_at(tile) if at == sim else together.away.locals.is_sitting_at(tile)))


## Whether somebody can stay where they are: on open ground, or beside what grows there.
func can_stand_at_home(tile: Vector2i) -> bool:
	return open_at_home(tile) or among_at_home(tile) > 0


func free_tile_near(tile: Vector2i) -> Vector2i:
	for allowed: Callable in [open_at_home, can_stand_at_home]:  # In a garden with something on every square, among the plants.
		for r in 7:
			for x in range(-r, r + 1):
				for y in range(-r, r + 1):
					if allowed.call(tile + Vector2i(x, y)):
						return tile + Vector2i(x, y)
	return free_tile_near(House.down(tile)) if House.is_up(tile) else tile  # The floor has gone.


## Tall things would stand between the camera and the view from the front seat.
func show_shelter(on: bool) -> void:
	home.houses.visible = on
	home.lines.visible = on
	home.ropes.visible = on
	for item: Dictionary in sim.state.home.items:
		if Sizes.kind(item.id) in ["tarp_shelter", "washing_line", "hammock", "hut", "cottage", "arbour", "shell_chime", "perch_post"] or FurnitureModels.has(item.id) and ObjectModels.height(item.id) > 1.0:
			home.show_thing(int(item.uid), on)


# --- Touch ----------------------------------------------------------------------------------------------------


func fingers_down() -> int:
	return _touches.size()


## Whether this tap is surely one, and not part of looking round. People turn the view in several short strokes, and the
## smallest of those, or a finger put down to stop it, looks like a tap. Whatever takes the player away from where they
## are asks this first, and does nothing if not.
func is_sure() -> bool:
	return _slid <= SURE_SLIP and _touch_from_turn >= TURNING


## The touch in progress has become something else and will not end as a tap.
func forget_tap() -> void:
	_slid = 999.0


## Pages and sheets keep their touches to themselves, but nobody who has just touched one is about to nod off. The buttons
## beside somebody who is talking lie outside the bubble, and a touch on one of them doesn't go on with the talk.
func _input(event: InputEvent) -> void:
	if hud.has_bubble() and arrange.takes_while_talking(event):
		get_viewport().set_input_as_handled()
	if hud.is_open() and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		travel.touched()


func _unhandled_input(event: InputEvent) -> void:
	if mode in [Mode.LOADING, Mode.MOVING] or postcards.is_open() and not postcards.framing:
		_touches.clear()
		return
	if event is InputEventScreenTouch and event.long_press:  # An iPhone says this of a finger that has been down half a second. It is no new touch.
		return
	if event.is_canceled():  # The phone has taken every finger away, for a call or its own pages.
		_lose_fingers()
		return
	hints.saw(event)
	if sleeping.takes(event) or quiet.takes(event):
		_touches.clear()
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		travel.touched()
		if _hurries(event):
			return
		if event is InputEventScreenTouch and event.pressed:
			hands.hand_over()
		if not hands.busy():
			_holder = event.index
		if event.index == _holder:
			hands.finger = event.position
		if hands.busy():
			if event.index != _holder:
				hands.other_finger(event)
			elif event is InputEventScreenTouch and not event.pressed:
				_touches.clear()
				hands.let_go()
			return
		if pastimes.takes(event) or satchel.takes(event):
			_touches.clear()
			return
		if build.takes(event) or trying.takes(event) or holding.takes(event) or arrange.takes(event) or wild.takes(event):
			return
		if showing.is_on():
			showing.touched()
		if _close_for > 0.0:  # It keeps still under the finger, so a touch meets what it was meant for.
			_close_for = maxf(_close_for, 1.0)
			if event is InputEventScreenDrag and _slid > TAP_SLIP or event is InputEventScreenTouch and event.pressed and not _touches.is_empty():
				_open_out(3.0)
			elif event is InputEventScreenTouch and not event.pressed:
				_open_out.call_deferred(3.0)
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			if _touches.size() == 1:
				_touch_from = event.position
				_zooms = _time - _tapped < AGAIN and _tapped_at.distance_to(event.position) < 40.0
				_touch_from_turn = _time - _turned_at
				_touch_for = 0.0
				_slid = 0.0
				hud.note.held = hud.note.at(event.position)
				if _is_button(event.position) or together.answers.press(event.position) or hud.words_have(event.position) \
						or together.sewing.dyes_have(event.position) or postcards.framing or build.on:
					pass  # What is behind them must not be lifted, and nothing is while a postcard is being framed.
				elif mode == Mode.HOME and holding.press(event.position):  # Bare ground, and nobody on it.
					pass
				elif mode == Mode.SHORE and holding.press_ashore(event.position):  # An animal, to hear more.
					pass
				elif mode == Mode.HOME and not rooms.on() and (crabs.press(event.position) or residents.press(event.position)):
					pass
				elif mode == Mode.HOME or (mode == Mode.WAKING and _woken and not _watered):  # Lifting something would stop the walk to the seedling.
					hands.press(event.position)
				if not rooms.on() and not build.on:
					moods.press(event.position)
			else:
				_slid = 999.0
				_pair = []
				hands.unpress()
				crabs.unpress()
				residents.unpress()
				moods.let_go()
		else:
			hands.unpress()
			crabs.unpress()
			residents.unpress()
			moods.let_go()
			var was_down := _touches.erase(event.index)
			_stepped = false
			_pair = []
			hud.note.held = ""
			if was_down and _touches.is_empty():  # A quick flick can end without ever having been a drag.
				_slid = maxf(_slid, event.position.distance_to(_touch_from))
			var brief := _slid < TAP_SLIP and _touch_for < TAP_TIME and (_slid <= SURE_SLIP or _touch_from_turn >= TURNING)
			if was_down and _touches.is_empty() and (brief or mode == Mode.WAKING and not _woken) and not build.on:  # Any touch at all wakes you.
				_tapped = _time
				_tapped_at = event.position
				_tap(event.position)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		_touches[event.index] = event.position
		if _touches.size() == 2:
			_pair_moved = true
			return
		_slid = maxf(_slid, event.position.distance_to(_touch_from))
		if _slid >= TAP_SLIP:
			hands.unpress()
			crabs.unpress()
			residents.unpress()
			if not nipper.rub(_touch_from, event.position, event.relative) and not moods.strokes(event.position, _slid / maxf(_touch_for, 0.01)):
				if _zooms:
					_slide_zoom(event.relative.y)
				else:
					_drag(event.relative)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		_zoom(1.08 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else 0.92)


func since_tap() -> float:
	return _time - _tapped


func _is_button(at: Vector2) -> bool:
	return hud.dial_has(at) or hud.cog_has(at) or hud.way_home.has(at) or hud.goal_has(at) or together.button_has(at) or crab_button.has(at) or turn_button.has(at) or hud.meal.has(at) or arrivals.has(at)


## The same, with those that have their name on them.
func _leads_on(at: Vector2) -> bool:
	return _is_button(at) or hud.label_at(at) in ["Satchel", "Build", "Go ashore"]


## A touch while the view still comes in to something only brings it there. What is under the finger would be somewhere else by
## the time it lifts, so the rest of that touch means nothing.
func _hurries(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.pressed and _hurrying < 0 and _touches.is_empty() and not hands.busy() and mode != Mode.WAKING and not postcards.framing and not pastimes.is_on() \
			and not _leads_on(event.position) and view.hurry():
		showing.hurried()
		_hurrying = event.index
		return true
	if _hurrying < 0 or event.index != _hurrying:
		return false
	if event is InputEventScreenTouch:
		_hurrying = -1
		return not event.pressed
	return true


## One finger turns the scene round the player.
func _drag(by: Vector2) -> void:
	if postcards.framing:
		postcards.turned(by)
		return
	travel.dragged()
	if view.can_move():
		_turned_at = _time
		view.spin(by)
		sim.mark_seen("turned")
		hints.turned_ago = 0.0


## A tap and then a slide on the same spot does what a pinch does, as in map apps, for whoever has one thumb free. Down is
## closer. It stops where a pinch would step into another view.
func _slide_zoom(by: float) -> void:
	if postcards.framing:
		_zoom(exp(-by * 0.008))
		return
	if not view.can_move():
		return
	travel.dragged(false)
	_turned_at = _time
	var was := mode
	_zoom(exp(-by * 0.008))
	if mode != was:
		_zooms = false


## Two fingers do three things at once, as in map apps: pinch to zoom, twist to turn, and slide to look further off.
## Twisting and pinching each wait for a clear start, so sliding does not wobble. This runs once a frame, when both
## fingers have reported: they arrive one at a time, and the gap between them looks like a twist.
func _two_fingers() -> void:
	var at: Array = _touches.values()
	var across: Vector2 = at[1] - at[0]
	var now := [(at[0] + at[1]) * 0.5, maxf(across.length(), 20.0), across.angle()]
	if _pair.is_empty():
		_twisted = 0.0
		_pinched = 0.0
	elif postcards.framing:
		_pinched += log(_pair[1] / now[1])
		postcards.turned(now[0] - _pair[0])
		if absf(_pinched) > 0.05:
			_zoom(_pair[1] / now[1])
	elif view.can_move():
		_turned_at = _time
		var angle := wrapf(now[2] - _pair[2], -PI, PI)
		var spread: float = log(_pair[1] / now[1])
		_twisted += angle
		_pinched += spread
		if absf(_twisted) > 0.13:
			view.twist(angle)
			travel.dragged()
		view.drag(now[0] - _pair[0])
		if absf(_pinched) > 0.05 and not _stepped:
			_zoom(exp(spread))
		sim.mark_seen("turned")
		hints.turned_ago = 0.0
	_pair = now


## Pulling right out from the garden steps back to see the whole crab, and pushing in from there comes home. From the
## front seat it stands you up again.
func _zoom(factor: float) -> void:
	if postcards.framing:
		postcards.zoomed(factor)
		return
	if not view.can_move():
		return
	var past := view.pinch(factor)
	var was := mode
	if inside.pinched(past):
		_pair = []
		_stepped = _touches.size() > 1
	elif rooms.on():
		if past > 1.02:
			rooms.leave()
	elif mode == Mode.HOME and past > 1.02:
		set_mode(Mode.LOOKING)
	elif mode == Mode.LOOKING and past < 0.98:
		set_mode(Mode.HOME)
	elif mode == Mode.PROW and past > 1.02 and not travel.busy:
		travel.leave()
	if mode != was:
		_pair = []
		_stepped = _touches.size() > 1


func screen_gap(world: Vector3, at: Vector2) -> float:
	if view.is_position_behind(world):
		return INF
	return view.unproject_position(world).distance_to(at)


func _tap(at: Vector2) -> void:
	if mode in [Mode.HOME, Mode.VISITING] and furniture.sets.ropes.skip():
		return
	showing.tapped(at)
	if postcards.framing:
		if hud.dial_has(at):
			turn_light()
		else:
			postcards.tap(at)
		return
	if _time - _words_until < 0.6:  # One touch too many at the end of a talk must not send you anywhere.
		return
	if mode == Mode.SHORE and crabs.busy():  # Whatever is touched, somebody coming out is seen first.
		crabs.tap_ashore(at)
		return
	if mode != Mode.WAKING and hud.dial_has(at):
		turn_light()
		return
	if mode != Mode.WAKING and hud.cog_has(at):
		sound.effect("tap", 1.0, 0.5)
		tell_us.look()
		open_settings()
		return
	if mode in [Mode.SHORE, Mode.VISITING] and hud.way_home.has(at):
		sound.effect("tap", 1.0, 0.5)
		if together.away.on() and shore:
			together.away.go_up()
		elif together.away.indoors.on():
			together.away.indoors.leave()
		elif together.away.on():
			together.open_page()  # It asks, because a stray touch must not end a visit.
		else:
			ashore.walk_home()
		return
	if mode == Mode.HOME and hud.way_home.has(at):
		sound.effect("tap", 1.0, 0.5)
		inside.go_out()
		return
	if rooms.on():
		rooms.tap(at, view.project_ray_origin(at), view.project_ray_normal(at))
		return
	if arrivals.has(at):
		_one_touch()
		arrivals.tap()
		return
	if mode != Mode.WAKING and hud.goal_has(at):
		_one_touch()
		nipper.touched_line()
		return
	if crab_button.has(at):
		crab_button.tap()
		return
	if hud.words_have(at) and not _leads_on(at):  # Read already. What is behind them was not meant, unless it is there to be touched on a beach.
		hud.hush()
		if mode != Mode.SHORE or not ashore.has_under(at):
			return
	if hud.meal.has(at):
		cooking.tell()
		return
	if turn_button.has(at):
		turn_button.tap()
		return
	if beckon.tap(at):
		return
	if mode in [Mode.HOME, Mode.SHORE, Mode.VISITING] and (together.sewing.pick_dye(at) or together.tap(at)):
		return
	var origin := view.project_ray_origin(at)
	var ray := view.project_ray_normal(at)
	var label := hud.label_at(at)
	if wildlife.naming.tap_name(label):
		return
	if _called_at().has(label) or inside.names(label):  # The name of a thing leads nowhere. What is under it is wanted.
		label = ""
	if label in ["Go ashore", crab_name()] and (mode == Mode.SHORE or here_home().tile_under(origin, ray) != null or not hands.thing_at(at).is_empty()):
		label = ""  # These two lie wherever the view puts them. In front of the garden, the garden is meant.
	if label in ["Go ashore", crab_name()] and hud.is_aside(label):
		turn_towards(ashore.beach_middle() if label == "Go ashore" else crab.eyes_position())
		return
	match label:
		"":
			pass
		"Go ashore":
			if together.away.on():
				together.away.go_down()
			else:
				ashore.go_down()
			return
		"Satchel":
			if hud.satchel_shown():
				satchel.open()
			return
		"Build":
			build.open()
			return
		_:
			if mode == Mode.HOME:
				if label != crab_name() or not travel.offer_present():
					travel.go()
				return
	if mode == Mode.HOME and moving_day.tap(at):
		return
	match mode:
		Mode.WAKING:
			_first_touch(at)
		Mode.HOME:
			_tap_home(at, origin, ray)
		Mode.SHORE:
			if bank_shells.on():
				bank_shells.tapped()
			else:
				ashore.tap(at, origin, ray)
		Mode.LOOKING:
			if moving_day.tap(at):
				pass
			elif new_shell.on():
				new_shell.tapped()
			elif not together.neighbours.tap_far(at):
				set_mode(Mode.HOME)
		Mode.PROW:
			travel.tap(at, origin, ray)
		Mode.VISITING:
			together.away.tap(at, origin, ray)


## Whether a page or a sheet was still open a moment ago, so that this may be the second of two quick touches on it.
func just_closed() -> bool:
	return _time - _words_until < 0.3


## Something comes or goes with this touch. A quick second one must not go to what is there now.
func _one_touch() -> void:
	_words_until = maxf(_words_until, _time - 0.3)


func _keep_option(what: String, value: Variant) -> void:
	if not sim.state.has("options"):
		sim.state.options = {}
	sim.state.options[what] = value
	sim.dirty = true


## Whether the thing touched last stands in front of all of a plant.
func is_hidden(plant: Dictionary) -> bool:
	return [0.2, 0.5, 0.9].all(func(up: float) -> bool:
		return hands.hides(home.things[int(plant.uid)].global_position + Vector3(0, PlantModels.height(plant.id, int(plant.stage)) * up, 0)))


func _is_ready(plant: Dictionary) -> bool:
	return plant.has("stage") and content.plants.has(plant.id) and (sim.has_gift(plant, clock.now()) or sim.can_care(plant))


func _tap_home(at: Vector2, origin: Vector3, ray: Vector3) -> void:
	var said := sim.by_uid(_called.get("uid", -1)) if _says_what_to_do_at(at) else {}
	_called = {}
	if arrange.tapped(at):
		return
	if not said.is_empty():
		if said.has("stage"):
			_tend(said)
		else:
			_touch_thing(said)
		return
	var thing := hands.thing_at(at)
	if stories.tap_between(at) or stories.tap_home(at) or (thing.is_empty() or content.layer_of(thing.id) in [Content.GROUND, Content.LAND]) and links.tap_home(at):
		return
	if inside.tap_door(at, hands.gap_to_thing if not thing.is_empty() else INF):
		return
	var tile: Variant = home.tile_under(origin, ray)
	var walled := tile == null or not inside.reaches(tile)  # A touch on the wall or the ceiling of the room they are in.
	if inside.is_on() and walled:
		tile = null
	walled = walled and inside.walls_in()
	if thing.is_empty() and tile != null and _go_in(tile):
		return
	var ready := thing
	if not _is_ready(ready) and tile != null and not UnderGlass.is_overhead(sim, tile):  # The ground under a pot that hangs is only ground.
		var grows: Array = sim.plants_at(tile)
		ready = {} if grows.is_empty() or grows.any(func(p: Dictionary) -> bool: return p == thing) else grows[maxi(0, grows.find_custom(_is_ready))]
		if _is_ready(ready) and thing != sim.item_at(tile) and is_hidden(ready):  # Not from behind a house.
			ready = {}
	if not _is_ready(ready) and thing.get("id") == "pot":
		ready = sim.plant_at(Sim.tile_of(thing))  # What grows in a pot is meant by a touch on the pot.
	if not _is_ready(ready) or tile != null and ready == thing and ready not in sim.plants_at(tile) and crabs.is_touched(at, hands.gap_to_thing):
		ready = {}
	if crabs.helping.tap(at, hands.gap_to_thing):  # One that stands there with a watering can is what the touch is for, whatever grows beside it.
		return
	# A touch on something being put together or planted lends a hand.
	if not thing.is_empty() and (ready.is_empty() or ready == thing) and chores.help(int(thing.uid)):
		if thing.has("stage") and sim.can_care(thing):  # Whoever touches a seedling wants it watered, too.
			chores.tend(thing, "water")
		_call(thing)
		return
	var edge := thing if content.layer_of(thing.get("id", "")) == Content.RIM else {}
	if content.layer_of(thing.get("id", "")) in [Content.LAND, Content.RIM] and not Rims.stands(thing.id):  # Only ground, and what lies along it. Held, they lift.
		thing = {}
	if tea_guests.tap(at, thing, hands.gap_to_thing):
		return
	if not walled and (tides.tap_home(at) or sea_lumps.tap_home(at) or islanders.tap_home(at) or whereabouts.tap(at, minf(REACH, hands.gap_to_thing))):
		return
	if not walled and (together.neighbours.tap_far(at) or tile == null and thing.is_empty() and new_shell.tap(origin, ray, ashore.crab_along(origin, ray))):
		return
	if residents.is_hailed(at, ready):  # They may stand right beside a plant that is ready, and be what the player came to touch.
		return
	# Something ready to tend comes first, whatever happens to be sitting beside it.
	if not ready.is_empty():
		_tend(ready)
		return
	if not walled and story_play.tap_home(at, minf(REACH, hands.gap_to_thing)):
		return
	if residents.tap_home(at) or crabs.tap_home(at, thing):
		return
	var on_me := screen_gap(person.global_position + Vector3(0, 0.9, 0), at)
	if thing.is_empty():  # The head too, which is far from the middle when seen from close by. What stands behind it goes first.
		var on_head := screen_gap(person.face(), at)
		if not wildlife.visitor_at(at, on_head):
			on_me = minf(on_me, on_head)
	# A touch on yourself puts the view back, unless it is nearer the middle of something beside you.
	var me: bool = (person.action == "" or person.action in PersonModel.SITS) and on_me < 24.0 and on_me < hands.gap_to_thing and not hands.hides(person.global_position)
	if nipper.touched_by(at, thing) and not (me and on_me < screen_gap(nipper.head(), at)) and not wildlife.visitor_at(at, minf(hands.gap_to_thing - 12.0, screen_gap(nipper.head(), at))):
		nipper.ask()
		return
	if thing.is_empty() and not walled and pastimes.tap_home(at, origin, ray):
		return
	if not walled and travel.eye_gap(at) < minf(Travel.EYE_REACH if thing.is_empty() else 36.0, on_me if on_me < 24.0 else INF) and not hands.hides(crab.eyes_position()):
		if is_sure() and not travel.offer_present():
			travel.go()
		return
	if thing.is_empty() and not walled and ashore.touch_hook(at):
		return
	if me:
		if person.action != "":  # And gets you up, if you were sitting.
			walker.stop()
		else:
			noticing.greet()
			arrange.beside_me()
		sound.play("tap")
		view.recentre()
		return
	if kin.tap_home(at, minf(REACH * 0.75, hands.gap_to_thing - 6.0)):
		return
	if wildlife.tap_home(at, hands.gap_to_thing - 12.0):
		return
	# Moths sleep on the lantern and frogs sit in the bowl, and it is mostly the lantern or the bowl that is wanted.
	for id: String in home.animals:
		if wildlife.is_on(id, at):
			if whereabouts.regular(id, home.animals[id]):
				return
			if Kin.settled(sim, id).is_empty():  # Only looking in. What it has to say is for a hold (play/hold_ground.gd).
				if wildlife.naming.is_in_the_way():
					continue
				wildlife.naming.touch_regular(id, home.animals[id])
				return
			if not kin.touch_settled(id):
				wildlife.regular(home.animals[id], id, Sayings.turn(sim, "touch " + id, words.creatures_home[id][sim.creature_step(id)]))
			return
	if home.bartle and screen_gap(home.bartle.global_position + Vector3(0, 0.7, 0), at) < REACH:
		known.seek.up_to(home.bartle, islanders.talk.bind("bartle", "home"))
		return
	if thing.get("id") == Friends.BLANKET:
		_call(thing)
		together.use(thing)
		return
	if tile != null and furniture.touch_ground(thing, tile, at):
		_call(thing)
		return
	if tile != null and content.is_ground(thing.get("id", "")) and ObjectModels.is_seat(thing.id) and open_at_home(tile):
		_call(thing)
		uses.sit(thing, Callable(), tile)
		return
	if thing.is_empty() and together.neighbours.tap_prints(at):
		return
	if thing.is_empty() and tile != null:
		thing = edge
	if tile != null and content.is_planter(thing.get("id", "")) and sim.item_at(tile) == thing and not UnderGlass.is_bed(sim, thing, tile) and walker.tile != tile:
		thing = {}  # Into the walk between the beds.
	if not thing.is_empty() and thing_to_walk_on(thing) and walker.tile != tile:
		_call_once(thing)
		thing = {}  # Paths are for walking on. Tap again when you are standing there.
	if not thing.is_empty():
		if thing.has("stage"):
			_tend(thing)
		else:
			_touch_thing(thing)
	elif walled:
		sound.play("tap")
	elif tile != null and _climb(tile):
		pass
	elif tile != null:
		sound.play("step")
		walker.go([tile] as Array[Vector2i], false)
	elif _touch_crust(origin, ray):
		pass
	elif not is_sure() and (ashore.crab_along(origin, ray) == INF or screen_gap(home.global_transform * (Home.LADDER + Vector3(0, 0.3, 0.4)), at) < REACH):
		pass  # The beach, the coast and the far places all go somewhere.
	elif ashore.beach_under(origin, ray) or screen_gap(home.global_transform * (Home.LADDER + Vector3(0, 0.3, 0.4)), at) < REACH:
		sound.play("tap")
		ashore.go_down()
	elif not crab_is_moving() and travel.place_at(at) != "":
		sound.play("tap")
		travel.go_and_show(travel.place_at(at))
	elif ashore.coast_under(origin, ray):
		sound.play("tap")
		ashore.go_down()
	elif ashore.crab_along(origin, ray) < INF:
		travel.touch_shell(origin + ray * ashore.crab_along(origin, ray), moods.touch(at))
	elif ray.y < -0.01:
		_touch_sea(origin + ray * (origin.y / -ray.y))


## A touch on the stairs goes up or down them.
func _climb(tile: Vector2i) -> bool:
	if not House.is_stair(here_sim(), tile):
		return false
	var to := House.other_end(here_sim(), tile) if House.is_up(tile) == House.is_up(walker.tile) else tile
	inside.went("stairs")
	var beside: Array[Vector2i] = []
	beside.assign(Rims.SIDES.map(func(way: Vector2i) -> Vector2i: return to + way).filter(func(t: Vector2i) -> bool: return open_at_home(t) and House.can_cross(here_sim(), to, t - to)))
	if beside.is_empty():
		return false
	sound.play("step")
	walker.go(beside, false)
	return true


## A touch on a house with its roof on goes inside.
func _go_in(tile: Vector2i) -> bool:
	var free: Array[Vector2i] = []
	var floor: Array = here_home().houses.shut_round(tile)
	free.assign(floor.filter(open_at_home))
	if House.is_up(tile) and walker.find_path(walker.tile, free.reduce(func(all: Dictionary, t: Vector2i) -> Dictionary: return all.merged({t: true}), {}), {}, {}, true).is_empty():
		return _go_in(House.down(tile))  # No stairs lead up there, so into the room below it.
	if free.is_empty():
		return _say_is_full(floor, tile)
	free.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - tile).length_squared() < (b - tile).length_squared())
	arrange.clear()
	sound.play("step")
	walker.go([free[0]] as Array[Vector2i], false)
	return true


## A house with something on every square of its floor lets nobody in, and from outside nobody can see why.
func _say_is_full(floor: Array, tile: Vector2i) -> bool:
	var near := floor.duplicate()
	near.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - tile).length_squared() < (b - tile).length_squared())
	for t: Vector2i in near:
		var item := here_sim().item_at(t)
		if not item.is_empty():
			arrange.clear()
			sound.play("knock")
			nipper.say((words.hints.house_no_standing as String).format({"thing": content.name_of(item.id).to_lower()}))
			return true
	return false


## Old crust with garden under it, which comes off once it is loose, or new shell.
func _touch_crust(origin: Vector3, ray: Vector3) -> bool:
	var id: String = home.crust_under(origin, ray)
	if id == "":
		return false
	if id in Grown.GROUND:
		ledge.touch(id)
		return true
	ledge.touch_crust(id)
	return true


## The crab chooses its own way, so a touch on the water does not send it there. It looks, and Nipper says what does work.
func _touch_sea(where: Vector3) -> void:
	sound.play("tap")
	crab.look_at_point(where, 2.5)
	if ashore.about_the_sea():
		return
	if ideas_on and not sim.is_walking() and not is_coming_in() and _sea_asked < 2:
		_sea_asked += 1
		nipper.say(words.steps.water)


# --- Tending --------------------------------------------------------------------------------------------------


## The first time in words, and then only now and again: the seedling stirs each time, and Nipper points at it.
func _nudge() -> void:
	if _nudges % 4 == 0:
		nipper.say(words.nipper.nudge)
	_nudges += 1


## Whether sea or a hill is behind a point on the screen, and no sky.
func _land_behind(at: Vector2) -> bool:
	var way := view.project_ray_normal(at)
	if way.y < -0.04:
		return true
	var p := view.global_position
	for i in 45:
		p += way * 4.0
		if island.height(p.x, p.z) > p.y:
			return true
	return false


## The angle nearest to this one from which no part of the giant crab hides the player or what they are being shown,
## no log or rock on the beach hides that either, and no ice stands in the way.
func _clear_of_crab(to: float, world: Vector3, at := "") -> float:
	var middle: Vector3 = person.global_position + Vector3(0, 0.9, 0)
	var eye := view.global_position - middle
	var half := 1.0 / view.get_camera_projection().x.x  # Of the picture's width, one step away.
	var best := to
	var fewest := 99
	for i in range(0, 8):
		for way: float in [i * 0.2, i * -0.2]:
			var from := middle + eye.rotated(Vector3.UP, to + way - view.turn)
			var hidden := 0
			for part: Array in crab.limbs():
				var inside: Transform3D = part[0].affine_inverse()
				var box: AABB = part[1]
				for p: Vector3 in [middle, world + Vector3(0, 0.4, 0)]:
					if box.has_point(inside * from) or box.intersects_segment(inside * p, inside * from):
						hidden += 1
			if shore.berg:  # The tall ice is as good at hiding things as the crab is.
				for p: Vector3 in [middle, world + Vector3(0, 0.4, 0)]:
					hidden += 2 * int(Iceberg.hides(shore.to_local(p), shore.to_local(from)))
			hidden += int(shore.hides(world + Vector3(0, 0.15, 0), from)) + int(is_behind_us(world, from))
			hidden += 3 * int(not shore.shows_front(at, from))
			var ahead := Vector2(middle.x - from.x, middle.z - from.z)
			if absf(ahead.angle_to(Vector2(world.x - from.x, world.z - from.z))) > atan(0.8 * half):  # Out of the picture.
				hidden += 3
			if hidden < fewest:
				fewest = hidden
				best = to + way
	return best


## Whether the player or Nipper stands between something low and the eye.
func is_behind_us(world: Vector3, from: Vector3) -> bool:
	for who: Array in [[person.global_position, 1.8, 0.6], [nipper.stands_at(), 0.7, 0.65]]:
		var near := Geometry3D.get_closest_points_between_segments(world + Vector3(0, 0.15, 0), from, who[0], who[0] + Vector3(0, who[1], 0))
		if near[0].distance_to(near[1]) < who[2] and near[0].distance_to(world) > 0.5:
			return true
	return false


## Brings something into the picture by turning round the player.
## `aside` keeps the player from standing right in front of something near, on the side further from the crab's legs.
## `at` is the spot it is, for what has a front (Shore.FACES).
func turn_towards(world: Vector3, aside := 0.0, at := "") -> void:
	if not view.can_move():
		return
	var away: Vector3 = person.global_position - world
	var base: float = shore.rotation.y if shore else crab.yaw()
	var from_crab: Vector3 = person.global_position - crab.position
	if away.length() > 5.0:
		aside = 0.0
	if wrapf(atan2(from_crab.x, from_crab.z) - atan2(away.x, away.z), -PI, PI) < 0.0:
		aside = -aside
	if shore and shore.front_of(at) != Vector3.ZERO:
		away = away.normalized() + shore.global_basis * shore.front_of(at)
	var to: float = atan2(away.x, away.z) - base - view.want().yaw + aside
	if view.shot == "cave":  # The view stays on the open side, or it would be of the back of a wall.
		to = clampf(wrapf(to, -PI, PI), -0.3, 0.3)
	elif shore and world != crab.position:
		to = _clear_of_crab(to, world, at)
	view.swing(to, 0.9)


## A touch on a plant waters it if it is dry, and otherwise walks over to it. Picking and digging up are chosen from what
## holding it lays out (play/arrange.gd, `held`), never what a stray touch does.
func _tend(plant: Dictionary) -> void:
	_call(plant)
	var now := clock.now()
	if not content.plants.has(plant.id) or not (sim.has_gift(plant, now) or sim.can_care(plant)):
		_touch_thing(plant)
		calling.says_hold(plant)
		_walk_up_to(plant)
		return
	home.pop(int(plant.uid), 0.06, false)
	if sim.has_gift(plant, now):
		sound.play("tap")
		calling.says_hold(plant)
		_walk_up_to(plant)
		return
	chores.tend(plant, "water")
	arrange.tending(plant)


## A plant that needs nothing is gone to all the same, or a garden full of them would be a place nobody can go.
func _walk_up_to(plant: Dictionary) -> void:
	var gap := (Sim.tile_of(plant) - walker.tile).abs()
	if not is_sure() or person.action not in [""] + PersonModel.SITS or chores.busy() or maxi(gap.x, gap.y) <= 1 or mode != Mode.HOME:
		return
	sound.play("step")
	walker.go([Sim.tile_of(plant)] as Array[Vector2i], true)


func _water(plant: Dictionary) -> void:
	person.action = "water"
	sound.play("water")
	drip(home.things[int(plant.uid)].global_position)
	var here := homes
	await get_tree().create_timer(1.1).timeout
	if here != homes:
		return
	if person.action == "water":
		person.action = ""
	if sim.care(plant, clock.now()):
		home.refresh()
		home.pop(int(plant.uid), 0.22)
		sound.play("grow")
		buzz(0.15)
		if Kitchen.is_fed(sim, clock.now()):
			hud.meal.pop()
		kin.saw("water")
		crabs.helping.saw(Sim.tile_of(plant))


func _pick(plant: Dictionary) -> void:
	person.action = "pick"
	var here := homes
	await get_tree().create_timer(0.5).timeout
	if here != homes:
		return
	if person.action == "pick":
		person.action = ""
	if take_ripe(plant):
		kin.saw("pick")
		arrange.picked(plant, _last_pick)


## What a plant has to give flies into the satchel. Returns whether there was any.
func take_ripe(plant: Dictionary) -> bool:
	var got := sim.pick(plant, clock.now())
	if got.is_empty():
		return false
	_last_pick = got
	home.refresh()
	home.pop(int(plant.uid), 0.25)
	sound.play("pick")
	var flying := Node3D.new()
	add_child(flying)
	look.put_mesh(PlantModels.gift(plant.id), flying)
	flying.global_transform = home.global_transform * home.rest_of(plant)
	into_satchel(flying, flying.queue_free)
	var gift: String = content.plants[plant.id].gift
	hud.got("%s%s%s" % [Sayings.capital(gift), ["", "", words.links.twice, words.links.thrice, words.links.four][clampi(int(got.n), 0, 4)], words.links.crossed % content.name_of(got.crossed).to_lower() if got.crossed != "" else (", and a " + Cuttings.seed_word(plant.id) if got.seed else "") + _bark(got.more)])
	pastimes.wool_came(Fleece.of_heads(plant.id, int(got.n)))
	return true


## A second line for what else came with it.
func _bark(more: Dictionary) -> String:
	return words.cuttings.bark % int(more.fibre) if more.has("fibre") else ""


## Something picked up flies to the satchel, which takes it with a bump.
func into_satchel(node: Node3D, then: Callable) -> void:
	var from := node.global_position
	var corner := hud.satchel.position + hud.satchel.size * 0.5
	var to := view.project_ray_origin(corner) + view.project_ray_normal(corner) * view.focus_distance * 0.6
	buzz(0.18)
	var t := node.create_tween()
	t.tween_method(func(k: float) -> void:
		node.global_position = from.lerp(to, k * k) + Vector3(0, 1.2 * sin(k * PI), 0), 0.0, 1.0, 0.5)
	t.parallel().tween_property(node, "scale", Vector3.ONE * 0.35, 0.5).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		hud.bump()
		then.call())


## The satchel looks as full as it is.
func fill_satchel() -> void:
	var pack := Carry.on_back(sim)
	var full := Carry.looks(sim)
	var key := Thumbs.satchel_key(full, pack)
	if pack != "" and not hud.thumbs.has(key):
		Thumbs.add(hud.thumbs, look, self, key, Thumbs.pack_job(full, pack), hud.satchel.texture)  # A moment later it is there.
	hud.satchel.texture = hud.thumbs.get(key, hud.thumbs.get(Thumbs.satchel_key(full)))


## Tapping a thing that needs nothing: it answers with its own sound and one line, a different one each time.
func _touch_thing(thing: Dictionary) -> void:
	if story_play.touches(thing):
		return
	_call(thing)
	if words.touches.has(thing.id):
		sim.mark_seen("touched:" + Sizes.kind(thing.id))
	if crabs.touch_thing(thing):
		return
	var uid := int(thing.uid)
	home.pop(uid, 0.10, false)
	hands.touched(thing.id)
	if not thing.has("stage") and uses.touch(thing, hands.finger):
		return
	hands.keep_warm(uid)  # It has nothing to do for them, so what can be done with it is laid out: turn it, put it away.
	var lines := []
	var day := Time.get_date_dict_from_unix_time(int(thing.get("placed_utc", thing.get("planted_utc", 0)) + GameClock.zone()))
	var date := "%d %s" % [day.day, ["", "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][day.month]]
	if thing.has("stage") and content.plants.has(thing.id):
		lines = [_when_ready(thing), words.plants.get(thing.id, ""), "%s from %s, planted on %s." % [content.name_of(thing.id), content.place_in(thing.from_place), date]]
		if thing.get("memory") == "here_before":
			lines[2] = "Somebody planted it here before you came."
		elif Fruits.is_one(thing.id) or Cuttings.is_one(thing.id) and content.place_in(thing.from_place) == "":  # No beach has one, so it isn't from where the crab happened to stand.
			lines[2] = "%s, planted on %s." % [content.name_of(thing.id), date]
	elif content.objects.has(thing.id):
		var cost := Either.paid(content, thing)
		var stuff: String = "it came" if cost.is_empty() else words.home.stuff_where.what[cost.keys()[0]]
		lines = [words.objects.get(thing.id, ""), "%s from %s, put here on %s." % [Sayings.capital(stuff), content.place_in(thing.from_place), date]]
		if thing.get("memory") == "here_before":
			lines[1] = "It was here before you were."
		if thing.get("memory") == "first_whale":
			lines.push_front("A whale once passed over it.")
	else:
		lines = ["Something from a newer version of the game. It is safe here."]
	if thing.id != "pot" and not thing.has("stage") and uses.has_soil(thing):
		lines.push_front(words.home.planter)
	if not sim.seen("lifted"):
		lines.insert(1, "Hold it for a moment to lift it.")
	lines = lines.filter(func(l: String) -> bool: return l != "")
	_looked_at[uid] = int(_looked_at.get(uid, -1)) + 1
	hud.say(lines[_looked_at[uid] % lines.size()], 4.0)


func _when_ready(plant: Dictionary) -> String:
	var at: Variant = plant.gift_ready_utc if sim.is_grown(plant) else plant.stage_ready_utc
	if at == null:
		return ""
	var when := Guide.in_words((at - clock.now()) / 3600.0, clock.local_hour())
	return ("More %s %s." % [content.plants[plant.id].gift, when]) if sim.is_grown(plant) else "Bigger %s." % when


## Walks round to the open side, then gets on. Things you lie on can be reached from either side.
func _use(item: Dictionary, then := Callable()) -> void:
	var at := here_sim()
	var cells := at.cells(item.id, Sim.tile_of(item), int(item.turn))
	var seat := together.free_seat(item)
	if seat.is_empty():
		return
	var out := (here_home().way_out(item) * Vector3(0, 0, 1)).round()
	var front := Vector2i(int(out.x), int(out.z))
	var from: Array[Vector2i] = []
	for side: int in [1, -1] if item.id in ["hammock", "feast_table"] else [1]:
		for cell in cells:
			var t: Vector2i = cell + front * side
			if t not in cells and open_at_home(t) and at.terrace_of(t) == at.terrace_of(cell) and here_home().can_cross(cell, front * side):
				from.append(t)
	if from.is_empty() or not walker.has_way(from):  # From another side, if there is a way to that on the same level.
		from.clear()
		for cell in cells:
			for side: Vector2i in Rims.SIDES:
				var t: Vector2i = cell + side
				if t not in cells and (open_at_home(t) or among_at_home(t) > 0) and at.terrace_of(t) == at.terrace_of(cell) and here_home().can_cross(cell, side):
					from.append(t)
		if not walker.has_way(from):
			from.clear()
	var stood := [Sim.tile_of(item), int(item.turn)]
	(housemates if rooms.on() else kin).make_room(int(item.uid))
	var on := func() -> void:
		var now := at.by_uid(int(item.uid))
		if not now.is_empty() and [Sim.tile_of(now), int(now.turn)] != stood:  # It has been moved since. Go after it.
			_use(now, then)
			return
		seat = together.free_seat(item)
		if now.is_empty() or not here_home().things.has(int(item.uid)) or seat.is_empty() or House.is_up(walker.tile) != House.is_up(Sim.tile_of(now)):
			return
		# Where it stands by now, which with friends can be a moment before it is seen to have been moved there.
		walker.take_seat(Transform3D(here_home().way_out(item) * Basis(Vector3.UP, seat[1]), here_home().rest_of(now).origin + here_home().way_out(item) * seat[0]), seat[2])
		together.sat_on(item)
		here_home().pop(int(item.uid), 0.06, false)
		TouchSounds.sat(sound, item.id)
		if then.is_valid():
			then.call()
	walker.go(from if not from.is_empty() else cells, from.is_empty(), on)


func _lie_down(item: Dictionary) -> void:
	_use(item, func() -> void:
		wash_day.enjoy(item)
		sleeping.ask()
		quiet.lies_down())


## Whoever stays in the hammock looks up at the sky. In a room there is none, and they just lie there.
func lie_back() -> void:
	hud.close()
	if not rooms.on():
		pastimes.named("stars").start()


## As light or dark as it is, whatever the clock says.
func get_up() -> void:
	_get_up(light_override)


## The time of day the player has slept or rested until. For the story it is that, whatever the clock says, until the game is closed.
func rest_until(light: String) -> void:
	_rested = light
	light_override = "" if light == GameClock.light_at(clock.light_hour()) else light
	_set_dark()
	home.show_animals()


func _get_up(to_light: String) -> void:
	hud.close()
	set_mode(Mode.MOVING)
	await _turn_page(func() -> void:
		light_override = to_light
		walker.enter(walker.tile, home.tile_middle, open_at_home)
		home.show_animals())
	set_mode(Mode.HOME)
	furniture.sets.parlour.slept()


func _turn_page(change: Callable) -> void:
	_page_to = 1.0
	while _page < 1.0:
		await get_tree().process_frame
	change.call()
	for i in 3:
		await get_tree().process_frame
	_page_to = 0.0


# --- The crab -------------------------------------------------------------------------------------------------


var _hummed := -99.0


## Only for a hand that meant it: a touch on an eye or its face from the seat, or a stroke there. It hums low, and not every
## time.
func scratch() -> void:
	sim.scratch()
	crab.happy = 2.5
	if time() - _hummed > 6.0:
		_hummed = time()
		sound.effect("crab", 0.8, 0.4)
	bond.scratched()


## Somebody eats: a few bites, one after another. Low for somebody large, high for somebody small.
func munch(bites: int, pitch: float, loud: float) -> void:
	var here := homes
	for i in bites:
		if here == homes:
			sound.effect("munch", pitch * (1.0 + 0.05 * i), loud)
		await get_tree().create_timer(0.55).timeout


func give(id: String) -> void:
	if not sim.give_gift(id):
		return
	crab.happy = 3.0
	moods.eat()
	sound.play("crab")
	munch(3, 0.62, 0.45)
	buzz(0.35)
	var gift: String = content.plants.get(id, {}).get("gift", "something")
	var lines := ["%s tucks the %s behind one eye.", "%s eats the %s slowly, looking at you the whole time.", "%s holds the %s up to the light. Then it all goes somewhere safe."]
	lines += Sayings.all().gift
	hud.say(lines[int(sim.state.crab.gifts) % lines.size()] % [sentence_name(), gift], 4.5)


func give_dish(dish: String) -> void:
	if not sim.give_dish(dish):
		return
	crab.happy = 3.5
	moods.eat()
	sound.play("crab")
	munch(3, 0.62, 0.45)
	buzz(0.35)
	var line: String = words.home.crab_dish[int(sim.state.crab.gifts) % 3]
	hud.say(line % ([sentence_name(), Kitchen.about(dish).name.to_lower()] if line.count("%s") == 2 else [sentence_name()]), 4.5)


# --- Things that happen by themselves -------------------------------------------------------------------------


func _on_happened(kind: String, id: String) -> void:
	if mode == Mode.LOADING or rooms.keep(kind, id):
		return
	match kind:
		"story", "story_ended":
			story_play.goes_on(kind, int(id))
		"grown", "stage":
			home.refresh()
		"creature":
			if id == Residents.CRABLETS:
				residents.arrive()
				if not shore:
					home.show_animals()
			elif mode not in [Mode.WAKING, Mode.NAMING] and not shore:
				home.show_animals()
				if _catching_up:
					return
				hud.say(words.creatures_home[id][sim.creature_step(id)], 6.0)
				sound.answer(Regulars.IDS.get(id, id))
		"standing":
			if not travel.busy:
				shake(0.8)
				sound.play("rumble")
				hud.say("%s is standing up. It means to go to %s." % [sentence_name(), content.place_in(id)])
				_said_going = id
		"left":
			if not travel.seated and _said_going != id:  # Once for each walk.
				hud.say("%s is off to %s." % [sentence_name(), content.place_in(id)], 5.0)
		"arrived":
			if sim.is_first_visit() and quiet.resting():  # They sat and watched the whole way, and would go on waiting.
				quiet.wake()
			if _knows_well(id):
				hud.say(content.name_of(id) + ".", 2.6)
			else:
				hud.say(Sayings.next(sim, "arrive " + id, words.arrive.get(id, content.name_of(id))), 5.0)
			_said_going = ""
			sound.play("arrive")
			travel.arrived()
		"terrace":
			home.open_terrace(id)
			if _catching_up:
				return
			if id in Grown.GROUND:  # The player has just laid it (core/ledge.gd).
				hud.say(words.ledge.done.format({"where": content.terraces[id].where}), 6.0)
			else:
				shake(1.5)
				sound.play("rumble")
				hud.say(words.ledge.cleared.format({"where": content.terraces[id].where}), 6.0)
		"wonder":
			if id == "rising_rain":
				ashore.rain()
			elif id == "whale_over":
				_start_whale()
			else:
				stories.sight(id)


## On the first journey, only a shadow. What made it comes later.
func pass_shadow() -> void:
	_start_whale()
	_whale_hidden = true
	_whale_t = 6.0


## Whether they were at this place not long ago. Then its name is enough.
func _knows_well(place: String) -> bool:
	var last: Variant = sim.state.crab.get("last_visit_utc", {}).get(place)
	return last != null and clock.now() - float(last) < 4.0 * Sim.DAY


## Words for the very first scene, and for the front seat, only once the player has paused.
func _guide() -> void:
	if travel.untouched < 5.0 or hud.toast_text() != "" or hud.is_open():
		return
	if mode == Mode.WAKING and not _watered:
		travel.untouched = -4.0
		if _woken:
			_nudge()
			_show_seedling()
		else:
			hud.say(words.hints.wake, 6.0)


# --- Settings, saving and the web page ------------------------------------------------------------------------


## Pretends some hours have gone by with the game closed. Only the test menu uses this.
func skip(hours: float) -> void:
	hud.close()
	clock.skipped += hours * 3600.0
	_come_back(clock.now())
	save()


func start_again() -> void:
	if not backup.put_by():
		hud.close()
		hud.say(words.backup.no_room)
		return
	backup.keep_last()
	backup.began_again()
	var reported := Friends.reported(sim)
	swap_home(0.0, true)
	Friends.hide_too(sim, reported)


## Opens whatever is in the save file now, or a new home, in place of the home on the screen. Nothing of the one being left
## is saved on the way out, or it would be written over the one about to be opened.
func swap_home(skipped: float, begin_again := false) -> void:
	_leaving = true
	var kept := together.neighbours.left()
	together.stop()
	if together.away.on():  # Its walk home waits for the page to turn, and by then this home is gone.
		together.company.clear()
		together.away.close()
	homes += 1
	scene_view.leave()  # It hides the buttons, and they would stay away in the next home.
	moving_day.finish()
	towing.anew()
	new_shell.anew()
	bank_shells.anew()
	hud.close()
	rooms.out_now()
	_called = {}
	_looked_at = {}  # Numbers of things are used again in another home.
	hud.hush()
	hands.cancel()
	build.close()
	trying.close()
	crabs.cancel()
	quiet.wake(false)
	pastimes.leave()
	cooking.stop()
	travel.leave()
	ashore.leave_now()
	person.action = ""
	_end_whale()
	clock.skipped = skipped
	light_override = ""
	_rested = ""
	mode = Mode.LOADING
	cover.put_back()
	_approach = 0.0
	_start(begin_again)
	_leaving = false
	together.neighbours.moved_in(kept)
	save()


## `beside` is for while the game goes on: it saves without holding up the picture. Otherwise it is done on return.
func save(beside := false) -> void:
	_save_in = 1.5
	if sim.state.is_empty() or _leaving or keeper.holding:
		return
	sim.state.test_skip_seconds = clock.skipped
	backup.saved(sim.dirty)
	if sim.dirty or not _day_noted:
		_day_noted = true
		days.note(Rooms.whole(sim), clock.now())
	sim.dirty = false
	if beside and not _bridge:  # A browser gives the game nobody to do it.
		save_file.write_beside(Rooms.whole(sim))
	else:
		_saved(save_file.write(Rooms.whole(sim)))
	if _bridge:
		_bridge.shellboundSave(SaveFile.encode(Rooms.whole(sim)))


func _saved(well: bool) -> void:
	keeper.saved(well)
	if not well:
		sim.dirty = true


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if mode != Mode.LOADING:
			_lose_fingers()
			furniture.keep_work()
			save()
			backup.put_away()
			together.neighbours.put_away()
			if what == NOTIFICATION_APPLICATION_PAUSED:
				together.slept()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_tick_in = 0.0  # Time catches up before anything is touched.
		together.woke()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and mode != Mode.LOADING:
		together.in_front()


## Whatever was touching the screen is never heard of again, so nothing may wait for it to let go.
func _lose_fingers() -> void:
	_hurrying = -1
	_touches.clear()
	_pair = []
	_stepped = false
	hud.note.held = ""
	hands.unpress()
	crabs.unpress()
	residents.unpress()
	hands.lay_down()
	arrange.lose_finger()
	holding.lose_finger()
	wild.lose_finger()
	build.lose_finger()
	trying.lose_finger()
	satchel.lose_finger()
	quiet.lose_fingers()
	hints.lose_fingers()
	pastimes.lose_finger()


## In a browser, the page keeps a second copy of the save and hands it back if the browser has cleared the first.
func _connect_page() -> void:
	if OS.has_feature("web"):
		_bridge = JavaScriptBridge.get_interface("window")
		var kept: Variant = _bridge.shellboundKept
		if kept is String:
			var theirs := SaveFile.decode(kept)
			var ours := save_file.read()
			if not theirs.is_empty() and (ours.is_empty() or theirs.get("last_seen_utc", 0.0) > ours.get("last_seen_utc", 0.0)):
				save_file.write(theirs)
		var on_hide := JavaScriptBridge.create_callback(func(_args: Array) -> void: save())
		_bridge_calls.append(on_hide)
		_bridge.shellboundHide = on_hide
	var before := save_file.read()
	clock.skipped = float(before.test_skip_seconds) if Mend.is_number(before.get("test_skip_seconds")) else 0.0


# --- In play/whale_passes.gd ----------------------------------------------------------------------------------


func drip(to: Vector3, from: Variant = null) -> void:
	whale.drip(to, from)


func _start_whale() -> void:
	whale._start_whale()


func _animate_whale(dt: float) -> void:
	whale._animate_whale(dt)


func _end_whale() -> void:
	whale._end_whale()


func _animate_drops(dt: float) -> void:
	whale._animate_drops(dt)


# --- In play/first_touch.gd -----------------------------------------------------------------------------------


func _first_touch(at: Vector2) -> void:
	first._first_touch(at)


func _show_seedling() -> void:
	first._show_seedling()


func ask_name(then: Callable, asks := "") -> void:
	first.ask_name(then, asks)


func ask_you(asks: String, then := Callable()) -> void:
	first.ask_you(asks, then)


# --- In play/calling.gd ---------------------------------------------------------------------------------------


func _call(thing: Dictionary) -> void:
	calling._call(thing)


func introduce(thing: Dictionary) -> void:
	calling.introduce(thing)


func thing_to_walk_on(thing: Dictionary) -> bool:
	return calling.thing_to_walk_on(thing)


func _call_once(thing: Dictionary) -> void:
	calling._call_once(thing)


func called_uid() -> int:
	return calling.called_uid()


func _called_at() -> Dictionary:
	return calling._called_at()


func label_called(dt: float) -> Dictionary:
	return calling.label_called(dt)


func _does() -> Dictionary:
	return calling._does()


func _says_what_to_do_at(at: Vector2) -> bool:
	return calling._says_what_to_do_at(at)


func _label_things(dt: float) -> void:
	calling._label_things(dt)


# --- In play/settings_choices.gd ------------------------------------------------------------------------------


func open_settings(more := false) -> void:
	choices.open_settings(more)


func open_volume() -> void:
	choices.open_volume()


func _on_volume(part: String, value: float) -> void:
	choices._on_volume(part, value)


func open_testing() -> void:
	choices.open_testing()


func _on_settings(what: String) -> void:
	choices._on_settings(what)
