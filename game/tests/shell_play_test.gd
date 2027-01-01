extends "res://tests/build_play_test.gd"
## The larger shell (core/shell.gd) at home, by touch: raising, lowering and painting. With a folder after --, pictures too.


func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["ground_goes_up_and_down", "the_shell_is_painted", "the_first_shell_is_painted", "a_small_garden_has_neither"]))


func on_the_second(items := []) -> Dictionary:
	var s := begun(items)
	s.home.terraces = Shell.SECOND.keys()
	s.shell = Shell.fresh()
	s.shell.nth = 2
	return s


func picture(called: String) -> void:
	if not OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless":
		await wait(1.0)
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], called])


func touch_ground(tile: Vector2i) -> void:
	await tap_at(ground(tile))
	await wait(0.4)


func case_ground_goes_up_and_down() -> void:
	await open_home(on_the_second([["bench", 2, -3]]))
	await open_tray()
	var tile := Vector2i(5, -2)
	var level: String = sim.terrace_of(tile)
	var bench: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "bench" and i.tile[1] == -3)[0]
	var was: float = main.home.things[int(bench.uid)].position.y
	await choose(ShellTools.RAISE)
	check(main.home._stakes != null, "string goes round what can go up")
	await picture("raise")
	await touch_ground(tile)
	check(Shell.steps(sim.state, level) == 1, "one touch is one step up")
	check(is_equal_approx(main.home.things[int(bench.uid)].position.y, was + Shell.STEP), "and what stands there came along: %.2f, %.2f" % [was, main.home.things[int(bench.uid)].position.y])
	await touch_ground(tile)
	await picture("raised")
	await touch_ground(tile)
	check(Shell.steps(sim.state, level) == Shell.MOST and main.hud.toast_text() == main.words.hints.shell_top, "it goes no higher than it can, and says so")
	await touch_ground(Vector2i(2, 2))
	check(Shell.steps(sim.state, Shell.FIXED) == 0 and main.hud.toast_text() == main.words.hints.shell_fixed, "where the ladder is it stays")
	for left in [1, 0]:
		await tap_at(main.build._undo_box().get_center())
		await wait(0.3)
		check(Shell.steps(sim.state, level) == left, "Undo takes one step back: %d left" % left)
	check(is_equal_approx(main.home.things[int(bench.uid)].position.y, was), "and the bench is where it was")
	await choose(ShellTools.LOWER)
	for i in 3:
		await touch_ground(tile)
	check(Shell.steps(sim.state, level) == -Shell.MOST and main.hud.toast_text() == main.words.hints.shell_bottom, "and down")
	await picture("lowered")


func case_the_shell_is_painted() -> void:
	await open_home(on_the_second())
	await open_tray()
	await choose(ShellTools.PAINT)
	var tray: BuildTray = main.build
	check(tray.shell.painting and tray.choices() == [ShellTools.OWN] + Shell.PAINTS.keys().map(func(id: String) -> String: return ShellTools.COLOUR + id), "the colours lie on the tray, and no flower that was never picked: %s" % [tray.choices()])
	await wait(1.2)
	await picture("paint")
	for id: String in Wardrobe.dyes():
		Colours.learn(sim, id)
	check(tray.choices().size() == 30, "each flower that was picked adds its colour")
	await wait(0.3)
	await picture("flowers")
	tray._slide = tray._widest()
	await wait(0.3)
	await picture("flowers_end")
	await tap_at(tray._chip_box(tray.choices().find("paint_sky_daisy")).get_center())
	check(Shell.paint(sim.state) == ["sea", "deep", "sky_daisy"], "the shell itself first: %s" % [Shell.paint(sim.state)])
	check(main.home.ground._pieces.terrace_4.mesh == ShellLook.painted(main.home.ground.piece_of("terrace_4"), Shell.paint(sim.state)), "under every garden at once")
	await wait(0.4)
	await picture("sky_daisy")
	tray._slide = 0.0
	await tap_at(tray._chip_box(0).get_center())
	check(Shell.paint(sim.state) == ["sea", "deep"], "and cream again")
	await tap_at(tray._band_box(0).get_center())
	check(ShellTools.OWN not in tray.choices(), "a band came with one of the six")
	await tap_at(tray._chip_box(tray.choices().find("paint_plum")).get_center())
	check(Shell.paint(sim.state) == ["plum", "deep"], "then the wide band: %s" % [Shell.paint(sim.state)])
	await tap_at(tray._band_box(1).get_center())
	await tap_at(tray._chip_box(tray.choices().find("paint_sun")).get_center())
	check(Shell.paint(sim.state) == ["plum", "sun"], "then the thin one")
	await wait(0.4)
	await picture("painted")
	await tap_at(tray._undo_box().get_center())
	check(Shell.paint(sim.state) == ["plum", "deep"], "Undo has the last one back")
	await tap_at(tray._remove_box().get_center())
	await wait(0.9)
	check(tray.on and not tray.shell.painting and tray.what != ShellTools.PAINT, "Back goes to the grounds, and the view goes back: %s %.2f" % [tray.what, main.view.zoom])
	await choose(ShellTools.PAINT)
	await tap_at(tray._done_box().get_center())
	await wait(0.9)
	check(not tray.on and absf(main.view.zoom - 1.0) < 0.05, "and the tick ends it all: %.2f" % main.view.zoom)
	await open_tray()
	check(not tray.shell.painting and tray.what != ShellTools.PAINT, "it opens on the grounds")


func case_the_first_shell_is_painted() -> void:
	var s := begun()
	s.home.terraces = Shell.FIRST.keys()
	await open_home(s)
	await open_tray()
	await choose(ShellTools.PAINT)
	await tap_at(main.build._band_box(0).get_center())
	await tap_at(main.build._chip_box(main.build.choices().find("paint_deep")).get_center())
	await wait(1.0)
	await picture("first")
	check(Shell.paint(sim.state) == ["deep", "sea"], "the first shell is painted as well")


func case_a_small_garden_has_neither() -> void:
	var s := begun()
	s.home.terraces = ["terrace_1", "terrace_2"]
	await open_home(s)
	await open_tray()
	check(not main.build.choices().any(func(id: String) -> bool: return id in [ShellTools.RAISE, ShellTools.LOWER, ShellTools.PAINT]), "with crust still on the shell there is nothing to paint")
	sim.state.home.terraces.append("terrace_3")
	check(ShellTools.PAINT in main.build.choices() and ShellTools.RAISE not in main.build.choices(), "then there is paint, and only the larger shell goes up and down")
