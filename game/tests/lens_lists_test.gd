extends "res://tests/close_test.gd"
## How the other lenses are earned: Mr Dace's four lists, pictures taken at home, and the lens he gives (core/lenses.gd).
##   scripts/test.py lens_lists


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["the_lists", "one_after_another", "before_he_asked", "they_come", "he_waits", "damaged", "from_talk_to_lens", "small_enough", "opened_on_one", "a_film_is_a_file", "a_day_on_the_tripod"]))


func a_home() -> Sim:
	var s := Sim.new(sim.content, 7)
	s.resume(Homes.full(s.content), GameClock.time())
	Lenses.of(s).shot_utc.clear()
	s.talk(Lenses.FROM)
	return s


## Everybody on a list can come to a home, and no four of them wait for lights that never meet.
func case_the_lists() -> void:
	check(Lenses.lists().size() == Glass.LENSES.size() - 2, "a list for each lens but the first and the tripod")
	var on_one := []
	var home := a_home()
	for id: String in Lenses.lists():
		var f: Dictionary = Favours.all()[id]
		check(Glass.LENSES.has(f.lens) and f.gives == {"lens": f.lens}, "%s gives its lens" % id)
		check(Lenses.animals(id).size() == 5 and Deeds.need(f.want[0]) == 4, "four of five will do")
		for animal: String in Lenses.animals(id):
			check(Wildlife.all()[animal].where.any(func(w: Dictionary) -> bool: return w.place == "home"), "%s comes to a home" % animal)
			check(animal not in on_one, "%s is on one list" % animal)
			check(f.steps.filter(func(st: Dictionary) -> bool: return st.get("one_of", false) and st.done == [{"shot": animal}]).size() == 1, "%s has its own line" % animal)
			on_one.append(animal)
		for step: Dictionary in f.steps:
			if step.has("card"):
				check(not Names.card(home, main.words, step.card, func(_id: String) -> String: return "").is_empty(), "%s can be read about" % step.card)


func case_one_after_another() -> void:
	var s := a_home()
	var now := GameClock.time()
	check(Folk.next(s, "holiday").kind != "first", "he is known")
	var first := Folk._lenses(s)
	check(first.say.size() == 4 and Lenses.to_pick(s).size() == 4, "he says what he has, and there are four")
	Folk.heard(s, "holiday", first, now)
	check(Folk._said_today(s, "lenses"), "he asks once a visit")
	var said := Folk.picks(s, "l_long", now)
	check(said.got.is_empty() and Lenses.open_list(s) == "l_long" and Lenses.wanted(s).size() == 5, "the birds")
	check(Lenses.shot(s, ["lorikeet", "gecko", "quokka"], now) == ["lorikeet"], "one of them")
	check(Lenses.of(s).shot_utc.size() == 2, "the gecko is kept for later, and the quokka is on no list")
	check(Lenses.shot(s, ["lorikeet"], now + 9.0).is_empty() and Lenses.of(s).shot_utc.lorikeet == now, "the same one again is nothing new")
	Folk.picks(s, "l_night", now)
	check(Lenses.open_list(s) == "l_night" and Lenses.wanted(s).size() == 4, "another list, and the gecko counts")
	Folk.picks(s, "l_long", now)
	check(Deeds.count(s, Favours.all().l_long.want[0]) == 1, "and back, with nothing lost")
	check(Favours.next_from(s, "holiday") not in Lenses.lists(), "he never asks for one by himself")
	Lenses.shot(s, ["swallow", "kingfisher", "kookaburra"], now)
	check(Lenses.wanted(s).is_empty(), "with four there, the fifth is wanted no more")
	check(Folk.next(s, "holiday").kind == "thanks", "he has seen them")
	var got := Folk.heard(s, "holiday", Folk.next(s, "holiday"), now)
	check(got == {"lens": "long"} and Lenses.owned(s) == ["kit", "long"], "the long lens: %s" % got)
	check(Lenses.open_list(s) == "" and Lenses.to_pick(s).size() == 3, "three are left")
	for id: String in ["l_macro", "l_wide", "l_night"]:
		Folk.picks(s, id, now)
		Lenses.shot(s, Lenses.animals(id).slice(0, 4), now)
		Folk.heard(s, "holiday", Folk.next(s, "holiday"), now)
	check(Lenses.owned(s).size() == 5 and not Folk.has_lenses(s, "holiday"), "and then he has none left")
	Folk.of(s).today = {}
	for other: String in ["m_plough", "m_rack"]:
		Favours.tell(s, other, now)
	check(Folk._moment_for(s, "holiday", ["beach"]).get("id") == "m_tripod", "but for his tripod: %s" % [Folk._moment_for(s, "holiday", ["beach"]).get("id")])
	check(Folk.heard(s, "holiday", {"kind": "moment", "id": "m_tripod"}, now) == {"lens": "tripod"} and "tripod" in Lenses.owned(s), "which is theirs too")


func case_before_he_asked() -> void:
	var s := a_home()
	Lenses.shot(s, Lenses.animals("l_macro"), 1000.0)
	var said := Folk.picks(s, "l_macro", GameClock.time())
	check(said.got == {"lens": "macro"} and "already" in said.say[0], "with the pictures taken before, it is theirs at once")


## Whoever is on the list comes as soon as the light is right and the home has what it likes, and nobody else changes.
func case_they_come() -> void:
	var s := a_home()
	s.state.wildlife = {}
	Wildlife.ensure(s)
	var has := func(what: String) -> bool: return what in ["banksia", "flower", "on:water"]
	var names := func(light: String) -> Array: return Wildlife.about(s, "home", light, "clear", {"perch": 1}, 3, has).map(func(a: Dictionary) -> String: return a.id)
	for visit in 12:
		s.state.visit.number = 50 + visit
		s.state.favours.asked.erase("l_long")
		var before: Array = names.call("day")
		Lenses.pick(s, "l_long", 1.0)
		var with: Array = names.call("day")
		check(with.size() == 3 and with.all(func(id: String) -> bool: return id in Lenses.animals("l_long")), "by day, birds off the list: %s (%s)" % [with, before])
		check(names.call("night").all(func(id: String) -> bool: return id not in Lenses.animals("l_long")), "and none at night")
	Lenses.of(s).shot_utc = {"lorikeet": 1.0, "fairy_wren": 1.0, "kookaburra": 1.0}
	check("kingfisher" not in names.call("day"), "nobody comes to a home with nothing for them")


func case_he_waits() -> void:
	var s := a_home()
	var there := 0
	for visit in 20:
		s.state.visit.number = 100 + visit
		Folk.new_visit(s, GameClock.time())
		Folk.of(s).aboard = []
		if visit == 8:
			Lenses.pick(s, "l_long", 1.0)
		check(visit < 8 or "holiday" not in Folk.guests_at(s, "grass_shoulder"), "with a list open he isn't at Grass Shoulder")
		there += int(visit >= 8 and "holiday" in Folk.guests_at(s, "long_sand"))
	check(there == 12, "but on Long Sand, every time: %d of 12" % there)
	check(Folk.look_for(s, "holiday") == "long_sand", "and that is where the list says")
	check(Folk._ride_for(s, "holiday") == "", "nor does he ask to come along")


func case_damaged() -> void:
	for wrong: Variant in [3, [], {"have": "x"}, {"have": [1, "long", "odd"], "shot_utc": {"owl": "x", "gecko": 5.0}}, {"shot_utc": []}]:
		var s := a_home()
		var state: Dictionary = s.state
		state.lenses = wrong
		Mend.home(state, s.content, GameClock.time())
		s.resume(state, GameClock.time())
		check("kit" in Lenses.owned(s) and Deeds.count(s, {"shot": ["owl", "gecko"]}) <= 1, "%s is mended: %s" % [wrong, state.lenses])


func clear_up() -> void:
	while main.hud.is_open():
		main.hud.close()
		await wait(0.3)


## By touch: he is asked, a list is picked, four pictures are taken at home, and he hands the lens over.
func case_from_talk_to_lens() -> void:
	await calm_home()
	sim.talk("holiday")
	Favours.of(sim).asked.clear()
	await go_out("long_sand", "holiday")
	main.islanders._heard("holiday", Folk._lenses(sim), "beach")
	await wait(0.5)
	check(button("Birds, for the long lens") != null and button("Another day") != null, "he asks which list")
	await press("Birds, for the long lens")
	await wait(0.5)
	check(Lenses.open_list(sim) == "l_long", "the birds it is")
	await clear_up()
	var task: Array = Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "l_long")
	check(task.size() == 1 and task[0].place == "long_sand" and task[0].steps.size() == 7, "it stands in the quests: %s" % [task.map(func(t: Dictionary) -> Array: return [t.place, t.steps.size()])])
	check(Tasks.next_step(task[0]).text == "Photograph four of these at home", "the next step is the four, not any one of them")
	Lenses.shot(sim, ["lorikeet", "swallow", "kookaburra", "kingfisher"], main.clock.now())
	task = Tasks.all(sim, main.words).filter(func(t: Dictionary) -> bool: return t.id == "l_long")
	check("Mr Dace" in Tasks.next_step(task[0]).text, "then he is to be told: %s" % Tasks.next_step(task[0]).text)
	main.islanders._heard("holiday", Folk.next(sim, "holiday"), "beach")
	await wait(0.5)
	check("100–400" in main.hud.toast_text(), "it is handed over: %s" % main.hud.toast_text())
	await clear_up()
	main.postcards.open()
	await wait(0.5)
	check(not main.postcards.camera._lens.disabled, "and there is a lens to change to")
	main.postcards.close()


## Every animal on the lists can be made large enough with the lens everybody has.
func case_small_enough() -> void:
	var bare := garden()  # So that there is room for a pelican.
	bare.home.items = []
	bare.home.plants = []
	await open_home(bare)
	main.nipper._queue.clear()
	await wait(1.0)
	for id: String in Lenses.lists():
		await clear_up()
		Lenses.of(sim).shot_utc.clear()
		for other: String in Lenses.lists():
			Favours.of(sim).asked.erase(other)
			Favours.of(sim).done.erase(other)
		Lenses.pick(sim, id, 1.0)
		for animal: String in Lenses.animals(id):
			if animal in ["tree_frog", "pelican"]:  # One lives there, and the other needs a deck and is as large as anybody.
				continue
			var spot := "ground"
			main.light_override = "night" if id == "l_night" else "day"
			main.wildlife.ask_again()
			main.wildlife._drawn["home %d %s" % [int(sim.state.visit.number), main.light_now()]] = [{"id": animal, "kind": 0, "spot": spot, "on": "", "count": 1}]
			main.hud.hush()
			await wait(0.3)
			await until(main.wildlife.at_home.all_here, "%s is drawn" % animal)
			await wait(0.5)
			var its: Array = main.postcards.spotting.everybody().filter(func(w: Dictionary) -> bool: return w.get("id", "") == animal)
			if its.is_empty():
				check(false, "%s is about" % animal)
				continue
			check(main.postcards.open_at(its[0].node), "%s can be looked at" % animal)
			await wait(1.5)
			var lens: Dictionary = main.postcards.lens_of(main.postcards.camera.window())
			var there := Spotting.middle(its[0])
			print("     %s: %.3f of the picture at %s" % [animal, float(its[0].high) / there.distance_to(lens.from.origin) / lens.high, Portrait._across(lens, there)])
			var had: int = Lenses.of(sim).shot_utc.size()
			await press("Take the picture")
			await wait(0.6)
			check(Lenses.of(sim).shot_utc.has(animal), "%s counts" % animal)
			check("Mr Dace" in main.postcards.camera.hint() or had >= 4, "and that is said: %s" % main.postcards.camera.hint())
			main.postcards.close()
			await wait(0.3)


## The camera opened on one animal, from its own button.
func case_opened_on_one() -> void:
	await calm_home()
	main.light_override = "night"
	await wait(1.0)
	check(main.postcards.spotting.everybody().any(func(w: Dictionary) -> bool: return w.get("id", "") == "tree_frog"), "the frog who lives here can be photographed")
	main.light_override = "day"
	await go_out("washing_cove", "", "wagtail")
	var its: Dictionary = main.postcards.spotting.everybody().filter(func(w: Dictionary) -> bool: return w.get("id", "") == "wagtail")[0]
	for lenses: Array in [[], ["long"]]:
		Lenses.of(sim).have = lenses
		check(main.postcards.open_at(its.node), "it opens")
		check(main.postcards.camera._told == 0.0 and main.postcards.camera._card.visible, "with its note, and no hint lying on it")
		await wait(2.0)
		var lens: Dictionary = main.postcards.lens_of(main.postcards.camera.window())
		var there := Spotting.middle(main.postcards.subject)
		var high: float = float(its.high) / there.distance_to(lens.from.origin) / lens.high
		check(main.postcards.subject.id == "wagtail" and Portrait._across(lens, there).distance_to(Vector2(0.5, 0.5)) < 0.25, "turned to it")
		check(high > (0.12 if lenses.is_empty() else 0.22) and high < 0.5, "with %s it is %.2f of the picture" % [main.postcards.glass.lens, high])
		main.postcards.close()
		await wait(0.5)
	check(not main.postcards.open_at(null), "nobody is nobody")


func case_a_film_is_a_file() -> void:
	var frames := []
	for i in 7:
		var image := Image.create_empty(32, 40, false, Image.FORMAT_RGB8)
		image.fill(Color.from_hsv(i / 7.0, 0.8, 0.9))
		frames.append(image.save_jpg_to_buffer(0.8))
	var file := FilmFile.written(frames, Vector2i(32, 40), 10)
	check(FilmFile.frames(file) == frames, "what goes in comes out")
	for cut: int in [0, 3, 9, 40, file.size() / 2, file.size() - 30]:
		check(FilmFile.frames(file.slice(0, cut)).is_empty(), "%d bytes of it are no film" % cut)
	for i in 300:
		var odd := file.duplicate()
		odd[file.size() - 1 - i] = 255
		FilmFile.frames(odd)  # Nothing stops at it.
	if OS.has_environment("FILM"):
		FileAccess.open(OS.get_environment("FILM"), FileAccess.WRITE).store_buffer(file)


## The day goes by, a film is kept with its picture, and everything is as it was.
func case_a_day_on_the_tripod() -> void:
	await calm_home()
	Lenses.of(sim).have = ["tripod"]
	main.postcards.open()
	await wait(0.5)
	await tap_at(main.postcards.camera._lens.get_global_rect().get_center())
	await wait(0.2)
	await press("Tripod")
	await wait(1.0)
	check(main.postcards.glass.is_on_tripod() and "eight seconds" in main.postcards.camera.hint(), "it says what it does: %s" % main.postcards.camera.hint())
	check(not main.postcards.camera._row.aperture.visible and main.postcards.camera._row.length.visible, "only its length can be set")
	var many: int = main.pictures.all().size()
	var hours := {}
	main.postcards._do("take")
	while main.postcards.lapse.is_on():
		hours[main.light_now()] = true
		await process_frame
	await wait(0.5)
	check(hours.size() == 4, "through morning, day, evening and night: %s" % [hours.keys()])
	check(main.light_override == "day" and not main.postcards._busy, "and then it is the hour it was")
	check(main.pictures.all().size() == many + 1, "one more picture")
	var p: Dictionary = main.pictures.all()[0]
	check(main.pictures.has_film(p) and FilmFile.frames(FileAccess.get_file_as_bytes(main.pictures.film_of(p))).size() == Lapse.FRAMES, "with its film")
	main.postcards._do("take")
	await wait(0.2)
	check(main.postcards.lapse.is_on(), "another is begun")
	await press("Take the picture")
	await wait(0.5)
	check(not main.postcards.lapse.is_on() and main.pictures.all().size() == many + 1 and main.light_override == "day", "and left at that")
	main.postcards._do("take")
	await wait(0.2)
	main.postcards.close()
	await wait(0.5)
	check(not main.postcards.lapse.is_on() and main.pictures.all().size() == many + 1 and main.light_override == "day", "the same when the camera is put away")
	main.pictures.open_page(Callable(), p)
	await wait(0.5)
	var films: Array = main.crabs.book.find_children("*", "FilmView", true, false)
	check(films.size() == 1 and films[0].is_playing(), "it plays on its page")
	main.postcards.send_plain(p, func(_t: String) -> void: pass)
	check(main.postcards.sent.ends_with("_film.mov"), "and the film is what is sent")
	main.pictures.remove(p)
	check(not main.pictures.has_film(p), "deleted with its picture")
	main.pictures.undo()
	check(main.pictures.has_film(p), "and back with it")
	main.crabs.close_book()
