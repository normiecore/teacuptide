extends "res://tests/pastime_kit.gd"
## The rules for company at tea: who may come, who sits where, what they notice and what they tell.
## godot --headless --path game -s res://tests/tea_party_test.gd

const T0 := 1782000000.0


func play() -> void:
	check(TeaParty.fault(main.content) == "", "the words and wants are sound: " + TeaParty.fault(main.content))
	who_may_come()
	where_they_sit()
	what_they_notice()
	what_they_tell()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.items.clear()
	return s


func tell(s: Sim, who: String, chapter: String, at := T0) -> void:
	Named._kept(s, who).told[chapter] = at


## Everything somebody has to tell but the last few, so that they have no news.
func tell_all(s: Sim, who: String) -> void:
	for c: Dictionary in Named.chapters(who):
		tell(s, who, c.id)


func ids(s: Sim) -> Array:
	return TeaParty.can_come(s, T0 + 60.0).map(func(w: Dictionary) -> String: return w.id)


func who_may_come() -> void:
	var s := fresh()
	check(ids(s).is_empty(), "nobody on the first day")
	s.state.kin = {"mine": [], "next_uid": 1, "news": [], "came": true}
	var c := Kin.arrive(s, T0)
	c.met = false
	check(ids(s).is_empty(), "nor an animal that hasn't been met")
	c.merge({"met": true, "name": "Pocket"}, true)
	check(ids(s) == [str(int(c.uid))], "an animal who lives here")
	check(TeaParty.can_come(s, T0)[0].name == "Pocket", "by its name")
	for who: String in TeaParty.data.guests:
		if TeaParty.kind_of(who) == "named":
			var t := fresh()
			check(not TeaParty.may_come(t, who, T0), "%s doesn't come to somebody new" % who)
	for who: String in Named.all():
		tell_all(s, who)
	var all := ids(s)
	check("walter" in all and "marram" in all and "bo" in all, "those who are known and have no news: %s" % [all])
	for who: String in Named.all():
		check(TeaParty.data.guests.has(who) or who not in all, "and nobody who isn't on the list")
	var u := fresh()
	tell(u, "pim", Named.chapters("pim")[0].id)
	u.state.last_seen_utc = T0 + 9 * 86400.0
	check(TeaParty.may_come(u, "pim", T0 + 60.0) == Named.ready(u, "pim", T0 + 60.0).is_empty(), "nobody is asked who has something new to tell")


func where_they_sit() -> void:
	var s := fresh()
	check(TeaParty.place_for(s, "bo", [0, 1, 3], {}, 2, 3) == 3, "the chair they were asked to")
	check(TeaParty.place_for(s, "bo", [0, 1], {}, 2) == 0, "or the first")
	check(TeaParty.place_for(s, "bo", [], {}, 2) == -1, "or none")
	var pair: Array = TeaParty.data.apart[0]
	check(TeaParty.place_for(s, pair[0], [1, 2, 3], {pair[1]: 0}, 2, 1) == 3, "two of them sit as far apart as they can")
	check(TeaParty.place_for(s, pair[0], [1], {pair[1]: 0}, 2, 1) == 1 and TeaParty.gives_way(pair[0], 1, {pair[1]: 0}, 2) == pair[1], "and if they can't, one gets up")
	check(TeaParty.place_for(s, pair[1], [1], {pair[0]: 0}, 2, 1) == -1, "or never sits down")
	var two: Array = TeaParty.data.together[0].who
	check(TeaParty.place_for(s, two[0], [2, 1], {two[1]: 0}, 2, 2) == 2, "two who hardly know each other sit anywhere")
	for who: String in Named.all():
		tell_all(s, who)
	if Ties.has_come(s, "tie", TeaParty.data.together[0].tie):
		check(TeaParty.place_for(s, two[0], [2, 1], {two[1]: 0}, 2, 2) == 1, "and later side by side")


func what_they_notice() -> void:
	var s := fresh()
	check(TeaParty.notices(s, "bo", {"blend": "ginger"}) == "first", "the first time, where they are")
	TeaParty.has_come(s, "bo")
	check(TeaParty.notices(s, "bo", {"blend": "ginger"}) == "", "and then nothing, if there is nothing")
	check(TeaParty.notices(s, "bo", {"blend": "", "dish": true, "flowers": true}) == "dish", "one thing only")
	check(TeaParty.notices(s, "walter", {"blend": "ginger+taro", "dish": true}) == "tea", "what they love comes first")
	s.state.kin = {"mine": [], "next_uid": 1, "news": [], "came": true}
	var c := Kin.arrive(s, T0)
	c.favourite = "taro"
	check(TeaParty.notices(s, str(int(c.uid)), {"blend": "taro"}) == "tea", "an animal's favourite too")


func what_they_tell() -> void:
	for who: String in TeaParty.data.stories:
		var s := fresh()
		var tea := Tea.blend(TeaParty.data.stories[who].tea.map(func(id: String) -> Dictionary: return {"id": id}))
		check(TeaParty.tells(s, who, tea, T0).is_empty() and TeaParty.hints(s, who).is_empty(), "%s keeps it for later" % who)
		for each: String in Named.all():
			tell_all(s, each)
		for m: String in Folk.moments():
			Favours.tell(s, m, T0)
		for r: String in Folk.rides():
			Favours.tell(s, r, T0)
		s.state.last_seen_utc = T0 + 3 * 86400.0
		check(TeaParty.hints(s, who).size() == 1, "%s lets something slip" % who)
		check(TeaParty.tells(s, who, "mango", T0).is_empty(), "but not over any tea")
		var now := T0 + 3 * 86400.0
		check(TeaParty.tells(s, who, tea, now).get("lines", []) == TeaParty.data.stories[who].story, "and tells it over the right one")
		TeaParty.heard(s, who, now)
		check(TeaParty.hints(s, who).is_empty() and TeaParty.tells(s, who, tea, now).is_empty(), "once")
		check(TeaParty.tells(s, who, tea, now + 86400.0).get("lines", []) == [TeaParty.data.stories[who].again], "and on another day has a word about it")
		var said := PackedStringArray()
		var kept: Dictionary = JSON.parse_string(JSON.stringify(s.state))
		Tea.mend(kept, said)
		check(said.is_empty() and kept.tea.told.has("story:" + who), "and it is saved")
	var s := fresh()
	for each: String in Named.all():
		tell_all(s, each)
	var heard := false
	for i in 60:
		var line := Named.small_talk(s, "walter")
		Named.heard(s, "walter", line)
		heard = heard or line == TeaParty.data.stories.walter.hint
	check(heard, "the hint is among the everyday lines")
	var tea := "+".join(TeaParty.data.stories.marram.tea)
	check(TeaParty.tells(s, "marram", tea, T0, ["marram", "nettle"]).is_empty() and not TeaParty.tells(s, "marram", tea, T0, ["marram", "pearl"]).is_empty(), "one story is kept back before somebody it is about")
	for who: String in TeaParty.data.not_at_table:
		var usual: Array = Named.about(who).get("lines", []).map(func(l: Variant) -> String: return l if l is String else l.say)
		var not_there: Array = TeaParty.data.not_at_table[who]
		check(not_there.all(func(l: String) -> bool: return l in usual), "what %s doesn't say at the table is something they say elsewhere" % who)
		for i in 30:
			var line := Named.small_talk(s, who, TeaParty.TABLE)
			if line == "":
				break
			Named.heard(s, who, line)
			if line in not_there:
				check(false, "%s says at the table: %s" % [who, line])
