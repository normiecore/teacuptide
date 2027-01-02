extends TableLook
## Island tiles (core/tables/island_tiles.gd). Three lie before whoever has the turn. One that is touched shows where it fits. There it
## hovers, and each touch turns it to the next way that fits. Nothing lies until the button is touched.

const ROW := 0.345  ## Where the three lie: between the whole island and the button under it. And how far apart.
const APART := 0.128
const WAITING := 0.80  ## How large they are until one is over the island.
const HOVERS := 0.050

var _cells := {}  ## Cell to its tile.
var _out: Array[Node3D] = []
var _marks: Array[MeshInstance3D] = []
var _dwellers := {}  ## Cell to whoever lives there.
var _chosen := -1
var _cell := -1
var _ways := []  ## How often it can be turned there,
var _way := 0  ## and which of those it is now.
var _sway := 0.0


func shown(was: Dictionary) -> void:
	var laid: int = s.last.get("c", -1) if not was.is_empty() else -1
	var from: Node3D = null
	if laid >= 0 and laid < s.l.size() and was.l[laid] == "" and s.l[laid] != "":
		var t: int = s.last.get("t", -1)
		if t >= 0 and t < _out.size():
			from = _out[t]
			_out[t] = null
	for c in s.l.size():
		if s.l[c] == "" or _cells.has(c) and _cells[c].get_meta("is") == s.l[c]:
			continue
		if _cells.has(c):
			_cells[c].queue_free()
		_cells[c] = put(TableModels.tile(s.l[c]), self, _at(c))
		_cells[c].set_meta("is", s.l[c])
		if c == laid and from:
			var start := from.global_transform
			_cells[c].global_transform = start
			_cells[c].scale = Vector3.ONE
			glide(_cells[c], _at(c), 0.45 if s.last.p == me else 0.8, 0.02 if s.last.p == me else 0.10, 0.0, func() -> void:
				table.room.sound("place_clay", 0.6, 1.25)
				table.game.buzz(0.1))
	for c: int in _cells.keys():
		if s.l[c] == "":
			_cells[c].queue_free()
			_cells.erase(c)
	if from:
		from.queue_free()
	_lay_out()
	_live(was)


func _at(c: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, TableModels.cell_at(IslandTiles.cells[c]))


func _place(t: int) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * WAITING), Vector3((t - (s.o.size() - 1) * 0.5) * APART - 0.025, 0.012, ROW))


func _lay_out() -> void:
	while _out.size() > s.o.size():
		var last: Node3D = _out.pop_back()
		if last:
			last.queue_free()
	_out.resize(s.o.size())
	for t in s.o.size():
		if _out[t] and _out[t].get_meta("is") == s.o[t]:
			glide(_out[t], _place(t), 0.3, 0.0)
			continue
		if _out[t]:
			_out[t].queue_free()
		_out[t] = put(TableModels.tile(s.o[t]), mine, _place(t).translated(Vector3(0, -0.03, 0.16)))
		_out[t].set_meta("is", s.o[t])
		glide(_out[t], _place(t), 0.45, 0.03, 0.35 if not s.last.is_empty() else 0.1 * t)


## Whoever lives in what has been closed. They come once the tile lies.
func _live(was: Dictionary) -> void:
	for c: int in _dwellers.keys():
		if not s.z.any(func(z: Array) -> bool: return z[0] == c):
			_dwellers[c].queue_free()
			_dwellers.erase(c)
	for z: Array in s.z:
		if _dwellers.has(z[0]):
			continue
		var it := TableModels.dweller(z[1], sin(z[0] * 7.3) * 0.9)
		var holder := Node3D.new()
		add_child(holder)
		put(it.mesh, holder, it.xf)
		_dwellers[z[0]] = holder
		var lies := IslandTiles.middle(s.l[z[0]]) == "w"
		var beside := Vector3(0.020, 0, 0.016) if IslandTiles.on_it(s.l[z[0]]) != "" else Vector3.ZERO
		var to := Transform3D(Basis.IDENTITY, TableModels.cell_at(IslandTiles.cells[z[0]]) + beside + Vector3(0, TableModels.TILE - (0.007 if lies else 0.0), 0))
		holder.transform = to.scaled_local(Vector3.ONE * 0.01)
		if was.is_empty():
			holder.transform = to
		else:
			glide(holder, to, 0.7, 0.05, 0.55, func() -> void: table.room.sound("pop", 0.5, 1.2))


func spots() -> Array:
	var out := []
	for t in _out.size():
		if t != _chosen or _cell < 0:
			out.append([["t", t], _out[t].position + Vector3(0, 0.01, 0)])
	if _chosen >= 0:
		for w: Array in IslandTiles.ways(s.l, s.o[_chosen]):
			if not out.any(func(o: Array) -> bool: return o[0] == ["c", w[0]]):
				out.append([["c", w[0]], TableModels.cell_at(IslandTiles.cells[w[0]]) + Vector3(0, 0.02, 0)])
	return out


func touch(key: Variant) -> void:
	if key[0] == "t":
		var again: bool = key[1] == _chosen
		let_go()
		if not again:
			_choose(key[1])
		return
	if key[1] == _cell:
		_way = (_way + 1) % _ways.size()
	else:
		_cell = key[1]
		_ways = IslandTiles.ways_at(s.l, s.o[_chosen], _cell)
		_way = 0
	table.room.sound("place", 0.3, 1.6)
	table.game.buzz(0.05)
	_hover()
	if _ways.size() > 1 and not table.game.sim.seen("told:tile_turn"):
		table.game.sim.mark_seen("told:tile_turn")
		table.room.say(words.turn, 4.0)


func _choose(t: int) -> void:
	_chosen = t
	table.room.sound("place", 0.3, 1.4)
	table.game.buzz(0.05)
	glide(_out[t], _place(t).translated(Vector3(0, 0.03, 0)), 0.18, 0.0)
	var had := []
	for w: Array in IslandTiles.ways(s.l, s.o[t]):
		if w[0] not in had:
			had.append(w[0])
			_marks.append(put(TableModels.mark(), self, _at(w[0]), false))


## Turned the same way as the letters are, and always the shorter way round.
func _hover() -> void:
	var to := _at(_cell).translated(Vector3(0, HOVERS, 0))
	to.basis = Basis(Vector3.UP, -_ways[_way] * TAU / 6.0)
	glide(_out[_chosen], to, 0.3, 0.0)


func let_go() -> void:
	for m: MeshInstance3D in _marks:
		m.queue_free()
	_marks.clear()
	if _chosen >= 0 and _chosen < _out.size() and is_instance_valid(_out[_chosen]):
		glide(_out[_chosen], _place(_chosen), 0.3, 0.0)
	_chosen = -1
	_cell = -1


func next() -> Dictionary:
	if _chosen < 0:
		return {"say": words.pick}
	return {"say": words.where} if _cell < 0 else {"say": words.do, "do": _lay}


func _lay() -> void:
	if _chosen >= 0 and _cell >= 0:
		table.move({"t": _chosen, "c": _cell, "r": _ways[_way]})


func step(dt: float) -> void:
	super(dt)
	_sway += dt
	for m: MeshInstance3D in _marks:  # They breathe, all together and slowly.
		m.scale = Vector3.ONE * (1.0 if table.game.view.still else 1.0 + 0.03 * sin(_sway * 2.6))


func tells() -> String:
	var new: int = s.last.get("new", 0)
	if new < 1 or new > s.z.size():
		return ""
	return words.new.format({"name": Wildlife.inside(Wildlife.short(s.z[-1][1], 0))})
