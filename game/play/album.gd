class_name AlbumPlay
extends Node
## Funny moments: who is in the middle of one, keeping them at it while a card is held up, and what becomes of the picture.
## The rules are in core/album.gd, the words in data/album.json, the row on somebody's page in ui/crab_book.gd, and drawing one
## again on a phone that never had the picture in ui/album_view.gd. play/postcards.gd takes the pictures and steps this.
## Nobody asks for a picture. What is in the card when it is taken is kept, and that is said then.

const SIZE := Vector2i(632, 760)  ## Of a picture on this phone. About 60 KB each.
const GOOD := 0.85
const ENDS := ["nest", "bed", "rug", "chair", "table", "share", "pillow"]  ## A touch would end these, so it asks first.
const EDGE := 0.04  ## So much of the card on each side doesn't count as being in it,
const SMALLEST := 0.045  ## nor does somebody who takes up less of its height than this.
const CARD_IS_HIGHER := 0.2  ## So many metres below their middle the view circles, because the card is above the middle of the screen.
const NEAR_IN_A_ROOM := 5.0  ## The same in a room or on a beach, as far as the view may go there.
const CLOSE := 2.6  ## Metres from which the view looks at somebody small.
const MOST_IN_IT := 6  ## Others in the picture who are written down in the recipe.
const NEAR := 28  ## Things round them that are.
const AGAIN := 7.0  ## Seconds until a habit that goes on is begun again.
const MOST_FILES := 400

var game: Node
var _view_was := {}  ## How the player had the view in a room.
var _about: Node3D  ## Whoever was touched for the card that is open. Null when it was opened in another way.
var _remembered := {}  ## What somebody was in the middle of when they were touched.
var _sure: Node3D  ## A touch has been thought over, and goes to this one.
var _held: Array = []  ## Who goes on with what they are doing, for the card.
var _again := 0.0
var _look_in := 0.0
var _queue: Array = []  ## Pictures to draw again: [card, whom to tell].
var _drawing := false


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	game.hud.beside_bubble = _takes


## A touch while somebody is talking. True if it was for a button beside them.
func _takes(at: Vector2) -> bool:
	var from: Node = game.wild if game.shore else game.arrange
	if game.shore == null and not game.arrange._is_offer() or game.shore and game.wild._asks.is_empty():
		return false
	var i: int = from.token_at(at)
	if i < 0:
		return false
	var what: Callable = from.tokens[i]["do"]
	if game.shore:
		game.wild._forget()
	else:
		game.arrange.offer_over()
	game.close.finish()
	game.hud.close()
	what.call()
	return true


## Another home, or the start of a visit.
func begin() -> void:
	_remembered = {}
	_let_go()
	_sweep.call_deferred()


# --- Who is doing what --------------------------------------------------------------------------------------------


## Only at the player's own home and on their own walks.
func _is_mine() -> bool:
	return game.here_sim() == game.sim and not game.together.away.on()


## Everybody who is about: {key, id, node, high, what, who} and `pal`, `one` or `animal`. `what` is a moment, or "".
func everybody() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _is_mine():
		return out
	var crabs: Array = [game.housemates.crabs] if game.rooms.on() else [game.crabs.ashore] if game.shore else [game.crabs.at_home]
	for group: Variant in crabs:
		if is_instance_valid(group):
			for p: SmallCrabs.Pal in group.pals:
				if p.node.is_visible_in_tree() and int(p.c.uid) >= 0 and not p.c.has("by"):
					out.append(_of_crab(p, group))
	if game.shore:
		for where: Critters in game.wildlife.ashore.values() + [game.wildlife.on_ice]:
			_add_ones(out, where, null)
		return out
	var kin: KinPlay = game.housemates if game.rooms.on() else game.kin
	_add_ones(out, kin.out, kin)
	if game.rooms.on():
		return out
	_add_ones(out, game.wildlife.at_home, null)
	for creature: String in game.home.animals:
		var its: Node3D = game.home.animals[creature]
		var c := Kin.settled(game.sim, creature)
		if c.is_empty() or not its.is_visible_in_tree() or its.get_child_count() == 0 or not its.get_child(0) is Animal:
			continue
		var a: Animal = its.get_child(0)
		var what := "habit" if a.doing == "habit" and Album.data.habits.has(a.id) else ""
		out.append({"key": Kin.key(c), "id": a.id, "node": a, "high": float(a.about.size) * a.scale.x, "what": what, "who": [Kin.key(c)], "animal": a, "called": Kin.called(c)})
	return out


func _of_crab(p: SmallCrabs.Pal, group: SmallCrabs) -> Dictionary:
	var key := CrabPlay.key(p.c)
	var out := {"key": key, "id": p.c.kind, "node": p.node, "high": 0.55 * p.size(), "what": "", "who": [key], "pal": p, "group": group, "called": game.crabs.rules.name_of(p.c)}
	if p.scene != "":
		out.what = p.scene
		out.who += p.scene_with
	elif p.rides and p.hop.is_empty() and int(p.rides.c.uid) >= 0 and not p.rides.c.has("by"):
		out.what = "ride"
		out.who.append(CrabPlay.key(p.rides.c))
	elif p.pose != "" and p.pose == SmallCrabs.HABITS.get(p.c.kind, {}).get("pose") and p.path.is_empty() and p.hop.is_empty() and not p.held and Album.data.habits.has(p.c.kind):
		out.what = "habit"
	return out


func _add_ones(out: Array[Dictionary], where: Variant, kin: KinPlay) -> void:
	if not is_instance_valid(where) or not (where as Critters).is_visible_in_tree():
		return
	for one: Critters.One in where.ones:
		if not one.node.visible or not one.own.is_empty() and not one.own.met:
			continue
		var key := "wild:" + one.id if one.own.is_empty() else Kin.key(one.own)
		var called: String = "the " + (Wildlife.all()[one.id].name as String).to_lower() if one.own.is_empty() else Kin.called(one.own)
		out.append({"key": key, "id": one.id, "node": one.node, "high": one.size * 0.8, "what": _what(one, kin), "who": [key] + one.scene_with, "one": one, "in": where, "kin": kin, "called": called})


func _what(one: Critters.One, kin: KinPlay) -> String:
	if one.scene != "":
		return one.scene
	if not one.flight.is_empty() or one.gentle_left > 0.0:
		return ""
	if kin:
		var uid := int(one.own.uid)
		if kin._loads.has(uid):
			return "carry"
		var job: Dictionary = kin._errand.get(uid, {})
		if job.get("what", "") == "meal" and job.t > 0.0:
			return "table"
		if one.spot == "nest" and one.asleep:
			if not one.seat.get("cosy", false):
				return "nest"
			var id: String = game.sim.by_uid(int(one.seat.get("uid", -1))).get("id", "")
			if id == "":
				return ""
			return "rug" if Cosy.is_flat(id) else "bed" if Sizes.kind(id) in ["bed", "bed_roll", "canopy_bed"] else "chair"
	return "habit" if one.act == "habit" and one.path.is_empty() and Album.data.habits.has(one.id) else ""


func _middle(sub: Dictionary) -> Vector3:
	return sub.node.global_position + Vector3(0, float(sub.high) * 0.5, 0) if is_instance_valid(sub.node) and sub.node.is_inside_tree() else Vector3.INF


func _by_node(node: Node3D) -> Dictionary:
	for sub in everybody():
		if sub.node == node:
			return sub
	return {}


# --- A touch on somebody ------------------------------------------------------------------------------------------


## Called before anything comes of a touch. If they are in the middle of something funny a button for a picture lies beside
## them. Where the touch would put an end to it, nothing happens until the player has chosen, and this is true. `go` is what
## the touch would have done.
func touch(node: Node3D, go: Callable) -> bool:
	if _sure == node:
		_sure = null
		return false
	if game.postcards.is_open() or not game.arrange.ready() or not _is_mine():
		return false
	var sub := _by_node(node)
	if sub.is_empty():
		return false
	if sub.what == "":  # The finger alone has stopped it, a moment ago.
		sub.what = game.silly.just_now(sub.key)
	if sub.what == "":
		return false
	_remembered = sub
	_remembered.pose = sub.pal.pose if sub.has("pal") else ""
	var where := func() -> Vector3: return _middle(sub)
	var picture := ["photo", Album.data.words.button, open.bind(node)]
	if sub.what in ENDS:
		_lay_out(where, [["stroke", Album.data.words.stroke, func() -> void:
			if is_instance_valid(node):
				_sure = node
				go.call()
				_sure = null], picture])
		return true
	_lay_out.call_deferred(where, [picture])  # After whatever the touch itself lays out or clears.
	return false


func _lay_out(where: Callable, offers: Array) -> void:
	if game.shore:
		game.wild.ask(game.ashore.part(), where, offers)
	else:
		game.arrange.offer_some(where, offers)


## The card, with them in it. The view goes to them in the garden. Elsewhere it is close enough, or the player moves it.
func open(node: Node3D) -> void:
	if not is_instance_valid(node):
		return
	game.close.finish()
	_go_on_with(node)
	if game.shore == null and not game.rooms.on():
		var last := [node.global_position]
		game.showing.place(func() -> Variant:
			if is_instance_valid(node):
				last[0] = node.global_position + Vector3(0, float(_by_node(node).get("high", 0.3)) * 0.5 - CARD_IS_HIGHER, 0)
			return last[0], CLOSE)
	game.postcards.open()
	if not game.postcards.is_open():
		return
	_about = node
	if game.rooms.on() or game.shore:
		_go_near(node)
	_hold()
	var sub := _by_node(node)
	if not sub.is_empty() and sub.what != "":
		var words: Dictionary = Album.data.words
		game.postcards.page.tell(words.ready_many if sub.who.size() > 1 else Sayings.capital(words.ready.format({"who": sub.called})))


## A room and a beach are seen from further off, so there the view goes up to them, and back when the card is put away.
func _go_near(node: Node3D) -> void:
	var view: View = game.view
	if not view.can_move() or not View.SHOTS.has(view.shot):
		return
	_view_was = view.kept()
	var zoom := maxf(view.limits()[0], NEAR_IN_A_ROOM / float(View.SHOTS[view.shot].distance))
	var round_it: Vector3 = game.rooms.circled(zoom) if game.rooms.on() else game.shore.transform * (game.person.position + Vector3(0, 0.9, 0))
	var to := _middle(_by_node(node)) - Vector3(0, CARD_IS_HIGHER + float(View.SHOTS[view.shot].lift) * minf(zoom, 1.0), 0)
	view.glide({"turn": view.turn, "tilt": view.tilt, "zoom": zoom, "slide": (to - round_it).limit_length(view.limits()[4])}, LookIn.GLIDES)


## The touch itself may have put them off, so they take it up again.
func _go_on_with(node: Node3D) -> void:
	var was := _remembered
	_remembered = {}
	if was.is_empty() or was.node != node:
		return
	var sub := _by_node(node)
	if sub.is_empty() or sub.what == was.what and (not was.has("pal") or was.pal.pose == was.pose):
		return
	if was.has("pal"):
		var p: SmallCrabs.Pal = was.pal
		p.stay = false
		if game.silly.again(was.key) or was.what != "habit":
			return
		p.path.clear()
		p.next = {}
		p.joy = 0.0
		was.group._take_pose(p, was.pose, 30.0, SmallCrabs.HABITS[p.c.kind].get("prop", ""))
		p.then.clear()
	elif was.has("one") and was.what == "habit":
		var one: Critters.One = was.one
		if was.kin and was.kin._busy(one):
			was.kin._drop(one)
		one.path.clear()
		one.held = false
		one.gentle_left = 0.0
		was["in"]._do(one, "habit", 30.0)
	elif was.has("animal"):
		was.animal.glad = 0.0
		was.animal.play("habit", true)


# --- While a card is held up --------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not game.postcards.is_open():
		_about = null
		if not _held.is_empty() or not _view_was.is_empty():
			_let_go()
		return
	if not game.postcards.framing:
		return
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 0.25
		_hold()
	_again -= dt
	if _again <= 0.0:
		_again = AGAIN
		for sub: Dictionary in _held:
			if sub.what == "habit" and is_instance_valid(sub.node) and sub.node is Animal:
				(sub.node as Animal).play("habit", true)


## Whoever is in the middle of something stays in it until the card is put away. Everybody else goes on as ever.
func _hold() -> void:
	var keys := {}
	var all := everybody()
	for sub in all:
		if sub.what != "":
			for key: String in sub.who:
				keys[key] = true
	for sub in all:
		if keys.has(sub.key) and (sub.what != "" or not sub.key.begins_with("wild:")) and not _held.any(func(h: Dictionary) -> bool: return h.node == sub.node):
			_held.append(sub)
			_set_posing(sub, true)


func _let_go() -> void:
	if not _view_was.is_empty() and (game.rooms.on() or game.shore):
		game.view.glide(_view_was, LookIn.GLIDES)
	_view_was = {}
	for sub: Dictionary in _held:
		if is_instance_valid(sub.node):
			_set_posing(sub, false)
	_held = []


func _set_posing(sub: Dictionary, on: bool) -> void:
	for part: String in ["pal", "one", "animal"]:
		if sub.has(part):
			sub[part].posing = on


## Whether the view stays on what it was taken to (play/look_in.gd).
func holds_view() -> bool:
	return game.postcards.is_open() and game.postcards._crab_view == null and not game.postcards._from_album


# --- What is in the picture ---------------------------------------------------------------------------------------


## The moment a card shows, with its recipe, or {}. Asked just before the picture is drawn. One there is no picture of yet
## goes before others, then whoever was touched for it, and then whoever is nearest to the middle.
func seen(lens: Dictionary) -> Dictionary:
	var best := {}
	var least := INF
	var here: Array[Dictionary] = []
	for sub in everybody():
		var on := Portrait._across(lens, _middle(sub)) if _middle(sub).is_finite() else Vector2(-1, -1)
		if on.x > -0.1 and on.x < 1.1 and on.y > -0.1 and on.y < 1.1:  # However small, or half behind something.
			here.append(sub)
		var at := _in_card(sub, lens)
		if at.x < 0.0:
			continue
		if sub.what == "":
			continue
		var off := at.distance_to(Vector2(0.5, 0.5)) + (0.0 if not Album.has(game.sim, sub.key, sub.what) else 1.0) - (0.7 if is_instance_valid(_about) and sub.node == _about else 0.0)
		if off < least:
			least = off
			best = sub
	if best.is_empty():
		return {}
	here.erase(best)
	here.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.node.global_position.distance_to(best.node.global_position) < b.node.global_position.distance_to(best.node.global_position))
	var out := best.duplicate()
	out.again = Album.written(_recipe(lens, [best] + here.slice(0, MOST_IN_IT)))
	return out


## Where in the card somebody is, or (-1, -1) if they aren't, are too small to make out or stand behind something.
func _in_card(sub: Dictionary, lens: Dictionary) -> Vector2:
	var middle := _middle(sub)
	var none := Vector2(-1, -1)
	if not middle.is_finite():
		return none
	var at := Portrait._across(lens, middle)
	if at.x != clampf(at.x, EDGE, 1.0 - EDGE) or at.y != clampf(at.y, EDGE, 1.0 - EDGE):
		return none
	var eye: Vector3 = lens.from.origin
	if float(sub.high) / maxf(eye.distance_to(middle), 0.1) / float(lens.high) < SMALLEST:
		return none
	return none if game.shore == null and game.home.covers(eye, middle + Vector3(0, float(sub.high) * 0.4, 0)) else at


## Kept, with its picture on this phone. Gives the card in the album.
func keep(moment: Dictionary, picture: Image) -> Dictionary:
	var words := Album.words_for(game.sim, moment.what, moment.id)
	var place: String = game.ashore.part().place if game.shore else "home"
	var evicted := Album.cards(game.sim).map(func(c: Dictionary) -> String: return file_of(c))
	var card := Album.add(game.sim, moment.what, moment.who, words, place, moment.again, game.clock.now())
	for c: Dictionary in Album.cards(game.sim):
		evicted.erase(file_of(c))
	for file: String in evicted:
		DirAccess.remove_absolute(file)
	_store(card, picture)
	game.save()
	return card


func kept_line(moment: Dictionary) -> String:
	var words: Dictionary = Album.data.words
	return words.kept_both if moment.who.size() > 1 else (words.kept as String).format({"who": moment.called})


# --- The recipe ---------------------------------------------------------------------------------------------------


## All it takes to draw it again, measured from the home, the room or the beach it was taken in.
func _recipe(lens: Dictionary, cast: Array) -> Dictionary:
	var base: Transform3D = (game.ashore.part() as Node3D).global_transform if game.shore else game.home.global_transform
	var back := base.affine_inverse()
	var eye: Transform3D = back * (lens.from as Transform3D)
	var q := eye.basis.orthonormalized().get_rotation_quaternion()
	var out := {"eye": [eye.origin.x, eye.origin.y, eye.origin.z, q.x, q.y, q.z, q.w, lens.high, lens.off.x, lens.off.y], "hour": game.shown_hour(0.0), "cast": cast.map(_written_down.bind(back))}
	var person: PersonModel = game.person
	if person.is_visible_in_tree() and _in_card({"node": person, "high": 1.5}, lens).x >= 0.0:
		var worn := {}
		for slot: String in Wardrobe.worn(game.sim):
			worn[slot] = Wardrobe.look_of(Wardrobe.worn(game.sim)[slot])
		out.me = {"at": _place(back * person.global_transform), "act": person.action, "on": worn}
	if game.shore:
		return out
	var home: Dictionary = game.sim.state.home
	var middle: Vector3 = back * (cast[0].node as Node3D).global_position
	var near: Array = []
	for thing: Dictionary in home.items + home.plants:
		if not game.home.things.has(int(thing.uid)):
			continue
		var at: Vector3 = game.home.things[int(thing.uid)].global_position
		var on := Portrait._across(lens, at + Vector3(0, 0.3, 0))
		if on.x > -0.35 and on.x < 1.35 and on.y > -0.35 and on.y < 1.35 and on != Vector2(-1, -1):
			near.append([(back * at).distance_to(middle), thing])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	out.near = "".join(near.slice(0, NEAR).map(func(n: Array) -> String: return Then.line_of(n[1])))
	out.land = ",".join(home.terraces)
	if game.rooms.on():
		out.room = [int(home.get("style", 0)), Rooms.floor_of(home)]
	return out


func _place(on: Transform3D) -> Array:
	return [on.origin.x, on.origin.y, on.origin.z, on.basis.get_euler().y]


func _written_down(sub: Dictionary, back: Transform3D) -> Dictionary:
	var on: Transform3D = back * sub.node.global_transform
	var out := {"id": sub.id, "at": _place(on), "act": "", "for": 0.0, "n": 0}
	var worn := Wardrobe.on(game.sim, sub.key)
	if sub.has("pal"):
		var p: SmallCrabs.Pal = sub.pal
		out.merge({"crab": p.c.age, "shell": p.c.shell, "n": int(p.c.glaze), "act": p.pose, "for": minf(p.since, 9.0), "snug": p.whole.snug}, true)
		if not p.c.get("keeps", []).is_empty():
			out.keeps = p.c.keeps
		if p.scene == "hat":
			worn = SillyPlay.hat_down(worn)
	else:
		var a: Animal = sub.node
		out.merge({"n": a.kind, "act": a.doing, "for": fmod(a.since, 9.0), "big": on.basis.get_scale().x, "young": a.young}, true)
		if sub.what == "carry":
			out.load = sub.kin._loads[int(sub.one.own.uid)].get_meta("of", "")
	if not worn.is_empty():
		out.on = worn
	return out


# --- Pictures on this phone ---------------------------------------------------------------------------------------


## The picture of a card as it is on this phone, or null if it has to be drawn again.
func picture(card: Dictionary) -> Texture2D:
	var file := file_of(card)
	var image := Image.load_from_file(file) if FileAccess.file_exists(file) else null
	return ImageTexture.create_from_image(image) if image else null


func file_of(card: Dictionary) -> String:
	return "%s/%s_%d_%d.jpg" % [_folder(), game.sim.state.save_id, int(card.uid), int(card.t)]


func _folder() -> String:
	return game.save_file.path.get_basename() + "_album"


func _store(card: Dictionary, picture: Image) -> void:
	if picture == null:
		return
	var small: Image = picture.duplicate()
	small.convert(Image.FORMAT_RGB8)
	if small.get_size() != SIZE:
		small.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(_folder())
	small.save_jpg(file_of(card), GOOD)  # With no room on the phone it is drawn again when it is asked for.


## Has the picture of a card drawn again, and hands it over once it is there, or null. One at a time.
func want(card: Dictionary, ready_: Callable) -> void:
	_queue.append([card, ready_])
	if _drawing:
		return
	_drawing = true
	while not _queue.is_empty():
		var next: Array = _queue.pop_front()
		var there := picture(next[0])
		if there == null:
			var drawn := await AlbumView.draw(game, next[0])
			_store(next[0], drawn)
			there = ImageTexture.create_from_image(drawn) if drawn else null
		if (next[1] as Callable).is_valid():
			next[1].call(there)
	_drawing = false


## Files of cards that are gone. Another home on this phone keeps its own, unless there are very many.
func _sweep() -> void:
	if not DirAccess.dir_exists_absolute(_folder()):
		return
	var mine := {}
	for c: Dictionary in Album.cards(game.sim):
		mine[file_of(c).get_file()] = true
	var others: Array = []
	for file in DirAccess.get_files_at(_folder()):
		if mine.has(file):
			continue
		if file.begins_with(str(game.sim.state.save_id)):
			DirAccess.remove_absolute(_folder() + "/" + file)
		else:
			others.append([FileAccess.get_modified_time(_folder() + "/" + file), file])
	others.sort()
	for each: Array in others.slice(0, maxi(0, others.size() - MOST_FILES)):
		DirAccess.remove_absolute(_folder() + "/" + each[1])
