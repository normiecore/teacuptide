extends SceneTree
## When there is more in a view than a phone can draw, everything is drawn from simpler copies. They may be rough, but a roof
## keeps its glass: a pane is a small thing by itself, and those copies used to leave small things out, so the panes of a
## glasshouse were gone from one place and there again a step away.
##   scripts/test.py glass_far

const Spares := preload("res://tests/spares.gd")
const GLASS := ["glasshouse", "glasshouse_frame", "large_glasshouse"]

var bad := 0


func _initialize() -> void:
	var content := Content.new()
	var looked := 0
	for file in ResourceLoader.list_directory(Better.SPARES):
		if file.begins_with("plant_"):
			continue
		var whole := load(Better.FOLDER.path_join(file)) as Resource
		var kept := load(Better.SPARES.path_join(file)) as Resource
		if whole == null or kept.get_meta("size") != whole.get_meta("size"):
			continue
		looked += 1
		without(file, Better.read(whole, false), kept.get_meta("copies"))
	check(looked > 500, "there are spare copies to look at: %d" % looked)
	for id: String in GLASS:
		check(content.objects.has(id), "%s is still a thing" % id)
		for stage in range(1, 5) if id == "large_glasshouse" else [0]:
			var mesh := ObjectModels.get_mesh(id if stage == 0 else "%s_%d" % [id, stage])
			if mesh == null:
				continue
			var parts := Better.parts_of(mesh)
			without("%s %d" % [id, stage], parts, parts[1])
	print("glass far: ok" if bad == 0 else "glass far: %d FAILED" % bad)
	quit(1 if bad else 0)


func without(called: String, parts: Array, copies: Dictionary) -> void:
	var points: PackedVector3Array = parts[0][Mesh.ARRAY_VERTEX]
	var corners: PackedInt32Array = parts[0][Mesh.ARRAY_INDEX]
	var piece := Spares.pieces(points, corners)
	var all := Spares.sizes(points, corners, piece)
	for off: float in copies:
		var gone := Spares.missing(all, piece, copies[off])
		var panes := gone.values().filter(func(each: Array) -> bool: return each[1] and each[0] >= Spares.PANE)
		check(panes.is_empty(), "%s has lost %d flat pieces in its copy of %.3f" % [called, panes.size(), off])


func check(good: bool, what: String) -> void:
	if not good:
		bad += 1
		print("FAILED: " + what)
