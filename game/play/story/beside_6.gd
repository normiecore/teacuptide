extends StoryPart
## The bottles of the letters that lie on a shore from the first landing on, or at home when a part begins (core/shore_letters.gd). They
## are read and answered like those the tide brings: play/tides.gd.

const LOOKS := 1.5  ## Seconds between looking whether one should lie there.
const FRONT := Vector3(1.0, 0.0, 6.0)  ## Where it lies at home: by the front, where the spray comes up.

var _ashore: Node3D
var _home: Node3D
var _beach: Shore
var _where := ["", ""]  ## On which shore, and which of those at home.
var _tiles := [Vector2i.ZERO, Vector2i.ZERO]
var _look_in := 0.0
var _busy := false


func step(dt: float) -> void:
	_look_in -= dt
	if _look_in <= 0.0 and not _busy:
		_look_in = LOOKS
		_lay_ashore()
		_lay_at_home()
	for lies: Variant in [_ashore, _home]:
		if is_instance_valid(lies):
			var star: Node3D = lies.get_node("star")
			var s := (fposmod(game.time() + 0.9, 3.4) - 1.1) / 0.85
			star.visible = s > 0.0 and s < 1.0 and not _busy
			if star.visible:
				star.scale = Vector3.ONE * maxf(0.01, sin(s * PI))


func _lay_ashore() -> void:
	var area: Shore = null
	if game.shore and not game.together.away.on() and not game.sim.is_walking():  # Where the player is first: some shores hang together.
		var stands: Shore = game.ashore.part()
		for one: Shore in [stands] + game.shore.parts():
			if area == null and one and ShoreLetters.lies_on(game.sim, one.place):
				area = one
	if is_instance_valid(_ashore) and (area == null or _beach != area or _where[0] != area.place):
		_ashore.queue_free()
		_ashore = null
	if area == null or is_instance_valid(_ashore):
		return
	var tile: Vector2i = game.tides.spot_for(area, "letter")
	if tile.x < 0:
		return
	_beach = area
	_where[0] = area.place
	_tiles[0] = tile
	_ashore = _bottle(area, area.at(tile))


func _lay_at_home() -> void:
	var which := ShoreLetters.at_home(game.sim) if not game.together.away.on() else ""
	var there := is_instance_valid(_home)
	if there and (which == "" or _where[1] != which or not game.open_at_home(_tiles[1]) and game.walker.tile != _tiles[1]):
		_home.queue_free()
		_home = null
		there = false
	if which == "" or there:
		return
	_where[1] = which
	_tiles[1] = game.free_tile_near(game.home.tile_at(FRONT))
	_home = _bottle(game.home, game.home.tile_middle(_tiles[1]))


func _bottle(on: Node3D, at: Vector3) -> Node3D:
	var lies := Node3D.new()
	on.add_child(lies)
	lies.position = at
	lies.rotation.y = 0.5
	Gather.edge(game.look.put_mesh(TideModels.find("bottle"), lies), game.look)
	var star := Shore._star()
	star.name = "star"
	star.position = Vector3(0, 0.42, 0)
	star.visible = false
	lies.add_child(star)
	return lies


func _here() -> Node3D:
	var lies: Variant = _ashore if game.shore else _home
	return lies if is_instance_valid(lies) else null


func gap(at: Vector2) -> float:
	var lies := _here()
	if lies == null or _busy:
		return INF
	var near: float = game.screen_gap(lies.global_position + Vector3(0, 0.15, 0), at)
	return near if near < game.REACH * 1.15 else INF


func tap(_at: Vector2) -> void:
	game.sound.play("tap")
	game.walker.go([_tiles[0 if game.shore else 1]] as Array[Vector2i], true, _pick)


func _pick() -> void:
	var lies := _here()
	if _busy or lies == null:
		return
	var where: String = _where[0 if game.shore else 1]
	_busy = true
	game.person.action = "pick"
	await get_tree().create_timer(0.45).timeout
	if game.person.action == "pick":
		game.person.action = ""
	_busy = false
	if not is_instance_valid(lies) or _here() != lies:
		return
	var got := ShoreLetters.pick(game.sim, where, game.clock.now())
	if lies == _ashore:
		_ashore = null
	else:
		_home = null
	lies.get_node("star").queue_free()
	if got.first:
		game.crabs.sparkle(lies.global_position)
	game.into_satchel(lies, lies.queue_free)
	game.tides._tell(got)
	game.save()
