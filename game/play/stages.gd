class_name StagePlay
extends Node
## Building on at something large that stands already. The rules are in core/stages.gd. "Build on" lies beside the thing
## with whatever else can be done with it (play/arrange.gd), and opens a tray that is the same for all of them
## (play/stage_page.gd). Before its first stage is done it is a site, and play/sites.gd sees to it.

var game: Node
var page: StagePage
var _of := -1  ## What it is open for.
var _errand := -1  ## The walker's, when it opened.


func _init(main: Node) -> void:
	game = main


func can_build(thing: Dictionary) -> bool:
	return not thing.is_empty() and Stages.has(game.content, thing.id) and Stages.is_open(game.sim, thing)


## Something is done with it here for now. What comes next on it lies beside it. Later it is there when it is held.
func touched(thing: Dictionary) -> void:
	if can_build(thing):
		game.hands.keep_warm(int(thing.uid))


func open(thing: Dictionary) -> void:
	if page != null or game.hud.is_open() or game.hud.cloth.open or not can_build(thing):
		return
	game.walker.stop()
	_errand = game.walker.errand
	_of = int(thing.uid)
	var stage := Stages.next(game.content, thing)
	var n := Stages.built(thing) + 1
	page = StagePage.new(thing.id, game.words.stages, game.hud._safe)
	page.called = stage.name
	var goal: String = game.content.objects[thing.id].get("goal", "")
	if goal != "":  # What it is all for, before anything is paid.
		page.help = goal
		page.called = game.words.stages.step.format({"n": n - 1, "all": Stages.of(game.content, thing.id).size() - 1, "stage": stage.name})
	page.brings = stage.about
	page.cost = stage.cost
	page.kinds = stage.cost.keys()
	for m: String in stage.cost:
		page.there[m] = Stages.given(thing, m) + Stages.at_hand(game.sim, m)
	page.can_give = not Stages.could_give(game.sim, thing).is_empty()
	page.look = "%s~%d" % [thing.id, n]
	page.picture = _picture
	page.about = func(of: String) -> String: return game.words.stages.things[of] if Stages.is_part(of) else "%s %s" % [game.words.home.stuff[of], game.where_from(of)]
	page.list = func(wants: Dictionary) -> String: return Stages.list(game.content, wants)
	page.done.connect(close)
	page.put.connect(_put)
	page.can_see = game.house_look.can(thing)
	page.see.connect(func() -> void:
		close()
		game.house_look.open(thing, true))
	game.hud.hush()
	game.hud.framing = true
	game.hud.show_dial(false)
	game.hud.show_page(page)


func close() -> void:
	var was := page
	page = null
	if not is_instance_valid(was):
		return
	was.closing = true
	was.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.hud.show_page(null)
	was.create_tween().tween_callback(was.queue_free).set_delay(0.3)
	game.hud.framing = false
	game.hud.show_dial(game.mode != game.Mode.VISITING)


## Setting off somewhere puts the page away. The step they were in the middle of when it opened doesn't.
func _process(_dt: float) -> void:
	if page != null and (game.sim.by_uid(_of).is_empty() or game.walker.errand != _errand or game.mode != game.Mode.HOME):
		close()


## A stage is painted when it is first looked at.
func _picture(key: String) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	if ("~" in key or Stages.is_part(key)) and not pictures.has(key):
		var id := key.get_slice("~", 0)
		var mesh := ObjectModels.whole(PartBuilt.shown(id, key.get_slice("~", 1).to_int()))
		var size := Vector2(game.content.size_of(id, 0))
		var high := mesh.get_aabb().end.y  # A stage may be taller than the thing was.
		Thumbs.add(pictures, game.look, game, key, [[mesh], maxf(maxf(size.x, size.y), high * 1.1), high], null)
	return pictures.get(key)


func _put() -> void:
	var thing: Dictionary = game.sim.by_uid(_of)
	var stopped := Stages.stops(game.sim, thing)
	if stopped != "" and page.lacks().is_empty():
		page.help = game.words.stages[stopped]
		return
	close()
	game.walker.go(game.sim.cells(thing.id, Sim.tile_of(thing), int(thing.turn)), true, _build.bind(int(thing.uid)))


func _build(uid: int) -> void:
	var sim: Sim = game.sim
	var thing := sim.by_uid(uid)
	if thing.is_empty():
		return
	var stage := Stages.next(game.content, thing)
	var was := Stages.built(thing)
	if Stages.put_in(sim, thing, game.clock.now()).is_empty():
		return
	game.save()
	game.person.action = "hammer"
	for i in 3:
		game.sound.effect("knock", randf_range(0.9, 1.1), 0.8)
		await get_tree().create_timer(0.32).timeout
	if game.person.action == "hammer":
		game.person.action = ""
	if not game.home.things.has(uid) or game.sim != sim:
		return
	game.home.refresh()
	game.hands.puff(game.home.things[uid].global_position, 1.1)
	game.hands.thud(thing.id, 1.0)
	if Stages.built(thing) > was:
		game.sound.shimmer(3.0)
		game.hud.say(game.words.stages.done.format({"about": stage.about}), 6.0)
	else:
		game.hud.say(game.words.sites.more.format({"wants": Stages.list(game.content, Stages.wants(sim, thing))}), 4.5)
	touched(thing)  # For whoever has more to put in, or wants to know what comes after.
