class_name SettingsChoices
extends RefCounted
## What each choice in Settings does. main.gd holds it, and ui/settings pages show them.

var game: Node


func _init(of: Node) -> void:
	game = of


func open_settings(more := false) -> void:
	var testing: bool = ProjectSettings.get_setting("shellbound/test_version", false)
	var options := {"sound": game.sound.on, "labels": game.hud.labels_on, "ideas": game.ideas_on, "text": game.text_size(), "still": game.less_motion(), "zoom": game.talks_by_zoom(), "left_hand": game.hud.left_hand, "quests_low": game.hud.note.low, "halved": game.look.is_halved(),
		"light": game.light_now(), "light_says": game.light_says(), "light_wants": game.hud.cog_wants, "testing": testing, "privacy": not OS.has_feature("web"), "homes": game.words.backup.homes, "tell_us": game.words.tell_us.title}
	if game.feel.can():
		options.touch = game.feel.on
	if game.backup.can():
		options.saving = game.backup.in_short()
		options.cloud = game.words.backup.to_cloud
	options.play_with = (Friends.on() or Visits.on()) and game.mode in [game.Mode.HOME, game.Mode.SHORE, game.Mode.VISITING]  # As in the satchel.
	game.hud.open_settings(game.version_text(), options, _on_settings, more)


## Music, nature and everything touched, each as loud as the player likes. Music that was switched off is at the very left.
func open_volume() -> void:
	var now: Dictionary = game.sound.loudness.duplicate()
	if not game.sound.music_on:
		now.Music = 0.0
	game.hud.open_volume(now, game.sound.on, _on_volume, _on_settings, game.sound.others)


func _on_volume(part: String, value: float) -> void:
	if part == "Music":  # Builds from before this page know only on and off.
		game.sound.music_on = value > 0.0
		game._keep_option("music", game.sound.music_on)
	game.sound.set_loudness(part, value)
	game._keep_option("loud_" + part.to_lower(), snappedf(value, 0.01))


func open_testing() -> void:
	var words: Dictionary = game.words.testing
	var rows := [["right", game.words.counts.title, game.words.counts.on if game.counts.is_counting() else game.words.counts.off, game.counts.is_counting(), _on_settings.bind("counts")]] if Counts.on() else []
	game.hud.open_rows(words.title, "", rows + [
		["still", words.phone, words.phone_note, false, _on_settings.bind("runs")],
		["right", words.day, words.day_note, false, _on_settings.bind("day")]], [[[words.back, _on_settings.bind("back")]]])


func _on_settings(what: String) -> void:
	if what.begins_with("light:"):
		game.set_light(what.get_slice(":", 1))
		return
	match what:
		"sound", "touch", "labels", "ideas", "text", "still", "zoom", "hand", "quests_low", "tucked", "rate":
			var value: Variant = false
			match what:
				"sound": game.sound.on = not game.sound.on
				"touch":
					game.feel.on = not game.feel.on
					game.buzz(0.5)  # So that whoever switches it on knows what it is.
				"labels": game.hud.labels_on = not game.hud.labels_on
				"ideas": game.ideas_on = not game.ideas_on
			match what:
				"sound": value = game.sound.on
				"touch": value = game.feel.on
				"labels": value = game.hud.labels_on
				"ideas": value = game.ideas_on
				"text": value = Paper.SIZES[(Paper.nearest(game.text_size()) + 1) % Paper.SIZES.size()]
				"still": value = not game.less_motion()
				"zoom": value = not game.option("zoom", false)
				"hand": value = not game.hud.left_hand
				"quests_low": value = not game.hud.note.low
				"tucked": value = not game.hud.note.tucked
				"rate": value = 60 if game.look.is_halved() else 30
			game._keep_option(what, value)
			game.apply_wishes()
			open_settings(what in ["hand", "quests_low", "tucked", "zoom", "rate"])
		"volume":
			open_volume()
		"volume_heard":
			game.sound.play("done")
		"volume_sound":
			game.sound.on = not game.sound.on
			game._keep_option("sound", game.sound.on)
			open_volume()
		"settings":
			open_settings()
		"name":
			var was: String = game.sim.state.crab.name
			game.ask_name(func() -> void:
				if game.sim.state.crab.name != was:
					game.nipper.say(game.words.nipper.renamed))
		"you":
			var now_called := Friends.me(game.sim)
			game.ask_you(game.words.nipper.you if now_called == "" else (game.words.nipper.you_again as String).format({"you": now_called}))
		"looks":
			game.pastimes.leave()  # They get up to be looked at.
			game.dressing.open_looks(func() -> void:
				game.crabs.close_book()
				open_settings(true))
		"homes":
			game.backup.open_page()
		"saving":
			game.backup.switch()
			open_settings()
		"play_with":
			game.together.open_page()
		"credits", "privacy", "moving":
			game.look.covered = true  # The page covers the world, so it rests.
			game.hud.open_credits(open_settings.bind(true), Privacy.pieces(game.backup.can()) if what == "privacy" else game.words.moving if what == "moving" else [])
			game.hud._reading.tree_exiting.connect(func() -> void: game.look.covered = false)  # However it goes.
		"testing":
			open_testing()
		"counts":
			if game.counts.is_counting():
				game.counts.answer(false)
				open_testing()
			else:
				game.counts.open_words(open_testing, func() -> void:
					game.counts.answer(true)
					open_testing())
		"tell_us":
			game.tell_us.open_page()
		"runs":
			game.gauge.open_page(open_testing)
		"back":  # From the page for testing, which is behind More.
			open_settings(true)
		"day":
			game.skip(24.0)
