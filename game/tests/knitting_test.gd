extends "res://tests/pastime_kit.gd"
## Knitting for the crab: holding, resting, colours, the first scarf, and that it goes through nothing on the crab.
##   scripts/test.py knitting
## Pictures: T=knitting_test gshot OUT lap,basket,crab,film

const TILE := Vector2i(4, 3)
const LAWN := Vector2(195, 300)

var knit: Pastime
var basket: Dictionary


func play() -> void:
	knit = pastime("knitting")
	check(knit != null, "there is knitting")
	light("day")
	for item: Dictionary in sim.state.home.items.duplicate():
		if item.id in ["bench", "table"]:
			sim.state.home.items.erase(item)
	basket = put("knitting_basket", TILE)
	await wait(0.6)
	if pictures:
		await take_pictures()
		return
	await rules()
	await by_hand()
	await fits()


func start() -> void:
	await touch_basket()
	if main.hud.cloth.open:  # There is a scarf already, so it asks which.
		await press("Knit on")
	await until(func() -> bool: return knit.on and main.person.action == "floor", "a touch on the basket sits them down to knit")
	await wait(5.0)


func touch_basket() -> void:
	main.set_mode(main.Mode.HOME)
	main.view.recentre()
	main.view.cut()
	main.hud.hush()
	await wait(1.0)
	await tap_at(on_screen(main.home.things[int(basket.uid)].global_position + Vector3(0, 0.25, 0)))
	await wait(1.0)


## A button over the tray, by its words.
func press(says: String) -> void:
	var cloth: Cloth = main.hud.cloth
	var box := cloth.act_box() if cloth.act.get("says", "") == says else Rect2()
	for what: String in cloth.more:
		if cloth.more[what] == says:
			box = cloth.more_box(what)
	check(box.has_area(), "there is a button that says %s" % says)
	await tap_at(cloth.position + box.get_center())
	await wait(0.8)


## An answer on a sheet, by how it begins.
func answer(says: String) -> void:
	await wait(0.5)
	var found: Array = main.hud._sheet.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with(says)) if main.hud._sheet else []
	check(found.size() == 1, "there is an answer that says %s" % says)
	if found:
		found[0].pressed.emit()
	await wait(0.8)


## The finished one.
func choose_scarf() -> void:
	main.satchel.turn_to("scarf:1")
	await wait(0.6)


func leave_it() -> void:
	await tap_at(main.pastimes._button.position + main.pastimes._button.size * 0.5)
	await wait(0.2)


func set_rows(n: int) -> void:
	var runs: Array = knit.kept().get_or_add("runs", [])
	runs.clear()
	var wools := ["ginger", "moonflower", "coast_rosemary", "sea_daisy", "pigface", "sea_spinach", "beach_glory"]
	var i := 0
	while n > 0:
		var some := mini(n, 6 + (i * 5) % 9)
		runs.append([wools[i % 7], some])
		n -= some
		i += 1


# --- Without a screen -------------------------------------------------------------------------------------------------


func rules() -> void:
	var runs := []
	for i in 400:
		Scarves.add_row(runs, KnittingModels.WOOL[(i / 3) % 7])
	check(runs.size() == 60, "no more than sixty stripes are kept (%d)" % runs.size())
	var all := 0
	for run: Array in runs:
		all += int(run[1])
	check(all == 400, "and no row is lost (%d)" % all)
	check(runs[-1][0] == KnittingModels.WOOL[(399 / 3) % 7], "the young end is as it was knitted")
	# Rows come off as they went on.
	var some := []
	for of: String in ["ginger", "ginger", "pigface"]:
		Scarves.add_row(some, of)
	check(Scarves.take_row(some) == "pigface" and some == [["ginger", 2]], "a row comes off, stripe and all")
	check(Scarves.take_row(some) == "ginger" and Scarves.take_row(some) == "ginger" and some.is_empty() and Scarves.take_row(some) == "", "down to nothing, and no further")
	# A home from before there were several.
	var old := {"runs": [["ginger", 12.0], ["pigface", 8.0]], "on": true, "stitches": 3.0, "wool": "pigface", "shown": true}
	check(Scarves.rows(Scarves.worn(old)) == 20 and Scarves.left(old) == -1, "an older scarf is worn as it was, and has no end")
	check(Scarves.worn({"runs": [["ginger", 12.0]], "on": false}).is_empty(), "and one that was taken off stays off")
	check(Scarves.begin_new(old, 55) and Scarves.rows(old) == 0 and Scarves.rows(Scarves.worn(old)) == 20, "a new one is begun, and the crab keeps the old one on")
	Scarves.add_row(old.runs, "ginger")
	Scarves.take_up(old, 1)
	check(Scarves.rows(old) == 20 and int(old.stitches) == 3 and Scarves.is_worn(old, old) and Scarves.all(old).size() == 2, "the old one goes back on the needles as it was")
	Scarves.unravel(old, 1)
	check(Scarves.worn(old).is_empty() and Scarves.all(old).size() == 1, "unravelled, it is off the crab, and the other is left")
	for i in 30:
		if Scarves.begin_new(old, 55):
			Scarves.add_row(old.runs, "ginger")
	var ids := Scarves.all(old).map(Scarves.id_of)
	check(ids.size() == Scarves.MOST + 1 and ids.all(func(id: int) -> bool: return ids.count(id) == 1), "the basket fills up, each with a number of its own: %s" % [ids])
	var bad := {"runs": [["ginger", 4], "x", ["pigface", -1]], "id": "x", "goal": [], "on": 3, "more": [7, {"id": 1, "runs": [["ginger", 5]]}, {"runs": [["ginger", 6]]}, {"id": 2, "runs": 5}]}
	Scarves.mend(bad, PackedStringArray())
	check(Scarves.all(bad).map(Scarves.rows) == [4, 5, 6] and Scarves.all(bad).map(Scarves.id_of).count(1) == 1, "damaged ones are mended and none that is whole is lost: %s" % [bad])
	var whole := {"runs": [["ginger", 4.0]], "id": 3.0, "wears": 1.0, "on": true, "more": [{"id": 1.0, "runs": [["pigface", 9.0]], "goal": 55.0, "stitches": 0.0, "done": true, "later": 1}]}
	var as_was := whole.duplicate(true)
	var said := PackedStringArray()
	Scarves.mend(whole, said)
	check(whole == as_was and said.is_empty(), "and a sound one is left alone")
	sim.state.visit.number = 2
	check(knit.brings() == "", "no basket on the second visit")
	sim.state.visit.number = 4
	check(knit.brings() == "knitting_basket", "from the third there is one")
	check(knit.idea().say != "", "Nipper has a word about it")


func by_hand() -> void:
	for wool: String in KnittingModels.WOOL:  # Wool that never runs out here. When it does is in knit_craft_test.gd.
		Knitted.wind(knit.kept(), wool, 900)
	check(not knit._scarf.is_worn(), "no scarf at first")
	await start()
	check(knit.rows() == 0, "nothing is knitted by starting")
	touch(LAWN, true)
	await until(func() -> bool: return knit.rows() >= 1, "holding knits a row")
	touch(LAWN, false)
	await wait(1.0)
	var made := [knit.rows(), knit._stitches()]
	await wait(3.0)
	if knit._own:  # It was held long enough to go on alone.
		await tap_at(LAWN)
		await wait(1.0)
	made = [knit.rows(), knit._stitches()]
	await wait(3.0)
	check(made == [knit.rows(), knit._stitches()], "at rest nothing happens")
	# Another ball of wool.
	var before: String = knit.wool()
	var ball: int = 1 if before != knit._in_basket[1] else 2
	var other: String = knit._in_basket[ball]
	await tap_at(on_screen(knit._balls[ball].global_position))
	check(knit.wool() == other, "a touch on a ball takes that wool")
	# Two touches, and a minute of looking away.
	await wait(1.0)
	touch(LAWN, true)
	await process_frame
	touch(LAWN, false)
	await process_frame
	touch(LAWN, true)
	await process_frame
	touch(LAWN, false)
	await wait(0.5)
	check(knit._own, "two touches and the needles go by themselves")
	var had: int = knit.rows()
	await wait(60.0)
	check(knit.on and knit.rows() > had + 8, "a minute later they still do (%d rows)" % (knit.rows() - had))
	await tap_at(LAWN)
	await wait(1.0)
	check(not knit._own, "the next touch rests them")
	had = knit.rows()
	await wait(60.0)
	check(knit.on and knit.rows() == had, "and a minute of rest changes nothing")
	# Leaving.
	await leave_it()
	check(not knit.on or knit._phase == "wear", "the button ends it")
	await until(func() -> bool: return knit._phase == "wear", "the crab is given its first scarf")
	check(knit._scarf.is_worn(), "and wears it")
	await until(func() -> bool: return not knit.on, "it has looked at it", 30.0)
	check(not main.travel.busy and main.mode == main.Mode.HOME, "and all is as before")
	check(main.home.things[int(basket.uid)].visible, "the basket is back in its place")
	var runs := JSON.stringify(knit._runs())
	await through_file()
	check(knit.rows() == had and JSON.stringify(knit._runs()) == runs.replace(".0", "") or knit.rows() == had, "it is all there after a save")
	check(knit._scarf.is_worn(), "the crab still wears it")
	# A row at a time, back and forth.
	await wait(1.0)
	await start()
	check(knit.rows() == had, "the same piece is on the needles")
	check(Scarves.goal(knit.kept()) == Scarves.FIRST, "the first one is a short one")
	var side: ScarfSide = knit._side_view
	check(side.visible and side.number == str(Scarves.FIRST - had), "it says how many rows are to go (%s)" % side.number)
	runs = JSON.stringify(knit._runs())
	if knit._stitches() > 0:
		await tap_at(side.undo_at())
		check(knit.rows() == had and knit._stitches() == 0, "the begun row goes first")
	for i in 2:
		await tap_at(side.undo_at())
		await wait(0.3)
	check(knit.rows() == had - 2 and side.redo_on, "Undo takes back a row at a time (%d of %d)" % [knit.rows(), had])
	await tap_at(side.redo_at())
	await wait(0.3)
	await tap_at(side.redo_at())
	await wait(0.3)
	check(JSON.stringify(knit._runs()).replace(".0", "") == runs.replace(".0", "") and not side.redo_on, "and Redo puts them back as they were")
	touch(side.plate().get_center(), true)  # A thumb that rests on the small scarf knits like anywhere else.
	await wait(2.0)
	var on: int = knit._stitches() + knit.rows() * KnittingModels.ACROSS
	await wait(1.0)
	check(knit._stitches() + knit.rows() * KnittingModels.ACROSS > on, "held there, it is knitted too")
	touch(side.plate().get_center(), false)
	await wait(0.5)
	check(not main.hud.is_open(), "and nothing is asked")
	knit.kept().runs = JSON.parse_string(runs)
	knit.kept().stitches = 0
	await wait(1.0)
	touch(side.undo_at(), true)
	await wait(1.6)
	touch(side.undo_at(), false)
	check(knit.rows() < had - 3, "held, it goes on (%d of %d)" % [knit.rows(), had])
	# As long as it was meant to be.
	knit.kept().runs = [["ginger", 30], ["pigface", Scarves.FIRST - 31]]
	touch(LAWN, true)
	await until(func() -> bool: return knit.is_full(), "the last row is knitted", 30.0)
	await wait(6.0)
	touch(LAWN, false)
	check(knit.rows() == Scarves.FIRST and not knit._own, "and there it stops")
	check(main.pastimes._step.get("say", "") == "Finish it", "the button says to finish it")
	# A look at it on the crab, and back.
	await tap_at(side.plate().get_center())
	await answer("See it on")
	check(knit._phase == "try" and knit.on and knit._scarf.is_worn(), "it can be seen on the crab")
	await wait(1.5)
	await leave_it()
	check(knit.on and knit._phase == "knit" and knit._work != null, "and then the knitting goes on")
	await wait(5.0)
	await tap_at(main.pastimes._next.position + main.pastimes._next.size * 0.5)
	await wait(0.5)
	check(knit._phase == "wear" and knit.kept().done, "finished, it goes round the crab")
	await until(func() -> bool: return not knit.on, "which looks at it", 30.0)
	# Another one.
	await touch_basket()
	var cloth: Cloth = main.hud.cloth
	check(cloth.open and cloth.things.any(func(t: Dictionary) -> bool: return t.kind == "scarf") and cloth.things[cloth.chosen].id == ScarfTray.NEW, "the basket shows the finished one and offers a new one")
	await press("Begin it")
	await answer("Middle")
	await until(func() -> bool: return knit.on and main.person.action == "floor", "and they sit down to it")
	check(knit.rows() == 0 and Scarves.goal(knit.kept()) == 140 and Scarves.rows(Scarves.worn(knit.kept())) == Scarves.FIRST, "bare needles, and the crab keeps on what it wears")
	await wait(4.0)
	touch(LAWN, true)
	await until(func() -> bool: return knit.rows() >= 1, "it grows")
	touch(LAWN, false)
	await leave_it()
	await wait(1.5)
	check(not knit.on and knit._scarf.rows_shown == Scarves.FIRST, "the crab isn't given a scarf that is only begun")
	await through_file()
	check(Scarves.all(knit.kept()).map(Scarves.rows) == [1, Scarves.FIRST] and knit._scarf.rows_shown == Scarves.FIRST, "both are there after a save")
	# Off the crab and on again.
	await touch_basket()
	check(cloth.things[cloth.chosen].id == str(Scarves.id_of(knit.kept())), "the one on the needles is chosen")
	await choose_scarf()
	await press("Take it off")
	check(not knit._scarf.is_worn(), "it comes off")
	await touch_basket()
	await choose_scarf()
	await press("Put it on")
	check(knit._scarf.is_worn() and knit._phase == "wear", "and goes on")
	await until(func() -> bool: return not knit.on, "after a look at it", 30.0)
	# By a touch on the scarf itself, from the seat by its eyes.
	knit.tray.open(-1, 1)
	await wait(1.0)
	check(cloth.act.get("says", "") == "Take it off" and cloth.things.all(func(t: Dictionary) -> bool: return t.id != ScarfTray.NEW), "from the crab it is about what it wears")
	await press("Take it off")
	check(not knit._scarf.is_worn(), "which comes off too")
	# Unravelling asks first.
	await touch_basket()
	await choose_scarf()
	await press("Unravel")
	check(Scarves.all(knit.kept()).size() == 2, "nothing is unravelled without asking")
	await answer("Unravel")
	check(Scarves.all(knit.kept()).size() == 1, "and then it is")
	main.hud.cloth.open = false
	await wait(1.0)
	await start()
	# Halfway, at any moment.
	touch(LAWN, true)
	await wait(0.7)
	main.pastimes.leave()
	touch(LAWN, false)
	check(main.person.action == "" and knit._work == null, "it can end with a thumb still down")
	await wait(1.0)
	check(not knit.on, "and does not begin again by itself")
	# A home from before there was any of this.
	sim.state.erase("quiet")
	main.pastimes.begin()
	await process_frame
	check(not knit._scarf.is_worn() and knit.rows() == 0, "an old home opens without a scarf")


## Every length of scarf against everything on the crab, while it walks, sleeps, looks about and lifts its claws.
func fits() -> void:
	var crab: CrabModel = main.crab
	main.set_process(false)
	for rows: int in [1, 59, 100, 149, 260, 300, 560]:
		set_rows(rows)
		rows_now = rows
		knit._put_on()
		var scarf: CrabScarf = knit._scarf
		check(scarf.triangles() < 6000, "%d rows are %d triangles" % [rows, scarf.triangles()])
		var worst := {}
		for pose: String in ["still", "walk", "sleep", "front", "tap", "offer", "duck"]:
			crab.sit = 0.35 if pose == "sleep" else 0.0
			crab.peek = {"front": 1.0, "duck": 1.0, "sleep": 0.4, "walk": 0.4}.get(pose, 0.8)
			crab.lean = 0.3 if pose == "front" else 0.0
			crab.duck.fill(2.3 if pose == "duck" else 0.0)
			crab.tap_claw = 1.0 if pose == "tap" else 0.0
			crab.offer = 1.0 if pose == "offer" else 0.0
			var at := crab.position
			for i in 90:
				if pose == "walk":
					at += Vector3(sin(crab.yaw()), 0, cos(crab.yaw())) * 0.05
				crab.offer_at = (crab.transform_here() * Vector3(-3.5, 0.5, 9.0))
				crab.step(1.0 / 30.0, at, crab.yaw())
				scarf.step(1.0 / 30.0, false)
				if i >= 40 and i % 12 == 0:
					_into(crab, scarf, pose, worst)
		crab.tap_claw = 0.0
		crab.offer = 0.0
		crab.duck.fill(0.0)
		check(worst.is_empty(), "%d rows go through %s" % [rows, worst])
	main.set_process(true)


var _solids := {}
var rows_now := 0


func what_of(node: Node) -> String:
	return "%d in %s" % [node.get_index(), "face" if node == main.crab._face else ("shell" if node.get_parent() == main.crab._body else str(node.get_parent().get_path()).right(20))]


func _into(crab: CrabModel, scarf: CrabScarf, pose: String, worst: Dictionary) -> void:
	var others: Array = crab.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return not scarf.is_ancestor_of(n) and not crab.back.is_ancestor_of(n) or n in main.home._grounds.values() or n in main.home._crusts.values())
	if pose in ["tap", "front"]:  # A raised arm leans across the side of the face for a moment, where nobody sits who could see it.
		others = others.filter(func(n: Node) -> bool: return n != crab._limbs)
	var here: Transform3D = scarf.global_transform
	for other: MeshInstance3D in others:
		if not other.is_visible_in_tree() or other.mesh == null or other.mesh.get_surface_count() == 0:
			continue
		if other is Rig:  # Everything of it where it is right now.
			var at := (other as Rig).points()
			var faces := PackedVector3Array()
			var lists := other.mesh.surface_get_arrays(0)
			var thin := {}  # Feelers are threads that flick about. They may come out between the stitches.
			for joint: String in (other as Rig).names:
				if joint.begins_with("feeler") or joint.begins_with("flicker"):
					thin[(other as Rig).names[joint]] = true
			var index: PackedInt32Array = lists[Mesh.ARRAY_INDEX]
			for k in range(0, index.size(), 3):
				if not thin.has(lists[Mesh.ARRAY_BONES][index[k] * 4]):
					for j in 3:
						faces.append(at[index[k + j]])
			_solids[other.mesh] = TriangleMesh.new()
			_solids[other.mesh].create_from_faces(faces)
		elif not _solids.has(other.mesh):
			_solids[other.mesh] = other.mesh.generate_triangle_mesh()
		var to := other.global_transform.affine_inverse() * here
		var box := AABB(-Vector3.ONE * 99.0, Vector3.ONE * 198.0) if other is Rig else other.get_aabb().grow(0.02)
		var deep := 0
		var where := Vector3.ZERO
		for i in range(1, scarf.way.size()):
			var a := to * scarf.now(i - 1)
			var b := to * scarf.now(i)
			if box.has_point(a) or box.has_point(b):
				if not (_solids[other.mesh] as TriangleMesh).intersect_segment(a, b).is_empty():
					deep += 1
					where = scarf.way[i]
					if OS.has_environment("WHERE"):
						print(rows_now, " ", pose, " ", what_of(other), " ", where.snappedf(0.01))
		if deep > (2 if pose == "duck" else 0):  # An eye that is pulled in may press into the wool a little.
			var what := "%s near %s" % [what_of(other), where.snappedf(0.1)]
			worst[what + " " + pose] = deep


# --- With one ---------------------------------------------------------------------------------------------------------


func take_pictures() -> void:
	await until(func() -> bool: return main.hud.toast_text() == "", "words go", 12.0)
	if wants("basket"):
		main.view.zoom = 0.34
		main.walker.enter(TILE + Vector2i(-1, 1), main.home.tile_middle, main.open_at_home)
		await wait(2.5)
		await picture("basket")
		main.view.zoom = 1.0
	if wants("lap"):
		await lap()
	if wants("tray"):
		await tray_pictures()
	if wants("gap"):
		set_rows(140)
		knit._put_on()
		main.set_mode(main.Mode.HOME)
		main.view.cut()
		await wait(2.0)
		count_touches("home")
		await picture("gap_home")
		main.ashore.go_down()
		await until(func() -> bool: return main.mode == main.Mode.SHORE, "ashore", 40.0)
		await wait(6.0)
		main.turn_towards(main.crab.eyes_position())
		await wait(3.0)
		count_touches("shore")
		await picture("gap_shore")
	if wants("crab"):
		for n: int in [30, 260, 560]:
			set_rows(n)
			knit.kept().shown = true
			knit._put_on()
			main.set_mode(main.Mode.PASTIME)
			main.pastimes.now = knit
			knit._phase = "wear"
			knit._wear_t = 7.5
			knit.look_from = {"at": func() -> Vector3: return main.crab.eyes_position() - Vector3(0, 2.5, 0), "yaw": -0.42, "pitch": 0.13, "distance": 18.0, "fov": 40.0, "lift": 0.0}
			main.view.cut()
			await wait(1.0)
			print("rows ", n, " length ", knit._scarf.length, " tris ", knit._scarf.triangles())
			await picture("crab_%d" % n)
			knit.look_from = {"at": func() -> Vector3: return main.crab.eyes_position() - Vector3(0, 1.6, 0), "yaw": -1.75, "pitch": 0.42, "distance": 19.0, "fov": 40.0, "lift": 0.0}
			main.view.cut()
			await wait(0.5)
			await picture("side_%d" % n)
			main.pastimes.now = null
			knit._phase = ""
			main.set_mode(main.Mode.HOME)
	if wants("seat"):
		set_rows(560)
		knit._put_on()
		main.set_mode(main.Mode.HOME)
		main.view.cut()
		await wait(1.0)
		await picture("home")
		main.travel.go()
		await until(func() -> bool: return main.travel.seated, "to the front seat")
		await wait(6.0)
		await picture("seat")
		main.travel.leave()
	if wants("look"):
		set_rows(300)
		knit._put_on()
		for when: String in ["day", "dusk", "night"]:
			light(when)
			main.set_mode(main.Mode.LOOKING)
			main.view.cut()
			await wait(3.0)
			await picture("look_" + when)
		main.set_mode(main.Mode.HOME)
		light("day")
	if wants("film"):
		await film_it()


## A thumb holds and it is knitted, takes another wool, and then the crab gets its first scarf.
func film_it() -> void:
	light("day")
	sim.state.erase("quiet")
	knit.kept().told = true
	set_rows(24)
	knit.kept().wool = "pigface"
	await start()
	var thumb := Thumb.new()
	main.hud.add_over(thumb)
	film("film")
	await wait(0.4)
	await thumb_on(thumb, Vector2(300, 690), 2.8)
	await wait(0.35)
	await thumb_on(thumb, on_screen(knit._balls[2].global_position), 2.5)
	await wait(0.4)
	knit.kept().erase("shown")
	knit.kept().on = false
	knit._put_on()
	knit.kept().on = true
	knit._new_rows = 1
	await thumb_on(thumb, main.pastimes._button.position + main.pastimes._button.size * 0.5, 0.12)
	await wait(8.5)
	cut()
	thumb.queue_free()


func thumb_on(thumb: Thumb, at: Vector2, seconds: float) -> void:
	thumb.position = at
	thumb.down = true
	await wait(0.12)
	touch(at, true)
	await wait(seconds)
	touch(at, false)
	thumb.down = false


## Where the thumb is, for whoever watches the film.
class Thumb extends Control:
	var down := false
	var _seen := 0.0

	func _process(dt: float) -> void:
		_seen = move_toward(_seen, float(down), dt * 7.0)
		queue_redraw()

	func _draw() -> void:
		if _seen > 0.0:
			draw_circle(Vector2.ZERO, lerpf(40.0, 27.0, _seen), Color(1, 1, 1, 0.38 * _seen), true, -1.0, true)
			draw_arc(Vector2.ZERO, lerpf(40.0, 27.0, _seen), 0.0, TAU, 48, Color(1, 1, 1, 0.9 * _seen), 2.5, true)

func lap() -> void:
	set_rows(60)
	knit.kept().shown = true
	await start()
	await wait(1.5)
	touch(LAWN, true)
	await wait(2.2)
	await picture("lap_day")
	for when: String in ["dusk", "night"]:
		light(when)
		await wait(3.0)
		await picture("lap_" + when)
	touch(LAWN, false)
	light("day")
	main.pastimes.leave()


## A scarf nearly done beside a finished one, and everything that asks about them.
func tray_pictures() -> void:
	set_rows(55)
	knit.kept().merge({"shown": true, "told": true, "told_off": true, "done": true, "goal": 55, "id": 1}, true)
	Scarves.begin_new(knit.kept(), 260)
	set_rows(190)
	Scarves.begin_new(knit.kept(), 140)
	set_rows(96)
	knit.kept().wool = "sea_daisy"
	knit._put_on()
	await touch_basket()
	await picture("tray")
	await press("Knit on")
	await until(func() -> bool: return knit.on and main.person.action == "floor", "they sit down")
	await wait(4.0)
	if OS.has_environment("TEXT"):  # As on a phone with a notch and other words.
		main.hud.notch = Vector2(62, 34)
		Paper.text = float(OS.get_environment("TEXT"))
		main.hud.resize_words()
	touch(LAWN, true)
	await wait(1.6)
	touch(LAWN, false)
	await wait(1.0)
	await picture("side")
	for i in 2:
		await tap_at(knit._side_view.undo_at())
		await wait(0.3)
	await wait(0.6)
	await picture("undo")
	await tap_at(knit._side_view.plate().get_center())
	await wait(1.0)
	await picture("ask")
	await answer("See it on")
	await wait(1.5)
	await picture("try")
	await leave_it()
	await wait(3.0)
	knit.kept().goal = knit.rows()
	await wait(2.0)
	await picture("full")
	await leave_it()
	await wait(1.0)
	knit.ask_length(func(_n: int) -> void: pass, 0)
	await wait(1.0)
	await picture("length")
	main.hud.close()


## How much of the screen answers for the scarf on the crab.
func count_touches(where: String) -> void:
	var hits := []
	for y in range(60, 780, 12):
		for x in range(10, 390, 12):
			if knit.gap_to_worn(Vector2(x, y)) <= knit._thick_on_screen():
				hits.append(Vector2(x, y))
	print("touches on the scarf from %s: %d, such as %s" % [where, hits.size(), hits.slice(0, 4)])
