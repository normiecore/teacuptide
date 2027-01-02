extends RefCounted
## What an older home had that the same home, opened now, lacks or has changed. In words. What the game gives is not a loss.

static func _count(list: Array, key: Callable) -> Dictionary:
	var out := {}
	for x: Variant in list:
		var k: String = str(key.call(x))
		out[k] = int(out.get(k, 0)) + 1
	return out

static func _same_list(a: Array, b: Array, key: Callable, what: String, out: PackedStringArray, may_add := []) -> void:
	var x := _count(a, key)
	var y := _count(b, key)
	for k: String in x:
		if int(y.get(k, 0)) != int(x[k]):
			out.append("%s: %s was %d, is %d" % [what, k, x[k], y.get(k, 0)])
	for k: String in y:
		if not x.has(k) and not may_add.any(func(m: String) -> bool: return k.contains(m)):
			out.append("%s: new %s" % [what, k])

## Its colour and what lies on it, but not since when, which moves with the clock.
static func _worn(i: Dictionary) -> String:
	return RegEx.create_from_string("\"t\": ?[0-9.]+").sub(str(i.get("look")), "", true)

static func lost(a: Dictionary, b: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	_same_list(a.home.items, b.home.items, func(i: Dictionary) -> String: return "%d %s %s %d %s %s %s %s" % [i.uid, i.id, i.tile, i.turn, i.get("holds"), i.get("shows"), i.get("on"), i.from_place], "placed", out, ["doorstep_shell"])
	_same_list(a.home.plants, b.home.plants, func(i: Dictionary) -> String: return "%d %s %s %s" % [i.uid, i.id, i.tile, i.from_place], "plant", out)
	for p: Dictionary in a.home.plants:
		for q: Dictionary in b.home.plants:
			if int(p.uid) == int(q.uid) and int(q.stage) < int(p.stage): out.append("%s went back a stage" % p.id)
	_same_list(a.bag.stored_items, b.bag.stored_items, func(i: Dictionary) -> String: return "%s %s %s %s" % [Hanging.of(i.id), i.from_place, i.get("fresh"), i.get("memory")], "stored", out, ["sewing_basket", "here_before", "tea_dresser", "postbox"])
	_same_list(a.bag.keepsakes, b.bag.keepsakes, func(i: String) -> String: return i, "keepsake", out, ["k_spoon", "k_key", "k_button"])
	for pocket: String in ["materials", "seeds", "gifts"]:
		for k: String in a.bag[pocket]:
			if int(b.bag[pocket].get(k, 0)) < int(a.bag[pocket][k]): out.append("%s: %s was %s, is %s" % [pocket, k, a.bag[pocket][k], b.bag[pocket].get(k, 0)])
			elif int(b.bag[pocket].get(k, 0)) > int(a.bag[pocket][k]) + 5: out.append("%s: %s was %s, is %s" % [pocket, k, a.bag[pocket][k], b.bag[pocket].get(k, 0)])
	for room: String in a.get("rooms", {}):
		_same_list(a.rooms[room].items, b.rooms.get(room, {}).get("items", []), func(i: Dictionary) -> String: return "%d %s %s %d %s" % [i.uid, i.id, i.tile, i.turn, _worn(i)], "in room " + room, out)
	for part: String in ["fields", "swamp"]:
		for k: String in a.get(part, {}):
			if not b[part].has(k): out.append("%s lost %s" % [part, k])
	for t: String in a.home.terraces:
		if t not in b.home.terraces: out.append("terrace gone " + t)
	for c: String in a.creatures:
		var steps := ["passing", "visiting", "settled"]
		if steps.find(b.creatures.get(c, {}).get("step", "")) < steps.find(a.creatures[c].step): out.append("animal " + c)
	for part: String in ["choices", "secrets", "people", "wonders"]:
		if part == "wonders":
			for w: String in a.wonders:
				if not b.wonders.has(w): out.append("wonder " + w)
		elif str(a[part]) != str(b[part]): out.append("%s: %s became %s" % [part, a[part], b[part]])
	for s: String in a.steps_seen:
		if s not in b.steps_seen: out.append("step " + s)
	for p: String in a.places:
		if int(b.places.get(p, {}).get("visits", -1)) < int(a.places[p].visits): out.append("place " + p)
	if a.crab.name != b.crab.name or int(a.crab.gifts) != int(b.crab.gifts) or int(a.crab.walks) > int(b.crab.walks) or a.save_id != b.save_id or a.created_utc != b.created_utc and "water" in a.steps_seen:  # Else the first morning is still to come.
		out.append("the crab, or whose home it is: %s %s" % [a.crab, b.crab])
	for i in a.events.size():
		# A date that was still to come is brought back to now, and never put later.
		if a.events[i].id != b.events[i].id or a.events[i].type != b.events[i].type or b.events[i].t > a.events[i].t or b.events[i].t < minf(a.events[i].t, b.last_seen_utc - 60.0): out.append("event %s" % a.events[i])
	if a.has("wardrobe"):
		_same_list(a.wardrobe.items, b.wardrobe.items, func(i: Dictionary) -> String: return "%d %s %s %s %s %s" % [i.uid, i.id, i.dye, i.at, i.line_uid, i.peg], "clothes", out)
	if a.has("kitchen"):
		for part: String in ["dishes", "recipes_utc"]:
			if str(a.kitchen[part]) != str(b.kitchen[part]): out.append("kitchen %s: %s %s" % [part, a.kitchen[part], b.kitchen[part]])
	if a.has("crabs"):
		_same_list(a.crabs.mine, b.crabs.mine, func(c: Dictionary) -> String: return "%d %s %s %s %s %s %s %s" % [c.uid, c.kind, c.glaze, c.name, c.age, c.shell, c.out, c.met_at], "small crab", out)
		if str(a.crabs.book) != str(b.crabs.book): out.append("the book of crabs changed")
		for part: String in ["meetings", "walking_uid", "nook_given", "shells_found", "since"]:
			if str(a.crabs.get(part)) != str(b.crabs.get(part)): out.append("crabs %s: %s %s" % [part, a.crabs.get(part), b.crabs.get(part)])
	if a.has("tides"):
		for part: String in ["seen_utc", "last_utc", "times", "letters"]:
			if str(a.tides[part]) != str(b.tides[part]): out.append("tides %s" % part)
	if a.has("tales") and a.tales.sock != b.tales.sock: out.append("sock")
	for part: String in ["options", "postcards"]:
		if a.has(part) and str(a[part]) != str(b.get(part)): out.append("%s: %s %s" % [part, a[part], b.get(part)])
	_same(a.get("friends"), b.get("friends"), "friends", out)
	for n: String in a.get("rooms", {}):
		var room: Dictionary = b.get("rooms", {}).get(n, {"items": [], "plants": []})
		_same_list(a.rooms[n].items, room.items, func(i: Dictionary) -> String: return "%d %s %s %d %s" % [i.uid, i.id, i.tile, i.turn, _worn(i)], "in room " + n, out)
		_same_list(a.rooms[n].plants, room.plants, func(i: Dictionary) -> String: return "%d %s %s" % [i.uid, i.id, i.tile], "plant in room " + n, out)
	if a.has("rooms"):
		_same_list(a.home.items, b.home.items, func(i: Dictionary) -> String: return "%d %s %s" % [i.uid, _worn(i), i.get("room")], "colour or room", out, [" <null> "])
	for c: String in a.get("cups_utc", {}):
		if str(a.cups_utc[c]) != str(b.get("cups_utc", {}).get(c)): out.append("cup %s: %s %s" % [c, a.cups_utc[c], b.get("cups_utc", {}).get(c)])
	if a.has("bond") and (int(b.bond.days) < int(a.bond.days) or int(b.bond["sum"]) < int(a.bond["sum"])): out.append("closeness %s %s" % [a.bond, b.bond])
	for k: String in a.get("wildlife", {}).get("kinds", {}):
		for v: String in a.wildlife.kinds[k]:
			if int(b.wildlife.kinds.get(k, {}).get(v, 0)) < int(a.wildlife.kinds[k][v]): out.append("animal kind %s %s" % [k, v])
	for part: String in ["neighbours", "revive", "paintings", "colours", "patterns_utc", "wildlife", "sayings", "quiet"]:
		_gone(a.get(part), b.get(part), part, out)
	for part: String in ["asked", "done", "told"]:
		_gone(a.get("favours", {}).get(part), b.get("favours", {}).get(part), "favours." + part, out)
	for part: String in ["about", "rode", "said"]:
		_gone(a.get("folk", {}).get(part), b.get("folk", {}).get(part), "folk." + part, out)
	_gone(a.get("links", {}).get("found"), b.get("links", {}).get("found"), "links.found", out)
	if a.has("kin"):
		_same_list(a.kin.mine, b.kin.mine, func(k: Dictionary) -> String: return "%d %s %s %s" % [k.uid, k.get("id"), k.name, k.came_utc], "animal at home", out, [" "])
	return out


## Whatever is in `was` is there just as it was, at every depth. Only a part that wasn't there may have come. Tracks are
## swept away after three days, and `sent` says which note is still to go.
static func _same(was: Variant, now: Variant, where: String, out: PackedStringArray) -> void:
	if was is Dictionary and now is Dictionary:
		for key: String in was:
			if key in ["prints", "sent"]:
				continue
			_same(was[key], now.get(key), "%s.%s" % [where, key], out)
	elif was is Array and now is Array and was.size() == now.size():
		for i: int in was.size():
			_same(was[i], now[i], "%s.%d" % [where, i], out)
	elif was != null and str(was) != str(now):
		out.append("%s: %s became %s" % [where, was, now])


## Whatever is in `was` must still be there, at every depth. More may have come, and what is there may have moved on.
static func _gone(was: Variant, now: Variant, where: String, out: PackedStringArray) -> void:
	if was is Dictionary:
		for key: String in was:
			if not now is Dictionary or not now.has(key):
				out.append("%s.%s is gone" % [where, key])
			else:
				_gone(was[key], now[key], "%s.%s" % [where, key], out)
	elif was is Array and (not now is Array or now.size() < was.size()):
		out.append("%s is shorter" % where)
