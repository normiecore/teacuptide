extends HomeSet
## Ladders, ziplines and rope baskets: what a touch on them does, and what is seen while one of their posts is in the hand.
## The rules are in core/ladders.gd and core/rope_posts.gd, and the ride itself is in world/rope_ways.gd.

var _job := {}  ## The post in the hand that was last looked at.
var _mate: Variant = null  ## Where the other one stands.
var _heights := {}
var _told := ""  ## What was last said about where it would go.
var _tile: Variant = null


func _home() -> Home:
	return game.here_home()


func touch(thing: Dictionary, _at: Vector2) -> bool:
	if thing.id == Ladders.ID:
		_climb(thing)
	else:
		_ride(thing)
	return true


## To the end they are nearer to, and then over it to the other.
func _climb(ladder: Dictionary) -> void:
	var ends := Ladders.ends(ladder)
	var walker: Walker = game.walker
	var ways := ends.map(func(t: Vector2i) -> int: return 0 if walker.tile == t else walker.find_path(walker.tile, {t: true}, {}, {}, true).size())
	var first := 1 if ways[1] == 0 and walker.tile == ends[1] or ways[1] > 0 and (ways[1] < ways[0] or ways[0] == 0 and walker.tile != ends[0]) else 0
	used(ladder)
	walker.go([ends[first]] as Array[Vector2i], false, func() -> void:
		if walker.tile == ends[first]:
			walker.go([ends[1 - first]] as Array[Vector2i], false))


func _ride(post: Dictionary) -> void:
	var home := _home()
	var walker: Walker = game.walker
	var all: Array = home.ropes.of(post)
	var good: Array = all.filter(func(w: Dictionary) -> bool: return w.wrong.is_empty())
	if good.is_empty():
		if not all.is_empty():
			_say_why(all[0].wrong)
		elif game.here_sim() == game.sim and _waits(post) != "":
			say("other", 5.0)
			_bring_out(post)
		else:
			say("gone")
		return
	# Of more than one rope, the one that leads further from where they are.
	var far := func(w: Dictionary) -> int: return (Sim.tile_of(w.b if int(w.a.uid) == int(post.uid) else w.a) - walker.tile).length_squared()
	good.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return far.call(p) > far.call(q))
	var way: Dictionary = good[0]
	var back := false
	if way.id == RopePosts.ZIP:
		if int(way.b.uid) == int(post.uid):
			say("up_only")
			return
	else:
		back = _is_nearer(way.b, way.a)
	var ends := home.ropes.ends(way, back, walker._open)
	if ends.on.is_empty() or ends.off.is_empty():
		say("no_room")
		return
	var n: int = way.n
	var on: Array[Vector2i] = []
	on.assign(ends.on)
	walker.go(on, false, func() -> void:
		if home.ropes.way(n).is_empty() or walker.tile not in on:
			return
		used(post)
		if game.here_sim() == game.sim:
			game.hud.hush()
		game.sound.effect("basket", 0.9, 0.6)
		walker.ride(ends.off[0]))


func _is_nearer(a: Dictionary, b: Dictionary) -> bool:
	var p: Vector3 = game.person.position
	return p.distance_to(_home().tile_middle(Sim.tile_of(a))) < p.distance_to(_home().tile_middle(Sim.tile_of(b)))


## Any touch while they are on their way leaves out the rest of it. Returns whether it was for that.
func skip() -> bool:
	if not _home().ropes.is_riding(game.person):
		return false
	game.view.blink()
	return _home().ropes.cut_short(game.person)


func _say_why(wrong: Dictionary) -> void:
	say("ground" if wrong.why == "thing" and wrong.get("id", "") == "" else wrong.why, 4.0, {"thing": Sayings.capital("the " + game.content.name_of(wrong.get("id", "")).to_lower()) if wrong.get("id", "") != "" else ""})


## How its other post is known in the satchel, or "" if that isn't there.
func _waits(post: Dictionary) -> String:
	for item: Dictionary in RopePosts.mates(game.sim, post):
		if not item.has("uid"):
			return Sim.look_key(item)
	return ""


func _bring_out(post: Dictionary) -> void:
	if _waits(post) != "":
		game.satchel.open("", "stored:" + _waits(post))


func offers(thing: Dictionary) -> Array:
	var out := []
	if thing.id in RopePosts.IDS and _waits(thing) != "":
		out.append(["mate", _bring_out.bind(thing)])
	if RopePosts.can_part(game.sim, thing):
		out.append(["apart", _take_apart.bind(thing)])
	return out


## Everything it was made of is back in the satchel.
func _take_apart(thing: Dictionary) -> void:
	if RopePosts.take_apart(game.sim, thing):
		game.sound.effect("pick", 0.8, 0.8)
		game.home.refresh()
		game.hud.bump()
		say("apart", 4.0)


# --- With a post in the hand ------------------------------------------------------------------------------------------


func step(_dt: float) -> void:
	if not game.hands.busy():
		if not _job.is_empty():
			_let_go()
		return
	var job: Dictionary = game.hands.carrying
	if job.get("id") not in RopePosts.IDS:
		return
	if not is_same(job, _job):
		_job = job
		_told = ""
		_tile = null
		_mate = null
		var post: Dictionary = game.sim.by_uid(int(job.uid)) if int(job.uid) >= 0 else game.sim.next_stored(job.id)
		for item: Dictionary in RopePosts.mates(game.sim, post):
			if item.has("uid"):
				_mate = Sim.tile_of(item)
		if _mate == null:
			return
		_heights = RopePosts.heights(game.sim)
		game.home.ropes.show_reach(RopePosts.reach(game.sim, job.id, _mate, job.fits, _heights))
	if _mate == null or job.tile == _tile:
		return
	_tile = job.tile
	if _tile != null:
		job.turn = (Rims.side(Vector2(_mate - _tile)) + 2) % 4  # Out of the way of its rope.
	if _tile == null or job.stow:
		game.home.ropes.show_try()
		return
	var wrong := RopePosts.look_along(game.sim, job.id, _mate, _tile, _heights)
	if wrong.is_empty():
		game.home.ropes.show_try(job.id, _mate, _tile)
		if _told != "":
			game.hud.hush()
		_told = ""
		return
	game.home.ropes.show_try()
	var what: String = wrong.why + wrong.get("id", "")
	if what != _told:
		_told = what
		_say_why(wrong)


func _let_go() -> void:
	var job := _job
	_job = {}
	game.home.ropes.show_try()
	game.home.ropes.show_reach({})
	if _mate == null and job.how in ["made", "stored"] and job.tile != null and not job.stow:
		say("other", 6.0)
	_mate = null


func new_home() -> void:
	_job = {}
	_mate = null
