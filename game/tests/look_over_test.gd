extends "res://tests/look_over.gd"
## Every page fits: no words cut off or over each other, and nothing to touch under the notch or the home bar, on both
## shapes of iPhone, with small, normal and largest words. The ways out are where they are on every other page, Back goes to
## the page before and Close to the world. See tests/look_over.gd, and scripts/look_over.py for the pictures.
## In two halves, how pages look and then their ways out, because the whole came near the time a test may take.
## PAGE=runs,tell_us looks at those pages only.
## Also run with: HALF=2
## Also run with: PHONE=se
## Also run with: PHONE=se HALF=2

var failures := PackedStringArray()


func _initialize() -> void:
	seed(7)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://look_over_test.json")
	main.save_file.erase()
	root.add_child(main)
	await _loaded()
	var small := OS.get_environment("PHONE") == "se"
	var second := OS.get_environment("HALF") == "2"
	root.size = Vector2i(474 if small else 390, 844)
	OS.set_environment("NOTCH", "25,0" if small else "62,34")
	for words: String in ["0.74", "0.85", "1.45"] if not second else []:
		OS.set_environment("TEXT", words)
		for page: String in PAGES if not OS.has_environment("PAGE") else OS.get_environment("PAGE").split(","):
			await _turn_to(page)
			main.hud._fps.visible = false
			for i in 40:
				await process_frame
			if not _is_out() and page not in NO_PAGE:
				failures.append("%s never opened (%s)" % [page, "crabs are busy" if main.crabs.busy() else "nothing in the way"])
			for wrong: String in look_at(root):
				failures.append("%s, words %s: %s" % [page, words, wrong])
			for wrong: String in ways_out(page):
				failures.append("%s, words %s: %s" % [page, words, wrong])
	OS.set_environment("TEXT", "0.85")
	for page: String in (PAGES.keys() if not OS.has_environment("PAGE") else Array(OS.get_environment("PAGE").split(","))) if second else []:
		for text: String in ["Back", "Close"]:
			await _turn_to(page)
			for i in 60 if main.crabs.book is HopePage else 10:  # The list of quests takes no touch in its first third of a second.
				await process_frame
			if not await does_as_it_says(text):
				failures.append("%s: %s doesn't do what it says" % [page, text])
	if second:
		_names_fit()
	if second and not small:
		await _keeps_clear()
	for dye: String in Wardrobe.dyes():  # A colour without its flower could only be told by the colour.
		if not main.content.plants.has(dye):
			failures.append("%s is a colour without a plant to show for it" % dye)
	main.save_file.erase()
	for f in failures:
		printerr("FAILED: " + f)
	print("Look over test %s" % ("passed" if failures.is_empty() else "failed"))
	quit(1 if failures.size() else 0)


## Or a page that can't be opened from here would pass by not being there.
func _is_out() -> bool:
	return is_instance_valid(main.crabs.book) or main.hud.is_open() or main.hud.cloth.open or main.build.on or main.postcards.is_open() \
			or is_instance_valid(main.hud._reading) or main.hud.toast_text() != ""


## What things are called has room under them on the tray, at every size of words.
func _names_fit() -> void:
	var names := {}
	for all: Dictionary in [main.content.objects, main.content.plants, Kitchen.dishes()]:
		for id: String in all:
			names[str(all[id].get("name", ""))] = true
	for id: String in Wardrobe.garments():
		names[str(Wardrobe.about(id).name)] = true
	for id: String in main.content.plants:  # What is picked from it is on the trays for colours.
		names[Sayings.capital(str(main.content.plants[id].get("gift", "")))] = true
	for id: String in Satchel.KEPT:
		names[Satchel.KEPT[id]] = true
	for size: float in Paper.SIZES:
		Paper.text = size
		for called: String in names:
			if Paper.font("Alegreya", 700).get_string_size(Cloth.short(called), HORIZONTAL_ALIGNMENT_LEFT, -1, SMALLEST).x > Cloth.each():
				failures.append("%s doesn't fit under its picture at words of %s" % [called, size])


## In a home so full that nothing near the player is free, Nipper stood in the middle of them.
func _keeps_clear() -> void:
	_is_home = false
	await _turn_to("settings")
	main.hud.close()
	for i in 200:
		await process_frame
		if main.nipper._tile == main.walker.tile and main.nipper._on_foot():
			failures.append("Nipper stands inside the player")
			return
