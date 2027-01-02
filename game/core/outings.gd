class_name Outings
extends RefCounted
## Everything somebody can go and do with a friend, chosen from one list: data/outings.json. This has the rules and what is
## kept with the home. Asking a friend, going there together and waiting for each other is friends/outing.gd. What happens
## there belongs to the outing's own file.
##
## A new outing is four things, and nothing else in the game has to know of it:
##   1. A line in data/outings.json.
##   2. A file in play/pastimes, a Pastime, or a RoomPastime if it has a place of its own. Its name goes in Pastimes.ALL and
##      AT_A_FRIENDS, and in Alongside.SHARED (in ASHORE too if it is down at a beach). In it:
##        can_go()     "" or the words for why it can't be gone to at all, such as no boat yet
##        may_join()   whether somebody standing at `at` can begin or join now
##        go_to()      walks them to it and begins. The same for the first who comes and the fourth, and for host and guest
##        join(id)     the same for somebody who comes late. Only if there is a better way than go_to()
##        to_see()     a point on it in the world, or INF
##        joined(), left_by(), heard(), beside()    the friends who are at it: see pastime.gd, kayak.gd and cafe.gd
##      Whoever is there first waits at a beginning that is pleasant to wait at (a seat, a basket). If it has to start for
##      everybody at once, it asks game.together.outing.still_coming(ID) first: ids of friends who are on their way. While
##      that isn't empty, next_step() is {"say": "Waiting for NAME"}, and also() may set off without them.
##   3. Outings.did(sim, ID, now, friends) when it has gone well, once. Keepsakes are its own affair, in its own part of the
##      home: Calm.part(sim, ID).
##   4. Its verb under "alongside" in data/friends.json, for whoever sees a friend at it: "Come into the café too".
## Each phone draws its own copy of the place and puts friends' bodies where they are in it, so nothing has to be the same to
## the millimetre. Nobody is ever moved by somebody else's phone, and everybody can leave at any time.
## It works alone as well. Nothing keeps a score, and nothing is lost by staying away.
## Kept in Calm.part(sim, "outings"): {ID: {n, with, utc}}: how often, whom with the last time (ids of ours), and when.
## And {pages: [{id, utc, with: [names], saw: [animals], pics: [pictures], seeds: [plants]}]}, for the book (ui/outing_page.gd): leave_page().

const PAGES := 24  ## The oldest goes first.

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/outings.json"))


static func all() -> Array:
	return data.outings


static func about(id: String) -> Dictionary:
	for one: Dictionary in data.outings:
		if one.id == id:
			return one
	return {}


static func part_of(id: String) -> String:
	var one := about(id)
	return one.get("part", id)


## Whether it is on the list yet. Before that it isn't named anywhere.
static func is_open(sim: Sim, id: String) -> bool:
	var one := about(id)
	if one.is_empty():
		return false
	if one.has("after"):
		return Deeds.met(sim, one.after)
	return one.at == "home" or Deeds.met(sim, [{"been": one.at}])


static func open_ones(sim: Sim) -> Array:
	return all().filter(func(one: Dictionary) -> bool: return is_open(sim, one.id))


static func times(sim: Sim, id: String) -> int:
	var kept: Variant = Calm.part(sim, "outings").get(id)
	var n: Variant = kept.get("n") if kept is Dictionary else null
	return maxi(int(n), 0) if Friends.is_number(n) else 0


static func pages(sim: Sim) -> Array:
	var all: Variant = Calm.part(sim, "outings").get("pages")
	return all.filter(func(p: Variant) -> bool: return p is Dictionary and Friends.is_number(p.get("utc")) and p.get("id") is String and not about(p.id).is_empty()) if all is Array else []


## A page of it for the book. `with` are names, as the player knows them.
static func leave_page(sim: Sim, id: String, now: float, with: Array, saw: Array, pics: Array, seeds: Array = []) -> void:
	var all := pages(sim)
	all.append({"id": id, "utc": now, "with": with, "saw": saw, "pics": pics, "seeds": seeds})
	Calm.part(sim, "outings").pages = all.slice(-PAGES)
	sim.dirty = true


static func did(sim: Sim, id: String, now: float, with: Array = []) -> void:
	if about(id).is_empty():
		return
	Calm.part(sim, "outings")[id] = {"n": mini(times(sim, id) + 1, 9999), "with": with.slice(0, 3), "utc": now}
	sim.dirty = true
