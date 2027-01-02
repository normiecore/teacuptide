extends RefCounted
## Stands in for native/apple_link/lock.m. It keeps nothing secret: it only answers the way the real one does.


static func new_lock() -> Dictionary:
	var open := Marshalls.raw_to_base64(Crypto.new().generate_random_bytes(97))
	return {"open": open, "shut": _shut(open)}


static func _shut(open: String) -> String:
	return Marshalls.raw_to_base64((open.sha256_buffer() + ("2" + open).sha256_buffer() + PackedByteArray([4])))


static func craft(what: String, with: Dictionary) -> Dictionary:
	match what:
		"new_lock":
			return new_lock()
		"lock":
			return {"text": "for %s:%s" % [with.shut.left(20), Marshalls.utf8_to_base64(with.text)]} if with.shut.length() == 88 else {}
		"unlock":
			var start := "for %s:" % _shut(with.open).left(20)
			return {"text": Marshalls.base64_to_utf8(with.text.trim_prefix(start))} if with.text.begins_with(start) else {}
	return {}


## What Apple's side says to one of the three.
static func answer(what: String, with: Dictionary) -> Dictionary:
	var out := craft(what, with)
	return out.merged({"e": "crafted", "id": with.id, "ok": not out.is_empty()})


## Every key is at the gate, locked for whoever it is for.
static func lock_keys(sim: Sim) -> void:
	for pal: Dictionary in Visits.without_key(sim):
		Visits.locked(sim, pal, sim.state.friends.away.key, craft("lock", {"shut": pal.shut, "text": sim.state.friends.away.key}).text)


## What somebody finds at a gate that is for them, or "".
static func unlock(sim: Sim, gate: Dictionary) -> String:
	return craft("unlock", {"open": sim.state.friends.away.lock.get("open", ""), "text": gate.yes}).get("text", "")


## A note by a door as whoever lives there reads it. One that is locked for `sim` is unlocked, "" if it is for somebody else.
static func as_read(sim: Sim, text: String) -> String:
	var locked := Visits.locked_in(text)
	return str(craft("unlock", {"open": Visits.of(sim).lock.get("open", ""), "text": locked}).get("text", "")) if locked != "" else text
