class_name Crabs
extends RefCounted
## The rules of the small crabs: who is waiting in which shell, who lives at home, and how they grow. Knows nothing about
## how anything looks. Everything it remembers is in state.crabs. Nothing here ever goes down, and nothing is for sale.
##
## `live_at_home_max` of them live with the player, who chooses which. The others are back on their beaches: they have `away`
## in the save, stay in the book with all they have, and can be asked home again. A home that had more from before keeps them
## all, and from then on swaps one for another.

const ORDER := ["common", "uncommon", "rare", "once_in_a_tide"]
const SHELLS := ["shell_smooth", "shell_ridged"]  ## Bigger shells, as things that can be put down at home.
const NOOK := "crab_nook"
const HOUR := 3600.0
const EMPTY := {"mine": [], "next_uid": 1, "waiting": {}, "book": {}, "meetings": 0, "since": {}, "walking_uid": 0, "saw": {},
	"nook_given": false, "shells_found": 0, "helped_visit": -1}  ## The last is only for builds before core/crab_help.gd, which adds two of its own.
const CLOSE := [2, 4, 8]  ## Shared days before it comes near, follows, and sits against you.

const KEEP_AFTER := [2, 5, 9, 14]  ## Shared days after which it has found another small thing for its shell.
const KEEPSAKES := ["button", "fern", "bead", "star", "petal", "pearl"]

var sim: Sim:  ## Held loosely, because it holds this.
	get: return _of.get_ref()
var _of: WeakRef
var rules: Dictionary
var rarity_names: Dictionary
var called := {}  ## By kind, the names they may come with.
var more_names: Array  ## For when those are all given out.
var kinds := {}  ## By id, in the order of the book.
var abroad := {}  ## On a friend's beach: {key, place, tide}. `key` is what whoever waits there is kept under. See core/visits.gd.
var found := {}  ## What one of them has just put on its shell: {uid, what}. Until it has been mentioned.


func _init(of: Sim) -> void:
	_of = weakref(of)
	var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/crabs.json"))
	rules = read.rules
	rarity_names = read.rarity_names
	called = read.called
	more_names = read.more_names
	for kind: Dictionary in read.kinds:
		kinds[kind.id] = kind


## What is saved. A home from before there were crabs gets an empty book the first time anyone asks.
var data: Dictionary:
	get:
		if not sim.state.has("crabs"):
			sim.state.crabs = {}
		var d: Dictionary = sim.state.crabs
		if d.size() < EMPTY.size():
			d.merge(EMPTY.duplicate(true))
		return d


## The player's own calendar day, as text.
static func day_of(now: float) -> String:
	return Time.get_date_string_from_unix_time(int(now + GameClock.zone()))


# --- Who is waiting on a beach ------------------------------------------------------------------------------------


func can_live_at(kind: Dictionary, place: String) -> bool:
	if is_abroad(place):  # A friend's own kinds turn up on their beach wherever they usually live.
		return abroad.place in kind.where or abroad.tide.any(func(id: String) -> bool: return is_same(kinds[id], kind))
	return place in kind.where


func is_abroad(place: String) -> bool:
	return not abroad.is_empty() and place == abroad.key


## The shell that is not empty at a place, or {} if there is none now. {kind, glaze, from_utc, met, shell}, where `shell` is a
## bigger empty one.
##
## One new crab comes to the whole island `new_one_after_hours` after the last, and it comes to whichever beach the player
## looks at first. Whoever was waiting elsewhere goes, but for a rare one that was met and left, and one that was earned. An
## earned one comes at once, whenever the last was. Every beach has bigger empty shells of its own.
func waiting_at(place: String, now: float, light := "") -> Dictionary:
	if is_abroad(place):
		return _waiting_abroad(place, now)
	var all: Dictionary = data.waiting
	if not data.has("came_utc"):
		for at: String in all:  # A home from when every beach had one of its own.
			if not at.begins_with(Visits.BEACH) and all[at].kind != "":
				data.came_utc = maxf(float(data.get("came_utc", 0.0)), float(all[at].from_utc))
	var here: Dictionary = all.get(place, {})
	var there: Dictionary = kinds.get(here.get("kind", ""), {})
	if _stays(here):
		return here
	if here.get("kind", "") != "" and here.kind == earned_at(place, light):
		here.earned = true
		return here
	var soon: bool = now - float(data.get("came_utc", -INF)) < rules.new_one_after_hours * HOUR
	var stale: bool = here.is_empty() or now - here.from_utc >= rules.new_one_after_hours * HOUR
	var earned := earned_at(place, light)
	var kind := ""
	if earned != "" and not (there and here.met and not stale):
		kind = earned
	elif not soon:
		kind = _draw(place)
	if kind == "" and not stale:
		return here
	var shell: String = here.get("shell", "")
	if stale and shell == "" and sim.rng.randf() < rules.shell_find_chance_per_beach:
		shell = SHELLS[sim.rng.randi() % 2]
	if kind == "":  # Nobody new, and whoever is here stays until somebody new comes to the island.
		here.merge({"kind": "", "glaze": 0, "met": false})
		here.merge({"from_utc": now, "shell": shell}, true)
		all[place] = here
		sim.dirty = true
		return here
	if kind != earned:
		data.came_utc = now
		for at: String in all:
			if at != place and not at.begins_with(Visits.BEACH) and not _stays(all[at]):
				all[at].kind = ""
	here = {"kind": kind, "glaze": _new_glaze(kind), "from_utc": now, "met": false, "shell": shell}
	if kind == earned:
		here.earned = true
	if data.book.get(kind, {}).has("waved"):
		here.again = true
		data.book[kind].erase("waved")
	all[place] = here
	sim.dirty = true
	return here


## Whether somebody here waits for as long as it takes.
func _stays(here: Dictionary) -> bool:
	var there: Dictionary = kinds.get(here.get("kind", ""), {})
	return not there.is_empty() and (here.get("earned", false) or here.met and ORDER.find(there.rarity) >= 2)


## On a friend's beach there is one for each friend, who comes as often as ever.
func _waiting_abroad(place: String, now: float) -> Dictionary:
	var all: Dictionary = data.waiting
	var here: Dictionary = all.get(place, {})
	var stale: bool = here.is_empty() or now - here.from_utc >= rules.new_one_after_hours * HOUR
	var there: Dictionary = kinds.get(here.get("kind", ""), {})
	if stale and there and here.met and ORDER.find(there.rarity) >= 2:
		stale = false
	if stale:
		var kind := _draw(place)
		var again: bool = data.book.get(kind, {}).has("waved")
		here = {"kind": kind, "glaze": _new_glaze(kind), "from_utc": now, "met": false, "shell": here.get("shell", "")}
		if again:
			here.again = true
			data.book[kind].erase("waved")
		all[place] = here
		sim.dirty = true
	return here


## Whether somebody is there who has been met, and was left for another time.
func still_waits(place: String) -> bool:
	return data.waiting.get(place, {}).get("met", false) and kinds.has(data.waiting[place].kind)


## A kind the player has earned for certain and not met yet, if it lives here.
func earned_at(place: String, light := "") -> String:
	for id: String in kinds:
		if kinds[id].has("sure_way") and not data.book.has(id) and can_live_at(kinds[id], place) and is_earned(id, light):
			if not data.waiting.values().any(func(w: Dictionary) -> bool: return w.kind == id and w != data.waiting.get(place)):
				return id
	return ""


func is_earned(id: String, light := "") -> bool:
	var s := sim.state
	match id:
		"garden": return s.home.plants.filter(sim.is_grown).size() >= 10
		"ember": return data.saw.get("dishes", []).size() >= 5
		"frost": return times_seen("iceberg_warm") >= 1
		"musicbox": return Tales.has_chime(sim)
		"moonmilk": return light in ["dusk", "night"] and s.home.plants.filter(func(p: Dictionary) -> bool: return p.id == "moonflower" and sim.is_grown(p)).size() >= 4
		"stargazer": return times_seen("whale_over") >= 2
		"lantern_keeper": return s.choices.has("c_lamp") and s.home.items.filter(func(i: Dictionary) -> bool: return "lamp" in sim.content.objects.get(i.id, {}).get("tags", [])).size() >= 5
		"little_giant": return s.wonders.has("other_shell")
	return false


## Remembers something that earns a crab. Give `which` for things that only count when they are different.
func saw(what: String, which := "") -> void:
	if which != "":
		var list: Array = data.saw.get_or_add(what, [])
		if which not in list:
			list.append(which)
	else:
		data.saw[what] = times_seen(what) + 1
	sim.dirty = true


func times_seen(what: String) -> int:
	# Homes from before crabs only know when the whale first came.
	return int(data.saw.get(what, 1 if sim.state.wonders.has(what) else 0))


## How many meetings since one of this rarity or better, counting those already waiting on other beaches.
func _since(rarity: String) -> int:
	var n := int(data.since.get(rarity, 0))
	for w: Dictionary in data.waiting.values():
		if not w.met and kinds.has(w.kind) and ORDER.find(kinds[w.kind].rarity) < ORDER.find(rarity):
			n += 1
	return n


func _draw(place: String) -> String:
	var old: Variant = data.waiting.get(place)
	data.waiting.erase(place)  # Whoever is leaving was never met, and does not count.
	var least := 0
	for i in range(1, ORDER.size()):
		if _since(ORDER[i]) + 1 >= int(rules.at_least[ORDER[i]]):
			least = i
	if old != null:
		data.waiting[place] = old
	var here: Array = kinds.keys().filter(func(id: String) -> bool: return can_live_at(kinds[id], place))
	if here.is_empty():
		return ""
	var rarities := ORDER.filter(func(r: String) -> bool: return here.any(func(id: String) -> bool: return kinds[id].rarity == r))
	var early := rarities.filter(func(r: String) -> bool: return data.book.size() >= int(rules.not_before.get(r, 0)))
	if not early.is_empty():
		rarities = early
	var could := rarities.filter(func(r: String) -> bool: return ORDER.find(r) >= least)
	if could.is_empty():
		could = [rarities[-1]]
	var rarity: String = could[_weighted(could.map(func(r: String) -> float: return float(rules.weights[r])))]
	var from: Array = here.filter(func(id: String) -> bool: return kinds[id].rarity == rarity)
	var unmet: Array = from.filter(func(id: String) -> bool: return not data.book.has(id))
	if not unmet.is_empty() and sim.rng.randf() < rules.prefer_new_kind_chance:
		from = unmet
	var tide: Array = abroad.tide if is_abroad(place) else home_tide()
	return from[_weighted(from.map(func(id: String) -> float: return float(rules.home_tide_weight) if id in tide else 1.0))]


func _weighted(weights: Array) -> int:
	var total := 0.0
	for w: float in weights:
		total += w
	var at := sim.rng.randf() * total
	for i in weights.size():
		at -= weights[i]
		if at < 0.0:
			return i
	return weights.size() - 1


## The three kinds that turn up more often on this home's beaches.
func home_tide() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash(str(sim.state.save_id))
	var ids := kinds.keys()
	var out := []
	while out.size() < int(rules.home_tide_kinds):
		var id: String = ids[r.randi() % ids.size()]
		if id not in out:
			out.append(id)
	return out


## A glaze not seen on this kind yet, if there is one. One that was waved off comes first.
func _new_glaze(kind: String) -> int:
	if data.book.get(kind, {}).has("waved"):
		return clampi(int(data.book[kind].waved), 0, int(rules.glazes_per_kind) - 1)
	var seen: Array = data.book.get(kind, {}).get("glazes", [])
	var left := range(int(rules.glazes_per_kind)).filter(func(g: int) -> bool: return g not in seen)
	return left[sim.rng.randi() % left.size()] if not left.is_empty() else sim.rng.randi() % int(rules.glazes_per_kind)


## Out it comes. Written in the book whatever happens next. {kind, glaze, new, new_glaze}, or {} if nobody is there.
func meet(place: String, now: float) -> Dictionary:
	var here: Dictionary = data.waiting.get(place, {})
	if not kinds.has(here.get("kind", "")):
		return {}
	var id: String = here.kind
	var is_new: bool = not data.book.has(id)
	if is_new:
		data.book[id] = {"met_utc": now, "met_at": _said_place(place), "stamps": [], "glazes": []}
	var page: Dictionary = data.book[id]
	var new_glaze: bool = int(here.glaze) not in page.glazes
	if new_glaze:
		page.glazes.append(int(here.glaze))
	if not here.met:
		here.met = true
		data.meetings = int(data.meetings) + 1
		for i in range(1, ORDER.size()):
			data.since[ORDER[i]] = 0 if ORDER.find(kinds[id].rarity) >= i else int(data.since.get(ORDER[i], 0)) + 1
	sim.dirty = true
	return {"kind": id, "glaze": int(here.glaze), "new": is_new, "new_glaze": new_glaze}


## It comes to live with the player. With no room, `instead` is who goes back to its beach for it, and without that nobody
## comes. {} if nobody did.
func bring_home(place: String, now: float, instead := {}) -> Dictionary:
	var here: Dictionary = data.waiting.get(place, {})
	var takes_over: bool = is_full() and instead.get("out", false)  # Then it is out in the garden too, also where more than usual are.
	if not kinds.has(here.get("kind", "")) or not _make_room(instead):
		return {}
	var c := {"uid": int(data.next_uid), "kind": here.kind, "glaze": int(here.glaze), "name": "", "met_utc": now, "met_at": _said_place(place),
		"age": "little", "shell": "", "shared": 0, "last_day": "", "extra_day": "", "out": takes_over or out().size() < int(rules.out_at_home_max),
		"ready_utc": null, "for_uid": -1, "keeps": []}
	data.next_uid = int(data.next_uid) + 1
	c.name = Given.pick(sim, [called[c.kind], more_names], int(c.uid))
	data.mine.append(c)
	_stamp(c)
	_leave_empty(here, now)
	if not data.nook_given:
		data.nook_given = true
		sim.state.bag.stored_items.append({"id": NOOK, "from_place": abroad.place if is_abroad(place) else place, "skin": null})
	_share(c, now)
	sim.dirty = true
	return c


## What the book says about where they met.
func _said_place(place: String) -> String:
	return "friend" if is_abroad(place) else place


## It goes off along the beach with a wave. A touch in the wrong place must not lose anybody for good, so the next of its
## kind to turn up is the same one again. Waved off twice, it was meant. Returns whether it comes back.
func wave_off(place: String, now: float) -> bool:
	var here: Dictionary = data.waiting[place]
	var comes_back: bool = data.book.has(here.kind) and not here.get("again", false) \
			and not data.mine.any(func(c: Dictionary) -> bool: return c.kind == here.kind and int(c.glaze) == int(here.glaze))
	if comes_back:
		data.book[here.kind].waved = int(here.glaze)
	_leave_empty(here, now)
	sim.dirty = true
	return comes_back


## Nobody is here now. One that had waited a long time does not make room for the next at once.
func _leave_empty(here: Dictionary, now: float) -> void:
	here.kind = ""
	here.erase("earned")
	if now - here.from_utc >= rules.new_one_after_hours * HOUR:
		here.from_utc = now
		if not is_same(here, data.waiting.get(abroad.get("key", ""))):
			data.came_utc = now


func take_shell(place: String) -> String:
	var here: Dictionary = data.waiting.get(place, {})
	var shell: String = here.get("shell", "")
	if shell == "":
		return ""
	here.shell = ""
	data.shells_found = int(data.shells_found) + 1
	sim.state.bag.stored_items.append({"id": shell, "from_place": place, "skin": null})
	sim.dirty = true
	return shell


# --- Living with them ---------------------------------------------------------------------------------------------


## Everybody the player has ever brought home, also those back on their beaches. Those this version knows how to show: any
## others stay in the save untouched.
func mine() -> Array:
	return data.mine.filter(func(c: Dictionary) -> bool: return kinds.has(c.kind))


## Those who live with the player, out in the garden or in the nook.
func at_home() -> Array:
	return mine().filter(func(c: Dictionary) -> bool: return not is_away(c))


## Those who went back to their beaches.
func away() -> Array:
	return mine().filter(is_away)


static func is_away(c: Dictionary) -> bool:
	return c.get("away") is bool and c.away and not c.out  # An older build, which knows nothing of beaches, may have asked it out.


func is_full() -> bool:
	return at_home().size() >= int(rules.live_at_home_max)


## The beach it goes back to: where they met, or for one from a friend's beach where its kind lives.
func beach_of(c: Dictionary) -> String:
	return c.met_at if c.met_at in kinds[c.kind].where or sim.content.places.has(c.met_at) else kinds[c.kind].where[0]


## Back to its beach. It keeps its name, clothes, size and all it has learnt, and doesn't change until it is asked home.
func send_back(c: Dictionary) -> void:
	set_out(c, false)
	c.away = true
	sim.dirty = true


## Home again, out in the garden if there is room there. With no room at home, `instead` goes back for it. Whether it came.
func ask_home(c: Dictionary, instead := {}) -> bool:
	var takes_over: bool = is_full() and instead.get("out", false)
	if not is_away(c) or not _make_room(instead):
		return false
	c.erase("away")
	c.out = takes_over or out().size() < int(rules.out_at_home_max)
	sim.dirty = true
	return true


## Whether there is room for one more at home, if need be because `instead` goes.
func _make_room(instead: Dictionary) -> bool:
	if not is_full():
		return true
	if instead.is_empty() or is_away(instead):
		return false
	send_back(instead)
	return true


## Only these stay, and everybody else goes back. For a home with more of them than there is room for now.
func keep_only(uids: Array) -> void:
	for c: Dictionary in at_home():
		if int(c.uid) not in uids:
			send_back(c)
	for c: Dictionary in at_home():
		set_out(c, true)


## Which one of those who live on a beach is about there today, or {}. Never more than one, and another every day.
func seen_at(place: String, now: float) -> Dictionary:
	var there := away().filter(func(c: Dictionary) -> bool: return beach_of(c) == place)
	return there[absi(hash("%s %s" % [place, day_of(now)])) % there.size()] if not there.is_empty() else {}


func out() -> Array:
	return mine().filter(func(c: Dictionary) -> bool: return c.out)


func by_uid(uid: int) -> Dictionary:
	for c: Dictionary in data.mine:
		if int(c.uid) == uid:
			return c
	return {}


func name_of(c: Dictionary) -> String:
	return c.name if c.name != "" else kinds[c.kind].name


## Whether it went. There is room in the garden for `out_at_home_max`.
func set_out(c: Dictionary, on: bool) -> bool:
	if on and is_away(c):
		return false
	if on and not c.out and out().size() >= int(rules.out_at_home_max):
		return false
	c.out = on
	if not on:
		_forget_shell(c)
		if int(data.walking_uid) == int(c.uid):
			data.walking_uid = 0
	sim.dirty = true
	return true


## Who comes along to the beach: whoever was asked, or else the one who knows the player best. -1 means nobody.
func companion() -> Dictionary:
	var asked := int(data.walking_uid)
	if asked < 0:
		return {}
	var best := {}
	for c: Dictionary in out():
		if int(c.uid) == asked:
			return c
		if int(c.shared) >= CLOSE[0] and (best.is_empty() or int(c.shared) > int(best.shared)):
			best = c
	return best


## How it feels about the player: 0 hangs back, 1 comes near, 2 follows, 3 sits against them.
func closeness(c: Dictionary) -> int:
	return CLOSE.filter(func(days: int) -> bool: return int(c.get("shared", 0)) >= days).size()


## Petted, fed or walked with. Any number of times is fine, and the first each day makes that day count twice.
func be_kind(c: Dictionary, now: float) -> void:
	_share(c, now)
	var today := day_of(now)
	if c.get("extra_day", "") != today:
		c.extra_day = today
		c.shared = int(c.shared) + 1
	sim.dirty = true


## One picked thing out of the satchel. Whether there was one.
func feed(c: Dictionary, plant_id: String, now: float) -> bool:
	var gifts: Dictionary = sim.state.bag.gifts
	if int(gifts.get(plant_id, 0)) < 1:
		return false
	gifts[plant_id] = int(gifts[plant_id]) - 1
	if gifts[plant_id] == 0:
		gifts.erase(plant_id)
	be_kind(c, now)
	return true


func _share(c: Dictionary, now: float) -> void:
	var today := day_of(now)
	if c.last_day != today:
		c.last_day = today
		c.shared = int(c.shared) + 1
		sim.dirty = true


## Days together leave something small on its shell, up to four. One from an older home gets what it should have by now, and
## says nothing about it.
func _find_keepsake(c: Dictionary) -> void:
	var due := KEEP_AFTER.filter(func(days: int) -> bool: return int(c.shared) >= days).size()
	var old: bool = not c.get("keeps") is Array
	if old:
		c.keeps = []
		sim.dirty = true
	while c.keeps.size() < due:
		var left := KEEPSAKES.filter(func(k: String) -> bool: return k not in c.keeps)
		if left.is_empty():
			return
		var what: String = left[absi(hash("%s %d %d" % [c.kind, int(c.uid), c.keeps.size()])) % left.size()]
		c.keeps.append(what)
		sim.dirty = true
		if not old:
			found = {"uid": int(c.uid), "what": what}


## Call about once a second while the game is open.
func tick(now: float) -> void:
	for c: Dictionary in out():
		if c.has("away"):  # Asked out by an older build, so it is home.
			c.erase("away")
			sim.dirty = true
		_share(c, now)
		_find_keepsake(c)
	_see_to_shells(now)


## The phone's clock went backwards. Days already shared stay shared.
func shift(by: float) -> void:
	var today := day_of(sim.state.last_seen_utc + by)
	for w: Dictionary in data.waiting.values():
		w.from_utc += by
	if data.has("came_utc"):
		data.came_utc += by
	CrabHelp.shift(data, by)
	for c: Dictionary in data.mine:
		if c.ready_utc != null:
			c.ready_utc += by
		for key: String in ["last_day", "extra_day"]:  # Or a day gone back over would count twice.
			if c.get(key, "") > today:
				c[key] = today


# --- Their corner -------------------------------------------------------------------------------------------------


const ROUND := 2  ## How many tiles round it are theirs.
const ROOM := 6  ## Free tiles there have to be among those before they look for another.
var _looked_at := ""


## Where they keep to in the garden by themselves as long as no nook says where: a spot with bare ground round it, by the side.
## It stays the same until it has been planted, built over or shut in. NOWHERE when there isn't a free tile.
func corner() -> Vector2i:
	var home: Dictionary = sim.state.home
	var is_now := "%d %d %d" % [home.items.size(), home.plants.size(), home.terraces.size()]
	var was := SmallCrabs.NOWHERE
	if data.get("corner") is Array:
		was = Vector2i(int(data.corner[0]), int(data.corner[1]))
	if was != SmallCrabs.NOWHERE and is_now == _looked_at:
		return was
	_looked_at = is_now
	_wide = {}
	for level: String in home.terraces:
		if not level.begins_with("above_"):
			_wide.merge(_largest(sim.tiles_of(level)))
	var has := _room_at(was) if _wide.has(was) else 0
	if has >= ROOM:
		return was
	var best := was if has > 0 else SmallCrabs.NOWHERE
	var most := has + 2.5 if has > 0 else 0.0  # It has to be worth moving for.
	for level: String in home.terraces:
		if level.begins_with("above_"):
			continue
		var wide := Content.rect_of(level)
		for tile: Vector2i in sim.tiles_of(level):
			if not _is_bare(tile):
				continue
			var side := absf(tile.x + 0.5 - wide.get_center().x) / maxf(1.0, wide.size.x)
			var good := _room_at(tile) + side - (4.0 if level != home.terraces[0] else 0.0)
			if good > most:
				most = good
				best = tile
	if best != was and best != SmallCrabs.NOWHERE:
		data.corner = [best.x, best.y]
		sim.dirty = true
	return best


var _wide := {}  ## The ground of each terrace that hangs together, without what furniture shuts in.


## The largest piece of these that can be walked from end to end. In a gap behind a bench they would never get out again.
func _largest(all: Array) -> Dictionary:
	var left := {}
	for tile: Vector2i in all:
		if sim.item_at(tile).is_empty():
			left[tile] = true
	var best := {}
	while left.size() > best.size():
		var piece := {left.keys()[0]: true}
		var next: Array = piece.keys()
		while not next.is_empty():
			var tile: Vector2i = next.pop_back()
			left.erase(tile)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if left.has(tile + d) and not piece.has(tile + d):
					piece[tile + d] = true
					next.append(tile + d)
		if piece.size() > best.size():
			best = piece
	return best


func _room_at(tile: Vector2i) -> int:
	var level := sim.terrace_of(tile)
	var n := 0
	for x in range(-ROUND, ROUND + 1):
		for y in range(-ROUND, ROUND + 1):
			n += int(sim.terrace_of(tile + Vector2i(x, y)) == level and _is_bare(tile + Vector2i(x, y)))
	return n


func _is_bare(tile: Vector2i) -> bool:
	return _wide.has(tile) and not House.is_up(tile) and sim.plant_at(tile).is_empty()


# --- Growing ------------------------------------------------------------------------------------------------------


func next_age(c: Dictionary) -> String:
	return {"little": "grown", "grown": "grand"}.get(c.age, "")


## Ready to grow, and trying things on.
func wants_shell(c: Dictionary) -> bool:
	return next_age(c) != "" and int(c.shared) >= int(rules.ages[next_age(c)])


func _forget_shell(c: Dictionary) -> void:
	if c.ready_utc != null or int(c.get("for_uid", -1)) != -1:
		c.ready_utc = null
		c.for_uid = -1
		sim.dirty = true


func _shape(item: Dictionary) -> String:
	return item.id.trim_prefix("shell_")


## Whoever is ready to grow looks for a bigger shell on the ground, not up any stairs. One shell is enough for a whole line of them: the
## biggest moves in, and each of the others moves along one.
func _see_to_shells(now: float) -> void:
	var shells: Array = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id in SHELLS and not House.is_up(Sim.tile_of(i)))
	var here := out()
	for c: Dictionary in here:
		var uid := int(c.get("for_uid", -1))
		if uid != -1 and not shells.any(func(s: Dictionary) -> bool: return int(s.uid) == uid):
			_forget_shell(c)
	if shells.is_empty():
		return
	var looking := here.filter(func(c: Dictionary) -> bool: return wants_shell(c) and int(c.for_uid) == -1)
	looking.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.age == "grown" and b.age != "grown" or a.age == b.age and int(a.uid) < int(b.uid))
	for i in looking.size():
		_choose(looking[i], shells[i % shells.size()], now)
	# Someone fully grown may change to the other shape, but never takes a shell a smaller one could use.
	if here.all(func(c: Dictionary) -> bool: return c.age == "grand"):
		for s: Dictionary in shells:
			if line_for(int(s.uid)).is_empty():
				for c: Dictionary in here:
					if c.shell != _shape(s) and int(c.for_uid) == -1:
						_choose(c, s, now)
						break


func _choose(c: Dictionary, shell: Dictionary, now: float) -> void:
	c.for_uid = int(shell.uid)
	c.ready_utc = now + rules.swap_after_hours * HOUR
	for other: Dictionary in line_for(int(shell.uid)):  # Latecomers join the line without holding it up.
		if other.ready_utc != null:
			c.ready_utc = minf(c.ready_utc, other.ready_utc)
	sim.dirty = true


## Everyone who has their eye on a shell, biggest first.
func line_for(shell_uid: int) -> Array:
	var line := out().filter(func(c: Dictionary) -> bool: return int(c.get("for_uid", -1)) == shell_uid)
	line.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return ORDER_OF_AGE[a.age] > ORDER_OF_AGE[b.age] or a.age == b.age and int(a.uid) < int(b.uid))
	return line


const ORDER_OF_AGE := {"little": 0, "grown": 1, "grand": 2}


## The uid of a shell whose line is ready to move, or -1.
func ready_shell(now: float) -> int:
	for item: Dictionary in sim.state.home.items:
		if item.id in SHELLS:
			var line := line_for(int(item.uid))
			if not line.is_empty() and line.all(func(c: Dictionary) -> bool: return c.ready_utc != null and c.ready_utc <= now):
				return int(item.uid)
	return -1


## The whole line moves up at once. The shell on the ground is used. Returns the crabs, biggest first.
func swap(shell_uid: int, now: float) -> Array:
	var item := sim.by_uid(shell_uid)
	if item.is_empty() or ready_shell(now) == -1:
		return []
	var line := line_for(shell_uid)
	for c: Dictionary in line:
		if next_age(c) != "":
			c.age = next_age(c)
		if c.age == "grand":
			c.shell = _shape(item)
		_forget_shell(c)
		_stamp(c)
	sim.state.home.items.erase(item)
	sim.dirty = true
	return line


static func form_of(c: Dictionary) -> String:
	return "grand_" + c.shell if c.age == "grand" else c.age


func _stamp(c: Dictionary) -> void:
	var page: Dictionary = data.book.get_or_add(c.kind, {"met_utc": c.met_utc, "met_at": c.met_at, "stamps": [], "glazes": [int(c.glaze)]})
	if form_of(c) not in page.stamps:
		page.stamps.append(form_of(c))
