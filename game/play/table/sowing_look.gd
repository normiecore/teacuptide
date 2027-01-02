extends TableLook
## Shell sowing (core/tables/shell_sowing.gd): a wooden board with two rows of hollows, and forty-eight shells that go from one
## to the next, each with a small sound. A touch on a hollow of one's own sows it.

const EACH := 0.15  ## Seconds from one shell to the next.

var _shells: Array[Node3D] = []
var _in := []  ## For each hollow, and then the two bowls, the numbers of the shells in it.
var _many: Array[MultiMeshInstance3D] = []


func _init() -> void:
	super()
	scale = Vector3.ONE * 0.94  # So that both bowls are on a narrow screen.


func shown(was: Dictionary) -> void:
	if was.is_empty():
		put(TableModels.board())
		_fill()
		return
	var from: int = s.last.get("from", -1)
	var place: int = s.last.get("p", 0)
	if place > 1 or from < 0 or from >= ShellSowing.SIDE or was.p[place * ShellSowing.SIDE + from] != _in[place * ShellSowing.SIDE + from].size() or int(was.n) + 1 != int(s.n):
		_fill()
		return
	_sow(was, place, from)


## As it lies, without any of the way there.
func _fill() -> void:
	_moving.clear()
	var all: Array = s.p + s.b
	_in = []
	var i := 0
	for where in all.size():
		_in.append([])
		for j in int(all[where]):
			_in[where].append(i)
			i += 1
	while _shells.size() < ShellSowing.ALL:
		_shells.append(Node3D.new())  # Only where it is. They are drawn together, a colour at a time.
		add_child(_shells[-1])
	for where in _in.size():
		for j in _in[where].size():
			_shells[_in[where][j]].transform = _lies(where, j, _in[where].size(), _in[where][j])
	_draw()


func _sow(was: Dictionary, place: int, from: int) -> void:
	var at := place * ShellSowing.SIDE + from
	var hand: Array = _in[at]
	_in[at] = []
	var wait := 0.0
	for to: int in ShellSowing.path(was, place, from):
		var i: int = hand.pop_back()
		_in[to].append(i)
		glide(_shells[i], _lies(to, _in[to].size() - 1, _in[to].size(), i), 0.34, 0.07, wait, _clicks.bind(to))
		wait += EACH
	wait += 0.35
	for end in 14:  # What was taken, and what was left over at the end.
		var should: int = (s.p + s.b)[end]
		while _in[end].size() > should:
			var i: int = _in[end].pop_back()
			var bowl := 12 if _in[12].size() < int(s.b[0]) else 13
			_in[bowl].append(i)
			glide(_shells[i], _lies(bowl, _in[bowl].size() - 1, _in[bowl].size(), i), 0.5, 0.09, wait, _clicks.bind(bowl))
			wait += 0.05


func _clicks(to: int) -> void:
	table.room.sound("clink", 0.22, 1.5 + 0.05 * (to % 6) + (0.35 if to >= 12 else 0.0))


## They lie in a round, and then on top of each other.
func _lies(where: int, j: int, _n: int, i: int) -> Transform3D:
	var near := maxi(me, 0)
	var at := TableModels.pit(int(where - 12 != near), 6) if where >= 12 else TableModels.pit(int(where / ShellSowing.SIDE != near), where % ShellSowing.SIDE)
	var wide: Vector2 = TableModels.PIT[int(where >= 12)]
	var layer := 14 if where >= 12 else 7
	var k := j % layer
	var out := sqrt((k + 0.3) / layer) * 0.74
	return Transform3D(Basis(Vector3.UP, i * 1.7), at + Vector3(cos(k * 2.4) * out * wide.x, 0.004 + 0.011 * (j / layer), sin(k * 2.4) * out * wide.y))


func step(dt: float) -> void:
	var was := is_busy()
	super(dt)
	if was:
		_draw()


func _draw() -> void:
	while _many.size() < TableModels.SHELLS.size():
		var all := MultiMesh.new()
		all.transform_format = MultiMesh.TRANSFORM_3D
		all.mesh = TableModels.shell(_many.size())
		all.instance_count = ShellSowing.ALL / TableModels.SHELLS.size()
		var node := MultiMeshInstance3D.new()
		node.multimesh = all
		node.material_override = table.game.look.paint
		add_child(node)
		_many.append(node)
	for i in _shells.size():
		_many[i % _many.size()].multimesh.set_instance_transform(i / _many.size(), _shells[i].transform)


func spots() -> Array:
	return TableGames.RULES.sowing.moves(s, me).map(func(m: Dictionary) -> Array: return [m.p, TableModels.pit(0, m.p)])


func touch(key: Variant) -> void:
	table.game.buzz(0.1)
	table.move({"p": key})


func next() -> Dictionary:
	return {"say": words.pick}


func tells() -> String:
	var who := table.name_of(int(s.last.p))
	if int(s.last.get("took", 0)) > 0:
		return words.took.format({"who": who, "n": int(s.last.took)})
	return words.again.format({"who": table.name_of(int(s.last.p), true)}) if int(s.last.get("again", 0)) > 0 and int(s.last.p) == me and not table.game.sim.seen("told:sow_again") and _tell_once("told:sow_again") else ""


func _tell_once(what: String) -> bool:
	table.game.sim.mark_seen(what)
	return true


func ending() -> String:
	if s.b[0] == s.b[1]:
		return words.even
	var first := int(s.b[1] > s.b[0])
	return (words.over_me if first == me else words.over).format({"who": table.name_of(first), "n": int(s.b[first])})
