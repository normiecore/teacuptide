extends "res://tests/visit_rooms_test.gd"
## Friends who write to each other while one of them is in the cottage.
##   scripts/test.py chat_rooms


func _initialize() -> void:
	Chat.switched_on = true
	await set_up(["ann", "ben", "cat"])
	furnish()
	await gather(["ben", "cat"])
	await play([one_inside, both_inside])
	finish("Chat rooms test")


func says(who: String, text: String) -> void:
	await until(func() -> bool: return phones[who].main.together.chat.write(text) == "", "%s writes: %s" % [who, text])


func one_inside() -> void:
	for who: String in ["ann", "ben"]:
		phones[who].main.together.chat.agree()
		phones[who].main.together.chat.turn(true)
	await go_in("ann")
	await until(func() -> bool: return phones.ben.main.together.chat.readers() == ["ann"], "Ann still reads him from her cottage")
	await says("ben", "Can you hear me?")
	await until(func() -> bool: return phones.ann.main.hud.toast_text().contains("Can you hear me?"), "it stands low on her screen, because he isn't there to be seen")
	check(not company("ann").people.ben.words.visible, "and over nobody's head")
	phones.ann.main.together.chat.open()
	await wait(0.6)
	await says("ann", "Yes, come in")
	await until(func() -> bool: return phones.ben.main.hud.toast_text().contains("Yes, come in"), "and hers on his")
	await picture("ann", "inside")
	phones.ann.main.hud.close()


func both_inside() -> void:
	await go_in("ben")
	await until(func() -> bool: return company("ann").people.ben.place == n, "Ann sees him come in")
	await says("ben", "What a lovely room")
	await until(func() -> bool: return company("ann").people.ben.words.visible and company("ann").people.ben.words.text == "What a lovely room", "now it stands over his head")
	phones.ben.main.hud.keyboard = func() -> float: return 291.0 if phones.ben.main.hud.is_open() else 0.0  # As an iPhone's.
	phones.ben.main.together.chat.open()
	await wait(1.5)
	var body := on_screen("ben", phones.ben.main.person.global_position + Vector3(0, 0.6, 0))
	check(body.y > 60.0 and body.y < phones.ben.main.hud._sheet.get_global_rect().position.y, "and Ben is in view while he writes: %s" % body)
	await picture("ben", "inside")
	phones.ben.main.hud.close()
	await go_out("ann")
	await until(func() -> bool: return company("ben").people.ann.down, "Ann has gone out")
	await says("ann", "Back soon")
	await until(func() -> bool: return phones.ben.main.hud.toast_text().contains("Back soon"), "and is still heard")
