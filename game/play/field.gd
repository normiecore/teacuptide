class_name FieldPlay
extends Node
## Working a field by touch, a row at a time: mending the plough, ploughing, sowing, watering, picking, and what each
## place adds of its own. The rules are in core/fields.gd, and world/field.gd draws it.

const PICKS := "row"  ## What Pick does here: a row at a time.
const SOWS := "sow_row"  ## And for sowing it from end to end.
const PACE := 0.42  ## Seconds a bed takes to plough.

var game: Node
var _bed := ""  ## The one the satchel was opened for.
var _place := ""
var _look := 0.0
var _ploughing := false
var _told_wild := false


func _init(main: Node) -> void:
	game = main


## The place with a field that the player stands in, or "".
func here() -> String:
	if game.shore == null or not game.sim.ashore:
		return ""
	var at: String = game.sim.here()
	if not Fields.TILES.has(at):
		return ""
	var part := Field.part_of(game.shore, at)
	return at if part and part.has_node("field") else ""


## Whether the player is by an empty bed that this would grow in.
func has_room(id: String) -> bool:
	var place := here()
	return place != "" and Fields.suits(game.sim, place, id) and not Fields.empty_beds(game.sim, place).is_empty()


## The field of a place as it is drawn.
func view(place: String) -> Field:
	return Field.part_of(game.shore, place).get_node("field")


## A part of a landing has just been laid out, and its field with it.
func lay_out(shore: Shore) -> void:
	if not Fields.TILES.has(shore.place):
		return
	var part: Shore = shore.aside if shore.aside else shore
	if not part.has_node("field"):
		Field.on(part, shore.place)
	(part.get_node("field") as Field).show_all(game.sim, game.clock.now())


# --- Touch --------------------------------------------------------------------------------------------------------------


## The nearest thing to a touch: [what, which, how far].
func _under(at: Vector2) -> Array:
	var best := ["", "", game.REACH * 1.1]
	var place := here()
	if place == "":
		return best
	var v := view(place)
	var seen := func(what: String, which: String, where: Vector3) -> void:
		var there := v.part.to_global(where)
		var away: float = game.screen_gap(there, at) if there.distance_to(game.person.global_position) < CloseUp.FAR else INF
		if away < best[2]:
			best[0] = what
			best[1] = which
			best[2] = away
	for b: String in Fields.ploughed(game.sim, place):
		seen.call("bed", b, v.bed_at(b) + Vector3(0, _half_high(place, b), 0))
	for b: String in v.overgrown(game.sim):
		if b != v.next_bed(game.sim) or not v.plough or not v.plough.visible:  # There the touch is for the plough.
			seen.call("wild", b, v.bed_at(b) + Vector3(0, 0.3, 0))
	if v.plough and v.plough.visible:
		seen.call("plough", "", v.plough.position + Vector3(0, 0.35, 0))
	if v.weed and v.weed.visible:
		seen.call("weed", "", v.weed.position + Vector3(0, 0.2, 0))
	if v.gate:
		seen.call("gate", "", v.gate.position + Vector3(0, 0.4, 0))
	return best


func _half_high(place: String, b: String) -> float:
	var at := Fields.stage(game.sim, place, b, game.clock.now())
	return 0.1 if at < 0 else minf(PlantModels.height(Fields.beds(game.sim, place)[b].id, at) * 0.5, 0.7)


func gap(at: Vector2) -> float:
	var found := _under(at)
	return found[2] if found[0] != "" else INF


func tap(at: Vector2) -> bool:
	var found := _under(at)
	if found[0] == "" or _ploughing:
		return found[0] != ""
	var place := here()
	var v := view(place)
	game.sound.play("tap")
	var to: Vector2i
	match found[0]:
		"bed", "wild": to = Field.tile(place, found[1])
		"plough": to = Field.tile(place, v.next_bed(game.sim))
		"weed": to = Field.WEED
		"gate": to = Shore.tile_under(v.gate.position.x, v.gate.position.z)
	game.walker.go([to] as Array[Vector2i], true, func() -> void:
		if here() == place:
			call("_use_" + found[0], place, found[1]))
	return true


func _use_plough(place: String, _which: String) -> void:
	var sim: Sim = game.sim
	Unfold.met_alone(sim, "field", game.clock.now())
	Tasks.found(sim, "field")
	game.nipper.knows("field")
	if Fields.has_plough(sim):
		_plough(place)
	elif _missing() == "":
		var v := view(place)
		game.wild.ask(game.ashore.part(), func() -> Vector3: return v.plough.global_position + Vector3(0, 0.35, 0), [["mend", game.words.fields.mend, _mend.bind(place)]])
		game.hud.say(game.words.fields.can_mend, 6.0)
	else:
		Carry.want(game.sim, Fields.PLOUGH, "plough")
		var short: Array = Fields.PLOUGH.keys().filter(func(m: String) -> bool: return Carry.at_hand(game.sim, m) < int(Fields.PLOUGH[m]))
		game.hud.say("%s %s" % [game.words.fields.broken % _missing(), game.where_from(short[0])], 7.0)


func _mend(place: String) -> void:
	if here() == place and Fields.mend_plough(game.sim):
		_do("hammer", "make")
		_after(place)
		game.hud.say(game.words.fields.mended, 6.0)


## Up on the terraces, where grass has grown over the rows. They only go there, and the first time it says what the place is.
func _use_wild(_place_: String, _which: String) -> void:
	if not _told_wild:
		_told_wild = true
		game.hud.say(game.words.fields.overgrown, 6.0)


func _missing() -> String:
	var out := PackedStringArray()
	for m: String in Fields.PLOUGH:
		var short := int(Fields.PLOUGH[m]) - Carry.at_hand(game.sim, m)
		if short > 0:
			out.append("%d %s" % [short, game.words.fields.wants[m][0 if short == 1 else 1]])
	return " and ".join(out)


## Along the row with the plough in front, and the earth turns behind it. The rules have it from the first step, so
## nothing is lost if somebody leaves half way.
func _plough(place: String) -> void:
	var v := view(place)
	var row := Fields.plough(game.sim, place)
	if row < 0:
		return
	_ploughing = true
	game.save()
	var beds := range(Fields.ROWS[place][row]).map(func(c: int) -> String: return Fields.bed(row, c))
	v.plough.set_meta("held", true)
	var m: Array[MeshInstance3D] = []
	for i in beds.size():
		if not is_instance_valid(v) or here() != place:
			break
		var from: Vector3 = v.bed_at(beds[i])
		var to: Vector3 = v.bed_at(beds[mini(i + 1, beds.size() - 1)])
		var t := v.create_tween()
		if to != from:
			v.plough.rotation = Vector3(0, atan2(-(to - from).z, (to - from).x), 0)
			t.tween_property(v.plough, "position", to, PACE)
		else:
			t.tween_interval(PACE)
		if game.sound.has("scoop"):
			game.sound.effect("scoop", 0.8 + 0.05 * (i % 3), 0.6)
		game.buzz(0.12)
		v.cut(beds[i])
		var kit := MeshKit.new(i + 1)
		DuneModels.bed(kit, Vector3.ZERO, place == "grass_shoulder")
		var one: MeshInstance3D = game.look.put(kit, v, from, false)
		one.scale = Vector3(0.2, 1.0, 0.2)
		one.create_tween().tween_property(one, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		m.append(one)
		await t.finished
	_ploughing = false
	if is_instance_valid(v):
		v.plough.remove_meta("held")
		v.show_all(game.sim, game.clock.now(), true)
		for one in m:
			one.queue_free()
	if not game.sim.seen("ploughed"):
		game.sim.mark_seen("ploughed")
		game.hud.say(game.words.fields.ploughed, 6.0)


func _use_weed(place: String, _which: String) -> void:
	var sim: Sim = game.sim
	var best := -1
	var most := 0
	for row in Fields.rows(sim, place):
		var n := Fields.beds(sim, place).keys().filter(func(b: String) -> bool: return Fields.row_of(b) == row and not Fields.beds(sim, place)[b].get("rich", false)).size()
		if n > most:
			best = row
			most = n
	if best < 0:
		game.hud.say(game.words.fields.weed_none if Fields.beds(sim, place).is_empty() else game.words.fields.weed_enough, 6.0)
		return
	var v := view(place)
	game.wild.ask(game.ashore.part(), func() -> Vector3: return v.weed.global_position + Vector3(0, 0.2, 0), [["rake", game.words.fields.weed_rake, _rake_in.bind(place, best)]])


func _rake_in(place: String, best: int) -> void:
	var sim: Sim = game.sim
	if here() != place or not view(place).weed.visible:
		return
	var from: Vector3 = view(place).weed.global_position
	Fields.rake_in(sim, best, game.clock.now())
	_do("dig", "scoop")
	for b: String in Fields.beds(sim, place):
		if Fields.row_of(b) == best:
			_toss(place, from, b)
	_after(place)
	game.hud.say(game.words.fields.weed_in, 6.0)


## A handful of weed flies to a bed.
func _toss(place: String, from: Vector3, b: String) -> void:
	var v := view(place)
	var kit := MeshKit.new(3)
	kit.ball(Vector3.ZERO, Vector3(0.16, 0.07, 0.12), Color("6d5a2c"), 9, 5, 0.12)
	var one: MeshInstance3D = game.look.put(kit, v, Vector3.ZERO, false)
	var a := v.part.to_local(from)
	var to := v.bed_at(b) + Vector3(0.0, 0.08, 0.16)
	var t := one.create_tween()
	t.tween_method(func(k: float) -> void: one.position = a.lerp(to, k) + Vector3(0, 0.8 * sin(k * PI), 0), 0.0, 1.0, 0.7 + 0.08 * int(b.get_slice("_", 1)))
	t.tween_property(one, "scale", Vector3(1.3, 0.2, 1.3), 0.5)
	t.tween_callback(one.queue_free)


func _use_gate(place: String, _which: String) -> void:
	if Fields.has_creek(game.sim):
		game.hud.open_choice(game.words.fields.shut, [[game.words.fields.shut_yes, _shut_gate.bind(place)], [game.words.fields.shut_no, game.hud.close]])
		return
	if not Fields.let_in(game.sim, game.clock.now()):
		return
	Unfold.met_alone(game.sim, "creek", game.clock.now())
	_do("haul", "water")
	_after(place)
	if not Swamp.has_been(game.sim):  # Whoever has had a swamp knows what a creek does.
		game.hud.say(game.words.fields.creek, 7.0)


func _shut_gate(place: String) -> void:
	game.hud.close()
	if Fields.shut_out(game.sim, game.clock.now()):
		_do("haul", "water")
		_after(place)


func _use_bed(place: String, b: String) -> void:
	var sim: Sim = game.sim
	var now: float = game.clock.now()
	var words: Dictionary = game.words.fields
	if not Fields.beds(sim, place).has(b):
		_bed = b
		_place = place
		if _things().is_empty():
			var any: bool = not sim.state.bag.seeds.is_empty() or not sim.state.bag.potted.is_empty()
			game.hud.say(game.words.beds.windy if any else words.none, 6.0)
			return
		game.satchel.open("field")
		game.hud.say(words["choose_" + place], 5.0)
		return
	var row := Fields.row_of(b)
	var id: String = Fields.beds(sim, place)[b].id
	if Fields.stage(sim, place, b, now) < 0:  # From a newer build.
		game.hud.say(words.growing, 5.0)
	elif is_ripe(place, b):
		game.sound.play("tap")  # Pick all lies beside it.
	elif Fields.can_water(sim, place, b, now):
		for each: String in Fields.beds(sim, place).keys():
			if Fields.row_of(each) == row:
				Fields.water(sim, place, each, now)
		_do("water", "water")
		_after(place)
	else:
		var up := Fields.stage(sim, place, b, now) == 2
		var at_home := Fields.pace(sim, place, id) > 1.0
		game.hud.say(words.picked if up else words.fast if at_home else words.growing, 6.0)
		game.sound.effect("plant", 1.0, 0.5)
	if Fields.stage(sim, place, b, now) >= 0:
		game.wild.touched_bed(self, game.ashore.part(), b)


# --- What goes in and comes out -------------------------------------------------------------------------------------------


## What could go in, for the satchel laid out for it: [[kind, id]].
func _things() -> Array:
	var bag: Dictionary = game.sim.state.bag
	var out := []
	for id: String in game.content.plants:
		if not Fields.suits(game.sim, _place, id):
			continue
		if int(bag.seeds.get(id, 0)) > 0:
			out.append(["seed", id])
		if MakeSpace.potted(game.sim, id) > 0:
			out.append(["potted", id])
	# What is at home there comes first.
	out.sort_custom(func(a: Array, b: Array) -> bool: return Fields.is_at_home(game.sim, _place, a[1]) and not Fields.is_at_home(game.sim, _place, b[1]))
	return out


func fill(_cloth: Cloth) -> void:
	for each: Array in _things():
		if each[0] == "seed":
			game.satchel.add_seed(each[1])
		else:
			game.satchel.add_potted(each[1])


## One seed for each touch, or a dug-up plant. A button beside it plants the rest of the row (`sow_on`).
func act(thing: Dictionary) -> void:
	game.hud.cloth.open = false
	game.hud.hush()
	if here() != _place:
		return
	var now: float = game.clock.now()
	if not Fields.put_in(game.sim, _place, _bed, thing.kind, thing.id, now):
		return
	_do("dig", "scoop")
	_after(_place)
	game.wild.touched_bed(self, game.ashore.part(), _bed)


func _pick(place: String, row: int) -> void:
	gathered(Fields.pick_row(game.sim, place, row, game.clock.now()), func(b: String) -> Vector3: return middle(place, b))
	_after(place)


## What came of picking several beds at once flies to the satchel and is named: {bed: {gift, seed, n}}, and where each stands.
func gathered(got: Dictionary, from: Callable) -> void:
	_do("pick", "pick")
	var n := {}
	var seeds := {}
	var i := 0
	for b: String in got:
		n[got[b].gift] = int(n.get(got[b].gift, 0)) + int(got[b].n)
		if got[b].seed:
			seeds[got[b].gift] = true
		var flying := Node3D.new()
		game.add_child(flying)
		game.look.put_mesh(PlantModels.gift(got[b].gift), flying)
		flying.global_position = from.call(b)
		get_tree().create_timer(0.09 * i).timeout.connect(func() -> void: game.into_satchel(flying, flying.queue_free))
		i += 1
	var said := PackedStringArray()
	for id: String in n:
		var gift: String = game.content.plants[id].gift
		said.append(("%d × %s" % [n[id], gift] if n[id] > 1 else Sayings.capital(gift)) + ((game.words.cuttings.and_one if Cuttings.is_one(id) else game.words.fields.and_seed) if seeds.has(id) else ""))
	if said.size() > Hud.GOT_LINES:  # No more than that can be read beside the satchel.
		var rest := said.size() - Hud.GOT_LINES + 1
		said = said.slice(0, -rest)
		said.append(game.words.fields.and_more % rest)
	game.hud.got("\n".join(said))
	game.pastimes.wool_came(Fleece.of_heads(Fleece.COTTON, int(n.get(Fleece.COTTON, 0))))


# --- For the button beside a plant (play/wild.gd) ---------------------------------------------------------------------------


func middle(place: String, b: String) -> Vector3:
	var v := view(place)
	return v.part.to_global(v.bed_at(b) + Vector3(0, _half_high(place, b), 0))


## What stands there, how big it is, and seconds until there is more of it: [id, stage, seconds], or nothing.
func plant_at(place: String, b: String) -> Array:
	var now: float = game.clock.now()
	var at := Fields.stage(game.sim, place, b, now)
	return [] if at < 0 else [Fields.beds(game.sim, place)[b].id, at, Fields.waits(game.sim, place, b, now)]


func is_ripe(place: String, b: String) -> bool:
	return Fields.has_gift(game.sim, place, b, game.clock.now())


## More of the same seed, and room for it in the row.
func can_sow_on(place: String, b: String) -> bool:
	var id: String = Fields.beds(game.sim, place).get(b, {}).get("id", "")
	return int(game.sim.state.bag.seeds.get(id, 0)) > 0 and Fields.suits(game.sim, place, id) \
			and Array(Fields.empty_beds(game.sim, place)).any(func(each: String) -> bool: return Fields.row_of(each) == Fields.row_of(b))


func sow_on(place: String, b: String) -> void:
	if Fields.sow_row(game.sim, place, Fields.row_of(b), Fields.beds(game.sim, place)[b].id, game.clock.now()).is_empty():
		return
	_do("dig", "scoop")
	_after(place)


func pick_ripe(place: String, b: String) -> void:
	_pick(place, Fields.row_of(b))


## Returns the step that `undo` takes back.
func dig(place: String, b: String) -> Dictionary:
	var was: Dictionary = Fields.beds(game.sim, place).get(b, {})
	if Fields.dig_up(game.sim, place, b, game.clock.now()) == "":
		return {}
	_after(place)
	return {"was": was, "potted": game.sim.state.bag.potted.back()}


func undo(place: String, b: String, step_: Dictionary) -> bool:
	if not Fields.undo_dig(game.sim, Fields.beds(game.sim, place), b, step_.was, step_.potted):
		return false
	_after(place)
	return true


func _do(what: String, heard: String) -> void:
	game.person.action = what
	if game.sound.has(heard):
		game.sound.effect(heard, 1.0, 0.8)
	await get_tree().create_timer(0.9).timeout
	if game.person.action == what:
		game.person.action = ""


func _after(place: String) -> void:
	view(place).show_all(game.sim, game.clock.now(), true)
	game.save()


## Things grow while somebody looks on.
func step(dt: float) -> void:
	_look -= dt
	if _look > 0.0 or _ploughing:
		return
	_look = 1.0
	var place := here()
	if place != "":
		view(place).show_all(game.sim, game.clock.now(), true)
		if place == "grass_shoulder" and not game.sim.seen("wind_sown") and Fields.beds(game.sim, place).values().any(func(p: Dictionary) -> bool: return p.get("blown", false)):
			game.sim.mark_seen("wind_sown")
			game.nipper.later_here(game.words.fields.blown, place)
