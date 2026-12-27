class_name ScarfTray
extends RefCounted
## Knitting on the satchel's tray: what is begun, the patterns there are and the shadows of those to come, the wool, and what
## is finished. It opens from the knitting basket, and from a touch on the scarf the crab has on, wherever that is, and then
## only has the scarves. The rules are in core/knitted.gd and core/scarves.gd.
##
## Two smaller trays lie behind it: what to spin a ball with, and whom to give something to. Each has Back.
## Things on it are {kind, id}: "pattern" (id of the garment, or NEW for a scarf), "shadow", "raw" (a material), "ball" (a key),
## "blanket" and "bed" (their uids; see core/blankets.gd), "begun" and "scarf" (the number of the piece), "garment" (its uid), "flower" (a dye, or "" for none) and "who" (their key).

const NEW := "new"
const NEW_LOOK := [["ginger", 12], ["moonflower", 12], ["ginger", 12]]  ## What the pattern of a scarf looks like.
const TWEED := "tweed"

var game: Node
var _knit: Pastime
var _uid := -1  ## The basket that was touched, or -1.
var _from_crab := false
var _spinning := ""  ## The material that is being spun, while that tray is out.
var _giving := -1  ## The garment that is being given away, by its uid.
var _laying := -1  ## The blanket that is looking for a bed, by its uid.
var _bed := -1  ## The bed or nest that is looking for a blanket.
var _spun := {}  ## The last ball: {of, key, rows, flower}, or {key, from} for tweed. It can be undone while the tray is out.
var _new_here := []  ## What has just been opened, which has a daisy.
var _taught := []  ## What neighbours have shown since the tray was last out.


func _init(main: Node, knitting: Pastime) -> void:
	game = main
	_knit = knitting


## `show` is the number of the piece to begin at, or the kind and id of anything on the tray. Without, it is what is on the needles,
## or the scarf's pattern if nothing is.
func open(basket := -1, show: Variant = -1, opened := []) -> void:
	_new_here = opened + _taught
	_taught = []
	_uid = basket
	_from_crab = basket < 0
	_spinning = ""
	_giving = -1
	_laying = -1
	_bed = -1
	_spun = {}
	var k: Dictionary = _knit.kept()
	var at := str(show)
	if show is int and show < 0:
		at = "begun:%d" % Scarves.id_of(k) if Scarves.is_begun(k) and not k.get("done", false) else "pattern:" + NEW
	elif show is int:
		at = "%s:%d" % ["scarf" if _from_crab or Scarves.by_id(k, show).get("done", false) else "begun", show]
	game.satchel.open("scarves", at)


## After something is finished: the tray again, at the new thing, and with a daisy on whatever that has opened.
func open_at(show: String, opened: Array) -> void:
	open(int(_knit.basket().get("uid", -1)), show, opened.map(func(s: Dictionary) -> String: return s.id))


## A pattern a neighbour has just shown, which has a daisy the next time the tray is out.
func taught_now(id: String) -> void:
	_taught.append(id)


## One tray in place of another, with something on it chosen.
func _turn_to(show: String) -> void:
	game.sound.effect("page", 1.1, 0.5)
	game.hud.hush()  # What was said was about something on the other one.
	game.satchel.turn_to(show)


## Knitting is done sitting at the basket, at one's own home.
func _can_knit() -> bool:
	return game.mode == game.Mode.HOME and game.shore == null and not _knit.basket().is_empty()


# --- What lies on it --------------------------------------------------------------------------------------------------


func fill(cloth: Cloth) -> void:
	var k: Dictionary = _knit.kept()
	var says: Dictionary = game.words.scarves
	cloth.piles = []
	if _giving >= 0:
		_fill_who(cloth)
		return
	if _spinning != "":
		_fill_flowers(cloth)
		return
	if _laying >= 0:
		_fill_beds(cloth)
		return
	if _bed >= 0:
		for b: Dictionary in Blankets.in_basket(game.sim):
			_add_blanket(cloth, b)
		return
	if _from_crab or not _can_knit():
		for piece: Dictionary in Scarves.all(k).filter(Scarves.is_scarf):
			_add_scarf(cloth, k, piece)
		return
	cloth.help = says.help
	cloth.pages.append({"kind": "sewing", "id": "sewing", "paint": Fleece.SEWING, "picture": game.satchel.picture_of(Fleece.SEWING), "name": "Sewing"})
	for piece: Dictionary in Scarves.all(k):
		if not piece.get("done", false):
			_add_begun(cloth, k, piece)
	_add(cloth, "pattern", NEW, ScarfSide.folded({"runs": NEW_LOOK}), says.new, "")
	for id: String in Knitted.open_patterns(k):
		_add(cloth, "pattern", id, GarmentShape.pattern(id), _short(id), says.rows.format({"n": Knitted.rows_of(id)}))
		cloth.things[-1].new = id in _new_here
	CraftSteps.lay(cloth, Knitted.ladder(), Knitted.total(k), _shadow, says.until)
	var theirs := Knitted.to_ask(game.sim, k)
	if theirs != "":
		_add(cloth, CraftSteps.KIND, theirs, GarmentShape.shadow(theirs), "", says.knows.format({"name": game.dressing.name_of("named:" + Knitted.taught_by(theirs))}))
	for each: Dictionary in Knitted.materials():  # Also one that hasn't opened, if a friend sent some.
		var of: String = each.id
		if Fleece.raw(game.sim, of) > 0 and (of not in Fleece.FROM_WOOL or of in Knitted.open_materials(k)):
			_add(cloth, "raw", of, GarmentShape.ball(Knitted.NATURAL, false), Knitted.material(of).name, says.to_spin.format({"n": Fleece.raw(game.sim, of)}))
	if TWEED in Knitted.open_materials(k):
		_add(cloth, "raw", TWEED, GarmentShape.ball(Knitted.key_of(TWEED, _tweed_dye(k)), true), Knitted.material(TWEED).name, says.from_three)
	for key: String in Knitted.balls(k):
		_add(cloth, "ball", key, GarmentShape.ball(key, true), "%s %s" % [_wool_name(Knitted.dye_of(key), false), on_ball(Knitted.spun_of(key))], says.rows.format({"n": Knitted.ball(k, key)}))
	for piece: Dictionary in Scarves.all(k):
		if piece.get("done", false):
			_add_scarf(cloth, k, piece)
	for item: Dictionary in Wardrobe.items(game.sim):
		if Knitted.is_knitted(item.id):
			_add(cloth, "garment", str(int(item.uid)), tile_of(item), _short(item.id), _whereabouts(item))
	for b: Dictionary in Blankets.items(game.sim):
		_add_blanket(cloth, b)


func _add(cloth: Cloth, kind: String, id: String, picture: Texture2D, called: String, under: String) -> void:
	cloth.things.append({"kind": kind, "id": id, "picture": picture, "name": Sayings.capital(called), "under": Sayings.rows(under)})


func _tweed_dye(k: Dictionary) -> String:
	var from := Knitted.for_tweed(k)
	return Knitted.NATURAL if from.is_empty() else Knitted.dye_of(from[0])


func _add_scarf(cloth: Cloth, k: Dictionary, piece: Dictionary) -> void:
	var says: Dictionary = game.words.scarves
	var under: String = says.done if piece.get("done", false) else says.of if Scarves.goal(piece) > 0 else says.some
	if Scarves.is_worn(k, piece):
		under = says.worn
	_add(cloth, "scarf", str(Scarves.id_of(piece)), ScarfSide.folded(piece), _name_of(piece), under.format({"crab": game.crab_name(), "rows": Scarves.rows(piece), "goal": Scarves.goal(piece)}))


func _add_begun(cloth: Cloth, k: Dictionary, piece: Dictionary) -> void:
	if Scarves.is_scarf(piece):
		_add_scarf(cloth, k, piece)
		cloth.things[-1].kind = "begun"
		return
	_add(cloth, "begun", str(Scarves.id_of(piece)), GarmentShape.tile(piece.what, piece.get("runs", []), Scarves.rows(piece), Scarves.goal(piece)), _short(piece.what),
		(game.words.scarves.of as String).format({"rows": Scarves.rows(piece), "goal": Scarves.goal(piece)}))


func _shadow(step: Dictionary) -> Texture2D:
	return GarmentShape.shadow(step.id) if step.kind == "pattern" else GarmentShape.shadow_of_ball()


## A finished garment in its own colours.
static func tile_of(item: Dictionary) -> Texture2D:
	var rows := Scarves.rows(item)
	return GarmentShape.tile(item.id, item.get("runs", []), rows, maxi(1, rows))


func _short(id: String) -> String:
	return Dressing.short_name(Wardrobe.about(id).name)


func _whereabouts(item: Dictionary) -> String:
	match item.at:
		"worn": return "wearing"
		"line": return "on the line"
		"friend": return "on " + game.dressing.name_of(item.who)
		"basket": return "in the basket"
	return "in the garden"


## A scarf is called by its colours, since that is how people know their own.
func _name_of(piece: Dictionary) -> String:
	var says: Dictionary = game.words.scarves
	var wools := Scarves.wools(piece).map(func(w: String) -> String: return _wool_name(w, false))
	if wools.is_empty():
		return says.scarf
	return Sayings.capital((says.two as String).format({"a": wools[0], "b": wools[1]})) if wools.size() > 1 else (says.one as String).format({"a": wools[0]})


## What a ball is of, where there is only room for a word or two.
static func on_ball(of: String) -> String:
	var yarn := Knitted.material(of)
	return yarn.get("on_ball", str(yarn.name).to_lower())


## "red", or "red silk". With `whole`, plain wool says so too.
func _wool_name(key: String, whole: bool) -> String:
	var dye := Knitted.dye_of(key)
	var colour: String = game.words.scarves.wools.get(dye, game.words.scarves.like.format({"flower": game.content.plants.get(dye, {}).get("gift", "flower")}))
	var of := Knitted.spun_of(key)
	return "%s %s" % [colour, (Knitted.material(of).name as String).to_lower()] if whole or of != Knitted.WOOL else colour


# --- What can be done -------------------------------------------------------------------------------------------------


func _piece(thing: Dictionary) -> Dictionary:
	return Scarves.by_id(_knit.kept(), int(thing.id)) if thing.kind in ["scarf", "begun"] else {}


## The buttons over the tray. From the basket the knitting comes first, and from the crab what it wears.
func offer(thing: Dictionary, cloth: Cloth) -> void:
	var says: Dictionary = game.words.scarves
	var k: Dictionary = _knit.kept()
	match thing.kind:
		"pattern":
			cloth.act = {"says": says.begin}
			if thing.id != NEW and Fleece.have(game.sim) < Knitted.rows_of(thing.id):
				cloth.more.wish = says.unwish if k.get("wish", "") == thing.id else says.wish
		"raw":
			cloth.act = {"says": says.spin}
			if thing.id == TWEED and Knitted.for_tweed(k).size() < 3:
				cloth.act = {"says": says.three_first, "short": true}
		"ball":
			if Scarves.is_begun(k) and not Scarves.is_full(k) and not k.get("done", false):
				cloth.act = {"says": says.knit_with, "does": "with"}
			if _spun.get("key", "") == thing.id:
				cloth.more.undo = says.undo
		"flower":
			var n := mini(Knitted.BALL, Fleece.raw(game.sim, _spinning))
			if n > 0:
				cloth.act = {"says": Sayings.rows(says.spin_n.format({"n": n}))}
				if _all_of(thing.id) > 1:
					cloth.more.all = says.spin_all.format({"n": mini(Fleece.raw(game.sim, _spinning), _all_of(thing.id) * Knitted.BALL)})
			if not _spun.is_empty():
				cloth.more.undo = says.undo
			cloth.more.back = says.back
		"who":
			cloth.act = {"says": says.give_to.format({"name": thing.name})} if thing.get("short", "") == "" else {"says": thing.short, "short": true}
			cloth.more.back = says.back
		"blanket":
			_offer_blanket(Blankets.by_uid(game.sim, int(thing.id)), cloth)
		"bed":
			cloth.act = {"says": says.lay_here}
			cloth.more.back = says.back
		"garment":
			_offer_garment(Wardrobe.by_uid(game.sim, int(thing.id)), cloth)
		"scarf", "begun":
			_offer_piece(_piece(thing), cloth)


func _offer_garment(item: Dictionary, cloth: Cloth) -> void:
	var says: Dictionary = game.words.scarves
	if item.get("at") == "friend":  # It stays where it was given, until something else goes there.
		return
	cloth.act = {"says": says.give, "does": "give"}
	cloth.more.wear = says.off if item.get("at") == "worn" else says.wear
	if item.get("at") == "basket":
		cloth.more.unravel = says.unravel


func _offer_piece(piece: Dictionary, cloth: Cloth) -> void:
	if piece.is_empty():
		return
	var says: Dictionary = game.words.scarves
	if not Scarves.is_scarf(piece):
		cloth.act = {"says": says.knit, "does": "knit"}
		cloth.more.unravel = says.unravel
		return
	var done: bool = piece.get("done", false)
	var puts: String = says.off if Scarves.is_worn(_knit.kept(), piece) else says.wear
	if done or _from_crab or not _can_knit():
		cloth.act = {"says": puts, "does": "wear"}
		if _can_knit():
			cloth.more.knit = says.longer if done else says.knit
	else:
		cloth.act = {"says": says.knit, "does": "knit"}
		if Scarves.rows(piece) > 0:
			cloth.more.wear = puts
	if not _from_crab:
		cloth.more.unravel = says.unravel


func tell(thing: Dictionary) -> void:
	var says: Dictionary = game.words.scarves
	var k: Dictionary = _knit.kept()
	var line := ""
	match thing.kind:
		"pattern":
			line = says.new_says
			if thing.id != NEW:
				line = (says.pattern if Fleece.have(game.sim) >= Knitted.rows_of(thing.id) else says.pattern_short).format({"what": Wardrobe.about(thing.id).name, "rows": Knitted.rows_of(thing.id), "have": Fleece.have(game.sim)})
		"shadow" when Knitted.taught_by(thing.id) != "": line = says.teach[thing.id].ask
		"shadow": line = CraftSteps.tell(Knitted.ladder(), Knitted.total(k), thing.id, says.shadow)
		"raw" when thing.id == TWEED: line = _about_tweed(k)
		"raw": line = says.raw.format({"what": Knitted.material(thing.id).name, "n": Fleece.raw(game.sim, thing.id)}) + " " + Knitted.material(thing.id).says
		"ball": line = Sayings.capital(says.ball.format({"what": _wool_name(thing.id, true), "n": Knitted.ball(k, thing.id)}))
		"flower": line = says.plain if thing.id == "" else says.flower.format({"flower": thing.name.to_lower(), "colour": _wool_name(thing.id, false)})
		"who": line = thing.get("says", "")
		"blanket": line = _about_blanket(Blankets.by_uid(game.sim, int(thing.id)))
		"bed": line = thing.get("says", "")
		"garment": line = _about_garment(Wardrobe.by_uid(game.sim, int(thing.id)))
		_:
			var piece := _piece(thing)
			line = _knit.tell(piece) if not piece.is_empty() else ""
	if line != "":
		game.hud.say(Sayings.rows(line), 6.0)


func _about_tweed(k: Dictionary) -> String:
	var says: Dictionary = game.words.scarves
	var from := Knitted.for_tweed(k).map(func(b: String) -> String: return _wool_name(b, false))
	if from.size() < 3:
		return says.tweed_not.format({"n": Knitted.TWEED})
	return says.tweed.format({"a": from[0], "b": from[1], "c": from[2], "n": Knitted.TWEED, "all": Knitted.TWEED * 3})


func _about_garment(item: Dictionary) -> String:
	if item.is_empty():
		return ""
	var says: Dictionary = game.words.scarves
	if item.at != "friend":
		return says.made.format({"what": Wardrobe.about(item.id).name, "rows": Scarves.rows(item)})
	var until := Knitted.ready_utc(item, game.clock.now())
	var name: String = game.dressing.name_of(item.who)
	return Sayings.capital((says.wears_until if until > 0.0 else says.wears).format({"name": name, "day": game.dressing.day_name(until)}))


func press(thing: Dictionary, what: String) -> void:
	var k: Dictionary = _knit.kept()
	var says: Dictionary = game.words.scarves
	if what == "act":
		what = game.hud.cloth.act.get("does", "act")
	if what == "back":
		var to := "raw:" + _spinning if _spinning != "" else "garment:%d" % _giving if _giving >= 0 else "blanket:%d" % _laying
		_spinning = ""
		_laying = -1
		_giving = -1
		_turn_to(to)
		return
	match thing.kind:
		"pattern": _press_pattern(thing, what)
		"raw" when thing.id == TWEED: _spin_tweed()
		"raw":
			_spinning = thing.id
			_spun = {}
			_turn_to("flower:")
		"flower":
			if what == "undo":
				_unspin()
			else:
				_spin(thing.id, _all_of(thing.id) if what == "all" else 1)
		"ball" when what == "undo": _unspin()
		"ball":
			k.wool = thing.id
			_close()
			_sit()
		"who": _give_to(thing)
		"blanket": _press_blanket(Blankets.by_uid(game.sim, int(thing.id)), what)
		"bed": _lay_on(int(thing.id))
		"garment": _press_garment(Wardrobe.by_uid(game.sim, int(thing.id)), what)
		"scarf", "begun":
			var piece := _piece(thing)
			if not piece.is_empty():
				_press_piece(piece, what)


func _press_pattern(thing: Dictionary, what: String) -> void:
	var k: Dictionary = _knit.kept()
	var says: Dictionary = game.words.scarves
	if what == "wish":
		if k.get("wish", "") == thing.id:
			k.erase("wish")
		else:
			k.wish = thing.id
			game.hud.say(says.wished.format({"what": Wardrobe.about(thing.id).name, "rows": Knitted.rows_of(thing.id), "have": Fleece.have(game.sim)}), 6.0)
		game.sim.dirty = true
		game.satchel._offer()
		return
	if not Scarves.has_room(k):
		game.hud.say(says.full, 5.0)
		return
	if thing.id != NEW:
		if Knitted.begin(game.sim, k, thing.id) == "full":
			game.hud.say(says.full, 5.0)
			return
		_close()
		_sit()
		return
	_close()
	_knit.ask_length(func(goal: int) -> void:
		Scarves.begin_new(k, goal)
		_sit(), 0)


func _press_piece(piece: Dictionary, what: String) -> void:
	var k: Dictionary = _knit.kept()
	var says: Dictionary = game.words.scarves
	var id := Scarves.id_of(piece)
	match what:
		"wear":
			_close()
			if Scarves.is_worn(k, piece):
				_knit.take_off()
			else:
				if game.travel.seated:
					game.travel.leave()
				_knit.dress(id)
		"knit":
			_close()
			if piece.get("done", false):
				_knit.ask_length(func(goal: int) -> void:
					Scarves.take_up(k, id)
					k.goal = goal
					k.done = false
					_sit(), Scarves.rows(piece))
			else:
				Scarves.take_up(k, id)
				_sit()
		"unravel":
			_ask_unravel(func() -> void:
				Knitted.unravel(game.sim, k, id)
				_knit._put_on(), "%s:%d" % ["scarf" if piece.get("done", false) else "begun", id])


## The same question for everything, because it is a lot of work gone.
func _ask_unravel(then: Callable, show: String) -> void:
	var says: Dictionary = game.words.scarves
	var keep := func() -> void:
		game.hud.close()
		open(_uid, show)
	_close()
	game.hud.open_choice(says.sure, [[says.unravel, func() -> void:
		game.hud.close()
		then.call()
		_knit.sound("cloth", 0.5, 0.9)
		open(_uid)], [says.keep_it, keep]], keep)


func _close() -> void:
	game.hud.cloth.open = false
	game.hud.hush()


## From the knitting to the sewing, at the same basket.
func to_sewing() -> void:
	game.sound.effect("page", 1.1, 0.5)
	_close()
	game.dressing.open_clothes(_uid if _uid >= 0 else int(_knit.basket().get("uid", -1)))


func _sit() -> void:
	game.sim.dirty = true
	if game.travel.seated:
		game.travel.leave()
	var basket: Dictionary = game.sim.by_uid(_uid)
	if basket.is_empty():
		basket = _knit.basket()
	if not basket.is_empty():
		_knit.sit_down(basket)


# --- Spinning ---------------------------------------------------------------------------------------------------------


## As it is, or with a flower that is in the satchel. One flower colours one ball.
func _fill_flowers(cloth: Cloth) -> void:
	var says: Dictionary = game.words.scarves
	var k: Dictionary = _knit.kept()
	_add(cloth, "flower", "", GarmentShape.ball(Knitted.key_of(_spinning, Knitted.NATURAL), true), says.as_it_is, says.left.format({"n": Fleece.raw(game.sim, _spinning)}))
	var gifts: Dictionary = game.sim.state.bag.gifts
	for id: String in gifts:
		if Wardrobe.dyes().has(id) and int(gifts[id]) > 0:
			_add(cloth, "flower", id, game.hud.thumbs.get("gift:" + id), game.content.plants.get(id, {}).get("gift", "flower"), "%d" % int(gifts[id]))


## How many balls there could be in this colour.
func _all_of(flower: String) -> int:
	var balls := ceili(Fleece.raw(game.sim, _spinning) / float(Knitted.BALL))
	return balls if flower == "" else mini(balls, int(game.sim.state.bag.gifts.get(flower, 0)))


func _spin(flower: String, times: int) -> void:
	var k: Dictionary = _knit.kept()
	var before := Fleece.raw(game.sim, _spinning)
	var key := ""
	var used := 0
	for i in times:
		Fleece.ready(game.sim, _spinning)
		var one := Knitted.spin(game.sim, k, _spinning, flower)
		if one != "":
			key = one
			used += 1
	if key == "":
		return
	_spun = {"of": _spinning, "key": key, "rows": before - Fleece.raw(game.sim, _spinning), "flower": flower, "used": used}
	game.sound.effect("cloth", 1.3, 0.8)
	if flower != "":
		game.sound.effect("water", 1.2, 0.5)
	game.buzz(0.25)
	game.hud.say(Sayings.rows(Sayings.capital((game.words.scarves.spun as String).format({"what": _wool_name(key, true), "n": _spun.rows, "all": Knitted.ball(k, key)}))), 5.0)
	game.satchel.turn_to("flower:" + (flower if int(game.sim.state.bag.gifts.get(flower, 0)) > 0 else ""))


func _spin_tweed() -> void:
	var k: Dictionary = _knit.kept()
	var from := Knitted.for_tweed(k)
	var key := Knitted.spin_tweed(game.sim, k)
	if key == "":
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(_about_tweed(k), 6.0)
		return
	game.sound.effect("cloth", 1.3, 0.8)
	game.buzz(0.25)
	_spun = {"key": key, "from": from}
	_turn_to("ball:" + key)
	game.hud.say(Sayings.capital((game.words.scarves.spun as String).format({"what": _wool_name(key, true), "n": Knitted.TWEED * 3, "all": Knitted.ball(k, key)})), 5.0)


## The last of it loose again, and the flowers back in the satchel.
func _unspin() -> void:
	var k: Dictionary = _knit.kept()
	if _spun.has("from"):
		if Knitted.unspin_tweed(game.sim, k, _spun.key, _spun.from):
			game.sound.effect("cloth", 0.9, 0.7)
		_spun = {}
		_turn_to("raw:" + TWEED)
		return
	if _spun.is_empty() or Knitted.ball(k, _spun.key) < int(_spun.rows):
		return
	Knitted.wind(k, _spun.key, -int(_spun.rows))
	Fleece.loosen(game.sim, _spun.of, int(_spun.rows))
	if _spun.flower != "":
		var gifts: Dictionary = game.sim.state.bag.gifts
		gifts[_spun.flower] = int(gifts.get(_spun.flower, 0)) + int(_spun.used)
	var to: String = "flower:" + _spun.flower if _spinning != "" else "raw:" + _spun.of
	_spun = {}
	game.sound.effect("cloth", 0.9, 0.7)
	game.satchel.turn_to(to)


# --- A finished garment -----------------------------------------------------------------------------------------------


func _press_garment(item: Dictionary, what: String) -> void:
	if item.is_empty():
		return
	var uid := int(item.uid)
	match what:
		"give":
			if _whom(item).is_empty():
				game.hud.say(game.words.scarves.nobody, 6.0)
				return
			_giving = uid
			_turn_to("")
		"wear":
			_close()
			if item.at == "worn":
				Wardrobe.take_off(game.sim, uid)
			else:
				Wardrobe.wear(game.sim, uid, game.clock.now())
			game.home.refresh()
			game.dressing.show_off()
		"unravel":
			_ask_unravel(func() -> void: Knitted.unravel_item(game.sim, _knit.kept(), uid), "garment:%d" % uid)


## Everybody at home it would fit: [what Dressing knows of them]. Those who are ready for it come first.
func _whom(item: Dictionary) -> Array:
	var now: float = game.clock.now()
	var out: Array = game.dressing.everybody().filter(func(who: Dictionary) -> bool:
		return Wardrobe.fits(item.id, who.slots) and not Wardrobe.taste(who.who, who.kind).get("bare", false))
	var ready := out.filter(func(who: Dictionary) -> bool: return Knitted.in_the_way(game.sim, who.who, item.id, now).is_empty())
	return ready + out.filter(func(who: Dictionary) -> bool: return who not in ready)


func _fill_who(cloth: Cloth) -> void:
	var says: Dictionary = game.words.scarves
	var item := Wardrobe.by_uid(game.sim, _giving)
	if item.is_empty():
		return
	var slot: String = Wardrobe.about(item.id).slot
	for who: Dictionary in _whom(item):
		var new_to_them := Knitted.in_the_way(game.sim, who.who, item.id, game.clock.now())
		var has: Dictionary = Wardrobe.on(game.sim, who.who).get(slot, {})
		_add(cloth, "who", who.who, game.dressing.face_of(who), who.name, "")
		var thing: Dictionary = cloth.things[-1]
		if not new_to_them.is_empty():
			var day: String = game.dressing.day_name(Knitted.ready_utc(new_to_them, game.clock.now()))
			thing.under = says.day.format({"day": day})
			thing.short = says.ready_on.format({"day": day})
			thing.says = says.still_new.format({"name": thing.name, "thing": str(Wardrobe.about(new_to_them.id).name).to_lower(), "day": day})
		elif not has.is_empty():
			thing.under = says.has_on.format({"thing": _short(has.id).to_lower()})
			thing.says = says.swaps.format({"name": thing.name, "thing": str(Wardrobe.about(has.id).name).to_lower()})


func _give_to(thing: Dictionary) -> void:
	if thing.get("short", "") != "":
		game.hud.say(thing.says, 6.0)
		return
	var uid := _giving
	_giving = -1
	_close()
	game.dressing.give_from_tray(thing.id, uid)


# --- A finished blanket -----------------------------------------------------------------------------------------------


func _add_blanket(cloth: Cloth, b: Dictionary) -> void:
	var says: Dictionary = game.words.scarves
	var under: String = says.in_basket
	if Blankets.is_laid(b):
		under = says.on_bed.format({"bed": _bed_name(int(b.on))})
	_add(cloth, "blanket", str(int(b.uid)), tile_of(b), says.blanket, under)


## "bed", or whatever it is called that a blanket lies on.
func _bed_name(uid: int) -> String:
	for bed: Dictionary in Blankets.beds(game.sim):
		if int(bed.uid) == uid:
			return (game.content.name_of(bed.id) as String).to_lower()
	return "bed"


func _offer_blanket(b: Dictionary, cloth: Cloth) -> void:
	if b.is_empty():
		return
	var says: Dictionary = game.words.scarves
	if Blankets.is_laid(b):
		cloth.act = {"says": says.off_bed, "does": "off"}
		if Blankets.beds(game.sim).size() > 1:
			cloth.more.lay = says.lay_other
		return
	cloth.act = {"says": says.lay if _bed < 0 else says.lay_here, "does": "lay"}
	if _bed < 0:
		cloth.more.unravel = says.unravel


func _about_blanket(b: Dictionary) -> String:
	if b.is_empty():
		return ""
	var says: Dictionary = game.words.scarves
	var line: String = says.made.format({"what": Wardrobe.about(b.id).name, "rows": Scarves.rows(b)})
	return line + " " + (says.lies_on.format({"bed": _bed_name(int(b.on))}) if Blankets.is_laid(b) else says.for_bed)


func _press_blanket(b: Dictionary, what: String) -> void:
	if b.is_empty():
		return
	var uid := int(b.uid)
	match what:
		"lay":
			if _bed >= 0:
				_close()
				_put_on_bed(uid, _bed)
			elif Blankets.beds(game.sim).is_empty():
				game.hud.say(game.words.scarves.no_bed, 6.0)
			else:
				_laying = uid
				_turn_to("")
		"off":
			_close()
			take_off_bed(int(b.on))
		"unravel":
			_ask_unravel(func() -> void: Blankets.unravel(game.sim, _knit.kept(), uid), "blanket:%d" % uid)


## Every bed and nest but the one it lies on, those in sight first.
func _fill_beds(cloth: Cloth) -> void:
	var says: Dictionary = game.words.scarves
	var b := Blankets.by_uid(game.sim, _laying)
	for bed: Dictionary in Blankets.beds(game.sim).filter(func(i: Dictionary) -> bool: return int(i.uid) != int(b.get("on", 0))):
		var here: bool = not game.sim.by_uid(int(bed.uid)).is_empty()
		var has := not Blankets.on(game.sim, int(bed.uid)).is_empty()
		var dye := FurnitureModels.dye_of(bed)
		_add(cloth, "bed", str(int(bed.uid)), game.satchel.picture_of(bed.id, dye), game.content.name_of(bed.id), says.has_blanket if has else "" if here else says.elsewhere)
		cloth.things[-1].paint = bed.id if dye == "" else bed.id + ":" + dye  # Its picture may still have to be painted.
		cloth.things[-1].says = says.swaps_blanket if has else says.nest_says if bed.id == Kin.HOUSE.nest else says.bed_says


## The player walks over to it. In another room it is done without.
func _lay_on(bed: int) -> void:
	var uid := _laying
	_laying = -1
	_close()
	var thing: Dictionary = game.sim.by_uid(bed)
	if thing.is_empty():
		if not Blankets.lay(game.sim, uid, bed).is_empty():
			game.sound.effect("cloth", 0.9, 0.8)
			game.hud.say(game.words.scarves.laid_away.format({"bed": _bed_name(bed)}), 5.0)
			game.save()
		return
	if game.travel.seated:
		game.travel.leave()
	game.furniture.sets.indoors.go_to(thing, _put_on_bed.bind(uid, bed), false)


func _put_on_bed(uid: int, bed: int) -> void:
	_changed_bed(bed, Blankets.lay(game.sim, uid, bed), 0.9)


## Beside the bed itself (play/arrange.gd): what there is to do with a blanket there, "" for nothing.
func bed_offers(thing: Dictionary) -> String:
	if not Blankets.is_bed(thing):
		return ""
	return "uncover" if not Blankets.on(game.sim, int(thing.uid)).is_empty() else "cover" if not Blankets.in_basket(game.sim).is_empty() else ""


## The only one there is goes on at once. Of several, one is chosen.
func lay_from_bed(bed: int) -> void:
	var all := Blankets.in_basket(game.sim)
	if all.size() == 1:
		_put_on_bed(int(all[0].uid), bed)
	elif not all.is_empty():
		_uid = -1
		_spinning = ""
		_giving = -1
		_laying = -1
		_bed = bed
		game.satchel.open("scarves", "blanket:%d" % int(all[0].uid))


func take_off_bed(bed: int) -> void:
	_changed_bed(bed, Blankets.take_off(game.sim, int(Blankets.on(game.sim, bed).get("uid", 0))), 1.15)


func _changed_bed(bed: int, before: Dictionary, pitch: float) -> void:
	if before.is_empty():
		return
	game.home.refresh()
	game.sound.effect("cloth", pitch, 0.9)
	game.buzz(0.25)
	var there := func() -> Vector3:
		return (game.home.things[bed] as Node3D).global_position + Vector3(0, 0.7, 0) if game.home.things.has(bed) else Vector3.INF
	if (there.call() as Vector3).is_finite():
		game.arrange.offer_undo(there, func() -> void:
			if Blankets.put_back(game.sim, before):
				game.home.refresh()
				game.sound.effect("cloth", 1.0, 0.7)
				game.save()
			else:
				game.hud.say(game.words.hints.undo_not, 4.0))
	else:
		game.hud.say(game.words.scarves.back_in_basket, 4.0)
	game.save()
