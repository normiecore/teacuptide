class_name OutingPages
extends RefCounted
## Choosing an outing (friends/outing.gd): the side of the map that has them, and the page of one, with who to ask along.
## Friends who are over are asked there and then. One who isn't is left a line on the pager, which is words between two friends
## like any other, and once they come over the outing is offered again.

const TABS := 53.0  ## How high the row with the two sides is, with the gap under it.

var outing: Outing
var game: Node
var hud: Hud


func _init(of: Outing) -> void:
	outing = of
	game = of.game
	hud = game.hud


func words(key: String, with := {}) -> String:
	return (Outings.data.words[key] as String).format(with)


## Whether there is anything to choose from yet. Nobody hears of outings on their first visit.
func is_ready() -> bool:
	return not game.sim.is_first_visit() and not Outings.open_ones(game.sim).is_empty()


## The two sides of the map, along its top.
func tabs(at_outings: bool) -> Control:
	var both := [hud._answer(words("places"), _turn_to.bind(false), 19), hud._answer(words("book"), _turn_to.bind(true), 19)]
	for b: Button in both:
		b.custom_minimum_size.y = 46
	var row := hud._side_by_side(both, 2)
	var lit: Button = both[int(at_outings)]
	lit.ready.connect(func() -> void:
		await hud.get_tree().process_frame  # After the tray has dressed them all alike.
		if is_instance_valid(lit):
			Tray.dress(lit, true))
	return row


func _turn_to(outings: bool) -> void:
	game.sound.play("tap")
	if outings:
		open()
	else:
		game.travel.open_map()


func open() -> void:
	hud.hush()
	game.crabs.close_book()
	var title: Label = hud._line(words("where"), 21)
	var screen: Vector2 = game.view.get_viewport().get_visible_rect().size
	var map := OutingMap.new(game, minf(screen.x - 52.0, 440.0), game.travel.room_for_map(title))
	map.chosen.connect(func(id: String) -> void:
		game.sound.play("tap")
		ask(id))
	if map.has_room() and game.travel.can_map():
		hud.open_parts([title, tabs(true), map], hud.close)
		return
	map.queue_free()
	var rows := Outings.open_ones(game.sim).map(func(one: Dictionary) -> Control: return hud._answer(one.name, ask.bind(one.id)))
	hud.open_list(title, ([tabs(true)] if game.travel.can_map() else []) + rows, hud.close)


## One of them: what it is, and whom to ask.
func ask(id: String) -> void:
	var one := Outings.about(id)
	if one.is_empty():
		return
	var parts := [hud._line(one.name, 21), hud._line(one.say, 17, Hud.THREAD)]
	var here: Array = outing.visit.others()
	var back := hud._answer("Back", open, 18)
	if not here.is_empty():
		parts.append(hud._answer(words("ask_here", {"who": Friends.listed(here.map(outing.visit.called))}), _go.bind(id)))
		parts.append(back)
		hud.open_parts(parts, hud.close)
		return
	var near: Neighbours = outing.visit.neighbours
	var now: float = game.clock.now()
	var pals: Array = Visits.in_order(game.sim, now).filter(func(p: Dictionary) -> bool: return not p.has("wait")) if may_ask() else []
	var alone := hud._answer(words("alone" if not pals.is_empty() else "go"), _go.bind(id), 18)
	if not pals.is_empty():
		parts.append(hud._line(words("touch"), 17))
		parts.append(FriendList.new(pals.map(func(p: Dictionary) -> Dictionary:
			return near._row(outing.visit.radio.called(p), near._how_is(p, now), p, _ask_pal.bind(id, p), Visits.is_home(p, now))), hud._root.get_viewport_rect().size.y))
	parts.append(hud._side_by_side([alone, back], 2))
	hud.open_parts(parts, hud.close)


## Friends at their own homes can be asked with what the pager already does, and with nothing else.
func may_ask() -> bool:
	return Visits.on() and Sixteen.may() and not outing.visit.away.on() and outing.visit.neighbours.is_open()


func _go(id: String) -> void:
	hud.close()
	outing.begin(id)


func _ask_pal(id: String, pal: Dictionary) -> void:
	var radio: Radio = outing.visit.radio
	if not radio.is_turned_on() or not RadioLines.can_leave(pal):  # Its own page says what is missing.
		radio.pages.open_friend(pal)
		return
	var one := Outings.about(id)
	hud.close()
	var why := await radio.leave(pal, words("line", {"ask": one.ask, "what": one.name}))
	if why == "":
		outing.hopes_for = {"i": id, "t": 0.0}
		hud.say(words("asked", {"name": radio.called(pal)}), 5.0)
	else:
		hud.say(radio.words("not_now"), 4.0)
