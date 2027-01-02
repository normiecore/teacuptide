class_name Nipper
extends Node
## The small blue crab who lives on the giant one, talks to the player, and always knows something worth doing.
## What is worth doing comes from core/guide.gd. This decides where he stands, when he speaks and what the top line says.
## How he holds himself, and what he gets up to by himself, is in play/nipper_life.gd.
## He speaks when things are calm, briefly, never in a box, and never holds the game up. Touch him for another idea.
##
## When he may speak without being touched. All of it is kept here, so whoever adds something new needn't count:
## - An idea: the first time ever that it comes up in a home. After that the line at the top says it. See SILENT too.
## - Something that has just happened: later(). If he has said enough for now it waits with the small news.
## - Small news, and how things are coming along: sometime(). Three dots stand over him, and he tells when he is touched.
## - Somebody who is getting nowhere: once for each idea in a visit, and after the first visits once ever. Else he only points.
## Nothing says a thing the player can see for themselves. nipper_talk_test.gd holds him to it.

const BREATH := 5.0  ## Seconds after anybody else has spoken, at home, once someone knows the place.
const EARLY := 3  ## Visits before this one are the first, when more is new and he may say a little more.
const GAP := 14.0  ## Seconds between two things he says by himself, from the end of the one to the next.
const MOST := 3  ## That many things by himself in WINDOW seconds, once the first visits are over.
const WINDOW := 240.0
const HELLO := 20.0 * 3600.0  ## Whoever was away for less than this is waved to, without a word.
const ROOM := 10.0  ## Seconds nobody has said anything before a caption nobody asked for.
const LEDGE := 0.3  ## Height differences above this are jumped.
const STAYS := 40.0  ## Seconds an idea keeps its place when something newer comes up.
const LEADS_TO := {"berg": "ice", "tide_home": "tide", "lump_home": "lump", "pool_home": "pool", "dunes_home": "dunes", "burrows_home": "burrows", "beds_back": "beds"}  ## An idea at home, and the same one on the beach.
const CAME_FOR := {"kin_stuff": "kin_find"}  ## The same, where the page In mind goes by the first name.
const PASSING := ["ride", "wait", "rest", "show", "extra", "lift"]  ## Nothing is lost when these make way at once.
const SKIPS := {"look": 14.0, "sky": 22.0, "wear": 26.0, "choose": 60.0}  ## Nice to try, but nobody has to. He moves on after this many seconds.
const TIME_TO_TRY := 12.0  ## Seconds of the first walk in that must be left for something new to be brought up,
const NEARLY_IN := 3.0  ## and that are left when looking round makes way for the beach.
const LOOK_IN := [26.0, 50.0]  ## Seconds without getting anywhere before he looks in on the player, each time. Then he lets them be.
const PATIENT := 2.0  ## That much longer once the first visits are over.
const STILL := 4.0  ## Seconds without a touch before he may turn the view.
const LOOK_IN_SOON := 16.0  ## The first time, when it is a matter of finding something.
const LONGER := 9.0  ## Seconds more each time after that. Somebody half watching the news doesn't want telling at every shell.
const PUZZLED := [150.0, 300.0]  ## The same for a quest, which is there to be worked out: first the hint, and then he goes and stands by it.
const STAYS_BY := 60.0  ## Seconds he stays with somebody on a beach who was stuck, once he stays at home otherwise.
const SMALLER := 0.72  ## His size once he stays at home: that of the other small crabs.
const AWAY := 90.0  ## Seconds without a touch after which nobody is watching, and he keeps quiet.
const SILENT := ["wait", "rest", "ride", "extra", "hut_in", "boathouse_in", "bath_in", "below_in", "old_house_in"]  ## Ideas with nothing to explain. He says them only when he is asked.

var game: Node
var body: NipperModel
var life: NipperLife
var asleep: bool:  ## Fast asleep where he stands. A touch wakes him, and so does anything he has to say or do.
	get: return body.asleep
	set(on): life.sleep(on)
var idea := {}  ## What he is showing now.
var _all := []
var _since_bit := INF  ## Seconds since a bit more of a counted idea was done.
var _asked_where := []  ## At the seat or not, on a beach or not, when he last thought about it.
var _pick := 0  ## Which idea, once the player has asked for others.
var _picked_id := ""  ## The one they chose themselves, by its id. It keeps its place for as long as it can be done.
var _think := 0.0
var _calm := 0.0
var _since := 0.0  ## Seconds this idea has been the one.
var _told := 0
var _said_once := {}
var _greeting := ""  ## The last one, in the queue until there is a calm moment.
var _queue: Array[String] = []  ## Small things to say as soon as it is calm, before any idea.
var _only_at := {}  ## Those that are about something in sight, and where that was.
var _small_news: Array[String] = []
var news: Array[String] = []  ## What happened while the player was away, told first thing.
var _talking := 0.0
var _path: Array[Vector2i] = []
var _tile := Vector2i(1, 4)
var _move_in := 0.0
var _hop := 1.0
var _hop_from := Vector3.ZERO
var _rest := 0.0  ## Seconds of a small stop on the way.
var _time := 0.0
var _ride_line := 0
var _ride_in := 9.0
var _asks := 0  ## Touches on him one after the other.
var _own := []  ## When he last said something by himself, in seconds of play. The newest last.
var _own_ends := -INF
var _asked := false  ## This idea has already been explained by touching him.
var _asked_at := 0.0
var _step := ""  ## Which step of making or planting is being explained.
var _still := 0.0  ## Seconds since the player last got anywhere.
var _so_far := 0  ## A fingerprint of everything the player can change, to tell when they have.
var _looked_in := 0  ## How often he has looked in since then.
var _pointed := 0  ## How often he has pointed out something to find in this visit.
var _calling := 0.0  ## Seconds left of waving the player over.
var _wanted := false  ## Something is going on that is more important than a habit of his. News in passing is not.
var _chosen := false  ## Picked from the cloth or a page just now.
var _wonders := false  ## He has just said that he doesn't know what to call the player.
var _hush := 0.0  ## Seconds since anyone said anything.
var _chatted := {}
var _visit := 0  ## The visit he has said hello for.
var _task_for := ""  ## The key of the idea that _task is about.
var _task_at := 0.0
var _task := {}
var _helped := {}  ## How far they have been helped with each quest (Quests.Help), since the game was opened.
var _quiet := 0.0  ## Seconds to leave the player with something just finished.
var _last := ""  ## What he said last, so as not to say it twice running.
var _with := 0.0  ## Seconds he still stays on the beach he came to.
var _wanted_by := false  ## He came because they were stuck, so he goes once they are on their way.
var legs := NipperWalk.new(self)  ## Where he stands and how he gets there.
var voice := NipperWords.new(self)  ## When he says what.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	body = CreatureModels.nipper(game.look)
	game.add_child(body)
	body.visible = false
	life = NipperLife.new(self)
	game.chores.finished.connect(func(kind: String, id: String) -> void:
		if kind == "build":  # Time to look at it, and to read how to turn it.
			_quiet = 3.5
			life.admire()
		elif kind == "sow":
			_name_plant(id))


## Lifts him out of a home that is about to be cleared.
func step_off() -> void:
	if body and body.get_parent() != game:
		body.reparent(game, false)
	_path.clear()


## A home has been opened or started again.
func begin() -> void:
	_queue.clear()
	_only_at.clear()
	_small_news.clear()
	_said_once.clear()
	_helped.clear()
	_own.clear()
	_own_ends = -INF
	_pick = 0
	idea = {}
	_asked = false
	_told = 0
	_ride_line = 0
	_visit = 0
	_with = 0.0
	_think = 0.0
	_calm = 0.0
	body.reparent(game.home, false)
	body.visible = game.sim.seen("nipper") or not game.sim.seen("water")
	_hop = 1.0
	body.flying = false
	life.stop()
	_place(_beside(Vector2i(3, 5)) if game.sim.seen("water") else Vector2i(2, 4))


func _place(tile: Vector2i) -> void:
	_tile = tile
	_path.clear()
	body.position = _middle(tile)


## Once the first hour is over he lives at home and no longer walks along: he comes to a beach only for the story, or to
## somebody who has been stuck there for some minutes, and goes again. At home he speaks when he is touched.
func stays_home() -> bool:
	return Story.has_ended(game.sim, 0)


## Whether he is where the player is. Not while they are on a beach and he has stayed up there.
func is_here() -> bool:
	return game.shore == null or body.get_parent() != game.home


## Down to the beach for a while, if he isn't there. For what the story has him say.
func come(seconds := 14.0) -> void:
	if game.shore != null and stays_home():
		_with = maxf(_with, seconds)
		legs.come_down()


## Whether he sits beside the player on the front seat.
func sits_along() -> bool:
	return game.travel.seated and not stays_home()


## Whether he has gone up to something the player asked him about, or is stuck with, instead of sitting where he likes.
func _is_needed() -> bool:
	return not stays_home() or game.shore != null or _looked_in > 0 or _asked and _time - _asked_at < 20.0


## Where the player is: the beach, or home.
func _ground() -> Node3D:
	return game.shore if game.shore else game.home


## Where he stands, or will in a moment.
func stands_at() -> Vector3:
	if not is_here():
		return body.global_position
	return body.get_parent().global_transform * _middle(_path[-1] if not _path.is_empty() else _tile) if body.get_parent() else Vector3.INF


func _middle(tile: Vector2i) -> Vector3:
	return game.shore.at(tile) if game.shore else game.home.tile_middle(tile)


func _open(tile: Vector2i) -> bool:
	return (game.shore.can_walk(tile) if game.shore else game.open_at_home(tile)) and tile != game.walker.tile and not _crablets().has(tile) and not game.crabs.tiles().has(tile) and not game.whereabouts.tiles().has(tile)


## Whether a wall stands between him and the tile this way.
func _is_walled(way: Vector2i) -> bool:
	return game.shore == null and not House.can_cross(game.here_sim(), _tile, way)


## Whether he is down on the ground, and not on somebody's hat, on the front seat or out of sight.
func _on_foot() -> bool:
	return body.visible and is_here() and body.get_parent() != game.person and not sits_along()


## The tiles that are his, for the small crabs to keep off: where he stands and, if `ahead`, where he is going.
func tiles(ahead := true) -> Dictionary:
	if not _on_foot():
		return {}
	var out := {_tile: true}
	if ahead and not _path.is_empty():
		out[_path[0]] = true
		out[_path[-1]] = true
	return out


## Where he is and where his next step goes, in the space he walks about in. Nothing while he is not down there.
func place() -> Dictionary:
	if not _on_foot():
		return {}
	var goes := not _path.is_empty()
	return {"at": body.position if _hop >= 1.0 else _middle(_tile), "to": _middle(_path[0]) if goes else _middle(_tile), "moves": goes}


## Where the crablets are. They are small and he would tread on them.
func _crablets() -> Dictionary:
	if game.shore:
		if not game.shore.animals.has("crablets"):
			return {}
		var t: Vector2i = game.shore.spot("crablets")
		return {t: true, t + Vector2i(1, 0): true, t - Vector2i(1, 0): true}
	return game.home.crablet_tiles()


## Tiles he goes round.
func _busy_tiles() -> Dictionary:
	return game.walker.way_ahead().merged(_crablets()).merged(game.crabs.tiles()).merged(game.tides.pelican_tile()).merged(game.whereabouts.tiles())


## Climbs into view for the first time, up the ladder.
func arrive() -> void:
	_tile = _beside(Vector2i(4, 5))
	_hop_from = game.home.to_global(Home.LADDER + Vector3(0, -0.6, 0.9))
	_hop = 0.0
	body.wave(2.0)
	life.glad()


## Whether a touch is on him rather than on something beside him.
func touched_by(at: Vector2, thing := {}) -> bool:
	if not body.visible or not is_here() or body.get_parent() == game.person:
		return false
	var gap: float = game.screen_gap(head(), at)
	if not thing.is_empty() and game.home.things.has(int(thing.uid)):
		if game.screen_gap(game.home.things[int(thing.uid)].global_position + Vector3(0, 0.3, 0), at) < gap or game.hands.hides(head()):
			return false
	return gap < 30.0


func is_talking() -> bool:
	return _talking > 0.0


func head() -> Vector3:
	return body.global_transform * Vector3(0, 0.4, 0)


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_time += dt
	_talking -= dt
	_quiet -= dt
	if not body.visible:
		return
	_with -= dt
	if _wanted_by and _still <= 0.0:  # They are getting on again.
		_wanted_by = false
		_with = minf(_with, 5.0)
	_stand(dt)
	if is_here():
		life.step(dt)
	var asleep: bool = game.mode in [game.Mode.WAKING, game.Mode.NAMING]
	if asleep:
		game.hud.set_goal("")
		game.hud.cog_wants = 0.0
		return
	if game.quiet.hushes():  # Someone is sitting quietly, or busy with something small. He keeps them company.
		_calm = 0.0
		_still = 0.0
		return
	_think -= dt
	if _think <= 0.0:
		_think = 0.4
		_rethink()
	elif _think <= dt and not idea.is_empty() and _time - _task_at > 0.6:  # Worked out one picture before the rest, so that no picture waits for both.
		_task_for = ""
		task_of(idea)
	_since += dt
	_since_bit += dt
	var doing: bool = game.hud.cloth.open or game.build.on or game.hands.busy() or game.travel.busy or game.chores.busy() or game.crabs.busy() or game.story_play.is_busy() or _quiet > 0.0 \
			or game.mode in [game.Mode.MOVING, game.Mode.LOOKING] or game.bank_shells.on() or game._whale_t >= 0.0 or game.person.action in ["water", "pick", "dig"]
	_wanted = doing or not _queue.is_empty()
	var busy: bool = doing or _worth_watching() or game.hud.toast_text() != "" or game.hud.is_open() or game.arrivals.is_showing()
	_calm = 0.0 if busy else _calm + dt
	_hush = 0.0 if game.hud.toast_text() != "" else _hush + dt
	_calling -= dt
	if _calling > 0.0 and fmod(_calling, 1.5) < dt:
		body.wave(1.2)
		_hop_up()
	if not busy and game.travel.untouched < AWAY:
		_still += dt
		_look_in()
	_talk(dt)
	_coach(dt)
	if SKIPS.has(idea.get("id", "")) and _since > SKIPS[idea.id] and not busy and not (idea.id == "look" and game.coming_in_for() > NEARLY_IN):
		game.sim.mark_seen({"look": "turned", "sky": "sky", "wear": "dressed", "choose": "hopes"}[idea.id])


## Something out there is better than anything he has to say, so he watches it too: dolphins, a sky full of jellyfish,
## lights in the caves, people with something going on between them, or the seal while someone sits by it. A
## scene stands still while the player is busy with something quiet of their own.
func is_watching() -> bool:
	return _worth_watching()


func _worth_watching() -> bool:
	return game.tides.is_showing() or game.stories.is_showing() or not game.scenes.now.is_empty() and not game.pastimes.is_on() \
			or game.chill.on_ice() and game.person.action == "floor" and game.walker.tile == Iceberg.BESIDE_SEAL


func _key(of: Dictionary) -> String:
	return "%s %s %s" % [of.get("id", ""), of.get("uid", -1), of.get("words", {}).get("thing", of.get("words", {}).get("place", ""))]


func _rethink() -> void:
	var sim: Sim = game.sim
	_all = Guide.ideas(sim, game.clock.now())
	if not _was_told(""):  # A home from before he kept count has heard of what there is to do in it now.
		knows("")
		if int(sim.state.visit.number) >= EARLY:
			for each: Dictionary in _all:
				knows(_name_of(each))
	if game.is_coming_in():  # The first walk in to Long Sand. There is no beach to go down to yet.
		var time: bool = game.coming_in_for() > TIME_TO_TRY or idea.get("id", "") == "wear"  # Nothing is begun that the beach would cut short.
		_all = _all.filter(func(i: Dictionary) -> bool: return i.id in ["look", "pick", "water", "water_some", "rest"] or i.id == "wear" and time)
	elif sim.is_walking() and int(sim.state.crab.walks) == 0 and not sim.seen("turned"):  # How to look round comes before where it is going.
		_all = _all.filter(func(i: Dictionary) -> bool: return i.id == "look") + _all.filter(func(i: Dictionary) -> bool: return i.id != "look")
	if game.shore and game.crabs.waiting_tile().x <= -90:  # Whoever waits at this beach keeps away while the one from the iceberg is here.
		_all = _all.filter(func(i: Dictionary) -> bool: return i.id != "shell")
	if not game.sea_lumps.can_be_fetched():
		_all = _all.filter(func(i: Dictionary) -> bool: return i.id not in ["lump", "lump_home"])
	if game.travel.seated:  # Up here, where to go comes first, unless it has just brought them somewhere new.
		var about_going := func(i: Dictionary) -> bool: return i.id in ["new_beach", "ride", "travel", "see", "see_again"] or i.id == "give" and idea.get("id", "") == "give"  # They came up to give it something.
		_all = _all.filter(about_going) + _all.filter(func(i: Dictionary) -> bool: return not about_going.call(i))
	_stay_with_it()
	var top: Dictionary = _all[0]
	_notice_progress()
	_greet()
	# Something new to do takes over from whatever he was asked about.
	var at: int = _all.map(_key).find(_key(idea))
	if _chosen:  # It may stand elsewhere among them than when it was picked.
		_pick = maxi(at, 0)
		_chosen = false
	elif at != _pick or _pick >= _all.size():
		_pick = 0
	var now: Dictionary = _all[_pick] if _pick > 0 else top
	if game.travel.seated and now.id in ["travel", "see", "see_again"]:
		now = now.duplicate()
		now.id = "show"
	if _key(now) != _key(idea):
		if not idea.is_empty() and _pick == 0:
			if _is_done(idea):
				game.hud.warm_goal(_goal_line(idea, int(idea.need)))
			_praise(idea.id)
		_since = 0.0
		_since_bit = INF
		_told = 0
		_move_in = 0.0
		_asked = false
	idea = now
	show_line()
	var here := where_now()
	if not (here.home and sim.is_walking()) and not game.travel.busy and game.mode not in [game.Mode.MOVING, game.Mode.LOOKING]:  # Once it can be seen.
		game.hud.arrived.at("%s %s" % [here.place, here.say], here.say)
	game.hud.cog_wants = float(idea.id == "sky" and game.ideas_on)


## The line at the top, unless what it would say has still to arrive (play/arrivals.gd).
func show_line() -> void:
	var held: bool = game.arrivals.holds(idea, _key(idea))
	var row := _row(idea)
	_say_where(row)
	game.hud.set_goal(_goal_line(idea, int(idea.have)) if game.ideas_on and not held else "", row)
	Faces.paint(game, row.face, game.hud.note)
	game.hud.note.cue = _cue() if not game.sim.seen("read" if game.hopes.is_ready() else "went") else ""


## Where the player is, by name: {say, short, place, home}. `short` is for a narrow screen.
func where_now() -> Dictionary:
	var said: Dictionary = game.words.mind
	var sim: Sim = game.sim
	if game.together.away.on():
		var theirs: String = said.friends_home.format({"host": game.together.host_name()})
		return {"say": theirs, "short": theirs, "place": "", "home": false}
	if sim.ashore:
		var name: String = game.content.name_of(sim.here())
		return {"say": name, "short": name, "place": sim.here(), "home": false}
	return {"say": said.home if sim.is_walking() else said.home_at.format({"place": game.content.place_in(sim.state.crab.place)}), "short": said.home, "place": "", "home": true}


## Over the line stands where they are, always. If what comes next is somewhere else, it says where.
func _say_where(row: Dictionary) -> void:
	var at := where_now()
	var said: Dictionary = game.words.mind
	row.here = at.say
	row.short = at.short
	row.list = game.hopes.is_ready() and idea.id != "sky"
	row.where = ""
	var far: String = ""
	if row.place == said.home:
		far = "" if at.home else said.home
	elif row.place != "" and row.place != at.say and not (row.head + row.next).to_lower().contains(row.place.trim_prefix("The ").to_lower()):
		far = said.stands.format({"place": "the " + row.place.substr(4) if row.place.begins_with("The ") else row.place})
	if far == "":
		return
	if row.next != "":
		row.next += ", " + far.left(1).to_lower() + far.substr(1)
	else:
		row.where = far


func key_now() -> String:
	return _key(idea)


func row_of(of: Dictionary) -> Dictionary:
	return _row(of)


## Seconds in which nothing has been going on.
func calm_for() -> float:
	return _calm


## Something new to do comes from him, so he is seen to have noticed it.
func points_out() -> void:
	_hop_up()
	body.wave(1.2)


## An idea as the line shows it (ui/guide_note.gd). `text` is what to do. Where that is a step of what somebody needs, `head`
## is what they need and `next` is the step.
func _row(of: Dictionary) -> Dictionary:
	var text := _fill(game.words.guide[of.id].goal, of)
	var out := {"key": _key(of), "text": text, "head": text, "kind": IdeaKinds.of(of), "have": int(of.have), "need": int(of.need), "from": _from(of), "place": "", "next": "", "face": ""}
	var task := task_of(of)
	var whose := _made_for(of)
	if task.is_empty() and not whose.is_empty():  # Before it has been marked out.
		out.merge({"head": whose.line, "face": whose.who, "next": _next(text), "place": game.words.mind.home}, true)
	elif task.is_empty() and of.id in ["see_again", "story_here"]:
		var left := _left_at(of.get("to", game.sim.state.crab.place))
		if left != "":
			out.merge({"head": left, "next": _next(text)}, true)
	if not task.is_empty():
		var to := Tasks.leads_to(game.sim, task, of.id)
		out.face = to.who
		out.place = game.words.mind.home if to.home else game.content.name_of(to.place) if to.place != "" else ""
		var next := ""
		if Quests.is_one(game.words, of.id):  # Its own line says it all.
			pass
		elif Favours.all().has(task.id):
			out.head = task.title
			next = Tasks.next_step(task).get("text", "")
		elif task.get("need", false) or task.id in [Tasks.LUMP, "sock", "big_shell"]:
			out.head = task.title
			next = text
		elif Quests.is_for_home(task):
			out.head = game.words.mind.home_quest
			next = text
		elif task.id.begins_with("kin_") or task.id.begins_with("young_"):
			out.head = task.title
			next = text
		if next != "" and next != out.head:
			var step := Tasks.next_step(task) if Favours.all().has(task.id) else {}
			var need: int = step.get("need", 0) if not step.is_empty() else int(of.need)
			var have: int = step.get("have", 0) if not step.is_empty() else int(of.have)
			out.next = _next(next)
			out.have = have
			out.need = need
	out.names = Names.spans(out.head, _names_in(of))
	return out


func _next(step: String) -> String:
	return game.words.mind.next.format({"step": step.left(1).to_lower() + step.substr(1)})


## Who would be glad of the large thing the player picked, as in Quests.made_for, or {}.
func _made_for(of: Dictionary) -> Dictionary:
	var hope: String = game.sim.state.hope
	var it := Quests.made_for(game.sim, Hopes.id_of(hope)) if of.id in ["hope_begin", "hope_make", "hope_build"] and Hopes.kind_of(hope) == "build" else {}
	return it if it.has("line") else {}


## What was left open at a landing or behind it, in words, for a line that would otherwise only name the place.
func _left_at(landing: String) -> String:
	for task: Dictionary in Tasks.open(game.sim, game.words):
		var idea: String = Tasks.next_step(task).get("idea", "")
		if game.content.places.has(task.place) and game.content.landing_of(task.place) == landing and Quests.is_one(game.words, idea):
			return _fill(game.words.guide[idea].goal, {"id": idea})
	for idea: Dictionary in Guide.left_there(game.sim, landing):  # The string, the plug and the great shell aren't in the list.
		if Quests.is_one(game.words, idea.id):
			return _fill(game.words.guide[idea.id].goal, {"id": idea.id})
	return ""


## The task in the list (core/tasks.gd) that an idea is a step of, or {}. Working all of them out takes a moment, so it is
## kept until there is another idea, and for a second at most.
func task_of(of: Dictionary) -> Dictionary:
	var key := _key(of)
	if _task_for != key or _time - _task_at > 1.0:
		_task_for = key
		_task_at = _time
		_task = _find_task(of)
	return _task


func _find_task(of: Dictionary) -> Dictionary:
	if of.is_empty() or not game.sim.seen("made") or game.together.away.on() or game.is_coming_in():
		return {}
	var id: String = LEADS_TO.get(of.id, of.id)
	var open := Tasks.open(game.sim, game.words)
	if id.begins_with("hope_"):  # What is kept at the top.
		for task: Dictionary in open:
			if task.pin != "" and task.pin == game.sim.state.hope:
				return task
		return {}
	var out := {}
	for task: Dictionary in open:
		if task.id in ["kin_%d" % int(of.get("uid", -1)), id]:
			return task
		if out.is_empty() and task.steps.any(func(s: Dictionary) -> bool: return not s.done and s.idea == id):
			out = task
	return out


## What the line shows, as the first in the list: the task it is a step of, or a task made of nothing but itself.
func at_hand() -> Dictionary:
	if idea.is_empty() or idea.id in NOT_IN_LIST:
		return {}
	var task := task_of(idea)
	if not task.is_empty():
		return task.merged({"idea": idea}, true)
	var place: String = Tasks.HOME if not game.sim.ashore else game.sim.here()
	var row := _row(idea)
	return {"id": HopePage.NOW, "place": place, "kind": IdeaKinds.of(idea), "title": row.head, "note": _made_for(idea).get("why", ""), "who": row.face, "steps": [], "when": 0.0, "pin": "", "done": false, "idea": idea}


## Where an idea that somebody brought up belongs, for the small words over it: who asked and where they are, or where an
## animal was met. "" for any other.
func _from(of: Dictionary) -> String:
	var said: Dictionary = game.words.mind
	if Quests.is_one(game.words, of.id):
		return game.words.guide[of.id].get("from", "")
	if of.id in ["hope_favour", "hope_tell"]:
		var f := Hopes.favour(game.sim, Hopes.id_of(game.sim.state.hope))
		if not f.is_empty() and f.place != "":
			return said["for"].format({"who": Folk.name_of(f.who, game.sim).get_slice(",", 0), "place": game.content.place_in(f.place)})
	if Guide.MET_AT.has(of.id) and game.sim.been_to(Guide.MET_AT[of.id]):
		return said.from.format({"place": game.content.place_in(Guide.MET_AT[of.id])})
	return ""


## The key of the first of these ideas that there is just now, for choose(), or "".
func key_of(ids: Array) -> String:
	for of: Dictionary in _all:
		if of.id in ids:
			return _key(of)
	return ""


func idea_of(key: String) -> Dictionary:
	for of: Dictionary in _all:
		if _key(of) == key:
			return of
	return {}


## The line has been touched. The list opens at it. In the first minutes there is no list, and they are simply taken there.
func touched_line() -> void:
	touched(game.hud.note.shown.get("key", ""))


func touched(key: String) -> void:
	var at := _all.find_custom(func(i: Dictionary) -> bool: return _key(i) == key)
	if key != _key(idea):
		if at < 0:
			return
		_take_up(at)
	if idea.id == "sky" or not game.hopes.is_ready():
		choose(key)
		return
	game.arrivals.know(idea)
	game.hopes.open_page()


## Picked from the list, or touched before there is one. He shows that one, as if he had been asked about it, and the player
## sets off there. By now it may have been done.
func choose(key: String) -> void:
	var at := _all.find_custom(func(i: Dictionary) -> bool: return _key(i) == key)
	if key != _key(idea):
		if at < 0:
			return
		_take_up(at)
	if idea.id == "sky":  # That is where the four of them are.
		game.tell_us.look()
		game.open_settings()
		return
	game.arrivals.know(idea)
	_asked = false
	ask(true, true)


# --- Quests -----------------------------------------------------------------------------------------------------------


func help_with(id: String) -> int:
	return _helped.get(Quests.same(id), Quests.Help.NONE)


func help(id: String, how: int) -> void:
	_helped[Quests.same(id)] = maxi(how, help_with(id))


## Whether where he stands or looks would give away what they are still working out.
func keeps_it_to_himself() -> bool:
	var said := Quests.about(game.words, idea.get("id", ""))
	return not said.is_empty() and not said.has("go") and idea.at != "beach" and help_with(idea.id) < Quests.Help.SHOWN


## From its page: off to where it is, if it is still there to do.
func go_to_it(key: String) -> void:
	var at := _all.find_custom(func(i: Dictionary) -> bool: return _key(i) == key)
	if at < 0:  # Done in the meantime. A page that closes and nothing more looks broken.
		say(game.words.mind.look)
		return
	_take_up(at)
	_asked = false
	ask(true, true)


## The hint for what is at hand, or what it takes where that is no secret.
func _hint() -> String:
	var lines: Dictionary = game.words.guide[idea.id]
	return lines.plain if lines.get("open", false) else lines.stuck


## Somebody has got no further with it for some minutes.
func _look_in_on_quest() -> void:
	if _looked_in >= PUZZLED.size() or _still < PUZZLED[_looked_in] or _calm < 0.9 or not _queue.is_empty() or _told == 0:
		return
	if help_with(idea.id) == Quests.Help.NONE:
		if _has_said_enough():
			return
		help(idea.id, Quests.Help.HINT)
		_come_to_help()
		_hop_up()
		_say_unasked(_hint())
	elif help_with(idea.id) == Quests.Help.HINT:
		help(idea.id, Quests.Help.SHOWN)
		_come_to_help()
		_move_in = 0.0
		_calling = 6.0
		life.show_place()
	_still = 0.0
	_looked_in += 1


func _come_to_help() -> void:
	come(STAYS_BY)
	_wanted_by = true


func _take_up(at: int) -> void:
	_pick = at
	_chosen = true
	idea = _all[at]
	_since = 0.0
	_picked_id = idea.id


## This one is at the top from now on, as if they had picked it, and nothing is said about it. The name is all that is needed.
func choose_idea(id: String) -> void:
	_rethink()
	var at := _all.find_custom(func(i: Dictionary) -> bool: return i.id == id)
	if at >= 0:
		_take_up(at)
		game.arrivals.know(idea)
		show_line()


## What was kept at the top goes there at once, before anything the game would have shown first. Returns whether it is one
## of the things that can be done where they are.
func put_first(of: Dictionary) -> bool:
	if of.is_empty():
		return false
	_rethink()
	var at: int = _all.map(_key).find(_key(of))
	if at < 0:
		return false
	_take_up(at)
	game.arrivals.know(idea)
	show_line()
	return true


## Something newer may matter more, but not in the middle of what he just asked for. That stays first while it can still
## be done, for a while after he brought it up and after each bit of it that gets done.
func _stay_with_it() -> void:
	var where := [game.travel.seated, game.sim.ashore]
	var same: bool = where == _asked_where
	_asked_where = where
	var here: String = LEADS_TO.get(idea.get("id", ""), CAME_FOR.get(idea.get("id", ""), ""))
	if not same and game.sim.ashore and here != "":  # What they came down here for.
		var found: int = _all.find_custom(func(i: Dictionary) -> bool: return i.id == here)
		if found >= 0 and _picked_id == idea.id:
			_picked_id = here
		if found > 0:
			_all.push_front(_all.pop_at(found))
	if not same and game.sim.ashore:
		var meant: int = _all.map(_key).find(game.hopes.came_for())
		if meant > 0:
			_all.push_front(_all.pop_at(meant))
	if not same and not game.sim.ashore and not game.travel.seated and game.hopes.kept_below():
		var kept: int = _all.map(_key).find(_key(Hopes.now(game.sim)))
		if kept > 0:
			_all.push_front(_all.pop_at(kept))
		if kept >= 0:
			_picked_id = _all[0].id
	if _all[0].id == "line_new" or not same or _pick > 0 or idea.is_empty() or idea.id in PASSING or SKIPS.has(idea.id):
		return
	var at: int = _all.map(_key).find(_key(idea))
	if at > 0 and int(_all[at].have) > int(idea.have):
		_since_bit = 0.0
	if at > 0 and (minf(_since, _since_bit) < STAYS or _picked_id == idea.id):
		_all.push_front(_all.pop_at(at))


func _goal_line(what: Dictionary, have: int) -> String:
	var text := _fill(game.words.guide[what.id].goal, what)
	return text + "  %d of %d" % [have, what.need] if int(what.need) > 0 else text


## While the giant crab is what is meant, its name shows over its eyes, so nobody mistakes which crab that is.
func points_at_crab() -> bool:
	if not game.ideas_on or game.mode not in [game.Mode.HOME, game.Mode.SHORE] or game.hands.busy():
		return false
	return idea.get("id", "") in ["give", "travel"] or idea.get("id", "") in ["back", "bare_up", "full_up"] or (idea.get("id", "") in ["climb", "bare", "full"] and int(game.sim.state.visit.number) < 3)


func _fill(text: String, about: Dictionary) -> String:
	var gaps := {"have": about.get("have", 0), "need": about.get("need", 0)}
	gaps.merge(about.get("words", {}), true)
	if about.get("at", "") == "pickup":  # Without a beach they are on the way up, and it still has to be a word.
		gaps.found = game.words.nipper.kinds.get((_nearest_spot(about) if game.shore else str(about.get("kind", ""))).get_slice(":", 0), game.words.nipper.kinds.driftwood)
	gaps.crab = game.crab_name()
	gaps.Crab = game.sentence_name()
	gaps.you = Friends.me(game.sim)
	for end: String in [". ", "? ", "! "]:
		text = text.replace(end + "{crab}", end + "{Crab}")
	if about.get("id", "") == "ride":
		gaps.left = _ride_left()
	var out := text.format(gaps)
	return Sayings.capital(out)


## The plants, things and animals that what he says about an idea may name: what is written, to its id.
func _names_in(about: Dictionary) -> Dictionary:
	var out: Dictionary = about.get("names", {}).merged(game.words.guide.get(about.get("id", ""), {}).get("names", {}))
	if about.get("at", "") == "pickup" and game.shore:
		var kind := _nearest_spot(about)
		out[Names.LYING[kind.get_slice(":", 0)]] = kind.trim_prefix("seed:")
	return out


## How much of a walk is left, the way someone would say it.
func _ride_left() -> String:
	var sim: Sim = game.sim
	var minutes := ceili(sim.walk_left(game.clock.now()) / 60.0 - 0.25)
	return "nearly there" if minutes < 1 else (["a minute", "two minutes", "three minutes", "four minutes", "five minutes", "six minutes", "seven minutes"][mini(minutes, 7) - 1] + " or so")


## Whether an idea went because it was done, and not because the player walked off or he moved on by himself.
func _is_done(what: Dictionary) -> bool:
	if what.id in PASSING or _since > SKIPS.get(what.id, INF) or _all.any(func(i: Dictionary) -> bool: return _key(i) == _key(what)):
		return false
	var ashore: bool = game.shore != null
	return ashore if what.at == "beach" or is_ashore(what.at) else not ashore


## Something larger than the next small thing has been reached. The line at the top warms, three notes go up, and he
## says so once it is calm. The one place for this, so that it always looks and sounds the same.
func well_done(words := "") -> void:
	game.hud.warm_goal()
	var notes := create_tween()
	for step: int in [0, 4, 7]:
		notes.tween_callback(func() -> void: game.sound.effect("note", pow(2.0, step / 12.0), 0.5))
		notes.tween_interval(0.13)
	_hop_up()
	life.glad()
	if words != "":
		_queue.append(words)


## What has just been planted, and when it is worth another look.
func _name_plant(id: String) -> void:
	var sim: Sim = game.sim
	var when := ""
	for plant: Dictionary in sim.state.home.plants:
		if plant.id == id and plant.stage_ready_utc != null:
			when = Guide.in_words((plant.stage_ready_utc - game.clock.now()) / 3600.0, game.clock.local_hour())
	if when == "":
		return
	var lines: Array = game.words.steps.planted
	var again: bool = sim.seen("how_planted")
	game.hud.say((lines[1 if again else 0] as String).format({"thing": sim.content.name_of(id), "when": when}), 3.0 if again else 5.0)
	sim.mark_seen("how_planted")


## A word when something has been done for the first time.
func _praise(done: String) -> void:
	var sim: Sim = game.sim
	if done == "make" and sim.seen("made"):
		_queue.append(game.words.nipper.made)
	elif done == "give" and int(sim.state.crab.gifts) > 0:
		_queue.append(game.words.nipper.thanks)


# --- Looking in on the player ---------------------------------------------------------------------------------------


## Picking up, placing, moving, planting, giving, travelling: any of it means they are getting on fine.
func _notice_progress() -> void:
	var s: Dictionary = game.sim.state
	var now := hash([s.bag, s.home.items, s.home.plants.size(), s.places, s.steps_seen, s.crab.gifts, s.crab.next_place, s.crab.place,
		s.choices, s.secrets, game.sim.ashore, _key(_all[0])])
	if now != _so_far:
		_so_far = now
		_still = 0.0
		_looked_in = 0
		_calling = 0.0


## Someone who has not got anywhere for a while gets a hand: with what they were doing, shown to them, and on the first
## visits then with something else to do instead. He counts from the last thing they managed, however much they touch. Once
## he has said how, he only goes there and waves.
func _look_in() -> void:
	if not game.ideas_on or idea.is_empty() or _looked_in >= LOOK_IN.size() or idea.id in SILENT or idea.id == "show":
		return
	var puzzle := Quests.about(game.words, idea.id)
	if not puzzle.is_empty() and not (puzzle.has("go") and _is_early()):  # Early on, somebody who only has to go up to a thing isn't left to wonder.
		_look_in_on_quest()
		return
	var patience: float = PUZZLED[_looked_in] if stays_home() else LOOK_IN[_looked_in]
	if _looked_in == 0 and not stays_home() and is_ashore(idea.get("at", "")) and idea.at not in ["shell", "berg", "tide", "lump"]:
		patience = minf(LOOK_IN_SOON + LONGER * _pointed, LOOK_IN[-1])
	if not _is_early() and not stays_home():
		patience *= PATIENT
	if _still < patience or _calm < 0.9 or not _queue.is_empty() or _told == 0:
		return
	_come_to_help()
	_still = 0.0
	_looked_in += 1
	_pointed += int(is_ashore(idea.get("at", "")))
	var before := ""
	if _looked_in == 2 and _is_early() and not game.shore and not game.travel.seated:
		var other := _all.find_custom(func(i: Dictionary) -> bool: return i.id not in SILENT and i.id != "look" and _key(i) != _key(idea))
		if other >= 0:
			_pick = other
			idea = _all[other]
			_since = 0.0
			_rethink()
			_told = 1
			before = game.words.nipper.or_else
	_move_in = 0.0
	life.show_place()
	_calling = 6.0
	var helped := "stuck " + _name_of(idea)
	if not _said_once.has(helped) and (_is_early() or not _was_told(helped)) and not _has_said_enough():
		_said_once[helped] = true
		var lines: Dictionary = game.words.guide[idea.id]
		var fresh := before != "" and not _was_told(_name_of(idea))
		if not puzzle.is_empty():
			lines = {"say": lines.say, "stuck": lines.plain}
		knows(helped)
		knows(_name_of(idea))
		_say_unasked((before + _fill(_from_here(lines.say if fresh else lines.get("stuck", lines.say)), idea) + _where_from()).strip_edges())
	if idea.get("at", "") == "satchel":
		game.hud.bump()
	elif idea.get("at", "") == "build":
		game.build.bump()
	# The view comes round once for each idea, and never under somebody who is looking about. He has said where it is.
	if game.travel.untouched > STILL and not _said_once.has("shown " + _key(idea)):
		_said_once["shown " + _key(idea)] = true
		show_it()


## Whether an idea is for someone sitting between the crab's eyes.
static func _from_seat(what: Dictionary) -> bool:
	return what.get("id", "") in ["travel", "see", "see_again", "show", "ride", "give", "wait", "rest"] or what.get("at", "") == "beach"


## Whether what he is talking about can already be seen.
func _in_view() -> bool:
	if idea.get("at", "") in ["thing", "line"]:
		return game.shore != null or game.travel.seated or not _is_hidden(_goal_tile(), game.home.to_local(game.view.global_position))
	if not is_ashore(idea.get("at", "")) and idea.get("at", "") not in ["beach", "crab", "hook", "cup", "doorstep", "crust"]:
		return true
	if idea.at in ["beach", "crab", "hook", "cup", "doorstep", "crust"]:
		return false
	var at: Vector3 = body.get_parent().global_transform * _middle(_goal_tile())
	var size: Vector2 = game.get_viewport().get_visible_rect().size
	var by: Vector3 = game.person.global_position + Vector3(0, 0.8, 0)
	if game.view.global_position.distance_to(at) > game.view.global_position.distance_to(by) and game.screen_gap(by, game.view.unproject_position(at + Vector3(0, 0.2, 0))) < 40.0:
		return false  # The player is in front of it.
	if game.shore and game.shore.berg and Iceberg.hides(game.shore.to_local(at + Vector3(0, 0.4, 0)), game.shore.to_local(game.view.global_position)):
		return false
	if game.shore and not game.shore.shows_front(idea.at, game.view.global_position):
		return false
	if game.shore and (game.shore.hides(at + Vector3(0, 0.15, 0), game.view.global_position) or game.is_behind_us(at, game.view.global_position)):
		return false
	return not game.view.is_position_behind(at) and Rect2(30, 90, size.x - 60, size.y - 330).has_point(game.view.unproject_position(at))


## Whether he stands over what he points at, or in front of it.
func _hides_it() -> bool:
	var at: Vector3 = _ground().global_transform * _middle(_goal_tile())
	var eye: Vector3 = game.view.global_position
	return is_here() and not game.view.is_position_behind(at) and head().distance_to(eye) < at.distance_to(eye) + 0.6 and game.screen_gap(head(), game.view.unproject_position(at + Vector3(0, 0.15, 0))) < 50.0


## Whether something tall in the garden, or the player, stands between the camera and this tile.
func _is_hidden(tile: Vector2i, eye: Vector3) -> bool:
	var from: Vector3 = _middle(tile) + Vector3(0, 0.3, 0)
	var way := (eye - from).normalized()
	var inside: Dictionary = game.sim.item_at(tile)  # Nothing hides itself.
	for i in range(1, 16):
		var p := from + way * i * 0.4
		if p.y - _middle(tile).y > 2.6:
			break
		var t := tile + Vector2i(roundi(p.x - from.x), roundi(p.z - from.z))
		if t == game.walker.tile and t != tile and p.y - from.y < 1.4:
			return true
		var item: Dictionary = game.sim.item_at(t)
		if item.get("id", "") in ["tarp_shelter", "hut", "cottage", "arbour"] and (inside.is_empty() or item.uid != inside.uid):
			return true
	return false


## Back after some hours: what they did last time, and then what they were in the middle of.
func _greet() -> void:
	var sim: Sim = game.sim
	var visit: Dictionary = sim.state.visit
	if _visit == int(visit.number) and news.is_empty():
		return
	_visit = int(visit.number)
	_chatted.clear()
	_pointed = 0
	_hush = 0.0
	if not news.is_empty() and sim.seen("nipper"):  # Instead of what they did last time.
		life.glad()
		if stays_home():
			_small_news.append_array(news)
		else:
			_hello(_by_name(Sayings.next(sim, "news", game.words.nipper.news.hello)), news[0])
			_small_news.append_array(news.slice(1))
		news.clear()
		_said_once.clear()
		_told = 0
		_remind()
		return
	if _visit < 2 or not game.ideas_on or not sim.seen("nipper") or game.clock.now() - visit.started_utc > 120.0:
		return
	_said_once.clear()
	_told = 0
	life.glad()
	if sim.away_for < HELLO or stays_home():  # They were here not long ago.
		body.wave(2.0)
		if stays_home() and sim.away_for >= HELLO:
			_remind()
		return
	var did := Guide.last_time(sim)
	var how := "both" if did.made != "" and did.planted != "" else ("made" if did.made != "" else ("planted" if did.planted != "" else "neither"))
	var names := {}
	for what: String in did:
		if did[what] != "":
			names[what] = sim.content.name_of(did[what]).to_lower()
			names["some_" + what] = sim.content.some_of(did[what])
	names.you = Friends.me(sim)
	_hello(_by_name(Sayings.next(sim, "back " + how, game.words.nipper.back[how])).format(names))  # The crab may get its name before he says it.
	_remind()


## After some days away he also says where they are and what they were in the middle of, once, and then leaves it at that.
func _remind() -> void:
	var where: String = game.known.reminder()
	if where != "":
		if stays_home():
			_small_news.append(where)
		else:
			_queue.append(where)
	var names: String = game.known.names()
	if names != "":
		_small_news.append(names)


## He says hello before anything else. Whatever was waiting to be said comes later, a little at a time, without the hello
## that nobody had time for.
func _hello(text: String, more := "") -> void:
	var waiting := (_queue + _small_news).map(func(l: String) -> String: return l.trim_prefix(_greeting)).filter(func(l: String) -> bool: return l != "")
	_small_news.assign(waiting)
	_greeting = text
	_queue = [text + more]
	_own.clear()  # A new visit, and hello doesn't wait its turn.
	_own_ends = -INF
	_hush = BREATH + 0.1


## He says once that he doesn't know what to call the player, when the first things to do are done. A touch on him then asks.
## Nothing opens by itself, because an open page holds up everything else. After that it is in Settings.
func _may_ask_you() -> bool:
	var sim: Sim = game.sim
	return not sim.seen("asked_you") and Friends.me(sim) == "" and sim.seen("nipper") and sim.seen("made") and sim.seen("planted") and _calm >= 0.9 \
			and _queue.is_empty() and _hush > ROOM and game.mode == game.Mode.HOME and game.shore == null and game.travel.untouched > 1.2 and not game.hud.is_open()


## He says once where looks are changed, some time after he has asked for a name, and the buttons for it come out as he does.
## Whoever has found it by themselves doesn't hear it.
func _may_tell_looks() -> bool:
	var sim: Sim = game.sim
	return game.ideas_on and (sim.seen("asked_you") or Friends.me(sim) != "") and sim.seen("made") and sim.seen("planted") and not _wonders and not sim.seen("looks_told") and not sim.state.has("looks") and _calm >= 0.9 and _queue.is_empty() and _hush > ROOM \
			and game.mode == game.Mode.HOME and game.shore == null and game.travel.untouched > 1.2 and not game.hud.is_open() and not game.hud.cloth.open and not game.rooms.on()


## With the player's name in it, once they have said it.
func _by_name(text: String) -> String:
	if Friends.me(game.sim) != "":
		for plain: String in game.words.nipper.by_name:
			text = text.replace(plain, game.words.nipper.by_name[plain])
	return text


## Something about how things are coming along, or what to look forward to, that he hasn't said in this visit. For whoever
## keeps touching him.
func _small_talk() -> String:
	if game.shore:
		return ""
	for c: Dictionary in Guide.chat(game.sim, game.clock.now()):
		if not _chatted.has(c.id) and c.id != idea.get("id", ""):
			_chatted[c.id] = true
			return _fill(game.words.nipper.chat[c.id], c)
	return ""


## The first journey: a few lines to pass the time, and something large going over.
func _first_ride(dt: float) -> void:
	var sim: Sim = game.sim
	if sim.walk_progress(game.clock.now()) > 0.30 and not sim.seen("shadow"):
		sim.mark_seen("shadow")
		game.pass_shadow()
		_queue.append(" ".join(game.words.nipper.shadow))
		_ride_in = 30.0
	_ride_in -= dt
	if _ride_in <= 0.0 and _ride_line < game.words.nipper.ride.size():
		_ride_in = 45.0
		_queue.append(game.words.nipper.ride[_ride_line])
		_ride_line += 1


## Touched while he waits by something a few steps off. That means "I'm coming", not "something else".
func lead() -> bool:
	if game.shore == null or not is_here() or not game.ideas_on or keeps_it_to_himself() or not is_ashore(idea.get("at", "")) or Vector2(game.walker.tile - _tile).length() < 3.5:
		return false
	_hop_up()
	game.sound.play("chirp")
	game.walker.go([_goal_tile() if not _path.is_empty() else _tile] as Array[Vector2i], true, func() -> void:
		if game.shore and is_ashore(idea.get("at", "")):  # So that neither of us hides it.
			game.turn_towards(_ground().global_transform * _middle(_goal_tile()), 0.6, idea.at))
	return true


## Touched. He says what he is thinking of, and touched again, something else. A touch on the line at the top that is
## about the satchel also opens it there, and one about somewhere to be goes there: over the ground, down to the beach, up
## again, or along the coast. Any touch elsewhere on the way means something else, as on every walk.
func ask(line := false, chosen := false) -> void:
	if _wonders and Friends.me(game.sim) == "" and not line and game.mode == game.Mode.HOME and game.shore == null:
		_wonders = false
		game.hud.hush()
		game.ask_you(game.words.nipper.you)
		return
	_think = 0.0
	if _all.is_empty():
		return
	if line and game.mode == game.Mode.SHORE and idea.get("at", "") == "crab" and (_pick == 0 or chosen):  # It may be round the corner of a cave.
		game.ashore.walk_home()
		return
	if line and _go_far():
		return
	if not line and game.story_play.talk("nipper", body):
		return
	if not line and has_news():
		_hop_up()
		game.hud.hush()
		say(_small_news.pop_front(), 0.0, false, true)
		return
	if game.travel.seated and not _from_seat(idea):  # It is up in the garden or down on the beach.
		game.travel.leave()
	_asks = _asks + 1 if _asked and not line and _time - _asked_at < 15.0 else 0
	if _asks % 3 == 2:  # In between his ideas.
		var talk := _small_talk()
		if talk != "":
			_asked_at = _time
			_hop_up()
			game.hud.hush()
			say(talk, 0.0, false, true)
			return
	if _asked and _time - _asked_at < 15.0:  # Much later, it means "where was that again?".
		_pick = (_pick + 1) % _all.size()
		idea = _all[_pick]
		_since = 0.0
	_move_in = 0.0
	_rethink()
	_asked = true
	_asked_at = _time
	game.arrivals.know(idea)
	_told = 1
	var knew := _was_told(_name_of(idea))
	knows(_name_of(idea))
	_hop_up()
	game.hud.hush()
	var opened := false
	if line and game.mode == game.Mode.HOME and not game.hands.busy() and game.hud.satchel_shown():
		if idea.id == "choose":  # Straight to what there is to choose from.
			game.hopes.open_page(true)
			return
		elif idea.id == "book":
			game.satchel.open_shelf("book")
			return
		elif idea.at == "satchel" or idea.id == "give":
			game.satchel.open("", idea.get("show", ""))
			opened = true
		elif idea.at == "line":
			game.residents.talk_next()
			return
		elif idea.id == "bench" and not game.rooms.on():  # Straight to it, ready to make.
			game.furniture.sets.craft.go_and_make(int(idea.uid), idea.job, idea.of)
			game.sound.play("chirp")
			return
		elif idea.at == "build":
			game.build.open()
			opened = true
			if idea.id == "room" and game.build.on:
				game.build.show_tab(1)
		elif (idea.id in ["see", "see_again", "travel"] or idea.at == "face" and Story.leads(idea.id)) and not game.travel.seated and not game.is_coming_in():  # The eyes may be out of sight.
			if idea.has("to") and not game.crab_is_moving():
				game.travel.go_and_show(idea.to)
			else:
				game.travel.go()
			opened = true
	var goes := line and _walk_there()
	if goes and not game.walker.is_walking() and not game.shore:  # There is no way to it, or they stood there. Then words have to do.
		goes = false
	life.show_place()
	if goes and knew or opened and knew:  # What the touch did can be seen.
		game.sound.play("chirp")
		return
	var lines: Dictionary = game.words.guide[idea.id]
	var beside := line and not goes and is_ashore(idea.at)  # They are there already, so it is time to say how.
	var words: String = _hint() if (beside or _fill(lines.say, idea) == _last) and lines.has("stuck") else Sayings.next(game.sim, "guide " + idea.id, lines.say)
	if Quests.is_one(game.words, idea.id):
		if help_with(idea.id) == Quests.Help.TOLD:
			words = lines.plain
		elif words == _hint() or stays_home() and not line:  # By now a tip is worth more than what was said.
			words = _hint()
			help(idea.id, Quests.Help.HINT)
	if not line:
		words = _from_here(words)
	say(game.pastimes.suggest(words) if idea.id in ["rest", "wait"] else words + _where_from(), 0.0, false, not line)
	if beside and idea.at == "pickup" and _hides_it():  # They can't find it, so he gets out of the way.
		stand_back(_middle(_goal_tile()), _ground().to_local(game.view.global_position))
		_move_in = 10.0
	if not goes:
		show_it()


# --- Going there ------------------------------------------------------------------------------------------------------


const NOT_IN_LIST := ["choose", "sky"]
const AT_HOME := ["thing", "kin", "job", "tile", "hook", "cup", "doorstep", "crust"]  ## What can be walked up to in the garden.
const WAYS_ON := ["path", "spot:way_in", "spot:way_on", "spot:burrow_door"]  ## Ways to a place further in. Going there is going through.
const PEOPLE := ["bartle", "nell", "ines", "olive"]


## Whether a touch on "Take me there" would set them off on foot, for an idea that is there.
func can_walk_to(at: String) -> bool:
	return game.mode == (game.Mode.SHORE if game.shore else game.Mode.HOME) and (is_ashore(at) if game.shore else at in AT_HOME)


## What a touch on the line does, for the small words under it.
func _cue() -> String:
	var said: Dictionary = game.words.mind.touch
	var at: String = idea.get("at", "")
	if idea.get("id", "") != "sky" and game.hopes.is_ready():
		return game.words.quest.cue
	if game.shore:
		return said.up if at == "crab" else (said.talk if at in PEOPLE else (said.there if is_ashore(at) else ""))
	if game.mode != game.Mode.HOME:
		return ""
	return said.there if at == "beach" or at in AT_HOME else (said.open if at == "satchel" else "")


## Down to the beach, or to somebody who is waiting for something, wherever that is. Returns whether it went.
func _go_far() -> bool:
	if game.hands.busy() or game.mode not in [game.Mode.HOME, game.Mode.SHORE, game.Mode.PROW]:
		return false
	if game.shore == null and idea.get("at", "") == "beach" and not game.is_coming_in():
		game.sim.mark_seen("went")
		game.ashore.go_down()
		return true
	return idea.get("id", "") in ["hope_favour", "hope_tell"] and _go_to_somebody()


## What they asked for is ready, so it is time to see them, wherever they are, as from their page in Who's who. If they can't
## be gone to, it is said why. Before that there is nowhere to go for it.
func _go_to_somebody() -> bool:
	var id := Hopes.id_of(game.sim.state.hope)
	var f := Hopes.favour(game.sim, id)
	if f.is_empty() or not (Favours.all()[id].has("to") or Favours.is_met(game.sim, id)):
		return false
	var one: Dictionary = game.known.seek.one_of(f.who)
	if one.is_empty():
		return false
	var way: Dictionary = game.known.seek.way_to(one)
	if way.answer != "":
		game.known.seek.go_to(one)
	else:
		say(way.says)
	return true


## Sets off on foot to what the idea is about, and turns the view to it there. Returns whether there is any way to go.
func _walk_there() -> bool:
	var at: String = idea.get("at", "")
	if game.hands.busy() or game.mode != (game.Mode.SHORE if game.shore else game.Mode.HOME) or not (is_ashore(at) if game.shore else at in AT_HOME):
		return false
	if game.shore and at in PEOPLE and game.shore.people.has(at) and game.shore.people[at].visible:
		game.sim.mark_seen("went")
		game.ashore.go_and_talk(at)
		return true
	var to := _walk_goal()
	var off: Vector2i = to - game.walker.tile
	if maxi(absi(off.x), absi(off.y)) <= 1 and not (game.shore and at != "path" and game.walker.is_hiding(to)):  # Next to it already. In front of it, they step aside.
		return false
	game.sim.mark_seen("went")
	game.sound.play("step")
	var key := _key(idea)
	var ground: Object = game.shore
	game.walker.go([to] as Array[Vector2i], at not in WAYS_ON and not at.begins_with("spot:prints"), func() -> void:
		if game.shore == ground and _key(idea) == key and not game.hud.is_open() and game._touches.is_empty():  # Never under their finger.
			show_it())
	return true


func _walk_goal() -> Vector2i:
	match idea.at:
		"cup":
			var cup: Vector3 = game.pastimes.named("cup").idea().get("at", Vector3.INF)
			return _nearest_open(game.home.to_local(cup)) if cup != Vector3.INF else game.walker.tile
		"hook", "doorstep":
			return game.ashore.hook_tile() if idea.at == "hook" else _nearest_open(game.home.tile_middle(_goal_tile()))
		"crust":
			return _goal_tile()
		"path", "spot:way_in", "spot:way_on", "spot:burrow_door":  # On past the end of this place, to where the next one begins.
			return game.ashore.through_from(_goal_tile())
	if idea.at.begins_with("spot:prints"):  # Beside them, or whoever came to see them would stand on them.
		return game.pastimes.named("prints").stands_at()
	return _goal_tile()


## The place in the garden nearest to something that hangs over its edge.
func _nearest_open(to: Vector3) -> Vector2i:
	var best: Vector2i = game.walker.tile
	var near := INF
	for x in range(Content.GARDEN.position.x, Content.GARDEN.end.x):
		for y in range(Content.GARDEN.position.y, Content.GARDEN.end.y):
			var t := Vector2i(x, y)
			if game.open_at_home(t):
				var gap := Vector2(_middle(t).x - to.x, _middle(t).z - to.z).length()
				if gap < near:
					near = gap
					best = t
	return best


## Where to get what he is on about: the nearest wood, stone or grass, or where a seedling turns up.
func _where_from() -> String:
	var sim: Sim = game.sim
	var kind := Guide.short_for(sim, idea.id)
	if idea.id == "bare":  # Nothing left here, and an animal is still waiting for something.
		for id: String in Guide.MET_AT:
			kind = Guide.short_for(sim, id) if kind == "" else kind
		if kind != "" and sim.where_is(kind, game.clock.now()).how == "later":
			kind = ""
	if kind != "":
		return " " + game.where_from(kind)
	if Guide.MET_AT.has(idea.id):
		for plant: String in Guide.wanted_plants(sim, idea.id):
			var places: Array = sim.plant_places(plant)
			if not places.is_empty():
				return " " + (game.words.home.plant_where as String).format({"thing": sim.content.name_of(plant), "places": Content.listed(places.map(func(p: String) -> String: return sim.content.place_in(p)))})
	return ""


## Turns the view so that what he is talking about can be seen, unless it already can.
func show_it() -> void:
	if keeps_it_to_himself():
		return
	if game.showing.is_on():
		game.showing.look_round()
		return
	if _in_view():
		return
	var to := Vector3.INF
	match idea.get("at", ""):
		"beach":
			if not game.is_coming_in():
				to = game.ashore.beach_middle()
		"crab":
			game.ashore.look_for_crab()
		"hook":
			to = game.ashore.shores.river_mouth.transform * Shore.HOOK
		"cup":
			to = game.pastimes.named("cup").idea().get("at", Vector3.INF)
		"doorstep":
			to = game.home.to_global(game.stories.step_at())
		"crust":
			to = game.ledge.middle(idea.level)
		"thing", "line":  # Round to the nearest side it can be seen from.
			if _look_round_to(_goal_tile()):
				return
		_:
			to = _ground().global_transform * _middle(_goal_tile())
	if to != Vector3.INF:
		game.turn_towards(to, 0.0 if idea.at in ["beach", "crab", "hook", "cup", "doorstep", "crust"] else 0.6, idea.at)


## Turns the view to something in the garden that isn't his idea.
func point_out(uid: int) -> void:
	var thing: Dictionary = game.sim.by_uid(uid)
	if game.shore or thing.is_empty():
		return
	if game.travel.seated:
		game.travel.leave()
	var tile := Sim.tile_of(thing)
	if not _is_hidden(tile, game.home.to_local(game.view.global_position)) or not _look_round_to(tile):
		game.turn_towards(game.home.to_global(_middle(tile)), 0.6)


## Turns the view only if something in the garden can't be seen from here.
func point_out_if_hidden(uid: int) -> void:
	if _is_hidden(Sim.tile_of(game.sim.by_uid(uid)), game.home.to_local(game.view.global_position)):
		point_out(uid)


## Turns to the nearest side this tile can be seen from, if there is one.
func _look_round_to(tile: Vector2i) -> bool:
	var eye: Vector3 = game.home.to_local(game.view.global_position) - game.person.position
	for i in range(1, 9):
		for way: float in [i * 0.3, i * -0.3]:
			if not _is_hidden(tile, game.person.position + eye.rotated(Vector3.UP, way)):
				game.view.swing(game.view.turn + way, 0.9)
				return true
	return false


# --- Where he stands --------------------------------------------------------------------------------------------------


## Whether an idea is about something on foot, off the crab.
static func is_ashore(at: String) -> bool:
	return at in ["pickup", "tile", "bartle", "nell", "ines", "olive", "secret", "path", "shell", "berg", "tide", "lump"] or at.begins_with("spot:")


# --- For others to ask ------------------------------------------------------------------------------------------------


## A finger that came down at `from` has moved: true while it strokes or tickles him, and is not for the view.
func rub(from: Vector2, at: Vector2, by: Vector2) -> bool:
	return body.visible and is_here() and body.get_parent() != game.person and life.rub(from, at, by)


## Something loud and sudden, such as the giant crab sneezing, at this place in the world.
func startle(from: Vector3) -> void:
	life.startle(from)


# --- In play/nipper_walk.gd -----------------------------------------------------------------------------------


func _stand(dt: float) -> void:
	legs._stand(dt)


func asks_for(at: String) -> bool:
	return legs.asks_for(at)


func shine(star: Node3D) -> void:
	legs.shine(star)


func _beside(tile: Vector2i, within := 3) -> Vector2i:
	return legs._beside(tile, within)


func _nearest_spot(of: Dictionary) -> String:
	return legs._nearest_spot(of)


func _making() -> Dictionary:
	return legs._making()


func _goal_tile() -> Vector2i:
	return legs._goal_tile()


func _walk(dt: float) -> void:
	legs._walk(dt)


func stand_back(middle: Vector3, eye: Vector3, at_once := false) -> void:
	legs.stand_back(middle, eye, at_once)


func _spring(to: Vector2i) -> void:
	legs._spring(to)


func _hop_up() -> void:
	legs._hop_up()


# --- In play/nipper_words.gd ----------------------------------------------------------------------------------


func say(text: String, seconds := 0.0, aloud := false, over_him := false) -> void:
	voice.say(text, seconds, aloud, over_him)


func _head_on_screen() -> Vector2:
	return voice._head_on_screen()


func later(text: String) -> void:
	voice.later(text)


func later_here(text: String, place := "") -> void:
	voice.later_here(text, place)


func _drop_what_is_past() -> void:
	voice._drop_what_is_past()


func has_something_to_say() -> bool:
	return voice.has_something_to_say()


func sometime(text: String) -> void:
	voice.sometime(text)


func has_news() -> bool:
	return voice.has_news()


func _name_of(of: Dictionary) -> String:
	return voice._name_of(of)


func _was_told(name: String) -> bool:
	return voice._was_told(name)


func knows(name: String) -> void:
	voice.knows(name)


func _is_early() -> bool:
	return voice._is_early()


func _has_said_enough() -> bool:
	return voice._has_said_enough()


func _say_unasked(text: String) -> void:
	voice._say_unasked(text)


func has_been_quiet() -> bool:
	return voice.has_been_quiet()


func leaves_room() -> bool:
	return voice.leaves_room()


func _coach(dt: float) -> void:
	voice._coach(dt)


func _talk(dt: float) -> void:
	voice._talk(dt)


func _from_here(words: String) -> String:
	return voice._from_here(words)
