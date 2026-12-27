extends SceneTree
## The rules of the three fields (core/fields.gd): ploughing, what grows faster where, what each climate does by itself, and
## that nothing is lost on the way in or out. Draws nothing. Run with: scripts/test.py fields

const START := 1_798_000_000.0
const H := 3600.0
var failures := 0
var content := Content.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	for test: String in ["plough", "climates", "row", "satchel", "weed", "creek", "tiles", "wind", "terraces", "older_home", "clock"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func home(ploughed := 0) -> Sim:
	var sim := Sim.new(content, 5)
	sim.start_new(START)
	if ploughed > 0:
		sim.state.fields.plough = true
		for place: String in Fields.ROWS:
			for i in ploughed:
				Fields.plough(sim, place)
	return sim


## The circle with its shelter, and the creek let in.
func sheltered(sim: Sim) -> void:
	Revive.ensure(sim, "dunes")
	Revive.set_step(sim, "dunes", Revive.SHELTER, START)
	Fields.let_in(sim, START)


func seeds(sim: Sim, id: String, n: int) -> void:
	sim.state.bag.seeds[id] = n


func test_plough() -> void:
	var sim := home()
	check(Fields.plough(sim, "long_sand") == -1 and Fields.rows(sim, "long_sand") == 0, "nothing is ploughed by hand")
	sim.state.bag.materials.merge({"driftwood": 4, "stone": 1}, true)
	check(not Fields.mend_plough(sim) and int(sim.state.bag.materials.driftwood) == 4, "one stone short mends nothing and takes nothing")
	sim.state.bag.materials.stone = 2
	check(Fields.mend_plough(sim) and int(sim.state.bag.materials.driftwood) == 0 and int(sim.state.bag.materials.stone) == 0, "then it is whole")
	sim.state.bag.materials.merge({"driftwood": 9, "stone": 9}, true)
	check(not Fields.mend_plough(sim) and int(sim.state.bag.materials.driftwood) == 9, "and is mended once")
	for place: String in Fields.ROWS:
		var shape: Array = Fields.ROWS[place]
		for row in range(Fields.DUG.get(place, 0), shape.size()):
			check(Fields.plough(sim, place) == row, "%s: row %d" % [place, row])
		check(Fields.plough(sim, place) == -1 and Fields.empty_beds(sim, place).size() == shape.reduce(func(n: int, wide: int) -> int: return n + wide, 0), "%s ends where it ends" % place)
	check(Fields.plough(sim, "river_mouth") == -1, "only where there is a field")


## The rule the whole thing stands on.
func test_climates() -> void:
	var at_home := {}
	for place: String in Fields.ROWS:
		at_home[place] = content.plants.keys().filter(func(id: String) -> bool: return content.plants[id].area == Fields.CLIMATE[place])
		check(at_home[place].size() == (7 if place == "grass_shoulder" else 6), "six plants belong at %s, and cotton at Grass Shoulder" % place)
	for place: String in Fields.ROWS:
		for id: String in content.plants:
			var sim := home(1)
			seeds(sim, id, 1)
			if place == "dunes":
				sheltered(sim)
			if id in Cuttings.IN_WATER:
				check(not Fields.put_in(sim, place, "0_0", "seed", id, START), "%s stays out of the earth at %s" % [id, place])
				continue
			check(Fields.put_in(sim, place, "0_0", "seed", id, START), "%s goes in at %s" % [id, place])
			var hours: float = content.plants[id].grow_hours * (0.5 if id in at_home[place] else 1.0)
			check(Fields.stage(sim, place, "0_0", START + hours * H * 0.49) == 0 and Fields.stage(sim, place, "0_0", START + hours * H * 0.51) == 1, "%s is young half way at %s" % [id, place])
			check(Fields.stage(sim, place, "0_0", START + hours * H * 0.99) == 1 and Fields.stage(sim, place, "0_0", START + hours * H * 1.01) == 2, "%s is grown after %.1f hours at %s" % [id, hours, place])
			check(Fields.stage(sim, place, "0_0", START + 900 * 24 * H) == 2, "and it never dies")
			var then := START + hours * H * 1.01
			check(Fields.pick(sim, place, "0_0", then).get("n", 0) == 1 and int(sim.state.bag.gifts[id]) == 1, "it gives one")
			var bears: float = content.plants[id].bear_hours * (0.5 if id in at_home[place] else 1.0)
			check(Fields.pick(sim, place, "0_0", then + bears * H * 0.98).is_empty() and not Fields.pick(sim, place, "0_0", then + bears * H * 1.02).is_empty(), "and again in its own time")


func test_row() -> void:
	var sim := home(2)
	seeds(sim, "pigface", 4)
	check(Fields.sow_row(sim, "long_sand", 1, "pigface", START).size() == 4 and not sim.state.bag.seeds.has("pigface"), "a row is sown as far as the seeds go")
	check(Fields.beds(sim, "long_sand").keys().all(func(b: String) -> bool: return Fields.row_of(b) == 1), "and only that row")
	seeds(sim, "pigface", 9)
	check(Fields.sow_row(sim, "long_sand", 1, "pigface", START).size() == 2 and int(sim.state.bag.seeds.pigface) == 7, "then only the empty beds are filled")
	check(Fields.sow_row(sim, "long_sand", 2, "pigface", START).is_empty(), "nothing goes where it isn't ploughed")
	check(Fields.pick_row(sim, "long_sand", 1, START + 60.0).is_empty(), "nothing is ripe yet")
	check(Fields.pick_row(sim, "long_sand", 1, START + 9 * H).size() == 6 and int(sim.state.bag.gifts.pigface) == 6, "and then all six are picked at once")


func test_satchel() -> void:
	var sim := home(1)
	sim.state.bag.potted = [{"id": "taro", "planted_utc": START, "from_place": "green_pool", "stage": 1, "cared_this_stage": true, "stage_ready_utc": 3600.0, "gift_ready_utc": null}]
	sheltered(sim)
	check(Fields.put_in(sim, "dunes", "0_0", "potted", "taro", START) and sim.state.bag.potted.is_empty(), "something dug up goes in")
	check(Fields.stage(sim, "dunes", "0_0", START) == 1 and not Fields.can_water(sim, "dunes", "0_0", START), "as big and as wet as it was")
	check(Fields.stage(sim, "dunes", "0_0", START + 0.51 * H) == 2, "an hour at home is half an hour in its own climate")
	check(Fields.dig_up(sim, "dunes", "0_0", START + 0.25 * H) == "taro" and Fields.beds(sim, "dunes").is_empty(), "it comes out again")
	var out: Dictionary = sim.state.bag.potted[0]
	check(int(out.stage) == 1 and absf(float(out.stage_ready_utc) - 1800.0) <= 1.0 and out.cared_this_stage and out.from_place == "green_pool", "with what it still had to go: %s" % out)
	check(Fields.put_in(sim, "long_sand", "0_0", "potted", "taro", START) and Fields.stage(sim, "long_sand", "0_0", START + 0.49 * H) == 1 and Fields.stage(sim, "long_sand", "0_0", START + 0.51 * H) == 2, "which is the same half hour elsewhere")
	check(not Fields.put_in(sim, "long_sand", "0_0", "seed", "taro", START), "a bed holds one")
	check(not Fields.put_in(sim, "long_sand", "0_1", "seed", "taro", START), "and nothing comes from nowhere")


func test_weed() -> void:
	var sim := home(2)
	seeds(sim, "pigface", 12)
	check(Fields.rake_in(sim, 0, START) == 0 and Fields.has_weed(sim, START), "raking an empty row wastes nothing")
	Fields.sow_row(sim, "long_sand", 0, "pigface", START)
	Fields.sow_row(sim, "long_sand", 1, "pigface", START)
	check(Fields.rake_in(sim, 0, START) == 6 and not Fields.has_weed(sim, START + 1.0), "weed for one row")
	check(Fields.rake_in(sim, 1, START + 1.0) == 0, "and no more until the tide")
	var tide := Wildlife.next_tide(START)
	check(Fields.has_weed(sim, tide + 1.0) and tide - START < 13 * H, "which comes twice a day")
	var got := Fields.pick_row(sim, "long_sand", 0, START + 20 * H)
	check(got.size() == 6 and got.values().all(func(g: Dictionary) -> bool: return g.n == 2), "that row bears twice")
	check(Fields.pick_row(sim, "long_sand", 0, START + 60 * H).values().all(func(g: Dictionary) -> bool: return g.n == 1), "once")
	check(Fields.rake_in(sim, 0, START + 60 * H) == 6, "and can have it again")


func test_creek() -> void:
	var sim := home()
	seeds(sim, "taro", 12)
	seeds(sim, "pigface", 6)
	check(Fields.rows(sim, "dunes") == 1 and Fields.rows(sim, "long_sand") == 0, "the first beds of the circle need no plough")
	check(Fields.sow_row(sim, "dunes", 0, "taro", START).is_empty(), "nothing from the forest takes in the wind")
	check(Fields.put_in(sim, "dunes", "0_0", "seed", "pigface", START) and Fields.put_in(sim, "dunes", "0_1", "seed", "pigface", START), "what stands the wind does")
	check(not Fields.let_in(sim, START), "the gate stays shut without shelter")
	var up: float = START + content.plants.pigface.grow_hours * H + 1.0
	Revive.look_after(sim, up)
	check(Revive.step(sim, "dunes") == 1, "what grows in a new bed brings the place on")
	Revive.set_step(sim, "dunes", Revive.SHELTER, up)
	check(Fields.put_in(sim, "dunes", "0_2", "seed", "taro", up), "with shelter the forest takes too")
	var half: float = content.plants.taro.grow_hours * 0.5 * H
	var later := up + half * 0.6
	check(Fields.let_in(sim, later) and not Fields.let_in(sim, later), "the gate opens once")
	check(Fields.stage(sim, "dunes", "0_2", later) == 0, "a seedling doesn't leap")
	check(Fields.stage(sim, "dunes", "0_2", later + half * 0.21) == 1, "but it goes on twice as fast")
	Fields.look_after(sim, later)
	check(not Fields.can_water(sim, "dunes", "0_2", later), "and the creek waters it")
	check(Fields.has_creek(sim), "the creek goes on running")


## Every bed has a tile of its own that can be stood on, is dry, and leaves a way past.
func test_tiles() -> void:
	for place: String in Fields.TILES:
		var seen := {}
		for row: int in Fields.ROWS[place].size():
			for column: int in Fields.ROWS[place][row]:
				var t := Fields.tile_of(place, Fields.bed(row, column))
				check(not seen.has(t), "%s: two beds on %s" % [place, t])
				seen[t] = true
				check(Shore.tile_height(place, t + Shore.ORIGIN.get(place, Vector2i.ZERO)) > 0.0, "%s: %s is dry land" % [place, t])
		check(seen.size() == Fields.TILES[place].size(), "%s: a tile for each bed" % place)


func test_wind() -> void:
	var sim := home(2)
	seeds(sim, "silver_grass", 1)
	Fields.put_in(sim, "grass_shoulder", "0_3", "seed", "silver_grass", START)
	Fields.look_after(sim, START)
	Fields.look_after(sim, START + 60.0)
	check(Fields.beds(sim, "grass_shoulder").size() == 1, "nothing blows from a seedling")
	var now := START + 40 * H
	for i in 30:
		Fields.look_after(sim, now + i)
	check(Fields.beds(sim, "grass_shoulder").size() == 1 + Fields.GUSTS, "a gust sows one, however often anybody looks: %s" % [Fields.beds(sim, "grass_shoulder").keys()])
	Fields.look_after(sim, now + 400 * 24 * H)
	check(Fields.beds(sim, "grass_shoulder").size() <= 1 + 2 * Fields.GUSTS, "and a year away isn't a field full of it")
	sim = home(1)
	seeds(sim, "taro", 1)
	Fields.put_in(sim, "grass_shoulder", "0_3", "seed", "taro", START)
	for i in 20:
		Fields.look_after(sim, START + i * 12 * H)
	check(Fields.beds(sim, "grass_shoulder").size() == 1, "only what belongs up there is carried")


## The field that had 48 beds has 80 more behind them, and the old ones are where they were.
func test_terraces() -> void:
	check(Fields.TILES.grass_shoulder.size() == 128, "128 beds")
	for row in 6:
		for column in 8:
			check(Fields.tile_of("grass_shoulder", Fields.bed(row, column)) == Vector2i(19 + column, [9, 8, 6, 5, 3, 2][row]), "bed %d_%d hasn't moved" % [row, column])
	var sim := home(6)
	for b in Fields.ploughed(sim, "grass_shoulder"):
		sim.state.fields.at.grass_shoulder.beds[b] = {"id": "silver_grass", "t": START - 900 * H, "from": "grass_shoulder"}
	var before := JSON.stringify(JSON.parse_string(JSON.stringify(sim.state.fields)))  # As numbers come back from a file.
	sim = Sim.new(content, 5)
	sim.start_new(START)
	sim.state.fields = JSON.parse_string(before)
	Fields.mend(sim.state, PackedStringArray())
	check(Fields.rows(sim, "grass_shoulder") == 6 and Fields.empty_beds(sim, "grass_shoulder").is_empty() and JSON.stringify(sim.state.fields) == before, "a full field of before is as it was, with nothing new to look after")
	check(Fields.plough(sim, "grass_shoulder") == 6, "and the plough goes on up the hill")
	Fields.look_after(sim, START)
	Fields.look_after(sim, START + 40 * H)
	check(Fields.beds(sim, "grass_shoulder").size() == 48, "the wind doesn't carry seed up a terrace")
	seeds(sim, "silver_grass", 20)
	check(Fields.sow_row(sim, "grass_shoulder", 6, "silver_grass", START).size() == 14, "one seed for each bed, all along the row")
	check(Fields.pick_row(sim, "grass_shoulder", 6, START + 90 * H).size() == 14, "and it is picked as one")
	sim.state.fields.at.grass_shoulder.beds["15_3"] = {"id": "silver_grass", "t": START, "from": "grass_shoulder"}
	Fields.look_after(sim, START + 90 * H)
	check(Fields.beds(sim, "grass_shoulder").has("15_3"), "a row from a newer build is carried along")


func test_older_home() -> void:
	for file: String in ["home_20261222", "home_full"]:
		var saved := SaveFile.decode(FileAccess.get_file_as_string("res://tests/%s.json" % file))
		var now := float(saved.last_seen_utc) + 60.0
		var sim := Sim.new(content, 2)
		sim.resume(saved, now)
		check(not Fields.has_plough(sim) and Fields.rows(sim, "long_sand") == 0, "%s has no fields yet" % file)
		sim.state.bag.materials.merge({"driftwood": 4, "stone": 2}, true)
		check(Fields.mend_plough(sim) and Fields.plough(sim, "long_sand") == 0, "and can have them")
		seeds(sim, "pigface", 3)
		Fields.sow_row(sim, "long_sand", 0, "pigface", now)
		var version := SaveFile.version_of(sim.state)
		var again := Sim.new(content, 2)
		again.resume(SaveFile.decode(SaveFile.encode(sim.state)), now + 5 * H)
		check(Fields.beds(again, "long_sand").size() == 3 and Fields.stage(again, "long_sand", "0_1", now + 5 * H) == 2, "which are as they were when it opens again")
		sim.state.erase("fields")
		check(version == SaveFile.version_of(sim.state), "builds from before carry them along")


func test_clock() -> void:
	var sim := home(1)
	seeds(sim, "pigface", 6)
	Fields.sow_row(sim, "long_sand", 0, "pigface", START)
	Fields.rake_in(sim, 0, START)
	var weed := float(sim.state.fields.at.long_sand.weed_utc)
	Fields.shift(sim, -24 * H)
	check(is_equal_approx(float(sim.state.fields.at.long_sand.weed_utc), weed - 24 * H) and Fields.stage(sim, "long_sand", "0_0", START - 24 * H + 1.2 * H) == 1, "everything moves with the phone's clock")
