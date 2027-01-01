extends "res://tests/faults.gd"
## Going to what the line at the top asks for by touching it, and how something new to do arrives.
##   scripts/test.py leading


func _init() -> void:
	Story.switch(false)  # With it the boot prints are a step of the question at the top, and no news.
	var args := OS.get_cmdline_user_args()
	pictures = args[0] if args.size() else ""


## Back for a third time, with the teapot found and nothing else begun, so that the footprints are new.
func with_prints(edit := Callable(), ashore := true) -> void:
	await home_at("long_sand", func(s: Dictionary) -> void:
		s.visit.number = 3
		s.steps_seen = s.steps_seen.filter(func(what: String) -> bool: return what not in ["hut_open", "hut", "told:hut", "went"] and not what.begins_with("got") and not what.begins_with("mind:"))
		s.steps_seen.append("got")  # This home has had arrivals before.
		s.secrets = ["s_teapot"]
		s.quiet = {}
		if edit.is_valid():
			edit.call(s))
	if ashore:
		await down()
		await wait(1.0)


func line_is(id: String) -> void:
	await until(func() -> bool: return main.nipper.idea.get("id", "") == id and main.hud.note.there >= 1.0 and main.hud._goal.modulate.a >= 1.0 and not main.arrivals.is_showing(), "the line is about " + id, 60.0)


func on_line() -> Vector2:
	return main.hud._goal.position + Vector2(24, main.hud._goal.get_line_height() * 0.5)


## A touch on the line, and then on the button that leads there from the list. A puzzle only leads there once it has been told.
func set_off(at := on_line()) -> void:
	main.nipper.help(main.nipper.idea.id, Quests.Help.TOLD)
	await tap_at(at)
	await until(func() -> bool: return main.crabs.book is HopePage, "a touch on the line opens the list", 5.0)
	await wait(0.6)
	main.hopes.page._way(main.hopes.page._first).go.call()


## Only this, whatever else could be done.
func only(id: String) -> void:
	var at: int = main.nipper._all.find_custom(func(i: Dictionary) -> bool: return i.id == id)
	check(at >= 0, "%s is an idea: %s" % [id, main.nipper._all.map(func(i: Dictionary) -> String: return i.id)])
	if at >= 0:
		main.nipper._pick = at
		main.nipper.idea = main.nipper._all[at]
		main.nipper._since = 0.0
		main.nipper.show_line()


func off(tile: Vector2i) -> int:
	var by: Vector2i = tile - main.walker.tile
	return maxi(absi(by.x), absi(by.y))


# --- Arriving ---------------------------------------------------------------------------------------------------------


## The footprints were at the top of the screen before anybody had said a word about them.
func case_news_arrives_before_it_is_at_the_top() -> void:
	await with_prints()
	main.nipper._rethink()
	only("prints")
	check(main.hud.goal_text() == "", "the line waits for it: %s" % main.hud.goal_text())
	await until(func() -> bool: return main.arrivals.is_showing(), "it arrives", 40.0)
	check(main.arrivals.sign._over == main.words.mind.got.nipper, "and says who it is from: %s" % main.arrivals.sign._over)
	await wait(1.4)
	await picture("arrives")
	check(main.hud.toast_text() == "", "nobody talks over it")
	await line_is("prints")
	check(sim.state.steps_seen.has("got:ring:prints"), "it has arrived for good")
	await picture("line")
	main.nipper._key(main.nipper.idea)
	main.arrivals.begin()
	main.nipper._rethink()
	check(not main.arrivals.holds(main.nipper.idea, main.nipper.key_now()), "and doesn't arrive twice")


## A home from before there were any of these isn't told again what it knows.
func case_an_older_home_has_no_row_of_them() -> void:
	await with_prints(func(s: Dictionary) -> void: s.steps_seen.erase("got"))
	for i in 30:
		check(not main.arrivals.is_showing() and main.arrivals._next.is_empty(), "nothing arrives")
		await wait(0.5)


## Somebody who doesn't want ideas gets none this way either.
func case_no_ideas_no_arrivals() -> void:
	await with_prints()
	main.ideas_on = false
	main.nipper._rethink()
	await wait(6.0)
	check(not main.arrivals.is_showing() and main.hud.goal_text() == "", "all is quiet")


## Whatever somebody asks for in a talk goes to the satchel once the talk is over.
func case_a_favour_arrives_after_the_talk() -> void:
	await with_prints()
	main.arrivals.know_all()
	var id: String = Favours.all().keys()[0]
	main.close.talk(main.nipper.body, "Bartle", ["One thing.", "Another thing."], func() -> void: Favours.ask(sim, id, main.clock.now()), {"view": false})
	await wait(1.0)
	check(not main.arrivals.is_showing(), "not while they talk")
	for i in 3:
		await tap_at(Vector2(195, 300))
		await wait(0.5)
	await until(func() -> bool: return main.arrivals.is_showing(), "it arrives", 40.0)
	check(main.arrivals.sign._over.contains("Bartle"), "from whoever asked: %s" % main.arrivals.sign._over)
	await wait(1.4)
	await picture("asked")
	await until(func() -> bool: return not main.arrivals.is_showing(), "and goes", 20.0)
	check(sim.seen("got:" + id), "once")


## A page that is opened meanwhile isn't covered by it, and it isn't lost.
func case_a_page_comes_first() -> void:
	await with_prints()
	main.nipper._rethink()
	only("prints")
	await until(func() -> bool: return main.arrivals.is_showing(), "it arrives", 40.0)
	main.satchel.open()
	await wait(0.5)
	check(not main.arrivals.is_showing(), "it makes way for the satchel")
	main.hud.close()
	check(sim.seen("got:ring:prints"), "and is kept")


## Every size of words fits on it, and it stays on the screen.
func case_it_fits() -> void:
	await with_prints()
	for text: float in Paper.SIZES:
		main._keep_option("text", text)
		main.apply_wishes()
		for goal: String in ["Follow the footprints in the wet sand", "Put the flag up, then come back another time and step onto the ice"]:
			main.arrivals.sign.bring({"text": goal, "kind": "find"}, "Nipper has spotted something", Vector2(200, 600), Vector2(32, 36), 90.0)
			main.arrivals.sign.step(1.0)
			var box: Rect2 = Rect2(main.arrivals.sign.position, main.arrivals.sign.size)
			check(Rect2(8, 60, 374, 260).encloses(box), "it fits at %s: %s" % [text, box])
			check(main.arrivals.sign._title.get_size().y < box.size.y - 20.0, "and the words fit on it")
			await picture("size")
			main.arrivals.sign.drop()
	main._keep_option("text", 1.0)
	main.apply_wishes()


# --- Going there ------------------------------------------------------------------------------------------------------


func case_the_line_leads_there() -> void:
	await with_prints()
	main.arrivals.know_all()
	main.walker.enter(Vector2i(12, 8), main.shore.at, main.shore.can_walk)
	main.nipper._rethink()
	only("prints")
	await line_is("prints")
	check(main.hud.note.cue != "", "it says what a touch does")
	main.nipper.help("prints", Quests.Help.TOLD)
	var to: Vector2i = main.nipper._goal_tile()
	check(off(to) > 2, "it is some way off")
	await tap_at(on_line())
	await wait(0.4)
	check(main.crabs.book is HopePage and not main.walker.is_walking(), "a touch on the line opens the list")
	await press(main.words.quest.there)
	await wait(0.4)
	check(main.walker.is_walking() and main.crabs.book == null, "and from there they set off")
	await picture("walking")
	await until(func() -> bool: return not main.walker.is_walking(), "and gets there")
	var prints: Pastime = main.pastimes.named("prints")
	check(main.walker.tile == prints.stands_at() and off(to) <= 2, "beside them: %s from %s" % [main.walker.tile, to])
	check(not prints.is_on_them(main.walker.tile) and not prints.is_on_them(main.nipper._tile), "and neither of them stands on what there is to see")
	await wait(1.5)
	await picture("there")
	main.hud.hush()
	await line_is("prints")
	check(main.hud.note.cue == "", "it need not say so again")
	await wait(1.0)
	await set_off()
	await wait(0.4)
	check(main.hud.toast_text().contains(main.words.guide.prints.plain.left(20)), "there already, he says how: %s" % main.hud.toast_text())


## Somebody stood next to the small shell and right in front of it. Touching the line said to look, and moved nobody.
func case_the_player_steps_out_of_the_way() -> void:
	await with_prints()
	main.crabs._put_shell(main.shore.spot("entry") + Vector2i(1, -5))
	var shell: Vector2i = main.crabs.waiting_tile()
	var front := Vector2i.MAX
	for d in CrabPlay.PLACES:
		if main.shore.can_walk(shell + d):
			main.walker.enter(shell + d, main.shore.at, main.shore.can_walk)
			main.view.recentre()
			await wait(1.5)
			if main.walker.is_hiding(shell):
				front = shell + d
				break
	check(front != Vector2i.MAX, "there is a place in front of it")
	main.nipper.idea = {"id": "shell", "at": "shell", "uid": -1, "have": 0, "need": 0, "words": {}, "names": {}}
	check(main.nipper._walk_there(), "they set off")
	await until(func() -> bool: return not main.walker.is_walking(), "and get there", 10.0)
	check(not main.walker.is_hiding(shell) and off(shell) == 1, "beside it, and not in front")


## What is about a page opens that page, where it matters. The sign does what its words do.
func case_the_line_opens_the_right_page() -> void:
	await open_home(Homes.full(sim.content))
	await until(func() -> bool: return main.mode == main.Mode.HOME and not main.travel.busy, "home")
	main.arrivals.know_all()
	for id: String in ["choose", "book"]:
		main.hud.hush()
		await wait(1.0)
		main.nipper._all = [{"id": id, "at": "satchel", "uid": -1, "have": 0, "need": 0, "words": {}, "names": {}}]
		main.nipper._pick = 0
		main.nipper.idea = main.nipper._all[0]
		main.nipper.ask(true, true)
		await wait(0.5)
		var page: Control = main.crabs.book
		check(page != null and (page is HopePage) == (id == "choose"), "%s opens its own page" % id)
		if page is HopePage and page._list != null:
			var frame: ScrollContainer = page._list.get_parent()
			var bar := frame.get_v_scroll_bar()
			check(frame.scroll_vertical >= bar.max_value - bar.page - 2.0, "at the foot, where the choices are: %s of %s" % [frame.scroll_vertical, bar.max_value - bar.page])
			await picture("choices")
		main.crabs.close_book()


func case_the_sign_does_what_its_words_do() -> void:
	await with_prints()
	main.arrivals.know_all()
	main.walker.enter(Vector2i(12, 8), main.shore.at, main.shore.can_walk)
	main.nipper._rethink()
	only("prints")
	await line_is("prints")
	await set_off(main.hud.note.middle())
	await wait(0.4)
	check(main.walker.is_walking() and not main.hud.note.tucked, "a touch on the round sign sets off too")


## A touch anywhere else on the way means that instead.
func case_a_touch_on_the_way_calls_it_off() -> void:
	await with_prints()
	main.arrivals.know_all()
	main.walker.enter(Vector2i(12, 8), main.shore.at, main.shore.can_walk)
	main.nipper._rethink()
	only("prints")
	await line_is("prints")
	await set_off()
	await wait(0.3)
	var errand: int = main.walker.errand
	main.walker.go([Vector2i(12, 9)] as Array[Vector2i], false)
	check(main.walker.errand > errand, "another errand")
	await until(func() -> bool: return not main.walker.is_walking(), "it ends")
	check(main.walker.tile == Vector2i(12, 9), "where the last touch was")


## The words say to follow the river, so that is what happens.
func case_up_the_river() -> void:
	await home_at("river_mouth", func(s: Dictionary) -> void:
		s.places.erase("green_pool")
		s.people = {"bartle": {"talks": 3}}
		s.steps_seen.append("got"))
	await down()
	await wait(1.0)
	main.arrivals.know_all()
	main.nipper._rethink()
	only("pool")
	await line_is("pool")
	await tap_at(on_line())
	await wait(0.4)
	check(main.crabs.book is HopePage and not main.walker.is_walking(), "a quest is read first")
	main.nipper.help("pool", Quests.Help.TOLD)
	main.hopes.way_of(main.nipper.idea).go.call()
	await until(func() -> bool: return sim.walked_in == "green_pool", "the player is up at the pool", 60.0)


## The dunes, what is past them and the burrow in the hill are gone into too. In the dunes he spoke of a river, and stopping
## beside the gap in the fence left it behind the camera.
func case_through_to_the_next_place() -> void:
	for way: Array in [["dunes", "long_sand", "", "dunes"], ["middle", "long_sand", "dunes", "middle"], ["burrows", "grass_shoulder", "", "burrows"]]:
		await home_at(way[1], func(s: Dictionary) -> void:
			s.places.erase(way[3])
			s.steps_seen.append("got")
			var doris: Dictionary = s.neighbours.get_or_add("doris", Named.NEW.duplicate(true))
			doris.told.merge({"met": GameClock.time(), "wants": GameClock.time()}))
		await down()
		if way[2] != "":
			main.walker.enter(Vector2i(8, -8), main.shore.at, main.shore.can_walk)
			await until(func() -> bool: return sim.walked_in == way[2], "the player is in " + way[2])
		await wait(1.0)
		main.arrivals.know_all()
		main.nipper._rethink()
		check(main.nipper._all.all(func(i: Dictionary) -> bool: return i.id != "pool"), "there is no river at " + sim.here())
		only(way[0])
		await line_is(way[0])
		await until(func() -> bool: return main.hud.note.shown.get("key", "") == main.nipper.key_now(), "the words are up")
		await set_off()
		await until(func() -> bool: return sim.walked_in == way[3], "a touch on the line goes through to " + way[3], 60.0)


## "Over here, by me" is no help from somebody behind the camera.
## The line left people with their back to the door of the old shell, or to the gap, and nothing but sea in the picture.
func case_the_line_shows_what_it_led_to() -> void:
	for at: String in ["spot:front_door", "secret"]:
		await home_at("grass_shoulder", func(s: Dictionary) -> void:
			s.steps_seen.append_array(["got", "went"])
			if at != "secret":
				s.secrets = ["s_teapot", "s_old_shell"]
				s.choices = {"c_garden": "clear"}
				s.steps_seen.append("shell_open"))
		await down()
		main.arrivals.know_all()
		var shown := 0
		for from: Vector2i in [Vector2i(5, 11), Vector2i(12, 11), Vector2i(6, 4)]:
			for turned: float in [0.0, 1.5, PI, -1.5]:
				main.walker.enter(from, main.shore.at, main.shore.can_walk)
				main.view.recentre()
				main.view.turn = turned
				main.view.cut()
				main.nipper._all = [{"id": "gap" if at == "secret" else "old_house", "at": at, "uid": -1, "have": 0, "need": 0, "words": {}, "names": {}}]
				main.nipper.idea = main.nipper._all[0]
				main.nipper._pick = 0
				check(main.nipper._walk_there(), "they set off")
				await until(func() -> bool: return not main.walker.is_walking(), "and get there", 20.0)
				var goal: Vector3 = main.shore.global_transform * main.shore.at(main.shore.spot(at.trim_prefix("spot:"))) + Vector3(0, 0.6, 0)
				await wait(3.5)
				var on: Vector2 = main.view.unproject_position(goal)
				check(not main.view.is_position_behind(goal) and Rect2(20, 60, 350, 640).has_point(on), "%s from %s, view at %.1f, lies in the picture: %s" % [at, from, turned, on])
				await picture("led_%s_%d_%d" % [at.trim_prefix("spot:"), from.x, int(turned * 10.0)])
				shown += int(main.shore.shows_front(at, main.view.global_position))
		check(shown >= 11, "%s shows its front from %d of 12, and the crab's legs can be in the way of one" % [at, shown])


func case_by_me_only_in_sight() -> void:
	for sees: bool in [true, false]:
		await home_at("river_mouth", func(s: Dictionary) -> void: s.steps_seen.append_array(["got", "scene:rm_queue"]))  # The queue there would have him listening.
		await down()
		var spots: Array = sim.state.places.river_mouth.spots
		if not sees:  # All that is left is a long way off, and he waits beside it.
			for i in spots.size():
				spots[i].taken = i != 3
			main.ashore.dress()
		main.walker.enter(Vector2i(2, 13), main.shore.at, main.shore.can_walk)
		await wait(1.0)
		main.arrivals.know_all()
		main.nipper._rethink()
		only("gather" if sees else "extra")
		await wait(8.0)
		if not sees:
			main.turn_towards(main.person.global_position * 2.0 - main.nipper.body.global_position)
			await until(func() -> bool: return main.nipper._head_on_screen() == Vector2.INF, "he is out of the picture", 20.0)
		main.hud.hush()
		sim.state.sayings.erase("told " + main.nipper.idea.id)
		main.nipper._own_ends = -INF
		main.nipper._told = 0
		if not sees:  # He explains what is left over only to whoever asks, by a touch beside him.
			main.nipper.ask()
		await until(func() -> bool: return main.hud.toast_text() != "", "he says something", 40.0)
		check(main.nipper.idea.at == "pickup" and main.hud.toast_text().contains("by me") == sees, "in sight %s: %s" % [sees, main.hud.toast_text()])


## What is chosen on In mind from up at home is still what they came for once they are down there, and nothing lies over it.
## The tray of ideas that the page was opened from used to stay out, with the footprints and all Nipper said behind it.
func case_what_was_chosen_on_the_page_is_what_they_came_for() -> void:
	await with_prints(Callable(), false)
	main.arrivals.know_all()
	main.nipper._rethink()
	main.hopes.open_page()
	await wait(0.6)
	check(is_instance_valid(main.hopes.page) and main.hopes.page.visible, "the list is open")
	main.hopes.page.unroll("ring")
	await press("Go to Long Sand")
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "down they go", 40.0)
	check(main.crabs.book == null, "the list has gone")
	await line_is("prints")
	main.nipper.help("prints", Quests.Help.TOLD)
	main.hopes.open_page()
	main.hopes.page.unroll("ring")
	await press(main.words.quest.there)
	check(not main.hud.is_open(), "and what is shown can be seen")
	check(main.nipper.idea.id == "prints", "it is about the footprints: %s" % main.nipper.idea.id)
	await picture("shown")


## One near the foot of the page opened with its answer out of sight, so that nothing seemed to be there to touch.
func case_the_answer_comes_into_view() -> void:
	await with_prints(Callable(), false)
	main.hopes.open_page()
	await wait(0.4)
	var page: HopePage = main.hopes.page
	var frame: ScrollContainer = page._list.get_parent()
	var named: Array = Tasks.open(sim, main.words).map(func(t: Dictionary) -> String: return t.title)
	var rows := buttons(page).filter(func(b: Button) -> bool: return b.get_meta("says", "") in named and frame.get_global_rect().has_point(b.get_global_rect().get_center()))
	check(not rows.is_empty(), "there is something on the page")
	await tap_at((rows[-1] as Button).get_global_rect().get_center())
	await wait(0.4)
	frame = page._list.get_parent()
	check(page._steps_shown != null and frame.get_global_rect().grow(1.0).encloses(page._steps_shown.get_global_rect()), "the steps of the last one that shows are all in view: %s in %s" % [page._steps_shown.get_global_rect(), frame.get_global_rect()])
	await picture("steps")
	main.crabs.close_book()


func case_down_to_the_beach() -> void:
	await with_prints(Callable(), false)
	main.arrivals.know_all()
	main.nipper._rethink()
	var at: int = main.nipper._all.find_custom(func(i: Dictionary) -> bool: return i.at == "beach")
	check(at >= 0, "something waits on the beach: %s" % [main.nipper._all.map(func(i: Dictionary) -> String: return i.id)])
	if at < 0:
		return
	var id: String = main.nipper._all[at].id
	only(id)
	await line_is(id)
	await wait(1.0)
	await set_off()
	await until(func() -> bool: return main.shore != null, "down they go", 40.0)


## Every idea can be touched without anything going wrong, and those with a place get a walk.
func case_every_idea_answers() -> void:
	for ashore: bool in [true, false]:
		await with_prints(Callable(), ashore)
		await wait(1.0)
		main.arrivals.know_all()
		main.nipper._rethink()
		for idea: Dictionary in main.nipper._all.duplicate():
			if idea.at in ["crab", "beach"] or idea.id in ["see", "see_again", "travel"]:
				continue
			main.hud.close()
			main.hud.hush()
			main.nipper._rethink()
			if main.nipper._all.all(func(i: Dictionary) -> bool: return main.nipper._key(i) != main.nipper._key(idea)):
				continue
			main.nipper.choose(main.nipper._key(idea))
			check(main.walker.is_walking() or main.hud.toast_text() != "" or main.hud.is_open() or main.hud.cloth.open or main.build.on, "%s answers" % idea.id)
			await wait(0.6)
			if main.build.on:
				main.build.close()
