class_name DrawnAgain
extends RefCounted
## A picture as one line of text, and that line drawn as a picture again, for a phone that never had the picture. The line has
## where the camera was, the hour, and who and what was in it. The scenery is today's, so a beach that has changed since then
## looks as it does now. Rooms are drawn by ui/album_view.gd, in a small world of their own.
##
## The line holds: eye and hour, as in play/album.gd; `at` the place ashore, or none at home; `sun` the way the light comes from;
##   cast   animals and small crabs, as in play/album.gd
##   me, friends   {at, act, looks, on, rosy} for each person
##   nip    where Nipper stood
##   crab   how the giant crab stood, if it can be seen, with what stood on it:
##   land, things, clothes, scarf
##   over   in a room seen from close by, what is overhead: how far the cottage is built, and where its stairs are
##   glass  how far off it was sharp, how soft the rest was and how many stops too light (play/glass.gd), if it wasn't plain
##   on     the square they stood on in a house drawn with Build, which is seen from inside

const LONGEST := 6000  ## Letters in a line. What would make it longer is left out, the furthest things first.
const MOST_IN_IT := 12  ## Animals and small crabs.
const MOST_THINGS := 70
const MOST_FRIENDS := 3
const MORE := 300  ## Letters for what is special about one thing.
const EDGE := 0.35  ## How far outside the picture something may stand and still throw a shadow or stick out into it.
const SKIPS := ["uid", "id", "tile", "turn", "stage", "from_place", "placed_at", "memory", "gift_ready_utc", "cared_this_stage"]


# --- The line -------------------------------------------------------------------------------------------------------


## What it takes to draw what the camera sees now, or "" where that can't be written down.
static func line(game: Node, lens: Dictionary) -> String:
	var part: Shore = game.ashore.part() if game.shore else null
	var ground: Node3D = part if part else game.here_home()
	var back := ground.global_transform.affine_inverse()
	var eye: Transform3D = back * (lens.from as Transform3D)
	var q := eye.basis.orthonormalized().get_rotation_quaternion()
	var it := {"eye": [eye.origin.x, eye.origin.y, eye.origin.z, q.x, q.y, q.z, q.w, lens.high, lens.off.x, lens.off.y],
		"hour": game.shown_hour(0.0) if not game.together.away.on() else game.together.away.hour, "sun": game._light_yaw - 0.95, "cast": _cast(game, lens, back), "friends": []}
	if part:
		it.at = part.place
	var glass := Glass.written(lens.get("glass", {}))
	if not glass.is_empty():
		it.glass = glass
	if _sees(lens, game.person.global_position + Vector3(0, 0.8, 0)) and game.person.is_visible_in_tree():
		it.me = _person(game.person, back, game.sim.state.get("looks"), _worn(game.sim), Kitchen.is_fed(game.sim, game.clock.now()))
	var visit: Node = game.together
	for id: String in visit.others() if visit.party else []:
		if it.friends.size() < MOST_FRIENDS and visit.company.people.has(id) and not visit.company.people[id].down and not Portrait.holds_it(lens, visit.company.body(id)) and _sees(lens, visit.company.body(id).global_position + Vector3(0, 0.8, 0)):
			var card: Dictionary = visit._card(id)
			it.friends.append(_person(visit.company.body(id), back, card.get("looks"), card.get("worn", {}), card.get("rosy", false)))
	var nip: NipperModel = game.nipper.body
	if nip and nip.is_visible_in_tree() and _sees(lens, nip.global_position + Vector3(0, 0.3, 0)):
		it.nip = _place(back * nip.global_transform)
	var home: Home = game.here_home()
	var crab: CrabModel = game.crab
	if game.rooms.on() or home is Room:
		var room: Dictionary = game.here_sim().state.home
		it.room = [int(room.get("style", 0)), Rooms.floor_of(room)]
		if home is Room and (home as Room).under:
			var stair: Variant = Loft.stair(room)
			it.over = [int(room.get("built", Loft.ROOF))] + ([stair.x, stair.y] if stair != null else [])
		_add_things(it, game, home, lens)
	elif part == null or _sees(lens, crab.global_position + Vector3(0, 6, 0)) or _sees(lens, home.global_position + Vector3(0, 10, 0)):
		it.crab = [crab._at.x * CrabModel.SIZE, crab._at.y * CrabModel.SIZE, crab._at.z * CrabModel.SIZE, crab._yaw, crab._sit, crab._peek, crab._lean, crab.grown]
		it.about = home.animals.keys().filter(func(id: String) -> bool: return Kin.settled(home.sim, id).is_empty() and home.animals[id].is_visible_in_tree())
		var runs: Array = Knitted.read(home.sim.state.get("giant_scarf", "")) if game.together.away.on() else Scarves.worn(Knitted.kept(game.sim)).get("runs", [])
		if not runs.is_empty() and JSON.stringify(runs).length() < MORE * 2:
			it.scarf = runs
		if part == null and home.houses.under and House.is_room(home.sim, game.walker.tile):
			it.on = [game.walker.tile.x, game.walker.tile.y]
		_add_things(it, game, home, lens)
	return _fitted(it)


## The furthest things go until it is short enough.
static func _fitted(it: Dictionary) -> String:
	var out := Album.written(it)
	while out.length() > LONGEST and it.has("things") and not it.things.is_empty():
		it.things = it.things.slice(0, int(it.things.size() * 0.8))
		out = Album.written(it)
	return out if out.length() <= LONGEST else ""


static func _sees(lens: Dictionary, place: Vector3, edge := 0.1) -> bool:
	var on := Portrait._across(lens, place)
	return on != Vector2(-1, -1) and on.x > -edge and on.x < 1.0 + edge and on.y > -edge and on.y < 1.0 + edge


static func _place(on: Transform3D) -> Array:
	return [on.origin.x, on.origin.y, on.origin.z, on.basis.get_euler().y]


static func _worn(sim: Sim) -> Dictionary:
	var out := {}
	var worn := Wardrobe.worn(sim)
	for slot: String in worn:
		out[slot] = Wardrobe.look_of(worn[slot])
	return out.merged(Carry.worn(sim))


static func _person(who: PersonModel, back: Transform3D, looks: Variant, worn: Dictionary, rosy: bool) -> Dictionary:
	return {"at": _place(back * who.global_transform), "act": "wave" if who.action == "" and who.gesture == "wave" else who.action, "looks": HeadModels.tidy(looks), "on": worn, "rosy": rosy}


static func _cast(game: Node, lens: Dictionary, back: Transform3D) -> Array:
	var middle: Vector3 = game.person.global_position
	var here: Array = game.album.everybody().filter(func(sub: Dictionary) -> bool: return _sees(lens, game.album._middle(sub)))
	here.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.node.global_position.distance_to(middle) < b.node.global_position.distance_to(middle))
	return here.slice(0, MOST_IN_IT).map(game.album._written_down.bind(back))


## What stands and grows in the picture, the nearest first, and what hangs on it.
static func _add_things(it: Dictionary, game: Node, home: Home, lens: Dictionary) -> void:
	var sim: Sim = home.sim
	var now: float = sim.state.last_seen_utc
	var near := []
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		if home.things.has(int(thing.uid)):
			var at: Vector3 = home.things[int(thing.uid)].global_position
			if _sees(lens, at + Vector3(0, 0.3, 0), EDGE):
				near.append([at.distance_to(game.person.global_position), thing])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	near = near.slice(0, MOST_THINGS).map(func(n: Array) -> Dictionary: return n[1])
	if it.has("on"):  # Their house first, all of it: with a piece missing it would have another roof.
		var house: Array = home.houses.house_of(game.walker.tile)
		var whole := []
		for thing: Dictionary in sim.state.home.items:
			if thing.id == House.ID and Sim.tile_of(thing) in house:
				whole.append(thing)
		near = whole + near.filter(func(thing: Dictionary) -> bool: return thing not in whole)
	it.land = ",".join(sim.state.home.terraces)
	var shell := Shell.for_picture(sim.state)
	if not shell.is_empty():
		it.shell = shell
	it.things = near.map(_thing.bind(sim, now))
	var lines := {}
	for thing: Dictionary in near:
		lines[int(thing.uid)] = true
	it.clothes = Wardrobe.items(sim).filter(func(g: Dictionary) -> bool: return g.at in ["line", "scarecrow"] and lines.has(int(g.line_uid))).map(func(g: Dictionary) -> Dictionary: return _special(g, now, ["worn_utc", "uid"]))


## [what, x, y, how grown or which way round, its number, what else there is to it].
static func _thing(thing: Dictionary, sim: Sim, now: float) -> Array:
	var out := [thing.id, int(thing.tile[0]), int(thing.tile[1]), int(thing.stage) if thing.has("stage") else int(thing.get("turn", 0)), int(thing.uid)]
	var more := _special(thing, now, SKIPS)
	if thing.has("stage"):
		more.erase("planted_utc")
		more.erase("stage_ready_utc")
		if sim.has_gift(thing, now):
			more.gift = true
		if sim.can_care(thing):
			more.dry = true
	else:
		more.erase("placed_utc")
	if not more.is_empty() and JSON.stringify(more).length() <= MORE:
		out.append(more)
	return out


## What isn't as usual. A time is written as how long ago it was, so that it means the same whenever it is drawn.
static func _special(from: Dictionary, now: float, but: Array) -> Dictionary:
	var out := {}
	for key: String in from:
		var v: Variant = from[key]
		if key in but or v == null or v is String and v == "":
			continue
		out[key] = snappedf(now - float(v), 1.0) if key.ends_with("_utc") and Mend.is_number(v) else v
	return out


# --- Read back ------------------------------------------------------------------------------------------------------


## {} for a line that can't be used. It may be damaged, or come from another build.
static func read(text: String) -> Dictionary:
	if text.length() > LONGEST:
		return {}
	var it := Album.read(text)
	if it.is_empty():
		return {}
	it.cast = it.cast.slice(0, MOST_IN_IT)
	it.friends = _list(it.get("friends")).filter(func(f: Variant) -> bool: return f is Dictionary and Album._numbers(f.get("at"), 4) and f.get("act") is String).slice(0, MOST_FRIENDS)
	it.things = _list(it.get("things")).filter(func(t: Variant) -> bool:
		return t is Array and t.size() in [5, 6] and t[0] is String and t.slice(1, 5).all(Mend.is_number) and (t.size() == 5 or t[5] is Dictionary)).slice(0, MOST_THINGS)
	it.clothes = _list(it.get("clothes")).filter(func(g: Variant) -> bool:
		return g is Dictionary and g.get("id") is String and g.get("at") in ["line", "scarecrow"] and Mend.is_number(g.get("line_uid")))
	it.scarf = _list(it.get("scarf"))
	it.about = _list(it.get("about")).filter(func(id: Variant) -> bool: return id is String)
	if not Mend.is_number(it.get("sun")):
		it.sun = 0.0
	if it.has("nip") and not Album._numbers(it.nip, 4):
		it.erase("nip")
	if it.has("crab") and not Album._numbers(it.crab, 8):
		it.erase("crab")
	if it.has("on") and not Album._numbers(it.on, 2):
		it.erase("on")
	if it.has("over") and not Album._numbers(it.over, 1) and not Album._numbers(it.over, 3):
		it.erase("over")
	if it.has("at") and not it.at is String:
		return {}
	return it if it.has("at") or it.has("room") or it.has("crab") else {}


static func _list(v: Variant) -> Array:
	return v if v is Array else []


## The home as it was round them, as rules of its own for drawing.
static func home_of(game: Node, it: Dictionary) -> Sim:
	var content: Content = game.content
	var now: float = game.clock.now()
	var out := Sim.new(content, 1)
	out.start_new(now)
	out.state.shell = Shell.tidy(it.get("shell"))
	var home: Dictionary = out.state.home
	var land := Array((it.land as String).split(",", false)).filter(func(l: String) -> bool: return Content.rect_of(l).has_area())
	if it.has("room"):
		land = land.filter(func(l: String) -> bool: return l.begins_with("room") or l == Loft.LEVEL).slice(0, 1)
		home.style = int(it.room[0])
		home.floor = int(it.room[1])
		if it.has("over"):
			home.built = int(it.over[0])
			if it.over.size() == 3:
				home.stair = [int(it.over[1]), int(it.over[2])]
	land = land if not land.is_empty() else ["room_hut"] if it.has("room") else ["terrace_1"]
	home.terraces = land.duplicate()
	home.items.clear()
	home.plants.clear()
	var taken := {}
	for t: Array in it.things:
		var uid := int(t[4])
		if taken.has(uid) or not (content.objects.has(t[0]) or content.plants.has(t[0]) or t[0] == House.ID):
			continue
		taken[uid] = true
		(home.plants if content.plants.has(t[0]) else home.items).append(thing_of(t, content, now))
	out.state.creatures = {}
	for id: String in it.about:
		if content.creatures.has(id):
			out.state.creatures[id] = {"step": "settled", "since_utc": now, "home_uid": null}
	home.next_uid = 1 + taken.keys().reduce(func(a: int, b: int) -> int: return maxi(a, b), 1000000)
	var clothes: Array = out.state.wardrobe.items if out.state.has("wardrobe") else []
	clothes.clear()
	for g: Dictionary in it.clothes:
		if taken.has(int(g.line_uid)):
			clothes.append((Mend.GARMENT as Dictionary).merged(_in_time(g, now), true).merged({"uid": clothes.size() + 1}, true))
	out.state.wardrobe = {"items": clothes, "next_uid": clothes.size() + 1}
	Mend.home(out.state, content, now)
	out.state.home.terraces = land  # Mending takes a room for a garden that has lost its first terrace.
	out.state.last_seen_utc = now
	return out


## One of the things in a line, as it stands in a home.
static func thing_of(t: Array, content: Content, now: float) -> Dictionary:
	var more := _in_time(t[5], now) if t.size() > 5 else {}
	var thing := {"uid": int(t[4]), "id": t[0], "tile": [int(t[1]), int(t[2])], "from_place": "long_sand"}
	if content.plants.has(t[0]):
		var stage := clampi(int(t[3]), 0, int(content.rules.growth_stages))
		thing.merge({"planted_utc": now, "stage": stage, "stage_ready_utc": null, "cared_this_stage": not Friends.yes(more.get("dry")), "gift_ready_utc": now - 1.0 if Friends.yes(more.get("gift")) else null})
		more.erase("dry")
		more.erase("gift")
	else:
		thing.merge({"turn": posmod(int(t[3]), 4), "skin": null, "placed_utc": now, "placed_at": "long_sand", "memory": null})
	return thing.merged(more)


static func _in_time(from: Dictionary, now: float) -> Dictionary:
	var out := {}
	for key: String in from:
		out[key] = now - float(from[key]) if key.ends_with("_utc") and Mend.is_number(from[key]) else from[key]
	return out


# --- Drawn ----------------------------------------------------------------------------------------------------------


## The picture, or null if the line is of no use or this isn't the moment. Takes a few frames. Call it only while a page
## covers the whole screen: for one frame the world behind the page is that of the picture.
static func draw(game: Node, text: String) -> Image:
	var it := read(text)
	if it.is_empty() or game.together.away.on() or game.mode in [game.Mode.LOADING, game.Mode.MOVING]:
		return null
	if it.has("room") and DisplayServer.get_name() == "headless":  # A blank one, as Postcards.photograph() gives.
		return Image.create_empty(int(Postcard.WINDOW.size.x), int(Postcard.WINDOW.size.y), false, Image.FORMAT_RGB8)
	if it.has("room"):
		return await AlbumView.draw(game, {"again": text, "place": "home"}, Vector2i((Postcard.WINDOW.size * Postcards.SHARP).round()))
	var part: Shore = null
	if it.has("at"):
		for landing: Shore in game.ashore.shores.values():
			for each: Shore in landing.drawn():
				if each.place == it.at:
					part = each
		if part == null:
			return null
	var made: Array[Node3D] = []
	var home: Home = null
	if it.has("crab"):
		var crab := CrabModel.new()
		game.add_child(crab)
		made.append(crab)
		crab.build(game.look)
		var c: Array = it.crab
		var stands := Vector3(c[0], c[1], c[2])
		var wears := {"shell": Shell.tidy(it.get("shell"))}
		crab.grow(Shell.nth(wears) + 1.0 if Shell.has_moved(wears) else clampf(c[7], 0.0, 2.0), Shell.paint(wears), Shell.body(wears))
		crab.stare = 1.0
		crab.sit = clampf(c[4], 0.0, 1.0)
		crab.peek = clampf(c[5], 0.0, 1.0)
		crab.lean = clampf(c[6], -0.6, 0.6)
		crab.jump_to(stands, c[3])
		crab.step(0.01, stands, c[3])
		home = Home.new()
		crab.back.add_child(home)
		home.build(game.look, home_of(game, it))
		if not it.scarf.is_empty():
			var scarf := CrabScarf.new()
			scarf.build(game.look, crab)
			scarf.show_rows(it.scarf)
	var ground: Node3D = part if part else home
	var holder := Node3D.new()
	ground.add_child(holder)
	made.append(holder)
	put_everybody(game, holder, it)
	var lens := lens_of(it, ground)
	if home:
		var crab: CrabModel = made[0]
		crab.keep_clear(lens.from.origin, -lens.from.basis.z, _middle_of(it, ground) + Vector3(0, 0.8, 0), part != null)
		for i in 40:
			crab.look_at_point(lens.from.origin, 0.3)
			crab.step(0.05, Vector3(it.crab[0], it.crab[1], it.crab[2]), it.crab[3])
		home.show_animals()
		home.calm = true
		for i in 40:
			home.animate(i * 0.05, 0.05, Vector3(99, 0, 99), it.hour < 5.5 or it.hour > 18.0, false)
		lens = lens_of(it, ground)  # It has settled, and the garden with it.
		if it.has("on"):
			var on := Vector2i(int(it.on[0]), int(it.on[1]))
			var eye := home.to_local(lens.from.origin)
			home.houses.under = true
			home.houses.high = House.is_up(on)
			Melt.off = true  # At once: only one frame of it is drawn.
			home.show_inner(on, eye, false)
			home.look_in(on, eye)
			Melt.off = false
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	if not is_instance_valid(ground) or not is_instance_valid(holder):
		return null
	var stage := Stage.new(game, it, part, lens, home)
	RenderingServer.frame_pre_draw.connect(stage.set_up, CONNECT_ONE_SHOT)
	var out: Image = await game.postcards.photograph(lens)
	stage.clear()
	for node in made:
		if is_instance_valid(node):
			node.queue_free()
	return out


static func lens_of(it: Dictionary, ground: Node3D) -> Dictionary:
	var e: Array = it.eye
	var out := {"from": (ground.global_transform * Transform3D(Basis(Quaternion(e[3], e[4], e[5], e[6]).normalized()), Vector3(e[0], e[1], e[2]))).orthonormalized(),
		"high": clampf(e[7], 0.02, 4.0), "off": Vector2(clampf(e[8], -2.0, 2.0), clampf(e[9], -2.0, 2.0))}
	var glass := Glass.read(it.get("glass"))
	if not glass.is_empty():
		out.glass = glass
	return out


## Where whoever is in it stands, which is where the light and the shadows are to be at their best.
static func _middle_of(it: Dictionary, ground: Node3D) -> Vector3:
	for who: Variant in [it.get("me")] + it.friends + it.cast:
		if who is Dictionary:
			return ground.to_global(Vector3(who.at[0], who.at[1], who.at[2]))
	return lens_of(it, ground).from * Vector3(0, 0, -12)


static func put_everybody(game: Node, on: Node3D, it: Dictionary) -> void:
	for one: Dictionary in it.cast:
		AlbumView._put(game, on, one)
	for person: Dictionary in ([it.me] if it.has("me") else []) + it.friends:
		AlbumView._put_me(game, on, person)
	if it.has("nip"):
		var nip := NipperModel.make(game.look)
		on.add_child(nip)
		nip.position = Vector3(it.nip[0], it.nip[1], it.nip[2])
		nip.rotation.y = it.nip[3]
		nip.settle()
		nip.step(0.05)


## What the world has to be like for the one frame in which the picture is drawn, and then as it was.
class Stage:
	var game: Node
	var it: Dictionary
	var part: Shore
	var lens: Dictionary
	var home: Home
	var _hidden: Array[Node3D] = []
	var _far := false
	var _out_of_a_room := false
	var _seen := {}
	var _is_up := false

	func _init(main: Node, line_: Dictionary, on: Shore, through: Dictionary, garden: Home) -> void:
		game = main
		it = line_
		part = on
		lens = through
		home = garden

	func set_up() -> void:
		_is_up = true
		if game.rooms.on():
			_out_of_a_room = true
			game.rooms.look_out(true)
		var gone: Array = [game.crab, game.person, game.nipper.body]
		gone += game.wildlife.ashore.values() + [game.wildlife.on_ice, game.crabs.ashore]
		for guest: Company.Guest in game.together.company.people.values():
			gone.append(guest.person)
		for node: Variant in gone:
			if is_instance_valid(node) and (node as Node3D).visible:
				_hidden.append(node)
				node.visible = false
		for id: String in game.ashore.shores:
			var shore: Shore = game.ashore.shores[id]
			_seen[shore] = shore.visible
			shore.visible = part != null and shore == part.landing() or Island.landing(id).origin.distance_to(lens.from.origin) < Ashore.SEEN_FROM
		if part:
			_far = part.landing().is_far
			if _far:
				part.landing().set_far(false)
			var under_the_hill := part.place == Burrows.PLACE
			for each: Shore in part.landing().drawn():
				each.show_trees(true)
				if each.place == Burrows.PLACE:
					Burrows.cover(each, not under_the_hill)
			part.landing().show_outside(not under_the_hill)
			part.landing().show_details(true)
			game.island.seen_from(part.place)
		else:
			game.island.seen_from("")
		var look: Look = game.look
		var eye := Camera3D.new()
		game.add_child(eye)
		eye.global_transform = lens.from
		var middle := DrawnAgain._middle_of(it, part if part else home)
		look.light_scene(clampf(it.hour, 0.0, 23.99), eye, maxf(lens.from.origin.distance_to(middle), 6.0), it.sun)
		look._sun.force_update_transform()  # Where things are has already been handed on for this frame.
		look._sky.force_update_transform()
		look._sea.force_update_transform()
		look.set_veil(0.0, 0.0)
		look.keep_clear(lens.from.origin, middle, part != null)  # The next frame does this for its own view again.
		if home:
			look.set_lamps(home.lamps(), middle)
			look.water.set_shader_parameter("crab", Vector2(it.crab[0], it.crab[2]))
			if it.has("on"):
				game.inside.cut_for(home, Vector2i(int(it.on[0]), int(it.on[1])), lens.from.origin)
		eye.queue_free()

	func clear() -> void:
		if RenderingServer.frame_pre_draw.is_connected(set_up):
			RenderingServer.frame_pre_draw.disconnect(set_up)
		if not _is_up:
			return
		for node in _hidden:
			if is_instance_valid(node):
				node.visible = true
		for shore: Shore in _seen:
			shore.visible = _seen[shore]
		if _far:
			part.landing().set_far(true)
		if part:
			game.ashore._roof_over()
		if _out_of_a_room and game.rooms.on():
			game.rooms.look_out(false)
		game.inside.cut_for(null, Vector2i.ZERO, Vector3.ZERO)  # The next frame does this for its own view again.
		game.look._light_sent = []  # So that the next frame lights the world as it is now.
		game.look._lamps_sent = PackedVector4Array()
