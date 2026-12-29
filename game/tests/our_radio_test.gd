extends "res://tests/radio_test.gd"
## The radio of radio_test.gd once more, by way of our own server: invitations, copies of homes, what lies at a friend's door
## and calls all go over real lines to it. Only the locks are still pretend ones.
##   scripts/test.py our_radio
## Against a real server that runs here: OUR_SERVER=http://127.0.0.1:8788, as in our_visit_test.gd

const SETTING := "shellbound/friends_server"

var server: OurServer
var address := OS.get_environment("OUR_SERVER")


class Ours extends PretendCloud.Cloud:
	var ours := OurPhone.new(self)

	func _init() -> void:
		add_child(ours)

	func ask(what: String, with := {}) -> bool:
		if what in ["new_lock", "lock", "unlock"] and ours.craft(what, with):
			return true
		if what in OurLink.DOES:
			asked.append(what)
			return ours.ask(what, with)
		return super(what, with)


func _initialize() -> void:
	if address == "":
		server = OurServer.new()
		root.add_child(server)
		address = server.address()
	ProjectSettings.set_setting(SETTING, address)
	wire = OurPhone.Lines.new()
	wire.hurries = server != null
	Visits.switched_on = true
	Chat.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	if server == null:
		Engine.time_scale = 1.0
	await play([friends_first, turning_it_on, he_answers, over_to_hers, she_hangs_up, leaving, he_reads, same_thought, line_lost, by_our_server])
	await finish("Our radio test")


func new_apple() -> Pretend:
	var phone := Ours.new()
	phone.shelf = shelf
	return phone


func line_lost() -> void:
	wire.cut["ben"] = true
	wire.drop("ben")
	await super()


func by_our_server() -> void:
	check(shelf.records.is_empty(), "nothing went to iCloud")
	if server:
		check(server.notes.size() >= 4, "it all went to our server: %d notes" % server.notes.size())
		for note: Dictionary in server.notes.values():
			for secret: String in ["figs", "RmlncyBhcmU", "Secret", "Private"]:
				check(secret not in note.text, "nobody can read \"%s\" there" % secret)


func turn_on(who: String) -> void:
	await super(who)
	phones[who].sim.state.friends.served = true  # Asked in our_mixed_test.gd.


func finish(what: String) -> void:
	if server == null:
		await OurPhone.forget_all(wire)
	super(what)
