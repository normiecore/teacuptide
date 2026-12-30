extends "res://tests/our_mixed_test.gd"
## Two people who have just begun, one on an iPhone and one on an Android phone, make friends on their first evening with the
## phones never put away. Each goes over while the other is at home, and they have to see each other. The giant crab there wears
## the scarf of whoever lives there, never the guest's.
##   scripts/test.py our_first_evening


const SCARVES := {"ann": 40, "cat": 0}  ## How many rows each has knitted.


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(server)
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.ann.main.clock.now()
	server.clock = shelf.clock
	await set_up(["ann", "cat"])
	await play([a_name, friends, over_to_the_iphone, over_to_the_android])
	ProjectSettings.set_setting(SETTING, "")
	finish("Our first evening test")


func new_apple() -> Pretend:
	return Real.new(null if phones.has("ann") else shelf)


## The game asks who is there as soon as somebody has a name, and that is before visits are on.
func a_name() -> void:
	for who: String in phones:
		await friends_page(who)
		await type_name(who, {"ann": "Fern", "cat": "Wren"}[who])
		await wait(2.0)
		check(asked_by(who) == 0, "nothing of theirs goes to our server yet")
		await press(who, "Let friends visit")
		await press(who, "Close")
		await until(func() -> bool: return Visits.of(phones[who].sim).get("kept", false), who + "'s home is kept", 60.0)


func friends() -> void:
	phones.ann.sim.state.get_or_add("quiet", {}).knitting = {"runs": [[Knitted.NATURAL, 40]], "stitches": 0}
	phones.ann.main.pastimes.named("knitting").call("_put_on")
	near("cat").use_code(code("ann"))
	await until(func() -> bool: return not pal("cat", "ann").is_empty() and int(pal("cat", "ann").slot) >= 0, "Cat has knocked", 60.0)
	phones.cat.main.hud.close()
	await round_of("ann")
	near("ann")._let_in(code("cat"))
	await quiet_hands("ann")
	for i in 2:
		for who: String in ["ann", "cat"]:
			await round_of(who)
	check(near("cat").copies.size() == 1 and near("ann").copies.size() == 1, "each can go to the other's home")


func over_to_the_iphone() -> void:
	await over("cat", "ann")


func over_to_the_android() -> void:
	await over("ann", "cat")


func over(guest: String, host: String) -> void:
	await quiet_hands(guest)
	await quiet_hands(host)
	check(scarf(host) == SCARVES[host] and scarf(guest) == SCARVES[guest], "each crab wears its own: %d, %d" % [scarf(host), scarf(guest)])
	near(guest).go(pal(guest, host))
	await until(func() -> bool: return phones[guest].main.mode == phones[guest].main.Mode.VISITING, "%s is at %s's" % [guest, host], 60.0)
	await until(func() -> bool: return company(host).people.size() == 1 and company(guest).people.size() == 1, "%s and %s see each other" % [guest, host], 120.0)
	check(phones[guest].main.together.away.pal.is_empty() and scarf(guest) == SCARVES[host], "the crab there wears what it does at %s's: %d rows" % [host, scarf(guest)])
	if host == "ann":
		var knitting: Dictionary = phones.ann.sim.state.quiet.knitting
		Scarves.take_off(knitting)
		await until(func() -> bool: return scarf("cat") == 0, "Cat sees it come off", 10.0)
		Scarves.wear(knitting, 1)
		await until(func() -> bool: return scarf("cat") == SCARVES.ann, "and go on", 10.0)
	check(not door(guest)._no_sign_in and not door(host)._no_sign_in, "neither phone has given up on asking who is there")
	phones[guest].main.together.go_home()
	await until(func() -> bool: return phones[guest].main.mode == phones[guest].main.Mode.HOME, guest + " is home again", 60.0)
	await until(func() -> bool: return scarf(guest) == SCARVES[guest], guest + "'s own crab wears its own again", 10.0)
	await wait(4.0)


## Rows on the crab that is seen on this phone.
func scarf(who: String) -> int:
	var knit: Pastime = phones[who].main.pastimes.named("knitting")
	return knit.get("_scarf").rows_shown if knit.get("_scarf") else -1


func door(who: String) -> Door:
	return phones[who].main.together.door
