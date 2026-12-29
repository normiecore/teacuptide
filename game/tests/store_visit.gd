extends "res://tests/together_test.gd"
## The App Store's picture with friends: four people on four pretend phones, at the home that store_pictures.gd keeps.
## HOME_FILE is that home. SMALL=1 keeps it phone-sized. How to run it: store/pictures.sh.

## Everybody but Ann, whose home it is, has chosen their own looks and clothes.
const LOOKS := {
	"ben": [{"skin": 5, "hair": "curls", "shade": "black", "eyes": "brown", "extras": ["glasses"]}, ["knit_hat", "dungarees"]],
	"cat": [{"skin": 0, "hair": "braids", "shade": "red", "eyes": "green", "extras": []}, ["flower_crown", "striped_shirt"]],
	"dee": [{"skin": 4, "hair": "bun", "shade": "black", "eyes": "brown", "extras": []}, ["straw_hat", "fishers_jumper"]],
}
const STAND := {"ann": Vector2i(3, 5), "ben": Vector2i(1, 5), "cat": Vector2i(4, 5), "dee": Vector2i(2, 3)}


func home_for(who: String) -> Dictionary:
	if who == "ann":
		return SaveFile.decode(FileAccess.get_file_as_string(OS.get_environment("HOME_FILE")))
	var s: Dictionary = super(who)
	s.looks = LOOKS[who][0]
	return s


func _initialize() -> void:
	ProjectSettings.set_setting("shellbound/test_version", false)
	await set_up(["ann", "ben", "cat", "dee"])
	for who: String in LOOKS:
		var p: Phone = phones[who]
		for id: String in LOOKS[who][1]:
			Wardrobe.wear(p.sim, int(Wardrobe._add(p.sim, id, 0.0).uid), 1.0)
		p.main.dressing.refresh()
	for p: Phone in phones.values():
		p.main.ideas_on = false
	await play([friends])
	finish("Store visit")


func friends() -> void:
	var ann: Node = phones.ann.main
	for i: Dictionary in ann.sim.state.home.items:
		if i.id == "fire_ring":
			i.on = true
	ann.home.refresh()
	await gather(["ben", "cat", "dee"])
	ann.sim.state.home.items = ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != "guest_book")
	ann.home.refresh()
	ann.crab.drowsy = false
	ann.nipper.body.visible = false
	ann.beckon.process_mode = Node.PROCESS_MODE_DISABLED
	ann.beckon.marks.visible = false
	for who: String in phones:
		var main: Node = phones[who].main
		main.light_override = OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day"
		main.weather.show_now("clear")
		main.walker.enter(STAND[who], (main.home if who == "ann" else away(who).home).tile_middle, main.open_at_home)
	var tries := OS.get_environment("VIEWS").split(",") if OS.has_environment("VIEWS") else PackedStringArray(["t42z60"])
	for v: String in tries:
		ann.view.turn = deg_to_rad(v.get_slice("z", 0).trim_prefix("t").to_float())
		ann.view.zoom = v.get_slice("z", 1).to_float() / 100.0
		ann.view.cut()
		await wait(4.0)
		for i in 45:
			_face(ann)
			await process_frame
		for who: String in LOOKS:
			phones[who].main.together.pages.perform({"ben": "wave", "cat": "cheer", "dee": "wave"}[who])
		ann.travel.busy = true
		ann.crab.look_at_point(ann.view.global_position, 60.0)
		ann.hud.close()
		ann.hud.hush()
		var bodies: Array = ann.together.company.people.keys().map(func(id: String) -> Node3D: return ann.together.company.body(id))
		for i in bodies.size():
			bodies[i].play(["cheer", "clap", "wave"][i % 3])
		ann.person.play("cheer")
		for i in 7:  # The clock runs four times as fast here, and a wave takes two seconds.
			_face(ann)
			await process_frame
		await keep("friends" if tries.size() == 1 else "friends_" + v)


## Towards whoever looks at the picture.
func _face(ann: Node) -> void:
	for who: String in phones:
		var person: Node3D = phones[who].main.person
		var to: Vector3 = ann.view.global_position - person.global_position
		person.rotation.y = atan2(to.x, to.z) - (person.get_parent() as Node3D).global_rotation.y
	for id: String in ann.together.company.people:  # As they are drawn on her phone, which follows a little later.
		var body: Node3D = ann.together.company.body(id)
		var to: Vector3 = ann.view.global_position - body.global_position
		body.rotation.y = atan2(to.x, to.z) - (body.get_parent() as Node3D).global_rotation.y


func keep(what: String) -> void:
	var p: Phone = phones.ann
	var large := not OS.has_environment("SMALL")
	Engine.time_scale = 0.05
	show_screen(p, true)
	if large:
		p.view.size_2d_override = SIZE
		p.view.size_2d_override_stretch = true
		p.view.size = Vector2i(1320, 2868)
	for i in 5:
		p.main.crab._blink = 2.0
		if large:
			p.main.look.stage.size = Vector2i(1320, 2868)
			p.main.look.stage.msaa_3d = Viewport.MSAA_4X
		await RenderingServer.frame_post_draw
	var picture_ := p.view.get_texture().get_image()
	picture_.convert(Image.FORMAT_RGB8)
	picture_.save_png(pictures.path_join(what + ".png"))
	print("KEPT ", what, " ", picture_.get_size())
	show_screen(p, false)
	Engine.time_scale = 4.0
