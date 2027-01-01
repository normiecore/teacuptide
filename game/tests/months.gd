extends "res://tests/month_test.gd"
## Plays the game for months, by its own rules, as different kinds of people, and says where it goes wrong or goes quiet:
## errors, homes that would need mending, stories and tasks that never move on, days with nothing new, things that pile
## up. Not one of the tests, because it takes minutes; month_test.gd is the short one of these. Draws nothing. Run with:
##   KIND=daily godot --headless --path game -s res://tests/months.gd
## KIND is one of KINDS, a list with commas, or left out for all of them. HOMES=n plays so many homes of each (4), SEED=n the first,
## LONG=n multiplies how long it goes on, BUSY=n is how much they do in a visit (about that many beaches),
## FROM=res://tests/homes/x.json starts in a saved home, OUT=file writes all of it down,
## HOME_OUT=file.json writes the last home as it is saved, for the tests that draw one or press in it,
## STORY=1 plays with the main story switched on (core/story.gd), and LOG=1 prints every visit. Ends with 1 if there was a fault; what is only dull or slow is listed and is no fault.
##
## Something new in the game that people do by hand: let them do it in `day` or, on a beach, in `down`. What they are shown to do
## by Nipper's ideas is in FOUND_BY_HAND and `at_home`. An idea nobody here knows how to follow is listed at the end.

const Heard := preload("res://tests/faults.gd").Ear
const Homes := preload("res://tests/homes.gd")

## `gap` is hours between visits, `rests` is [after so many visits, days away], `for` is days. Of what there is to do:
## tend, make, beach, people (and the named animals), animals, crabs, giant, follow (does what Nipper says), draw, and `busy`, how much of it in a visit.
const KINDS := {
	"daily": {"gap": 24.0, "for": 180, "busy": 1.0},
	"weekly": {"gap": 168.0, "for": 420, "busy": 1.4},
	"away": {"gap": 24.0, "for": 400, "busy": 1.0, "rests": [12, 32]},
	"rush": {"gap": 2.5, "for": 45, "busy": 3.0},
	"decorate": {"gap": 24.0, "for": 180, "busy": 1.6, "not": ["people", "animals", "crabs", "giant", "follow"], "draw": true},
	"alone": {"gap": 24.0, "for": 180, "busy": 1.0, "not": ["people", "animals", "crabs", "giant"]},
	"older": {"gap": 24.0, "for": 90, "busy": 1.0, "older": true},
	"glance": {"gap": 24.0, "for": 240, "busy": 0.25},
	"keeper": {"gap": 24.0, "for": 200, "busy": 2.0, "draw": true, "fill": true},  # Never packs anything away, and fills every square, room and floor.
	"clocks": {"gap": 24.0, "for": 120, "busy": 1.0, "clocks": true},
}

## What doing what an idea says leaves behind, where that is only a note in the save. The rest is in `down`.
const FOUND_BY_HAND := {"prints": ["hut_open"], "hut": ["hut", "told:hut"], "lamps": ["boathouse_open"], "boathouse": ["boathouse", "told:boathouse"],
	"frogs": ["pool_low"], "bath": ["bath", "told:bath"], "vanes": ["shell_open"], "old_house": ["old_house", "told:shell"], "below": ["below", "told:below"],
	"washing": ["cupboard_open"], "cupboard": ["cupboard", "cup_found"], "jetty": ["told:cup"],
	"look": ["turned"], "sky": ["sky"], "wear": ["dressed"], "choose": ["hopes"], "book": ["crab_book"], "postcard": ["postcard"], "lift": ["lifted"], "dig": ["dug"],
	"build": ["ground_drawn"], "room": ["house_drawn"], "dresser": ["dresser"], "friends": ["friends_page"]}
## And what comes home in the satchel with it.
const BRINGS := {"hut": "big_teapot", "boathouse": "ferry_bucket", "bath": "tin_bath", "below": "deep_bell", "old_house": "door_lamp", "jetty": "first_cup"}
const SECRET := {"ring": "s_teapot", "fern": "s_steps", "gap": "s_old_shell", "stones": "s_marks", "hook": "s_hook", "doorstep": "s_doorway"}
const LISTENS := {"listen": "shell", "wind": "string", "plug": "plug"}
## Where what one of the named waits for is done by hand. Anything else happens by itself, or can't be done by anybody yet.
const DONE_AT := {"button:splint": "green_pool", "button:sat": "green_pool", "walter:warm": "green_pool", "monty:plank": "green_pool", "pearl:song": "sounding_caves", "doris:dug": "burrows", "monty:rope": "green_pool"}
const SHELTERS := {"nest_door": "reed_nest", "hollow_door": "bark_hollow", "bank_door": "sandstone_bank"}  ## The door is there when the shelter is.
const MOST_OF_ONE := 3  ## Of one thing, before somebody makes something else instead.
const STAYS := ["crab_nook", "fire_ring", "bread_oven", "washing_line", "sewing_basket", "workbench", "potters_wheel", "clay_bowl", "clay_nest", "storehouse", "saw_bench", "kiln", "rope_walk", "water_wheel"]  ## Used too often for anybody to pack them away.
const BEDS := 30  ## Plants in a garden.
const FULLEST := 400  ## Things standing in the fullest garden, which is more than there is room for.
const LONG_OPEN := 60  ## Visits a task may stand on the page without a step forward before it is worth a word.

var ear := Heard.new()
var sim: Sim
var r := RandomNumberGenerator.new()
var kind := {}
var t := 0.0  ## Now, for the one who plays.
var faults := {}  ## What went wrong: {what: [how often, the first time]}.
var unknown := {}  ## Ideas nobody here knew how to follow.
var all_done := {}  ## What each home had met by the end.
var astray := {}  ## Where the page of things in mind sends the player to somebody who isn't there: {"who, chapter: said, but is at": visits}.
var brood := {}  ## What keeps young ones from coming: {why: visits}, and how many came.
var took := {}  ## Milliseconds of the slowest and of all: {what: [slowest, sum, times]}. Only to compare on one computer.
var hidden := {}  ## Somebody has news where the player is, and isn't there to tell it: {who: visits}.
var knitted := {}  ## The day each thing to knit opened.
var start_of := 0.0
var lands := {}  ## How many terraces there have been, by home: several take turns in friends_months.gd.
var moved := 0.0  ## When it changed its shell.


func _initialize() -> void:
	OS.add_logger(ear)
	if OS.has_environment("STORY"):
		Story.switch(true)
	var kinds := OS.get_environment("KIND").split(",", false) if OS.has_environment("KIND") else PackedStringArray(KINDS.keys())
	var homes := int(OS.get_environment("HOMES")) if OS.has_environment("HOMES") else 4
	var first := int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1
	var report := {}
	for name: String in kinds:
		if not KINDS.has(name):
			printerr("There is no '%s' among %s" % [name, KINDS.keys()])
			quit(2)
			return
		kind = KINDS[name].duplicate()
		if OS.has_environment("BUSY"):
			kind.busy = float(OS.get_environment("BUSY"))
		report[name] = []
		var from := saved_homes() if kind.has("older") or OS.has_environment("FROM") else [""]
		for file: String in from:
			for i in (homes if from.size() == 1 else 1):
				report[name].append(live(name, first + i, file))
		sum_up(name, report[name])
	if not unknown.is_empty():
		print("Ideas nobody here knew how to follow: %s" % [unknown])
	if OS.has_environment("OUT"):
		var file := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
		file.store_string(JSON.stringify({"homes": report, "faults": faults, "unknown": unknown}, " "))
	for what: String in faults:
		printerr("FAILED: %s (%d times, first %s)" % [what, faults[what][0], faults[what][1]])
	print("%d kinds of people, %d faults" % [report.size(), faults.size()])
	quit(1 if faults.size() else 0)


func saved_homes() -> Array:
	if OS.has_environment("FROM"):
		return [OS.get_environment("FROM")]
	return Array(DirAccess.get_files_at("res://tests/homes")).filter(func(f: String) -> bool: return f.ends_with(".json")).map(func(f: String) -> String: return "res://tests/homes/" + f)


func likes(what: String) -> bool:
	return what not in kind.get("not", [])


func fault(what: String, when: String) -> void:
	if not faults.has(what):
		faults[what] = [0, when]
	faults[what][0] += 1


# --- A life ---------------------------------------------------------------------------------------------------------------


func live(name: String, seed_value: int, file: String) -> Dictionary:
	r.seed = hash([name, seed_value])
	var zone := GameClock.zone()
	sim = Sim.new(content, seed_value)
	var began := START - fposmod(START + zone, DAY) + 19.5 * H  # Half past seven in the evening, wherever this runs.
	if file == "":
		sim.start_new(began)
		sim.mark_seen("water")
		sim.care(sim.state.home.plants[0], began)
	else:
		sim.state = SaveFile.decode(FileAccess.get_file_as_string(file))
		began = float(sim.state.last_seen_utc) + DAY
		var said := Mend.home(sim.state, content, began)  # As the game does when it opens one.
		if Array(said).any(func(line: String) -> bool: return line.ends_with(".tile") or line.ends_with(".uid")):  # A part from a later build that is filled in is no fault.
			fault("a kept home needs mending: %s" % [said], file)
	var who := "%s, seed %d%s" % [name, seed_value, "" if file == "" else ", " + file.get_file()]
	var log := {}
	var fresh := []  # How much was new on each visit.
	var quiet := 0
	var out := {"who": who, "visits": 0, "gap": 0, "gaps": [], "weeks": [], "tops": {}, "late_tops": {}, "stood": {}, "piles": [], "first": {}}
	knitted = {}
	start_of = began
	hidden = {}
	moved = 0.0
	lands = {}
	brood = {}
	astray = {}
	var open := {}  # {task: [how far, since which visit]}
	var end: float = began + float(kind.for) * DAY * (float(OS.get_environment("LONG")) if OS.has_environment("LONG") else 1.0)
	var now := began
	t = now
	var n := 0
	var gap_is_long: bool = float(kind.gap) >= 24.0
	while now < end:
		n += 1
		var day := int((now - began) / DAY)
		var when := "%s, visit %d, day %d" % [who, n, day]
		var light := light_at(now)
		sim.by_night = light == "night"
		sim.by_dusk = light == "dusk"
		if n > 1 or file != "":
			var had := ledger()
			var text: String = timed("write", func() -> String: return SaveFile.encode(sim.state))
			var read: Dictionary = timed("read", func() -> Dictionary: return SaveFile.decode(text))
			timed("come back", func() -> int:
				sim.resume(read, now)
				return 0)
			still_there(had, "while away", when)
		t = now
		var before := log.size()
		var held := ledger()
		day_of(light, n)
		t += 5.0
		timed("tick", func() -> int:
			sim.tick(t)
			return 0)
		still_there(held, "in a visit", when, ["gift", "bowl", "seed", "stuff", "page"])
		met_by(sim, log)
		if n % 7 == 1 or gap_is_long:
			look_over(when)
		var new := log.size() - before
		fresh.append(new)
		if new == 0:
			quiet += 1
		else:
			if quiet >= 3:
				out.gaps.append([day, quiet])
			quiet = 0
		out.gap = maxi(out.gap, quiet)
		# What the note at the top would say on coming home, and what stands In mind.
		sim.ashore = false
		var ideas: Array = timed("ideas", func() -> Array: return Guide.ideas(sim, t))
		if ideas.is_empty():
			fault("Nipper has no idea at all", when)
		else:
			out.tops[ideas[0].id] = int(out.tops.get(ideas[0].id, 0)) + 1
			if now > end - 0.33 * (end - began):
				out.late_tops[ideas[0].id] = int(out.late_tops.get(ideas[0].id, 0)) + 1
		var tasks: Array = timed("in mind", func() -> Array: return Tasks.open(sim, words))
		for task: Dictionary in tasks:
			var far := "%s" % [task.steps.map(func(s: Dictionary) -> String: return "%s%d" % [s.done, s.have])]
			if not open.has(task.id) or open[task.id][0] != far:
				open[task.id] = [far, n]
			elif n - open[task.id][1] == LONG_OPEN:
				out.stood[task.id] = [day, Tasks.next_step(task).get("text", "")]
		for id: String in open.keys():  # Done, or gone for now. Another of its name starts afresh.
			if not tasks.any(func(task: Dictionary) -> bool: return task.id == id):
				open.erase(id)
		if n % 30 == 0 or now + 1.0 >= end:
			out.piles.append(piles(day))
		look_for(tasks, light)
		if OS.has_environment("LOG"):
			print("  %s, %s at %s: %s | %s" % [when, light, sim.state.crab.place, ", ".join(log.keys().slice(before)), ideas.slice(0, 3).map(func(i: Dictionary) -> String: return i.id)])
		for line in ear.all():
			fault("error: " + line, when)
		now = next_visit(now, n)
	turn_out(who)
	if OS.has_environment("HOME_OUT"):
		var last := FileAccess.open(OS.get_environment("HOME_OUT"), FileAccess.WRITE)
		last.store_string(SaveFile.encode(sim.state))
	out.visits = n
	out.hidden = hidden
	out.knitted = [Knitted.total(Knitted.kept(sim)), Knitted.have(Knitted.kept(sim)), knitted]
	out.brood = brood
	out.astray = astray
	for i in range(0, fresh.size(), 10):
		var some := fresh.slice(i, i + 10)
		out.weeks.append([some.filter(func(x: int) -> bool: return x > 0).size() * 10 / some.size(), some.reduce(func(a: int, b: int) -> int: return a + b, 0)])
	out.piles.append(piles(int((t - began) / DAY)))
	out.open = Tasks.open(sim, words).map(func(task: Dictionary) -> String: return task.id)
	out.never = never(log)
	out.far = {"rack": Rack.of(sim).duplicate(), "deck": Deck.of(sim).duplicate(), "moved": snappedf((moved - began) / DAY, 0.1) if moved else -1.0, "lodgers": Lodgers.all(sim) if Shell.is_second(sim.state) else [],
		"had": Shop.of(sim).get("had", {}), "hill": Hill.is_open(sim), "helps": sim.crabs.mine().filter(func(c: Dictionary) -> bool: return c.has("skill")).size()}
	out.story = story()
	out.closeness = Bond.days(sim)
	var known: Dictionary = sim.state.unfold.known
	out.parts = {}
	for part: String in known:
		out.parts[part] = snappedf((float(known[part].t) - began) / DAY, 0.1)
	return out


func next_visit(now: float, n: int) -> float:
	var gap: float = float(kind.gap) * H
	var next := now + gap + r.randf_range(-0.15, 0.15) * minf(gap, DAY)
	if kind.gap >= 24.0:  # Mostly evenings, and now and then a lunch break or an early morning.
		var hour: float = [19.5, 21.0, 20.3, 22.4, 12.4, 18.2, 6.6][r.randi() % 7]
		next = now + gap
		next += hour * H - fposmod(next + GameClock.zone(), DAY)
	if kind.has("rests") and n % int(kind.rests[0]) == 0:
		next += float(kind.rests[1]) * DAY * r.randf_range(0.8, 1.6)
	if kind.has("clocks") and n % 9 == 0:  # A flight west, a flat phone, somebody who skips ahead and comes back.
		next = now + [-9.0, -30.0, 26.0 * 24.0, -25.0 * 24.0, 11.0, -0.2][r.randi() % 6] * H
	return maxf(next, t + 600.0) if not kind.has("clocks") else next


func light_at(now: float) -> String:
	var hour := fposmod(now + GameClock.zone(), DAY) / H
	return "night" if hour < 5.0 or hour >= 20.0 else "dawn" if hour < 8.0 else "day" if hour < 17.0 else "dusk"


# --- One visit ------------------------------------------------------------------------------------------------------------


func day_of(light: String, n: int) -> void:
	var busy: float = kind.busy
	t += 30.0
	sim.tick(t)  # The whale, the flowers and the song look for a player who has been here a little.
	if likes("follow") or n < 4:
		at_home()
	tend(busy)
	if likes("people"):
		for seat: Dictionary in Folk.of(sim).aboard.duplicate():
			talk_to(seat.who, "aboard")
		if Folk.caller(sim) != "":
			talk_to(Folk.caller(sim), "home")
		neighbours("home", light, busy)
	if likes("follow"):
		lump()
	if likes("animals"):
		raise()
	if likes("crabs"):
		with_crabs()
		helped()
	if likes("giant") and r.randf() < 0.6:
		sim.scratch()
		if not sim.state.bag.gifts.is_empty() and r.randf() < 0.4:
			sim.give_gift(pick(sim.state.bag.gifts.keys()))
	for left: Dictionary in sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Bond.SHELL):
		Bond.take(sim, left)
	if Links.seed_tile(sim) != null:
		Links.take_seed(sim, t)
	if likes("animals"):
		animals("home", light)
	for stop in maxi(1, roundi(busy)):
		if stop == 0 and r.randf() < 0.12 * minf(1.0, 1.0 / busy):
			break  # Some evenings stay at home.
		if stop > 0 or r.randf() < (0.55 if busy >= 1.0 else 0.2) or sim.is_walking():
			travel(where_to())
		down(light, busy)
	if likes("people") and n % 6 == 5:
		a_friend(n)
	if OldCrust.clear(sim, OldCrust.next(sim), t):
		print("CRUST visit %d: %d terraces" % [n, sim.state.home.terraces.size()])
	if Growths.on():  # At home for a moment with nothing else to do: play/growth_play.gd.
		Ledge.bud(sim, t)
	var ground: int = Rooms.garden(sim).terraces.size()
	var home: String = str(sim.state.get("save_id", ""))  # Not the player: one player can have two homes.
	if ground < lands.get(home, 0):
		fault("the garden has less ground than it had", "")
	lands[home] = ground
	if Ledge.is_budding(sim.state):  # Whichever side they fancy.
		Ledge.choose(sim, pick(Ledge.sides(sim)), t - Ledge.GROWS)
	if Ledge.at(sim.state) != "" and Ledge.extent(sim.state, t) >= 1.0:  # A touch and the button, with whatever is in the satchel.
		sim.state.ledge.seen = true
		var went := Ledge.give(sim, t)
		if not went.is_empty():
			print("LEDGE visit %d: %s laid, %d things, %d boards, terraces %d" % [n, went, Placing.things_placed(sim), Land.map(sim).size(), sim.state.home.terraces.size()])
	craft(busy)
	garden(busy)
	indoors(busy)
	if kind.has("draw") or r.randf() < 0.05:
		for i in 3 if kind.has("fill") else 1:
			draw_ground()


## A friend has been here and written in the guest book, and the player has been at theirs. Their phones aren't played, only
## what they leave behind in the home. Chance has its own dice, so everything else goes as it would without friends.
func a_friend(n: int) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([r.seed, "friend", n])
	var any := func(from: Array) -> Variant: return from[luck.randi() % from.size()]
	var ids := func(from: Array) -> Array: return from.map(func(o: Array) -> String: return o[0])
	GuestBook.set_out(sim, Vector2i.ZERO, t)
	var who: String = any.call(["Robin", "Sam", "Alex"])
	var page := GuestBook.begin(sim, who, any.call(sim.crabs.kinds.keys()), t)
	GuestBook.did(sim, page, any.call(GuestBook.DID))
	if luck.randf() < 0.7:
		GuestBook.write(sim, page, {"n": luck.randi_range(1, GuestBook.LARGEST), "s": any.call(ids.call(GuestBook.stamps())), "l": any.call(ids.call(GuestBook.lines()))})
		if luck.randf() < 0.5:
			GuestBook.read_all(sim)
			GuestBook.answer(sim, page, any.call(ids.call(GuestBook.stamps())))
	if luck.randf() < 0.5:
		var number := luck.randi_range(1, GuestBook.LARGEST)
		GuestBook.leave(sim, number, who, any.call(ids.call(GuestBook.stamps())), any.call(ids.call(GuestBook.lines())), t)
		GuestBook.hear(sim, {"n": number, "s": any.call(ids.call(GuestBook.stamps()))})


## By touch: the ideas at home that are quickly followed. A few a visit, as people do.
func at_home() -> void:
	sim.mark_seen("nipper")
	sim.mark_seen("met")
	if sim.state.crab.name == "":
		sim.state.crab.name = "Biscuit"
	for idea: Dictionary in Guide.ideas(sim, t).slice(0, Guide.TOP):
		if SECRET.has(idea.id):
			sim.find_secret(SECRET[idea.id], t)
		elif FOUND_BY_HAND.has(idea.id):
			for step: String in FOUND_BY_HAND[idea.id]:
				sim.mark_seen(step)
		elif idea.id.begins_with("use_"):
			sim.mark_seen("used:" + idea.id.trim_prefix("use_"))
		elif idea.id == "sock":
			Tales.hang_sock(sim, int(idea.uid))
		elif idea.id == "pair":
			Tales.find_pair(sim, t)
		elif idea.id == "pattern":
			Patterns.shown(sim, idea.show)
		elif idea.id in ["unpack", "basket", "crab_corner"]:
			place(sim, idea.show, t, r, true)
		elif idea.id == "give" and likes("giant"):
			sim.give_gift(idea.show)
	if Friends.me(sim) == "" and int(sim.state.visit.number) > 2:
		Friends.call_me(sim, "Robin")
	if sim.state.hope == "" and r.randf() < 0.5 and not Hopes.offers(sim).is_empty():
		Hopes.pick(sim, pick(Hopes.offers(sim)))
	if Hopes.kind_of(sim.state.hope) == "build" and Sites.can_begin(sim, Sites.MARK + Hopes.id_of(sim.state.hope)):
		sim.make(Sites.MARK + Hopes.id_of(sim.state.hope))
	if not Sites.standing(sim).is_empty():
		Sites.put_in(sim, Sites.standing(sim), t)
	Tides.send_for(sim, t)
	if Tides.kind_of(Tides.waiting(sim)) in ["sea", "home"]:
		tide()
	if Tales.of(sim).sock == "held" and here_count(sim, "washing_line") == 0:
		place(sim, "washing_line", t, r, sim.stored_count("washing_line") > 0)


func tide() -> void:
	var got := Tides.meet(sim, t)
	if got.has("letter") and not Tides.replies(int(got.letter)).is_empty() and r.randf() < 0.7:
		Tides.reply(sim, int(got.letter), r.randi() % 2)


func tend(busy: float) -> void:
	var beds: Array = sim.state.home.plants.duplicate()
	shuffle(beds)
	var picked := 0
	for p: Dictionary in beds:
		if picked < 6.0 * busy and sim.has_gift(p, t):
			sim.pick(p, t)
			picked += 1
			Jobs.watched(sim, "pick")
		elif sim.can_care(p) and r.randf() < 0.6 * busy:
			sim.care(p, t)
			Jobs.watched(sim, "water")
		t += 1.0
	for c: Dictionary in Kin.about(sim):  # Those who carry go there and back at once.
		for go in 9:
			var what := Jobs.next_load(sim, c, t)
			if what.is_empty():
				break
			if what.way == "out":
				Refine.collect(sim, what.machine, t)
			elif Refine.fill(sim, what.machine, what.n, t) == 0 or int(sim.state.bag.materials.get(what.of, 0)) < Jobs.KEEPS:
				fault("somebody carried more than there was to spare", str(what))
			Jobs.did(sim, c)
	for c: Dictionary in Kin.about(sim):  # And what those who have learnt it do while somebody is at home.
		for go in 9:
			var bed := Jobs.next(sim, c, t)
			if bed.is_empty():
				break
			if c.job == "pick":
				sim.pick(bed, t)
			else:
				sim.care(bed, t)
			Jobs.did(sim, c)


func talk_to(who: String, where: String) -> void:
	for i in 3:
		var what := Folk.next(sim, who, where)
		if what.kind == "enough":
			return
		if what.say.is_empty() or what.say.any(func(l: Variant) -> bool: return not l is String or l == ""):
			fault("%s says nothing: %s %s" % [who, what.kind, what.id], "")
		if what.has("tender") and r.randf() < 0.2:
			Folk.put_off(sim, what.id)  # "Another day."
			return
		Folk.heard(sim, who, what, t)
		t += 8.0
		match what.kind:
			"choice":
				var c: Dictionary = content.choices[what.asks.id]
				sim.choose(what.asks.id, c[pick(["a", "b"])].id, t)
			"moment":
				if what.has("asks"):
					Folk.answer(sim, what.id, pick(what.asks.options), t)
			"ride":
				if r.randf() < 0.85:
					Folk.board(sim, what.id)
				return
			"off":
				return


## Who of those with a name can be touched here just now, as play/whereabouts.gd finds out for the drawing.
func about(place: String, light: String) -> Array:
	var out := []
	if place == "home":
		out = Named.all().keys().filter(func(id: String) -> bool: return id in Residents.LINE)
		for called: String in Whereabouts.AT_HOME:
			if sim.creature_step(called) == "settled" and not Whereabouts.is_out(sim, called, light):
				out.append(Whereabouts.AT_HOME[called])
	for who: GDScript in Whereabouts.HERE:
		for id: String in who.here(sim, place, light):
			if id not in out:
				out.append(id)
	if place == "home" and here_count(sim, "burrow_box") == 0:  # Only there while the box to sleep in is.
		out.erase("norris")
	return out


## The animals with a name who are here and have something to say. What one waits for is done by hand first, once a visit.
func neighbours(place: String, light: String, busy: float) -> void:
	by_hand(place)
	var heard := 0
	var here := about(place, light)
	for id: String in Named.all():
		if id not in here and Named.place_of(sim, id) == place and Named.manner(sim, id, t) == "news" and Named.ready(sim, id, t).get("at", place) == place:
			hidden[id] = int(hidden.get(id, 0)) + 1
	for id: String in here:
		if heard >= maxi(1, roundi(4.0 * busy)):
			break
		if not SeaFinds.give_back(sim, id, t).is_empty():  # What was mended for them.
			t += 20.0
		match Named.manner(sim, id, t):
			"news":
				var c := Named.ready(sim, id, t)
				if c.has("tender") and r.randf() < 0.2:
					continue  # "Another day."
				heard += int(Named.tell(sim, id, t, pick(c.choice.options).id if c.has("choice") else ""))
				t += 20.0
			"talks":
				var line := Named.small_talk(sim, id)
				if line == "" and not Named.about(id).get("lines", []).is_empty():
					fault("%s has nothing to say" % id, "")
				Named.heard(sim, id, line)
				Named.share(sim, id, t)


func by_hand(place: String) -> void:
	for id: String in Named.all():
		if not Named.is_met(sim, id):
			continue
		for c: Dictionary in Named.chapters(id):
			if not Named.is_told(sim, id, c.id):
				for w: Dictionary in c.get("after", []):
					if w.has("seen") and str(w.seen).begins_with("through_"):  # A ride over, once the basket has come.
						var way: String = w.seen.trim_prefix("through_")
						if Ways.at(place).has(way) and Ways.can_go(sim, way):
							sim.mark_seen(w.seen)
					if not w.has("did"):
						continue
					if not DONE_AT.has(w.did):
						if place == Named.place_of(sim, id) and not Deeds.holds(sim, w):
							unknown[w.did] = int(unknown.get(w.did, 0)) + 1
						continue
					for go in 9:  # As often as it takes, which a person sees by looking.
						if DONE_AT[w.did] != place or Deeds.holds(sim, w):
							break
						Named.do(sim, w.did.get_slice(":", 0), w.did.get_slice(":", 1), t)
				break


## The little one that turns up in the garden: a wheel, a bowl and a nest for it, and something kind each day.
func raise() -> void:
	if Kin.is_due(sim, t):
		Kin.arrive(sim, t)
		return
	for c: Dictionary in Kin.about(sim):
		var wish := Kin.wish(sim, c)
		if not c.met:
			Kin.meet(sim, c, t)
		elif Kin.HOUSE.has(wish):
			var made: String = Kin.HOUSE[wish]
			if here_count(sim, made) == 0 and sim.stored_count(made) == 0:
				if here_count(sim, Kin.WHEEL) == 0 and not place(sim, Kin.WHEEL, t, r, sim.stored_count(Kin.WHEEL) > 0):
					continue
				Pottery.fire(sim, {}, wish)
			if here_count(sim, made) > 0 or sim.stored_count(made) > 0 and place(sim, made, t, r, true):
				var stands: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == made)
				Kin.use(sim, c, wish, stands[0].get("look", {}), t)
		elif wish == "name":
			Kin.give_name(sim, c, Kin.own_name(c) if Kin.is_somebody(c) else str(pick(Kin.data.names)), t)
		elif wish == "food":
			var can: Array = sim.state.bag.gifts.keys().filter(func(id: String) -> bool: return id in Kin.likes(c))
			if not can.is_empty():
				Kin.feed(sim, c, pick(can), t)
		elif r.randf() < 0.7:
			Kin.be_kind(sim, c, wish if wish != "" else "stroke")
	family()


## Those who have settled are fed and stroked too, and whoever would lay finds a second nest and a warm hand.
func family() -> void:
	var settled := Kin.mine(sim).filter(func(c: Dictionary) -> bool: return c.from == "settled" and c.creature in Young.ONES)
	var why := "all born" if Young.born(sim).size() >= Young.MOST else "an egg" if not Young.egg(sim).is_empty() else \
		"nobody settled" if settled.is_empty() else "nobody at home makes a nest" if not Kin.makes_for(sim) else "a little one is growing" if not Kin.little(sim).is_empty() else \
		"no name" if settled.all(func(c: Dictionary) -> bool: return c.name == "") else "favourite not known" if not settled.any(func(c: Dictionary) -> bool: return c.name != "" and c.knows) else \
		"no parent" if Young.parent(sim).is_empty() else "no nest" if Young.nest(sim).is_empty() else "about to lay"
	brood[why] = int(brood.get(why, 0)) + 1
	brood.born = Young.born(sim).size()
	for c: Dictionary in Kin.mine(sim):
		if c.from == "settled" and c.name != "" and r.randf() < 0.7:
			var can: Array = sim.state.bag.gifts.keys().filter(func(id: String) -> bool: return id in Kin.likes(c))
			if can.is_empty():
				Kin.be_kind(sim, c, "stroke")
			else:
				Kin.feed(sim, c, pick(can), t)
	if not Young.egg(sim).is_empty():
		Young.warm(sim)
	elif not Young.parent(sim).is_empty() and Young.nest(sim).is_empty():
		var made: String = Kin.HOUSE.nest
		if here_count(sim, Kin.WHEEL) == 0:  # Packed away to make room for something.
			place(sim, Kin.WHEEL, t, r, sim.stored_count(Kin.WHEEL) > 0)
		if sim.stored_count(made) == 0 and here_count(sim, Kin.WHEEL) > 0:
			Pottery.fire(sim, {}, "nest")
		if sim.stored_count(made) > 0:
			place(sim, made, t, r, true)


func with_crabs() -> void:
	var here := sim.crabs.out()
	for i in mini(2, here.size()):
		var c: Dictionary = pick(here)
		sim.mark_seen("met_crab")
		if not sim.state.bag.gifts.is_empty() and r.randf() < 0.4:
			sim.crabs.feed(c, pick(sim.state.bag.gifts.keys()), t)
		else:
			sim.crabs.be_kind(c, t)
	# Those who are packed take turns with those who are out.
	var packed := sim.crabs.at_home().filter(func(c: Dictionary) -> bool: return not c.out)
	if not packed.is_empty() and r.randf() < 0.3:
		if here.size() >= int(sim.crabs.rules.out_at_home_max):
			sim.crabs.set_out(here.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if int(a.shared) >= int(b.shared) else b), false)
		sim.crabs.set_out(pick(packed), true)
	for id: String in Crabs.SHELLS:
		if sim.stored_count(id) > 0 and sim.crabs.out().any(sim.crabs.wants_shell):
			place(sim, id, t, r, true)
	var shell := sim.crabs.ready_shell(t)
	if shell >= 0:
		sim.crabs.swap(shell, t)


func animals(place: String, light: String) -> void:
	var seats := {}
	for id: String in Wildlife.all():
		for where: Dictionary in Wildlife.all()[id].where:
			if not Wildlife.ROOM.has(where.spot):
				seats[where.spot] = 2 if not SHELTERS.has(where.spot) else here_count(sim, SHELTERS[where.spot]) if place == "home" else 0
	seats.flowers = 2
	var swampy := func(what: String) -> bool: return what == "swamp" and place == Swamp.PLACE and Swamp.is_up(sim)
	var weather: String = "clear" if r.randf() < 0.75 else pick(["rain", "mist"])
	var here := Wildlife.about(sim, place, light, weather, seats, -1, swampy)
	Wildlife.landed(sim, here)
	for one: Dictionary in here:
		if r.randf() < 0.6:
			Wildlife.meet(sim, one.id, one.kind, t)
			Wildlife.line(sim, one.id, light)
		if Wildlife.has_met(sim, one.id) and r.randf() < 0.1:
			Wildlife.befriend(sim, one.id, t)


# --- Out ------------------------------------------------------------------------------------------------------------------


## Where there is something they know of, or else anywhere.
func where_to() -> String:
	var can: Array = sim.can_go()
	if can.is_empty():
		return sim.state.crab.place
	if likes("follow") and likes("people") and r.randf() < 0.6:  # Whoever stands In mind.
		var to: Array = Tasks.open(sim, words).filter(func(task: Dictionary) -> bool: return task.id.begins_with("news_") or task.id.begins_with("do_") or task.id.begins_with("find_")).map(func(task: Dictionary) -> String: return content.landing_of(task.place))
		to = to.filter(func(p: String) -> bool: return p in can)
		if not to.is_empty():
			return pick(to)
	if likes("follow") and r.randf() < 0.75:
		var good := can.filter(func(p: String) -> bool: return not sim.been_to(p) or Guide.unfinished(sim, p) or likes("people") and news_at(p))
		if not good.is_empty():
			return pick(good)
	return pick(can)


func news_at(place: String) -> bool:
	if Folk.guests_at(sim, place).any(func(who: String) -> bool: return Folk.has_news(sim, who, place)):
		return true
	return Named.all().keys().any(func(id: String) -> bool:  # Somebody new shows from the beach too, so they count.
		return Named.place_of(sim, id) in [place, content.inland_of(place)] and Named.manner(sim, id, t) == "news")


func travel(to: String) -> void:
	if not sim.is_walking():
		if not sim.go_to(to, t):
			return
		sim.set_off(t + 5.0)
		t += 10.0
		if likes("follow"):
			sim.mark_seen("hopes")
	for i in 60:
		sim.tick(t)
		if not sim.is_walking() and (sim.state.crab.get("bound_for") in [null, sim.state.crab.place]):
			return
		if r.randf() < 0.3:
			sim.skip_walk(t)
		t += 20.0
	fault("the crab never gets there", "on the way to %s" % to)


func down(light: String, busy: float) -> void:
	if not sim.go_ashore(t):
		return
	var place: String = sim.state.crab.place
	on_beach(place, light, busy)
	for next: String in content.further(place):
		if next in [Hill.TOWN, "hill_terraces"] and not Hill.is_open(sim):  # The gate.
			break
		if sim.been_to(next) and r.randf() > 0.7:
			break
		sim.walk_in(t, next)
		on_beach(next, light, busy)
	sim.walk_out()
	t += 5.0
	sim.come_home(t)
	Carry.unload(sim)
	sim.tick(t)


func on_beach(place: String, light: String, busy: float) -> void:
	sim.pickups(place, t)
	t += 20.0
	for i in sim.state.places[place].spots.size():
		if r.randf() < 0.45 + 0.3 * busy:
			sim.take(place, i, t)
	for id: String in Patches.at_tide(sim, place, t):
		if r.randf() < 0.5 * busy:
			if not Patches.take(sim, place, id, t).is_empty():
				Fleece.take_tuft(sim, place, id)
	if Tides.waiting(sim, "find") != "" and r.randf() < 0.9:
		tide()
	if likes("crabs"):
		crab_in(place, light)
	if likes("people"):
		var scene := Scenes.next(sim, place, func(_who: String) -> bool: return true)  # Which has brought its people, and plays once.
		if not scene.is_empty():
			Scenes.saw(sim, scene.id)
		for who: String in Folk.guests_at(sim, place) + ["bartle", "ines", "nell", "olive"].filter(func(w: String) -> bool: return Folk.usual_place(sim, w) == place):
			if r.randf() < 0.45 + 0.3 * busy:
				talk_to(who, "beach")
		neighbours(place, light, busy)
	if likes("animals"):
		animals(place, light)
	if likes("follow"):
		SeaFinds.take(sim)
		far_sand(place)
		if place == Hill.PATH and Hill.may_take(sim):  # Up the hill with the post.
			sim.mark_seen(Hill.TAKEN)
		if place == Hill.TOWN and Favours.open_ids(sim).has("f_nine_doors"):
			for i in 9:
				sim.mark_seen(Hill.POSTED % i)
		if place == Shop.PLACE and Shop.is_open(sim):
			swaps()
	if place == Dunes.PLACE:
		dunes()
	if place in Fields.TILES:
		field(place)
	if place == Berg.STOP and not Berg.is_at(sim, place) and not Berg.calls(sim) and (sim.seen("flag") or likes("follow") and int(sim.state.places[place].visits) > 1) and r.randf() < 0.5:
		Berg.ask(sim)
		sim.mark_seen("flag")
	if Berg.is_at(sim, place):
		sim.on_ice = true
		Berg.stood(sim, t)
		if sim.is_warm(t):
			sim.crabs.saw("iceberg_warm")
		for i: int in Berg.lying(sim, sim.is_warm(t)):
			Berg.take(sim, i, sim.is_warm(t))
		if likes("people"):
			neighbours(place, light, busy)  # Who is on it can be asked for with the beach it lies at.
		if likes("animals"):
			animals("iceberg", light)
		if likes("crabs"):
			crab_in("iceberg", light)
		sim.on_ice = false
	if likes("follow"):
		stories(place, busy)


## What stands at the far end of Long Sand: the rack, the deck, and the empty shell once it lies there.
func far_sand(place: String) -> void:
	if place != Rack.PLACE:
		return
	if Rack.put_up(sim, t) or Rack.widen(sim, t):
		t += 10.0
	var wood := int(sim.state.bag.materials.get("driftwood", 0))
	var took_out := Rack.take(sim, t)
	if int(sim.state.bag.materials.get("driftwood", 0)) != wood + took_out:
		fault("the rack gives another number than it says", "")
	var c := Rack.offers(sim)
	if not c.is_empty() and r.randf() < 0.5:
		Rack.ask(sim, c, t)
	if Deck.is_asked(sim):
		Deck.put_in(sim)
	if Shell.is_second(sim.state):
		Lodgers.look_out(sim)
	elif Moving.look_out(sim) or Moving.is_there(sim):
		sim.mark_seen(Moving.LOOKED)
		sim.mark_seen("shell_met")
		var stood := standing()
		var there := Moving.preview(sim)
		if there.state.home.items.size() != sim.state.home.items.size() or Shell.is_second(sim.state):
			fault("a look at the new shell changes the home", "")
		if r.randf() < 0.5 and Moving.move(sim, t):
			moved = t
			if standing() != stood:
				fault("something moved to another square with the shell", "")


## Everything at home and where it is, by its number.
func standing() -> Dictionary:
	var out := {}
	for thing: Dictionary in Rooms.garden(sim).items + Rooms.garden(sim).plants:
		out[int(thing.uid)] = [thing.id, Sim.tile_of(thing)]
	return out


## A look into Doris's hall, and whatever can be had for what there is too much of.
func swaps() -> void:
	Shop.come_in(sim, t)
	for what: String in Shop.pieces(sim) + [Shop.STONE]:
		if what == "" or r.randf() < 0.4:
			continue
		for material: String in Shop.takes(sim, what):
			if Shop.can_swap(sim, what, material):
				Shop.swap(sim, what, material)
				break


## What the sea brought, into the satchel and home, where it is cleaned and mended at its bench.
func lump() -> void:
	if SeaFinds.lump(sim).is_empty():
		return
	SeaFinds.put_down(sim)
	if not SeaFinds.in_bag(sim):
		return
	if here_count(sim, SeaFinds.BENCH) == 0 and not place(sim, SeaFinds.BENCH, t, r, sim.stored_count(SeaFinds.BENCH) > 0):
		return
	SeaFinds.rub(sim, range(SeaFinds.ACROSS * SeaFinds.DOWN))
	for part: Dictionary in SeaFinds.parts(SeaFinds.lump(sim).id):
		SeaFinds.choose(sim, part.part, pick(SeaFinds.choices(sim, part)))
	SeaFinds.mend_it(sim, t)


## What the small crabs do at home while somebody is there, and the ground of the larger shell raised and lowered.
func helped() -> void:
	for c: Dictionary in sim.crabs.out():
		if CrabHelp.looks_on(sim, c) != "":
			CrabHelp.looked_on(sim, c, CrabHelp.looks_on(sim, c) == "crab")
		if CrabHelp.would(sim, c, "water") and CrabHelp.dares(sim, c) and CrabHelp.is_due(sim, "water", t) and not CrabHelp.is_taken(sim):
			var n: int = CrabHelp.CAN[clampi(CrabHelp.level(c, "water"), 0, 3)]
			var dry := CrabHelp.thirsty(sim, Vector2i(3, 0), n)
			for p: Dictionary in dry:
				sim.care(p, t)
			if not dry.is_empty():
				CrabHelp.did_water(sim, c, t, r.randf() < 0.3)
		if CrabHelp.is_due(sim, "bring", t):
			var what := CrabHelp.load_of(sim, c)
			if not what.is_empty():
				CrabHelp.did_bring(sim, c, what, t, r.randf() < 0.3)
	if Shell.is_second(sim.state) and r.randf() < 0.3:
		Shell.step(sim, pick(Shell.SECOND.keys()), pick([-1, 1]))
	if r.randf() < 0.05:
		Shell.set_paint(sim, r.randi() % 3, pick(Shell.PAINTS.keys() + Colours.known(sim)))


## The field here: rows that bear are picked, the rest watered, an empty one sown, and now and then another ploughed.
func field(place: String) -> void:
	if place == "long_sand" and Unfold.knows(sim, "field") and Fields.mend_plough(sim):
		t += 5.0
	if Fields.can_plough(sim, place) and Fields.empty_beds(sim, place).is_empty() and r.randf() < 0.7:
		Fields.plough(sim, place)
		t += 6.0
	if place == Swamp.PLACE:
		Swamp.settle(sim)
	if place == "dunes" and Unfold.knows(sim, "creek") and Fields.let_in(sim, t):
		t += 8.0
	for row in Fields.rows(sim, place):
		if Fields.has_weed(sim, t) and place == "long_sand" and r.randf() < 0.5:
			Fields.rake_in(sim, row, t)
		Fields.pick_row(sim, place, row, t)
		for b: String in Fields.beds(sim, place).keys():
			if Fields.row_of(b) == row and r.randf() < 0.7:
				Fields.water(sim, place, b, t)
		var can: Array = sim.state.bag.seeds.keys().filter(func(id: String) -> bool: return int(sim.state.bag.seeds[id]) > 0 and Fields.suits(sim, place, id))
		if not can.is_empty() and r.randf() < 0.7:
			Fields.sow_row(sim, place, row, pick(can), t)
		t += 8.0


## The six beds: what is grown there is picked, the rest watered, and a seed or two put in, of a kind that is still wanted.
func dunes() -> void:
	var there := Dunes.PLACE
	var beds := Revive.planted(sim, there)
	for spot: String in beds.keys():
		Revive.pick(sim, there, spot, t)
		if r.randf() < 0.7:
			Revive.water(sim, there, spot, t)
	for go in 2:
		var short := {}
		for w: Dictionary in Revive.wants(sim, there, t):
			short[w.what] = w.have < w.need
		if short.is_empty():
			return
		var grows := beds.values().map(func(p: Dictionary) -> String: return p.id)
		var has := func(what: String) -> bool: return grows.any(func(id: String) -> bool: return content.plants[id].tags.any(func(g: String) -> bool: return g in Revive.TAGS[what]))
		var can: Array = sim.state.bag.seeds.keys().filter(func(id: String) -> bool: return Revive.suits(sim, there, id))
		var best: Array = can.filter(func(id: String) -> bool: return id not in grows)
		for what: String in Revive.TAGS:
			var fits: Array = best.filter(func(id: String) -> bool: return content.plants[id].tags.any(func(g: String) -> bool: return g in Revive.TAGS[what]))
			if short.get(what, false) and not has.call(what) and not fits.is_empty():
				best = fits
		var free: Array = Dunes.PLOTS.filter(func(s: String) -> bool: return not beds.has(s))
		if free.is_empty():  # Full, and still something wanted: one of which there are two makes room.
			var twice: Array = beds.keys().filter(func(s: String) -> bool: return grows.count(beds[s].id) > 1)
			if best.is_empty() or twice.is_empty() or r.randf() < 0.5:
				return
			free = [pick(twice)]
			Revive.dig_up(sim, there, free[0], t)
		if can.is_empty():
			return
		var id: String = pick(best if not best.is_empty() else can)
		Revive.put_in(sim, there, free[0], "seed", id, t)
		t += 20.0


func crab_in(place: String, light: String) -> void:
	sim.crabs.waiting_at(place, t, light)
	if r.randf() < 0.85 and not sim.crabs.meet(place, t).is_empty():
		if r.randf() < 0.8:
			sim.crabs.bring_home(place, t, pick(sim.crabs.at_home()) if sim.crabs.is_full() else {})
		else:
			sim.crabs.wave_off(place, t)
	sim.crabs.take_shell(place)


## One thing of a place's story in a visit, or two for somebody in a hurry.
func stories(place: String, busy: float) -> void:
	if place == "river_mouth" and FerryHouse.is_open(sim):  # A bench made there, once there is wood for it.
		FerryHouse.put(sim, 1, t)
	for go in 2 if busy > 1.5 else 1:
		for idea: Dictionary in Guide.ideas(sim, t):
			if SECRET.has(idea.id):
				sim.find_secret(SECRET[idea.id], t)
			elif FOUND_BY_HAND.has(idea.id):
				if BRINGS.has(idea.id):
					sim.state.bag.stored_items.append({"id": BRINGS[idea.id], "from_place": place, "skin": null})
				for step: String in FOUND_BY_HAND[idea.id]:
					sim.mark_seen(step)
			elif LISTENS.has(idea.id):
				sim.state.get_or_add("quiet", {}).get_or_add(LISTENS[idea.id], {})["seen"] = ["once"]
			elif idea.id == "socks":
				Tales.take_sock(sim)
			elif idea.id == "garden":
				sim.choose("c_garden", content.choices.c_garden[pick(["a", "b"])].id, t)
			else:
				if idea.id not in ["gather", "gather_in", "kin_find", "one_seed", "one_more", "shell", "tide", "wanted", "bare", "bare_up", "full", "full_up", "put_down", "take_along", "back", "climb", "extra", "pool", "pool_again", "dunes", "middle", "burrows", "beds", "beds_back", "earth", "flag", "ice", "bartle",
						"lamp", "ines", "stone", "nell", "boat", "olive", "rack", "lump"]:
					unknown[idea.id] = int(unknown.get(idea.id, 0)) + 1
				continue
			t += 60.0
			break


# --- Making and planting --------------------------------------------------------------------------------------------------


func craft(busy: float) -> void:
	var fire: bool = sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "fire_ring")
	var oven: bool = sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "bread_oven")
	if fire and r.randf() < 0.5 * busy:
		var hot := oven and r.randf() < 0.5
		var mix := Kitchen.untried(sim, hot)
		var larder := Kitchen.larder(sim)
		if not larder.is_empty() and (mix.is_empty() or r.randf() < 0.5):  # People throw things in and see.
			mix = []
			for i in r.randi_range(1, Kitchen.MOST):
				mix.append(pick(larder))
		var dish := Kitchen.cook(sim, mix, t, hot) if not mix.is_empty() else ""
		if dish != "":
			if r.randf() < 0.7 and Kitchen.take_bowl(sim, dish):
				Kitchen.eaten(sim, t, dish)
			elif likes("giant"):
				sim.give_dish(dish)
	var clothes: Array = Wardrobe.garments().keys().filter(func(id: String) -> bool: return Wardrobe.can_sew(sim, id) and not Wardrobe.has(sim, id))
	if not clothes.is_empty() and r.randf() < 0.35 * busy:
		var made := Wardrobe.sew(sim, pick(clothes), t)
		if not made.is_empty() and r.randf() < 0.6:
			Wardrobe.wear(sim, int(made.uid), t)
	workshop(busy)
	yard()
	Carry.make(sim, Carry.offer(sim))  # The next larger pack, once they have what it takes.
	knitting(busy)
	var goes := roundi(busy * r.randf_range(0.0, 3.0))
	var can: Array = content.objects.keys().filter(func(id: String) -> bool: return sim.can_make(id) and owned(id) < MOST_OF_ONE)
	shuffle(can)
	can.sort_custom(func(a: String, b: String) -> bool: return owned(a) < owned(b))
	if likes("follow"):  # What the crab they have in mind waits for.
		var tag: String = Hopes.COUNTED.get(Hopes.id_of(sim.state.hope), {}).get("tag", "")
		can = content.objects.keys().filter(func(id: String) -> bool: return tag in content.objects[id].get("tags", []) and sim.can_make(id)) + can
	var want := Guide.next_to_make(sim)
	if want != "":
		can.push_front(want)
	for id: String in can.slice(0, goes + 4):
		if goes > 0 and sim.can_make(id) and place(sim, id, t, r, false):
			goes -= 1
	var packed: Array = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id not in Crabs.SHELLS)
	for i in mini(2, packed.size()):
		place(sim, pick(packed).id, t, r, true)


## Some minutes with the needles: whatever pattern they like of those they know, with the wool there is, and what is finished goes to
## somebody who is ready for it.
func knitting(busy: float) -> void:
	if int(sim.state.visit.number) < 3:
		return
	if not Fleece.has_basket(sim):  # It comes with the sea, as play/pastimes.gd has it.
		sim.state.bag.stored_items.append({"id": "knitting_basket", "from_place": "sea", "skin": null})
		place(sim, "knitting_basket", t, r, true)
	var k := Knitted.part(sim)
	var rows := roundi(r.randf_range(10.0, 60.0) * busy)
	for of: Dictionary in Knitted.materials():
		while Fleece.raw(sim, of.id) > 0 and (of.id not in Fleece.FROM_WOOL or of.id in Knitted.open_materials(k)):
			Fleece.ready(sim, of.id)
			var dyes: Array = sim.state.bag.gifts.keys().filter(func(id: String) -> bool: return Wardrobe.dyes().has(id))
			Knitted.spin(sim, k, of.id, pick(dyes) if not dyes.is_empty() and r.randf() < 0.6 else "")
	if "tweed" in Knitted.open_materials(k) and r.randf() < 0.3:
		Knitted.spin_tweed(sim, k)
	while rows > 0:
		if not Scarves.is_begun(k) or k.get("done", false):
			var can: Array = Knitted.open_patterns(k)
			if can.is_empty() or r.randf() < 0.15:
				if not Scarves.begin_new(k, Scarves.FIRST):
					Knitted.unravel(sim, k, Scarves.id_of(Scarves.all(k)[-1]))
					Scarves.begin_new(k, Scarves.FIRST)
				k.erase("what")
			elif Knitted.begin(sim, k, can[-1] if r.randf() < 0.5 else pick(can)) != "":
				return
		var key := Knitted.next_ball(k, str(k.get("wool", "")))
		if key == "":
			return
		while rows > 0 and not Scarves.is_full(k) and Knitted.knit_row(k, key):
			rows -= 1
			t += 3.0
		if Scarves.is_full(k):
			var opened: Array = []
			if Scarves.is_scarf(k):
				k.done = true
				opened = Knitted.count(k, k)
			else:
				var done := Knitted.finish(sim, k, t)
				opened = done.opened
				_give_away(done.item)
			for step: Dictionary in opened:
				knitted[step.id] = int((t - start_of) / DAY)


func _give_away(item: Dictionary) -> void:
	for c: Dictionary in Kin.mine(sim):
		if Wardrobe.fits(item.id, Outfit.slots(c.id)) and Knitted.in_the_way(sim, Kin.key(c), item.id, t).is_empty():
			Wardrobe.lend_to(sim, int(item.uid), Kin.key(c), t)
			return


## What the machines have made is taken, and they are filled again while there is plenty.
func yard() -> void:
	for machine: Dictionary in Rooms.items(sim).filter(func(i: Dictionary) -> bool: return Refine.is_machine(i.id)):
		var about: Dictionary = Refine.MACHINES[machine.id]
		if Refine.collect(sim, machine, t) > 0:
			sim.mark_seen("made:" + about.to)
			Jobs.watched(sim, "carry")
		if int(sim.state.bag.materials.get(about.to, 0)) < 16 and Refine.fill(sim, machine, r.randi_range(1, 6), t) > 0:
			sim.mark_seen("used:" + machine.id)
	for thing: Dictionary in Rooms.items(sim):  # What is built in stages gets what there is for it.
		if Stages.has(content, thing.id) and r.randf() < 0.7:
			Stages.put_in(sim, thing, t)


## Something from the workbench now and then, and the feeders seen to.
func workshop(busy: float) -> void:
	for f: Dictionary in Workshop.feeders(sim):
		if not Workshop.left(f).is_empty():
			Workshop.collect(sim, f)
		var larder := Kitchen.larder(sim)
		if Workshop.food(f) == 0 and not larder.is_empty() and r.randf() < 0.6:
			Workshop.fill(sim, f, pick(larder))
	for heap: Dictionary in sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Heap.ID):
		for id: String in sim.state.bag.gifts.keys():  # Only what there is plenty of.
			if int(sim.state.bag.gifts.get(id, 0)) > 12:
				Heap.put(sim, heap, id)
		for p: Dictionary in Heap.hungry(sim, heap):
			Heap.feed(sim, heap, p)
	if here_count(sim, "workbench") == 0:
		return
	var asked := likes("follow") and r.randf() < 0.4 * busy and Guide.ideas(sim, t).any(func(i: Dictionary) -> bool: return i.id == "bench")
	if not asked and sim.seen("used:workbench") and r.randf() > 0.12 * busy:
		return
	var can := []
	for job: String in Workshop.jobs(sim):
		for of: String in Workshop.materials(sim, job):
			var id := Workshop.thing_of(job, of)
			if Workshop.has_enough(sim, job, of) and owned(id) < (1 if asked else 6 if job == "channel" else MOST_OF_ONE):
				can.append([job, of])
	if can.is_empty():
		return
	var what: Array = pick(can)
	sim.mark_seen("used:workbench")
	for item: Dictionary in Workshop.make(sim, what[0], {"of": what[1], "mark": pick(Workshop.MARKS), "paint": pick([""] + sim.state.bag.gifts.keys())}):
		place(sim, item.id, t, r, true)


## As in month_test, but what is put away to make room is never the ground, a wall or an edging: those have rules of their
## own about what stands on them, and are taken up by drawing.
func place(home: Sim, id: String, now: float, luck: RandomNumberGenerator, stored: bool) -> bool:
	for go in 1 if stored else 4:
		var stands: Array = home.state.home.items.filter(func(i: Dictionary) -> bool: return not Sites.is_site(i.id) and content.layer_of(i.id) in [Content.SOLID, Content.GROUND])
		if stands.size() <= (FULLEST if kind.has("fill") else 45):
			for look in 60:
				var tile := Vector2i(luck.randi_range(-1, 10), luck.randi_range(-13, 6)) if not Shell.is_second(home.state) else Vector2i(luck.randi_range(-8, 17), luck.randi_range(-20, 6))
				var turn := luck.randi_range(0, 3)
				if home.can_place(id, tile, turn) or MakeSpace.is_large(home, id) and MakeSpace.would_fit(home, id, tile, turn):
					if not stored and not home.make(id):
						return false
					MakeSpace.clear(home, id, tile, turn, now)
					return not home.place_stored(id, tile, turn, now).is_empty()
		if kind.has("fill"):
			return false
		var most := {}
		for item: Dictionary in stands:
			if item.id == Friends.PARCEL:  # Nobody can put one away before it is opened.
				continue
			if item.id in STAYS and here_count(home, item.id) <= (2 if item.id == "clay_nest" else 1):  # One to sleep in, one to lay in.
				continue
			if most.is_empty() or here_count(home, item.id) > here_count(home, most.id):
				most = item
		if most.is_empty() or here_count(home, most.id) < 2 and here_count(home, id) > 0:
			return false
		home.put_away(most)
	return false


func owned(id: String) -> int:
	return sim.stored_count(id) + here_count(sim, id)


func garden(busy: float) -> void:
	if likes("follow"):
		cross()
	var hoped: String = Hopes.COUNTED.get(Hopes.id_of(sim.state.hope), {}).get("grown", "")
	if likes("follow") and sim.state.bag.seeds.has(hoped):
		plant(sim, hoped, t, r)
	if sim.state.home.plants.size() >= BEDS and not kind.has("fill"):  # Nobody plants over the whole garden. They change something now and then.
		if r.randf() < 0.3:
			var spare: Array = sim.state.home.plants.filter(func(p: Dictionary) -> bool: return p.id != hoped)
			if not spare.is_empty():
				MakeSpace.lift_out(sim, pick(spare), t)
		return
	var seeds: Array = sim.state.bag.seeds.keys()
	seeds.sort_custom(func(a: String, b: String) -> bool: return grown_count(sim, a) < grown_count(sim, b))
	for id: String in seeds.slice(0, maxi(1, roundi(2.0 * busy))):
		if sim.state.bag.seeds.has(id):
			plant(sim, id, t, r)


## Two flowers side by side, for a new colour that is In mind, and then the seed that comes of them.
func cross() -> void:
	var said := Guide.ideas(sim, t).any(func(i: Dictionary) -> bool: return i.id == "cross")
	for id: String in Crosses.ALL:
		if not said and not Tasks.open(sim, words).any(func(task: Dictionary) -> bool: return task.id == "cross_" + id):
			continue
		var beds: Array = sim.state.home.plants.duplicate()
		if sim.state.bag.seeds.has(id):
			if grown_count(sim, id) == 0:
				if beds.size() >= BEDS and not kind.has("fill"):
					MakeSpace.lift_out(sim, beds[0], t)
				plant(sim, id, t, r)
			continue
		var of: Array = Crosses.ALL[id].of
		if beds.any(func(p: Dictionary) -> bool: return p.id == of[0] and beds.any(func(o: Dictionary) -> bool: return o.id == of[1] and Crosses._with(p, {Sim.tile_of(o): [o]}) == [id])):
			continue  # They stand together, and it takes a while.
		for p: Dictionary in beds:
			var other: String = of[1 - of.find(p.id)] if p.id in of else ""
			if other == "" or not sim.state.bag.seeds.has(other):
				continue
			for x in [-1, 0, 1]:
				for y in [-1, 0, 1]:
					if not sim.plant_seed(other, Sim.tile_of(p) + Vector2i(x, y), t).is_empty():
						return


func draw_ground() -> void:
	if not Groundwork.is_known(sim):
		return
	var level: String = pick(sim.state.home.terraces.filter(func(l: String) -> bool: return Content.TERRACE_RECTS.has(l)))
	var box: Rect2i = Content.rect_of(level).grow(1)
	var at := Vector2i(r.randi_range(box.position.x, box.end.x - 1), r.randi_range(box.position.y, box.end.y - 1))
	var what: String = pick(Groundwork.choices(sim) + [Groundwork.REMOVE])
	if r.randf() < 0.35:
		what = "wall_%s+%s" % [pick(House.WALLS), pick(House.ROOFS)]
	var steps := BuildUndo.new()
	var was := ledger()
	var looked := BuildUndo.look(sim)
	for i in 6:
		Groundwork.change(sim, what, at + Vector2i(i % 2, i / 2), t)
	House.settle(sim)
	steps.keep(sim, looked)
	if r.randf() < 0.2 and steps.can(sim):  # Not what they wanted after all.
		if not steps.back(sim).is_empty():
			same(was, ledger(), "a stroke of %s taken back" % what)
		return
	if what.begins_with("wall_") and r.randf() < 0.5:
		for i in 4:
			Groundwork.change(sim, what, House.up(at + Vector2i(i % 2, i / 2)), t)
	House.settle(sim)
	sim.tick(t)


## Into each house that has a room: something from the satchel, a find on a shelf, a dish on a table, and now and then
## something out again.
func indoors(busy: float) -> void:
	for house: Dictionary in sim.state.home.items.filter(func(i: Dictionary) -> bool: return Rooms.LEVELS.has(i.id)):
		if r.randf() > 0.5 * busy:
			continue
		var n := Rooms.number_of(sim, house)
		if n == 0:
			continue
		var had := ledger()
		Rooms.enter(sim, n)
		var level: String = sim.state.home.terraces[0]
		var packed: Array = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id not in Crabs.SHELLS)
		for go in mini(6 if kind.has("fill") else 2, packed.size()):
			var id: String = pick(packed).id
			for look in 30:
				if sim.stored_count(id) > 0 and not sim.place_stored(id, pick(sim.tiles_of(level)), r.randi() % 4, t).is_empty():
					break
		if r.randf() < 0.1 and not sim.state.home.items.is_empty() and not kind.has("fill"):
			sim.put_away(pick(sim.state.home.items))
		set_out()
		sim.tick(t)
		Rooms.leave(sim)
		still_there(had, "in a room", str(n), ["gift"])
	set_out()


## Finds, dishes and flowers where they can be looked at, and some of them back.
func set_out() -> void:
	for item: Dictionary in sim.state.home.items:
		if Shelf.room(item) > 0:
			if not sim.state.bag.keepsakes.is_empty() and r.randf() < 0.3:
				Shelf.put(sim, item, pick(sim.state.bag.keepsakes), r.randi() % Shelf.room(item))
			elif r.randf() < 0.05:
				Shelf.take(sim, item, 0)
		if item.id == "table":
			var bowls: Array = sim.state.kitchen.dishes.keys()
			if item.get("holds") != null:
				if r.randf() < 0.2:
					sim.take_held(item)
			elif not bowls.is_empty() and r.randf() < 0.3:
				sim.set_on(item, "dish", pick(bowls))
		if Holds.ROOM.has(item.id) and r.randf() < 0.3:
			var what: String = pick(Holds.KINDS[item.id])
			var can: Array = sim.state.kitchen.dishes.keys() if what == "dish" else sim.state.bag.gifts.keys()
			if not can.is_empty():
				Holds.put(sim, item, what, pick(can), t)


# --- What came of it ------------------------------------------------------------------------------------------------------


func pick(from: Array) -> Variant:
	return from[r.randi() % from.size()]


func shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var other: Variant = list[i]
		list[i] = list[j]
		list[j] = other


## Everything month_test counts, and what has come since.
func met_by(home: Sim, log: Dictionary) -> void:
	known(home, log)
	for id: String in Named.of(home):
		for chapter: String in Named.of(home)[id].told:
			log["chapter %s:%s" % [id, chapter]] = true
	for id: String in Wildlife.of(home).met_utc:
		log["wild " + id] = true
	for c: Dictionary in Kin.of(home).mine:
		if c.from == "born":
			log["born %d" % int(c.uid)] = true
		for job: String in c.can:
			log["job %d %s" % [int(c.uid), job]] = true
	for id: String in home.state.get("crosses", {}):
		if home.state.bag.seeds.has(id) or home.state.home.plants.any(func(p: Dictionary) -> bool: return p.id == id):
			log["cross " + id] = true
	for id: String in home.state.steps_seen:
		if id.begins_with("told:") or id.ends_with("_open") or id == "pool_low":
			log["seen " + id] = true


func timed(what: String, does: Callable) -> Variant:
	var from := Time.get_ticks_usec()
	var out: Variant = does.call()
	var ms := (Time.get_ticks_usec() - from) / 1000.0
	var so_far: Array = took.get_or_add(what, [0.0, 0.0, 0])
	took[what] = [maxf(so_far[0], ms), so_far[1] + ms, so_far[2] + 1]
	return out


## What something was made of is still the player's: taking it apart gives it back (core/layered.gd).
func _ledger_parts(item: Dictionary, add: Callable) -> void:
	for part: Dictionary in Layered.parts(item):
		if not Layered.is_loose(part):
			add.call("thing", part.id)
			_ledger_parts(part, add)
		else:
			add.call("gift" if part.id.begins_with(Layered.PICKED) else "bowl", Layered.bare(part))


## Everything that is the player's, wherever it is: {"sort what": how many}. What was drawn counts as what it hands back.
func ledger() -> Dictionary:
	var out := {}
	var add := func(sort: String, what: Variant, n := 1) -> void:
		var name := "%s %s" % [sort, what]
		out[name] = int(out.get(name, 0)) + n
	var lent: Variant = Calm.part(sim, "boathouse").get("bench")  # Stands in the boathouse from then on (core/ferry_house.gd).
	for item: Dictionary in Rooms.items(sim) + sim.state.bag.stored_items + ([lent] if lent is Dictionary else []):
		if Sites.is_site(item.id):  # What has gone into something half built comes back with it.
			for key: String in item.get("given", {}):
				add.call("stuff", key, int(item.given[key]))
		if Sites.is_site(item.id) or item.id in [Bond.SHELL, Friends.PARCEL] or item.id in Crabs.SHELLS:  # Used up, opened or grown into.
			continue
		if Groundwork.is_drawn(item):
			for part: Dictionary in [item.back, item.get("roof_back", {})]:
				for key: String in part:
					add.call("thing" if key.begins_with(Groundwork.THING) else "stuff", key.trim_prefix(Groundwork.THING), int(part[key]))
		elif item.id == Land.LAWN:
			add.call("thing", Land.BOARDS)
			add.call("thing", Land.SEED)
		else:
			add.call("thing", Hanging.of(item.id))  # The same on the wall and off it.
		_ledger_parts(item, add)
		for id: String in Shelf.shows(item):
			add.call("find", id)
		for held: Variant in [item.get("holds")] + Holds.on(item):
			if held != null and not held.has("done"):  # What was eaten at the table is gone, and only its plate is left.
				add.call({"keepsake": "find", "dish": "bowl", "gift": "gift", "thing": "thing"}[held.kind], held.id)
	for plant: Dictionary in Rooms.plants(sim) + sim.state.bag.get("potted", []):
		add.call("plant", plant.id)
	for id: String in sim.state.bag.keepsakes:
		add.call("find", id)
	for g: Dictionary in Wardrobe.items(sim):
		add.call("garment", "%s %d" % [g.id, int(g.uid)])
	for c: Dictionary in sim.crabs.mine():
		add.call("crab", int(c.uid))
	for c: Dictionary in Kin.mine(sim):
		add.call("friend", int(c.uid))
	for page: Dictionary in GuestBook.pages(sim):
		add.call("page", int(page.uid))
	for part: Array in [["stuff", sim.state.bag.materials], ["seed", sim.state.bag.seeds], ["gift", sim.state.bag.gifts], ["bowl", sim.state.get("kitchen", {}).get("dishes", {})]]:
		for id: String in part[1]:
			add.call(part[0], id, int(part[1][id]))
	return out


## Nothing has gone. `may_go` are the sorts that are used up by what was done meanwhile.
func still_there(had: Dictionary, how: String, when: String, may_go := []) -> void:
	var has := ledger()
	for name: String in had:
		if int(has.get(name, 0)) < int(had[name]) and name.get_slice(" ", 0) not in may_go:
			fault("lost %s: %s" % [how, name], when)


func same(had: Dictionary, has: Dictionary, how: String) -> void:
	for name: String in had.merged(has):
		if int(has.get(name, 0)) != int(had.get(name, 0)):
			fault("%s: %d of %s, and it was %d" % [how, int(has.get(name, 0)), name, int(had.get(name, 0))], "")


## At the end, a copy of the home is packed up to the last thing, and all of it is in the satchel.
func turn_out(when: String) -> void:
	var kept := sim.state
	sim.state = SaveFile.decode(SaveFile.encode(kept))
	for item: Dictionary in Rooms.items(sim):
		Refine.clear(sim, item)  # What lies in a saw or a kiln, made or not.
	for feeder: Dictionary in Workshop.feeders(sim):
		Workshop.collect(sim, feeder)  # And what guests have left in a feeder.
	for shell: Dictionary in sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Bond.SHELL):
		Bond.take(sim, shell)  # And what the giant crab left that morning, which nobody has opened.
	var had := ledger()
	for n: String in Rooms.all(sim).keys():
		Rooms.enter(sim, int(n))
		_pack_up()
		Rooms.leave(sim)
	_pack_up()
	for item: Dictionary in sim.state.home.items:
		fault("can't be packed away: %s" % item.id, when)
	same(had, ledger(), "packed up")
	sim.state = kept
	Land.forget()
	House.forget()
	Groundwork._known_of = []


func _pack_up() -> void:
	for plant: Dictionary in sim.state.home.plants.duplicate():
		MakeSpace.lift_out(sim, plant, t)
	for go in 40:  # What stands on something goes first, and boards from the outside in.
		var left: int = sim.state.home.items.size()
		for item: Dictionary in sim.state.home.items.duplicate():
			if sim.by_uid(int(item.uid)).is_empty():  # Gone with what lay under it.
				continue
			if Sites.is_site(item.id) or sim.content.layer_of(item.id) not in [Content.LAND, Content.SURFACE, Content.HOUSE]:
				sim.put_away(item)
			elif House.is_house(item):
				House.change(sim, House.REMOVE, Sim.tile_of(item), t)
			else:
				Groundwork.change(sim, Groundwork.REMOVE, Sim.tile_of(item), t)
		if sim.state.home.items.size() == left:
			return


## A sound home is one that Mend would leave exactly as it is.
func look_over(when: String) -> void:
	House.forget()
	for thing: Dictionary in Inner.astray(sim) + Hanging.astray(sim):  # As play/on_walls.gd does as soon as a wall is gone.
		sim.put_away(thing)
	House.forget()
	var text := SaveFile.encode(sim.state)
	var again := SaveFile.decode(text)
	if again.is_empty():
		fault("the save can't be read", when)
		return
	for line in Mend.home(again, content, t):
		fault("mended: " + line, when)
	for pocket: String in ["materials", "seeds", "gifts"]:
		for id: String in sim.state.bag[pocket]:
			if int(sim.state.bag[pocket][id]) < 0:
				fault("less than none of " + id, when)
	for line in ear.all():
		fault("error: " + line, when)


## Whether those with news are where In mind says, in this light.
func look_for(tasks: Array, light: String) -> void:
	var stop: String = sim.state.crab.place
	var out := sim.ashore
	for task: Dictionary in tasks:
		if not task.id.begins_with("news_") or task.steps.size() > 1 or Named.ready(sim, task.id.trim_prefix("news_"), t).is_empty():
			continue
		var id: String = task.id.trim_prefix("news_")
		var found := []
		for place: String in ["home"] + content.places.keys():
			if place != "home":
				sim.state.crab.place = content.landing_of(place)
			sim.ashore = place != "home"
			if id in about(place, light) :
				found.append(place)
			sim.state.crab.place = stop
		if task.place not in found:
			var how := "%s, %s: %s, but is at %s" % [id, Named.ready(sim, id, t).id, task.place, found]
			astray[how] = int(astray.get(how, 0)) + 1
	sim.ashore = out


func piles(day: int) -> Dictionary:
	var bag: Dictionary = sim.state.bag
	var count := func(from: Dictionary) -> int: return from.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)
	return {"day": day, "materials": bag.materials.duplicate(), "picked": count.call(bag.gifts), "seeds": count.call(bag.seeds), "stored": bag.stored_items.size(), "bowls": count.call(sim.state.kitchen.dishes),
		"things": sim.state.home.items.size(), "plants": sim.state.home.plants.size(), "potted": bag.potted.size(), "in_fields": sim.state.fields.at.values().map(func(f: Dictionary) -> int: return f.beds.size()), "crabs": sim.crabs.mine().size(), "events": sim.state.events.size(),
		"rooms": Rooms.all(sim).values().map(func(one: Dictionary) -> int: return one.items.size()), "land": Land.map(sim).size(), "squares_of_house": House.map(sim).size(),
		"packed_kb": SaveFile.encode(sim.state).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP).size() / 1024,
		"in_mind": Tasks.open(sim, words).size(), "new_patterns": Patterns.fresh(sim).size(), "save_kb": SaveFile.encode(sim.state).length() / 1024,
		"biggest": biggest()}


## The three largest parts of the save, for when it grows.
func biggest() -> Array:
	var sizes := {}
	for part: String in sim.state:
		sizes[part] = JSON.stringify(sim.state[part]).length() / 1024
	var order := sizes.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return sizes[a] > sizes[b])
	return order.slice(0, 3).map(func(p: String) -> String: return "%s %d" % [p, sizes[p]])


## What this home has never met, of what there is.
func never(log: Dictionary) -> Dictionary:
	var all := {"dish": Kitchen.dishes().keys(), "crab": sim.crabs.kinds.keys(), "wild": Wildlife.all().keys(), "tide": Tides.all().keys(), "wonder": content.wonders.keys(),
		"favour": Favours.all().keys(), "story": Folk.moments().keys() + Folk.rides().keys(), "cup": Cups.all().keys(), "clothes": Wardrobe.garments().keys(), "place": content.places.keys(),
		"thing": content.objects.keys().filter(func(id: String) -> bool: return not Sites.is_site(id)), "chapter": Deeds._chapters(), "plant": []}
	var out := {}
	for what: String in all:
		var left: Array = all[what].filter(func(id: String) -> bool: return not log.has("%s %s" % [what, id]))
		if not left.is_empty():
			out[what] = left
	return out


## How far each of the named has come, and what the next chapter waits for.
func story() -> Dictionary:
	var out := {}
	for id: String in Named.all():
		var c := Named.chapters(id).filter(func(one: Dictionary) -> bool: return not Named.is_told(sim, id, one.id) and not one.get("aside", false))
		if not c.is_empty():
			var short: Array = c[0].get("after", []).filter(func(w: Dictionary) -> bool: return not Deeds.holds(sim, w))
			out[id] = "%d of %d, %s waits for %s" % [Named.step(sim, id), Named.chapters(id).size(), c[0].id, short if not short.is_empty() else ["to be visited, or a night"]]
	return out


func sum_up(name: String, homes: Array) -> void:
	print("\n== took, in ms, at most and usually: %s" % [took.keys().map(func(k: String) -> String: return "%s %.1f %.1f" % [k, took[k][0], took[k][1] / took[k][2]])])
	print("== %s: %d homes, %s visits" % [name, homes.size(), homes.map(func(h: Dictionary) -> int: return h.visits)])
	var most: int = homes.map(func(h: Dictionary) -> int: return h.weeks.size()).max()
	var share := []
	var amount := []
	for i in most:
		var some := homes.filter(func(h: Dictionary) -> bool: return i < h.weeks.size())
		share.append(roundi(mean(some.map(func(h: Dictionary) -> float: return h.weeks[i][0]))))
		amount.append(roundi(mean(some.map(func(h: Dictionary) -> float: return h.weeks[i][1]))))
	print("  visits in ten with something new, for each ten: %s" % [share])
	print("  new things in each ten visits: %s" % [amount])
	print("  longest without anything new: %s visits" % [homes.map(func(h: Dictionary) -> int: return h.gap)])
	print("  had news and couldn't be found, by visits: %s" % [homes.map(func(h: Dictionary) -> Dictionary: return h.hidden)])
	print("  young ones, by visits: %s" % [homes.map(func(h: Dictionary) -> Dictionary: return h.brood)])
	print("  not where In mind says, by visits: %s" % [homes.map(func(h: Dictionary) -> Dictionary: return h.astray)])
	print("  top line in the last third: %s" % [tally(homes, "late_tops")])
	var stood := {}
	for h: Dictionary in homes:
		for id: String in h.stood:
			stood[id] = [int(stood.get(id, [0])[0]) + 1, h.stood[id]]
	print("  In mind, no step forward in %d visits: %s" % [LONG_OPEN, stood])
	print("  parts of the game that opened, and on which day: %s" % [homes.map(func(h: Dictionary) -> Dictionary: return h.parts)])
	print("  rows in finished pieces, rows of wool left, and the day each pattern or yarn opened: %s" % [homes.map(func(h: Dictionary) -> Array: return h.knitted)])
	print("  the rack, the deck, the shop, the shell and the hill: %s" % [homes.map(func(h: Dictionary) -> Dictionary: return h.far)])
	print("  open at the end: %s" % [homes.map(func(h: Dictionary) -> int: return h.open.size())])
	var never := {}
	for h: Dictionary in homes:
		for what: String in h.never:
			for id: String in h.never[what]:
				never.get_or_add(what, {})[id] = int(never.get(what, {}).get(id, 0)) + 1
	for what: String in never:
		var nobody: Array = never[what].keys().filter(func(id: String) -> bool: return never[what][id] == homes.size())
		if not nobody.is_empty():
			print("  no home met these, %s: %s" % [what, ", ".join(nobody)])
	print("  the story, first home: %s" % [homes[0].story])
	print("  what it held, first home: %s" % [homes[0].piles[0]])
	print("                            %s" % [homes[0].piles[-1]])


func tally(homes: Array, part: String) -> String:
	var sum := {}
	for h: Dictionary in homes:
		for id: String in h[part]:
			sum[id] = int(sum.get(id, 0)) + int(h[part][id])
	var order := sum.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return sum[a] > sum[b])
	return ", ".join(order.slice(0, 8).map(func(id: String) -> String: return "%s %d" % [id, sum[id]]))
