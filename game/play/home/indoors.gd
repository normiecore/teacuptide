extends HomeSet
## Beds, chairs and lamps, and whatever has clothes or letters in it.

var _tale := -1


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match Hanging.of(thing.id):
		"bed", "bed_roll", "wide_bed", "wide_bed_roll":
			used(thing)
			game._lie_down(thing)
		"armchair":
			sit(thing)
		"floor_lamp":
			switch_lamp(thing)
		"stove":
			used(thing)
			game.cooking.touch_fire(thing)
		"dresser":
			go_to(thing, _clothes.bind(thing))
		"mirror":
			_before(thing, look_in.bind(thing))
		"bookcase", "low_bookcase", "wide_bookcase":
			go_to(thing, _read)
		_:
			return false
	return true


func switch_lamp(thing: Dictionary) -> void:
	game.sound.effect("lamp_on" if game.sim.switch(thing) else "lamp_off", 1.0, 0.9)
	game.buzz(0.15)
	game.home.refresh()
	used(thing)


## The same clothes as in the sewing basket.
func _clothes(thing: Dictionary) -> void:
	game.home.pop(int(thing.uid), 0.06, false)
	game.sound.effect("cloth", 1.0, 0.8)
	game.dressing.open_clothes()


## What somebody sees in a mirror is themselves. The clothes are one tab further.
func look_in(thing: Dictionary) -> void:
	game.home.pop(int(thing.uid), 0.06, false)
	game.dressing.open_looks()


## Stands in front of a thing rather than anywhere beside it, if there is room, and turns to it.
func _before(thing: Dictionary, then: Callable) -> void:
	if Hanging.is_on_wall(game.sim, thing):
		go_to(thing, then)
		return
	var out := (Basis(Vector3.UP, -int(thing.turn) * PI * 0.5) * Vector3.BACK).round()
	var tile := Sim.tile_of(thing) + Vector2i(int(out.x), int(out.z))
	if not game.open_at_home(tile) or not game.home.can_cross(Sim.tile_of(thing), tile - Sim.tile_of(thing)) or game.sim.terrace_of(tile) != game.sim.terrace_of(Sim.tile_of(thing)):
		go_to(thing, then)
		return
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if still(thing).is_empty() or node_of(thing) == null:
			return
		var to: Vector3 = node_of(thing).position - game.person.position
		game.person.rotation.y = atan2(to.x, to.z)
		used(thing)
		then.call())


## The letters and tales found so far, the latest letter first.
func tales() -> Array:
	var all := []
	var letters: Array = game.words.tides.letters
	for i in range(mini(int(Tides.of(game.sim).letters), letters.size()) - 1, -1, -1):
		all.append([letters[i]])
	for id: String in game.sim.state.secrets:
		if game.words.secrets.has(id):
			all.append(game.words.secrets[id])
	return all


## One of them, a different one each time.
func _read() -> void:
	var all := tales()
	game.sound.effect("page", 1.0, 0.8)
	if all.is_empty():
		say("no_tales")
		return
	_tale = (_tale + 1) % all.size()
	var with := Evenings.gather(game)  # Whoever is in the room comes over to hear it.
	game.hud.open_talk("", all[_tale], func() -> void:
		game.hud.close()
		Evenings.heard(game, with, "tale"))


# --- The walls --------------------------------------------------------------------------------------------------------


## The looks a room can have, after a touch on its wall.
func fill(cloth: Cloth) -> void:
	if not game.rooms.on():
		return
	var now := int(game.sim.state.home.get("style", 0))
	var below := Rooms.floor_of(game.sim.state.home)
	for i in Rooms.STYLES.size():
		var look: String = Rooms.STYLES[i]
		cloth.things.append({"kind": "look", "id": look, "picture": _sample(look), "name": line(look), "under": "how it is now" if i == now else line(look + "_under")})
	for i in Rooms.STYLES.size():
		var look: String = "floor_" + Rooms.STYLES[i]
		cloth.things.append({"kind": "look", "id": look, "picture": _sample(look), "name": line(look), "under": "how it is now" if i == below else line("floor_under")})
	if Loft.stair(game.sim.state.home) != null:
		cloth.things.append({"kind": "stairs", "id": "stairs", "picture": _sample("stairs"), "name": line("stairs"), "under": line("stairs_under")})


func _sample(look: String) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	if not pictures.has("room:" + look):
		_paint(look)
	return pictures.get("room:" + look)


func _paint(look: String) -> void:
	await Thumbs.add_room(game.hud.thumbs, game.look, self, look)
	for each: Dictionary in game.hud.cloth.things:
		if each.kind in ["look", "stairs"] and each.id == look:
			each.picture = game.hud.thumbs.get("room:" + look)
	game.hud.cloth.queue_redraw()


func act(choice: Dictionary) -> void:
	if choice.kind == "stairs":
		game.hud.cloth.open = false
		game.rooms.moving_stairs = true
		say("stairs_where", 5.0)
	elif choice.kind == "look":
		game.hud.cloth.open = false
		game.rooms.dress(Rooms.STYLES.find(choice.id.trim_prefix("floor_")), choice.id.begins_with("floor_"))
