class_name CardPost
extends Node
## Carries the pictures and cards that friends give each other (core/given_cards.gd). What was given goes into Pictures by
## itself, and Nipper says so once. Part of the radio: only friends whose radio is on can be given one.

var radio: Radio
var _busy := false
var _missed := {}  ## Records that weren't there or only a newer game can read, so that they aren't asked for every round.
var game: Node:
	get: return radio.game


func _init(of: Radio) -> void:
	radio = of


## Whether there is any sense in offering it: the player has a radio, and a friend.
func can_offer() -> bool:
	return radio.has_one() and radio.is_allowed() and radio.together.neighbours.is_open() and not Visits.friends(game.sim).is_empty()


## How the player looks now.
func _me() -> Dictionary:
	return {"looks": game.sim.state.get("looks"), "on": DrawnAgain._worn(game.sim)}


## Gives a friend a kept picture or card. The player keeps their own. Returns why it can't be, or "".
func give(pal: Dictionary, p: Dictionary) -> String:
	var why := GivenCards.why_not(p)
	if why != "":
		return why
	if _busy or not radio.is_turned_on():
		return "not_now"
	why = GivenCards.can_give(game.sim, pal)
	if why != "":
		return why
	var sim: Sim = game.sim
	var letters: Letters = radio.together.neighbours.letters
	var now: float = game.clock.now()
	var plain := GivenCards.packed(p, game.content, now, _me())
	if plain == "":
		return "undrawable"
	_busy = true
	var r := GivenCards.record(Visits.new_code(Visits.KEY_LONG))
	var text := await letters.lock(plain, pal.shut)
	var there := text != "" and (await letters.write(r, text)).has("done")
	var n := Visits._next_n(pal, now) if there and Visits.knows(game.sim, pal) else 0
	var locked := await letters.lock(GivenCards.to_lock(pal, n, r, text, now), pal.shut) if n > 0 and pal.has("air") else ""
	_busy = false
	if sim == game.sim and Visits.knows(sim, pal) and GivenCards.give(sim, pal, n, r, locked, now):
		game.save()
		radio.together.neighbours.soon(1.0)
		return ""
	if text != "":  # It may have arrived all the same.
		Visits.forget(game.sim, [r])
	return "not_now"


func take_back(pal: Dictionary, n: int) -> void:
	GivenCards.take_back(game.sim, pal, n)
	game.save()
	radio.together.neighbours.soon(1.0)


## Something stands by my door. In the order they were given, so that none is passed over.
func found(text: String) -> void:
	var sim: Sim = game.sim
	var note := GivenCards.in_note(sim, text)
	if note.is_empty() or not radio.is_allowed():
		return
	var pal: Dictionary = note.pal
	var letters: Letters = radio.together.neighbours.letters
	for c: Dictionary in note.cards:
		if _missed.has(c.x):
			return
		var says := GivenCards.opened(sim, pal, c.n, await letters.unlock(c.x, Visits.of(sim).lock.get("open", "")), game.clock.now())
		if not _is_still(sim, pal):
			return
		if says.is_empty():
			_missed[c.x] = true
			return
		var got := await letters.read(says.r)
		if got.is_empty() or not _is_still(sim, pal):  # No signal. It is tried again the next time.
			return
		if not got.found:  # They have just taken it back.
			_missed[c.x] = true
			return
		var it := {}
		if got.text.length() <= GivenCards.PACKED and got.text.sha256_text() == says.h:
			it = GivenCards.unpacked(await letters.unlock(got.text, Visits.of(sim).lock.get("open", "")), game.content, game.clock.now())
			if not _is_still(sim, pal):
				return
		if it.has("newer"):
			_missed[c.x] = true
			return
		if not it.is_empty():
			var name := radio.called(pal)
			var p: Dictionary = game.pictures.keep_given(it.again, it.card, name)
			if p.is_empty():
				return
			Post.card_came(sim, p.id, name)
			radio.give(name)
			game.nipper.later(radio.words("card_came" if Pictures.is_card(p) else "picture_came", {"name": name}))
		GivenCards.taken(sim, pal, c.n)
		game.save()
		radio.together.neighbours.soon(Radio.SOON)


func _is_still(sim: Sim, pal: Dictionary) -> bool:
	return sim == game.sim and Visits.knows(sim, pal) and RadioLines.hears(sim, pal)


func moved_in() -> void:
	_missed.clear()
