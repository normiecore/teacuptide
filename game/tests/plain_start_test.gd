extends SceneTree
## The game started as a player starts it, with nothing switched on by hand: what the story changes about everybody's talks has to
## be there. Every other test that calls Story.switch reads those files again, and can't see that they were read too early.
## So this one names none of the game's classes: naming one here would change the order in which Godot reads them.
##   godot --headless --path game -s res://tests/plain_start_test.gd


func _initialize() -> void:
	await process_frame
	var path := "user://plain_start_%d.json" % OS.get_process_id()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = load("res://core/save_file.gd").new(path)
	main.save_file.erase()
	root.add_child(main)
	var story: GDScript = load("res://core/story.gd")
	var failures := 0 if story.on == ProjectSettings.get_setting("shellbound/chapter_one", false) else 1
	var was := _all()
	story.switch(story.on)
	var now := _all()
	for what: String in now:
		if was[what] != now[what]:
			failures += 1
			printerr("FAILED: %s was read before the story was there" % what)
	print("ok      plain start" if failures == 0 else "FAILED  plain start")
	quit(mini(failures, 1))


func _all() -> Dictionary:
	return {"named": JSON.stringify(load("res://core/named.gd")._data), "folk": JSON.stringify(load("res://core/folk.gd")._data),
		"favours": JSON.stringify(load("res://core/favours.gd")._data), "scenes": JSON.stringify(load("res://core/scenes.gd").data)}
