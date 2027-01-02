class_name Dressing
extends Node
## Clothes, by hand: taking them off the line and hanging them up, sewing at the basket, dyeing with a flower, and putting
## them on small crabs and animals.
## The rules are in core/wardrobe.gd.

const PEG_REACH := 60.0  ## How near a peg a touch on the line must be, in points.
const BARE := 12.0  ## An empty peg only counts when it is this much nearer than anything that hangs there, in points.
const DYE_REACH := 64.0
const WEAR_REACH := 90.0
const NAMED_REACH := 60.0  ## How near one of the animals with a name something has to be let go, in points.
const CLOSE_TO := 0.28  ## How near the view comes at most to whoever is being dressed from the cloth, if they are large,
const NEAREST := 0.085  ## and if they are very small.
const LOW_ASHORE := 0.34  ## How far down the screen their middle is on a beach, over the tray.
const FITS := 3.4  ## How many of them would fit in the picture from top to bottom.

var game: Node
var _basket := -1  ## The basket the clothes lie beside, or -1.
var cast: Array[Callable] = []  ## Whoever draws the animals with a name adds one: it takes an id and gives that Animal if it is about, or null.
var whose := {}  ## Who the cloth was laid out for by dress_up(): {who, name, kind}.
var _asked := {}  ## Whom it was offered to dress after a talk, so that it is offered once in a sitting.
var _look_in := 0.0
var _over := ""  ## Whoever the garment in the hand is over.
var _near := 0.0  ## How far the view has gone from the player to whoever is being dressed, 0 to 1.
var _spot := Vector3.ZERO  ## Where they are.
var _line := -1  ## The line the cloth was laid out for, and the peg that is next.
var _peg := 0
var _said_hang := false  ## Said once in a sitting.
var _shown := ""  ## What the person has on now, as drawn.
var off := []  ## Uids of what is worn but off for a moment, in the bath or in the wash. It is still theirs, also if the game is closed now.


func _init(main: Node) -> void:
	game = main


## Whatever the rules say they wear, as PersonModel.dress takes it.
func worn_now() -> Dictionary:
	var worn := seen_on()
	worn.merge(Carry.worn(game.sim))
	if game.help_yourself.lent != "":  # It goes over everything, and there is no room for a pack.
		worn.lent = {"id": game.help_yourself.lent}
		worn.erase("back")
		worn.erase("neck")
		worn.erase("side")
	return worn


## Puts that on the person.
func refresh() -> void:
	var worn := worn_now()
	var rosy := Kitchen.is_fed(game.sim, game.clock.now())
	var looks := HeadModels.tidy(game.sim.state.get("looks"))
	var now := "%s %s %s" % [worn, rosy, looks]
	if now != _shown:
		_shown = now
		game.person.looks = looks
		game.person.dress(worn, rosy)


## What the person is seen in, by slot, for whoever draws them.
func seen_on() -> Dictionary:
	var worn := {}
	for item: Dictionary in Wardrobe.worn(game.sim).values():
		if int(item.uid) not in off:
			worn[Wardrobe.about(item.id).slot] = Wardrobe.look_of(item)
	return worn


## The page for choosing how you look, from the sewing basket or from Settings. `back` is for where it was opened from.
func open_looks(back := Callable()) -> void:
	game.sim.mark_seen("looks_told")
	game.hud.close()
	game.sound.effect("page", 1.0, 0.8)
	game.crabs.book = LooksPage.new(game.crabs, game.hud._safe, back)
	game.hud.show_page(game.crabs.book)


## Whether the clothes can be laid out here. They are at home.
func can_change() -> bool:
	return game.mode == game.Mode.HOME and game.shore == null and not game.travel.seated and not game.together.away.on()


## Back in the garden, in whatever was chosen.
func show_off() -> void:
	_flourish()
	game.person.be_glad(2.0)


## The person gives a small bounce, as a thing does when touched.
func _flourish() -> void:
	refresh()
	var person: PersonModel = game.person
	var out: Vector3 = person.get_parent().to_local(game.view.global_position) - person.position
	var round_to := person.rotation.y + wrapf(atan2(out.x, out.z) - person.rotation.y, -PI, PI)
	if not game.walker.is_walking():  # Round to whoever is watching, to be looked at.
		person.create_tween().tween_property(person, "rotation:y", round_to, 0.45).set_trans(Tween.TRANS_SINE)
	person.scale = Vector3(1.04, 0.86, 1.04)
	person.create_tween().tween_property(person, "scale", Vector3.ONE * 0.95, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	game.sound.effect("cloth", 1.0, 0.9)


# --- The line ---------------------------------------------------------------------------------------------------------


## The peg nearest the touch. What hangs there can be worn or taken down. An empty one takes what was put on last, or asks
## which when there are clothes in the basket too.
func touch_line(line: Dictionary, at: Vector2) -> void:
	var node: Node3D = game.home.things[int(line.uid)]
	var hung := Wardrobe.on_line(game.sim, int(line.uid))
	var peg := -1
	var near := INF
	for i: int in Wardrobe.PEGS[line.id]:
		# What hangs there is nearly always what they are after. Seen from its end the whole line is one place to touch, and
		# somebody trying on a shirt must not lose their coat to the peg beside it.
		var gap: float = game.screen_gap(node.global_transform * (ObjectModels.peg(i, line.id) - Vector3(0, 0.32, 0)), at) - (BARE if hung.has(i) else 0.0)
		if gap < near:
			near = gap
			peg = i
	if not hung.is_empty() and not hung.has(peg) and (near > PEG_REACH or not game.sim.seen("dressed")):  # On a post, or before they have ever tried anything on.
		peg = hung.keys()[0]
	if hung.has(peg):
		ask_hung(line, peg)
	else:
		go_to_peg(line, peg)


## What can be done with a garment that hangs on a line or a rail. Nothing has happened yet.
func ask_hung(on: Dictionary, peg: int) -> void:
	var hung := Wardrobe.on_line(game.sim, int(on.uid))
	var item: Dictionary = hung[peg]
	var uid := int(item.uid)
	var is_linen := Linen.is_linen(item)
	var offers := [["make", _go_and.bind(on, peg, _take_down.bind([uid]))] if is_linen else ["wear", _go_and.bind(on, peg, _wear_hung.bind(uid))]]
	var says: String = (game.words.laundry.is_damp if Laundry.is_wet(item) else "{what}.").format({"what": Wardrobe.about(item.id).name})
	var friend := _known(item.whose) if item.has("whose") else {}
	if friend.get("kind", "") != "":
		offers.push_front(["return", _go_and.bind(on, peg, _give_back.bind(uid))])
		says += " " + (game.words.laundry.whose as String).format({"name": friend.name})
	if not game.sim.is_first_visit():
		if not is_linen:
			offers.append(["down", _go_and.bind(on, peg, _take_down.bind([uid]))])
		if hung.size() > 1:
			offers.append(["gather", _go_and.bind(on, peg, _take_down.bind(hung.values().map(func(i: Dictionary) -> int: return int(i.uid))))])
	game.arrange.ask(on, offers)
	game.hud.say(says, 4.0)


## Walks to it and reaches up.
func _go_and(on: Dictionary, peg: int, then: Callable) -> void:
	go_to_peg(on, peg, func() -> void:
		game.person.action = "tie"
		var errand: int = game.walker.errand
		await get_tree().create_timer(0.4).timeout
		if game.person.action != "tie" or errand != game.walker.errand:
			return  # Called away.
		game.person.action = ""
		then.call()
		game.sound.effect("peg", 1.0, 0.6)
		game.buzz(0.2)
		game.home.refresh())


func _wear_hung(uid: int) -> void:
	var item := Wardrobe.by_uid(game.sim, uid)
	if item.is_empty() or item.at != "line":
		return
	if Laundry.is_wet(item):
		game.hud.say(game.words.laundry.damp, 2.6)
	if Wardrobe.wear(game.sim, uid, game.clock.now()):
		game.hud.say(game.words.home.sunny.format({"what": str(Wardrobe.about(item.id).name).to_lower()}), 2.6)
	_flourish()


## On whoever it was taken off for the wash, wherever they are. Dried out of doors with a flower's scent, it pleases them a little more.
func _give_back(uid: int) -> void:
	var item := Wardrobe.by_uid(game.sim, uid)
	if item.get("at") != "line" or not item.has("whose"):
		return
	var friend := _known(item.whose)
	var sweet: String = item.scent if item.get("aired", false) and Wardrobe.dyes().has(item.get("scent")) else ""
	if give(friend, item) and sweet != "":
		var middle := _middle_of(friend.who)
		if middle != Vector3.INF:
			game.crabs.sparkle(middle + Vector3(0, 0.3, 0))
		_says((game.words.laundry.smells as String).replace("{flower}", str(game.content.plants[sweet].name).to_lower()), friend, item)


## Clothes go into the basket, and what belongs on a bed goes back there.
func _take_down(uids: Array) -> void:
	var linen := ""
	var clothes := false
	for uid: int in uids:
		var item := Wardrobe.by_uid(game.sim, uid)
		if item.get("at") != "line":
			continue
		if Linen.is_linen(item):
			linen = item.id
			Linen.put_back(game.sim, item)
		else:
			Wardrobe.take_off(game.sim, uid)
			clothes = true
	game.sound.effect("cloth", 1.0, 0.7)
	if clothes or linen != "":
		game.hud.say(game.words.laundry.down if clothes else game.words.laundry.back[linen], 3.0)


func go_to_peg(line: Dictionary, peg: int, then := Callable()) -> void:
	var node: Node3D = game.home.things.get(int(line.uid))
	if node == null:  # Put away since.
		return
	var cells: Array = game.sim.cells(line.id, Sim.tile_of(line), int(line.turn))
	# The cell under that peg, whichever way round the line stands.
	var under: Vector3 = node.position + node.basis.orthonormalized() * ObjectModels.peg(peg, line.id)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return game.home.tile_middle(a).distance_squared_to(under) < game.home.tile_middle(b).distance_squared_to(under))
	var to: Array[Vector2i] = [cells[0]]
	game.walker.go(to, true, then if then.is_valid() else _at_peg.bind(int(line.uid), peg))


func _at_peg(line_uid: int, peg: int) -> void:
	var sim: Sim = game.sim
	if sim.by_uid(line_uid).is_empty():
		return
	if Wardrobe.on_line(sim, line_uid).has(peg):  # Taken since.
		return
	if Wardrobe.worn(sim).is_empty() and _to_put_up().is_empty():
		game.hud.say(game.words.home.nothing_on, 2.6)
		return
	var wet := not Laundry.to_hang(sim).is_empty()
	if not wet and not _to_put_up().is_empty():
		_line = line_uid
		_peg = peg
		game.satchel.open("hang")
		if game.hud.cloth.open and not _said_hang:
			_said_hang = true
			game.hud.say(game.words.home.hang, 3.0)
		return
	game.person.action = "tie"
	var errand: int = game.walker.errand
	await get_tree().create_timer(0.4).timeout
	if game.person.action != "tie" or errand != game.walker.errand:
		return  # Called away.
	game.person.action = ""
	var now: float = game.clock.now()
	if game.wash_day.hang_wet(line_uid, peg).is_empty():
		Wardrobe.hang(sim, line_uid, peg, now)
	game.sound.effect("peg", 1.0, 0.6)
	game.buzz(0.2)
	game.home.refresh()
	_flourish()


## What is in the basket and could hang. A quilt goes up once it has been washed.
func _to_put_up() -> Array:
	return Wardrobe.in_basket(game.sim).filter(func(i: Dictionary) -> bool: return not Linen.waits(i))


## What could go on the line: first what is in the basket, then what they have on.
func fill_line(cloth: Cloth) -> void:
	for at: String in ["basket", "worn"]:
		for item: Dictionary in Wardrobe.items(game.sim):
			if item.at == at and not Linen.waits(item):
				cloth.things.append(_laid_out(item))


## A touch on that cloth hangs it up. The cloth stays for the next one while there are pegs, and clothes in the basket.
func act_line(thing: Dictionary) -> void:
	var item := Wardrobe.by_uid(game.sim, int(thing.id))
	if not game.sim.by_uid(_line).is_empty() and not item.is_empty():
		_hang_up(item, _line, _peg)
	_peg = _bare_peg(_line, _peg)
	if _peg < 0 or _to_put_up().is_empty():
		game.hud.cloth.open = false
	else:
		game.satchel.fill()


func _hang_up(item: Dictionary, line_uid: int, peg: int) -> void:
	var was_worn: bool = item.at == "worn"
	if Wardrobe.put_up(game.sim, int(item.uid), line_uid, peg, game.clock.now()).is_empty():
		return
	game.sound.effect("peg", 1.0, 0.6)
	game.buzz(0.2)
	game.home.refresh()
	if was_worn:
		_flourish()


## The next empty peg after this one, round to the first again, or -1.
func _bare_peg(line_uid: int, after: int) -> int:
	var hung := Wardrobe.on_line(game.sim, line_uid)
	var pegs: int = Wardrobe.PEGS.get(game.sim.by_uid(line_uid).get("id"), 0)
	for i in pegs:
		var peg := (after + i) % pegs
		if not hung.has(peg):
			return peg
	return -1


## The empty peg something was let go at: [line, peg, how far in points], or [].
func _peg_under(at: Vector2, finger: Vector2) -> Array:
	var best := []
	var near := PEG_REACH
	for line: Dictionary in game.sim.state.home.items:
		if Sizes.kind(line.id) != "washing_line" or not game.home.things.has(int(line.uid)) or not game.home.things[int(line.uid)].visible:
			continue
		var hung := Wardrobe.on_line(game.sim, int(line.uid))
		for peg: int in Wardrobe.PEGS[line.id]:
			var there: Vector3 = game.home.things[int(line.uid)].global_transform * (ObjectModels.peg(peg, line.id) - Vector3(0, 0.32, 0))
			var gap: float = minf(game.screen_gap(there, at), game.screen_gap(there, finger))
			if not hung.has(peg) and gap < near:
				near = gap
				best = [int(line.uid), peg, gap]
	return best


# --- The basket -------------------------------------------------------------------------------------------------------


## Either basket has both sewing and knitting in it, so that one of them is enough.
func touch_basket(basket: Dictionary) -> void:
	game.walker.go([Sim.tile_of(basket)] as Array[Vector2i], true, func() -> void:
		game.home.pop(int(basket.uid), 0.08, false)
		game.crabs.come_and_look(Sim.tile_of(basket), 14.0)  # What is being made may be for them.
		open_clothes(int(basket.uid)))


## What there is to sew and to wear. From a basket (its uid) knitting lies beside it, and from a screen or a chest of drawers it doesn't.
func open_clothes(basket := -1) -> void:
	_basket = basket
	game.satchel.open("sewing")


## From the sewing to the knitting, at the same basket.
func to_knitting() -> void:
	if game.rooms.on():
		game.hud.say(game.words.quiet.indoors)
		return
	var basket: Dictionary = game.sim.by_uid(_basket)
	if basket.is_empty():
		return
	game.sound.effect("page", 1.1, 0.5)
	game.hud.cloth.open = false
	game.hud.hush()
	game.pastimes.named("knitting").begin_at(basket)


## Lays out what can be sewn, then flowers to dye with, then clothes to change into, then what needs more.
func fill(cloth: Cloth) -> void:
	var sim: Sim = game.sim
	var ready := []
	var later := []
	for id: String in Wardrobe.garments():
		var about := Wardrobe.about(id)
		if not about.has("cost") or not Patterns.knows(sim, id):
			continue
		var short := Wardrobe.short_of(sim, id)
		var thing := _to_sew(id)
		if short.is_empty():
			ready.append(thing)
		else:
			thing.short = "%d more flower%s" % [int(short.flower), "" if int(short.flower) == 1 else "s"] if short.has("flower") else Satchel.list(short) + " more"
			thing.from = short.keys()[0]
			later.append(thing)
	cloth.things.append_array(ready)
	if Wardrobe.items(sim).any(Wardrobe.is_dyed):  # First, as among the colours of a chair, and as free.
		cloth.things.append({"kind": "dye", "id": Wardrobe.OWN, "picture": game.hud.thumbs.get("water_bowl"), "under": "plain water", "name": "Own colour"})
	for id: String in sim.state.bag.gifts:
		if Wardrobe.dyes().has(id) and int(sim.state.bag.gifts[id]) > 0:
			cloth.things.append({"kind": "dye", "id": id, "picture": game.hud.thumbs.get("gift:" + id), "under": "for dyeing", "name": _first_up(game.content.plants.get(id, {}).get("gift", "flower"))})
	for id: String in Tea.wet(sim):
		cloth.things.append({"kind": "dye", "id": Tea.WET + id, "picture": game.hud.thumbs.get("gift:" + id), "under": "left in the pot", "name": _first_up(Tea.word(id))})
	for at: String in ["basket", "worn", "friend"]:
		for item: Dictionary in Wardrobe.items(sim):
			if item.at == at and not Linen.is_linen(item):
				cloth.things.append(_laid_out(item))
	cloth.things.append_array(later)
	if Fleece.has_basket(sim) and not sim.by_uid(_basket).is_empty():
		cloth.pages.append({"kind": "knitting", "id": "knitting", "paint": Fleece.BASKET, "picture": game.satchel.picture_of(Fleece.BASKET), "name": "Knitting"})
	cloth.pages.append({"kind": "looks", "id": "looks", "picture": game.hud.thumbs.get("looks"), "name": "How you look"})


func _laid_out(item: Dictionary) -> Dictionary:
	var worn := Wardrobe.look_of(item)
	var under := "in the basket"
	match item.at:
		"worn": under = "wearing"
		"line": under = "on the line"
		"friend": under = "on " + name_of(item.who)
	return {"kind": "garment", "id": str(int(item.uid)), "picture": picture(worn.id, worn.dye), "under": under, "name": short_name(Wardrobe.about(item.id).name)}


static func short_name(called: String) -> String:
	return {"Patchwork jacket": "Jacket", "Flower crown": "Crown", "Fisher's jumper": "Jumper", "Bell ribbon": "Bell", "Pair of socks": "Socks",
		"Winter coat": "Coat", "Walking boots": "Boots", "Shoulder bag": "Bag", "Patterned jumper": "Patterned", "Cable jumper": "Cables", "Hat with ears": "Ear hat", "Knitted blanket": "Blanket", "Bobble hat": "Bobble hat"}.get(called, called)


## Its picture, painting a dyed one the first time it is asked for.
func picture(id: String, dye: String) -> Texture2D:
	if Knitted.is_knitted(id):  # Its rows are what matters, and there are as many looks as pieces.
		return ScarfTray.tile_of({"id": id, "runs": Knitted.read(dye)})
	var pictures: Dictionary = game.hud.thumbs
	var key := Thumbs.wear_key(id, dye)
	if not pictures.has(key) and not pictures.is_empty():
		_paint(id, dye)
	return pictures.get(key, pictures.get(Thumbs.wear_key(id, "")))


func _paint(id: String, dye: String) -> void:
	await Thumbs.add_garment(game.hud.thumbs, game.look, self, id, dye)
	if game.hud.cloth.open and (game.satchel.mode in ["sewing", "dress", "hang"] or game.satchel.mode.begins_with("home:")):
		game.satchel.fill()


## A touch on something on the sewing cloth.
func act(thing: Dictionary) -> void:
	var sim: Sim = game.sim
	match thing.kind:
		"garment":
			var item := Wardrobe.by_uid(sim, int(thing.id))
			if item.is_empty():
				return
			if item.at == "friend":
				hand_back(item)
				game.satchel.fill()
				return
			if item.at == "worn":
				Wardrobe.take_off(sim, int(item.uid))
				sim.mark_seen("undressed")
			else:
				Wardrobe.wear(sim, int(item.uid), game.clock.now())
				if not sim.seen("undressed"):
					game.hud.say(game.words.home.worn, 4.0)
			_flourish()
			game.satchel.fill()
		"sew":
			sew(thing.id)
		"dye":
			game.hud.say(game.words.home.dye_out if thing.id == Wardrobe.OWN else game.words.home.dye, 4.0)


## Two or three seconds of needle and thread, and it is on.
func sew(id: String) -> void:
	var sim: Sim = game.sim
	var item := Wardrobe.sew(sim, id, game.clock.now())
	if item.is_empty():
		return
	game.hud.cloth.open = false
	game.satchel.linger = 3.2
	var before: Dictionary = Wardrobe.worn(sim).get(Wardrobe.about(id).slot, {})
	Wardrobe.wear(sim, int(item.uid), game.clock.now())
	var person: PersonModel = game.person
	person.action = "tie"
	var node := Node3D.new()
	game.home.add_child(node)
	var worn := Wardrobe.look_of(item)
	var part: MeshInstance3D = game.look.put_mesh(ClothesModels.hung(worn.id, worn.dye), node)
	part.position.y = 0.35
	node.position = person.position + Basis(Vector3.UP, person.rotation.y) * Vector3(0, 0.75, 0.62)
	node.rotation.y = person.rotation.y
	node.scale = Vector3.ONE * 0.05
	var t := node.create_tween()
	for i in 5:
		t.tween_callback(func() -> void:
			game.sound.effect("stitch", 1.0, 0.6)
			game.sound.effect("note", pow(2.0, [0, 4, 7, 9, 12][i] / 12.0), 0.4))
		t.tween_property(node, "scale", Vector3.ONE * 0.62 * (i + 1) / 5.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.25)
	t.tween_property(node, "position", person.position + Vector3(0, 1.0, 0), 0.2)
	t.parallel().tween_property(node, "scale", Vector3.ONE * 0.2, 0.2)
	t.tween_callback(func() -> void:
		node.queue_free()
		if person.action == "tie":
			person.action = ""
		_flourish()
		game.buzz(0.4)
		game.hands.puff(person.global_position + Vector3(0, 0.6, 0), 0.7)
		if item.has("woven"):  # Cloth takes a while to weave, so it can be had back.
			game.arrange.offer_undo(_place_of(item), _unpick.bind(int(item.uid), int(before.get("uid", -1))))
		if game.sim.seen("undressed"):
			game.hud.say(Wardrobe.about(id).name + ".", 2.0)
		else:
			game.hud.say("%s. %s" % [Wardrobe.about(id).name, game.words.home.worn_new], 5.0))


## What has only just been sewn is cloth again, and what they had on before is back on.
func _unpick(uid: int, before: int) -> void:
	if not Tailoring.unpick(game.sim, uid):
		game.hud.say(game.words.hints.undo_not, 4.0)
		return
	if Wardrobe.by_uid(game.sim, before).get("at") == "basket":
		Wardrobe.wear(game.sim, before, game.clock.now())
	refresh()
	game.home.refresh()
	game.hud.bump()
	game.sound.effect("cloth", 0.9, 0.8)
	game.buzz(0.2)
	game.save()


# --- Dyeing -----------------------------------------------------------------------------------------------------------


## Whatever the flower was let go over, worn or hanging, takes its colour, or its own again from plain water. Undo lies
## beside it for a while, and gives back the colour it had and the flower.
func drop_dye(plant: String, at: Vector2) -> bool:
	_over = ""
	var sim: Sim = game.sim
	var friend := who_at(at, at)
	if not friend.is_empty():
		var theirs := Wardrobe.items_on(sim, friend.who).filter(func(i: Dictionary) -> bool: return not Knitted.is_knitted(i.id))
		if not theirs.is_empty():
			theirs.sort_custom(func(a: Dictionary, _b: Dictionary) -> bool: return Wardrobe.about(a.id).slot == ("head" if at.y < friend.at.y else "neck"))
			var to: Variant = Wardrobe.own_dye(theirs[0]) if plant == Wardrobe.OWN else Tea.plant_of(plant)
			if not Wardrobe.likes_dye(to, friend.who, friend.kind):  # Said before the flower is used up.
				_answers(friend, theirs[0], "wont")
				return true
			if theirs[0].dye == to:  # Nor does it go on to whatever the player has on behind them.
				_says(Wardrobe.words().same_colour, friend, theirs[0])
				return true
			if _dye(theirs[0], plant, func() -> Vector3: return _middle_of(friend.who)):
				game.sound.play("water")
				show_friends()
				_answers(friend, theirs[0], "colour" if to in Wardrobe.taste(friend.who, friend.kind).get("colours", []) else "fine")
				return true
	var best := _clothes_at(at)
	if not best.is_empty() and Knitted.is_knitted(best.id):
		game.hud.say(game.words.scarves.no_dye, 5.0)
		return true
	if best.is_empty() or not _dye(best, plant, _place_of(best)):
		return false
	game.sound.play("water")
	game.buzz(0.25)
	game.home.refresh()
	if best.at == "worn":
		_flourish()
		game.person.flash()
	return true


func _dye(item: Dictionary, plant: String, where: Callable) -> bool:
	if Knitted.is_knitted(item.id):  # Its colours were chosen row by row.
		return false
	var was: Variant = item.dye
	var uid := int(item.uid)
	if not (Wardrobe.undye(game.sim, uid) if plant == Wardrobe.OWN else Wardrobe.dye(game.sim, uid, plant)):
		return false
	game.arrange.offer_undo(where, _undye.bind(uid, was, item.dye, plant if plant != Wardrobe.OWN else ""))
	game.save()
	return true


func _undye(uid: int, was: Variant, now_dyed: Variant, flower: String) -> void:
	if not Wardrobe.dye_back(game.sim, uid, was, now_dyed, flower):
		game.hud.say(game.words.hints.undo_not, 4.0)
		return
	refresh()
	show_friends()
	game.home.refresh()
	game.hud.bump()
	game.sound.effect("water", 1.5, 0.45)
	game.buzz(0.2)
	game.save()


## Where a garment the player has on, or that hangs on a line, is in the world.
func _place_of(item: Dictionary) -> Callable:
	if item.at == "line":
		var line := int(item.line_uid)
		var peg := ObjectModels.peg(int(item.peg), game.sim.by_uid(line).get("id", ""))
		return func() -> Vector3: return game.home.things[line].global_transform * (peg - Vector3(0, 0.32, 0)) if game.home.things.has(line) else Vector3.INF
	return func() -> Vector3: return game.person.global_transform * Vector3(0, 0.62, 0)


## Whether something out of the satchel was let go over clothes that the same out of the sewing basket would dye.
func is_for_dyeing(plant: String, at: Vector2) -> bool:
	return Wardrobe.dyes().has(plant) and not _clothes_at(at, 34.0).is_empty()


## Why a flower from the basket coloured nothing.
func why_not_dyed(plant: String, at: Vector2) -> String:
	var best := _clothes_at(at)
	if not best.is_empty() and best.dye == (Wardrobe.own_dye(best) if plant == Wardrobe.OWN else Tea.plant_of(plant)):
		return Wardrobe.words().same_colour
	var friend := who_at(at, at)
	return (Wardrobe.words().nothing_to_dye as String).format({"name": friend.name}) if best.is_empty() and not friend.is_empty() else game.words.home.dye_missed


## What the player has on, or what hangs on a line, nearest to a point on the screen. Or {}.
func _clothes_at(at: Vector2, reach := DYE_REACH) -> Dictionary:
	var sim: Sim = game.sim
	var person: PersonModel = game.person
	var best := {}
	var near := reach
	var spots := {"head": 1.5, "neck": 0.95, "body": 0.62, "feet": 0.12, "side": 0.56}
	for slot: String in Wardrobe.worn(sim):
		var gap: float = game.screen_gap(person.global_transform * Vector3(0, spots[slot], 0), at)
		if gap < near:
			near = gap
			best = Wardrobe.worn(sim)[slot]
	for line: Dictionary in sim.state.home.items:
		if Sizes.kind(line.id) == "washing_line" and game.home.things[int(line.uid)].visible:
			var hung := Wardrobe.on_line(sim, int(line.uid))
			for peg: int in hung:
				var gap: float = game.screen_gap(game.home.things[int(line.uid)].global_transform * (ObjectModels.peg(peg, line.id) - Vector3(0, 0.32, 0)), at)
				if gap < near and not Linen.is_linen(hung[peg]):
					near = gap
					best = hung[peg]
	return best


# --- On an animal -----------------------------------------------------------------------------------------------------


## Whoever could wear something and is at one of these points on the screen: {who, name, kind, at, pal or kin}, or {}.
## `at` is the middle of them on the screen. Anybody new who can be dressed is found here, in show_friends() and in _known().
func who_at(at: Vector2, finger: Vector2) -> Dictionary:
	var p: SmallCrabs.Pal = game.crabs.under(at, finger)
	var c: Dictionary = game.kin.who_at([at, finger]) if game.shore == null and not game.rooms.on() else {}
	var gap := func(where: Vector3) -> float: return minf(game.screen_gap(where, at), game.screen_gap(where, finger))
	var there := _middle_of(Kin.key(c)) if not c.is_empty() else Vector3.INF
	var id := _named_at(at, finger)
	if id != "":  # Whoever is nearest.
		var them := _middle_of("named:" + id)
		if (p == null or gap.call(them) < gap.call(p.middle())) and (there == Vector3.INF or gap.call(them) < gap.call(there)):
			return _known("named:" + id).merged({"at": game.view.unproject_position(them)})
	if p != null and (c.is_empty() or there == Vector3.INF or gap.call(p.middle()) <= gap.call(there)):
		return _known(CrabPlay.key(p.c)).merged({"at": game.view.unproject_position(p.middle()), "pal": p})
	if not c.is_empty():
		return _known(Kin.key(c)).merged({"at": game.view.unproject_position(there) if there != Vector3.INF else at, "kin": c})
	return {}


## Whichever of the animals with a name is there on the screen, or "".
func _named_at(at: Vector2, finger: Vector2) -> String:
	var best := ""
	var near := NAMED_REACH
	for id: String in Named.all():
		var middle := _middle_of("named:" + id)
		if middle != Vector3.INF:
			var gap: float = minf(game.screen_gap(middle, at), game.screen_gap(middle, finger))
			if gap < near:
				near = gap
				best = id
	return best


## One of the animals with a name, if it is about and drawn as itself.
func _named(id: String) -> Animal:
	for each in cast:
		var there: Variant = each.call(id)
		if is_instance_valid(there) and there is Animal and there.is_visible_in_tree():
			return there
	return null


## Who a key in the wardrobe belongs to: {who, name, kind, slots}.
func _known(who: String) -> Dictionary:
	var uid := int(who.get_slice(":", 1))
	match who.get_slice(":", 0):
		"crab":
			var c: Dictionary = game.crabs.rules.by_uid(uid)
			if not c.is_empty():
				return {"who": who, "name": game.crabs.rules.name_of(c), "kind": c.kind, "slots": Wardrobe.FITS_ANYONE}
		"animal":
			var c := Kin.by_uid(game.sim, uid)
			if not c.is_empty():
				return {"who": who, "name": Kin.called(c), "kind": c.id, "slots": Outfit.slots(c.id)}
		"named":
			var id := who.get_slice(":", 1)
			return {"who": who, "name": Named.about(id).get("name", "a friend"), "kind": who, "slots": Outfit.slots(id)}
	return {"who": who, "name": "a friend", "kind": "", "slots": Wardrobe.FITS_ANYONE}


func name_of(who: String) -> String:
	return _known(who).name


## The garment as it is carried, small enough to see who is under it.
func in_hand(uid: int) -> Mesh:
	var look := Wardrobe.look_of(Wardrobe.by_uid(game.sim, uid))
	return ClothesModels.hung(look.id, look.dye)


## Whether what is in the hand could go to somebody other than the player: clothes, or a flower for clothes somebody has on.
func is_for_others() -> bool:
	match game.hands.carrying.get("how", ""):
		"garment": return true
		"dye": return Wardrobe.items(game.sim).any(func(i: Dictionary) -> bool: return i.at == "friend")
	return false


## Who a garment would go to if it were let go now: nobody when a peg that could have it is nearer.
func _would_get(item: Dictionary, at: Vector2, finger: Vector2) -> Dictionary:
	var friend := who_at(at, finger)
	if friend.is_empty() or item.get("at") not in ["basket", "worn"]:
		return friend
	var peg := _peg_under(at, finger)
	var there: Vector2 = friend.at
	return {} if not peg.is_empty() and peg[2] < minf(there.distance_to(at), there.distance_to(finger)) else friend


## Whoever is under the garment, or the flower for it, stretches up to it.
func held_over(at: Vector2, finger: Vector2, node: Node3D) -> void:
	var is_dye: bool = game.hands.carrying.how == "dye"
	var friend := who_at(at, finger) if is_dye else _would_get(Wardrobe.by_uid(game.sim, int(game.hands.carrying.id)), at, finger)
	var who: String = friend.get("who", "")
	if who != "" and is_dye and Wardrobe.items_on(game.sim, who).is_empty():
		return
	if who == _over:
		return
	_over = who
	if friend.has("pal"):
		var p: SmallCrabs.Pal = friend.pal
		p.path.clear()
		game.crabs.at_home.act(p, [["peer", 6.0], ["", 0.5]])
		game.crabs.at_home.look_at_spot(p, game.crabs.at_home.to_local(node.global_position), 6.0)
		game.sound.effect("chirp", 1.4, 0.4)


## Let go over an animal, it is on them. Over the player, it is on the player. By an empty peg, it hangs there, also when an
## animal is close by but further off. Anywhere else it goes back where it was, and says so.
func drop_garment(uid: int, at: Vector2, finger: Vector2) -> bool:
	_over = ""
	var item := Wardrobe.by_uid(game.sim, uid)
	if _is_kept(item):
		return true
	var friend := _would_get(item, at, finger)
	var them: Vector3 = game.person.global_transform * Vector3(0, 0.8, 0)
	var to_them: float = minf(game.screen_gap(them, at), game.screen_gap(them, finger))
	var peg := _peg_under(at, finger)
	var crow := _crow_under(item, at, finger, to_them)
	var tub: Dictionary = game.wash_day.tub_under(at, finger) if friend.is_empty() and item.at in ["basket", "worn", "friend"] else {}
	if not friend.is_empty():
		give(friend, item)
	elif not tub.is_empty() and (item.at == "worn" or to_them >= WEAR_REACH * 0.5):
		game.wash_day.go(tub, [uid])
	elif item.at in ["basket", "worn"] and not peg.is_empty() and (item.at == "worn" or peg[2] < to_them):
		_hang_up(item, peg[0], peg[1])
	elif not crow.is_empty():
		if item.at == "friend":
			Wardrobe.take_off(game.sim, uid)
			show_friends()
		game.furniture.sets.garden.lend(crow, uid)
	elif item.at != "worn" and to_them < WEAR_REACH:
		if item.at == "friend":
			Wardrobe.take_off(game.sim, uid)
			show_friends()
		Wardrobe.wear(game.sim, uid, game.clock.now())
		_flourish()
	elif item.at != "worn":
		game.hud.bump()
		game.sound.effect("pick", 1.0, 0.7)
		game.hud.say(Wardrobe.words().missed, 3.0)
	elif to_them >= WEAR_REACH:
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(Wardrobe.words().missed_worn, 5.0)
	return true


## The scarecrow something was let go over, if it would fit one and the player isn't nearer. Or {}.
func _crow_under(item: Dictionary, at: Vector2, finger: Vector2, to_them: float) -> Dictionary:
	if item.at == "worn" or Wardrobe.about(item.id).slot in Wardrobe.ONLY_PEOPLE or game.mode != game.Mode.HOME:
		return {}
	for where: Vector2 in [at, finger]:
		var under: Dictionary = game.hands.thing_at(where)
		if under.get("id") == "scarecrow" and game.screen_gap(game.home.things[int(under.uid)].global_transform * Vector3(0, 1.2, 0), where) < to_them:
			return under
	return {}


## Puts it on them, or says why not. Returns whether it stayed on.
func give(friend: Dictionary, item: Dictionary) -> bool:
	var slot: String = Wardrobe.about(item.id).slot
	var says := Wardrobe.words()
	var now: float = game.clock.now()
	var how := Wardrobe.answer(game.sim, item, friend.who, friend.kind)
	if not Wardrobe.fits(item.id, friend.slots) and not Wardrobe.taste(friend.who, friend.kind).get("bare", false):
		game.sound.effect("tap", 0.7, 0.7)
		var own: String = Wardrobe.taste(friend.who, friend.kind).get("own", says.no_head)
		var sewn: Array = friend.slots.filter(func(at: String) -> bool: return at in Wardrobe.FITS_ANYONE)
		var fits: String = says.fits[sewn[0] if sewn.size() == 1 else "both"]
		_says(own if slot in Wardrobe.FITS_ANYONE else (says["no_body" if Knitted.is_knitted(item.id) else "too_big"] as String).replace("{fits}", fits), friend, item)
		return false
	if how != "wont" and item.at == "friend" and item.get("who") == friend.who:
		_says(says.has_it, friend, item)
		return false
	if how != "wont":
		var new_to_them := Knitted.in_the_way(game.sim, friend.who, item.id, now)
		if not new_to_them.is_empty() or _is_kept(item):
			if not new_to_them.is_empty():
				game.sound.effect("tap", 0.7, 0.7)
				_says((game.words.scarves.still_new as String).replace("{day}", day_name(Knitted.ready_utc(new_to_them, now))), friend, new_to_them)
			return false
	var was := item.duplicate(true)
	var had := Wardrobe.items_on(game.sim, friend.who).map(func(i: Dictionary) -> Dictionary: return i.duplicate(true))
	if how != "wont" and not Wardrobe.lend_to(game.sim, int(item.uid), friend.who, now):
		return false
	if how != "wont" and Knitted.is_knitted(item.id):
		game.arrange.offer_undo(func() -> Vector3: return _middle_of(friend.who), _take_back.bind(int(item.uid), was, had))
	refresh()
	show_friends()
	game.sound.effect("cloth", 1.2, 0.9)
	_answers(friend, item, how)
	game.save()
	return true if how != "wont" else false


## Everything as it was before something was given: that back where it lay, and what they wore on them again.
func _take_back(uid: int, was: Dictionary, had: Array) -> void:
	var item := Wardrobe.by_uid(game.sim, uid)
	if item.get("at") != "friend":
		game.hud.say(game.words.hints.undo_not, 4.0)
		return
	Wardrobe.put_back(game.sim, was, game.clock.now())
	for before: Dictionary in had:
		if int(before.uid) != uid and Wardrobe.by_uid(game.sim, int(before.uid)).get("at") == "basket":
			Wardrobe.put_back(game.sim, before, game.clock.now())
	refresh()
	show_friends()
	game.home.refresh()
	game.sound.effect("cloth", 0.9, 0.8)
	game.save()


## Something knitted stays on whoever got it for a few days. Says so, and returns whether it does.
func _is_kept(item: Dictionary) -> bool:
	var until := Knitted.ready_utc(item, game.clock.now())
	if until <= 0.0:
		return false
	game.sound.effect("tap", 0.7, 0.7)
	_says((game.words.scarves.wears_until as String).replace("{day}", day_name(until)), _known(item.who), item)
	return true


## Out of the knitting basket and onto somebody, with a look at them.
func give_from_tray(who: String, uid: int) -> void:
	var item := Wardrobe.by_uid(game.sim, uid)
	if item.is_empty():
		return
	whose = _known(who)
	game.satchel.mode = "dress"  # The view goes to them and comes back.
	if game.satchel._zoom < 0.0:
		game.satchel._zoom = game.view.zoom
	game.satchel.linger = 5.0
	give(whose, item)
	game.home.refresh()


## Everybody who lives at home or is about now and could have something on, as _known() gives them.
func everybody() -> Array:
	var keys := []
	for c: Dictionary in game.crabs.rules.at_home():
		keys.append(CrabPlay.key(c))
	for c: Dictionary in Kin.mine(game.sim):
		if Kin.key(c) not in keys:
			keys.append(Kin.key(c))
	for id: String in Named.all():
		if "named:" + id not in keys and Named.is_met(game.sim, id) and _named(id) != null:
			keys.append("named:" + id)
	return keys.map(_known).filter(func(k: Dictionary) -> bool: return not (k.slots as Array).is_empty())


## A small picture of one of them. It is painted the first time.
func face_of(them: Dictionary) -> Texture2D:
	var key := "face:" + str(them.kind)  # By what is drawn, so that somebody who has grown gets a new one.
	if them.who.begins_with("crab:"):
		var c: Dictionary = game.crabs.rules.by_uid(int(them.who.get_slice(":", 1)))
		key = "face:crab:%s/%s/%d" % [c.kind, Crabs.form_of(c), int(c.glaze)]
	if not game.hud.thumbs.has(key):
		_paint_face(them, key)
	return game.hud.thumbs.get(key)


func _paint_face(them: Dictionary, key: String) -> void:
	var pictures: Dictionary = game.hud.thumbs
	if them.who.begins_with("crab:"):
		var c: Dictionary = game.crabs.rules.by_uid(int(them.who.get_slice(":", 1)))
		var form := Crabs.form_of(c)
		var age := form.get_slice("_", 0)
		var mesh := SmallCrabModels.get_mesh(c.kind, age, form.get_slice("_", 1) if age == "grand" else "", int(c.glaze), "all", game.crabs._flower(), [], {})
		await Thumbs.add(pictures, game.look, self, key, [[mesh], maxf(0.3, mesh.get_aabb().size.length() * 0.8), mesh.get_aabb().get_center()], null)
	else:
		await Thumbs.add_animal(pictures, game.look, self, key, (them.kind as String).trim_prefix("named:"))
	if pictures.get(key) != null and game.hud.cloth.open and game.satchel.mode in ["scarves", GiveTo.MODE]:  # Without a screen there is none.
		game.satchel.fill()


## The day of the week somebody is ready, as it is said: "tomorrow", "Thursday".
func day_name(utc: float) -> String:
	var zone: float = GameClock.zone()
	var days := int(floor((utc + zone) / 86400.0) - floor((game.clock.now() + zone) / 86400.0))
	if days < 2:
		return "later today" if days < 1 else "tomorrow"
	return ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][Time.get_datetime_dict_from_unix_time(int(utc + zone)).weekday]


## Back into the basket.
func hand_back(item: Dictionary) -> void:
	if _is_kept(item):
		return
	var friend := _known(item.who)
	Wardrobe.take_off(game.sim, int(item.uid))
	show_friends()
	game.sound.effect("cloth", 0.9, 0.8)
	_says(Wardrobe.words().bare, friend, item)


## Each has its own mind about clothes, and shows it before anything is said.
func _answers(friend: Dictionary, item: Dictionary, how: String) -> void:
	var says := Wardrobe.words()
	var glad := how in ["loves", "colour"]
	var middle := Vector3.INF
	var p: SmallCrabs.Pal = friend.get("pal", _pal_of(friend.who))
	if p != null and is_instance_valid(p.node):
		game.crabs.at_home.games.leave(p)
		p.path.clear()
		p.squash = 1.0
		game.crabs.at_home.face_us(p)
		game.crabs.at_home.act(p, [["hide", 1.2], ["peep", 1.6], ["", 1.5]] if how == "wont" else [["proud", 3.2], ["", 1.5]])
		p.joy = 1.8 if how == "loves" else (0.9 if glad else 0.0)
		if how != "wont":
			p.whole.play("wiggle" if glad else "look_out")
		game.sound.effect("chirp", 0.8 if how == "wont" else 1.2, 0.8)
		middle = p.middle()
	elif not _at_home(friend.who).is_empty():
		var c := _at_home(friend.who)
		for a in _animals_of(c):
			a.play("wary" if how == "wont" else "gentle", true)
			a.glad = 0.0 if how == "wont" else 4.2
			middle = a.global_position + Vector3(0, 0.4, 0)
		game.wildlife._call(c.id, 0.6)
	elif friend.who.begins_with("named:"):
		var a := _named(friend.who.get_slice(":", 1))
		if a != null:
			a.play("wary" if how == "wont" else "gentle", true)
			a.glad = 0.0 if how == "wont" else 4.2
			middle = _middle_of(friend.who)
	if item.id == "bell_ribbon" and how != "wont":
		game.crabs.tune([24, 28], 0.14, 0.5)
	if how == "loves":
		if middle != Vector3.INF:
			game.crabs.sparkle(middle + Vector3(0, 0.3, 0))
		if Wardrobe.found_love(game.sim, friend.kind):
			game.sound.shimmer(1.6)
	game.buzz(0.2)
	match how:
		"loves": _says(Wardrobe.taste(friend.who, friend.kind).say, friend, item)
		"colour": _says(says.colour, friend, item)
		"wont": _says(Wardrobe.taste(friend.who, friend.kind).get("no", says.wont), friend, item)
		_: _says(Sayings._in_turn(game.sim, "dressed " + Wardrobe.about(item.id).slot, says[Wardrobe.about(item.id).slot]), friend, item)


func _says(line: String, friend: Dictionary, item: Dictionary) -> void:
	var text := line.format({"name": friend.name, "thing": str(Wardrobe.about(item.id).name).to_lower() if not item.is_empty() else ""})
	game.hud.say(_first_up(text), 5.0)


## Whoever of core/kin.gd a key belongs to, or {}. One of the animals with a name may be about as itself instead.
func _at_home(who: String) -> Dictionary:
	if who.begins_with("named:") and (game.shore != null or game.rooms.on() or _named(who.get_slice(":", 1)) != null):
		return {}
	for c: Dictionary in Kin.mine(game.sim):
		if Kin.key(c) == who:
			return c
	return {}


func _animals_of(c: Dictionary) -> Array:
	if c.is_empty():
		return []
	if c.from != "settled":
		var one: Critters.One = game.kin._one_of(int(c.uid))
		return [one.node] if one != null and one.node is Animal else []
	var node: Node = game.home.animals.get(c.creature)
	if node is Animal:
		return [node]
	return node.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is Animal) if node else []


## Whatever the rules say they wear, on everybody. The small crabs are looked after by world/small_crabs.gd.
func show_friends() -> void:
	for id: String in Named.all():
		var a := _named(id)
		if a != null and Outfit.who(a) == id:  # Not on somebody who is only drawn as one of their kind so far.
			_show(a, Wardrobe.on(game.sim, "named:" + id).merged(StoryWear.on(game.sim, id)))
	if game.shore != null:
		return
	if game.crabs.at_home != null and is_instance_valid(game.crabs.at_home):
		for p in game.crabs.at_home.pals:
			game.crabs.at_home._dress(p)
	for c: Dictionary in Kin.mine(game.sim):
		var worn := Wardrobe.on(game.sim, Kin.key(c))
		for a: Animal in _animals_of(c):
			_show(a, worn)


func _show(a: Animal, worn: Dictionary) -> void:
	if a.get_meta("worn", {}) != worn:
		a.set_meta("worn", worn)
		Outfit.put_on(a, worn)


func step(dt: float) -> void:
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 0.25
		show_friends()


# --- Dressing one of them from its page, or from a talk ---------------------------------------------------------------


## Whether to offer that beside an animal that was touched: once anybody has made clothes here, and for whoever can wear some.
func could_dress(who: String) -> bool:
	return not game.rooms.on() and _middle_of(who) != Vector3.INF and (game.sim.seen("sewed") or not Wardrobe.items(game.sim).is_empty()) and not _known(who).slots.is_empty()


## Lays out everything that would fit somebody, by their key.
func dress_up(who: String) -> void:
	whose = _known(who)
	game.hud.close()
	game.satchel.open("dress")
	var p := _pal_of(who)
	if p != null:  # It stops, and turns round to see what there is.
		game.crabs.at_home.games.leave(p)
		p.path.clear()
		game.crabs.at_home.face_us(p)
		game.crabs.at_home.act(p, [["peer", 12.0], ["", 1.0]])
	if game.hud.cloth.things.is_empty():
		game.hud.cloth.open = false
		_says(Wardrobe.words().nothing, whose, {})
		return
	if game.mode == game.Mode.SHORE:  # The garden's own view isn't here to come in with.
		var them := _nodes_of(who)
		if not them.is_empty():
			game.close.stay_with(them[0], LOW_ASHORE, func() -> bool: return game.satchel.mode == "dress" and whose.get("who", "") == who and game.hud.cloth.open)
		return
	game.view.slide = Vector3.ZERO  # Wherever the player had moved it to, they are in the middle now.
	_see_them_clear()


## The view goes round to where nothing stands in front of them, if something does. From there it is the player's to turn.
func _see_them_clear() -> void:
	var room := _room_of(whose.who)
	if not room.has_volume() or game.mode != game.Mode.HOME or game.rooms.on():
		return
	var view: View = game.view
	var far: float = view.want().distance * close_to()
	var now := view.global_rotation.y
	var found: Array = game.close.clear_side({"at": room.get_center(), "tall": room.size.y, "wide": maxf(room.size.x, room.size.z), "high": room.size.y * FITS, "distance": far, "pitch": view.want().pitch + view.tilt, "now": now, "reach": View.WIDE,
			"aside": INF, "front": _nodes_of(whose.who)[0].global_rotation.y, "eases": 1.3}, _nodes_of(whose.who))
	view.swing(view.turn + wrapf(found[0] - now, -PI, PI), 1.2)


## How near the view comes to whoever is being dressed: the smaller they are, the nearer.
func close_to() -> float:
	var room := _room_of(whose.get("who", ""))
	if not room.has_volume():
		return CLOSE_TO
	var shot: Dictionary = game.view.want()
	return clampf(maxf(room.size.y, maxf(room.size.x, room.size.z) * 0.8) * FITS / (2.0 * tan(deg_to_rad(shot.fov) * 0.5) * shot.distance), NEAREST, CLOSE_TO)


## Who is drawn for somebody at home.
func _nodes_of(who: String) -> Array:
	if who.begins_with("crab:"):
		var p := _pal_of(who)
		return [p.node] if p != null and p.node.visible else []
	var named := _named(who.get_slice(":", 1)) if who.begins_with("named:") else null
	return [named] if named != null else _animals_of(_at_home(who)).filter(func(a: Animal) -> bool: return a.is_visible_in_tree())


## How much room they take up there, or nothing if they can't be seen now.
func _room_of(who: String) -> AABB:
	var nodes := _nodes_of(who)
	return CloseUp.room_of(nodes[0]) if not nodes.is_empty() else AABB()


## For CloseUp.also: after a talk with one of the animals with a name who has nothing on, something to wear is offered, once
## in a sitting. At home one touch must be enough to be done with somebody.
func offer(about: Dictionary) -> Array:
	var id: String = about.get("who", "")
	var who := "named:" + id
	var a := _named(id) if Named.is_met(game.sim, id) else null
	if a == null or Outfit.who(a) != id or id in Residents.LINE or _asked.has(id) or not Wardrobe.items_on(game.sim, who).is_empty():
		return []
	var likes := Wardrobe.taste(who, who)
	if likes.get("bare", false) or not Deeds.met(game.sim, likes.get("after", [])) or not Wardrobe.in_basket(game.sim).any(func(i: Dictionary) -> bool: return Wardrobe.fits(i.id, _known(who).slots)):
		return []
	_asked[id] = true
	return ["Dress up", dress_up.bind(who)]


## Where the view looks: at whoever is being dressed, for as long as the clothes lie there and a little after.
func look_at_them(otherwise: Vector3, dt: float) -> Vector3:
	var on: bool = game.satchel.mode == "dress" and not whose.is_empty() and (game.hud.cloth.open or game.satchel.linger > 0.0)
	if on:
		var at := _middle_of(whose.who)
		if at != Vector3.INF and not whose.who.begins_with("crab:"):  # Some hang by their feet.
			at = _room_of(whose.who).get_center()
		on = at != Vector3.INF
		if on:
			_spot = at if _near < 0.05 else _spot.lerp(at, 1.0 - exp(-dt * 3.0))
	_near = lerpf(_near, float(on), 1.0 - exp(-dt * 4.0))
	return otherwise.lerp(_spot, _near) if _near > 0.002 else otherwise


## The middle of somebody at home, in the world, or INF if they can't be seen now.
func _middle_of(who: String) -> Vector3:
	if who.begins_with("crab:"):
		var p := _pal_of(who)
		return p.middle() if p != null and p.node.visible else Vector3.INF
	var named := _named(who.get_slice(":", 1)) if who.begins_with("named:") else null
	if named != null:
		return named.global_position + Vector3(0, 0.25, 0)
	for a: Animal in _animals_of(_at_home(who)):
		if a.is_visible_in_tree():
			return a.global_position + Vector3(0, 0.25, 0)
	return Vector3.INF


func _pal_of(who: String) -> SmallCrabs.Pal:
	var group: SmallCrabs = game.crabs.at_home
	return group.find_pal(int(who.get_slice(":", 1))) if who.begins_with("crab:") and group != null and is_instance_valid(group) else null


## What they have on comes first, then what is in the basket and on the lines, then what can be sewn.
func fill_for(cloth: Cloth) -> void:
	var sim: Sim = game.sim
	var fits := func(id: String) -> bool: return Wardrobe.fits(id, whose.slots)
	for item: Dictionary in Wardrobe.items_on(sim, whose.who):
		cloth.things.append(_laid_out(item))
	var tub := _tub_for_them()
	if not tub.is_empty():
		cloth.things.append({"kind": "wash", "id": tub.id, "picture": game.hud.thumbs.get(tub.id), "under": "what they have on", "name": "Wash"})
	for at: String in ["basket", "line"]:
		for item: Dictionary in Wardrobe.items(sim):
			if item.at == at and fits.call(item.id):
				cloth.things.append(_laid_out(item))
	for id: String in Wardrobe.garments():
		if fits.call(id) and Wardrobe.can_sew(sim, id):
			cloth.things.append(_to_sew(id))


## Where what they have on could be washed now, from here. Or {}.
func _tub_for_them() -> Dictionary:
	if game.mode != game.Mode.HOME or game.together.away.on() or _to_wash_for_them().is_empty():
		return {}
	for id: String in Laundry.TUBS:
		for item: Dictionary in game.sim.state.home.items:
			if item.id == id and game.home.things.has(int(item.uid)):
				return item
	return {}


func _to_wash_for_them() -> Array:
	return Wardrobe.items_on(game.sim, whose.who).filter(func(i: Dictionary) -> bool: return not Laundry.is_wet(i)).map(func(i: Dictionary) -> int: return int(i.uid))


## A touch on that cloth puts it on them, or takes it off again.
func act_for(thing: Dictionary) -> void:
	if thing.kind == "wash":
		var tub := _tub_for_them()
		if not tub.is_empty():
			game.hud.cloth.open = false
			game.wash_day.go(tub, _to_wash_for_them())
		return
	var item := {}
	if thing.kind == "sew":
		item = Wardrobe.sew(game.sim, thing.id, game.clock.now())
	else:
		item = Wardrobe.by_uid(game.sim, int(thing.id))
	if item.is_empty():
		return
	if item.at == "friend":
		hand_back(item)
	else:
		give(whose, item)
		game.home.refresh()
	game.satchel.fill()


func _to_sew(id: String) -> Dictionary:
	var about := Wardrobe.about(id)
	var cost := Tailoring.price(game.sim, id)
	var thing := {"kind": "sew", "id": id, "picture": picture(id, Tailoring.would_be(game.sim, id)), "under": "%d flowers" % int(cost.flower) if cost.has("flower") else Satchel.list(cost), "name": short_name(about.name)}
	if not cost.has("flower"):
		thing.cost = cost
	return thing


static func _first_up(text: String) -> String:
	return Sayings.capital(text)
