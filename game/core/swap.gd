class_name Swap
extends RefCounted
## Two friends exchanging things in person: what each has put down, what each has asked for, and whether both are happy
## with exactly this. It knows no screens and no Apple. friends/swapping.gd sends what words() gives and passes on what comes.
##
## Each phone sends the list of what is in its satchel once, and after that both speak of things by their place in it.
## Every change to what somebody gives makes a new turn of theirs. Being happy is always about one turn of each, so any
## change by either takes both answers back by itself, however late a message is.
##
## The things change hands on one phone, the keeper's: it takes in the other's, gives out its own and saves, all at once, and
## writes down what it gave until the other has it. The other keeps a note of the swap until then. So if the line goes at
## the worst moment nobody is left with nothing: whoever hasn't heard has their own back, and it is put right when the two
## next meet. state.swaps = {"waiting": [{id, gave, want, t_utc}], "done": [{id, gift, t_utc}]}

const MOST_IN_BAG := 400  ## Different things one satchel can show.
const PIECE := 2600  ## Letters of the list in one message.
const MOST_KEPT := 12  ## Swaps nobody has heard the end of. One that is forgotten too soon is somebody's loss, so it is more than one evening of bad signal makes.
const FORGET := 365.0 * 86400.0  ## Friends may not meet for months. What the keeper gave is nowhere else until they do.

var mine := []  ## Lines from Presents.in_satchel, only those that can be given.
var theirs := []  ## Lines from their phone, tidied. {} for a thing this game doesn't know.
var give := {}  ## Place in `mine` to how many.
var ask := []  ## Places in `theirs` that I'd like.
var get_back := {}  ## Place in `theirs` to how many: what they give.
var asked := []  ## Places in `mine` they'd like.
var unknown := []  ## Places in `mine` that their game doesn't know.
var turn := 0
var their_turn := -1
var _happy_with := -2  ## The turn of theirs that I am happy with, together with my own as it is now.
var _their_happy := -2  ## And the turn of mine they are happy with.
var _count := 0
var _their_count := -1
var _of := -1  ## How many things their list has, once it has begun to come.
var they_have := 0  ## How many of my list they have.


func _init(sim: Sim) -> void:
	mine = Presents.in_satchel(sim).filter(func(l: Dictionary) -> bool: return l.why == "").slice(0, MOST_IN_BAG)


# --- The two lists ------------------------------------------------------------------------------------------------


## My satchel, in pieces small enough for a guest to send. No names go with it: not who made a thing, nor who gave it.
func bag(content: Content) -> Array:
	var out := []
	var piece := []
	var letters := 0
	for i in mine.size():
		var line: Dictionary = Presents._tidy_line(content, mine[i].merged(mine[i].get("item", {})))
		for key: String in ["by", "sewn", "built_utc", "plant"]:
			line.erase(key)
		line.have = mine[i].have
		var long := JSON.stringify(line).length()
		if letters + long > PIECE and not piece.is_empty():
			out.append({"at": i - piece.size(), "of": mine.size(), "lines": piece})
			piece = []
			letters = 0
		piece.append(line)
		letters += long
	out.append({"at": mine.size() - piece.size(), "of": mine.size(), "lines": piece})
	return out


## A piece of theirs. They come in order, and one that was lost comes again.
func hear_bag(content: Content, with: Dictionary) -> void:
	var of := Friends.whole(with.get("of"), -1)
	if of < 0 or of > MOST_IN_BAG or _of >= 0 and of != _of or Friends.whole(with.get("at"), -1) != theirs.size():
		return
	_of = of
	for line: Variant in Friends._list(with.get("lines")).slice(0, _of - theirs.size()):
		theirs.append(_tidy(content, line))


static func _tidy(content: Content, line: Variant) -> Dictionary:
	var all := Presents.lines(line)
	if all.size() != 1 or not Presents.knows(content, all[0]) or Presents.is_bundle(line):
		return {}
	var out := Presents._tidy_line(content, all[0])
	out.kind = all[0].kind
	out.erase("many")
	out.erase("plant")
	out.have = clampi(Friends.whole(line.get("have"), 1), 1, Presents.MOST_MANY)
	return out


func has_their_bag() -> bool:
	return _of >= 0 and theirs.size() == _of


# --- What lies between them ---------------------------------------------------------------------------------------


## Lines of mine as Presents.take wants them.
func lines_given() -> Array:
	return give.keys().map(func(i: int) -> Dictionary:
		var line := {"kind": mine[i].kind, "id": mine[i].id, "many": give[i]}
		if mine[i].has("key"):
			line.key = mine[i].key
		return line)


## Returns whether it could be: no more than there is, and no more than one present holds.
func set_give(sim: Sim, i: int, many: int) -> bool:
	if i < 0 or i >= mine.size() or i in unknown:
		return false
	var had: int = give.get(i, 0)
	many = clampi(many, 0, mine[i].have)
	if many == had:
		return true
	if many == 0:
		give.erase(i)
	else:
		give[i] = many
		if many > had and not Presents.fits(Presents.preview(sim, lines_given())):
			if had == 0:
				give.erase(i)
			else:
				give[i] = had
			return false
	_changed()
	return true


## I'd like that one of theirs, or not after all. It is only a word, so it takes nobody's answer back.
func set_ask(i: int, on: bool) -> void:
	if i < 0 or i >= theirs.size() or theirs[i].is_empty():
		return
	ask.erase(i)
	if on and ask.size() < Presents.MOST_LINES:
		ask.append(i)
	_count += 1


func _changed() -> void:
	turn += 1
	_count += 1
	_happy_with = -2


## Whether anything would change hands at all.
func is_anything() -> bool:
	return not give.is_empty() or not get_back.is_empty()


func be_happy(yes: bool) -> void:
	_happy_with = their_turn if yes and is_anything() else -2
	_count += 1


func am_happy() -> bool:
	return _happy_with >= 0 and _happy_with == their_turn


func are_they_happy() -> bool:
	return _their_happy >= 0 and _their_happy == turn


func is_agreed() -> bool:
	return am_happy() and are_they_happy() and is_anything()


# --- Across -------------------------------------------------------------------------------------------------------


## Everything that lies there, whole each time, so that one that is lost does no harm.
func words() -> Dictionary:
	return {"c": _count, "t": turn, "give": give.keys().map(func(i: int) -> Array: return [i, give[i]]), "ask": ask.duplicate(), "yes": _happy_with, "has": theirs.size(),
		"odd": range(theirs.size()).filter(func(i: int) -> bool: return theirs[i].is_empty()).slice(0, 100)}


## Returns whether they changed what they give. Nothing is believed that can't be.
func hear(with: Dictionary) -> bool:
	they_have = clampi(Friends.whole(with.get("has")), 0, mine.size())
	unknown = _places(with.get("odd"), mine, MOST_IN_BAG)
	for i: int in unknown:
		if give.has(i):
			give.erase(i)
			_changed()
	var c := Friends.whole(with.get("c"), -1)
	if c <= _their_count or not has_their_bag():
		return false
	var gives := {}
	for each: Variant in Friends._list(with.get("give")).slice(0, Presents.MOST_LINES):
		if not each is Array or each.size() != 2:
			return false
		var i := Friends.whole(each[0], -1)
		if i < 0 or i >= theirs.size() or theirs[i].is_empty():  # They hear that I don't know it, and take it back.
			return false
		gives[i] = clampi(Friends.whole(each[1], 1), 1, theirs[i].have)
	_their_count = c
	var t := maxi(Friends.whole(with.get("t")), 0)
	var fresh := t != their_turn and (their_turn >= 0 or not gives.is_empty())
	if t == their_turn and gives != get_back:  # The same turn can't mean two things.
		_happy_with = -2
		fresh = true
	their_turn = t
	get_back = gives
	asked = _places(with.get("ask"), mine, Presents.MOST_LINES)
	_their_happy = Friends.whole(with.get("yes"), -2)
	return fresh


static func _places(value: Variant, of: Array, most: int) -> Array:
	var out := []
	for each: Variant in Friends._list(value).slice(0, most):
		var i := Friends.whole(each, -1)
		if i >= 0 and i < of.size() and i not in out:
			out.append(i)
	return out


# --- Changing hands -----------------------------------------------------------------------------------------------


static func ensure(sim: Sim) -> void:
	if not sim.state.get("swaps") is Dictionary:
		sim.state.swaps = {"waiting": [], "done": []}


static func new_id() -> String:
	return "%08x%08x" % [randi(), randi()]


static func is_id(id: Variant) -> bool:
	return id is String and id.length() == 16 and id.is_valid_hex_number()


## Whether a present from them is what they put down: the same things, and as many.
func is_what_they_gave(gift: Dictionary) -> bool:
	return _tally(Presents.lines(gift)) == _tally(get_back.keys().map(func(i: int) -> Dictionary: return {"kind": theirs[i].kind, "id": theirs[i].id, "many": get_back[i]}))


static func _tally(lines: Array) -> Dictionary:
	var out := {}
	for line: Dictionary in lines:
		var key: String = line.kind + " " + line.id
		out[key] = int(out.get(key, 0)) + Presents.many(line)
	return out


## The one who isn't the keeper lets go of theirs, for now, and notes the swap. Returns {id, sent, words} or {}.
func set_off(sim: Sim, now: float) -> Dictionary:
	var sent := {"pieces": [], "gift": {}}
	if not give.is_empty():
		sent = Friends.send_off(sim, {"kind": Presents.BUNDLE, "id": Presents.BUNDLE, "holds": lines_given()})
		if sent.is_empty():
			return {}
	var id := new_id()
	ensure(sim)
	var waiting: Array = sim.state.swaps.waiting
	waiting.append({"id": id, "gave": Presents.lines(sent.gift), "want": get_back.keys().map(func(i: int) -> Dictionary: return {"kind": theirs[i].kind, "id": theirs[i].id, "many": get_back[i]}), "t_utc": now})
	_shorten(waiting, now)
	sim.dirty = true
	return {"id": id, "sent": sent, "words": {"id": id, "t": [turn, their_turn], "gift": sent.gift}}


## On the keeper's phone, all at once. Returns whether it is done, and then `gift_for` has what goes back. A second asking
## changes nothing.
func close_deal(sim: Sim, with: Dictionary, now: float) -> bool:
	var turns := Friends._list(with.get("t"))
	var gift := Friends._group(with.get("gift"))
	if not is_id(with.get("id")) or turns.size() != 2 or not is_agreed() or Friends.whole(turns[0], -1) != their_turn or Friends.whole(turns[1], -1) != turn or not is_what_they_gave(gift):
		return false
	if not gift.is_empty() and not Presents.can_be_given(sim.content, gift):
		return false
	var out := {}
	if not give.is_empty():
		var pieces := Presents.take(sim, lines_given())
		if pieces.is_empty():
			return false
		out = Presents.from_pieces(sim.content, pieces)
	if not gift.is_empty():
		Presents.receive(sim, Presents.tidy(sim.content, gift))
	ensure(sim)
	sim.state.swaps.done.append({"id": with.id, "gift": out, "t_utc": now})
	_shorten(sim.state.swaps.done, now)
	sim.dirty = true
	return true


## What went out in a swap that was done here, as {gift}, or {} if there was none.
static func gift_for(sim: Sim, id: Variant) -> Dictionary:
	ensure(sim)
	for each: Dictionary in sim.state.swaps.done:
		if is_id(id) and each.id == id:
			return {"gift": each.gift}
	return {}


## They have it, so it needn't be remembered.
static func forget(sim: Sim, id: Variant) -> void:
	ensure(sim)
	for part: String in ["done", "waiting"]:
		var kept: Array = sim.state.swaps[part].filter(func(e: Dictionary) -> bool: return not Friends._is(id, e.id))
		if kept.size() < sim.state.swaps[part].size():
			sim.state.swaps[part] = kept
			sim.dirty = true


## The keeper says that it was done. `sent` is what is still on its way, or {} if that has long gone back into the satchel.
## Returns what came, or null if this phone waits for no such swap.
static func settle(sim: Sim, with: Dictionary, sent: Dictionary) -> Variant:
	ensure(sim)
	var gift := Friends._group(with.get("gift"))
	for each: Dictionary in sim.state.swaps.waiting:
		if not Friends._is(with.get("id"), each.id):
			continue
		if _tally(Presents.lines(gift)) != _tally(each.want) or not gift.is_empty() and not Presents.can_be_given(sim.content, gift):
			return null
		if not sent.is_empty():
			Friends.settle(sim, sent, true)
		elif not each.gave.is_empty():
			Presents.let_go(sim, {"kind": Presents.BUNDLE, "id": Presents.BUNDLE, "holds": each.gave})
		if not gift.is_empty():
			gift = Presents.tidy(sim.content, gift)
			Presents.receive(sim, gift)
		forget(sim, each.id)
		sim.dirty = true
		return gift
	return null


static func _shorten(list: Array, now: float) -> void:
	while list.size() > MOST_KEPT or not list.is_empty() and now - float(list[0].t_utc) > FORGET:
		list.pop_front()


## Whatever is broken in it goes. See Mend.home.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	if not state.swaps is Dictionary:
		state.swaps = {}
		said.append("swaps")
	for part: String in ["waiting", "done"]:
		if not state.swaps.get(part) is Array:
			state.swaps[part] = []
			said.append("swaps." + part)
		var kept: Array = state.swaps[part].filter(func(e: Variant) -> bool:
			return e is Dictionary and is_id(e.get("id")) and Friends.is_number(e.get("t_utc")) and (e.get("gift") is Dictionary if part == "done" else e.get("gave") is Array and e.get("want") is Array and (e.gave + e.want).all(func(l: Variant) -> bool: return l is Dictionary and l.get("kind") is String and l.get("id") is String)))
		if kept.size() < state.swaps[part].size():
			said.append("swaps." + part)
		state.swaps[part] = kept
