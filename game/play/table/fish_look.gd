extends TableLook
## Go Fish (core/tables/table_fish.gd). My cards lean towards me, one pile for each kind. Touch a kind, and with more than two at
## the table touch whoever is to be asked. What they have comes across, or a card comes up out of the pool.

var _kinds := {}  ## Mine: kind to its pile.
var _backs := {}
var _sets := {}  ## [place, kind] to the card that lies there for all four.
var _pool: MeshInstance3D
var _chosen := -1
var _whom := -1


func shown(was: Dictionary) -> void:
	_pool_now()
	_others()
	_four()
	if was.is_empty() or not s.last.has("f") or int(was.n) + 1 != int(s.n):
		_hold(0.0)
		return
	var p: int = s.last.p
	var w: int = s.last.w
	var wait := 0.0
	var fish: int = s.last.f
	if s.last.k == "got":
		for i in int(s.last.n):
			_travels(fish, w, p, wait, true)
			wait += 0.18
	elif s.last.k == "fished":
		_travels(fish if int(s.last.n) > 0 else -1, -1, p, 0.5, int(s.last.n) > 0)
		wait = 0.5
	_hold(wait + 0.5)


func _face(id: String, card: Node3D) -> void:
	picture(id, card, Vector2(0.072, 0.092), " side")


## One card on its way from somebody, or from the pool for -1. With its picture up if everybody knows what it is.
func _travels(fish: int, from: int, to: int, wait: float, open: bool) -> void:
	if fish < -1 or fish >= s.f.size() or from >= s.at.size() or to < 0 or to >= s.at.size():
		return
	var card := Node3D.new()
	add_child(card)
	put(TableModels.card(true), card)
	if open and fish >= 0:
		_face(s.f[fish], card)
	var up := Basis(Vector3.BACK, PI) if open and fish >= 0 else Basis.IDENTITY
	card.transform = Transform3D((side(from) if from >= 0 else Basis.IDENTITY) * up.scaled(Vector3.ONE * 0.7), (side(from) * Vector3(0, 0.05, 0.36)) if from >= 0 else Vector3(0, 0.03, 0))
	glide(card, Transform3D(side(to) * up.scaled(Vector3.ONE * 0.9), side(to) * Vector3(0, 0.07, 0.38)), 0.8, 0.10, wait, func() -> void:
		card.queue_free()
		table.room.sound("place", 0.35, 1.5))


func _pool_now() -> void:
	if is_instance_valid(_pool):
		_pool.queue_free()
	_pool = put(TableModels.heap(s.d.size(), true)) if not s.d.is_empty() else null


func _others() -> void:
	for p: int in _backs.keys():
		_backs[p].queue_free()
	_backs.clear()
	for p in s.at.size():
		if p != me and not s.h[p].is_empty():
			_backs[p] = put(TableModels.backs(s.h[p].size(), true), self, Transform3D(side(p), side(p) * Vector3(0, 0, 0.375)))


## All four of a kind lie as one card on the table before whoever has them.
func _four() -> void:
	for key: Array in _sets.keys():
		_sets[key].queue_free()
	_sets.clear()
	for p in s.at.size():
		for i in s.k[p].size():
			var card := Node3D.new()
			add_child(card)
			put(TableModels.card(true), card)
			_face(s.f[s.k[p][i]], card)
			var turn := side(p)
			var at := Vector3((i % 5 - (mini(5, s.k[p].size()) - 1) * 0.5) * 0.062, 0.004, 0.245 - 0.080 * (i / 5))
			card.transform = Transform3D((turn * Basis(Vector3.BACK, PI)).scaled(Vector3.ONE * 0.62), turn * at)
			_sets[[p, s.k[p][i]]] = card


func _hold(wait: float) -> void:
	var have := _mine()
	for k: int in _kinds.keys():
		if k not in have or _kinds[k].get_meta("n") != s.h[me].count(k):
			_kinds[k].queue_free()
			_kinds.erase(k)
	for j in have.size():
		var k: int = have[j]
		var to := _in_my_hand(j, have.size(), false)
		if not _kinds.has(k):
			var pile := Node3D.new()
			mine.add_child(pile)
			var n: int = s.h[me].count(k)
			pile.set_meta("n", n)
			for i in n:  # The ones behind stand out a little, so that anybody sees how many there are.
				var card := Node3D.new()
				pile.add_child(card)
				put(TableModels.card(true), card, Transform3D.IDENTITY, false)
				card.transform = Transform3D(Basis(Vector3.BACK, PI), Vector3(0.010 * (i - (n - 1) * 0.5), -0.004 * (n - 1 - i), 0.010 * (i - (n - 1) * 0.5)))
				if i == n - 1:
					_face(s.f[k], card)
			_kinds[k] = pile
			pile.transform = to.translated(Vector3(0, -0.06, 0.25))
			glide(pile, to, 0.4, 0.02, wait + 0.05 * j)
		else:
			glide(_kinds[k], to, 0.3, 0.0, wait)


func _mine() -> Array:
	return range(TableFish.KINDS).filter(func(k: int) -> bool: return k in s.h[me]) if me >= 0 else []


func _in_my_hand(j: int, n: int, up: bool) -> Transform3D:
	var across := 4 if n <= 4 else ceili(n / 2.0)
	var size := 0.96 if across <= 4 else 0.80
	return in_hand(j, n, across, Vector2(0.094, 0.118) * size / 0.96, size * 0.96, 0.03 if up else 0.0)


func spots() -> Array:
	var out := []
	for k: int in _kinds:
		out.append([["k", k], mine.transform * (_kinds[k] as Node3D).position])
	if _chosen >= 0 and s.at.size() > 2:
		for p: int in _backs:
			out.append([["p", p], (_backs[p] as Node3D).position + Vector3(0, 0.04, 0)])
	return out


func touch(key: Variant) -> void:
	table.game.buzz(0.05)
	table.room.sound("place", 0.3, 1.5)
	if key[0] == "p":
		_whom = key[1]
		return
	var was := _chosen
	let_go()
	if key[1] == was:
		return
	_chosen = key[1]
	_whom = 1 - me if s.at.size() == 2 else -1
	var have := _mine()
	glide(_kinds[_chosen], _in_my_hand(have.find(_chosen), have.size(), true), 0.2, 0.0)


func let_go() -> void:
	var was := _chosen
	_chosen = -1
	_whom = -1
	var have := _mine()
	if was in have and _kinds.has(was):
		glide(_kinds[was], _in_my_hand(have.find(was), have.size(), false), 0.2, 0.0)


func next() -> Dictionary:
	if _chosen < 0:
		return {"say": words.pick}
	if _whom < 0:
		return {"say": words.whom}
	return {"say": words.do.format({"name": _called(_chosen)}), "do": func() -> void: table.move({"k": _chosen, "w": _whom})}


func _called(k: int) -> String:
	return Wildlife.inside(Wildlife.short(s.f[k], 0)) if k >= 0 and k < s.f.size() else ""


func tells() -> String:
	if not s.last.has("f") or TableGames.is_over(s):
		return ""
	var p: int = s.last.p
	var who := table.name_of(p)
	var out: String = words.asks.format({"who": who, "whom": table.name_of(int(s.last.w), true), "name": _called(s.last.f)}) + " "
	if int(s.last.get("set", -1)) >= 0:
		return words.set.format({"who": who, "name": _called(s.last.set)})
	match s.last.k:
		"got": return out + words.got.format({"n": int(s.last.n)})
		"none": return out + words.none
	return out + (words.lucky if int(s.last.n) > 0 else words.fished).format({"who": table.name_of(p, true)})
