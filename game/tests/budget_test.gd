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
	var run := func(seconds: int) -> void:
		for i in seconds * 10:
			look._process(0.1)
	run.call(60)
	check(look.sharpness() == Look.SHARPNESS[0] and look.is_halved() and Engine.max_fps == 30, "a phone that can't keep up does a steady 30 in the end")
	look.want(60)
	check(not look.is_halved() and Engine.max_fps == 0, "whoever wants 60 gets it")
	run.call(60)
	check(not look.is_halved(), "and keeps it")
	look.want(30)
	check(look.is_halved() and Engine.max_fps == 30, "30 by choice")
	look.set_heat(3)
	look.set_heat(0)
	check(Engine.max_fps == 30, "and still after the phone was hot")
	look.want(0)
	check(Engine.max_fps == 0, "or left to the game again")
	run.call(60)
	check(look.is_halved() and look.sharpness() == Look.SHARPNESS[0], "once it does 30 it is sharp again")
	run.call(60)
	check(look.sharpness() == Look.SHARPNESS[0], "for as long as it holds that")
	look.rate = func() -> float: return 20.0
	run.call(60)
	check(look.sharpness() == Look.SHARPNESS[-1], "and is less sharp only if it can't")
	look.want(60)
	look.want(0)
	look._sharp = 0
	look.full = true
	run.call(60)
	check(look.is_halved() and look.sharpness() == Look.SHARPNESS[0], "a trial goes to 30 and is never less sharp")
	look.want(60)
	look.want(0)
	look.start_tired()
	check(Engine.max_fps == 30, "it can begin at 30")
	look.want(60)
	check(Engine.max_fps == 0, "and whoever wants 60 still gets it")
	look.queue_free()


func _run(budget: Budget, cost: Callable, pictures: int) -> Array:
	var said := []
	for i in pictures:
		said.append(cost.call(budget.now))
		budget.step(1.0 / 60.0, said[-1])
	return said


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)
