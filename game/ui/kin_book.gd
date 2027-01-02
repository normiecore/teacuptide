class_name KinBook
extends AnimalBook
## The Field Journal, opened at those who live with you: each with its name, how it is at the age it is now, what it likes, what
## you made for it and what has happened, with the dates. The rules are in core/kin.gd and the words in data/kin.json.

const MINE := "home"
const LOOKS := {"little": 0.74, "young": 0.88, "grown": 1.0}  ## Beside a grown one, on its picture.

const PORTRAIT_ORDER := ["little", "young", "grown"]
## Where each stands in the family portrait, from the front.
const PLACES := [Vector3(-0.30, 0, 0.95), Vector3(0.32, 0, 0.95), Vector3(-0.66, 0, 0.45), Vector3(0.80, 0, 0.45), Vector3(0.0, 0, 1.35), Vector3(-0.72, 0, 1.30), Vector3(0.74, 0, 1.30),
	Vector3(-1.12, 0, 0.0), Vector3(1.14, 0, 0.0), Vector3(-0.68, 0.45, -0.35), Vector3(0.70, 0.45, -0.35)]

static var _said: Dictionary:  ## Read when it is wanted, because Kin may not be ready while this script is read.
	get: return Kin.data.page
static var _chosen := false  ## Whether it has been open before. The first time, those at home come first.


func _init(from: CrabPlay, safe: Vector2, at := "") -> void:
	if at != "":
		tab = at
	elif not _chosen and Kin.mine(from.game.sim).any(func(c: Dictionary) -> bool: return c.met):
		tab = MINE
	_chosen = true
	super(from, safe)


func _all_tabs() -> Array:
	return [[MINE, _said.tab]] + TABS


func show_kinds() -> void:
	if tab != MINE:
		super()
		return
	_clear()
	_heading("kinds")
	var list := _scroll()
	var mine := Kin.mine(play.game.sim).filter(func(c: Dictionary) -> bool: return c.met)
	if mine.is_empty():
		list.add_child(_words(_said.nobody, 20))
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.from != "settled" and b.from == "settled" or (a.from == "settled") == (b.from == "settled") and int(a.uid) < int(b.uid))
	var pictures := _paint(mine.map(func(c: Dictionary) -> Array: return _job_of(c)))
	for i in mine.size():
		list.add_child(_line_of(mine[i], pictures[i]))
	if mine.size() > 1 and play.game.shore == null and not play.game.together.away.on():
		_column.add_child(_answer(_said.portrait, _portrait.bind(mine)))
	_foot("kinds:" + tab)


## Everybody in one picture, with the player in what they have on. Whoever is youngest sits in front.
func _portrait(mine: Array) -> void:
	var view := _view(Vector2i((Postcard.WINDOW.size * Postcards.SHARP).round()), SubViewport.UPDATE_ALWAYS)
	var camera: Camera3D = view.get_node("camera")
	camera.size = 2.60
	camera.look_at_from_position(Vector3(0, 43.6, 12), Vector3(0, 40.78, 0))
	var stand := Node3D.new()
	view.add_child(stand)
	stand.position.y = 40.0
	var person := PersonModel.new()
	stand.add_child(person)
	person.looks = HeadModels.tidy(play.game.sim.state.get("looks"))
	person.build(_look)
	var worn := {}
	for slot: String in Wardrobe.worn(play.game.sim):
		worn[slot] = Wardrobe.look_of(Wardrobe.worn(play.game.sim)[slot])
	worn.merge(Carry.worn(play.game.sim))
	person.dress(worn, true)
	person.look_at_point(Vector3(0, 41.6, 12), 0.5)
	person.step(0.4, false)
	var all := mine.duplicate()
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return PORTRAIT_ORDER.find(a.age) < PORTRAIT_ORDER.find(b.age))
	all = all.slice(0, PLACES.size())
	for i in all.size():
		var holder := Node3D.new()
		stand.add_child(holder)
		holder.position = PLACES[i]
		holder.scale = Vector3.ONE * 0.62 * lerpf(1.0, LOOKS[all[i].age], 0.5)
		holder.rotation.y = -0.35 * signf(PLACES[i].x) if absf(PLACES[i].x) > 0.1 else 0.0
		_set_out(holder, _job_of(all[i]))
	var about: String = _said.portrait_about.format({"names": ", ".join(all.map(func(c: Dictionary) -> String: return Kin.called(c)))}) if all.size() < 4 else _said.portrait_many.format({"n": mine.size()})
	visible = false
	play.game.postcards.open_crab(view, func(by: float) -> void: stand.rotation.y = clampf(stand.rotation.y + by * 0.012, -0.9, 0.9), "", Sayings.capital(about), func() -> void:
		_views.erase(view)
		view.queue_free()
		visible = true, _said.portrait_lines)


func _job_of(c: Dictionary) -> Array:
	return [c.id, Kin.colouring(c), c.age, Wardrobe.on(play.game.sim, Kin.key(c))]


func _set_out(holder: Node3D, job: Variant) -> void:
	if job is Array and job[0] is Mesh:  # Something made on the wheel.
		_look.put_mesh(job[0], holder).scale = Vector3.ONE * job[1]
		return
	var a := _put_in(holder, job[0], job[1])
	if job.size() > 2 and job[2] != "grown":
		a.young = KinPlay.YOUNG[job[2]]
		a.basis = a.basis.scaled_local(Vector3.ONE * lerpf(1.0, LOOKS[job[2]], 0.6))
		a.position *= lerpf(1.0, LOOKS[job[2]], 0.6)
		a.step(0.1)
	if job.size() > 3:
		Outfit.put_on(a, job[3])


func _line_of(c: Dictionary, texture: Texture2D) -> Control:
	var b := _answer("", show_one.bind(int(c.uid)))
	b.custom_minimum_size = Vector2(0, 88)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inside := HBoxContainer.new()
	inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_theme_constant_override("separation", 8)
	b.add_child(inside)
	var p := _picture(texture, 86)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(p)
	var l := _words(_name_of(c) + ("\n" + _what(c) if c.name != "" else ""), 19, CREAM, false)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.resized.connect(func() -> void: b.custom_minimum_size.y = maxf(88.0, l.get_line_count() * l.get_line_height()))
	inside.add_child(l)
	return b


func _name_of(c: Dictionary) -> String:
	var n := Kin.called(c)
	return Sayings.capital(n)


func _what(c: Dictionary) -> String:
	var called: String = Wildlife.everyday(c.id, Wildlife.number(c.id, c.kind))
	return called if c.from == "settled" else "%s, %s" % [called, (Kin.data.ages[c.age] as String).to_lower()]


# --- One of them --------------------------------------------------------------------------------------------------


func show_one(uid: int) -> void:
	var c := Kin.by_uid(play.game.sim, uid)
	if c.is_empty():
		show_kinds()
		return
	_clear()
	var body := _scroll()
	var many := Kin.is_many(c)
	var large := _large(_job_of(c), 230)
	body.add_child(large)
	_animal = _turning.get_child(0) as Animal
	_act = 3
	_act_left = 1.6
	large.mouse_filter = Control.MOUSE_FILTER_PASS
	large.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and not e.pressed and is_instance_valid(_animal):
			play.game.sound.effect("tap", 1.0, 0.4)
			_show_act(_act + 1))
	body.add_child(_words(_name_of(c), 30))
	body.add_child(_words(_what(c), 17, THREAD))
	body.add_child(_words(({"settled": _said.settled, "born": _said.born}.get(c.from, _said.alone) as String).format({"date": _date(c.came_utc)}), 17, Color(CREAM, 0.85)))
	var wish := Kin.wish(play.game.sim, c)
	if _said.wants.has(wish):
		body.add_child(_words(_said.wants[Kin.line(_said.wants, wish, c)], 18))
	var misses := Kin.misses(play.game.sim, c)
	if misses != "":
		body.add_child(_words(_said.misses.format({"who": "them" if many else "it" if c.name == "" else c.name, "seat": _said.seats[misses]}), 18))
	_add_way(body, _column if Paper.text < 1.1 else body, c)  # With large words the page needs the room to say who this is.
	if c.knows:
		body.add_child(_words(_said.favourite.format({"gift": Kin.thing_name(play.game.sim, c.favourite)}), 18))
	else:
		body.add_child(_words(_said.unknown_many if many else _said.unknown, 17, Color(CREAM, 0.85)))
	_add_family(body, c)
	_add_job(body, c)
	var who := Kin.key(c)
	_add_clothes(body, who, who if who.begins_with("named:") else c.id)
	if not c.made.is_empty():
		_add_made(body, c)
	_add_caught(body, who, c.id, "home", show_one.bind(uid))
	_add_days(body, c)
	if not Kin.is_somebody(c):
		_column.add_child(_answer(_said.change_name, _ask_name.bind(c)))
	if play.game.shore == null and not play.game.together.away.on():
		_column.add_child(_dress_button(who))
	_column.add_child(_answer(_said.postcard, func() -> void:
		_postcard(_job_of(c), c.name, _what(c))))
	_foot("one:%d" % uid, show_kinds)


## Parents and young, each a picture that opens their own page.
func _add_family(body: Control, c: Dictionary) -> void:
	var sim: Sim = play.game.sim
	var parents: Array = c.parents.map(func(uid: Variant) -> Dictionary: return Kin.by_uid(sim, int(uid))).filter(func(p: Dictionary) -> bool: return not p.is_empty())
	var family := parents + Young.of(sim, c)
	if family.is_empty():
		return
	body.add_child(_words(_said.family, 16, THREAD))
	if not parents.is_empty():
		body.add_child(_words(_said.child_of.format({"name": Kin.called(parents[0])}), 17))
		body.add_child(_words((_said.looks_own if c.kind == parents[0].kind else _said.looks_other).format({"name": Kin.called(parents[0])}), 16, Color(CREAM, 0.85)))
	else:
		body.add_child(_words(_said.parent_of.format({"names": Content.listed(family.map(func(y: Dictionary) -> String: return Kin.called(y)))}), 17))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var pictures := _paint(family.map(func(y: Dictionary) -> Array: return _job_of(y)))
	for i in family.size():
		var b := _answer("", show_one.bind(int(family[i].uid)))
		b.custom_minimum_size = Vector2(92, 92)
		var p := _picture(pictures[i], 86)
		p.set_anchors_preset(Control.PRESET_FULL_RECT)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(p)
		row.add_child(b)
	body.add_child(row)


## What it does about the garden, for as long as it is wanted.
func _add_job(body: Control, c: Dictionary) -> void:
	if Jobs.can(c).is_empty():
		return
	body.add_child(_words(_said.job, 16, THREAD))
	for job: String in Jobs.can(c) + [""]:
		var mark := "\u2713 " if c.job == job else ""
		body.add_child(_answer(mark + _said.jobs[job], func() -> void:
			Jobs.choose(play.game.sim, c, job)
			play.game.save()
			show_one(int(c.uid))))


## The bowl and the nest, exactly as they were shaped.
func _add_made(body: Control, c: Dictionary) -> void:
	var what: Array = Kin.HOUSE.keys().filter(func(w: String) -> bool: return c.made.has(w))
	var jobs := what.map(func(w: String) -> Array:
		var mesh := PotteryModels.made(Kin.HOUSE[w], c.made[w])
		var box := mesh.get_aabb().size
		return [mesh, 0.72 / maxf(box.x, box.y)])
	body.add_child(_words(_said.made, 16, THREAD))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	for p: Texture2D in _paint(jobs):
		row.add_child(_picture(p, 92))
	body.add_child(row)


func _add_days(body: Control, c: Dictionary) -> void:
	body.add_child(_words(_said.days, 16, THREAD))
	var days: Array = c.moments.duplicate()
	days.reverse()
	for m: Dictionary in days:
		if _said.moments.has(m.what) and not (m.what == "named" and c.from == "settled" and Kin.is_somebody(c)):  # An older build wrote it down of those who came with one.
			var line: String = _said.moments[m.what].format({"thing": Kin.thing_name(play.game.sim, m.thing)})
			body.add_child(_words("%s, %s" % [line, _date(m.t)], 16, Color(CREAM, 0.85)))


func _ask_name(c: Dictionary) -> void:
	visible = false
	play.game.kin.ask_name(c, func() -> void:
		visible = true
		show_one(int(c.uid)))
