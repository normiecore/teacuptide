class_name Satchel
extends Node
## Opening the satchel, sliding along its cloth, and pulling things up into the hand.

const PULL := 26.0  ## Points a thing is pulled up before it is in the hand.
const CLOSE := 0.5  ## How far the view comes in while somebody works at the basket or the fire.
const SHORT_NAMES := {"Coloured window": "Sea window", "Driftwood bench for one": "Small bench", "Long driftwood bench": "Long bench", "Small woven rug": "Small rug", "Large woven rug": "Large rug", "Dining table for two": "Table for two", "Dining table for six": "Table for six", "Small striped rug": "Small stripes", "Large striped rug": "Large stripes", "Short picture line": "Short line", "Long picture line": "Long line", "Short washing line": "Two-peg line", "Long washing line": "Six-peg line",
	"Bitter-sweet greens": "Bitter-sweet", "Large glasshouse": "Big glasshouse", "Everything pot": "Everything", "Driftwood bench": "Bench", "Stepping path": "Path", "Woven rug": "Rug", "Morning glory": "Glory", "Hut with a window": "Hut", "Low stone wall": "Stone wall", "Little upturned boat": "Little boat", "Keepsake shelf": "Shelf", "Toasted coconut": "Coconut", "Pandanus sweets": "Sweets",
	"Coconut lime pudding": "Lime pudding", "Banana coconut cakes": "Coconut cakes", "Greens with lime": "Lime greens",
	"Rosemary bananas": "Bananas", "Banana lime fool": "Lime fool", "Ginger banana loaf": "Banana loaf", "Berry banana split": "Banana split",
	"Banana taro fritters": "Fritters", "Herbed coconut": "Herbed", "Rosemary limeade": "Limeade", "Pandanus skewers": "Skewers",
	"Coconut ginger soup": "Coconut soup", "Pink coconut ice": "Coconut ice", "Pandanus custard": "Custard", "Ginger lime fizz": "Lime fizz",
	"Lime and berry jelly": "Berry jelly", "Pandanus marmalade": "Marmalade", "Lime taro chips": "Taro chips", "Ginger berry crumble": "Crumble",
	"Ginger taro soup": "Taro soup", "Sore throat tea": "Throat tea", "Far shores punch": "Shores punch", "Honey and bread": "Honey bread", "Rosemary flatbread": "Flatbread",
	"Something in a shell": "In a shell", "Big smooth shell": "Smooth shell", "Big ridged shell": "Ridged shell", "String of lanterns": "Lanterns", "Little sandcastle": "Small castle", "Patchwork blanket": "Patch blanket",
	"Patchwork cushion": "Patch cushion", "Patchwork jacket": "Patch jacket", "Round stone bed": "Stone bed", "Whale weathervane": "Whale vane", "Shell gramophone": "Gramophone", "Chest of drawers": "Drawers", "Standing mirror": "Tall mirror",
	"Wooden channel": "Wood channel", "Blush moonflower": "Blush flower",
	"Hibiscus flowers": "Hibiscus", "Midnight flowers": "Midnight", "Pale blue flowers": "Pale blue", "Sea-green flowers": "Sea-green", "Patterned jumper": "Patterned"}  ## Whatever is wider than one place on the tray at small words. look_over_test measures them all.

const KEPT := {"s_teapot": "Teapot", "ticket_punch": "Ticket punch", "s_steps": "Worn tile", "s_hook": "Lamp glass", "k_glass_float": "Glass float", "k_ice_bell": "Ship's bell", "k_blue_feather": "Blue feather", "k_old_mitten": "Old mitten", "s_old_shell": "Old flowerpot", "s_marks": "Sharp stone", "s_sock": "Needle", "s_doorway": "Door knob", "k_spoon": "Teaspoon", "k_key": "Small key", "k_button": "Blue button", "k_sea_glass": "Sea glass", "k_kite_bow": "Kite bow", "k_paper_boat": "Paper boat", "k_label": "Folded label"}
const STUFF := {"driftwood": "Wood", "fibre": "Long grass", "glass": "Sea glass", "wax": "Beeswax", "salt": "Sea salt", "bark": "Paperbark"}
const MANY := [1, 2, 3, 5]  ## What the button for how many goes through.
const FIRSTS := ["make", "unpack", "give"]  ## Ideas of Nipper's that are about one thing in the satchel, each said until it has been done once.
const SELDOM := ["cook", "table", "twist", "either", "let_go"]  ## Buttons that lie on the card behind Details, for whatever has one.
const AT_A_PINCH := ["mind", "see", "parts"]  ## These go there too where they would begin a second row.
const TRIES_ON: Array[String] = ["dress", "sewing"]  ## Trays over which a finger on the world turns the view, to see how it looks on them.
const LINES := 2  ## At most this many lines about a thing lie over the tray. The rest is on its card.

var game: Node
const Finds := preload("res://look/models/home/finds.gd")
const ERRANDS := ["carry", "lump", "broken"]  ## What somebody has on their mind to do something with. It lies before all else.
const LASTING := ["dish", "stored", "potted", "keepsake", "seed"]  ## What gets a daisy when it is new in the satchel.
const SUGGESTED := 6  ## At most this many things to make lie in the satchel itself. All of them are behind "Make".
const MOST_COUNTS := 5  ## Counts of materials that lie side by side at their full size.
const CROWDED := 6  ## With more than this in the satchel, and more than one kind, the kinds of things lie along its top.
const LIFT := 0.35  ## Seconds a finger rests on a thing in the rows before it comes loose. Sooner, it slides the rows.
const NEXT_TO_NOTHING := 2  ## A tab with no more than this says how there come to be more.
const FEW := 3  ## Fewer than this aren't worth a place of their own among what came last.

var mode := ""  ## What the cloth is laid out for: "" for the satchel itself, or "making", "sewing", "dress", "hang", "cooking", "shelf", "bed", "wild", "raise" for a shell at the bay, "bring", "field", "who" for who something is given to and "food" for what somebody is given (play/give_to.gd), "place" and "ground" for a square that was held (play/hold_ground.gd), or "home:" and a set of furniture.
var planting := false  ## It was opened for something to plant, and has only what would grow there.
var _for_soil := {}  ## What the next one is opened for: {into}.
var into := -1  ## The pot or bed at home that was touched for something to plant, by its uid.
var _row := {}  ## What was planted last, and which way the row goes: {id, tile, way}. It ends when the tray is laid out for something else.
var pocket := ""  ## Which kind of thing to make is laid out.
var _sought := ""  ## What somebody was sent here for, by its id.
var only := ""  ## The one kind of thing that is laid out (core/shelves.gd), or "" for all of them. Not where things are made, which has pockets.
var linger := 0.0  ## Seconds the view stays close after the cloth is rolled up.
var _own_zoom := -1.0  ## How near the player has brought the view themselves meanwhile.
var _pair := {}  ## Two fingers that are on the world then, by number: where they are.
var _at := Vector2.ZERO  ## Where the one finger is.
var _zoom := -1.0  ## What the view goes back to.
var _touching := false
var _read := "book"  ## The book that was read last.
var _finger := -1  ## The one that is on the cloth. Another may be resting somewhere, and what it does is nothing to do with this.
var _flick := 0.0
var _slid_at := 0.0  ## When it last moved. One that is held still before it lets go flicks nothing.
var _spent := false  ## It has pulled the tray up or down, and does nothing more until it is lifted.
var _sizing := false  ## The finger is pulling the tray to a height.
var _since := 0.0  ## When the finger came down.
var _slid := false  ## The finger is sliding the rows up and down.
var _from := Vector2.ZERO
var _moved := false
var _opened := -9.0  ## When the cloth was last laid out.
var _pull := -1
var _page_on := -1  ## The page under the finger.
var _chosen := ""  ## The kind and id of what was touched last in the satchel itself or in what can be made. One button does something with it.
var _chosen_at := INF  ## Or never, if it was chosen for the player.
var _had := {}  ## What lay in the satchel when it was last rolled up. Anything else has come in since.
var _seen_once := false
var _new_here := {}  ## What has a daisy for that.
var _crowded := false  ## Whether the kinds lie along the top. They stay while the satchel is open.
var _counted := {}  ## How much there was of everything when it was last counted. See core/recent.gd.
var _counted_in := {}
var _on_chip := -1  ## The kind of thing under the finger.
var _on_puller := false  ## The finger is on the button that pulls the tray up.
var giving: GiveTo  ## Who something picked is for.
var menu: HoldMenu  ## What lies over a thing that is held.
var tucked := {}  ## What lies on the card behind Details, and what each says.
var many := 1  ## How many of it are made or cooked at once.
var _on_help := false  ## Or on the question mark.
var _on_act := false  ## The finger is on that button.
var _on_brew := -1  ## Or on something in the teapot.
var _on_more := ""  ## Or on one of the small ones beside it: "see" or "many".
var _let_go_of := []  ## What has been thrown away since the satchel was opened, for Undo. See core/letting_go.gd.
var finder: SatchelFinder  ## Looks for something by its name.
var _to_paint := []  ## Pictures of things nobody has looked at yet: [id, dye, key].


func _init(main: Node) -> void:
	game = main
	giving = GiveTo.new(main)
	menu = HoldMenu.new(main)
	finder = SatchelFinder.new(main)


## Whether a touch belongs to the satchel. Call before anything else looks at it.
func takes(event: InputEvent) -> bool:
	if game.hud.is_open() or game.crabs.busy():  # Nothing is set down on the shell they are all waiting for.
		_touching = false  # Somebody may have begun to talk under the finger. Its end isn't heard here, and the next touch is a new one.
		return false
	if game.hud.cloth.open or _touching:
		_touch(event)
		return true
	if event is InputEventScreenTouch and event.pressed and game.hud.satchel_has(event.position) and not game.just_closed():
		_touching = true
		_finger = event.index
		_from = event.position
		_moved = false
		_pull = -1
		open()
		return true
	return false


## The view comes in close while something is being sewn or cooked, and goes back out after.
func _process(dt: float) -> void:
	_paint_some()
	_loosen()
	if game.mode != game.Mode.LOADING and not is_same(game.sim.state, _counted_in):  # Another home. What is in its satchel has been there a while.
		_counted_in = game.sim.state
		_counted = Recent.count(game.sim)
		_seen_once = false
	if _zoom < 0.0 or game.mode != game.Mode.HOME:
		_zoom = -1.0
		linger = 0.0  # Or whoever was dressed on a beach would be looked at from home.
		return
	var cloth: Cloth = game.hud.cloth
	if cloth.open or game.hands.busy():
		linger = maxf(linger, 0.3)
	linger -= dt
	var close: float = game.dressing.close_to() if mode == "dress" else CLOSE
	var to := (_own_zoom if _own_zoom > 0.0 else minf(_zoom, close)) if linger > 0.0 else _zoom
	if game.dressing.is_for_others():  # Whoever it could go to has to be in the picture.
		to = maxf(_zoom, 0.8)
	if linger <= 0.0 and (game.fingers_down() > 1 or absf(game.view.zoom - to) < 0.01):
		_zoom = -1.0
		return
	game.view.zoom = lerpf(game.view.zoom, to, 1.0 - exp(-dt * 4.0))


## `show` is something to begin at. Otherwise it is laid out from the start, whatever was looked at last time.
## Whoever asked for it may have walked a while first. By now something else may be open, and that comes first.
func open(what_for := "", show := "") -> void:
	if game.hud.is_open() or game.crabs.busy():
		return
	if _touching and game.hud.cloth.open:  # Another tray is laid out under a finger. What it was on is gone, and letting go does nothing.
		lose_finger()
		_touching = true
		_moved = true
	game.holding.forget()
	mode = what_for
	_sought = show
	only = ""
	many = 1
	into = _for_soil.get("into", -1)
	planting = not _for_soil.is_empty()
	_for_soil = {}
	_row = {}
	_let_go_of = []
	_chosen = ""
	_chosen_at = INF
	if mode == "" and Patterns.waits(game.content.objects.get(show, {})):  # Something learnt later lies with its own kind.
		mode = "making"
	if mode == "making":
		pocket = _pocket_of(show) if show != "" else _pocket_open()
	_own_zoom = -1.0
	_pair.clear()
	if mode in ["sewing", "cooking", "dress"] and _zoom < 0.0:
		_zoom = game.view.zoom
	var cloth: Cloth = game.hud.cloth
	cloth.slide = 0.0
	cloth.glide = 0.0
	cloth.page_slide = 0.0
	cloth.begin(0)
	cloth.down = 0.0
	cloth.most = 0
	cloth.chips.slide = 0.0
	_crowded = false
	fill()
	if mode == "making":  # The pocket that is open can be seen.
		cloth.show_page(cloth.pages.find_custom(func(p: Dictionary) -> bool: return p.id == pocket))
	if mode == "" and show == "" and game.ideas_on and game.nipper.idea.get("id", "") in FIRSTS:  # The first time, what he is on about lies in sight.
		show = game.nipper.idea.get("show", "")
	if mode == "" and show == "":  # What was made or found last is what they are most likely here for.
		show = _came_last(cloth)
	elif mode == "" and game.nipper.idea.get("id", "") == "give" and show == game.nipper.idea.get("show", ""):  # Not a seed of the same plant.
		show = "gift:" + show
	var at := cloth.things.find_custom(func(t: Dictionary) -> bool: return show in [t.id, _key(t)])
	if at > 1:
		cloth.slide = clampf((at - 1) * Cloth.each(), 0.0, cloth.widest())
	if at >= 0 and show != "" and mode in ["", "making", "scarves"]:  # What somebody was sent here for is chosen already, so the next step is the button.
		_chosen = _key(cloth.things[at])
	_offer()
	if mode in ["", "making"]:  # As high as the player left it. Where something is done at home, home comes first.
		cloth.begin(int(game.sim.state.get("options", {}).get("bag", 0)))
		if cloth.spread and at >= 0 and show != "":
			cloth.show_thing(at)
	cloth.open = true
	_opened = game.time()
	cloth.held = -1
	game.hud.bump()
	game.hud.hush()
	game.sound.effect("page", 1.0, 0.8)
	game.sim.mark_seen("satchel")


## For a pot, a bed, a glasshouse or a bare square: only what would grow in it lies there, and nothing else is offered.
func open_to_plant(pot := -1, show := "") -> void:
	_for_soil = {"into": pot}
	open("", show)
	_for_soil = {}


## Whether this would grow in what the tray was laid out for.
func grows_there(id: String) -> bool:
	var pot: Dictionary = game.sim.by_uid(into)
	if not pot.is_empty():
		return UnderGlass.beds(game.sim, pot).any(func(t: Vector2i) -> bool: return game.sim.can_plant(t, -1, id))
	return game.holding.aim == null or game.sim.can_plant(game.holding.aim, -1, id)


func _lay_out_seeds(cloth: Cloth) -> void:
	cloth.piles = []  # It takes no wood.
	for id: String in game.sim.state.bag.seeds:
		if int(game.sim.state.bag.seeds[id]) > 0 and grows_there(id):
			add_seed(id)
	for id: String in game.content.plants:
		if MakeSpace.potted(game.sim, id) > 0 and grows_there(id):
			add_potted(id)
	only = ""
	cloth.most = maxi(cloth.most, cloth.things.size())
	cloth.slide = clampf(cloth.slide, 0.0, cloth.widest())


func fill() -> void:
	if not game.hud.cloth.open:
		_new_here = {}
	_lay_out()
	_offer()


func _lay_out() -> void:
	var cloth: Cloth = game.hud.cloth
	var content: Content = game.content
	var bag: Dictionary = game.sim.state.bag
	var pictures: Dictionary = game.hud.thumbs
	cloth.things = []
	cloth.note = ""
	cloth.piles = []
	cloth.pages = []
	cloth.chips.all = []
	cloth.help = ""
	cloth.finds = mode in ["", "making"] and not planting and not game.together.away.on() and game.sim.seen("made")
	cloth.brew.on = false
	cloth.full = _how_full() if mode == "" and not planting else {}
	cloth.stuff = pictures
	cloth.purse_of = Carry.all_at_hand(game.sim)  # On a beach only what was brought.
	if mode in ["sewing", "dress"] and Tailoring.is_known(game.sim, Tailoring.WOOL):  # For a lining, counted in rows.
		cloth.stuff = pictures.merged({Tailoring.WOOL: GarmentShape.ball(Knitted.NATURAL, false)})
		cloth.purse_of[Tailoring.WOOL] = Tailoring.wool(game.sim)
	for m: String in Materials.shown(game.sim):
		cloth.piles.append([pictures.get(m), cloth.purse_of.get(m, 0), m])
	if mode == "" and not planting:
		for m: String in _asked_stuff().slice(0, maxi(0, MOST_COUNTS - cloth.piles.size())):  # With more, there is a tab for them.
			cloth.piles.append([pictures.get(m), 0, m])
	if mode != "":
		match mode:
			"sewing": game.dressing.fill(cloth)
			"dress": game.dressing.fill_for(cloth)
			"hang": game.dressing.fill_line(cloth)
			"scarves": _scarves().fill(cloth)
			"cooking": game.cooking.fill(cloth)
			"shelf": game.shelf.fill(cloth)
			"pot": game.together.fill(cloth)
			"bed": game.beds.fill(cloth)
			"wild": game.wild.fill(cloth)
			"raise": game.pastimes.named("raise").fill(cloth)
			Bringing.MODE: game.neighbours.bringing.fill(cloth)
			"field": game.field.fill(cloth)
			GiveTo.MODE: giving.fill(cloth)
			GiveTo.FOOD: giving.fill_food(cloth)
			HoldGround.PLACE, HoldGround.GROUND: game.holding.fill(mode, cloth)
			"making": _fill_pocket(cloth)
			_: game.furniture.fill(mode, cloth)
		_count_what_it_takes(cloth)
		cloth.most = maxi(cloth.most, cloth.things.size())
		if mode != "making":  # Its pockets are kinds already.
			_kinds_for_a_job(cloth)
		cloth.slide = clampf(cloth.slide, 0.0, cloth.widest())
		return
	if planting:
		_lay_out_seeds(cloth)
		return
	for id: String in Favours.parcels(game.sim):
		_add("carry", id, pictures.get("carry:" + id, pictures.get("carry")), "for " + Folk.name_of(Favours.all()[id].to, game.sim).get_slice(",", 0), Favours.all()[id].carry)
	if SeaFinds.in_bag(game.sim) and not game.sea_lumps.lies_at_home():
		var lump := face_of("lump", SeaFinds.lump(game.sim).id)
		_add("lump", SeaFinds.lump(game.sim).id, lump[0], "to mend" if SeaFinds.is_clean(SeaFinds.lump(game.sim)) else "to clean", lump[1])
	var broken := Plates.waiting(game.sim)
	if not broken.is_empty() and not game.together.away.on():
		_add("broken", broken[0], face_of("broken", broken[0])[0], "%d to mend" % broken.size(), game.words.plates.name)
	if Fishing.is_along(game.sim):
		_add("rod", "rod", pictures.get("rod_pail" if Fishing.has(game.sim, "pail") else "rod"), "%d of %d" % [Fishing.filled(game.sim), Fishing.room(game.sim)], "Rod")
	if Fleece.has_basket(game.sim) and Fleece.have(game.sim) > 0 and not game.together.away.on():
		_add("wool", "wool", GarmentShape.ball(Knitted.NATURAL, false), Sayings.rows(game.words.scarves.rows.format({"n": Fleece.have(game.sim)})), "Wool")
	for id: String in game.sim.state.kitchen.dishes:
		add_dish(id)
	for id: String in bag.seeds:
		if int(bag.seeds[id]) > 0:
			add_seed(id)
	for id: String in content.plants:
		if MakeSpace.potted(game.sim, id) > 0:
			add_potted(id)
	for id: String in bag.gifts:
		add_gift(id)
	var stored := {}  # One pile for all that look the same.
	for item: Dictionary in bag.stored_items:
		stored.get_or_add(Sim.look_key(item), []).append(item)
	for key: String in stored:
		var one: Dictionary = stored[key][0]
		var count: int = stored[key].size()
		if content.objects.has(one.id):
			_add("stored", one.id, picture_of(one.id, FurnitureModels.dye_of(one)), "to place" if count == 1 else "%d to place" % count, content.name_of(one.id))
			cloth.things[-1].key = key
			if FurnitureModels.dye_of(one) != "":
				cloth.things[-1].paint = one.id + ":" + FurnitureModels.dye_of(one)
	if game.together.away.on():  # Nothing is made at somebody else's home, and the books are on the shelf at one's own.
		_sort_out(cloth)
		_page("wrap", "Wrap")
		if game.together.is_together():
			_page("swap", "Swap")
		_page("friends", "Friends")
		_page("postcard", "Camera")
		cloth.slide = clampf(cloth.slide, 0.0, cloth.widest())
		return
	_add_made(true)
	for id: String in bag.keepsakes:
		add_keepsake(id)
	_add_made(false)
	var asked := _asked_for()
	for id: String in content.objects:
		if Sites.can_begin(game.sim, id) and (not _is_for_outside(Sites.of(id)) or id in asked):
			_add_begun(id)
	_mark_new(cloth)
	var handy := _take_handy(cloth)
	for i in handy.size():
		cloth.things.insert(i + cloth.things.filter(func(t: Dictionary) -> bool: return t.kind in ERRANDS).size(), handy[i])
	_sort_out(cloth)
	if game.sim.seen("made"):
		_page("make", "Make")
	var in_mind: Dictionary = game.hopes.about()
	if in_mind.ready:
		_page("hopes", "In mind")
		cloth.pages[-1].new = in_mind.new
	if Friends.on() or Visits.on():
		_page("friends", "Friends")
	if game.together.hosting() and not game.together.others().is_empty() and game.mode == game.Mode.HOME:
		_page("wrap", "Wrap")
		_page("swap", "Swap")
	if not shelf().is_empty():
		_page("book", "Books")
	if game.sim.seen("made"):
		_page("postcard", "Camera")
	cloth.slide = clampf(cloth.slide, 0.0, cloth.widest())


## How much of what things are built of still fits, for the bar under the things. Said in wood, because that is what they know
## best and the kinds don't weigh the same. At home nearly all of it is in the storehouse, and then it says that.
func _how_full() -> Dictionary:
	if game.together.away.on() or not game.sim.seen("made"):
		return {}
	return _how_much().merged({"then": next_size(game)})


## The next size there is, and what it takes: "More room with straps: 10 grass, 2 wood". Said from the start, and never asked for.
static func next_size(game: Node) -> String:
	var id := Carry.next(game.sim)
	var said: Dictionary = game.content.said.yard
	return "" if id == "" else (said.pack_next as String).format({"name": said["pack_short_" + id], "cost": list(game.content.rules.gathering.packs[id].cost)})


func _how_much() -> Dictionary:
	var says: Dictionary = game.words.satchel.room
	var part := Carry.part(game.sim)
	var at_home := Carry.place(game.sim)
	var where: String = says.store if at_home.get("id", "") == Carry.STORE else says.pile
	var ashore: bool = game.sim.ashore
	var left := (Carry.pack_room(game.sim) - Carry.weight(Carry.pack(game.sim))) / int(Carry.WEIGHT.get("driftwood", 2))
	if part > 1.0:
		return {"part": part, "says": says.over_nowhere if at_home.is_empty() else (says.over_ashore if ashore else says.over).format({"where": where})}
	if part == 0.0 and not at_home.is_empty() and not ashore:
		return {"part": part, "says": says.empty.format({"where": where, "n": left})}
	return {"part": part, "says": says.full if left < 1 else says.one if left == 1 else says.left.format({"n": left})}


## Once there is more than a row of things, the kinds they are of lie along the top in place of the counts of wood and
## stone, which are then a kind of their own. A touch on one leaves only those.
func _sort_out(cloth: Cloth) -> void:
	var now := Recent.count(game.sim)
	Recent.compare(game.sim, _counted, now)
	_counted = now
	var own := cloth.things.filter(func(t: Dictionary) -> bool: return t.kind != "made")
	if not _crowded:
		_crowded = own.size() > CROWDED and Shelves.there(own).size() > 2 or cloth.piles.size() > MOST_COUNTS
	if _crowded:
		var made := cloth.things.filter(func(t: Dictionary) -> bool: return t.kind == "made")
		cloth.things = own
		for m: String in Materials.shown(game.sim):
			var count := Carry.at_hand(game.sim, m)
			if count > 0:
				_add("material", m, game.hud.thumbs.get(m), str(count), STUFF.get(m, Sayings.capital(m)))
		own = cloth.things.duplicate()
		cloth.things.append_array(made)  # They aren't in it yet, so they come last.
		cloth.piles = []
		var last := Recent.among(game.sim, own)
		cloth.chips.all = Shelves.there(own)
		if last.size() >= FEW:
			cloth.chips.all.insert(1, {"id": Shelves.RECENT, "name": "Recent"})
		if not game.together.away.on():
			cloth.chips.all = Shelves.with_materials(cloth.chips.all)
		if not cloth.chips.all.any(func(c: Dictionary) -> bool: return c.id == only):  # The last of its kind is gone.
			only = ""
		cloth.chips.on = only if only != "" else Shelves.ALL
		cloth.most = maxi(cloth.most, cloth.things.size())
		if only != "":
			cloth.things = last if only == Shelves.RECENT else Shelves.on(only, own)
		if only == Shelves.MATERIALS and not game.together.away.on():
			_add_lacking()
	else:
		only = ""
	cloth.most = maxi(cloth.most, cloth.things.size())


## Thirteen counts in one row were too small to tell apart. With more than fit, only what these things are made of is counted.
func _count_what_it_takes(cloth: Cloth) -> void:
	if mode in ["raise", "bed", "field"]:  # Planting takes none of it.
		cloth.piles = []
	if cloth.piles.size() <= MOST_COUNTS:
		return
	var takes := {}
	for t: Dictionary in cloth.things:
		takes.merge(t.get("cost", {}))
	cloth.piles = cloth.piles.filter(func(pile: Array) -> bool: return takes.has(pile[2]))


## The same along the top of a tray laid out for cooking, sewing or filling a shelf. What isn't a thing, such as the way to
## put the fire out, stays with every kind.
func _kinds_for_a_job(cloth: Cloth) -> void:
	var there := Shelves.there(cloth.things)
	if not _crowded:
		_crowded = cloth.things.size() > CROWDED and there.size() > 2
	if not _crowded:
		return
	cloth.piles = []
	cloth.chips.all = there
	if not there.any(func(c: Dictionary) -> bool: return c.id == only):
		only = ""
	cloth.chips.on = only if only != "" else Shelves.ALL
	if only != "":
		cloth.things = cloth.things.filter(func(t: Dictionary) -> bool: return Shelves.of(t.kind) in ["", only])


## Only one kind of thing, or all of them.
func show_shelf(id: String) -> void:
	only = "" if id == Shelves.ALL else id
	_lay_out_pocket()
	game.hud.cloth.show_chip()


## What is used most is taken out from among the rest, and lies first.
func _take_handy(cloth: Cloth) -> Array:
	var out := []
	for key: String in Handy.first(game.sim):
		var kind := key.get_slice(":", 0)
		var id := key.trim_prefix(kind + ":")
		var at := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == kind and t.id == id)
		if at < 0 and kind == "made" and id in _known() and not _is_for_outside(id):
			_add_one_made(id)
			at = cloth.things.size() - 1
		if at >= 0:
			out.append(cloth.things.pop_at(at))
	return out


## What can be made now, or what is only a little short of it: a handful, with the newest and what has never been made
## first. Everything else is behind "Make".
func _add_made(ready: bool) -> void:
	var some := []
	var asked := _asked_for()
	for id: String in _known():
		if _is_for_outside(id) and id not in asked:
			continue
		var short := _short_of(id)
		if not ready and Sites.can_begin(game.sim, Sites.MARK + id):  # Large things can be begun with nothing.
			continue
		if short.is_empty() == ready and short.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0) <= 2:
			some.append(id)
	if game.sim.seen("made"):
		var had := {}
		for thing: Dictionary in Rooms.items(game.sim) + game.sim.state.bag.stored_items:
			had[thing.id] = 1
		var room := Rooms.step_out(game.sim)  # What the animals want is wanted in the garden.
		var wanted := Guide.wanted_things(game.sim)
		var fresh := Patterns.fresh(game.sim)
		var said := [Guide.next_to_make(game.sim), Hopes.now(game.sim).get("show", "")]  # What Nipper says is in here always is.
		Rooms.step_in(game.sim, room)
		var place := {}
		for id: String in some:
			place[id] = (-100 if id in said or id in asked else 0 if id in fresh else (100 if id in wanted else (200 if not had.has(id) else 300))) + place.size()
		some.sort_custom(func(a: String, b: String) -> bool: return place[a] < place[b])
		some = some.slice(0, SUGGESTED if ready else 2)
	for id: String in some:
		_add_one_made(id)


## What Nipper, In mind or a touch sent somebody here for. It lies in the satchel inside a house too, wherever it belongs.
func _asked_for() -> Array:
	var room := Rooms.step_out(game.sim)
	var hoped: String = Hopes.now(game.sim).get("show", "")
	Rooms.step_in(game.sim, room)
	return [_sought, hoped, game.nipper.idea.get("show", "")]


## Everything the home knows how to make.
func _known() -> Array:
	var objects: Dictionary = game.content.objects
	return objects.keys().filter(func(id: String) -> bool: return not objects[id].get("found", false) and Patterns.knows(game.sim, id))


func _add_begun(site: String) -> void:
	_add("made", site, picture_of(Sites.of(site)), "to begin", game.content.name_of(site))


func _add_one_made(id: String) -> void:
	if not _short_of(id).is_empty() and Sites.can_begin(game.sim, Sites.MARK + id):
		_add_begun(Sites.MARK + id)
		return
	var about: Dictionary = game.content.objects[id]
	var cost := Either.price(game.sim, id)
	var parts := Layered.wants(game.content, id)
	var dye := FurnitureModels.dye_of(Layered.as_made(game.sim, id))
	_add("made", id, picture_of(id, dye), list(cost.merged(parts)), about.get("short", about.name))
	var thing: Dictionary = game.hud.cloth.things[-1]
	if dye != "":
		thing.paint = id + ":" + dye
	thing.cost = cost.merged(parts)
	if not parts.is_empty():
		game.hud.cloth.purse_of.merge(Layered.have(game.sim, id), true)
		for key: String in parts:  # Painted the first time somebody looks for them.
			picture_of(Layered.face(key))
	var short := _short_of(id)
	if not short.is_empty():
		thing.short = list(short) + " more"
		thing.from = short.keys()[0]
	thing.new = id in Patterns.fresh(game.sim)


# --- Making ----------------------------------------------------------------------------------------------------------


## The kinds of thing there are to make, on this side of the door.
func _kinds() -> Array:
	return game.content.inside if Rooms.is_inside(game.sim) else game.content.sets


## The pockets with anything in them, in order.
func _pockets() -> Array:
	var known := _known()
	return _kinds().filter(func(p: Dictionary) -> bool: return p.things.any(func(id: String) -> bool: return id in known))


## Whether this is out of the way in here, because it belongs in the garden.
func _is_for_outside(id: String) -> bool:
	return Rooms.is_inside(game.sim) and id in game.content.outside.things


func _pocket_of(id: String) -> String:
	for each: Dictionary in _kinds():
		if id in each.things:
			return each.id
	return _pockets()[0].id


## What the tab with this in it is called, for whoever has to find it.
func tab_of(id: String) -> String:
	for each: Dictionary in game.content.sets:
		if id in each.things:
			return each.name
	return ""


## The pocket that was looked into last, unless it isn't there on this side of the door.
func _pocket_open() -> String:
	var there := _pockets()
	return pocket if there.any(func(p: Dictionary) -> bool: return p.id == pocket) else there[0].id


## Everything of one kind, the new first, then what can be made, then what is short of something.
func _fill_pocket(cloth: Cloth) -> void:
	var known := _known()
	var fresh := Patterns.fresh(game.sim)
	var things := []
	_back_page()
	for each: Dictionary in _pockets():
		cloth.pages.append({"kind": "pocket", "id": each.id, "paint": each.picture, "picture": picture_of(each.picture), "name": each.name,
			"on": each.id == pocket, "new": each.things.any(func(id: String) -> bool: return id in fresh)})
		if each.id == pocket:
			things = each.things.filter(func(id: String) -> bool: return id in known)
	var place := {}
	for id: String in things:
		place[id] = (0 if id in fresh else (100 if _short_of(id).is_empty() else 200)) + place.size()
	things.sort_custom(func(a: String, b: String) -> bool: return place[a] < place[b])
	for id: String in things:
		_add_one_made(id)
		Patterns.shown(game.sim, id)
	for each: Dictionary in _kinds():
		if each.id == pocket:
			_add_shadows(cloth, each.things)


## The next few tools that nobody here knows how to make yet lie last, as shadows of themselves. What opens them is said when
## one is touched, and is on its card (core/opens.gd).
func _add_shadows(cloth: Cloth, things: Array) -> void:
	for id: String in Opens.ahead(game.sim):
		if id in things:
			var about: Dictionary = game.content.objects[id]
			_add(CraftSteps.KIND, id, _shadow_of(id), game.words.opens.under, about.get("short", about.name))


## The shadow of a thing's own picture, made once that is painted.
func _shadow_of(id: String) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	var from: Texture2D = picture_of(id)
	if not pictures.has("shadow:" + id) and from != null:
		pictures["shadow:" + id] = GarmentShape.soften(from.get_image())
	return pictures.get("shadow:" + id)


## A daisy for whatever has come into the satchel since it was last looked into. Not the first time in a visit, when all of
## it would be.
func _mark_new(cloth: Cloth) -> void:
	if not cloth.open:
		for t: Dictionary in cloth.things:
			if t.kind in LASTING and not _had.has(_key(t)) and _seen_once:
				_new_here[_key(t)] = true
		_had = {}
		for t: Dictionary in cloth.things:
			_had[_key(t)] = true
		_seen_once = true
	for t: Dictionary in cloth.things:
		if _new_here.has(_key(t)):
			t.new = true


func _came_last(cloth: Cloth) -> String:
	var fresh := cloth.things.filter(func(t: Dictionary) -> bool: return _new_here.has(_key(t)))
	return _key(fresh[-1]) if not fresh.is_empty() else ""


# --- The button -----------------------------------------------------------------------------------------------------


static func _key(thing: Dictionary) -> String:
	return "%s:%s" % [thing.kind, thing.get("key", thing.id)]


## What the button over the tray says: what can be done with the thing that was touched last, or with what is in the pot.
func _offer() -> void:
	var cloth: Cloth = game.hud.cloth
	cloth.act = {}
	cloth.more = {}
	cloth.chosen = -1
	tucked = {}
	if mode == "cooking":
		cloth.act = game.cooking.offer()
		_offer_many(game.cooking.most())
		return
	if mode == "home:dining":
		cloth.act = game.furniture.sets.dining.offer()
		return
	if mode == "scarves":
		cloth.chosen = cloth.things.find_custom(func(t: Dictionary) -> bool: return _key(t) == _chosen)
		if cloth.chosen >= 0:
			_scarves().offer(cloth.things[cloth.chosen], cloth)
		return
	if mode == "home:kitchen":
		cloth.act = game.furniture.sets.kitchen.offer()
		cloth.more = game.furniture.sets.kitchen.offer_more()
		return
	if mode == "" and not _let_go_of.is_empty():
		cloth.more.undo = game.words.satchel.undo
	if _chosen == "" or not (mode in ["", "making"] or _chosen.begins_with("sew")):
		return
	cloth.chosen = cloth.things.find_custom(func(t: Dictionary) -> bool: return _key(t) == _chosen)
	if cloth.chosen >= 0:
		var thing: Dictionary = cloth.things[cloth.chosen]
		cloth.act = _what_to_do(thing)
		if _has_details(thing):
			cloth.more.details = game.words.satchel.details
		if not _full_house(thing).is_empty():
			cloth.more.see = game.words.satchel.inside
		if mode == "" and not game.together.away.on() and game.sim.seen("made"):
			if cloth.more.has("details") and LettingGo.refuses(game.sim, thing) == "":  # Holding it has the same. See play/hold_menu.gd.
				cloth.more.let_go = game.words.throw.throw
		if game.mode == game.Mode.HOME and not game.together.away.on():
			if thing.kind == "gift" and thing.id in Kitchen.larder(game.sim) and not game.together.sharing_pot() and not game.cooking.a_fire().is_empty():
				cloth.more.cook = game.words.satchel.cook
			if thing.kind in ["gift", "dish"] and not _table_for(thing.kind).is_empty():
				cloth.more.table = game.words.satchel.table
			if thing.kind == "gift" and thing.id in Twist.FROM and game.sim.seen("made"):
				cloth.more.twist = game.words.satchel.to_grass % mini(Twist.HANDFUL, Twist.spare(game.sim, thing.id))
		if thing.kind == "made" and not cloth.act.is_empty():
			if game.trying.can(thing.id):
				cloth.more.see = game.words.satchel.see
			var instead := Either.instead(game.sim, thing.id)
			if not instead.is_empty():
				var new: Array = instead.keys().filter(func(m: String) -> bool: return not thing.cost.has(m))
				cloth.more.either = game.words.satchel.either % game.words.home.stuff_where.what[new[0]]  # The rest of it is on the thing once it is touched.
			var way := Layered.other_way(game.sim, thing.id)
			if not way.is_empty():
				cloth.more.parts = _says_way(thing.id, way)
			if cloth.act.get("short", false) and Layered.wants(game.content, thing.id).size() > 0 and Hopes.can_keep(game.sim, thing.id):
				cloth.more.mind = game.words.satchel.mind
			_offer_many(0 if cloth.act.get("short", false) or Sites.is_site(thing.id) else _most(thing.id))
			if many > 1:
				cloth.act.says = "%s %d" % [game.words.satchel.make, many]
		if thing.kind == "sew" and not cloth.act.is_empty():
			var choices := Tailoring.choices(game.sim, thing.id)
			for name: String in choices:  # What it is made of, and each of its layers.
				var new: Array = choices[name].keys().filter(func(m: String) -> bool: return not Either.price(game.sim, name).has(m))
				cloth.more["either:" + name] = game.words.satchel.either % game.words.home.stuff_where.what[new[0]]

	_tuck_away(cloth)


## What is seldom wanted lies on the card behind Details, so that one row of buttons is enough and the world stays in view.
func _tuck_away(cloth: Cloth) -> void:
	tucked = {}
	if not cloth.more.has("details"):
		return
	var last: Array = cloth.more.keys().filter(func(what: String) -> bool: return what in SELDOM or what.begins_with("either:"))
	for what: String in last:
		_tuck(cloth, what)
	if cloth.rows() > 1:  # Larger words, or a long name on one of them.
		for what: String in AT_A_PINCH:
			if cloth.rows() > 1 and cloth.more.has(what):
				_tuck(cloth, what)


func _tuck(cloth: Cloth, what: String) -> void:
	tucked[what] = game.words.satchel.instead % cloth.more[what] if what.begins_with("either") else cloth.more[what]
	cloth.more.erase(what)


## Whether there is a card to open about it: what it is, what it's for and where it comes from.
func _has_details(thing: Dictionary) -> bool:
	return thing.kind in ["made", "stored", "seed", "potted", "gift", "material", CraftSteps.KIND] and Names.kind_of(game.content, _detailed(thing.id)) != ""


static func _detailed(id: String) -> String:
	return Sites.of(id) if Sites.is_site(id) else id


## Its card, over the world. Back lays the satchel out again as it was, with the same thing chosen.
func _open_details(thing: Dictionary) -> void:
	_touching = false
	game.hud.cloth.open = false
	var before := as_it_is(thing)
	var ways := []
	for what: String in tucked:
		ways.append([tucked[what], _do_tucked.bind(what, _key(thing), before)])
	game.cards.open(_detailed(thing.id), "", before, false, ways)


## What lays the satchel out again as it is now, with this thing chosen.
func as_it_is(thing := {}) -> Callable:
	var was := [mode, thing.get("id", ""), _key(thing) if not thing.is_empty() else "", pocket, only]
	return func() -> void:
		open(was[0], was[1] if was[0] == "making" else was[2])
		if was[0] == "making" and pocket != was[3]:
			pocket = was[3]
			turn_to(was[2])
		if was[4] != "":
			_crowded = true  # As it was, even if that kind is all that is left.
			show_shelf(was[4])
			_choose_again(was[2])


## Among what lies there now, without doing anything with it.
func _choose_again(key: String) -> void:
	var cloth: Cloth = game.hud.cloth
	var at := cloth.things.find_custom(func(t: Dictionary) -> bool: return _key(t) == key)
	if at < 0 or cloth.things[at].get("none", false):
		return
	_chosen = key
	_chosen_at = INF
	_offer()
	cloth.slide = clampf((at - 1) * Cloth.each(), 0.0, cloth.widest())


## The card of a material: what it is, how much there is, where it comes from and the way there. `need` is how many something
## takes of it.
func open_stuff(kind: String, need := 0) -> void:
	var cloth: Cloth = game.hud.cloth
	_touching = false
	var before := as_it_is(cloth.things[cloth.chosen] if cloth.chosen >= 0 else {})
	cloth.open = false
	game.cards.open(kind, "", before, false, [], need)


## One of those that lie on the card. It is done from the satchel, where the thing is chosen as it was.
func _do_tucked(what: String, key: String, before: Callable) -> void:
	game.sound.play("tap")
	game.hud.close()
	before.call()
	var cloth: Cloth = game.hud.cloth
	if cloth.chosen < 0 or _key(cloth.things[cloth.chosen]) != key:
		var at: int = cloth.things.find_custom(func(t: Dictionary) -> bool: return _key(t) == key)
		if at < 0:
			return
		_chosen = key
		_chosen_at = game.time()
		_offer()
	if tucked.has(what):
		_do_more(what)


## What the button for the next way to put it together says: other parts of the same kind, or one that can go in or stay out.
func _says_way(id: String, way: Array) -> String:
	var says: Dictionary = game.words.satchel
	var more := Layered.extras(game.content, id)
	if more.is_empty():
		return says.other_parts
	if way[-1] == "":
		return says.no_part
	return says.add_part % Layered.named(more[-1][0], 1) if Layered.chosen(game.sim, id)[-1] == "" else says.other_parts


## A small button that says how many, where there is enough for more than one.
func _offer_many(most: int) -> void:
	if many > most:
		many = 1
	if most > 1:
		game.hud.cloth.more.many = "\u00d7 %d" % many


## How many of a thing there is enough for.
func _most(id: String) -> int:
	var cost := Either.price(game.sim, id)
	if cost.is_empty():
		return 1
	return mini(cost.keys().map(func(m: String) -> int: return Carry.at_hand(game.sim, m) / int(cost[m])).min(), Layered.most(game.sim, id))


## One of the small buttons beside the large one.
func _do_more(what: String) -> void:
	if mode == "scarves":
		_touching = false
		_scarves().press(game.hud.cloth.things[game.hud.cloth.chosen], what)
	elif what == "undo":
		_have_back()
	elif what == "let_go":
		menu.throw(game.hud.cloth.things[game.hud.cloth.chosen])
	elif what == "details":
		_open_details(game.hud.cloth.things[game.hud.cloth.chosen])
	elif what == "keep":
		game.furniture.sets.kitchen.press_keep()
	elif what == "cold":
		game.furniture.sets.kitchen.press_cold()
	elif what == "many":
		var most: int = game.cooking.most() if mode == "cooking" else _most(game.hud.cloth.things[game.hud.cloth.chosen].id)
		var next := MANY.filter(func(n: int) -> bool: return n > many and n <= most)
		many = next[0] if not next.is_empty() else 1
		if mode != "cooking" and not Rooms.too_many(game.sim, game.hud.cloth.things[game.hud.cloth.chosen].id):  # Or it has been said.
			tell_bare(game.hud.cloth.things[game.hud.cloth.chosen], many)
		game.sound.effect("tap", 1.0 + 0.06 * many, 0.6)
		_offer()
	elif what == "parts":
		var of: String = game.hud.cloth.things[game.hud.cloth.chosen].id
		many = 1
		Layered.choose(game.sim, of, Layered.other_way(game.sim, of))
		game.sound.effect("tap", 1.06, 0.6)
		fill()
	elif what == "mind":
		var id: String = game.hud.cloth.things[game.hud.cloth.chosen].id
		_touching = false
		game.hud.cloth.open = false
		game.hopes.keep("craft:" + id)
	elif what == "either":
		many = 1
		Either.swap(game.sim, game.hud.cloth.things[game.hud.cloth.chosen].id)
		game.sound.effect("tap", 1.06, 0.6)
		fill()
	elif what.begins_with("either:"):
		Either.swap(game.sim, what.trim_prefix("either:"))
		game.sound.effect("tap", 1.06, 0.6)
		fill()
	elif what == "cook" and game.cooking.busy():
		game.hud.say(game.words.recipes.busy, 4.0)
	elif what == "cook":
		_leave_with("gift", func(id: String) -> void: game.cooking.start_with(id))
	elif what == "twist":
		var of: String = game.hud.cloth.things[game.hud.cloth.chosen].id
		_twist(mini(Twist.HANDFUL, Twist.spare(game.sim, of)), of)
	elif what == "table":
		var kind: String = game.hud.cloth.things[game.hud.cloth.chosen].kind
		_leave_with(kind, func(id: String) -> void: _set_table(kind, id))
	elif what == "see" and not _full_house(game.hud.cloth.things[game.hud.cloth.chosen]).is_empty():
		_empty(_full_house(game.hud.cloth.things[game.hud.cloth.chosen]))
	elif what == "see":
		_touching = false
		var id: String = game.hud.cloth.things[game.hud.cloth.chosen].id
		game.hud.cloth.open = false
		if game.travel.seated:
			game.travel.leave()
		game.trying.open(id)


## So many of it are clay again, or gone. The satchel stays open, with Undo beside the rest.
func give_up(thing: Dictionary, n := 1) -> void:
	var done := LettingGo.go(game.sim, thing, n)
	if done.is_empty():
		return
	_let_go_of.append(done)
	var says: Dictionary = game.words.satchel
	var name_: String = (game.content.name_of(thing.id) if thing.kind in ["seed", "potted", "stored"] else thing.name).to_lower()
	if thing.kind == "seed":
		name_ = says.seed_of % name_
	game.sound.effect("clay" if not done.got.is_empty() else "cloth", 1.0, 0.7)
	game.buzz(0.2)
	var place := Carry.place(game.sim)
	var kept := {"what": list(done.got).replace(", ", " and "), "where": says.room.store if place.get("id", "") == Carry.STORE else says.room.pile}
	game.hud.say((says.is_clay if place.is_empty() or game.sim.ashore else says.is_clay_home).format(kept) if not done.got.is_empty() \
			else (game.words.throw.gone_many if done.n > 1 else game.words.throw.gone).format({"what": name_, "n": done.n}), 5.0)
	fill()
	game.fill_satchel()
	game.save()


func _have_back() -> void:
	if _let_go_of.is_empty():
		return
	var back := LettingGo.undo(game.sim, _let_go_of.pop_back())
	game.sound.effect("pick" if back else "tap", 0.9, 0.7)
	if back:
		game.hud.hush()
	fill()
	game.fill_satchel()
	game.save()


## The seed, or the plant that was dug up, that lies chosen in the open satchel at home, or "".
func seed_chosen() -> String:
	return _chosen.get_slice(":", 1) if game.hud.cloth.open and mode == "" and into < 0 and game.mode == game.Mode.HOME and _chosen.get_slice(":", 0) in ["seed", "potted"] else ""


## The satchel closes, and somebody goes and does something with what was chosen in it.
func _leave_with(kind: String, then: Callable) -> void:
	var id: String = game.hud.cloth.things[game.hud.cloth.chosen].id
	Recent.note(game.sim, kind, id)
	_touching = false
	game.hud.cloth.open = false
	game.hud.hush()
	if game.travel.seated:
		game.travel.leave()
	then.call(id)


## The nearest table with room for a dish or some flowers, or {}.
func _table_for(kind: String) -> Dictionary:
	var best := {}
	var near := INF
	for item: Dictionary in game.sim.state.home.items:
		if item.id in Shelf.TABLES and game.home.things.has(int(item.uid)) and Shelf.first_free(item, kind) >= 0:
			var gap: float = game.home.things[int(item.uid)].position.distance_to(game.person.position)
			if gap < near:
				near = gap
				best = item
	return best


func _set_table(kind: String, id: String) -> void:
	var table := _table_for(kind)
	if table.is_empty():
		return
	var uid := int(table.uid)
	game.walker.go(game.sim.cells(table.id, Sim.tile_of(table), int(table.turn)), true, func() -> void:
		var there: Dictionary = game.sim.by_uid(uid)
		if not there.is_empty() and Shelf.set_at(game.sim, there, Shelf.first_free(there, kind), kind, id):
			game.home.refresh()
			game.hands.thud("table", 0.6))


## A hut or a cottage that waits here with things in it, or {}. Only at home, where they can be put out again.
func _full_house(thing: Dictionary) -> Dictionary:
	if thing.kind != "stored" or thing.id not in Rooms.TOO_BIG or game.together.away.on() or game.mode == game.Mode.SHORE:
		return {}
	for house: Dictionary in game.sim.state.bag.stored_items:
		if Sim.look_key(house) == thing.key and Rooms.holds_any(game.sim, house):
			return house
	return {}


## All that is in it lies in the satchel by itself.
func _empty(house: Dictionary) -> void:
	Rooms.empty(game.sim, house, game.clock.now())
	game.sound.effect("page", 1.1, 0.6)
	game.hud.say(game.words.satchel.emptied % game.content.name_of(house.id).to_lower(), 5.0)
	fill()


func _what_to_do(thing: Dictionary) -> Dictionary:
	var says: Dictionary = game.words.satchel
	if thing.kind == CraftSteps.KIND:
		return {}
	if thing.kind == "dish":
		return {"says": says.drink if game.cooking.is_drink(thing.id) else says.eat}
	if thing.kind == "material":
		return {"says": says.make_with} if game.mode == game.Mode.HOME and not game.together.away.on() and game.sim.seen("made") and _known().any(func(id: String) -> bool: return game.content.objects[id].cost.has(thing.id) or Either.second(game.content, id).has(thing.id)) else {}  # Not for what only the workbench or a wall takes.
	if thing.kind == "lump":
		return {"says": game.words.sea_lumps.bench} if game.mode in [game.Mode.HOME, game.Mode.PROW] and not game.together.away.on() else {}
	if thing.kind == "broken":
		return {"says": game.words.plates.mend} if game.plate_finds.can_be_mended() else {}
	if thing.kind == "wool":  # Spun and knitted at the basket. Out here it is only counted.
		return {}
	if thing.kind == "rod":
		return {"says": game.words.fishing.here if game.shore else game.words.fishing.back} if game.shore or not game.together.away.on() else {}
	if game.together.away.on():
		return {"says": says.leave} if Friends.can_be_given(game.content, {"kind": thing.kind, "id": thing.id}) else {}
	if game.mode == game.Mode.SHORE and thing.kind == "stored" and SitAshore.TAKES.has(thing.id):
		return {"says": says[SitAshore.TAKES[thing.id]]}
	if game.mode == game.Mode.SHORE and thing.kind != "sew":  # Everything else is for the garden. Somebody met ashore can be dressed there.
		return {}
	if thing.get("short", "") != "":
		var twist := _twist_for(thing)
		if twist > 0:
			return {"says": says.twist % [twist, _twisted_word()], "twist": twist}
		return {"says": says.needs % thing.short.trim_suffix(" more"), "short": true}
	match thing.kind:
		"sew": return {"says": says.sew}
		"made": return {"says": says.begin if Sites.is_site(thing.id) else says.make}
		"seed", "potted": return {"says": says.plant}
		"stored", "keepsake": return {"says": says.place}
		"gift": return {} if giving.says(thing.id) == "" else {"says": giving.says(thing.id)}
	return {}


## The button was touched, or what it is about was touched again.
func _do() -> void:
	var cloth: Cloth = game.hud.cloth
	if mode == "cooking":
		game.cooking.start(true, many)
		return
	if mode == "home:dining":
		game.furniture.sets.dining.press()
		return
	if mode == "home:kitchen":
		game.furniture.sets.kitchen.press()
		return
	if cloth.chosen < 0 or cloth.act.is_empty():
		return
	var index := cloth.chosen
	var thing: Dictionary = cloth.things[index]
	if mode == "scarves":
		_touching = false
		_scarves().press(thing, "act")
		return
	if cloth.act.has("twist"):
		_twist(cloth.act.twist)
		return
	if thing.get("short", "") != "":
		if mode in ["", "making"] and thing.kind == "made" and thing.get("from", "") in Materials.ALL and not game.together.away.on():
			Carry.want(game.sim, Either.price(game.sim, thing.id), thing.id)
			open_stuff(thing.from, int(thing.cost[thing.from]))
		else:
			_refuse(thing, index)
		return
	if thing.kind == "lump":
		_touching = false
		game.sea_lumps.to_bench()
		return
	if thing.kind == "broken":
		_touching = false
		game.plate_finds.to_mend()
		return
	if thing.kind == "rod":
		_do_with_rod()
		return
	if thing.kind == "sew":
		_chosen = ""
		if mode == "dress":
			game.dressing.act_for(thing)
		else:
			game.dressing.act(thing)
		return
	if thing.kind == "material":
		_tell({"kind": "make"})
		return
	if thing.kind == "dish" and game.cooking.is_eating():
		game.hud.say(game.furniture.sets.dining.line("busy"), 4.0)
		return
	if game.mode == game.Mode.SHORE and thing.kind == "stored":
		_touching = false
		cloth.open = false
		for item: Dictionary in game.sim.state.bag.stored_items:
			if Sim.look_key(item) == thing.key:
				game.furniture.sets[game.content.objects[item.id].set].ashore(item)
				return
		return
	used(thing)
	if thing.kind == "dish":
		_touching = false
		game.cooking.eat(thing.id)
		return
	if game.together.away.on():
		_touching = false
		game.together.leave_gift(thing, index)
		return
	if thing.kind == "keepsake":
		_show_off()
		return
	if game.travel.seated and thing.kind != "gift":
		game.travel.leave()
	if thing.has("key"):
		game.sim.pick_stored(thing.key)
	_touching = false
	if thing.kind in ["seed", "potted"]:  # The tray stays for the next (planted).
		if game.hands.take_out(thing.kind, thing.id):
			game.arrange.put_near(into)
		return
	if thing.kind == "gift" and giving.asks(thing.id):
		giving.open(thing.id)
	elif thing.kind == "gift":
		cloth.open = false
		game.hands.hold_out(thing.id)
	else:
		var others := many - 1 if thing.kind == "made" else 0
		many = 1
		for i in others:  # They wait in the satchel, where the button for another finds them.
			game.sim.make(thing.id)
		if game.hands.take_out(thing.kind, thing.id):
			cloth.open = false
			game.arrange.put_near(into)
		if others > 0:
			game.hud.say(game.words.satchel.others % others, 5.0)


## Something out of the satchel is in the ground. The tray is there for the next one, low, with the same seed chosen or the
## one after it, until there are no more or the pot it was opened for is full. Not on the first visit, when a home has one.
func planted(kind: String, plant: Dictionary) -> void:
	var cloth: Cloth = game.hud.cloth
	var tile := Sim.tile_of(plant)
	var began: bool = _row.get("id", "") == plant.id and _row.tile + _row.way == tile
	_row = {"id": plant.id, "tile": tile, "way": game.arrange.row_on(plant, _row.way if began else Vector2i.ZERO)}
	var pot: Dictionary = game.sim.by_uid(into)
	var full: bool = not pot.is_empty() and not GardenBed.has_room(game.sim, pot)
	if full or not game.uses.has_to_plant() or game.sim.is_first_visit() or mode != "":
		cloth.open = false
		return
	var row := _row
	var of := only
	var pots := into
	var was_planting := planting
	var before := maxi(0, cloth.things.find_custom(func(t: Dictionary) -> bool: return t.kind == kind and t.id == plant.id))
	var was_open := cloth.open
	var slid := cloth.slide
	if not was_open:
		open("", "%s:%s" % [kind, plant.id])
		if not cloth.open:
			return
	only = of
	into = pots
	planting = was_planting
	_row = row
	_lay_out()
	var things: Array = cloth.things
	if planting and things.is_empty():  # What is left would not grow here.
		cloth.open = false
		return
	var at := things.find_custom(func(t: Dictionary) -> bool: return t.kind == kind and t.id == plant.id)
	if at < 0:  # That was the last of them. The next that could be planted, on from where it lay.
		for i in things.size():
			var j := (before + i) % things.size()
			if things[j].kind in ["seed", "potted"]:
				at = j
				break
	_chosen = _key(things[at]) if at >= 0 else ""
	_chosen_at = game.time()  # Touching it again plants another, like the button.
	_offer()
	cloth.begin(0)
	if at >= 0:
		cloth.slide = clampf(slid if was_open and at * Cloth.each() >= slid and (at + 1) * Cloth.each() <= slid + cloth.size.x - 20.0 else (at - 1) * Cloth.each(), 0.0, cloth.widest())


## Where the next of these goes, on in the row that was begun, or nowhere in particular.
func next_bed(id: String) -> Variant:
	var bed: Dictionary = game.sim.item_at(_row.tile) if _row.get("id", "") == id else {}
	if GardenBed.is_one(game.content, bed.get("id", "")):  # It fills from there on.
		for tile: Vector2i in [_row.tile] + UnderGlass.beds(game.sim, bed):
			if game.sim.can_plant(tile, -1, id):
				return tile
		return null
	return _row.tile + _row.way if _row.get("id", "") == id and _row.way != Vector2i.ZERO else null


## How many plumes and fronds would make up the long grass that this is short of, if that is all it is short of. Otherwise 0.
func _twist_for(thing: Dictionary) -> int:
	match thing.kind:
		"made": return 0 if Sites.is_site(thing.id) else Twist.enough_for(game.sim, _short_of(thing.id))
		"sew": return Twist.enough_for(game.sim, Wardrobe.short_of(game.sim, thing.id))
	return 0


## What they are called together, or by themselves where there is only one sort.
func _twisted_word() -> String:
	var here := Twist.FROM.filter(func(id: String) -> bool: return Twist.spare(game.sim, id) > 0)
	return game.words.satchel.fronds if here.size() != 1 else game.content.plants[here[0]].gift


## They become long grass, and what was chosen stays chosen.
func _twist(n: int, id := "") -> void:
	if not Twist.into_grass(game.sim, n, id):
		return
	var was := _chosen
	game.sound.effect("page", 1.3, 0.6)
	game.hud.say(game.words.satchel.twisted % n, 4.0)
	fill()
	_chosen = was
	_offer()


## At home it goes back on its foot. Ashore it is cast at the nearest ring.
func _do_with_rod() -> void:
	_touching = false
	game.hud.cloth.open = false
	if game.shore == null:
		game.pastimes.named("cup").bring_back()
	elif not game.pastimes.named("fishing").go_to_nearest():
		game.hud.say(game.words.fishing.no_water, 4.0)


func used(thing: Dictionary) -> void:
	Handy.used(game.sim, thing.kind, thing.id)
	if thing.kind != "made":
		Recent.note(game.sim, thing.kind, thing.id)


## A find goes on the nearest shelf or table with room, and which place on it is chosen there.
func _show_off() -> void:
	var best := {}
	var near := INF
	for item: Dictionary in game.sim.state.home.items:
		if item.id in ShelfView.FRAMES and game.home.things.has(int(item.uid)) and Shelf.first_free(item, "keepsake") >= 0:
			var gap: float = game.home.things[int(item.uid)].position.distance_to(game.person.position)
			if gap < near:
				near = gap
				best = item
	if best.is_empty():
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say(game.words.home.no_shelf, 5.0)
		return
	_touching = false
	game.hud.cloth.open = false
	if game.travel.seated:
		game.travel.leave()
	var uid := int(best.uid)
	game.walker.go(game.sim.cells(best.id, Sim.tile_of(best), int(best.turn)), true, func() -> void:
		if not game.sim.by_uid(uid).is_empty():
			game.shelf.open(game.sim.by_uid(uid)))


func _scarves() -> ScarfTray:
	return game.pastimes.named("knitting").tray


## Another tray in place of this one, for the same job, with something on it chosen: its kind and id, or "" for the first.
func turn_to(show: String) -> void:
	only = ""
	_crowded = false
	game.hud.cloth.most = 0
	game.hud.cloth.chips.slide = 0.0
	_lay_out_pocket()
	var things: Array = game.hud.cloth.things
	var at := maxi(0, things.find_custom(func(t: Dictionary) -> bool: return _key(t) == show))
	if not things.is_empty():
		_chosen = _key(things[at])
		_chosen_at = INF
		_offer()
		game.hud.cloth.slide = clampf((at - 1) * Cloth.each(), 0.0, game.hud.cloth.widest())


func _lay_out_pocket() -> void:
	_chosen = ""
	var cloth: Cloth = game.hud.cloth
	cloth.slide = 0.0
	cloth.down = 0.0
	cloth.glide = 0.0
	fill()


# --- Pictures --------------------------------------------------------------------------------------------------------


## A thing's picture, in the colour it has been given. It is painted the first time somebody looks for it.
func picture_of(id: String, dye := "") -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	var key := id if dye == "" else id + ":" + dye
	if not pictures.has(key) and not pictures.is_empty() and game.content.objects.has(id):
		pictures[key] = pictures.get(id)
		_to_paint.append([id, dye, key])
	return pictures.get(key)


## Two a frame, so that a pocket full of new things doesn't show as a stutter.
func _paint_some() -> void:
	for i in mini(2, _to_paint.size()):
		var one: Array = _to_paint.pop_front()
		_paint(one[0], one[1], one[2])


func _paint(id: String, dye: String, key: String) -> void:
	var pictures: Dictionary = game.hud.thumbs
	var meanwhile: Variant = pictures.get(key)
	pictures.erase(key)
	await Thumbs.add(pictures, game.look, self, key, Thumbs.thing_job(game.content, id, dye), meanwhile)
	var cloth: Cloth = game.hud.cloth
	for each: Dictionary in cloth.things + cloth.pages:
		if each.get("paint", id if dye == "" and each.kind in ["stored", "made"] and each.id == id else "") == key:
			each.picture = pictures.get(key)


## The books there are something in, in the order they stand: [id, name]. They are one page of the satchel together, and
## each has the others along its top. A new book goes here, and never along the top of the satchel, which has to fit.
func shelf() -> Array:
	var out := []
	if not game.together.away.on() and not Story.so_far(game.sim).is_empty():
		out.append(["story", game.words.story.title])
	if game.known.is_ready():
		out.append(["neighbours", "Who's who"])
	if game.sim.seen("made") or game.sim.seen("met_crab"):
		out.append(["book", "Crabs"])
	if not Wildlife.met(game.sim).is_empty():
		out.append(["animals", game.words.journal.title])
	if game.sim.seen("made"):  # What each plant is good for, also one that hasn't been picked.
		out.append(["plants", "Plants"])
	if not Tides.met(game.sim).is_empty():
		out.append(["tides", "The tide"])
	if not Kitchen.known(game.sim).is_empty():
		out.append(["recipes", "Recipes"])
	if Firing.knows(game.sim, Firing.MIX) or not Glazes.known(game.sim).is_empty():
		out.append(["glazes", "Glazes"])
	if GuestBook.has_any(game.sim):
		out.append(["guests", Friends.say_in("guest_book", "tab")])
	if not OutingPage.rows(game.sim).is_empty():
		out.append(["outings", Outings.data.words.book])
	return out


## Opens one of them, or the one that was read last.
func open_shelf(id := "") -> void:
	var there := shelf().map(func(b: Array) -> String: return b[0])
	if id == "":
		id = _read if _read in there else (there[0] if not there.is_empty() else "book")
	_read = id
	match id:
		"story": _open_page(StoryBook.new(game.crabs, game.hud._safe), id)
		"neighbours": game.known.open_page()
		"animals": game.wildlife.open_page()
		"tides": game.tides.open_page()
		"recipes": game.cooking.open_page()
		"glazes": _open_page(GlazePage.new(game.crabs, game.hud._safe), id)
		"plants": _open_page(PlantBook.new(game.crabs, game.hud._safe), id)
		"guests": game.together.guests.open_page()
		"outings": _open_page(OutingPage.new(game.crabs, game.hud._safe), id)
		_: game.crabs.open_book()


func _open_page(page: CrabBook, id: String) -> void:
	game.hud.close()
	game.sound.effect("page", 1.0, 0.8)
	game.crabs.book = page
	game.hud.show_page(page)
	page.stand_among(shelf(), id)


func _back_page() -> void:
	game.hud.cloth.pages.append({"kind": "back", "id": "back", "picture": null, "name": "Satchel"})


## These always show along the top, however much the satchel holds. No more than five, or they wouldn't all fit.
func _page(id: String, called: String) -> void:
	game.hud.cloth.pages.append({"kind": id, "id": id, "picture": game.hud.thumbs.get("parcel" if id == "wrap" else id), "name": called})


func add_dish(id: String) -> void:
	var left := Kitchen.bowls(game.sim, id)
	var word := "jar" if Kitchen.about(id).has("jam") else "bowl"
	_add("dish", id, game.cooking.picture(id), "one " + word if left == 1 else "%d %ss" % [left, word], Kitchen.about(id).name)


func add_seed(id: String) -> void:
	var count := int(game.sim.state.bag.seeds[id])
	_add("seed", id, game.hud.thumbs.get("seed:" + id), Cuttings.seed_word(id) if count == 1 else "%d %s" % [count, Cuttings.seed_word(id, count)], game.content.name_of(id))


func add_potted(id: String) -> void:
	var many := MakeSpace.potted(game.sim, id)
	var grown: bool = game.sim.is_grown(MakeSpace.next_potted(game.sim, id))
	_add("potted", id, _dug_up(id, grown), ("grown" if grown else "growing") if many == 1 else "%d plants" % many, game.content.name_of(id))


## A plant with its earth as it stood there, half grown or grown, so that it can't be taken for a seed or for what it bears.
func _dug_up(id: String, grown: bool) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	var key := ("plant:" if grown else "young:") + id
	if not pictures.has(key) and not pictures.is_empty():
		_paint_plant(id, grown, key)
	return pictures.get(key)


func _paint_plant(id: String, grown: bool, key: String) -> void:
	if grown:
		await Thumbs.add_plant(game.hud.thumbs, game.look, self, id)
	else:
		await Thumbs.add(game.hud.thumbs, game.look, self, key, Thumbs.young_job(id), null)
	for each: Dictionary in game.hud.cloth.things:
		if each.kind == "potted" and each.id == id:
			each.picture = game.hud.thumbs.get(key)


func add_gift(id: String) -> void:
	var count := int(game.sim.state.bag.gifts[id])
	var gift: String = game.content.plants.get(id, {}).get("gift", "something")
	_add("gift", id, game.hud.thumbs.get("gift:" + id), "picked" if count == 1 else "%d picked" % count, Sayings.capital(gift))


func add_keepsake(id: String) -> void:
	if Plates.is_one(id):
		_add("keepsake", id, _plate_picture(id), "kept", Plates.name_of(id))
		return
	_add("keepsake", id, game.hud.thumbs.get(id), "kept", KEPT.get(id, "Keepsake"))


## Something from the wheel that could stand on a shelf. `key` is that of its look.
func add_pot(key: String, thing: Dictionary) -> void:
	var dye := FurnitureModels.dye_of(thing)
	_add("stored", thing.id, picture_of(thing.id, dye), "yours", game.content.name_of(thing.id))
	game.hud.cloth.things[-1].merge({"key": key, "paint": thing.id if dye == "" else thing.id + ":" + dye})


## The picture and the name of something, as it lies in the satchel.
func face_of(kind: String, id: String, dye := "") -> Array:
	var pictures: Dictionary = game.hud.thumbs
	var called: String = game.content.name_of(id) if kind in ["seed", "potted", "stored"] else ""
	var picture: Texture2D = null
	match kind:
		"gift":
			picture = pictures.get("gift:" + id)
			called = Sayings.capital(game.content.plants.get(id, {}).get("gift", "something"))
		"seed": picture = pictures.get("seed:" + id)
		"potted":
			var plant := MakeSpace.next_potted(game.sim, id)  # None, when it comes from a friend or has just been given.
			picture = _dug_up(id, not plant.is_empty() and game.sim.is_grown(plant))
		"dish":
			picture = game.cooking.picture(id)
			called = Kitchen.about(id).name
		"stored": picture = picture_of(id, dye)
		"material":
			picture = pictures.get(id)
			called = STUFF.get(id, Sayings.capital(id))
		"keepsake":
			picture = _plate_picture(id) if Plates.is_one(id) else pictures.get(id)
			called = Plates.name_of(id) if Plates.is_one(id) else KEPT.get(id, "Keepsake")
		"carry":
			picture = pictures.get("carry:" + id, pictures.get("carry"))
			called = Favours.all()[id].carry
		"lump":
			var clean: bool = SeaFinds.is_clean(SeaFinds.lump(game.sim))
			picture = _find_picture(id) if clean else pictures.get("lump")
			called = SeaFinds.all()[id].name if clean else game.words.sea_lumps.name
		"broken":
			picture = _broken_picture(id)
			called = game.words.plates.name
		"wool": picture = GarmentShape.ball(Knitted.NATURAL, false)
		"rod":
			picture = pictures.get("rod_pail" if Fishing.has(game.sim, "pail") else "rod")
			called = "Rod"
	return [picture, SHORT_NAMES.get(called, called)]


## What the sea brought, clean and without its missing parts. Painted the first time it is laid out.
func _find_picture(id: String) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	if not pictures.has("found:" + id) and not pictures.is_empty():
		_paint_find(id)
	return pictures.get("found:" + id)


func _paint_find(id: String) -> void:
	var bare := {}
	for part: String in Finds.USUAL[id]:
		bare[part] = ""
	var mesh: ArrayMesh = Finds.own_mesh(id, JSON.stringify(bare))
	var box := mesh.get_aabb()
	await Thumbs.add(game.hud.thumbs, game.look, self, "found:" + id, [[mesh], box.size.length() * 0.85, box.end.y], game.hud.thumbs.get("lump"))
	if game.hud.cloth.open and mode == "":
		fill()


## A mended plate's picture is painted the first time it is laid out, as a dish's is.
func _plate_picture(id: String) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	if not pictures.has(id) and not pictures.is_empty():
		_paint_plate(id)
	return pictures.get(id)


func _broken_picture(id: String) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	if not pictures.has("broken:" + id) and not pictures.is_empty():
		_paint_broken(id)
	return pictures.get("broken:" + id)


func _paint_broken(id: String) -> void:
	await Thumbs.add(game.hud.thumbs, game.look, self, "broken:" + id, [[PlateModels.heap(id)], 0.60, 0.20], null)
	if game.hud.cloth.open and mode == "":
		fill()


func _paint_plate(id: String) -> void:
	await Thumbs.add(game.hud.thumbs, game.look, self, id, [[PlateModels.shown(FoodModels.plate(id))], 0.42, 0.36], null)
	if game.hud.cloth.open and (mode in ["", "shelf"] or mode.begins_with("home:")):
		fill()


func _add(kind: String, id: String, picture: Texture2D, under: String, called: String) -> void:
	game.hud.cloth.things.append({"kind": kind, "id": id, "picture": picture, "under": under, "name": SHORT_NAMES.get(called, called)})


func _short_of(id: String) -> Dictionary:
	var out := {}
	var cost := Either.price(game.sim, id)
	for m: String in cost:
		var gap := int(cost[m]) - Carry.at_hand(game.sim, m)
		if gap > 0:
			out[m] = gap
	return out.merged(Layered.short(game.sim, id))


static func list(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for m: String in cost:
		if m.begins_with(Layered.MARK):
			parts.append("%d %s" % [int(cost[m]), Layered.named(m, int(cost[m]))])
			continue
		var called: String = {"driftwood": "wood", "fibre": "grass", "wool": "rows of wool"}.get(m, m.replace("_", " "))
		parts.append("%d %s" % [int(cost[m]), called.trim_suffix("s") if int(cost[m]) == 1 and called in ["shells", "reeds", "planks", "bricks"] else called])
	return ", ".join(parts)


## Whether the finger that is down went down on the world while somebody is being dressed: it turns the view round them.
func _looks_round() -> bool:
	return mode in TRIES_ON and _from.y < game.hud.cloth.position.y and _pull < 0 and not _on_act and _on_more == "" and not _on_puller and not _on_help and _on_brew < 0


## Two fingers on the world meanwhile bring the view closer or further off. True if the event was for that.
func _two_look(event: InputEvent) -> bool:
	if not _pair.is_empty():
		if event is InputEventScreenDrag and _pair.has(event.index):
			var before := _spread_of_pair()
			_pair[event.index] = event.position
			var limit: Array = game.view.limits()
			if not limit.is_empty():
				_own_zoom = clampf(game.view.zoom * before / _spread_of_pair(), game.dressing.NEAREST, limit[1] * 0.6)
				game.view.zoom = _own_zoom
		elif event is InputEventScreenTouch and not event.pressed and _pair.has(event.index):
			_pair.clear()
			_finger = event.index
			lose_finger()
			_finger = -1  # The one that is still down has done its part, and letting go of it is no touch.
		return true
	if event is InputEventScreenTouch and event.pressed and _touching and event.index != _finger and _looks_round() and event.position.y < game.hud.cloth.position.y:
		_pair = {_finger: _at, event.index: event.position}
		return true
	return false


func _spread_of_pair() -> float:
	return maxf((_pair.values()[0] as Vector2).distance_to(_pair.values()[1]), 20.0)


func _touch(event: InputEvent) -> void:
	var cloth: Cloth = game.hud.cloth
	if menu.is_on():
		menu.touch(event)
		if event is InputEventScreenTouch and not event.pressed:  # That finger has gone, whoever it was for.
			_hold_nothing()
			_let_go()
		return
	if _two_look(event):
		return
	_pull = _pull if _pull < cloth.things.size() else -1  # Something may have been used up while the finger was on it.
	_page_on = _page_on if _page_on < cloth.pages.size() else -1
	if event is InputEventScreenTouch and event.pressed:
		if _touching and event.index != _finger:  # Another finger takes over. What the first was at ends here, or it would never end.
			lose_finger()
		_touching = true
		cloth.touched = true
		_finger = event.index
		_from = event.position
		_at = event.position
		_spent = false
		_slid = false
		_sizing = false
		_since = game.time()
		_page_on = cloth.page_at(event.position)
		_moved = absf(cloth.glide) > 120.0 and _page_on < 0  # A touch that stops a sliding cloth only stops it.
		if game.time() - _opened < 0.25 and game.hud.satchel.get_global_rect().has_point(event.position):  # The second of two quick ones on the satchel.
			_moved = true
		cloth.glide = 0.0
		_flick = 0.0
		_pull = cloth.at_point(event.position)
		var next := _next_seed() if event.position.y < cloth.position.y else {}
		if not next.is_empty():
			game.holding.press_next(event.position, next.kind, next.id)
		_on_act = cloth.act_has(event.position)
		cloth.act_held = _on_act
		_on_more = cloth.more_at(event.position) if not _on_act else ""
		_on_brew = cloth.brew_at(event.position)
		cloth.brew.held = _on_brew
		_on_puller = cloth.puller_has(event.position) and _on_brew < 0
		cloth.puller_held = _on_puller
		_on_help = not _on_puller and cloth.help_has(event.position)
		cloth.help_held = _on_help
		_on_chip = cloth.chip_at(event.position) if not _on_puller and not _on_help else -1
		cloth.chips.held = _on_chip
		cloth.more_held = _on_more
		cloth.held = _pull
		cloth.page_held = _page_on
		if _pull >= 0 or _page_on >= 0 or _on_chip >= 0 or _on_puller or _on_help:
			game.sound.effect("tap", 1.0, 0.5)
	elif event.index != _finger:
		return
	elif event is InputEventScreenDrag and _spent:
		return
	elif event is InputEventScreenDrag:
		_slid_at = game.time()
		_at = event.position
		var by: Vector2 = event.position - _from
		if by.length() > 8.0:
			game.holding.unpress()
			cloth.page_held = -1
			cloth.chips.held = -1
			cloth.brew.held = -1
			cloth.puller_held = false
			cloth.help_held = false
			if not (_on_act and cloth.act_has(event.position) or _on_more != "" and cloth.more_at(event.position) == _on_more):  # A thumb rolls a little on a button.
				_moved = true
				cloth.act_held = false
				cloth.more_held = ""
		var does := Pull.moves(cloth.spread, cloth.on_things(_from), by, cloth.down, _slid) if _from.y > cloth.position.y and cloth.can_spread() else ""
		if _looks_round():
			if _moved:
				game.view.spin(event.relative)
		elif cloth.lifted:
			if by.length() > PULL * 0.6 and _pull >= 0:
				var loose: Dictionary = cloth.things[_pull]
				var which := _pull
				_pull = -1
				cloth.held = -1
				cloth.lifted = false
				_spent = true
				_pull_out(loose, which)
		elif _sizing or does == "tray":
			_sizing = true
			_moved = true
			_pull = -1
			_page_on = -1
			cloth.drag(-event.relative.y)
			_flick = event.velocity.y
		elif does == "rows":
			_slid = true
			cloth.down = clampf(cloth.down - event.relative.y, 0.0, cloth.widest_down())
			_flick = event.velocity.y
		elif by.y > Tray.PULLED and by.y > absf(by.x) * 1.2 and _from.y > cloth.position.y:  # Pulled down out of the way.
			lose_finger()
			_touching = true
			_moved = true
			_roll_up()
			return
		elif _pull >= 0 and not cloth.spread and by.y < -PULL and -by.y > absf(by.x) * 0.8:
			var thing: Dictionary = cloth.things[_pull]
			var index := _pull
			_pull = -1
			cloth.held = -1
			_pull_out(thing, index)
		elif _page_on >= 0:
			cloth.page_slide = clampf(cloth.page_slide - event.relative.x, 0.0, cloth.widest_pages())
		elif _on_chip >= 0:
			cloth.chips.by(-event.relative.x)
		elif _from.y > cloth.position.y and not cloth.spread:
			cloth.slide = clampf(cloth.slide - event.relative.x, 0.0, cloth.widest())
			_flick = event.velocity.x
	elif event is InputEventScreenTouch:
		if game.time() - _slid_at > 0.15:
			_flick = 0.0
		if _moved and _pull >= 0 and cloth.open:
			cloth.glide = clampf(_flick, -3000.0, 3000.0)
		if _sizing:
			cloth.settle(-_flick)
			_keep_height()
		_hold_nothing()
		if not _moved and cloth.out > 0.6:
			if _on_act:
				_do()
			elif _on_more != "":
				_do_more(_on_more)
			elif _on_brew >= 0:
				game.furniture.sets.kitchen.take_out(_on_brew)
			elif _on_puller:
				_pull_up(not cloth.spread or cloth.pull.want < 0.9)
			elif _on_help and cloth.finds:
				_touching = false
				finder.open()
			elif _on_help:
				game.hud.say(cloth.help, 14.0)
			elif _page_on >= 0:
				_tell(cloth.pages[_page_on])
			elif _on_chip >= 0 and _on_chip < cloth.chips.all.size():  # A friend may have filled the pot meanwhile, and then there are none.
				game.sound.effect("page", 1.15, 0.5)
				show_shelf(cloth.chips.all[_on_chip].id)
				_say_of_shelf()
			elif _from.y < cloth.position.y:
				if _from.distance_to(Tray.closer_at(cloth.size.x, cloth.position.y)) <= Tray.CLOSER:  # Whatever lies behind that button.
					_roll_up()
				elif mode == "cooking" and not game.cooking.pot.is_empty() and game.hands.thing_at(_from).get("id", "") in ["fire_ring", "stove", "bread_oven"]:
					_do()
				elif mode == "shelf" and game.shelf.tap(_from):
					pass
				else:
					_roll_up()
			elif _pull >= 0 and mode in ["", "making"] and not cloth.price_at(_from).is_empty():
				var part := cloth.price_at(_from)
				open_stuff(part[0], part[1])
			elif _pull >= 0:
				_choose(cloth.things[_pull], _pull)
			elif cloth.pile_at(_from) >= 0:
				game.sound.effect("tap", 1.0, 0.5)
				var stuff: String = cloth.piles[cloth.pile_at(_from)][2]
				if mode in ["", "making"] and not game.together.away.on():
					open_stuff(stuff)
				else:
					_tell_stuff(stuff)
		_let_go()


## Everything in rows as high as it goes, or one row again.
func _pull_up(yes: bool) -> void:
	game.sound.effect("page", 1.1 if yes else 0.95, 0.6)
	game.hud.cloth.pull_up(yes)
	_keep_height()


## The player's own height for the satchel, in rows. It opens there the next time.
func _keep_height() -> void:
	var cloth: Cloth = game.hud.cloth
	if mode in ["", "making"]:
		game._keep_option("bag", cloth.pull.rows())


## A finger that rests on a thing gets it loose. What goes to a place at home is in the hand at once, and the tray is out of
## the way until it is let go. Let go where it was held, it is back in the tray, which is there again (Hands.let_go).
## Anything else can be pulled out of the rows then, which a finger slides otherwise.
func _loosen() -> void:
	var cloth: Cloth = game.hud.cloth
	if not _touching or not cloth.open or _pull < 0 or _moved or cloth.lifted or game.time() - _since <= LIFT:
		return
	var thing: Dictionary = cloth.things[_pull] if _pull < cloth.things.size() else {}
	if menu.has_for(thing):  # It is carried once the finger moves.
		menu.open(thing, _finger)
	elif _can_carry(thing):
		_lift_out(thing)
	elif cloth.spread:
		cloth.lifted = true
		game.buzz(0.2)


## The finger that holds it has moved on.
func carry_off(thing: Dictionary) -> void:
	_pull = game.hud.cloth.things.find_custom(func(t: Dictionary) -> bool: return _key(t) == _key(thing))
	if _pull < 0:
		return
	if _can_carry(thing):
		_lift_out(thing)
		return
	var index := _pull  # It says why not.
	spend_finger()
	_pull_out(thing, index)


func _lift_out(thing: Dictionary) -> void:
	var back := {"mode": mode, "only": only, "into": into, "planting": planting, "show": _key(thing), "thing": thing}
	var index := _pull
	_hold_nothing()
	_let_go()
	_touching = true
	_pull_out(thing, index, true)
	if game.hands.busy():
		game.hands.carrying.tray = back


func _can_carry(thing: Dictionary) -> bool:
	return mode in ["", "making"] and thing.get("kind", "") in ["seed", "potted", "stored", "made", "gift", "dish", "keepsake"] and thing.get("short", "") == "" \
			and game.mode == game.Mode.HOME and not game.together.away.on()


## It was held for a moment and let go where it lay, so the tray is as it was.
func come_back(was: Dictionary) -> void:
	if was.planting:
		open_to_plant(was.into, was.show)
	else:
		open(was.mode, was.show)
	if not game.hud.cloth.open:
		return
	if was.only != "":
		only = was.only
		_lay_out()
		_offer()
	into = was.into


func _roll_up() -> void:
	game.hud.cloth.open = false
	game.hud.hush()
	if mode == "cooking" and not game.together.sharing_pot():  # Nothing is cooked that nobody asked for.
		game.cooking.leave_pot()


## The finger on the cloth is gone without having let go.
func lose_finger() -> void:
	if _sizing:
		game.hud.cloth.settle()
		_keep_height()
	_hold_nothing()
	_let_go()


func _hold_nothing() -> void:
	var cloth: Cloth = game.hud.cloth
	cloth.held = -1
	cloth.page_held = -1
	cloth.act_held = false
	cloth.more_held = ""
	cloth.puller_held = false
	cloth.help_held = false
	cloth.chips.held = -1
	cloth.brew.held = -1
	cloth.lifted = false
	cloth.touched = false


## The seed or dug up plant that is chosen, or {}.
func _next_seed() -> Dictionary:
	if mode != "":
		return {}
	for t: Dictionary in game.hud.cloth.things:
		if _key(t) == _chosen and t.kind in ["seed", "potted"]:
			return t
	return {}


## A hold has done what this finger was for. Letting go does nothing more.
func spend_finger() -> void:
	_moved = true
	_spent = true
	_pull = -1


func _let_go() -> void:
	game.holding.unpress()
	_on_act = false
	_on_more = ""
	_on_brew = -1
	_on_puller = false
	_on_help = false
	_on_chip = -1
	_slid = false
	_spent = false
	_sizing = false
	_touching = false
	_pull = -1
	_page_on = -1


## Chosen, as if it had been touched.
func choose(key: String) -> void:
	_chosen = key
	_chosen_at = game.time()
	many = 1
	_offer()


## A touch on something. On a cloth laid out for a job, that does it. In the satchel and where things are made it is chosen:
## it says what it is, and the button over the tray does something with it. So does touching it again.
func _choose(thing: Dictionary, index: int) -> void:
	if thing.get("none", false):  # There is nothing to do with it but to find out about it.
		open_stuff(thing.id)
		return
	if mode in ["", "making", "scarves"] or thing.kind == "sew":  # Sewing uses things up, so it asks first too.
		if _chosen == _key(thing) and game.time() - _chosen_at > 0.35 and not game.hud.cloth.act.is_empty():
			_do()
		else:
			_chosen = _key(thing)
			_chosen_at = game.time()
			many = 1
			_offer()
			_tell(thing)
			if game.hud.cloth.more.has("details"):  # The rest of it is on the card.
				game.hud.shorten(LINES, where_from(thing.get("from", "")) if thing.get("short", "") != "" else "")
		return
	if thing.get("short", "") != "":
		_refuse(thing, index)
		return
	_chosen = ""
	match mode:
		"sewing": game.dressing.act(thing)
		"dress": game.dressing.act_for(thing)
		"hang": game.dressing.act_line(thing)
		"cooking": game.cooking.act(thing)
		"shelf": game.shelf.act(thing)
		"pot": game.together.act(thing)
		"bed": game.beds.act(thing)
		"wild": game.wild.act(thing)
		"raise": game.pastimes.named("raise").act(thing)
		Bringing.MODE: game.neighbours.bringing.act(thing)
		"field": game.field.act(thing)
		GiveTo.MODE: giving.act(thing)
		GiveTo.FOOD: giving.act_food(thing)
		HoldGround.PLACE, HoldGround.GROUND: game.holding.act(mode, thing)
		_: game.furniture.act(mode, thing)


func _refuse(thing: Dictionary, index: int) -> void:
	game.hud.cloth.refuse(index)
	game.sound.effect("tap", 0.7, 0.7)
	_say_short(thing)


## How many of what could be made are there already, so that nobody makes a second one by mistake. Not for what is laid in rows.
func _how_many(thing: Dictionary) -> String:
	if thing.kind != "made" or not game.content.objects.has(thing.id) or game.content.layer_of(thing.id) in [Content.GROUND, Content.LAND, Content.RIM]:
		return ""
	var out: int = Rooms.items(game.sim).filter(func(i: Dictionary) -> bool: return i.id == thing.id).size()
	var kept: int = game.sim.stored_count(thing.id)
	var has: Dictionary = game.words.satchel.has
	return (has.both.format({"n": out, "kept": kept}) if out > 0 and kept > 0 else has.out.format({"n": out}) if out > 0 else has.kept.format({"kept": kept}) if kept > 0 else "") + " " if out + kept > 0 else ""


## What else it could be made of, if that has been found before.
func or_else(id: String) -> String:
	var out: String = " " + game.words.satchel.or_else % list(Either.second(game.content, id)) if Either.is_known(game.sim, id) else ""
	for layer: String in Tailoring.layers(id):  # Only what is still missing from it.
		var name := "%s.%s" % [id, layer]
		var now := Tailoring.of_layer(game.sim, id, layer)
		if not Either.can_pay(game.sim, now) and now == Either.of(game.content, name, false):
			out += or_else(name)
	return out


## Where some material, or a thing somebody makes themselves, comes from. "" where nothing is known of it.
func where_from(kind: String) -> String:
	if kind.begins_with(Layered.MARK):
		return game.words.home.part_where.get(kind.trim_prefix(Layered.MARK), "")
	return game.where_from(kind) if kind in game.words.home.stuff else ""


## What it still needs, and where that comes from.
func _say_short(thing: Dictionary) -> void:
	if mode == GiveTo.MODE:
		giving.refuse(thing)
		return
	if thing.kind == "recipe":
		game.hud.say(game.words.recipes.short.format({"what": thing.short}), 5.0)
		return
	if thing.kind in ["made", "sew"]:
		Carry.want(game.sim, Either.price(game.sim, thing.id) if thing.kind == "made" else Tailoring.price(game.sim, thing.id), thing.id)
	var kind: String = thing.get("from", "")
	var known: bool = where_from(kind) != "" and not game.together.away.on()
	game.hud.say(("That still needs %s. %s" % [thing.short.trim_suffix(" more"), where_from(kind) if known else game.words.home.wool if kind == Tailoring.WOOL else ""]).strip_edges() + (or_else(thing.id) if thing.kind in ["made", "sew"] else ""), 7.0 if known else 4.0)


## `held` is for what may still be let go where it lay, and then hasn't been used.
func _pull_out(thing: Dictionary, index: int, held := false) -> void:
	if mode == "scarves":  # Nothing there is carried off. It says why itself, if something can't be done.
		_choose(thing, index)
		return
	if thing.get("short", "") != "":
		_refuse(thing, index)
		return
	if mode not in ["", "making"] and thing.kind != "dye" and not (thing.kind == "garment" and mode == "sewing"):
		_choose(thing, index)
		return
	if thing.kind in ["carry", "lump", "broken", "material", "rod", "wool", CraftSteps.KIND]:  # Somebody's parcel goes by itself when they are met, and wood is only used to make something.
		_tell(thing)
		return
	if game.together.away.on():
		if thing.has("key"):
			game.sim.pick_stored(thing.key)
		_touching = false
		game.together.leave_gift(thing, index)
		return
	if game.mode == game.Mode.SHORE:
		game.hud.cloth.refuse(index)
		game.hud.say(_not_here(thing), 4.0)
		return
	if game.travel.seated and thing.kind not in ["gift", "dish"]:
		game.travel.leave()
	if thing.has("key"):
		game.sim.pick_stored(thing.key)
	if game.hands.take_out(thing.kind, thing.id):
		if not held:
			used(thing)
		_touching = false
		game.hud.cloth.touched = false  # The finger is on what it carries now.
		game.hud.cloth.open = false
		tell_bare(thing, 0)  # It is in the satchel now, and goes back to what it was made of if it isn't put down.


## What wood or stone is for, and where there is more.
func _tell_stuff(kind: String) -> void:
	var says: String = game.words.home.stuff[kind]
	var where: String = "" if game.together.away.on() else game.where_from(kind)
	if where != "" and game.hud.fits(says + " " + where, LINES):  # Half of where it lies would send somebody the wrong way. The card has all of it.
		says += " " + where
	game.hud.say(says, 7.0)


## Before another hut or cottage is begun that could only be looked into, it says so. It can be built all the same.
func tell_bare(thing: Dictionary, more := 1) -> bool:
	if thing.kind != "made" or not Rooms.too_many(game.sim, thing.id, more):
		return false
	game.hud.say(game.words.sites.bare, 7.0)
	return true


## Why something can't be put down ashore. A seed or a dug-up plant can go into an empty bed, if there is one here that suits it.
func _not_here(thing: Dictionary) -> String:
	if thing.kind not in ["seed", "potted"]:
		return game.words.hints.only_home % game.crab_name()
	if thing.id in Cuttings.IN_WATER:
		return game.words.cuttings.water
	return game.words.hints.bed_here if game.beds.has_room(thing.id) or game.field.has_room(thing.id) else game.words.hints.plant_later


func _tell(thing: Dictionary) -> void:
	if thing.kind in ["knitting", "sewing"]:
		_touching = false
		if thing.kind == "sewing":
			_scarves().to_sewing()
		else:
			game.dressing.to_knitting()
		return
	if mode == "scarves":
		_scarves().tell(thing)
		return
	if thing.kind == "material":
		_tell_stuff(thing.id)
		return
	if thing.kind == CraftSteps.KIND:
		game.hud.say("%s. %s" % [game.content.name_of(thing.id), Opens.line(game.sim, game.words, thing.id)], 7.0)
		return
	if game.together.away.on() and thing.kind in ["gift", "seed", "potted", "stored"]:
		game.hud.say(Friends.say("satchel"), 4.0)
		return
	if game.mode == game.Mode.SHORE and thing.kind in ["gift", "seed", "potted", "stored", "made", "keepsake"]:
		game.hud.say(SeaFinds.about_keepsake(game.sim, game.words, thing.id) if thing.kind == "keepsake" else _not_here(thing), 4.0)
		return
	match thing.kind:
		"back":
			game.sound.effect("page", 1.0, 0.5)
			mode = ""
			only = ""
			_lay_out_pocket()
		"make":
			game.sound.effect("page", 1.1, 0.6)
			mode = "making"
			pocket = _pocket_open()
			_lay_out_pocket()
		"pocket":
			game.sound.effect("page", 1.15, 0.5)
			pocket = thing.id
			_lay_out_pocket()
		"book":
			_touching = false
			open_shelf()
		"looks":
			_touching = false
			game.dressing.open_looks()
		"hopes":
			_touching = false
			game.hopes.open_page()
		"friends":
			_touching = false
			game.together.open_page()
		"wrap":
			_touching = false
			game.together.giving.page.begin()
		"swap":
			_touching = false
			game.together.swapping.begin()
		"postcard":
			_touching = false
			game.postcards.open()
		"keepsake":
			game.hud.say(game.furniture.sets.dining.line("plate") if Plates.is_one(thing.id) else SeaFinds.about_keepsake(game.sim, game.words, thing.id), 7.0)
		"wool": game.hud.say(game.pastimes.named("knitting").tell_all(), 7.0)
		"rod":
			var words: Dictionary = game.words.fishing
			var who := Fishing.known_in_bucket(game.sim).map(func(f: Dictionary) -> String: return words.swap.format({"name": Wildlife.short(f.id, 0), "cm": int(f.cm)}))
			game.hud.say((words[["bag", "bag_pail", "bag_tub"][Fishing.vessel(game.sim)]] as String).format({"who": words.nobody if who.is_empty() else words.in_it.format({"who": "; ".join(who)})}), 6.0)
		"carry":
			game.hud.say(game.words.handed.carry.format({"who": Folk.name_of(Favours.all()[thing.id].to, game.sim)}), 5.0)
		"lump":
			var found: bool = SeaFinds.is_clean(SeaFinds.lump(game.sim))
			game.hud.say("%s %s" % [SeaFinds.all()[thing.id].clean, game.words.sea_lumps.mend] if found else game.words.sea_lumps.about, 6.0)
		"broken": game.hud.say(game.words.plates.about if game.plate_finds.can_be_mended() or game.mode == game.Mode.SHORE else game.plate_finds.no_bench(), 6.0)
		"dish":
			var away: bool = game.mode == game.Mode.SHORE or game.together.away.on()
			game.hud.say(game.cooking.would_do(thing.id) + ("" if away or game.rooms.on() else " " + (game.words.home.dish as String) % game.crab_name()), 6.0)
		"gift":
			game.hud.say(UsesOf.line(game.sim, game.words, thing.id, game.crab_name()), 5.0)
		"potted":
			game.hud.say(game.words.space.potted % game.content.name_of(thing.id).to_lower(), 5.0)
		"seed":
			game.hud.say(game.words.plants.get(thing.id, ""), 5.0)
		"sew":
			if thing.get("short", "") != "":
				_say_short(thing)
			else:
				game.hud.say(Wardrobe.about(thing.id).name + ".", 3.0)
		_:
			Patterns.shown(game.sim, thing.id)
			if thing.get("short", "") != "":
				_say_short(thing)
			elif tell_bare(thing):
				pass
			elif Sites.is_site(thing.id):
				game.hud.say(game.words.sites.begin.format({"wants": list(game.content.objects[Sites.of(thing.id)].cost)}), 6.0)
			else:
				game.hud.say((_how_many(thing) + game.words.objects.get(thing.id, "")).strip_edges(), 5.0)


# --- What there is none of --------------------------------------------------------------------------------------------


## Materials that there is none of, and that the player has had before or has seen asked for: in the price of something they
## know how to make, or of what stands on the wheel. Anything else stays a surprise.
func _asked_stuff() -> Array:
	var asked := {}
	for id: String in _known():
		asked.merge(Either.price(game.sim, id))
	for id: String in ["potters_wheel"]:
		if not Names.at_home(game.sim, id).is_empty():
			asked.clay = 1
	var shown := Materials.shown(game.sim)
	return Materials.ALL.filter(func(m: String) -> bool: return asked.has(m) and m not in shown and not Materials.SPECIAL.has(m))


## They lie after the rest under Materials, faint and with a nought. A touch says where they come from.
func _add_lacking() -> void:
	for m: String in Materials.shown(game.sim) + _asked_stuff():
		if Carry.at_hand(game.sim, m) == 0 and not Materials.SPECIAL.has(m):
			_add("material", m, game.hud.thumbs.get(m), "0", STUFF.get(m, Sayings.capital(m)))
			game.hud.cloth.things[-1].none = true


## A tab with next to nothing in it says how such things are come by.
func _say_of_shelf() -> void:
	var cloth: Cloth = game.hud.cloth
	var says: String = game.words.satchel.few.get(only, "")
	if says != "" and mode == "" and not game.together.away.on() and cloth.things.size() <= NEXT_TO_NOTHING:
		game.hud.say(says, 6.0)


## Every material they have had or have seen asked for, those they have some of first.
func known_stuff() -> Array:
	var all := Materials.shown(game.sim) + _asked_stuff()
	var some := all.filter(func(m: String) -> bool: return Carry.at_hand(game.sim, m) > 0)
	return some + all.filter(func(m: String) -> bool: return m not in some)


## What lies in the satchel, of every kind, without what could be made. The tray has to be closed.
func all_of_it() -> Array:
	var was := [mode, only, planting]
	mode = ""
	only = ""
	planting = false
	_lay_out()
	var out: Array = game.hud.cloth.things.filter(func(t: Dictionary) -> bool: return t.kind != "made")
	mode = was[0]
	only = was[1]
	planting = was[2]
	return out


## What they know how to make, where they are.
func can_be_made() -> Array:
	return _known().filter(func(id: String) -> bool: return not _is_for_outside(id))
