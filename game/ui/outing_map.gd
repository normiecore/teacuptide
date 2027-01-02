class_name OutingMap
extends MapView
## The other side of the map: what there is to go and do (core/outings.gd), each under its own name where it begins. The names
## lie the way the places do. `chosen` is given the outing's id.

const POINTS := 16.0


func _gather() -> void:
	for one: Dictionary in Outings.open_ones(game.sim):
		var from := _crab if one.at == "home" else on(IslandMap.spot(one.at))
		var points := mini(Paper.pt(POINTS), 20)
		var n := {"place": one.id, "says": one.get("short", one.name), "inner": false, "new": false, "folded": false, "here": false, "who": "", "from": from, "points": points, "face": 0.0}
		n.tall = maxf(30.0, points * 1.1 + 11.0)
		n.top = n.tall
		n.wide = _font.get_string_size(n.says, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + 22.0
		_with_friends(n)
		_names.append(n)


## Friends are on the side with the places.
func _where_all_are() -> Dictionary:
	return {}


## Whether every name has room of its own. If not, a list says it better.
func has_room() -> bool:
	var page := Rect2(Vector2.ZERO, size).grow_individual(SPILL, 1.0, SPILL, 1.0)
	return _names.all(func(n: Dictionary) -> bool: return page.encloses(n.box) and not _names.any(func(o: Dictionary) -> bool: return _over_each_other(n, o)))


## The coast path is drawn as it goes, once it can be walked.
func _draw() -> void:
	if Outings.is_open(game.sim, CoastWalk.ID):
		var last := Vector2.INF
		for p: Vector3 in CoastPath.line():
			var at := on(p)
			if at.distance_to(last) < 6.5:
				continue
			last = at
			draw_circle(at + Vector2(0, 0.8), 2.6, Color(0.08, 0.14, 0.16, 0.45), true, -1, true)
			draw_circle(at, 2.1, Cloth.CREAM, true, -1, true)
	super()
