extends SceneTree
## Lays out the flat pictures of all patterns on one sheet: finished, half way, as a shadow, and the wool. For looking at.
## Godot --headless --path game -s res://tests/shape_sheet.gd -- OUT.png


func _initialize() -> void:
	var ids: Array = Wardrobe.garments().keys().filter(Knitted.is_knitted)
	var side := GarmentShape.SIDE
	var sheet := Image.create_empty(side * ids.size(), side * 5, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("1f4a55"))
	var runs := [["ginger", 30], ["moonflower", 8], ["coast_rosemary", 30], ["sea_daisy", 12], ["ginger", 20]]
	for i in ids.size():
		for part: Array in [[0, GarmentShape.pattern(ids[i])], [1, GarmentShape.tile(ids[i], runs, 100, 100)], [2, GarmentShape.tile(ids[i], runs.slice(0, 3), 55, 100)], [3, GarmentShape.shadow(ids[i])]]:
			var image: Image = (part[1] as Texture2D).get_image()
			sheet.blend_rect(image, Rect2i(0, 0, side, side), Vector2i(i * side, int(part[0]) * side))
	var x := 0
	for key: String in KnittingModels.WOOL:
		sheet.blend_rect(GarmentShape.ball(key, true).get_image(), Rect2i(0, 0, side, side), Vector2i(x * side, 4 * side))
		x += 1
	sheet.blend_rect(GarmentShape.ball("moonflower", false).get_image(), Rect2i(0, 0, side, side), Vector2i(x * side, 4 * side))
	sheet.save_png(OS.get_cmdline_user_args()[0])
	quit()
