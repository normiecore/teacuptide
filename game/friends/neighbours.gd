class_name Neighbours
extends Node
## Friends who are away: their homes out at sea with a light on, going over to one, and what they left here. Switched off
## for players until `shellbound/visits` is on, which is apart from `shellbound/friends` because each waits for its own
## part of Apple. The rules are in core/visits.gd, letters.gd carries things, and away.gd is the friend's home itself.

const FIRST_ROUND := 6.0  ## Seconds after the game opens.
const EVERY := 900.0  ## Between rounds after that.
const SOON := 120.0  ## And after one in which iCloud said nothing.
const KEEP_AFTER := 300.0  ## Seconds before the copy of this home is made again. Always when the game is put away.
const DOOR_EVERY := 60.0  ## Between looks by the door while an invitation is out. Whoever used it may be here now, and I don't know them yet.
const SEND_AFTER := 3.0  ## Seconds after I have done something at a friend's before my note goes, so that it goes once.
const SEND_AGAIN := 30.0  ## And before it is tried again.
const MOST_COPIES := 12  ## Friends' homes kept in mind at once, those seen last. Any other is fetched when I go there.
const EMPTY_FOR := 12  ## Places in a row by my door with nobody at them, the first time, before I believe there are no more.
const FAR := 96.0  ## Metres to a friend's home.
const BY_THE_GATE := Vector2i(2, 4)  ## Where a parcel goes that was sent from home. If something stands there it lands beside it.

var game: Node
var letters := Letters.new()
var bells: Bells
var copies := {}  ## A friend's number to {name, tide, crabs, state}.
var _next := FIRST_ROUND
var _next_door := DOOR_EVERY
var _busy := false
var _kept_at := -INF
var _kept := 0  ## What the last copy said, as a hash.
var _kept_key := ""  ## The key that opens it.
var _kept_gate := 0  ## What the gate last said.
var _heard := []  ## Knocks that nobody has been told of.
var _known := {}  ## A friend's number to when their home was kept that I last read, by iCloud's clock. The same home isn't fetched twice.
var _list: FriendList
var _list_at := 0  ## How far down the list somebody was when they touched a friend.
var _gates := {}  ## The number of whoever has a gate to leave a note by.
var _cant_clear := false  ## The server has refused to take a stranger's note from my door. Not asked again until the game is opened anew.
var _opened := {}  ## Place by my door > {of, text}: the locked note that stood there last, and what it says.
var _told_of_server := false  ## Once each time the game is opened, and again on the page of friends.
var _whole_door := true  ## Every place by the door is looked at once after the game opens.
var _sent_after := {}  ## A friend's number to when the copy was made that made me send my note again.
var _no_answer := false  ## iCloud didn't answer when a friend's home was last looked for.
var _newer := {}  ## Friends' numbers whose game is newer than this one, so that their home can't be shown yet.
var _told_newer := {}  ## And of those whose parcel can't be, once each time the game is opened.
var _given_up := []  ## What the home before this one had given up.
var _kept_invites := {}  ## Codes of invitations to what was last kept under each, as a hash.
var _looked_at := -INF  ## When I last made sure that my gate is as I know it.
var _at_door := false  ## My door is being looked at, because somebody who was let in is on their way.
var _send_in := SEND_AFTER
var _knocking := -1  ## Whose door I am knocking at, while the page waits to hear that it went.
var _sweeping := false
var _left_icloud := []  ## What the home that was open before may still have in iCloud.
var _full := {}  ## Friends' numbers with no place left by their door.
var _page: Control  ## The page with my code, by one of its lines, and what trouble there was when it was opened.
var _page_trouble := 0
var _page_apart := ""
var _here := {}  ## Id on this visit to the friend it turned out to be. They may change their name meanwhile.
var _others := false  ## Another home of mine with these friends has been at my gate.
var _over := {}  ## The copy that is being walked round.
var _time := 0.0
var _far: MeshInstance3D
var _whose := -1
var _prints := []  ## Nodes of the tracks at home, beside what each says: [node, print].
var _shown_prints := ""
var _shells_lit := false
var _tick := 0.0
var _link := []  ## The invitation that is being dealt with, and the page about it: [code, sheet].
var _links_told := 0  ## How many links had opened the game when the player last heard that one waits.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	add_child(letters)
	letters.strayed.connect(_strayed)
	bells = Bells.new(game, letters)
	add_child(bells)
	if Visits.on():
		letters.attach(game.backup.apple)
		bells.attach(game.backup.apple)


func say(what: String, fill := {}, seconds := 5.0) -> void:
	game.hud.say(game.together._start_name(Friends.say(what, fill)), seconds)


func called(pal: Dictionary) -> String:
	return Visits.called(game.sim, pal)


func is_open() -> bool:
	return Visits.on() and Visits.of(game.sim).code != ""


## The code for a postcard, or nothing.
func code_text() -> String:
	return Visits.written(Visits.of(game.sim).code) if is_open() else ""


# --- Every frame --------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not Visits.on():
		return
	_time += dt
	_next -= dt
	var may: bool = not _busy and (game.together.party == null or game.together.meeting.is_on()) and game.mode not in [game.Mode.LOADING, game.Mode.WAKING, game.Mode.NAMING, game.Mode.MOVING]
	if may and _next <= 0.0:
		_next = EVERY
		make_round()
	elif may:
		bells.try_again(dt)
	_next_door -= dt
	if _next_door <= 0.0 and not _busy and game.mode not in [game.Mode.LOADING, game.Mode.WAKING, game.Mode.NAMING, game.Mode.MOVING]:
		_next_door = DOOR_EVERY
		if is_open() and not game.together.away.on() and Visits.is_inviting(game.sim):
			look_at_door(Visits.of(game.sim).door.size() > MOST_COPIES)
	_send_what_i_did(dt)
	_tick -= dt
	if _tick <= 0.0:
		_tick = 1.0
		_every_second()
	_show_far()
	if game.backup.link != "":
		_look_at_link()
	bells.step()


func woke() -> void:
	_next = minf(_next, 2.0)
	if Visits.on():
		bells.woke()


## The next round begins in so many seconds at the latest.
func soon(seconds: float) -> void:
	_next = minf(_next, seconds)


## The door is looked at in a moment, because the player has just heard that somebody was there.
func look_soon() -> void:
	_next = minf(_next, 0.5)


func put_away() -> void:
	if is_open() and not _busy:
		_keep(true)


## Another home is being opened on this phone. Whatever was kept in iCloud for the one before is taken away, unless it is
## the same home. Call `left` before and `moved_in` after.
func left() -> Array:
	_given_up = []
	_left_icloud = []
	if not Visits.on() or game.sim.state.is_empty():
		return []
	if letters.had_icloud:
		_left_icloud = Visits.in_icloud(game.sim)
	_given_up = Visits.of(game.sim).given_up.duplicate()
	return Visits.records(game.sim)


func moved_in(before: Array) -> void:
	copies.clear()
	_known.clear()
	_gates.clear()
	_opened.clear()
	_newer.clear()
	_told_newer.clear()
	_full.clear()
	_kept_gate = 0
	_kept_at = -INF
	_kept = 0
	_kept_invites.clear()
	_looked_at = -INF
	_next = FIRST_ROUND
	_shown_prints = ""
	_whole_door = true
	_told_of_server = false
	_others = false
	_sent_after.clear()
	game.together.radio.moved_in()
	if not Visits.on():
		return
	for pal: Dictionary in Visits.pals(game.sim):
		pal.sent = -1  # My notes may have been taken away while another home was open here.
	Visits.of(game.sim).kept = false  # And my gate.
	Visits.keep_to(game.sim, _given_up)
	_given_up = []
	if not _left_icloud.is_empty():
		var own := Visits.records(game.sim)
		Visits.sweep(game.sim, _left_icloud.filter(func(id: String) -> bool: return id not in own))
		_left_icloud = []
	if not before.is_empty():
		var mine := Visits.records(game.sim)
		Visits.forget(game.sim, before.filter(func(id: String) -> bool: return id not in mine))


## The player goes by another name. It takes the place of the old one in the copy of the home and in every note.
func tell_name() -> void:
	if not is_open():
		return
	for pal: Dictionary in Visits.pals(game.sim):
		pal.sent = -1
	_kept_at = -INF
	_next = minf(_next, 1.0)


func _every_second() -> void:
	var sim: Sim = game.sim
	var now: float = game.clock.now()
	sim.shells_glow = Visits.shells_glow(sim, now) or game.together.party != null and not game.together.others().is_empty()
	if sim.shells_glow != _shells_lit:
		_shells_lit = sim.shells_glow
		game.home.refresh()
	if not game.rooms.on():
		_show_prints(now)
	var is_quiet: bool = game.mode == game.Mode.HOME and game.hud.may_ask() and game.travel.untouched > 3.0
	var sixteen: Sixteen = game.together.sixteen
	if sixteen.said == "no":
		sixteen.stop_visits()
	if sixteen.is_to_be_told and is_quiet:
		sixteen.tell_stopped()
	elif not _told_of_server and is_quiet and is_open() and not Sixteen.may():
		_told_of_server = true  # Once each time the game is opened.
		sixteen.open_page(open_page)
	elif not _told_of_server and _is_to_be_told() and is_quiet:
		_tell_of_server(func() -> void: pass)
	elif not _told_of_server and bells.is_to_be_asked() and is_quiet:
		_told_of_server = true  # One question like this is enough for once.
		bells.ask_move(game.hud.close)
	if (letters.trouble != _page_trouble or _why_apart() != _page_apart) and is_instance_valid(_page) and game.hud._sheet != null and game.hud._sheet.is_ancestor_of(_page):
		open_page()


## What builds before 31 December 2026 left in iCloud is taken away, a little at a time and beside everything else. Somebody
## who hasn't answered yet keeps theirs until they do.
func _sweep() -> void:
	if not letters.had_icloud or not Visits.on():
		return
	if not _is_to_be_told():
		Visits.leave_icloud(game.sim)
		if not Friends.is_served(game.sim):  # They stopped before there was a server, so all there was is in iCloud.
			Visits.of(game.sim).gone.clear()
	if _sweeping:
		return
	_sweeping = true
	var d := Visits.of(game.sim)
	for id: String in d.get("icloud", []).duplicate():
		var is_gone := await letters.sweep(id)
		if not is_same(d, Visits.of(game.sim)) or not is_gone:  # Another home, or no signal. The next round goes on.
			break
		d.icloud.erase(id)
		game.sim.dirty = true
	_sweeping = false


# --- The round: the door, this home, the friends, the notes ---------------------------------------------------------------


func make_round() -> void:
	_sweep()
	if _is_to_be_told():  # Nothing goes anywhere before that.
		return
	_busy = true
	letters.silent = false  # Once iCloud says nothing at all the rest waits for another round. Each question takes as long as the last to come to nothing.
	await _clear_out()
	if not letters.silent:
		await _bring_back()
	if is_open() and Visits.of(game.sim).lock.is_empty():
		await _first_lock()
	var is_known := false
	if is_open() and not letters.silent:  # First of all, because another home of mine on another phone may have read the door.
		var began := _time
		is_known = await _is_as_i_know()
		if _is_to_be_told():  # Our server had let this home go.
			_busy = false
			return
		if is_open() and _looked_at >= began:
			await _read_door()
		_tell_knocks()
	if is_open() and not letters.silent:
		await _keep(false, true, is_known)
	if is_open() and not letters.silent:
		await _keep_invites()
	var answered := []
	for pal: Dictionary in Visits.pals(game.sim).duplicate():
		if is_open() and not letters.silent:  # Without a code of my own there is nobody to say who came by.
			await _look_in_on(pal)
			if not _no_answer:
				answered.append(int(pal.uid))
	if Visits.tired_of_waiting(game.sim, game.clock.now(), answered):
		_next = minf(_next, 1.0)  # So that the note is taken away soon.
	if is_open() and not letters.silent:
		await game.together.radio.lock_words()
	if not letters.silent:
		await _send_notes()
	if is_open() and not letters.silent:
		await bells.ring_waiting()
	bells.tell()
	if letters.silent:
		_next = minf(_next, SOON)
	_busy = false


## Somebody who was let in is here, and what they left before should be here with them. With `only_new` the places of those
## I know wait for the next round: with many friends that would be a lot to ask every minute.
func look_at_door(only_new := false) -> void:
	if _busy or not is_open():
		_next = minf(_next, 1.0)
		return
	_busy = true
	_at_door = true
	var began := _time
	if _has_others():  # Another home of mine may have read it. With only one that never matters, and would be a question for nothing.
		await _is_as_i_know()
	if is_open() and not _is_to_be_told() and (_looked_at >= began or not _has_others()):
		await _read_door(only_new)
	if _has_others() and _kept_at == -INF:
		_next = minf(_next, 1.0)  # Something was found, which my gate should say before the other looks.
	_at_door = false
	_busy = false


## Whether I have more homes than this with the same friends, as far as this phone knows.
func _has_others() -> bool:
	return _others or Along.is_one_of_many(game.sim.state)


func is_at_door() -> bool:
	return _at_door


## What I do at a friend's goes to their door while I am still there, so that it is kept if the game is closed.
func _send_what_i_did(dt: float) -> void:
	var pal := game.together.meeting._friend() as Dictionary if game.together.away.on() else {}
	if pal.is_empty() or int(pal.sent) == int(pal.n) or not _gates.has(int(pal.uid)):
		_send_in = SEND_AFTER
		return
	_send_in -= dt
	var code: String = Visits.of(game.sim).code
	if _send_in > 0.0 or _busy or not _may_send(pal, code) or Visits.is_settling(game.sim, pal.code):
		return
	_send_in = SEND_AGAIN
	_busy = true
	await _send_note(pal, code)
	if is_open():
		await bells.ring_waiting()
	_busy = false
	game.save()


func tell_soon() -> void:
	_send_in = 0.0


## A home that had a code before there were locks. It keeps the code if anybody might look for it there.
func _first_lock() -> void:
	var sim: Sim = game.sim
	var code: String = Visits.of(sim).code
	var lock := await letters.new_lock()
	if lock.is_empty() or Visits.of(game.sim).code != code:
		return
	var is_new := Visits.pals(sim).is_empty()
	if is_new:
		Visits.forget(sim, [Visits.home_record(code)])
	Visits.take_lock(sim, lock, is_new)


func _clear_out() -> void:
	for id: String in Visits.of(game.sim).gone.duplicate():
		if id not in Visits.of(game.sim).gone:
			continue  # Another home was opened meanwhile, and this is its own.
		if (await letters.remove(id)).is_empty():
			return
		Visits.of(game.sim).gone.erase(id)
		game.sim.dirty = true


## Presents that were at a door when their note was taken away. With the note gone, the friend's home says whether they
## had been found.
func _bring_back() -> void:
	for b: Dictionary in Visits.of(game.sim).back.duplicate():
		if b.note in Visits.of(game.sim).gone:
			continue
		var got := await letters.read(Visits.home_record(b.home)) if Friends.is_served(game.sim) or not OurLink.is_on() else {"found": false}
		if got.is_empty() or not Visits.of(game.sim).back.any(func(c: Dictionary) -> bool: return is_same(c, b)):
			return
		var gate := Visits.read_gate(got.text, game.sim, b.home) if got.found else {}
		if got.found and not Visits.can_tell(game.sim, b, gate.get("read", {}), got.saved, game.clock.now()):
			continue
		if Visits.bring_back(game.sim, b, gate.get("read", {})):
			game.nipper.later(Friends.say("gift_back"))
		game.save()


## Something of mine was so long on its way that it may have been taken away before it arrived. Then it goes again.
func _strayed(id: String) -> void:
	var d := Visits.of(game.sim)
	if id in d.gone or id not in Visits.records(game.sim):
		Visits.forget(game.sim, [id])
		_next = minf(_next, 1.0)


## The places by the door fill up from the first, so two empty ones after the last known mean nobody else has been. That
## isn't so for a home brought back from an older copy, so the first time it takes a long row of empty ones. With our own
## server there are two such rows, because phones that aren't iPhones begin half way.
func _read_door(only_new := false) -> void:
	var code: String = Visits.of(game.sim).code
	var half := Visits.SLOTS / 2 if letters.two_rows else Visits.SLOTS
	for from in range(0, Visits.SLOTS, half):
		if not await _read_row(only_new, code, from, from + half):
			return
	_whole_door = false


## False if it can't go on.
func _read_row(only_new: bool, code: String, from: int, to: int) -> bool:
	var last := -1
	for slot: String in Visits.of(game.sim).door:
		if slot.to_int() < to:
			last = maxi(last, slot.to_int())
	var empty := 0
	for slot in range(from, to):
		if only_new and not _whole_door and Visits.of(game.sim).door.has(str(slot)):
			empty = 0
			continue
		var got := await letters.read(Visits.door_record(code, slot))
		if got.is_empty() or Visits.of(game.sim).code != code:
			return false
		if got.found:
			empty = 0
			var text := await _unlocked(slot, got.text)
			if Visits.of(game.sim).code != code:
				return false
			if text == "":  # Locked, and not to be opened just now, or not for this home at all.
				if (letters.refused or Visits.locked_in(got.text) == "") and not await _clear_place(code, slot):
					return false
				continue
			var news := Visits.read_note(game.sim, slot, text, game.clock.now())
			if news.has("knock"):
				_heard.append(news.knock)
			else:
				_tell(news)
			await game.together.radio.found(text)
			await game.together.radio.cards.found(text)
			if Visits.of(game.sim).code != code:
				return false
			if Visits.is_nobodys(game.sim, text) and not await _clear_place(code, slot):
				return false
		else:
			Visits.nobody_at(game.sim, slot)
			empty += 1
			if slot > last and empty >= (EMPTY_FOR if _whole_door else 2) and (slot - from >= 23 or not _whole_door):
				break
	return true


## Somebody's note that is nobody's stands at a place by my door, where a friend's could be. False if it can't go on.
func _clear_place(code: String, slot: int) -> bool:
	if _cant_clear:
		return true
	var got := await letters.clear(Visits.door_record(code, slot))
	if Visits.of(game.sim).code != code:
		return false
	if got.has("taken"):
		_cant_clear = true  # The server doesn't do this yet. Nothing is lost by leaving it.
	elif got.has("done"):
		_opened.erase(slot)
		Visits.nobody_at(game.sim, slot)
	return true


## A note by my door as it can be read. One that is locked for me is unlocked, and "" if that can't be done. The same
## note is looked at again and again, so the last one from each place is kept in mind.
func _unlocked(slot: int, text: String) -> String:
	var locked := Visits.locked_in(text)
	if locked == "":
		return text
	if _opened.get(slot, {}).get("of") == text:
		return _opened[slot].text
	var plain := await letters.unlock(locked, Visits.of(game.sim).lock.get("open", ""))
	if plain != "":
		_opened[slot] = {"of": text, "text": plain}
	return plain


## Nipper mentions it once. After that they are on the page of friends, and nobody is reminded.
func _tell_knocks() -> void:
	var still := _heard.filter(func(k: Dictionary) -> bool: return Visits.find_knock(game.sim, k.code) == k)
	_heard.clear()
	if still.is_empty():
		return
	game.nipper.later(game.together._start_name(Friends.say("knocks_new" if still.size() > 1 else "knock_new", {"name": Friends.name_of(still[0].name)})))
	game.save()


## What Nipper has to say about somebody who called.
func _tell(news: Dictionary) -> void:
	if news.is_empty():
		return
	if news.gifts > 0:
		_kept_at = -INF  # Whoever left it should hear soon that it was found.
	var name := called(news.pal)
	var lines := []
	if news.new:
		lines.append(Friends.say("pal_came" if news.invited else "pal_in", {"name": name}))
		game.hud.bump()
	if news.gifts > 0 and not news.watered.is_empty():
		lines.append(Friends.say("called_both", {"name": name, "plant": _watered(news.watered)}))
	elif news.gifts > 0:
		lines.append(Friends.say("called_sent" if news.sent else "called_gift", {"name": name}))
	elif not news.watered.is_empty():
		lines.append(Friends.say("called_water", {"name": name, "plant": _watered(news.watered)}))
	elif news.printed:
		lines.append(Friends.say("called_print", {"name": name}))
	if news.newer and not _told_newer.has(int(news.pal.uid)):
		_told_newer[int(news.pal.uid)] = true
		lines.append(Friends.say("called_newer", {"name": name}))
	if news.wrote:
		lines.append(Friends.say_in("guest_book", "came", {"name": name}))
	for line: String in lines:
		game.nipper.later(game.together._start_name(line))
	game.home.refresh()
	game.save()


func _watered(ids: Array) -> String:
	return Friends.say("some_plants") if ids.size() > 1 else "the " + game.content.name_of(ids[0]).to_lower()


## Another phone of mine may have this home open too. If it has changed the key or let somebody go, that holds here as well,
## and if it has stopped visits they are stopped. False if nobody can say, or if there is nothing to keep any more.
func _is_as_i_know() -> bool:
	var sim: Sim = game.sim
	var code: String = Visits.of(sim).code
	var got := await letters.read(Visits.home_record(code))
	if game.sim != sim or Visits.of(sim).code != code:
		return false
	if got.is_empty():
		letters.trouble = maxi(letters.trouble, 1)
		return false
	_looked_at = _time
	if not got.found:
		if not Visits.of(sim).kept:
			return true
		if OurLink.is_on() and Visits.is_lapsed(sim, game.clock.now()):
			_lapse()
			return false
		Visits.stop(sim)
		_forget_kept()
		game.nipper.later(Friends.say("stopped_elsewhere"))
		game.save()
		return false
	Visits.of(sim).gate_utc = game.clock.now()
	sim.dirty = true
	var gate := Visits.read_gate(got.text, sim, code)
	if Visits.take_up(sim, gate):  # Friends see the home that was played last, and now that is this one.
		_kept = 0
		_kept_gate = 0
		_others = true
	if not Visits.is_changed(sim, gate):
		return true
	var own := await letters.unlock(gate.own, Visits.of(sim).lock.open)
	if game.sim != sim or Visits.of(sim).code != code or own == "":
		return false
	if Visits.keep_up(sim, gate, own):
		_kept = 0
		_kept_gate = 0
		game.save()
	return true


## Our server no longer has anything of this home, because nobody was here for a year. Nothing goes there again before the
## player has said so, and then it all does: `_swap_over`. Friends and the code stay as they are.
func _lapse() -> void:
	game.sim.state.friends.served = false
	Visits.of(game.sim).lapsed = true
	_told_of_server = false
	game.save()


func _forget_kept() -> void:
	_kept = 0
	_kept_gate = 0
	_kept_at = -INF
	_kept_invites.clear()
	_next = minf(_next, 1.0)
	copies.clear()
	_known.clear()
	_gates.clear()
	_opened.clear()


## The copy goes first, so that the key at the gate always opens something, and the gate after it, so that friends can tell
## when I was home. `again` is false for a code that was only just made, and `is_known` says that my gate was just looked at.
func _keep(at_once: bool, again := true, is_known := false) -> bool:
	if Visits.of(game.sim).key == "":
		Visits.new_key(game.sim)
	if not is_known and not (at_once and _time - _looked_at < EVERY) and not await _is_as_i_know():  # On the way out there is little time.
		return false
	var text := Visits.copy_of(game.sim)
	if (at_once or _time - _kept_at >= KEEP_AFTER or Visits.of(game.sim).key != _kept_key) and hash(text + Visits.of(game.sim).key) != _kept:
		_kept_at = _time
		_kept_gate = 0
		if not await _keep_copy(text):
			return false
	await _lock_keys()
	if not is_open():
		return false
	var gate := Visits.gate_of(game.sim)
	if hash(gate) == _kept_gate:
		return false
	var code: String = Visits.of(game.sim).code
	var got := await letters.write(Visits.home_record(code), gate)
	if got.has("done"):
		_kept_gate = hash(gate)
		if Visits.of(game.sim).code == code:
			Visits.of(game.sim).kept = true
			Visits.of(game.sim).gate_utc = game.clock.now()
			game.sim.dirty = true
		return true
	if not got.has("taken") or not again or Visits.of(game.sim).code != code:
		return false
	# Made under another Apple Account. This home needs a code of its own. If that is refused as well it isn't the name
	# that is wrong, and the code people already have is the better one.
	var old: Dictionary = Visits.of(game.sim).lock
	var lock := await letters.new_lock()
	if lock.is_empty() or Visits.of(game.sim).code != code:
		return false
	Visits.take_lock(game.sim, lock)
	var fresh: String = Visits.of(game.sim).code
	for pal: Dictionary in Visits.pals(game.sim):
		pal.sent = -1  # My notes say who I am.
	if not await _keep(true, false) and Visits.of(game.sim).code == fresh:
		Visits.of(game.sim).code = code
		Visits.of(game.sim).lock = old
		Visits.forget(game.sim, [Visits.home_record(fresh)])  # In case it arrived after all.
	return false


## False if what I invite people with isn't there.
func _keep_invites() -> bool:
	var sim: Sim = game.sim
	Visits.end_invites(sim, game.clock.now())
	for one: Dictionary in Visits.of(sim).invites.duplicate():
		var text := Visits.invite_text(sim, one)
		if one.has("over") or _kept_invites.get(one.code) == hash(text):
			continue
		var got := await letters.write(Visits.invite_record(one.code), text)
		if game.sim != sim or not Visits.of(sim).invites.any(func(i: Dictionary) -> bool: return is_same(i, one)):  # Withdrawn meanwhile.
			Visits.forget(sim, [Visits.invite_record(one.code)])
			return false
		if not got.has("done"):
			return false
		_kept_invites[one.code] = hash(text)
	return true


## My key, for each friend who hasn't got it and for my own other phone, so that only they can read it.
func _lock_keys() -> void:
	if Visits.needs_own(game.sim):
		var d := Visits.of(game.sim)
		var mine: String = d.key
		var locked := await letters.lock(Visits.own_words(game.sim), d.lock.shut)
		if locked != "" and is_same(d, Visits.of(game.sim)) and d.key == mine:
			Visits.lock_own(game.sim, mine, locked)
	for pal: Dictionary in Visits.without_key(game.sim):
		var key: String = Visits.of(game.sim).key
		var text := await letters.lock(key, pal.shut)
		if text != "" and Visits.knows(game.sim, pal) and Visits.of(game.sim).key == key:
			Visits.locked(game.sim, pal, key, text)


## False if it isn't kept, or if visits were stopped or another home opened meanwhile. A key that turns out to belong to
## another Apple Account is changed for a new one, unless that is refused as well.
func _keep_copy(text: String) -> bool:
	var key: String = Visits.of(game.sim).key
	var got := await letters.write(Visits.copy_record(key), text)
	if got.has("taken") and Visits.of(game.sim).key == key:
		var fresh := Visits.new_code(Visits.KEY_LONG)
		got = await letters.write(Visits.copy_record(fresh), text)
		if Visits.of(game.sim).key != key:
			Visits.forget(game.sim, [Visits.copy_record(fresh)])
			return false
		if got.has("done"):
			Visits.of(game.sim).key = fresh
			Visits.of(game.sim).turn = int(Visits.of(game.sim).turn) + 1
			game.sim.dirty = true
			key = fresh
	if not got.has("done") or Visits.of(game.sim).key != key:
		return false
	_kept = hash(text + key)
	_kept_key = key
	return true


## Whether there is a copy of their home to go to. `to_go` when I am on my way there, so that it has to be here now.
func _look_in_on(pal: Dictionary, to_go := false) -> bool:
	var got := await letters.read(Visits.home_record(pal.code))
	_no_answer = got.is_empty()
	if _no_answer or not Visits.knows(game.sim, pal):
		return copies.has(int(pal.uid))
	_newer.erase(int(pal.uid))
	if got.found and Visits.is_newer(got.text, 2):
		_newer[int(pal.uid)] = true
	var gate := Visits.read_gate(got.text, game.sim, pal.code) if got.found else {}
	if gate.is_empty() or not Visits.is_theirs(game.sim, pal, gate.shut):
		_gates.erase(int(pal.uid))
		return _not_open(pal)
	await _read_gate(pal, gate, got.saved)
	if not Visits.knows(game.sim, pal):
		return false
	if _known.get(int(pal.uid)) == got.saved and Visits.opens(pal, gate) and (copies.has(int(pal.uid)) or not to_go and copies.size() >= MOST_COPIES):
		return true  # Nothing there has changed. The gate is always kept after the home.
	if gate.v == 1 and not pal.has("wait"):  # Their game is an older one, and the whole home is here.
		return _take_copy(pal, got.text, got.saved)
	if not Visits.opens(pal, gate):
		return _not_open(pal)
	var kept := await letters.read(Visits.copy_record(pal.key))
	_no_answer = kept.is_empty()
	if _no_answer or not Visits.knows(game.sim, pal):
		return copies.has(int(pal.uid))
	if kept.found and Visits.is_newer(kept.text, 1):
		_newer[int(pal.uid)] = true
		return _not_open(pal)
	return _take_copy(pal, kept.text, got.saved) if kept.found else _not_open(pal)


func _not_open(pal: Dictionary) -> bool:
	copies.erase(int(pal.uid))
	_known.erase(int(pal.uid))
	pal.seen_utc = null
	game.sim.dirty = true
	return false


func _read_gate(pal: Dictionary, gate: Dictionary, saved: float) -> void:
	_gates[int(pal.uid)] = true
	if not Friends.is_typed(pal.name):  # Which they only tell those they let in.
		pal.name = gate.name
	var key := await letters.unlock(gate.yes, Visits.of(game.sim).lock.get("open", "")) if Visits.has_yes(pal, gate) else ""
	if not Visits.knows(game.sim, pal):
		return
	if key == "" and Visits.has_yes(pal, gate):
		_no_answer = true  # They let me in, and the phone couldn't read it just now.
	if key != "" and Visits.take_key(game.sim, pal, gate, key) and pal.has("wait"):
		Visits.welcome(game.sim, pal)
		game.hud.bump()
		game.nipper.later(game.together._start_name(Friends.say("pal_in", {"name": called(pal)})))
		game.save()
	if Visits.take_locks(pal, gate):
		pal.sent = -1  # It goes again, locked now.
	Visits.take_read(game.sim, pal, gate)
	RadioLines.take_read(game.sim, pal, gate)
	GivenCards.take_read(game.sim, pal, gate)
	# Their home is newer and they still haven't read my note. It may never have arrived, whatever I was told.
	if int(pal.sent) == int(pal.n) and not Visits.was_read(game.sim, pal, gate) and _sent_after.get(int(pal.uid)) != saved:
		_sent_after[int(pal.uid)] = saved
		pal.sent = -1
	game.sim.dirty = true


func _take_copy(pal: Dictionary, text: String, saved: float) -> bool:
	var copy := Visits.read_copy(text, game.sim, pal.code)
	if copy.is_empty():
		return false
	copies[int(pal.uid)] = copy
	_known[int(pal.uid)] = saved
	pal.name = copy.name
	pal.seen_utc = minf(saved, game.clock.now())
	_forget_oldest(int(pal.uid))
	game.sim.dirty = true
	return true


## A whole home takes room in the phone's memory, and there may be fifty.
func _forget_oldest(but: int) -> void:
	while copies.size() > MOST_COPIES:
		var oldest := -1
		var when := INF
		for uid: int in copies:
			var pal := Visits.by_uid(game.sim, uid)
			var seen := float(pal.seen_utc) if pal.get("seen_utc") != null else 0.0
			if uid != but and seen < when and not is_same(pal, game.together.away.pal) and not is_same(pal, game.together.meeting.pal):
				oldest = uid
				when = seen
		if oldest < 0:
			return
		copies.erase(oldest)


## A note goes to my own place by the friend's door, or the first that nobody has. Not to a door that has gone.
func _send_notes() -> void:
	var code: String = Visits.of(game.sim).code
	for pal: Dictionary in Visits.pals(game.sim).duplicate():
		if int(pal.sent) != int(pal.n) and int(pal.uid) != _knocking and _gates.has(int(pal.uid)) and not Visits.is_settling(game.sim, pal.code) and _may_send(pal, code) and not await _send_note(pal, code):
			return  # No signal. The next round tries again.


## Visits can be stopped, a friend let go and another home opened while something is on its way.
func _may_send(pal: Dictionary, code: String) -> bool:
	return is_open() and Visits.of(game.sim).code == code and Visits.knows(game.sim, pal)


## False if iCloud didn't answer. With every place taken it doesn't go, and the friend is in `_full`.
func _send_note(pal: Dictionary, code: String) -> bool:
	_full.erase(int(pal.uid))
	var mine := int(pal.slot)
	var n := int(pal.n)
	var places := range(letters.first_place, Visits.SLOTS) + range(letters.first_place)
	if mine >= 0:
		places.erase(mine)
		places.push_front(mine)
	for slot: int in places:
		var id := Visits.door_record(pal.code, slot)
		if slot != mine:
			# iCloud lets us write over whatever is from the same Apple Account, and that may be another home's, on an iPad.
			var there := await letters.read(id)
			if there.is_empty():
				return false
			if not _may_send(pal, code):
				return true
			if there.found and not Visits.is_mine(game.sim, pal, there.text):
				continue
		Visits.claim(game.sim, pal, slot)
		game.save()  # Now, because the game may be closed before the answer comes.
		var key: String = pal.get("key", "")
		var text := Visits.note(game.sim, pal, game.together._me().crab)
		if Visits.locks_for(game.sim, pal):  # Then nobody else who has their code can read it.
			var locked := await letters.lock(text, pal.shut)
			if not _may_send(pal, code):
				return true
			if locked == "":
				return false
			text = Visits.wrap(game.sim, pal, locked)
		var got := await letters.write(id, text)
		if not _may_send(pal, code):
			return true  # Whoever changed that has seen to the note.
		if got.has("done"):
			pal.sent = n if pal.get("key", "") == key else -1
			game.sim.dirty = true
			if game.together.is_together() and is_same(pal, game.together.meeting.pal):
				game.together.ask_host("note")
			return true
		if not got.has("taken"):
			return false
		var standing := ""
		if slot == mine:
			var there := await letters.read(id)
			if there.is_empty():
				return false
			if not _may_send(pal, code):
				return true
			standing = there.text
		Visits.move_place(game.sim, pal, standing)
	_full[int(pal.uid)] = true
	return true


# --- Out at sea -----------------------------------------------------------------------------------------------------------


## The friend whose home can be seen: whoever is home and was called on longest ago.
func neighbour() -> Dictionary:
	var best := {}
	if not is_open():
		return best
	for pal: Dictionary in Visits.who_is_home(game.sim, game.clock.now()):
		if copies.has(int(pal.uid)) and (best.is_empty() or _last_visit(pal) < _last_visit(best)):
			best = pal
	return best


static func _last_visit(pal: Dictionary) -> float:
	return float(pal.visited_utc) if pal.get("visited_utc") != null else 0.0


func _show_far() -> void:
	var pal := neighbour() if game.mode in [game.Mode.HOME, game.Mode.LOOKING, game.Mode.PROW] and not game.stories.is_showing() else {}
	if not is_instance_valid(_far):
		if pal.is_empty():
			return
		_far = Stories.far_home(game.look, game)
	_far.visible = not pal.is_empty()
	_whose = int(pal.uid) if not pal.is_empty() else -1
	if not _far.visible:
		return
	# Behind us and out to sea, clear of the island whichever way round it we are.
	var crab: Vector3 = game.crab.position
	var a := atan2(crab.x, crab.z) - 0.75
	_far.position = Vector3(crab.x, 0, crab.z) + Vector3(sin(a), 0, cos(a)) * FAR + Vector3(0, 0.35 * sin(_time * 0.5) - 1.0, 0)
	_far.rotation.y = a - PI * 0.35


func far_middle() -> Vector3:
	return _far.position + Vector3(0, 6.0, 0)


## Whether a touch was on the home out at sea.
func tap_far(at: Vector2) -> bool:
	if _whose < 0 or not is_instance_valid(_far) or not _far.visible or game.screen_gap(far_middle(), at) > 46.0:
		return false
	var origin: Vector3 = game.view.project_ray_origin(at)
	var ray: Vector3 = game.view.project_ray_normal(at)
	if game.home.tile_under(origin, ray) != null or game.ashore.crab_along(origin, ray) < INF or not game.hands.thing_at(at).is_empty():
		return false
	var pal := Visits.by_uid(game.sim, _whose)
	game.sound.play("tap")
	game.hud.open_choice(Friends.say("far_home", {"name": called(pal)}), [["Visit", go.bind(pal)], ["Not now", game.hud.close]])
	return true


func look_out() -> void:
	if is_instance_valid(_far) and _far.visible and game.mode == game.Mode.HOME:
		game.turn_towards(_far.position)
		game.view.ease_to({"tilt": View.LIMITS.home[2] - View.SHOTS.home.pitch}, 1.4)


## Half a shell. It says who is home, and shows where.
func touch_shell() -> void:
	game.crabs.tune([0, 7], 0.18, 0.4)
	var home := Visits.who_is_home(game.sim, game.clock.now())
	if Visits.friends(game.sim).is_empty():
		say("shell_alone_lit" if game.sim.shells_glow else "shell_alone")
	elif home.is_empty():
		say("shell_dark", {"names": Friends.listed(Visits.friends(game.sim).slice(0, 3).map(called))})
	else:
		say("shell_lit" if home.size() == 1 else "shell_lit_many", {"names": Friends.listed(home.slice(0, 3).map(called))})
		_show_far()
		look_out()


# --- Going over -------------------------------------------------------------------------------------------------------------


func go(pal: Dictionary) -> void:
	game.hud.close()
	if not is_open() or game.together.party != null and not game.together.meeting.is_on() or game.together._turning or game.together.away.on():
		return
	if not copies.has(int(pal.uid)):
		game.hud.say(Friends.say("looking"), 20.0)
		var found := await _look_in_on(pal, true)
		game.hud.hush()
		if game.together.party != null and not game.together.meeting.is_on() or game.mode not in [game.Mode.HOME, game.Mode.LOOKING, game.Mode.PROW, game.Mode.SHORE] or game.hud.is_open() or not is_open():
			return
		if not found:
			if _no_answer:
				game.hud.say(Friends.say("no_cloud"), 5.0)
			else:
				say("copy_newer" if _newer.has(int(pal.uid)) else "copy_none" if pal.get("key", "") != "" else "copy_soon", {"name": called(pal)})
			return
	var copy: Dictionary = copies[int(pal.uid)]
	_over = copy
	var together: Together = game.together
	together.radio.hang_up()
	var away: Away = together.away
	away.set_clock(game.clock.now(), game.clock.light_hour())
	together.stop()  # Whoever is here can stay, and sees me when I am back.
	together.put_down()
	together.guests.over_there()
	await game._turn_page(func() -> void:
		away.pal = pal
		away.tide = copy.tide
		away.pals_told = copy.crabs.duplicate(true)
		away.open(copy.state.duplicate(true)))
	together._turning = false
	if together.party != null:  # Somebody has asked us over while the page was turning.
		go_home()
		return
	game.set_mode(game.Mode.VISITING)
	say("copy_of", {"name": called(pal)}, 6.0)
	bells.came(pal)


## Home again, leaving one set of tracks.
func go_home() -> void:
	var away: Away = game.together.away
	var pal := away.pal
	Visits.leave_print(game.sim, pal, away.last_tile, game.clock.now(), _over.get("mark", ""))
	game.save()
	var left := not Visits.can_leave_gift(pal)
	game.together._waiting_text = game.together._start_name(Friends.say("copy_left_gift" if left else "copy_left", {"name": called(pal)}))
	if is_same(copies.get(int(pal.uid)), _over):  # Unless there is a newer one, or none any more.
		_over.state = away.sim.state
	game.together.guests.over_there()
	await game.together._walk_home()
	_next = minf(_next, 1.0)


func water(plant: Dictionary) -> void:
	var away: Away = game.together.away
	if away.sim.can_care(plant):
		Visits.leave_water(game.sim, away.pal, plant, game.clock.now(), _over.get("mark", ""))
		away.sim.care(plant, game.clock.now())
		away.home.refresh()
		if away.home.things.has(int(plant.uid)):
			away.home.pop(int(plant.uid), 0.22)


## Whether a present can be left here now. If not, it says why.
func can_leave() -> bool:
	var pal: Dictionary = game.together.away.pal
	if game.shore == null and Visits.can_leave_gift(pal):
		return true
	say("gift_up_there" if game.shore != null else "gift_one", {"name": called(pal)})
	return false


## Something pulled up out of the satchel at a friend's. It stands there wrapped, until they open it.
func leave_gift(gift: Dictionary, index: int) -> void:
	var away: Away = game.together.away
	var name := called(away.pal)
	if not can_leave():
		game.hud.cloth.refuse(index)
		return
	var tile: Vector2i = game.walker.tile
	if not Visits.leave_gift(game.sim, away.pal, gift, tile, game.clock.now(), false, _over.get("mark", "")):
		game.hud.cloth.refuse(index)
		return
	game.hud.cloth.open = false
	game.sound.effect("page", 1.2, 0.7)
	away.count_on()
	var parcel := Friends.leave_parcel(away.sim, gift, tile, Friends.shown(game.sim), game.clock.now(), {tile: true})
	away.home.refresh()
	if not parcel.is_empty():
		away.home.pop(int(parcel.uid), 0.25)
	game.hands.thud(Friends.PARCEL, 0.8)
	say("left_gift", {"host": name})
	game.save()


# --- Tracks left at home -------------------------------------------------------------------------------------------------------


func _show_prints(now: float) -> void:
	var all := Visits.prints(game.sim, now)
	var key := str(all) + str(game.home.get_instance_id())
	if key == _shown_prints:
		return
	_shown_prints = key
	for p: Array in _prints:
		if is_instance_valid(p[0]):
			p[0].queue_free()
	_prints.clear()
	for p: Dictionary in all:
		var tile := Vector2i(2, 4)
		if p.tile is Array and p.tile.size() == 2 and p.tile.all(func(n: Variant) -> bool: return n is int or n is float):
			tile = Sim.tile_of(p)
		tile = game.free_tile_near(tile)
		if game.sim.terrace_of(tile) == "":
			continue
		var node := Node3D.new()
		game.home.add_child(node)
		node.position = game.home.tile_middle(tile)
		node.rotation.y = int(p.from) * 1.9
		game.look.put_mesh(TideModels.other("prints"), node, Vector3.ZERO, false)
		_prints.append([node, p])


func tap_prints(at: Vector2) -> bool:
	for p: Array in _prints:
		if is_instance_valid(p[0]) and game.screen_gap(p[0].global_position, at) < 24.0:
			var pal := Visits.by_uid(game.sim, int(p[1].from))
			var name := called(pal) if not pal.is_empty() else "a friend"
			var day := _day(float(p[1].t))
			var kind: Dictionary = game.sim.crabs.kinds.get(p[1].crab, {})
			game.sound.play("tap")
			if kind.is_empty():
				say("prints", {"name": name, "day": day})
			else:
				say("prints_crab", {"name": name, "day": day, "crab": kind.name.to_lower()})
			return true
	return false


func _day(t: float) -> String:
	var days := roundi((_midnight(game.clock.now()) - _midnight(t)) / 86400.0)
	return "today" if days <= 0 else ("yesterday" if days == 1 else "%d days ago" % days)


static func _midnight(t: float) -> float:
	return floorf((t + GameClock.zone()) / 86400.0) * 86400.0


# --- Pages ----------------------------------------------------------------------------------------------------------------------


## All about friends in one place: who they are, how to add one, and the rest behind More.
func open_page() -> void:
	var hud: Hud = game.hud
	var together: Together = game.together
	if not Sixteen.may():
		together.sixteen.open_page(open_page)
		return
	if Friends.shown(game.sim) == "":
		together._choose_name(open_page)
		return
	if not is_open():
		_ask_first(open_page)
		return
	if _is_to_be_told():
		_tell_of_server(open_page)
		return
	if not is_instance_valid(_page):  # Opened by the player, and not drawn again because an answer has come.
		together.door.ask_again()
	_page_trouble = letters.trouble
	_page_apart = _why_apart()
	var here := _who_is_here()
	var rows := Visits.knocks(game.sim).map(func(knock: Dictionary) -> Dictionary:
		return _row(Friends.name_of(knock.name), Friends.say("knock_row"), {}, _open_knock.bind(knock.code)))
	for id: String in here:
		rows.append(_row(together.called(id), Friends.say("here_row"), here[id], _open_guest.bind(id), true))
	var now: float = game.clock.now()
	for pal: Dictionary in Visits.in_order(game.sim, now):
		if not here.values().any(func(p: Dictionary) -> bool: return is_same(p, pal)):
			rows.append(_row(called(pal), _how_is(pal, now), pal, _open_pal.bind(pal), Visits.is_home(pal, now)))
	var parts := []
	if not rows.is_empty():
		var title := hud._line("Your friends", 21)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var free := Visits.PLACES - Visits.pals(game.sim).size()
		var count := hud._line(Friends.say("room_for", {"n": free}) if free > 0 else Friends.say("room_none"), 15, Hud.THREAD)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		var top := HBoxContainer.new()
		top.add_child(title)
		top.add_child(count)
		parts.append(top)
	_page = hud._line(Friends.say("my_friends" if not rows.is_empty() else "invited_some" if Visits.is_inviting(game.sim) else "no_friends"), 16 if not rows.is_empty() else 19)
	parts.append(_page)
	if _page_trouble != 0:
		parts.append(hud._line(_why_not(), 16))
	elif _page_apart != "":
		parts.append(hud._line(Friends.say(_page_apart), 16))
	_list = FriendList.new(rows, hud._root.get_viewport_rect().size.y) if not rows.is_empty() else null
	if _list:
		parts.append(_list)
	if not here.is_empty() and together.site.is_empty() and game.mode == game.Mode.HOME and together.my_place() == 0:
		parts.append(hud._answer("Build something together", together.pages._choose_build))
	if together.radio.has_one() and not Visits.friends(game.sim).is_empty():
		parts.append(hud._answer(Friends.say_in("radio", "name"), together.radio.pages.open))
	parts.append(hud._answer("Add a friend", _add_friend))
	parts.append(hud._side_by_side([hud._answer("More", _open_more, 18), hud._answer("Close", hud.close, 18)], 2))
	hud.open_parts(parts, hud.close)


func _row(name: String, says: String, pal: Dictionary, open: Callable, lit := false) -> Dictionary:
	var dye := Visits.shared_dye(Visits.of(game.sim).code, pal.code) if pal.has("code") and not pal.has("wait") else ""
	return {"name": game.together._start_name(name), "says": says, "lit": lit, "dye": dye, "open": func() -> void:
		_list_at = _list.scroll_vertical if is_instance_valid(_list) else 0
		open.call()}


func _how_is(pal: Dictionary, now: float) -> String:
	if pal.has("wait"):
		return Friends.say("knocked_row")
	if Visits.is_home(pal, now):
		return Friends.say("light_on")
	return Friends.say("last_home", {"when": _day(float(pal.seen_utc))}) if pal.get("seen_utc") != null else Friends.say("not_seen")


## The list again, where it was.
func _back_to_list() -> void:
	open_page()
	if not is_instance_valid(_list):
		return
	var list := _list
	for i in 2:  # It has to be laid out first.
		await get_tree().process_frame
	if is_instance_valid(list):
		list.scroll_vertical = _list_at


## Who is in my garden now: their id for this visit, and which friend that is, or {} for somebody I can't tell.
func _who_is_here() -> Dictionary:
	var out := {}
	if not game.together.hosting():
		return out
	var friends := Visits.friends(game.sim)
	var free := func(p: Dictionary) -> bool: return not out.values().any(func(o: Dictionary) -> bool: return is_same(o, p))
	var others: Array = game.together.others()
	for id: String in others:
		if _here.has(id) and friends.any(func(p: Dictionary) -> bool: return is_same(p, _here[id])):
			out[id] = _here[id]
	for id: String in others:
		if not out.has(id):
			var name: String = game.together._card(id).name
			var known := friends.filter(func(p: Dictionary) -> bool: return p.name == name and free.call(p))
			out[id] = known[0] if not known.is_empty() else {}
	_here = out.duplicate()
	return out


## Only somebody with friends has anybody to meet. A key into the words, or "".
func _why_apart() -> String:
	if Visits.friends(game.sim).is_empty():
		return ""
	return "versions_apart" if game.together.meeting.is_apart_by_version() else game.together.door.why_apart()


## What is seldom needed.
func _open_more() -> void:
	var hud: Hud = game.hud
	hud.open_parts([hud._line(Friends.say("my_code", {"code": code_text()}), 17), hud._answer("I'm called " + Friends.name_of(Friends.shown(game.sim)), game.together._choose_name.bind(_open_more), 20)]
		+ ([hud._answer("Notifications", bells.open_page, 20)] if bells.can() else []) + [
		hud._answer("Stop visits", _ask_stop, 20), hud._answer("Back", open_page, 18)], hud.close)


## One message, which works whenever the friend opens it. It goes out once what it leads to is really there.
func invite() -> void:
	var hud: Hud = game.hud
	var sim: Sim = game.sim
	if Visits.pals(sim).size() >= Visits.PLACES:  # Whoever came by it couldn't be let in.
		hud.open_choice(Friends.say("pals_full"), [["Back", open_page]])
		return
	hud.open_choice(Friends.say("inviting"), [["Not now", hud.close]])
	var sheet := hud._sheet
	while _busy:  # A round is on its way already.
		await get_tree().process_frame
	if hud._sheet != sheet or sim != game.sim:
		return
	if not is_open():
		hud.open_choice(Friends.say("stopped_elsewhere"), [["Close", hud.close]])
		return
	_busy = true
	await _keep(false)
	var one := Visits.invite(sim, game.clock.now()) if is_open() else {}
	var is_there: bool = not one.is_empty() and Visits.of(sim).kept and _kept != 0 and not letters.silent and await _keep_invites()
	_busy = false
	game.save()
	if hud._sheet != sheet or sim != game.sim:
		return
	if not is_open():  # Another phone of mine had stopped them.
		hud.open_choice(Friends.say("stopped_elsewhere"), [["Close", hud.close]])
		return
	if not is_there:
		hud.open_choice(_why_not(), [["Try again", invite], ["Close", hud.close]])
		return
	open_page()
	bells.ask_first(send.bind(Friends.say("invitation", {"link": Visits.link_to(one.code)})))
	bells.tell()


## What to say when something couldn't go.
func _why_not() -> String:
	return Friends.say("signed_out" if letters.trouble == Letters.SIGNED_OUT else "no_cloud")


## Somebody whose friends could visit before there was a server of ours. They are told of it, and nothing of
## theirs goes there until they say okay.
func _is_to_be_told() -> bool:
	return OurLink.is_on() and is_open() and not Friends.is_served(game.sim)


func _tell_of_server(then: Callable) -> void:
	_told_of_server = true
	game.hud.open_note(Friends.say("server_again" if Visits.of(game.sim).has("lapsed") else "server_new"), [["Okay", func() -> void:
		_swap_over()
		_told_of_server = false  # Their notifications wait for an answer too (bells.ask_move), so that comes in a moment.
		game.hud.close()
		then.call()], ["Stop visits", _ask_stop]])


## From here on everything goes to our server.
func _swap_over() -> void:
	if letters.had_icloud:
		Visits.leave_icloud(game.sim)
	Visits.of(game.sim).kept = false  # My gate has never been there. Not finding it would look as if another phone of mine had stopped visits, and every friend would go.
	Visits.of(game.sim).erase("lapsed")
	game.sim.state.friends.served = true
	if game.together.party == null:  # A search that began without us begins again.
		game.together.door.stop_quietly()
	_forget_kept()
	for pal: Dictionary in Visits.pals(game.sim):
		pal.sent = -1
	game.save()


## Nothing leaves the phone before this has been answered.
func _ask_first(then: Callable) -> void:
	game.hud.open_note(Friends.say("visits_ask"), [["Let friends visit", func() -> void:
		var sim: Sim = game.sim
		var state: Dictionary = sim.state
		game.hud.close()
		var lock := await letters.new_lock()
		if not is_same(sim.state, state) or is_open():
			return
		if lock.is_empty():
			say("no_cloud")
			return
		if letters.had_icloud:
			Visits.leave_icloud(sim)
		Visits.take_lock(sim, lock)
		if OurLink.is_on():
			sim.state.friends.served = true
		game.together.guests.set_out()
		_next = minf(_next, 1.0)
		then.call()], ["Not now", game.hud.close]])


func send(text: String) -> void:
	if letters.apple == null or not letters.apple.ask("share", {"text": text}):
		DisplayServer.clipboard_set(text)
		say("code_copied")


## Somebody would like to visit. Leaving it is as good an answer as any, and they stay on the page.
func _open_knock(code: String) -> void:
	var knock := Visits.find_knock(game.sim, code)
	if knock.is_empty():  # They took it back while the page was open.
		open_page()
		return
	var hud: Hud = game.hud
	hud.open_choice(game.together._start_name(Friends.say("knock_ask", {"name": Friends.name_of(knock.name), "code": Visits.written(code)})), [["Let them in", _let_in.bind(code)], ["Leave it for now", hud.close], ["I don't know them", func() -> void:
		Visits.turn_away(game.sim, code)
		game.save()
		hud.close()
		say("knock_gone")]] + ([["Report this name", func() -> void: game.together.report([knock.name], _open_knock.bind(code))]] if Friends.is_typed(knock.name) else []))


func _let_in(code: String) -> void:
	var hud: Hud = game.hud
	if Visits.find_knock(game.sim, code).is_empty():  # They took it back while the question was open.
		open_page()
		return
	var pal := Visits.let_in(game.sim, code, game.clock.now())
	if pal.is_empty():
		hud.open_choice(Friends.say("pals_full"), [["Back", open_page]])
		return
	game.save()
	hud.bump()
	game.crabs.tune([0, 4, 7, 12, 16], 0.11, 0.5)
	_next = minf(_next, 1.0)
	hud.open_choice(game.together._start_name(Friends.say("pal_made", {"name": called(pal)})), [["Lovely", hud.close]])


func _open_pal(pal: Dictionary) -> void:
	var name := called(pal)
	var hud: Hud = game.hud
	if pal.has("wait"):
		hud.open_choice(Friends.say("knocked_wait", {"name": name}), [["Take the knock back", func() -> void:
			Visits.let_go(game.sim, pal)
			_next = minf(_next, 1.0)
			_back_to_list()], ["Back", _back_to_list]])
		return
	var about := Friends.say("pal_home" if Visits.is_home(pal, game.clock.now()) else "pal_out", {"name": name})
	var fruit := Fruits.of_friend(pal)
	if fruit != "":
		about += " " + Friends.say("pal_fruit", {"fruit": str(game.content.plants[fruit].gift).capitalize()})
	var parts := [hud._line(game.together._start_name(name)), hud._line(about, 17), hud._answer("Visit", go.bind(pal)), hud._answer("Send a gift", _send_gift.bind(pal))] \
		+ ([hud._answer(Friends.say_in("radio", "name"), game.together.radio.pages.open_friend.bind(pal))] if game.together.radio.has_one() else []) + [
		hud._answer("Remove friend", _ask_remove.bind(pal, _open_pal.bind(pal)), 20)]
	if Friends.is_typed(pal.name):
		parts.append(hud._answer("Report this name", _report.bind(pal), 18))
	hud.open_parts(parts + [hud._answer("Back", _back_to_list, 18)], hud.close)


func _report(pal: Dictionary) -> void:
	game.together.report([pal.name], _back_to_list)


## What is seldom needed with a friend who is standing here.
func _open_pal_more(pal: Dictionary, back: Callable) -> void:
	game.hud.open_choice(game.together._start_name(called(pal)), [["Remove friend", _ask_remove.bind(pal, back)]]
		+ ([["Report this name", _report.bind(pal)]] if Friends.is_typed(pal.name) else []) + [["Back", back]])


func _ask_remove(pal: Dictionary, back: Callable) -> void:
	game.hud.open_choice(Friends.say("pal_stop", {"name": called(pal)}), [["Remove friend", func() -> void:
		copies.erase(int(pal.uid))
		_known.erase(int(pal.uid))
		var here := _who_is_here()
		for id: String in here.keys().filter(func(who: String) -> bool: return is_same(here[who], pal)):
			game.together.pages.send_home(id, Meeting.KEY_CHANGES)
		Visits.let_go(game.sim, pal)
		game.save()
		_next = minf(_next, 1.0)
		_back_to_list()], ["Keep them", back]])


## A friend who is standing in my garden.
func _open_guest(id: String) -> void:
	var together: Together = game.together
	var here := _who_is_here()
	if not here.has(id):  # They have gone meanwhile.
		open_page()
		return
	var name: String = together._card(id).name
	game.hud.open_choice(together._start_name(Friends.say("with", {"names": together.called(id) + " is"})), ([[together.outing.pages.words("go_somewhere"), together.outing.pages.open]] if together.outing.pages.is_ready() else []) + [["Give a gift", together.giving.page._wrap_for.bind(id)], [Friends.say_in("swap", "do"), together.swapping.ask.bind(id)], ["Send them home", together.pages._ask_to_go.bind(id)]]
		+ ([["More", func() -> void: _open_pal_more(here[id], _open_guest.bind(id))]] if not here[id].is_empty() else ([["Report this name", func() -> void: together.report([name], open_page)]] if Friends.is_typed(name) else [])) + [["Back", _back_to_list]])


## A parcel for a friend's garden, wrapped here. It goes with my next note to them.
func _send_gift(pal: Dictionary) -> void:
	if Visits.can_leave_gift(pal):
		game.together.giving.page.begin_for(pal)
	else:
		game.hud.open_choice(Friends.say("gift_waits", {"name": called(pal)}), [["Back", _open_pal.bind(pal)]])


func send_parcel(pal: Dictionary, gift: Dictionary) -> void:
	if not Visits.knows(game.sim, pal) or not Visits.leave_gift(game.sim, pal, gift, BY_THE_GATE, game.clock.now(), true):
		return
	game.sound.effect("page", 1.2, 0.7)
	_next = minf(_next, 1.0)
	say("gift_sent", {"name": called(pal)})
	game.save()


func _ask_stop() -> void:
	game.hud.open_choice(Friends.say("visits_stop"), [["Stop visits", func() -> void:
		_stop()
		game.hud.close()
		say("visits_stopped")], ["Keep them", open_page]])


func _stop() -> void:
	Visits.stop(game.sim)
	if letters.had_icloud:  # Another phone with this home may have an older build, which still leaves things there.
		Visits.sweep(game.sim, Visits.of(game.sim).gone)
		_sweep()
	_forget_kept()
	bells.tell()
	if game.together.meeting.is_on():
		game.together.stop()
	game.together.radio.moved_in()


## The phone has said that the player is under 16 (friends/sixteen.gd).
func close_for_good() -> void:
	if is_open():
		_stop()
		soon(1.0)
		game.save()


## Sending an invitation and using one, on one page. `words` say what was wrong with what was typed.
func _add_friend(words := "friend_code", typed := "") -> void:
	var hud: Hud = game.hud
	var field := LineEdit.new()
	field.placeholder_text = "Their message, or a code"
	field.text = typed
	field.max_length = 600  # The whole message can be pasted, and the code is found in it.
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.custom_minimum_size.y = 54
	field.add_theme_font_override("font", Paper.font("Alegreya", 700))
	field.add_theme_font_size_override("font_size", Paper.pt(24))
	field.add_theme_color_override("font_placeholder_color", Color(Paper.INK, 0.62))
	var use := func() -> void:
		var code := Visits.find_code(field.text)
		var d := Visits.of(game.sim)
		var mine: bool = code != "" and (code == d.code or d.invites.any(func(i: Dictionary) -> bool: return i.code == code))
		if code == "" or mine:
			_add_friend("code_mine" if mine else ("code_old" if Visits.has_old_code(field.text) else "code_wrong"), field.text)
			return
		DisplayServer.virtual_keyboard_hide()
		use_code(code)
	var paste := hud._answer("Paste", func() -> void:
		field.text = DisplayServer.clipboard_get().replace("\n", " ").left(field.max_length)
		if Visits.find_code(field.text) != "":
			use.call(), 20)
	hud.open_parts([hud._answer("Send an invitation", invite), hud._line(Friends.say(words), 18), field, hud._side_by_side([paste, hud._answer("Go", use, 20)], 2), hud._answer("Back", open_page, 18)], hud.close)


## The game was opened by the link in an invitation. The player touched it a moment ago, so it goes before any page that is
## open, but not before a story or a visit.
func _look_at_link() -> void:
	if _is_early():
		return
	if not _has_hands_free():
		if _links_told != game.backup.links:  # Each touch on one gets an answer.
			_links_told = game.backup.links
			say("link_waits", {}, 6.0)
		return
	var code := Visits.code_in_link(game.backup.link)
	game.backup.link = ""
	if code != "":
		_open_link(code)


## Something has to be over first that takes no answer: the game opening, a story.
func _is_early() -> bool:
	if game.mode in [game.Mode.LOADING, game.Mode.WAKING, game.Mode.NAMING, game.Mode.MOVING] or game.keeper.holding or game.stories.is_showing() or game.postcards.is_open():
		return true
	return not game.together.away.on() and game.is_behind()  # The home is about to catch up with the time away, which closes every page.


func _has_hands_free() -> bool:
	return game.mode in [game.Mode.HOME, game.Mode.PROW, game.Mode.LOOKING, game.Mode.SHORE] and not game.rooms.on() and not game.hands.busy() and not game.travel.busy and not game.build.on \
			and not game.together._turning and (game.together.party == null or game.together.meeting.is_on())


func is_free() -> bool:
	return not _is_early() and _has_hands_free()


## Any page on the web could open the game like this, so nobody becomes a friend before the player has said so.
func _open_link(code: String) -> void:
	var hud: Hud = game.hud
	if Visits.of(game.sim).invites.any(func(i: Dictionary) -> bool: return i.code == code):
		hud.open_choice(Friends.say("code_mine"), [["Close", hud.close]])
		return
	hud.open_choice(Friends.say("link_ask"), [["Say yes", _say_yes.bind(code)], ["Not now", hud.close]])
	_link = [code, hud._sheet]


## The phone was away for a while and every page is about to be closed. An invitation that was still being dealt with is
## asked about again.
func keep_link() -> void:
	if _link.size() == 2 and is_instance_valid(_link[1]) and _link[1] == game.hud._sheet:
		game.backup.link = Visits.OPENS + _link[0]
	_link = []


## Whatever has to be asked before the first visit is asked on the way.
func _say_yes(code: String) -> void:
	if not Sixteen.may():
		game.together.sixteen.open_page(_say_yes.bind(code))
		_link = [code, game.hud._sheet]
	elif Friends.shown(game.sim) == "":
		game.together._choose_name(_say_yes.bind(code))
		_link = [code, game.hud._sheet]
	elif not is_open():
		_ask_first(_say_yes.bind(code))
		_link = [code, game.hud._sheet]
	elif _is_to_be_told():
		_tell_of_server(_say_yes.bind(code))
		_link = [code, game.hud._sheet]
	else:
		use_code(code)


## An invitation takes me there. A friend code, as on a postcard, is a knock.
func use_code(code: String) -> void:
	if code.length() == Visits.INVITE_LONG:
		_use_invite(code)
		return
	var hud: Hud = game.hud
	var sim: Sim = game.sim
	var known := Visits.find_pal(sim, code)
	if not known.is_empty():
		_open_pal(known)
		return
	if not Visits.find_knock(sim, code).is_empty():  # They knocked here first.
		_let_in(code)
		return
	if Visits.pals(sim).size() >= Visits.PLACES:
		hud.open_choice(Friends.say("pals_full"), [["Back", open_page]])
		return
	hud.open_choice(Friends.say("looking"), [["Stop looking", hud.close]])
	var sheet := hud._sheet
	var got := await letters.read(Visits.home_record(code))
	if hud._sheet != sheet or sim != game.sim:
		return
	var gate := Visits.read_gate(got.text, sim, code) if got.get("found", false) else {}
	if gate.is_empty() or Visits.code_for(gate.shut) != code:
		hud.open_choice(Friends.say("no_cloud" if got.is_empty() else ("code_newer" if Visits.is_newer(got.get("text", ""), 2) else "code_nobody")), [["Try again", _add_friend], ["Close", hud.close]])
		return
	var pal := Visits.knock(sim, code, gate, game.clock.now())
	if pal.is_empty():
		hud.close()
		return
	_gates[int(pal.uid)] = true
	_knocking = int(pal.uid)
	var went := await _send_note(pal, Visits.of(sim).code)
	_knocking = -1
	if sim != game.sim or not Visits.knows(sim, pal):
		return
	var full := _full.has(int(pal.uid))
	if pal.has("wait") and (not went or full or hud._sheet != sheet):  # Or they would wait for an answer to nothing.
		Visits.let_go(sim, pal)
		_next = minf(_next, 1.0)
		if hud._sheet == sheet and full:
			hud.open_choice(Friends.say("door_full", {"name": called(pal)}), [["Back", open_page]])
		elif hud._sheet == sheet:
			hud.open_choice(_why_not(), [["Try again", _add_friend.bind("friend_code", Visits.written(code))], ["Close", hud.close]])
		game.save()
		return
	game.save()
	if hud._sheet != sheet:
		return
	game.crabs.tune([0, 0, 4], 0.16, 0.4)
	_next = minf(_next, 1.0)
	hud.open_choice(Friends.say("knocked", {"name": called(pal)}), [["Close", hud.close]])


func _use_invite(code: String) -> void:
	var hud: Hud = game.hud
	var sim: Sim = game.sim
	hud.open_choice(Friends.say("looking"), [["Stop looking", hud.close]])
	var sheet := hud._sheet
	_link = [code, sheet]
	var again := _add_friend.bind("friend_code", Visits.written(code))
	var got := await letters.read(Visits.invite_record(code))
	var says := Visits.read_invite(got.text, game.clock.now()) if got.get("found", false) else {}
	if says.is_empty() and got.get("found", false) and is_open() and not Visits.read_invite(got.text, 0.0).is_empty():
		says = Visits.read_invite(got.text, await _icloud_time())  # It may be this phone's clock that is wrong.
	var there := await letters.read(Visits.home_record(says.code)) if not says.is_empty() and is_open() else {}
	if hud._sheet != sheet or sim != game.sim or not is_open():
		return
	if got.is_empty() or not says.is_empty() and there.is_empty():
		hud.open_choice(Friends.say("no_cloud"), [["Try again", again], ["Close", hud.close]])
		return
	if says.get("code") == Visits.of(sim).code:  # Sent from another phone of mine with this home.
		hud.open_choice(Friends.say("code_mine"), [["Close", hud.close]])
		return
	if Visits.pals(sim).size() >= Visits.PLACES and Visits.find_pal(sim, says.get("code", "")).is_empty():
		hud.open_choice(Friends.say("pals_full"), [["Back", open_page]])
		return
	var gate := Visits.read_gate(there.text, sim, says.code) if there.get("found", false) else {}
	var was_new := Visits.find_pal(sim, says.get("code", "")).is_empty()
	var pal := Visits.take_invite(sim, code, says, gate, game.clock.now()) if not gate.is_empty() else {}
	if pal.is_empty():
		var newer := Visits.is_newer(got.get("text", ""), 1) or Visits.is_newer(there.get("text", ""), 2)
		hud.open_choice(Friends.say("code_newer" if newer else "invite_over"), [["Try again", again], ["Close", hud.close]])
		return
	game.save()
	if was_new:
		pal.says_yes = true
	_gates[int(pal.uid)] = true
	_next = minf(_next, 1.0)
	_knocking = int(pal.uid)
	await _look_in_on(pal)
	if not _no_answer:
		await _send_note(pal, Visits.of(sim).code)  # It says that I am coming. If it can't go because of this phone, the player hears why.
	_knocking = -1
	if sim != game.sim or not Visits.knows(sim, pal):
		return
	game.save()
	if hud._sheet != sheet:
		return
	if was_new:
		hud.bump()
		game.crabs.tune([0, 4, 7, 12, 16], 0.11, 0.5)
	hud.open_choice(game.together._start_name(Friends.say("invite_in" if was_new else "invite_known", {"name": called(pal)})), [["Visit", go.bind(pal)], ["Later", hud.close]], Callable(), _why_not() if letters.trouble == Letters.SIGNED_OUT else "")


## What time it is by iCloud's clock, from something put there and taken away again. INF if it can't be told.
func _icloud_time() -> float:
	var sim: Sim = game.sim
	var id := Visits.invite_record(Visits.new_code(Visits.INVITE_LONG))
	var got := await letters.write(id, "")
	if sim == game.sim:
		Visits.forget(sim, [id])
	return (await letters.read(id)).get("saved", INF) if got.has("done") else INF
