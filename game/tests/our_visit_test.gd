extends "res://tests/together_test.gd"
## The visit of together_test.gd once more, by way of our own server and not Game Center. The phones have the game's own link
## (friends/apple.gd with friends/our_link.gd), and the lines between them are real ones, on this computer.
##   scripts/test.py our_visit
## Against a real server that runs here, at the speed of a real evening:
##   OUR_SERVER=http://127.0.0.1:8788 godot --headless --path game -s res://tests/our_visit_test.gd

const SETTING := "shellbound/friends_server"
const NOBODY := "http://127.0.0.1:9"  ## Where no server answers.

var server: OurServer
var address := OS.get_environment("OUR_SERVER")


## What together_test asks of its pretend Game Center, done to real lines.
class Lines extends Wire:
	var hurries := true

	func link(who: String) -> OurLink:
		return links[who].side.ours

	func are_together(one: String, other: String) -> bool:
		return link(one)._there.has(links[other].id()) and link(other)._there.has(links[one].id())

	func drop(who: String) -> void:
		if link(who)._line:
			link(who)._line.close(-1)

	## A second of the game is a second for the lines, too.
	func _process(dt: float) -> void:
		if hurries:
			OurLink.ahead += dt


## A phone with the game's own link. The server's IDs are long numbers, and together_test knows people by their names, so
## they are swapped here, and nothing else is.
class Ours extends Pretend:
	var side: Apple
	var game: Node:
		get: return get_parent().game
	var address := ""

	func _init() -> void:
		side = Apple.new()
		address = side.ours.address
		add_child(side)
		side.happened.connect(_named)

	func _named(e: Dictionary) -> void:
		for other: String in wire.links:
			for key: String in ["id", "from"]:
				if e.get(key) == wire.links[other].id():
					e[key] = other
		happened.emit(e)

	func key() -> String:
		PlayerId.ensure(game.sim)
		return game.sim.state.player_id.key

	func id() -> String:
		return OurLink.seen(key())

	func ask(what: String, with := {}) -> bool:
		asked.append(what)
		if what == "send" and with.to != "":
			with = with.merged({"to": wire.links[with.to].id()}, true)
		side.ours.address = NOBODY if wire.cut.has(who) else address
		return side.ask(what, with) or what == "share"


func _initialize() -> void:
	if address == "":
		server = OurServer.new()
		root.add_child(server)
		address = server.address()
	ProjectSettings.set_setting(SETTING, address)
	wire = Lines.new()
	wire.hurries = server != null
	await set_up(["ann", "ben", "cat"])
	if server == null:
		Engine.time_scale = 1.0
	await play([meet, nothing_private, walk_about, gifts, beach, line_goes, line_stays_gone, notes, goodnight, closed] if server else \
			[meet, walk_about, words, gifts, water, hands, houses, beach, line_goes, line_stays_gone, notes, goodnight, closed])
	finish("Our visit test")


func new_apple() -> Pretend:
	return Ours.new()


func nothing_private() -> void:
	if server == null:
		return
	check(server.said.size() > 10, "it went by way of our server")
	var all := "\n".join(server.said)
	for one in server.asked:
		all += "\n" + one.path
	for secret: String in ["Secret", "Private", "id-ann", "id-ben"] + phones.values().map(func(p: Phone) -> String: return p.apple.key()):
		check(secret not in all, "nobody hears " + secret.left(8))
	check(phones.ann.main.together.door.code not in server.asked.map(func(a: Dictionary) -> String: return str(a)).reduce(func(a: String, b: String) -> String: return a + b), "and the code is in no request")


## A short break. Everybody stays where they are.
func line_goes() -> void:
	for who: String in ["cat", "ann"]:
		await wait(12.0)
		await out_of_reach(who, func() -> void: pass)
		check(phones.cat.main.mode == phones.cat.main.Mode.VISITING and phones.ben.main.mode == phones.ben.main.Mode.VISITING, "nobody has left after %s was out of reach" % who)


func line_stays_gone() -> void:
	wire.cut["cat"] = true
	phones.cat.apple.side.ours.address = NOBODY
	wire.drop("cat")
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.HOME, "Cat is back at her own home", Party.HOLD + 10.0)
	wire.cut.clear()
	await until(func() -> bool: return not company("ann").people.has("cat") and company("ann").people.size() == 1, "Ann sees her gone")
	await friends_page("cat")
	await press("cat", "Visit a friend")
	await press("cat", "Go")
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.VISITING and company("ann").people.size() == 2, "she comes back with the same code", 40.0)


## Left and found by the phones as they are, beside a visit that goes on.
func notes() -> void:
	var by := func(who: String) -> Letters: return phones[who].main.together.neighbours.letters
	for who: String in phones:
		if by.call(who).apple == null:  # Visits at any time are off in this test.
			by.call(who).attach(phones[who].apple)
	var text := JSON.stringify({"garden": "ünï ".repeat(5000)})
	check(await by.call("ann").write("home-TEST", text) == {"done": true}, "Ann leaves a copy")
	var found: Dictionary = await by.call("ben").read("home-TEST")
	check(found.get("text") == text and found.get("saved", 0.0) > 1.0e9, "Ben finds it whole")
	check(await by.call("ben").write("home-TEST", "his") == {"taken": true}, "and can't write over it")
	check(await by.call("ann").ring("bell-TEST", "somebody", 3) == {"done": true}, "a bell rings")
	check(await by.call("ann").remove("home-TEST") == {"done": true}, "Ann takes it back")
	check((await by.call("ben").read("home-TEST")).get("found") == false, "and it is gone")


func closed() -> void:
	await wait(5.0)
	if server:
		check(server.people().is_empty(), "nobody is left on the line")
	for who: String in phones:
		check(wire.link(who)._line == null, who + " has hung up")
