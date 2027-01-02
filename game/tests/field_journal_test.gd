extends "res://tests/close_test.gd"
## The Field Journal: everyday names at a touch, and what a picture adds to somebody's page (core/field_journal.gd).
##   scripts/test.py field_journal


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["names", "rules", "old_home", "damaged", "a_picture", "looks_back", "ashore", "every_beach"]))


func a_home() -> Sim:
	var s := Sim.new(Content.new(), 7)
	s.start_new(1000.0)
	return s


func labels() -> Array:
	return main.crabs.book.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


## Every kind says what most people would call it. Sex, age, colour and where it lives are for the camera and the journal.
func case_names() -> void:
	for id: String in Wildlife.all():
		for kind in Wildlife.all()[id].kinds.size():
			var its := Wildlife.kind_of(id, kind)
			check(its.get("everyday", "") != "", "%s %s has an everyday name" % [id, its.id])
			var says := Wildlife.everyday(id, kind)
			check("," not in says and " or " not in says and says.split(" ").size() <= 3, "a short one: %s" % says)
	for each: Array in [["possum", 0, "Brushtail possum"], ["possum", 3, "Ringtail possum"], ["hawk_moth", 0, "Hawk moth"], ["hawk_moth", 1, "Hawk moth"], ["stick_insect", 3, "Stick insect"]]:
		check(Wildlife.everyday(each[0], each[1]) == each[2], "%s: %s" % [each[2], Wildlife.everyday(each[0], each[1])])


func case_rules() -> void:
	var s := a_home()
	Wildlife.meet(s, "hawk_moth", 0, 2000.0)
	check(not FieldJournal.is_whole(s, "hawk_moth", 0), "met, there is a name and a fact")
	check(FieldJournal.add(s, [["hawk_moth", "vine", 0.5, 0.5, 0.1], ["nobody", "x", 0.5, 0.5, 0.1], ["owl", "odd", 0.5, 0.5, 0.1]], "1", 3000.0) == [["hawk_moth", 1]], "a picture of another kind is new, and nobody unknown gets in")
	check(FieldJournal.is_whole(s, "hawk_moth", 1) and not FieldJournal.is_whole(s, "hawk_moth", 0), "each kind by itself")
	check(Wildlife.kinds_met(s, "hawk_moth").has("vine"), "whoever is photographed has been met")
	check(FieldJournal.add(s, [["hawk_moth", "vine", 0.5, 0.5, 0.11]], "2", 3001.0).is_empty() and FieldJournal.shot(s, "hawk_moth", 1).pic == "1", "a picture hardly better leaves it")
	FieldJournal.add(s, [["hawk_moth", "vine", 0.5, 0.5, 0.4]], "3", 3002.0)
	check(FieldJournal.shot(s, "hawk_moth", 1).pic == "3" and FieldJournal.shot(s, "hawk_moth", 1).t_utc == 3000.0, "a much better one goes on")
	FieldJournal.pick(s, "hawk_moth", 1, "1")
	FieldJournal.add(s, [["hawk_moth", "vine", 0.5, 0.5, 0.9]], "4", 3003.0)
	check(FieldJournal.shot(s, "hawk_moth", 1).pic == "1", "but never in the place of one the player picked")
	check(FieldJournal.is_whole(s, "garfish", 0), "a fish needs only to be caught")


## Whoever was met before keeps the whole page.
func case_old_home() -> void:
	var s := a_home()
	s.state.wildlife = {"met_utc": {"owl": 1.0}, "last_utc": {"owl": 1.0}, "gentle_utc": {}, "kinds": {"owl": {"barn": 3}}, "lines": {}, "dry": 0}
	check(FieldJournal.is_whole(s, "owl", 1) and not FieldJournal.is_whole(s, "owl", 0), "what was known stays known")
	Wildlife.meet(s, "owl", 0, 2.0)
	check(not FieldJournal.is_whole(s, "owl", 0), "and who is met from now on is waiting for a picture")


func case_damaged() -> void:
	for wrong: Variant in [3, [], {"owl": 3}, {"owl": {"barn": {"t_utc": "x"}}}, {"owl": {"barn": {"t_utc": 1.0, "pic": 4, "high": 0.1, "own": false}}}]:
		for part: String in ["shots", "known"]:
			var s := a_home()
			Wildlife.meet(s, "owl", 1, 5.0)
			s.state.wildlife[part] = wrong
			Mend.home(s.state, s.content, 10.0)
			s.resume(s.state, 10.0)
			check(not FieldJournal.is_whole(s, "owl", 0) and FieldJournal.shot(s, "owl", 1).is_empty(), "%s is mended" % [wrong])


func bird() -> Dictionary:
	var all: Array = main.postcards.spotting.everybody().filter(func(w: Dictionary) -> bool: return w.get("id", "") == "wagtail")
	return all[0] if not all.is_empty() else {}


## Looked at through the camera, photographed, and then on its page with all there is to know.
func case_a_picture() -> void:
	await calm_home()
	await go_out("washing_cove", "", "wagtail")
	main.postcards.open()
	await wait(0.5)
	var who := bird()
	main.postcards.look_at_them(who)
	await wait(0.5)
	var camera: CameraPage = main.postcards.camera
	check(camera._name.text == Wildlife.called("wagtail", who.kind) and camera._fact.text == Wildlife.fact("wagtail", who.kind) and camera._none.visible, "its full name, a fact, and that there is no picture yet")
	check(not camera._card.get_global_rect().intersects(camera._take.get_global_rect()), "the note leaves the button free")
	main.postcards.close()
	await wait(0.3)
	main.postcards.open_at(who.node)
	await wait(4.0)
	await press("Take the picture")
	await wait(1.0)
	check(Wildlife.short("wagtail", who.kind) in main.postcards.camera.hint(), "it says that it is in the journal: %s" % main.postcards.camera.hint())
	var shot := FieldJournal.shot(sim, "wagtail", who.kind)
	var first: String = shot.get("pic", "")
	check(not shot.is_empty() and not main.pictures.by_id(shot.pic).is_empty(), "the picture is on its page")
	await press("Take the picture")
	await wait(1.0)
	main.postcards.close()
	check(main.postcards.spotting.pictures_of("wagtail", who.kind).size() == 2, "both pictures have it")
	main.wildlife.open_page_of("wagtail", who.kind)
	await wait(0.5)
	check(Wildlife.called("wagtail", who.kind) in labels() and Wildlife.kind_of("wagtail", who.kind).latin in labels() and main.words.journal.others in labels(), "the whole page, with the other picture under it: %s" % [labels().slice(0, 4)])
	var other: Dictionary = main.postcards.spotting.pictures_of("wagtail", who.kind).filter(func(p: Dictionary) -> bool: return p.id != first)[0]
	FieldJournal.pick(sim, "wagtail", who.kind, other.id)
	check(main.crabs.book._photo_of("wagtail", who.kind).id == other.id, "another can take its place")
	main.pictures.remove(other)
	check(main.crabs.book._photo_of("wagtail", who.kind).id == first and FieldJournal.is_whole(sim, "wagtail", who.kind), "deleted, the other one is back, and nothing is forgotten")
	main.crabs.book.show_kinds()
	await wait(0.5)
	check(main.crabs.book._prints.is_empty() and not AnimalBook._made.is_empty(), "among the others it is shown by the picture")
	main.crabs.close_book()


## Somebody right behind a rock isn't in the picture, and behind water or glass they are.
func case_behind_something() -> void:
	await calm_home()
	await go_out("washing_cove", "", "wagtail")
	main.postcards.open()
	await wait(0.5)
	var who := bird()
	main.postcards.look_at_them(who)
	main.postcards._fit()
	await wait(0.5)
	var is_in := func() -> bool: return main.postcards.spotting.seen(main.postcards.lens_of(main.postcards.camera.window())).any(func(one: Array) -> bool: return one[0] == "wagtail")
	check(is_in.call(), "in the open it is in the picture")
	var rock := MeshInstance3D.new()
	rock.mesh = BoxMesh.new()
	rock.mesh.size = Vector3.ONE * 0.8
	main.shore.add_child(rock)
	rock.global_position = Spotting.middle(who).lerp(main.view.global_position, 0.4)
	check(not is_in.call(), "right behind a rock it isn't")
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rock.material_override = glass
	check(is_in.call(), "behind glass it is")
	rock.queue_free()
	main.postcards.close()


## Pictures from before go in by the line they can be drawn again from.
func case_looks_back() -> void:
	var shots: Dictionary = Wildlife.of(sim).shots
	check(not main.pictures.all().is_empty() and shots.has("wagtail"), "there is a picture")
	if shots.is_empty():
		return
	var written: Array = main.pictures.all()[0].who
	main.pictures.all()[0].erase("who")
	var read: Array = main.postcards.spotting.who_in(main.pictures.all()[0])
	check(not read.is_empty() and read[0][0] == written[0][0] and absf(read[0][2] - written[0][2]) < 0.06 and absf(read[0][3] - written[0][3]) < 0.06, "its line says who and where: %s, %s" % [read, written])
	shots.clear()
	Wildlife.of(sim).erase("looked_back")
	main.wildlife.open_page()
	check(shots.has("wagtail"), "it is on the page")
	main.crabs.close_book()


## On a beach a touch gives the name and what can be done, as at home. Held, it speaks.
func case_ashore() -> void:
	await calm_home()
	await go_out("washing_cove", "", "wagtail")
	for c: Critters in main.wildlife.ashore.values():
		for one: Critters.One in c.ones:
			if one.id != "wagtail":
				continue
			var its := Wildlife.everyday(one.id, one.kind)
			await wait(1.0)
			check(main.wildlife.tap_ashore(on_screen(one.middle())), "it is touched")
			await wait(0.3)
			check(main._called.get("name") == its and main._called_at().has(its) and not main.hud.is_open(), "its everyday name lies over it, and nothing opens: %s" % [main._called])
			await picture("beach_name")
			await tap_at(main.hud.label_rect(its).get_center())
			await wait(0.8)
			check(main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind) == ["about", "photo"], "About and Photograph lie beside it: %s" % [main.arrange.tokens])
			await picture("beach_choices")
			var at: Array = main.arrange.tokens.filter(func(t: Dictionary) -> bool: return t.kind == "photo").map(func(t: Dictionary) -> Vector2: return t.at)
			if not at.is_empty():
				await tap_at(at[0])
				await wait(0.5)
				check(main.postcards.framing and main.postcards.camera.has_note(), "the camera comes up, with the note")
				main.postcards.close()
				await wait(1.0)
			var says: Callable = main.wildlife.held_ashore(on_screen(one.middle()))
			check(says.is_valid(), "it can be held")
			if says.is_valid():
				says.call()
				await wait(0.5)
				check(main.hud.has_bubble() or main.hud.toast_text() != "", "then it has something to say")
			main.hud.close()
			return
	check(false, "there is a wagtail on the beach")


## Whoever can be made out through the camera on a beach has a note with all that belongs to it. The same at home is in
## animal_name_test.gd.
func case_every_beach() -> void:
	for place: String in ["washing_cove", "long_sand"]:
		await calm_home()
		await go_out(place, "", "wagtail")
		await every_note(place, main.postcards.spotting.everybody().filter(func(w: Dictionary) -> bool: return w.has("id") and w.node.global_position.distance_to(main.person.global_position) < 14.0).map(func(w: Dictionary) -> Node3D: return w.node))
		main.postcards.close()


func every_note(where: String, nodes: Array) -> void:
	check(not nodes.is_empty(), "somebody is about %s" % where)
	for node: Node3D in nodes:
		if not is_instance_valid(node) or not main.postcards.open_at(node):
			continue
		await wait(3.5)
		main.postcards.camera.close_note()
		var who: Dictionary = main.postcards.spotting.of(node)
		if not who.is_empty() and main.postcards.camera.window().has_point(on_screen(Spotting.middle(who))):
			main.postcards.tap(on_screen(Spotting.middle(who)))
			await wait(0.2)
			var c: CameraPage = main.postcards.camera
			check(c.has_note() and c._name.text == Wildlife.called(c.note.id, c.note.kind) and c._under.text != "" and c._fact.text != "" and c._its_page.visible, "%s, %s: %s, %s" % [where, node.name, c._name.text, c._under.text])
		main.postcards.close()
		await wait(0.3)
