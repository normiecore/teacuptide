extends "res://tests/shot.gd"
## A long sitting: round every place and page again and again. After the first rounds nothing more may be kept: whatever
## grows with each round would slow a phone down over an hour. ROUNDS=20 plays longer.


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://long_test.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var first := {}
	var last := {}
	var kb := []
	var bad := 0
	var rounds := int(OS.get_environment("ROUNDS")) if OS.has_environment("ROUNDS") else 2
	for i in rounds + 3:
		for shot: String in ["home_day", "beach_ashore_day", "river_ashore_dusk", "pool_near_day", "cove_ashore_day", "grass_ashore_day", "caves_ashore_night", "built_night", "garden_day", "third_day", "book_day", "card_day", "look_day", "prow_day", "home_berg_day"]:
			await _set_up(main, shot)
			for f in 40:
				await process_frame
			var twice := _drawn_twice(main)
			if twice > 0 and i == 0:
				bad += 1
				print("%s: %d pieces are drawn by themselves and again in a Gather" % [shot, twice])
			if OS.has_environment("EACH"):
				print("%s %s" % [shot, _count()])
		main.hud.hush()
		await _put_sounds_away(main.sound)
		last = _count()
		kb.append(last.KB)
		main.sound.on = true
		if i == 2:
			first = last
		print("round %d: %s" % [i + 1, last])
	# Memory goes up and down by half a megabyte from one round to the next, also when nothing is kept (rounds 3 to 7 once: 698547,
	# 698288, 698862, 698343, 698402). So the lower of two rounds is compared with the lower of two: what is kept is in both, and the limit is tighter for it (it was 150).
	first.KB = mini(kb[1], kb[2])
	last.KB = mini(kb[-2], kb[-1])
	for what: String in first:
		var each: float = (last[what] - first[what]) / float(rounds)
		if each > {"things": 40, "nodes": 4, "kept files": 1, "left loose": 0.5, "KB": 100}[what]:
			bad += 1
			print("%s grow by %.1f a round" % [what, each])
	print("Long test: %s" % ("fine" if bad == 0 else "%d problems" % bad))
	quit(int(bad > 0))


## The music keeps the notes of its last two pieces, some of which have twice as many as others, and the place keeps the next
## few waves and calls. That is chance and not growth, so they are let go before counting. Whatever else is left behind counts.
func _put_sounds_away(sound: Sound) -> void:
	sound.on = false
	while not sound.music._jobs.is_empty():
		await process_frame
	for path: String in sound.nature._streams.keys():
		while sound.nature._streams.get(path, sound) == null and sound.nature._stream(path) == null:
			await process_frame
	sound.nature._streams.clear()
	sound.music._shelves.clear()
	sound.music._bells = []  # Read once, at the first shimmer, whichever round that is in.
	for p: AudioStreamPlayer in sound.music._players + sound.nature._voices.map(func(v: Dictionary) -> AudioStreamPlayer: return v.player):
		p.stream = null
	# What was sounding is let go by the sound thread, which goes by the real clock.
	for i in 3:
		await process_frame
		OS.delay_msec(150)
	await process_frame


func _count() -> Dictionary:
	return {"things": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"kept files": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), "left loose": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), "KB": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1024.0)}


func _drawn_twice(main: Node) -> int:
	var n := 0
	for g: Node in main.find_children("*", "MeshInstance3D", true, false):
		if g is Gather and not g.is_queued_for_deletion():
			n += g._parts.filter(func(p: Variant) -> bool: return is_instance_valid(p) and p.layers != 0).size()
	return n
