class_name Arrange
extends Node
## Arranging with one thumb. For a few seconds after something has been set down, small glazed tokens lie beside it: turn
## it, colour it, have another, put it away or back. Nothing needs them, and they go by themselves.
## A touch at home does what a thing is for, or walks over to it. Holding it and letting go where it was lays out what can be
## done with it (`held`), and that stays until something is chosen or somewhere else is touched. Carried off, it moves.
## Nothing is picked, dug or used up before one of these is chosen (`ask`). Ashore: play/wild.gd.
## While pieces that belong in a row are being set down, a pale one waits where the next would go, and a touch lays it.

const SIZE := 25.0  ## Half as wide as a token, in points. With larger text they are larger too.
const GAP := 60.0  ## From the middle of one to the middle of the next.
const DAB := 24.5  ## The same two for the colours, which lie closer.
const DABS := 52.0
const STAYS := 2.2  ## Seconds the tokens lie there without being touched, and
const STAYS_EACH := 0.35  ## so much more for each of them, because it has to be read. Longer with larger words.
const LAID := 14.0  ## Seconds the pale one waits.
const SLIP := 14.0  ## Points a finger may slide on a token before it was meant for something else,
const ROLL := 10.0  ## and how far past its rim it may come all the same.
const STEPPED := ["flat_stone", "steps"]  ## Laid one after another too, though they don't join up.
const SAYS := {"turn": "Turn", "colour": "Colour", "another": "One more", "back": "Undo", "dig": "Dig up", "rest": "The rest", "take": "Take off", "mend": "Mend", "stow": "Put away", "apart": "Take apart", "mate": "Other post", "wash": "Wash", "strip": "Wash", "make": "Put it back", "door": "Doorway", "fill": "Fill in", "size": "Size", "build": "Build on", "belt": "Belt off",
	"pick": "Pick", "all": "Pick all", "eat": "Eat", "add": "Put more in", "wear": "Wear", "down": "Take down", "gather": "Take all", "give": "Lay it", "here": "Grow here", "return": "Give back", "flowers": "Arrange", "tea": "Make tea", "drink": "Drink", "ask": "Ask someone", "bye": "Goodbye", "feed": "Feed", "replant": "Replant", "spread": "Spread", "tune": "Tune", "flow": "Water off", "cover": "Blanket", "uncover": "Blanket off", "bath_salt": "Salt", "bath_soap": "Soap", "pattern": "Pattern", "other_way": "Another way", "undo_lay": "Undo", "keep": "Keep it", "sea": "Sea water", "soap": "With soap", "this_tune": "This tune", "blend": "Its tea",
	"plant": "Plant", "put": "Place", "craft": "Make", "ground": "Ground", "food": "Feed", "dress": "Dress", "rake": "Rake it", "look": "Look inside", "closer": "Look closer", "photo": "Photograph", "about": "About", "wave": "Wave", "looks": "Your look", "clothes": "Clothes", "throw": "Throw away", "unload": "Put it all back", "sow_row": "Plant the row", "dig_row": "Dig up the row", "present": "Give"}
const GLAZE := {"turn": Color("3f8790"), "colour": Color("f2dfb4"), "another": Color("e0a03a"), "back": Color("a8567a"), "dig": Color("6f8f45"), "rest": Color("4f93a8"), "take": Color("c9793f"), "stow": Color("7d6a9c"), "apart": Color("b0763c"), "mate": Color("4f9070"), "wash": Color("4f93a8"), "strip": Color("4f93a8"), "make": Color("a8567a"), "door": Color("c9793f"), "fill": Color("c9793f"), "build": Color("b5573c"), "belt": Color("6f8f45"), "clear": Color("b0763c"), "grow": Color("4f9070"), "size": Color("4f9070"), "one": Color("3f8790"),
	"pick": Color("c9587c"), "all": Color("a8567a"), "eat": Color("d08a3a"), "add": Color("6f8f45"), "cut": Color("4f9070"), "plant": Color("6f8f45"), "mend": Color("3f8790"), "rake": Color("b0763c"), "wear": Color("c9587c"), "down": Color("c9793f"), "gather": Color("a8567a"), "give": Color("6f8f45"), "here": Color("4f9070"), "return": Color("4f9070"), "sow": Color("4f9070"), "flowers": Color("c9587c"), "tea": Color("b5573c"), "drink": Color("d08a3a"), "ask": Color("6f8f45"), "bye": Color("c9793f"), "feed": Color("b0763c"), "replant": Color("6f8f45"), "spread": Color("b0763c"), "tune": Color("e0a03a"), "put": Color("c9793f"), "lay": Color("6f8f45"), "flow": Color("4f93a8"),
	"cover": Color("4f93a8"), "uncover": Color("c9793f"), "bath_salt": Color("4f93a8"), "bath_soap": Color("a8567a"), "pattern": Color("4f93a8"), "other_way": Color("4f93a8"), "undo_lay": Color("a8567a"), "keep": Color("6f8f45"), "sea": Color("2f7f96"), "soap": Color("c9587c"), "this_tune": Color("e0a03a"), "blend": Color("b5573c"), "craft": Color("3f8790"), "ground": Color("8a6a45"), "food": Color("6f8f45"), "dress": Color("c9587c"), "look": Color("4f93a8"), "closer": Color("4f93a8"), "photo": Color("c9793f"), "about": Color("3f8790"), "home": Color("c9793f"), "wave": Color("c9793f"), "map": Color("3f8790"), "looks": Color("c9793f"), "clothes": Color("c9587c"), "throw": Color("7d6a9c"), "unload": Color("a8567a"), "sow_row": Color("4f9070"), "dig_row": Color("8a6a45"), "present": Color("6f8f45")}
const AWAY := -7  ## Instead of a uid: the place where something stood until it was put away, with Undo beside it.
const AWAY_FOR := 9.0  ## Seconds that stays if it is something new to do,
const UNDO_FOR := 5.0  ## and if it is Undo, as beside everything else. Longer with larger words.
const BESIDE := -8  ## Instead of a uid: somebody or somewhere that has buttons beside it for a while. See lay_beside.
const ASKED_FOR := 5.0  ## Seconds those stay that a finger was held down for.
const TALKED := 1.5  ## And those beside somebody, once they have finished talking.
const HELD := "held_thing"  ## Seen once somebody has held a thing for its buttons. Until then its name says that it can be held.
const ROW := 12  ## The most that are planted at once.
const REST := 2  ## This many others have to want something before one touch does for all of them.
const WAYS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

var game: Node
var tokens: Array[Dictionary] = []  ## {kind, id, at, age, faint}: what lies beside the thing now.
var lay := {}  ## The pale one: {id, tile, turn, way, after, count, left, node}.
var _uid := -1  ## What they lie beside.
var _colours := false  ## The colours are laid out instead.
var _sizes := false  ## Or the sizes it comes in (core/sizes.gd).
var _out := 0.0  ## 0 is gone, 1 is there.
var _side := ""
var _gone := -1  ## They were sent away, and stay away until something else is set down.
var _held := {}  ## A finger on a token: {finger, i, from}.
var _look_in := 0.0
var _undo := []  ## Where things were before the last move: {uid, tile, turn}.
var _undo_of := -1
var _new := {}  ## What was last set down out of the satchel, sown or coloured: {uid, how, fresh, skin}.
var _away := {}  ## What was just put away: {step, at: where it stood, left, home}.
var _beside := {}  ## Whoever or whatever has buttons beside it: {key, offers, rect, node, tile, left}. See lay_beside.
var also_beside: Array[Callable] = []  ## Asked with the key of whoever was touched, such as "crab:12". Each gives more offers for them.
var _leaving: Array[Dictionary] = []  ## What lay there a moment ago and is fading while the next comes: {tokens, out, thing, named, r}.
var _about := {}  ## The thing they were last laid out for.
var _glide := 0.0  ## Seconds for which they move over more gently, because there are more or fewer of them or they go to another side.
var _over := -1  ## The one a finger that is already down has slid on to.
var _tended := {}  ## The plant that was just touched for water or for what it bears, while others want something too: {uid, warmed}.
var _by_hand := -1  ## The ripe plant touched last, until it is picked.
var _picked := {}  ## What has just come off it, which can go back: {uid, got, warmed}.
var _changed := {}  ## What a touch has just put something else in place of, such as the view in a frame: {uid, back, warmed}.
var _ask := {}  ## What a touch laid out to choose from, before anything is done: {uid, warmed, offers: [[kind, what it does]]}.
var _open := {}  ## What was held and let go again. Its buttons stay until one is chosen or somewhere else is touched: {uid, warmed}.
var _digging := 0.0  ## Seconds left in which the next plant can be dug up without holding it: one has just gone.
var _dropped := {}  ## What was just carried somewhere. Only Undo lies beside it: {uid, warmed}.
var _way := Vector2i.ZERO  ## Which way the row is going, while the next piece is being laid.
var _layer := Control.new()
var _bold: Font


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	_bold = Paper.font("Alegreya", 700)
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.draw.connect(_draw)
	_layer.visible = false
	game.hud._root.add_child(_layer)
	game.hud._root.move_child(_layer, 1)  # Words and the satchel lie over them.


## Nothing of this shows on the first visit until something has been made.
func ready() -> bool:
	return not game.sim.is_first_visit() or game.sim.seen("made")


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_step_lay(dt)
	_step_away(dt)
	_step_beside(dt)
	_digging = maxf(0.0, _digging - dt)
	var want := _wanted()
	var here := want != -1 and want == _uid
	if want != -1 and want != _uid:  # The ones before it fade while these come.
		_leave(tokens)
		tokens.clear()
		_out = 0.0
		_held = {}
		_uid = want
		_colours = false
		_sizes = false
		_side = ""
		_look_in = 0.0
		_fill()
		here = not tokens.is_empty()
		if want >= 0 and not game.sim.by_uid(want).has("stage") and game.called_uid() != want:  # Not what was touched to get them.
			game.introduce(game.sim.by_uid(want))
	if here:
		_look_in -= dt
		if _look_in <= 0.0 and _held.is_empty():
			_look_in = 0.25
			_fill()
			here = _find_room()
		if _held.is_empty() and _uid >= 0 and not is_asking(_uid) and not is_open(_uid):
			game.hands.cool(_stays())
		if here:
			_follow(dt)
	if not _held.is_empty() and _uid >= 0 or is_open(int(_open.get("uid", -1))):
		game.hands.stay_warm()
	_out = move_toward(_out, float(here), dt * (5.0 if here else 4.0 if _hurries() else 1.6))
	for token in tokens:
		token.age += dt
	_glide = maxf(0.0, _glide - dt)
	for old in _leaving:
		old.out -= dt * 5.0
	_leaving = _leaving.filter(func(old: Dictionary) -> bool: return old.out > 0.0)
	if _out >= 1.0 and not game.sim.seen("tokens") and not tokens.is_empty() and tokens[0].age > 2.0 and _uid >= 0 and not game.sim.by_uid(_uid).has("stage"):
		game.sim.mark_seen("tokens")
	if _out <= 0.0 and not here:
		_uid = -1
		_held = {}
	_layer.visible = _out > 0.0 or not _leaving.is_empty() or _shows_next()
	if _layer.visible:
		_layer.queue_redraw()


## The thing in the garden whose buttons lie beside it now, or {}.
func shown_for() -> Dictionary:
	return game.sim.by_uid(_uid) if _uid >= 0 and _out > 0.0 else {}


## These go now, where they lie, while something else comes.
func _leave(old: Array) -> void:
	var there := old.filter(func(t: Dictionary) -> bool: return t.at != Vector2.INF and t.age > 0.0)
	if _out > 0.0 and not there.is_empty():
		_leaving.append({"tokens": there, "out": _out, "thing": _about, "named": _named(), "r": radius()})


## Undo stays a few seconds, and goes sooner if it can't be done any more: it is never there only to say no.
func _step_away(dt: float) -> void:
	if _away.is_empty() or not _held.is_empty():
		return
	_away.left -= dt
	if _away.left <= 0.0 or _away.home != game.home or _away.has("step") and not game.build.undo.is_last(game.sim, _away.step) or _away.has("still") and _away.still.is_valid() and not _away.still.call():
		_away = {}


func _step_beside(dt: float) -> void:
	if _beside.is_empty() or not _held.is_empty():
		return
	if _beside.home != game.home or _beside.has("node") and not is_instance_valid(_beside.node):
		_beside = {}
	elif _is_talking():
		_beside.left = TALKED * _slowly()
	elif _beside.has("tile") and game.holding.is_down():
		_beside.left = ASKED_FOR * _slowly()
	else:
		_beside.left -= dt
		if _beside.left <= 0.0:
			_beside = {}


## Whoever has buttons beside them is saying something. Those can be touched meanwhile, and stay as long as the bubble does.
func _is_talking() -> bool:
	return _beside.has("node") and game.hud.has_bubble() and game.close.is_on() and is_same(game.close.node, _beside.node)


## Larger words take longer to read.
func _slowly() -> float:
	return maxf(1.0, Paper.text / Paper.NORMAL)


## They were in the way when they lay there for as long as anybody could want them. They go by themselves after a few seconds.
func _stays() -> float:
	var least := 5.0 if tokens.any(func(t: Dictionary) -> bool: return t.kind == "back") else 3.0  # Undo goes for good.
	return maxf(least, STAYS + STAYS_EACH * tokens.size()) * _slowly()


## Something else goes on, so they are gone at once. Otherwise they fade.
func _hurries() -> bool:
	return not _is_calm() or _gone == game.hands.warmed or _wanted() not in [-1, _uid]


## The thing they belong beside now, or -1.
func _wanted() -> int:
	if not _is_calm():
		return -1
	if not _beside.is_empty():
		return BESIDE
	if not _away.is_empty() and not is_asking(int(_ask.get("uid", -1))):  # Never Undo alone where the next thing was asked for.
		return AWAY
	if _gone == game.hands.warmed:
		return -1
	var thing: Dictionary = game.hands.warm_thing()
	if thing.is_empty():
		return -1
	var uid := int(thing.uid)
	if game.chores.has(uid) or game.home.falling.has(uid) or not game.home.things.has(uid) or not game.home.things[uid].visible:
		return -1
	if not lay.is_empty() and lay.count > 0 and lay.after != uid:  # An earlier piece of the row has just been finished.
		return -1
	return uid


func _is_calm() -> bool:
	return (ready() or is_asking(_ask.get("uid", -1))) and (game.mode == game.Mode.HOME or game.mode == game.Mode.SHORE and not _beside.is_empty()) and not game.hands.busy() and (not game.hud.is_open() or _is_talking()) and not game.hud.cloth.open and not game.hud.building \
			and not game.hud.framing and not game.crabs.busy() and not game.travel.busy and not game.travel.seated


## For when something else has begun.
func clear() -> void:
	_leave(tokens)  # Nothing can be touched any more, and what lay there fades.
	tokens.clear()
	_beside = {}
	_out = 0.0
	_uid = -1
	_held = {}
	_undo = []
	_undo_of = -1
	_new = {}
	_changed = {}
	_tended = {}
	_by_hand = -1
	_picked = {}
	_away = {}
	_ask = {}
	_open = {}
	_dropped = {}
	_digging = 0.0
	stop_laying()


# --- What there is ------------------------------------------------------------------------------------------------


func _fill() -> void:
	var thing: Dictionary = game.sim.by_uid(_uid)
	_about = thing
	var want := []
	if _uid == AWAY:
		want.append({"kind": _away.get("kind", "back")})
	elif _uid == BESIDE:
		for offer: Array in _beside.offers:
			want.append({"kind": offer[0], "do": offer[1]}.merged(offer[2] if offer.size() > 2 else {}))
	elif thing.is_empty():
		pass
	elif is_asking(_uid):
		for offer: Array in _ask.offers:
			want.append({"kind": offer[0], "do": offer[1]})
	elif _colours:
		want.append({"kind": "dab", "id": ""})
		for id: String in Colours.known(game.sim):
			want.append({"kind": "dab", "id": id})
	elif _sizes:
		for size: Dictionary in Sizes.open(game.sim, thing.id):
			want.append({"kind": "one", "id": size.id, "faint": size.id != thing.id and (Sizes.place(game.sim, thing, size.id) == null or not Sizes.short(game.sim, thing.id, size.id).is_empty())})
		if _is_changed(_uid):
			want.append({"kind": "back"})
	else:
		if is_open(_uid) and game.content.is_planter(thing.id):  # A pot is held for what grows in it, too.
			var grows: Array = game.sim.plants_at(Sim.tile_of(thing)) if game.sim.cells(thing.id, Sim.tile_of(thing), int(thing.turn)).size() == 1 else []
			for offer: Array in for_plant(grows[0]) if grows.size() == 1 else []:
				want.append({"kind": offer[0], "do": offer[1]})
		if not thing.has("stage") and not _is(_dropped, _uid):
			for offer: Array in game.tea_guests.offers(thing) + game.furniture.sets.hung.offers(thing):
				want.append({"kind": offer[0], "do": offer[1]})
			for offer: Array in game.furniture.offers(thing):
				want.append({"kind": offer[0], "do": offer[1]})
			if game.stages.can_build(thing):
				want.append({"kind": "build"})
			if game.furniture.sets.bath.could_salt(thing):
				want.append({"kind": "bath_" + BathHouse.at_hand(game.sim)})
			if Wheel.has_belt(thing):
				want.append({"kind": "belt"})
			if thing.id == ClayThings.FOUNTAIN:
				want.append({"kind": "flow"})
			if game.wash_day.can_wash(thing):
				want.append({"kind": "wash"})
			for offer: Array in game.furniture.sets.boxes.offers(thing):
				want.append({"kind": offer[0], "do": offer[1]})
			if game.wash_day.can_strip(thing):
				want.append({"kind": "strip"})
			if game.wash_day.can_make(thing):
				want.append({"kind": "make"})
			if thing.id == HomeTune.PLAYED_ON:
				want.append({"kind": "tune"})
			if game.uses.holds_any(thing) and not Shelf.is_shut(thing):
				want.append({"kind": "take"})
			if _blankets().bed_offers(thing) != "":
				want.append({"kind": _blankets().bed_offers(thing)})
			if Inner.is_wall(thing.id):  # It is turned by carrying it to another line.
				var kind := Inner.kind_at(game.sim, Sim.tile_of(thing), int(thing.turn))
				if kind != "":
					want.append({"kind": "door" if kind == "wall" else "fill"})
			elif game.content.layer_of(thing.id) not in [Content.LAND, Content.WALL] and thing.id not in RopePosts.IDS and thing.id != Ladders.ID:  # A post turns to its rope by itself, and a ladder to its ledge.
				want.append({"kind": "turn"})
			if can_colour(thing) and not Colours.known(game.sim).is_empty():
				want.append({"kind": "colour"})
			if game.furniture.sets.craft.flowers.offers(thing):
				want.append({"kind": "flowers"})
			if not Sizes.open(game.sim, thing.id).is_empty():
				want.append({"kind": "size"})
			# By itself only where many are laid beside each other. Another table comes up once the first is held.
			var goes_on: bool = is_open(_uid) or Groups.joins(game.content, thing.id) or thing.id in STEPPED or game.content.layer_of(thing.id) == Content.LAND
			if goes_on and can_more(thing.id, thing):
				want.append({"kind": "another"})
			elif goes_on and _is_made(Land.more(thing.id)):
				want.append({"kind": "another", "faint": true})
			if can_stow(thing) and not game.sim.is_first_visit() and not _is_new(_uid):  # Undo does that for what is new.
				want.append({"kind": "stow"})
				if Layered.can_part(thing):
					want.append({"kind": "apart"})
		var others: int = rest().size() if thing.has("stage") and _is_tending(_uid) else 0
		if others >= REST:
			want.append({"kind": "rest"})
		if _undo_of == _uid and _can_go_back() or _is_changed(_uid) or game.space.can_undo(_uid) or _is_new(_uid) or _is_picked(_uid):
			want.append({"kind": "back"})
	var had := tokens.duplicate()
	tokens.clear()
	for one: Dictionary in want:
		var same: Array = had.filter(func(t: Dictionary) -> bool: return t.kind == one.kind and t.id == one.get("id", ""))
		var token: Dictionary = same[0] if not same.is_empty() else {"kind": one.kind, "id": one.get("id", ""), "at": Vector2.INF, "age": -0.045 * tokens.size(), "press": 0.0}
		token.faint = one.get("faint", false)
		token["do"] = one.get("do", Callable())
		token.picture = one.get("picture")
		token.says = _says(token)
		tokens.append(token)
	var gone := had.filter(func(t: Dictionary) -> bool: return not tokens.any(func(n: Dictionary) -> bool: return is_same(n, t)))
	if not gone.is_empty() and _uid != -1:
		_leave(gone)
	if want.size() != had.size():
		_side = ""
		_glide = 0.4


## Whoever knows about blankets (play/scarf_tray.gd).
func _blankets() -> ScarfTray:
	return game.pastimes.named("knitting").tray


## One word for taking back, whatever it was that has just been done: Undo, as in Build.
func _says(token: Dictionary) -> String:
	if token.kind == "one":
		return Sizes.about(token.id).says
	if token.kind == "belt" and not Wheel.is_belt_on(game.sim.by_uid(_uid)):
		return "Belt on"
	if token.kind == "flow" and not ClayThings.runs(game.sim.by_uid(_uid)):
		return "Water on"
	return SAYS.get(token.kind, "")


## Whether it can go into the satchel from here. Ground is taken up with Build, and what waits to be opened is opened.
func can_stow(thing: Dictionary) -> bool:
	return not thing.is_empty() and not thing.has("stage") and game.content.layer_of(thing.id) != Content.LAND and thing.id not in [Friends.PARCEL, Bond.SHELL]


static func can_colour(thing: Dictionary) -> bool:
	return not thing.is_empty() and not thing.has("stage") and ObjectModels.paint(thing.id) != null


## Whether there could be another of these at once, from the satchel or from what this one was made of.
func can_more(id: String, like: Dictionary) -> bool:
	id = Land.more(id)
	return game.sim.stored_count(id) > 0 or _is_made(id) and game.sim.can_make(id, like.get("other", false))


func _is_made(id: String) -> bool:
	var about: Dictionary = game.content.objects.get(id, {})
	return not about.is_empty() and not about.get("found", false) and not about.cost.is_empty() and Patterns.knows(game.sim, id)


# --- Where they lie -----------------------------------------------------------------------------------------------


func _scale() -> float:
	return 1.0 + 0.35 * maxf(0.0, Paper.text - 1.0)  # Smaller words never make them harder to touch.


func radius() -> float:
	return (DAB if _colours else SIZE) * _scale()


func _named() -> bool:
	return not _colours


## What a thing takes up on the screen, or nothing if it is behind.
func _rect_of(node: Node3D, id: String, high: float) -> Rect2:
	var size := Vector2(game.content.size_of(id, 0)) * 0.5
	var out := Rect2()
	for x: float in [-size.x, size.x]:
		for z: float in [-size.y, size.y]:
			for y: float in [0.0, high]:
				var p: Vector3 = node.global_transform * Vector3(x * 0.92, y, z * 0.92)
				if game.view.is_position_behind(p):
					return Rect2()
				var at: Vector2 = game.view.unproject_position(p)
				out = Rect2(at, Vector2.ONE * 0.01) if out.size == Vector2.ZERO else out.expand(at)
	return out


## The screen without its edges, the line at the top, the satchel and whatever is being said.
func _room() -> Rect2:
	var hud: Hud = game.hud
	var size := _layer.get_viewport_rect().size
	var top := hud._safe.x + 72.0
	if hud.goal_text() != "":
		top = maxf(top, hud.note.covers().end.y + 4.0)
	var bottom := size.y - hud._safe.y - 104.0
	if hud.toast_text() != "":
		bottom -= hud._said.get_line_count() * hud._said.get_line_height() + (Paper.pt(25) if hud._who.text != "" else 0)
	return Rect2(8, top, size.x - 16, maxf(0.0, bottom - top))  # A list or long words may leave nothing.


func _thing_rect() -> Rect2:
	if _uid == BESIDE:
		return Rect2() if _beside.is_empty() else _beside.rect.call()
	if _uid == AWAY:
		var place: Vector3 = Vector3.INF if _away.is_empty() else _away.where.call() if _away.has("where") else game.home.to_global(_away.at)
		return Rect2() if not place.is_finite() or game.view.is_position_behind(place) else Rect2(game.view.unproject_position(place) - Vector2(12, 12), Vector2(24, 24))
	var thing: Dictionary = game.sim.by_uid(_uid)
	if thing.is_empty() or not game.home.things.has(_uid):
		return Rect2()
	var plant := thing.has("stage")
	return _rect_of(game.home.things[_uid], thing.id if not plant else "", PlantModels.height(thing.id, int(thing.stage)) if plant else ObjectModels.height_of(thing))


## Below the thing, beside it or above it, in that order, and rather where nothing else is.
func _find_room() -> bool:
	var rect := _thing_rect()
	if tokens.is_empty() or rect.size == Vector2.ZERO or not _room().intersects(rect):
		return false
	var keep := [rect.grow(2.0)]
	if lay.get("node") != null and lay.node.visible:
		keep.append(_rect_of(lay.node, lay.id, _lay_height()))
	var name_over: Rect2 = game.hud.label_rect(game.content.name_of(game.sim.by_uid(_uid).id)) if _uid >= 0 else Rect2()
	if name_over.has_area():
		keep.append(name_over.grow(2.0))
	if game.hud.has_bubble():
		keep.append(game.hud.bubble_rect().grow(4.0))
	var others: Array[Vector2] = []
	for uid: int in game.home.things:
		if uid != _uid and game.home.things[uid].visible:
			others.append(game.view.unproject_position(game.home.things[uid].global_position + Vector3(0, 0.25, 0)))
	for up: float in [0.3, 0.8, 1.3, 1.3]:
		others.append(game.view.unproject_position(game.person.global_position + Vector3(0, up, 0)))
	if game.nipper.body.visible:
		others.append(game.view.unproject_position(game.nipper.head()))
	if game.furniture.sets.inlay.is_laying():  # Under the pattern, in one place all the while.
		_side = "low 0"
		return true
	var best := ""
	var least := INF
	for side: String in ["below", "right", "left", "above"] if tokens.size() <= 4 else ["below", "above"]:
		for off: int in [0, 36, 76, 120]:
			var spots := _spots(rect, side, off)
			if not _is_free(spots, keep):
				continue
			var cost: float = off * 0.5 + {"below": 0.0, "right": 25.0, "left": 30.0, "above": 40.0}[side] + (60.0 if _named() and side in ["right", "left"] else 0.0) - (35.0 if _side == "%s %d" % [side, off] else 0.0)
			for spot in spots:
				for other in others:
					cost += 22.0 if spot.distance_to(other) < radius() + 4.0 else 0.0
			if cost < least:
				least = cost
				best = "%s %d" % [side, off]
	if best == "" and (_colours or is_asking(_uid) or is_open(_uid) or _uid == BESIDE):  # Close up to something large. These were asked for, so they lie low on the screen.
		best = "low 0"
	if _side not in ["", best]:
		_glide = 0.4
	_side = best
	return best != ""


func _is_free(spots: Array[Vector2], keep: Array) -> bool:
	var room := _room()
	var r := radius()
	var under := Paper.pt(17) if _named() else 0
	for spot in spots:
		var round_it := Rect2(spot - Vector2(r, r), Vector2(r * 2.0, r * 2.0 + under))
		if not room.encloses(round_it) or keep.any(func(k: Rect2) -> bool: return k.intersects(round_it)):
			return false
	return true


## A shallow curve round the thing, open towards it.
func _spots(rect: Rect2, side: String, off: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var room := _room()
	var r := radius()
	var gap := (DABS if _colours else GAP) * _scale()
	var under := 0.0
	var side_room := r
	if _named():
		under = Paper.pt(17)
		for token in tokens:
			gap = maxf(gap, _bold.get_string_size(_says(token), HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(15)).x + 10.0)
		side_room = maxf(r, gap * 0.5 - 4.0)  # The words are wider than the tokens, and stay on the screen too.
		gap = minf(gap, (room.size.x - side_room * 2.0) / maxf(1.0, tokens.size() - 1.0))
	if side in ["right", "left"]:
		var way := 1.0 if side == "right" else -1.0
		var x := (rect.end.x if way > 0.0 else rect.position.x) + way * (side_room + 10.0 + off)
		var tall := gap * (tokens.size() - 1)
		var y := clampf(rect.get_center().y - tall * 0.5, room.position.y + r, maxf(room.position.y + r, room.end.y - r - under - tall))
		for i in tokens.size():
			var k := (i - (tokens.size() - 1) * 0.5) / maxf(0.5, (tokens.size() - 1) * 0.5)
			out.append(Vector2(x + way * 9.0 * (1.0 - k * k), y + gap * i))
		return out
	var most := maxi(1, floori((room.size.x - side_room * 2.0) / gap + 0.01) + 1)
	var rows := ceili(tokens.size() / float(most))
	var each := ceili(tokens.size() / float(rows))
	for i in tokens.size():
		var row := i / each
		var many := mini(each, tokens.size() - row * each)
		var wide := gap * (each - 1)
		var middle := clampf(rect.get_center().x, room.position.x + side_room + wide * 0.5, room.end.x - side_room - wide * 0.5)
		var k := (i % each - (many - 1) * 0.5) / maxf(0.5, (each - 1) * 0.5)
		var y := 9.0 * (1.0 - k * k) + row * gap
		match side:
			"below": y = rect.end.y + r + 10.0 + off + y
			"above": y = rect.position.y - r - 10.0 - off - under - y
			_: y = room.end.y - r - (rows - 1) * gap - 12.0 + y
		out.append(Vector2(middle + k * wide * 0.5, y))
	return out


func _follow(dt: float) -> void:
	if not _held.is_empty() or _side == "":
		return
	var spots := _spots(_thing_rect(), _side.get_slice(" ", 0), float(_side.get_slice(" ", 1)))
	for i in tokens.size():
		tokens[i].at = spots[i] if tokens[i].at == Vector2.INF else tokens[i].at.lerp(spots[i], 1.0 - exp(-dt * (20.0 if _glide <= 0.0 else 14.0)))
		tokens[i].press = move_toward(tokens[i].press, float(i == _over), dt * 5.0)


# --- Touch --------------------------------------------------------------------------------------------------------


## Whether a touch on the ground is already meant for something: the next piece of a row, or a pattern.
func is_waiting() -> bool:
	return _shows_next() or game.furniture.sets.inlay.is_laying()


## The token under a finger, or -1.
func token_at(at: Vector2) -> int:
	if _out < 0.6:
		return -1
	for i in tokens.size():
		if tokens[i].at != Vector2.INF and tokens[i].age > 0.12 and tokens[i].at.distance_to(at) <= radius() + 1.0:
			return i
	return -1


## One is just popping up there. It can't be touched yet, but the touch was hardly meant for what is behind it.
func _is_coming(at: Vector2) -> bool:
	return _uid != -1 and tokens.any(func(t: Dictionary) -> bool: return t.age < 0.35 and t.at != Vector2.INF and t.at.distance_to(at) <= radius() + 1.0)


## Whether a touch belongs to a token. One that slides, or gets company, was meant for the view and is handed on.
func takes(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.pressed:
		if not _held.is_empty():
			_hand_on()
			return false
		if game.fingers_down() > 0 or not _is_calm() or token_at(event.position) < 0:
			return game.fingers_down() == 0 and _is_calm() and _is_coming(event.position)
		_held = {"finger": event.index, "i": token_at(event.position), "from": event.position}
		tokens[_held.i].press = 1.0
		return true
	if _held.get("finger") != event.index:
		return false
	if event is InputEventScreenDrag:
		if event.position.distance_to(_held.from) <= SLIP:
			return true
		var token: Dictionary = tokens[_held.i]
		if token.kind == "another" and not token.faint:  # Pulled out, as from the satchel.
			_held = {}
			_one_more(game.sim.by_uid(_uid))
			return true
		if token.kind == "dig":  # Carried off to somewhere else.
			_held = {}
			_ask = {}
			game.hands.pull_up(game.sim.by_uid(_uid))
			return true
		if _held.i < tokens.size() and event.position.distance_to(token.at) <= radius() + ROLL:  # A thumb rolls as it lifts. It is still on it.
			return true
		_hand_on()
		return false
	var i: int = _held.i
	_held = {}
	_act(tokens[i])
	return true


## The same while somebody talks, before the bubble hears of it. A phone says every touch twice, once as a mouse.
func takes_while_talking(event: InputEvent) -> bool:
	if not _is_talking():
		return false
	if event is InputEventMouseButton:
		return not _held.is_empty() or token_at(event.position) >= 0
	if event is InputEventScreenTouch and event.pressed and token_at(event.position) < 0:
		return false
	return (event is InputEventScreenTouch or event is InputEventScreenDrag) and takes(event)


## The finger on a token turns the view from here on.
func _hand_on() -> void:
	game._touches[_held.finger] = _held.from
	game._touch_from = _held.from
	game.forget_tap()
	_held = {}


## Whatever was on a token is never heard of again.
func lose_finger() -> void:
	_held = {}


## A tap somewhere in the garden. On the pale one it lays it. Anywhere else but on the thing itself, or on something that
## is still being put together, all of this goes.
func tapped(at: Vector2) -> bool:
	if game.furniture.sets.inlay.tapped(at):  # The pattern of a table is being laid.
		return true
	if _is_on_ghost(at):
		_lay_next()
		return true
	var thing: Dictionary = game.hands.thing_at(at)
	var uid := int(thing.get("uid", -1))
	if game.chores.has(uid):
		return false
	stop_laying()
	_away = {}
	_beside = {}
	if uid < 0 or uid != int(game.hands.warm_thing().get("uid", -2)) or is_open(uid):  # Held open, any touch but on a button shuts them.
		_gone = game.hands.warmed
	_open = {}
	return false


func _act(token: Dictionary) -> void:
	if _uid == AWAY:
		_bring_out()
		return
	if _uid == BESIDE:
		_beside = {}
		if game.hud.has_bubble():  # They have said enough.
			game.hud.close()
		game.hud.hush()
		game.sound.effect("tap", 1.2, 0.6)
		token["do"].call()
		return
	var thing: Dictionary = game.sim.by_uid(_uid)
	if thing.is_empty():
		return
	if not thing.has("stage"):
		game.sim.mark_seen("tokens")
	_look_in = 0.0
	if (token["do"] as Callable).is_valid():  # Chosen. What comes of it may lay out tokens of its own.
		_ask = {}
		_open = {}
		_gone = game.hands.warmed
		game.hud.hush()
		token["do"].call()
		return
	game.hands.stay_warm()
	match token.kind:
		"turn":
			game.hands.turn(thing)
			if not lay.is_empty() and lay.after == _uid:  # The row goes on from how it stands now.
				_look_ahead(thing, 0, Vector2i.ZERO)
		"build":
			game.stages.open(thing)
		"tune":
			game.tunes.open(thing)
		"bath_salt", "bath_soap":
			game.furniture.sets.bath.salt(thing)
			_fill()
		"belt":
			game.furniture.sets.yard.turn_belt(thing)
		"flow":
			game.furniture.sets.craft.clay.switch(thing)
		"door", "fill":
			game.furniture.sets.inner.change(thing)
			_fill()
		"colour":
			game.sound.effect("page", 1.3, 0.5)
			_colours = true
			_side = ""
			_fill()
		"size":
			game.sound.effect("page", 1.3, 0.5)
			_sizes = true
			_side = ""
			_fill()
		"one":
			resize(thing, token.id)
		"dab":
			paint(thing, token.id)
		"another":
			if token.faint:
				game.sound.effect("tap", 0.7, 0.7)
				game.hud.say("Another needs %s more." % Satchel.list(game.satchel._short_of(Land.more(thing.id))), 3.0)
			else:
				var bare: bool = game.sim.stored_count(thing.id) == 0 and Rooms.too_many(game.sim, thing.id)
				_one_more(thing)
				_put_beside(thing)
				if bare:  # Put back lies beside it.
					game.hud.say(game.words.sites.bare, 7.0)
		"back":
			put_back()
		"stow":
			put_away([thing])
		"apart":
			take_apart(thing)
		"wash":
			game.wash_day.go(thing)
		"strip":
			game.wash_day.strip(thing)
		"make":
			game.wash_day.make(thing)
		"take":
			game.uses.take_off(thing)
		"cover":
			_blankets().lay_from_bed(_uid)
		"uncover":
			_blankets().take_off_bed(_uid)
		"rest":
			tend_rest()
		"flowers":
			game.furniture.sets.craft.flowers.open(thing)


# --- What a touch asks first --------------------------------------------------------------------------------------


## A touch on this would pick, take or use something up, so what can be done is laid out and nothing has happened yet.
## `offers` are [kind, what it does], the likeliest first. Each kind has its word in SAYS and its picture in `_picture`.
func ask(thing: Dictionary, offers: Array) -> void:
	stop_laying()
	_beside = {}
	_tended = {}
	_picked = {}
	_open = {}
	_colours = false
	_sizes = false
	_look_in = 0.0
	game.hands.keep_warm(int(thing.uid))
	_ask = {"uid": int(thing.uid), "warmed": game.hands.warmed, "offers": offers}


func is_asking(uid: int) -> bool:
	return not _ask.is_empty() and _ask.uid == uid and _ask.warmed == game.hands.warmed


## It was held and let go where it stood, or touched while the trowel is out. What can be done with it lies beside it until one
## of these is chosen or something else is touched. Returns whether there is anything.
func held(thing: Dictionary) -> bool:
	if thing.has("stage"):
		var offers := for_plant(thing)
		if offers.is_empty():
			return false
		ask(thing, offers)
		if offers.any(func(o: Array) -> bool: return o[0] == "dig_row"):  # Which ones the row is can be seen.
			var line := in_line(thing)
			for i in line.size():
				game.home.pop(int(line[i].uid), 0.06 + 0.03 * i, false)
	elif not ready() or game.content.layer_of(thing.id) == Content.LAND:
		return false
	else:
		stop_laying()
		_beside = {}
		_ask = {}
		_away = {}
		_colours = false
		_sizes = false
		_look_in = 0.0
		game.hands.keep_warm(int(thing.uid))
	_dropped = {}
	_open = {"uid": int(thing.uid), "warmed": game.hands.warmed}
	game.sim.mark_seen(HELD)
	return true


## What was carried has been let go somewhere else. It is where they wanted it, so only Undo comes.
func dropped(thing: Dictionary) -> void:
	_dropped = {"uid": int(thing.uid), "warmed": game.hands.warmed}


func is_open(uid: int) -> bool:
	return _is(_open, uid)


func _is(what: Dictionary, uid: int) -> bool:
	return not what.is_empty() and what.uid == uid and what.warmed == game.hands.warmed


## What can be done with a plant, the likeliest first.
func for_plant(plant: Dictionary) -> Array:
	var offers := []
	if game.sim.has_gift(plant, game.clock.now()):
		offers.append(["pick", _pick.bind(plant)])
		if ready() and rest(plant).size() >= REST:
			offers.append(["all", _pick_all.bind(plant)])
	if not game.sim.is_first_visit():
		if ready() and not row_from(plant).is_empty():
			offers.append(["sow_row", _plant_row.bind(plant)])
		offers.append(["dig", game.hands.dig_up.bind(plant)])
		if is_digging() and not in_line(plant).is_empty():  # Only once one has gone, so a row never comes up unasked.
			offers.append(["dig_row", game.hands.dig_row.bind(plant)])
		if can_feed(plant):
			offers.append(["feed", game.furniture.sets.garden.feed.bind(plant)])
	return offers


## A plant has just been dug up. For as long as Undo lies there, a touch on another that wants nothing brings its buttons.
func dug() -> void:
	_digging = UNDO_FOR * _slowly()


func is_digging() -> bool:
	return _digging > 0.0


## The others that stand in a line with this plant with no gap between, along whichever way has more of them. They go with
## it at "Dig up the row". Only plants that stand as it does, in the ground or in the same kind of bed, one to a square.
func in_line(plant: Dictionary) -> Array:
	var from := Sim.tile_of(plant)
	var best := []
	for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var line := []
		for to: Vector2i in [way, -way]:
			var tile := from + to
			while line.size() < ROW - 1:
				var next := _digs_with(from, tile)
				if next.is_empty():
					break
				line.append(next)
				tile += to
		if line.size() > best.size():
			best = line
	return best


func _digs_with(from: Vector2i, tile: Vector2i) -> Dictionary:
	var sim: Sim = game.sim
	var there: Array = sim.plants_at(tile)
	if there.size() != 1 or sim.plants_at(from).size() != 1 or sim.terrace_of(tile) != sim.terrace_of(from) or sim.item_at(tile).get("id", "") != sim.item_at(from).get("id", ""):
		return {}
	var uid := int(there[0].uid)
	return there[0] if not game.chores.has(uid) and game.home.things.has(uid) else {}


## Where more of the same seeds would go in line with this plant: on to both ends of its row, or through the rest of its bed.
## Never more than there are seeds for, and nothing for a plant in a pot.
func row_from(plant: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var seeds := int(game.sim.state.bag.seeds.get(plant.id, 0))
	var from := Sim.tile_of(plant)
	var under: Dictionary = game.sim.item_at(from)
	if seeds < 1 or not under.is_empty() and game.content.is_planter(under.id) and not GardenBed.is_one(game.content, under.id):
		return out
	if GardenBed.is_one(game.content, under.get("id", "")):
		out.assign(UnderGlass.beds(game.sim, under).filter(func(t: Vector2i) -> bool: return game.sim.can_plant(t, -1, plant.id)).slice(0, seeds))
		return out
	var way := row_on(plant, Vector2i.ZERO)
	for to: Vector2i in [way, -way] if way != Vector2i.ZERO else []:
		var tile := from + to
		while out.size() < seeds and out.size() < ROW and game.sim.item_at(tile).is_empty() and _takes_seed(plant.id, tile, from):
			out.append(tile)
			tile += to
	return out


## The rest of its row is sown, one after another to look at. Undo beside the plant takes up what hasn't come up yet.
func _plant_row(plant: Dictionary) -> void:
	var sim: Sim = game.sim
	var new := []
	for tile in row_from(plant):
		var one := sim.plant_seed(plant.id, tile, game.clock.now())
		if not one.is_empty():
			new.append(one)
	if new.is_empty():
		return
	game.home.refresh()
	for i in new.size():
		game.home.pop(int(new[i].uid), 0.10 + 0.04 * i, false)
	game.sound.effect("plant", 1.0, 0.8)
	game.buzz(0.25)
	game.hud.bump()
	game.save()
	changed(plant, func() -> void:
		for one: Dictionary in new:
			if not sim.by_uid(int(one.uid)).is_empty():
				sim.unplant(sim.by_uid(int(one.uid)))
		game.home.refresh()
		game.sound.effect("pick", 0.9, 0.7)
		game.hud.bump()
		game.save())


## Whether there is dark soil on a leaf heap for this plant.
func can_feed(plant: Dictionary) -> bool:
	return Heap.can_feed(game.sim, plant) and not Heap.ready(game.sim, Sim.tile_of(plant)).is_empty()


func _pick(plant: Dictionary) -> void:
	game.chores.tend(plant, "pick")
	tending(plant)


func _pick_all(plant: Dictionary) -> void:
	_tend_all([plant] + rest(plant))


# --- Beside somebody or somewhere ---------------------------------------------------------------------------------


## Buttons beside whatever isn't a thing of the garden: an animal, or a square of bare ground. `about` has key, which says who
## or where it is, offers, as [kind, what it does, {picture, faint}], rect, which gives where that is on the screen or an empty
## Rect2, and perhaps node, for somebody who may be talking meanwhile, or tile, for ground. They go by themselves, sooner
## beside somebody, who was touched for something else.
func lay_beside(about: Dictionary) -> void:
	if about.offers.is_empty():
		return
	stop_laying()
	_away = {}
	_ask = {}
	_gone = game.hands.warmed
	var new: bool = _beside.get("key", "") != about.key
	_beside = about.merged({"home": game.home, "left": (ASKED_FOR if about.has("tile") else maxf(3.0, STAYS + STAYS_EACH * about.offers.size())) * _slowly()})
	_look_in = 0.0
	if new and _uid == BESIDE:  # From one of them to the next.
		_leave(tokens)
		tokens.clear()
		_out = 0.0
		_uid = -1


## Something else was touched on a beach.
func leave_beside() -> void:
	_beside = {}


## The square of ground that has them, or null.
func beside_tile() -> Variant:
	return _beside.get("tile")


## A small animal was touched, and that has been answered. What can be done for it lies beside it: food, clothes, and whatever
## `also_beside` adds.
func beside_somebody(node: Node3D, food: String, clothes: String) -> void:
	if not ready() or game.mode != game.Mode.HOME or game.together.away.on() or game.travel.seated or not is_instance_valid(node):
		return
	var offers := []
	if game.satchel.giving.could_feed(food):
		offers.append(["food", game.satchel.giving.open_for.bind(food), {"faint": not game.satchel.giving.has_for(food)}])
	if game.dressing.could_dress(clothes):
		offers.append(["dress", game.dressing.dress_up.bind(clothes)])
	for more in also_beside:
		offers.append_array(more.call(clothes))
	var room := CloseUp.room_of(node)
	room.position -= node.global_position
	lay_beside({"key": clothes, "offers": offers, "node": node, "rect": _box_on_screen.bind(node, room)})


## The player touched themselves, or was told that they can. How they look and what they have on lies beside them.
func beside_me(seconds := 0.0) -> bool:
	if not ready() or game.mode != game.Mode.HOME or game.together.away.on() or game.travel.seated:
		return false
	var about := {"key": "me", "node": game.person, "rect": _box_on_screen.bind(game.person, AABB(Vector3(-0.35, 0, -0.35), Vector3(0.7, 1.6, 0.7))),
		"offers": [["looks", game.dressing.open_looks], ["clothes", game.dressing.open_clothes]]}
	if seconds > 0.0:
		about.left = seconds * _slowly()
	lay_beside(about)
	return true


func _box_on_screen(node: Node3D, room: AABB) -> Rect2:
	if not is_instance_valid(node) or not node.is_visible_in_tree():
		return Rect2()
	var out := Rect2()
	for i in 8:
		var p := node.global_position + room.get_endpoint(i)
		if game.view.is_position_behind(p):
			return Rect2()
		var at: Vector2 = game.view.unproject_position(p)
		out = Rect2(at, Vector2.ONE * 0.01) if out.size == Vector2.ZERO else out.expand(at)
	return out


## A finger that is down already is over one of them, or let go there (play/hold_ground.gd).
func hover(at: Vector2) -> void:
	_over = token_at(at) if at != Vector2.INF else -1


func press_at(at: Vector2) -> void:
	var i := token_at(at)
	_over = -1
	if i >= 0:
		_act(tokens[i])


# --- Putting away -------------------------------------------------------------------------------------------------


## Into the satchel, with all that is in or on them, and Undo waits where the first of them stood. It is a step for Undo in
## Build too. Something still being built gives back what went into it.
func put_away(things: Array) -> void:
	var first: Dictionary = things[0]
	var stood: Vector3 = game.home.rest_of(first).origin + Vector3(0, 0.3, 0)
	var called: String = game.content.name_of(first.id).to_lower()
	if things.size() > 1:  # A whole run of fence.
		called = "%s and %d more" % [called, things.size() - 1]
	var room := things.any(Rooms.has_room)
	if game.chores._errand != game.walker.errand:  # Whoever is at work keeps at it. Nobody stays sitting on what goes.
		game.walker.stop()
	var tab: ThingsTab = game.build.things
	if Sites.is_site(first.id):
		game.chores.finish_now(int(first.uid))
		tab._hopping(func() -> void: game.sim.put_away(first))
		game.hud.bump()
		game.hud.say(game.words.sites.given_back, 5.0)
		return
	var step := tab._carry_out({"stow": things})
	game.hud.bump()
	if not room:  # Then it is said that what's inside stays as it was.
		game.hud.say(game.words.hints.put_away % called, 4.0)
	_away = {"step": step, "at": stood, "left": UNDO_FOR * _slowly(), "home": game.home}


## Back to what it was made of. The parts are in the satchel, whole, and it can be made again of the same.
func take_apart(thing: Dictionary) -> void:
	var called: String = game.content.name_of(thing.id).to_lower()
	game.hands.puff(game.home.rest_of(thing).origin + Vector3(0, 0.3, 0), 0.8)
	if game.chores._errand != game.walker.errand:
		game.walker.stop()
	game.furniture.put_away(thing)
	if not Layered.take_apart(game.sim, thing):
		return
	game.home.refresh()
	game.hud.bump()
	game.sound.effect("pick", 0.9, 0.7)
	game.hud.say(game.words.hints.apart % called, 5.0)


## Undo lies for a while beside something that has no buttons of its own, such as clothes on somebody. `where` gives its
## place in the world, `back` undoes it, and `still` says whether it could.
func offer_undo(where: Callable, back: Callable, still := Callable()) -> void:
	_beside = {}
	_away = {"where": where, "back": back, "still": still, "left": UNDO_FOR * _slowly(), "home": game.home}


## The same for the one thing that can be done with something that isn't a thing of the garden, such as new shell.
func offer(kind: String, where: Callable, what: Callable) -> void:
	_leave(tokens)  # Not the one that lay there before.
	_beside = {}
	_away = {"kind": kind, "where": where, "back": what, "left": AWAY_FOR, "home": game.home}
	_out = 0.0
	_uid = -1
	tokens.clear()


## Something new has been put into the garden, so there is something else to take back now.
func something_new() -> void:
	_away = {}
	_beside = {}


func _bring_out() -> void:
	game.hud.hush()
	if _away.has("back"):
		var back: Callable = _away.back
		_away = {}
		back.call()
		return
	if not _away.is_empty() and game.build.undo.is_last(game.sim, _away.step) and not game.build.things.go_back():
		game.hud.say(game.words.hints.undo_not, 4.0)
	_away = {}


# --- The rest of the garden ---------------------------------------------------------------------------------------


## A plant has been touched for water or for what it bears. If more of them want something, one touch does for them all.
func tending(plant: Dictionary) -> void:
	_tended = {}
	_picked = {}
	_by_hand = int(plant.uid) if game.sim.has_gift(plant, game.clock.now()) else -1
	if ready() and rest(plant).size() >= REST:
		game.hands.keep_warm(int(plant.uid))
		_tended = {"uid": int(plant.uid), "warmed": game.hands.warmed, "picks": game.sim.has_gift(plant, game.clock.now())}


## It has been picked. Somebody who only wanted to know its name, or would rather see it in flower, can put that back for as
## long as the tokens stay. Not after The rest, which was asked for.
func picked(plant: Dictionary, got: Dictionary) -> void:
	if _by_hand != int(plant.uid):
		return
	_by_hand = -1
	var tended := _is_tending(int(plant.uid))
	game.hands.keep_warm(int(plant.uid))
	if tended:
		_tended.warmed = game.hands.warmed
	_picked = {"uid": int(plant.uid), "got": got, "warmed": game.hands.warmed}


func _is_picked(uid: int) -> bool:
	return _picked.get("uid", -1) == uid and _picked.warmed == game.hands.warmed


func _unpick() -> void:
	var plant: Dictionary = game.sim.by_uid(_uid)
	var done := Growing.unpick(game.sim, plant, _picked.got)
	_picked = {}
	_tended = {}
	_gone = game.hands.warmed
	if not done:  # Some of it has been used in the meantime.
		game.hud.say(game.words.hints.undo_not, 4.0)
		return
	game.hud.hush()
	game.home.refresh()
	game.home.pop(_uid, 0.18)
	game.hud.bump()
	game.sound.effect("pick", 0.9, 0.7)


func _is_tending(uid: int) -> bool:
	return _tended.get("uid", -1) == uid and _tended.warmed == game.hands.warmed


## The others that want what was just done, and are not yet to be seen to: whoever waters keeps their flowers. The nearest comes first, and then the
## nearest to that one, so that nobody walks to and fro.
func rest(from := {}) -> Array:
	var now: float = game.clock.now()
	var picks: bool = game.sim.has_gift(from, now) if not from.is_empty() else _tended.get("picks", false)
	var left: Array = game.sim.state.home.plants.filter(func(p: Dictionary) -> bool:
		return int(p.uid) != int(from.get("uid", -1)) and game._is_ready(p) and game.sim.has_gift(p, now) == picks and not game.chores.has(int(p.uid)) and not game.chores.is_tending(int(p.uid)))
	var at: Vector2i = Sim.tile_of(from) if not from.is_empty() else (Sim.tile_of(game.sim.by_uid(_uid)) if not game.sim.by_uid(_uid).is_empty() else game.walker.tile)
	var out := []
	while not left.is_empty():
		var next: Dictionary = left.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return b if (Sim.tile_of(b) - at).length_squared() < (Sim.tile_of(a) - at).length_squared() else a)
		left.erase(next)
		out.append(next)
		at = Sim.tile_of(next)
	return out


## They are done one after another, as if each had been touched. A touch anywhere else ends it.
func tend_rest() -> void:
	_tend_all(rest())


func _tend_all(plants: Array) -> void:
	for plant: Dictionary in plants:
		game.home.pop(int(plant.uid), 0.06, false)
		game.chores.tend(plant, "pick" if game.sim.has_gift(plant, game.clock.now()) else "water")
	_tended = {}
	_by_hand = -1  # All of them were asked for, the one touched first too, even if it hasn't been picked yet.
	_gone = game.hands.warmed
	game.sim.mark_seen("tended_rest")
	game.sound.effect("tap", 1.2, 0.5)
	game.buzz(0.3)


# --- Colour -------------------------------------------------------------------------------------------------------


## Gives a thing the colour of a flower, or its own again for "".
func paint(thing: Dictionary, dye: String) -> void:
	if FurnitureModels.dye_of(thing) == dye:
		game.home.pop(int(thing.uid), 0.05)
		return
	_new = {"uid": int(thing.uid), "how": "paint", "skin": thing.get("skin")}
	_undo_of = -1
	_colour(thing, dye if dye != "" else null)


func _colour(thing: Dictionary, skin: Variant) -> void:
	thing.skin = skin
	game.sim.dirty = true
	game.home.refresh()
	game.hands.puff(game.home.things[int(thing.uid)].global_position, 0.35)
	game.sound.effect("water", 1.5, 0.45)
	game.buzz(0.2)


## A picked flower was let go over something. It gives its colour and is kept, because a colour once known is free.
func dye_at(dye: String, points: Array) -> bool:
	var plant := Tea.plant_of(dye)
	if game.mode != game.Mode.HOME or plant != Wardrobe.OWN and not Wardrobe.dyes().has(plant):
		return false
	for at: Vector2 in points:
		var thing: Dictionary = game.hands.thing_at(at)
		if can_colour(thing) and not game.chores.has(int(thing.uid)):
			Colours.learn(game.sim, plant)
			paint(thing, plant if plant != Wardrobe.OWN else "")
			return true
	return false


# --- Size ---------------------------------------------------------------------------------------------------------


## Makes a thing another of the sizes it comes in, where it stands, or says why not.
func resize(thing: Dictionary, id: String) -> void:
	if thing.id == id:
		game.home.pop(int(thing.uid), 0.05)
		return
	var short := Sizes.short(game.sim, thing.id, id)
	if not short.is_empty() or Sizes.place(game.sim, thing, id) == null:
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(game.words.home.size_needs % Satchel.list(short) if not short.is_empty() else game.words.home.size_room, 4.0)
		return
	var was := Sizes.change(game.sim, thing, id)
	_new = {}
	_undo_of = -1
	_resized(thing)
	if not was.off.is_empty():
		game.hud.say(game.words.home.line_smaller if was.off[0].kind == "garment" else game.words.home.shelf_smaller, 5.0)
		game.hud.bump()
	changed(thing, func() -> void:
		if Sizes.undo(game.sim, thing, was):
			_resized(thing)
		else:
			game.hud.say(game.words.hints.undo_not, 4.0))
	_fill()


func _resized(thing: Dictionary) -> void:
	stop_laying()
	game.home.refresh()
	game.home.pop(int(thing.uid), 0.12)
	game.hands.thud(thing.id, 0.8)
	game.hands.puff(game.home.things[int(thing.uid)].global_position, 0.5)
	if not game.can_stand_at_home(game.walker.tile):
		game.chores.step_aside(game.free_tile_near(game.walker.tile))


# --- One more -----------------------------------------------------------------------------------------------------


## Another of these is in the hand: one that looks the same if there is one, then any, then a new one.
func _one_more(thing: Dictionary) -> bool:
	if thing.is_empty() or not can_more(thing.id, thing):
		return false
	game.sim.pick_stored(Sim.look_key(thing))
	var id := Land.more(thing.id)
	return game.hands.take_out("stored" if game.sim.stored_count(id) > 0 else "made", id, thing)


## Something has been taken out of the satchel with its button, so there is no finger to carry it: it goes on free ground near
## the player, where it can be seen. From there it is held and moved like anything else, or put back. A plant goes into the pot
## or bed that was touched for it (`into`, a uid), if there is still room.
func put_near(into := -1) -> void:
	if not game.hands.busy():
		return
	var at_aim: Variant = game.holding.aim
	if game.holding.take_there():
		return
	game.holding.aim = null
	var job: Dictionary = game.hands.carrying
	var from: Vector3 = game.person.position if at_aim == null else game.home.tile_middle(at_aim)
	var own: Vector2i = game.walker.tile
	var screen: Vector2 = game.view.get_viewport().get_visible_rect().size
	var open := Rect2(Vector2(36, 120), screen - Vector2(72, 300))
	if game.hud.cloth.open:  # More of the same is planted from there, so it goes where it can be seen over the tray.
		open.end.y = minf(open.end.y, screen.y - game.hud.cloth.low() - game.hud._safe.y - 30.0)
	var least := INF
	var pot: Dictionary = game.sim.by_uid(into) if job.plant else {}
	if not pot.is_empty() and game.furniture.sets.hung.is_too_tall(job.id, pot):
		game.hands.lay_down()
		return
	var soil: Array = [] if pot.is_empty() else game.sim.cells(pot.id, Sim.tile_of(pot), int(pot.turn))
	for one: Array in job.get("rims", job.fits.map(func(t: Vector2i) -> Array: return [t, job.turn])):
		var middle: Vector3 = game.hands.rim_at(one[0], one[1]) if job.has("rims") else game.home.thing_middle(job.id, one[0], job.turn, job.plant)
		var gap := middle - from
		var far := Vector2(gap.x, gap.z).length() + absf(gap.y) * 3.0
		var at: Vector3 = game.home.to_global(middle)
		if game.view.is_position_behind(at) or not open.has_point(game.view.unproject_position(at)):
			far += 30.0
		if not job.has("rims"):
			if game.space.cost(job, one[0]) > 0.0:  # Nothing makes way while there is free ground.
				far += 100.0
			if own in game.hands._would_cover(job, [], one[0]):  # Nor does the player.
				far += 10.0
			if one[0] in soil:
				far -= 1000.0
			if job.plant and one[0] == game.satchel.next_bed(job.id):  # On in the same row.
				far -= 500.0
		if far < least:
			least = far
			job.tile = one[0]
			job.turn = one[1]
	var found: bool = job.tile != null
	game.hands.let_go()
	if found and at_aim != null:
		game.hud.say(game.words.hints.hold_beside, 4.0)
	if found and ready() and not job.get("fresh", false) and not game.sim.seen("placed_2"):
		game.sim.mark_seen("placed_2" if game.sim.seen("placed_1") else "placed_1")
		game.hud.say(game.words.hints.hold_to_move, 4.5)
	elif found and ready() and not job.get("fresh", false) and not game.sim.seen("held_ground") and not game.sim.seen("told_ground"):  # Nobody can see that. By now they have gone the long way a few times.
		game.sim.mark_seen("told_ground")
		game.nipper.sometime(game.words.nipper.hold_ground)


## A tap needs nowhere to carry it to: it goes on the nearest free ground, in line with the first if it can.
func _put_beside(thing: Dictionary) -> void:
	if not game.hands.busy():
		return
	var job: Dictionary = game.hands.carrying
	var from: Vector3 = game.home.rest_of(thing).origin
	var least := INF
	if Hanging.is_on_wall(game.sim, thing) and game.on_walls.put_beside(job, from):
		game.hands.let_go()
		return
	if job.has("rims"):  # The nearest free line, and rather the next along the same one.
		var line: Transform3D = game.home.rest_of(thing)
		for one: Array in job.rims:
			var gap: float = game.hands.rim_at(one[0], one[1]).distance_to(line * Vector3(0, 0, -0.5)) + 0.1 * float(int(one[1]) % 2 != int(thing.turn) % 2)
			if gap < least:
				least = gap
				job.tile = one[0]
				job.turn = one[1]
		game.hands.let_go()
		return
	for tile: Vector2i in job.fits:
		var gap: Vector3 = game.home.thing_middle(thing.id, tile, job.turn, false) - from
		var far := Vector2(gap.x, gap.z).length() + absf(gap.y) * 3.0 - (0.1 if absf(gap.z if int(thing.turn) % 2 == 0 else gap.x) < 0.1 else 0.0) - 0.01 * signf(gap.x + gap.z)
		if game.space.cost(job, tile) > 0.0:  # Nothing makes way while there is free ground.
			far += 100.0
		if far < least:
			least = far
			job.tile = tile
	game.hands.let_go()


# --- Put it back --------------------------------------------------------------------------------------------------


## Things have just been moved, the one in the hand first. `before` is where they were.
func moved(before: Array) -> void:
	stop_laying()
	something_new()
	_new = {}
	var first: Dictionary = game.sim.by_uid(before[0].uid)
	_undo = before
	_undo_of = int(before[0].uid)
	if Sim.tile_of(first) == before[0].tile and int(first.get("turn", 0)) == before[0].turn and first.id == before[0].id:
		_undo_of = -1


func put_back() -> void:
	if _is_picked(_uid):
		_unpick()
		return
	if _is_changed(_uid):
		var back: Callable = _changed.back
		_changed = {}
		back.call()
		return
	var new := _new if _is_new(_uid) else {}
	_new = {}
	if new.get("how") == "paint":
		_colour(game.sim.by_uid(_uid), new.skin)
		return
	if game.space.can_undo(_uid):
		var id: String = game.sim.by_uid(_uid).get("id", "")
		game.space.undo()
		if new.get("how") == "made" and id != "":
			game.sim.unmake(id)
		return
	if not new.is_empty():
		_take_up(new)
		return
	if _undo_of != _uid:  # The second of two quick touches. What was moved some time ago stays where it is.
		return
	var sim: Sim = game.sim
	var moves := _way_back()
	var things := moves.map(func(m: Dictionary) -> Dictionary: return m.thing)
	_undo_of = -1
	var was := {}
	for uid: int in game.home.things:
		was[uid] = game.home.things[uid].position
	var done := false
	if things.all(func(t: Dictionary) -> bool: return not t.is_empty()):
		if _undo[0].has("swap") and things[0].has("stage"):
			done = Groups.plants_fit(sim, moves)
			if done:
				Groups.move(sim, moves)
		elif _goes_alone(things):
			done = sim.move_thing(things[0], moves[0].tile, moves[0].turn)
		elif Groups.fits(sim, Groups.in_the_way(sim, things), moves):
			Groups.move(sim, moves)
			done = true
	if not done:
		game.home.pop(_uid, 0.05)
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(game.words.hints.undo_not, 4.0)
		return
	game.home.refresh()
	game.sound.effect("pick", 0.9, 0.7)
	for uid: int in was:
		if game.home.things.has(uid) and was[uid].distance_to(game.home.things[uid].position) > 0.01:
			_hop(uid, was[uid])
	if not game.can_stand_at_home(game.walker.tile):
		game.chores.step_aside(game.free_tile_near(game.walker.tile))


## Where each of what was moved goes for Undo.
func _way_back() -> Array:
	return _undo.map(func(u: Dictionary) -> Dictionary:
		var thing: Dictionary = game.sim.by_uid(u.uid)
		return {"thing": thing, "tile": u.tile, "turn": u.turn, "id": u.get("id", thing.get("id", ""))})


func _goes_alone(things: Array) -> bool:
	return things.size() == 1 and (things[0].has("stage") or game.content.layer_of(things[0].id) in [Content.LAND, Content.RIM])


## Whether what was moved would still fit where it was.
func _can_go_back() -> bool:
	var moves := _way_back()
	var things := moves.map(func(m: Dictionary) -> Dictionary: return m.thing)
	if things.is_empty() or things.any(func(t: Dictionary) -> bool: return t.is_empty()):
		return false
	if _undo[0].has("swap") and things[0].has("stage"):
		return Groups.plants_fit(game.sim, moves)
	if not _goes_alone(things):
		return Groups.fits(game.sim, Groups.in_the_way(game.sim, things), moves)
	return game.sim.can_plant(moves[0].tile, int(things[0].uid), things[0].id) if things[0].has("stage") else game.sim.can_place(things[0].id, moves[0].tile, moves[0].turn, int(things[0].uid))


## A touch has put something else in place of what a thing showed. For as long as the tokens stay, `back` brings that back.
func changed(thing: Dictionary, back: Callable) -> void:
	game.hands.keep_warm(int(thing.uid))
	_changed = {"uid": int(thing.uid), "back": back, "warmed": game.hands.warmed}


func _is_changed(uid: int) -> bool:
	return not _changed.is_empty() and _changed.uid == uid and _changed.warmed == game.hands.warmed


func _is_new(uid: int) -> bool:
	return _new.get("uid", -1) == uid and not game.sim.by_uid(uid).is_empty()


## What has just come out of the satchel goes back in as what it was: a thing, or the materials it was made of.
func _take_up(new: Dictionary) -> void:
	var sim: Sim = game.sim
	var thing: Dictionary = sim.by_uid(int(new.uid))
	stop_laying()
	game.chores.finish_now(int(new.uid))
	game.hands.puff(game.home.things[int(new.uid)].global_position, 0.6)
	game.furniture.put_away(thing)
	sim.put_away(thing)
	if new.fresh:  # Still to be put together, the next time.
		sim.state.bag.stored_items[-1].fresh = true
	if new.how == "made":
		sim.unmake(thing.id)
	game.home.refresh()
	game.hud.bump()
	game.sound.effect("pick", 0.9, 0.7)


func _hop(uid: int, from: Vector3) -> void:
	var node: Node3D = game.home.things[uid]
	var to := node.position
	game.home.falling[uid] = true
	node.position = from
	var t: Tween = game.home.move(uid)
	t.tween_method(func(k: float) -> void: node.position = from.lerp(to, k) + Vector3(0, 0.7 * sin(k * PI), 0), 0.0, 1.0, 0.3)
	t.tween_callback(func() -> void:
		game.home.falling.erase(uid)
		var thing: Dictionary = game.sim.by_uid(uid)
		if not thing.has("stage") and not thing.is_empty():
			game.hands.thud(thing.id, 0.7)
		game.hands.puff(game.home.to_global(to), 0.5))


# --- Laying a row -------------------------------------------------------------------------------------------------


## Something out of the satchel has been set down. If it belongs in a row, the next one is offered.
func set_down(thing: Dictionary, how := "stored", fresh := false) -> void:
	_undo_of = -1
	_new = {}
	something_new()
	if game.content.layer_of(thing.id) != Content.LAND and not Sites.is_site(thing.id) and thing.id not in [Friends.PARCEL, Bond.SHELL]:
		_new = {"uid": int(thing.uid), "how": how, "fresh": fresh}
	var way := _way
	var count: int = lay.get("count", 0) + 1 if way != Vector2i.ZERO else 0
	_way = Vector2i.ZERO
	stop_laying()
	if ready() and Groups.joins(game.content, thing.id):
		_look_ahead(thing, count, way)


func stop_laying() -> void:
	if is_instance_valid(lay.get("node")):
		lay.node.queue_free()
	lay = {}


## Finds where the next would go: on from the piece before, or along the piece itself, whichever side has more room.
func _look_ahead(thing: Dictionary, count: int, way: Vector2i) -> void:
	stop_laying()
	if not can_more(thing.id, thing):
		return
	var id := Land.more(thing.id)
	var land: bool = game.content.layer_of(id) == Content.LAND
	var tile := Sim.tile_of(thing)
	var turn := int(thing.turn)
	var size: Vector2i = game.content.size_of(thing.id, turn)
	var free := func(to: Vector2i) -> int:
		var n := 0
		while n < 6 and game.sim.can_place(id, tile + to * size * (n + 1), turn):
			n += 1
		return n
	if land and free.call(way) == 0:  # On round the corner.
		way = Vector2i.ZERO
	if way == Vector2i.ZERO:
		var most := 0
		for to: Vector2i in WAYS:
			var ground: bool = game.content.is_ground(thing.id)
			if not ground and not land and (to.x != 0) != (turn % 2 == 0):  # A fence goes on at its ends, not at its side.
				continue
			var room: int = free.call(to)
			if room > 0 and _is_same(tile - to * size, thing):
				room += 10
			if room > most:
				most = room
				way = to
		if most == 0:
			return
	elif free.call(way) == 0:
		return
	lay = {"id": id, "tile": tile + way * size, "turn": turn, "way": way, "after": int(thing.uid), "count": count, "left": LAID, "wait": 0.3, "node": null}


## Which way a row of seeds goes on from the one just planted: as it began while there is room, or else where there is most.
## ZERO without any room.
func row_on(plant: Dictionary, way: Vector2i) -> Vector2i:
	var tile := Sim.tile_of(plant)
	if way != Vector2i.ZERO and _takes_seed(plant.id, tile + way, tile):
		return way
	var most := 0
	way = Vector2i.ZERO
	for to: Vector2i in WAYS:
		var n := 0
		while n < 6 and _takes_seed(plant.id, tile + to * (n + 1), tile):
			n += 1
		if n > most:
			most = n
			way = to
	return way


func _takes_seed(id: String, tile: Vector2i, beside: Vector2i) -> bool:
	return game.sim.can_plant(tile, -1, id) and game.sim.terrace_of(tile) == game.sim.terrace_of(beside)


func _can_lay() -> bool:
	return can_more(lay.id, game.sim.by_uid(lay.after)) and game.sim.can_place(lay.id, lay.tile, lay.turn)


func _lay_height() -> float:
	return ObjectModels.height(lay.id)


func _is_same(tile: Vector2i, thing: Dictionary) -> bool:
	return game.sim.item_at(tile, game.content.is_ground(thing.id)).get("id", "") == thing.id


func _step_lay(dt: float) -> void:
	if lay.is_empty():
		return
	lay.left -= dt
	lay.wait -= dt
	if lay.left <= 0.0 or not _is_calm() or not _can_lay():
		stop_laying()
		return
	if lay.node == null:
		if lay.wait > 0.0:
			return
		var before: Dictionary = game.sim.by_uid(lay.after)
		if before.is_empty():
			stop_laying()
			return
		lay.node = Node3D.new()
		game.home.add_child(lay.node)
		var mesh: Mesh = ObjectModels.whole(lay.id, FurnitureModels.dye_of(before))
		var part: MeshInstance3D = game.look.put_mesh(mesh, lay.node, Vector3.ZERO, false)
		part.set_instance_shader_parameter("ghost", 1.0)
		lay.node.position = game.home.thing_middle(lay.id, lay.tile, lay.turn, false)
		lay.low = game.home.tile_middle(lay.tile).y
		lay.node.rotation.y = -lay.turn * PI * 0.5
		lay.age = 0.0
	if not is_instance_valid(lay.node):
		lay = {}
		return
	lay.age += dt
	var grow := minf(1.0, minf(lay.age * 5.0, lay.left * 4.0))
	lay.node.scale = Vector3.ONE * maxf(0.02, grow * (0.90 + 0.04 * sin(lay.age * 3.5)))
	lay.node.position.y = lay.low + 0.07 + 0.04 * sin(lay.age * 3.5)


func _shows_next() -> bool:
	return is_instance_valid(lay.get("node")) and lay.get("age", 0.0) > 0.0


func _is_on_ghost(at: Vector2) -> bool:
	if not is_instance_valid(lay.get("node")) or not _is_calm():
		return false
	var thing: Dictionary = game.hands.thing_at(at)
	var tile: Variant = game.home.tile_under(game.view.project_ray_origin(at), game.view.project_ray_normal(at))
	var gap: float = game.screen_gap(lay.node.global_transform * Vector3(0, _lay_height() * 0.5, 0), at)
	if gap < 28.0 and gap < game.hands.gap_to_thing:
		return true
	return tile != null and tile in game.sim.cells(lay.id, lay.tile, lay.turn) and (thing.is_empty() or game.hands.gap_to_thing > 16.0)


func _lay_next() -> void:
	var before: Dictionary = game.sim.by_uid(lay.after)
	var tile: Vector2i = lay.tile
	_way = lay.way
	if before.is_empty() or not _one_more(before):
		_way = Vector2i.ZERO
		stop_laying()
		return
	game.hands.carrying.tile = tile
	game.hands.let_go()
	_way = Vector2i.ZERO


# --- Drawing ------------------------------------------------------------------------------------------------------


func _draw() -> void:
	var r := radius()
	var thing: Dictionary = game.sim.by_uid(_uid)
	if _shows_next():  # A bead over the pale one, which is often behind whoever is at work.
		var over: Vector3 = lay.node.global_position + Vector3(0, _lay_height() * 0.5 + 0.1, 0)
		if not game.view.is_position_behind(over):
			_layer.draw_set_transform(game.view.unproject_position(over), 0.0, Vector2.ONE * lay.node.scale.x * 1.25 * _scale())
			_plus(Vector2.ZERO, 1.0)
	for old in _leaving:
		for i in old.tokens.size():
			_draw_token(old.tokens[i], old.thing, old.tokens[i].says if old.named else "", old.out, old.r)
	if not thing.is_empty() or _uid in [AWAY, BESIDE]:
		for token in tokens:
			_draw_token(token, thing, token.says if _named() else "", _out, r)
	_layer.draw_set_transform(Vector2.ZERO)


func _draw_token(token: Dictionary, thing: Dictionary, says: String, out: float, r: float) -> void:
	if token.at == Vector2.INF:
		return
	var k := clampf(token.age * 5.0, 0.0, 1.0)
	var pop: float = (1.0 if game.view.still else 1.0 + 2.7 * pow(k - 1.0, 3.0) + 1.7 * pow(k - 1.0, 2.0)) * (0.7 + 0.3 * out) * (1.0 - 0.12 * token.press)
	if pop <= 0.02:
		return
	var clear := smoothstep(0.0, 1.0, out) * (0.5 if token.faint else 1.0) * (k if game.view.still else 1.0)
	_layer.draw_set_transform(token.at, 0.0, Vector2.ONE * pop * r / 25.0)
	if token.kind == "dab":
		var own: bool = token.id == FurnitureModels.dye_of(thing)
		var flower: Texture2D = game.hud.thumbs.get("gift:" + token.id)
		if flower:  # The flower it comes from, on its colour: two colours can look the same to somebody.
			_disc(Color(Wardrobe.dyes()[token.id]), clear, 3.0 if own else 0.0)
			_blob(Vector2(0, -0.5), 14.0, Color(Pottery.behind_flower(token.id), clear))
			_layer.draw_texture_rect(flower, Rect2(-15.0, -16.0, 30.0, 30.0), false, Color(1, 1, 1, clear))
			return
		_disc(Color("e7c98c") if own else Color("f7ecd2"), clear, 3.0 if own else 0.0)
		_dab(token.id, ObjectModels.paint(thing.id) if token.id == "" else Color(Wardrobe.dyes()[token.id]), clear)
		return
	_disc(GLAZE[token.kind], clear)
	if token.kind == "another":
		_more(thing, clear, token.faint)
	elif token.kind == "one":
		_shape(token.id, thing.id == token.id, clear)
	elif token.get("picture"):
		_layer.draw_texture_rect(token.picture, Rect2(-18, -19, 36, 36), false, Color(1, 1, 1, clear))
	else:
		_picture(token.kind, clear)
	if says != "":
		_word(token.at + Vector2(0, r), says, 15, clear)


## Words with their middle at a point and the top of them just under it.
func _word(at: Vector2, says: String, size: int, clear: float) -> void:
	var points := Paper.pt(size)
	var wide := _bold.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	_layer.draw_set_transform(at + Vector2(-wide * 0.5, points * 0.95))
	_layer.draw_string_outline(_bold, Vector2.ZERO, says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 6, Color(Hud.NIGHT, 0.75 * clear))
	_layer.draw_string(_bold, Vector2.ZERO, says, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(Hud.CREAM, clear))


## The same buttons on somebody else's layer, while that is being drawn (play/wild.gd): tokens as {kind, says, at, press},
## and words as [middle of their top, what, size].
func draw_for(layer: Control, buttons: Array, words: Array, clear: float) -> void:
	var own := _layer
	_layer = layer
	for token: Dictionary in buttons:
		_layer.draw_set_transform(token.at, 0.0, Vector2.ONE * (0.7 + 0.3 * clear) * (1.0 - 0.12 * token.press) * SIZE * _scale() / 25.0)
		_disc(GLAZE[token.kind], clear)
		_picture(token.kind, clear)
		_word(token.at + Vector2(0, SIZE * _scale()), token.says, 15, clear)
	for word: Array in words:
		_word(word[0], word[1], word[2], clear)
	_layer.draw_set_transform(Vector2.ZERO)
	_layer = own


## What is painted on a token. The same picture for the same thing to do, wherever it is.
func _picture(kind: String, clear: float) -> void:
	match kind:
		"turn": _arrow(clear)
		"back", "make", "undo_lay": _back(clear)
		"pattern", "other_way": _tiles(clear, kind == "other_way")
		"keep": _tick(clear)
		"dig", "rake", "spread": _spade(clear)
		"take": _up(clear)
		"wash", "strip", "bath_salt": _suds(clear)
		"cover", "uncover": _folded(clear)
		"size": _boxes(clear)
		"stow", "down", "unload": _into(clear)
		"throw": _bin(clear)
		"present": Glyphs.mark(_layer, "gift", Vector2.ZERO, 12.0, Color(Hud.CREAM, clear), Color(GLAZE.present, clear))
		"apart": _out_of_each_other(clear)
		"mate": _two_posts(clear)
		"put": _stool(clear)
		"wear": _shirt(Vector2.ZERO, 1.0, clear)
		"gather":
			for one: Array in [[Vector2(-7, -5), 0.62], [Vector2(7, 4), 0.62]]:
				_shirt(one[0], one[1], clear)
		"return": _heart(clear)
		"wave": _hand(clear)
		"door", "fill": _doorway(clear, kind == "door")
		"rest", "flow": _drops(clear)
		"colour": _flowers(clear)
		"clear": _sickle(clear)
		"grow", "cut", "plant", "sow", "feed", "replant": _sprout(clear)
		"dig_row":
			for x: float in [-10.0, 10.0]:
				Glyphs.dot(_layer, Vector2(x, 11), 3.4, Color(Color("5b3d2a"), clear))
			_spade(clear)
		"sow_row":
			for x: float in [-9.0, 0.0, 9.0]:
				_small_sprout(Vector2(x, 7), clear)
		"food": _leaf_in_bowl(clear)
		"look", "closer": _eye(clear)
		"ground": _squares(clear)
		"photo": _camera(clear)
		"about": _book(clear)
		"dress", "clothes": _shirt(Vector2.ZERO, 1.0, clear)
		"looks": _face(clear)
		"pick": _bloom(Vector2(0, -4), 1.0, clear)
		"all":
			for one: Array in [[Vector2(-8, -1), 0.66], [Vector2(8, -1), 0.66], [Vector2(0, -7), 0.72]]:
				_bloom(one[0], one[1], clear)
		"move": _hop_over(clear)
		"stay": _cross(clear)
		"eat", "drink": _bowl(clear)
		"tea", "blend": _teapot(clear)
		"sea": _waves(clear)
		"soap", "bath_soap": _bar(clear)
		"add", "lay": _plus(Vector2.ZERO, clear)
		"mend", "build", "craft": _hammer(clear)
		"uses": _asks(clear)
		"flowers": _potful(clear)
		"ask": _plus(Vector2.ZERO, clear)
		"bye": _bloom(Vector2(0, -4), 1.0, clear)
		"belt": _loop(clear)
		"home":
			Glyphs.mark(_layer, "home", Vector2(0, 1.2), 12.0, Color(0.04, 0.14, 0.18, 0.45 * clear), Color.TRANSPARENT)
			Glyphs.mark(_layer, "home", Vector2.ZERO, 12.0, Color(Hud.CREAM, clear), Color(GLAZE.home, clear))
		"map":
			Glyphs.mark(_layer, "map", Vector2(0, 1.2), 12.0, Color(0.04, 0.14, 0.18, 0.45 * clear), Color.TRANSPARENT)
			Glyphs.mark(_layer, "map", Vector2.ZERO, 12.0, Color(Hud.CREAM, clear), Color(GLAZE.map, clear))
		"tune", "this_tune":
			Glyphs.mark(_layer, "music", Vector2(0, 1.2), 12.0, Color(0.04, 0.14, 0.18, 0.45 * clear), Color.TRANSPARENT)
			Glyphs.mark(_layer, "music", Vector2.ZERO, 12.0, Color(Hud.CREAM, clear), Color.TRANSPARENT)


## Four tiles, two of them standing on their points, and the other two if they change places.
func _tiles(clear: float, other: bool) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		for i in 4:
			var at: Vector2 = Vector2(i % 2 - 0.5, i / 2 - 0.5) * 13.6 + pass_[0]
			if (i in [0, 3]) == other:
				_layer.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6.4), at + Vector2(6.4, 0), at + Vector2(0, 6.4), at + Vector2(-6.4, 0)]), pass_[1])
			else:
				_layer.draw_rect(Rect2(at - Vector2(5.4, 5.4), Vector2(10.8, 10.8)), pass_[1])


## Two squares of ground, one of them lifted.
func _squares(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		for at: Vector2 in [Vector2(0, 6), Vector2(0, -4)]:
			var ring := PackedVector2Array([at + Vector2(0, -6.5) + pass_[0], at + Vector2(12, 0) + pass_[0], at + Vector2(0, 6.5) + pass_[0], at + Vector2(-12, 0) + pass_[0]])
			if at.y < 0.0:
				_layer.draw_colored_polygon(ring, pass_[1])
			else:
				ring.append(ring[0])
				_layer.draw_polyline(ring, pass_[1], 2.6, true)


## An open eye.
func _eye(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		var lids := PackedVector2Array()
		for way: float in [-1.0, 1.0]:
			for i in 13:
				var a := PI * i / 12.0
				lids.append(Vector2(-cos(a) * 12.0 * -way, sin(a) * 7.6 * way) + pass_[0])
		lids.append(lids[0])
		_layer.draw_polyline(lids, pass_[1], 2.6, true)
		_layer.draw_circle(pass_[0], 3.8, pass_[1])


## A leaf in a bowl, for whoever eats those.
func _leaf_in_bowl(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		var half := PackedVector2Array()
		for i in 15:
			var a := PI * i / 14.0
			half.append(Vector2(cos(a) * 11.5, 3.0 + sin(a) * 8.5) + pass_[0])
		_layer.draw_colored_polygon(half, pass_[1])
		for way: float in [-1.0, 1.0]:
			var leaf := PackedVector2Array()
			for i in 9:
				var k := i / 8.0
				leaf.append(Vector2(way * 9.0 * k, 0.5 - 8.0 * k - 4.4 * sin(k * PI)) + pass_[0])
			for i in range(7, 0, -1):
				var k := i / 8.0
				leaf.append(Vector2(way * 9.0 * k, 0.5 - 8.0 * k + 3.0 * sin(k * PI)) + pass_[0])
			_layer.draw_colored_polygon(leaf, pass_[1])


func _tick(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		_layer.draw_polyline(PackedVector2Array([Vector2(-9, 0.5) + pass_[0], Vector2(-2.5, 7) + pass_[0], Vector2(9.5, -7) + pass_[0]]), pass_[1], 4.4, true)


## Something to sit on, standing on the ground.
func _stool(clear: float) -> void:
	var ink := Color(Hud.CREAM, clear)
	_layer.draw_line(Vector2(-9, -4), Vector2(9, -4), ink, 4.5, true)
	for x: float in [-6.0, 6.0]:
		_layer.draw_line(Vector2(x, -3), Vector2(x * 1.2, 7), ink, 3.0, true)
	_layer.draw_line(Vector2(-13, 10), Vector2(13, 10), Color(ink, clear * 0.6), 2.0, true)


## A question mark, as beside a name in the guide.
func _asks(clear: float) -> void:
	var points := 27
	var wide := _bold.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	_layer.draw_string(_bold, Vector2(-wide * 0.5, 9.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(Hud.CREAM, clear))


## A heart, for something that goes back to somebody.
func _heart(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		var round_it := PackedVector2Array()
		for i in 28:
			var a := i * TAU / 28.0
			round_it.append(Vector2(0.66 * 16.0 * pow(sin(a), 3.0), -0.66 * (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) + pass_[0])
		_layer.draw_colored_polygon(round_it, pass_[1])


## A hand held up.
func _hand(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		_layer.draw_circle(pass_[0] + Vector2(0, 4.5), 5.6, pass_[1], true, -1.0, true)
		for finger: Array in [[Vector2(-4, 2), Vector2(-5.6, -6)], [Vector2(-1.4, 0), Vector2(-1.9, -9)], [Vector2(1.4, 0), Vector2(1.9, -8.6)], [Vector2(4, 2), Vector2(5.2, -5.6)], [Vector2(4, 6), Vector2(9, 1.6)]]:
			_layer.draw_line(finger[0] + pass_[0], finger[1] + pass_[0], pass_[1], 2.6, true)
			_layer.draw_circle(finger[1] + pass_[0], 1.3, pass_[1], true, -1.0, true)


## A flower on its stalk.
func _bloom(at: Vector2, big: float, clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		var middle: Vector2 = at + pass_[0]
		_layer.draw_line(middle, middle + Vector2(1.5, 16.0) * big, pass_[1], 3.0 * big, true)
		_layer.draw_line(middle + Vector2(1.0, 11.0) * big, middle + Vector2(7.0, 7.0) * big, pass_[1], 3.0 * big, true)
		for i in 5:
			var a := i * TAU / 5.0 - PI * 0.5
			Glyphs.dot(_layer, middle + Vector2(cos(a), sin(a)) * 5.6 * big, 4.0 * big, pass_[1])
	Glyphs.dot(_layer, at, 3.0 * big, Color(Color("e0a03a"), clear))


## Three flowers in a pot.
func _potful(clear: float) -> void:
	for one: Array in [[Vector2(-8, -6), 0.62], [Vector2(8, -6), 0.62], [Vector2(0, -10), 0.70]]:
		_bloom(one[0], one[1], clear)
	for off: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		_layer.draw_colored_polygon(PackedVector2Array([Vector2(-7, 3), Vector2(7, 3), Vector2(10, 8), Vector2(6, 15), Vector2(-6, 15), Vector2(-10, 8)].map(func(p: Vector2) -> Vector2: return p + off[0])), off[1])


## From one place over to another.
func _hop_over(clear: float) -> void:
	var line := PackedVector2Array()
	for i in 15:
		var a := lerpf(PI, TAU, i / 14.0)
		line.append(Vector2(cos(a) * 9.5, 4.0 + sin(a) * 12.0))
	_stroke(line, line[-1], Vector2.DOWN, clear)
	Glyphs.dot(_layer, Vector2(-9.5, 7.0), 3.6, Color(Hud.CREAM, clear))


func _cross(clear: float) -> void:
	for way: Vector2 in [Vector2(7, 7), Vector2(7, -7)]:
		_layer.draw_line(-way + Vector2(0, 1.2), way + Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear), 4.2, true)
	for way: Vector2 in [Vector2(7, 7), Vector2(7, -7)]:
		_layer.draw_line(-way, way, Color(Hud.CREAM, clear), 4.2, true)


## A bowl, and steam over it.
func _bowl(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		var half := PackedVector2Array()
		for i in 15:
			var a := PI * i / 14.0
			half.append(Vector2(cos(a) * 11.5, 1.0 + sin(a) * 10.0) + pass_[0])
		_layer.draw_colored_polygon(half, pass_[1])
		for x: float in [-4.5, 0.5, 5.5]:
			_layer.draw_polyline(PackedVector2Array([Vector2(x, -3), Vector2(x - 1.6, -6), Vector2(x + 1.6, -9), Vector2(x, -12)].map(func(p: Vector2) -> Vector2: return p + pass_[0])), pass_[1], 2.4, true)


## A round pot with a spout on one side and a handle on the other.
func _teapot(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		Glyphs.dot(_layer, Vector2(-0.5, 3) + pass_[0], 8.0, pass_[1])
		Glyphs.dot(_layer, Vector2(-0.5, -7) + pass_[0], 1.9, pass_[1])
		_layer.draw_polyline(PackedVector2Array([Vector2(5, 5) + pass_[0], Vector2(9.5, 1) + pass_[0], Vector2(12.5, -4) + pass_[0]]), pass_[1], 3.4, true)
		_layer.draw_arc(Vector2(-8, 2) + pass_[0], 5.0, PI * 0.5, PI * 1.5, 12, pass_[1], 2.4, true)


func _hammer(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		_layer.draw_line(Vector2(-8, 11) + pass_[0], Vector2(3, -4) + pass_[0], pass_[1], 3.8, true)
		_layer.draw_line(Vector2(-4, -10) + pass_[0], Vector2(10, 0) + pass_[0], pass_[1], 7.6, true)


## A thumb-pressed disc of glazed clay, 25 points from middle to rim, not quite round.
func _disc(glaze: Color, clear: float, rim := 0.0) -> void:
	Glyphs.dot(_layer, Vector2(0, 3.5), 26.0, Color(0.02, 0.06, 0.10, 0.30 * clear))
	_blob(Vector2(0, 1.5), 25.0 + rim, Color(Color("b98a5c"), clear))
	_blob(Vector2.ZERO, 24.5 + rim, Color(Color("fff4dc") if rim == 0.0 else Color("1f4a55"), clear))
	_blob(Vector2(0, 0.5), 21.5, Color(glaze.darkened(0.22), clear))
	_blob(Vector2(0, -1.0), 20.0, Color(glaze, clear))
	_layer.draw_arc(Vector2(0, -0.5), 17.0, PI * 1.08, PI * 1.42, 10, Color(1, 1, 1, 0.55 * clear), 2.6, true)


func _blob(at: Vector2, r: float, color: Color) -> void:
	var edge := PackedVector2Array()
	for i in 36:
		var a := i * TAU / 36.0
		edge.append(at + Vector2(cos(a), sin(a)) * r * (1.0 + 0.012 * sin(a * 3.0 + 0.7) + 0.008 * sin(a * 5.0)))
	_layer.draw_colored_polygon(edge, color)
	edge.append(edge[0])
	_layer.draw_polyline(edge, color, 1.0, true)


func _stroke(points: PackedVector2Array, head: Vector2, way: Vector2, clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		var moved_by: Vector2 = pass_[0]
		var line := PackedVector2Array()
		for p in points:
			line.append(p + moved_by)
		_layer.draw_polyline(line, pass_[1], 4.2, true)
		Glyphs.dot(_layer, line[0], 2.1, pass_[1])
		var side := way.orthogonal() * 6.8
		_layer.draw_colored_polygon(PackedVector2Array([head + moved_by + way * 7.5, head + moved_by + side, head + moved_by - side]), pass_[1])


func _arrow(clear: float) -> void:
	var line := PackedVector2Array()
	for i in 25:
		var a := lerpf(-0.15 * PI, 1.35 * PI, i / 24.0)
		line.append(Vector2(cos(a), sin(a)) * 10.0)
	var end := 1.35 * PI
	_stroke(line, line[-1], Vector2(-sin(end), cos(end)), clear)


func _back(clear: float) -> void:
	var line := PackedVector2Array([Vector2(-5, 9)])
	for i in 15:
		var a := lerpf(PI * 0.5, -PI * 0.5, i / 14.0)
		line.append(Vector2(4.0 + cos(a) * 7.0, 2.0 + sin(a) * 7.0))
	line.append(Vector2(-5, -5))
	_stroke(line, Vector2(-5, -5), Vector2.LEFT, clear)


## Something going up off a board.
func _up(clear: float) -> void:
	_layer.draw_line(Vector2(-9, 11), Vector2(9, 11), Color(Hud.CREAM, clear), 4.2, true)
	_stroke(PackedVector2Array([Vector2(0, 5), Vector2(0, -4)]), Vector2(0, -4), Vector2.UP, clear)


## Down into something open at the top, as in Build.
func _into(clear: float) -> void:
	_stroke(PackedVector2Array([Vector2(0, -11), Vector2(0, -3)]), Vector2(0, -1), Vector2.DOWN, clear)
	var line := PackedVector2Array([Vector2(-10, 1), Vector2(-8, 10), Vector2(8, 10), Vector2(10, 1)])
	_layer.draw_polyline(line, Color(Hud.CREAM, clear), 3.0, true)


## A bin with its lid on.
func _bin(clear: float) -> void:
	var ink := Color(Hud.CREAM, clear)
	_layer.draw_line(Vector2(-10, -7), Vector2(10, -7), ink, 3.0, true)
	_layer.draw_line(Vector2(-3.5, -10), Vector2(3.5, -10), ink, 3.0, true)
	_layer.draw_polyline(PackedVector2Array([Vector2(-8, -4), Vector2(-6.5, 11), Vector2(6.5, 11), Vector2(8, -4)]), ink, 3.0, true)
	for x: float in [-2.5, 2.5]:
		_layer.draw_line(Vector2(x, -2), Vector2(x * 0.9, 7), ink, 2.0, true)


## A rope from a high post to a low one.
func _two_posts(clear: float) -> void:
	var ink := Color(Hud.CREAM, clear)
	for x: float in [-9.0, 9.0]:
		_layer.draw_line(Vector2(x, -9.0 if x < 0.0 else -3.0), Vector2(x, 11), ink, 2.6, true)
	_layer.draw_polyline(PackedVector2Array([Vector2(-9, -8), Vector2(0, -3), Vector2(9, -2)]), ink, 1.8, true)


## Three pieces that were one.
func _out_of_each_other(clear: float) -> void:
	for at: Vector2 in [Vector2(-11, 1), Vector2(3, 1), Vector2(-4, -11)]:
		_layer.draw_rect(Rect2(at, Vector2(8, 8)), Color(Hud.CREAM, clear), false, 2.6, true)


## A small one inside a large one.
func _boxes(clear: float) -> void:
	_layer.draw_rect(Rect2(-10, -10, 20, 20), Color(Hud.CREAM, 0.75 * clear), false, 2.4, true)
	_layer.draw_rect(Rect2(-10, 1, 9, 9), Color(Hud.CREAM, clear))


## How wide and how high one size is beside the others, with a rim round the one it is now.
func _shape(id: String, own: bool, clear: float) -> void:
	if own:
		_layer.draw_arc(Vector2.ZERO, 21.0, 0.0, TAU, 40, Color(Hud.CREAM, clear), 3.0, true)
	if GardenBed.is_one(game.content, id):  # From above, a square for each tile.
		var item := {"id": id, "tile": [0, 0], "turn": 0}
		var all: Vector2i = game.content.size_of(id, 0)
		for tile: Vector2i in UnderGlass.beds(game.sim, item):
			_layer.draw_rect(Rect2((Vector2(tile) - Vector2(all) * 0.5) * 7.0 + Vector2.ONE * 0.6, Vector2.ONE * 5.8), Color(Hud.CREAM, clear))
		return
	var shape := func(each: Dictionary) -> Vector2:
		return Vector2(each.shape[0], each.shape[1]) if each.has("shape") else Vector2(game.content.size_of(each.id, 0).x, ObjectModels.height(each.id))
	var size: Vector2 = shape.call(Sizes.about(id))
	var most := 0.0
	for each: Dictionary in Sizes.of(id):
		most = maxf(most, maxf(shape.call(each).x, shape.call(each).y))
	size *= 25.0 / most
	_layer.draw_rect(Rect2(-size * 0.5, size), Color(Hud.CREAM, clear))


## A bit of wall, with a way through it or none.
func _doorway(clear: float, open: bool) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		var by: Vector2 = pass_[0]
		if open:
			_layer.draw_polyline(PackedVector2Array([Vector2(-12, 10) + by, Vector2(-6, 10) + by, Vector2(-6, -10) + by, Vector2(6, -10) + by, Vector2(6, 10) + by, Vector2(12, 10) + by]), pass_[1], 3.6, true)
			continue
		_layer.draw_rect(Rect2(Vector2(-10, -9) + by, Vector2(20, 18)), pass_[1], false, 3.2, true)
		for line: Array in [[Vector2(-10, -3), Vector2(10, -3)], [Vector2(-10, 3), Vector2(10, 3)], [Vector2(0, -9), Vector2(0, -3)], [Vector2(-4, -3), Vector2(-4, 3)], [Vector2(3, 3), Vector2(3, 9)]]:
			_layer.draw_line(line[0] + by, line[1] + by, pass_[1], 2.4, true)


## A small spade, its blade in a heap of earth.
func _spade(clear: float) -> void:
	Glyphs.dot(_layer, Vector2(-6, 10), 5.2, Color(Color("5b3d2a"), clear))
	Glyphs.dot(_layer, Vector2(1, 11), 4.2, Color(Color("6d4a33"), clear))
	var way := Vector2(1, -1).normalized()
	var side := way.orthogonal()
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		var tip: Vector2 = Vector2(-9, 9) + pass_[0]
		var neck := tip + way * 11.0
		_layer.draw_colored_polygon(PackedVector2Array([tip, tip + way * 4.0 + side * 5.2, neck + side * 4.6, neck - side * 4.6, tip + way * 4.0 - side * 5.2]), pass_[1])
		_layer.draw_line(neck, neck + way * 12.0, pass_[1], 3.4, true)
		_layer.draw_line(neck + way * 12.0 - side * 4.4, neck + way * 12.0 + side * 4.4, pass_[1], 3.6, true)


## A small sickle, its handle down to one side.
func _sickle(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		var blade := PackedVector2Array()
		for i in 15:
			var a := lerpf(PI * 0.62, -PI * 0.55, i / 14.0)
			blade.append(Vector2(1.0 + cos(a) * 9.5, -2.0 + sin(a) * 9.5) + pass_[0])
		for i in 15:
			var a := lerpf(-PI * 0.55, PI * 0.62, i / 14.0)
			blade.append(Vector2(-0.6 + cos(a) * 7.0, -1.0 + sin(a) * 7.0) + pass_[0])
		_layer.draw_colored_polygon(blade, pass_[1])
		_layer.draw_line(Vector2(-2.6, 6.0) + pass_[0], Vector2(-8.5, 12.0) + pass_[0], pass_[1], 4.2, true)


## Two leaves on a stalk, out of the earth.
## One of several in a row.
func _small_sprout(at: Vector2, clear: float) -> void:
	Glyphs.dot(_layer, at + Vector2(0, 2), 3.2, Color(Color("5b3d2a"), clear))
	var ink := Color(Hud.CREAM, clear)
	_layer.draw_line(at, at - Vector2(0, 9), ink, 2.2, true)
	for way: float in [-1.0, 1.0]:
		_layer.draw_line(at - Vector2(0, 8), at + Vector2(way * 4.2, -12.5), ink, 3.2, true)


func _sprout(clear: float) -> void:
	Glyphs.dot(_layer, Vector2(-3, 11), 4.4, Color(Color("5b3d2a"), clear))
	Glyphs.dot(_layer, Vector2(3, 11), 4.4, Color(Color("6d4a33"), clear))
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		_layer.draw_line(Vector2(0, 9) + pass_[0], Vector2(0, -2) + pass_[0], pass_[1], 3.0, true)
		for way: float in [-1.0, 1.0]:
			var leaf := PackedVector2Array()
			for i in 9:
				var k := i / 8.0
				leaf.append(Vector2(way * 11.0 * k, -1.0 - 8.0 * k - 5.0 * sin(k * PI)) + pass_[0])
			for i in range(7, 0, -1):
				var k := i / 8.0
				leaf.append(Vector2(way * 11.0 * k, -1.0 - 8.0 * k + 3.4 * sin(k * PI)) + pass_[0])
			_layer.draw_colored_polygon(leaf, pass_[1])


## A shirt, seen from the front.
func _shirt(at: Vector2, big: float, clear: float) -> void:
	var cut := [Vector2(-4, -10), Vector2(0, -7), Vector2(4, -10), Vector2(12, -5), Vector2(9, 1), Vector2(6, -1), Vector2(6, 11), Vector2(-6, 11), Vector2(-6, -1), Vector2(-9, 1), Vector2(-12, -5)]
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		_layer.draw_colored_polygon(PackedVector2Array(cut.map(func(p: Vector2) -> Vector2: return at + p * big + pass_[0])), pass_[1])


## A face under a head of hair.
func _face(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		_layer.draw_circle(pass_[0] + Vector2(0, 2), 9.5, pass_[1], true, -1.0, true)
	var hair := Color(Color("5a3b33"), clear)
	_layer.draw_colored_polygon(PackedVector2Array([Vector2(-11, 5), Vector2(-11.5, -2), Vector2(-8, -9), Vector2(0, -12), Vector2(8, -9), Vector2(11.5, -2), Vector2(11, 5), Vector2(8, 1), Vector2(6, -4), Vector2(-2, -3.5), Vector2(-7, -1), Vector2(-8.5, 1)]), hair)
	for s: float in [-1.0, 1.0]:
		_layer.draw_circle(Vector2(s * 3.6, 3), 1.5, hair, true, -1.0, true)
	_layer.draw_arc(Vector2(0, 4.5), 3.4, 0.5, PI - 0.5, 8, hair, 1.4, true)


## Two wheels with a belt round them.
func _loop(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		var by: Vector2 = pass_[0]
		_layer.draw_arc(Vector2(-5, 0) + by, 7.0, PI * 0.5, PI * 1.5, 16, pass_[1], 2.6, true)
		_layer.draw_arc(Vector2(7, 0) + by, 4.4, -PI * 0.5, PI * 0.5, 14, pass_[1], 2.6, true)
		_layer.draw_line(Vector2(-5, -7) + by, Vector2(7, -4.4) + by, pass_[1], 2.6, true)
		_layer.draw_line(Vector2(-5, 7) + by, Vector2(7, 4.4) + by, pass_[1], 2.6, true)
		Glyphs.dot(_layer, Vector2(-5, 0) + by, 2.6, pass_[1])
		Glyphs.dot(_layer, Vector2(7, 0) + by, 1.8, pass_[1])


## A folded blanket with two stripes.
func _folded(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		for row in 3:
			var y := 7.0 - row * 6.4
			_layer.draw_line(Vector2(-9.5, y) + pass_[0], Vector2(9.5, y) + pass_[0], pass_[1], 5.2, true)
			Glyphs.dot(_layer, Vector2(-9.5 if row % 2 else 9.5, y) + pass_[0], 2.6, pass_[1])
	for row in 3:
		for x: float in [-3.5, 3.5]:
			_layer.draw_line(Vector2(x, 5.0 - row * 6.4), Vector2(x, 9.0 - row * 6.4), Color(Color("d9694a"), clear), 2.6, true)


## Bubbles over water.
func _suds(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		for bubble: Array in [[Vector2(-5.5, -1), 5.6], [Vector2(5.5, -4), 4.4], [Vector2(-1, -11), 2.8]]:
			_layer.draw_arc(bubble[0] + pass_[0], bubble[1], 0.0, TAU, 20, pass_[1], 2.4, true)
		var wave := PackedVector2Array()
		for i in 17:
			wave.append(Vector2(-11.0 + 22.0 * i / 16.0, 9.0 + 1.8 * sin(i * TAU / 8.0)) + pass_[0])
		_layer.draw_polyline(wave, pass_[1], 3.0, true)


## Two waves, one over the other.
func _waves(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		for row: float in [-6.0, 1.0, 8.0]:
			var wave := PackedVector2Array()
			for i in 17:
				wave.append(Vector2(-11.0 + 22.0 * i / 16.0, row + 2.2 * sin(i * TAU / 8.0)) + pass_[0])
			_layer.draw_polyline(wave, pass_[1], 3.0, true)


## A bar of soap with two bubbles over it.
func _bar(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		var line := PackedVector2Array()
		for i in 25:
			var a := i * TAU / 24.0
			line.append(Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.45) * 12.0, 5.0 + signf(sin(a)) * pow(absf(sin(a)), 0.6) * 6.5) + pass_[0])
		_layer.draw_polyline(line, pass_[1], 2.8, true)
		_layer.draw_line(Vector2(-5, 5) + pass_[0], Vector2(5, 5) + pass_[0], pass_[1], 2.4, true)
		_layer.draw_arc(Vector2(-4, -8) + pass_[0], 4.0, 0, TAU, 20, pass_[1], 2.2, true)
		Glyphs.dot(_layer, Vector2(5, -10.5) + pass_[0], 2.6, pass_[1])


## Three drops of water.
func _drops(clear: float) -> void:
	for drop: Array in [[Vector2(0, -5), 5.0], [Vector2(-7.5, 6), 4.2], [Vector2(7.5, 6), 4.2]]:
		for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
			var at: Vector2 = drop[0] + pass_[0]
			var r: float = drop[1]
			Glyphs.dot(_layer, at, r, pass_[1])
			_layer.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.86, -r * 0.5), at + Vector2(0, -r * 2.0), at + Vector2(r * 0.86, -r * 0.5)]), pass_[1])


## Petals in the colours that are known.
func _flowers(clear: float) -> void:
	var known := Colours.known(game.sim)
	for i in 6:
		var a := i * TAU / 6.0 - PI * 0.5
		var at := Vector2(cos(a), sin(a)) * 9.2
		Glyphs.dot(_layer, at + Vector2(0, 0.8), 5.8, Color(0.25, 0.16, 0.08, 0.35 * clear))
		Glyphs.dot(_layer, at, 5.4, Color(Color(Wardrobe.dyes()[known[i % known.size()]]) if not known.is_empty() else Hud.CREAM, clear))
	Glyphs.dot(_layer, Vector2.ZERO, 4.4, Color(Color("f6d36b"), clear))


## The thing itself, with a small plus.
func _more(thing: Dictionary, clear: float, faint: bool) -> void:
	var picture: Texture2D = game.satchel.picture_of(thing.id, FurnitureModels.dye_of(thing))
	if picture:
		_layer.draw_texture_rect(picture, Rect2(-19, -20, 38, 38), false, Color(1, 1, 1, clear))
	if faint:
		return
	_plus(Vector2(14, 13), clear)


func _plus(at: Vector2, clear: float) -> void:
	Glyphs.dot(_layer, at, 8.6, Color(Hud.CREAM, clear))
	Glyphs.dot(_layer, at, 7.0, Color(Color("d9694a"), clear))
	for way: Vector2 in [Vector2(4, 0), Vector2(0, 4)]:
		_layer.draw_line(at - way, at + way, Color(Hud.CREAM, clear), 2.4, true)


## A colour: a flower, or a plain drop of glaze for the one the thing was made in.
func _dab(id: String, color: Color, clear: float) -> void:
	var edge := color.darkened(0.28)
	if id == "":
		_blob(Vector2(0, 1), 13.0, Color(edge, clear))
		_blob(Vector2(0, 0), 12.2, Color(color, clear))
		Glyphs.dot(_layer, Vector2(-4, -5), 2.8, Color(1, 1, 1, 0.6 * clear))
		return
	for shade: Array in [[edge, 7.0], [color, 6.1]]:
		for i in 5:
			var a := i * TAU / 5.0 - PI * 0.5
			Glyphs.dot(_layer, Vector2(cos(a), sin(a)) * 8.6, shade[1], Color(shade[0], clear))
	Glyphs.dot(_layer, Vector2.ZERO, 5.0, Color(color, clear))
	Glyphs.dot(_layer, Vector2.ZERO, 3.8, Color(Color("8a5a2c") if color.get_luminance() > 0.45 else Color("f6d36b"), clear))


## A small camera.
func _camera(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		var box := PackedVector2Array([Vector2(-12, -5), Vector2(-5.5, -5), Vector2(-3.5, -8.5), Vector2(3.5, -8.5), Vector2(5.5, -5), Vector2(12, -5), Vector2(12, 8.5), Vector2(-12, 8.5), Vector2(-12, -5), Vector2(-5.5, -5)])
		_layer.draw_polyline(Transform2D(0.0, pass_[0]) * box, pass_[1], 2.5, true)
		_layer.draw_arc(Vector2(0, 1.4) + pass_[0], 4.1, 0.0, TAU, 20, pass_[1], 2.4, true)


## An open book.
func _book(clear: float) -> void:
	for pass_: Array in [[Vector2(0, 1.2), Color(0.04, 0.14, 0.18, 0.45 * clear)], [Vector2.ZERO, Color(Hud.CREAM, clear)]]:
		for way: float in [-1.0, 1.0]:
			var leaf := PackedVector2Array()
			for i in 7:
				leaf.append(Vector2(way * 2.0 * i, -6.0 - sin(PI * i / 6.0) * 2.4) + pass_[0])
			for i in 7:
				leaf.append(Vector2(way * (12.0 - 2.0 * i), 7.5 - sin(PI * (6 - i) / 6.0) * 2.4) + pass_[0])
			leaf.append(leaf[0])
			_layer.draw_polyline(leaf, pass_[1], 2.3, true)
