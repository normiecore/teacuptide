class_name PlayerId
extends RefCounted
## Every player has an ID of their own that belongs to no other company's account. The player never sees it, and nothing
## sends it anywhere. It is in the home, so it goes along to a new phone with it, and into a new home begun on this one.
## Homes with the same one share their friends: core/along.gd.
##
## Saved in state.player_id as {key}: 64 letters by chance. The key is the secret half and must never be shown or sent to
## another player. The ID is worked out from it, and there is no way back. So whoever has the key can show that an ID is
## theirs, and whoever has seen only the ID can't. A home that is given away as a file takes its key along.
##
## The way it is worked out can never change: every ID would.

const PART := "player_id"
const KEY_BYTES := 32
const LONG := 32  ## Letters in an ID.


static func ensure(sim: Sim) -> void:
	if not _is_key(_key(sim.state)):
		sim.state[PART] = {"key": _new_key(sim.state)}
		sim.dirty = true


## The ID, which others may know one day.
static func of(sim: Sim) -> String:
	ensure(sim)
	return id_for(_key(sim.state))


static func id_for(key: String) -> String:
	return ("player id " + key).sha256_text().left(LONG)


## A home begun after another is the same player's.
static func same_player(from: Dictionary, to: Dictionary) -> void:
	if _is_key(_key(from)):
		to[PART] = {"key": _key(from)}


## The same for a home that is opened on this phone, unless it has an ID or will come by its own.
static func lend(from: Dictionary, to: Dictionary) -> void:
	if not _is_key(_key(to)) and _lock(to) == "":
		same_player(from, to)


## Whether two homes are the same player's. One from before there were keys comes to its own in the same way each time.
static func is_one(a: Dictionary, b: Dictionary) -> bool:
	var keys := [a, b].map(func(s: Dictionary) -> Variant: return _key(s) if _is_key(_key(s)) else _new_key(s) if _lock(s) != "" else "")
	return keys[0] != "" and keys[0] == keys[1]


static func mend(state: Dictionary, said: PackedStringArray) -> void:
	if state.has(PART) and not _is_key(_key(state)):
		said.append(PART)
		state.erase(PART)


## A home that friends visit may be on two phones, and both must come to the same key without asking each other. The secret
## half of its lock is on both, and nobody else has it.
static func _new_key(state: Dictionary) -> String:
	var lock := _lock(state)
	return ("player key " + lock).sha256_text() if lock != "" else Crypto.new().generate_random_bytes(KEY_BYTES).hex_encode()


static func _key(state: Dictionary) -> Variant:
	var part: Variant = state.get(PART)
	return part.get("key") if part is Dictionary else null


static func _is_key(key: Variant) -> bool:
	return key is String and key.length() == KEY_BYTES * 2 and key.is_valid_hex_number() and key == key.to_lower()


static func _lock(state: Dictionary) -> String:
	var at: Variant = state
	for step: String in ["friends", "away", "lock", "open"]:
		at = at.get(step) if at is Dictionary else null
	return at if at is String else ""
