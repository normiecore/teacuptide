class_name RackView
extends Node3D
## The wood rack on Long Sand and the deck on the flat, as they are seen. The rules are in core/rack.gd and core/deck.gd,
## and a touch goes through play/rack.gd.

const RACK := Vector3(8.5, 0, 5.35)  ## In the landing's own space, as everything here is, on the wet sand at the edge.
const YAW := 0.0
const TILES := [Vector2i(15, 12), Vector2i(16, 12), Vector2i(17, 12), Vector2i(15, 13), Vector2i(16, 13), Vector2i(17, 13)]  ## Those that it covers.
const BESIDE := Vector2i(14, 12)  ## Where whoever minds it stands, or offers to.
const DECK := Vector3(19.5, 0.0, 5.0)
const SECOND := Vector3(1.05, 0, 0.10)  ## From the one chair to the other.
const SECOND_TURN := 0.0  ## Which way it faces.
const FLOATS_IN := 1.5  ## Seconds.

var rack: MeshInstance3D
var wood: MeshInstance3D
var rag: MeshInstance3D
var deck: MeshInstance3D
var seat: MeshInstance3D  ## What somebody left there for the other one (core/chairs.gd).
var tape: MeshInstance3D  ## Over its arm.
var chairs: Array[MeshInstance3D] = []
var _shore: Shore
var _shown := {}  ## What each of them shows: a mesh is only changed when this does.


## That of Long Sand, or null where there is none.
static func of(shore: Shore) -> RackView:
	return shore.get_node_or_null("rack") as RackView if shore else null


static func on(shore: Shore) -> RackView:
	var v := RackView.new()
	v.name = "rack"
	v._shore = shore
	shore.add_child(v)
	return v


static func deck_tiles() -> Array:
	var out := []
	for x: int in [-1, 0, 1]:
		for y: int in [0, 1]:
			out.append(Deck.TILE + Vector2i(x, y))
	return out


## Down in his chair, which stands there opened (`chairs`). The folded one isn't in his hand then.
static func sit(p: PersonModel, at: Vector3) -> void:
	set_down(p)
	p.action = "sit"
	p.position = at + Basis(Vector3.UP, p.rotation.y) * Vector3(0, -0.02, 0.06)


## Without the folded chair he carries everywhere.
static func set_down(p: PersonModel) -> void:
	p.keeps = p.keeps.duplicate(true)
	p.keeps[0].at = {}


## And the other, on whatever seat was left there.
static func sit_beside(p: PersonModel, middle: Vector3, sim: Sim) -> void:
	var it := Chairs.seat(sim)
	p.action = "sit"
	p.rotation.y = SECOND_TURN
	var rests: Vector3 = ObjectModels.seat(it.id)[0] if not it.is_empty() else Vector3(0, -0.02, 0.06)
	p.position = middle + SECOND + Basis(Vector3.UP, SECOND_TURN) * rests


func rack_at() -> Vector3:
	return Vector3(RACK.x, _shore.floor_at(RACK.x, RACK.z), RACK.z)


func deck_at() -> Vector3:
	return Vector3(DECK.x, Ground.height(FarSand.PLACE, DECK.x, DECK.z), DECK.z)


## Draws everything as it is.
func show_all(sim: Sim) -> void:
	_show_rack(sim)
	_show_deck(sim)
	_show_chairs(sim)
	_show_seat(sim)


func _put(was: MeshInstance3D, what: String, key: String, mesh: Callable, at: Transform3D) -> MeshInstance3D:
	if _shown.get(what, "") == key:
		return was
	_shown[what] = key
	if is_instance_valid(was):
		was.queue_free()
	if key == "":
		return null
	var node := _shore._look.put_mesh(mesh.call(), self)
	node.transform = at
	Look.lighten_shadow(node)
	return node


func _show_rack(sim: Sim) -> void:
	var at := Transform3D(Basis(Vector3.UP, YAW), rack_at())
	var up := Rack.is_up(sim)
	var wide := Rack.is_wide(sim)
	rack = _put(rack, "rack", "broken" if not up else "wide" if wide else "up", RackModels.rack.bind(wide) if up else RackModels.broken, at)
	var n := Rack.wood(sim) if up else 0
	wood = _put(wood, "wood", str(n) if n > 0 else "", RackModels.wood.bind(n), at)
	rag = _put(rag, "rag", "" if Rack.minder(sim).is_empty() else "rag", RackModels.rag, at)
	for t: Vector2i in TILES:
		_shore.block(t)
		_shore.kinds[t] = "rack"


func _show_deck(sim: Sim) -> void:
	var share := Deck.share(sim)
	var key := "" if not Deck.is_asked(sim) else "marks" if share <= 0.0 else "4" if share < 0.5 else "8" if not Deck.is_up(sim) else "whole"
	deck = _put(deck, "deck", key, RackModels.marks if key == "marks" else RackModels.deck.bind({"4": 4, "8": 8}.get(key, RackModels.LOGS)), Transform3D(Basis.IDENTITY, deck_at()))
	if Deck.is_up(sim):
		for t: Vector2i in deck_tiles():
			_shore.decks[t] = deck_at().y + RackModels.DECK_TOP


## They stand there while he does. The second is for somebody who comes to keep him company.
func _show_chairs(sim: Sim) -> void:
	var he: Variant = _shore.people.get("holiday")
	var here: bool = is_instance_valid(he) and he.action == "sit" and Deck.is_up(sim) and not _shore.led.has("holiday")
	var n := 0 if not here else 2 if Favours.is_told(sim, "m_chairs_two") and Chairs.seat(sim).is_empty() else 1
	var key := "%d %.2f" % [n, he.rotation.y] if n > 0 else ""
	if _shown.get("chairs", "") == key:
		return
	_shown.chairs = key
	for c in chairs:
		c.queue_free()
	chairs.clear()
	_shore._blocked.erase(Deck.TILE + Vector2i(1, 0))
	for i in n:
		var c := _shore._look.put_mesh(RackModels.chair(), self, _shore.at(Deck.TILE) + (SECOND if i else Vector3.ZERO))
		c.rotation.y = he.rotation.y + (0.25 if i else 0.0)
		Look.lighten_shadow(c)
		chairs.append(c)
	if n > 1:
		_shore.block(Deck.TILE + Vector2i(1, 0))


## The seat that was left there, wherever it has got to.
func _show_seat(sim: Sim) -> void:
	var it := Chairs.seat(sim) if Story.on else {}
	var at := Chairs.seat_at(sim) if not it.is_empty() else Vector2.ZERO
	var taken: bool = not it.is_empty() and Favours.is_told(sim, "m_chairs_two")
	var middle := _shore.at(Deck.TILE) + Vector3(at.x, 0, at.y)
	seat = _put(seat, "seat", "" if it.is_empty() else "%s %s %.2f %.2f" % [it.id, it.get("skin"), at.x, at.y], ObjectModels.whole.bind(it.get("id", ""), str(it.skin) if it.get("skin") != null else ""), Transform3D(Basis(Vector3.UP, SECOND_TURN), middle))
	tape = _put(tape, "tape", "tape" if taken else "", RackModels.tape, Transform3D(Basis(Vector3.UP, SECOND_TURN), middle + (_side_of(seat.mesh) if taken else Vector3.ZERO)))
	if taken:
		_shore.block(Deck.TILE + Vector2i(1, 0))


## The top of its side, near the front: an arm, if it has any, or the edge one sits on.
static func _side_of(mesh: Mesh) -> Vector3:
	var box := mesh.get_aabb()
	var high := 0.0
	for p: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if p.x > box.end.x - 0.14 and absf(p.z - box.get_center().z - box.size.z * 0.12) < 0.14:
			high = maxf(high, p.y)
	return Vector3(box.end.x - 0.04, high, box.get_center().z + box.size.z * 0.12)


## A wave comes in and leaves the first wood in it.
func float_in(sim: Sim) -> void:
	if wood == null:
		return
	var node := wood
	var to := node.position
	node.position = to + Vector3(0.5, -0.10, 2.6)
	var t := node.create_tween()
	t.tween_property(node, "position", to + Vector3(0.05, 0.02, 0.25), FLOATS_IN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "position", to, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	assert(Rack.is_up(sim))
