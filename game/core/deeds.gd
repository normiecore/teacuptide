class_name Deeds
extends RefCounted
## What a home has done, in one small language shared by favours, milestones and patterns. Everything is read from what
## the save already holds, so a home from before any of them gets the same credit, with the right date where there is one.
##
## A want is {kind: which}, with "n" for how many. `which` is one id, a list of ids, a number, or "any":
##   {"been": "washing_cove"}         one particular thing
##   {"cooked": ["broth", "jam"], "n": 1}   one of these. Without "n", all of them.
##   {"cooked": 10} or {"cooked": "any", "n": 10}   ten different ones, whichever they are
## {"grown": ..., "home": true} is one that grew up at home. Without it, one in the dunes will do.
## A list of wants must all hold. {"any": [...]} holds when one of them does, and {"not": [...]} while they don't all.
##
## Once true, always true: been, grown, made, terrace, settled, cooked, sewed, found, secret, wonder, choice (with "is"),
## tide, letters, met, talks, crab, crab_age, favour, told, milestone, cup, walks, visits, days, presents, scratches, seen.
## "bond" is how many different days have been spent with the giant crab, and once true is always true. "days", "visits" and
## "bond" also come with what has been heard, two parts of anybody's story for each, so that nobody has to wait for a date.
## {"neighbour": "bo", "n": 2} is how many chapters of somebody's story have been told, and {"chose": "bo:question", "is": "answer"}
## what the player answered in it. {"did": "bo:wave", "n": 3} is something done by hand for them, so many times. {"chapter": "bo:wave"} is one chapter that has been told, and {"heard": "bo:wave"} is the same
## for whoever has had it from somebody else. That one also takes a moment of the people's: {"heard": "m_case"}, and
## {"slept_on": "m_case"} is one of those with a night gone by since, for whoever speaks of the morning after. {"view": "bo:easy"}
## is how somebody sees the player and {"tie": "bo_pim:speaking"} how two of them get on, from that stage on. All of these stay true.
## {"built": "rope_walk", "n": 2} is something built in stages with that many of them done, once (core/stages.gd).
## {"part": "loft"} is a part of the game having had its turn (core/unfold.gd).
## {"story": 2} holds from the day the second part of the main story begins (core/story.gd), and never while that is switched off.
## {"job": "dig"} is something done by hand for the main story (core/story_jobs.gd), and {"left": "dig"} once the player has been elsewhere since.
## {"called": true} holds once the player has said what they are called, and a line that says {you} has to wait for it.
## {"berg": "been"} is having stood on the iceberg, and stays true. {"berg": "near"} is while it is aground where the crab rests
## and {"berg": "on"} while the player stands on it.
## {"fished": 8} is so many fish held up, whoever they were and wherever they went next, and stays true.
## {"outing": "cafe"} is having done that one (core/outings.gd), alone or with friends, and stays true.
## {"hung": 1} is so many pieces of washing out on the lines in the garden now.
## {"inkling": "tide"} is a line whose turn has come, and stops being so once it is said (core/inklings.gd).
## Only while it lasts: placed, tag, garden, things, worn, have, crabs, night, at, hung.

const DAY := 86400.0
## Kinds that count something rather than tick things off a list.
const COUNTS := ["letters", "walks", "visits", "days", "presents", "scratches", "garden", "things", "crabs", "bond", "fished", "hung", "story"]
## Kinds where "n" is how many of the same one.
const OF_ONE := ["talks", "placed", "tag", "have", "crab_age", "neighbour", "did", "built"]
const LISTS := ["been", "grown", "made", "terrace", "settled", "cooked", "sewed", "found", "secret", "wonder", "choice", "tide", "met",
	"crab", "favour", "told", "milestone", "cup", "seen", "worn", "at", "chapter", "heard", "slept_on", "revived", "part", "shot"]
## Kinds that are asked for one at a time, by name.
const BY_NAME := ["chose", "view", "tie", "berg", "inkling", "job", "left", "outing"]
## Kinds that can stop being so.
const PASSING := ["placed", "tag", "garden", "things", "worn", "have", "crabs", "crab_age", "night", "evening", "at", "hung", "inkling"]


static var _lists := {}  ## What _dates has worked out, while met_of is at it.
static var _keeps := false


## Whether something waits for this and not only for its end: a line that could be said any day until then is no news.
static func fits_now(wants: Array) -> bool:
	return wants.any(func(w: Dictionary) -> bool: return not w.has("not"))


## Whether everything asked for is so. Nothing asked for is always so.
static func met(sim: Sim, wants: Array) -> bool:
	return wants.all(func(w: Dictionary) -> bool: return holds(sim, w))


## Those ids of {id: wants} whose wants all hold. Many of them ask for the same long list, and here each is made once.
static func met_of(sim: Sim, waiting: Dictionary) -> Array:
	_lists = {}
	_keeps = true  # Nothing happens at home until this is through, so a list stays right.
	var out := waiting.keys().filter(func(id: String) -> bool: return met(sim, waiting[id]))
	_keeps = false
	_lists = {}
	return out


static func holds(sim: Sim, want: Dictionary) -> bool:
	if want.has("any") and want.any is Array:
		return want.any.any(func(w: Dictionary) -> bool: return holds(sim, w))
	if want.has("not"):
		return not met(sim, want.not)
	return count(sim, want) >= need(want)


## How many of what is asked for there are, never more than are needed.
static func count(sim: Sim, want: Dictionary) -> int:
	if want.has("any") and want.any is Array or want.has("not"):
		return int(holds(sim, want))
	var kind := kind_of(want)
	var which: Variant = want.get(kind)
	var most := need(want)
	if kind in COUNTS:
		return mini(_number(sim, kind), most)
	if kind in OF_ONE:
		return mini(_of_one(sim, kind, which), most)
	if kind == "night":
		return int(sim.by_night == bool(which))
	if kind == "called":
		return int(Friends.me(sim) != "")
	if kind == "evening":  # From dusk until it gets light. Most people play before it is quite dark.
		return int((sim.by_dusk or sim.by_night) == bool(which))
	if kind == "chose":
		var answer := Named.chosen(sim, which.get_slice(":", 0), which.get_slice(":", 1))
		return int(answer != "" and answer == want.get("is", answer))
	if kind in ["view", "tie"]:
		return int(Ties.has_come(sim, kind, which))
	if kind == "job":  # Begun too, with "n".
		return mini(StoryJobs.count(sim, which), most) if want.has("n") else int(StoryJobs.is_done(sim, which))
	if kind == "left":
		return int(StoryJobs.has_left(sim, which))
	if kind == "outing":
		return int(Outings.times(sim, which) > 0)
	if kind == "inkling":
		return int(Inklings.may(sim, which, int(want.get("others", 0))))
	if kind == "berg":
		return int({"near": Berg.is_near(sim), "on": sim.on_ice, "been": Berg.has_been(sim)}.get(which, false))
	if kind == "choice" and want.has("is"):
		return int(sim.state.choices.get(which, "") == want.is)
	if kind == "grown" and which is String and which != "any" and most > 1:  # So many of one plant, in flower now.
		return mini(maxi(_standing(sim, which), int(_dates(sim, kind).has(which))), most)
	if which is String and which != "any":
		return int(_is_done(sim, kind, which) if not want.get("home", false) else _dates(sim, kind, true).has(which))
	var done := _dates(sim, kind, want.get("home", false))
	if which is Array:
		return mini(which.filter(func(id: String) -> bool: return done.has(id)).size(), most)
	return mini(done.size(), most)


static func need(want: Dictionary) -> int:
	if want.has("any") and want.any is Array or want.has("not"):
		return 1
	var which: Variant = want.get(kind_of(want))
	if which is int or which is float:
		return int(which)
	return int(want.get("n", which.size() if which is Array else 1))


## When it first held, as well as the home remembers. 0 if it hasn't, or if there is no telling.
static func when(sim: Sim, wants: Array) -> float:
	var last := 0.0
	for want: Dictionary in wants:
		if not holds(sim, want):
			return 0.0
		last = maxf(last, _when(sim, want))
	return last


static func _when(sim: Sim, want: Dictionary) -> float:
	if want.has("any") and want.any is Array:
		var times: Array = want.any.filter(func(w: Dictionary) -> bool: return holds(sim, w)).map(func(w: Dictionary) -> float: return _when(sim, w))
		return times.filter(func(t: float) -> bool: return t > 0.0).reduce(func(a: float, b: float) -> float: return minf(a, b), INF) if times.any(func(t: float) -> bool: return t > 0.0) else 0.0
	if want.has("not"):
		return 0.0
	var kind := kind_of(want)
	var which: Variant = want.get(kind)
	var n := need(want)
	match kind:
		"days":
			return float(sim.state.created_utc) + n * DAY
		"things":
			return _nth(Rooms.items(sim).map(func(i: Dictionary) -> Variant: return i.get("placed_utc")) + Rooms.plants(sim).map(func(p: Dictionary) -> Variant: return p.get("planted_utc")), n)
		"letters":
			return float(Tides.of(sim).last_utc.get("bottle", 0.0)) if int(Tides.of(sim).letters) == n else 0.0
		"crabs":
			return _nth(sim.crabs.data.mine.map(func(c: Dictionary) -> Variant: return c.met_utc), n)
	if kind not in LISTS or kind in ["worn", "at", "seen"]:
		return 0.0
	var done := _dates(sim, kind, want.get("home", false))
	if which is String and which != "any":
		return float(done.get(which, 0.0))
	return _nth((which.filter(func(id: String) -> bool: return done.has(id)).map(func(id: String) -> float: return done[id]) if which is Array else done.values()), n)


## The nth time in a list, once it is in order.
static func _nth(times: Array, n: int) -> float:
	var known := times.filter(func(t: Variant) -> bool: return t != null and float(t) > 0.0).map(func(t: Variant) -> float: return float(t))
	known.sort()
	return known[n - 1] if n >= 1 and known.size() >= n else 0.0


static func kind_of(want: Dictionary) -> String:
	for key: String in want:
		if key not in ["n", "is", "home"]:
			return key
	return ""


## What is wrong with some wants, or "". For tests, so that a slip of the pen in a data file is found before a player finds it.
static func fault(content: Content, wants: Array) -> String:
	for want: Dictionary in wants:
		for joined: String in ["any", "not"]:
			if want.get(joined) is Array:
				var inside := fault(content, want[joined])
				if inside != "":
					return inside
		if want.has("any") and want.any is Array or want.has("not"):
			continue
		var kind := kind_of(want)
		if kind not in COUNTS + OF_ONE + LISTS + BY_NAME + ["night", "evening", "called"]:
			return "nobody knows what '%s' is" % kind
		var which: Variant = want[kind]
		if kind in COUNTS and not (which is float or which is int):
			return "'%s' wants a number" % kind
		if kind in ["view", "tie"] and not Ties.is_known(kind, which):
			return "there is no %s called '%s'" % [kind, which]
		var known := _known(content, kind)
		if known.is_empty():
			continue
		for id: Variant in which if which is Array else [which]:
			if id is String and id != "any" and id not in known:
				return "there is no %s called '%s'" % [kind, id]
	return ""


## Whether wants that hold will go on holding.
static func is_lasting(wants: Array) -> bool:
	return wants.all(func(w: Dictionary) -> bool:
		if w.has("any") and w.any is Array:
			return is_lasting(w.any)
		return not w.has("not") and kind_of(w) not in PASSING + ["view", "tie"] and w.get("berg") not in ["near", "on"])


## Every id there is of a kind, or nothing where there is no list to check against.
static func _known(content: Content, kind: String) -> Array:
	match kind:
		"revived": return content.places.keys().map(func(p: String) -> Array: return range(1, Revive.LAST + 1).map(func(n: int) -> String: return "%s:%d" % [p, n])).reduce(func(a: Array, b: Array) -> Array: return a + b, [])
		"been", "at": return content.places.keys()
		"grown": return content.plants.keys() + content.coming
		"made", "placed": return content.objects.keys()
		"shot": return Wildlife.all().keys()
		"built": return content.objects.keys().filter(func(id: String) -> bool: return Stages.has(content, id))
		"part": return Unfold.PARTS.keys()
		"terrace": return content.terraces.keys()
		"settled": return content.creatures.keys()
		"cooked": return Kitchen.dishes().keys()
		"sewed", "worn": return Wardrobe.garments().keys()
		"secret": return content.secrets.keys()
		"wonder": return content.wonders.keys()
		"choice": return content.choices.keys()
		"tide": return Tides.all().keys() + [Visits.HALF]
		"met", "talks": return content.people.keys()
		"cup": return Cups.all().keys()
		"neighbour": return Named.all().keys()
		"chapter": return _chapters()
		"heard": return _chapters() + Folk.moments().keys() + Folk.rides().keys()
		"slept_on": return Folk.moments().keys()
		"berg": return ["near", "on", "been"]
		"chose": return _questions()
	return []


static func _chapters() -> Array:
	var out := []
	for id: String in Named.all():
		out.append_array(Named.chapters(id).map(func(c: Dictionary) -> String: return "%s:%s" % [id, c.id]))
	return out


static func _questions() -> Array:
	var out := []
	for id: String in Named.all():
		for c: Dictionary in Named.chapters(id):
			if c.has("choice"):
				out.append("%s:%s" % [id, c.choice.id])
	return out


# --- Where each kind is kept ------------------------------------------------------------------------------------------


static func _number(sim: Sim, kind: String) -> int:
	match kind:
		"letters": return int(Tides.of(sim).letters)
		"walks": return int(sim.state.crab.get("walks", 0))
		"visits": return maxi(int(sim.state.visit.number), Named.heard_all(sim) / 2)
		"days": return maxi(floori((float(sim.state.last_seen_utc) - float(sim.state.created_utc)) / DAY), Named.heard_all(sim) / 2)
		"presents": return int(sim.state.crab.get("gifts", 0))
		"scratches": return int(sim.state.crab.get("scratches", 0))
		"bond": return maxi(Bond.days(sim), mini(Bond._sum(sim), Named.heard_all(sim) / 2))
		"garden": return Rooms.garden(sim).plants.filter(sim.is_grown).size()
		"things": return sim.things_placed()
		"crabs": return sim.crabs.data.mine.size()
		"fished": return int(Fishing.of(sim).n)
		"hung": return Laundry.hung(sim)
		"story": return Story.part(sim)
	return 0


static func _of_one(sim: Sim, kind: String, which: Variant) -> int:
	var ids: Array = which if which is Array else [which]
	match kind:
		"built":
			return Stages.most(sim, str(ids[0]))
		"talks":
			return ids.reduce(func(sum: int, id: String) -> int: return sum + int(sim.state.people.get(id, {}).get("talks", 0)), 0)
		"placed":
			var kinds := ids.map(Sizes.kind)  # Whichever size it has.
			return Rooms.items(sim).filter(func(i: Dictionary) -> bool: return Sizes.kind(i.id) in kinds).size()
		"tag":
			return Rooms.garden(sim).items.filter(func(i: Dictionary) -> bool: return _tagged(sim.content.objects, i.id, ids)).size() \
					+ Rooms.garden(sim).plants.filter(func(p: Dictionary) -> bool: return sim.is_grown(p) and _tagged(sim.content.plants, p.id, ids)).size()
		"have":
			return ids.reduce(func(sum: int, id: String) -> int: return sum + int(sim.state.bag.gifts.get(id, 0)) + Kitchen.bowls(sim, id) + int(id in sim.state.bag.keepsakes) \
					+ int(sim.state.bag.materials.get(id, 0)) + sim.stored_count(id), 0)
		"crab_age":  # How many of the small crabs have come this far. A grand one has been grown.
			var least := int(Crabs.ORDER_OF_AGE.get(ids[0], 0))
			return sim.crabs.mine().filter(func(c: Dictionary) -> bool: return int(Crabs.ORDER_OF_AGE.get(c.age, 0)) >= least).size()
		"did":
			return ids.reduce(func(sum: int, id: String) -> int: return sum + Named.did(sim, id.get_slice(":", 0), id.get_slice(":", 1)), 0)
		"neighbour":
			return ids.reduce(func(sum: int, id: String) -> int: return sum + Named.step(sim, id), 0)
	return 0


static func _tagged(group: Dictionary, id: String, tags: Array) -> bool:
	return group.get(id, {}).get("tags", []).any(func(t: String) -> bool: return t in tags)


static func _standing(sim: Sim, plant: String) -> int:
	return Rooms.garden(sim).plants.filter(func(p: Dictionary) -> bool: return p.id == plant and sim.is_grown(p)).size()


const EVENTS := {"been": "place", "grown": "grown", "made": "made", "terrace": "terrace", "settled": "creature_settled", "cooked": "cooked", "sewed": "sewed",
	"found": "found", "secret": "secret", "wonder": "wonder", "choice": "choice", "tide": "tide", "favour": "favour", "revived": "revived"}


## Whether _dates() would have this one. The stories ask hundreds of times whenever the satchel opens, and in a home that has
## been lived in for a year, writing down everything there is each time held the game up.
static func _is_done(sim: Sim, kind: String, id: String) -> bool:
	var s := sim.state
	match kind:
		"been":
			return sim.content.places.has(id) and sim.been_to(id)
		"terrace":
			return id in Rooms.garden(sim).terraces
		"settled":
			return sim.creature_step(id) == "settled"
		"secret":
			return id in s.secrets
		"choice":
			return s.choices.has(id)
		"met":
			return int(s.people.get(id, {}).get("talks", 0)) > 0
		"crab":
			return sim.crabs.data.book.has(id)
		"told":
			return s.get("favours", {}).get("told", {}).has(id)
		"part":
			return Unfold.knows(sim, id)
		"seen":
			return id in s.steps_seen
		"chapter":
			return Named.is_told(sim, id.get_slice(":", 0), id.get_slice(":", 1))
		"heard":
			var by := id.get_slice(":", 0)
			var told: Dictionary = Named.of(sim).get(by, Named.NEW).told if ":" in id else s.get("favours", {}).get("told", {})
			var what := id.get_slice(":", 1) if ":" in id else id
			return told.has(what)
		"slept_on":
			return s.get("favours", {}).get("told", {}).has(id) and Named.nights(sim, float(s.favours.told[id]), float(s.last_seen_utc)) >= 1
		"grown", "wonder", "cooked", "tide":
			var also: Dictionary = {"wonder": s.wonders, "cooked": s.get("kitchen", {}).get("recipes_utc", {}), "tide": Tides.of(sim).seen_utc}.get(kind, {})
			return also.has(id) or s.events.any(func(e: Dictionary) -> bool: return e.id == id and (e.type == EVENTS[kind] or kind == "grown" and e.type == "grown_out")) \
					or kind == "grown" and Rooms.plants(sim).any(func(p: Dictionary) -> bool: return p.id == id and sim.is_grown(p))
	return _dates(sim, kind).has(id)


## Everything of a kind that has been done, with when: {id: utc}. 0 where the home never wrote down the day.
static func _dates(sim: Sim, kind: String, at_home := false) -> Dictionary:
	if not _keeps:
		return _work_out(sim, kind, at_home)
	var key := kind + (":home" if at_home else "")
	if not _lists.has(key):
		_lists[key] = _work_out(sim, kind, at_home)
	return _lists[key]


static func _work_out(sim: Sim, kind: String, at_home: bool) -> Dictionary:
	var out := {}
	var event: String = EVENTS.get(kind, "")
	if event != "":
		for e: Dictionary in sim.state.events:
			if (e.type == event or e.type == "grown_out" and kind == "grown" and not at_home) and not out.has(e.id):
				out[e.id] = float(e.t)
	var s := sim.state
	match kind:
		"been":
			out = _only(sim.content.places.keys().filter(sim.been_to), out)
			if out.has("long_sand"):  # Where everybody starts.
				out.long_sand = float(s.created_utc)
		"grown":
			for p: Dictionary in Rooms.plants(sim):
				if sim.is_grown(p) and not out.has(p.id):
					out[p.id] = 0.0
		"made":
			for i: Dictionary in Rooms.items(sim):
				if i.get("memory") != "here_before" and i.id != Carry.PILE and not Sites.is_site(i.id) and not out.has(i.id):
					out[i.id] = float(i.get("placed_utc", 0.0))
		"terrace":
			out = _only(Rooms.garden(sim).terraces, out)
		"settled":
			out = _only(s.creatures.keys().filter(func(id: String) -> bool: return s.creatures[id].step == "settled"), out)
		"cooked":
			out.merge(s.get("kitchen", {}).get("recipes_utc", {}))
		"found":
			for id: String in s.bag.keepsakes:
				out.get_or_add(id, 0.0)
			for i: Dictionary in Rooms.items(sim) + Outdoors.all(sim):
				for id: String in Shelf.shows(i) + ([i.holds.id] if i.get("holds") != null and i.holds.kind == "keepsake" else []):
					out.get_or_add(id, 0.0)
			for id: String in Arranging.FINDS:
				if Arranging.holds(sim, id):
					out.get_or_add(id, 0.0)
		"secret":
			out = _only(s.secrets, out)
		"wonder":
			out.merge(s.wonders)
		"choice":
			out = _only(s.choices.keys(), out)
		"tide":
			out.merge(Tides.of(sim).seen_utc)
		"met":
			out = _only(s.people.keys().filter(func(id: String) -> bool: return int(s.people[id].get("talks", 0)) > 0), {})
		"crab":
			for id: String in sim.crabs.data.book:
				out[id] = float(sim.crabs.data.book[id].met_utc)
		"part":
			for id: String in s.get("unfold", {}).get("known", {}):
				out[id] = float(s.unfold.known[id].t)
		"shot":
			out.merge(Lenses.of(sim).shot_utc)
		"told":
			out.merge(s.get("favours", {}).get("told", {}))
		"chapter", "heard":
			for id: String in Named.of(sim):
				for chapter: String in Named.of(sim)[id].told:
					out["%s:%s" % [id, chapter]] = float(Named.of(sim)[id].told[chapter])
			if kind == "heard":
				out.merge(s.get("favours", {}).get("told", {}))
		"slept_on":
			var told: Dictionary = s.get("favours", {}).get("told", {})
			out = told.keys().filter(func(id: String) -> bool: return Named.nights(sim, float(told[id]), float(s.last_seen_utc)) >= 1).reduce(func(some: Dictionary, id: String) -> Dictionary: return some.merged({id: float(told[id])}), {})
		"milestone":
			out.merge(s.get("milestones_utc", {}))
		"cup":
			out.merge(s.get("cups_utc", {}))
		"seen":
			out = _only(s.steps_seen, {})
		"worn":
			out = _only(Wardrobe.worn(sim).values().map(func(i: Dictionary) -> String: return i.id), {})
		"at":
			out = {sim.here(): 0.0} if sim.ashore else {}
	return out


static func _only(ids: Array, dates: Dictionary) -> Dictionary:
	var out := {}
	for id: String in ids:
		out[id] = float(dates.get(id, 0.0))
	return out
