class_name Together
extends Node
## Friends at home: opening the home, going to somebody else's, and what people do there together. The host's phone holds
## the home and decides. A guest's phone asks and shows. Switched off for players until `shellbound/friends` is on.
##   core/friends.gd   what may be said, given and built, and what is kept
##   party.gd          who is here, and getting words across
##   door.gd           Apple
##   company.gd        the other people, as they are seen
##   away.gd           the friend's home, while the player is a guest
##   sixteen.gd        friends are for 16 and over, by what the phone says
##   neighbours.gd     friends who are away, and letters.gd, which carries what they leave
##   meeting.gd        friends who find each other by themselves when both are playing, once visits are on
##   radio.gd          writing to each other from home to home, and what is left for later
##   mirror.gd         keeping the guests' copies the same as the home
##   visit_part.gd     one thing to do together, each in its own file: see `parts`
##
## What the phones tell each other through Party.tell: hi (I have your home up, tell me the rest), stance, gesture, say,
## hand and hands, down (which place I am in, or that I am on the way up or down), water, pet, help (asked of the host), now (what has changed), clock,
## inside (what is in a room of a house. See Mirror.room_changes),
## note (there is something by your door from me), swap (exchanging things in person: see swapping.gd), pals and pal (the small crabs, and where one is going), joy, site and built (building together), pot (who put what in),
## tea, sip and more (tea at the host's table: see tea_together.gd),
## too_new (no such thing in this game, just before the answer to a present).

const SOON := 0.5  ## Seconds between looks at what has changed.
const OFFER_FOR := 25.0  ## Seconds a hand is held out.
const LONG_LOOK := 40.0  ## Seconds of looking for a friend before we say what may be wrong.
const STEP := 3.0  ## Seconds one pair of hands takes over one step.
const BUTTON := 54.0
const BEACH := 100  ## The place of whoever is ashore, on the beach where the host's giant crab is or further in from it.

var game: Node
var door := Door.new()
var party: Party
var company: Company
var away: Away
var neighbours: Neighbours  ## Friends who are away.
var sixteen: Sixteen  ## Whether this phone may use any of it.
var answers: Answers
var showing: Showing
var portrait: Portrait
var settle: Settle
var sewing: Sewing
var touches: Touches
var guests: GuestPages
var swapping: Swapping  ## Exchanging things in person.
var chat: Chat  ## Writing to each other.
var radio := Radio.new(self)  ## The same from one home to another.
var tea: TeaTogether  ## Tea at the host's table.
var shore_folk: ShoreFolk  ## Who is ashore at the host's, for guests down there.
var lent: Lent  ## The host's wheel and workbench in a guest's hands.
var rods: Rods  ## Who else is fishing.
var outing: Outing  ## Asking a friend along to something, and getting there.
var alongside: Alongside  ## Who else is at one of the small quiet things.
var start: SharedStart  ## Beginning something together, wherever it is.
var parts: Array[VisitPart] = []  ## The fifteen above. A touch goes to the first that wants it.
var site := {}  ## What is being built, or {}. See Friends.new_site.
var _site_node: BuildingSite
var _button := Control.new()
var _mirror: Mirror
var _there: Party  ## The visit whose home the player stands in.
var _coming := {}  ## A friend's home that has arrived and is waiting for the player to be free.
var _turning := false
var _stays := false  ## The visit ends, and I stay in the garden.
var _time := 0.0
var _next_look := 0.0
var _next_clock := 0.0
var _next_second := 0.0
var _rides: RopeWays.Ride = null  ## The ride the others have been told of.
var _stood := ""  ## The last stance told, as text.
var _between := false  ## I host, and am on the way up or down my crab.
var _giving := {}  ## Presents on their way: n to {gift, mine, to, why, sent}.
var _seat := {}  ## What the player sits on, and where it stood: {uid, tile, turn, errand, beside}.
var _offers := {}  ## Who holds out a hand, and until when.
var _visitors := {}  ## Host: whose crab is whose. ID to crab.
var _next_meeting := 14.0
var _pals_told := ""
var _about_told := 0
var _owed := {}  ## Host: what was for somebody who had gone before it reached them. They have it when they are back, in this visit or another.
var _owed_at := {}  ## The home that owes it.
var _pot_wait := 0.0
var _pot_shared := false
var _waiting_text := ""  ## Said once the player is back at home.
var _listens := false  ## Invites can arrive.
var _parting: Party  ## The last visit, which can still hear that a present did arrive.
var _parting_names := {}
var _slept_at := 0.0
var _stepped_at := 0.0  ## By the clock on the wall.
var _looking_for := 0.0
var _knocks := []  ## IDs of those who wait to be let in. The host sees what Game Center calls them, and only then.
var _question: Control
var _wait_line: Control
var _home_page: Control  ## The first line on the page of my open home.
var _page_waits := false  ## My home has just opened, and its page comes once nothing else is open.
var _words_wait := ""  ## What Apple's answer means, said once nothing else is open.
var _last_code := ""  ## Of the home whose line went, so that nobody has to type it twice. Never saved.
var _too_new := {}  ## Whose next answer is no, because their game doesn't know the thing.
var pot := SharedPot.new(self)  ## One pot for everybody.
var building := BuildingTogether.new(self)  ## Putting one thing up with many hands.
var giving := Giving.new(self)  ## Presents from one to another.
var pair := HandInHand.new(self)  ## Going through doors hand in hand.
var little := VisitingCrabs.new(self)  ## The small crabs that came along.
var meeting := Meeting.new(self)  ## Finding each other without anybody asking.
var pages := VisitPages.new(self)  ## What there is to choose and read.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	company = Company.new(game)
	add_child(company)
	company.build()
	away = Away.new(game)
	add_child(away)
	sixteen = Sixteen.new(game)
	add_child(sixteen)
	if Friends.on() or Visits.on():
		sixteen.attach(game.backup.apple)
	neighbours = Neighbours.new(game)
	add_child(neighbours)
	neighbours.build()
	answers = Answers.new(self)
	showing = Showing.new(self)
	portrait = Portrait.new(self)
	settle = Settle.new(self)
	sewing = Sewing.new(self)
	touches = Touches.new(self)
	guests = GuestPages.new(self)
	swapping = Swapping.new(self)
	chat = Chat.new(self)
	tea = TeaTogether.new(self)
	shore_folk = ShoreFolk.new(self)
	start = SharedStart.new(self)
	lent = Lent.new(self)
	rods = Rods.new(self)
	alongside = Alongside.new(self)
	outing = Outing.new(self)
	parts = [start, answers, showing, portrait, settle, sewing, touches, guests, swapping, chat, tea, shore_folk, lent, rods, alongside, outing]
	for part in parts:
		add_child(part)
		part.build()
	add_child(radio)
	radio.build()
	_button.size = Vector2.ONE * BUTTON
	_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button.modulate.a = 0.0
	_button.draw.connect(_draw_button)
	game.hud.add_over(_button)
	door.ready_to_host.connect(_open_home)
	door.came.connect(_came)
	door.went.connect(func(id: String, for_good: bool) -> void:
		if radio.takes_news():
			radio.went(id, for_good)
		elif party and for_good:
			party.lost(id, "left" if id == party.host else "dropped")
		elif party:
			party.slip(id))
	door.heard.connect(func(from: String, text: String) -> void:
		if radio.takes_news():
			radio.heard(from, text)
		elif party and door.gate.knows(from):
			party.hear(from, text)
		if _parting:
			_parting.hear(from, text))
	door.asked_over.connect(_asked_over)
	door.trouble.connect(_trouble)
	door.knocked.connect(func(id: String, _name: String) -> void: _knocks.append(id))
	door.gate.is_full = func() -> bool: return radio.is_full() if radio.is_on_call() else others().size() >= Party.MOST - 1
	if Friends.on():
		door.attach(game.backup.apple)


# --- Who is here --------------------------------------------------------------------------------------------------


func hosting() -> bool:
	return party != null and party.hosting


## Whether the player is in one home with the others. Not yet while the kept copy of it is still up.
func is_together() -> bool:
	return hosting() or party != null and away.on() and away.pal.is_empty()


## Whether anybody is really here. A home that is open with nobody in it, or whose guests have all put their phones away or
## lost the line, is the host's own. Whatever needs that asks this, and then `alone_again` as it begins.
func in_company() -> bool:
	return party != null and not (hosting() and others().all(func(id: String) -> bool: return party.is_away(id) or party.has_slipped(id)))


## The host goes where friends can't come along. The places kept for those who are away are let go. Friends who can visit at
## any time stay in the kept copy, and are back once the host is in the garden: see meeting.gd. Returns whether a home
## that was opened by hand has closed by this.
func alone_again() -> bool:
	if not hosting() or in_company():
		return false
	var by_hand := not meeting.is_on()
	goodnight()
	return by_hand


# --- Garden and rooms ---------------------------------------------------------------------------------------------


## Where the player is: 0 for the garden, the number of a room, or BEACH.
func my_place() -> int:
	if game.shore:
		return BEACH
	return away.room_number() if away.on() else game.rooms.number()


## Whether the host's garden goes on by itself, crabs and all: while the host is in it or down on the beach. In a room it rests.
func garden_goes_on() -> bool:
	return my_place() in [0, BEACH]


## Whether somebody is up in the garden, wherever the player is.
func is_in_garden(id: String) -> bool:
	if id == "me":
		return my_place() == 0
	return company.people.has(id) and company.people[id].place == 0 and not company.people[id].between


## Where somebody else is.
func place_of(id: String) -> int:
	return company.people[id].place if company.people.has(id) else 0


## Does something at once with the garden for the home, also while the player is in a room. Nothing in it may wait, or the
## rest of it would find the room again.
func in_garden(f: Callable) -> Variant:
	return away.as_if_out(f) if away.on() else game.rooms.as_if_out(f)


## Host only: the same for any place. game.home is null for a room that isn't up on this phone.
func in_place(n: int, f: Callable) -> Variant:
	return game.rooms.as_if_in(n, f)


## What everybody who is where the player is stands on.
func ground() -> Node3D:
	return game.shore if game.shore else game.here_home()


## Friends who are down on my beach, for whoever is about to leave it.
func ashore_with_me() -> Array:
	return others().filter(func(id: String) -> bool: return place_of(id) == BEACH).map(called)


## Up or down the crab, or through a hill to another beach. Rooms say so themselves.
func _look_where_i_am() -> void:
	if company._ground == ground() or not is_instance_valid(company._ground):
		return
	company.move_to(ground())
	went_place()


## The player has gone through a door, or up or down the crab.
func went_place() -> void:
	if not is_together():
		return
	pair.went()
	_tell_place()
	_tell_hands()
	party.walk(company.tile_of("me"))
	_stood = ""
	for part in parts:
		part.moved_place()


## Whoever I have only come along with is told so.
func _tell_place(id := "") -> void:
	var at := {"on": _between, "in": my_place(), "t": [game.walker.tile.x, game.walker.tile.y]}
	if _between and game.pastimes.now is RoomPastime:
		at.room = true
	if id == "" and pair.going_after in others():
		for each: String in others():
			party.tell("down", at.merged({"after": "you"}) if each == pair.going_after else at, each)
	else:
		party.tell("down", at, id)


func _tell_rooms(id := "") -> void:
	for some: Dictionary in _mirror.room_changes(Rooms.all(game.sim), Rooms.garden(game.sim), id != ""):
		party.tell("inside", some, id)


## Everybody whose phone has said hello.
func others() -> Array:
	return party.people.keys().filter(func(id: String) -> bool: return party.people[id].greeted) if party else []


func _card(id: String) -> Dictionary:
	var card := Friends.tidy_card(party.people[id].me if party and party.people.has(id) else {}, game.sim)
	card.name = Friends.known_name(card.name)
	return card


## What somebody is called here. A second person with the same name is "the other Fern".
func called(id: String) -> String:
	if party == null or not party.people.has(id):
		return "your friend"
	var name := Friends.name_of(_card(id).name)
	var before := [Friends.name_of(party.me.get("name", ""))]
	for other: String in others():
		if other == id:
			break
		before.append(Friends.name_of(_card(other).name))
	return Friends.say("the_other", {"name": name}) if name in before and name != Friends.name_of("") else name


## Whose home the player is at.
func host_name() -> String:
	return neighbours.called(away.pal) if not away.pal.is_empty() else called(party.host)


func _start_name(text: String) -> String:
	return Sayings.capital(text)


func say(what: String, fill := {}, seconds := 4.0) -> void:
	game.hud.say(_start_name(Friends.say(what, fill)), seconds)


func _me() -> Dictionary:
	var worn: Dictionary = game.dressing.seen_on()
	worn.merge(Carry.worn(game.sim))
	var crab := {}
	var out: Array = game.sim.crabs.out()
	var c: Dictionary = game.sim.crabs.companion()
	if c.is_empty() and not out.is_empty():
		c = out[0]
	if not c.is_empty():
		crab = {"kind": c.kind, "age": c.age, "shell": c.shell, "glaze": int(c.glaze), "keeps": c.get("keeps", []), "worn": Wardrobe.on(game.sim, CrabPlay.key(c))}
	return {"name": Friends.shown(game.sim), "worn": worn, "looks": HeadModels.tidy(game.sim.state.get("looks")), "rosy": Kitchen.is_fed(game.sim, game.clock.now()), "crab": crab}


# --- Opening the home, and going out ------------------------------------------------------------------------------


func _new_party() -> void:
	_words_wait = ""  # They were about the last one.
	party = Party.new()
	party.post = door.send
	party.take = func(from: String, gift: Dictionary, with: Dictionary) -> bool:
		var taken := _take(from, gift, with)
		if taken:
			game.save()  # Before the giver hears of it, or it would be nowhere if this phone went out now.
		return taken
	party.me = _me()
	party.home_came.connect(_home_came)
	party.person_came.connect(_person_came)
	party.person_went.connect(_person_went)
	party.person_slipped.connect(func(id: String) -> void:
		if id == party.host and is_together():
			say("slipped", {"host": called(id)}, 6.0))
	party.person_found.connect(func(id: String) -> void:
		if id == party.host and is_together():
			say("back_up", {"name": called(id)}, 3.0))
	party.person_back.connect(func(id: String, after: float) -> void:
		swapping.back(id)
		if is_together() and after > 20.0:
			say("back_up", {"name": called(id)}, 3.0))
	party.person_moved.connect(func(id: String, tile: Vector2i, _jump: bool) -> void: company.walk(id, tile))
	party.person_changed.connect(_person_changed)
	party.person_differs.connect(meeting.guest_differs, CONNECT_DEFERRED)  # Not while the party still reads what they said.
	party.told.connect(_told)
	party.present_answered.connect(_answered)
	party.arrived_after_all.connect(_arrived_after_all.bind(game.sim.state))
	party.met_again.connect(_met_again)
	party.over.connect(_over)
	_stood = ""
	_between = false
	_offers.clear()


## It comes a second time when something was lost on the way.
func _home_came(state: Dictionary) -> void:
	var tidy := Friends.tidy_visit(state, game.content)
	if party and not party.has_meta("met") and not tidy.is_empty():  # Once for each visit, also when their home comes again.
		party.set_meta("met", true)
		game.counts.visit("visit_met")
	if away.on() and _there == party:  # And not still on the way out of another.
		if not tidy.is_empty():
			away.renew(tidy)
			_stood = ""  # The host may have lost sight of us too, so say again where and how we are.
			party.my_tile = Vector2i(-99, 0)
			party.tell("hi")
		return
	_coming = tidy
	if _coming.is_empty():
		party._end("unreadable")


func _open_home() -> void:
	radio.cut()
	game.rooms.out_now()
	stop()
	guests.set_out()  # Before the home goes out to anybody.
	door._cut()  # Now, or the end of the last visit would cut the line of this one.
	begin_at_home()
	_page_waits = true
	_show_what_waits()


## My home is open from now on, to whoever the gate lets in.
func begin_at_home() -> void:
	_new_party()
	party.open_home(Rooms.whole(game.sim))
	_mirror = Mirror.new()
	_mirror.changes(party.home)
	_mirror.room_changes(Rooms.all(game.sim), Rooms.garden(game.sim))
	party.home_goes.connect(func() -> void:
		party.home = Rooms.whole(game.sim)  # Always the garden, wherever the player is.
		_tell_changes())
	company.settle(game.home)
	for part in parts:
		part.began()


## Apple may take its time to answer, and the player has begun something else meanwhile. That is never closed for this.
func _show_what_waits() -> void:
	if not hosting() or not others().is_empty():
		_page_waits = false
	if not _page_waits and _words_wait == "" or not game.hud.may_ask() or game.hud.cloth.open or game.hands.busy() or game.postcards.is_open():
		return
	if _words_wait != "":
		game.hud.say(_words_wait, 6.0)
		_words_wait = ""
	if _page_waits:
		_page_waits = false
		open_page()


## Whether one of these pages is open, by its first line.
func _is_up(line: Control) -> bool:
	return is_instance_valid(line) and game.hud._sheet != null and game.hud._sheet.is_ancestor_of(line)


func _asked_over() -> void:
	radio.cut()
	if hosting():
		goodnight()
	stop()
	_new_party()
	game.hud.say(Friends.say("invited"), 5.0)


func _came(id: String, name: String) -> void:
	if radio.takes_news():
		radio.came(id, name)
		return
	if party == null and meeting.is_calling() and not _turning:  # They are at home, and so am I in a way.
		_new_party()
	if party:  # Without one, we have stopped looking and Apple hasn't heard yet.
		party.met(id, name)


func visit(code: String) -> void:
	radio.cut()
	stop()
	_new_party()
	door.visit(code)
	_looking_for = 0.0
	_wait_page()


func _trouble(what: String) -> void:
	if what == "unheard":
		if _is_up(_home_page):
			open_page()
		else:
			_words_wait = Friends.say("unheard")
		return
	if what != "no_apple" and hosting():
		return  # Nobody has come yet. The home stays open.
	if what != "no_apple" and (party == null or not others().is_empty()):
		return
	if party:
		game.counts.visit({"full": "visit_not_let_in", "no": "visit_not_let_in", "version": "visit_other_version", "not_found": "visit_nobody"}.get(what, "visit_no_line"))
		stop()
	_words_wait = Friends.say({"no_apple": "no_apple", "full": "over_full", "version": "over_version", "no": "over_no"}.get(what, "not_found" if door.code != "" else "invite_lost"))
	if [_wait_line, _home_page, _question].any(_is_up):
		game.hud.close()
	_show_what_waits()


func _person_came(id: String) -> void:
	if hosting():
		if others().size() == 1:
			game.sim.state.friends.hosted = int(game.sim.state.friends.hosted) + 1
			game.sim.dirty = true
		_show_visitor(id)
		say("came", {"name": called(id)})
		game.crabs.tune([4, 7, 12], 0.12, 0.4)
	if is_together():
		_show_person(id)
		_tell_all_to(id)
		for part in parts:
			part.came(id)
	if hosting() and is_same(_owed_at, game.sim.state):
		for owed: Array in _owed.get(id, []):
			_give(id, owed[0], owed[1], false)
		_owed.erase(id)


## Stands them where they are, or near the way in until they have said.
func _show_person(id: String) -> void:
	company.add(id, _card(id), party.people[id].tile)


func _person_changed(id: String) -> void:
	company.dress(id, _card(id))
	if hosting():
		_show_visitor(id)


func _person_went(id: String, why: String) -> void:
	_offers.erase(id)
	_visitors.erase(id)
	var name := "" if party == null else str(_last_names.get(id, "your friend"))
	company.remove(id)
	for part in parts:
		part.went(id)
	if party and not party.is_over() and is_together() and why != "again":  # They are at the door already.
		say("went" if why == "left" else "dropped", {"name": name})


var _last_names := {}  ## What each was called, for when they have gone.
var _names_of := {}  ## And the ids of their names.


## The visit has ended from the other side.
func _over(why: String) -> void:
	if not away.pal.is_empty():  # We never got as far as seeing each other.
		_end_party()
		if why == "version":
			meeting.host_differs()
		return
	if meeting.can_stay(why):
		_stay()
		if why == "version":  # They brought their game up to date while I was there.
			meeting.host_differs()
		return
	if why == "dropped":
		game.counts.visit("visit_line_lost")
	var host := str(_last_names.get(party.host, "your friend"))
	_last_code = door.gate.code if why == "dropped" else ""
	why = "left" if why == "sent" else why
	var text := Friends.say("over_" + why if why in ["left", "dropped", "full", "version", "unreadable"] else "over_dropped", {"host": host})
	stop(_start_name(text))


## Whether the player is still in the friend's garden once this visit has ended.
func is_staying() -> bool:
	return _stays or not away.pal.is_empty()


## The friend has gone, but their home is still a home to look round in.
func _stay() -> void:
	var name := str(_last_names.get(party.host, "your friend"))
	_stays = true
	_end_party()
	_stays = false
	company.clear()
	meeting.stay()
	say("host_out", {"host": name}, 6.0)


## The host ends the visit.
func goodnight() -> void:
	if party:
		_serve_now()
		_giving.clear()  # An answer to these may still come. See _arrived_after_all.
		party.leave()
	stop()


func go_home() -> void:
	if not away.pal.is_empty():
		_end_party()
		neighbours.go_home()
		return
	if party:
		_giving.clear()
		party.leave()
	stop(Friends.say("went_home"))


## Ends whatever is going on. A guest is walked home. Nothing the player has is lost by this.
func stop(text := "") -> void:
	if not away.pal.is_empty():  # At a friend's who is out.
		_end_party()
		if not _turning:
			neighbours.go_home()
		return
	if party == null:
		return
	if not site.is_empty() and not away.on():
		text = Friends.say("build_left")
	_end_party()
	_waiting_text = text
	if away.on() or _turning:
		if not _turning:
			_walk_home()
	else:
		company.clear()
		if text != "":
			game.hud.close()
			game.hud.say(text, 6.0)


## Everything of the visit but where the player stands.
func _end_party() -> void:
	if party == null:
		return
	if not party.is_over():
		party.leave()
	door.leave(Door.SETTLE if party.is_unsettled() else Door.SAY_BYE)
	_parting = party
	party = null
	game.sim.others_ashore = false
	_words_wait = ""
	for part in parts:
		part.ended()
	_mirror = null
	_coming = {}
	_giving.clear()
	_too_new.clear()
	_visitors.clear()
	_offers.clear()
	_parting_names = _last_names.duplicate()
	_last_names.clear()
	_pals_told = ""
	_pot_shared = false
	_pot_wait = 0.0
	_set_site({})
	if is_instance_valid(game.crabs.at_home):
		game.crabs.at_home.went = Callable()


func slept() -> void:
	_slept_at = game.clock.now()
	if party:
		party.go_away()
	radio.slept()
	guests.slept()


func woke() -> void:
	neighbours.woke()
	door.woke()
	if party:
		party.woke(game.clock.now() - _slept_at if _slept_at > 0.0 else 0.0)
	radio.woke(game.clock.now() - _slept_at if _slept_at > 0.0 else 0.0)
	_slept_at = 0.0
	_stepped_at = game.clock.now()  # That is dealt with, and `in_front` comes next.


## A call or another app was over the game. The iPhone lets it stand still then without a word of it being put away, so the
## others may have let go all the same.
func in_front() -> void:
	var still: float = game.clock.now() - _stepped_at
	if _slept_at == 0.0 and _stepped_at > 0.0 and still > Party.NAP:
		neighbours.woke()
		door.woke()
		if party:
			party.woke(still)
		radio.woke(still)


## Out of the player's own home and into a friend's, once whatever they were doing is put down.
func _go_over() -> void:
	var state := _coming  # What changes there meanwhile goes into it. See _told.
	var to := party
	var here: int = game.homes
	put_down()
	await game._turn_page(func() -> void:
		if party != to:
			return
		away.open(state if _coming.is_empty() else _coming)
		_coming = {}
		_there = to
		company.settle(away.home)
		for id: String in others():
			_show_person(id))
	_turning = false
	if party != to:  # They said goodnight while the page was turning, or somebody else has asked us over.
		if here == game.homes:
			_walk_home()
		return
	game.set_mode(game.Mode.VISITING)
	game.sim.state.friends.visits = int(game.sim.state.friends.visits) + 1
	game.sim.dirty = true
	_stood = ""
	party.my_tile = Vector2i(-99, 0)
	party.tell("hi")
	for part in parts:
		part.began()
	say("home_of", {"host": called(party.host)}, 5.0)


## The friend whose copy we are in is at home. What stood here as they last left it is now as it is.
func _join() -> void:
	var state := _coming
	var to := party
	_coming = {}
	_there = to
	await meeting.join(state)
	if party != to or not is_together():
		if away.on() and away.pal.is_empty():  # We were sent home, or asked over elsewhere, while the page was turning.
			_walk_home()
		return
	company.settle(away.home)
	for id: String in others():
		_show_person(id)
	_stood = ""
	party.my_tile = Vector2i(-99, 0)
	party.tell("hi")
	for part in parts:
		part.began()
	neighbours.tell_soon()
	ask_host("note")  # What I left may have come to their door just after they looked.
	game.crabs.tune([4, 7, 12], 0.12, 0.4)
	say("host_home", {"name": called(party.host)}, 5.0)


## Somebody who had lost us from sight has found us. No hands are held any more. Party tells them the rest.
func _met_again(id: String) -> void:
	if is_together() and company.partner("me") == id:
		_let_go()


## Whatever the player was doing at home is put away before going out.
func put_down() -> void:
	game.rooms.out_now()
	_turning = true
	game.hands.cancel()
	game.crabs.cancel()
	game.travel.leave()
	game.ashore.leave_now()
	game.postcards.close()
	game.hud.close()
	game.hud.hush()
	game.hud.set_goal("")
	game.save()
	game.set_mode(game.Mode.MOVING)


func _walk_home() -> void:
	_turning = true
	guests.over_there()
	var here: int = game.homes
	game.hud.close()
	if away.on():
		game.pastimes.leave()
	game.set_mode(game.Mode.MOVING)
	await game._turn_page(func() -> void:
		if here != game.homes:  # Another home was opened on this phone, and it has begun by itself.
			return
		company.clear()
		away.close()
		game._come_back(game.clock.now())
		game.set_mode(game.Mode.MOVING))
	_turning = false
	if here != game.homes:
		return
	game.set_mode(game.Mode.HOME)
	if _waiting_text != "":
		game.hud.say(_waiting_text, 6.0)


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_time += dt
	_stepped_at = game.clock.now()
	door.step(dt, meeting.is_calling() or radio.is_lost() or party != null and not party.hosting and not party.is_over() and (party.host == "" or party.has_slipped(party.host)))
	meeting.step(dt)
	radio.step(dt)
	pot.step()
	_show_button(dt)
	neighbours.step(dt)
	sixteen.step(dt)
	if not _listens and Friends.on() and Sixteen.may() and game.mode == game.Mode.HOME and Friends.shown(game.sim) != "":
		_listens = true
		door.listen()
	_show_what_waits()
	giving.step()
	if party == null:
		Friends.bring_all_back(game.sim)
		return
	party.step(dt)
	if party == null:
		return
	if not _coming.is_empty() and not _turning and not away.on() and game.mode in [game.Mode.HOME, game.Mode.PROW, game.Mode.LOOKING, game.Mode.SHORE] and not game.travel.busy:
		_go_over()
	elif not _coming.is_empty() and meeting.can_join():
		_join()
	for id: String in others():
		_last_names[id] = called(id)
		_names_of[id] = _card(id).name
	company.step(dt)
	_answer_door()
	_keep_looking(dt)
	if not is_together() or _turning:
		return
	_look_where_i_am()
	_tell_of_me()
	pair.step(dt)
	_follow()
	_next_second -= dt
	if _next_second <= 0.0:
		_next_second = 1.0
		party.change_me(_me())
		_keep_seat()
		_make_room()
	if hosting():
		in_garden(_host.bind(dt))
	for part in parts:
		if party:
			part.step(dt)


## Where I walk, how I sit and what I do with my hands.
func _tell_of_me() -> void:
	var between: bool = hosting() and game.mode == game.Mode.MOVING and game._page_to == 0.0 and not game.rooms.is_turning()  # Not when getting up at another hour.
	between = between or game.pastimes.now is RoomPastime and game.pastimes.now.id not in Alongside.SHARED  # In there nobody else can come along yet.
	if between != _between:
		_between = between
		_tell_place()
	if between:
		return
	var walker: Walker = game.walker
	if walker._roped != _rides:
		_rides = walker._roped
		if _rides != null:
			party.tell("ride", {"by": [[_rides.n, _rides.back]] + _rides.rest, "t": [walker.tile.x, walker.tile.y]})
	var tile := company.tile_of("me")
	if tile != party.my_tile:
		party.walk(tile)
		_stood = ""
	if walker.is_walking() or not walker._hop.is_empty():
		return
	var person: PersonModel = game.person
	var eats: String = game.cooking._eating if game.cooking._bites > 0.0 else ""
	var now := "%s %s %s" % [person.action, eats, tile] if person.action + eats != "" else ""  # Whoever has walked is seen standing.
	if now != _stood:
		_stood = now
		party.tell("stance", _stance())


func _stance() -> Dictionary:
	var person: PersonModel = game.person
	if person.get_parent() != ground():  # In something of their own, such as a boat. They are seen standing where they got in.
		return {"a": ""}
	var p := person.position
	return {"a": person.action, "at": [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)], "r": snappedf(person.rotation.y, 0.01),
		"eat": game.cooking._eating if game.cooking._bites > 0.0 else ""}


## Two people who end up on one tile: the guest steps aside. Everybody steps off a building site, and out from under
## what has been set down where they stand.
func _make_room() -> void:
	if _between or game.mode not in [game.Mode.HOME, game.Mode.VISITING] and (game.mode != game.Mode.SHORE or not hosting()) or game.walker.is_walking() or not game.walker._hop.is_empty() or game.person.action != "" and not _sits_under_something():
		return
	if not company.can_stand(game.walker.tile) and not game.shore or not hosting() and not company.hands.has("me") and company.tiles().has(game.walker.tile):
		var to := company.free_near(game.walker.tile)
		if to != game.walker.tile:
			game.walker.go([to] as Array[Vector2i], false)


## A guest on the ground, where the host has just set something down.
func _sits_under_something() -> bool:
	var walker: Walker = game.walker
	if hosting() or game.shore or game.person.action != "floor" or game.open_at_home(walker.tile) or game.here_sim().item_at(walker.tile).get("id") == "flat_stone":
		return false
	var off: Vector3 = game.person.position - game.here_home().tile_middle(walker.tile)
	return Vector2(off.x, off.z).length() < 0.5  # And not on a seat they got up on from there.


## When two people want the same thing at the same moment, the host has it, or else whoever this puts first. Every phone
## comes to the same answer.
func _goes_before_me(id: String) -> bool:
	return not hosting() and (id == party.host or int(party.people[id].s) < party.my_trip)


# --- What the others say ------------------------------------------------------------------------------------------


## What the host says of the home is about the garden, and what a guest asks is about the place they are in. Either way it is
## dealt with there, wherever the player is.
func _told(id: String, what: String, with: Dictionary) -> void:
	if not is_together() or what in ["down", "stance", "gesture", "say", "hand", "hands", "swap", "ride"]:  # Those are about the people themselves, wherever they are.
		_hear(id, what, with)
	elif hosting():
		var at := place_of(id)
		if at > 0 and at < BEACH and at != my_place() and what in ["water", "touch"] and Rooms.all(game.sim).has(str(at)):
			in_place(at, _hear.bind(id, what, with))
		elif at != my_place():
			in_garden(_hear.bind(id, what, with))
		else:
			_hear(id, what, with)
	elif id == party.host and what in ["now", "pals", "pal", "about", "site", "built", "joy"]:
		in_garden(_hear.bind(id, what, with))
	else:
		_hear(id, what, with)


func _hear(id: String, what: String, with: Dictionary) -> void:
	if not is_together():
		if what == "now" and id == party.host and not _coming.is_empty():  # The home is here, but not up yet.
			Mirror.apply(_coming, Friends.tidy_news(with, game.content))
		return
	if id != party.host and not party.may(id, "asks", 60.0, 10.0):
		return
	for part in parts:
		if part.told(id, what, with):
			return
	match what:
		"hi":
			_tell_all_to(id)
		"stance":
			company.stand(id, with)
		"ride":
			company.ride(id, with)
		"gesture":
			company.gesture(id, str(with.get("id", "")))
			if Friends.is_gesture(str(with.get("id", ""))):
				for part in parts:
					part.moved(id, with.id, str(with.get("with", "")))
		"say":
			var words := Friends.phrase(str(with.get("id", "")))
			company.speak(id, words)
			if words != "" and game.hud.toast_text() == "" and _is_out_of_sight(id):
				game.hud.say(words, 3.0, _start_name(called(id)))
			if words != "":
				for part in parts:
					part.spoke(id, with.id)
		"hand":
			_hand(id, with)
		"hands":
			_hands(id, str(with.get("l", "")))
		"down":
			_down(id, Friends.yes(with.get("on")), clampi(Friends.whole(with.get("in")), 0, BEACH), with)
		"too_new":
			_too_new[id] = true
		"note":
			if hosting() and party.may(id, "note", 3.0, 0.1):
				neighbours.look_at_door()
		"water", "pet", "help":
			if hosting():
				_asked(id, what, with)
		_:
			if id == party.host and away.on():
				_from_host(what, with)


## Somebody is on the way up or down, or has got to another place.
func _down(id: String, between: bool, place: int, with: Dictionary) -> void:
	if not company.people.has(id) or company.people[id].between == between and company.people[id].place == place:
		return
	var was: int = company.people[id].place
	var with_me := pair.holds(id)
	company.goes_to(id, place, between, Friends.tile(with.t) if with.has("t") else company.people[id].goal)
	if hosting() and place == BEACH and place != was:
		shore_folk.tell(id)
	if place != was:
		pair.heard(id, Friends._is(with.get("after"), "you"))
	var guest: Company.Guest = company.people[id]
	if between and place == BEACH and my_place() == BEACH and Friends.yes(with.get("room")):  # They would seem to have vanished.
		say("went_in", {"name": called(id)}, 4.0)
	if between or place == guest.last:  # Where they went is said once they are there.
		return
	was = guest.last
	guest.last = place
	if with_me:  # Hand in hand it is plain enough.
		return
	var key := "came_in" if place > 0 and place < BEACH else "came_out"
	if place != my_place():
		key = "down" if place == BEACH else "went_in" if place > 0 else "back_up" if was == BEACH else "came_out"
	elif place == BEACH:
		key = "came_down"
	elif was == BEACH:
		key = "back_up"
	say(key, {"name": called(id)}, 3.0)
	if place != my_place() and BEACH in [place, was]:
		answers.come_along(id, place)


## What somebody who has just come can't know yet, or may have missed.
func _tell_all_to(id: String) -> void:
	_tell_place(id)  # First, because the rest is about that place.
	party.tell("stance", _stance(), id)
	_tell_hands([id])
	alongside.tell_to(id)
	if hosting():
		_tell_clock()
		_tell_rooms(id)
		party.tell("about", LocalsAway.scene(game), id)
		party.tell("pals", {"list": _pals()}, id)
		tea.tell_to(id)
		start.tell_to(id)
		party.tell("site", _site_for_others(), id)  # Also when there is none, for somebody who missed the end of it.


func _is_out_of_sight(id: String) -> bool:
	if company.people.has(id) and company.people[id].down:
		return true
	var where := company.body(id).global_position + Vector3(0, 1.0, 0)
	return game.view.is_position_behind(where) or not game.hud._root.get_viewport_rect().has_point(game.view.unproject_position(where))


func ask_host(what: String, with := {}) -> void:
	if what == "water" and not away.pal.is_empty():
		neighbours.water(away.sim.by_uid(int(with.uid)))
	elif party:
		party.tell(what, with, party.host)


# --- The host's side ----------------------------------------------------------------------------------------------


func _host(dt: float) -> void:
	game.sim.others_ashore = others().any(func(id: String) -> bool: return place_of(id) == BEACH)
	_next_look -= dt
	if _next_look <= 0.0:
		_next_look = SOON
		_tell_changes()
		_tell_pals()
		_tell_about()
	_next_clock -= dt
	if _next_clock <= 0.0:
		_next_clock = 10.0
		_tell_clock()
	if _pot_wait > 0.0:
		_pot_wait -= dt
		if _pot_wait <= 0.0:
			_cook_together()
	_next_meeting -= dt
	if _next_meeting <= 0.0:
		_next_meeting = randf_range(12.0, 22.0)
		_let_crabs_meet()


func _tell_changes() -> void:
	if _mirror == null:
		return
	for some: Dictionary in _mirror.changes(Rooms.whole(game.sim)):
		party.tell("now", some)
	_tell_rooms()


## Where those who live here are just now, so that everybody sees them in the same place.
func _tell_about() -> void:
	var now := LocalsAway.scene(game)
	if now.hash() != _about_told:
		_about_told = now.hash()
		party.tell("about", now)


func _tell_clock() -> void:
	party.tell("clock", {"now": game.clock.now(), "hour": game.hud.dial.hour})


## A guest would like something done. The rules here say whether it is.
func _asked(id: String, what: String, with: Dictionary) -> void:
	var sim: Sim = game.sim
	var uid := Friends.whole(with.get("uid"), -1)
	match what:
		"water":
			var plant := sim.by_uid(uid)
			if plant.has("stage") and game.content.plants.has(plant.id) and sim.can_care(plant) and sim.care(plant, game.clock.now()):
				if game.home:  # A room nobody has up on this phone.
					game.home.refresh()
					game.home.pop(uid, 0.22)
				guests.did(id, "water")
				if my_place() != BEACH:
					say("watered", {"name": called(id), "plant": game.content.name_of(plant.id).to_lower()}, 3.0)
		"pet":
			var p: SmallCrabs.Pal = game.crabs.at_home.find_pal(uid) if game.crabs.at_home else null
			if p:
				p.joy = maxf(p.joy, 0.8)
				p.squash = 1.0
				p.wait = maxf(p.wait, 2.5)
				party.tell("joy", {"uids": [uid]})
		"help":
			if Friends.yes(with.get("coming")):
				if party.may(id, "coming", 5.0, 0.5):
					_count_in(id)
			elif party.may(id, "help", 3.0, 1.2 / STEP):  # No faster than hands are, give or take a slow line.
				_help(id)


# --- The guest's side ---------------------------------------------------------------------------------------------


func _from_host(what: String, with: Dictionary) -> void:
	match what:
		"inside":
			away.hear_inside(with)
		"now":
			away.change(with)
		"clock":
			if Friends.is_number(with.get("now")) and Friends.is_number(with.get("hour")):
				away.set_clock(Friends.moment(with.now), Friends.number(with.hour))
		"about":
			away.locals.hear(with)
		"pals":
			var list := []
			for c: Variant in with.list.slice(0, 12) if with.get("list") is Array else []:
				var tidy := Friends.tidy_crab(c, away.sim)
				if tidy.is_empty():
					continue
				var tile := Friends.tile(c.get("tile"))
				tidy.uid = Friends.whole(c.get("uid"))
				tidy.tile = [tile.x, tile.y] if game.open_at_home(tile) else [3, 4]
				tidy.on = Friends.whole(c.get("on"), -1)
				tidy.placed = away.pals != null and away.pals.find_pal(tidy.uid) != null
				if str(c.get("by", "")) != "":
					tidy.by = str(c.by).left(24) if Friends.is_said_name(str(c.by)) else "a friend"
				list.append(tidy)
			away.pals_told = list
			away.show_pals()
		"pal":
			var p: SmallCrabs.Pal = away.pals.find_pal(Friends.whole(with.get("u")))
			if p and with.get("n") is Dictionary:
				var next := {"pose": str(with.n.get("pose", "")), "for": clampf(Friends.number(with.n.get("for"), 4.0), 0.0, 60.0), "prop": str(with.n.get("prop", ""))}
				if next.prop not in ["", "beads", "star", "mound", "stone", "drop"] + SmallCrabs.TRY_ON + SmallCrabs.CARRIED.keys():
					next.prop = ""
				if with.n.get("face") is Array and with.n.face.size() == 3 and with.n.face.all(Friends.is_number):
					next.face = Vector3(with.n.face[0], with.n.face[1], with.n.face[2]).clampf(-99.0, 99.0)
				if with.n.has("on"):
					next.on = Friends.whole(with.n.on, -1)
				var to := Friends.tile(with.get("to"))
				p.c.tile = [to.x, to.y]
				p.c.on = int(next.get("on", -1))
				p.c.next = next
				if game.open_at_home(to):
					away.pals.go(p, to, next)
		"joy":
			for uid: Variant in with.uids.slice(0, 12) if with.get("uids") is Array else []:
				var p: SmallCrabs.Pal = away.pals.find_pal(Friends.whole(uid))
				if p:
					p.joy = 1.6 if with.has("meet") else maxf(p.joy, 0.8)
			if with.has("meet"):
				_chirps()
		"site":
			_set_site(Friends.tidy_site(with))
		"built":
			_celebrate(str(with.get("id", "")), Friends.tidy_names(with.get("by")))
		"pot":
			var gift := {"kind": "gift", "id": str(with.get("id", ""))}
			if Friends.can_be_given(game.content, gift):
				say("pot_in", {"name": str(with.name).left(24) if Friends.is_said_name(str(with.get("name", ""))) else "Somebody", "thing": "some " + Friends.thing_name(game.content, gift)}, 3.0)


# --- One pot for everybody ----------------------------------------------------------------------------------------


func fill(cloth: Cloth) -> void:
	for id: String in Kitchen.larder(game.sim):
		var left := Friends.held(game.sim, {"kind": "gift", "id": id})
		if left > 0:
			var gift: String = "ginger" if id == "ginger" else game.content.plants[id].gift
			cloth.things.append({"kind": "food", "id": id, "picture": game.hud.thumbs.get("gift:" + id), "under": "%d picked" % left, "name": _start_name(gift)})


func act(thing: Dictionary) -> void:
	game.hud.cloth.open = false
	var gift := {"kind": "gift", "id": thing.id}
	if party:
		_give(party.host, gift, {"why": "pot"}, true)


# --- Hands --------------------------------------------------------------------------------------------------------


## A touch on somebody. From far off it walks up to them. Close by it holds out a hand, takes theirs or lets go.
func _touch(id: String) -> void:
	if company.hands.get("me", "") == id or company.hands.get(id, "") == "me":
		_let_go(id)
		return
	if _time < float(_offers.get(id, 0.0)):
		_offers.erase(id)
		_walk_up(id, func() -> void:
			party.tell("hand", {"do": "take"}, id)
			company.hands["me"] = id
			_tell_hands()
			say("holding", {"name": called(id)}))
		return
	var near: bool = company.body(id).global_position.distance_to(game.person.global_position) < 2.4
	if not near:
		_walk_up(id, Callable())
		return
	_walk_up(id, func() -> void:
		party.tell("hand", {"do": "offer"}, id)
		say("offered", {"name": called(id)}))


func _walk_up(id: String, then: Callable) -> void:
	if game.person.action in Company.SITS or company.people[id].seated:
		if then.is_valid() and game.person.global_position.distance_to(company.body(id).global_position) < 2.4:
			then.call()
			return
	game.walker.go([company.tile_of(id)] as Array[Vector2i], true, func() -> void:
		if then.is_valid() and party and company.people.has(id) and not company.people[id].down:
			then.call())


func _hand(id: String, with: Dictionary) -> void:
	match with.get("do"):
		"offer":
			_offers[id] = _time + OFFER_FOR
			company.gesture(id, "point")
			game.buzz(0.2)
			say("offer", {"name": called(id)}, 5.0)
		"take":
			say("holding", {"name": called(id)})
		"drop":
			if company.hands.get("me", "") == id:
				_let_go(id)


func _tell_hands(to := others()) -> void:
	var leader: String = company.hands.get("me", "")
	for id: String in to:
		party.tell("hands", {"l": "you" if id == leader else leader}, id)


func _hands(id: String, leader: String) -> void:
	if company.hands.get(id, "") == "me" and leader != "you" and company.people.has(id) and company.people[id].place != my_place():
		say("stayed_behind", {"name": called(id)})
	company.hands.erase(id)
	if leader == "you":
		company.hands[id] = "me"
	elif company.people.has(leader) and leader != id:
		company.hands[id] = leader


## Of one person, or of whoever leads, or of somebody who is led.
func _let_go(id := company.partner("me")) -> void:
	if id == "":
		return
	if company.hands.get("me", "") == id:
		company.hands.erase("me")
		_tell_hands()
	else:
		company.hands.erase(id)
		party.tell("hand", {"do": "drop"}, id)
	say("let_go", {}, 2.0)


## People can walk in a line, each led by the next, but not in a ring, which is what two people make who take each
## other's hands at the same moment. Whoever goes first of them leads the rest.
func _break_ring() -> void:
	var ring := ["me"]
	var next: String = company.hands.get("me", "")
	while next != "" and next not in ring:
		ring.append(next)
		next = company.hands.get(next, "")
	if next == "me" and not ring.slice(1).any(_goes_before_me):
		company.hands.erase("me")
		_tell_hands()


## Whoever is led keeps beside whoever leads.
func _follow() -> void:
	_break_ring()
	var leader: String = company.hands.get("me", "")
	if leader == "" or not company.people.has(leader) or company.people[leader].down or pair.goes_first() or game.mode == game.Mode.MOVING:
		return
	var to := company.tile_of(leader)
	var mine := company.tile_of("me")
	if maxi(absi(to.x - mine.x), absi(to.y - mine.y)) <= 1 and to != mine or game.person.action in Company.SITS and not company.people[leader].walker.is_walking():
		return
	var taken := company.tiles()
	for r in [1, 2]:  # In a tight corner, a step further off.
		var beside := {}
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var t := to + Vector2i(x, y)
				if t != to and company.is_open(t) and not taken.has(t):
					beside[t] = true
		if beside.has(mine):
			return
		if not beside.is_empty():
			var tiles: Array[Vector2i] = []
			tiles.assign(beside.keys())
			game.walker.go(tiles, false)  # Things built in the way don't part them: go squeezes through.
			return


# --- Seats --------------------------------------------------------------------------------------------------------


## A place on this that nobody is sitting on, the nearest first: [where, which way, how]. [] if there is none.
func free_seat(item: Dictionary, quiet := false) -> Array:
	var home: Home = game.here_home()
	if not home.things.has(int(item.uid)):
		return []
	var node: Node3D = home.things[int(item.uid)]
	var all := ObjectModels.seats(item.id) if not others().is_empty() or item.id == "feast_table" else [ObjectModels.seat(item.id)]
	var best := []
	var near := INF
	for seat: Array in all:
		var at: Vector3 = node.position + home.way_out(item) * (seat[0] as Vector3)
		var taken := company.people.values().any(func(g: Company.Guest) -> bool: return not g.down and g.stance.get("a", "") in Company.SITS and (g.stance.at as Vector3).distance_to(at) < 0.6)
		var gap: float = at.distance_to(game.person.position)
		if not taken and gap < near:
			near = gap
			best = seat
	if best.is_empty() and not quiet:
		say_taken()
	return best


## The player has just sat down on this. `beside` somebody, it is settle.gd that finds another place if two want this one.
func sat_on(item: Dictionary, beside := false) -> void:
	_seat = {"uid": int(item.uid), "tile": Sim.tile_of(item), "turn": int(item.turn), "errand": game.walker.errand, "beside": beside}


## Gets up if the seat has been carried off, or if somebody who goes first sat down in it at the same moment. Whoever
## sat in the middle by themselves moves up.
func _keep_seat() -> void:
	if my_place() == BEACH or _seat.is_empty() or _seat.errand != game.walker.errand or not game.walker._hop.is_empty():
		return
	var item: Dictionary = game.here_sim().by_uid(_seat.uid)
	if item.is_empty() or Sim.tile_of(item) != _seat.tile or int(item.turn) != _seat.turn:
		game.walker.stop()
		return
	var here: Vector3 = game.person.position
	for id: String in company.people:
		var stance: Dictionary = company.people[id].stance
		if not _seat.beside and not company.people[id].down and stance.get("a", "") in Company.SITS and (stance.at as Vector3).distance_to(here) < 0.6 and _goes_before_me(id):
			game.walker.stop()
			game.uses.sit(item)
			return
	if Sizes.kind(item.id) in ["bench", "tarp_shelter"] and not others().is_empty():
		var node: Node3D = game.here_home().things[int(item.uid)]
		var seat := free_seat(item, true)
		if not seat.is_empty() and (node.position + game.here_home().way_out(item) * (ObjectModels.seat(item.id)[0] as Vector3)).distance_to(here) < 0.3:
			game.walker.take_seat(Transform3D(Basis(Vector3.UP, game.person.rotation.y), node.position + game.here_home().way_out(item) * seat[0]), seat[2])


## Asks each part whether a touched thing is its business. True if one took it.
func use(thing: Dictionary) -> bool:
	for part in parts:
		if part.use(thing):
			return true
	return false


func say_taken() -> void:
	say("taken", {}, 3.0)


# --- Touch --------------------------------------------------------------------------------------------------------


func button_has(at: Vector2) -> bool:
	return radio.pages.button_has(at) or _button.modulate.a > 0.4 and Rect2(_button.position, _button.size).grow(10).has_point(at)


## Whether a touch was for somebody, for the building site or for the speech button.
func tap(at: Vector2) -> bool:
	if radio.pages.tap(at):
		return true
	if not is_together():
		return false
	if button_has(at):
		game.sound.effect("tap", 1.0, 0.5)
		chat.open()
		return true
	for part in parts:
		if part.tap(at):
			return true
	var id := company.at(at)
	if id != "":
		game.sound.play("tap")
		_touch(id)
		return true
	if my_place() == 0 and _site_has(at):
		game.sound.play("tap")
		_lend_a_hand()
		return true
	if company.hands.has("me") and not pair.touches_a_way(at) and _is_ground(at):
		_let_go()  # Going one's own way.
	return false


func _is_ground(at: Vector2) -> bool:
	var origin: Vector3 = game.view.project_ray_origin(at)
	var ray: Vector3 = game.view.project_ray_normal(at)
	if game.shore:
		var hit: Array = game.ashore._tile_under(origin, ray)
		return hit[0] != null and not game.ashore.on_crab(origin, ray, hit[1])
	return game.here_home().tile_under(origin, ray) != null


func _show_button(dt: float) -> void:
	var out: bool = game.pastimes.is_on() and game.pastimes.now.talks
	var on: bool = is_together() and not others().is_empty() and (out or hosting() and game.mode in [game.Mode.HOME, game.Mode.SHORE] or game.mode == game.Mode.VISITING) \
			and not game.hud.is_open() and not game.hud.cloth.open and not game.hud.framing and not _turning and not game.build.on  # The choices lie there while somebody builds.
	_button.modulate.a = move_toward(_button.modulate.a, float(on), dt * 5.0)
	_button.visible = _button.modulate.a > 0.0
	var size: Vector2 = game.hud._root.get_viewport_rect().size
	_button.position = Vector2(size.x - 18.0 - BUTTON if game.hud.left_hand else 18.0, size.y - game.hud._safe.y - 84)
	if out:
		_button.position = game.pastimes.place_to_talk(BUTTON)
	elif _button.visible:
		_button.position.y = game.hud.note.clear_of(_button.position.y, BUTTON)


## A speech bubble on the same round of cloth as the cog.
func _draw_button() -> void:
	var c := Vector2.ONE * BUTTON * 0.5
	_button.draw_circle(c + Vector2(0, 2), BUTTON * 0.5 + 1.0, Color(0.02, 0.06, 0.10, 0.28), true, -1.0, true)
	_button.draw_circle(c, BUTTON * 0.5, Hud.CREAM, true, -1.0, true)
	_button.draw_circle(c, BUTTON * 0.5 - 2.0, Cloth.DYE, true, -1.0, true)
	var bubble := PackedVector2Array()
	for i in 24:
		var a := i * TAU / 24.0
		bubble.append(c + Vector2(cos(a) * 15.5, sin(a) * 11.5 - 2.0))
	_button.draw_colored_polygon(bubble, Hud.CREAM)
	_button.draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 5), c + Vector2(1, 8), c + Vector2(-10, 16)]), Hud.CREAM)
	for x: float in [-6.5, 0.0, 6.5]:
		_button.draw_circle(c + Vector2(x, -2), 1.9, Cloth.DYE, true, -1.0, true)


# --- In friends/shared_pot.gd ---------------------------------------------------------------------------------


func sharing_pot() -> bool:
	return pot.sharing_pot()


func _into_pot(from: String, gift: Dictionary) -> bool:
	return pot._into_pot(from, gift)


func _cook_together() -> void:
	pot._cook_together()


func _serve_now() -> void:
	in_garden(pot._serve_now)


func served(dish: String) -> void:
	pot.served(dish)


func open_pot(fire: Dictionary) -> void:
	pot.open_pot(fire)


# --- In friends/building_together.gd --------------------------------------------------------------------------


func is_building_on(tile: Vector2i) -> bool:
	return building.is_building_on(tile)


func is_building_on_any(tiles: Array) -> bool:
	return building.is_building_on_any(tiles)


func _site_cells() -> Array[Vector2i]:
	return building._site_cells()


func start_building(id: String) -> void:
	building.start_building(id)


func _site_for_others() -> Dictionary:
	return building._site_for_others()


func _set_site(to: Dictionary) -> void:
	building._set_site(to)


func _site_has(at: Vector2) -> bool:
	return building._site_has(at)


func _lend_a_hand() -> void:
	building._lend_a_hand()


func _work(errand: int) -> void:
	await building._work(errand)


func _count_in(id: String) -> void:
	building._count_in(id)


func _help(id: String) -> void:
	building._help(id)


func _celebrate(id: String, names: Array) -> void:
	building._celebrate(id, names)


func tell_builders(thing: Dictionary) -> void:
	building.tell_builders(thing)


# --- In friends/giving.gd -------------------------------------------------------------------------------------


func _give(to: String, gift: Dictionary, with: Dictionary, mine: bool) -> bool:
	return giving._give(to, gift, with, mine)


func leave_gift(thing: Dictionary, index: int) -> void:
	giving.leave_gift(thing, index)


func hand_to(job: Dictionary, points: Array) -> bool:
	return giving.hand_to(job, points)


func _answered(n: int, ok: bool) -> void:
	in_garden(func() -> void: giving._answered(n, ok))


func _owe(to: String, gift: Dictionary, why: String) -> void:
	giving._owe(to, gift, why)


func _arrived_after_all(to: String, gift: Dictionary, with: Dictionary, home: Dictionary) -> void:
	giving._arrived_after_all(to, gift, with, home)


func _take(from: String, gift: Dictionary, with: Dictionary) -> bool:
	return in_garden(func() -> bool: return giving._take(from, gift, with)) == true


func open_parcel(item: Dictionary) -> void:
	giving.open_parcel(item)


func unwrap(item: Dictionary) -> void:
	giving.unwrap(item)


# --- In friends/visiting_crabs.gd -----------------------------------------------------------------------------


func visiting_crabs() -> Array:
	return little.visiting_crabs()


func _show_visitor(id: String) -> void:
	little._show_visitor(id)


func pet_visitor(p: SmallCrabs.Pal) -> void:
	little.pet_visitor(p)


func petted(p: SmallCrabs.Pal) -> void:
	little.petted(p)


func _pals() -> Array:
	return little._pals()


func _tell_pals() -> void:
	little._tell_pals()


func _let_crabs_meet() -> void:
	await little._let_crabs_meet()


func _chirps() -> void:
	await little._chirps()


# --- In friends/visit_pages.gd --------------------------------------------------------------------------------


func open_words() -> void:
	pages.open_words()


func _do(what: String, with := "") -> void:
	pages._do(what, with)


func _speak(what: String) -> void:
	pages._speak(what)


func open_page() -> void:
	pages.open_page()


func _host_now() -> void:
	pages._host_now()


func send_home(id: String) -> void:
	pages.send_home(id)


func _ask_goodnight() -> void:
	pages._ask_goodnight()


func _wait_page() -> void:
	pages._wait_page()


func _keep_looking(dt: float) -> void:
	pages._keep_looking(dt)


func _answer_door() -> void:
	pages._answer_door()


func _choose_name(then: Callable, asks := "who") -> void:
	pages._choose_name(then, asks)


func tell_name() -> void:
	pages.tell_name()


func report(names: Array, back: Callable) -> void:
	pages.report(names, back)


func _choose_build() -> void:
	pages._choose_build()


func _ask_code(words := "code", typed := "") -> void:
	pages._ask_code(words, typed)
