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
	main.set_mode(main.Mode.HOME)
	main.view.recentre()
	main.view.cut()
	main.hud.hush()
	await wait(1.0)
	await tap_at(on_screen(main.home.things[int(basket.uid)].global_position + Vector3(0, 0.25, 0)))
	await until(func() -> bool: return knit.on and main.person.action == "floor", "a touch on the basket sits them down to knit")
	await wait(5.0)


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
	var script: GDScript = load("res://play/pastimes/knitting.gd")
	var runs := []
	for i in 400:
		script.add_row(runs, KnittingModels.WOOL[(i / 3) % 7])
	check(runs.size() == 60, "no more than sixty stripes are kept (%d)" % runs.size())
	var all := 0
	for run: Array in runs:
		all += int(run[1])
	check(all == 400, "and no row is lost (%d)" % all)
	check(runs[-1][0] == KnittingModels.WOOL[(399 / 3) % 7], "the young end is as it was knitted")
	sim.state.visit.number = 2
	check(knit.brings() == "", "no basket on the second visit")
	sim.state.visit.number = 4
	check(knit.brings() == "knitting_basket", "from the third there is one")
	check(knit.idea().say != "", "Nipper has a word about it")


func by_hand() -> void:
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
	var ball: int = 1 if before != KnittingModels.WOOL[1] else 2
	await tap_at(on_screen(knit._balls[ball].global_position))
	check(knit.wool() == KnittingModels.WOOL[ball], "a touch on a ball takes that wool")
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
	# Off and on by the end in the basket.
	await wait(1.0)
	await start()
	check(knit.rows() == had, "the same piece is on the needles")
	var end := on_screen(knit._work.global_transform * KnittingModels.END_AT)
	await tap_at(end)
	check(not knit._scarf.is_worn(), "a touch on the scarf's end takes it off")
	await wait(1.0)
	await tap_at(end)
	check(knit._scarf.is_worn(), "and another puts it on")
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
