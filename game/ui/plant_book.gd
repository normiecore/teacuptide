class_name PlantBook
extends CrabBook
## Every plant they have come across, those growing at home first. A touch on one opens its card (play/name_card.gd), which
## says what it is good for, also before any of it has been picked. Laid out like the crab book, whose pictures it uses.

const ACROSS := 3


func _init(from: CrabPlay, safe: Vector2) -> void:
	super(from, "kinds", safe)


## By id, those that grow here first.
static func known(sim: Sim) -> Array:
	var here := {}
	for plant: Dictionary in Rooms.plants(sim):
		here[plant.id] = true
	var all := sim.content.plants.keys().filter(func(id: String) -> bool: return here.has(id) or Names.known(sim, id))
	return all.filter(func(id: String) -> bool: return here.has(id)) + all.filter(func(id: String) -> bool: return not here.has(id))


func _set_out(holder: Node3D, job: Variant) -> void:
	var high := PlantModels.height(job, 2)
	for mesh: Mesh in [PlantModels.body(job, 2), PlantModels.gift(job)]:
		_look.put_mesh(mesh, holder).scale = Vector3.ONE * 0.86 / maxf(0.8, high * 1.1)


func show_kinds() -> void:
	_clear()
	var ids := known(play.game.sim)
	var list := _scroll()
	list.add_child(_words(play.game.words.signs.book, 17, Color(CREAM, 0.85)))
	var pictures := _paint(ids)
	var grid := GridContainer.new()
	grid.columns = ACROSS if Paper.text < 1.3 else 2
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for i in ids.size():
		grid.add_child(_plant_cell(ids[i], pictures[i]))
	list.add_child(grid)
	_foot("kinds")


func _plant_cell(id: String, texture: Texture2D) -> Control:
	var b := _answer("", _open_card.bind(id))
	b.custom_minimum_size = Vector2(0, 92.0 + 44.0 * Paper.text)  # Two lines for a long name.
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("plant", id)
	Tray.dress(b)
	var inside := VBoxContainer.new()
	inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_theme_constant_override("separation", 0)
	b.add_child(inside)
	for part: Control in [_picture(texture, 84), _words(play.game.content.name_of(id), 15)]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_child(part)
	return b


## Back lays the book out again.
func _open_card(id: String) -> void:
	var game: Node = play.game
	play.close_book()
	game.cards.open(id, "", game.satchel.open_shelf.bind("plants"))
