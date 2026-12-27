class_name RecipePage
extends CrabBook
## Every dish that has been made here, the newest first, and what goes in each. It never says what else there is to find:
## that is for the pot. Laid out like the crab book, whose pictures and buttons it uses.


func _init(from: CrabPlay, safe: Vector2) -> void:
	super(from, "kinds", safe)


func _said() -> Dictionary:
	return play.game.words.recipes


## A bowl as wide as its picture.
func _set_out(holder: Node3D, dish: Variant) -> void:
	var bowl := FoodModels.bowl(dish)
	var box := bowl.get_aabb()
	var by := 0.86 / maxf(box.size.length() * 0.75, 0.01)
	var mesh := _look.put_mesh(bowl, holder, Vector3(0, 0.40, 0) - box.get_center() * by)
	mesh.scale = Vector3.ONE * by


func show_kinds() -> void:
	_clear()
	var dishes := Kitchen.known(play.game.sim)
	var list := _scroll()
	list.add_child(_words(_said().title, 18, Color(CREAM, 0.85)))
	var pictures := _paint(dishes)
	var grid := GridContainer.new()
	grid.columns = mini(_across(), 3)  # Dishes have longer names than crabs.
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 6)
	list.add_child(grid)
	for i in dishes.size():
		var called: String = Kitchen.about(dishes[i]).name
		var cell := _cell(pictures[i], false, Satchel.SHORT_NAMES.get(called, called), CREAM, show_one.bind(dishes[i]))
		cell.custom_minimum_size.x = 336.0 / grid.columns
		grid.add_child(cell)
	_foot("kinds")


func show_one(dish: String) -> void:
	_clear()
	var cooking: Cooking = play.game.cooking
	var sim: Sim = play.game.sim
	var about := Kitchen.about(dish)
	var body := _body()
	body.add_child(_large(dish, 250))
	body.add_child(_words(about.name, 30))
	body.add_child(_words(cooking.made_from(dish), 19, THREAD))
	if about.get("say", "") != "":
		body.add_child(_words(about.say, 18))
	body.add_child(_words(cooking.would_do(dish), 17, Color(CREAM, 0.88)))
	var left := Kitchen.bowls(sim, dish)
	var word := "jar" if about.has("jam") else "bowl"
	body.add_child(_words(_said().first % _date(float(sim.state.kitchen.recipes_utc[dish])) + ("" if left == 0 else " " + (_said()[word] if left == 1 else _said()[word + "s"] % left)), 16, Color(CREAM, 0.8)))
	var why := cooking.why_not(dish)
	if why == "":
		_column.add_child(_answer(_said().bake if cooking.is_baked(dish) else _said().cook, func() -> void:
			play.close_book()
			cooking.again(dish)))
	else:
		body.add_child(_words(why, 17, Color(CREAM, 0.88)))
	_foot("one:" + dish, show_kinds)
