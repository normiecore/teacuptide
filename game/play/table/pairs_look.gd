extends TableLook
## Pairs (core/tables/table_pairs.gd): sixteen cards, face down. A touch turns one over. Two that are the same go to the edge of the
## table before whoever found them.

const ACROSS := 4
const STEP := Vector2(0.095, 0.124)

var _cards: Array[Node3D] = []
var _up := {}  ## Those with their face up.


func shown(was: Dictionary) -> void:
	if was.is_empty():
		for i in s.c.size():
			var card := Node3D.new()
			add_child(card)
			put(TableModels.card(), card)
			picture(s.a[s.c[i]], card)
			_cards.append(card)
			card.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.01 + 0.004 * i, 0.0))
			glide(card, _goes(i), 0.4, 0.04, 0.03 * i)
			_up[i] = _is_up(i)
		return
	var late := 0.0
	var turned: int = s.last.get("c", -1)
	if turned >= 0 and turned < _cards.size() and int(was.n) + 1 == int(s.n) and not _up.get(turned, false):  # First it is turned over where it lies, and then whatever comes of it.
		for i: int in _up.keys():
			if _up[i] and not _is_up(i) and i != turned:
				_up[i] = false
				glide(_cards[i], _lies(i, false), 0.4, 0.07)
				late = 0.25
		_up[turned] = true
		glide(_cards[turned], _lies(turned, true), 0.45, 0.08, late, _turn_sound)
		if s.last.k == "pair":
			for i: int in [turned, int(s.last.get("b", turned))]:
				glide(_cards[i], _lies(i, true), 0.45 if i == turned else 0.01, 0.08 if i == turned else 0.0, late if i == turned else 0.0, _away.bind(i))
		return
	for i in _cards.size():
		_up[i] = _is_up(i)
		glide(_cards[i], _goes(i), 0.5, 0.06)


func _turn_sound() -> void:
	table.room.sound("place", 0.35, 1.7)


func _away(i: int) -> void:
	glide(_cards[i], _goes(i), 0.6, 0.08, 0.5, func() -> void: table.room.sound("place", 0.35, 1.3))


func _is_up(i: int) -> bool:
	return s.w[i] >= 0 or i in s.u


func _goes(i: int) -> Transform3D:
	return _lies(i, _is_up(i)) if s.w[i] < 0 else _won(i)


func _lies(i: int, up: bool) -> Transform3D:
	var at := Vector3((i % ACROSS - 1.5) * STEP.x, 0, (i / ACROSS - 1.5) * STEP.y)
	return Transform3D(_face_up() if up else Basis.IDENTITY, at + Vector3(0, TableModels.CARD.y if up else 0.0, 0))


## Turned over about its long side.
static func _face_up() -> Basis:
	return Basis(Vector3.BACK, PI)


## The pairs somebody has lie small before them, one over the other.
func _won(i: int) -> Transform3D:
	var place: int = s.w[i]
	var kinds := []
	for j in s.c.size():
		if s.w[j] == place and s.c[j] not in kinds:
			kinds.append(s.c[j])
	var k := kinds.find(s.c[i])
	var second: bool = s.c.find(s.c[i]) != i
	var at := Vector3((k - (kinds.size() - 1) * 0.5) * 0.056 + 0.007 * float(second), 0.004 + 0.004 * float(second), 0.345 - 0.005 * float(second))
	if not is_across(place):  # There the table is a little nearer, for the cards lie long way down.
		at.z -= 0.02
	var turn := side(place)
	return Transform3D((turn * _face_up()).scaled(Vector3.ONE * 0.58), turn * at)


func is_across(place: int) -> bool:
	return absf(sin(table.yaw_of(place) - table.yaw_of(me))) < 0.5


func spots() -> Array:
	return TableGames.RULES.pairs.moves(s, me).map(func(m: Dictionary) -> Array: return [m.c, _lies(m.c, false).origin])


func touch(key: Variant) -> void:
	table.game.buzz(0.05)
	table.move({"c": key})


func next() -> Dictionary:
	return {"say": words.second if s.u.size() == 1 else words.pick}


func tells() -> String:
	return words.pair.format({"name": Wildlife.inside(Wildlife.short(s.a[s.c[int(s.last.c)]], 0))}) if s.last.get("k") == "pair" and not is_over() else ""


func is_over() -> bool:
	return TableGames.is_over(s)
