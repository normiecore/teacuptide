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


func _init(of: Node) -> void:
	phone = of
	_address = side.ours.address
	add_child(side)
	side.happened.connect(_named)


func _named(e: Dictionary) -> void:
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
	cut(phone.wire.cut.has(phone.who))
	return side.ask(what, with)


## There is no signal here.
func cut(on: bool) -> void:
	side.ours.address = NOBODY if on else _address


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
