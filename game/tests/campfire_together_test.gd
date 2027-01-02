extends "res://tests/alongside_test.gd"
## Music round the fire with friends. Ann lives here, Ben and Cat are over and on the beach with her.
##   godot --headless --path game -s res://tests/campfire_together_test.gd


func _initialize() -> void:
	OS.set_environment("PLACE", "long_sand")
	await set_up(["ann", "ben", "cat"])
	await play([start, down_there, comes_along, in_time, kept_by_both, same_stone, rubbish, leaves])
	finish("Campfire together test")


func camp(who: String) -> Pastime:
	return pastime(who, "campfire")


func stand(who: String, by: Vector2i) -> void:
	var main: Node = phones[who].main
	main.walker.enter(camp(who)._part().spot("entry") + by, main.shore.at, main.shore.can_walk)


func comes_along() -> void:
	light("day", 12.0)
	for who: String in ["owl", "kangaroo"]:
		Wildlife.of(phones.ann.sim).met_utc[who] = 1000.0
	Wildlife.of(phones.ben.sim).met_utc.wombat = 1000.0
	for who: String in ["ann", "ben"]:
		stand(who, Vector2i(["ann", "ben"].find(who) - 1, -1))
	await wait(1.5)
	hush("ann")
	hush("ben")
	camp("ann").go_to()
	await until(func() -> bool: return camp("ann").on, "Ann sits down", 30.0)
	await until(func() -> bool: return with("ben").who.get("ann", "") == "campfire", "Ben knows where she is")
	await until(func() -> bool: return camp("ben")._burn > 0.9, "and sees the fire she lit")
	await until(func() -> bool: return phones.ben.main.together.answers.is_up(), "and is offered to come")
	check(away("ben").light() == "day", "for him it is still day")
	hush("ben")
	camp("ben").go_to()
	await until(func() -> bool: return camp("ben").on, "he sits down", 30.0)
	await until(func() -> bool: return away("ben").light() == "night" and phones.ann.main.light_now() == "night", "evening comes for both", 20.0)
	await until(func() -> bool: return camp("ann")._friends.get("ben", {}).get("s", -1) == camp("ben").seat and camp("ben")._friends.ann.s == camp("ann").seat, "each knows the other's stone")
	check(camp("ann").seat != camp("ben").seat, "which are two")
	check(camp("ben")._coming == camp("ann")._coming and "wombat" not in camp("ben")._coming, "the animals are those of Ann's island: %s" % [camp("ben")._coming])
	camp("ben")._swap()
	await until(func() -> bool: return camp("ann")._kits.get("ben", {}).get("n", -1) == FireBand.DRUM, "Ann sees him take the drum")
	await until(func() -> bool: return phones.ann.main.together.company.people.ben.seated, "and him on his stone")
	await wait(2.0)


func in_time() -> void:
	camp("ann")._played.clear()
	for i in 24:
		if i % 3 == 0:
			camp("ann")._strike([2, 3, 4, 5, 4, 3, 1, 0][i / 3])
		camp("ben")._strike(i % 2)
		await wait(0.3)
	check(camp("ann")._kits.ben.age < 2.0, "Ann sees his hands come down")
	check(camp("ben")._melody.size() >= 6, "Ben hears her: %d" % camp("ben")._melody.size())
	var shift: int = camp("ann")._friends.ben.shift
	check(posmod(shift, FireBand.BEAT) == 0, "his notes keep their place in the beat")
	await picture("ann", "f_ann")
	await picture("ben", "f_ben")
	# He writes, and what he played goes on.
	phones.ben.main.hud.keyboard = func() -> float: return 300.0
	var slot: int = camp("ann")._slot
	await until(func() -> bool: return camp("ann")._slot > slot + FireBand.BAR * 12, "a long while", 60.0)
	check(camp("ann")._kits.ben.age < 3.0, "his drum goes round while he writes: %.1f" % camp("ann")._kits.ben.age)
	await picture("ben", "f_writes")
	phones.ben.main.hud.keyboard = phones.ben.main.hud._keyboard_now
	check(camp("ann").bars >= FireBand.BAKED_AT and camp("ben").bars >= FireBand.BAKED_AT, "it has gone on for both: %d %d" % [camp("ann").bars, camp("ben").bars])
	check(Outings.times(phones.ben.sim, "campfire") == 1 and Outings.times(phones.ann.sim, "campfire") == 1, "and counts for each")
	check(camp("ann")._animals.size() == 3, "the animals are there")


func kept_by_both() -> void:
	camp("ann")._tune = FireBand.tune_of(camp("ann")._played)
	check(not camp("ann")._tune.is_empty(), "there is a tune in it")
	var tune: Array = camp("ann")._tune
	camp("ann")._keep(tune)
	check(FireBand.is_kept(phones.ann.sim, tune), "Ann keeps it")
	await until(func() -> bool: return camp("ben")._offered.get("notes", []) == tune, "Ben is asked whether he wants it too")
	camp("ben")._taken = true
	await until(func() -> bool: return camp("ben").next_step().get("say", "").contains(phones.ben.main.together.called("ann")), "by her name")
	camp("ben").next_step().do.call()
	check(FireBand.is_kept(phones.ben.sim, tune), "and has it at his own home")


func same_stone() -> void:
	var was: int = camp("ann").seat
	with("ben").tell("campfire", {"s": was, "n": 1, "r": -5})
	await until(func() -> bool: return camp("ann").seat != was, "the one who was there later moves over")
	camp("ben")._tell()
	await wait(1.0)


func rubbish() -> void:
	for bad: Variant in NONSENSE:
		for key: String in ["s", "n", "r", "b", "t", "l", "keeps", "who", "bars"]:
			with("ben").tell("campfire", {"s": 1, "n": 1, "t": 5, "b": 1}.merged({key: bad}, true))
			with("cat").tell("campfire", {key: bad})
	await wait(1.5)
	check(camp("ann").on and camp("ben").on, "nonsense is passed over")
	check(camp("ann")._due.size() <= 70, "and doesn't pile up")
	camp("ben")._tell()


func leaves() -> void:
	camp("ben").back()
	await until(func() -> bool: return not camp("ann")._friends.has("ben"), "Ann sees Ben get up")
	check(not camp("ann")._kits.has("ben") and phones.ann.main.together.company.people.ben.person.grip.is_empty(), "with nothing in his hands")
	check(phones.ben.main.person.visible and phones.ben.main.mode == phones.ben.main.Mode.VISITING, "and he is on his feet")
	camp("ann").back()
	await until(func() -> bool: return not is_instance_valid(camp("ann")._root) and not is_instance_valid(camp("ben")._root), "and the fire goes out for both", 20.0)
	await until(func() -> bool: return away("ben").light() == "day", "and it is day again over there", 20.0)
