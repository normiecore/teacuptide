extends HomeSet
## Ladders, ziplines and rope baskets: what a touch on them does, and what is seen while one of their posts is in the hand.
## The rules are in core/ladders.gd and core/rope_posts.gd, and the ride itself is in world/rope_ways.gd.

var _job := {}  ## The post in the hand that was last looked at.
var _mate: Variant = null  ## Where the other one stands.
var _heights := {}
var _told := ""  ## What was last said about where it would go.
var _tile: Variant = null
var _came_by := 0  ## The rope they last came off.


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
	var line: Dictionary = home.ropes.row(post)
	var legs: Array = RopeWays.legs.callv([line] + _from_to(line, post))
	if legs.is_empty():
		say("up_only")
		return
	var on: Array[Vector2i] = []
	on.assign(home.ropes.ends(home.ropes.way(legs[0][0]), legs[0][1], walker._open).on)
	var off: Array = home.ropes.ends(home.ropes.way(legs[-1][0]), legs[-1][1], walker._open).off
	if on.is_empty() or off.is_empty():
		say("no_room")
		return
	walker.go(on, false, func() -> void:
		if walker.tile not in on or legs.any(func(leg: Array) -> bool: return home.ropes.way(leg[0]).is_empty()):
			return
		used(post)
		_came_by = legs[-1][0]
		if game.here_sim() == game.sim:
			game.hud.hush()
		game.sound.effect("basket", 0.9, 0.6)
		walker.ride(off[0], legs))


## Which post of the row they get on at, and which one they ride to, past those halfway. A zipline goes all the way down from the
## post that was touched. With a basket they ride to the post they touched, or from it if it is the nearest: then to the other
## end, and from one halfway on in the direction they came.
func _from_to(line: Dictionary, post: Dictionary) -> Array:
	var posts: Array = line.posts
	var at := posts.find_custom(func(p: Dictionary) -> bool: return int(p.uid) == int(post.uid))
	var far := func(i: int) -> float: return game.person.position.distance_to(_home().tile_middle(Sim.tile_of(posts[i])))
	if post.id == RopePosts.ZIP:
		var to := [at, at]
		while to[0] > 0 and int(line.ways[to[0] - 1].a.uid) == int(posts[to[0]].uid):
			to[0] -= 1
		while to[1] < posts.size() - 1 and int(line.ways[to[1]].a.uid) == int(posts[to[1]].uid):
			to[1] += 1
		return [at, to[0] if at - to[0] > to[1] - at else to[1]]
	var nearest := 0
	for i in posts.size():
		if far.call(i) < far.call(nearest):
			nearest = i
	if nearest != at:
		return [nearest, at]
	var last := posts.size() - 1
	if at == 0 or at < last and line.ways[at - 1].n == _came_by:
		return [at, last]
	return [at, 0 if at == last or line.ways[at].n == _came_by or far.call(0) > far.call(last) else last]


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
