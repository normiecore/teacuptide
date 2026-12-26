class_name AtTable
extends RefCounted
## How an animal is at a dining table with a cup of tea. Whoever has hands or claws holds a small cup and lifts it. Birds, a
## frog and a lizard have theirs in front of them and dip to it. A flying fox hangs, as always, from a stand made for it.
## Small ones sit up on cushions until they can see over the table. Those too large for a chair are beside the table instead.
##   animal.position = where the chair is + Vector3(0, AtTable.seat_height(animal), 0)   # facing the table
##   animal.sit_at_table(true); animal.sip(); animal.sit_at_table(false)
## Everything they need (cup, cushions, board) hangs from the animal and goes when it gets up. Every pose is worked out from the
## joints it has anyway: act() poses it as usual, and this leans it and moves its arms. Nothing here is saved.

const CHAIR := 0.45  ## How high the cushion of a chair is.
const EYES := 0.83  ## Where the eyes of a small one should come to, with a table top at 0.685.
const STACK := 0.34  ## The most cushions there may be, in metres.
const SIP := 1.6  ## Seconds a sip takes.
const EDGE := 0.50  ## Nothing comes further forward than this from the middle of a chair. The table begins a little after it.

## Each kind: `eye` how high its eyes are, `way` how it drinks, `act` what it does with the rest of itself, `cup` how wide its
## cup is from the middle, and
##   hold, tip       for hands: where the cup is while nobody drinks, and the joint and the point on it that hold the cup. On
##                   the left one; the right is the same mirrored. With `one` it is only that hand.
##   mouth           where it drinks, on the joint `on`
##   at              for those who dip: where the middle of the cup is
##   up, nod         how far the body sits up and the head goes down again, in radians
##   back            how far behind the middle of the chair it is
##   tail            how its tail goes, so that it is not through the chair
##   ground          it is beside the table, on the ground
const HOPPER := {"eye": 0.43, "way": "hands", "act": "rest", "cup": 0.036, "tip": ["arm_l", Vector3(-0.030, 0.184, 0.226)], "hold": Vector3(0, 0.225, 0.262),
	"mouth": Vector3(0, 0.352, 0.322), "up": 0.24, "nod": 0.22, "back": -0.09, "tail": Vector3(0, 3.0, 0)}
const CLAWS := {"eye": 0.30, "way": "hands", "act": "rest", "cup": 0.032, "one": true, "tip": ["claw_l", Vector3(-0.122, 0.106, 0.212)], "hold": Vector3(-0.085, 0.120, 0.250),
	"mouth": Vector3(0, 0.125, 0.116), "wide": 0.25}
const PENGUIN := {"eye": 0.38, "way": "dip", "act": "rest", "cup": 0.030, "at": Vector3(0, 0.205, 0.190), "mouth": Vector3(0, 0.350, 0.132)}
const KINDS := {
	"quokka": HOPPER, "marram": HOPPER, "nettle": HOPPER,
	"button": {"eye": 0.20, "nod": 0.6, "way": "hands", "act": "sit", "cup": 0.020, "tip": ["fore_l", Vector3(-0.037, 0.008, 0.066)], "hold": Vector3(0, 0.125, 0.070), "mouth": Vector3(0, 0.130, 0.147), "tail": Vector3(0, 1.2, 0)},
	"walter": {"eye": 0.32, "way": "hands", "act": "sit", "cup": 0.036, "one": true, "tip": ["claw_l", Vector3(-0.146, 0.092, 0.258)], "hold": Vector3(-0.100, 0.120, 0.290), "mouth": Vector3(0, 0.147, 0.160), "wide": 0.29},
	"pearl": {"eye": 0.33, "way": "hands", "act": "sit", "cup": 0.028, "one": true, "tip": ["claw_l", Vector3(-0.060, 0.120, 0.208)], "hold": Vector3(-0.055, 0.140, 0.225), "mouth": Vector3(0, 0.183, 0.100), "wide": 0.21},
	"crablet": CLAWS,
	"wombat": {"eye": 0.42, "way": "hands", "act": "rest", "cup": 0.044, "tip": ["leg_fl", Vector3(-0.080, 0.012, 0.125)], "hold": Vector3(0, 0.250, 0.170), "mouth": Vector3(0, 0.165, 0.330), "back": -0.13, "haunches": true},
	"doris": {"eye": 0.44, "way": "hands", "act": "rest", "cup": 0.048, "tip": ["leg_fl", Vector3(-0.090, 0.010, 0.130)], "hold": Vector3(0, 0.260, 0.180), "mouth": Vector3(0, 0.171, 0.340), "back": -0.13, "haunches": true},
	"little_penguin": PENGUIN, "keith": PENGUIN, "norris": PENGUIN,
	"ingrid": {"eye": 0.47, "way": "dip", "act": "rest", "cup": 0.034, "at": Vector3(0, 0.270, 0.215), "mouth": Vector3(0, 0.436, 0.156)},
	"adelie": {"eye": 0.53, "way": "dip", "act": "rest", "cup": 0.034, "at": Vector3(0, 0.330, 0.200), "mouth": Vector3(0, 0.500, 0.120)},
	"gull": {"eye": 0.26, "way": "dip", "act": "rest", "cup": 0.030, "at": Vector3(0, 0.075, 0.172), "mouth": Vector3(0, 0.240, 0.190), "back": -0.075},
	"sid": {"eye": 0.29, "way": "dip", "act": "rest", "cup": 0.030, "at": Vector3(0, 0.085, 0.195), "mouth": Vector3(0, 0.270, 0.212), "back": -0.06},
	"monty": {"eye": 0.21, "way": "dip", "act": "rest", "cup": 0.024, "at": Vector3(0, 0.060, 0.150), "mouth": Vector3(0, 0.194, 0.130)},
	"bowerbird": {"eye": 0.18, "way": "dip", "act": "rest", "cup": 0.022, "at": Vector3(0, 0.050, 0.150), "mouth": Vector3(0, 0.169, 0.140)},
	"honeyeater": {"eye": 0.147, "way": "dip", "act": "rest", "cup": 0.018, "at": Vector3(0, 0.040, 0.105), "mouth": Vector3(0, 0.139, 0.095)},
	"tree_frog": {"eye": 0.103, "way": "dip", "act": "rest", "cup": 0.024, "at": Vector3(0, 0.026, 0.128), "mouth": Vector3(0, 0.090, 0.112)},
	"water_dragon": {"eye": 0.133, "way": "dip", "act": "rest", "cup": 0.022, "at": Vector3(0, 0.030, 0.262), "mouth": Vector3(0, 0.112, 0.258), "back": 0.13, "tail": Vector3(0, 2.5, 0)},
	"echidna": {"eye": 0.09, "way": "dip", "act": "rest", "cup": 0.026, "at": Vector3(0, 0.024, 0.262), "mouth": Vector3(0, 0.050, 0.240), "back": 0.05},
	"flying_fox": {"eye": -0.32, "way": "hang", "act": "rest", "cup": 0.030, "at": Vector3(0, -0.375, 0.115), "mouth": Vector3(0, -0.284, 0.112)},
	"agnes": {"eye": 0.12, "way": "dip", "act": "rest", "cup": 0.050, "at": Vector3(0, 0.040, 0.640), "mouth": Vector3(0, -0.030, 0.570), "back": 0.45, "ground": true},
	"sea_turtle": {"eye": 0.10, "way": "dip", "act": "rest", "cup": 0.046, "at": Vector3(0, 0.036, 0.580), "mouth": Vector3(0, -0.030, 0.520), "back": 0.39, "ground": true},
	"kangaroo": {"eye": 1.14, "way": "hands", "act": "rest", "cup": 0.048, "tip": ["arm_l", Vector3(-0.062, 0.625, 0.265)], "hold": Vector3(0, 0.800, 0.330), "mouth": Vector3(0, 1.090, 0.365), "ground": true},
}
const CRAB_WIDE := 0.7  ## A small crab larger than this doesn't fit on a chair with its shell. It has cushions beside the table.
const HANG := 0.70  ## How high the head of whoever hangs is.
const LEGS := ["leg_fl", "leg_fr", "leg_bl", "leg_br"]
const GLAZES := ["e8604c", "e9b84a", "4d86a8", "6fa06a"]

static var _solved := {}  ## Kind to the turns of a cup held and a cup at the mouth, worked out once.
static var _things := {}

var who: Animal
var about := {}
var base := "rest"
var _t := -1.0  ## Seconds into a sip, or below 0.
var _rest := {}  ## Joint to how far it is turned while it holds its cup,
var _drink := {}  ## and while it drinks.
var _set := Node3D.new()  ## The cup and what it sits on.
var _cup: MeshInstance3D
var _tips := []  ## [joint, point on it] of what holds the cup.


# --- For whoever brings somebody to a table ------------------------------------------------------------------------


## What is known about a kind. One nobody has thought about yet sits beside the table and dips to a cup.
static func of(id: String) -> Dictionary:
	if KINDS.has(id):
		return KINDS[id]
	var size: float = Animal.code(id).ABOUT.get("size", 0.5) if Animal.exists(id) else 0.5
	return {"eye": size * 0.8, "way": "none", "act": "rest", "cup": 0.03, "ground": true}


## Whether this kind sits on a chair. Otherwise it is on the ground beside the table, where the chair would be.
static func on_chair(whom: Variant) -> bool:
	if whom is SmallCrabFigure:
		return whom.scale_by <= CRAB_WIDE
	if whom is PersonModel or whom is String and whom in FolkModels.ALL:
		return true
	return not of(whom.id if whom is Animal else whom).get("ground", false)


## How high above the ground it is put, for a kind by its id, an Animal (a young one needs more cushions), or a person.
static func seat_height(whom: Variant) -> float:
	if whom is PersonModel or whom is String and whom in FolkModels.ALL:
		return 0.23
	if whom is SmallCrabFigure:
		var under := CHAIR if on_chair(whom) else 0.0
		return under + clampf(EYES - under - 0.42 * whom.scale_by, 0.06, STACK + (0.0 if on_chair(whom) else 0.12))
	var id: String = whom.id if whom is Animal else str(whom)
	var tall: float = whom.scale.y * _whole(id, whom.kind) if whom is Animal else 1.0
	var a := of(id)
	if a.get("ground", false):
		return 0.0
	if a.way == "hang":
		return HANG - float(a.eye) * tall
	var more := EYES - CHAIR - float(a.eye) * tall
	return CHAIR + (0.0 if more < 0.03 else clampf(more, 0.06, STACK))


## How far in front of the middle of the chair to put it, towards the table. Animals see to that themselves.
static func forward(whom: Variant) -> float:
	return (0.06 if on_chair(whom) else -0.12) if whom is SmallCrabFigure else 0.0


## How large this colouring is beside the others of its kind.
static func _whole(id: String, kind: int) -> float:
	var k: Dictionary = Animal.kinds(id)[kind]
	for word: String in ["whole", "scale", "big"]:
		if k.get(word) is float:
			return k[word]
	return 1.0


# --- What Animal asks of it --------------------------------------------------------------------------------------------


func _init(a: Animal) -> void:
	who = a
	about = of(a.id).duplicate()
	base = about.act
	var whole := _whole(a.id, a.kind)
	for part: String in ["cup", "at", "hold"]:
		if about.has(part):
			about[part] *= whole
	if a.id == "gull":  # Drawn larger, where the others are made larger by a joint.
		about.mouth *= whole
	a.add_child(_set)
	var id := a.id
	var high := seat_height(a)
	if about.way == "none":
		return
	var r: float = about.cup
	if about.way == "hands":
		var tip: Array = about.tip
		_tips.append(tip)
		if not about.get("one", false):
			_tips.append([(tip[0] as String).left(-1) + "r", (tip[1] as Vector3) * Vector3(-1, 1, 1)])
	_cup = _put("cup %d" % (absi(hash(id)) % GLAZES.size()), _draw_cup.bind(Color(GLAZES[absi(hash(id)) % GLAZES.size()])))
	_cup.scale = Vector3.ONE * r
	if on_chair(id):
		var k := 1.0 / a.scale.y  # Cushions are the size they are, however small whoever sits on them is.
		if about.way == "hang":
			var h := high - CHAIR
			var under: float = h + (about.at.y - 0.9 * r) * a.scale.y
			var stand := _put("stand %.2f %.2f" % [h, under], _draw_stand.bind(h, under, (about.at.z as float) * a.scale.y))
			stand.scale = Vector3.ONE * k
		elif high > CHAIR + 0.01:
			var wide: float = about.get("wide", 0.20)
			var board: bool = about.way == "dip"
			_put("stack %.2f %.2f %s" % [high - CHAIR, wide, board], _draw_stack.bind(high - CHAIR, wide, board)).scale = Vector3.ONE * k
	if about.way == "dip":
		var at := _cup_at()
		var foot := at.y - 0.9 * r
		_cup.position = at
		if foot > 0.03:
			_put("foot %.3f %.3f" % [foot, r], _draw_foot.bind(foot, r)).position = Vector3(at.x, 0, at.z)
	elif about.way == "hang":
		_cup.position = _cup_at()


## Leaves nothing behind.
func leave() -> void:
	_set.queue_free()


func sip() -> void:
	if _t < 0.0 and about.way != "none" and not FolkHabits.still:
		_t = 0.0


func is_sipping() -> bool:
	return _t >= 0.0


## How far a sip has come: 0 with the cup in its place, 1 with it at the mouth.
func _far() -> float:
	return Animal.during(_t, 0.0, SIP - 0.1, 0.55) if _t >= 0.0 else 0.0


## After act() has said where the joints should be.
func pose(dt: float) -> void:
	if _t >= 0.0:
		_t += dt
		if _t >= SIP:
			_t = -1.0
	_settle()
	if about.way == "none":
		return
	if _rest.is_empty():
		var key := "%s %d" % [who.id, who.kind]
		if not _solved.has(key):
			_solved[key] = _solve()
		_rest = _solved[key][0]
		_drink = _solved[key][1]
	var k := _far()
	var turns := who._to_turn
	for i: int in _rest:
		turns[i] = _rest[i]
	for i: int in _drink:
		turns[i] = turns[i].lerp(_drink[i], k)
	who._to_turn = turns
	if k > 0.0:
		who.lids = maxf(who.lids, 0.72 * smoothstep(0.5, 1.0, k))
	if _t >= 0.0 and who.names.has("jaw"):  # A bird puts its head back to swallow.
		who.tilt("head", Vector3(-0.42 * Animal.during(_t, SIP - 0.62, SIP, 0.28), 0, 0))


## After the pose is shown: the cup goes where the hands are.
func carry() -> void:
	_set.scale = Vector3.ONE * maxf(0.001, smoothstep(0.0, 0.8, who._part_way)) if not FolkHabits.still else Vector3.ONE
	if _tips.is_empty():
		return
	var k := _far()
	var at := Vector3.ZERO
	for tip: Array in _tips:
		at += who.of(who.names[tip[0]]) * (tip[1] as Vector3) / _tips.size()
	if about.get("one", false):
		at += Vector3(0.3, 0.1, 0.9) * float(about.cup)
	_cup.transform = Transform3D(Basis(Vector3.RIGHT, -0.62 * smoothstep(0.55, 1.0, k)).scaled(Vector3.ONE * float(about.cup)), at)


# --- How it sits --------------------------------------------------------------------------------------------------


func _cup_at() -> Vector3:
	return (about.at as Vector3) - Vector3(0, 0, float(about.get("back", 0.0)))


## The rest of it: a little up, a little back, and its tail out of the way.
func _settle() -> void:
	var a := who
	a.slide("all", Vector3(0, 0, -float(about.get("back", 0.0))))
	var up: float = about.get("up", 0.0)
	if up > 0.0:
		a.tilt("body", Vector3(-up, 0, 0))
		a.tilt("head", Vector3(float(about.nod), 0, 0))
	if about.get("haunches", false):  # Back on its behind, with its front feet free.
		a.tilt("body", Vector3(-0.98, 0, 0))
		a.slide("body", Vector3(0, 0.012, -0.020))
		a.tilt("head", Vector3(1.02, 0, 0))
		a.slide("head", Vector3(0, 0.004, 0.016))
		for leg: String in ["leg_bl", "leg_br"]:
			var s := 1.0 if leg.ends_with("r") else -1.0
			a.tilt(leg, Vector3(-0.42, 0, 0.24 * s))
			a.slide(leg, Vector3(0.012 * s, -0.018, -0.040))
	if about.has("tail"):
		a.curl("tail", about.tail)


# --- Working out how far to lean ----------------------------------------------------------------------------------------


## Where a point on a joint is with these turns.
func _where(turns: Dictionary, joint: int, p: Vector3) -> Vector3:
	var i := joint
	while i >= 0:
		var turn: Vector3 = turns.get(i, who._to_turn[i])
		p = Basis.from_euler(turn).scaled_local(who._to_size[i]) * (p - who._hinge[i]) + who._hinge[i] + who._to_shift[i]
		i = who._parent[i]
	return p


## Turns these joints ([joint, axis]) until a point comes to `goal`, and no further than it has to.
func _reach(turns: Dictionary, by: Array, joint: int, p: Vector3, goal: Vector3) -> void:
	var from := turns.duplicate()
	var cost := func() -> float:
		var much := 0.0
		for each: Array in by:
			much += pow(turns[each[0]][each[1]] - from[each[0]][each[1]], 2.0)
		return _where(turns, joint, p).distance_squared_to(goal) + 0.00006 * much * who._hinge[who.names.body].length_squared() / 0.03
	var best: float = cost.call()
	var step := 0.4
	while step > 0.008:
		var better := false
		for each: Array in by:
			for way: float in [step, -step]:
				var was: Vector3 = turns[each[0]]
				var to := was
				to[each[1]] = clampf(was[each[1]] + way, -2.6, 2.6)
				turns[each[0]] = to
				var now: float = cost.call()
				if now < best - 1e-9:
					best = now
					better = true
				else:
					turns[each[0]] = was
		if not better:
			step *= 0.5


## [turns while it holds its cup, turns while it drinks].
func _solve() -> Array:
	var names := who.names
	var head: int = names.head
	var r: float = about.cup
	var mouth: Vector3 = about.mouth
	who._to_turn[head] = Vector3(1.02 if about.get("haunches", false) else float(about.get("nod", 0.0)), 0, 0)  # Not where it glances just now.
	var lip := Vector3(0, -1.0, 1.0) if about.get("haunches", false) else Vector3(0, -0.6, 1.1)  # From the mouth to the middle of the cup.
	var rest := {}
	var drink := {}
	if about.way == "hands":
		for tip: Array in _tips:
			var joint: int = names[tip[0]]
			var by := []
			var row := []
			var i := joint
			while i != names.body and i >= 0:
				row.append(i)
				by.append_array([[i, 0], [i, 1]])
				i = who._parent[i]
			var side := signf(tip[1].x) * r if not about.get("one", false) else 0.0
			var turns := {}
			for j: int in row:
				turns[j] = who._to_turn[j]
			var off := Vector3(side, 0, 0) - (Vector3(0.3, 0.1, 0.9) * r if about.get("one", false) else Vector3.ZERO)
			_reach(turns, by, joint, tip[1], who.of(names.all).basis * Vector3.ZERO + _held() + off)
			rest.merge(turns)
			turns = turns.duplicate()
			_reach(turns, by, joint, tip[1], _where({}, head, mouth) + lip * r + off)
			drink.merge(turns)
		# Arms are short: the head comes down the rest of the way.
		var at := Vector3.ZERO
		for tip: Array in _tips:
			at += _where(drink, names[tip[0]], tip[1]) / _tips.size()
		if about.get("one", false):
			at += Vector3(0.3, 0.1, 0.9) * r
		var nod := {head: who._to_turn[head] * Vector3(1, 0, 0)}
		var ways := [[head, 0]]
		if about.get("one", false):
			ways.append([head, 1])
		_reach(nod, ways, head, mouth, at - lip * r)
		nod[head] = (nod[head] as Vector3).clamp(Vector3(who._to_turn[head].x - 0.35, -0.35, 0), Vector3(who._to_turn[head].x + 0.30, 0.35, 0))
		drink.merge(nod)
		return [rest, drink]
	var turns := {}
	var by := []
	for part: String in ["body", "neck", "head"]:
		if names.has(part) and (part != "body" or not names.has("leg_fl") and about.way != "hang" and not about.get("ground", false)):
			var i: int = names[part]
			turns[i] = Vector3(who._to_turn[i].x, 0, 0) if part != "head" else Vector3.ZERO
			by.append([i, 0])
	_reach(turns, by, head, mouth, _cup_at() + Vector3(0, 0.75 * r if about.way != "hang" else 0.9 * r, 0))
	return [rest, turns]


func _held() -> Vector3:
	return (about.hold as Vector3) - Vector3(0, 0, float(about.get("back", 0.0)))


# --- What they sit on and drink from ---------------------------------------------------------------------------------


func _put(key: String, draw: Callable) -> MeshInstance3D:
	return _thing(_set, who.paint, key, draw)


static func _thing(on: Node3D, paint: Material, key: String, draw: Callable) -> MeshInstance3D:
	if not _things.has(key):
		var m := MeshKit.new(7)
		draw.call(m)
		_things[key] = m.mesh()
	var node := MeshInstance3D.new()
	node.mesh = _things[key]
	node.material_override = paint
	if key.begins_with("cup") or key.begins_with("foot"):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(node)
	return node


## A small crab's cup, which comes first, and its cushions.
static func set_for_crab(crab: SmallCrabFigure) -> Node3D:
	var all := Node3D.new()
	var n := absi(hash(crab.get_instance_id())) % GLAZES.size()
	_thing(all, crab.look_paint, "cup %d" % n, _draw_cup.bind(Color(GLAZES[n]))).scale = Vector3.ONE * 0.05
	var high := seat_height(crab) - (CHAIR if on_chair(crab) else 0.0)
	var wide := 0.21 if on_chair(crab) else 0.30
	_thing(all, crab.look_paint, "stack %.2f %.2f false" % [high, wide], _draw_stack.bind(high, wide, false)).scale = Vector3.ONE / crab.scale_by
	return all


## A cup one metre from its middle to its rim, scaled down for whoever drinks from it.
static func _draw_cup(m: MeshKit, glaze: Color) -> void:
	HomeKit.turned(m, Vector3.ZERO, [[-0.90, 0.0], [-0.90, 0.52], [-0.72, 0.74], [-0.10, 0.92], [0.80, 1.0], [0.86, 0.94], [0.62, 0.86], [0.60, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color:
		return Color("a8562f") if v > 0.90 else HomeKit.CREAM if v > 0.55 else glaze, 16)
	m.tube([Vector3(0.86, 0.45, 0), Vector3(1.42, 0.35, 0), Vector3(1.36, -0.25, 0), Vector3(0.82, -0.35, 0)], [0.12, 0.14, 0.14, 0.12], glaze, 6, 7)


## Cushions one on another, `high` metres down from where somebody sits, and a round board on top for a cup.
static func _draw_stack(m: MeshKit, high: float, wide: float, board: bool) -> void:
	var top := 0.0
	if board:
		HomeKit.turned(m, Vector3(0, 0, 0.075), [[-0.034, 0.0], [-0.034, 0.210], [-0.016, 0.225], [-0.001, 0.218], [0.0, 0.0]], HomeKit.PALE_WOOD, 24)
		top = -0.040
	var n := maxi(1, roundi((high + top) / 0.085))
	var each := (high + top) / n
	var paints := [HomeKit.SEA, Color("e9b84a"), HomeKit.LEAF, HomeKit.CORAL]
	for i in n:  # Each a little smaller than the one it lies on, and not quite straight.
		var w := minf(0.42 if wide < 0.30 else 0.60, wide * 2.0 - 0.02 * i)
		HomeKit.cushion(m, Vector3(0.006 * (1 if i % 2 else -1), top - each * (i + 0.5) - 0.006, 0.015), Vector3(w, each * (0.98 if board else 1.25), minf(w, 0.40 if wide < 0.30 else 0.60)), paints[i % 4], HomeKit.CREAM, 0.09 * (1 if i % 2 else -1), 16)


## A turned wooden foot that brings a cup up to a beak.
static func _draw_foot(m: MeshKit, high: float, r: float) -> void:
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.050], [0.012, 0.048], [high * 0.22, 0.021], [high * 0.50, 0.026], [high * 0.78, 0.017], [high - 0.012, 0.024], [high - 0.008, r * 0.98], [high, r * 0.94], [high, 0.0]], HomeKit.WOOD, 14)


## A bent branch on a round foot to hang from, with a shelf for the cup. `high` is how far down the chair is.
static func _draw_stand(m: MeshKit, high: float, shelf: float, z: float) -> void:
	HomeKit.turned(m, Vector3(0, -high, -0.02), [[0.0, 0.0], [0.0, 0.150], [0.016, 0.150], [0.026, 0.120], [0.026, 0.0]], HomeKit.PALE_WOOD, 20)
	var up := -0.115
	m.tube([Vector3(0, -high + 0.01, up), Vector3(0, -high * 0.5, up - 0.012), Vector3(0, -0.08, up - 0.004), Vector3(0, -0.012, up + 0.04), Vector3(0, -0.006, 0.0), Vector3(0, -0.008, 0.055)], [0.017, 0.015, 0.014, 0.013, 0.011, 0.008], HomeKit.WOOD, 8, 18)
	m.tube([Vector3(-0.085, -0.008, 0), Vector3(0, -0.006, 0.0), Vector3(0.085, -0.008, 0)], [0.008, 0.011, 0.008], HomeKit.WOOD, 7, 6)
	var y := -high + shelf
	m.tube([Vector3(0, y - 0.012, up), Vector3(0, y - 0.012, z)], [0.011, 0.009], HomeKit.WOOD, 6, 3)
	HomeKit.turned(m, Vector3(0, y, z), [[-0.012, 0.0], [-0.012, 0.050], [0.0, 0.052], [0.0, 0.0]], HomeKit.PALE_WOOD, 16)
