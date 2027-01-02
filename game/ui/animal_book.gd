class_name AnimalBook
extends CrabBook
## The Field Journal: everybody there is to meet, by where they live, with those not met yet as outlines and a hint. A page of
## its own for each has its everyday name and a fact once it was met. The player's picture of it goes there, and with that its full name,
## what it does when it is left in peace, where and when to see it (core/field_journal.gd).
## Laid out like the crab book, whose pictures and buttons it uses.

const TABS := [["land", "Land"], ["shore", "Shore"], ["sea", "Sea"], ["sky", "Sky"], ["small", "Small"], ["fish", "Fish"]]
const TIMES := {"dawn": "at dawn", "day": "by day", "dusk": "at dusk", "night": "at night"}
const HOW_OFTEN := {"common": "Often about", "sometimes": "Now and then", "rare": "Rarely seen"}
const ACTS := ["habit", "rest", "gentle", "rest"]

static var tab := "land"

var _animal: Animal  ## The one on the large picture.
var _act := 0
var _act_left := 2.2


func _init(from: CrabPlay, safe: Vector2) -> void:
	super(from, "kinds", safe)


func _process(dt: float) -> void:
	super(dt)
	if not _prints.is_empty():
		_next_print()
	if is_instance_valid(_animal):
		_act_left -= dt
		if _act_left <= 0.0:
			_show_act(_act + 1)
		_animal.step(dt)


func _clear() -> void:
	super()
	_animal = null
	_prints.clear()


func _all_tabs() -> Array:
	return TABS


func _heading(_here: String) -> void:
	var tabs := GridContainer.new()
	tabs.columns = 3 if Paper.text >= 1.3 else 4 if _all_tabs().size() > 6 else 6  # Seven words don't fit side by side, nor six large ones.
	tabs.add_theme_constant_override("h_separation", 0)
	tabs.add_theme_constant_override("v_separation", 4)
	for t: Array in _all_tabs():
		var b := _answer(t[1], func() -> void:
			tab = t[0]
			show_kinds(), 20 if Paper.text < 1.2 else 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.x = 0
		if t[0] == tab:
			Tray.dress(b, true)
		tabs.add_child(b)
	_column.add_child(tabs)


# --- Pictures -----------------------------------------------------------------------------------------------------


func _set_out(holder: Node3D, job: Variant) -> void:
	_put_in(holder, job[0], job[1])


## Stands one in its picture, with its middle where the middle of a crab would be. Long ones are turned to show their length.
func _put_in(holder: Node3D, id: String, kind: int) -> Animal:
	var a := Animal.make(_look, id, kind)
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.clock = 1.0
	a._blink = 99.0
	a.play(_still(a))
	a.step(0.6)
	holder.add_child(a)
	var box := a.box_now()
	var size := box.size.length() * 0.80
	var by := 0.98 / maxf(size, 0.01)
	var turn := 1.0 if Fishing.is_fish(id) or box.size.z > box.size.x * 2.0 and box.size.z > box.size.y * 1.3 else 0.35
	if box.size.y < maxf(box.size.x, box.size.z) * 0.35 and box.size.x > box.size.z * 0.8:  # Flat ones are looked at from above.
		a.basis = Basis(Vector3.RIGHT, 0.75) * Basis(Vector3.UP, turn)
	else:
		a.basis = Basis(Vector3.UP, turn)
	a.basis = a.basis.scaled_local(Vector3.ONE * by)
	a.position = Vector3(0, 0.40, 0) - a.basis * box.get_center()
	a._blink = 2.0
	return a


static func _still(a: Animal) -> String:
	if a.about.get("only_flies", false):
		return "fly"
	return "swim" if a.about.get("swims", false) or a.about.get("gait", "") == "swim" else "rest"


func _show_act(n: int) -> void:
	_act = n % ACTS.size()
	var act: String = ACTS[_act]
	_animal.play(_still(_animal) if act == "rest" else act, true)
	_act_left = {"habit": 6.0, "gentle": 4.2, "rest": 2.6}[act]


## Fish have long names, so there are fewer of them side by side.
func _across() -> int:
	return super() if tab != "fish" else 3 if Paper.text < 1.1 else 2


# --- Everybody ----------------------------------------------------------------------------------------------------


func show_kinds() -> void:
	_clear()
	_heading("kinds")
	var ids := Wildlife.all().keys().filter(func(id: String) -> bool: return Wildlife.all()[id].tab == tab and Animal.exists(id))
	var pictures := _paint(ids.map(func(id: String) -> Array: return [id, _best_kind(id)]))
	var grid := GridContainer.new()
	grid.columns = _across()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 6)
	_scroll().add_child(grid)
	var two_lines := ids.any(func(id: String) -> bool: return Wildlife.has_met(play.game.sim, id) and _is_wide(Wildlife.everyday(id, _best_kind(id))))
	for i in ids.size():
		var met := Wildlife.has_met(play.game.sim, ids[i])
		var kind := _best_kind(ids[i])
		var cell := _cell(pictures[i], not met, Wildlife.everyday(ids[i], kind) if met else "", CREAM, show_kind.bind(ids[i]), two_lines)
		grid.add_child(cell)
		_print_later(cell.get_child(0).get_child(0), ids[i], kind)
	_foot("kinds:" + tab)


## The kind to show it as: the rarest one there is a picture of, or that has been seen.
func _best_kind(id: String) -> int:
	var seen: Dictionary = Wildlife.of(play.game.sim).shots.get(id, {})
	if seen.is_empty():
		seen = Wildlife.kinds_met(play.game.sim, id)
	var kinds: Array = Wildlife.all()[id].kinds
	var best := 0
	for i in kinds.size():
		if seen.has(kinds[i].id) and (not seen.has(kinds[best].id) or float(kinds[i].share) < float(kinds[best].share)):
			best = i
	return best


# --- One of them --------------------------------------------------------------------------------------------------


func show_kind(id: String, kind := -1) -> void:
	_clear()
	var body := _body()
	var a: Dictionary = Wildlife.all()[id]
	var sim: Sim = play.game.sim
	var w := Wildlife.of(sim)
	var met := Wildlife.has_met(sim, id)
	kind = kind if kind >= 0 else _best_kind(id)
	var photo := _photo_of(id, kind) if met else {}
	var large := _large([id, kind], 290 if not met else 250 if photo.is_empty() else 150, not met)
	if photo.is_empty():
		body.add_child(large)
	else:
		var both := HBoxContainer.new()
		both.alignment = BoxContainer.ALIGNMENT_CENTER
		both.mouse_filter = Control.MOUSE_FILTER_PASS
		both.add_theme_constant_override("separation", 10)
		var back := func() -> void:
			AnimalBook.tab = a.tab
			play.game.wildlife.open_page_of(id, kind)
		both.add_child(_print_of(photo, 236.0, func() -> void:
			play.close_book()
			play.game.pictures.open_page(Callable(), photo, back)))
		both.add_child(large)
		body.add_child(both)
	if not met:
		body.add_child(_words("Not met yet", 28))
		body.add_child(_words(HOW_OFTEN[a.often], 17, THREAD))
		body.add_child(_words(a.hint, 19))
		if _likes(a) != "":
			body.add_child(_words(_likes(a), 17, Color(CREAM, 0.88)))
		_offer_light(a, body)
		_foot("kind:" + id, show_kinds)
		return
	_animal = _turning.get_child(0) as Animal
	_act = 3
	_act_left = 1.6
	large.mouse_filter = Control.MOUSE_FILTER_STOP
	large.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and is_instance_valid(_animal):
			play.game.sound.effect("tap", 1.0, 0.4)
			_show_act(_act + 1))
	var said: Dictionary = play.game.words.journal
	var own := Wildlife.kind_of(id, kind)
	var words := Wildlife.words_for(id, "", kind)
	if not FieldJournal.is_whole(sim, id, kind):
		_show_met(body, id, kind)
		return
	body.add_child(_words(Wildlife.called(id, kind), 30))
	body.add_child(_words(own.latin, 17, THREAD))
	body.add_child(_words(Wildlife.fact(id, kind), 18))
	body.add_child(_words(own.mark, 17, Color(CREAM, 0.88)))
	body.add_child(_words(". ".join([own.get("long", ""), own.range].filter(func(t: String) -> bool: return t != "").map(Sayings.capital)) + ".", 17, Color(CREAM, 0.88)))
	body.add_child(_words(words.habit, 17, Color(CREAM, 0.88)))
	if a.has("caught"):
		body.add_child(_words(_size_of(id), 17, Color(CREAM, 0.88)))
	if _likes(a) != "":
		body.add_child(_words(_likes(a), 17, Color(CREAM, 0.88)))
	if w.gentle_utc.has(id):
		body.add_child(_words(words.gentle, 17, Color(CREAM, 0.88)))
	var where := "" if _wheres(a).is_empty() and not a.has("passes") else " " + _where(a)  # A hidden spot is not given away here.
	var shot := FieldJournal.shot(sim, id, kind)
	var when: String = said.met.format({"date": _date(w.met_utc[id])}) if shot.is_empty() else said.taken.format({"date": _date(shot.t_utc)})
	body.add_child(_words("%s.%s %s" % [HOW_OFTEN[a.often], where, when], 16, Color(CREAM, 0.72)))
	if shot.is_empty() and a.tab != "fish":
		body.add_child(_words(said.none_yet, 16, THREAD))
	_add_others(body, id, kind, photo)
	if a.kinds.size() > 1:
		body.add_child(_kinds_row(id, kind))
	_add_caught(body, "wild:" + id, id, "wild", show_kind.bind(id, kind))
	_offer_light(a, body)
	_column.add_child(_answer("Send a postcard", func() -> void:
		_postcard([id, kind], "", Wildlife.called(id, kind))))
	_foot("kind:" + id, show_kinds)


## Somebody who was met and not photographed: what it is called and the fact, and what a picture would add.
func _show_met(body: Control, id: String, kind: int) -> void:
	var a: Dictionary = Wildlife.all()[id]
	var said: Dictionary = play.game.words.journal
	body.add_child(_words(Wildlife.everyday(id, kind), 30))
	body.add_child(_words(Wildlife.fact(id, kind), 18))
	body.add_child(_words(said.to_take, 17, THREAD))
	body.add_child(_words(said.met.format({"date": _date(Wildlife.of(play.game.sim).met_utc[id])}), 16, Color(CREAM, 0.72)))
	if a.kinds.size() > 1:
		body.add_child(_kinds_row(id, kind))
	_add_caught(body, "wild:" + id, id, "wild", show_kind.bind(id, kind))
	_offer_light(a, body)
	_column.add_child(_answer("Send a postcard", func() -> void:
		_postcard([id, kind], "", Wildlife.everyday(id, kind))))
	_foot("kind:" + id, show_kinds)


# --- The player's pictures of them --------------------------------------------------------------------------------


const PRINT := 240  ## Dots of a small one, with its cream edge.
const PAPER := Color("f3e6c8")

static var _made := {}  ## Small ones that were cut out before: {"picture animal kind": texture}.
var _prints: Array = []  ## To be cut out, one a frame: [where it goes, animal, kind].


## The picture on its page, or {} if there is none on this phone. If that one was deleted, the newest other.
func _photo_of(id: String, kind: int) -> Dictionary:
	var shot := FieldJournal.shot(play.game.sim, id, kind)
	if shot.is_empty():
		return {}
	var its: Dictionary = play.game.pictures.by_id(shot.pic)
	if not its.is_empty():
		return its
	var others: Array = play.game.postcards.spotting.pictures_of(id, kind)
	return others[0] if not others.is_empty() else {}


## One of them as a cream print that can be touched.
func _print_of(p: Dictionary, high: float, action: Callable) -> Button:
	var b := _answer("", action)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, Paper.box(PAPER, 4))
	b.custom_minimum_size = Vector2(roundf((high - 12.0) * Pictures.SMALL.x / Pictures.SMALL.y) + 12.0, high)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var on := TextureRect.new()
	on.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	on.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	on.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(on)
	var kept: Pictures = play.game.pictures
	var show_it := func(there: bool) -> void:
		if there and is_instance_valid(on):
			on.texture = kept.large(p) if high > 200.0 else kept.small(p)
	if kept.is_here(p):
		show_it.call(true)
	else:
		kept.want(p, show_it)
	return b


## The player's other pictures of it. A touch on one puts it on the page.
func _add_others(body: Control, id: String, kind: int, now: Dictionary) -> void:
	if now.is_empty():
		return
	var others: Array = play.game.postcards.spotting.pictures_of(id, kind).filter(func(p: Dictionary) -> bool: return p.id != now.id).slice(0, 12)
	if others.is_empty():
		return
	body.add_child(_words(play.game.words.journal.others, 16, THREAD))
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for p: Dictionary in others:
		grid.add_child(_print_of(p, 96.0, func() -> void:
			FieldJournal.pick(play.game.sim, id, kind, p.id)
			_left_at.erase("kind:" + id)
			show_kind(id, kind)))
	body.add_child(grid)


## Puts the player's own picture in place of the painted one, if there is one.
func _print_later(where: TextureRect, id: String, kind: int) -> void:
	if not FieldJournal.shot(play.game.sim, id, kind).is_empty():
		_prints.append([where, id, kind])


func _next_print() -> void:
	var next: Array = _prints.pop_front()
	if not is_instance_valid(next[0]):
		return
	var p := _photo_of(next[1], next[2])
	if p.is_empty() or not play.game.pictures.is_here(p):
		return
	var key := "%s %s %d" % [p.id, next[1], next[2]]
	if not _made.has(key):
		var texture: Texture2D = play.game.pictures.large(p)
		if texture == null:
			return
		if _made.size() > 80:
			_made.clear()
		_made[key] = _cut(texture.get_image(), play.game.postcards.spotting.who_in(p).filter(func(one: Array) -> bool: return one[0] == next[1] and one[1] == Wildlife.kind_id(next[1], next[2])))
	next[0].texture = _made[key]


## The square round the animal, never so near that it is only a blur, with a cream edge. Round it stays a clear margin,
## the widest below, where the name comes up close to the painted ones.
static func _cut(whole: Image, who: Array) -> Texture2D:
	var size := Vector2(whole.get_size())
	var side := size.x
	var middle := size * 0.5
	if not who.is_empty():
		side = clampf(float(who[0][4]) * size.y * 1.7, size.x * 0.3, size.x)
		middle = Vector2(who[0][2], who[0][3]) * size
	var at := (middle - Vector2.ONE * side * 0.5).clamp(Vector2.ZERO, size - Vector2.ONE * side)
	var piece := whole.get_region(Rect2i(at, Vector2.ONE * side))
	piece.convert(Image.FORMAT_RGBA8)
	var paper := roundi(PRINT * 0.86)
	var left := (PRINT - paper) / 2
	var top := roundi(PRINT * 0.02)
	piece.resize(paper - 20, paper - 20, Image.INTERPOLATE_LANCZOS)
	var out := Image.create_empty(PRINT, PRINT, false, Image.FORMAT_RGBA8)
	out.fill(Color(PAPER, 0.0))
	out.fill_rect(Rect2i(left, top, paper, paper), PAPER)
	out.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(left + 10, top + 10))
	return ImageTexture.create_from_image(out)


## Its colourings, small. One that has been seen can be touched, to see it large.
func _kinds_row(id: String, now: int) -> Control:
	var kinds: Array = Wildlife.all()[id].kinds
	var seen := Wildlife.kinds_met(play.game.sim, id)
	var pictures := _paint(range(kinds.size()).map(func(i: int) -> Array: return [id, i]))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	for i in kinds.size():
		var has := seen.has(kinds[i].id)
		var b := _answer("", show_kind.bind(id, i) if has else func() -> void: pass)
		b.custom_minimum_size = Vector2(0, 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var p := _picture(pictures[i], 62, not has)
		p.set_anchors_preset(Control.PRESET_FULL_RECT)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.modulate.a = 1.0 if i == now or not has else 0.7
		_print_later(p, id, i)
		b.add_child(p)
		row.add_child(b)
	return row


## Where it may be seen, or caught.
static func _wheres(a: Dictionary) -> Array:
	return a.where + a.get("caught", {}).get("where", [])


## Of one that is caught: how long they grow, and the largest there has been.
func _size_of(id: String) -> String:
	var words: Dictionary = play.game.words.fishing
	var it := Fishing.of(play.game.sim)
	var cm: Array = Wildlife.all()[id].caught.cm
	var usual: String = words.never_large.format({"least": int(cm[0]), "most": int(cm[1])})
	if not it.first.has(id) or not it.best.has(id):
		return usual
	return "%s %s" % [words.caught.format({"hour": words.hours.get(it.first[id].light, words.hours.day), "place": _place(it.first[id].place), "cm": int(it.best[id].cm)}), usual]


## When it is about, as {time of day: true}.
static func _lights(a: Dictionary) -> Dictionary:
	var out := {}
	for one: Dictionary in _wheres(a) + ([a.passes] if a.has("passes") else []):
		for light: String in one.get("light", TIMES.keys()):
			out[light] = true
	return out


## Somebody who only plays in the evening would never meet the ones that go to bed. So at the wrong time of day, the next
## right one is offered here. It is the same as choosing it in Settings.
func _offer_light(a: Dictionary, body: Control) -> void:
	var game: Node = play.game
	var lights := _lights(a)
	if lights.is_empty() or lights.has(game.light_now()):
		return
	var at := SkyDial.LIGHTS.find(game.light_now())
	for i in 3:
		var next: String = SkyDial.LIGHTS[(at + 1 + i) % 4]
		if lights.has(next):
			var times := TIMES.keys().filter(func(t: String) -> bool: return lights.has(t)).map(func(t: String) -> String: return TIMES[t])
			body.add_child(_words(game.words.lights.about.format({"when": _list(times)}), 17, Color(CREAM, 0.88)))
			_column.add_child(_answer(game.words.lights.go[next], func() -> void:
				play.close_book()
				game.set_light(next)
				game.hud.say(game.light_says() + ".", 3.5)))
			return


## Where and when it is to be seen, in words: "Long Sand and River Mouth, by day and at dusk."
## The ground it would come to at home.
func _likes(a: Dictionary) -> String:
	for where: Dictionary in a.where:
		if where.has("on"):
			return "At home it likes %s." % Wildlife._data.words.grounds[where.on]
	return ""


func _where(a: Dictionary) -> String:
	var places := []
	var lights := {}
	for where: Dictionary in _wheres(a):
		var called := "at home" if where.place == "home" else _place(where.place)
		if called not in places:
			places.append(called)
		for light: String in where.get("light", TIMES.keys()):
			lights[light] = true
	if places.is_empty() and a.has("passes"):
		places.append("Out at sea" if a.passes.where == "sea" else "High over the coast")
		for light: String in a.passes.get("light", TIMES.keys()):
			lights[light] = true
	var times := TIMES.keys().filter(func(t: String) -> bool: return lights.has(t))
	var when: String = ", at any time" if times.size() > 3 else ", " + _list(times.map(func(t: String) -> String: return TIMES[t]))
	var text := _list(places) + when + "."
	return Sayings.capital(text)


static func _list(of: Array) -> String:
	return of[0] if of.size() == 1 else ", ".join(of.slice(0, -1)) + " and " + str(of[-1])
