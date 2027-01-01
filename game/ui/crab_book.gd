class_name CrabBook
extends Control
## The crab book: every kind there is, with those not met yet as outlines, and the crabs that live with you. It also
## opens from the nook, to choose who is out. Pictures are the real models, always in daylight.

const CREAM := Color("fdf6e6")
const THREAD := Color("f2d28b")
const PAGE := Tray.DEEP
const DIM := Color("3a6874")  ## Outlines of those not met yet.
const CELL := 160  ## Pixels of each small picture.
const COLUMNS := 6
const SMALLEST := 150.0  ## The least a large picture may shrink to.
const FORMS := [["little", "Little"], ["grown", "Grown"], ["grand_smooth", "Grand,\nsmooth"], ["grand_ridged", "Grand,\nridged"]]
const MONTHS := ["", "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
static var FAR := Places.with("far", {"green_pool": "the Green Pool", "dunes": "the dunes", "middle": "the hollow in the hills", "burrows": "the burrows", "grass_shoulder": "the grassy headland", "sounding_caves": "the sea caves", "iceberg": "somewhere very cold", "sea": "out at sea", "deep": "the deep water", "friend": "a friend's beach"})

var play: CrabPlay
var _look: Look
var _safe := Vector2.ZERO
var _edge := MarginContainer.new()  ## Round all of it.
var _whole := VBoxContainer.new()
var _column := VBoxContainer.new()
var _shelf := GridContainer.new()  ## The other books, along the top of each.
var _ways := HBoxContainer.new()  ## The ways out, under everything else. See _foot.
var _slides: ScrollContainer  ## What scrolls on this page.
var _here_now := ""  ## Which page this is, for coming back to the same place on it.
var _left_at := {}  ## How far down each page was when it was left.
var _going_back := false
var _turning: Node3D  ## The large picture, going slowly round.
var _views := []
var _waiting := []  ## [holder, job, view]: painted a few at a time, so that a page opens at once.
var _told: Label  ## What _tell last said, while it shows.
static var _outline: ShaderMaterial


func _init(from: CrabPlay, page: String, safe: Vector2) -> void:
	play = from
	_look = from.game.look
	_safe = safe
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_behind())
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: Array in [["left", 18], ["right", 18], ["top", int(safe.x) + 14], ["bottom", int(safe.y) + 6]]:
		_edge.add_theme_constant_override("margin_" + side[0], side[1])
	add_child(_edge)
	_column.add_theme_constant_override("separation", 6)
	_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shelf.visible = false
	_shelf.add_theme_constant_override("h_separation", 6)
	_shelf.add_theme_constant_override("v_separation", 6)
	_whole.add_theme_constant_override("separation", 8)
	_whole.add_child(_shelf)
	_whole.add_child(_column)
	_ways.add_theme_constant_override("separation", 8)
	_whole.add_child(_ways)
	_edge.add_child(_whole)
	if page == "mine":
		show_mine()
	else:
		show_kinds()


## What the page is written on.
func _behind() -> Control:
	var back := ColorRect.new()
	back.color = PAGE
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return back


## Puts the other books along the top, with this one marked. `all` is Satchel.shelf(). One book alone needs none of that.
func stand_among(all: Array, this: String) -> void:
	_shelf.visible = all.size() > 1
	_shelf.columns = 2 if all.size() > 3 and Paper.text > 1.1 else (3 if all.size() > 4 else maxi(all.size(), 1))  # Large words go two by two, so that they stay large.
	for each: Array in all if _shelf.visible else []:
		var b := _answer(each[1], func() -> void:
			if each[0] == this:  # Back to its first page.
				show_kinds()
				return
			play.close_book()
			play.game.satchel.open_shelf(each[0]), 17)
		b.custom_minimum_size.y = 46
		if _shelf.columns < 4:  # Beside four words there is no room for a picture.
			b.icon = play.game.hud.thumbs.get(each[0])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 34)
		Tray.dress(b, each[0] == this)
		_shelf.add_child(b)


## Draws a picture as one dark shape.
static func as_outline() -> ShaderMaterial:
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = Shader.new()
		_outline.shader.code = "shader_type canvas_item;\nuniform vec4 tint : source_color;\nvoid fragment() { COLOR = vec4(tint.rgb, texture(TEXTURE, UV).a * tint.a); }"
		_outline.set_shader_parameter("tint", DIM)
	return _outline


func _enter_tree() -> void:
	# The world behind is covered, so it rests. Its light is lent to the pictures, which are always in daylight.
	_look.covered = true


## Another book may have been opened from this one, and lies there already.
func _exit_tree() -> void:
	_look.covered = is_instance_valid(play.book) and play.book != self and not play.book.is_queued_for_deletion()


func _process(dt: float) -> void:
	for n in 2:
		if not _waiting.is_empty():
			_next_picture()
	if not visible and play.game.hud._sheet == null and not play.game.postcards.is_open():  # What it made way for has closed, however that came.
		visible = true
	_look.light_scene(12.0, play.game.view, 30.0, 0.0)
	if _turning and is_instance_valid(_turning):
		_turning.rotation.y += dt * (0.55 if not play.game.view.still else 0.0)


# --- Parts of a page ----------------------------------------------------------------------------------------------


func _clear() -> void:
	if _here_now != "" and is_instance_valid(_slides) and not _slides.is_queued_for_deletion():
		_left_at[_here_now] = _slides.scroll_vertical
	_slides = null
	for b: Node in _ways.get_children():  # At once, or for a frame there would be two of each.
		_ways.remove_child(b)
		b.queue_free()
	for node: Node in _column.get_children() + _views:
		node.queue_free()
	_views.clear()
	_waiting.clear()
	_turning = null


## The ways out, the same on every page and always last: Close on the right goes to the world, and Back on the left, on a
## page that was opened from another, goes to that one, where the player had got to on it. They have a row of their own, so
## however much is on a page they stay on the screen. Every page ends with this. `here` names the page.
func _foot(here: String, back := Callable(), says := "Back") -> void:
	var first := not back.is_valid()
	if first:  # Nothing is in the place of Back, or a second quick touch on it would shut the book.
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ways.add_child(gap)
	else:
		_ways.add_child(_answer(says, func() -> void:
			_going_back = true
			back.call()
			_going_back = false))
	_ways.add_child(_answer("Close", play.close_book))
	_shelf.visible = first and _shelf.get_child_count() > 0  # A page about one thing has Back, and needs the room.
	if _slides and _left_at.get(here, 0) > 0 and (first or _going_back or here == _here_now):
		_slide_to(_slides, _left_at[here])
	_here_now = here


## A page has to be laid out before it can slide, and a long list grows as it does.
func _slide_to(what: ScrollContainer, down: int) -> void:
	for i in 12:
		await get_tree().process_frame
		if not is_instance_valid(what) or what.is_queued_for_deletion():
			return
		what.scroll_vertical = down
		if what.scroll_vertical >= down:
			return


func _words(text: String, size: int, color := CREAM, middle := true) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if middle else HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_font_override("font", Paper.font("Alegreya", 700))
	l.add_theme_font_size_override("font_size", Paper.pt(size))
	l.add_theme_color_override("font_color", color)
	return l


func _answer(text: String, action: Callable, size := 21) -> Button:
	var b: Button = play.game.hud._answer(text, func() -> void:
		play.game.sound.effect("tap", 1.0, 0.5)
		action.call(), size)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	if text != "":  # Whatever can be touched looks it, and not only the way out.
		Tray.dress(b)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if Paper.text > 1.3 and text.length() > 22 else TextServer.AUTOWRAP_OFF
	return b


func _heading(here: String) -> void:
	var tabs := HBoxContainer.new()
	for t: Array in [["kinds", "All kinds", show_kinds], ["mine", "Living with you", show_mine]]:
		var b := _answer(t[1], t[2], 23 if Paper.text < 1.3 else 20)
		if t[0] == here:
			Tray.dress(b, true)
		tabs.add_child(b)
	_column.add_child(tabs)


func _scroll() -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.scroll_deadzone = 12
	_column.add_child(s)
	_slides = s
	var inside := VBoxContainer.new()
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.mouse_filter = Control.MOUSE_FILTER_PASS
	inside.add_theme_constant_override("separation", 8)
	s.add_child(inside)
	return inside


func _picture(texture: Texture2D, side: float, outline := false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(side, side)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	if outline:
		r.material = CrabBook.as_outline()
	return r


## Many small pictures on one sheet, filled in over the next frames: each job is a mesh with its size, what _job gives, or
## null for Nipper. Gives one texture each.
func _paint(jobs: Array) -> Array:
	var rows := ceili(jobs.size() / float(COLUMNS))
	var view := _view(Vector2i(COLUMNS, maxi(rows, 1)) * CELL, SubViewport.UPDATE_ONCE)
	var camera: Camera3D = view.get_node("camera")
	camera.size = maxi(rows, 1) * 1.06
	var out := []
	for i in jobs.size():
		var at := camera.basis * Vector3((i % COLUMNS) - COLUMNS * 0.5 + 0.5, rows * 0.5 - 0.80 - i / COLUMNS, 0) * 1.06
		var holder := Node3D.new()
		view.add_child(holder)
		holder.position = at + Vector3(0, 40, 0)
		_waiting.append([holder, jobs[i], view])
		var piece := AtlasTexture.new()
		piece.atlas = view.get_texture()
		piece.region = Rect2((i % COLUMNS) * CELL, (i / COLUMNS) * CELL, CELL, CELL)
		out.append(piece)
	return out


func _next_picture() -> void:
	var next: Array = _waiting.pop_front()
	if is_instance_valid(next[0]):
		_set_out(next[0], next[1])
		(next[2] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


## Puts whoever the job is about where the holder is.
func _set_out(holder: Node3D, job: Variant) -> void:
	if job == null:
		var nipper := CreatureModels.nipper(_look)
		holder.add_child(nipper)
		nipper.scale = Vector3.ONE * 0.85
		return
	if job[0] is Mesh:
		_look.put_mesh(job[0], holder).scale = Vector3.ONE * job[1]
		return
	var form: String = job[1]
	var age := form.get_slice("_", 0)
	var mesh := SmallCrabModels.get_mesh(job[0], age, form.get_slice("_", 1) if age == "grand" else "", job[2], job[3], play._flower(), [], job[4])
	_look.put_mesh(mesh, holder).scale = Vector3.ONE * (0.84 if job[3] == "all" and age != "grand" else 0.96)


## A stage in daylight. High up, because things below the sea are tinted like the sea.
func _view(size_in: Vector2i, how: SubViewport.UpdateMode) -> SubViewport:
	var view := SubViewport.new()
	view.size = size_in
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = how
	view.msaa_3d = Viewport.MSAA_4X
	add_child(view)
	_views.append(view)
	var sun := DirectionalLight3D.new()
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-2, 4, 3), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.name = "camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.1
	view.add_child(camera)
	camera.look_at_from_position(Vector3(3.0, 5.0, 10.0) * 2.0 + Vector3(0, 40, 0), Vector3(0, 40, 0))
	var plain := Look.environment()
	plain.background_mode = Environment.BG_CLEAR_COLOR
	camera.environment = plain
	return view


## One large picture that turns.
func _large(job: Variant, side: float, outline := false) -> TextureRect:
	var view := _view(Vector2i(640, 640), SubViewport.UPDATE_ALWAYS)
	(view.get_node("camera") as Camera3D).size = 1.12
	_turning = Node3D.new()
	view.add_child(_turning)
	_set_out(_turning, job)
	_turning.position = Vector3(0, 40.0 - 0.36, 0)
	_turning.rotation.y = 0.1
	var large := _picture(view.get_texture(), side, outline)
	large.set_meta("side", side)
	return large


## A small crab to picture. It is modelled when its turn comes, which takes a while for a kind nobody has looked at yet.
func _job(kind: String, form: String, glaze: int, part := "all", worn := {}) -> Array:
	return [kind, form, glaze, part, worn]


## One of those living here, in whatever it has on.
func _own_job(c: Dictionary) -> Array:
	return _job(c.kind, Crabs.form_of(c), int(c.glaze), "all", Wardrobe.on(play.game.sim, CrabPlay.key(c)))


## What somebody has on and, once the player has found it, what their kind loves. Nothing if there is nothing to say.
func _add_clothes(body: Control, who: String, kind: String) -> void:
	var sim: Sim = play.game.sim
	var says := Wardrobe.words()
	var on := Wardrobe.items_on(sim, who).map(func(i: Dictionary) -> String: return str(Wardrobe.about(i.id).name).to_lower())
	if not on.is_empty():
		body.add_child(_words(says.wears.format({"things": ", ".join(on)}), 17, Color(CREAM, 0.85)))
	if Wardrobe.knows_love(sim, kind):
		body.add_child(_words(says.loves.format({"thing": str(Wardrobe.about(Wardrobe.taste(who, kind).loves).name).to_lower()}), 17, Color(CREAM, 0.85)))


## A way to dress somebody without finding them in the garden first.
func _dress_button(who: String) -> Button:
	return _answer("Dress up", func() -> void:
		play.close_book()
		play.game.dressing.dress_up(who))


## The way to one that lives here, or a line on where it is.
func _add_way(body: Control, under: Control, c: Dictionary) -> void:
	var way: Dictionary = play.game.known.find.way_to(c)
	if way.says != "":
		body.add_child(_words(way.says, 17, Color(CREAM, 0.85)))
	if way.answer != "":
		var go := _answer(way.answer, play.game.known.find.go_to.bind(c))
		Tray.dress(go, true)
		under.add_child(go)


func _date(at: float) -> String:
	var d := Time.get_date_dict_from_unix_time(int(at + GameClock.zone()))
	return "%d %s %d" % [d.day, MONTHS[d.month], d.year]


func _place(id: String) -> String:
	return play.game.content.place_in(id) if play.game.content.places.has(id) else FAR.get(id, "somewhere along the coast")


# --- All kinds ----------------------------------------------------------------------------------------------------


func show_kinds() -> void:
	_clear()
	_heading("kinds")
	var book: Dictionary = play.rules.data.book
	var ids := play.rules.kinds.keys()
	var jobs := [null]
	for id: String in ids:
		var page: Dictionary = book.get(id, {})
		jobs.append(_job(id, "little", 0, "shell") if page.is_empty() else _job(id, page.stamps[-1] if not page.stamps.is_empty() else "little", int(page.glazes[0]) if not page.glazes.is_empty() else 0))
	var pictures := _paint(jobs)
	var grid := GridContainer.new()
	grid.columns = _across()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 6)
	_scroll().add_child(grid)
	grid.add_child(_cell(pictures[0], false, "Nipper", CREAM, show_nipper))
	for i in ids.size():
		var met: bool = book.has(ids[i])
		var kind: Dictionary = play.rules.kinds[ids[i]]
		grid.add_child(_cell(pictures[i + 1], not met, kind.name.trim_suffix(" crab") if met else "", CREAM, show_kind.bind(ids[i])))
	_foot("kinds")


## Kinds side by side. Fewer when words are large, so that every name still fits.
func _across() -> int:
	return 4 if Paper.text < 1.1 else (3 if Paper.text < 1.3 else 2)


## Whether a name needs a second line under its picture.
func _is_wide(called: String) -> bool:
	return Paper.font("Alegreya", 700).get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.pt(15)).x > 336.0 / _across() - 4.0


## With `two_lines` there is room for a long name under all of them, so that a row stays level.
func _cell(texture: Texture2D, outline: bool, called: String, color: Color, action: Callable, two_lines := false) -> Control:
	var b := _answer("", action)
	b.custom_minimum_size = Vector2(336.0 / _across(), 80 + (40 if two_lines else 20) * Paper.text)
	var inside := VBoxContainer.new()
	inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_theme_constant_override("separation", -6)
	b.add_child(inside)
	var p := _picture(texture, 80, outline)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(p)
	var l := _words(called, 15, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if two_lines else TextServer.AUTOWRAP_OFF
	l.add_theme_constant_override("line_spacing", -5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(l)
	return b


func show_nipper() -> void:
	_clear()
	var body := _body()
	body.add_child(_large(null, 300))
	body.add_child(_words("Nipper", 32))
	body.add_child(_words("One of a kind", 17, THREAD))
	body.add_child(_words("Blue, with half a teacup for a hat. Has always lived here, and usually knows something worth doing.", 19))
	_foot("nipper", show_kinds)


## Where the words of one crab's page go. Large words need room to scroll.
## Where a page about one of them goes. What is under it always stays in reach: the large picture gives way first, down to
## SMALLEST, and then the words slide.
func _body() -> VBoxContainer:
	var body := _scroll()
	var window: Control = body.get_parent()
	body.minimum_size_changed.connect(_make_room.bind(body, window))
	window.resized.connect(_make_room.bind(body, window))
	return body


func _make_room(body: Control, window: Control) -> void:
	var large: Control = body.get_child(0) if body.get_child_count() > 0 else null
	if large == null or not large.has_meta("side") or window.size.y < 1.0:
		return
	var rest := body.get_combined_minimum_size().y - large.custom_minimum_size.y
	var high := clampf(floorf(window.size.y - rest), SMALLEST, large.get_meta("side"))
	if absf(high - large.custom_minimum_size.y) > 0.5:
		large.custom_minimum_size.y = high


func show_kind(id: String) -> void:
	_clear()
	var body := _body()
	var kind: Dictionary = play.rules.kinds[id]
	var page: Dictionary = play.rules.data.book.get(id, {})
	if page.is_empty():
		body.add_child(_large(_job(id, "little", 0, "shell"), 300, true))
		body.add_child(_words("Not met yet", 28))
		body.add_child(_words(play.rules.rarity_names[kind.rarity], 17, THREAD))
		body.add_child(_words(hint(kind), 19))
		_foot("kind:" + id, show_kinds)
		return
	var best: String = page.stamps[-1] if not page.stamps.is_empty() else "little"
	var glaze := int(page.glazes[-1]) if not page.glazes.is_empty() else 0
	body.add_child(_large(_job(id, best, glaze), 250))
	body.add_child(_words(kind.name, 30))
	body.add_child(_words(play.rules.rarity_names[kind.rarity], 17, THREAD))
	body.add_child(_words("%s %s" % [kind.look, kind.habit], 18))
	body.add_child(_words(_best(id), 17, Color(CREAM, 0.85)))
	var yours := play.rules.mine().filter(func(c: Dictionary) -> bool: return c.kind == id and c.name != "").map(func(c: Dictionary) -> String: return c.name)
	body.add_child(_words("Met at %s on %s.%s" % [_place(page.met_at), _date(page.met_utc), (" You call yours %s." % Content.listed(yours)) if not yours.is_empty() else ""], 16, Color(CREAM, 0.8)))
	# How it has grown with you, and the colours you have seen.
	var pictures := _paint(FORMS.map(func(f: Array) -> Array: return _job(id, f[0], glaze)))
	var stamps := HBoxContainer.new()
	stamps.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in FORMS.size():
		var has: bool = FORMS[i][0] in page.stamps
		var one := VBoxContainer.new()
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		one.add_child(_picture(pictures[i], 74, not has))
		one.add_child(_words(FORMS[i][1], 14, Color(CREAM, 1.0 if has else 0.45)))
		stamps.add_child(one)
	body.add_child(stamps)
	var dots := HBoxContainer.new()
	dots.alignment = BoxContainer.ALIGNMENT_CENTER
	dots.add_theme_constant_override("separation", 14)
	for g in int(play.rules.rules.glazes_per_kind):
		var dot := Panel.new()
		var seen := page.glazes.any(func(x: Variant) -> bool: return int(x) == g) as bool
		var color := Color(SmallCrabModels.KINDS[id][3][g][0])
		var s := Paper.box(color if seen else Color(0, 0, 0, 0), 13, 2, 0)
		s.border_color = Color(CREAM, 0.7) if seen else DIM
		dot.add_theme_stylebox_override("panel", s)
		dot.custom_minimum_size = Vector2(26, 26)
		dots.add_child(dot)
	body.add_child(dots)
	_column.add_child(_answer("Send a postcard", func() -> void:
		_postcard(_job(id, best, glaze), "", "%s, %s" % [kind.name, play.rules.rarity_names[kind.rarity].to_lower()])))
	_foot("kind:" + id, show_kinds)


## One line about where to look, or the way to be sure of a rare one.
func hint(kind: Dictionary) -> String:
	if kind.has("sure_way"):
		var way := play.say("hint_sure", {"way": kind.sure_way.left(1).to_lower() + kind.sure_way.substr(1)})
		var known: Array = kind.where.filter(func(p: String) -> bool: return play.game.content.places.has(p))
		if kind.where.size() < 2 or known.is_empty():  # With one place, the way to be sure already names it.
			return way
		return way + " " + play.say("hint_then", {"place": Content.listed(known.map(_place), "or")})
	var open: Array = kind.where.filter(func(p: String) -> bool: return play.game.content.places.has(p))
	if open.is_empty():
		return play.say("hint_far", {"place": _place(kind.where[0])})
	return play.say("hint_at", {"place": Content.listed(open.map(_place), "or")})


# --- Caught at something ------------------------------------------------------------------------------------------


## What a small crab, an animal at home and one that lives wild can be caught at, in the order it is hinted at.
const CAN := {"crab": ["habit", "ride", "ball", "hat", "pot", "throne", "mirror", "tangle", "statue", "try", "bath", "pillow"],
	"home": ["habit", "nest", "rug", "chair", "share", "bed", "table", "carry"], "wild": ["habit"]}
const ROW := 3  ## Cards side by side.


## The pictures somebody is in, the newest first, and once the player knows what this is, one faint card for something they
## haven't been caught at yet. Nothing at all before the first picture.
func _add_caught(body: Control, who: String, id: String, sort: String, back: Callable) -> void:
	var sim: Sim = play.game.sim
	var cards := Album.of(sim, who)
	var next := Album.next(sim, who, CAN[sort].filter(func(what: String) -> bool: return what != "habit" or Album.data.habits.has(id)))
	if cards.is_empty() and next == "":
		return
	var said: Dictionary = Album.data.words
	body.add_child(_words(said.caught, 16, THREAD))
	var across := ROW if Paper.text < 1.3 else 2
	var grid := GridContainer.new()
	grid.columns = across
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	var wide := floorf(318.0 / across) - 8.0
	var waits := []
	for card: Dictionary in cards:
		var b := _small_card(card.words, wide, show_caught.bind(int(card.uid), back))
		grid.add_child(b)
		waits.append([b.get_node("inside/picture"), card])
	if next != "":
		var hint := _words(Album.hint(next), 16, Color(CREAM, 0.85))
		hint.visible = false
		var faint := _small_card(said.not_yet, wide, func() -> void: hint.visible = not hint.visible)
		faint.name = "not_yet"
		faint.modulate.a = 0.55
		grid.add_child(faint)
		body.add_child(hint)
	_bring_pictures(waits)


## A small cream card with a picture, still empty, and its words under it.
func _small_card(words: String, wide: float, action: Callable) -> Button:
	var b := _answer("", action)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var paper := StyleBoxFlat.new()
		paper.bg_color = Color("f3e6c8") if state != "pressed" else Color("e6d6b0")
		paper.set_corner_radius_all(4)
		b.add_theme_stylebox_override(state, paper)
	var inside := VBoxContainer.new()
	inside.name = "inside"
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(inside)
	var p := _picture(null, wide - 10.0)
	p.name = "picture"
	p.custom_minimum_size = Vector2(wide - 10.0, (wide - 10.0) * 1.2)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(p)
	var empty := ColorRect.new()  # Until the picture is there.
	empty.color = Color("cfdcd8")
	empty.show_behind_parent = true
	empty.set_anchors_preset(Control.PRESET_FULL_RECT)
	empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(empty)
	var l := _words(words, 13, Color("1d3a52"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.custom_minimum_size = Vector2(wide - 10.0, 0)
	inside.add_child(l)
	b.custom_minimum_size = Vector2(wide, wide * 1.2 + 24)
	inside.minimum_size_changed.connect(func() -> void: b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, inside.get_combined_minimum_size().y + 10.0))
	return b


## One after another, so that the page never waits for them. Those that aren't on this phone are drawn again.
func _bring_pictures(waits: Array) -> void:
	for each: Array in waits:
		await get_tree().process_frame
		if not is_instance_valid(each[0]) or not is_inside_tree():
			return
		var there: Texture2D = play.game.album.picture(each[1])
		if there:
			each[0].texture = there
		else:
			var into: WeakRef = weakref(each[0])
			play.game.album.want(each[1], func(drawn: Texture2D) -> void:
				if into.get_ref():
					into.get_ref().texture = drawn)


## One of them, large.
func show_caught(uid: int, back: Callable) -> void:
	_clear()
	var card := Album.by_uid(play.game.sim, uid)
	if card.is_empty():
		back.call()
		return
	var said: Dictionary = Album.data.words
	var body := _body()
	var large := _picture(null, 380)
	large.custom_minimum_size.x = 316.0  # As wide as it is with 380 to its height.
	large.set_meta("side", 380.0)
	body.add_child(large)
	body.add_child(_words(card.words, 26))
	body.add_child(_words(_under_card(card), 16, THREAD))
	var send := _answer(said.card, func() -> void:
		visible = false
		var picture: Texture2D = large.texture if large.texture else PlaceholderTexture2D.new()
		play.game.postcards.show_caught(card, picture, _under_card(card), func() -> void: visible = true))
	send.disabled = true
	_column.add_child(send)
	_column.add_child(_answer(said.off, func() -> void:
		Album.remove(play.game.sim, card)
		play.game.save()
		play.game.sound.effect("page", 0.9, 0.7)
		_took_off(card, back)))
	_foot("caught:%d" % uid, back)
	var into: WeakRef = weakref(large)
	play.game.album.want(card, func(picture: Texture2D) -> void:
		if into.get_ref():
			large.texture = picture
			send.disabled = picture == null and DisplayServer.get_name() != "headless")


func _under_card(card: Dictionary) -> String:
	return "%s, %s" % ["At home" if card.place == "home" else _place(card.place), _date(card.t)]


func _took_off(card: Dictionary, back: Callable) -> void:
	_clear()
	var said: Dictionary = Album.data.words
	_body().add_child(_words(said.off_said, 26))
	_column.add_child(_answer(said.undo, func() -> void:
		Album.put_back(play.game.sim, card)
		play.game.save()
		show_caught(int(card.uid), back)))
	_foot("caught_off", back)


## A picture of one of them on a card, to send. The book waits underneath.
func _postcard(job: Array, called: String, about: String) -> void:
	var view := _view(Vector2i((Postcard.WINDOW.size * Postcards.SHARP).round()), SubViewport.UPDATE_ALWAYS)
	(view.get_node("camera") as Camera3D).size = 1.45
	var node := Node3D.new()
	view.add_child(node)
	_set_out(node, job)
	node.position = Vector3(0, 40.0 - 0.43, 0)
	node.rotation.y = 0.25
	visible = false
	play.game.postcards.open_crab(view, func(by: float) -> void: node.rotation.y += by * 0.012, called, about, func() -> void:
		_views.erase(view)
		view.queue_free()
		visible = true)


# --- Those living with you ----------------------------------------------------------------------------------------


func show_mine() -> void:
	_clear()
	_heading("mine")
	var mine := play.rules.at_home()
	var gone := play.rules.away()
	gone.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return is_favourite(a) if is_favourite(a) != is_favourite(b) else int(a.uid) < int(b.uid))
	var room := int(play.rules.rules.live_at_home_max)
	var list := _scroll()
	if mine.is_empty() and gone.is_empty():
		list.add_child(_words(play.say("nobody"), 20))
	else:
		var rest := mine.size() - play.rules.out().size()
		list.add_child(_words(play.say("choose" if mine.size() <= room else "too_many", {"count": mine.size()}) + (" " + play.say("resting", {"count": rest}) if rest > 0 else ""), 16, Color(CREAM, 0.8)))
		if mine.size() > room:
			list.add_child(_answer(play.say("keep"), show_who_stays.bind([]), 19))
		mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: 
			if is_favourite(a) != is_favourite(b):
				return is_favourite(a)
			return a.out and not b.out or a.out == b.out and int(a.uid) < int(b.uid))
		# Each look is painted once. A picture as tall as hundreds of crabs is more than a phone can hold.
		var looks := {}
		var everybody: Array = mine + gone
		for c: Dictionary in everybody:
			looks[_own_job(c)] = null
		var pictures := _paint(looks.keys())
		for i in pictures.size():
			looks[looks.keys()[i]] = pictures[i]
		# The first of them are listed now, and more whenever the finger nears the end.
		var listed := [0]
		var more := func() -> void:
			for c: Dictionary in everybody.slice(listed[0], listed[0] + 30):
				if listed[0] == mine.size():
					list.add_child(_words(play.say("gone_back"), 18, THREAD))
				list.add_child(_row(c, looks[_own_job(c)]))
				listed[0] += 1
		more.call()
		var bar := (list.get_parent() as ScrollContainer).get_v_scroll_bar()
		bar.value_changed.connect(func(at: float) -> void:
			if at + bar.page > bar.max_value - 800.0:
				more.call())
	_foot("mine")


## Those come first in the list, so that one can be found among a hundred. Saved with the crab as `favourite`.
static func is_favourite(c: Dictionary) -> bool:
	return c.get("favourite") is bool and c.favourite


func _row(c: Dictionary, texture: Texture2D) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(_who(c, texture, show_crab.bind(int(c.uid))))
	var gone := Crabs.is_away(c)
	var where := _answer(play.say("ask") if gone else "Out" if c.out else "Resting", _ask_home.bind(int(c.uid)) if gone else _switch.bind(int(c.uid)), 19 if not gone else 16)
	where.custom_minimum_size = Vector2(minf(96 * Paper.text, 108), 76)
	where.size_flags_horizontal = Control.SIZE_SHRINK_END
	if not c.out and not gone:
		where.modulate.a = 0.65
	row.add_child(where)
	return row


## Home again from its beach, and the book opens on it once it is.
func _ask_home(uid: int) -> void:
	var on := play
	on.ask_home(play.rules.by_uid(uid), func(_came: bool) -> void:
		if on.book == null or not is_instance_valid(on.book):  # It made way for the question who goes.
			on.open_book("mine")
		on.book.show_crab(uid))


## One of them in a list: its picture, name, kind, and what it is quickest at.
func _who(c: Dictionary, texture: Texture2D, action: Callable) -> Button:
	var b := _answer("", action)
	b.custom_minimum_size = Vector2(0, 76)
	var inside := HBoxContainer.new()
	inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(inside)
	var p := _picture(texture, 74)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(p)
	var kind: String = play.rules.kinds[c.kind].name
	var l := _words(play.rules.name_of(c) + ("\n" + kind if c.name != "" else "") + "\n" + _best(c.kind) + ("\nA favourite" if is_favourite(c) else ""), 17, CREAM, false)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.resized.connect(func() -> void: b.custom_minimum_size.y = maxf(76.0, l.get_line_count() * l.get_line_height() + 12.0))  # Large words take more lines.
	inside.add_child(l)
	return b


func _best(kind: String) -> String:
	return play.game.words.small_crabs.best[play.rules.kinds[kind].best]


## Somebody is coming, and there is no room: one of these goes back to its beach. Nothing has happened until the button says
## who, and closing the page means that nobody goes.
func show_who_goes(coming: String, uid := -1) -> void:
	_clear()
	_shelf.visible = false
	_column.add_child(_words(play.say("who_goes", {"name": coming}), 22))
	_column.add_child(_words(play.say("goes_keeps"), 16, Color(CREAM, 0.85)))
	_pick_from(play.rules.at_home(), [uid], func(of: int) -> void: show_who_goes(coming, of))
	var c := play.rules.by_uid(uid)
	var send := _answer(play.say("choose_one") if c.is_empty() else play.say("send", {"name": play.rules.name_of(c), "place": play.beach_name(c)}), func() -> void: play.close_book(c))
	send.disabled = c.is_empty()
	send.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not send.disabled:
		Tray.dress(send, true)
	_column.add_child(send)
	_foot("who_goes")
	_shelf.visible = false


## For a home that has more than there is room for since there was a limit: five stay, if the player wants that.
func show_who_stays(stay: Array) -> void:
	_clear()
	var room := int(play.rules.rules.live_at_home_max)
	_column.add_child(_words(play.say("keep_who"), 20))
	_pick_from(play.rules.at_home(), stay, func(of: int) -> void:
		var now := stay.filter(func(u: int) -> bool: return u != of)
		if now.size() == stay.size() and stay.size() < room:
			now.append(of)
		show_who_stays(now))
	var names := stay.map(func(u: int) -> String: return play.rules.name_of(play.rules.by_uid(u)))
	var keep := _answer(play.say("keeps", {"names": Content.listed(names)}) if not stay.is_empty() else play.say("keep"), func() -> void:
		play.rules.keep_only(stay)
		show_mine())
	keep.disabled = stay.is_empty()
	keep.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not keep.disabled:
		Tray.dress(keep, true)
	_column.add_child(keep)
	_foot("who_stays", show_mine)


## A list to choose from, with those in `chosen` marked. Favourites first, then whoever is out.
func _pick_from(all: Array, chosen: Array, then: Callable) -> void:
	var list := _scroll()
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if is_favourite(a) != is_favourite(b):
			return is_favourite(a)
		return a.out and not b.out or a.out == b.out and int(a.uid) < int(b.uid))
	var looks := {}
	for c: Dictionary in all:
		looks[_own_job(c)] = null
	var pictures := _paint(looks.keys())
	for i in pictures.size():
		looks[looks.keys()[i]] = pictures[i]
	for c: Dictionary in all:
		var b := _who(c, looks[_own_job(c)], then.bind(int(c.uid)))
		Tray.dress(b, int(c.uid) in chosen)
		list.add_child(b)


func _switch(uid: int, then := Callable()) -> void:
	var c := play.rules.by_uid(uid)
	if not play.rules.set_out(c, not c.out):
		play.game.sound.effect("tap", 0.7, 0.7)
		_tell(play.say("six"))
		return
	if then.is_valid():
		then.call()
	else:
		show_mine()


## A line at the bottom of the page for a moment.
func _tell(text: String) -> void:
	if is_instance_valid(_told):  # Once is enough, however often it is touched.
		_told.free()
	var l := _words(text, 18, THREAD)
	_told = l
	_column.add_child(l)
	l.create_tween().tween_callback(l.queue_free).set_delay(3.0)


func show_crab(uid: int) -> void:
	_clear()
	var body := _body()  # There is more to do here than fits under the picture.
	var c := play.rules.by_uid(uid)
	var kind: Dictionary = play.rules.kinds[c.kind]
	body.add_child(_large(_own_job(c), 220))
	body.add_child(_words(play.rules.name_of(c), 30))
	body.add_child(_words("%s, %s" % [{"little": "Little", "grown": "Grown", "grand": "Fully grown"}[c.age], kind.name.to_lower() if c.name != "" else play.rules.rarity_names[kind.rarity].to_lower()], 17, THREAD))
	body.add_child(_words("Came home from %s on %s." % [_place(c.met_at), _date(c.met_utc)], 17, Color(CREAM, 0.85)))
	if play.rules.wants_shell(c) and not Crabs.is_away(c):
		body.add_child(_words(play.say(("wants" if c.out else "wants_out") if int(c.for_uid) < 0 else "chosen", {"name": play.sentence(play.rules.name_of(c)), "when": play._when(c.ready_utc)}), 18))
	var gone := Crabs.is_away(c)
	if gone:
		body.add_child(_words(play.say("lives_ice") if play.rules.beach_of(c) == "iceberg" else play.say("lives", {"place": play.beach_name(c)}), 18))
	body.add_child(_words(_best(c.kind), 17, Color(CREAM, 0.85)))
	var does := _jobs_of(c)
	if not does.is_empty() and not CrabHelp.rests(c):
		body.add_child(_words(". ".join(does) + ".", 17, Color(CREAM, 0.85)))
	_add_clothes(body, CrabPlay.key(c), c.kind)
	_add_caught(body, CrabPlay.key(c), c.kind, "crab", show_crab.bind(uid))
	var under: Control = _column if Paper.text < 1.1 else body  # With large words they would leave no room to say who this is.
	_add_way(body, under, c)
	if gone:
		var home := _answer(play.say("ask"), _ask_home.bind(uid))
		Tray.dress(home, true)
		under.add_child(home)
	var name_it := _answer("Change its name", _name_it.bind(uid))
	if c.out and play.game.shore == null and not play.game.together.away.on():
		under.add_child(play.game.hud._side_by_side([name_it, _dress_button(CrabPlay.key(c))], 2 if Paper.text < 1.3 else 1))
	else:
		under.add_child(name_it)
	var likes := _answer("No longer a favourite" if is_favourite(c) else "Make it a favourite", func() -> void:
		c.favourite = not is_favourite(c)
		play.game.sim.dirty = true
		show_crab(uid))
	if not gone:
		under.add_child(_answer("Let it rest in the nook" if c.out else "Ask it out into the garden", _switch.bind(uid, show_crab.bind(uid))))
		under.add_child(_answer(play.say("send", {"name": "it", "place": play.beach_name(c)}), func() -> void:
			play.rules.send_back(c)
			play.walked_off(c)
			show_crab(uid)))
	if not does.is_empty() and not gone:
		under.add_child(_answer(play.say("help_again" if CrabHelp.rests(c) else "rest_from_jobs"), func() -> void:
			CrabHelp.let_rest(play.game.sim, c, not CrabHelp.rests(c))
			show_crab(uid)))
	if c.out:
		var with: bool = int(play.rules.companion().get("uid", -1)) == uid
		under.add_child(_answer("Stay at home when I go ashore" if with else "Come with me when I go ashore", func() -> void:
			play.rules.data.walking_uid = -1 if with else uid
			play.game.sim.dirty = true
			show_crab(uid)))
	var card := _answer("Send a postcard", func() -> void:
		_postcard(_own_job(c), c.name, "%s, %s" % [kind.name, play.rules.rarity_names[kind.rarity].to_lower()]))
	under.add_child(play.game.hud._side_by_side([likes, card], 2 if Paper.text < 1.1 else 1))
	_foot("crab:%d" % uid, show_mine)


## What it has learnt to do about the place, if anything yet.
func _jobs_of(c: Dictionary) -> Array:
	return CrabHelp.JOBS.filter(func(job: String) -> bool: return CrabHelp.times(c, job) > 0).map(func(job: String) -> String:
		return play.game.words.small_crabs["can_" + job][CrabHelp.level(c, job)])


func _name_it(uid: int) -> void:
	var c := play.rules.by_uid(uid)
	var names: Array = play.rules.called[c.kind] + play.rules.more_names
	names.shuffle()
	var free := names.filter(func(n: String) -> bool: return n not in Given.taken(play.game.sim))
	names = free + names.filter(func(n: String) -> bool: return n not in free)  # Two may share one, once all are given out.
	if c.name != "":  # Whoever only looked can keep the one it has.
		names.erase(c.name)
		names.push_front(c.name)
	visible = false
	play.game.hud.open_naming(names.slice(0, 6), func(chosen: String) -> void:
		c.name = chosen
		play.game.sim.dirty = true
		play.game.hud.close()
		visible = true
		show_crab(uid), ["", "What will you call it?"], (func() -> void:
			play.game.hud.close()
			visible = true) if c.name != "" else Callable(), c.name)
