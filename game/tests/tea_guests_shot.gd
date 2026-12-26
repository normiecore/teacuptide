extends "res://tests/tea_guests_test.gd"
## Pictures of company for tea, for looking at. Not a test. Give it a folder after `--`, and a real display, as for
## housemates_shot.gd.


func _init() -> void:
	OS.set_environment("ONLY", OS.get_environment("ONLY") if OS.get_environment("ONLY") else "pictures")


func shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(name + ".png"))


func more_chairs(at: Vector2i) -> void:
	for x in 2:
		sim.state.bag.stored_items.append({"id": "dining_chair", "from_place": "long_sand", "skin": null})
		sim.place_stored("dining_chair", at + Vector2i(x, -1), 0, main.clock.now())
	main.home.refresh()


func case_pictures() -> void:
	await until(func() -> bool: return main.mode == main.Mode.WAKING, "the game opens", 60.0)
	root.size = Vector2i(780, 1688)
	await quiet_home([["cottage", 1, 1]])
	company()
	for id: String in Named.all():
		for c: Dictionary in Named.chapters(id):
			Named._kept(sim, id).told[c.id] = main.clock.now() - 90000.0
	await go_in("cottage")
	sim.state.home.items = []
	var r := Content.rect_of(main.rooms.room.level).position
	var table := lay_table(r + Vector2i(1, 2))
	more_chairs(r + Vector2i(1, 2))
	main.tea_guests._tea = main.tea
	if not main.tea.poured.is_connected(main.tea_guests._on_poured):
		main.tea.poured.connect(main.tea_guests._on_poured)
	sim.state.bag.stored_items.append({"id": "tea_tray", "from_place": "long_sand", "skin": null})
	Tea.put_pot(sim, table, sim.state.bag.stored_items[-1])
	main.home.refresh()
	main.furniture.sets.dining.touch(Meals.chair_at(sim, table, 3), Vector2.ZERO)
	await wait(5.0)
	main.tea.fill(table, [{"id": "ginger", "dry": true}, {"id": "coast_rosemary", "dry": false}])
	await wait(2.0)
	await shoot("0_pouring")
	await wait(4.0)
	await shoot("1_poured")
	main.tea_guests.ask(-1)
	await wait(5.0)
	await shoot("2_who")
	main.hud.cloth.open = false
	var uid := str(int(Kin.about(sim)[0].uid))
	for who: Array in [["kin", uid, "Pocket"], ["folk", "nell", "Nell"], ["named", "doris", "Doris"]]:
		main.tea_guests.invite({"kind": who[0], "id": who[1], "name": who[2]})
		await sits(who[1])
	await wait(2.0)
	main.hud.hush()
	main.view.zoom = 0.45
	await wait(3.0)
	await shoot("3_all")
	main.tea_guests.touch_guest(guests()[2])
	await wait(4.5)
	await shoot("4_talk")
	main.hud.close()
	await wait(2.0)
	main.tea_guests._offer_bye(guests()[0])
	await wait(1.5)
	await shoot("5_bye")
