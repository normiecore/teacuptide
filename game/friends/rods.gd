class_name Rods
extends VisitPart
## Friends who fish are seen to: the rod in their hands with its line out to the float, and whoever they have caught, held up.
## Each fishes for themselves, on any beach they stand on together. Between phones:
##   rod {s, at, d, f, cm}   I am fishing: s is "out" with my float at `at`, "up" between two casts, "held" with a fish of
##                           the kind f and so many centimetres, or "" for no longer. `d` is the way I face. `g` is what
##                           I have: a net, the longer rod or nothing.

const Tackle := preload("res://play/pastimes/fishing.gd")
const SAYS := ["out", "up", "held"]
const FURTHEST := 14.0  ## Metres a float can be from whoever cast it.

var _told := ""
var _out := {}  ## Who fishes: id to {s, at, d, f, cm, g, up, float, nodes...}.


func began() -> void:
	_told = ""


func came(_id: String) -> void:
	_told = ""


func went(id: String) -> void:
	_clear(id)


func ended() -> void:
	for id: String in _out.keys():
		_clear(id)


func moved_place() -> void:
	_told = ""
	for id: String in _out:
		_take_down(_out[id])


func step(dt: float) -> void:
	_tell()
	for id: String in _out:
		_show(id, dt)


func _tell() -> void:
	var fishing: Tackle = game.pastimes.named("fishing")
	var now := {"s": ""}
	if fishing.on:
		var at := fishing._point(fishing.spot)
		now = {"s": "held" if fishing.stage == Tackle.HELD else "up" if fishing.stage == Tackle.READY else "out", "at": [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)],
			"d": snappedf(fishing._dir, 0.01), "g": "net" if fishing._netting() else "far" if fishing._is_far else ""}
		if now.s == "held":
			now.merge({"f": fishing.held.id, "cm": int(fishing.held.cm)})
	var said := JSON.stringify(now)
	if said != _told and not (_told == "" and now.s == ""):
		visit.party.tell("rod", now)
	_told = said


func told(id: String, what: String, with: Dictionary) -> bool:
	if what != "rod":
		return false
	var at: Variant = with.get("at")
	var good: bool = with.get("s") in SAYS and at is Array and at.size() == 3 and at.all(func(n: Variant) -> bool: return (n is float or n is int) and is_finite(n))
	if not good or visit.place_of(id) != Together.BEACH:
		_clear(id)
		return true
	var one: Dictionary = _out.get_or_add(id, {"up": 0.6, "pose": []})
	var fish: String = with.f if with.s == "held" and with.get("f") is String and Fishing.all().has(with.f) else ""
	if one.get("f", "") != fish or one.get("g") != with.get("g"):
		_take_down(one)
	one.merge({"s": with.s, "at": Vector3(at[0], at[1], at[2]), "d": Friends.number(with.get("d")), "f": fish, "cm": clampf(Friends.number(with.get("cm"), 20.0), 5.0, 400.0), "g": with.g if with.get("g") in ["net", "far"] else ""}, true)
	return true


func _clear(id: String) -> void:
	if _out.has(id):
		_take_down(_out[id])
		_out.erase(id)


func _take_down(one: Dictionary) -> void:
	if is_instance_valid(one.get("root")):
		one.root.queue_free()
	one.root = null


func _show(id: String, dt: float) -> void:
	var one: Dictionary = _out[id]
	if not visit.company.people.has(id):
		return
	var guest: Company.Guest = visit.company.people[id]
	var seen: bool = not guest.down and guest.person.visible and not guest.walker.is_walking() and guest.person.position.distance_to(one.at) < FURTHEST
	if not is_instance_valid(one.get("root")):
		if not seen:
			return
		_put_up(one)
	one.root.visible = seen
	if not seen:
		return
	var person := guest.person
	person.rotation.y = lerp_angle(person.rotation.y, one.d, 1.0 - exp(-dt * 9.0))
	one.up = lerpf(one.up, {"out": 0.5, "up": 0.75, "held": 0.75}[one.s], 1.0 - exp(-dt * 7.0))
	Tackle.pose(person, one.pose, "held" if one.s == "held" else "stand", dt)
	var way: Vector3 = Tackle._way(one.d)
	var hand: Vector3 = guest.person.get_parent().global_transform.affine_inverse() * person.hand(1.0)
	var bob := 0.0 if game.view.still else 0.018 * sin(game.time() * 1.7)
	one.float.position = one.at + Vector3(0, bob, 0)
	one.float.visible = one.s == "out" and one.g != "net"
	one.line.visible = one.float.visible
	one.tackle.visible = one.s != "held"
	if one.g == "net":
		one.tackle.transform = Tackle.net_from(hand, one.at + Vector3(0, 0.05 if one.s == "out" else 0.6, 0))
	else:
		one.tackle.transform = Tackle.rod_from(hand, one.d, one.up)
		Tackle.stretch(one.line, one.tackle.transform * (FishingModels.FAR_TIP if one.g == "far" else FishingModels.TIP), one.float.position + Vector3(0, 0.17, 0))
	if one.fish:
		one.fish.position = person.position + way * 0.44 + Vector3(0, 0.80, 0)
		one.fish.rotation.y = one.d + PI * 0.5
		one.fish.step(dt)


func _put_up(one: Dictionary) -> void:
	one.root = Node3D.new()
	game.shore.add_child(one.root)
	one.tackle = game.look.put_mesh(FishingModels.net() if one.g == "net" else FishingModels.rod(one.g == "far"), one.root)
	one.line = game.look.put_mesh(SeaCupModels.string(), one.root, Vector3.ZERO, false)
	one.float = game.look.put_mesh(FishingModels.float_(), one.root, Vector3.ZERO, false)
	one.fish = null
	if one.f != "":
		one.fish = Animal.make(game.look, one.f)
		one.fish.scale = Vector3.ONE * maxf(one.cm * 0.01, 0.20) / FishKit.UNIT
		one.root.add_child(one.fish)
		one.fish.play("held")
