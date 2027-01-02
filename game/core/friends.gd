class_name Friends
extends RefCounted
## What people who visit each other may say, do, give and build, and what the home keeps of it. Everything that comes
## from somebody else's phone is checked against the lists here before it is shown or kept. Lists are in data/friends.json.
## Saved in state.friends as {name, visits, hosted}. `name` is an id from the list, never something typed.
## `called`, once there is one, is what the player typed as their own name. Friends get it only once the player has been told
## so (`shown`), and only if it is fit to be seen (core/fit_name.gd). `hidden` are names of others the player reported.
## A name goes from phone to phone, and is kept on things, as an id from the list or as "=" and what was typed.

const PARCEL := "parcel"
const MOST_PARCELS := 12
const BLANKET := "patchwork"
const CUSHION := "patchwork_cushion"
const PATCHES := 25
const TYPED := "="
const MOST_HIDDEN := 60
const MOST_LETTERS := 16  ## In what the player is called.
const MOST_KIN := 60
const MOST_CLOTHES := 200
const MOST_SEWERS := 8  ## People whose names a blanket keeps. A patch by anybody after that has a mark of its own.

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/friends.json"))
static var _hidden := []  ## Reported names, of every home opened since the game was.
static var switched_on: Variant = null  ## A test sets this. Otherwise it is `shellbound/friends` in project.godot.


static func on() -> bool:
	var is_on: bool = ProjectSettings.get_setting("shellbound/friends", false)  # In steps on purpose: see works() in friends/apple.gd.
	if switched_on != null:
		is_on = switched_on
	return is_on


static func ensure(sim: Sim) -> void:
	if not sim.state.has("friends"):
		sim.state.friends = {"name": "", "visits": 0, "hosted": 0}
	for name: Variant in _list(sim.state.friends.get("hidden")):  # A friend's home is opened too, and has none, so none are taken away.
		if name is String and name not in _hidden:
			_hidden.append(name)


static func names() -> Array:
	return _data.names


## The names to choose from. The others are somebody's on the island, and stay known because a home may already have one.
static func offered() -> Array:
	return names().filter(func(n: Array) -> bool: return n[0] not in _data.taken)


## What the player is called, or "" as long as they haven't said.
static func me(sim: Sim) -> String:
	var typed := tidy_call(sim.state.friends.get("called"))
	return typed if typed != "" else _find(names(), sim.state.friends.name)


## The player's name as friends get it, or "" as long as they haven't been asked.
static func shown(sim: Sim) -> String:
	var own: Dictionary = sim.state.friends
	if not is_same(own.get("shown"), true):
		return own.name
	var typed := tidy_call(own.get("called"))
	return TYPED + typed if FitName.is_fit(typed) else outside(sim)


## Another one off the list for whoever hasn't been let in, because a code may reach anybody.
static func outside(sim: Sim) -> String:
	if _find(names(), sim.state.friends.name) != "":
		return sim.state.friends.name
	return _off_the_list(Along.id_of(sim.state)) if is_same(sim.state.friends.get("shown"), true) else ""


static func _off_the_list(instead_of: String) -> String:
	var all := offered()
	return all[absi(hash(instead_of)) % all.size()][0]


static func is_typed(name: String) -> bool:
	return name.begins_with(TYPED) and known_name(name) == name


## The player would rather not see this one again. They see one off the list in its place from now on.
static func hide(sim: Sim, name: String) -> void:
	sim.state.friends.hidden = (_list(sim.state.friends.get("hidden")) + [name]).slice(-MOST_HIDDEN)
	_hidden.append(name)
	sim.dirty = true


static func reported(sim: Sim) -> Array:
	return _list(sim.state.get("friends", {}).get("hidden")).duplicate()


## In another home on this phone the reported names stay out of sight too.
static func hide_too(sim: Sim, more: Array) -> void:
	var had := _list(sim.state.friends.get("hidden"))
	more = more.filter(func(name: Variant) -> bool: return name not in had)
	if not more.is_empty():
		sim.state.friends.hidden = (had + more).slice(-MOST_HIDDEN)
		sim.dirty = true


static func call_me(sim: Sim, typed: String) -> void:
	sim.state.friends.called = tidy_call(typed)
	sim.dirty = true


## A name as it can stand in a sentence, in any script: one line, nothing that means something in our words, and not long.
static func tidy_call(typed: Variant) -> String:
	if not typed is String:
		return ""
	var out := ""
	for letter: String in typed.left(100):
		var code := letter.unicode_at(0)
		if code == 0x200D or code >= 0x20 and letter not in "{}[]%<>\\\"" and code != 0x7F and not (code >= 0x80 and code < 0xA0) and not (code >= 0x2028 and code <= 0x202E) and not (code >= 0x2060 and code <= 0x206F):
			out += letter
	return out.strip_edges().left(MOST_LETTERS).strip_edges()


static func gestures() -> Array:
	return _data.gestures


static func phrases() -> Array:
	return _data.phrases


static func builds() -> Array:
	return _data.builds


static func _find(list: Array, id: String) -> String:
	for pair: Array in list:
		if pair[0] == id:
			return pair[1]
	return ""


## What somebody is called. Somebody whose name makes no sense here is "A friend".
static func name_of(name: String) -> String:
	var known := known_name(name)
	if known.begins_with(TYPED):
		return known.trim_prefix(TYPED)
	return _find(names(), known) if known != "" else "A friend"


## The same name if it can be shown, or "". For a typed one that can't, one off the list, always the same.
static func known_name(name: String) -> String:
	if name.begins_with(TYPED):
		var typed := name.trim_prefix(TYPED).left(MOST_LETTERS * 4)
		return name if name not in _hidden and FitName.is_fit(typed) and TYPED + typed == name else _off_the_list(typed)
	return name if _find(names(), name) != "" else ""


## Whether a name another phone puts in a sentence is fit to stand there.
static func is_said_name(text: String) -> bool:
	var name := text.trim_prefix("the other ")
	return name == "A friend" or FitName.is_fit(name) and TYPED + name not in _hidden or names().any(func(n: Array) -> bool: return n[1] == name)


static func phrase(id: String) -> String:
	return _find(phrases(), id)


static func is_gesture(id: String) -> bool:
	return _find(gestures(), id) != ""


static func build(id: String) -> Dictionary:
	for b: Dictionary in builds():
		if b.id == id:
			return b
	return {}


static func say(what: String, fill := {}) -> String:
	return GameName.put_in(_words("words", what).format(fill))


## The same for one of the things friends do together, which each have words of their own.
static func say_in(part: String, what: String, fill := {}) -> String:
	return GameName.put_in(_words(part, what).format(fill))


## Whether this home may use our own server: nothing goes there before its player has read what does and said yes. Somebody
## who had visits before there was a server is asked too (friends/neighbours.gd). Nor before the phone has said that they are 16
## (friends/sixteen.gd), except to take away what is there once visits have stopped.
static func is_served(sim: Sim) -> bool:
	if not Sixteen.may() and Visits.of(sim).code != "":
		return false
	return OurLink.is_on() and (not Visits.on() or is_same(sim.state.get("friends", {}).get("served"), true))


## With our own server some lines name it, and an Android phone has neither iCloud nor Game Center.
static func _words(part: String, what: String) -> String:
	if OurLink.is_on():
		var kinds := ["android", "ours"] if OS.get_name() == "Android" else ["ours"]
		for kind: String in kinds:
			var other: Variant = _data[kind].get(part, {}).get(what)
			if other is String:
				return other
	return _data[part][what]


## "Fern", "Fern and Wren", "Fern, Wren and Pip".
static func listed(of: Array) -> String:
	if of.size() < 2:
		return of[0] if of.size() == 1 else "nobody"
	return ", ".join(PackedStringArray(of.slice(0, -1))) + " and " + str(of[-1])


# --- What friends may see -----------------------------------------------------------------------------------------


## The home as friends get it: what can be seen there, and nothing else. Whatever is new in a home stays on the player's own
## phone until it is named here and in tidy_visit(), which puts the home together again on the other side.
static func for_friends(state: Dictionary) -> Dictionary:
	var out := {"save_version": state.get("save_version", 1), "last_seen_utc": state.get("last_seen_utc"), "crab": giant_for(state.crab), "creatures": state.get("creatures", {}).duplicate(true),
		"home": {"items": state.home.items.map(thing_for), "plants": state.home.plants.map(thing_for), "terraces": state.home.get("terraces", []).duplicate()}, "shell": Shell.tidy(state.get("shell")),
		"kin": tidy_kin(state.get("kin")), "folk": tidy_folk(state.get("folk")), "wardrobe": {"items": clothes_out(state).duplicate(true)}, "cups_utc": Cups.tidy(state.get("cups_utc")),
		"visit": {"started_utc": _group(state.get("visit")).get("started_utc"), "number": _group(state.get("visit")).get("number")}, "favours": {"told": {}}, "choices": {}}
	if _group(_group(state.get("favours")).get("told")).has("r_bartle"):
		out.favours.told.r_bartle = 1.0
	out.giant_scarf = scarf_of(state)
	out.blankets = blankets_out(state)
	out.merge(beach_for(state), true)
	return out


## What the giant crab wears round its eyes, in the letters of core/knitted.gd, or "". For the player's
## own home. A friend's phone has it as `giant_scarf`.
static func scarf_of(state: Dictionary) -> String:
	var one := Scarves.worn(state.get("quiet", {}).get("knitting", {}))
	return Knitted.code(one) if Scarves.rows(one) > 0 else ""


## Any other text is no scarf.
static func tidy_scarf(text: Variant) -> String:
	var runs := Knitted.read(text) if text is String and text.length() < 3000 else []
	return Knitted.code({"runs": runs}) if not runs.is_empty() else ""


## How the beaches have turned out, for friends who go down to one.
static func beach_for(state: Dictionary) -> Dictionary:
	return {"choices": _group(state.get("choices")).duplicate(true), "secrets": _list(state.get("secrets")).duplicate(),
		"places": {"washing_cove": {"visits": _group(_group(state.get("places")).get("washing_cove")).get("visits", 0)}}}


## The same again on the other side: {choices, secrets, places}.
static func tidy_beach(from: Dictionary, content: Content) -> Dictionary:
	var out := {"choices": {}}
	for id: String in content.choices:
		var made: Variant = _group(from.get("choices")).get(id)
		if made in [content.choices[id].a.id, content.choices[id].b.id]:
			out.choices[id] = made
	if _is(_group(from.get("choices")).get("c_lamp"), "dark"):
		out.choices.c_lamp = "dark"
	out.secrets = content.secrets.keys().filter(func(id: String) -> bool: return id in _list(from.get("secrets")))
	var cove := _group(_group(from.get("places")).get("washing_cove"))
	out.places = {"washing_cove": {"refills_utc": 0.0, "spots": [], "visits": clampi(whole(cove.get("visits")), 0, 6)}}
	return out


## A thing in the garden as friends get it. What is in a present is a surprise for whoever opens it.
static func thing_for(thing: Dictionary) -> Dictionary:
	var out := thing.duplicate(true)
	out.erase("gift")
	out.erase("pal")
	if out.get("look") is Dictionary:  # Which of the player's pictures is in a frame is nobody else's business. They see the frame.
		out.look.erase("card")
		out.look.erase("photo")
	if out.get("parts") is Array:  # Nor what somebody painted, in a frame. They see it empty.
		out.parts = out.parts.filter(func(part: Variant) -> bool: return part is Dictionary).map(thing_for)
		for part: Dictionary in out.parts:
			if part.get("look") is Dictionary:
				part.look.erase("painting")
	return out


## The giant crab as friends get it: where it is and where it is going. Its name was typed by the player.
static func giant_for(crab: Dictionary) -> Dictionary:
	var out := {"name": ""}
	for key: String in ["place", "next_place", "state", "walk_started_utc", "leaves_utc", "walks"]:
		out[key] = crab.get(key)
	return out


## The clothes that can be seen in a home: on a line, on a scarecrow, or on somebody who lives there.
static func clothes_out(state: Dictionary) -> Array:
	var out: Array = state.get("wardrobe", {}).get("items", []).filter(func(i: Dictionary) -> bool: return i.get("at", "") in ["line", "scarecrow", "friend"])
	return out.map(func(i: Dictionary) -> Dictionary:
		var one := i.duplicate()
		for key: String in ["marks", "wet", "wet_utc", "scent", "aired", "given_utc", "thanked", "under", "whose", "of"]:  # They see it clean and dry. Drying would be news every second. And who gave what when is not theirs to know.
			one.erase(key)
		return one)


## The knitted blankets that lie on a bed or in a nest: which bed, and the rows. Those in the basket stay at home.
static func blankets_out(state: Dictionary) -> Array:
	var out := []
	for b: Variant in _list(_group(_group(state.get("quiet")).get("knitting")).get("blankets")):
		if b is Dictionary and whole(b.get("on")) > 0:
			out.append({"uid": whole(b.get("uid")), "on": whole(b.on), "runs": b.get("runs", [])})
	return out


## The same from another phone, as core/blankets.gd keeps them. One to a bed, and no more than a home can have.
static func tidy_blankets(list: Variant) -> Array:
	var out := []
	var beds := []
	for b: Variant in _list(list).slice(0, Blankets.MOST):
		if not b is Dictionary or whole(b.get("on")) < 1 or whole(b.on) in beds or not _are_runs(b.get("runs")):
			continue
		beds.append(whole(b.on))
		out.append({"uid": out.size() + 1, "id": Blankets.ID, "runs": Knitted.read(Knitted.code(b)), "on": whole(b.on), "was": 0})
	return out


## The animals that live in a home, with only what is needed to draw them.
static func tidy_kin(kin: Variant) -> Dictionary:
	var out := []
	var seen := {}
	for c: Variant in _list(_group(kin).get("mine")).slice(0, MOST_KIN):
		if not c is Dictionary or not c.get("id") is String or not Wildlife.all().has(c.id) or whole(c.get("uid")) < 1 or seen.has(whole(c.uid)) or not yes(c.get("met")):
			continue
		var from: String = c.from if c.get("from") is String and c.from in ["settled", "born"] else "alone"
		if from != "alone" and not Kin.data.settled.has(c.get("creature")) or from != "settled" and not _is(c.get("lives"), "home"):
			continue
		seen[whole(c.uid)] = true
		var kinds: Array = Wildlife.all()[c.id].kinds.map(func(k: Dictionary) -> String: return k.id)
		var one: Dictionary = Kin.USUAL.duplicate(true)
		one.merge({"uid": whole(c.uid), "id": c.id, "kind": c.kind if c.get("kind") in kinds else "", "from": from, "creature": c.creature if from != "alone" else "",
			"age": c.age if c.get("age") in ["little", "young"] else "grown", "nature": c.nature if c.get("nature") is String and Face.NATURES.has(c.nature) else "",
			"who": c.who if c.get("who") is String and Kin.data.characters.has(c.who) else ""}, true)
		if c.get("name") is String and c.name != "":
			one.name = Kin.own_name(one)
		out.append(one)
	return {"mine": out, "next_uid": 1, "news": [], "came": true}


## Who sits on somebody's crab, and who has come for tea.
static func tidy_folk(folk: Variant) -> Dictionary:
	var f := _group(folk)
	var out := {"said": {}, "about": {}, "last": {}, "today": {}, "visit": whole(f.get("visit")), "aboard": [], "rode": {}, "news": [], "caller": {}}
	for seat: Variant in _list(f.get("aboard")).slice(0, 20):
		var id: Variant = _group(seat).get("id")
		if id is String and Folk.rides().has(id) and Folk.rides()[id].who not in Locals.LEFT_OUT and not out.aboard.any(func(s: Dictionary) -> bool: return s.id == id):
			out.aboard.append({"id": id, "who": Folk.rides()[id].who, "walks": 0, "visit": out.visit})
	var caller := _group(f.get("caller"))
	if caller.get("who") is String and Folk.people().has(caller.who) and caller.who not in Locals.LEFT_OUT and whole(caller.get("visit"), -1) == out.visit:
		out.caller = {"who": caller.who, "visit": out.visit}
	return out


## What somebody looks like, from what another phone says. Anything unknown is left out.
static func tidy_card(card: Variant, sim: Sim) -> Dictionary:
	var out := {"name": "", "worn": {}, "looks": HeadModels.tidy(card.get("looks") if card is Dictionary else null), "rosy": false, "crab": {}}
	if not card is Dictionary:
		return out
	out.name = str(card.get("name", ""))
	out.rosy = yes(card.get("rosy"))
	out.worn = tidy_worn(card.get("worn"), Wardrobe.SLOTS)
	var back: Variant = _group(_group(card.get("worn")).get("back")).get("id")
	if back is String and back in Carry.PACKS:
		out.worn.back = {"id": back, "dye": ""}
	out.crab = tidy_crab(card.get("crab"), sim)
	return out


## A small crab as other phones may show it, or {}.
static func tidy_crab(c: Variant, sim: Sim) -> Dictionary:
	if not c is Dictionary or not sim.crabs.kinds.has(str(c.get("kind", ""))):
		return {}
	var age: String = c.age if str(c.get("age", "")) in ["little", "grown", "grand"] else "little"
	var shell: String = c.shell if age == "grand" and str(c.get("shell", "")) in ["smooth", "ridged"] else ("smooth" if age == "grand" else "")
	var out := {"kind": c.kind, "age": age, "shell": shell, "glaze": clampi(whole(c.get("glaze")), 0, int(sim.crabs.rules.glazes_per_kind) - 1), "name": "", "for_uid": -1, "ready_utc": null, "shared": 0, "last_day": "", "extra_day": "",
		"keeps": (c.keeps as Array).filter(func(k: Variant) -> bool: return k in Crabs.KEEPSAKES).slice(0, 4) if c.get("keeps") is Array else []}
	var worn := tidy_worn(c.get("worn"), Wardrobe.FITS_ANYONE)
	if not worn.is_empty():
		out.worn = worn
	return out


## What somebody has on, by slot.
static func tidy_worn(worn: Variant, slots: Array) -> Dictionary:
	var out := {}
	for slot: String in slots:
		var w: Variant = _group(worn).get(slot)
		if w is Dictionary and w.get("id") is String and Wardrobe.garments().has(w.id) and Wardrobe.about(w.id).slot == slot:
			out[slot] = {"id": w.id, "dye": Knitted.tidy(w.get("dye")) if Knitted.is_knitted(w.id) else Tailoring.tidy(w.id, w.dye) if w.get("dye") is String and Tailoring.is_code(w.dye) else w.dye if w.get("dye") is String and Wardrobe.dyes().has(w.dye) else ""}
	return out


# --- Giving -------------------------------------------------------------------------------------------------------


## Whether this can be somebody's present. Only things both phones know. What a present is made of is in core/presents.gd.
static func can_be_given(content: Content, gift: Variant) -> bool:
	return Presents.can_be_given(content, gift)


## Whether this makes sense but this game hasn't heard of it, because the giver's is newer.
static func is_too_new(content: Content, gift: Variant) -> bool:
	return Presents.is_too_new(content, gift)


## Takes it out of the giver's satchel, or as much of it as is there. Called once it has arrived, or it could be lost on the way.
static func let_go(sim: Sim, gift: Dictionary) -> bool:
	return Presents.let_go(sim, gift)


## Takes it out of the satchel and keeps it by until the other phone answers, so that nothing on its way can be eaten,
## planted or given a second time. It is saved with the home. Returns {pieces, gift}: what was taken, and the present to
## send. Or {} if some of it isn't there, or it is too much for one present.
static func send_off(sim: Sim, gift: Dictionary) -> Dictionary:
	var pieces := Presents.take(sim, Presents.lines(gift))
	if pieces.is_empty():
		return {}
	var sent := {"pieces": pieces, "gift": Presents.from_pieces(sim.content, pieces)}
	if not Presents.fits(sent.gift):
		for piece: Dictionary in pieces:
			receive(sim, piece)
		return {}
	sim.state.friends.get_or_add("on_way", []).append_array(pieces)
	sim.dirty = true
	return sent


## The answer has come. What did not arrive goes back where it was.
static func settle(sim: Sim, sent: Dictionary, arrived: bool) -> void:
	var on_way: Array = sim.state.friends.get("on_way", [])
	for piece: Dictionary in sent.pieces:
		on_way.erase(piece)
		if not arrived:
			receive(sim, piece)
	if on_way.is_empty():
		sim.state.friends.erase("on_way")
	sim.dirty = true


## Nobody is there to answer any more, for example because the game was closed.
static func bring_all_back(sim: Sim) -> void:
	for piece: Dictionary in sim.state.friends.get("on_way", []).duplicate():
		settle(sim, {"pieces": [piece]}, false)


## How many of it the satchel holds, of one kind of thing.
static func held(sim: Sim, gift: Dictionary) -> int:
	return Presents.held(sim, gift)


static func receive(sim: Sim, gift: Dictionary) -> void:
	Presents.receive(sim, gift)


static func tidy_names(ids: Variant) -> Array:
	return ids.slice(0, 40).map(func(id: Variant) -> String: return known_name(id) if id is String else "").filter(func(id: String) -> bool: return id != "").slice(0, 4) if ids is Array else []


## The names on something sewn. A patch says whose it is by a place in this list, so a name that isn't known here is
## left empty and keeps its place.
static func tidy_sewers(ids: Variant) -> Array:
	return ids.slice(0, MOST_SEWERS).map(func(id: Variant) -> String: return known_name(id) if id is String else "") if ids is Array else []


## The patches on something sewn, as two letters each: a colour from a to h, and which of its sewers from 0 to 8, where 8
## is nobody in particular. Whatever makes no sense is left out, so that at worst it is a plain cloth.
static func tidy_sewn(sewn: Variant) -> String:
	var out := ""
	var text: String = sewn.left(PATCHES * 2) if sewn is String else ""
	for i in range(0, text.length() - 1, 2):
		if text[i] in "abcdefgh" and text[i + 1] in "012345678":
			out += text.substr(i, 2)
	return out


static func is_sewn(sewn: Variant) -> bool:
	return tidy_sewn(sewn).length() == PATCHES * 2


## Who made a thing, when, what they sewed on it and how it was finished: what stays with it wherever it goes.
static func story_of(thing: Dictionary) -> Dictionary:
	if thing.get("id") is String and thing.id in [BLANKET, CUSHION]:
		return {"by": tidy_sewers(thing.get("by")), "built_utc": moment(thing.get("built_utc")), "sewn": tidy_sewn(thing.get("sewn"))}
	var out := {"by": tidy_names(thing.by), "built_utc": moment(thing.get("built_utc"))} if thing.has("by") else {}
	if thing.get("skin") is String and Wardrobe.dyes().has(thing.skin):
		out.skin = thing.skin
	if is_same(thing.get("other"), true):  # What it is made of, core/either.gd.
		out.other = true
	var woven := Weaving.tidy(thing.get("woven"))
	if not woven.is_empty():
		out.woven = woven
	var parts := Layered.tidy(thing)
	if not parts.is_empty():  # What it was made of, which is most of how it looks.
		out.parts = parts
	var look := _tidy_look(thing)
	if not look.is_empty():
		out.look = look
	return out


## What a piece of furniture keeps of its own, such as the shape of a pot or what hangs from a line. Everything a set may
## keep has to be named here, or friends see the thing without it. Only numbers and words the game knows get through, so
## that nothing anybody typed ever can. Paintings stay at home, and their frames stand empty.
static func _tidy_look(thing: Dictionary) -> Dictionary:
	var look := _group(thing.get("look"))
	var out := {}
	for key: Variant in look:
		var value: Variant = look[key]
		match key:
			"up", "hung", "open", "full", "sand", "scoops", "builds", "read", "door":
				if value is bool:
					out[key] = value
				elif is_number(value):
					out[key] = clampi(whole(value), -1, 999)
			"lid", "picture", "kind", "flower", "woven":
				if _is_id(value):
					out[key] = value
			"honey":
				if value is String and value.length() == 10 and value.replace("-", "").is_valid_int():
					out.honey = value
			"dishes":
				out.dishes = _list(value).slice(0, 12).filter(func(id: Variant) -> bool: return id is String and Kitchen.dishes().has(id))
			"flowers", "stripes":
				out[key] = _list(value).slice(0, 12).map(func(id: Variant) -> String: return id if _is_id(id) else "")
			"pegs":
				out.pegs = _list(value).slice(0, 12).map(func(on: Variant) -> String: return on if on is String and on.begins_with("flower:") and _is_id(on.trim_prefix("flower:")) else "")
			"on":
				out.on = _list(value).slice(0, 12).map(func(on: Variant) -> Variant:
					if thing.get("id") == Meals.CUPBOARD:
						return Meals.tidy(on) if on is Dictionary else null
					if not (on is Dictionary and _is_id(on.get("kind")) and _is_id(on.get("id")) and Holds.fits(thing, on.kind, on.id) and _is_known(on.kind, on.id)):
						return null
					var each := {"kind": on.kind, "id": on.id, "t": moment(on.get("t"))}
					if on.has("done"):  # Eaten, or nearly, and no meal again for whoever gets the table.
						each.done = clampi(whole(on.done), 0, 3)
					return each)
			"tea":
				if not Tea.pot_on(thing).is_empty():
					out.tea = {"id": value.id, "from_place": "long_sand", "skin": value.skin if value.get("skin") is String and Wardrobe.dyes().has(value.skin) else null}
					if value.id == ClayThings.TEAPOT and value.get("look") is Dictionary and value.look.has("rings"):
						out.tea.look = Pottery.tidy(value.look)
			"lay":
				if thing.get("id") == TileLay.ID and TileLay.is_one(value):
					out.lay = TileLay.whole(value)
			"design":
				if value in FurnitureModels.SETS.glow.DESIGNS:
					out.design = value
			"dried":
				if Dried.IN.has(thing.get("id")):
					out.dried = Dried.tidy(value)
			"clay":
				out.clay = Pottery.tidy(value)
			"last":  # On the workbench: only what is made next time starts from it.
				out.last = Workshop.tidy(value, value.job if value is Dictionary and value.get("job") in Workshop.JOBS else "feeder")
	if look.has("rings"):
		out.merge(Pottery.tidy(look))
	if BathHouse.is_one(thing):
		out.merge(BathHouse.tidy(look))
	if thing.get("id") == SailBoat.ID and look.has("sail"):
		out.sail = SailBoat.sail(thing)
	if thing.get("id") == SailBoat.ID and not SailBoat.light(thing).is_empty():
		out.light = SailBoat.light(thing)
	if thing.get("id") in Shelf.FINDS or SeaFinds.is_big(str(thing.get("id"))):  # What each part of it was mended with, and who lives there.
		for part: Dictionary in SeaFinds.parts(thing.id):
			if part.of.has(look.get(part.part)):
				out[part.part] = look[part.part]
		if look.get("polish") is String and look.polish == "wax":
			out.polish = "wax"
		for key: String in ["water", "frog"]:
			if look.get(key) is bool:
				out[key] = look[key]
	if look.has("stems") and Arranging.is_holder(thing):
		var stems := Arranging.tidy(look.stems)
		if not stems.is_empty():
			out.stems = stems
	if Bouquets.is_one(thing):
		out.merge(Bouquets.tidy(look))
	if Refine.is_machine(str(thing.get("id"))):
		out.merge(Refine.tidy(thing.id, look))
	if Salt.is_in(thing):
		out[Salt.KEY] = Salt.tidy(look[Salt.KEY])
	out.merge(Boxes.tidy(thing))
	if thing.get("id") == Wheel.ID:
		out.merge(Wheel.tidy(look))
	if thing.get("id") in RopePosts.IDS:
		out.merge(RopePosts.tidy(look))
	if thing.get("id") == "feeder":
		out.merge(Workshop.tidy(look))
		for part: String in ["food", "left"]:
			out[part] = _list(look.get(part)).slice(0, Workshop.HOLDS).filter(_is_id)
	if thing.get("id") == GlassGarden.ID:
		out.merge(GlassGarden.tidy(look))
	if thing.get("id") == Heap.ID:
		out.merge({"holds": Heap.holds(thing), "soil": Heap.soil(thing)})
	return out


static func _is_known(kind: String, id: String) -> bool:
	return Kitchen.dishes().has(id) if kind == "dish" else Wardrobe.dyes().has(id) or id in Holds.STEMS or Dried.is_fruit(id)


static func _is_id(what: Variant) -> bool:
	return what is String and what.length() <= 24 and what.is_valid_ascii_identifier() and what == what.to_lower()


## What a sewer's patches are called, by their place in the list: "spotted".
static func mark_name(place: int) -> String:
	return _data.marks[place % _data.marks.size()]


static func thing_name(content: Content, gift: Dictionary) -> String:
	match gift.kind:
		"gift": return content.plants.get(gift.id, {}).get("gift", "something")
		"dish": return "a bowl of " + Kitchen.about(gift.id).name.to_lower()
		"seed": return "a %s %s" % [content.name_of(gift.id).to_lower(), Cuttings.seed_word(gift.id)]
		"potted": return "a potted " + content.name_of(gift.id).to_lower()
		"material": return "some " + {"driftwood": "wood", "fibre": "long grass", "glass": "sea glass"}.get(gift.id, gift.id)
		"keepsake": return "a keepsake"
		Presents.BUNDLE: return "a parcel"
	return "a " + content.name_of(gift.id).to_lower()


# --- Parcels ------------------------------------------------------------------------------------------------------


## A present stands where it was left until the host opens it. {} if there is no room.
static func leave_parcel(sim: Sim, gift: Dictionary, near: Vector2i, from: String, now: float, avoid := {}) -> Dictionary:
	if sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == PARCEL).size() >= MOST_PARCELS:
		return {}
	var tile: Variant = room_for(sim, PARCEL, near, avoid)
	if tile == null:
		return {}
	var item := {"id": PARCEL, "from_place": sim.state.crab.place, "skin": null, "uid": sim._uid(), "tile": [tile.x, tile.y], "turn": 0,
		"placed_utc": now, "placed_at": sim.state.crab.place, "memory": null, "gift": Presents.tidy(sim.content, gift), "from": known_name(from)}
	sim.state.home.items.append(item)
	sim.dirty = true
	return item


## Opens it and puts everything into the satchel. Returns the gift, or {} if this is no parcel or it can't be opened yet.
static func open_parcel(sim: Sim, item: Dictionary) -> Dictionary:
	if item.get("id") != PARCEL or not item in sim.state.home.items:
		return {}
	var gift := _group(item.get("gift"))
	if is_too_new(sim.content, gift):  # A newer game took it in. It waits until this one has caught up.
		return {}
	sim.state.home.items.erase(item)
	if can_be_given(sim.content, gift):
		receive(sim, gift)
	sim.dirty = true
	return gift


## The nearest place a thing fits, or null. `avoid` holds tiles to keep clear.
static func room_for(sim: Sim, id: String, near: Vector2i, avoid := {}) -> Variant:
	var best: Variant = null
	var least := INF
	for level: String in sim.state.home.terraces:
		for t in sim.tiles_of(level):
			if not sim.can_place(id, t, 0):
				continue
			var cells := sim.cells(id, t, 0)
			if cells.any(func(c: Vector2i) -> bool: return avoid.has(c)):
				continue
			var far := INF
			for c in cells:
				far = minf(far, (c - near).length_squared())
			if sim.terrace_of(near) != level:
				far += 30.0
			if far < least:
				least = far
				best = t
	return best


# --- Building together --------------------------------------------------------------------------------------------


## A building site is only kept in memory: {id, tile, turn, done, need, by}. Nothing is spent, so nothing can be lost.
static func new_site(id: String, tile: Vector2i) -> Dictionary:
	return {"id": id, "tile": [tile.x, tile.y], "turn": 0, "done": 0, "need": int(build(id).steps), "by": []}


## One pair of hands does one step. The last one waits until two different people have helped. Returns whether it counted.
static func help(site: Dictionary, who: String) -> bool:
	if site.is_empty() or is_done(site):
		return false
	if who not in site.by:
		site.by.append(who)
	if int(site.done) == int(site.need) - 1 and site.by.size() < 2:
		return false
	site.done = int(site.done) + 1
	return true


static func is_done(site: Dictionary) -> bool:
	return int(site.done) >= int(site.need)


## The finished thing goes into the home, with the names of everybody who helped.
static func finish(sim: Sim, site: Dictionary, by: Array, now: float) -> Dictionary:
	var tile := Sim.tile_of(site)
	var item := {"id": site.id, "from_place": sim.state.crab.place, "skin": null, "by": tidy_names(by), "built_utc": now}
	if sim.can_place(site.id, tile, int(site.turn)):
		item.merge({"uid": sim._uid(), "tile": [tile.x, tile.y], "turn": int(site.turn), "placed_utc": now, "placed_at": sim.state.crab.place, "memory": null})
		sim.state.home.items.append(item)
	else:  # Something has been put there since. It waits in the satchel.
		sim.state.bag.stored_items.append(item)
	sim._event("built_together", site.id, now)
	sim.dirty = true
	return item


# --- Whatever another phone may have sent -------------------------------------------------------------------------
# A changed copy of the game can send anything at all, so nothing below trusts even what kind of value it is given.


const DEEPEST := 12  ## Things inside things inside things. No home goes deeper than half of this.
const MOST_THINGS := 1100  ## In one garden. If every tile of a grown crab had a thing, a rug, a plant and edging, with all the boards there can be, there would be about 1000.
const LATEST := 4102444800.0  ## The year 2100. No day that is saved is later.


static func yes(value: Variant) -> bool:
	return value is bool and value


## Whether it is this word. Asking whether a number equals a word is a mistake, so that has to be asked first.
static func _is(value: Variant, word: String) -> bool:
	return value is String and value == word


static func is_number(value: Variant) -> bool:
	return value is int or value is float and is_finite(value)


## So many plain numbers in a list.
static func is_point(value: Variant, many: int) -> bool:
	return value is Array and value.size() == many and value.all(is_number)


static func number(value: Variant, otherwise := 0.0) -> float:
	return clampf(value, -1e12, 1e12) if is_number(value) else otherwise


static func whole(value: Variant, otherwise := 0) -> int:
	return int(clampf(value, -2147483648.0, 2147483647.0)) if is_number(value) else otherwise


static func moment(value: Variant) -> float:
	return clampf(number(value), 0.0, LATEST)


static func _moment_or_none(value: Variant) -> Variant:
	return moment(value) if is_number(value) else null


## A tile as it is sent, [x, y], or one far from everything.
static func tile(value: Variant) -> Vector2i:
	if value is Array and value.size() == 2 and is_number(value[0]) and is_number(value[1]):
		return Vector2i(whole(value[0]), whole(value[1])).clampi(-999, 999)
	return Vector2i(-999, -999)


## On any shell there is, or on one with this ground.
static func _in_garden(at: Vector2i, open := []) -> bool:
	at = House.down(at)
	var all: Array = Content.gardens() if open.is_empty() else ["terrace_1"] + Content.PATCHES.keys() if Content.is_patched(open) else Content.TERRACE_RECTS.keys()
	return all.any(func(id: String) -> bool: return Content.has_tile(id, at) or Content.land_rects(id, open).any(func(r: Rect2i) -> bool: return r.has_point(at)))


static func is_shallow(value: Variant, left := DEEPEST) -> bool:
	if not (value is Dictionary or value is Array):
		return true
	if left <= 0:
		return false
	for part: Variant in value.values() if value is Dictionary else value:
		if not is_shallow(part, left - 1):
			return false
	return true


static func _list(value: Variant) -> Array:
	return value if value is Array else []


static func _group(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


## Something in a friend's garden, or in a room if that is given, with only what is needed to show it, or {}. What this phone doesn't know is a covered crate.
static func tidy_thing(t: Variant, content: Content, room := Rect2i()) -> Dictionary:
	if not t is Dictionary or not t.get("id") is String or whole(t.get("uid")) < 1 or not (_in_garden(tile(t.get("tile"))) if not room.has_area() else room.has_point(tile(t.get("tile")))):
		return {}
	var at := tile(t.tile)
	var out := {"uid": whole(t.uid), "tile": [at.x, at.y]}
	if t.has("stage"):
		return out.merged({"id": t.id if content.plants.has(t.id) else "unknown", "stage": clampi(whole(t.stage), 0, int(content.rules.growth_stages)),
			"cared_this_stage": yes(t.get("cared_this_stage")), "stage_ready_utc": _moment_or_none(t.get("stage_ready_utc")), "gift_ready_utc": _moment_or_none(t.get("gift_ready_utc"))}).merged({"rich": Heap.TIMES} if whole(t.get("rich")) > 0 else {}).merged({"spot": clampi(whole(t.spot), 0, 1)} if t.has("spot") else {}).merged(_tidy_story(t, "planted_utc", content))
	out.merge({"id": t.id if content.objects.has(t.id) or House.is_house(t) else "unknown", "turn": posmod(whole(t.get("turn")), 4)})
	out.merge(_tidy_story(t, "placed_utc", content))
	if Sites.is_site(out.id):
		out.given = Sites.tidy(content, out, t.get("given"))
	out.merge(Stages.tidy(content, out.id, t))
	if House.is_house(out):
		for key: String in ["wall", "roof", "sides"]:
			out[key] = t[key].duplicate() if t.get(key) is Dictionary else t.get(key)
		if t.get("stair") is bool:
			out.stair = t.stair
		House.mend(out)
	if t.get("on") is bool:
		out.on = t.on
	out.merge(story_of(t))
	if t.get("from") is String:
		out.from = known_name(t.from)
	var held := _group(t.get("holds"))
	if _is(held.get("kind"), "keepsake") and _is_keepsake(held.get("id"), content) or held.get("kind") in ["dish", "gift"] and can_be_given(content, held):
		out.holds = {"kind": held.kind, "id": held.id}
	if Shelf.room(t) > 0:
		out.shows = _list(t.get("shows")).slice(0, Shelf.room(t)).filter(func(id: Variant) -> bool: return _is_keepsake(id, content))
		if t.get("spots") is Array and out.shows.size() == _list(t.get("shows")).size():
			out.spots = Shelf.spots({"id": t.id, "shows": out.shows, "spots": t.spots})
		for each: Variant in _list(t.get("pots")).slice(0, Shelf.room(t)):
			if t.id in Shelf.POTS_ON and Shelf.is_pot(each) and whole(each.at) in range(Shelf.room(t)):
				out.get_or_add("pots", []).append({"at": whole(each.at), "thing": {"id": each.thing.id, "look": _tidy_look(each.thing)}})
	return out


## When it was put there and where it is from, for telling visitors.
static func _tidy_story(t: Dictionary, since: String, content: Content) -> Dictionary:
	var out := {}
	if is_number(t.get(since)):
		out[since] = moment(t[since])
	if t.get("from_place") is String and content.places.has(t.from_place):
		out.from_place = t.from_place
	if _is(t.get("memory"), "here_before"):
		out.memory = "here_before"
	return out


static func _is_keepsake(id: Variant, content: Content) -> bool:
	return id is String and (content.secrets.has(id) or id in FoodModels.FINDS + Berg.KEEPSAKES or Plates.is_one(id))


static func _tidy_things(list: Variant, content: Content, plants: bool, most: int, seen: Dictionary) -> Array:
	var out := []
	for t: Variant in _list(list).slice(0, MOST_THINGS * 4):
		if out.size() >= most:
			break
		var thing := tidy_thing(t, content)
		if not thing.is_empty() and thing.has("stage") == plants and not seen.has(thing.uid):
			seen[thing.uid] = true
			out.append(thing)
	return out


static func _tidy_terraces(list: Variant) -> Array:
	return ["terrace_1"] + Content.gardens().filter(func(id: String) -> bool: return id != "terrace_1" and id in _list(list))


static func _tidy_creatures(all: Variant, content: Content) -> Dictionary:
	var out := {}
	for id: String in content.creatures:
		var c := _group(_group(all).get(id))
		if c.get("step") in ["passing", "visiting", "settled"]:
			out[id] = {"step": c.step, "since_utc": moment(c.get("since_utc")), "home_uid": null}
	return out


## The clothes that can be seen there: on the washing lines, on a scarecrow, and on whoever lives there.
static func _tidy_clothes(list: Variant) -> Array:
	var out := []
	for w: Variant in _list(list).slice(0, MOST_CLOTHES):
		if not w is Dictionary or not w.get("id") is String or not (Wardrobe.garments().has(w.id) or Linen.PIECES.has(w.id) and w.get("at") == "line") or not w.get("at") is String:
			continue
		var one := {"uid": whole(w.get("uid")), "id": w.id, "dye": w.dye if w.get("dye") is String and Wardrobe.dyes().has(w.dye) else null, "at": w.at,
			"line_uid": null, "peg": null, "hung_utc": null, "worn_utc": null}
		if Knitted.is_knitted(w.id):
			one.runs = Knitted.read(Knitted.code(w)) if _are_runs(w.get("runs")) else []
		elif Tailoring.could_be(w.id):
			one.merge(Tailoring.tidy_item(w))
		match w.at:
			"line": one.merge({"line_uid": whole(w.get("line_uid")), "peg": clampi(whole(w.get("peg")), 0, Wardrobe.PEGS.values().max() - 1)}, true)
			"scarecrow": one.line_uid = whole(w.get("line_uid"))
			"friend":
				if not _is_wearer(w.get("who")) or not (Wardrobe.about(w.id).slot in Wardrobe.FITS_ANYONE or Knitted.is_knitted(w.id)):
					continue
				one.who = w.who
			_: continue
		out.append(one)
	return out


static func _are_runs(runs: Variant) -> bool:
	return runs is Array and runs.size() <= Scarves.RUNS and runs.all(func(r: Variant) -> bool: return r is Array and r.size() == 2 and r[0] is String and r[0].length() < 60 and Mend.is_number(r[1]))


## "crab:12", "animal:3" or "named:sid", as core/wardrobe.gd writes who wears something.
static func _is_wearer(who: Variant) -> bool:
	if not who is String or who.length() > 40 or who.get_slice_count(":") != 2:
		return false
	var which: String = who.get_slice(":", 1)
	return who.begins_with("named:") and Named.all().has(which) or (who.begins_with("crab:") or who.begins_with("animal:")) and which.is_valid_int()


## A landing this phone knows. At one that is new to it, a home is shown at the first beach there was.
static func known_place(id: Variant) -> String:
	return id if id in Island.LANDINGS else Island.ORDER[0]


## Where the giant crab is and where it is going, or {}.
static func _tidy_giant(crab: Variant) -> Dictionary:
	var c := _group(crab)
	if not c.get("place") is String:
		return {}
	var walks: bool = _is(c.get("state"), "walking") and c.get("next_place") in Island.LANDINGS and is_number(c.get("walk_started_utc"))
	return {"name": "", "place": known_place(c.get("place")), "next_place": c.next_place if c.get("next_place") in Island.LANDINGS else null, "state": "walking" if walks else "resting",
		"walk_started_utc": moment(c.walk_started_utc) if walks else null, "leaves_utc": moment(c.get("leaves_utc")), "walks": maxi(whole(c.get("walks")), 0)}


## The home of a friend who is there, put together afresh from what makes sense in it, or {} if nothing does.
static func tidy_visit(state: Dictionary, content: Content) -> Dictionary:
	var home := _group(state.get("home"))
	var giant := _tidy_giant(state.get("crab"))
	if giant.is_empty() or not home.get("items") is Array or not home.get("plants") is Array:
		return {}
	var sim := Sim.new(content, 1)
	sim.start_new(0.0)
	var out := sim.state
	out.erase(PlayerId.PART)  # An empty home gets one by itself, and nobody lives in this one.
	var seen := {}
	out.home.items = _tidy_things(home.items, content, false, MOST_THINGS, seen)
	out.home.plants = _tidy_things(home.plants, content, true, MOST_THINGS - out.home.items.size(), seen)
	out.home.terraces = _tidy_terraces(home.get("terraces"))
	for kind: String in ["items", "plants"]:  # Newer shells have ground on squares that are a house's floor on the others.
		out.home[kind] = out.home[kind].filter(func(t: Dictionary) -> bool: return not t.has("tile") or _in_garden(tile(t.tile), out.home.terraces))
	out.shell = Shell.tidy(state.get("shell"))
	out.giant_scarf = tidy_scarf(state.get("giant_scarf"))
	out.crab.merge(giant, true)
	out.creatures = _tidy_creatures(state.get("creatures"), content)
	out.kin = tidy_kin(state.get("kin"))
	out.folk = tidy_folk(state.get("folk"))
	if _group(_group(state.get("favours")).get("told")).has("r_bartle"):  # He has moved, and doesn't come to sit up here any more.
		Favours.of(sim).told["r_bartle"] = 1.0
	out.wardrobe.items = _tidy_clothes(_group(state.get("wardrobe")).get("items"))
	Calm.part(sim, "knitting").blankets = tidy_blankets(state.get("blankets"))
	out.cups_utc = Cups.tidy(state.get("cups_utc"))
	out.last_seen_utc = moment(state.get("last_seen_utc"))
	var visit := _group(state.get("visit"))
	out.visit = {"started_utc": moment(visit.get("started_utc")), "number": maxi(whole(visit.get("number")), 1), "creature_stepped": true}
	out.merge(tidy_beach(state, content), true)
	return out


## What has changed there since, as Mirror.changes says it.
static func tidy_news(with: Dictionary, content: Content) -> Dictionary:
	var put := _list(with.get("put")).slice(0, MOST_THINGS).map(func(t: Variant) -> Dictionary: return tidy_thing(t, content))
	var gone := _list(with.get("gone")).slice(0, MOST_THINGS * 2).map(func(uid: Variant) -> int: return whole(uid))
	var from := _group(with.get("parts"))
	var parts := {}
	if from.get("creatures") is Dictionary:
		parts.creatures = _tidy_creatures(from.creatures, content)
	if from.get("terraces") is Array:
		parts.terraces = _tidy_terraces(from.terraces)
	if from.get("shell") is Dictionary:
		parts.shell = Shell.tidy(from.shell)
	if from.get("scarf") is String:
		parts.scarf = tidy_scarf(from.scarf)
	if from.get("blankets") is Array:
		parts.blankets = tidy_blankets(from.blankets)
	if from.get("clothes") is Array:
		parts.clothes = _tidy_clothes(from.clothes)
	if from.get("kin") is Dictionary:
		parts.kin = tidy_kin(from.kin)
	if from.get("folk") is Dictionary:
		parts.folk = tidy_folk(from.folk)
	if from.get("beach") is Dictionary:
		parts.beach = tidy_beach(from.beach, content)
	var giant := _tidy_giant(from.get("crab"))
	if not giant.is_empty():
		parts.crab = giant
	return {"put": put.filter(func(t: Dictionary) -> bool: return not t.is_empty()), "gone": gone, "parts": parts}


## What is in a room of a friend's house, or what has changed there, as Mirror.room_changes says it, or {}.
static func tidy_inside(with: Dictionary, content: Content) -> Dictionary:
	var n := whole(with.get("n"))
	if n < 1 or n > 99:
		return {}
	if yes(with.get("gone_room")):
		return {"n": n, "gone_room": true}
	var level: Variant = with.get("level")
	if not level is String or not Content.ROOM_RECTS.has(level) or whole(with.get("house")) < 1:
		return {}
	var rect: Rect2i = Content.ROOM_RECTS[level]
	var look := _group(with.get("look"))
	var put := _list(with.get("put")).slice(0, MOST_THINGS).map(func(t: Variant) -> Dictionary:
		return tidy_thing(t, content, rect))
	var tidy_look := {"style": clampi(whole(look.get("style")), 0, Rooms.STYLES.size() - 1), "floor": clampi(whole(look.get("floor")), 0, Rooms.STYLES.size() - 1), "curtains": yes(look.get("curtains"))}
	var stair := tile(look.get("stair"))
	if rect.has_point(stair) and level in [Rooms.LEVELS[Loft.HOUSE], Loft.LEVEL]:
		tidy_look.merge({"stair": [stair.x, stair.y], "built": clampi(whole(look.get("built")), Loft.FLOOR, Loft.ROOF)})
	return {"n": n, "house": whole(with.house), "level": level, "all": yes(with.get("all")), "look": tidy_look,
		"put": put.filter(func(t: Dictionary) -> bool: return not t.is_empty()),
		"gone": _list(with.get("gone")).slice(0, MOST_THINGS * 2).map(func(uid: Variant) -> int: return whole(uid))}


static func tidy_site(with: Dictionary) -> Dictionary:
	var known := build(str(with.get("id", "")))
	var at := tile(with.get("tile"))
	if known.is_empty() or not _in_garden(at):
		return {}
	return {"id": known.id, "tile": [at.x, at.y], "turn": 0, "done": whole(with.get("done")), "need": int(known.steps), "many": whole(with.get("many"), 2)}
