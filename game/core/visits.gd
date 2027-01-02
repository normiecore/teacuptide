class_name Visits
extends RefCounted
## Visiting a friend who is away, and friend codes: the rules. Knows nothing about Apple or about how anything looks.
## friends/letters.gd carries what is written here, and friends/neighbours.gd shows it.
##
## A player who wants visitors gets a code. Under that code there is a gate, which only they can change: it says the name
## they picked and which notes have been read, so nothing is left twice and a visitor knows when their parcel was found.
## What a visitor leaves is a note of their own, at one of the places by the gate, and the home reads its door when it is
## next opened. A note from somebody new is a knock. It waits until whoever lives there lets them in, or for good.
##
## An invitation saves the waiting. It has a code of its own, and under that code the key to the home. Whoever has it can go
## over at once, and their note shows that they had it, so nobody is asked. It runs out, and a new key withdraws it.
##
## The copy of the home is kept apart, under a long key. Whoever is let in finds the key at the gate, locked so that only
## they can read it, and it is taken down once their note says that they have it. When a friend is let go the key changes,
## and the others find the new one. For that every home has a lock in two halves: `open` stays on the phone, and `shut` is
## in every note and at the gate. The friend code is worked out from `shut`, so nobody can put theirs under another's code.
##
## One home can be open on two phones of one player. Each looks at the gate before it writes there: see `is_changed`.
##
## Saved in state.friends.away as {code, lock, key, pals, knocks, door, let_go, prints, paired, gone, back, next_uid, given_up,
## invites, turn, own, kept}:
##   pals    friends: {uid, code, name, since_utc, slot, n, sent, tried, acts, seen_utc, visited_utc}. `slot` is my place at their
##           door, `acts` what I left that they may not have found, `seen_utc` when their home was last kept. `n` is the
##           last thing I did, `sent` the last that is surely at their door and `tried` the last that may be.
##           `key` is the key to their home, `has` which of mine they have, and `wait` is there until they let me in.
##           `shut` is their half of a lock, and `yes` my key locked with it: {key, text}. `inv` is what shows them that
##           I had an invitation. What I have rung for there is in friends/bells.gd, and what goes with the radio in
##           core/radio_lines.gd. Cards for them are in core/given_cards.gd.
##   knocks  people who would like to be let in: {code, name, slot, shut}
##   door    what has been read at each place by my own door: {"0": {code, n, g}}, where `g` is the last present that was taken in
##   let_go  codes of people who are friends no longer
##   prints  tracks left by visitors: {tile, from, crab, t, until_utc}
##   gone    records of mine that are to be taken away from where friends find them
##   icloud  records of mine that builds before 31 December 2026 left in iCloud, still to be taken away there. `off_icloud` once this
##           home's own have been listed. With our server nothing new goes there.
##   back    presents of mine that were taken away from a door again: {note, home, to, slot, n, gift, tile, own}, and once their
##           home was looked at, `saved` for when it was kept and `asked_utc`. See `can_tell`.
##   given_up  codes and keys of mine that count no more, and "mine>theirs" for people let go. An older copy of the home
##           doesn't know, and is told when it is opened. See `keep_to`.
##   paired  codes that have already brought half a shell and a scarf
##   invites  invitations I have sent: {code, until_utc}, and `over` once it is taken away. The last is the one to send.
##   turn    how many times my key has changed, so that two phones with this home can tell whose is newer
##   own     my key, locked for my other phone in the same way as `yes`
##   kept    whether my gate has been there since this home was opened here. If it is gone, visits were stopped elsewhere,
##           or nobody was here for so long that our server let it go: `gate_utc` is when it was last there. See `is_lapsed`.

const OTHERS := 800001  ## Small crabs in a copy that came without a number of their own are numbered from here.
const KEY_LONG := 24
const SHUT_LONG := 88  ## Letters in the half of a lock that is given out.
const TURNS := 2000  ## Each makes it as many times slower to search for a lock that fits somebody's code.
const KNOCKS_FOR := 30.0 * 86400.0  ## Then I take my knock back, so that there is room by their door.
const LATEST := int(Friends.LATEST) + 1000000  ## Notes are numbered by the time or a little more. A larger number is nobody's.
const LETTERS := "23456789BCDFGHJKLMNPQRSTVWXYZ"  ## No vowels, so no code is a word, and nothing that looks like something else.
const LONG := 9  ## The last letter is worked out from the others, so a slip of the thumb is noticed.
const PLACES := 50  ## The most friends. How many can be in one home at once is Party.MOST, which is Apple's number.
const SLOTS := 100  ## Places by each door. More than friends, as whoever was let go or turned away may leave their note standing. Builds before 28 December 2026 read only the first 24.
const PAGE := "https://teacuptide.com/visit"  ## Builds before 27 December 2026 made normiecore.github.io/teacuptide/visit.html, which sends people here.
const OPENS := "teacuptide://visit/"
const INVITE_LONG := 12
const INVITE_FOR := 14.0 * 86400.0
const INVITE_LEFT := 7.0 * 86400.0  ## One with less time than this isn't sent any more.
const LOCKED := 3  ## The kind of note that is locked for whoever lives there. A gate says so if its game opens them.
const MOST_INVITES := 6  ## Kept in mind. Somebody may have come by one that has run out since.
const HOME_FOR := 20.0 * 3600.0  ## A friend who was at home this recently has a light on, and the shells glow.
const PRINTS_LAST := 3.0 * 86400.0
const MOST_PRINTS := 3
const MOST_WATERED := 6
const TELLS_WITHIN := 7.0 * 86400.0  ## How long a present waits for a home that nobody opens to say whether it was found.
const MOST_GIVEN_UP := 40
const LAPSED_AFTER := 300.0 * 86400.0  ## Our server lets go of what nobody used for a year. Less here, because clocks differ.
const MOST_OUT := 24
const HALF := "half_shell"
const CRABS := 6  ## Small crabs shown at a friend's, at most. A home from before there was room for five may have six out.
const BEACH := "friend:"  ## Whoever waits on a friend's beach is kept under this and the friend's number.
const EMPTY := {"code": "", "lock": {}, "key": "", "pals": [], "knocks": [], "door": {}, "let_go": [], "prints": [], "paired": [], "gone": [], "back": [], "next_uid": 1, "given_up": [],
	"invites": [], "turn": 0, "own": {}, "kept": false}

static var switched_on: Variant = null  ## A test sets this. Otherwise it is `shellbound/visits` in project.godot.


static func on() -> bool:
	var is_on: bool = ProjectSettings.get_setting("shellbound/visits", false)  # In steps on purpose: see works() in friends/apple.gd.
	if switched_on != null:
		is_on = switched_on
	return is_on


static func of(sim: Sim) -> Dictionary:
	Friends.ensure(sim)
	var d: Dictionary = sim.state.friends.get_or_add("away", {})
	if d.size() < EMPTY.size():
		d.merge(EMPTY.duplicate(true))
	return d


static func shift(sim: Sim, by: float) -> void:
	if not sim.state.get("friends", {}).has("away"):
		return
	if of(sim).has("gate_utc"):
		of(sim).gate_utc = float(of(sim).gate_utc) + by
	for pal: Dictionary in of(sim).pals:
		for key: String in ["since_utc", "seen_utc", "visited_utc", "rang_utc", "aired_utc"]:
			if pal.get(key) != null:
				pal[key] = float(pal[key]) + by
		for line: Dictionary in pal.get("lines", []) + pal.get("cards", []):
			line.at_utc = float(line.at_utc) + by
	for p: Dictionary in of(sim).prints:
		p.t = float(p.t) + by
		p.until_utc = float(p.until_utc) + by
	for i: Dictionary in of(sim).invites:
		i.until_utc = float(i.until_utc) + by


# --- Codes ------------------------------------------------------------------------------------------------------------


static func new_code(long := LONG) -> String:
	var out := ""
	while out.length() < long - 1:
		for b: int in Crypto.new().generate_random_bytes(16):
			if b < 232 and out.length() < long - 1:  # 8 times 29, so that every letter is as likely as the next.
				out += LETTERS[b % LETTERS.length()]
	return out + _last_letter(out)


## The code that goes with a lock.
static func code_for(shut: String) -> String:
	var mixed := _slowly(shut)
	var out := ""
	for i in LONG - 1:
		out += LETTERS[mixed.substr(i * 8, 8).hex_to_int() % LETTERS.length()]
	return out + _last_letter(out)


static func _slowly(text: String) -> String:
	for i in TURNS:
		text = text.sha256_text()
	return text


static func _last_letter(of_code: String) -> String:
	var sum := 0
	for i in of_code.length():
		sum += (i + 1) * LETTERS.find(of_code[i])
	return LETTERS[sum % LETTERS.length()]


## What somebody typed or pasted, as a code, or "" if it can't be one.
static func read_code(typed: String, long := LONG) -> String:
	var out := ""
	for c: String in typed.to_upper():
		if c in LETTERS:
			out += c
		elif c in ["1", "I"]:
			out += "L"
		elif c not in [" ", "-", ".", "\n", "\t"]:
			return ""
	return out if out.length() == long and _last_letter(out.left(-1)) == out[-1] else ""


## A friend code or the code of an invitation, wherever it is in what somebody typed or pasted. Often that is the whole
## message it came in.
static func find_code(typed: String) -> String:
	for long: int in [INVITE_LONG, LONG]:
		var all := read_code(typed, long)
		if all != "":
			return all
	for shape: String in ["[%s]{4}[ -]?[%s]{4}[ -]?[%s]{4}", "[%s]{3}[ -]?[%s]{3}[ -]?[%s]{3}"]:
		var each := RegEx.create_from_string("(?<![A-Za-z0-9])" + shape.replace("%s", LETTERS) + "(?![A-Za-z0-9])")
		for found in each.search_all(typed):
			var code := read_code(found.get_string(), LONG if "{3}" in shape else INVITE_LONG)
			if code != "":
				return code
	return ""


## Whether there is a code in it from a game before visits at any time. Those have eight letters, and open nothing now.
static func has_old_code(typed: String) -> bool:
	if read_code(typed, Gate.LONG) != "":
		return true
	var each := RegEx.create_from_string("(?<![A-Za-z0-9])[%s]{4}[ -]?[%s]{4}(?![A-Za-z0-9])".replace("%s", LETTERS))
	return each.search_all(typed).any(func(m: RegExMatch) -> bool: return read_code(m.get_string(), Gate.LONG) != "")


## In threes, which is how people read them out. An invitation is in fours, so nobody takes one for the other.
static func written(code: String) -> String:
	var n := code.length() / 3
	return "%s %s %s" % [code.substr(0, n), code.substr(n, n), code.substr(2 * n)] if code != "" else ""


## An invitation as a link. It opens a page of ours with a button that opens the game (scripts/public_pages.py). The code is
## after a #, which stays on the phone: whoever keeps that page never gets it.
static func link_to(code: String) -> String:
	return PAGE + "#" + code


## The code in a link that opened the game, or "". Only an invitation: a friend code is for knocking, which people do themselves.
static func code_in_link(url: String) -> String:
	return read_code(url.trim_prefix(OPENS), INVITE_LONG) if url.begins_with(OPENS) else ""


## The gate.
static func home_record(code: String) -> String:
	return "home-" + code


## A lock of my own, and the code that goes with it. The code can stay as it is for a home that had one before it had a
## lock, so that its friends still find it.
static func take_lock(sim: Sim, lock: Dictionary, with_code := true) -> void:
	var d := of(sim)
	d.lock = {"open": lock.open, "shut": lock.shut}
	d.own = {}
	if with_code:
		d.code = code_for(lock.shut)
		d.kept = false
	sim.dirty = true


static func _known_shut(shut: Variant) -> String:
	return shut if shut is String and shut.length() == SHUT_LONG else ""


static func copy_record(key: String) -> String:
	return "copy-" + key


static func invite_record(code: String) -> String:
	return "invite-" + code


static func door_record(code: String, slot: int) -> String:
	return "door-%s-%d" % [code, slot]


# --- Friends ----------------------------------------------------------------------------------------------------------


static func pals(sim: Sim) -> Array:
	return of(sim).pals


## Those who have let me in, or I them.
static func friends(sim: Sim) -> Array:
	if not sim.state.get("friends", {}).has("away"):  # Asked for all the time, also by those who have nobody. Then nothing is made.
		return []
	return pals(sim).filter(func(p: Dictionary) -> bool: return not p.has("wait"))


## As they stand in the list: whoever was home not long ago, the others by name, and those who haven't answered yet.
static func in_order(sim: Sim, now: float) -> Array:
	var out := pals(sim).map(func(p: Dictionary) -> Array: return [2 if p.has("wait") else 0 if is_home(p, now) else 1, called(sim, p), p])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		var by_name: int = a[1].trim_prefix("the other ").naturalnocasecmp_to(b[1].trim_prefix("the other "))
		return a[0] < b[0] if a[0] != b[0] else by_name < 0 if by_name != 0 else int(a[2].uid) < int(b[2].uid))
	return out.map(func(a: Array) -> Dictionary: return a[2])


static func find_pal(sim: Sim, code: String) -> Dictionary:
	for pal: Dictionary in pals(sim):
		if pal.code == code:
			return pal
	return {}


## Whether this is one of the friends of the home that is open now, and not of one that was open before.
static func knows(sim: Sim, pal: Dictionary) -> bool:
	return pals(sim).any(func(p: Dictionary) -> bool: return is_same(p, pal))


static func by_uid(sim: Sim, uid: int) -> Dictionary:
	for pal: Dictionary in pals(sim):
		if int(pal.uid) == uid:
			return pal
	return {}


## Somebody new, who is a friend from now on. {} if there is no room for more friends.
static func add_pal(sim: Sim, code: String, name: String, now: float) -> Dictionary:
	var pal := _new_pal(sim, code, name, now)
	if not pal.is_empty():
		welcome(sim, pal)
	return pal


## I have typed somebody's code. They are in my list, and that is all until they let me in.
static func knock(sim: Sim, code: String, gate: Dictionary, now: float) -> Dictionary:
	var pal := _new_pal(sim, code, gate.name, now)
	if not pal.is_empty():
		pal.shut = gate.shut
		pal.wait = true
		take_locks(pal, gate)
		greet(pal, now)
	return pal


static func _new_pal(sim: Sim, code: String, name: String, now: float) -> Dictionary:
	var d := of(sim)
	if code == d.code or read_code(code) != code or not find_pal(sim, code).is_empty() or d.pals.size() >= PLACES:
		return {}
	var pal := {"uid": int(d.next_uid), "code": code, "name": name, "since_utc": now, "slot": -1, "n": 0, "sent": 0, "tried": 0, "acts": [], "seen_utc": null, "visited_utc": null}
	d.next_uid = int(d.next_uid) + 1
	d.pals.append(pal)
	d.let_go.erase(code)
	d.given_up.erase(d.code + ">" + code)
	d.knocks = d.knocks.filter(func(k: Dictionary) -> bool: return k.code != code)
	# A present on its way back from there is by their door again, at the same place, so whichever way it went it counts once.
	for b: Dictionary in d.back.filter(func(b: Dictionary) -> bool: return b.home == code and int(b.to) == _mark(d.code, code)):
		pal.slot = int(b.slot)
		pal.n = maxi(int(pal.n), int(b.n))
		pal.tried = pal.n
		pal.acts.append({"n": int(b.n), "do": "gift", "gift": b.gift, "tile": b.tile, "own": b.get("own", [])})
		d.back.erase(b)
	sim.dirty = true
	return pal


## We are friends. Both people get the same two things, once for each friend: half a shell, and a scarf in a colour that
## is worked out from the two codes, so that both phones choose the same one.
static func welcome(sim: Sim, pal: Dictionary) -> void:
	var d := of(sim)
	pal.erase("wait")
	if pal.code not in d.paired:
		d.paired.append(pal.code)
		sim.state.bag.stored_items.append({"id": HALF, "from_place": sim.state.crab.place, "skin": null})
		var scarf := Wardrobe.find(sim, "scarf", float(pal.since_utc))
		scarf.dye = shared_dye(d.code, pal.code)
		scarf.first_dye = scarf.dye  # Its own colour, whatever it is dyed later.
	sim.dirty = true


# --- Knocking ---------------------------------------------------------------------------------------------------------


static func knocks(sim: Sim) -> Array:
	return of(sim).knocks


static func find_knock(sim: Sim, code: String) -> Dictionary:
	for k: Dictionary in knocks(sim):
		if k.code == code:
			return k
	return {}


## Whoever knocked is a friend from now on, and gets a note back. {} if there is no room for more friends, or nobody there.
static func let_in(sim: Sim, code: String, now: float) -> Dictionary:
	var knocked := find_knock(sim, code)
	if knocked.is_empty():
		return {}
	var pal := add_pal(sim, code, knocked.name, now)
	if not pal.is_empty():
		if knocked.has("shut"):
			pal.shut = knocked.shut
		greet(pal, now)
	return pal


## I don't know them. They aren't told, and I'm not asked again.
static func turn_away(sim: Sim, code: String) -> void:
	var d := of(sim)
	d.knocks = d.knocks.filter(func(k: Dictionary) -> bool: return k.code != code)
	if code not in d.let_go:
		d.let_go.append(code)
	_give_up(sim, d.code + ">" + code)


## Nobody's note is at this place by my door any more, so whoever knocked there has gone.
static func nobody_at(sim: Sim, slot: int) -> void:
	var d := of(sim)
	var left: Array = d.knocks.filter(func(k: Dictionary) -> bool: return int(k.slot) != slot)
	if left.size() != d.knocks.size():
		d.knocks = left
		sim.dirty = true


## Knocks of mine that nobody has answered for a month are taken back. `asked` are the numbers of those whose gate has just
## been looked at, because a yes may have come since I last played. Returns whether any were.
static func tired_of_waiting(sim: Sim, now: float, asked: Array) -> bool:
	var tired := pals(sim).filter(func(p: Dictionary) -> bool: return p.has("wait") and int(p.uid) in asked and now - float(p.since_utc) > KNOCKS_FOR)
	for pal: Dictionary in tired:
		let_go(sim, pal)
	return not tired.is_empty()


## The same whichever way round the two are.
static func shared_dye(a: String, b: String) -> String:
	var dyes := Wardrobe.dyes().keys()
	dyes.sort()
	return dyes[hash(a + b if a < b else b + a) % dyes.size()]


static func has_half(sim: Sim) -> bool:
	return sim.stored_count(HALF) > 0 or Rooms.items(sim).any(func(i: Dictionary) -> bool: return i.id == HALF)


static func let_go(sim: Sim, pal: Dictionary) -> void:
	var d := of(sim)
	_take_back(sim, pal)
	d.pals.erase(pal)
	if int(pal.slot) >= 0:
		forget(sim, [door_record(pal.code, int(pal.slot))])
	forget(sim, pal.get("bells", {}).values() + GivenCards.waiting(pal).map(func(c: Dictionary) -> String: return c.r))
	if not pal.has("wait"):
		if pal.code not in d.let_go:
			d.let_go.append(pal.code)
		_give_up(sim, d.code + ">" + pal.code)
		new_key(sim)
	sim.crabs.data.waiting.erase(BEACH + str(int(pal.uid)))
	sim.dirty = true


## Another key, so that the copy is where only those who are friends now can find it.
static func new_key(sim: Sim) -> void:
	var d := of(sim)
	if d.key != "":
		forget(sim, [copy_record(d.key)])
		_give_up(sim, d.key)
	withdraw(sim)
	d.key = new_code(KEY_LONG) if d.code != "" else ""
	d.turn = int(d.turn) + 1
	sim.dirty = true


## Everything this home keeps where friends find it, by name.
static func records(sim: Sim) -> Array:
	var d := of(sim)
	var out: Array = d.gone.duplicate()
	if d.code != "":
		out.append(home_record(d.code))
	if d.key != "":
		out.append(copy_record(d.key))
	for i: Dictionary in d.invites:
		if not i.has("over"):
			out.append(invite_record(i.code))
	for pal: Dictionary in d.pals:
		if int(pal.slot) >= 0:
			out.append(door_record(pal.code, int(pal.slot)))
		out.append_array(pal.get("bells", {}).values())
		out.append_array(GivenCards.waiting(pal).map(func(c: Dictionary) -> String: return c.r))
	return out


## What this home may still have in iCloud.
static func in_icloud(sim: Sim) -> Array:
	var d := of(sim)
	return d.get("icloud", []) + ([] if d.has("off_icloud") else records(sim))


## `ids` are to be taken away from iCloud as well.
static func sweep(sim: Sim, ids: Array) -> void:
	var list: Array = of(sim).get_or_add("icloud", [])
	for id: String in ids:
		if id not in list:
			list.append(id)
	sim.dirty = true


## This home's own notes are listed once. From then on it keeps nothing there.
static func leave_icloud(sim: Sim) -> void:
	if not of(sim).has("off_icloud"):
		sweep(sim, records(sim))
		of(sim).off_icloud = true


static func forget(sim: Sim, ids: Array) -> void:
	for id: String in ids:
		if id not in of(sim).gone:
			of(sim).gone.append(id)
	sim.dirty = true


## My gate isn't there, and this home hadn't seen it for most of a year. Then it wasn't stopped elsewhere, as far as anybody
## can tell, and friends must not be lost by it. A home from before this was written down hasn't said, so it is asked as well.
static func is_lapsed(sim: Sim, now: float) -> bool:
	return now - float(of(sim).get("gate_utc", -INF)) > LAPSED_AFTER


## No more visits. The copy and every note are taken away, and the code is given up. Friends stay in the list.
static func stop(sim: Sim) -> void:
	var d := of(sim)
	for pal: Dictionary in d.pals.filter(func(p: Dictionary) -> bool: return p.has("wait")):
		let_go(sim, pal)
	d.gone = records(sim)
	_give_up(sim, d.code)
	for pal: Dictionary in d.pals:
		_take_back(sim, pal)
	d.code = ""
	d.key = ""
	d.lock = {}
	d.own = {}
	d.invites = []
	d.kept = false
	d.erase("gate_utc")
	d.erase("lapsed")
	d.knocks = []
	d.door = {}
	for pal: Dictionary in d.pals:
		pal.slot = -1
		pal.sent = pal.n
		for key: String in ["bells", "lines", "air", "air_out", "heard", "cards", "carded"]:
			pal.erase(key)
	sim.dirty = true


static func _give_up(sim: Sim, what: String) -> void:
	var d := of(sim)
	if what != "" and what not in d.given_up:
		d.given_up = (d.given_up + [what]).slice(-MOST_GIVEN_UP)
	sim.dirty = true


## Another home was opened on this phone, perhaps an older copy of the same one. What the player gave up since stays given up:
## visits that were stopped are stopped, and people who were let go are strangers.
static func keep_to(sim: Sim, given_up: Array) -> void:
	var d := of(sim)
	for what: String in given_up:
		_give_up(sim, what)
	if d.code == "":
		return
	if d.code in d.given_up:
		stop(sim)
		return
	for what: String in d.given_up.duplicate():
		var code := what.trim_prefix(d.code + ">")
		if code == what:
			continue
		var pal := find_pal(sim, code)
		if not pal.is_empty():
			let_go(sim, pal)
		turn_away(sim, code)
	if d.key in d.given_up:
		new_key(sim)


## My note is on its way out, and there may be a present in it. One that never went is mine again at once. One that may
## have been at their door waits in `back` until it is known whether they had found it.
static func _take_back(sim: Sim, pal: Dictionary) -> void:
	var d := of(sim)
	for act: Dictionary in pal.acts:
		if act.do != "gift":
			continue
		if int(pal.slot) < 0 or int(act.n) > int(pal.get("tried", pal.n)):
			_have_again(sim, act)
		else:
			d.back.append({"note": door_record(pal.code, int(pal.slot)), "home": pal.code, "to": _mark(d.code, pal.code), "slot": int(pal.slot), "n": int(act.n), "gift": act.gift, "tile": act.tile, "own": act.get("own", [])})
	pal.acts = []
	sim.dirty = true


## A present of mine that nobody found. `own` is what was in it as it lay in the satchel: where it was from, and what it has
## seen. That stays on this phone. A present from before that was kept has only what the friend would have got.
static func _have_again(sim: Sim, present: Dictionary) -> void:
	var own: Array = present.get("own", [])
	for piece: Dictionary in own if not own.is_empty() else [present.gift]:
		Friends.receive(sim, piece)


## The note is gone from their door. Whether their home can say yet if the present was found. When it says no, that may be
## because it was found and there was no signal to say so, and then only a copy made later can be believed. `saved` is
## when the copy was kept by iCloud's clock, and `now` is ours.
static func can_tell(sim: Sim, b: Dictionary, read: Dictionary, saved: float, now: float) -> bool:
	if _was_found(b, read):
		return true
	if not b.has("saved"):
		b.saved = saved
		b.asked_utc = now
		sim.dirty = true
	return float(b.saved) != saved or absf(now - float(b.asked_utc)) > TELLS_WITHIN


static func _was_found(b: Dictionary, read: Dictionary) -> bool:
	var place: Dictionary = read.get(str(int(b.slot)), {})
	return place.get("to") == int(b.to) and _took(place, b)


## Whether a present was found, by what their gate says of my place. A note from my other phone may have taken the place of
## the one it was in, and then more has been read than that, but the present never was. A gate from before `g` can't tell.
static func _took(place: Dictionary, present: Dictionary) -> bool:
	return int(place.n) >= int(present.n) and int(place.get("g", present.n)) >= int(present.n)


## `read` is what their home says it has read, or nothing if there is no home. Returns whether the present is mine again.
static func bring_back(sim: Sim, b: Dictionary, read: Dictionary) -> bool:
	of(sim).back.erase(b)
	sim.dirty = true
	if _was_found(b, read):
		return false
	_have_again(sim, b)
	return true


## Whether something is on its way back from there that I left under another code. Until that is settled a new note could
## take the very place that tells.
static func is_settling(sim: Sim, home_code: String) -> bool:
	return of(sim).back.any(func(b: Dictionary) -> bool: return b.home == home_code)


static func name_of(pal: Dictionary) -> String:
	return Friends.name_of(str(pal.get("name", "")))


## A second friend of the same name is "the other Wren".
static func called(sim: Sim, pal: Dictionary) -> String:
	for other: Dictionary in pals(sim):
		if other == pal:
			break
		if other.name == pal.name and name_of(pal) != Friends.name_of(""):
			return Friends.say("the_other", {"name": name_of(pal)})
	return name_of(pal)


static func is_home(pal: Dictionary, now: float) -> bool:
	return pal.get("seen_utc") != null and now - float(pal.seen_utc) < HOME_FOR


static func who_is_home(sim: Sim, now: float) -> Array:
	return pals(sim).filter(func(p: Dictionary) -> bool: return is_home(p, now))


## Whether the shells glow. One found alone keeps a light in it after dark, for whoever has the other half.
static func shells_glow(sim: Sim, now: float) -> bool:
	return not who_is_home(sim, now).is_empty() if not friends(sim).is_empty() else sim.by_night


# --- Invitations ------------------------------------------------------------------------------------------------------


## The one to send, which may have been sent before: a friend who still has it can use it as well.
static func invite(sim: Sim, now: float) -> Dictionary:
	var d := of(sim)
	if d.invites.is_empty() or d.invites[-1].has("over") or absf(float(d.invites[-1].until_utc) - now - INVITE_FOR) > INVITE_FOR - INVITE_LEFT:
		d.invites.append({"code": new_code(INVITE_LONG), "until_utc": now + INVITE_FOR})
		if d.invites.size() > MOST_INVITES:
			forget(sim, d.invites.slice(0, -MOST_INVITES).filter(func(i: Dictionary) -> bool: return not i.has("over")).map(func(i: Dictionary) -> String: return invite_record(i.code)))
			d.invites = d.invites.slice(-MOST_INVITES)
		sim.dirty = true
	return d.invites[-1]


## Whether somebody I don't know yet may come by an invitation.
static func is_inviting(sim: Sim) -> bool:
	return of(sim).invites.any(func(i: Dictionary) -> bool: return not i.has("over"))


## Those that have run out are taken away. Who came by one is still let in, however long their note has waited.
static func end_invites(sim: Sim, now: float) -> void:
	for i: Dictionary in of(sim).invites:
		if not i.has("over") and now >= float(i.until_utc):
			i.over = true
			forget(sim, [invite_record(i.code)])


## Nobody can use one any more. Whoever has, and hasn't been heard of yet, knocks instead.
static func withdraw(sim: Sim) -> void:
	forget(sim, of(sim).invites.filter(func(i: Dictionary) -> bool: return not i.has("over")).map(func(i: Dictionary) -> String: return invite_record(i.code)))
	of(sim).invites = []


## What is kept under an invitation's code.
static func invite_text(sim: Sim, one: Dictionary) -> String:
	return JSON.stringify({"v": 1, "code": of(sim).code, "key": of(sim).key, "until": int(one.until_utc)})


## {code, key}, or {} if it makes no sense or has run out.
static func read_invite(text: String, now: float) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or _whole(json.data.get("v")) != 1 or _whole(json.data.get("until")) < now:
		return {}
	var code: Variant = json.data.get("code")
	var key: Variant = json.data.get("key")
	return {"code": code, "key": key} if code is String and code != "" and read_code(code) == code and key is String and key != "" and read_code(key, KEY_LONG) == key else {}


## Shows that somebody had an invitation, without saying which to others who can read the note.
static func _had(invitation: String, their_code: String) -> String:
	return _slowly(invitation + their_code).left(32)


## I have an invitation, so we are friends and I have the key. `gate` is what their gate says now. {} if there is no room
## for more friends, or it isn't their gate.
static func take_invite(sim: Sim, invitation: String, says: Dictionary, gate: Dictionary, now: float) -> Dictionary:
	if gate.get("at") != _seal(says.key) or code_for(gate.shut) != says.code:
		return {}
	var pal := find_pal(sim, says.code)
	if pal.is_empty():
		pal = _new_pal(sim, says.code, gate.name, now)
		if pal.is_empty():
			return {}
		pal.shut = gate.shut
		pal.wait = true
	elif not is_theirs(sim, pal, gate.shut):
		return {}
	pal.inv = _had(invitation, of(sim).code)
	take_key(sim, pal, gate, says.key)
	if pal.has("wait"):
		welcome(sim, pal)
	greet(pal, now)
	return pal


static func _was_invited(sim: Sim, code: String, shows: Variant) -> bool:
	return shows is String and shows.length() == 32 and of(sim).invites.any(func(i: Dictionary) -> bool: return _had(i.code, code) == shows)


# --- Both playing -----------------------------------------------------------------------------------------------------


## What friends who have this key look for each other by, when both are playing. It says nothing about the key.
static func live(key: String) -> String:
	return ("live " + key).sha256_text() if key != "" else ""


# --- The gate ---------------------------------------------------------------------------------------------------------


## What is kept under my code. `at` says which key opens the home now. `yes` is that key, for each friend who
## hasn't got it, locked for them. `turn` and `own` are for another phone of mine with this home: how many times the
## key has changed, and what is in `own_words`, locked for myself. `mark` is which of my homes wrote it: see `take_up`.
static func gate_of(sim: Sim) -> String:
	var d := of(sim)
	var read := {}
	for slot: String in d.door:
		read[slot] = {"n": int(d.door[slot].n), "to": _mark(d.door[slot].code, d.code)}
		if d.door[slot].has("g"):
			read[slot].g = _whole(d.door[slot].g)
		var writer := find_pal(sim, d.door[slot].code)
		if writer.has("heard"):  # How far I have read what they left with the radio.
			read[slot].l = int(writer.heard)
		if writer.has("carded"):  # And which of their cards I have.
			read[slot].c = int(writer.carded)
	var yes := {}
	for pal: Dictionary in friends(sim):
		if pal.get("has") != _seal(d.key) and pal.get("yes", {}).get("key") == _seal(d.key):
			yes[_seal(pal.code + d.code)] = pal.yes.text
	return JSON.stringify({"v": 2, "name": Friends.outside(sim), "at": _seal(d.key), "shut": d.lock.get("shut", ""), "read": read, "yes": yes,
		"mark": Along.mark_of(sim.state), "turn": int(d.turn), "own": d.own.get("text", "") if d.own.get("key") == _seal(d.key) else "",
		"notes": LOCKED if d.lock.get("open", "") != "" and d.lock.get("shut", "") != "" else 2})


## My key, and who had been let go when it was new. Nobody can tell from the gate when somebody is turned away later.
static func own_words(sim: Sim) -> String:
	return " ".join([of(sim).key] + of(sim).let_go.slice(-MOST_OUT))


## Whether that still has to be locked for my other phone.
static func needs_own(sim: Sim) -> bool:
	return of(sim).own.get("key") != _seal(of(sim).key) and of(sim).lock.has("shut")


static func lock_own(sim: Sim, key: String, text: String) -> void:
	of(sim).own = {"key": _seal(key), "text": text}
	sim.dirty = true


## `gate` is my own, as it stands. Whether another phone with this home has changed the key since this one knew it.
static func is_changed(sim: Sim, gate: Dictionary) -> bool:
	var d := of(sim)
	return gate.get("shut", "") != "" and gate.shut == d.lock.get("shut") and gate.own != "" and gate.at != _seal(d.key) and int(gate.turn) >= int(d.turn)


## The other phone's key is mine too, and whoever was let go there is let go here. `own` is what the gate's said once unlocked.
static func keep_up(sim: Sim, gate: Dictionary, own: String) -> bool:
	var d := of(sim)
	var key := own.get_slice(" ", 0)
	var out := own.split(" ").slice(1)
	if key == "" or read_code(key, KEY_LONG) != key or _seal(key) != gate.at:
		return false
	for one: Dictionary in pals(sim) + knocks(sim):
		if one.code not in out:
			continue
		if one.has("uid"):
			let_go(sim, one)
		else:
			turn_away(sim, one.code)
	new_key(sim)
	d.key = key
	d.turn = int(gate.turn)
	return true


## Another home of mine with the same friends was open on another phone since. What was read there went to that home, and isn't
## read here as well. With the same home on both phones that is left alone: the player chooses which of the two goes on, and a
## present that was unpacked in the other would be gone. Returns whether the gate and the copy are the other home's now.
static func take_up(sim: Sim, gate: Dictionary) -> bool:
	if gate.get("shut", "") != of(sim).lock.get("shut") or gate.get("mark", "") in ["", Along.mark_of(sim.state)]:
		return false
	var d := of(sim)
	for slot: String in gate.read:
		var read: Dictionary = gate.read[slot]
		var who: Array = d.pals.filter(func(p: Dictionary) -> bool: return _mark(p.code, d.code) == int(read.to))
		if who.is_empty() or int(read.n) > LATEST:
			continue
		var place: Dictionary = d.door.get(slot, {})
		if place.get("code") != who[0].code:
			place = {"code": who[0].code, "n": 0, "g": 0}
			d.door[slot] = place
		place.n = maxi(int(place.n), int(read.n))
		if read.has("g"):
			place.g = maxi(_whole(place.get("g")), int(read.g))
		for pair: Array in [["heard", "l"], ["carded", "c"]]:
			if read.has(pair[1]):
				who[0][pair[0]] = maxi(_whole(who[0].get(pair[0])), int(read[pair[1]]))
	sim.dirty = true
	return true


## Friends who haven't got my key, and whose lock I know. It is locked for each of them before the gate is kept.
static func without_key(sim: Sim) -> Array:
	var key := _seal(of(sim).key)
	return friends(sim).filter(func(p: Dictionary) -> bool: return p.get("has") != key and p.get("yes", {}).get("key") != key and p.has("shut"))


static func locked(sim: Sim, pal: Dictionary, key: String, text: String) -> void:
	pal.yes = {"key": _seal(key), "text": text}
	sim.dirty = true


## {v, name, at, shut, read, yes, mark, turn, own, notes}, or {} if it makes no sense. `yes` is there for somebody who was let in. The first version had
## the whole home here.
static func read_gate(text: String, sim: Sim, whose: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or _whole(json.data.get("v")) not in [1, 2]:
		return {}
	var yes: Variant = Friends._group(json.data.get("yes")).get(_seal(of(sim).code + whose))
	return {"v": _whole(json.data.v), "name": _known_name(json.data.get("name")), "at": json.data.at if json.data.get("at") is String else "",
		"shut": _known_shut(json.data.get("shut")), "read": _read_places(json.data), "yes": yes if yes is String and yes.length() < 400 else "",
		"mark": known_mark(json.data.get("mark")), "turn": _whole(json.data.get("turn")), "own": json.data.own if json.data.get("own") is String and json.data.own.length() < 1000 else "",
		"notes": _whole(json.data.get("notes"))}


## Whether it was kept by a game newer than this one, which knows records up to `known`. Then it is this game that has to be
## brought up to date, and nothing is wrong with what was kept.
static func is_newer(text: String, known: int) -> bool:
	var json := JSON.new()
	return json.parse(text) == OK and json.data is Dictionary and _whole(json.data.get("v")) > known


## Whether it is theirs. A friend from before there were locks is known by the first one they show.
static func is_theirs(sim: Sim, pal: Dictionary, shut: String) -> bool:
	if not pal.has("shut") and shut != "":
		pal.shut = shut
		sim.dirty = true
	return pal.get("shut", "") == shut


static func _read_places(data: Dictionary) -> Dictionary:
	var read := {}
	for slot in SLOTS:
		var place: Variant = Friends._group(data.get("read")).get(str(slot))
		if place is Dictionary:
			read[str(slot)] = {"n": _whole(place.get("n")), "to": _whole(place.get("to"), -1)}
			if place.has("g"):
				read[str(slot)].g = _whole(place.g)
			if place.has("l"):
				read[str(slot)].l = _whole(place.l)
			if place.has("c"):
				read[str(slot)].c = _whole(place.c)
	return read


## Whether there is a key for me at the gate that I haven't got.
static func has_yes(pal: Dictionary, gate: Dictionary) -> bool:
	return gate.yes != "" and (pal.get("key", "") == "" or _seal(pal.key) != gate.at)


## `key` is what `yes` said once it was unlocked. Whether it is the one that opens their home.
static func take_key(sim: Sim, pal: Dictionary, gate: Dictionary, key: String) -> bool:
	if read_code(key, KEY_LONG) != key or key == "" or _seal(key) != gate.at:
		return false
	pal.key = key
	pal.sent = -1  # My note says which key I have.
	sim.dirty = true
	return true


static func opens(pal: Dictionary, gate: Dictionary) -> bool:
	return not pal.has("wait") and pal.get("key", "") != "" and _seal(pal.key) == gate.at


## Says which one is meant, to those who know it already.
static func _seal(of_what: String) -> String:
	return of_what.sha256_text().left(16)


# --- The copy of a home -----------------------------------------------------------------------------------------------


## What is kept for friends who were let in. Nothing typed is in it but what the player calls themselves.
static func copy_of(sim: Sim) -> String:
	var home := Rooms.whole(sim).duplicate()
	home.giant_scarf = Friends.scarf_of(home)
	if Folk.caller(sim) == "" and home.get("folk") is Dictionary:  # Somebody who was here for tea, and has gone.
		home.folk = home.folk.merged({"caller": {}}, true)
	var crabs := sim.crabs.out().map(func(c: Dictionary) -> Dictionary: return {"uid": int(c.uid), "kind": c.kind, "age": c.age, "shell": c.shell, "glaze": int(c.glaze)})
	return JSON.stringify({"v": 1, "name": Friends.shown(sim), "mark": Along.mark_of(sim.state), "tide": home_tide(sim), "crabs": crabs, "home": Party.pack(as_seen(home, sim))})


## Whose note was read, as a number only they can tell is theirs. Their code would let anybody visit them.
static func _mark(whose: String, at_home: String) -> int:
	return hash(whose + at_home) % 1000000


## Three common kinds that turn up more often on this home's beaches. Of the kinds a home sees more of, only the common
## and uncommon ones are told, or friends would be a way round finding the rare ones.
static func home_tide(sim: Sim) -> Array:
	return common_first(sim.crabs, sim.crabs.home_tide(), hash(str(sim.state.save_id)))


static func common_first(crabs: Crabs, from: Array, seed_value: int) -> Array:
	var plain := crabs.kinds.keys().filter(func(id: String) -> bool: return crabs.kinds[id].rarity in ["common", "uncommon"])
	var out := from.filter(func(id: Variant) -> bool: return id is String and id in plain).slice(0, 3)
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	while out.size() < 3:
		var id: String = plain[r.randi() % plain.size()]
		if id not in out:
			out.append(id)
	return out


## Which home of the player's it is, or "" if that makes no sense or nobody said.
static func known_mark(mark: Variant) -> String:
	return mark if mark is String and mark.length() == 8 and mark.is_valid_hex_number() else ""


## A copy as it may be shown: {name, mark, tide, crabs, state}, or {} if it makes no sense. `who` is whose it is said to be.
static func read_copy(text: String, sim: Sim, who: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or _whole(json.data.get("v")) != 1 or not json.data.get("home") is String:
		return {}
	var state := as_seen(Party.unpack(json.data.home), sim)
	if state.is_empty():
		return {}
	var crabs := []
	for c: Variant in (json.data.crabs if json.data.get("crabs") is Array else []).slice(0, CRABS):
		var known := Friends.tidy_crab(c, sim)
		if not known.is_empty():
			var uid := _whole(c.get("uid"))  # What it wears is kept by its number.
			var taken := crabs.any(func(other: Dictionary) -> bool: return other.uid == uid)
			known.uid = uid if uid > 0 and uid < OTHERS and not taken else OTHERS + crabs.size()
			crabs.append(known)
	return {"name": _known_name(json.data.get("name")), "mark": known_mark(json.data.get("mark")), "crabs": crabs, "state": state,
		"tide": common_first(sim.crabs, json.data.tide if json.data.get("tide") is Array else [], hash(who))}


## A whole number from somewhere else that may be as large as a time.
static func _whole(n: Variant, otherwise := 0) -> int:
	return int(Friends.number(n, otherwise))


## A name that can be shown, or "". Nothing else is ever kept or passed on.
static func _known_name(id: Variant) -> String:
	return Friends.known_name(id) if id is String else ""


## What a visitor sees of a home, and nothing else. It is put together piece by piece on top of an empty home, both when
## it is kept and when it is read. So nothing goes along by accident, and nothing comes that can't be drawn or walked
## round. {} if it makes no sense.
static func as_seen(state: Dictionary, sim: Sim) -> Dictionary:
	var out := Friends.tidy_visit(state, sim.content)
	if out.is_empty() or "terrace_1" not in Friends._list(state.home.get("terraces")):
		return {}
	var giant: Dictionary = out.crab
	giant.leaves_utc = null
	giant.walks = 0
	out.visit.number = 3 + int(out.visit.number) % 3  # Every third visit the beaches are a little different. How many there were is nobody's business.
	var squares: Array = out.home.items
	out.home.items = _where_there_is_room(squares, sim.content, out.home.terraces, squares)
	out.home.plants = _where_there_is_room(out.home.plants, sim.content, out.home.terraces, squares)
	return out


## Where things can't be, or a second one on top of the first, they are left out. Who a parcel is from is between the two
## of them, and when a thing was put there is only told to those who are asked in.
static func _where_there_is_room(things: Array, content: Content, terraces: Array, squares: Array) -> Array:
	var had := {}
	var land := {}  # Boards beside a terrace that is there, and joined to it.
	for level: String in terraces:
		var laid := {}
		for square: Dictionary in squares:
			if content.layer_of(square.id) == Content.LAND and Content.land_level(Sim.tile_of(square), terraces) == level:
				laid[Sim.tile_of(square)] = true
		for tile: Vector2i in Land.cut_off(level, laid):
			laid.erase(tile)
		land.merge(laid)
	return things.filter(func(thing: Dictionary) -> bool:
		thing.erase("from")
		thing.erase("placed_utc")
		thing.erase("planted_utc")
		var tile := Sim.tile_of(thing)
		var floor_ := House.down(tile)
		var layer := content.layer_of(thing.id)
		var spot := [tile, layer] if layer not in [Content.RIM, Content.WALL] else ([Rims.line(tile, int(thing.turn)), layer] if layer == Content.RIM else [tile, posmod(int(thing.turn), 4), layer])
		if thing.has("spot"):  # Two stand on one tile of a garden bed.
			spot.append(int(thing.spot))
		var inside := terraces.any(func(id: String) -> bool: return Content.has_tile(id, floor_))
		if thing.id in ["unknown", Land.SEED] or had.has(spot) or not land.has(floor_) and (not inside or layer == Content.LAND):
			return false
		had[spot] = true
		return true)


# --- What a visitor leaves ----------------------------------------------------------------------------------------------


static func _next_n(pal: Dictionary, now: float) -> int:
	pal.n = maxi(int(pal.n) + 1, int(Friends.moment(now)))  # Later than anything from before, even on a new phone.
	return pal.n


## The gate says how far my note has been read. What has been found needn't be said again. After an older copy of my own
## home was brought back it also knows better than I do which place is mine, and how far I had counted.
static func take_read(sim: Sim, pal: Dictionary, gate: Dictionary) -> void:
	var me := _mark(of(sim).code, pal.code)
	var mine: Array = gate.read.keys().filter(func(slot: String) -> bool: return int(gate.read[slot].to) == me and int(gate.read[slot].n) <= LATEST)  # Not those of whoever had my place before.
	mine.sort_custom(func(a: String, b: String) -> bool: return int(gate.read[a].n) > int(gate.read[b].n))
	for slot: String in mine:
		var place: Dictionary = gate.read[slot]
		if int(pal.slot) < 0:
			pal.slot = int(slot)
		if int(place.n) > int(pal.n):
			if int(pal.sent) == int(pal.n):
				pal.sent = int(place.n)
			pal.n = int(place.n)
			sim.dirty = true
		if int(slot) == int(pal.slot):
			var left: Array = pal.acts.filter(func(a: Dictionary) -> bool: return int(a.n) > int(place.n))
			for act: Dictionary in pal.acts:
				if act.do == "gift" and int(act.n) <= int(place.n) and not _took(place, act):  # They never saw it, so it is said again.
					pal.n = int(pal.n) + 1
					act.n = pal.n
					sim.dirty = true
					left.append(act)
			if left.size() != pal.acts.size():
				pal.acts = left
				sim.dirty = true


## Whether the gate shows that my whole note was read. If not, it may never have come, and can be sent again without harm.
static func was_read(sim: Sim, pal: Dictionary, gate: Dictionary) -> bool:
	return pal.acts.is_empty() and int(gate.read.get(str(int(pal.slot)), {}).get("to", -1)) == _mark(of(sim).code, pal.code)


## My note is about to go to this place. It is written down first, because if the answer is lost or the game is closed the
## note may be there all the same, and a second one somewhere else would be read as well.
static func claim(sim: Sim, pal: Dictionary, slot: int) -> void:
	pal.slot = slot
	pal.tried = maxi(int(pal.get("tried", 0)), int(pal.n))
	of(sim).gone.erase(door_record(pal.code, slot))
	sim.dirty = true


## My place turned out to belong to another Apple Account, perhaps the one this phone had before. What still stands there
## will be found there, so it isn't said again at another place.
static func move_place(sim: Sim, pal: Dictionary, standing: String) -> void:
	var json := JSON.new()
	var there := Friends._list(json.data.get("acts")) if json.parse(standing) == OK and json.data is Dictionary else []
	var said := Friends._list(json.data.get("said")) if json.data is Dictionary and is_mine(sim, pal, standing) else []  # A locked one.
	pal.acts = pal.acts.filter(func(a: Dictionary) -> bool:
		return _said(sim, a) not in said and not there.any(func(b: Variant) -> bool: return b is Dictionary and _whole(b.get("n")) == int(a.n) and is_same(b.get("do"), a.do)))
	pal.slot = -1
	sim.dirty = true


## One parcel at a time. The next can be left once this one has been found.
static func can_leave_gift(pal: Dictionary) -> bool:
	return not pal.acts.any(func(a: Dictionary) -> bool: return a.do == "gift")


## `mark` is which of their homes it was left at, here and below. They may have gone to another by the time they find it.
static func leave_gift(sim: Sim, pal: Dictionary, gift: Dictionary, tile: Vector2i, now: float, from_home := false, mark := "") -> bool:
	if not can_leave_gift(pal) or not Friends.can_be_given(sim.content, gift):
		return false
	var pieces := Presents.take(sim, Presents.lines(gift))
	if pieces.is_empty():
		return false
	var wrapped := Presents.from_pieces(sim.content, pieces)  # Shape, dye, patches and names go with each thing.
	if not Presents.fits(wrapped):
		for piece: Dictionary in pieces:
			Friends.receive(sim, piece)
		return false
	Fruits.sent(sim, Presents.lines(wrapped))
	gift.clear()
	gift.merge(wrapped)  # Whoever called shows the very same.
	pal.acts.append({"n": _next_n(pal, now), "do": "gift", "gift": gift, "tile": [tile.x, tile.y], "own": pieces})
	if from_home:
		pal.acts[-1].sent = true
	_at_home(pal.acts[-1], mark)
	return true


static func _at_home(act: Dictionary, mark: String) -> void:
	if mark != "":
		act.mark = mark


static func leave_water(sim: Sim, pal: Dictionary, plant: Dictionary, now: float, mark := "") -> void:
	var watered: Array = pal.acts.filter(func(a: Dictionary) -> bool: return a.do == "water" and a.get("mark", "") == mark)
	if watered.size() < MOST_WATERED and not watered.any(func(a: Dictionary) -> bool: return int(a.uid) == int(plant.uid) and int(a.stage) == int(plant.stage)):
		pal.acts.append({"n": _next_n(pal, now), "do": "water", "uid": int(plant.uid), "stage": int(plant.stage)})
		_at_home(pal.acts[-1], mark)
		sim.dirty = true


## What was written in their guest book. There is one page for each visit, so a second goes in place of the first.
static func leave_page(sim: Sim, pal: Dictionary, number: int, stamp: String, line: String, now: float) -> void:
	pal.acts = pal.acts.filter(func(a: Dictionary) -> bool: return a.do != "page" or int(a.k) != number)
	pal.acts.append({"n": _next_n(pal, now), "do": "page", "k": number, "s": stamp, "l": line})
	sim.dirty = true


## One set of tracks, wherever they were last.
static func leave_print(sim: Sim, pal: Dictionary, tile: Vector2i, now: float, mark := "") -> void:
	pal.acts = pal.acts.filter(func(a: Dictionary) -> bool: return a.do != "print")
	pal.acts.append({"n": _next_n(pal, now), "do": "print", "tile": [tile.x, tile.y], "at": int(now)})
	_at_home(pal.acts[-1], mark)
	pal.visited_utc = now
	sim.state.friends.visits = int(sim.state.friends.visits) + 1
	sim.dirty = true


## A note with nothing in it yet but who I am, so that a friend whose code I typed hears of it.
static func greet(pal: Dictionary, now: float) -> void:
	_next_n(pal, now)


## My note at a friend's door. `crab` is who walks with me.
static func note(sim: Sim, pal: Dictionary, crab: Dictionary) -> String:
	var acts: Array = pal.acts.map(func(a: Dictionary) -> Dictionary:
		var out := a.duplicate()
		out.erase("own")
		return out)
	# A game that reads only the first kind of note would unpack a taller cottage as a plain one. This way it waits there.
	var tall := acts.any(func(a: Dictionary) -> bool: return a.do == "gift" and Presents.is_built_on(a.gift))
	return JSON.stringify({"v": 2 if tall else 1, "from": of(sim).code, "name": Friends.shown(sim), "crab": crab.get("kind", ""), "has": _seal(pal.key) if pal.get("key", "") != "" else "", "shut": of(sim).lock.get("shut", ""), "inv": pal.get("inv", ""), "acts": acts}.merged(RadioLines.for_note(pal)).merged(GivenCards.for_note(pal)))


static func is_from(text: String, code: String) -> bool:
	var json := JSON.new()
	return json.parse(text) == OK and json.data is Dictionary and is_same(json.data.get("from"), code)


# --- A note only the friend can read ----------------------------------------------------------------------------------
#
# A note by a door is locked for whoever lives there, once their gate says that their game can open one. A game from
# before that gets it as it always was. Around the locked words are only a mark by which I know my own note again, and
# one for each thing in it, so that I can tell what stands there already. Both are made with my half of my own lock,
# which never leaves this phone, so they mean nothing to anybody else.


## The gate says whether their game opens a locked note. True if that is news, so that my note has to go again.
static func take_locks(pal: Dictionary, gate: Dictionary) -> bool:
	var can: bool = int(gate.get("notes", 0)) >= LOCKED and gate.get("shut", "") != ""
	if can == (pal.get("locks") == true):
		return false
	if can:
		pal.locks = true
	else:
		pal.erase("locks")
	return true


## Whether my note to them is to be locked.
static func locks_for(sim: Sim, pal: Dictionary) -> bool:
	return pal.get("locks") == true and pal.get("shut", "") != "" and of(sim).lock.get("open", "") != ""


## `locked` is my note, locked for them. What goes by their door.
static func wrap(sim: Sim, pal: Dictionary, locked: String) -> String:
	return JSON.stringify({"v": LOCKED, "of": _mine(sim, pal.code), "said": pal.acts.map(func(a: Dictionary) -> String: return _said(sim, a)), "x": locked})


## The locked words of a note, or "" if it is one that can be read as it is.
static func locked_in(text: String) -> String:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or _whole(json.data.get("v")) != LOCKED:
		return ""
	return json.data.x if json.data.get("x") is String else ""


## Whether a note by their door is my own, locked or not.
static func is_mine(sim: Sim, pal: Dictionary, text: String) -> bool:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return false
	return is_same(json.data.get("of"), _mine(sim, pal.code)) if _whole(json.data.get("v")) == LOCKED else is_same(json.data.get("from"), of(sim).code)


## Whether a note by my door, as it can be read, is nobody's: not a note at all, or from somebody I turned away or let go.
## Its place can be cleared for somebody else. One that only a newer game understands is left.
static func is_nobodys(sim: Sim, text: String) -> bool:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or _whole(json.data.get("v")) < 1:
		return true
	if _whole(json.data.v) > 2:
		return _whole(json.data.v) == LOCKED and not json.data.get("x") is String
	var code: String = json.data.from if json.data.get("from") is String else ""
	if code == "" or code == of(sim).code or read_code(code) != code:
		return true
	return code in of(sim).let_go and find_pal(sim, code).is_empty() and not _was_invited(sim, code, json.data.get("inv"))


static func _mine(sim: Sim, their_code: String) -> String:
	return ("mine %s %s" % [of(sim).lock.get("open", ""), their_code]).sha256_text().left(16)


static func _said(sim: Sim, act: Dictionary) -> String:
	return ("said %s %d %s" % [of(sim).lock.get("open", ""), int(act.n), act.do]).sha256_text().left(16)


## Reads one of the notes at my door. Returns what came of it: {pal, new, invited, gifts, watered, printed}, {knock} for
## somebody who would like to be let in, or {} for nothing new. `invited`: they are a friend since, by an invitation.
## `newer`: a parcel waits that only a newer game can open.
static func read_note(sim: Sim, slot: int, text: String, now: float) -> Dictionary:
	var room := Rooms.step_out(sim)  # They called at the garden, also while the player is in a room.
	var news := _read_note(sim, slot, text, now)
	Rooms.step_in(sim, room)
	return news


static func _read_note(sim: Sim, slot: int, text: String, now: float) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or _whole(json.data.get("v")) not in [1, 2]:
		return {}
	var d := of(sim)
	var code: String = json.data.from if json.data.get("from") is String else ""
	if d.code == "" or code == d.code or read_code(code) != code:
		return {}
	var pal := find_pal(sim, code)
	var invited := pal.is_empty() and _was_invited(sim, code, json.data.get("inv"))  # Also somebody who was let go before that.
	if code in d.let_go and not invited:
		return {}
	var name := _known_name(json.data.get("name"))
	var shut := _known_shut(json.data.get("shut"))
	if not is_theirs(sim, pal, shut) if not pal.is_empty() else find_knock(sim, code).get("shut") != shut and code_for(shut) != code:
		return {}  # Somebody else has put their code on it.
	var place: Dictionary = d.door.get(str(slot), {})
	if place.get("code") != code:
		place = {"code": code, "n": 0, "g": 0}
		d.door[str(slot)] = place
		sim.dirty = true
	if invited:
		pal = add_pal(sim, code, name, now)
		if not pal.is_empty():
			pal.shut = shut
			greet(pal, now)
	if pal.is_empty():  # What else is in the note stays unread until they are let in.
		return _hear_knock(sim, slot, code, name, shut)
	var fresh := pal.has("wait") or invited
	if pal.has("wait"):  # I knocked there too, so we have both asked.
		welcome(sim, pal)
	var has: String = json.data.has if json.data.get("has") is String and json.data.has.length() <= 16 else ""
	if pal.name != name or pal.get("has", "") != has:
		pal.name = name
		pal.has = has
		sim.dirty = true
	var crab: String = json.data.crab if sim.crabs.kinds.has(json.data.get("crab")) else ""
	var out := {"pal": pal, "new": fresh, "invited": invited, "gifts": 0, "sent": false, "watered": [], "printed": false, "wrote": false, "newer": false}
	var acts := Friends._list(json.data.get("acts")).slice(0, 50)
	acts = acts.filter(func(a: Variant) -> bool: return a is Dictionary and _whole(a.get("n"), -1) > int(place.n) and _whole(a.n) <= LATEST)
	acts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _whole(a.n) < _whole(b.n))
	var page := {}  # Theirs in the guest book, for all that this note tells of.
	for act: Dictionary in acts.slice(0, MOST_WATERED + 3):
		var here := _is_about_this(sim, act)
		match act.get("do") if here or act.get("do") not in ["water", "print"] else "":
			"gift":
				# Without room it stays unread, and comes in when there is some. So does something only a newer game knows.
				if out.gifts == 0:
					var parcel := Friends.leave_parcel(sim, act.gift, Post.foot(sim, Vector2i(2, 4)) if act.get("sent") == true else _tile(act if here else {}), name, now) if Friends.can_be_given(sim.content, act.get("gift")) else {}
					if parcel.is_empty():
						out.newer = Friends.is_too_new(sim.content, act.get("gift"))
						break
					parcel.pal = int(pal.uid)  # Two friends can have the same name.
					out.gifts = 1
					place.g = _whole(act.n)
					if act.get("sent") == true:
						out.sent = true  # They weren't here, so it isn't a visit for the guest book.
					else:
						page = _page(sim, page, name, crab, now, "parcel")
			"water":
				var plant := sim.by_uid(_whole(act.get("uid"), -1))
				if plant.has("stage") and int(plant.stage) == _whole(act.get("stage"), -1) and sim.care(plant, now):
					out.watered.append(plant.id)
					page = _page(sim, page, name, crab, now, "water")
			"page":
				var known := GuestBook.numbered(sim, GuestBook.number(act.get("k")))
				page = known if known.get("who") == name else _page(sim, page if page.get("stamp", "") == "" else {}, name, crab, now, "", false)
				out.wrote = GuestBook.write(sim, page, {"n": act.get("k"), "s": act.get("s"), "l": act.get("l")}) or out.wrote
			"print":
				d.prints = d.prints.filter(func(p: Dictionary) -> bool: return p.from != int(pal.uid))
				var tile := _tile(act)
				d.prints.append({"tile": [tile.x, tile.y], "from": int(pal.uid), "crab": crab, "t": clampf(_whole(act.get("at"), int(now)), now - 30.0 * 86400.0, now), "until_utc": now + PRINTS_LAST})
				d.prints = d.prints.slice(-MOST_PRINTS)
				out.printed = true
				page = _page(sim, page, name, crab, now)
				sim.state.friends.hosted = int(sim.state.friends.hosted) + 1
		place.n = _whole(act.n)
		sim.dirty = true
	return out if fresh or out.gifts > 0 or not out.watered.is_empty() or out.printed or out.wrote or out.newer else {}


## Plants and squares are those of the home that was open when a friend was there. Now it may be another of the player's.
## A game from before there were marks doesn't say which.
static func _is_about_this(sim: Sim, act: Dictionary) -> bool:
	var mark := known_mark(act.get("mark"))
	return mark == Along.mark_of(sim.state) if mark != "" else not Along.is_one_of_many(sim.state)


## The page of whoever this note is from, begun if there is none yet, with what else they did.
## They may have written on it already: a visit can take more than one note.
static func _page(sim: Sim, page: Dictionary, name: String, crab: String, now: float, what := "", written := true) -> Dictionary:
	if page.is_empty():
		page = GuestBook.lately(sim, name, now, written)
	if page.is_empty():
		page = GuestBook.begin(sim, name, crab, now)
	GuestBook.did(sim, page, what)
	return page


static func _hear_knock(sim: Sim, slot: int, code: String, name: String, shut: String) -> Dictionary:
	var known := find_knock(sim, code)
	if not known.is_empty():
		if known.name != name or int(known.slot) != slot:
			known.slot = slot  # They may have knocked again, at another place.
			known.name = name
			sim.dirty = true
		return {}
	nobody_at(sim, slot)  # Whoever knocked here before has gone.
	var new := {"code": code, "name": name, "slot": slot, "shut": shut}
	knocks(sim).append(new)
	sim.dirty = true
	return {"knock": new}


static func _tile(act: Dictionary) -> Vector2i:
	var t := Friends._list(act.get("tile"))
	return Vector2i(clampi(_whole(t[0], 2), -40, 40), clampi(_whole(t[1], 4), -40, 40)) if t.size() == 2 else Vector2i(2, 4)


## Tracks that haven't been swept away yet.
static func prints(sim: Sim, now: float) -> Array:
	var d := of(sim)
	var left: Array = d.prints.filter(func(p: Dictionary) -> bool: return now < float(p.until_utc))
	if left.size() != d.prints.size():
		d.prints = left
		sim.dirty = true
	return left
