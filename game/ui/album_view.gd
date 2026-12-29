class_name AlbumView
extends RefCounted
## Draws a picture of the album again from its recipe (see core/album.gd and play/album.gd), for a phone that never had it. A
## small world of its own is put up with the garden or the room as it was round them, everybody where they stood, and the
## camera where it was. It is drawn once, in the light of that hour, and then lies on the phone like any other picture.
## What an animal or a thing looks like comes from today's game, so a picture may differ a little from the first one.

const SEA := 0.42  ## Where the sea begins on a beach, when the camera saw no horizon.
const SAND := Color("e6cf9c")


## The picture, or null if there is no recipe that can be used. Takes a few frames.
const SPIT := 5.5  ## Metres of sand to every side.
const FAR_OUT := Vector3(300, 0, 0)  ## Nearer to the middle of the world the paint takes everything for the island.


static func draw(game: Node, card: Dictionary, size := AlbumPlay.SIZE) -> Image:
	var it := DrawnAgain.read(card.again) if "\"things\":" in card.again else Album.read(card.again)
	if it.is_empty() or DisplayServer.get_name() == "headless":
		return null
	var view := _world(game, it, card.place != "home")
	view.size = size
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	if not is_instance_valid(view):
		return null
	var camera: Camera3D = view.get_node("camera")
	var hour: float = clampf(it.hour, 0.0, 23.99)
	# Light is the same for all that is drawn, so for these frames the rest of the screen keeps the picture it had. The first
	# time round there are no shadows yet.
	var look: Look = game.look
	var sun: DirectionalLight3D = view.get_node("sun")
	for i in 2:
		await RenderingServer.frame_pre_draw
		if not is_instance_valid(view):
			return null
		var others := []
		for other: SubViewport in game.get_tree().root.find_children("*", "SubViewport", true, false):
			if other != view and other.render_target_update_mode != SubViewport.UPDATE_DISABLED:
				others.append([other, other.render_target_update_mode])
				other.render_target_update_mode = SubViewport.UPDATE_DISABLED
		look.light_scene(hour, camera, 30.0, -1.15 if it.has("room") else -0.95)
		sun.basis = look.sun_basis()
		sun.force_update_transform()  # Where things are has already been handed on for this frame.
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		for each: Array in others:
			if is_instance_valid(each[0]):
				each[0].render_target_update_mode = each[1]
	if not is_instance_valid(view):
		return null
	look._light_sent = []
	var out: Image = view.get_texture().get_image()
	view.queue_free()
	if out == null:
		return null
	return _on_a_sky(out, camera, hour, it, card.place != "home")


# --- The world ----------------------------------------------------------------------------------------------------


static func _world(game: Node, it: Dictionary, ashore: bool) -> SubViewport:
	var look: Look = game.look
	var view := SubViewport.new()
	view.size = AlbumPlay.SIZE
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.msaa_3d = Viewport.MSAA_4X
	game.album.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.name = "sun"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.shadow_bias = 0.12
	sun.shadow_normal_bias = 2.0
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.name = "camera"
	var plain := Look.environment()
	plain.background_mode = Environment.BG_CLEAR_COLOR
	camera.environment = plain
	view.add_child(camera)
	var stand: Node3D
	if ashore:
		stand = Node3D.new()
		view.add_child(stand)
		_sand(look, stand, it)
	elif it.has("room"):
		stand = Room.new()
		view.add_child(stand)
		(stand as Room).build(look, _home_of(game, it))
		stand.position = FAR_OUT
	else:
		var crab := CrabModel.new()
		view.add_child(crab)
		crab.build(look)
		crab.jump_to(FAR_OUT, 0.0)
		crab.step(0.01, FAR_OUT, 0.0)
		stand = Home.new()
		crab.back.add_child(stand)
		(stand as Home).build(look, _home_of(game, it))
	var e: Array = it.eye
	camera.global_transform = stand.global_transform * Transform3D(Basis(Quaternion(e[3], e[4], e[5], e[6]).normalized()), Vector3(e[0], e[1], e[2]))
	camera.set_frustum(clampf(e[7], 0.02, 4.0) * 0.1, Vector2(e[8], e[9]) * 0.1, 0.1, 400.0)
	camera.make_current()
	if stand is Room:
		(stand as Room).light_up(GameClock.light_at(clampf(it.hour, 0.0, 23.99)))
		(stand as Room).under = it.has("over")
		Melt.off = true  # At once: only one frame of it is drawn.
		(stand as Room).look_from(camera.global_position)
		Melt.off = false
		(stand as Room).animate(0.0, 0.01, Vector3(99, 0, 99), it.hour < 5.5 or it.hour > 19.0, false)
	if it.has("things"):
		DrawnAgain.put_everybody(game, stand, it)
		return view
	for one: Dictionary in it.cast:
		_put(game, stand, one)
	if it.has("me"):
		_put_me(game, stand, it.me)
	return view


static func _home_of(game: Node, it: Dictionary) -> Sim:
	if it.has("things"):
		return DrawnAgain.home_of(game, it)
	var content: Content = game.content
	var land: Array = Array((it.land as String).split(",", false)).filter(func(l: String) -> bool: return Content.rect_of(l).has_area())
	if it.has("room"):
		land = land.filter(func(l: String) -> bool: return l.begins_with("room") or l == Loft.LEVEL).slice(0, 1)
		if land.is_empty():
			land = ["room_hut"]
	var parts := Array((it.near as String).split(";", false)).filter(func(p: String) -> bool:
		var id := p.get_slice(",", 0)
		return p.count(",") >= 3 and (content.objects.has(id) or content.plants.has(id) or id.begins_with(House.ID + ":")))
	var out := Then.home_of(game.sim, {"t": game.clock.now(), "terraces": land if not land.is_empty() else ["terrace_1"], "layout": ";".join(parts.slice(0, 60)), "shell": it.get("shell")})
	if it.has("room"):
		out.state.home.style = int(it.room[0])
		out.state.home.floor = int(it.room[1])
	return out


## A spit of sand as high as they stood, with the sea behind it.
static func _sand(look: Look, stand: Node3D, it: Dictionary) -> void:
	var first: Array = it.cast[0].at if not it.cast.is_empty() else [0, 0, 0, 0]
	var kit := MeshKit.new()
	kit.ball(Vector3(0, -1.2, 0), Vector3(SPIT, 1.2, SPIT), SAND, 48, 20)
	look.put(kit, stand, Vector3(first[0], first[1], first[2]), false)


static func _put(game: Node, stand: Node3D, one: Dictionary) -> void:
	var at := Vector3(one.at[0], one.at[1], one.at[2])
	var worn := _worn(one)
	if one.has("crab"):
		if not game.crabs.rules.kinds.has(one.id):
			return
		var holder := Node3D.new()
		stand.add_child(holder)
		var c := SmallCrabFigure.new()
		holder.add_child(c)
		holder.position = at
		holder.rotation.y = one.at[3]
		c.dress(game.look, one.id, one.crab, str(one.get("shell", "smooth")), int(one.n), game.crabs._flower(), one.get("keeps", []), {}, worn)
		c.pose = one.act
		c.snug = one.get("snug", false)
		c.calm = true
		c._blink = 99.0
		for i in 12:  # Into the pose, and settled in it.
			c.step(0.1, 0.0, at, one.at[3])
		c.since = float(one["for"])
		c.step(0.05, 0.0, at, one.at[3])
		return
	if not Animal.exists(one.id):
		return
	var a := Animal.make(game.look, one.id, int(one.n))
	stand.add_child(a)
	a.position = at
	a.rotation.y = one.at[3]
	a.scale = Vector3.ONE * clampf(float(one.get("big", 1.0)), 0.2, 4.0)
	a.young = clampf(float(one.get("young", 0.0)), 0.0, 1.0)
	a._blink = 99.0
	if not worn.is_empty():
		Outfit.put_on(a, worn)
	a.play(one.act if one.act != "" else "rest")
	a.step(0.5)
	a.step(maxf(0.01, float(one["for"]) - 0.5))
	if str(one.get("load", "")) != "" and a.names.has("head"):
		var on: MeshInstance3D = game.look.put_mesh(game.furniture.sets.yard.load_of(one.load), stand)
		var seat: Array = Outfit.SEATS.get(one.id, {}).get("head", ["head", Vector3(0, 0.3, 0), 0.05])
		on.scale = Vector3.ONE * clampf(float(seat[2]) * 5.4, 0.24, 0.54)
		on.global_position = a.spot(a.names[seat[0]], seat[1] + Vector3(0, float(seat[2]) * 0.42, -0.02))


## Only what this build has.
static func _worn(one: Dictionary) -> Dictionary:
	var out := {}
	var on: Variant = one.get("on", {})
	for slot: String in on if on is Dictionary else {}:
		if not on[slot] is Dictionary or not on[slot].get("dye", "") is String:
			continue
		var id: Variant = on[slot].get("id")
		if slot == "back" and id is String or slot in Wardrobe.SLOTS and (Wardrobe.garments().has(id) or Knitted.things().has(id)):
			out[slot] = on[slot]
	return out


static func _put_me(game: Node, stand: Node3D, me: Dictionary) -> void:
	var person := PersonModel.new()
	stand.add_child(person)
	person.looks = HeadModels.tidy(me.get("looks", game.sim.state.get("looks")))
	person.build(game.look)
	person.dress(_worn(me), Friends.yes(me.get("rosy", true)))
	person.scale = Vector3.ONE * 0.95
	person.position = Vector3(me.at[0], me.at[1], me.at[2])
	person.rotation.y = me.at[3]
	person.action = me.act if me.act in PersonModel.SEATS + ["wave", ""] else ""
	for i in 10:
		person.step(0.1, false)


# --- Behind them --------------------------------------------------------------------------------------------------


## The sky and the sea at that hour, as high in the picture as the camera saw them.
static func _on_a_sky(front: Image, camera: Camera3D, hour: float, it: Dictionary, ashore: bool) -> Image:
	var size := front.get_size()
	var out := Image.create_empty(1, size.y, false, Image.FORMAT_RGB8)
	var c := colours(hour)
	var ahead := -camera.global_basis.z
	var level: Vector3 = camera.global_position + Vector3(ahead.x, 0, ahead.z).normalized() * 300.0
	var at: Vector2 = Portrait._across({"from": camera.global_transform, "high": it.eye[7], "off": Vector2(it.eye[8], it.eye[9])}, level) if Vector2(ahead.x, ahead.z).length() > 0.05 else Vector2(0, 2)
	var line := 1.0 - at.y  # From the top down.
	for y in size.y:
		var k := y / float(size.y)
		var colour: Color = c[0].lerp(c[1], clampf(1.0 - (line - k) * 1.6, 0.0, 1.0)) if k < line else c[4].lerp(c[5], clampf((k - line) * 1.2, 0.0, 1.0))
		if it.has("room"):
			colour = RoomModels.BEHIND[GameClock.light_at(hour)]
		out.set_pixel(0, y, colour)
	out.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
	front.convert(Image.FORMAT_RGBA8)
	out.convert(Image.FORMAT_RGBA8)
	out.blend_rect(front, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	out.convert(Image.FORMAT_RGB8)
	return out


## The seven colours of an hour, in the order of Look.PALETTES.
static func colours(hour: float) -> Array:
	var i := 0
	while hour > Look.HOURS[i + 1][0]:
		i += 1
	var k := smoothstep(0.0, 1.0, (hour - Look.HOURS[i][0]) / (Look.HOURS[i + 1][0] - Look.HOURS[i][0]))
	return range(7).map(func(n: int) -> Color: return Color(Look.PALETTES[Look.HOURS[i][1]][n]).lerp(Color(Look.PALETTES[Look.HOURS[i + 1][1]][n]), k))
