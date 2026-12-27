extends HomeSet
## A lamp on the player's own pot, a picture in sea glass, their own painting in a frame with shells, and dried fruit on a
## rope. The rules for dried fruit are in core/dried.gd.

const Drawn := preload("res://look/models/home/glow.gd")
const LOOKS_EVERY := 2.0  ## Seconds between two looks at the sun and at what hangs drying.

var _wait := 0.0


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match Hanging.of(thing.id):
		"pot_lamp":
			game.sound.effect("lamp_on" if game.sim.switch(thing) else "lamp_off", 1.0, 0.9)
			game.buzz(0.15)
			game.home.refresh()
			used(thing)
		"coloured_window":
			go_to(thing, _next.bind(thing))
		"framed_painting":
			go_to(thing, _look_closer.bind(thing))
		"fruit_garland":
			go_to(thing, _swing.bind(thing))
		_:
			return false
	return true


func _next(thing: Dictionary) -> void:
	var at := Drawn.DESIGNS.find(Drawn.design_of(thing))
	gesture("tie", 0.6)
	game.sound.effect("clink", 1.0 + 0.08 * at, 0.7)
	game.buzz(0.15)
	keep(thing, "design", Drawn.DESIGNS[(at + 1) % Drawn.DESIGNS.size()])


## Everybody straightens a picture that was straight already.
func _look_closer(thing: Dictionary) -> void:
	gesture("pat", 0.5)
	game.sound.effect("knock", 1.5, 0.35)
	_rock(thing, Vector3(0, Hanging.EYE if Hanging.is_on_wall(game.sim, thing) else 0.0, 0), 0.05 if Hanging.is_on_wall(game.sim, thing) else 0.025, 0.2)
	if Paintings.of_thing(thing) != "" and not game.sim.seen("said:shell_frame"):
		game.sim.mark_seen("said:shell_frame")
		say("closer")


func _swing(thing: Dictionary) -> void:
	gesture("pat", 0.5)
	game.sound.effect("rustle", 1.15, 0.8)
	game.buzz(0.1)
	_rock(thing, Vector3(0, 1.64, 0), 0.075, 0.26)


## A few swings about a point of it, each smaller than the last.
func _rock(thing: Dictionary, middle: Vector3, far: float, each: float) -> void:
	var node := node_of(thing)
	var rest: Transform3D = game.home.rest_of(thing)
	var t: Tween = game.home.move(int(thing.uid)).set_trans(Tween.TRANS_SINE)
	var lean := func(a: float) -> void:
		var turned := rest.basis * Basis(Vector3.BACK, a)
		node.transform = Transform3D(turned, rest * middle - turned * middle)
	var from := 0.0
	for part: float in [1.0, -0.65, 0.35, 0.0]:
		t.tween_method(lean, from, far * part, each)
		from = far * part


## Now and then: a window has nothing behind it once the sun is down, and the first fruit that has dried is worth an idea.
func step(dt: float) -> void:
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = LOOKS_EVERY
	var dark: bool = game.light_now() in ["dusk", "night"]
	if dark != Drawn.dark:
		Drawn.dark = dark
		if game.sim.state.home.items.any(func(item: Dictionary) -> bool: return item.id == "coloured_window"):
			game.home.refresh()
	if not game.sim.seen(Dried.HAD) and not Dried.hanging(game.sim).is_empty():
		game.sim.mark_seen(Dried.HAD)


func new_home() -> void:
	_wait = 0.0
