class_name OutingPage
extends CrabBook
## A page for each outing that leaves one: when it was, who was there, who was met on the way and the pictures taken on it,
## the last first. The pictures are those on this phone (play/pictures.gd), so a page outlives the ones that were deleted.
## The coast path keeps its own. Any other outing leaves one with Outings.leave_page().

const GAP := 6.0
const ACROSS := 3


func _init(from: CrabPlay, safe: Vector2) -> void:
	super(from, "kinds", safe)


## [{id: the outing, utc, with: [names], saw: [animals], pics: [pictures]}], the last first.
static func rows(sim: Sim) -> Array:
	var out := CoastWalk.walks(sim).map(func(w: Dictionary) -> Dictionary: return w.merged({"id": CoastWalk.ID}, true)) + Outings.pages(sim)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.utc > b.utc)
	return out


static func _strings(list: Variant) -> Array:
	return list.filter(func(x: Variant) -> bool: return x is String and x != "") if list is Array else []


func show_kinds() -> void:
	_clear()
	var list := _scroll()
	list.add_theme_constant_override("separation", 12)
	for row: Dictionary in rows(play.game.sim):
		list.add_child(_card(row))
	_foot("outings")


func _card(row: Dictionary) -> Control:
	var says: Dictionary = Outings.data.words
	var paper := PanelContainer.new()
	paper.mouse_filter = Control.MOUSE_FILTER_PASS
	var on := Paper.box(Paper.PAGE, 13, 0)
	on.set_content_margin_all(12)
	paper.add_theme_stylebox_override("panel", on)
	var all := VBoxContainer.new()
	all.mouse_filter = Control.MOUSE_FILTER_PASS
	all.add_theme_constant_override("separation", 2)
	paper.add_child(all)
	all.add_child(_words(Outings.about(row.id).name, 21, Bubble.INK, false))
	all.add_child(_words(_date(row.utc), 15, Paper.SOFT_INK, false))
	var with := _strings(row.get("with"))
	if not with.is_empty():
		all.add_child(_words(says.page_with.format({"who": Content.listed(with)}), 17, Bubble.NAME, false))
	var saw := _strings(row.get("saw")).filter(func(id: String) -> bool: return Wildlife.all().has(id))
	if not saw.is_empty():
		all.add_child(_words(says.page_met.format({"who": Content.listed(saw.map(func(id: String) -> String: return Wildlife.mention(id, 0)))}), 17, Bubble.INK, false))
	var seeds := _strings(row.get("seeds")).filter(func(id: String) -> bool: return play.game.content.plants.has(id))
	if not seeds.is_empty():
		var each := {}
		for id: String in seeds:
			each[id] = true
		all.add_child(_words(says.page_seeds.format({"what": Content.listed(each.keys().map(func(id: String) -> String: return play.game.content.plants[id].name.to_lower()))}), 17, Bubble.INK, false))
	for a: Variant in row.came if row.get("came") is Array else []:  # Who came to supper, and what was right for them.
		if a is Array and a.size() == 2 and a[0] is String and Supper.data.people.has(a[0]) and a[1] is String and Kitchen.dishes().has(a[1]):
			all.add_child(_words(says.page_came.format({"dish": Kitchen.about(a[1]).name, "who": Supper.name_of(a[0], play.game.sim)}), 17, Bubble.INK, false))
	if row.get("came") is Array and row.came.any(func(a: Variant) -> bool: return a is Array and not a.is_empty() and TeaParty.data.guests.has(a[0])):
		all.add_child(_words(says.page_home, 15, Bubble.INK, false))
	var kept: Pictures = play.game.pictures
	var pics := _strings(row.get("pics")).map(func(id: String) -> Dictionary: return kept.by_id(id)).filter(func(p: Dictionary) -> bool: return not p.is_empty())
	if not pics.is_empty():
		var grid := GridContainer.new()
		grid.columns = ACROSS
		grid.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_theme_constant_override("h_separation", int(GAP))
		grid.add_theme_constant_override("v_separation", int(GAP))
		for p: Dictionary in pics:
			grid.add_child(_small(p))
		all.add_child(grid)
	return paper


func _small(p: Dictionary) -> Button:
	var kept: Pictures = play.game.pictures
	var wide := floorf((326.0 - GAP * (ACROSS - 1)) / ACROSS)
	var b := _answer("", func() -> void:
		play.close_book()
		kept.open_page(Callable(), p, func() -> void:
			play.close_book()
			play.game.satchel.open_shelf("outings")))
	b.custom_minimum_size = Vector2(wide, roundf(wide * Pictures.SMALL.y / Pictures.SMALL.x))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.set_meta("picture", p.id)
	var on := TextureRect.new()
	if kept.is_here(p):
		on.texture = kept.small(p)
	else:
		kept.want(p, func(there: bool) -> void:
			if there and is_instance_valid(on):
				on.texture = kept.small(p))
	on.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	on.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	on.set_anchors_preset(Control.PRESET_FULL_RECT)
	on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(on)
	return b
