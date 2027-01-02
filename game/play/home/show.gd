extends HomeSet
## Signs, pictures and curious things: what they do when they are touched. What is on a thing is kept in its own look:
## `picture` on a sign or a flag, `kind` on a statue, `shows` (a painting's id) in a frame, and `pegs` on a picture line,
## each "", "painting:ID" or "flower:PLANT". A frame may have `card` as well, the uid of a picture in the album, or `photo`,
## the id of one of the player's own pictures or cards. They go before `shows` for as long as they are there. With a card of
## the player's own, or a few moments in the album, a frame lays out what could go in it.

const Drawn := preload("res://look/models/home/show.gd")
const IDLE := {"fish_bowl": -0.55, "shell_mobile": 0.16}  ## How fast they turn when left alone, in radians a second.
const CHOICE := 6  ## So many moments in the album or pictures of one's own, and a frame asks which. Before that it goes on to the next.
const MOST_OWN := 60  ## Of the player's own pictures laid out for a frame.
const TURNS := {"fish_bowl": "fish", "shell_mobile": "ring"}

var _turning := []  ## [uid, id] of everything that turns, looked up once a second.
var _faster := {}  ## uid to how much faster it turns for now.
var _clocks := []
var _minute := -1
var _look_again := 0.0
var _striking := 0.0
var _line := -1  ## The picture line something is being chosen for, and which peg.
var _peg := 0
var _seen: Image = null  ## What there was to see when it was touched.
var _frame := -1  ## The frame something is being chosen for, or -1 while it is a line.
var _small := {}  ## Pictures out of the album as they lie on the cloth.
var _asked := {}  ## Cards whose picture is being drawn again, or could not be.


func _ready() -> void:
	PhotoModels.photo_of = _photo_of


func touch(thing: Dictionary, at: Vector2) -> bool:
	match Hanging.of(thing.id):
		"name_sign": go_to(thing, _read.bind(thing))
		"welcome_sign": go_to(thing, _next_board.bind(thing))
		"flag": go_to(thing, _next_flag.bind(thing))
		"crab_statue": go_to(thing, _next_statue.bind(thing))
		"harbour_clock": go_to(thing, _tell_time.bind(thing))
		"cabinet":
			used(thing)
			game.uses._shelf(thing)
		"picture_frame", "large_picture_frame":
			var seen := Paintings.sight(game.look)  # As it was when the finger landed, before anybody walks into it.
			go_to(thing, _choose.bind(thing, seen) if not game.pictures.cards().is_empty() or game.pictures.all().size() >= CHOICE or Album.count(game.sim) >= CHOICE or not PhotoModels.card_of(game.sim, thing).is_empty() else _next_picture.bind(thing, seen))
		"fish_bowl": go_to(thing, _feed.bind(thing))
		"rock_pool": go_to(thing, _dip.bind(thing, _nearest(thing, Drawn.ANEMONES, at)))
		"shell_mobile": go_to(thing, _spin.bind(thing))
		"bottle_tree": go_to(thing, _ring.bind(thing))
		"photo_line", "short_photo_line", "long_photo_line": _touch_line(thing, at)
		_: return false
	return true


func new_home() -> void:
	_frame = -1
	_small.clear()
	_asked.clear()


func step(dt: float) -> void:
	_striking = maxf(0.0, _striking - dt)
	_look_again -= dt
	if _look_again <= 0.0:
		_look_again = 1.0
		_turning = []
		_clocks = []
		for item: Dictionary in game.sim.state.home.items:
			if TURNS.has(item.id):
				_turning.append([int(item.uid), item.id])
			elif Hanging.of(item.id) == "harbour_clock":
				_clocks.append(int(item.uid))
		Drawn.hour = game.clock.local_hour()
		var minute := int(Drawn.hour * 60.0)
		if minute != _minute:
			_minute = minute
			for uid: int in _clocks:
				if game.home.things.has(uid):
					Drawn.set_hands(game.home.things[uid])
	if _turning.is_empty() or game.shore != null:
		return
	var still_: bool = game.less_motion()
	for each: Array in _turning:
		var more: float = _faster.get(each[0], 0.0)
		if still_ and more <= 0.0:
			continue
		var part: Node3D = game.home.part_of(each[0], TURNS[each[1]])
		if part:
			part.rotation.y += dt * float(IDLE[each[1]]) * (1.0 + more)
		if more > 0.0:
			_faster[each[0]] = maxf(0.0, more - dt * maxf(more, 1.0) * 0.8)


## Which of some points on a thing is nearest to a touch.
func _nearest(thing: Dictionary, points: Array, at: Vector2) -> int:
	var node := node_of(thing)
	var best := 0
	var near := INF
	for i in points.size():
		var gap: float = game.screen_gap(node.global_transform * (points[i] as Vector3), at)
		if gap < near:
			near = gap
			best = i
	return best


static func _after(list: Array, one: Variant) -> Variant:
	return list[(list.find(one) + 1) % list.size()]


# --- Signs, the flag and the statue ------------------------------------------------------------------------------


func _read(thing: Dictionary) -> void:
	var called: String = game.sim.state.crab.name
	if called == "":
		say("no_name", 4.0)
		return
	gesture("point", 0.8)
	game.travel._felt = 4.0  # It looks at whoever is reading.
	game.crab.happy = 2.0
	game.sound.effect("crab", 1.0, 0.8)
	game.home.pop(int(thing.uid), 0.04)
	say("name" if CarvedLetters.can_write(called) else "other_name", 4.5, {"name": called})


func _next_board(thing: Dictionary) -> void:
	keep(thing, "picture", _after(Relief.PICTURES, own(thing, "picture", "teacup")))
	game.sound.effect("knock", 1.25, 0.7)
	gesture("pat", 0.4)
	var board := part_of(thing, "board")
	if board:
		var t := board.create_tween()
		for swing: Array in [[0.38, 0.14], [-0.26, 0.24], [0.14, 0.22], [-0.06, 0.2], [0.0, 0.18]]:
			t.tween_property(board, "rotation:x", swing[0], swing[1]).set_trans(Tween.TRANS_SINE)


func _next_flag(thing: Dictionary) -> void:
	game.sound.effect("cloth", 1.0, 0.9)
	keep(thing, "picture", _after(Relief.PICTURES, own(thing, "picture", "crab")))
	gesture("tie", 0.8)


## Everybody you have met has stood for it. Nipper went first.
func _next_statue(thing: Dictionary) -> void:
	var book: Dictionary = game.sim.crabs.data.book
	var kinds: Array = game.sim.crabs.kinds.keys().filter(func(id: String) -> bool: return id == "teacup" or book.has(id) and SmallCrabModels.has(id))
	gesture("pat", 0.5)
	if kinds.size() < 2:
		say("nipper", 4.0)
		return
	var next: String = _after(kinds, own(thing, "kind", "teacup"))
	game.sound.effect("place", 0.8, 0.9)
	keep(thing, "kind", next)
	say("statue", 3.0, {"kind": game.sim.crabs.kinds[next].name})


# --- The clock ---------------------------------------------------------------------------------------------------


func _tell_time(thing: Dictionary) -> void:
	var hour: float = game.clock.local_hour()
	game.hud.say(in_words(hour), 4.0)
	game.home.pop(int(thing.uid), 0.03, false)
	if _striking <= 0.0:
		var strikes := (int(hour) + 11) % 12 + 1
		_striking = strikes * 0.30
		if game.sound.has("bell"):
			for i in strikes:
				game.get_tree().create_timer(0.30 * i).timeout.connect(game.sound.effect.bind("bell", 0.75, 0.4))
			return
		game.crabs.tune(range(strikes).map(func(_i: int) -> int: return -10), 0.30, 0.45)


## "Nearly twenty to five."
func in_words(hour: float) -> String:
	var words: Dictionary = game.content.said[set_name].clock
	var minute := int(hour * 60.0)
	var near := roundi(minute / 5.0) * 5
	var past := near % 60
	var next := past > 30
	var called: String = words.hours[(near / 60 + int(next)) % 12]
	var out: String = words.minutes[str(past)].format({"hour": called})
	out = (words.after if minute > near else words.before).format({"time": out}) if minute != near else out
	return Sayings.capital(out) + "."


# --- Pictures -----------------------------------------------------------------------------------------------------


## The next of the pictures there are, and after the last of them the view from here. That one is the frame's own, and is
## painted over the next time it comes round to it.
func _next_picture(thing: Dictionary, seen: Image) -> void:
	var sim: Sim = game.sim
	var before: String = own(thing, "shows", "")
	var ids := Paintings.ids(sim)
	var at := ids.find(before)
	gesture("tie", 0.6)
	if before != "":
		_can_undo(thing)
	if at + 1 < ids.size():
		game.sound.effect("page", 1.1, 0.8)
		keep(thing, "shows", ids[at + 1])
		return
	_paint(thing, seen)


## The view from here goes in a frame.
func _paint(thing: Dictionary, seen: Image) -> void:
	var sim: Sim = game.sim
	var mine: String = own(thing, "mine", "")
	if mine != "" and not Paintings.is_shown(sim, mine, int(thing.uid)):
		Paintings.remove(sim, mine)
	var id := Paintings.add(sim, seen, game.clock.now())
	thing.look = (thing.look if thing.get("look") is Dictionary else {}).merged({"mine": id}, true)
	game.sound.effect("knock", 1.5, 0.5)
	keep(thing, "shows", id)
	say("look", 3.6)


func _can_undo(thing: Dictionary) -> void:
	game.arrange.changed(thing, _show_again.bind(int(thing.uid), own(thing, "shows", ""), own(thing, "mine", ""), Paintings.all(game.sim).duplicate(), own(thing, "photo", own(thing, "card"))))


## Undo beside a frame: it shows what it did before the last touch, also if that had been painted over. `were` is all the
## paintings there were then.
func _show_again(uid: int, before: String, mine: String, were: Array, card: Variant = null) -> void:
	var thing: Dictionary = game.sim.by_uid(uid)
	if thing.is_empty():
		return
	var over: String = own(thing, "mine", "")
	if over != mine:
		var list: Array = Paintings.all(game.sim)
		if not Paintings.is_shown(game.sim, over, uid):
			Paintings.remove(game.sim, over)
		var first := 0
		for painting: Dictionary in were:  # Back where it was in the row. What came meanwhile stays.
			var i := list.find_custom(func(p: Dictionary) -> bool: return p.id == painting.id)
			if i < 0:
				list.insert(first, painting)
				i = first
			first = i + 1
		thing.look.mine = mine
	_set_card(thing, card)
	game.sound.effect("page", 0.95, 0.8)
	game.hud.hush()
	thing.look.shows = before
	_look_plain(thing)


## With nothing in it that isn't its own it is like any other frame again, also in the satchel.
func _look_plain(thing: Dictionary) -> void:
	for part: String in ["shows", "mine"]:
		if own(thing, part) == "":
			thing.look.erase(part)
	if thing.get("look") is Dictionary and thing.look.is_empty():
		thing.erase("look")
	game.sim.dirty = true
	game.home.refresh()


# --- Pictures out of the album -----------------------------------------------------------------------------------


func _choose(thing: Dictionary, seen: Image) -> void:
	_seen = seen
	_frame = int(thing.uid)
	lay_out()
	say("frame", 3.0)
	_draw_small()


## Which picture only, so one picture can hang in several frames and is never kept twice. A number is one out of the album, and
## text the id of one of the player's own.
func _set_card(thing: Dictionary, uid: Variant) -> void:
	if not thing.get("look") is Dictionary:
		thing.look = {}
	thing.look.erase("card")
	thing.look.erase("photo")
	if uid is String:
		thing.look.photo = uid
	elif uid != null:
		thing.look.card = int(uid)


func _fill_frame(cloth: Cloth, thing: Dictionary) -> void:
	var sim: Sim = game.sim
	var up := PhotoModels.card_of(sim, thing)
	var under: Dictionary = Paintings.by_id(sim, own(thing, "shows", ""))
	if not up.is_empty():  # How it comes off again.
		cloth.things.append({"kind": "before", "id": "before", "picture": _picture(under if not under.is_empty() else {"w": Paintings.WIDE, "h": Paintings.HIGH, "dabs": PaintingModels.first_dabs()}),
			"under": line("before_under"), "name": line("before")})
	if _seen != null:
		cloth.things.append({"kind": "view", "id": "view", "picture": _picture({"w": Paintings.WIDE, "h": Paintings.HIGH, "dabs": Paintings.dabs_of(_seen)}), "under": line("view_under"), "name": line("view")})
	var own_ones := _own_pictures(up)
	for p: Dictionary in own_ones:
		cloth.things.append({"kind": "photo", "id": p.id, "picture": _small.get(p.id, _blank()), "under": Postcards._date(p.t), "name": line("own_card") if Pictures.is_card(p) else line("own_picture")})
	var cards: Array = Album.cards(sim).filter(func(c: Dictionary) -> bool: return not own_ones.any(func(p: Dictionary) -> bool: return p.moment == Pictures.key_of(sim, c))).filter(func(c: Dictionary) -> bool: return int(c.uid) != int(up.get("uid", -1)))
	cards.reverse()
	for c: Dictionary in cards:
		cloth.things.append({"kind": "card", "id": str(int(c.uid)), "picture": _small.get(int(c.uid), _blank()), "under": Postcards._date(c.t), "name": _who(c.who[0])})
	var paintings := Paintings.all(sim).filter(func(p: Dictionary) -> bool: return p.id != under.get("id"))
	paintings.reverse()
	for p: Dictionary in paintings:
		cloth.things.append({"kind": "painting", "id": p.id, "picture": _picture(p), "under": line("painting_under"), "name": line("painting")})


## The player's own that could go in it, cards first and then the newest. More than a tray can hold are in Pictures.
func _own_pictures(up: Dictionary) -> Array:
	var all: Array = game.pictures.all().filter(func(p: Dictionary) -> bool: return p.id != up.get("photo") and game.pictures.is_here(p))
	return (all.filter(Pictures.is_card) + all.filter(func(p: Dictionary) -> bool: return not Pictures.is_card(p))).slice(0, MOST_OWN)


## Whoever is in a picture, short enough to go under it.
func _who(key: String) -> String:
	var sim: Sim = game.sim
	var id := key.get_slice(":", 1)
	if key.begins_with("crab:"):
		var crab := sim.crabs.by_uid(int(id))
		return line("card") if crab.is_empty() else sim.crabs.name_of(crab)
	for c: Dictionary in Kin.of(sim).get("mine", []):
		if Kin.key(c) == key:
			return c.name if c.name != "" else Wildlife.everyday(c.id, Wildlife.number(c.id, c.kind))
	return Wildlife.all()[id].name if Wildlife.all().has(id) else line("card")


## The pictures come one after another while the cloth is open, so that it never waits for a hundred of them.
func _draw_small() -> void:
	var uid := _frame
	for p: Dictionary in _own_pictures({}):
		if _small.get(p.id + " t") == p.get("changed", 0.0):
			continue
		await get_tree().process_frame
		if not _is_choosing(uid):
			return
		var there: Texture2D = game.pictures.small(p)
		if there:
			_small[p.id] = _as_small(there.get_image())
			_small[p.id + " t"] = p.get("changed", 0.0)
			_lay_on_cloth("photo", p.id, _small[p.id])
	var cards := Album.cards(game.sim).duplicate()
	cards.reverse()
	for card: Dictionary in cards:
		if _small.has(int(card.uid)):
			continue
		await get_tree().process_frame
		if not _is_choosing(uid):
			return
		_lay_small(card, game.album.picture(card))
	for card: Dictionary in cards:  # Those that aren't on this phone take longer.
		if _small.has(int(card.uid)) or _asked.has(int(card.uid)):
			continue
		var got := [false]
		_draw_again(card, func() -> void: got[0] = true)
		while not got[0]:
			await get_tree().process_frame
			if not _is_choosing(uid):
				return


func _is_choosing(uid: int) -> bool:
	return is_inside_tree() and _frame == uid and game.hud.cloth.open and game.satchel.mode == "home:" + set_name


func _lay_small(card: Dictionary, picture: Texture2D) -> void:
	if picture == null:
		return
	_small[int(card.uid)] = _as_small(picture.get_image())
	_lay_on_cloth("card", str(int(card.uid)), _small[int(card.uid)])


func _lay_on_cloth(kind: String, id: String, picture: Texture2D) -> void:
	if _is_choosing(_frame):
		for t: Dictionary in game.hud.cloth.things:
			if t.kind == kind and t.id == id:
				t.picture = picture
				game.hud.cloth.queue_redraw()


static func _as_small(picture: Image) -> Texture2D:
	var out := Image.create_empty(112, 112, false, Image.FORMAT_RGBA8)
	var mount := PhotoModels.mounted(picture, Vector2i(92, 108), 0.92)
	mount.convert(Image.FORMAT_RGBA8)
	out.blit_rect(mount, Rect2i(0, 0, 92, 108), Vector2i(10, 2))
	return ImageTexture.create_from_image(out)


## A mount with nothing on it yet.
func _blank() -> Texture2D:
	if not _small.has(-1):
		var none := Image.create_empty(316, 380, false, Image.FORMAT_RGB8)
		none.fill(Color("dfe6df"))
		_small[-1] = _as_small(none)
	return _small[-1]


## For PhotoModels: the picture of a card if it is on this phone. If not it is drawn again, and hangs there once it is done.
func _photo_of(card: Dictionary) -> Texture2D:
	if card.has("photo"):
		var p: Dictionary = game.pictures.by_id(card.photo)
		return game.pictures.large(p) if not p.is_empty() and game.pictures.is_here(p) else null
	var picture: Texture2D = game.album.picture(card)
	if picture == null and not _asked.has(int(card.uid)):
		_draw_again.call_deferred(card)
	return picture


func _draw_again(card: Dictionary, then := Callable()) -> void:
	_asked[int(card.uid)] = true
	game.album.want(card, func(picture: Texture2D) -> void:
		if picture and is_inside_tree():
			_asked.erase(int(card.uid))
			PhotoModels.keep(card, picture)
			_lay_small(card, picture)
			game.home.refresh()
		if then.is_valid():
			then.call())


func _put_in_frame(choice: Dictionary) -> void:
	var thing: Dictionary = game.sim.by_uid(_frame)
	if thing.is_empty() or Sizes.kind(Hanging.of(thing.id)) != "picture_frame":
		return
	_can_undo(thing)
	gesture("tie", 0.6)
	if choice.kind in ["card", "photo"]:
		game.sound.effect("page", 1.1, 0.8)
		_set_card(thing, int(choice.id) if choice.kind == "card" else str(choice.id))
		game.sim.dirty = true
		game.home.refresh()
		return
	_set_card(thing, null)
	if choice.kind == "view":
		_paint(thing, _seen)
		return
	game.sound.effect("page", 1.1, 0.8)
	if choice.kind == "painting":
		thing.look.shows = choice.id
	_look_plain(thing)


func _touch_line(thing: Dictionary, at: Vector2) -> void:
	_seen = Paintings.sight(game.look)
	var pegs := Drawn.pegged(thing)
	var spots := range(pegs.size()).map(func(i: int) -> Vector3: return Drawn.peg(i, pegs.size()) - Vector3(0, 0.2, 0))
	var i := _nearest(thing, spots, at)
	var on_peg: bool = game.screen_gap(node_of(thing).global_transform * (spots[i] as Vector3), at) < 40.0
	if not on_peg and "" in pegs:  # The posts and the string: wherever there is room.
		i = pegs.find("")
	if pegs[i] != "":
		game.arrange.ask(thing, [["take", go_to.bind(thing, func() -> void:
			if Drawn.pegged(thing)[i] == pegs[i]:
				_unpeg(thing, i), false)]] + ([["add", _fill_peg.bind(thing, pegs.find(""))]] if "" in pegs else []))
		return
	_fill_peg(thing, i)


func _fill_peg(thing: Dictionary, i: int) -> void:
	go_to(thing, func() -> void:
		if Drawn.pegged(thing)[i] != "":
			return
		_line = int(thing.uid)
		_frame = -1
		_peg = i
		lay_out()
		say("line", 3.0), false)


## What was on a peg. A painting is only taken down, and can be hung again.
func _unpeg(thing: Dictionary, i: int) -> void:
	var pegs := Drawn.pegged(thing)
	var what: String = pegs[i]
	pegs[i] = ""
	gesture("tie", 0.5)
	game.sound.effect("page", 1.2, 0.7)
	if what.begins_with("flower:"):
		_give_back(what)
		if game.content.plants.has(what.get_slice(":", 1)):
			var node := Node3D.new()
			game.add_child(node)
			game.look.put_mesh(PlantModels.gift(what.get_slice(":", 1)), node)
			node.global_position = node_of(thing).global_transform * (Drawn.peg(i, pegs.size()) - Vector3(0, 0.3, 0))
			game.into_satchel(node, node.queue_free)
	keep(thing, "pegs", pegs)


func _give_back(what: String) -> void:
	var gifts: Dictionary = game.sim.state.bag.gifts
	var id := what.get_slice(":", 1)
	gifts[id] = int(gifts.get(id, 0)) + 1
	game.sim.dirty = true


func _hang(thing: Dictionary, i: int, what: String) -> void:
	used(thing)
	var pegs := Drawn.pegged(thing)
	pegs[i] = what
	keep(thing, "pegs", pegs)
	game.sound.effect("cloth", 1.3, 0.7)
	gesture("tie", 0.5)


func fill(cloth: Cloth) -> void:
	if _frame >= 0:
		_fill_frame(cloth, game.sim.by_uid(_frame))
		return
	if _seen != null:
		cloth.things.append({"kind": "view", "id": "view", "picture": _picture({"w": Paintings.WIDE, "h": Paintings.HIGH, "dabs": Paintings.dabs_of(_seen)}),
			"under": line("view_under"), "name": line("view")})
	var on := Drawn.pegged(game.sim.by_uid(_line))
	var paintings := Paintings.all(game.sim).filter(func(p: Dictionary) -> bool: return "painting:" + p.id not in on)
	paintings.reverse()
	for p: Dictionary in paintings:
		cloth.things.append({"kind": "painting", "id": p.id, "picture": _picture(p), "under": line("painting_under"), "name": line("painting")})
	for id: String in game.sim.state.bag.gifts:
		if int(game.sim.state.bag.gifts[id]) > 0:
			game.satchel.add_gift(id)


## A painting as it lies on the cloth, where every picture has a square to itself.
static func _picture(painting: Dictionary) -> Texture2D:
	var small := Paintings.picture(painting)
	small.convert(Image.FORMAT_RGBA8)
	small.resize(96, 72, Image.INTERPOLATE_NEAREST)
	var out := Image.create_empty(112, 112, false, Image.FORMAT_RGBA8)
	out.fill_rect(Rect2i(2, 14, 108, 84), Color("fbf4e4"))
	out.blit_rect(small, Rect2i(0, 0, 96, 72), Vector2i(8, 20))
	return ImageTexture.create_from_image(out)


func act(choice: Dictionary) -> void:
	game.hud.cloth.open = false
	if _frame >= 0:
		_put_in_frame(choice)
		return
	var thing: Dictionary = game.sim.by_uid(_line)
	if not Drawn.PEGS.has(thing.get("id")) or _peg >= Drawn.pegged(thing).size() or Drawn.pegged(thing)[_peg] != "":
		return
	match choice.kind:
		"view": _hang(thing, _peg, "painting:" + Paintings.add(game.sim, _seen, game.clock.now()))
		"painting": _hang(thing, _peg, "painting:" + choice.id)
		"gift":
			if game.sim.give_away(choice.id):
				_hang(thing, _peg, "flower:" + choice.id)


func takes(thing: Dictionary, how: String, id: String) -> bool:
	return Drawn.PEGS.has(thing.id) and how == "gift" and "" in Drawn.pegged(thing) or Sizes.kind(thing.id) == "cabinet" and how == "keepsake" and Shelf.first_free(thing, how) >= 0


## A flower let go over the line, or a find over the cabinet.
func given(thing: Dictionary, how: String, id: String) -> bool:
	if Sizes.kind(thing.id) == "cabinet" and how == "keepsake":
		return game.uses.given(thing, how, id)
	if Drawn.PEGS.has(thing.id) and how == "gift" and "" in Drawn.pegged(thing) and game.sim.give_away(id):
		_hang(thing, Drawn.pegged(thing).find(""), "flower:" + id)
		return true
	return false


## Flowers go back to the satchel. Paintings are kept anyway, so the line remembers them.
func put_away(thing: Dictionary) -> void:
	if not Drawn.PEGS.has(thing.id):
		return
	var pegs := Drawn.pegged(thing)
	for i in pegs.size():
		if pegs[i].begins_with("flower:"):
			_give_back(pegs[i])
			pegs[i] = ""
	if thing.get("look") is Dictionary:
		thing.look.pegs = pegs


# --- Water, and things that ring ---------------------------------------------------------------------------------


func _feed(thing: Dictionary) -> void:
	var uid := int(thing.uid)
	gesture("pick", 0.7)
	game.sound.effect("water", 1.5, 0.6)
	game.drip(node_of(thing).global_transform * Vector3(0, 0.72, 0))
	_faster[uid] = 6.0
	var fish := part_of(thing, "fish")
	if fish:
		var t := fish.create_tween()
		t.tween_property(fish, "position:y", Drawn.BOWL.y + 0.055, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(fish, "position:y", Drawn.BOWL.y - 0.012, 0.4).set_trans(Tween.TRANS_SINE)
		t.tween_property(fish, "position:y", Drawn.BOWL.y, 0.4).set_trans(Tween.TRANS_SINE)
	_once("fed")


## A finger in the water, and the nearest anemone shuts on it, politely.
func _dip(thing: Dictionary, which: int) -> void:
	gesture("pick", 0.8)
	game.sound.effect("water", 1.2, 0.7)
	game.drip(node_of(thing).global_transform * ((Drawn.ANEMONES[which] as Vector3) + Vector3(0, 0.15, 0.08)))
	var soft := part_of(thing, ["left", "right"][which])
	if soft:
		_ease(soft, func(t: Tween) -> void:
			t.tween_property(soft, "scale", Vector3(0.42, 0.72, 0.42), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_interval(1.6)
			t.tween_property(soft, "scale", Vector3.ONE, 1.3).set_trans(Tween.TRANS_SINE))
	var shrimp := part_of(thing, "shrimp")
	if shrimp:
		_ease(shrimp, func(t: Tween) -> void:
			t.tween_property(shrimp, "rotation:y", 0.9 if which == 0 else -0.9, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_interval(1.1)
			t.tween_property(shrimp, "rotation:y", 0.0, 1.6).set_trans(Tween.TRANS_SINE))
	_once("anemone")


## A new movement for a part, in place of the one it was making.
func _ease(part: Node3D, moves: Callable) -> void:
	if part.has_meta("tween") and part.get_meta("tween").is_valid():
		part.get_meta("tween").kill()
	var t := part.create_tween()
	part.set_meta("tween", t)
	moves.call(t)


func _spin(thing: Dictionary) -> void:
	gesture("pat", 0.4)
	_faster[int(thing.uid)] = 26.0
	game.crabs.tune([16, 24, 19, 28, 21, 31], 0.11, 0.32)
	_once("mobile")


func _ring(thing: Dictionary) -> void:
	gesture("pat", 0.5)
	game.home.pop(int(thing.uid), 0.03)  # All of them catch the light.
	game.crabs.tune([7, 12, 4, 16, 9, 19], 0.13, 0.5)
	_once("bottles")


## A line that only needs saying the first time.
func _once(key: String) -> void:
	if not game.sim.seen("said:" + key):
		game.sim.mark_seen("said:" + key)
		say(key, 4.0)
