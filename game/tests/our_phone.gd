class_name OurPhone
extends Node
## The game's own link to our server, as a test's pretend phone carries it. The server's IDs are long numbers, and the tests
## know people by their names, so those are swapped here on the way in and out, and nothing else is.

const NOBODY := "http://127.0.0.1:9"  ## Where no server answers.

var side := Apple.new()
var phone: Node  ## Where a test looks for what the phone was asked and tells: its `happened` and `wire`.
var game: Node:
	get: return phone.get_parent().game
var _address := ""
static var locks: OurPhone  ## In the finished Android app (on_phone.gd) this one has the phone's real locks, and makes them for everybody.


func _init(of: Node) -> void:
	phone = of
	_address = side.ours.address
	add_child(side)
	side.happened.connect(_named)
	if side._link and is_instance_valid(locks):
		side._link = null  # What Android has to say is collected once.
	elif side._link:
		locks = self


## False where there are no real ones.
func craft(what: String, with: Dictionary) -> bool:
	return is_instance_valid(locks) and locks.side.ask(what, with.merged({"id": "%s:%s" % [phone.who, with.get("id", "")]}, true))


func _named(e: Dictionary) -> void:
	if e.get("e") == "crafted":
		var whose: PackedStringArray = str(e.id).split(":", true, 1)
		phone.wire.links[whose[0]].happened.emit(e.merged({"id": whose[1]}, true))
		return
	for other: String in phone.wire.links:
		for key: String in ["id", "from"]:
			if e.get(key) == phone.wire.links[other].ours.id():
				e[key] = other
	phone.happened.emit(e)


func key() -> String:
	PlayerId.ensure(game.sim)
	return game.sim.state.player_id.key


func id() -> String:
	return OurLink.seen(key())


func ask(what: String, with: Dictionary) -> bool:
	if what == "send" and with.to != "":
		with = with.merged({"to": phone.wire.links[with.to].ours.id()}, true)
	if what == "share":  # The phone's own sheet would lie over the game.
		return false
	cut(phone.wire.cut.has(phone.who))
	return side.ask(what, with)


## There is no signal here.
func cut(on: bool) -> void:
	side.ours.address = NOBODY if on else _address


## A real server keeps nothing of a test.
static func forget_all(wire: Node) -> void:
	for who: String in wire.links:
		var ours: OurPhone = wire.links[who].ours
		var request := HTTPRequest.new()
		wire.add_child(request)
		request.request(ours._address + "/v1/mine", ["Authorization: Key " + ours.key()], HTTPClient.METHOD_DELETE)
		var said: Array = await request.request_completed
		print("The server forgets %s: %d" % [who, said[1]])


## Swaps what the tests ask of their pretend Game Center for the same, done to real lines.
class Lines extends "res://tests/together_test.gd".Wire:
	var hurries := true  ## A second of the game is a second for the lines, too.

	func link(who: String) -> OurLink:
		return links[who].ours.side.ours

	func are_together(one: String, other: String) -> bool:
		return link(one)._there.has(links[other].ours.id()) and link(other)._there.has(links[one].ours.id())

	func drop(who: String) -> void:
		links[who].ours.cut(cut.has(who))
		if link(who)._line:
			link(who)._line.close(-1)

	func _process(dt: float) -> void:
		if hurries:
			OurLink.ahead += dt
