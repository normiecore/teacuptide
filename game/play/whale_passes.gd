class_name WhalePasses
extends RefCounted
## The whale that passes by, and drops that fall from a can or a wet shell. main.gd says when.

var game: Node
var _whale_yaw := 0.0
var _drop_to := Vector3.ZERO
var _drop_from: Variant = null  ## Where they fall from, if it isn't the player's own can.


func _init(of: Node) -> void:
	game = of


## A second of drops falling somewhere.
func drip(to: Vector3, from: Variant = null) -> void:
	_drop_from = from
	game._drop_t = 0.0
	_drop_to = to


func _start_whale() -> void:
	if game._whale_t >= 0.0 or game.shore:
		return
	game._whale_t = 0.0
	game._whale_hidden = false
	_whale_yaw = game.crab.yaw() - 0.56 + PI * 0.5
	game.sound.play("whale")
	game.caption("whale")


func _animate_whale(dt: float) -> void:
	if game._whale_t < 0.0:
		return
	game._whale_t += dt
	var u: float = game._whale_t / 34.0
	var way := Vector3(sin(_whale_yaw), 0, cos(_whale_yaw))
	var centre := Vector3(game.crab.position.x, 0, game.crab.position.z)
	var back := Vector3(-sin(_whale_yaw - PI * 0.5), 0, -cos(_whale_yaw - PI * 0.5))
	var shadow := centre + way * lerpf(-55.0, 55.0, u)
	game.look.set_whale_shadow(Vector2(shadow.x, shadow.z), _whale_yaw, smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.86, 1.0, u)) * 0.95)
	game._whale.position = centre + back * 20.0 + way * lerpf(-52.0, 50.0, u) + Vector3(0, 34.0 + 1.5 * sin(game._whale_t * 0.5), 0)
	game._whale.rotation = Vector3(-0.05, _whale_yaw, 0.12)
	game._whale.visible = not game._whale_hidden
	game.crab.look_at_point(game._whale.position, 1.0)
	# Let the shadow cross the garden first, then look up. Not from under a finger that is on the satchel.
	if not game._whale_hidden and game._whale_t > 11.0 and game._whale_t < 27.0 and game.mode in [game.Mode.HOME, game.Mode.LOOKING] and game.view.shot != "whale" and not game.hands.busy() and not game.build.on and not game.showing.is_on() and not game.hud.is_open() and not game.postcards.is_open() \
			and game.trying.id == "" and not game.satchel._touching:
		game.hud.close()
		game.view.shot = "whale"
		game.hud.show_satchel(false)
	elif game._whale_t >= 27.0 and game.view.shot == "whale":
		game.set_mode(game.mode)
	if u >= 1.0:
		_end_whale()


func _end_whale() -> void:
	game._whale_t = -1.0
	game._whale.visible = false
	game.look.set_whale_shadow(Vector2.ZERO, 0.0, 0.0)


func _animate_drops(dt: float) -> void:
	if game._drop_t < 0.0:
		return
	game._drop_t += dt
	var from: Vector3 = _drop_from if _drop_from != null else game.person.global_transform * Vector3(0.3, 0.75, 0.5)
	for i in game._drops.size():
		var t := fposmod(game._drop_t * 1.9 + i * 0.1, 1.0)
		game._drops[i].visible = game._drop_t < 1.1
		game._drops[i].global_position = from.lerp(_drop_to + Vector3(sin(i * 5.0) * 0.2, 0.1, cos(i * 3.0) * 0.2), t) + Vector3(0, 0.35 * t - 0.4 * t * t, 0)
	if game._drop_t >= 1.1:
		game._drop_t = -1.0
