extends TableLook
## Dominoes with shells for dots (core/tables/table_dominoes.gd). Mine lean towards me over the edge of the table. One that is
## touched shows at the end of the line where it fits, and a second touch tries the other end.

const SHELF := Vector3(-0.345, 0, -0.15)  ## The ones that are left.
const MOST_OUT := 0.255  ## How far the line goes to the side before it turns.

var _laid: Array[Node3D] = []  ## In the order of the line.
var _held := {}  ## Mine: number to its node.
var _backs := {}  ## Place to what the others hold.
var _heap: MeshInstance3D
var _chosen := -1
var _ends := []
var _end := 0


func shown(was: Dictionary) -> void:
	var from := Transform3D()
	var has_from := false
	var laid: bool = s.last.get("k") == "lay" and not was.is_empty() and s.l.size() == was.l.size() + 1
	if laid:
		var i: int = s.last.get("i", -1)
		if _held.has(i):
			from = mine.transform * (_held[i] as Node3D).transform
			_held[i].queue_free()
			_held.erase(i)
			has_from = true
		elif int(s.last.p) < s.at.size():
			from = Transform3D(side(int(s.last.p)), side(int(s.last.p)) * Vector3(0, 0.05, 0.36))
			has_from = true
	_line(laid, from, has_from)
	_hold(was)
	_others()
	if is_instance_valid(_heap):
		_heap.queue_free()
	_heap = put(TableModels.heap(s.d.size()), self, Transform3D(Basis.IDENTITY, SHELF)) if not s.d.is_empty() else null


func _line(grew: bool, from: Transform3D, has_from: bool) -> void:
	var new := -1
	if grew and _laid.size() == s.l.size() - 1:
		new = 0 if int(s.last.get("e", 1)) == 0 and s.l.size() > 1 else s.l.size() - 1
		var node := put(TableModels.domino(_number(s.l[new])))
		_laid.insert(new, node)
		if has_from:
			node.transform = from
	elif _laid.size() != s.l.size() or range(s.l.size()).any(func(i: int) -> bool: return (_laid[i] as MeshInstance3D).mesh != TableModels.domino(_number(s.l[i]))):
		for node: Node3D in _laid:
			node.queue_free()
		_laid.clear()
		for l: Array in s.l:
			_laid.append(put(TableModels.domino(_number(l))))
	var all := line_up(s.l, int(s.o))
	for i in _laid.size():
		if i == new and has_from:
			glide(_laid[i], all[i], 0.55, 0.08, 0.0, func() -> void:
				table.room.sound("place_clay", 0.5, 1.6)
				table.game.buzz(0.08))
		else:
			_laid[i].transform = all[i]


static func _number(l: Array) -> int:
	return mini(l[0], l[1]) * 10 + maxi(l[0], l[1])


## Where each lies: from the first in the middle to the right and then towards me, and to the left and then away from me.
## A double lies across.
static func line_up(l: Array, first: int) -> Array:
	var out := []
	out.resize(l.size())
	if l.is_empty():
		return out
	var long := TableModels.DOMINO.x + 0.002
	var wide := TableModels.DOMINO.z + 0.002
	for way: int in [1, -1]:
		var x := 0.0
		var row := 0.0
		var dir := float(way)
		var i := first
		while i >= 0 and i < l.size():
			var towards: Array = l[i] if way == 1 else [l[i][1], l[i][0]]  # As the line runs on this side.
			var across: bool = l[i][0] == l[i][1]
			var takes := wide if across else long
			var yaw := 0.0
			var at := Vector3()
			if i == first:
				at = Vector3(0, 0, 0)
				x = takes * 0.5 * dir
			elif absf(x + dir * takes) > MOST_OUT and not across:  # Round the corner.
				at = Vector3(x + dir * wide * 0.5, 0, row + way * (long - wide) * 0.5)
				yaw = -PI * 0.5 * way
				row += way * long
				x += dir * wide
				dir = -dir
				out[i] = _lies(at, yaw + (PI if towards[0] > towards[1] else 0.0))
				i += way
				continue
			else:
				at = Vector3(x + dir * takes * 0.5, 0, row)
				x += dir * takes
			if across:
				yaw = PI * 0.5
			else:
				yaw = 0.0 if dir > 0.0 else PI
			out[i] = _lies(at, yaw + (PI if towards[0] > towards[1] else 0.0))
			i += way
	return out


static func _lies(at: Vector3, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), at)


func _hold(was: Dictionary) -> void:
	var have: Array = s.h[me] if me >= 0 else []
	for i: int in _held.keys():
		if i not in have:
			_held[i].queue_free()
			_held.erase(i)
	for j in have.size():
		var i: int = have[j]
		if not _held.has(i):
			_held[i] = put(TableModels.domino(i), mine, Transform3D(Basis.IDENTITY, SHELF + Vector3(0, 0.03, 0)), false)
		glide(_held[i], _in_my_hand(j), 0.45, 0.04, 0.06 * j if was.is_empty() else 0.0)


func _in_my_hand(j: int) -> Transform3D:
	var n: int = s.h[me].size()
	var across := 4 if n <= 8 else 5 if n <= 10 else 7
	var at := in_hand(j, n, across, Vector2(0.088, 0.052) * (1.0 if across == 4 else 0.82 if across == 5 else 0.62), 1.02 if across == 4 else 0.84 if across == 5 else 0.64, 0.0 if s.h[me][j] != _chosen else 0.02)
	return at


func _others() -> void:
	for p: int in _backs.keys():
		_backs[p].queue_free()
	_backs.clear()
	for p in s.at.size():
		if p != me and not s.h[p].is_empty():
			_backs[p] = put(TableModels.backs(s.h[p].size(), false), self, Transform3D(side(p), side(p) * Vector3(0, 0, 0.375)))


func spots() -> Array:
	var out: Array = s.h[me].map(func(i: int) -> Array: return [i, mine.transform * (_held[i] as Node3D).position])
	if _chosen >= 0:
		out = out.filter(func(o: Array) -> bool: return o[0] != _chosen)
		out.append([_chosen, (_held[_chosen] as Node3D).position])
		if _ends.size() > 1:
			out.append(["other", _ghost(_ends[1 - _end]).origin])
	return out


func touch(key: Variant) -> void:
	if key is int and key != _chosen:
		var ends := TableDominoes.fits(s, key)
		let_go()
		table.game.buzz(0.05)
		if ends.is_empty():
			table.room.sound("place", 0.2, 0.9)
			return
		_chosen = key
		_ends = ends
		_end = 0
	elif _ends.size() > 1:
		_end = 1 - _end
	table.room.sound("place", 0.3, 1.5)
	if _chosen >= 0:
		glide(_held[_chosen], _ghost(_ends[_end]), 0.35, 0.03)


## Where it would lie at that end, a little over the table.
func _ghost(e: int) -> Transform3D:
	var l: Array = s.l.duplicate(true)
	var first := int(s.o)
	if l.is_empty():
		l = [[_chosen / 10, _chosen % 10]]
	elif e == 1:
		var near: int = l[-1][1]
		l.append([near, _chosen / 10 + _chosen % 10 - near])
	else:
		var near: int = l[0][0]
		l.push_front([_chosen / 10 + _chosen % 10 - near, near])
		first += 1
	var at: Transform3D = line_up(l, first)[-1 if e == 1 or s.l.is_empty() else 0]
	return at.translated(Vector3(0, 0.045, 0))


func let_go() -> void:
	var was := _chosen
	_chosen = -1
	if was >= 0 and _held.has(was) and me >= 0 and was in s.h[me]:
		glide(_held[was], _in_my_hand(s.h[me].find(was)), 0.3, 0.02)


func next() -> Dictionary:
	if _chosen >= 0:
		return {"say": words.do, "do": func() -> void: table.move({"i": _chosen, "e": _ends[_end]})}
	if not TableDominoes.can_lay(s, me):
		return {"say": words.take if not s.d.is_empty() else words.pass, "do": func() -> void: table.move({"d": 1})}
	return {"say": words.pick}


func tells() -> String:
	var k: String = s.last.get("k", "")
	if int(s.last.get("p", -1)) == me or TableGames.is_over(s):
		return ""
	return words[k].format({"who": table.name_of(int(s.last.p))}) if k in ["took", "none"] else ""


func ending() -> String:
	for p in s.at.size():
		if s.h[p].is_empty():
			return words.over.format({"who": table.name_of(p)})
	return words.stuck
