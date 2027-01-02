extends "res://tests/alongside_test.gd"
## Friends at a game in the penguins' cafe. Ann lives here, Ben and Cat are over and on the beach with her.
##   godot --headless --path game -s res://tests/table_together_test.gd

const BAD := [null, 3, "x", [], {}, {"g": "tiles"}, {"g": "sowing", "n": 99999999999, "at": [0, 1]}, {"g": "pairs", "n": 500, "r": 1, "t": 0, "at": [0, 1], "last": {}, "c": "x"}, {"g": "", "n": "many"}, {"g": "nothing", "n": 900}]


func _initialize() -> void:
	OS.set_environment("PLACE", "river_mouth")
	await set_up(["ann", "ben", "cat"])
	await play([start, down_there, sit_down, in_turn, every_game, both_at_once, one_more, rubbish, gets_up, comes_back])
	finish("Table together test")


func cafe(who: String) -> Pastime:
	return pastime(who, "cafe")


func table(who: String) -> TablePlay:
	return cafe(who).table


func same(those: Array) -> bool:
	return those.all(func(w: String) -> bool: return table(w) != null and JSON.stringify(table(w).s) == JSON.stringify(table(those[0]).s))


func go_in(who: String) -> void:
	hush(who)
	cafe(who).start()
	await wait(1.0)
	cafe(who)._order("cafe_coffee")
	await until(func() -> bool: return cafe(who)._served, "%s has a cup" % who, 30.0)


func sit_down() -> void:
	light("day", 12.0)
	await go_in("ann")
	await go_in("ben")
	await until(func() -> bool: return table("ann").here().size() == 2 and table("ben").here().size() == 2, "both sit at the table")


## Whoever's turn it is plays. Returns whether there was a move.
func one_move(those: Array) -> bool:
	for who: String in those:
		var t := table(who)
		if t.is_my_turn() and not t.look.is_busy():
			return t.move(TableGames.RULES[t.s.g].think(t.s, t.my_place(), t._rng))
	return false


func in_turn() -> void:
	table("ann").begin("sowing")
	await until(func() -> bool: return table("ben").is_out() and same(["ann", "ben"]), "Ben has it before him too")
	check(table("ann").my_place() != table("ben").my_place(), "each has a side")
	for i in 4:
		await until(func() -> bool: return one_move(["ann", "ben"]), "somebody plays")
		await until(func() -> bool: return same(["ann", "ben"]), "and both see it")
	check(table("ann").is_my_turn() != table("ben").is_my_turn(), "one of them is next")
	var waits := "ann" if table("ben").is_my_turn() else "ben"
	check(not table(waits).move({"i": 0}), "and the other can't play")
	check(phones.ann.main.together._button.visible, "they can write to each other meanwhile")
	await until(func() -> bool: return "turn" in str(table(waits).next_step().get("say", "")), "it says whose turn it is")


func every_game() -> void:
	for id: String in TableGames.RULES:
		table("ben").begin(id)
		await until(func() -> bool: return table("ann").is_out() and table("ann").s.g == id and same(["ann", "ben"]), "%s is out for both" % id)
		check(TableGames.ISLANDER not in table("ann").s.at, "friends need nobody else")
		await picture("ann", "table_" + id)
		for i in 400:
			if TableGames.is_over(table("ann").s) and TableGames.is_over(table("ben").s):
				break
			one_move(["ann", "ben"])
			await wait(0.3)
		check(TableGames.is_over(table("ann").s) and same(["ann", "ben"]), "%s is over for both, the same way" % id)
		await wait(3.0)
	for who in ["ann", "ben"]:
		check(TableGames.isles(phones[who].sim).size() == 1, "%s has the island to take home" % who)


## Two begin something in the same moment.
func both_at_once() -> void:
	table("ann").clear_away()
	await wait(1.5)
	check(not table("ben").is_out(), "the table is clear for both")
	table("ann").begin("pairs")
	table("ben").begin("dominoes")
	await wait(3.0)
	check(table("ann").is_out() and same(["ann", "ben"]), "both have the same one")


func one_more() -> void:
	table("ann").begin("pairs")
	await until(func() -> bool: return same(["ann", "ben"]), "two play pairs")
	away("cat").go_down()
	await until(func() -> bool: return phones.cat.main.shore != null and phones.cat.main.mode == phones.cat.main.Mode.VISITING, "Cat comes down", 40.0)
	await wait(2.0)
	await go_in("cat")
	await until(func() -> bool: return table("cat").is_out() and same(["ann", "ben", "cat"]), "Cat sees it", 20.0)
	await until(func() -> bool: return table("cat").my_place() >= 0 and same(["ann", "ben", "cat"]), "and plays along", 20.0)
	for i in 6:
		await until(func() -> bool: return one_move(["ann", "ben", "cat"]), "somebody plays", 20.0)
		await until(func() -> bool: return same(["ann", "ben", "cat"]), "and all three see it")


func rubbish() -> void:
	var was := JSON.stringify(table("ann").s)
	for bad: Variant in NONSENSE + BAD:
		for key: String in ["tb", "tn"]:
			cafe("ann").heard("ben", {"w": "cafe", key: bad})
			await process_frame
	await wait(1.0)
	check(table("ann").is_out() and JSON.stringify(table("ann").s) == was, "nonsense from another phone does nothing")


func gets_up() -> void:
	table("ann").begin("dominoes")
	await until(func() -> bool: return same(["ann", "ben", "cat"]), "three play dominoes")
	cafe("cat").leave()
	await until(func() -> bool: return not cafe("ann")._friends.has("cat") and not cafe("ben")._friends.has("cat"), "Cat goes")
	for i in 3:
		await until(func() -> bool: return one_move(["ann", "ben"]), "the others go on", 20.0)
	await until(func() -> bool: return same(["ann", "ben"]), "together")


func comes_back() -> void:
	table("ann").begin("sowing")
	await until(func() -> bool: return same(["ann", "ben"]), "two sow shells")
	await until(func() -> bool: return one_move(["ann", "ben"]), "somebody plays")
	await until(func() -> bool: return same(["ann", "ben"]) and not table("ann").look.is_busy() and not table("ben").look.is_busy(), "and both see it")
	var lay: Dictionary = table("ann").s.duplicate(true)
	cafe("ben").leave()
	await until(func() -> bool: return not table("ann").is_out(), "with nobody across it is put by", 40.0)
	check(not TableGames.put_by_with(phones.ann.sim, "sowing", ["ben"]).is_empty(), "Ann keeps it")
	await go_in("ben")
	await until(func() -> bool: return table("ann").here().size() == 2 and table("ben").here().size() == 2, "both sit down again")
	table("ben").begin("sowing")
	await until(func() -> bool: return table("ann").is_out() and same(["ann", "ben"]), "and it is out again")
	for key: String in lay:
		if key not in ["n", "r", "at", "last"]:
			check(JSON.stringify(table("ann").s[key]) == JSON.stringify(lay[key]), "as it lay: %s" % key)
	table("ann").put_by()
	await until(func() -> bool: return not table("ben").is_out(), "putting it by is for both")
