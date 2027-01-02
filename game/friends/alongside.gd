class_name Alongside
extends VisitPart
## Small quiet things that several people can be at together: whoever comes along joins in, whoever has had enough goes, and
## nobody waits for anybody. What each of them shows of the others is in its own file in play/pastimes, in joined(),
## left_by(), heard() and beside(). This passes on who is at what, and offers a way over to whoever sees a friend begin.
## Said between phones: quiet {w}, I am at `w` now, or "" for no longer. quiet_do {w, ...}, something I did in it. What was
## drawn or joined before a friend came is the home's, and the host tells it: quiet_do {w, all}.

const SHARED := ["stones", "sand", "stars", "cup", "hearth", "kayak", "cafe", "coast_path", "campfire", "carts", "supper", "sailing", "kite"]
const ASHORE := ["stones", "sand", "kayak", "cafe", "coast_path", "campfire", "carts", "supper", "kite"]

var who := {}  ## Who is at what: id to one of SHARED.
var _told := ""
var _button := Control.new()  ## For whoever sits by a lit fire.
var _seen := {}  ## Whose way over has been offered: id to what they were at.


func build() -> void:
	_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button.visible = false
	_button.draw.connect(visit.start._draw_bar.bind(_button))
	game.hud.add_over(_button)


func began() -> void:
	_told = ""
	for id: String in SHARED:
		game.pastimes.named(id).visit_began()


func ended() -> void:
	for id: String in who.keys():
		_leaves(id)
	_told = ""
	_seen.clear()
	_button.visible = false


func went(id: String) -> void:
	_leaves(id)


func moved_place() -> void:
	_seen.clear()


## Somebody has the home up now, or has missed something.
func tell_to(id: String) -> void:
	if _told != "":
		visit.party.tell("quiet", {"w": _told}, id)
	if visit.hosting():
		for each: String in SHARED:
			var all: Dictionary = game.pastimes.named(each).for_newcomer()
			if not all.is_empty():
				visit.party.tell("quiet_do", all.merged({"w": each}), id)


func step(dt: float) -> void:
	var now: String = game.pastimes.now.id if game.pastimes.is_on() and game.pastimes.now.id in SHARED else ""
	if now != _told:
		_told = now
		visit.party.tell("quiet", {"w": now})
	for id: String in who.keys():
		if not visit.company.people.has(id):
			continue
		if visit.place_of(id) != _place_of(who[id]):  # They have gone somewhere else, and word of it is still on its way.
			_leaves(id)
			continue
		var pastime: Pastime = game.pastimes.named(who[id])
		if not visit.company.people[id].down:
			pastime.beside(id, visit.company.people[id], dt)
			_offer(id)


	_show_button(dt)


## A guest touches the boat in the garden. At home it answers by itself (play/home/boat.gd).
func use(thing: Dictionary) -> bool:
	if thing.get("id") != SailBoat.ID or not visit.away.on():
		return false
	game.pastimes.named("sailing").go_to()
	return true


func _show_button(dt: float) -> void:
	var on: bool = game.pastimes.named("hearth").may_toss() and not game.hud.is_open() and not visit.answers.is_up()
	if on:
		var says := Friends.say_in("alongside", "twig")
		_button.set_meta("step", {"say": says, "do": game.pastimes.named("hearth").toss})
		visit.start.lay(_button, says)
	_button.modulate.a = move_toward(_button.modulate.a if _button.visible else 0.0, float(on), dt * 5.0)
	_button.visible = _button.modulate.a > 0.0


func tap(at: Vector2) -> bool:
	if not _button.visible or _button.modulate.a < 0.4 or not Rect2(_button.position, _button.size).grow(6).has_point(at):
		return false
	game.sound.effect("tap", 1.0, 0.5)
	if game.pastimes.named("hearth").may_toss():
		game.pastimes.named("hearth").toss()
	return true


func _place_of(what: String) -> int:
	return Together.BEACH if what in ASHORE else 0


## Those at the same thing, but for the player.
func at(what: String) -> Array:
	return who.keys().filter(func(id: String) -> bool: return who[id] == what)


func tell(what: String, with: Dictionary, to := "", sure := true) -> void:
	if visit.party and visit.is_together() and not visit.others().is_empty():
		visit.party.tell("quiet_do", with.merged({"w": what}), to, sure)


func _leaves(id: String) -> void:
	if who.has(id):
		var what: String = who[id]
		who.erase(id)
		_seen.erase(id)
		game.pastimes.named(what).left_by(id)


## One touch goes over and joins in. Whoever leaves it alone can still touch the thing itself.
func _offer(id: String) -> void:
	var what: String = who[id]
	if _seen.get(id, "") == what or game.pastimes.is_on():
		return
	_seen[id] = what
	var pastime: Pastime = game.pastimes.named(what)
	if pastime.may_join():
		visit.answers.offer(id, Friends.say_in("alongside", what), pastime.go_to, Answers.COME_FOR, true, func() -> bool: return who.get(id, "") == what and not game.pastimes.is_on())


func told(id: String, what: String, with: Dictionary) -> bool:
	match what:
		"quiet":
			var now: String = with.w if with.get("w") is String and with.w in SHARED else ""
			if now != who.get(id, ""):
				_leaves(id)
				if now != "" and visit.place_of(id) == _place_of(now):
					who[id] = now
					game.pastimes.named(now).joined(id)
			return true
		"quiet_do":
			if with.get("w") is String and with.w in SHARED:
				game.pastimes.named(with.w).heard(id, with)
			return true
	return false
