extends SceneTree
## Checks that everybody has a way to be at a table: they see over it, are neither in it nor in the chair, and a sip ends as it
## began. Run with: godot --headless --path game -s res://tests/at_table_test.gd

const TOP := 0.685
const HIGH := 1.45  ## Nobody on a chair is taller than this.
const NEAR := 0.545  ## Where the table begins, from the middle of a chair.
const SMALL := ["quokka", "marram", "nettle", "button", "walter", "pearl", "crablet", "wombat", "doris", "little_penguin", "norris", "ingrid", "keith",
	"adelie", "gull", "sid", "monty", "bowerbird", "honeyeater", "tree_frog", "water_dragon", "echidna", "flying_fox", "agnes", "sea_turtle"]
var failures := 0
var look := Look.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	seed(7)
	root.add_child(look)
	await process_frame
	for test: String in ["everybody_has_a_place", "animals", "young_ones", "less_movement", "small_crabs", "people"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


## Those who may live at home, and everybody with a name, are in the list and in AtTable.
func test_everybody_has_a_place() -> void:
	var all := []
	for id: String in Kin.data.alone:
		all.append(id)
	for id: String in Kin.data.settled:
		all.append(Kin.data.settled[id].is)
	for id: String in Named.all():
		all.append("crablet" if id in ["pim", "bo", "dilly", "tuck"] else id)
	for id: String in all:
		check(AtTable.KINDS.has(id), "%s has no way to be at a table" % id)
		check(id in SMALL, "%s isn't tried here" % id)
	check(not AtTable.on_chair("dugong"), "somebody nobody has thought about is beside the table")


func test_animals() -> void:
	for id: String in SMALL:
		for kind in Animal.kinds(id).size():
			_try(id, kind, 1.0)


func test_young_ones() -> void:
	for id: String in ["quokka", "little_penguin", "tree_frog", "honeyeater", "water_dragon", "flying_fox", "gull"]:
		_try(id, 0, 0.55)


func _try(id: String, kind: int, big: float) -> void:
	var a := Animal.make(look, id, kind)
	root.add_child(a)
	a.scale = Vector3.ONE * big
	var who := "%s %d at %.2f" % [id, kind, big]
	a.position.y = AtTable.seat_height(a)
	a.sit_at_table(true)
	_wait(a, 1.0)
	_clear(a, who + " sitting")
	var on := AtTable.on_chair(id)
	var part: int = a.names.get("low", a.names.head)  # The eyes, for those with a face.
	var head := a.spot(a.names.head, a._hinge[part])
	if on:
		check(head.y > TOP - 0.03 and head.y < HIGH, "%s has its head at %.2f" % [who, head.y])
		check(_seen(a) > TOP + 0.05, "%s can't be seen over the table: %.2f" % [who, _seen(a)])
	var cup := a.table._cup.global_transform
	var mouth := _to_mouth(a)
	a.sip()
	check(a.table.is_sipping(), who + " takes a sip")
	var least := mouth
	for i in 20:
		_wait(a, 0.08)
		_clear(a, who + " drinking")
		least = minf(least, _to_mouth(a))
	_wait(a, 0.3)
	check(not a.table.is_sipping(), who + " is done")
	check(least < float(a.table.about.cup) * 2.2 * big, "%s doesn't reach its cup: %.3f of %.3f" % [who, least, a.table.about.cup])
	check(a.table._cup.global_position.distance_to(cup.origin) < 0.012, "%s puts its cup back where it was, %.3f" % [who, a.table._cup.global_position.distance_to(cup.origin)])
	a.sit_at_table(false)
	check(a.table == null, who + " gets up")
	_wait(a, 0.5)
	a.free()


func _wait(a: Animal, seconds: float) -> void:
	for i in roundi(seconds / 0.02):
		a.step(0.02)


func _seen(a: Animal) -> float:
	var top := -9.0
	for p in a.points():
		top = maxf(top, (a.transform * p).y)
	return top


func _to_mouth(a: Animal) -> float:
	return a.spot(a.names.head, a.table.about.mouth).distance_to(a.table._cup.global_position)


## Nothing of it is in the table, the back of the chair or deep in the seat.
func _clear(a: Animal, who: String) -> void:
	var on := AtTable.on_chair(a.id)
	var worst := 0.0
	var slats := 0
	var sunk := 0
	for each in a.points():
		var p := a.transform * each
		worst = maxf(worst, p.z if p.y > 0.58 else 0.0)
		if not on:
			continue
		if absf(p.x) < 0.215:
			for i in 3:
				var bow := 0.028 * cos(p.x / 0.43 * PI)
				if absf(p.y - 0.565 - 0.145 * i) < 0.04 and absf(p.z + 0.222 + 0.026 * i + bow) < 0.010:
					slats += 1
		if p.y < 0.40 and absf(p.x) < 0.24 and p.z > -0.23 and p.z < 0.24:
			sunk += 1
	check(worst < NEAR, "%s is in the table: %.2f" % [who, worst])
	check(slats == 0, "%s is in the back of the chair, %d" % [who, slats])
	check(sunk == 0, "%s is in the seat, %d" % [who, sunk])
	check(a.table._cup.global_position.z < NEAR - 0.04, who + " has its cup in the table")


func test_less_movement() -> void:
	FolkHabits.still = true
	var a := Animal.make(look, "quokka")
	root.add_child(a)
	a.sit_at_table(true)
	_wait(a, 0.5)
	a.sip()
	check(not a.table.is_sipping(), "with less movement it only holds its cup")
	FolkHabits.still = false
	a.free()


func test_small_crabs() -> void:
	for age: String in ["little", "grown", "grand"]:
		var p := SmallCrabFigure.new()
		root.add_child(p)
		p.dress(look, "biscuit", age, "smooth", 0, Color("f3a0b4"))
		var at := Vector3(0, AtTable.seat_height(p), AtTable.forward(p))
		p.stand = at.y
		p.position = at
		check(AtTable.on_chair(p) == (age == "little"), age + " crab is where it fits")
		p.sit_at_table(true)
		var go := func(n: int) -> void:
			for i in n:
				p.step(0.02, 1.0, at, 0.0)
		go.call(60)
		var cup: Vector3 = p._set.get_child(0).global_position
		check(p.face().y > TOP - 0.06, "%s crab sees over the table: %.2f" % [age, p.face().y])
		for q in p.points():
			var w := p.transform * q
			check(w.z < NEAR or w.y < 0.58, age + " crab is in the table")
			check(w.z > -0.22 or not AtTable.on_chair(p), age + " crab is in the back of the chair")
		p.sip()
		check(p.playing() == "sip", age + " crab drinks")
		go.call(40)
		check(p._set.get_child(0).global_position.distance_to(cup) > 0.03, age + " crab lifts its cup")
		go.call(120)
		check(p._set.get_child(0).global_position.distance_to(cup) < 0.01, age + " crab puts it back")
		p.sit_at_table(false)
		check(not p.at_table and p._set == null, age + " crab gets up")
		p.free()


func test_people() -> void:
	for id: String in FolkModels.ALL:
		var p := FolkModels.make(look, id)
		root.add_child(p)
		p.position.y = AtTable.seat_height(id)
		p.sit_at_table(true)
		for i in 60:
			p.step(0.02, false)
		check(p._cup.visible, id + " has a cup")
		check(p.face().y > TOP, id + " sees over the table")
		var was: Vector3 = p._cup.position
		p.sip()
		for i in 60:
			p.step(0.02, false)
		check(p._cup.position.distance_to(was) > 0.10, id + " drinks")
		for i in 150:
			p.step(0.02, false)
		check(p._cup.position.distance_to(was) < 0.03, id + " puts it down again")
		p.sit_at_table(false)
		p.step(0.02, false)
		check(not p._cup.visible, id + " gets up")
		p.free()
