extends SceneTree
## The rules of the animals with a name, played with three made-up ones: how a story goes on, what a choice does, who turns
## up next, who can be talked to, what they think of each other and of the player, and that a save keeps it. Then whether what is written in data/neighbours.json can be used.

const DAY := 86400.0
const T0 := 1782000000.0

var content := Content.new()
var fails := 0


func check(name: String, ok: bool) -> void:
	print(("  ok  " if ok else "  FAIL  ") + name)
	fails += int(not ok)


func _initialize() -> void:
	Story.switch(false)  # Nights go by, and nobody does by hand what the story asks for. With it: story_test.gd.
	written()
	rules()
	one_after_another()
	island()
	in_mind()
	passing_lines()
	in_turn()
	what_is_there_stays()
	the_night_lasts_till_morning()
	told_as_it_is()
	whole_story()
	print("all good" if fails == 0 else "%d failed" % fails)
	quit(fails)


func written() -> void:
	var wrong := Named.fault(content) + Ties.fault(content)
	check("everything written for them can be used %s" % wrong, wrong == "")
	var long := 0
	for id: String in Named.all():
		for c: Dictionary in Named.chapters(id):
			var said: Array = c.get("says", [])
			# Two that differ only in what they wait for are never both said.
			long = maxi(long, said.size() - said.filter(func(l: Variant) -> bool: return l is Dictionary).size() / 2)
	check("nobody says more than four things in a row", long <= 4)


func rules() -> void:
	var real := Named._data
	var story := func(turn: int) -> Dictionary: return {"name": "Somebody", "turn": turn, "at": "long_sand", "chapters": [
		{"id": "met", "says": ["Hello."]},
		{"id": "wants", "says": ["I want a thing.", {"after": [{"been": "washing_cove"}], "say": "You've been to the cove."}]},
		{"id": "asks", "nights": 2, "after": [{"been": "river_mouth"}], "says": ["Which?"], "at": "home",
			"choice": {"id": "home", "ask": "Here or there?", "options": [{"id": "here", "label": "Here"}, {"id": "there", "label": "There"}]}},
		{"id": "after", "after": [{"chose": "a:home", "is": "there"}], "says": ["There it is."]}]}
	Named._data = {"neighbours": {"c": story.call(3), "a": story.call(1), "b": story.call(2), "d": story.call(4), "own": {"name": "Own way", "chapters": [{"id": "met"}]}}}
	var sim := Sim.new(content, 7)
	sim.start_new(T0)
	check("nobody is known in a new home", not Named.is_met(sim, "a") and Named.arriving(sim, T0) == "a")
	check("a story can't start itself further on", Named.tell(sim, "a", T0) and Named.step(sim, "a") == 1)
	check("nobody else turns up before the first has said what they want", Named.arriving(sim, T0) == "" and Named.arriving(sim, T0 + 5 * DAY) == "")
	check("the next chapter needs no night", Named.ready(sim, "a", T0 + 60).get("id", "") == "wants")
	check("and a clock turned back changes nothing", Named.ready(sim, "a", T0 - 9 * DAY).get("id", "") == "wants" and Named.step(sim, "a") == 1)
	var now := T0 + 40 * DAY
	check("it waits however long somebody is away", Named.ready(sim, "a", now).id == "wants")
	check("a line that doesn't fit this home isn't said", ",".join(Named.lines(sim, Named.ready(sim, "a", now))) == "I want a thing.")
	Named.tell(sim, "a", now)
	check("then there is room for the next at once", Named.arriving(sim, now) == "b")
	Named._data.neighbours.b.at = "river_mouth"
	check("somebody waiting in one place keeps nobody away in another", Named.arriving(sim, now, "river_mouth") == "b" and Named.arriving(sim, now, "long_sand") == "c")
	check("time alone isn't enough", Named.ready(sim, "a", now + 9 * DAY).is_empty())
	sim.state.places.river_mouth = {"visits": 1, "last_utc": now}
	check("with the thing done, one that says how many nights it takes still takes them", sim.been_to("river_mouth") and Named.ready(sim, "a", now + DAY).is_empty() and Named.ready(sim, "a", now + 2 * DAY).id == "asks")
	now += 2 * DAY
	check("a choice waits for an answer", not Named.tell(sim, "a", now) and not Named.tell(sim, "a", now, "nowhere") and Named.step(sim, "a") == 2)
	check("an answer is kept, and they move", Named.tell(sim, "a", now, "there") and Named.chosen(sim, "a", "home") == "there" and Named.place_of(sim, "a") == "home")
	check("others can wait for how far it is, and for the answer", Deeds.met(sim, [{"neighbour": "a", "n": 3}, {"chose": "a:home", "is": "there"}]) and not Deeds.met(sim, [{"neighbour": "a", "n": 4}]) and not Deeds.met(sim, [{"chose": "a:home", "is": "here"}]) and not Deeds.met(sim, [{"chose": "b:home"}]))
	var days := int(sim.state.neighbours.a.days)
	for i in 5:
		Named.share(sim, "a", now + i)
	Named.share(sim, "b", now)
	check("a day counts once, and not with a stranger", int(sim.state.neighbours.a.days) == days and not sim.state.neighbours.has("b"))
	for id: String in ["b", "c"]:
		Named.tell(sim, id, now)
		Named.tell(sim, id, now)
	check("three with something to tell are enough", Named.arriving(sim, now + 9 * DAY) == "")
	Named.tell(sim, "a", now + DAY)
	check("once one has been heard there is room again", Named.is_over(sim, "a") and Named.ready(sim, "a", now + 9 * DAY).is_empty() and Named.arriving(sim, now + 9 * DAY) == "d")
	check("somebody without a turn never takes one", "own" not in Named.in_turn() and Named.tell(sim, "own", now))
	var again := Sim.new(content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), now + 60)
	check("all of it is kept in a save", again.state.neighbours.hash() == sim.state.neighbours.hash() or Named.step(again, "a") == 4 and Named.chosen(again, "a", "home") == "there")
	again.state.neighbours.a = {"told": {"met": T0, "wants": T0}, "later": "kept"}
	again.state.neighbours.b = 5
	Named.ensure(again)
	check("a damaged one is mended, and what a later game wrote stays", Named.step(again, "a") == 2 and again.state.neighbours.a.choice == {} and again.state.neighbours.a.later == "kept" and not Named.is_met(again, "b"))
	again.state.erase("neighbours")
	check("a home from before any of them has met nobody", Named.arriving(again, now) == "a")
	Named._data = real
	var early := Sim.new(content, 7)
	early.start_new(T0)
	for place: String in ["green_pool", "river_mouth", "long_sand"]:
		early.state.places.get_or_add(place, {}).visits = 1
	Scenes.saw(early, "ls_chair")
	Named.tell(early, "doris", T0)
	check("one who was brought in early keeps nobody out", Named.is_met(early, "doris") and Named.arriving(early, T0) != "")


## Whoever has time hears one after another. What says how long it takes does, and something sad waits until there has been enough
## else to hear, or a night.
func one_after_another() -> void:
	var real := Named._data
	Named._data = {"neighbours": {"hen": {"name": "Hen", "at": "green_pool", "chapters": [{"id": "one", "says": ["1"]}, {"id": "two", "says": ["2"]}, {"id": "three", "says": ["3"]},
		{"id": "four", "nights": 1, "says": ["4"]}, {"id": "five", "tender": "Now?", "says": ["5"]}, {"id": "six", "tender": "Now?", "says": ["6"]}, {"id": "seven", "tender": "Now?", "says": ["7"]}]},
		"cow": {"name": "Cow", "at": "green_pool", "chapters": range(12).map(func(i: int) -> Dictionary: return {"id": str(i), "says": ["Moo."]})}}, "ties": {}}
	var sim := Sim.new(content, 7)
	sim.start_new(T0)
	var told := func(now: float) -> int:
		var n := 0
		while Named.tell(sim, "hen", now):
			n += 1
		return n
	check("three on the day they are met, and then one that takes a night", told.call(T0) == 3)
	check("the next day that one, and the first sad one, and not the second", told.call(T0 + DAY) == 2 and Named.is_told(sim, "hen", "five"))
	for i in Named.LIGHTER:
		check("not after %d other things" % i, told.call(T0 + DAY + 60.0 * (i + 1)) == 0)
		Named.tell(sim, "cow", T0 + DAY + 60.0 * (i + 1))
	check("and after %d of them, yes" % Named.LIGHTER, told.call(T0 + DAY + 3600.0) == 1 and Named.is_told(sim, "hen", "six"))
	check("or after a night", told.call(T0 + 2 * DAY) == 1)
	Named._data = real


## Three who know each other. "goose" is part of the scenery until the player has been seen helping "hen".
func island() -> void:
	var real := Named._data
	Named._data = {"neighbours": {
		"hen": {"name": "Hen", "at": "green_pool", "lines": ["Any day.", {"after": [{"heard": "duck:hello"}], "say": "I heard you met the duck."}], "chapters": [
			{"id": "late", "after": [{"been": "green_pool"}], "says": ["Sorry."]},
			{"id": "aside", "aside": true, "after": [{"been": "sounding_caves"}], "says": ["Did it echo?"]},
			{"id": "better", "nights": 3, "says": ["Here is the egg."]}]},
		"duck": {"name": "Duck", "at": "long_sand", "chapters": [{"id": "hello", "says": ["Hello."]},
			{"id": "peace", "after": [{"tie": "goose_duck:speaking"}], "with": ["goose"], "says": ["goose: Evening.", "Evening."], "choice": {"id": "where", "ask": "Where?", "options": [
				{"id": "in", "label": "In", "at": {"goose": "home", "duck": "home"}}, {"id": "out", "label": "Out"}]}}]},
		"goose": {"name": "Goose", "at": "river_mouth", "before": ["~ It looks the other way."],
			"views": [{"id": "doubtful", "keeps": 6}, {"id": "unsure", "after": [{"heard": "hen:late"}], "keeps": 3}, {"id": "easy", "after": [{"neighbour": "goose", "n": 2}], "keeps": 0}],
			"chapters": [{"id": "met", "after": [{"heard": "hen:late"}], "says": ["You waited for her."]}, {"id": "tired", "tender": "It's a long one.", "says": ["I'm tired of it."]}]}},
		"ties": {"goose_duck": {"between": ["goose", "duck"], "stages": [{"id": "not_speaking"}, {"id": "speaking", "after": [{"chapter": "goose:tired"}]}]}}}
	check("a made-up island can be used", Named.fault(content) + Ties.fault(content) == "")
	var sim := Sim.new(content, 7)
	sim.start_new(T0)
	sim.state.places.erase("green_pool")
	var at := func(when: float) -> float:
		sim.state.last_seen_utc = when
		return when
	check("one who won't talk yet can be told from one who will, and from nobody", Named.manner(sim, "goose", T0) == "not_yet" and Named.manner(sim, "duck", T0) == "news" and Named.manner(sim, "hen", T0) == "")
	check("a first impression is there from the start", Ties.view(sim, "goose").id == "doubtful" and Ties.view(sim, "hen").is_empty() and Ties.tie(sim, "goose_duck").id == "not_speaking")
	sim.state.places.green_pool = {"visits": 1, "last_utc": T0}
	Named.tell(sim, "hen", at.call(T0))
	var now: float = at.call(T0 + 60.0)
	check("word gets round at once, and somebody thinks again and will talk", Ties.view(sim, "goose").id == "unsure" and Named.manner(sim, "goose", now) == "news" and Deeds.met(sim, [{"view": "goose:doubtful"}, {"view": "goose:unsure"}]) and not Deeds.met(sim, [{"view": "goose:easy"}]))
	check("something on the side holds nobody up", Named.ready(sim, "hen", now).is_empty() and Named.ready(sim, "hen", T0 + 4 * DAY).id == "better")
	check("on a day with no news there is still a word", Named.manner(sim, "hen", now) == "talks" and Named.small_talk(sim, "hen") == "Any day.")
	Named.heard(sim, "hen", "Any day.")
	Named.tell(sim, "duck", now)
	check("one of them hears about another, and says so", Named.small_talk(sim, "hen") == "I heard you met the duck.")
	Named.tell(sim, "goose", now)
	now = at.call(now + 5 * DAY)
	check("what two of them do waits until they get on", Named.ready(sim, "duck", now).is_empty())
	Named.tell(sim, "goose", now)
	check("and comes once they do", Ties.tie(sim, "goose_duck").id == "speaking" and Ties.view(sim, "goose").id == "easy" and Named.ready(sim, "duck", now).id == "peace")
	Named.tell(sim, "duck", now, "in")
	check("one answer can move them both", Named.place_of(sim, "duck") == "home" and Named.place_of(sim, "goose") == "home")
	sim.state.places.sounding_caves = {"visits": 1, "last_utc": now}
	Named.tell(sim, "hen", now)
	check("the side story still comes later, and ends nothing", Named.is_told(sim, "hen", "aside") and not Named.is_over(sim, "hen"))
	check("who knows whom", Ties.circle("duck") == {"goose": "goose_duck"} and Ties.circle("hen").is_empty())
	Named._data.ties.goose_duck.stages[1].after = [{"worn": "yellow_coat"}]
	check("nobody can think less of anyone for something put away", Ties.fault(content) != "")
	Named._data = real


## What the page "In mind" says of them.
func in_mind() -> void:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
	var sim := Sim.new(content, 7)
	sim.start_new(T0)
	sim.state.places.green_pool = {"spots": [], "visits": 1, "refills_utc": 0.0, "last_utc": T0}
	var ids := func() -> Array: return Tasks.open(sim, words).map(func(t: Dictionary) -> String: return t.id)
	check("nobody is on the page before they have been met", not ids.call().any(func(id: String) -> bool: return id.begins_with("news_") or id.begins_with("do_")))
	Named.tell(sim, "walter", T0)
	sim.state.last_seen_utc = T0 + DAY
	check("what somebody waits for is on it", "do_walter_bath" in ids.call() and "news_walter" not in ids.call())
	Named.do(sim, "walter", "warm", T0 + DAY)
	check("and once it is done, that they have something to say", "news_walter" in ids.call() and "do_walter_bath" not in ids.call())
	Named.tell(sim, "walter", T0 + DAY)
	check("until it has been heard", "news_walter" not in ids.call())
	sim.state.neighbours.agnes = Named.NEW.duplicate(true)
	sim.state.neighbours.agnes.told.met = T0
	var agnes := Tasks.open(sim, words).filter(func(t: Dictionary) -> bool: return t.id == "news_agnes")
	check("somebody who only comes at night says so by day", agnes.size() == 1 and agnes[0].note != "" and not sim.by_night)
	# Somebody spoken of, who hasn't been met. Not before, and not in a place nobody has been to.
	sim.state.places.sounding_caves = {"spots": [], "visits": 1, "refills_utc": 0.0, "last_utc": T0}
	check("whoever Walter hears singing can be looked for", Named.is_told(sim, "walter", "bath") and "find_pearl" in ids.call())
	sim.state.places.erase("sounding_caves")
	check("but not somewhere nobody has been", "find_pearl" not in ids.call())
	sim.state.places.sounding_caves = {"spots": [], "visits": 1, "refills_utc": 0.0, "last_utc": T0}
	Named.tell(sim, "pearl", T0 + DAY)
	check("and not once she has been met", "find_pearl" not in ids.call())
	on_ice(sim, words)


## What waits out on the iceberg is on the page too, with how to have it come in, for as long as it takes.
func on_ice(sim: Sim, words: Dictionary) -> void:
	var task := func(id: String) -> Dictionary:
		return Tasks.open(sim, words).filter(func(t: Dictionary) -> bool: return t.id == id).reduce(func(_a: Variant, t: Dictionary) -> Dictionary: return t, {})
	var told := func(id: String, until: String) -> void:
		sim.state.neighbours[id] = Named.NEW.duplicate(true)
		for c: Dictionary in Named.chapters(id):
			sim.state.neighbours[id].told[c.id] = T0 - 9.0 * DAY
			if c.id == until:
				return
	Berg.ensure(sim)
	sim.state.berg.place = null
	told.call("norris", "presents")
	var goes: Dictionary = task.call("do_norris_ice")
	check("taking him over is on the page, with the flag first", goes.get("place") == Berg.STOP and goes.steps.size() == 2 and not goes.steps[0].done)
	Berg.ask(sim)
	check("the flag is ticked once it is up", task.call("do_norris_ice").steps[0].done)
	Berg.arrive(sim, T0, "long_sand")
	check("and with the ice in there is only going there", task.call("do_norris_ice").steps.size() == 1 and task.call("do_norris_ice").place == "long_sand")
	check("nobody is said to be on it before anybody knows", task.call("news_ingrid").is_empty())
	sim.state.berg.place = null
	told.call("norris", "told")
	check("whoever spoke on the ice is known from then on", Named.is_known(sim, "ingrid") and not Named.is_met(sim, "ingrid"))
	check("so nobody waits for her without knowing it", task.call("do_norris_ice").is_empty() and task.call("news_ingrid").get("place") == Berg.STOP)
	told.call("ingrid", "thursday")
	check("until she has told it all", task.call("news_ingrid").is_empty())


## Lines that are only true for a while: who says what, how far things have come when it is true, and when it no longer is.
## A line that was new after months of the others was the least heard, so Tuck said it nineteen days running, and the people did
## the same.
func in_turn() -> void:
	var sim := Sim.new(content, 7)
	sim.start_new(T0)
	sim.state.last_seen_utc = T0
	var tell := func(which: String) -> void:
		Named._kept(sim, which.get_slice(":", 0)).told[which.get_slice(":", 1)] = T0 - DAY
	tell.call("tuck:met")
	var most_in_a_row := func(times: int, next: Callable) -> int:
		var last := ""
		var row := 0
		var most := 0
		for i in times:
			var line: String = next.call()
			row = row + 1 if line == last else 1
			most = maxi(most, row)
			last = line
		return most
	var tuck := func() -> String:
		var line := Named.small_talk(sim, "tuck")
		Named.heard(sim, "tuck", line)
		return line
	check("Tuck's lines take turns", most_in_a_row.call(60, tuck) == 1)
	var before: Array = Named.of(sim).tuck.said.keys()
	tell.call("pim:place")
	tell.call("agnes:after")
	var next: String = tuck.call()
	check("what is new comes first", Named._key(next) not in before)
	check("and then takes its turn too", most_in_a_row.call(60, tuck) == 1)
	sim.state.people.baker = {"talks": 1}
	var hetty := func() -> String:
		Folk.of(sim).today = {}
		var line := Folk._line_for(sim, "baker", ["cove"])
		Folk.heard(sim, "baker", {"kind": "line", "id": Folk._name("baker", line), "level": Folk._level(sim, "baker", ["cove"], line)}, T0)
		return str(line.say)
	most_in_a_row.call(80, hetty)
	Favours.of(sim).told.m_dominoes = T0 - DAY
	Favours.of(sim).told.m_chairs_two = T0 - DAY
	check("nor does Hetty say one thing over and over", most_in_a_row.call(60, hetty) == 1)


func passing_lines() -> void:
	var sim := Sim.new(content, 7)
	sim.start_new(T0)
	sim.state.last_seen_utc = T0
	var said := func(who: String, start: String) -> bool:
		var found: Array = (Named.about(who).lines if Named.all().has(who) else Folk._data.lines[who]).filter(func(l: Variant) -> bool: return str(l.say if l is Dictionary else l).begins_with(start))
		return found.size() == 1 and (not found[0] is Dictionary or Deeds.met(sim, found[0].after))
	var tell := func(which: String) -> void:
		Named._kept(sim, which.get_slice(":", 0)).told[which.get_slice(":", 1)] = T0 - DAY
	check("Walter says he is in while he is", said.call("walter", "Button's bothering me"))
	tell.call("sid:rude")
	check("Pim, Bo and Walter have a view of the gull", said.call("bo", "The gull says the big one's") and said.call("walter", "Sid? He's only shy"))
	tell.call("sid:leaf")
	check("and of the leaf", said.call("pim", "Somebody said you took"))
	tell.call("sid:stops")
	check("until he makes it good", not said.call("bo", "The gull says the big one's") and not said.call("walter", "Sid? He's only shy") and not said.call("pim", "Somebody said you took"))
	Named.of(sim).erase("sid")
	tell.call("walter:voice")
	check("not while he is at the caves", not said.call("walter", "Button's bothering me") and not said.call("walter", "I don't prune"))
	Named._kept(sim, "walter").choice.home = "crab"
	check("nor from up here", not said.call("walter", "Button's bothering me"))
	Named._kept(sim, "walter").choice.home = "bath_house"
	check("and again once he lives there", said.call("walter", "Button's bothering me"))
	sim.state.neighbours.walter = Named.NEW.duplicate(true)
	var bath := func() -> Array:
		var all: Array = Named.chapters("button").filter(func(c: Dictionary) -> bool: return c.id in ["sits", "up"]).map(func(c: Dictionary) -> String: return " ".join(Named.lines(sim, c)))
		return all.map(func(l: String) -> bool: return "let me have the warm end" in l and "every night" in l or "Walter's teaching" in l)
	check("Button shares the bath while Walter is in it", bath.call() == [true, true])
	tell.call("pearl:brings")
	check("not once he has gone to the caves", bath.call() == [false, false] and Named.lines(sim, Named.chapters("button").filter(func(c: Dictionary) -> bool: return c.id == "sits")[0]).size() == 2)
	Named._kept(sim, "walter").choice.home = "bath_house"
	check("and again once he lives there", bath.call() == [true, true])
	tell.call("button:splint")
	check("Norris looks in on Button", said.call("norris", "I walked past that Button's"))
	tell.call("button:up")
	check("until Button is up", not said.call("norris", "I walked past that Button's"))
	sim.state.choices.c_lamp = "dark"
	check("Bartle waits for the ferry", said.call("bartle", "I might come and sit up"))
	Favours.of(sim).told.r_bartle = T0 - DAY
	check("until it has taken him home", not said.call("bartle", "I might come and sit up"))
	tell.call("norris:low")
	check("and tells nobody about waving before the player knows of it", not said.call("bartle", "I had a word with that Norris"))
	Favours.of(sim).told.r_dot = T0 - DAY
	check("Mabel hasn't heard that Cyril liked it up here before he has been", not said.call("choir_high", "I can see why he liked it"))
	check("nor has Dot a round before there is anybody to go to", not said.call("postie", "I've a round now. It goes"))
	for id: String in ["r_low", "r_high", "r_maud"]:
		Favours.of(sim).told[id] = T0 - DAY
	check("and then they say so", said.call("choir_high", "I can see why he liked it") and said.call("postie", "I've a round now. It goes"))
	check("Nell points at a window only where it is", Folk._data.lines.nell.any(func(l: Variant) -> bool: return l is Dictionary and str(l.say).begins_with("That's the baker's window") and l.get("where", "") == "cove"))
	Tides.of(sim).letters = 5
	check("Dot asks who P. is", Deeds.met(sim, Folk.moments().m_no_address.after))
	sim.state.people.p = {"talks": 1}
	check("until P. has been", not Deeds.met(sim, Folk.moments().m_no_address.after))
	var chapter := func(who: String, id: String) -> Dictionary: return Named.chapters(who).filter(func(c: Dictionary) -> bool: return c.id == id)[0]
	Named._kept(sim, "monty").told.rope = T0 - DAY
	for i in Ways.PULLS:
		Named.do(sim, "monty", "rope", T0)
	check("Monty hasn't seen anybody ride who only pulled", not Deeds.met(sim, chapter.call("monty", "rope_over").after))
	sim.mark_seen("through_rope")
	check("and has once they did", Deeds.met(sim, chapter.call("monty", "rope_over").after))


## A home in which each has heard all of these up to the one named, twenty days ago. Those left out haven't been met.
func _heard(upto: Dictionary, hour := 12.0) -> Sim:
	var sim := Sim.new(content, 7)
	sim.start_new(T0 - 90 * DAY)
	sim.state.last_seen_utc = (floorf((T0 + GameClock.zone()) / DAY)) * DAY - GameClock.zone() + hour * 3600.0
	sim.by_night = hour > 20.0
	for who: String in upto:
		for c: Dictionary in Named.chapters(who):
			if c.id == upto[who]:
				break
			Named._kept(sim, who).told[c.id] = float(sim.state.last_seen_utc) - 20 * DAY
	return sim


## What can be seen before it is told is still there when somebody else has told something sad that day.
func what_is_there_stays() -> void:
	var was := Story.on
	Story.switch(false)  # With it what can be seen follows what was done by hand.
	for each: Array in [
			[{"button": "fall", "monty": "stage_down"}, 12.0, func(sim: Sim) -> bool: return PoolDays.here(sim, PoolDays.POOL, "day").button.act == "lie"],
			[{"button": "sits", "monty": "stage_down"}, 12.0, func(sim: Sim) -> bool: return PoolStage.state(sim) == "down"],
			[{"doris": "sorry", "sid": "stops"}, 12.0, Hoard.is_stopping],
			[{"agnes": "night", "sid": "brother", "doris": ""}, 22.0, StrandNight.is_on],
			[{"walter": "voice", "pearl": "home"}, 12.0, func(sim: Sim) -> bool: return PoolDays.here(sim, PoolDays.CAVES, "day").has("walter")],
			[{"walter": "little", "pearl": "home"}, 12.0, func(sim: Sim) -> bool: return PoolDays.young(sim, PoolDays.POOL) == "asleep"]]:
		var sim := _heard(each[0].merged({"norris": "told"}), each[1])
		if each[0].get("walter", "") == "little":
			sim.state.neighbours.walter.at = PoolDays.POOL
		var before: bool = each[2].call(sim)
		sim.state.neighbours.norris.told.low = float(sim.state.last_seen_utc)
		check("%s: it is there before and after somebody else's sad story" % [each[0]], before and Named.was_tender(sim, sim.state.last_seen_utc) and each[2].call(sim))
	Story.switch(was)


## What is told of the night before waits until that night is over, and midnight isn't the end of it.
func the_night_lasts_till_morning() -> void:
	var sim := _heard({"agnes": "night", "sid": "brother", "doris": ""}, 22.0)
	for who: String in ["walter", "pearl"]:
		Named._kept(sim, who).told.assign({"met": T0 - 60 * DAY, "voice": T0 - 60 * DAY})
		sim.state.neighbours[who].at = PoolDays.HOME
	sim.state.crab.place = "river_mouth"
	check("whoever lives on the crab is in the garden", PoolDays.here(sim, PoolDays.HOME, "dusk").has_all(["walter", "pearl"]))
	sim.state.crab.place = "long_sand"
	check("and not there too when they stand on the sand below", PoolDays.here(sim, PoolDays.HOME, "dusk").is_empty() and StrandNight.here(sim, "long_sand", "dusk").has_all(["walter", "pearl"]))
	var at := float(sim.state.last_seen_utc)
	while TurtleNights.is_hers(sim, TurtleNights.night_of(at)):
		sim.state.save_id = str(sim.state.save_id) + "x"
	var heard := Named.ready(sim, "agnes", at)
	sim.by_night = false
	var kept: Dictionary = sim.state.neighbours.duplicate(true)
	check("what was begun in the dark counts, though it has got light", Named.tell(sim, "agnes", at, "", heard) and Named.is_told(sim, "agnes", "night") and not Named.tell(sim, "agnes", at, "", heard))
	sim.state.neighbours = kept
	sim.by_night = true
	var agnes: GDScript = load("res://world/neighbours/agnes.gd")
	check("she and the others come by the clock, also with the light set to day", agnes.here(sim, "long_sand", "day").has("agnes") and StrandNight.here(sim, "long_sand", "day").has("sid"))
	sim.by_night = false
	check("and not at noon", agnes.here(sim, "long_sand", "day").is_empty() and StrandNight.here(sim, "long_sand", "day").is_empty())
	sim.by_night = true
	check("she has the night to tell of", TurtleNights.is_here(sim, at) and Named.tell(sim, "agnes", at))
	check("and stays once she has, also on a night that isn't one of hers", TurtleNights.is_here(sim, at + 60.0))
	sim.by_night = false
	check("her tracks are there in the morning, and not the next", TurtleNights.has_tracks(sim, at + 11.0 * 3600) and not TurtleNights.has_tracks(sim, at + 35.0 * 3600))
	sim.by_night = true
	check("after midnight it is still that night", StrandNight.is_on(sim) and Named.ready(sim, "agnes", at + 2.1 * 3600).is_empty())
	check("and the next evening it is over", Named.ready(sim, "agnes", at + 20.0 * 3600).get("id", "") == "after")
	sim.state.neighbours.agnes.told.night = at + 3.0 * 3600
	check("also if it was heard in the small hours", Named.ready(sim, "agnes", at + 20.0 * 3600).get("id", "") == "after")


## What somebody speaks of as already so can be seen when they do.
func told_as_it_is() -> void:
	var sim := _heard({"sid": "leaf", "monty": "opening"})
	check("the leaf is gone from the seat and lies in the row", PoolDays.next(sim, "sid") == "leaf" and "leaf" in Hoard.row(sim) and PoolStage.seat(sim) == "empty")
	sim = _heard({"sid": "leaf", "monty": "told"})
	check("and not before its time", "leaf" not in Hoard.row(sim) and PoolStage.seat(sim) == "leaf")
	for each: Array in [["len", "about", true], ["gone", "", true]]:
		sim = _heard({"walter": each[0], "pearl": "len"})
		sim.state.neighbours.walter.at = PoolDays.POOL
		if each[0] == "gone":
			check("the young stay until Pearl has had her say about Len", PoolDays.next(sim, "walter") == "" and PoolDays.young(sim, PoolDays.POOL) == "about")
			sim.state.neighbours.pearl.told.len = T0
		check("with '%s' to tell: %s" % [each[0], each], PoolDays.next(sim, "walter") == each[0] and PoolDays.young(sim, PoolDays.POOL) == each[1] and PoolDays.has_shelf(sim, PoolDays.POOL) == each[2])


## The story as it is written, played to the end by somebody who talks to everybody every night, by somebody who hears one
## thing every third night, and with either answer to everything. Whatever is asked for by hand is done when it is asked for.
func whole_story() -> void:
	for way: Array in [[1, 99, 0], [1, 99, 1], [1, 1, 0], [3, 1, 1], [7, 5, 0]]:
		var sim := Sim.new(content, 7)
		sim.start_new(T0)
		for place: String in ["green_pool", "sounding_caves", "river_mouth", "washing_cove", "grass_shoulder"]:
			sim.state.places[place] = {"visits": 1, "last_utc": T0}
		sim.by_night = true
		sim.mark_seen("told:cup")
		sim.state.bond.days = 10
		sim.state.home.items.append({"id": "bench", "from_place": "long_sand", "skin": null, "uid": 900, "tile": [0, 0], "turn": 0, "placed_utc": T0})
		var night := 0
		var sad := {}
		var again := false
		var told := 0
		var came := {}
		while night < 500 and not Named.all().keys().all(func(id: String) -> bool: return Named.is_over(sim, id)):
			night += way[0]
			var now := T0 + night * DAY
			sim.state.last_seen_utc = now
			var heard := 0
			var minutes := 0
			for id: String in Named.all().keys() + Named.all().keys():  # Whoever has more to tell is asked again.
				if heard >= int(way[1]):
					break
				minutes += 1
				now = T0 + night * DAY + 60.0 * minutes
				sim.state.last_seen_utc = now
				_by_hand(sim, id, now)
				if Named.manner(sim, id, now) != "news":
					continue
				var c := Named.ready(sim, id, now)
				if not Named.is_met(sim, id):
					came[id] = night
				if c.has("tender"):
					again = again or sad.get(night, -99) > told - Named.LIGHTER and not c.get("scene", false)
					sad[night] = told + 1
				told += 1
				heard += int(Named.tell(sim, id, now, c.choice.options[way[2]].id if c.has("choice") else ""))
		var left := Named.all().keys().filter(func(id: String) -> bool: return not Named.is_over(sim, id)).map(func(id: String) -> String: return "%s after %d" % [id, Named.step(sim, id)])
		print("  every %d nights, %d at a time, answer %d: %d nights, came %s" % [way[0], way[1], way[2], night, came])
		check("the whole story can be told to the end %s" % [left], left.is_empty())
		check("no second sad thing until there has been something else, unless it is there to be seen", not again)
		check("somebody new comes one at a time", Named.in_turn().filter(func(id: String) -> bool: return came.has(id)).size() == Named.in_turn().size())
		check("everybody has come as far as they can with everybody", Ties.all().keys().all(func(id: String) -> bool: return Ties.tie(sim, id) == Ties.all()[id].stages[-1]))
		check("Keith hasn't changed his mind", Named.manner(sim, "keith", T0 + 500 * DAY) in ["not_yet", ""])


func _by_hand(sim: Sim, id: String, now: float) -> void:
	sim.on_ice = Berg.has_word(sim, id, now)  # Out onto the ice, for what is told only there.
	for c: Dictionary in Named.chapters(id):
		if Named.is_told(sim, id, c.id):
			continue
		for w: Dictionary in c.get("after", []):
			if w.has("did"):
				while Named.did(sim, w.did.get_slice(":", 0), w.did.get_slice(":", 1)) < Deeds.need(w):
					Named.do(sim, w.did.get_slice(":", 0), w.did.get_slice(":", 1), now)
		return
