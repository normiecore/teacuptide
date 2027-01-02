class_name BuildTray
extends Node
## The Build button beside the satchel, and the tray it opens: choose a ground, a wall or a roof, then draw it with a
## finger. Doors and windows go where a wall is touched. What it costs goes along with the finger and is paid when that lets go. Remove takes ground away again and
## hands everything back. The rules are in core/groundwork.gd and core/house.gd. One thing, plant or crab is still moved by hand, without this. Several at once, and
## layouts to go back to, are on the last tab, in play/things_tab.gd.

const R := 27.0  ## Half as wide as the button, in points.
const CHIP := 64.0  ## From one kind of ground to the next.
const PICTURE := 46.0
const CLOSER := 0.72  ## How far the view comes in, so that a square is wide enough for a finger.
const FURTHER := 1.6  ## And how far out it goes for a whole piece of ground.
const LIFT := 2.9  ## How far the garden is raised above the tray.
const FAINT := 0.12  ## How much of the tray shows while something is in the hand.
const SLIP := 9.0  ## Points a finger slides on the tray before it pulls the row along.
const STEP := 9.0  ## Points between the places looked at along a drag.
const NAMES := {"boards": "Boards", "grass": "Grass", "sand": "Sand", "stone": "Stone", "moss": "Moss", "soil": "Soil", "water": "Pond", "room": "New ground", "garden_bed": "Garden bed", "raise_ground": "Raise", "lower_ground": "Lower", "paint_shell": "Paint shell", "path": "Path", "brick_path": "Paving", "deck": "Decking", "checker_tile": "Checked", "mosaic": "Mosaic",
	"wall_timber": "Timber", "wall_stone": "Stone", "wall_lime": "Plaster", "wall_reed": "Reed", "wall_shells": "Shells", "wall_clay": "Brick", "wall_glazed_nagashi": "Cream", "wall_glazed_longquan": "Longquan", "wall_glazed_jun": "Jun", "wall_glazed_kashan": "Turquoise", "wall_glazed_hares_fur": "Hare's fur", "wall_glass": "Glass", "roof_shingle": "Shingles", "roof_tile": "Tiles", "roof_thatch": "Thatch", "roof_turf": "Turf", "roof_shell": "Shell", "roof_copper": "Copper", "roof_glass": "Glass", "wall_open": "Balcony", "stairs": "Stairs", "whole_house": "All of it",
	"side_door": "Door", "side_window": "Window", "side_wall": "Wall", "side_open": "Open"}
const MATTER := {"boards": "wood", "stone": "stone", "water": "stone", "path": "stone", "brick_path": "stone", "deck": "wood", "checker_tile": "stone", "mosaic": "stone",
	"wall_timber": "wood", "wall_stone": "stone", "wall_lime": "stone", "wall_reed": "wood", "wall_shells": "stone", "wall_clay": "stone", "wall_glazed_nagashi": "stone", "wall_glazed_longquan": "stone", "wall_glazed_jun": "stone", "wall_glazed_kashan": "stone", "wall_glazed_hares_fur": "stone", "wall_glass": "stone", "roof_copper": "stone", "roof_glass": "stone", "roof_shingle": "wood", "roof_tile": "stone", "roof_thatch": "wood", "roof_shell": "stone", "wall_open": "wood", "remove_house": "wood", "whole_house": "wood"}
const TABS := ["Ground", "Walls", "Roof", "Doors", "Things"]
const ROOM := "room"  ## Not drawn with: it goes to the next piece of ground that home can have.
const BED := "garden_bed"  ## Nor is this. It opens where beds are made, and the button Size beside one has the other shapes.
const THINGS := 4  ## The tab for what stands about, and the only one in a room.
const FLOORS := ["Go downstairs", "Go upstairs"]  ## What the button says while the other floor is drawn on.
const TAB := 36.0  ## How high a tab is.
const NEAR := 46.0  ## Points from a finger to the wall it means.

var game: Node
var on := false  ## The tray is out.
var what := "boards"  ## Chosen: one of what is on this tab, or what takes away.
const STUFF := "stuff:"  ## Before the name of a material that is counted at the top.
var tab := 0  ## One of TABS.
var _counted := []  ## Where each of those lies: [[material, Rect2]].
var _indoors := false  ## Whether that was in a hut or a cottage.
var high := false  ## Walls and doors are drawn on the floor above.
var roof := "shingle"  ## The roof chosen last, for new rooms.
var _had := ["boards", "wall_timber", "roof_shingle", "side_door", ""]  ## What was chosen last on each tab.
var stroke: Groundwork.Stroke  ## What the finger is drawing now, or null.
var _finger := -1
var _at := Vector2.ZERO
var _last := Vector2.ZERO
var _pressed := ""  ## What on the tray the finger is on, "sides" while it is on walls, or "things".
var _line := Vector3i.MAX  ## The wall it changed last.
var _from := Vector2.ZERO
var _slid := false
var _off := -1  ## A finger that went down beside the garden, where there is nothing to draw on.
var _slide := 0.0  ## How far the row of grounds has been pulled along.
var _slide_from := 0.0
var _out := 0.0  ## How far out the tray is, from 0 to 1.
var _here := 0.0  ## And how clearly the button shows.
var _bump := 0.0
var _was_zoom := -1.0
var _aimed := -1.0  ## Where the tray has sent it.
var things: ThingsTab
var shell: ShellTools
var _zooming: Tween  ## Brings the view closer, or back.
var undo := BuildUndo.new()  ## What was drawn, to go back over.
var _ghosts := {}  ## Tile to a pale square of what is being drawn there.
var _layer := Control.new()
var _button := Control.new()
var _bold: Font
var _plain: Font


func _init(main: Node) -> void:
	game = main
	things = ThingsTab.new(main, self)
	shell = ShellTools.new(main, self)


func _ready() -> void:
	_bold = Paper.font("Alegreya", 700)
	_plain = Paper.font("Nunito", 700)
	for part: Control in [_button, _layer]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.visible = false
		game.hud._root.add_child(part)
		game.hud._root.move_child(part, 1)
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.draw.connect(_draw_tray)
	_button.size = Vector2.ONE * R * 2.0
	_button.pivot_offset = Vector2.ONE * R
	_button.draw.connect(_draw_button)


# --- Every frame ----------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if on and not _may():
		close()
	things.step()
	if _here >= 1.0 and not on:
		_tell_of_rooms()
	_here = move_toward(_here, float(is_shown()), dt * 6.0)
	_button.visible = _here > 0.0
	_button.modulate.a = _here
	_button.position = middle() - Vector2.ONE * R
	_bump = maxf(0.0, _bump - dt * 2.4)
	_button.scale = Vector2.ONE * (1.0 + 0.16 * sin(_bump * PI))
	game.hud.beside = R * 2.0 + 10.0 if _here > 0.0 else 0.0
	_out = lerpf(_out, float(on), 1.0 - exp(-dt * 13.0))
	if absf(_out - float(on)) < 0.004:
		_out = float(on)
	game.hud.under = _high() * _out
	_layer.visible = _out > 0.0
	_layer.modulate.a = move_toward(_layer.modulate.a, FAINT if game.hands.busy() else 1.0, dt * 5.0)  # Out of the way of what is being put somewhere.
	if _layer.visible:
		_layer.queue_redraw()
	for tile: Vector2i in _ghosts:
		_ghosts[tile].position.y = game.home.tile_middle(tile).y + 0.03


## Nothing about walls and a roof says that the room in them can be used (a tester, 30 December). Nipper does, once, unless
## they have been inside already.
func _tell_of_rooms() -> void:
	if game.sim.seen("told_rooms") or not House.map(game.sim).keys().any(func(t: Vector2i) -> bool: return House.is_room(game.sim, t)):
		return
	if not House.at(game.sim, game.walker.tile).is_empty():
		game.sim.mark_seen("told_rooms")
	elif game.sim.seen("placed_1") or game.sim.seen("made"):
		game.sim.mark_seen("told_rooms")
		game.nipper.sometime(game.words.nipper.rooms)


func _may() -> bool:
	return game.mode == game.Mode.HOME and not game.together.away.on() and not game.hud.is_open() and not game.hud.cloth.open and not game.hud.framing \
			and not game.travel.seated and not game.travel.busy and not game.crabs.busy()


## Whether the button is there to be touched. It makes way for a quick answer to a friend, which is gone again soon.
func is_shown() -> bool:
	return not on and not game.sleeping.is_on() and not game.together.answers.is_up() and game.hud.satchel_shown() and _may() and not game.hands.busy() and (Groundwork.is_known(game.sim) or game.rooms.on() and game.sim.seen("made"))


func middle() -> Vector2:
	return game.hud.satchel.position + Vector2(game.hud.satchel.size.x + R + 6.0 if game.hud.left_hand else -R - 6.0, 52.0)


func bump() -> void:
	_bump = 1.0


func lift_view() -> float:
	return (LIFT - 1.4 * float(is_high())) if on else 0.0


func open() -> void:
	if on or not _may() or game.hands.busy():
		return
	on = true
	if game.rooms.on() != _indoors:  # It opens as it was left, as far as that goes.
		_indoors = game.rooms.on()
		tab = tabs()[0]
	game.hud.building = true
	game.hud.hush()
	game.arrange.clear()
	game.hands.unpress()
	high = House.is_up(game.walker.tile) and has_floors()
	if not _stop_zoom():  # Still on its way back from last time, and then that is where it belongs.
		_was_zoom = game.view.zoom
	_aimed = -1.0
	if game.view.zoom > CLOSER and not game.rooms.on():  # All of a room is in view as it is.
		_zoom_to(CLOSER)
	game.sound.effect("page", 1.1, 0.7)
	_settle()
	_mark_out()
	_tell_how()


func _zoom_to(zoom: float) -> void:
	_stop_zoom()
	_aimed = zoom
	_zooming = game.create_tween()
	_zooming.tween_property(game.view, "zoom", zoom, 0.01 if game.view.still else 0.45).set_trans(Tween.TRANS_SINE)


## Whole pieces of ground are raised and lowered from further off. The view comes back when something else is chosen, unless the
## player has moved it meanwhile.
func _stand_back() -> void:
	var far := minf(FURTHER, game.view.limits()[1])
	if what in ShellTools.BY:
		if game.view.zoom < far:
			_zoom_to(far)
	elif not shell.painting and _aimed == far and (_stop_zoom() or is_equal_approx(game.view.zoom, far)):
		_zoom_to(CLOSER)


## Which tabs there are. Nothing is drawn inside a hut or a cottage.
func tabs() -> Array:
	return [THINGS] if game.rooms.on() else range(TABS.size())


## Something of this tab is chosen, except where touching a choice does it at once.
func _settle() -> void:
	if shell.painting:
		what = ShellTools.PAINT
	elif tab == THINGS:
		what = ""
		things.look()
	elif what not in choices():
		what = choices().filter(func(id: String) -> bool: return id != House.WHOLE)[0]


## What there is to choose from on this tab.
func choices() -> Array:
	if shell.painting:
		return shell.colours()
	match tab:
		1:
			var walls := House.walls(game.sim).map(func(id: String) -> String: return "wall_" + id)
			if is_high():  # After those everybody can make, so that it's seen without pulling.
				walls.insert(4, House.BALCONY)
			if is_removing() and has_floors():  # First, so that it's seen at once.
				walls.push_front(House.WHOLE)
			return walls
		2: return House.ROOFS.map(func(id: String) -> String: return "roof_" + id)
		THINGS: return things.choices()
		3: return House.SIDES.map(func(id: String) -> String: return "side_" + id) + (["stairs"] if not House.plan(game.sim).stairs.is_empty() else [])
	var grounds := Groundwork.choices(game.sim)
	var also := [ROOM] if has_more_room() else []
	if Patterns.knows(game.sim, BED):
		also.append(BED)
	return grounds.slice(0, 1) + also + shell.choices() + grounds.slice(1)  # Beside the boards, which make home larger too.


## Whether home can still have ground beyond the boards.
func has_more_room() -> bool:
	return Ledge.at(game.sim.state) != "" or OldCrust.next(game.sim) != "" or not Ledge.about(game.sim).is_empty() and not Ledge.sides(game.sim).is_empty()


## Shows where that is. What can be done there now has its button beside it, or goes by a touch. While it waits for
## something there is nothing to do there, so that is said and whoever is building goes on.
func show_room() -> void:
	var sim: Sim = game.sim
	var waits := Guide.more_room(sim)
	if not waits.is_empty():
		game.sound.play("knock")
		game.hud.say(Guide.says_of_room(sim, game.words) if Growths.on() else game.nipper._fill(game.words.guide[waits.id].say, {"words": waits}), 7.0)
		return
	close()
	var ledge := Ledge.at(sim.state)
	var level: String = ledge if ledge != "" else OldCrust.next(sim)
	if level == "":
		level = Ledge.sides(sim)[0]
	game.hopes.close_to_ground(level)
	if ledge != "":
		game.ledge.touch(ledge)
		return
	var id := "new_shell" if Ledge.is_budding(sim.state) else "crust"
	game.nipper.say(game.nipper._fill(game.words.guide[id].say, {"words": {"where": game.content.terraces[level].where}}))


## What takes away again what this tab puts there, or "".
func remover() -> String:
	if tab == THINGS:
		return things.remover()
	return "" if tab == 3 else (Groundwork.REMOVE if tab == 0 else House.REMOVE)


func is_removing() -> bool:
	return what in [Groundwork.REMOVE, House.REMOVE, House.WHOLE, ThingsTab.FORGET]


func show_tab(i: int) -> void:
	if shell.painting:
		_end_paint()
	if not is_removing():
		_had[tab] = what
	tab = i
	what = _had[i]
	_settle()
	_slide = 0.0
	_mark_out()
	_tell_how()


## Whether the floor above can be chosen: there is a house, and it is walls or doors that are drawn.
func has_floors() -> bool:
	return not House.map(game.sim).is_empty()


func is_high() -> bool:
	return high and tab in [1, 3, THINGS] and has_floors()


func set_high(up: bool) -> void:
	high = up
	things.clear()
	_settle()
	_slide = minf(_slide, _widest())
	game.sound.effect("page", 1.25 if up else 1.0, 0.5)
	_mark_out()


## How houses are shown meanwhile.
func house_view() -> int:
	return [HouseView.PLAN, HouseView.PLAN, HouseView.WHOLE, HouseView.WALLS, HouseView.PLAN][tab]


## What the rules are asked for.
func _brush() -> String:
	return what + "+" + roof if what.begins_with("wall_") and what != House.BALCONY else what


func close() -> void:
	if not on:
		return
	_drop_stroke()
	on = false
	_finger = -1
	_pressed = ""
	game.hud.building = false
	game.home.stake_out([])
	if shell.painting:
		_end_paint(_was_zoom)
		game.sound.effect("page", 0.9, 0.6)
		return
	if _aimed > 0.0 and (_stop_zoom() or is_equal_approx(game.view.zoom, _aimed)):  # Unless the player has chosen another meanwhile.
		_zoom_to(_was_zoom)
	game.sound.effect("page", 0.9, 0.6)


## Returns whether the view was still on its way.
func _stop_zoom() -> bool:
	if _zooming == null or not _zooming.is_running():
		return false
	_zooming.kill()
	return true


## String round every square where the garden can go on from its edge.
func _mark_out() -> void:
	_stand_back()
	var free := []
	if what in Groundwork.SURFACES:
		for level: String in game.sim.state.home.terraces:
			free.append_array(Content.land_tiles(level, game.sim.state.home.terraces).filter(func(t: Vector2i) -> bool: return Land.fits(game.sim, Land.BOARDS, t)))
	elif is_high() and tab == 1 and not is_removing():
		for t: Vector2i in House.map(game.sim):
			if not House.is_up(t) and not House.map(game.sim).has(House.up(t)):
				free.append(House.up(t))
	game.home.stake_out(free)
	if what in ShellTools.BY:
		game.home.rope_off(shell.that_can(what))


# --- Touch ----------------------------------------------------------------------------------------------------------


## Whether a touch belongs to the button, the tray or the ground being drawn.
func takes(event: InputEvent) -> bool:
	if not on:
		if event is InputEventScreenTouch and event.pressed and game.fingers_down() == 0 and is_shown() and _button.get_rect().grow(5.0).has_point(event.position):
			_finger = event.index
			open()
			_pressed = "opened"
			return true
		if event.index == _finger:  # It pulled the tray down.
			if event is InputEventScreenTouch and not event.pressed:
				_finger = -1
			return true
		return false
	if event is InputEventScreenTouch and event.pressed:
		return _touch(event)
	if event.index == _off:
		if event is InputEventScreenTouch or event.position.distance_to(_from) > SLIP:  # Let go where it went down, or turning the view.
			_off = -1
			if event is InputEventScreenTouch:
				if tab == 0 and not is_removing() and not Land.can_grow(game.sim):  # It was the edge they touched, most likely.
					game.hud.say(game.words.hints.land_all if Land.map(game.sim).size() < Land.MOST else no_more_ground(), 5.0)
				elif ends_at(event.position):
					game.hud.say(game.words.hints.ground_ends, 5.0)
				elif is_high() and not _cabin_at(event.position).is_empty():
					game.hud.say(game.words.hints.house_own, 5.0)
				else:
					_say_how()
	if event.index != _finger:
		return false
	_at = event.position
	if event is InputEventScreenDrag:
		if stroke:
			_go_on()
		elif _pressed == "sides":
			_set_side()
		elif _pressed == "things":
			_over_things()
		elif _pressed != "":
			_pull()
		return true
	_finger = -1
	if stroke:
		_go_on()
		_finish()
	elif _pressed == "sides":
		_pressed = ""
		if _line == Vector3i.MAX:
			game.hud.say(game.words.hints.house_no_wall if House.plan(game.sim).sides.is_empty() else game.words.hints.house_side, 4.0)
	elif _pressed == "house":
		_pressed = ""
		if _at.distance_to(_from) <= SLIP * 2.0:
			_take_house()
		else:
			_say_how()
	elif _pressed == "height":
		_pressed = ""
		var tile: Variant = tile_at(_from)
		if _at.distance_to(_from) <= SLIP * 2.0 and tile != null:
			shell.step(what, tile)
			_mark_out()
	elif _pressed == "things":
		_pressed = ""
		if not _slid:
			things.let_go()
	elif _pressed != "":
		var what_on := _pressed
		_pressed = ""
		if not _slid and _spot(event.position) == what_on:
			_choose(what_on)
	return true


func _touch(event: InputEventScreenTouch) -> bool:
	if _finger >= 0:
		if stroke:  # Two fingers are for the view, so nothing was drawn.
			_drop_stroke()
			game._touches[_finger] = _at
			game._touch_from = _at
			game.forget_tap()
			_finger = -1
			_mark_out()
			return false
		return true
	_at = event.position
	if _box().has_point(event.position) or _spot(event.position) in ["done", "floor", "undo"]:
		_finger = event.index
		_from = event.position
		_slid = false
		_slide_from = _slide
		_pressed = _spot(event.position)
		if _pressed == "":
			_pressed = "tray"
		return true
	if game.fingers_down() == 0 and _means_house(event.position):
		_off = -1
		_finger = event.index
		_from = event.position
		_slid = true  # Not a pull at the tray.
		_pressed = "house"
		return true
	if shell.painting or game.fingers_down() > 0 or tile_at(event.position) == null:  # The view is turned from anywhere but the garden.
		_off = event.index if game.fingers_down() == 0 else -1
		_from = event.position
		return false
	_off = -1
	_finger = event.index
	_last = event.position
	if tab == THINGS:
		_pressed = "things"
		_from = event.position
		_slid = false
		things.touch(event.position)
		return true
	if tab == 3:
		_pressed = "sides"
		_line = Vector3i.MAX
		_set_side()
		return true
	if what in ShellTools.BY:
		_pressed = "height"
		_from = event.position
		_slid = true  # Not a pull at the tray.
		return true
	stroke = Groundwork.Stroke.new(game.sim, _brush(), game.clock.now())
	_go_on()
	return true


# --- A whole house --------------------------------------------------------------------------------------------------


## The hut or the cottage under a finger, staked out or up, or {}.
func _cabin_at(at: Vector2) -> Dictionary:
	var thing: Dictionary = game.hands.thing_at(at)
	return thing if Sites.of(thing.get("id", "")) in Rooms.TOO_BIG else {}


## Whether a touch here takes away a house at once, and draws nothing.
func _means_house(at: Vector2) -> bool:
	return what == House.WHOLE or what == House.REMOVE and not _cabin_at(at).is_empty()


func _take_house() -> void:
	var cabin := _cabin_at(_from)
	if not cabin.is_empty():
		if Sites.is_site(cabin.id):
			game.arrange.put_away([cabin])
			return
		var called: String = game.content.name_of(cabin.id).to_lower()
		if not Rooms.has_room(cabin):
			game.hud.say(game.words.hints.put_away % called, 4.0)
		things._carry_out({"stow": [cabin]})
		game.hud.bump()
		return
	var tile: Variant = tile_at(_from)
	if tile == null or House.at(game.sim, tile).is_empty():
		_say_how()
		return
	take_down(tile)


## All of a drawn house, with one Undo for all of it. What stands upstairs goes into the satchel first. What stands below
## stays where it is.
func take_down(tile: Vector2i) -> void:
	var tiles := House.whole(game.sim, tile)
	var above := House.upstairs(game.sim, tiles)
	if above.any(func(t: Dictionary) -> bool: return Sites.is_site(t.id) or t.id in [Friends.PARCEL, Bond.SHELL]):
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(game.words.hints.house_site if above.any(func(t: Dictionary) -> bool: return Sites.is_site(t.id)) else game.words.things.stays, 4.0)
		return
	var hung: Array = game.sim.state.home.items.filter(func(t: Dictionary) -> bool: return (Hanging.is_on_wall(game.sim, t) or Inner.is_wall(t.id)) and Sim.tile_of(t) in tiles and t not in above)
	if not above.is_empty() or not hung.is_empty():
		things._carry_out({"stow": above + hung})
	var before := BuildUndo.look(game.sim)
	for t in tiles:
		House.take_down(game.sim, House.at(game.sim, t))
	House.settle(game.sim)
	undo.keep(game.sim, before)
	if not above.is_empty() or not hung.is_empty():
		undo.join()
	game.home.refresh()
	var where := Vector3.ZERO
	for t in tiles:
		where += game.home.tile_middle(House.down(t)) / tiles.size()
	game.hands.puff(game.home.to_global(where), 1.2)
	game.sound.effect("scoop", 0.9, 0.9)
	game.buzz(0.5)
	game.hands._make_room()
	game.hud.say(game.words.hints["house_down" + ("" if above.is_empty() else "_too") + ("" if hung.is_empty() else "_hung")], 5.0)
	if not has_floors():
		what = House.REMOVE
	_mark_out()


func lose_finger() -> void:
	_drop_stroke()
	_finger = -1
	_pressed = ""


## A finger on its way over what stands about. Once that is in the hand, the finger is the hand's.
func _over_things() -> void:
	if not _slid and _at.distance_to(_from) <= SLIP:
		return
	_slid = true
	things.slide(_last, _at)
	_last = _at
	if game.hands.busy():
		_finger = -1
		_pressed = ""


## The wall under the finger, one of a house's lines, becomes a door or a window.
func _set_side() -> void:
	if what == "stairs":
		_move_stairs()
		return
	var best := NEAR
	var found := []
	var lines: Dictionary = House.plan(game.sim).sides
	for line: Vector3i in lines:
		if House.is_up(lines[line][0]) != is_high():
			continue
		var side: Vector2i = Rims.SIDES[lines[line][1]]
		var foot: Vector3 = game.home.tile_middle(lines[line][0]) + Vector3(side.x, 0, side.y) * 0.5
		for y: float in [0.5, 1.2, 1.9]:
			var place: Vector3 = game.home.to_global(foot + Vector3(0, y, 0))
			var gap: float = game.screen_gap(place, _at) + 3.0 * game.view.global_position.distance_to(place)  # The nearer of two that lie behind each other.
			if gap < best + 3.0 * game.view.focus_distance:
				best = gap - 3.0 * game.view.focus_distance
				found = [line, lines[line]]
	if found.is_empty() or found[0] == _line:
		return
	_line = found[0]
	var before := BuildUndo.look(game.sim)
	var kind := what.trim_prefix("side_")
	var doors := House.ways_in(game.sim)
	if House.set_side(game.sim, found[1][0], found[1][1], kind):
		undo.keep(game.sim, before)
		game.on_walls.sweep()
		game.sim.mark_seen("house_drawn")
		game.sim.mark_seen(_step())
		game.home.refresh()
		game.home.houses.pop([found[1][0]])
		game.hands._make_room()
		game.sound.effect("place", 1.05, 0.8)
		game.buzz(0.4)
		if House.ways_in(game.sim).any(func(l: Vector3i) -> bool: return l != _line and l not in doors):
			game.hud.say(game.words.hints.house_door_moved, 4.0)
	else:
		game.sound.effect("tap", 0.8, 0.5)
		var why := House.why_side(game.sim, found[1][0], found[1][1], kind)
		if why != "":
			game.hud.say(game.words.hints["house_" + why], 4.0)


## The stairs of a house come up where it is touched.
func _move_stairs() -> void:
	var tile: Variant = _tile_at(_at, false)
	if tile == null or _line == Vector3i(tile.x, tile.y, -1):
		return
	_line = Vector3i(tile.x, tile.y, -1)
	var before := BuildUndo.look(game.sim)
	if House.set_stair(game.sim, tile):
		undo.keep(game.sim, before)
		game.on_walls.sweep()
		game.home.refresh()
		game.home.houses.pop([tile])
		game.hands._make_room()
		game.sound.effect("place", 1.0, 0.9)
		game.buzz(0.4)
	elif not House.is_stair(game.sim, tile):
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(game.words.hints.house_stairs_here, 4.0)


## Where a finger is over the garden, or over somewhere it could go on. What stands there doesn't matter.
func tile_at(at: Vector2) -> Variant:
	if tab == 2:  # A roof is drawn on where it is seen.
		var up: Variant = _tile_at(at, true)
		if up != null and _has_roof(up):
			return up
	return _tile_at(at, false)


func _has_roof(tile: Vector2i) -> bool:
	return not House.at(game.sim, tile).is_empty() and (House.at(game.sim, tile).wall != "" if House.is_up(tile) else House.at(game.sim, House.up(tile)).is_empty())


func _tile_at(at: Vector2, lifted: bool) -> Variant:
	var inv: Transform3D = game.home.global_transform.affine_inverse()
	var o: Vector3 = inv * game.view.project_ray_origin(at)
	var d: Vector3 = inv.basis * game.view.project_ray_normal(at)
	var best := INF
	var found: Variant = null
	var levels: Array = game.sim.state.home.terraces.map(func(id: String) -> String: return "above_" + id if is_high() else id)
	if tab == 2 and lifted:
		levels = game.sim.levels()
	for level: String in levels:
		if d.y > -0.001:
			continue
		var far: float = game.home.meets(level, o, d, HouseView.STOREY + 0.3 if tab == 2 and lifted else 0.0)
		var p := o + d * far
		var tile := Vector2i(floori(p.x + 3.3), floori(p.z + 6.0 - Home.FRONT))
		if level.begins_with("above_"):
			tile = House.up(tile)
			if House.level_up(tile, game.sim.state.home.terraces) == level and House.at(game.sim, House.down(tile)).has("wall") and far > 0.0 and far < best:
				best = far
				found = tile
			continue
		if far > 0.0 and far < best and (Content.has_tile(level, tile) or Land.level_at(game.sim, tile) == level):
			best = far
			found = tile
	return found


## A quick finger skips squares between one report and the next, so the way between them is looked at too.
func _go_on() -> void:
	var n := maxi(1, ceili(_last.distance_to(_at) / STEP))
	var more := false
	for i in range(1, n + 1):
		var tile: Variant = tile_at(_last.lerp(_at, float(i) / n))
		if tile != null and stroke.add(tile):
			more = true
	_last = _at
	if not more:
		return
	for tile in stroke.tiles:
		if not _ghosts.has(tile):
			_ghosts[tile] = _ghost(tile)
	game.sound.effect("tap", 1.0 + 0.02 * mini(stroke.tiles.size(), 20), 0.35)
	game.buzz(0.15)


func _ghost(tile: Vector2i) -> Node3D:
	var node := Node3D.new()
	game.home.add_child(node)
	node.position = game.home.tile_middle(tile)
	if is_removing() or House.is_ours(what):
		var m := MeshKit.new(3)
		for i in 4:
			m.box(Vector3(0, 0.05, -0.44).rotated(Vector3.UP, i * PI * 0.5), Vector3(0.94, 0.03, 0.05) if i % 2 == 0 else Vector3(0.05, 0.03, 0.94), Paper.WARM if is_removing() else Paper.PAGE, Vector3.ZERO, 0.0)
		if what.begins_with("wall_"):
			for x: float in [-0.44, 0.44]:
				for z: float in [-0.44, 0.44]:
					m.box(Vector3(x, 0.55, z), Vector3(0.07, 1.1, 0.07), Paper.PAGE, Vector3.ZERO, 0.0)
		game.look.put(m, node, Vector3.ZERO, false)
	else:
		var part: MeshInstance3D = game.look.put_mesh(ObjectModels.get_mesh(Groundwork.picture_of(what)), node, Vector3.ZERO, false)
		part.set_instance_shader_parameter("ghost", 1.0)
	return node


func _drop_stroke() -> void:
	stroke = null
	for tile: Vector2i in _ghosts:
		_ghosts[tile].queue_free()
	_ghosts = {}


func _finish() -> void:
	var before := BuildUndo.look(game.sim)
	var fresh := stroke.tiles.filter(func(t: Vector2i) -> bool: return not House.is_room(game.sim, t)) if what.begins_with("wall_") else []
	var met: Array = House.plan(game.sim).joins.keys()
	var done := stroke.finish(game.sim, game.clock.now())
	undo.keep(game.sim, before)
	game.on_walls.sweep()
	var why := _why()
	var out := _make_way(fresh.filter(func(t: Vector2i) -> bool: return t in done))
	if out != "":
		why = out if why == "" else out + " " + why
	for uid: int in House.plan(game.sim).joins:
		if uid not in met and why in ["", out]:
			why += (" " if why != "" else "") + game.words.hints.house_joined % game.content.name_of(game.sim.by_uid(uid).id).get_slice(" ", 0).to_lower()
	_drop_stroke()
	if not done.is_empty():
		game.sim.mark_seen("ground_drawn")
		if not is_removing():
			game.sim.mark_seen(_step())
		if House.is_ours(what):
			game.sim.mark_seen("house_drawn")
		game.home.refresh()
		if House.is_ours(what):
			game.home.houses.pop(done)
		show_drawn(done, what)
	elif why != "":
		game.sound.effect("tap", 0.7, 0.7)
	if why != "":
		game.hud.say(why, 4.0)
	_mark_out()


## What was drawn is seen, heard and felt, wherever it was chosen.
func show_drawn(done: Array, of: String) -> void:
	var where := Vector3.ZERO
	for tile: Vector2i in done:
		where += game.home.tile_middle(tile) / done.size()
		for thing: Dictionary in [Groundwork.at(game.sim, tile), game.sim.item_at(tile, true), Land.at(game.sim, tile)]:
			if not thing.is_empty():
				game.home.pop(int(thing.uid), 0.10)
	game.hands.puff(game.home.to_global(where), 0.8)
	match MATTER.get(of, "earth"):
		"wood": game.sound.effect("place", 1.0, 0.9)
		"stone": game.sound.effect("place_stone", 1.0, 0.9)
		_: game.sound.effect("plant" if not of.begins_with(Groundwork.REMOVE) else "scoop", 1.0, 0.9)
	game.buzz(0.5)
	game.hands._make_room()  # Nobody stays, or walks on to, where there is nothing to stand on.


## What grew where there is a room now goes out into the garden, with the same Undo as the room. Returns what to say of it.
func _make_way(tiles: Array) -> String:
	var plan := House.moves_out(game.sim, tiles)
	if plan.moves.is_empty() and plan.stow.is_empty() or things._is_busy_there(plan.moves):
		return ""
	game.home.refresh()
	things._carry_out(plan)
	undo.join_before()
	var hints: Dictionary = game.words.hints
	if plan.stow.is_empty():
		return hints.house_plant_out % game.content.name_of(plan.moves[0].thing.id).to_lower() if plan.moves.size() == 1 else hints.house_plants_out
	return hints.house_plants_kept if plan.moves.is_empty() else hints.house_plants_both


## The last thing drawn is as it was before, and what it took or gave with it.
func go_back() -> void:
	if undo.is_of_things(game.sim):
		if not things.go_back():
			game.sound.effect("tap", 0.7, 0.7)
			game.hud.say(game.words.hints.undo_not, 4.0)
		return
	if undo.is_of_shell(game.sim):
		if shell.go_back():
			game.sound.effect("pick", 0.9, 0.7)
			_mark_out()
		else:
			game.sound.effect("tap", 0.7, 0.7)
			game.hud.say(game.words.hints.undo_not, 4.0)
		return
	var both := undo.is_joined(game.sim)
	var tiles := undo.back(game.sim)
	if tiles.is_empty():
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(game.words.hints.undo_not, 4.0)
		return
	game.home.refresh()
	if both and not things.go_back():  # The house stands again, and what was upstairs has been used meanwhile.
		game.hud.say(game.words.hints.undo_not, 4.0)
	game.home.houses.pop(tiles)
	var where := Vector3.ZERO
	for tile in tiles:
		where += game.home.tile_middle(tile) / tiles.size()
	game.hands.puff(game.home.to_global(where), 0.6)
	game.sound.effect("pick", 0.9, 0.7)
	game.buzz(0.3)
	game.hands._make_room()
	if not on:  # A square that was changed by holding it.
		return
	if not is_removing():
		_settle()
	_mark_out()


## There is no more ground to be had, and what can still be built instead.
func no_more_ground() -> String:
	var said: Dictionary = game.words.hints.ground_most
	var squares := House.map(game.sim).size()
	return said.room if squares == 0 else said.up if squares < Grown.houses(game.sim.state.home.terraces) else said.full


## How many squares of boards can still be laid, in words.
func squares_left() -> String:
	var n: int = Land.MOST - Land.map(game.sim).size()
	return "%d more square%s" % [n, "" if n == 1 else "s"]


## Why some of it was not drawn, if the player would wonder.
func _why() -> String:
	var hints: Dictionary = game.words.hints
	var short := stroke.short_of()
	if short in Materials.MADE and what in Groundwork.SURFACES:
		return "%s %s" % [hints.ground_planks, game.where_from(short)]
	if short in Materials.FOUND + Materials.MADE:  # Where it is found is what they need to know.
		return "%s %s" % [game.words.home.stuff[short], game.where_from(short)]
	if short != "":
		return "%s %s" % [hints.ground_short % Satchel.list({short: 2}).get_slice(" ", 1), game.where_from(short)]
	var said := {"most": no_more_ground(), "used": hints.land_used, "full": hints.house_full if is_high() else hints.ground_roots if what == "stone" else hints.land_full, "far": hints.ground_far,
		"tall": hints.house_tall, "wet": hints.house_wet, "many": hints.house_most, "bare": hints.house_bare,
		"stairs": hints.house_stairs, "above": hints.house_above, "under": hints.house_under}
	for reason: String in said:
		if reason in stroke.refused.values() and (reason != "far" or stroke.tiles.is_empty()):
			return said[reason]
	if stroke.tiles.is_empty() and ends_at(_at):
		return hints.ground_ends
	return _how() if stroke.tiles.is_empty() else ""


## Whether this is at the edge of a part of the garden, or just past it, with no room for boards there, though there is elsewhere.
func ends_at(at: Vector2) -> bool:
	if what not in Groundwork.SURFACES or is_removing() or not Land.can_grow(game.sim):
		return false
	var inv: Transform3D = game.home.global_transform.affine_inverse()
	var o: Vector3 = inv * game.view.project_ray_origin(at)
	var d: Vector3 = inv.basis * game.view.project_ray_normal(at)
	var high := -INF
	var found := ""
	for level: String in game.sim.state.home.terraces:
		var far: float = (game.home.height_of(level) - o.y) / minf(d.y, -0.001)
		var p := o + d * far
		var tile := Vector2i(floori(p.x + 3.3), floori(p.z + 6.0 - Home.FRONT))
		if far > 0.0 and Content.rect_of(level).grow(1).has_point(tile) and game.home.height_of(level) > high:
			high = game.home.height_of(level)
			found = level
			if Content.rect_of(level).grow(-1).has_point(tile):  # Well inside it, where there is no edge.
				found = ""
	return found != "" and not Content.land_tiles(found).any(func(t: Vector2i) -> bool: return Land.fits(game.sim, Land.BOARDS, t))


## What to do with what is chosen, in one line.
func _how() -> String:
	var how: Dictionary = game.words.hints.build_how
	if tab == THINGS:
		return game.words.things.which if is_removing() else how.Things
	if what == House.WHOLE:
		return game.words.hints.whole_house
	if what in [ShellTools.RAISE, ShellTools.LOWER, ShellTools.PAINT]:
		return how[what]
	if is_removing():
		return how.remove if tab == 0 else how.remove_house
	if tab == 3 and House.plan(game.sim).sides.is_empty():  # A roof on posts has none either.
		return game.words.hints.house_no_wall
	if tab == 2 and House.map(game.sim).is_empty():
		return how.no_room
	if what == "boards" and Land.can_grow(game.sim):
		return how.Boards.format({"squares": squares_left()})
	return how.stairs if what == "stairs" else how[TABS[tab]]


func _say_how() -> void:
	game.hud.say(_how(), 5.0)


## Said by itself until something has been drawn from this part of the tray.
func _tell_how() -> void:
	if tab == THINGS and is_removing():  # The tray says that itself.
		game.hud.hush()
	elif is_removing() or what in ["boards", ShellTools.RAISE, ShellTools.LOWER] or not game.sim.seen(_step()):
		_say_how()
	else:
		game.hud.hush()


func _step() -> String:
	return "drew_" + TABS[tab].to_lower()


# --- The tray -------------------------------------------------------------------------------------------------------


func _choose(spot: String) -> void:
	if spot == "done":
		close()
		return
	if spot == "tray":
		return
	if spot.begins_with(STUFF):  # What is counted has a card too. Back is to the same tab.
		close()
		game.cards.open(spot.trim_prefix(STUFF), "", open)
		return
	if spot == "floor":
		set_high(not high)
		return
	if spot == "undo":
		go_back()
		return
	if spot.begins_with("tab"):
		show_tab(int(spot.trim_prefix("tab")))
		game.sound.effect("page", 1.2, 0.4)
		return
	if tab == THINGS and spot != remover():
		things.act(spot)
		return
	if spot == ROOM:
		show_room()
		return
	if spot == ShellTools.PAINT:
		if not is_removing():
			_had[tab] = what if what != ShellTools.PAINT else "boards"
		what = spot
		_slide = 0.0
		shell.begin_paint()
		game.sound.effect("page", 1.2, 0.4)
		_mark_out()
		_say_how()
		return
	if spot == "back":
		_end_paint()
		what = _had[tab]
		game.sound.effect("page", 1.0, 0.4)
		_mark_out()
		return
	if spot.begins_with("band"):
		shell.band = int(spot.trim_prefix("band"))
		_slide = minf(_slide, _widest())
		game.sound.effect("tap", 1.1, 0.5)
		return
	if ShellTools.is_colour(spot):
		shell.paint(spot)
		return
	if spot == BED:
		close()
		game.satchel.open("", BED)
		return
	if spot == remover() and is_removing():
		what = _had[tab]
	else:
		if not is_removing():
			_had[tab] = what
		what = spot
		_slide = 0.0 if what in [House.REMOVE, House.WHOLE] else _slide
		if what.begins_with("roof_"):
			roof = what.trim_prefix("roof_")
	game.sound.effect("tap", 1.1, 0.5)
	_mark_out()
	_tell_how()


func _end_paint(zoom := -1.0) -> void:
	shell.end_paint(zoom)
	what = ""  # It never opens on the colours.
	_had[0] = "boards" if _had[0] == ShellTools.PAINT else _had[0]


func _pull() -> void:
	var down := _at - _from
	if not _slid and _box().has_point(_from) and down.y > Tray.PULLED and down.y > absf(down.x) * 1.2:
		var by := _finger
		close()
		_finger = by  # Until it lets go.
		return
	if absf(_at.x - _from.x) > SLIP:
		_slid = true
	if _slid:
		_slide = clampf(_slide_from - (_at.x - _from.x), 0.0, _widest())


func _widest() -> float:
	return maxf(0.0, choices().size() * _each() + 20.0 - _layer.get_viewport_rect().size.x)


## All of them side by side if they fit. Otherwise the last to show is cut in half, so that it's plain there are more.
func _each() -> float:
	var wide := _layer.get_viewport_rect().size.x - 20.0
	var least := maxf(Paper.pt(14) * 3.9, CHIP)
	var n := choices().size()
	if wide / n >= least * 0.95:
		return minf(84.0 * Paper.text, wide / n)
	return wide / (floorf(wide / least - 0.5) + 0.5)


## The tabs, and under them what there is to pay with.
func _head() -> float:
	return Tray.LIP + TAB + 4.0 + _purse_high()


func _purse_high() -> float:
	return maxf(38.0, Paper.pt(16) + 20.0)


func _high() -> float:
	return _head() + PICTURE + Paper.pt(15) + Paper.pt(13) + 14.0 + maxf(10.0, game.hud._safe.y)


## The tray as it lies on the screen now.
func _box() -> Rect2:
	var size := _layer.get_viewport_rect().size
	return Rect2(0, size.y - _high() * _out, size.x, _high() + 20.0)


## The button over the corner, as on every tray.
func _done_box() -> Rect2:
	var b := _box()
	return Rect2(Tray.closer_at(b.size.x, b.position.y) - Vector2.ONE * Tray.CLOSER, Vector2.ONE * Tray.CLOSER * 2.0)


func _remove_box() -> Rect2:
	var b := _box()
	var wide := _bold.get_string_size("Remove", HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(16)).x + 26.0
	return Rect2(b.size.x - wide - Tray.PAD, b.position.y + Tray.LIP + TAB + 7.0, wide, _purse_high() - 6.0)


func _chip_box(i: int) -> Rect2:
	return Rect2(10.0 + i * _each() - _slide, _box().position.y + _head(), _each(), _high() - _head() - maxf(10.0, game.hud._safe.y))


func _tab_box(i: int) -> Rect2:
	var b := _box()
	var wide := (b.size.x - Tray.PAD * 2.0 + 6.0) / tabs().size()
	return Rect2(Tray.PAD + tabs().find(i) * wide, b.position.y + Tray.LIP + 2.0, wide - 6.0, TAB)


## The parts of the shell, while it is painted: itself and its two bands.
func _band_box(i: int) -> Rect2:
	var end := _remove_box()
	var wide := minf((end.position.x - Tray.PAD * 2.0) / ShellTools.PARTS.size(), _bold.get_string_size(ShellTools.CALLED[0], HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(16)).x + 28.0)
	return Rect2(Tray.PAD + ShellTools.PARTS.find(i) * wide, end.position.y, wide - 6.0, end.size.y)


## The button above the tray that changes floors, or nothing where there is only one to draw on.
func _floor_box() -> Rect2:
	if tab not in [1, 3, THINGS] or not has_floors() or tab != 1 and House.floors(game.sim).is_empty():
		return Rect2()
	var wide := _bold.get_string_size(FLOORS[0], HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(17)).x + 44.0
	var high := maxf(Tray.CLOSER * 2.0, Paper.pt(17) + 18.0)
	return Rect2(_done_box().end.x + 10.0 if Tray.left else _done_box().position.x - 10.0 - wide, _box().position.y - 10.0 - high, wide, high)


## The button that takes back what was drawn last, across from that one, or nothing while there is nothing to take back.
func _undo_box() -> Rect2:
	if not undo.can(game.sim):
		return Rect2()
	var b := _box()
	var tall := maxf(Tray.CLOSER * 2.0, Paper.pt(17) + 18.0)
	var wide := _bold.get_string_size("Undo", HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(17)).x + 48.0
	var box := Rect2(b.size.x - Tray.PAD - wide if Tray.left else Tray.PAD, b.position.y - 10.0 - tall, wide, tall)
	if _floor_box().has_area() and _floor_box().grow(8.0).intersects(box):  # Large words leave no room for both side by side.
		box.position.y = _floor_box().position.y - 10.0 - tall
	return box


## What on the tray lies under a finger: "done", "undo", "remove", "tab0" and on, something to draw with or "".
func _spot(at: Vector2) -> String:
	if _floor_box().has_area() and _floor_box().grow(4.0).has_point(at):
		return "floor"
	if _undo_box().has_area() and _undo_box().grow(4.0).has_point(at):
		return "undo"
	for i: int in tabs():
		if _tab_box(i).grow_individual(3, 6, 3, 2).has_point(at):
			return "tab%d" % i
	if _done_box().grow(4.0).has_point(at):
		return "done"
	if shell.painting:
		if _remove_box().grow_individual(6, 2, 14, 4).has_point(at):
			return "back"
		for i: int in ShellTools.PARTS:
			if _band_box(i).grow_individual(2, 2, 2, 4).has_point(at):
				return "band%d" % i
	elif remover() != "" and _remove_box().grow_individual(6, 2, 14, 4).has_point(at):
		return remover()
	for each: Array in _counted:
		if on and each[1].has_point(at):
			return STUFF + each[0]
	var all := choices()
	for i in all.size():
		if _chip_box(i).has_point(at):
			return all[i]
	return ""


func _text(font: Font, at: Vector2, words: String, points: int, color: Color, centred := 0.0) -> void:
	_layer.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_CENTER if centred > 0.0 else HORIZONTAL_ALIGNMENT_LEFT, centred if centred > 0.0 else -1.0, points, color)


func _draw_tray() -> void:
	var b := _box()
	var pictures: Dictionary = game.hud.thumbs
	Tray.lay(_layer, b)
	for i: int in tabs():
		var box := _tab_box(i)
		var points := _fitting(TABS[i], mini(Paper.pt(16), 20), box.size.x - 8.0)
		Tray.well(_layer, box, i == tab, _pressed == "tab%d" % i)
		_text(_bold, Vector2(box.position.x, box.get_center().y + points * 0.33), TABS[i], points, Cloth.CREAM, box.size.x)
	var other := _floor_box()
	if other.has_area():
		Tray.well(_layer, other, true, _pressed == "floor")
		var tip := Vector2(other.position.x + 17.0, other.get_center().y)
		var way := 5.0 if high else -5.0
		_layer.draw_polyline(PackedVector2Array([tip + Vector2(-6, -way * 0.6), tip + Vector2(0, way * 0.6), tip + Vector2(6, -way * 0.6)]), Cloth.CREAM, 2.6, true)
		_text(_bold, Vector2(other.position.x + 20.0, other.get_center().y + Paper.pt(17) * 0.33), FLOORS[int(not high)], Paper.pt(17), Cloth.CREAM, other.size.x - 24.0)
	var back := _undo_box()
	if back.has_area():
		Tray.well(_layer, back, true, _pressed == "undo")
		var c := Vector2(back.position.x + 20.0, back.get_center().y)
		var bend := PackedVector2Array([c + Vector2(-5, -4)])
		for i in 9:
			bend.append(c + Vector2(2, 1) + Vector2.from_angle(lerpf(-PI * 0.5, PI * 0.5, i / 8.0)) * 5.0)
		bend.append(c + Vector2(-4, 6))
		_layer.draw_polyline(bend, Cloth.CREAM, 2.6, true)
		_layer.draw_polyline(PackedVector2Array([c + Vector2(-2, -8), c + Vector2(-6, -4), c + Vector2(-2, 0)]), Cloth.CREAM, 2.6, true)
		_text(_bold, Vector2(back.position.x + 32.0, back.get_center().y + Paper.pt(17) * 0.33), "Undo", Paper.pt(17), Cloth.CREAM)
	Glyphs.closer(_layer, _done_box().get_center(), "tick", _pressed == "done")
	# What there is to pay with.
	var bag: Dictionary = game.sim.state.bag.materials
	var after := stroke.cost() if stroke else {}
	var x := Tray.PAD - 3.0
	var y := b.position.y + Tray.LIP + TAB + 4.0 + _purse_high() * 0.5
	var side := 34.0
	if tab == THINGS:
		var room := (_remove_box().position.x if remover() != "" else b.size.x) - Tray.PAD * 2.0
		var size := _fitting(things.line(), Paper.pt(16), room)
		_text(_bold, Vector2(Tray.PAD + 2.0, y + size * 0.35), things.line(), size, Cloth.CREAM)
	_counted = []
	for m: String in _purse():
		if pictures.get(m):
			var tall := side * Tray.size_of(m)
			_layer.draw_texture_rect(pictures[m], Rect2(x + (side - tall) * 0.5, y - tall * 0.5, tall, tall), false)
		var n := str(int(bag.get(m, 0)) - int(after.get(m, 0)))
		_text(_plain, Vector2(x + side + 1.0, y + Paper.pt(15) * 0.35), n, Paper.pt(15), Cloth.THREAD if after.has(m) else Cloth.CREAM)
		var wide := side + _plain.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(15)).x
		_counted.append([m, Rect2(x - 4.0, y - 20.0, wide + 10.0, 40.0)])
		x += wide + 11.0
	if shell.painting:
		for i: int in ShellTools.PARTS:
			var band := _band_box(i)
			Tray.well(_layer, band, i == shell.band, _pressed == "band%d" % i)
			var size := _fitting(ShellTools.CALLED[i], Paper.pt(16), band.size.x - 10.0)
			_text(_bold, Vector2(band.position.x, band.get_center().y + size * 0.33), ShellTools.CALLED[i], size, Cloth.CREAM, band.size.x)
		var end := _remove_box()
		Tray.well(_layer, end, false, _pressed == "back")
		_text(_bold, Vector2(end.position.x, end.get_center().y + Paper.pt(16) * 0.33), "Back", Paper.pt(16), Cloth.CREAM, end.size.x)
	elif remover() != "":
		var box := _remove_box()
		Tray.well(_layer, box, is_removing(), _pressed == remover())
		_text(_bold, Vector2(box.position.x, box.get_center().y + Paper.pt(16) * 0.33), "Remove", Paper.pt(16), Cloth.CREAM, box.size.x)
	var all := choices()
	for i in all.size():
		var id: String = all[i]
		var box := _chip_box(i)
		if box.end.x < 0.0 or box.position.x > b.size.x:
			continue
		if id == what or shell.is_on(id):
			Tray.well(_layer, box.grow_individual(-2, 2, -2, -1), true)
		if tab == THINGS:
			_draw_thing_chip(id, box)
			continue
		if id == House.WHOLE:
			_draw_house(box)
		elif id == ROOM:
			_draw_room(box)
		elif _is_shells(id):
			shell.draw(_layer, id, Vector2(box.get_center().x, box.position.y + 2.0 + PICTURE * 0.5), pictures.get("gift:" + id.trim_prefix(ShellTools.COLOUR)))
		var picture: Texture2D = _picture(id) if id not in [House.WHOLE, ROOM] and not _is_shells(id) else null
		if picture:
			_layer.draw_texture_rect(picture, Rect2(box.get_center().x - PICTURE * 0.5, box.position.y + 2.0, PICTURE, PICTURE), false)
		var line := box.position.y + PICTURE + Paper.pt(14) + 1.0
		var points := Paper.pt(15)
		var called: String = shell.name_of(id) if ShellTools.is_colour(id) else NAMES[id]
		points = _fitting(called, points, box.size.x - 8.0)
		_text(_bold, Vector2(box.position.x, line), called, points, Cloth.CREAM, box.size.x)
		var wants := _wants(id)
		if not wants.is_empty():
			Tray.cost(_layer, _plain, Vector2(box.get_center().x, line + Paper.pt(10)), box.size.x - 8.0, wants, pictures, bag)
		elif _price(id) != "":
			var small := Paper.pt(12)
			while small > 11 and _plain.get_string_size(_price(id), HORIZONTAL_ALIGNMENT_LEFT, -1, small).x > box.size.x - 6.0:
				small -= 1
			_text(_plain, Vector2(box.position.x, line + Paper.pt(14)), _price(id), small, Cloth.SOFT, box.size.x)
	Tray.fade(_layer, b.position.y, b.position.y + _head(), b.position.y + _high(), b.size.x, _slide > 1.0, _slide < _widest() - 1.0)
	if stroke and not stroke.tiles.is_empty():
		_draw_pill()


## The size at which these words are no wider than this.
func _fitting(words: String, points: int, wide: float) -> int:
	while points > 11 and _bold.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > wide:
		points -= 1
	return points


func _draw_thing_chip(id: String, box: Rect2) -> void:
	if things.is_lit(id) or _pressed == id:
		Tray.well(_layer, box.grow_individual(-2, 2, -2, -1), things.is_lit(id), _pressed == id)
	things.draw_picture(_layer, id, Rect2(box.get_center().x - PICTURE * 0.5, box.position.y + 2.0, PICTURE, PICTURE))
	var called := things.name_of(id)
	_text(_bold, Vector2(box.position.x, box.position.y + PICTURE + Paper.pt(14) + 1.0), called, _fitting(called, Paper.pt(15), box.size.x - 8.0), Cloth.CREAM, box.size.x)


## What is counted at the top: what this is made of if that is found at one place only, and otherwise the plain three. There is
## no room for all of them beside the buttons.
func _purse() -> Array:
	if tab == THINGS or shell.painting:
		return []
	if not House.is_ours(what) or is_removing():
		if what == "brick_path":
			return game.content.objects[what].cost.keys()
		return Materials.PLAIN + (["planks"] if Groundwork.needs_planks(game.sim) or int(game.sim.state.bag.materials.get("planks", 0)) > 0 else [])
	var kinds := House.cost_of(_brush()).keys()
	return kinds if kinds.any(func(m: String) -> bool: return m in Materials.FOUND + Materials.MADE) else Materials.PLAIN


## A gable, and an arrow down through it.
func _draw_house(box: Rect2) -> void:
	var c := Vector2(box.get_center().x, box.position.y + 2.0 + PICTURE * 0.5)
	_layer.draw_polyline(PackedVector2Array([c + Vector2(-12, 0), c + Vector2(-12, 16), c + Vector2(12, 16), c + Vector2(12, 0)]), Cloth.CREAM, 3.0, true)
	_layer.draw_polyline(PackedVector2Array([c + Vector2(-18, 2), c + Vector2(0, -15), c + Vector2(18, 2)]), Cloth.CREAM, 3.0, true)
	_layer.draw_line(c + Vector2(0, -5), c + Vector2(0, 7), Cloth.CREAM, 3.0, true)
	_layer.draw_polyline(PackedVector2Array([c + Vector2(-5, 3), c + Vector2(0, 9), c + Vector2(5, 3)]), Cloth.CREAM, 3.0, true)


## A piece of ground, and a dotted one beside it.
func _draw_room(box: Rect2) -> void:
	var c := Vector2(box.get_center().x, box.position.y + 2.0 + PICTURE * 0.5)
	_layer.draw_rect(Rect2(c + Vector2(-20, -9), Vector2(19, 19)), Color("7fa65a"))
	_layer.draw_rect(Rect2(c + Vector2(-20, -9), Vector2(19, 19)), Cloth.CREAM, false, 2.6)
	for side: Array in [[Vector2(3, -9), Vector2(21, -9)], [Vector2(3, 10), Vector2(21, 10)], [Vector2(21, -9), Vector2(21, 10)]]:
		_layer.draw_dashed_line(c + side[0], c + side[1], Cloth.CREAM, 2.6, 4.0)
	_layer.draw_line(c + Vector2(6, 0.5), c + Vector2(17, 0.5), Cloth.CREAM, 2.6, true)
	_layer.draw_line(c + Vector2(11.5, -5), c + Vector2(11.5, 6), Cloth.CREAM, 2.6, true)


func _picture(id: String) -> Texture2D:
	if id == BED:
		return game.satchel.picture_of(BED)
	if tab == 0:
		return game.satchel.picture_of(Groundwork.picture_of(id))
	var key := "house:" + id
	var tall := 0.9 if tab == 2 and id != "roof_shell" else HouseView.STOREY
	if id == House.BALCONY:
		tall = 1.2
	if not game.hud.thumbs.has(key) and not game.hud.thumbs.is_empty():
		Thumbs.add(game.hud.thumbs, game.look, self, key, [[HouseView.sample(id)], 1.5 if tab == 2 else 2.2, tall], null)
	return game.hud.thumbs.get(key)


## What one of these costs, or nothing for what is free, ready or made several at a time.
func _wants(id: String) -> Dictionary:
	if id == BED:
		return Either.price(game.sim, BED)
	if _is_shells(id) or id.begins_with("side_") or id in ["stairs", House.WHOLE, ROOM] or id in Groundwork.PIECES:
		return {}
	if id.begins_with("roof_") or id == House.BALCONY:
		return House.cost_of(id)
	if id.begins_with("wall_"):
		var takes_it := House.cost_of("%s+%s" % [id, roof])  # A new square comes with its roof.
		if is_high():  # With its floor.
			House._sum(takes_it, House.FLOOR)
		return takes_it
	return Groundwork.PLANKS if id == "boards" and Groundwork.needs_planks(game.sim) else Groundwork.COST[id]


func _is_shells(id: String) -> bool:
	return id in [ShellTools.RAISE, ShellTools.LOWER, ShellTools.PAINT] or ShellTools.is_colour(id)


func _price(id: String) -> String:
	if id == ROOM:
		var waits := Guide.more_room(game.sim)
		var left := int(waits.get("need", 0)) - int(waits.get("have", 0))
		return "%d new beach%s" % [left, "" if left == 1 else "es"] if left > 0 else ""
	if id in Groundwork.PIECES:
		var stored: int = game.sim.stored_count(id)
		var about: Dictionary = game.content.objects[id]
		return "%d ready" % stored if stored > 0 else "%s = %d" % [Satchel.list(Either.price(game.sim, id)), int(about.gives)]
	return Satchel.list(_wants(id))


## How many squares and what they take, over the finger.
func _draw_pill() -> void:
	var n := stroke.tiles.size()
	var words := "%d square%s" % [n, "" if n == 1 else "s"]
	var takes_it := {}
	var gives := {}
	var cost := stroke.cost()
	for id: String in cost:
		if int(cost[id]) > 0:
			takes_it[id] = cost[id]
		else:
			gives[id] = -int(cost[id])
	if not takes_it.is_empty():
		words += ", " + Satchel.list(takes_it)
	if not gives.is_empty():
		words += ", " + Satchel.list(gives) + " back"
	var points := Paper.pt(16)
	var wide := _bold.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + 24.0
	var tall := points + 14.0
	var size := _layer.get_viewport_rect().size
	var at := Vector2(clampf(_at.x - wide * 0.5, 8.0, maxf(8.0, size.x - wide - 8.0)), clampf(_at.y - 62.0 - tall, game.hud._safe.x + 8.0, size.y))
	Tray.well(_layer, Rect2(at, Vector2(wide, tall)), true)
	_text(_bold, at + Vector2(0, tall * 0.5 + points * 0.33), words, points, Paper.PAGE, wide)


## A glazed disc with a trowel on it.
func _draw_button() -> void:
	Glyphs.put(_button, "build", Vector2.ONE * R)
