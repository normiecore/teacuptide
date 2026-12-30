extends SceneTree
## Views with too much in them are made simpler, and come back when there is room.  -s res://tests/budget_test.gd

var failures: Array[String] = []


func _initialize() -> void:
	var few := Budget.new()
	_run(few, func(_off: float) -> int: return 200000, 200)
	check(few.at == 0, "a home within the limit is never touched")

	# Each step off takes about a tenth of it away.
	var cost := func(full: float) -> Callable: return func(off: float) -> int: return int(full * pow(0.9, log(off) / log(1.4)))
	var full := Budget.new()
	var said := _run(full, cost.call(340000.0), 60)
	check(said[-1] <= Budget.MOST, "a very full one fits within a second (%d)" % said[-1])
	var steps := full.at
	said = _run(full, cost.call(340000.0), 600)
	check(full.at == steps and said.min() == said.max(), "and then stays as it is, without going back and forth")
	_run(full, cost.call(100000.0), 600)
	check(full.at == 0, "the detail comes back when there is room")
	_run(full, cost.call(9000000.0), 600)
	check(full.at == Budget.STEPS.size() - 1, "what can never fit is drawn as simply as it goes")

	var hot := Budget.new()
	for i in 60:
		hot.step(1.0 / 60.0, 230000, true)
	check(hot.at > 0, "a hot phone gets less to draw")

	for mesh: Mesh in [PlantModels.body("beach_glory", 2, false), ObjectModels.get_mesh("lighthouse")]:
		var parts := Better.parts_of(mesh)
		var least: int = parts[1].values().map(func(c: PackedInt32Array) -> int: return c.size()).min()
		check(least < parts[0][Mesh.ARRAY_INDEX].size() * 0.35, "a model has a spare copy to fall back on (%d of %d)" % [least, parts[0][Mesh.ARRAY_INDEX].size()])
	await process_frame  # It has a window from then on.
	_rate()
	print("ok" if failures.is_empty() else "FAILED\n  " + "\n  ".join(failures))
	quit(1 if failures else 0)


## 60 frames a second or 30, by choice or because the phone can't.
func _rate() -> void:
	var look := Look.new()
	root.add_child(look)
	look.rate = func() -> float: return 41.0
	_play(look)
	check(look.sharpness() == Look.SHARPNESS[-1] and look.is_halved() and Engine.max_fps == 30, "a phone that can't keep up does a steady 30 in the end")
	look.want(60)
	check(not look.is_halved() and Engine.max_fps == 0, "whoever wants 60 gets it")
	_play(look)
	check(not look.is_halved(), "and keeps it")
	look.want(30)
	check(look.is_halved() and Engine.max_fps == 30, "30 by choice")
	look.set_heat(3)
	look.set_heat(0)
	check(Engine.max_fps == 30, "and still after the phone was hot")
	look.want(0)
	check(Engine.max_fps == 0, "or left to the game again")
	look.queue_free()

	# A phone whose screen shows 120 a second, first with the picture always full, as in a trial.
	var at := {"rate": 41.0, "shows": 120.0}
	for full: bool in [true, false]:
		look = Look.new()
		look.full = full
		look.screen = 120.0
		look.rate = func() -> float: return at.rate
		look.shows = func() -> float: return at.shows
		root.add_child(look)
		at.rate = 41.0
		_play(look)
		check(Engine.max_fps == 40 and look.aim() == 40 and not look.is_halved(), "it does a steady 40 where the screen can show that evenly")
		check(look.sharpness() == Look.SHARPNESS[0 if full else -1], "and a trial stays as sharp as ever")
		at.rate = 39.0
		_play(look)
		check(Engine.max_fps == 40, "and keeps to it")
		at.rate = 33.0
		_play(look)
		check(Engine.max_fps == 30 and look.is_halved(), "and 30 if that is too much too")
		look.queue_free()
	look = Look.new()
	look.screen = 120.0
	look.rate = func() -> float: return 41.0
	look.shows = func() -> float: return 60.0
	root.add_child(look)
	_play(look)
	check(Engine.max_fps == 30, "or if the screen is held to 60, where 40 can't be even")
	look.rest(1)
	var drawn := func(rate: float) -> int:
		var n := 0
		for i in roundi(rate):
			n += int(look.due(1.0 / rate) > 0.0)
		return n
	for each: Array in [[60.0, 30], [40.0, 40], [30.0, 30]]:
		check(absi(drawn.call(each[0]) - each[1]) <= 1, "at rest it draws %d of %d a second" % [each[1], each[0]])
	look.rest(2)
	check(absi(drawn.call(60.0) - 20) <= 1, "and 20 when nobody is watching closely")
	Engine.max_fps = 0
	look.queue_free()


## A minute of it.
func _play(look: Look) -> void:
	for i in 600:
		look._process(0.1)


func _run(budget: Budget, cost: Callable, pictures: int) -> Array:
	var said := []
	for i in pictures:
		said.append(cost.call(budget.now))
		budget.step(1.0 / 60.0, said[-1])
	return said


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)
