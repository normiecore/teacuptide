class_name Kin
extends RefCounted
## Animals who know you: those that have settled in the garden, and a little one that turns up alone and is raised here.
## Each has a name once it is given one, a favourite to find out, and a page with what has happened to it. play/kin.gd shows
## it, and the words are in data/kin.json.
##
## Nothing here ever goes down, and being away only makes it wait: a day counts when somebody was there and kind on it.
## A little one asks for one thing a day. Any kindness at all makes the day count, and doing what it asked for may have it
## bring something the next time.
##
## Saved as state.kin = {mine, next_uid, news, came}. Each of `mine` is {uid, id, kind, name, from, parents, came_utc, age,
## cared, shared, day, done, pleased, want, met, favourite, knows, made, moments, lives, who, nature}:
##   id        whom it is in data/wildlife.json, and `kind` which of its colourings, by id, so that young can take after it
##   from      "alone", "settled" (then `creature` is its id in content.json), or "born" here (core/young.gd), with the uids of
##             `parents` and their `creature`
##   cared     days somebody was kind to it, which is what it grows by. `shared` counts them after it is grown, too
##   made      what the player made for it: {bowl: look, nest: look}, as core/pottery.gd saves a pot
##   lives     where: "home", or one day a place
##   who       its character, by id, or "" for one with no part in a story. What has come of that is not kept here
##   nature    how it is, by id: what it says and does by itself goes by this. While it is "", nature_of() says
##   job       what it does about the garden by itself, with `can`, `seen` and `did`: see core/jobs.gd
## What it wears is not here: that stays with all other clothes (core/wardrobe.gd), under key().

const GROWS := {"young": 7, "grown": 14}  ## Days somebody was kind to it,
const BORN_GROWS := {"young": 3, "grown": 7}  ## and for whoever has a parent here to learn from.
const HOUSE := {"bowl": "clay_bowl", "nest": "clay_nest"}
const WHEEL := "potters_wheel"
const RUNS := 2  ## Shared days before it comes running,
const FOLLOWS := 4  ## and before it keeps you company in the garden.
const FULL := 8  ## Things in the garden with which somebody may turn up on the very first visit,
const SETTLED := 25.0 * 60.0  ## and how long that visit has lasted. Sooner, the sea in the shell, the hut and the first neighbours are news enough.
const MOMENTS := 24  ## As many as are kept.
const SEATS := {"tree_frog": "water", "gull": "perch", "water_dragon": "stone", "honeyeater": "nectar", "flying_fox": "line", "penguin": "burrow"}
const USUAL := {"uid": 0, "id": "quokka", "kind": "", "name": "", "from": "alone", "creature": "", "parents": [], "came_utc": 0.0, "age": "grown", "cared": 0,
	"shared": 0, "day": "", "done": false, "pleased": false, "want": "", "met": true, "favourite": "", "knows": false, "made": {}, "moments": [], "lives": "home",
	"who": "", "nature": "", "job": "", "can": [], "seen": {}, "did": 0}

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kin.json"))


static func ensure(sim: Sim) -> void:
	of(sim)


static func of(sim: Sim) -> Dictionary:
	if not sim.state.has("kin"):
		sim.state.kin = {}
	var k: Dictionary = sim.state.kin
	if k.size() < 3:
		k.merge({"mine": [], "next_uid": 1, "news": []})
	return k


## Those this version knows how to show. Any others stay in the save untouched.
static func mine(sim: Sim) -> Array:
	return of(sim).mine.filter(func(c: Dictionary) -> bool: return Wildlife.all().has(c.id))


## The ones that go about the garden by themselves, and are not one of the regulars with a place of its own.
static func about(sim: Sim) -> Array:
	return mine(sim).filter(func(c: Dictionary) -> bool: return c.from != "settled" and c.lives == "home")


static func by_uid(sim: Sim, uid: int) -> Dictionary:
	for c: Dictionary in of(sim).mine:
		if int(c.uid) == uid:
			return c
	return {}


## What it is called anywhere else in the save. A uid is never given to anybody else. One of the animals with a name, once
## the player knows who that is, is the same at home as ashore, and so has the same clothes.
static func key(c: Dictionary) -> String:
	var who := _who(c)
	return "named:" + who if c.from == "settled" and c.name != "" and Named.all().has(who) else _number(c)


static func _number(c: Dictionary) -> String:
	return "animal:%d" % int(c.uid)


## How it is, always the same for the same one.
static func nature_of(c: Dictionary) -> String:
	return c.nature if Face.NATURES.has(c.nature) else Face.nature_for("%s %d" % [c.id, int(c.uid)])


static func settled(sim: Sim, creature: String) -> Dictionary:
	for c: Dictionary in of(sim).mine:
		if c.from == "settled" and c.creature == creature:
			return c
	return {}


## The one being raised, or {}.
static func little(sim: Sim) -> Dictionary:
	for c: Dictionary in about(sim):
		if c.age != "grown":
			return c
	return {}


static func called(c: Dictionary) -> String:
	if c.name != "":
		return c.name
	return ("the little " if c.age != "grown" else "the ") + _plain(c)


static func _plain(c: Dictionary) -> String:
	var one := Wildlife.inside(Wildlife.everyday(c.id, Wildlife.number(c.id, c.kind)))
	return one + "s" if is_many(c) else one


## The name that whoever has a part in the story has in every home, so that players can talk about them, or "".
static func own_name(c: Dictionary) -> String:
	var who := _who(c)
	return data.characters.get(who, Named.about(who)).get("name", "")


static func _who(c: Dictionary) -> String:
	return c.who if c.who != "" else data.settled.get(c.creature, {}).get("who", "")


## Whether it is an animal with a name of its own, which nobody asks the player for.
static func is_somebody(c: Dictionary) -> bool:
	return _who(c) != ""


## What it may be called, the best first. A single young one isn't given a name made for two.
static func names(c: Dictionary) -> Array:
	var about: Dictionary = data.settled.get(c.creature, {})
	return [[] if about.get("many", false) and not is_many(c) else about.get("called", []), data.names]


static func is_many(c: Dictionary) -> bool:
	return c.from != "born" and data.settled.get(c.creature, {}).get("many", false)


## A line about it in data/kin.json: one with _many for two who go by one name, or with _born for one that hatched here, which
## may have no ears or hands to speak of. Any other has the usual one.
static func line(lines: Dictionary, what: String, c: Dictionary) -> String:
	for more: String in (["_many"] if is_many(c) else []) + (["_born"] if c.from == "born" else []):
		if lines.has(what + more):
			return what + more
	return what


## Which colouring it has, as a number for Animal.make().
static func colouring(c: Dictionary) -> int:
	var kinds: Array = Wildlife.all()[c.id].kinds
	for i in kinds.size():
		if kinds[i].id == c.kind:
			return i
	return 0


static func likes(c: Dictionary) -> Array:
	return data.settled.get(c.creature, {}).get("likes", []) if c.from in ["settled", "born"] else data.alone.get(c.id, {}).get("likes", [])


## Whether this can be somebody's favourite: always one that can be had. A crossed flower, a fruit tree or one from a cutting
## only once it has grown up here.
static func _within_reach(sim: Sim, id: String) -> bool:
	return UsesOf.has_had(sim, id) or not (Crosses.is_one(id) or Fruits.is_one(id) or Cuttings.is_one(id))


# --- Coming to live here ------------------------------------------------------------------------------------------


static func _new(sim: Sim, id: String, from: String, now: float, more := {}) -> Dictionary:
	var k := of(sim)
	var c := USUAL.duplicate(true)
	c.merge({"uid": int(k.next_uid), "id": id, "from": from, "came_utc": now, "day": Crabs.day_of(now)}, true)
	c.merge(more, true)
	k.next_uid = int(k.next_uid) + 1
	if from == "settled":  # As it is drawn in the garden (world/home.gd).
		c.kind = Wildlife.all()[id].kinds[0].id
	# Worked out from the home, so that the same animal comes however often this is asked.
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s %s %d" % [sim.state.save_id, id, int(c.uid)])
	if c.kind == "":
		var kinds: Array = Wildlife.all()[id].kinds
		var at: float = r.randf() * kinds.reduce(func(sum: float, each: Dictionary) -> float: return sum + float(each.share), 0.0)
		for each: Dictionary in kinds:
			c.kind = each.id
			at -= float(each.share)
			if at <= 0.0:
				break
	var can := likes(c).filter(func(p: String) -> bool: return sim.content.plants.has(p) and _within_reach(sim, p))
	c.favourite = can[r.randi() % can.size()] if not can.is_empty() else ""
	k.mine.append(c)
	_note(c, {"alone": "came", "born": "hatched_here"}.get(from, "moved_in"), now)
	sim.dirty = true
	return c


## Whether it is time for somebody small to turn up: there is a garden to turn up in, and the first things to do are done.
static func is_due(sim: Sim, now: float) -> bool:
	return mine(sim).all(func(c: Dictionary) -> bool: return c.from != "alone") and not of(sim).get("came", false) \
			and sim.seen("made") and sim.seen("planted") and (Story.on and Story.part(sim) == 0 or sim.seen("nudged") and (int(sim.state.visit.number) > 1 or sim.things_placed() >= FULL and now - sim.state.visit.started_utc >= SETTLED))


static func arrive(sim: Sim, now: float) -> Dictionary:
	of(sim).came = true
	return _new(sim, "quokka", "alone", now, {"age": "little", "met": false, "who": "little_one"})


## Somebody has walked up to it. Now there is a reason for a wheel, so everybody knows how to make one.
static func meet(sim: Sim, c: Dictionary, now: float) -> void:
	c.met = true
	Wildlife.meet(sim, c.id, colouring(c), now)
	Patterns.learn(sim, WHEEL, now)
	Patterns.shown(sim, WHEEL)
	sim.dirty = true


# --- What it wants ------------------------------------------------------------------------------------------------


## Where it can get to. Animals don't climb stairs.
static func _at_home(sim: Sim, id: String) -> bool:
	return Rooms.garden(sim).items.any(func(i: Dictionary) -> bool: return i.id == id and not House.is_up(Sim.tile_of(i)))


## Whether a bowl or a nest it has yet to try stands where it can get to it. Then there is nothing left to make: it goes there
## by itself (play/kin.gd).
static func stands(sim: Sim, what: String) -> bool:
	return Rooms.garden(sim).items.any(func(i: Dictionary) -> bool:
		return i.id == HOUSE.get(what, "") and i.get("look") is Dictionary and not i.get("egg", false) and not House.is_up(Sim.tile_of(i)) and not Arranging.holds_any(i) and not Salt.is_in(i))  # Not out of a vase, nor the sea.


## The one of these that stands on a floor above, where nobody can use it, or {}. A nest with an egg in it is where it should be.
static func upstairs(sim: Sim, id: String) -> Dictionary:
	for item: Dictionary in Rooms.garden(sim).items:
		if item.id == id and House.is_up(Sim.tile_of(item)) and not item.get("egg", false):
			return item
	return {}


## The one thing it would like now: meet, bowl, name, nest, water, food, stroke, or "" when it has all it wants. Only a
## little one asks.
static func wish(sim: Sim, c: Dictionary) -> String:
	if c.from == "settled" or c.age == "grown" and c.made.has("bowl"):
		return ""
	if not c.met:
		return "meet"
	if c.from == "born":
		if c.age == "grown":
			return ""
		if c.name == "":
			return "name"
	elif not c.made.has("bowl") and not _is_in_story(sim, c):
		return "bowl"
	if c.name == "":
		return "name"
	if _is_in_story(sim, c):
		return ""
	if c.from != "born" and not c.made.has("nest") and int(c.cared) > 0:
		return "nest"
	if c.pleased or c.want == "":
		return ""
	# What it asked for this morning may have been put away or used up since.
	if c.want == "water" and not _at_home(sim, HOUSE.bowl) or c.want == "food" and not _has_food(sim, c):
		return "stroke"
	return c.want


## With the main story on, what the little one needs comes from that (data/story/jobs_0.json) until its first night is over, and its
## own bowl once somebody has asked about it.
static func _is_in_story(sim: Sim, c: Dictionary) -> bool:
	return Story.on and c.who == "little_one" and not c.made.has("bowl") and not Deeds.met(sim, [{"chapter": "marram:room"}])


static func _has_food(sim: Sim, c: Dictionary) -> bool:
	var can := likes(c)
	var now := float(sim.state.last_seen_utc)  # What is grown but not ripe yet can't be picked for anybody.
	return sim.state.bag.gifts.keys().any(func(id: String) -> bool: return id in can) or Rooms.plants(sim).any(func(p: Dictionary) -> bool: return p.id in can and sim.has_gift(p, now))


## What someone who moved in has nowhere to be without, as a word in `page.seats`, when there is none in the garden. Otherwise
## "". The one who put it away may not know that this is why nobody is there.
static func misses(sim: Sim, c: Dictionary) -> String:
	var tag: String = SEATS.get(c.creature, "") if c.from == "settled" else ""
	var at := Rooms.garden(sim)
	if tag == "" or tag == "nectar" and at.plants.any(func(p: Dictionary) -> bool: return sim.is_grown(p) and tag in sim.content.plants.get(p.id, {}).get("tags", [])) \
			or at.items.any(func(i: Dictionary) -> bool: return tag in sim.content.objects.get(i.id, {}).get("tags", [])):
		return ""
	return tag


## What the wheel should make next: "bowl" or "nest" for whoever is waiting for one, or "".
static func wants_made(sim: Sim) -> String:
	for c: Dictionary in about(sim):
		var what := wish(sim, c)
		if HOUSE.has(what) and not stands(sim, what) and sim.stored_count(HOUSE[what]) == 0 and upstairs(sim, HOUSE[what]).is_empty():
			return what
	return ""


## How many of the things for a wheel are in the satchel, and how many it takes.
static func wheel_parts(sim: Sim) -> Array:
	var cost: Dictionary = sim.content.objects[WHEEL].cost
	var out := [0, 0]
	for m: String in cost:
		out[0] += mini(int(sim.state.bag.materials.get(m, 0)), int(cost[m]))
		out[1] += int(cost[m])
	return out


## Whether bowls and nests can be made at all: once there is somebody to make them for.
static func makes_for(sim: Sim) -> bool:
	return about(sim).any(func(c: Dictionary) -> bool: return c.met)


# --- Being kind ---------------------------------------------------------------------------------------------------


## Something kind was done: stroke, food or water. Any number of times is fine, and the first on a day makes it count.
## Returns whether that was what it had asked for.
static func be_kind(sim: Sim, c: Dictionary, what: String) -> bool:
	var asked := wish(sim, c) == what
	if not c.done:
		c.done = true
		c.shared = int(c.shared) + 1
	if asked:
		c.pleased = true
	sim.dirty = true
	return asked


## One picked thing out of the satchel. "" if there was none, or: not_that, likes, favourite (found out just now),
## favourite_again.
static func feed(sim: Sim, c: Dictionary, plant: String, now: float) -> String:
	var gifts: Dictionary = sim.state.bag.gifts
	if int(gifts.get(plant, 0)) < 1:
		return ""
	if plant not in likes(c):
		return "not_that"
	gifts[plant] = int(gifts[plant]) - 1
	if gifts[plant] == 0:
		gifts.erase(plant)
	be_kind(sim, c, "food")
	if plant != c.favourite:
		return "likes"
	c.pleased = true
	if c.knows:
		return "favourite_again"
	c.knows = true
	_note(c, "favourite", now, plant)
	return "favourite"


static func give_name(sim: Sim, c: Dictionary, name: String, now: float) -> void:
	if c.name == "":
		_note(c, "named", now)
	c.name = name
	sim.dirty = true


## A bowl or a nest it hasn't had before stands in the garden. Returns whether it is the first of its sort.
static func use(sim: Sim, c: Dictionary, what: String, look: Dictionary, now: float) -> bool:
	var first: bool = not c.made.has(what)
	c.made[what] = Pottery.tidy(look)
	if what == "bowl" and c.who == "little_one":
		sim.mark_seen("story:bowl")
	if first:
		_note(c, what, now)
	be_kind(sim, c, what)
	c.pleased = true
	return first


static func _note(c: Dictionary, what: String, now: float, thing := "") -> void:
	c.moments.append({"what": what, "t": now, "thing": thing})
	if c.moments.size() > MOMENTS:  # The oldest thing it brought makes room. What only happens once stays.
		for i in c.moments.size():
			if c.moments[i].what == "brought":
				c.moments.remove_at(i)
				break


static func has_been(c: Dictionary, what: String) -> bool:
	return c.moments.any(func(m: Dictionary) -> bool: return m.what == what)


## The first time it comes running is worth remembering.
static func came_near(sim: Sim, c: Dictionary, now: float) -> void:
	if not has_been(c, "near"):
		_note(c, "near", now)
		sim.dirty = true


# --- From day to day ----------------------------------------------------------------------------------------------


## Call about once a second while the game is open, and once on coming back.
static func step(sim: Sim, now: float) -> void:
	for id: String in data.settled:
		if sim.creature_step(id) == "settled" and settled(sim, id).is_empty():
			_new(sim, data.settled[id].is, "settled", float(sim.state.creatures[id].since_utc), {"creature": id, "day": Crabs.day_of(now)})
	Young.step(sim, now)
	var today := Crabs.day_of(now)
	for c: Dictionary in mine(sim):
		if c.from == "settled" and colouring(c) != 0:  # Older builds gave it another on its page than in the garden.
			c.kind = Wildlife.all()[c.id].kinds[0].id
			sim.dirty = true
		if c.day != today:
			_new_day(sim, c, today, now)
		if not is_somebody(c):
			if c.name == "" and c.from in ["settled", "born"]:  # It comes with one, and the player can give it another on its page.
				c.name = Given.pick(sim, names(c), int(c.uid))
				sim.dirty = true
			continue
		if c.name == "" and c.from == "settled" and Named.is_met(sim, _who(c)):
			c.name = own_name(c)  # It was his before he came, so nothing is written down.
			sim.dirty = true
		elif c.name not in ["", own_name(c)]:  # Players could name the little one themselves for a while.
			c.name = own_name(c)
			sim.dirty = true
		if key(c) != _number(c):  # What they were given at home before that was known, or in an older build.
			Wardrobe.move_over(sim, _number(c), key(c))
	_seen_in_the_dunes(sim, now)


## Somebody in the dunes takes notice of the little one, once: when the player goes there after it has a name, or the day
## after the place is thriving. What comes of that is in core/named.gd.
static func _seen_in_the_dunes(sim: Sim, now: float) -> void:
	if Named.did(sim, "marram", "saw") > 0 or not mine(sim).any(func(c: Dictionary) -> bool: return c.who == "little_one" and c.name != ""):
		return
	if Story.on:  # There it is outside the hut, once she has come to look for the player.
		if sim.seen("told:hut") and Named.is_met(sim, "marram"):
			Named.do(sim, "marram", "saw", now)
		return
	var thriving := Revive.step(sim, "dunes") >= Revive.LAST and Crabs.day_of(float(sim.state.revive.dunes.since_utc)) < Crabs.day_of(now)
	if sim.walked_in == "dunes" or thriving:
		Named.do(sim, "marram", "saw", now)


static func _new_day(sim: Sim, c: Dictionary, today: String, now: float) -> void:
	var kind: bool = c.done
	var pleased: bool = c.pleased
	c.day = today
	c.done = false
	c.pleased = false
	sim.dirty = true
	if c.from == "settled":
		return
	for item: Dictionary in Rooms.items(sim):  # Drunk, by now.
		if item.id == HOUSE.bowl and item.get("look") is Dictionary:
			item.look.full = false
	if kind and c.met:
		c.cared = int(c.cared) + 1
	Jobs.new_day(sim, c, now)
	var next: String = {"little": "young", "young": "grown"}.get(c.age, "")
	if next != "" and c.name != "" and int(c.cared) >= int((BORN_GROWS if c.from == "born" else GROWS)[next]):
		c.age = next
		_note(c, next, now)
		_tell(sim, c, "grew_" + next)
	elif pleased and int(c.cared) > 1:
		_bring(sim, c, now)
	if c.age != "grown" and c.met:
		var asks := ["food", "water", "stroke"]
		c.want = asks[(int(c.cared) + int(c.uid)) % asks.size()]


## It has found something: a seed of what grows round here and not yet at home, or else something to make things from.
static func _bring(sim: Sim, c: Dictionary, now: float) -> void:
	var bag: Dictionary = sim.state.bag
	var place: String = sim.state.crab.place
	var area: String = sim.content.places[place].area
	var seeds: Array = sim.content.plants.keys().filter(func(id: String) -> bool:
		var about_it: Dictionary = sim.content.plants[id]
		return about_it.area == area and Fleece.grows(sim, id) and not about_it.has("first_at") and int(bag.seeds.get(id, 0)) == 0 and not Rooms.plants(sim).any(func(p: Dictionary) -> bool: return p.id == id))
	var pick := absi(hash("%s %d %d" % [sim.state.save_id, int(c.uid), int(c.cared)]))
	if not seeds.is_empty() and pick % 3 > 0:
		var seed_: String = seeds[pick % seeds.size()]
		bag.seeds[seed_] = 1
		bag.seed_sources[seed_] = place
		_note(c, "brought", now, "seed")
		_tell(sim, c, "brought", "seed")
		return
	var stuff: String = ["driftwood", "stone", "fibre"][pick % 3]
	bag.materials[stuff] = int(bag.materials.get(stuff, 0)) + 2
	bag.material_sources[stuff] = place
	_note(c, "brought", now, stuff)
	_tell(sim, c, "brought", stuff)


static func _tell(sim: Sim, c: Dictionary, what: String, thing := "") -> void:
	of(sim).news.append({"uid": int(c.uid), "what": what, "thing": thing})


## What has happened that nobody has been told, one after another. Hearing it takes it away.
static func news(sim: Sim) -> Array:
	var out: Array = of(sim).news
	if not out.is_empty():
		of(sim).news = []
		sim.dirty = true
	return out


## What something it brought or likes is called, inside a sentence.
static func thing_name(sim: Sim, thing: String) -> String:
	return {"pick": "picking", "water": "watering", "carry": "carrying", "seed": "a seed", "driftwood": "some driftwood", "stone": "two good stones", "fibre": "some long grass"}.get(thing, sim.content.plants.get(thing, {}).get("gift", "something"))


## The phone's clock went backwards. A day gone back over doesn't count twice, and none is lost.
static func shift(sim: Sim, by: float) -> void:
	Young.shift(sim, by)
	var now: float = sim.state.last_seen_utc + by
	for c: Dictionary in of(sim).mine:
		if c.day > Crabs.day_of(now):
			c.day = Crabs.day_of(now)
		c.came_utc = minf(float(c.came_utc), now)
		for m: Dictionary in c.moments:
			m.t = minf(float(m.t), now)


# --- The same whatever was in the file ----------------------------------------------------------------------------


static func mend(state: Dictionary, said: PackedStringArray) -> void:
	if not state.has("kin"):
		return
	var k: Dictionary = state.kin
	Mend._fill(k, {"mine": [], "next_uid": 1, "news": []}, "kin", said)
	Young.mend(k, said)
	Mend._only(k.news, "kin.news", said, func(n: Variant) -> bool: return n is Dictionary and Mend.is_number(n.get("uid")) and n.get("what") is String and n.get("thing") is String)
	Mend._only(k.mine, "kin.mine", said, func(c: Variant) -> bool: return c is Dictionary and c.get("id") is String and Mend.is_number(c.get("uid")))
	for c: Dictionary in k.mine:
		Mend._fill(c, USUAL, "kin.mine.%s" % c.id, said)
		k.next_uid = maxi(int(k.next_uid), int(c.uid) + 1)
		if c.age not in ["little", "young", "grown"]:
			said.append("kin.mine.%s.age" % c.id)
			c.age = "little"
		Mend._only(c.parents, "kin.mine.parents", said, Mend.is_number)
		Mend._keep(c.seen, "kin.mine.seen", said, Mend.is_number)
		Mend._keep(c.made, "kin.mine.made", said, func(v: Variant) -> bool: return v is Dictionary)
		Mend._only(c.moments, "kin.mine.moments", said, func(m: Variant) -> bool: return m is Dictionary and m.get("what") is String and Mend.is_number(m.get("t")) and m.get("thing") is String)
