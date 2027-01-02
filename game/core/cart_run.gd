class_name CartRun
extends RefCounted
## The crab cart's delivery run (play/pastimes/carts.gd): what is carried, how the load lies, what happens on the way, and
## what is kept with the home in Calm.part(sim, "carts"): {n: loads brought, whole: of those, in one piece, had: {load: times},
## paint: id, lying: [{w: thing, s: metres round the loop, u: metres aside}]}.
##
## A `Ride` is one trip: there with a load, and back with another. It knows nothing of the screen or of who is playing. One
## phone works it out, and the others are told how it lies. Anything new that can happen on the way is a name in HAPPENS, how
## long it lasts, and what it does to the load in `_thrown_by`. Another load is a line in data/cart_run.json.

const ID := "carts"
const QUICK := 3.5  ## Metres a second,
const EASY := 1.9  ## and with nobody touching the cart,
const SLOW := 0.9  ## and behind somebody small who is crossing.
const TURNS := 25.0  ## Degrees a second at most in a bend. The view must never sweep.
const TIPS := 0.46  ## How far over, in radians at the top, the load goes before something slides off,
const FOR := 0.35  ## and for how long.
const GRACE := 2.5  ## After something has fallen, nothing else does for so long.
const IDLE := 4.0  ## Seconds without a thumb after which the crab takes it easy.
const EASES := 7.0  ## Metres before the stall at which it begins to stop.
const HAPPENS := {"gust": 3.0, "birds": 6.5, "galah": 8.0, "roller": 7.0, "bump": 1.0}  ## Seconds each goes on.
## Parts of the way there at which something does, and which of them has a straight road before it (world/cart_loop.gd), for
## what goes on further up it and has to be seen past the load.
const WHERE := [0.19, 0.315, 0.66]
const STRAIGHT := 1
const SEEN_AHEAD := ["birds", "roller"]
const AT_THE_CART := ["gust", "galah", "bump"]
const WHERE_BACK := [0.28, 0.68]  ## The same of the way back.
const STRAIGHT_BACK := 0
const MOST_LYING := 6
const FINDS := ["driftwood", "fibre", "shells"]

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cart_run.json"))


# --- Kept with the home ------------------------------------------------------------------------------------------------------


static func kept(sim: Sim) -> Dictionary:
	return Calm.part(sim, ID)


static func _count(kept_: Variant) -> int:
	return clampi(int(kept_), 0, 99999) if Friends.is_number(kept_) else 0


static func brought(sim: Sim) -> int:
	return _count(kept(sim).get("n"))


static func times(sim: Sim, load_: String) -> int:
	var had: Variant = kept(sim).get("had")
	return _count(had.get(load_)) if had is Dictionary else 0


static func about(load_: Variant) -> Dictionary:
	for one: Dictionary in data.loads:
		if load_ is String and one.id == load_:
			return one
	return {}


## What waits beside the cart: the first that has never been brought, and then each in turn.
static func next_load(sim: Sim) -> String:
	var n := brought(sim)
	var open: Array = data.loads.filter(func(l: Dictionary) -> bool: return int(l.after) <= n)
	for one: Dictionary in open:
		if times(sim, one.id) == 0:
			return one.id
	return open[n % open.size()].id


## It is at the stall. Returns {drink, paint} if that opened something.
static func deliver(sim: Sim, load_: String, all_there: bool) -> Dictionary:
	var one := about(load_)
	if one.is_empty():
		return {}
	var k := kept(sim)
	var out := {}
	if one.has("drink") and times(sim, load_) == 0:
		out.drink = one.drink
	if not k.get("had") is Dictionary:
		k.had = {}
	k.had[load_] = times(sim, load_) + 1
	k.n = brought(sim) + 1
	if all_there:
		k.whole = _count(k.get("whole")) + 1
	for p: Dictionary in data.paints:
		if int(p.after) == k.n:
			out.paint = p.id
	sim.dirty = true
	return out


## What the cafe can make since it was brought, in the order of data/cart_run.json.
static func drinks(sim: Sim) -> Array:
	return data.loads.filter(func(l: Dictionary) -> bool: return l.has("drink") and times(sim, l.id) > 0).map(func(l: Dictionary) -> String: return l.drink)


## What it has put on the shelf for the island supper (core/supper.gd).
static func for_the_shelf(sim: Sim) -> Array:
	return data.loads.filter(func(l: Dictionary) -> bool: return l.has("shelf") and times(sim, l.id) > 0).map(func(l: Dictionary) -> String: return l.shelf)


static func paints(sim: Sim) -> Array:
	return data.paints.filter(func(p: Dictionary) -> bool: return int(p.after) <= brought(sim)).map(func(p: Dictionary) -> String: return p.id)


static func paint_of(id: Variant) -> Dictionary:
	for p: Dictionary in data.paints:
		if id is String and p.id == id:
			return p
	return data.paints[0]


static func paint(sim: Sim) -> String:
	return paint_of(kept(sim).get("paint")).id


static func paint_next(sim: Sim) -> String:
	var all := paints(sim)
	kept(sim).paint = all[(all.find(paint(sim)) + 1) % all.size()]
	sim.dirty = true
	return kept(sim).paint


static func is_thing(what: Variant) -> bool:
	return what is String and data.things.has(what)


## What has fallen and still lies beside the track, the oldest first.
static func lying(sim: Sim, long: float) -> Array:
	var all: Variant = kept(sim).get("lying")
	return clean(all, long)


## The same from anywhere, another phone included: only what can lie there.
static func clean(all: Variant, long: float) -> Array:
	if not all is Array:
		return []
	return all.slice(0, 40).filter(func(l: Variant) -> bool: return l is Dictionary and is_thing(l.get("w")) and Friends.is_number(l.get("s")) and Friends.is_number(l.get("u")) and is_finite(float(l.s)) and is_finite(float(l.u))).map(func(l: Dictionary) -> Dictionary:
		return {"w": l.w, "s": fposmod(float(l.s), long), "u": clampf(float(l.u), -3.2, 3.2)}).slice(-MOST_LYING)


static func keep_lying(sim: Sim, all: Array) -> void:
	kept(sim).lying = all.slice(-MOST_LYING)
	sim.dirty = true


# --- One trip ------------------------------------------------------------------------------------------------------------------


class Ride:
	extends RefCounted
	var load_ := ""
	var back := false
	var from := 0.0  ## Metres round the loop, going on past its length.
	var to := 70.0
	var turn: Callable  ## Takes metres round the loop and gives how quickly the road bends there, in radians a metre.
	var s := 0.0
	var v := 0.0
	var sway := 0.0  ## How far over the load is, in radians at its top. Above 0 is towards the right.
	var fast := 0.0
	var on := 0  ## How many things are on the cart, counted from the bottom.
	var things: Array = []
	var wobble := 1.0
	var plan: Array = []  ## {what, s, way}, in order.
	var now := -1  ## Which of them goes on,
	var since := 0.0  ## for how long,
	var next := 0  ## and which comes then.
	var shooed := false
	var leads := true  ## Whether things can fall here, or only on the phone that works it out.
	var still := 0.0  ## Since anybody had a thumb on it.
	var fell := []  ## What has just gone over the side, for whoever draws it: {w, way}. Empty it.
	var _over := 0.0
	var _grace := 0.0
	var _t := 0.0


	func _init(which: String, homewards: bool, starts: float, ends: float, seed_: int, turn_: Callable) -> void:
		var one := CartRun.about(which)
		load_ = one.id
		back = homewards
		things = one.back if back else one.there
		on = things.size()
		wobble = one.wobble
		from = starts
		to = ends
		s = starts
		turn = turn_
		plan = CartRun.planned(back, starts, ends, seed_)


	func is_there() -> bool:
		return s >= to - 0.05


	func what() -> String:
		return plan[now].what if now >= 0 else ""


	## Which way it comes from, 1 or -1.
	func way() -> float:
		return plan[now].way if now >= 0 else 1.0


	## One step of it. `lean` is how far the cart is tipped against the load, -1 to 1, towards the right above 0. `push` is the same by
	## hand, `hold` how firmly the load is held, 0 to 1, and `touched` whether anybody has a thumb down.
	func step(dt: float, lean: float, push: float, hold: float, touched: bool) -> void:
		_t += dt
		still = 0.0 if touched else still + dt
		var easy := smoothstep(IDLE - 1.0, IDLE + 0.5, still)
		_happen(dt)
		var want := lerpf(QUICK, EASY, easy)
		if what() == "birds":
			want = minf(want, lerpf(SLOW, QUICK, smoothstep(HAPPENS.birds - 1.5, HAPPENS.birds, since)))
		var bend := maxf(absf(turn.call(s)), maxf(absf(turn.call(s + 1.2)), absf(turn.call(s + 2.6))))
		want = minf(want, deg_to_rad(TURNS) / maxf(bend, 0.001)) * clampf((to - s) / EASES + 0.04, 0.0, 1.0)
		v = move_toward(v, want, 1.8 * dt)
		s = minf(s + v * dt, to)
		var k := v / QUICK
		var out: float = turn.call(s + 0.6) * v * 1.55 + (0.055 * sin(_t * 2.3) + 0.03 * sin(_t * 5.1)) * k
		out += _thrown_by() * minf(k * k * 1.15, 1.0)
		var held := maxf(hold, easy * 0.5)
		fast += (out * 3.4 * wobble + clampf(lean, -1.0, 1.0) * 2.0 + clampf(push, -1.0, 1.0) * 1.3 - sway * 4.6 - fast * (1.0 + 2.2 * held)) * dt
		sway = clampf(sway + fast * dt, -0.62, 0.62)
		if absf(sway) >= 0.62:
			fast = 0.0
		_grace -= dt
		_over = _over + dt if absf(sway) > TIPS and _grace <= 0.0 and on > 1 and leads else 0.0
		if _over > FOR:
			lose()


	func _happen(dt: float) -> void:
		if now >= 0:
			since += dt
			if since > HAPPENS[what()] or shooed and since > 1.0:
				now = -1
		if now < 0 and next < plan.size() and s >= plan[next].s:
			now = next
			next += 1
			since = 0.0
			shooed = false
			if what() == "bump":
				fast += 0.55 * way() * minf(v / QUICK, 1.0)


	## What it does to the load now, towards the right above 0.
	func _thrown_by() -> float:
		match what():
			"gust":
				return 0.85 * way() * smoothstep(1.0, 1.5, since) * (1.0 - smoothstep(2.2, 3.0, since))
			"galah":
				return 0.0 if shooed else 0.50 * way() * smoothstep(1.2, 1.5, since) * (1.0 - smoothstep(7.0, 8.0, since))
		return 0.0


	## The top one goes over the side. Whatever is at the bottom is tied down.
	func lose() -> void:
		if on <= 1:
			return
		on -= 1
		fell.append({"w": things[on], "way": signf(sway) if sway != 0.0 else 1.0})
		sway *= 0.25
		fast = 0.0
		_over = 0.0
		_grace = GRACE


	## Something is handed up again. Returns whether it goes back where it was. Otherwise it only comes along.
	func put_back(what_: String) -> bool:
		if on < things.size() and things[on] == what_:
			on += 1
			return true
		return false


## What happens on a trip, the same on every phone that knows the number. The first trip of all has the gentlest.
static func planned(back: bool, starts: float, ends: float, seed_: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 2 + int(back)
	var near: Array = AT_THE_CART.duplicate()
	near.remove_at(1 if seed_ == 0 else rng.randi_range(0, 2))
	if seed_ > 0 and rng.randf() < 0.5:
		near.reverse()
	var out := []
	var at: Array = WHERE_BACK if back else WHERE
	for i in at.size():
		var what: String = SEEN_AHEAD[(seed_ + int(back)) % 2] if i == (STRAIGHT_BACK if back else STRAIGHT) else near.pop_front()
		out.append({"what": what, "s": lerpf(starts, ends, at[i]), "way": 1.0 if rng.randf() < 0.5 else -1.0})
	return out


## What lies beside the track to take home, from the same number: [{kind, s, u}].
static func finds(back: bool, starts: float, ends: float, seed_: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 + seed_ * 2 + int(back)
	var out := []
	for at: float in ([0.36, 0.88] if back else [0.33, 0.60, 0.87]):
		out.append({"kind": FINDS[rng.randi() % FINDS.size()], "s": lerpf(starts, ends, at), "u": (1.0 if rng.randf() < 0.5 else -1.0) * 2.1})
	return out


## Somebody who plays one of the two places for a player who is alone: a little late, and not too strong. Returns what they want
## to lean or push.
static func answer(ride: Ride) -> float:
	return clampf(-ride.sway * 2.1 - ride.fast * 0.75, -1.0, 1.0)
