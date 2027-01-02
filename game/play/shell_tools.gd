class_name ShellTools
extends RefCounted
## Raising and lowering the ground of the larger shell, and painting either: the shell itself, and its bands. Both are on the first tab of the Build
## tray (play/build_tray.gd). The rules are in core/shell.gd. Nothing here costs anything, and all of it can be undone.

const RAISE := "raise_ground"
const LOWER := "lower_ground"
const PAINT := "paint_shell"
const BY := {RAISE: 1, LOWER: -1}
const COLOUR := "paint_"  ## Before a colour (Shell.is_colour).
const OWN := "paint_"  ## The colour that part came with.
const PARTS := [Shell.ITSELF, 0, 1]  ## As they lie on the tray.
const CALLED := ["Wide band", "Thin band", "Shell"]
const NAMES := {"fan_flower": "Lilac", "russet": "Rust", "sea": "Sea green", "deep": "Deep blue", "coral": "Coral", "sun": "Gold", "plum": "Plum",
	"pigface": "Old rose", "sea_spinach": "Green", "lilly_pilly": "Crimson", "moonflower": "White", "taro": "Mauve", "sea_daisy": "Yellow", "beach_glory": "Violet", "ginger": "Red", "banksia": "Copper",
	"paper_daisy": "Straw", "coast_rosemary": "Grey-blue", "silver_grass": "Silver", "finger_lime": "Lime", "coconut": "Brown", "pandanus": "Apricot", "grass_tree": "Sand", "coral_daisy": "Salmon",
	"blue_glory": "Blue", "blush_moonflower": "Blush", "plum_ginger": "Wine", "sky_daisy": "Pale blue", "lagoon_daisy": "Turquoise", "midnight_glory": "Ink"}
const CLEARED := 3  ## Pieces of ground, all of which show clean shell.
const FROM := {"zoom": 2.2, "turn": -0.62, "tilt": -0.04, "slide": Vector3.ZERO}  ## Where both bands are in view.

var game: Node
var tray: BuildTray
var painting := false  ## The colours lie on the tray.
var band := 0  ## Which part is being painted: a band, or Shell.ITSELF.
var _was := {}  ## How the player had the view.


func _init(main: Node, on: BuildTray) -> void:
	game = main
	tray = on


## What the tray has of this now.
func choices() -> Array:
	var out := [RAISE, LOWER] if Shell.is_second(game.sim.state) else []
	if game.sim.state.home.terraces.size() >= CLEARED:
		out.append(PAINT)
	return out


## What the part that is being painted came with, the six that everybody has, and the flowers that have been picked.
func colours() -> Array:
	var out := (Shell.PAINTS.keys() + Colours.known(game.sim)).map(func(id: String) -> String: return COLOUR + id)
	return [OWN] + out if band == Shell.ITSELF or not Shell.PAINTS.has(_came_with()) else out


func _came_with() -> String:
	return "" if band == Shell.ITSELF else Shell.came_with(Shell.nth(game.sim.state))[band]


func name_of(id: String) -> String:
	return ("Cream" if band == Shell.ITSELF else "Its own") if id == OWN else NAMES[id.trim_prefix(COLOUR)]


static func is_colour(id: String) -> bool:
	return id == OWN or id.begins_with(COLOUR) and Shell.is_colour(id.trim_prefix(COLOUR))


## Whether that colour is on the part that is being painted.
func is_on(id: String) -> bool:
	return is_colour(id) and Shell.part(game.sim.state, band) == (_came_with() if id == OWN else id.trim_prefix(COLOUR))


# --- Paint ----------------------------------------------------------------------------------------------------------


func begin_paint() -> void:
	painting = true
	band = PARTS[0]
	_was = game.view.kept()
	var to := FROM.duplicate()
	to.slide = game.home.global_basis * Vector3(-1.0, 0.0, -8.0)  # The larger one's spire stands far back.
	to.zoom = minf(to.zoom, game.view.limits()[1])
	game.view.glide(to, 0.8)


## `zoom` is where that goes when the whole tray closes.
func end_paint(zoom := -1.0) -> void:
	painting = false
	if zoom > 0.0:
		_was.zoom = zoom
	game.view.glide(_was, 0.6)


func paint(id: String) -> void:
	var before: Dictionary = game.sim.state.shell.duplicate(true)
	if not Shell.set_paint(game.sim, band, id.trim_prefix(COLOUR)):
		return
	_did(before)
	game.home.refresh()  # All of it at once: the crab's own part changes by itself.
	game.sound.effect("water", 1.4, 0.6)
	game.buzz(0.3)


# --- Height ---------------------------------------------------------------------------------------------------------


## The pieces of ground that can go further that way.
func that_can(way: String) -> Array:
	return game.sim.state.home.terraces.filter(func(id: String) -> bool: return Shell.can_step(game.sim.state, id, BY[way]))


## One step up or down for the piece of ground that was touched, with all that stands on it.
func step(way: String, tile: Vector2i) -> void:
	var level: String = game.sim.terrace_of(tile)
	if level == "":
		level = Land.level_at(game.sim, tile)
	var before: Dictionary = game.sim.state.shell.duplicate(true)
	if not Shell.step(game.sim, level, BY[way]):
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(game.words.hints.shell_fixed if level == Shell.FIXED else game.words.hints.shell_top if way == RAISE else game.words.hints.shell_bottom, 4.0)
		return
	_did(before)
	_settle(level)


func _did(before: Dictionary) -> void:
	tray.undo.add(game.sim, {"shell": before, "shell_now": game.sim.state.shell.duplicate(true)})


## Takes back the last of it.
func go_back() -> bool:
	var before: Dictionary = game.sim.state.shell.steps.duplicate()
	if not tray.undo.shell_back(game.sim):
		return false
	game.home.refresh()
	for level: String in Shell.SECOND:
		if before.get(level, 0) != game.sim.state.shell.steps.get(level, 0):
			_settle(level)
	return true


## Everything that stands there is where the ground is now, and dust comes out from under the edge.
func _settle(level: String) -> void:
	game.home.refresh()
	game.hands._make_room()
	var b := Home._bounds(level)
	for at: Vector2 in [b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]:
		game.hands.puff(game.home.to_global(Vector3(at.x, game.home.height_of(level) - 0.2, at.y)), 0.7)
	game.sound.effect("place_stone", 0.75, 1.0)
	game.buzz(0.5)


# --- Pictures -------------------------------------------------------------------------------------------------------


## `flower` is the picture of the one a colour comes from: two colours can look the same to somebody.
func draw(on: CanvasItem, id: String, c: Vector2, flower: Texture2D = null) -> void:
	if is_colour(id):
		var colour := Shell.CREAM if id == OWN and band == Shell.ITSELF else Shell.colour(_came_with() if id == OWN else id.trim_prefix(COLOUR))
		on.draw_circle(c, 17.0, colour, true, -1.0, true)
		on.draw_arc(c + Vector2(-1, -1), 11.0, PI * 1.05, PI * 1.45, 12, colour.lightened(0.45), 3.0, true)
		on.draw_arc(c, 17.0, 0.0, TAU, 40, Cloth.CREAM, 2.4, true)
		if flower:
			var by := c + Vector2(14, 10)
			on.draw_circle(by, 11.5, Cloth.CREAM, true, -1.0, true)
			on.draw_texture_rect(flower, Rect2(by - Vector2(10, 10.5), Vector2(20, 20)), false)
		return
	if id == PAINT:
		on.draw_circle(c, 17.0, Color("e9d8bf"), true, -1.0, true)
		on.draw_arc(c, 13.0, 0.0, TAU, 40, Color(Shell.PAINTS.russet), 5.0, true)
		on.draw_arc(c, 5.5, 0.0, TAU, 24, Color(Shell.PAINTS.sea), 4.0, true)
		on.draw_arc(c, 17.0, 0.0, TAU, 40, Cloth.CREAM, 2.4, true)
		return
	var up := -1.0 if id == RAISE else 1.0
	on.draw_rect(Rect2(c + Vector2(-19, 5), Vector2(38, 9)), Color("7fa65a"))
	on.draw_rect(Rect2(c + Vector2(-19, 5), Vector2(38, 9)), Cloth.CREAM, false, 2.6)
	on.draw_line(c + Vector2(0, -1), c + Vector2(0, -17), Cloth.CREAM, 2.8, true)
	var tip := c + Vector2(0, -9.0 + up * 8.5)
	on.draw_polyline(PackedVector2Array([tip + Vector2(-6, -up * 6), tip, tip + Vector2(6, -up * 6)]), Cloth.CREAM, 2.8, true)
