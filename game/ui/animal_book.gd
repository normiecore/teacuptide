class_name AnimalBook
extends CrabBook
## The animal book: everybody there is to meet, by where they live, with those not met yet as outlines and a hint. A page of
## its own for each says when it was met, what it does when it is left in peace, where to see it and which colourings came by.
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
	if is_instance_valid(_animal):
		_act_left -= dt
		if _act_left <= 0.0:
			_show_act(_act + 1)
		_animal.step(dt)


func _clear() -> void:
	super()
	_animal = null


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
	var two_lines := ids.any(func(id: String) -> bool: return Wildlife.has_met(play.game.sim, id) and _is_wide(Wildlife.short(id, _best_kind(id))))
	for i in ids.size():
		var met := Wildlife.has_met(play.game.sim, ids[i])
		grid.add_child(_cell(pictures[i], not met, Wildlife.short(ids[i], _best_kind(ids[i])) if met else "", CREAM, show_kind.bind(ids[i]), two_lines))
	_foot("kinds:" + tab)


## The colouring to show it in: the rarest one that has been seen.
func _best_kind(id: String) -> int:
	var seen := Wildlife.kinds_met(play.game.sim, id)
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
	var large := _large([id, kind], 250 if met else 290, not met)
	body.add_child(large)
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
	var own := Wildlife.kind_of(id, kind)
	var words := Wildlife.words_for(id, "", kind)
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
	body.add_child(_words("%s.%s Met on %s." % [HOW_OFTEN[a.often], where, _date(w.met_utc[id])], 16, Color(CREAM, 0.72)))
	if a.kinds.size() > 1:
		body.add_child(_kinds_row(id, kind))
	_add_caught(body, "wild:" + id, id, "wild", show_kind.bind(id, kind))
	_offer_light(a, body)
	_column.add_child(_answer("Send a postcard", func() -> void:
		_postcard([id, kind], "", Wildlife.called(id, kind))))
	_foot("kind:" + id, show_kinds)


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
