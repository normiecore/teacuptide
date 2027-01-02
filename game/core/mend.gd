class_name Mend
extends RefCounted
## Makes sure that a saved home can be opened. A part that is missing or of the wrong kind becomes as it is in a new home,
## and a thing with nowhere to stand goes into the satchel, so that one bad piece never keeps the rest shut away.
## A sound home is left exactly as it is, and so is anything this build doesn't know.

## What every home has had from the first build on. Anything newer makes itself when it is missing, so an older home may lack it.
const ALWAYS := ["content_version", "save_id", "created_utc", "last_seen_utc", "steps_seen", "player", "visit", "crab", "home", "bag",
	"creatures", "places", "people", "choices", "secrets", "wonders", "events", "home_snapshots"]
const SINCE := {"wardrobe": {}, "kitchen": {}, "berg": {}, "tales": {}, "tides": {}, "friends": {}, "crabs": {}, "options": {}, "postcards": {},
	"rooms": {}, "links": {}, "crosses": {}, "revive": {}, "fields": {}, "bay": {}, "rack": {}, "deck": {}, "shop": {}, "swamp": {}, "unfold": {}, "sleep": {}, "ledge": {}, "shell": {}, "fruits": {}, "fishing": {}, "sea_finds": {}, "swaps": {}, "wild_fruit": {}, "wildlife": {}, "quiet": {}, "colours": [], "patterns_utc": {}, "sayings": {}, "looks": {}, "paintings": [], "layouts": {}, "guests": {}, "pottery": {}, "tune": {}, "tea": {}, "flowers": {}, "pack": {}, "packs": {}, "along": {}, "album": {}, "lenses": {}, "player_id": {}}
const SMALL_CRAB := {"glaze": 0, "name": "", "met_utc": 0.0, "met_at": "long_sand", "age": "little", "shell": "", "shared": 0, "last_day": "",
	"extra_day": "", "out": false, "ready_utc": null, "for_uid": -1}
const GARMENT := {"uid": 0, "dye": null, "at": "basket", "line_uid": null, "peg": null, "hung_utc": null, "worn_utc": null}


## Changes `state` where it must, and says what was wrong.
static func home(state: Dictionary, content: Content, now: float) -> PackedStringArray:
	var said := PackedStringArray()
	var usual := Sim.new(content, 1)
	usual.start_new(now)
	var fresh := usual.state
	fresh.bag.erase("potted")  # Newer than the rest of the bag, so it makes itself.
	for part: String in ALWAYS:
		if not _alike(state.get(part), fresh[part]):
			said.append(part)
			state[part] = {"terraces": ["terrace_1"], "items": [], "plants": [], "next_uid": 1} if part == "home" else fresh[part]
	for part: String in SINCE.merged(fresh):
		if part not in ALWAYS and state.has(part) and not _alike(state[part], fresh.get(part, SINCE.get(part))):
			said.append(part)
			state.erase(part)
	var news: Variant = state.tales.get("gull_news") if state.get("tales") is Dictionary else null
	if news is Dictionary and content.plants.has(news.get("took")) and news.get("left") in Tales.ODD + ["driftwood", "stone", "fibre"]:
		fresh.tales.gull_news = news  # Not told yet, so it is not nothing.
	for part: String in ["crab", "home", "bag", "visit", "wardrobe", "kitchen", "berg", "tales", "tides", "friends", "folk", "favours"]:
		if state.has(part):
			_fill(state[part], fresh[part], part, said)
	if state.has("crabs"):
		_fill(state.crabs, Crabs.EMPTY, "crabs", said)
		_only(state.crabs.mine, "crabs.mine", said, func(c: Variant) -> bool: return c is Dictionary and c.get("kind") is String and is_number(c.get("uid")))
		for c: Dictionary in state.crabs.mine:
			_fill(c, SMALL_CRAB, "crabs.mine.%s" % c.kind, said)
			if c.has("away") and not c.away is bool:  # Then it is at home, where nothing of it can be missed.
				said.append("crabs.mine.%s.away" % c.kind)
				c.erase("away")
			CrabHelp.mend(c, said)
		CrabHelp.mend_times(state.crabs, said)
		if state.crabs.has("came_utc") and not is_number(state.crabs.came_utc):
			said.append("crabs.came_utc")
			state.crabs.erase("came_utc")
		var corner: Variant = state.crabs.get("corner", [0, 0])
		if not (corner is Array and corner.size() == 2 and is_number(corner[0]) and is_number(corner[1])):
			said.append("crabs.corner")
			state.crabs.erase("corner")
		_keep(state.crabs.waiting, "crabs.waiting", said, func(w: Variant) -> bool: return w is Dictionary and w.get("kind") is String and is_number(w.get("from_utc")))
		_keep(state.crabs.book, "crabs.book", said, func(b: Variant) -> bool: return b is Dictionary)
		for id: String in state.crabs.book:
			_fill(state.crabs.book[id], {"met_utc": 0.0, "met_at": "long_sand", "stamps": [], "glazes": []}, "crabs.book." + id, said)
			if not is_number(state.crabs.book[id].get("waved", 0)):
				state.crabs.book[id].erase("waved")
	Kin.mend(state, said)
	GuestBook.mend(state, said)
	PlayerId.mend(state, said)
	Carry.mend(state, said)
	Tea.mend(state, said)
	HomeTune.mend(state, said)
	FireBand.mend(state, said)
	TableGames.mend(state, said)
	if state.has("wardrobe"):
		_only(state.wardrobe.items, "wardrobe.items", said, func(g: Variant) -> bool: return g is Dictionary and g.get("id") is String)
		for g: Dictionary in state.wardrobe.items:
			_fill(g, GARMENT, "wardrobe.items.%s" % g.id, said)
			Laundry.mend(g, said)
			Knitted.mend_item(g, said)
			Tailoring.mend_item(g, said)
			if g.at == "line" and not is_number(g.line_uid):
				g.at = "basket"
			if g.at == "friend" and not g.get("who") is String:
				said.append("wardrobe.items.%s.who" % g.id)
				g.at = "basket"
			if g.at != "friend":
				g.erase("who")
		Knitted.mend_worn(state.wardrobe.items, said)
		if state.wardrobe.has("loved"):
			if not state.wardrobe.loved is Array:
				said.append("wardrobe.loved")
				state.wardrobe.loved = []
			_only(state.wardrobe.loved, "wardrobe.loved", said, func(kind: Variant) -> bool: return kind is String)
	if state.has("bond"):
		_fill(state.bond, {"days": 0, "last": -1, "sum": 0, "left_utc": null}, "bond", said)
		if not is_number(state.bond.left_utc):
			state.bond.left_utc = null
	for part: String in ["cups_utc", "cups_due_utc"]:
		if state.has(part):
			_keep(state[part], part, said, is_number)
	if state.has("cups_new"):
		_only(state.cups_new, "cups_new", said, func(v: Variant) -> bool: return v is String)
	if state.get("cup_painted_utc") != null and not is_number(state.cup_painted_utc):
		said.append("cup_painted_utc")
		state.erase("cup_painted_utc")
	for pair: Array in [["tides", "seen_utc"], ["tides", "last_utc"], ["tides", "times"], ["kitchen", "dishes"], ["kitchen", "recipes_utc"]]:
		if state.has(pair[0]):
			_keep(state[pair[0]][pair[1]], ".".join(pair), said, is_number)
	if state.has("kitchen"):
		for part: String in ["last", "last_good"]:
			if state.kitchen.has(part) and not state.kitchen[part] is String:
				said.append("kitchen." + part)
				state.kitchen.erase(part)
		if state.kitchen.has("good_utc") and not state.kitchen.good_utc is Dictionary:
			said.append("kitchen.good_utc")
			state.kitchen.erase("good_utc")
		Kitchen.mend_jars(state.kitchen, said)
		_keep(state.kitchen.get("good_utc", {}), "kitchen.good_utc", said, is_number)
		if state.kitchen.has("salted") and not state.kitchen.salted is Dictionary:
			said.append("kitchen.salted")
			state.kitchen.erase("salted")
		_keep(state.kitchen.get("salted", {}), "kitchen.salted", said, is_number)
	if state.has("cloth") and (not state.cloth is Array or Weaving.tidy(state.cloth) != state.cloth):
		said.append("cloth")
		state.cloth = Weaving.tidy(state.cloth)
	Layered.mend_wanted(state, said)
	if state.get("either") is Dictionary:
		_keep(state.either, "either", said, func(v: Variant) -> bool: return v is bool)
	if state.has("handy"):
		_keep(state.handy, "handy", said, is_number)
	if state.has("recent"):
		state.recent = state.recent.filter(func(key: Variant) -> bool: return key is String).slice(0, Recent.MOST)
	if state.has("options"):
		var bells: Variant = state.options.get("bells")  # Which notifications are on. The one choice that holds more than one.
		if bells is Dictionary:
			_keep(bells, "options.bells", said, func(v: Variant) -> bool: return v is bool)
		_keep(state.options, "options", said, func(v: Variant) -> bool: return v is bool or is_number(v) or v is Dictionary and is_same(v, bells))
	if state.has("berg") and state.berg.place != null \
			and not (state.berg.place in content.landings() and is_number(state.berg.since_utc) and is_number(state.berg.until_utc)):
		said.append("berg")
		state.erase("berg")
	if state.has("berg"):
		for flag: String in ["asked", "waits", "said_in"]:
			if state.berg.has(flag) and state.berg[flag] is not bool:
				said.append("berg." + flag)
				state.berg.erase(flag)
		_only(state.berg.taken, "berg.taken", said, is_number)
		for i: int in state.berg.finds.size():  # Known by their places, so another lies there instead.
			if not state.berg.finds[i] is String:
				said.append("berg.finds[%d]" % i)
				state.berg.finds[i] = "driftwood"
	if state.get("patterns_new") is Array:
		_only(state.patterns_new, "patterns_new", said, func(v: Variant) -> bool: return v is String)
	if state.has("quiet"):
		for pastime: String in Pastimes.ALL + ["outings"]:
			if state.quiet.has(pastime) and not state.quiet[pastime] is Dictionary:
				said.append("quiet." + pastime)
				state.quiet.erase(pastime)
		if state.quiet.has("knitting"):
			Scarves.mend(state.quiet.knitting, said)
		for part: Array in [["sand", "stop", ""], ["prints", "at", 0], ["lamps", "aims", []], ["frogs", "aims", []], ["vanes", "right", []]] + Guide.FINDS.values().map(func(find: Array) -> Array: return [find[0], "seen", []]):  # What is read for other things, too.
			var its: Dictionary = state.quiet.get(part[0], {})
			if its.has(part[1]) and not _alike(its[part[1]], part[2]):
				said.append("quiet.%s.%s" % [part[0], part[1]])
				its.erase(part[1])
		for part: Array in [["lamps", "aims", 0], ["frogs", "aims", 0], ["vanes", "right", false]]:
			var each: Array = state.quiet.get(part[0], {}).get(part[1], [])
			for i: int in each.size():
				if not each[i] is bool and not is_number(each[i]):
					said.append("quiet.%s.%s[%d]" % [part[0], part[1], i])
					each[i] = part[2]
	if state.has("patterns_days") and not ["n", "began_utc", "left"].all(func(key: String) -> bool: return is_number(state.patterns_days.get(key))):
		said.append("patterns_days")
		state.erase("patterns_days")
	_newer_parts(state, said)
	if state.has("layouts"):
		Layouts.mend(state, said)
	if state.has("album"):
		Album.mend(state, said)
	if state.has("revive"):
		_revive(state.revive, said)
	if state.has("fields"):
		Fields.mend(state, said)
	if state.has("bay"):
		Raising.mend(state, said)
	if state.has("rack"):
		Rack.mend(state, said)
	if state.has("shop"):
		Shop.mend(state, said)
	if state.has("deck"):
		Deck.mend(state, said)
	if state.has("swamp"):
		Swamp.mend(state, said)
	if state.has("unfold"):
		Unfold.mend(state, said)
	if state.has("story"):
		Story.mend(state, said)
	if state.has("sleep"):
		Sleep.mend(state, said)
	if state.has("pottery"):
		Firing.mend(state, said)
	if state.has("flowers"):
		Arranging.mend(state, said)
	if state.has("ledge"):
		Ledge.mend(state, said)
	if state.has("shell"):
		var right := Shell.tidy(state.shell)
		right.nth = Shell.with_ground(right.nth, state.home.terraces.filter(func(id: Variant) -> bool: return id is String and Grown.is_later(id)))
		if right.has("size"):
			right.size = Shell.with_room(right.nth, right.size, state.home.terraces)
		for key: String in right:  # What a newer build has put there stays.
			if not Named._alike(state.shell.get(key), right[key]) or state.shell.get(key) != right[key]:  # Two kinds of thing can't be compared.
				said.append("shell." + key)
				state.shell[key] = right[key]
	if state.has("fruits"):
		Fruits.mend(state, said)
	if state.has("fishing"):
		Fishing.mend(state, said)
	if state.has("sea_finds"):
		SeaFinds.mend(state, said)
	if state.has("swaps"):
		Swap.mend(state, said)
	if state.has("wild"):
		Wild.mend(state, said)
	if state.has("cuttings"):
		Cuttings.mend(state, said)
	if state.has("wild_fruit"):
		WildFruit.mend(state, said)
	if state.has("brought"):
		Brought.mend(state, said)
	_crab(state.crab, content, now, said)
	_bag(state.bag, int(content.rules.growth_stages), said)
	_garden(state, content, now, said)
	if state.has("friends"):
		_presents(state, content, said)
	_only(state.steps_seen, "steps_seen", said, func(v: Variant) -> bool: return v is String)
	_only(state.secrets, "secrets", said, func(v: Variant) -> bool: return v is String)
	_only(state.events, "events", said, func(v: Variant) -> bool: return v is Dictionary and is_number(v.get("t")) and v.get("type") is String and v.get("id") is String)
	_only(state.home_snapshots, "home_snapshots", said, func(v: Variant) -> bool:
		return v is Dictionary and is_number(v.get("t")) and v.get("terraces") is Array and (v.get("layout") is String or v.get("layout") is Array \
				and v.layout.all(func(p: Variant) -> bool: return p is Array and p.size() >= 4 and p[0] is String and p.slice(1).all(is_number))))
	_keep(state.creatures, "creatures", said, func(v: Variant) -> bool: return v is Dictionary and v.get("step") in content.rules.creature_steps and is_number(v.get("since_utc")))
	var line: Variant = state.creatures.get(Residents.CRABLETS, {}).get("stands")
	if line != null and not (line is Array and line.size() == 2 and line.all(is_number)):
		state.creatures[Residents.CRABLETS].erase("stands")
		said.append("creatures.stands")
	_keep(state.people, "people", said, func(v: Variant) -> bool: return v is Dictionary and is_number(v.get("talks")))
	_keep(state.choices, "choices", said, func(v: Variant) -> bool: return v is String)
	_keep(state.wonders, "wonders", said, func(v: Variant) -> bool: return is_number(v))
	_keep(state.places, "places", said, func(v: Variant) -> bool:
		if v is Dictionary and v.has("picked"):  # What is growing back there. Without it all of it is ready.
			if v.picked is Dictionary:
				_keep(v.picked, "places.picked", said, is_number)
			else:
				said.append("places.picked")
				v.erase("picked")
		if v is Dictionary and v.has("lies") and not is_number(v.lies):
			said.append("places.lies")
			v.erase("lies")
		if v is Dictionary and v.has("find") and not (v.find is Dictionary and v.find.get("id") is String and v.find.get("taken") is bool):
			said.append("places.find")
			v.erase("find")
		return v is Dictionary and is_number(v.get("refills_utc")) and is_number(v.get("visits")) and v.get("spots") is Array \
				and v.spots.all(func(s: Variant) -> bool: return s is Dictionary and s.get("kind") is String and s.get("taken") is bool))
	return said


## Parts that came after the first build, where a wrong date or a list that isn't one would stop everything after it.
static func _newer_parts(state: Dictionary, said: PackedStringArray) -> void:
	for pair: Array in [["wildlife", "met_utc"], ["wildlife", "last_utc"], ["wildlife", "gentle_utc"], ["favours", "asked"], ["favours", "done"], ["favours", "told"],
			["links", "found"], ["links", "room"]]:
		if not state.get(pair[0]) is Dictionary or not state[pair[0]].has(pair[1]):
			continue
		if not state[pair[0]][pair[1]] is Dictionary:
			said.append(".".join(pair))
			state[pair[0]][pair[1]] = {}
		_keep(state[pair[0]][pair[1]], ".".join(pair), said, is_number)
	if state.get("wildlife") is Dictionary:
		FieldJournal.mend(state.wildlife, said)
	if state.has("lenses"):
		_fill(state.lenses, {"have": [], "shot_utc": {}, "on": "kit", "at": {}}, "lenses", said)
		_only(state.lenses.have, "lenses.have", said, func(v: Variant) -> bool: return v is String)
		_keep(state.lenses.shot_utc, "lenses.shot_utc", said, is_number)
		_keep(state.lenses.at, "lenses.at", said, is_number)
	if state.has("post"):
		Post.mend(state.post, said)
	if state.has("crosses"):
		_keep(state.crosses, "crosses", said, is_number)
	if state.has("patterns_utc"):
		_keep(state.patterns_utc, "patterns_utc", said, is_number)
	if state.get("favours") is Dictionary and state.favours.get("owed") is Array:
		_only(state.favours.owed, "favours.owed", said, func(v: Variant) -> bool: return v is String)
	if state.get("folk") is Dictionary and state.folk.get("aboard") is Array:
		_only(state.folk.aboard, "folk.aboard", said, func(v: Variant) -> bool: return v is Dictionary and v.get("id") is String and v.get("who") is String and is_number(v.get("walks")))
	if state.has("links"):
		_fill(state.links, {"found": {}, "clouds": 0, "rain": false, "room": {}}, "links", said)
		var lying: Variant = state.links.get("seed")
		if lying != null and not (lying is Dictionary and lying.get("id") is String and lying.get("tile") is Array and lying.tile.size() == 2 and lying.tile.all(is_number)):
			said.append("links.seed")
			state.links.seed = null
		for key: String in ["seed_utc", "shells_utc"]:
			if state.links.get(key) != null and not is_number(state.links[key]):
				said.append("links." + key)
				state.links[key] = null
		state.links.merge({"seed": null, "seed_utc": null, "shells_utc": null})
	if state.has("paintings"):
		_only(state.paintings, "paintings", said, func(v: Variant) -> bool: return v is Dictionary and v.get("id") is String and is_number(v.get("w")) and is_number(v.get("h")) and v.get("dabs") is String)
		if not is_number(state.get("paintings_made")):  # Counted on from the last, so that no two are ever the same one.
			said.append("paintings_made")
			state.paintings_made = state.paintings.reduce(func(most: int, p: Dictionary) -> int: return maxi(most, p.id.trim_prefix("p").to_int()), 0)
	if state.has("rooms"):  # core/rooms.gd sees to what is in them.
		_keep(state.rooms, "rooms", said, func(v: Variant) -> bool: return v is Dictionary)
		for n: String in state.rooms:
			for part: String in ["items", "plants"]:
				if not state.rooms[n].get(part) is Array:
					said.append("rooms.%s.%s" % [n, part])
					state.rooms[n][part] = []
				_only(state.rooms[n][part], "rooms.%s.%s" % [n, part], said, func(v: Variant) -> bool: return v is Dictionary and v.get("id") is String)


static func is_number(v: Variant) -> bool:
	return v is int or v is float and is_finite(v) and absf(v) < 1e14


static func _alike(given: Variant, usual: Variant) -> bool:
	if usual == null:
		return given == null or is_number(given) or given is String
	if usual is int or usual is float:
		return is_number(given)
	return typeof(given) == typeof(usual)


static func _fill(part: Dictionary, usual: Dictionary, where: String, said: PackedStringArray) -> void:
	for key: String in usual:
		if usual[key] == null and not part.has(key):
			part[key] = null
		elif not _alike(part.get(key), usual[key]):
			said.append("%s.%s" % [where, key])
			part[key] = usual[key].duplicate(true) if usual[key] is Dictionary or usual[key] is Array else usual[key]


static func _only(list: Array, where: String, said: PackedStringArray, sound: Callable) -> void:
	for i in range(list.size() - 1, -1, -1):
		if not sound.call(list[i]):
			said.append("%s[%d]" % [where, i])
			list.remove_at(i)


static func _keep(by_id: Dictionary, where: String, said: PackedStringArray, sound: Callable) -> void:
	for id: String in by_id.keys():
		if not sound.call(by_id[id]):
			said.append("%s.%s" % [where, id])
			by_id.erase(id)


static func _crab(crab: Dictionary, content: Content, now: float, said: PackedStringArray) -> void:
	if crab.place not in content.landings():
		said.append("crab.place")
		crab.merge({"place": "long_sand", "state": "resting", "walk_started_utc": null, "next_place": null}, true)
	if crab.next_place not in content.ways_from(crab.place):
		if crab.next_place != null:
			said.append("crab.next_place")
		crab.next_place = content.neighbours(crab.place)[0]
	if crab.state not in ["resting", "walking"] or crab.state == "walking" and not is_number(crab.walk_started_utc):
		said.append("crab.state")
		crab.merge({"state": "resting", "walk_started_utc": null, "leaves_utc": maxf(now + Sim.HOUR, crab.leaves_utc)}, true)
	for key: String in ["asked_to_stay_until_utc", "walk_started_utc"]:
		if crab[key] != null and not is_number(crab[key]):
			crab[key] = null
	if crab.has("bound_for") and (not crab.bound_for is String or crab.bound_for not in content.landings()):  # Only there while it is on the way to where it was asked to go.
		said.append("crab.bound_for")
		crab.erase("bound_for")
	for group: String in ["whims", "last_visit_utc", "nudges"]:
		_keep(crab[group], "crab." + group, said, func(v: Variant) -> bool: return is_number(v))


static func _revive(places: Dictionary, said: PackedStringArray) -> void:
	_keep(places, "revive", said, func(v: Variant) -> bool: return v is Dictionary)
	for place: String in places:
		var it: Dictionary = places[place]
		_fill(it, {"step": 0, "planted": {}}, "revive." + place, said)
		if not is_number(it.get("since_utc")):
			it.since_utc = null
		_keep(it.planted, "revive.%s.planted" % place, said, func(v: Variant) -> bool: return v is Dictionary and v.get("id") is String and is_number(v.get("t")))
		for spot: String in it.planted:
			var p: Dictionary = it.planted[spot]
			for key: String in ["gift_utc", "cared", "stage"]:
				if p.has(key) and not is_number(p[key]):
					said.append("revive.%s.%s.%s" % [place, spot, key])
					p.erase(key)
			if p.has("from") and not p.from is String:
				p.erase("from")


static func _bag(bag: Dictionary, stages: int, said: PackedStringArray) -> void:
	for pocket: String in ["materials", "seeds", "gifts"]:
		_keep(bag[pocket], "bag." + pocket, said, func(v: Variant) -> bool: return is_number(v) and v >= 0)
	for material: String in ["driftwood", "stone", "fibre"]:
		if not bag.materials.has(material):
			bag.materials[material] = 0
	_only(bag.stored_items, "bag.stored_items", said, func(v: Variant) -> bool: return v is Dictionary and v.get("id") is String)
	if bag.has("potted"):
		if not bag.potted is Array:
			said.append("bag.potted")
			bag.potted = []
		potted(bag.potted, stages, said)
	_only(bag.keepsakes, "bag.keepsakes", said, func(v: Variant) -> bool: return v is String)


## Plants that were dug up, in the satchel or in a jar.
static func potted(plants: Array, stages: int, said: PackedStringArray) -> void:
	_only(plants, "bag.potted", said, func(v: Variant) -> bool:
		return v is Dictionary and v.get("id") is String and is_number(v.get("stage")) and v.get("cared_this_stage") is bool)
	for plant: Dictionary in plants:
		for key: String in MakeSpace.WAITS:
			if not is_number(plant.get(key)):
				plant[key] = null
		if plant.stage_ready_utc == null and plant.gift_ready_utc == null:  # Ready as soon as it is set down.
			said.append("bag.potted.%s" % plant.id)
			plant["gift_ready_utc" if int(plant.stage) >= stages else "stage_ready_utc"] = 0.0
		_fill(plant, {"from_place": "long_sand", "planted_utc": 0.0}, "bag.potted." + plant.id, said)


static func _garden(state: Dictionary, content: Content, now: float, said: PackedStringArray) -> void:
	var g: Dictionary = state.home
	_only(g.terraces, "home.terraces", said, func(v: Variant) -> bool: return v is String)
	if "terrace_1" not in g.terraces:
		said.append("home.terraces")
		g.terraces.push_front("terrace_1")
	_only(g.items, "home.items", said, func(v: Variant) -> bool: return v is Dictionary and v.get("id") is String)
	_only(g.plants, "home.plants", said, func(v: Variant) -> bool: return v is Dictionary and v.get("id") is String)
	var sim := Sim.new(content, 1)  # To ask what may stand where, one thing after another.
	sim.state = {"home": {"terraces": g.terraces, "items": [], "plants": []}, "shell": state.get("shell", Shell.fresh())}
	var taken := {}
	var most := int(g.next_uid) - 1
	for thing: Dictionary in g.items + g.plants:
		most = maxi(most, int(thing.uid) if is_number(thing.get("uid")) else 0)
	var number := func(thing: Dictionary) -> void:
		if not is_number(thing.get("uid")) or taken.has(int(thing.uid)):
			said.append("%s.uid" % thing.id)
			most += 1
			thing.uid = most
		taken[int(thing.uid)] = true
	var stands := func(thing: Dictionary) -> bool:
		return thing.get("tile") is Array and thing.tile.size() == 2 and thing.tile.all(is_number)
	for item: Dictionary in g.items + state.bag.stored_items:
		_thing(item, said)
	for item: Dictionary in state.bag.stored_items:  # Nothing hangs in a satchel, and under that name it could never be put out again.
		if item.id.begins_with(Hanging.MARK) and Hanging.can(item.id):
			said.append("%s in the satchel" % item.id)
			item.id = Hanging.of(item.id)
	var into_satchel := func(item: Dictionary) -> void:
		said.append("%s.tile" % item.id)
		if Groundwork.is_drawn(item):  # It was never a thing of its own, so what it cost comes back.
			Groundwork.hand_back(state, item)
			return
		for key: String in ["uid", "tile", "turn", "on"]:
			item.erase(key)
		item.id = Hanging.of(item.id)
		if item.id == Land.LAWN:
			item.id = Land.BOARDS
			state.bag.stored_items.append({"id": Land.SEED, "from_place": item.get("from_place", "long_sand"), "skin": null})
		state.bag.stored_items.append(item)
	var hung := []
	for item: Dictionary in _ground_first(g.items, content, stands, g.terraces):
		if not is_number(item.get("turn")):
			item.turn = 0
		if stands.call(item) and content.layer_of(item.id) == Content.WALL:
			number.call(item)
			hung.append(item)
		elif stands.call(item) and sim.can_place(item.id, Sim.tile_of(item), int(item.turn)):
			number.call(item)
			sim.state.home.items.append(item)
		else:
			into_satchel.call(item)
	var stages := int(content.rules.growth_stages)
	for plant: Dictionary in g.plants:
		_plant(plant, stages, now, said)
		var tile: Variant = Sim.tile_of(plant) if stands.call(plant) else null
		if tile == null or not sim.can_plant(tile, -1, plant.id):
			said.append("%s.tile" % plant.id)
			tile = _free_bed(sim, plant.id)
		if tile == null:
			state.bag.seeds[plant.id] = int(state.bag.seeds.get(plant.id, 0)) + 1
			continue
		plant.tile = [tile.x, tile.y]
		number.call(plant)
		sim.state.home.plants.append(plant)
	for item: Dictionary in Hanging.hang_all(sim, hung):  # Last, since a plant before a door sends it to another wall.
		into_satchel.call(item)
	GardenBed.settle(sim)
	g.items = sim.state.home.items  # What stands there. erase() would take any that is just like the one meant.
	g.plants = sim.state.home.plants
	for thing: Dictionary in g.items + g.plants:  # Counted again, because a number given just now is not in `most`.
		most = maxi(most, int(thing.uid))
	g.next_uid = maxi(int(g.next_uid), most + 1)


## What is laid beside the terraces comes before what stands on it, then rooms and the floors above them, and the nearest squares before those that join on.
static func _ground_first(items: Array, content: Content, stands: Callable, open: Array) -> Array:
	var squares := {}
	for item: Dictionary in items:
		if content.layer_of(item.id) == Content.LAND and stands.call(item):
			squares[Sim.tile_of(item)] = item
	var rooms := items.filter(func(i: Dictionary) -> bool: return House.is_house(i) and stands.call(i))
	if squares.is_empty() and rooms.is_empty():
		return items
	var out := []
	var reached := squares.keys().filter(func(t: Vector2i) -> bool:
		return Land.WAYS.any(func(way: Vector2i) -> bool: return Content.has_tile(Content.land_level(t, open), t + way)))
	while not reached.is_empty():
		var t: Vector2i = reached.pop_front()
		if squares.has(t):
			out.append(squares[t])
			squares.erase(t)
			for way in Land.WAYS:
				if Content.land_level(t + way, open) == Content.land_level(t, open):  # What lies beside another terrace hangs on that one.
					reached.append(t + way)
	for high: bool in [false, true]:
		out.append_array(rooms.filter(func(i: Dictionary) -> bool: return House.is_up(Sim.tile_of(i)) == high))
	var rest := items.filter(func(i: Dictionary) -> bool: return not out.any(func(o: Dictionary) -> bool: return is_same(o, i)))
	return out + Rooms.walls_last(rest, content)


## What is written down about a thing can be read, or it is left out.
static func _thing(item: Dictionary, said: PackedStringArray) -> void:
	if item.get("memory") != null and not item.memory is String:
		said.append("%s.memory" % item.id)
		item.erase("memory")
	if item.has("placed_utc") and not is_number(item.placed_utc):
		said.append("%s.placed_utc" % item.id)
		item.erase("placed_utc")
	for part: String in ["back", "roof_back"]:
		if item.has(part) and not (item[part] is Dictionary and item[part].values().all(func(n: Variant) -> bool: return is_number(n) and n >= 0 and n <= 9)):
			said.append("%s.%s" % [item.id, part])
			item[part] = {}
	if item.get("look") != null and not item.look is Dictionary:
		said.append("%s.look" % item.id)
		item.erase("look")
	if item.has("on") and not item.on is bool:
		said.append("%s.on" % item.id)
		item.erase("on")
	if item.has("other") and not item.other is bool:
		said.append("%s.other" % item.id)
		item.erase("other")
	if item.has("woven") and (Weaving.tidy(item.woven).is_empty() or Weaving.tidy(item.woven) != item.woven):
		said.append("%s.woven" % item.id)
		item.woven = Weaving.tidy(item.woven)
		if item.woven.is_empty():
			item.erase("woven")
	if item.get("holds") != null and not _is_one(item.holds):
		said.append("%s.holds" % item.id)
		item.erase("holds")
	if item.has("shows"):
		if item.shows is Array:
			_only(item.shows, "%s.shows" % item.id, said, func(id: Variant) -> bool: return id is String)
		else:
			said.append("%s.shows" % item.id)
			item.erase("shows")
	if item.has("pots"):
		if item.pots is Array:
			_only(item.pots, "%s.pots" % item.id, said, func(each: Variant) -> bool: return each is Dictionary and is_number(each.get("at")) and each.get("thing") is Dictionary and each.thing.get("id") is String)
			for each: Dictionary in item.pots:
				_thing(each.thing, said)
		else:
			said.append("%s.pots" % item.id)
			item.erase("pots")
	if item.get("look") is Dictionary:
		_look(item, said)
	if item.id == "feeder" and item.get("look") is Dictionary:
		var look: Dictionary = item.look
		for part: String in ["food", "left"]:
			if look.has(part) and not (look[part] is Array and look[part].all(func(id: Variant) -> bool: return id is String)):
				said.append("feeder.look.%s" % part)
				look[part] = []
		if look.get("eats_utc") != null and not is_number(look.eats_utc):
			said.append("feeder.look.eats_utc")
			look.eats_utc = null
	if item.id == Heap.ID and item.get("look") is Dictionary:
		for part: String in ["holds", "soil"]:
			if item.look.has(part) and not (is_number(item.look[part]) and item.look[part] >= 0 and item.look[part] <= Heap.MOST):
				said.append("%s.look.%s" % [item.id, part])
				item.look.erase(part)
	Refine.mend(item, said)
	Salt.mend(item, said)
	Boxes.mend(item, said)
	Wheel.mend(item, said)
	RopePosts.mend(item, said)
	if item.has("egg") and not item.egg is bool:  # See core/young.gd.
		said.append("%s.egg" % item.id)
		item.erase("egg")
	if House.is_house(item) and not House.mend(item):
		said.append("%s.made_of" % item.id)
	for part: String in ["given", "brought"]:
		if item.has(part) and not item[part] is Dictionary:
			said.append("%s.%s" % [item.id, part])
			item.erase(part)
	Stages.mend(item, said)
	Layered.mend(item, said)
	GlassGarden.mend(item, said)
	ClayThings.mend(item, said)
	BathHouse.mend(item, said)
	SailBoat.mend(item, said)


## What is kept on a thing: each in a place of its own, so a place whose dish or flower can't be read is a free one.
static func _look(item: Dictionary, said: PackedStringArray) -> void:
	var look: Dictionary = item.look
	if Arranging.is_holder(item):
		Arranging.mend_look(look, item.id, said)
	if Bouquets.is_one(item):
		Bouquets.mend_look(look, said)
	if Holds.ROOM.has(item.id) and look.has("on"):
		if not look.on is Array:
			said.append("%s.look.on" % item.id)
			look.erase("on")
		else:
			for i: int in look.on.size():
				var each: Variant = look.on[i]
				if each != null and not _is_one(each):
					said.append("%s.look.on[%d]" % [item.id, i])
					look.on[i] = null
				elif each != null:
					if not is_number(each.get("t")):
						said.append("%s.look.on[%d].t" % [item.id, i])
						each.t = 0.0
					if each.has("done") and not is_number(each.done):
						said.append("%s.look.on[%d].done" % [item.id, i])
						each.erase("done")
					if each.kind == "thing" and not (each.get("item") is Dictionary and each.item.get("id") is String):
						said.append("%s.look.on[%d].item" % [item.id, i])
						each.item = {"id": each.id, "from_place": "long_sand", "skin": null}
					elif each.kind == "thing":
						_thing(each.item, said)
	if look.has("card") and not is_number(look.card):  # Which picture out of the album a frame shows. One nobody has is no fault: it may be put back.
		said.append("%s.look.card" % item.id)
		look.erase("card")
	if look.has("photo") and not (look.photo is String and look.photo.length() <= 20 and look.photo.is_valid_int()):  # The same, of the player's own pictures. They are on one phone and the home may be on another.
		said.append("%s.look.photo" % item.id)
		look.erase("photo")
	if item.id in Meals.TABLES and look.has("tea"):  # The pot in the middle. One of a newer build is left as it is.
		if look.tea is Dictionary and look.tea.get("id") is String:
			if look.tea.get("skin") != null and not look.tea.skin is String:
				said.append("%s.look.tea.skin" % item.id)
				look.tea.skin = null
			_thing(look.tea, said)
		else:
			said.append("%s.look.tea" % item.id)
			look.erase("tea")
	if item.id == TileLay.ID:
		TileLay.mend(item, said)
	if Dried.IN.has(item.id) and look.has("dried"):
		if look.dried is Array:
			_only(look.dried, "%s.look.dried" % item.id, said, func(id: Variant) -> bool: return id is String)
		else:
			said.append("%s.look.dried" % item.id)
			look.erase("dried")
	if item.id == "picnic_blanket" and look.has("dishes"):
		if look.dishes is Array:
			_only(look.dishes, "%s.look.dishes" % item.id, said, func(id: Variant) -> bool: return id is String)
		else:
			said.append("%s.look.dishes" % item.id)
			look.erase("dishes")


## Something that can be held, given or stood somewhere.
static func _is_one(v: Variant) -> bool:
	return v is Dictionary and v.get("kind") is String and v.get("id") is String


## What is on its way to somebody, and visits to friends who are out (core/visits.gd). A present whose record can't be read
## comes back to the satchel.
static func _presents(state: Dictionary, content: Content, said: PackedStringArray) -> void:
	var friends: Dictionary = state.friends
	if friends.has("on_way") and not friends.on_way is Array:
		said.append("friends.on_way")
		friends.erase("on_way")
	for sent: Variant in friends.get("on_way", []):
		if sent is Dictionary and sent.has("item"):
			if not (sent.item is Dictionary and sent.item.get("id") is String):
				said.append("friends.on_way.item")
				sent.erase("item")
				continue
			_thing(sent.item, said)
			if not _is_one(sent):
				said.append("friends.on_way.id")
				sent.merge({"kind": "stored", "id": sent.item.id}, true)
	_only(friends.get("on_way", []), "friends.on_way", said, _is_one)
	for key: String in ["writes", "airs", "served", "pushes"]:
		if friends.has(key) and not friends[key] is bool:  # Off, until they turn it on again.
			said.append("friends." + key)
			friends.erase(key)
	if friends.has("agreed") and not (friends.agreed is int or friends.agreed is float):
		said.append("friends.agreed")
		friends.erase("agreed")
	if friends.has("unread") and not friends.unread is Array:
		said.append("friends.unread")
		friends.erase("unread")
	_only(friends.get("unread", []), "friends.unread", said, func(v: Variant) -> bool: return v is String)
	Along.mend(friends, said)
	if friends.has("away") and not friends.away is Dictionary:
		said.append("friends.away")
		friends.erase("away")
	if not friends.has("away"):
		return
	var sim := Sim.new(content, 1)
	sim.state = state
	var comes_back := func(gift: Variant) -> void:
		if _is_one(gift):
			Kitchen.ensure(sim)
			Friends.receive(sim, gift)
	var away: Dictionary = friends.away
	for key: String in Visits.EMPTY:
		if (away.has(key) or away.size() >= Visits.EMPTY.size()) and not _alike(away.get(key), Visits.EMPTY[key]):  # A home from before there was one gets it from Visits.of.
			said.append("friends.away." + key)
			away[key] = Visits.EMPTY[key].duplicate(true) if Visits.EMPTY[key] is Dictionary or Visits.EMPTY[key] is Array else Visits.EMPTY[key]
	var lock: Dictionary = away.get("lock", {})
	if not lock.is_empty() and not (lock.get("open") is String and lock.get("shut") is String):
		said.append("friends.away.lock.open")
		away.lock = {}
	elif not lock.is_empty() and "friends.away.code" in said:  # The code goes with the lock.
		away.code = Visits.code_for(lock.shut)
	for key: String in ["let_go", "prints", "paired", "gone", "given_up"]:
		_only(away.get(key, []), "friends.away." + key, said, func(v: Variant) -> bool:
			return v is String if key != "prints" else v is Dictionary and ["from", "t", "until_utc"].all(func(k: String) -> bool: return is_number(v.get(k))))
	if away.has("icloud"):
		if not away.icloud is Array:
			said.append("friends.away.icloud")
			away.icloud = []
		_only(away.icloud, "friends.away.icloud", said, func(v: Variant) -> bool: return v is String)
	if away.has("off_icloud") and not away.off_icloud is bool:  # Then it is all listed once more.
		said.append("friends.away.off_icloud")
		away.erase("off_icloud")
	if away.has("lapsed") and not away.lapsed is bool:
		said.append("friends.away.lapsed")
		away.erase("lapsed")
	if away.has("gate_utc") and not is_number(away.gate_utc):
		said.append("friends.away.gate_utc")
		away.erase("gate_utc")
	for p: Dictionary in away.get("prints", []):
		if not p.has("tile"):
			p.tile = null  # Then they are by the gate.
	_keep(away.get("door", {}), "friends.away.door", said, func(v: Variant) -> bool: return v is Dictionary and v.get("code") is String and is_number(v.get("n")))
	for place: Dictionary in away.get("door", {}).values():
		if place.has("g") and not is_number(place.g):
			said.append("friends.away.door.g")
			place.erase("g")
	_only(away.get("knocks", []), "friends.away.knocks", said, func(v: Variant) -> bool: return v is Dictionary and v.get("code") is String and is_number(v.get("slot")))
	for k: Dictionary in away.get("knocks", []):
		_fill(k, {"name": ""}, "friends.away.knocks", said)
		_texts(k, ["shut"], "friends.away.knocks", said)
	_only(away.get("invites", []), "friends.away.invites", said, func(v: Variant) -> bool: return v is Dictionary and v.get("code") is String and is_number(v.get("until_utc")))
	if not away.get("own", {}).is_empty() and not (away.own.get("key") is String and away.own.get("text") is String):
		said.append("friends.away.own")
		away.own = {}
	_only(away.get("back", []), "friends.away.back", said, func(v: Variant) -> bool:
		if v is Dictionary and _is_one(v.get("gift")) and v.get("home") is String and v.get("note") is String and ["to", "slot", "n"].all(func(k: String) -> bool: return is_number(v.get(k))):
			return true
		if v is Dictionary:
			comes_back.call(v.get("gift"))
		return false)
	for b: Dictionary in away.get("back", []):
		_own(b, "friends.away.back", said)
		_fill(b, {"tile": [2, 4]}, "friends.away.back", said)
		if b.has("saved") and not (is_number(b.saved) and is_number(b.get("asked_utc"))):
			said.append("friends.away.back.saved")
			b.erase("saved")
	_only(away.get("pals", []), "friends.away.pals", said, func(v: Variant) -> bool:
		if v is Dictionary and v.get("code") is String:
			return true
		if v is Dictionary and v.get("acts") is Array:
			for act: Variant in v.acts:
				if act is Dictionary:
					comes_back.call(act.get("gift"))
		return false)
	var most := int(away.get("next_uid", 1)) - 1
	for pal: Dictionary in away.get("pals", []):
		most = maxi(most, int(pal.uid) if is_number(pal.get("uid")) else 0)
	for pal: Dictionary in away.get("pals", []):
		if not is_number(pal.get("uid")):
			said.append("friends.away.pals.uid")
			most += 1
			pal.uid = most
		_pal(pal, comes_back, said)
	if most >= int(away.get("next_uid", 1)):
		said.append("friends.away.next_uid")
		away.next_uid = most + 1


static func _pal(pal: Dictionary, comes_back: Callable, said: PackedStringArray) -> void:
	var where := "friends.away.pals"
	_fill(pal, {"name": "", "since_utc": 0.0, "slot": -1, "n": 0, "sent": 0, "acts": []}, where, said)
	_texts(pal, ["key", "has", "shut", "inv", "fruit"], where, said)
	if pal.has("yes") and not (pal.yes is Dictionary and pal.yes.get("key") is String and pal.yes.get("text") is String):
		said.append(where + ".yes")
		pal.erase("yes")
	if pal.has("bells") and not (pal.bells is Dictionary and pal.bells.values().all(func(v: Variant) -> bool: return v is String)):
		said.append(where + ".bells")
		pal.erase("bells")
	for key: String in ["air", "air_out"]:
		var inside := ["x", "w"] if key == "air" else ["key", "text"]
		if pal.has(key) and not (pal[key] is Dictionary and inside.all(func(k: String) -> bool: return pal[key].get(k) is String)):
			said.append("%s.%s" % [where, key])
			pal.erase(key)
	if pal.has("mute") and not pal.mute is bool:  # They stay unread. The player can change that.
		said.append(where + ".mute")
		pal.mute = true
	if pal.has("lines") and not pal.lines is Array:
		said.append(where + ".lines")
		pal.erase("lines")
	_only(pal.get("lines", []), where + ".lines", said, func(v: Variant) -> bool: return v is Dictionary and v.get("x") is String and is_number(v.get("n")) and is_number(v.get("at_utc")))
	if pal.has("cards") and not pal.cards is Array:
		said.append(where + ".cards")
		pal.erase("cards")
	_only(pal.get("cards", []), where + ".cards", said, func(v: Variant) -> bool: return v is Dictionary and v.get("x") is String and v.get("r") is String and is_number(v.get("n")) and is_number(v.get("at_utc")))
	for key: String in ["rung", "rung_page", "rung_line", "rang_utc", "aired_utc", "heard", "carded"]:
		if pal.has(key) and not is_number(pal[key]):
			said.append("%s.%s" % [where, key])
			pal.erase(key)
	for key: String in ["tried", "seen_utc", "visited_utc"]:
		if pal.get(key) != null and not is_number(pal[key]) or key == "tried" and pal.has(key) and pal[key] == null:
			said.append("%s.%s" % [where, key])
			pal.erase(key)
	_only(pal.acts, where + ".acts", said, func(v: Variant) -> bool:
		if not v is Dictionary:
			return false
		var sound: bool = v.get("do") is String and is_number(v.get("n"))
		if sound and v.do == "gift":
			sound = _is_one(v.get("gift")) and v.get("tile") is Array
		elif sound and v.do == "water":
			sound = is_number(v.get("uid")) and is_number(v.get("stage"))
		if not sound:
			comes_back.call(v.get("gift"))
		return sound)
	for act: Dictionary in pal.acts:
		_own(act, where + ".acts", said)


## What was in a present as it lay in the satchel. If any of that can't be read, the present itself says what it was.
static func _own(present: Dictionary, where: String, said: PackedStringArray) -> void:
	if not present.has("own"):
		return
	var sound: bool = present.own is Array and present.own.all(func(p: Variant) -> bool:
		return _is_one(p) and (p.kind != "stored" or p.get("item") is Dictionary and p.item.get("id") is String) and (p.kind != "potted" or p.get("plant") is Dictionary))
	if not sound:
		said.append(where + ".own")
		present.erase("own")
		return
	for piece: Dictionary in present.own:
		if piece.has("item"):
			_thing(piece.item, said)


static func _texts(part: Dictionary, keys: Array, where: String, said: PackedStringArray) -> void:
	for key: String in keys:
		if part.has(key) and not part[key] is String:
			said.append("%s.%s" % [where, key])
			part.erase(key)


## A plant has all that growing takes.
static func _plant(plant: Dictionary, stages: int, now: float, said: PackedStringArray) -> void:
	for key: String in {"stage": 0, "cared_this_stage": false, "from_place": "", "planted_utc": 0.0}:
		if not _alike(plant.get(key), {"stage": 0, "cared_this_stage": false, "from_place": "", "planted_utc": 0.0}[key]):
			said.append("%s.%s" % [plant.id, key])
			plant[key] = {"stage": 0, "cared_this_stage": false, "from_place": "long_sand", "planted_utc": now}[key]
	for key: String in ["stage_ready_utc", "gift_ready_utc"]:
		if not is_number(plant.get(key)):
			plant[key] = null
	if plant.has("rich") and not (is_number(plant.rich) and plant.rich >= 1 and plant.rich <= Heap.TIMES):
		said.append("%s.rich" % plant.id)
		plant.erase("rich")
	var grown := int(plant.stage) >= stages
	if grown and plant.gift_ready_utc == null or not grown and plant.stage_ready_utc == null and (int(plant.stage) > 0 or plant.cared_this_stage):
		said.append("%s.waits" % plant.id)
		plant["gift_ready_utc" if grown else "stage_ready_utc"] = now


static func _free_bed(sim: Sim, plant_id := "") -> Variant:
	for id: String in sim.state.home.terraces:
		for r: Rect2i in Content.parts_of(id) if not Content.ROOM_RECTS.has(id) else []:
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					if sim.can_plant(Vector2i(x, y), -1, plant_id):
						return Vector2i(x, y)
		for tile in Content.land_tiles(id, sim.state.home.terraces):
			if sim.can_plant(tile, -1, plant_id):
				return tile
	return null
