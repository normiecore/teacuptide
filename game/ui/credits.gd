class_name Credits
extends ColorRect
## Who else's work is in the game, and the notices their licences ask for. A page to scroll, over the ways out.
## Given other `pieces`, each [words, size], it shows those instead, as for the privacy page.

const CREAM := Color("fdf6e6")
const THREAD := Color("f2d28b")
const A_FRAME := 1200  ## Letters laid out in one frame. A whole licence at once holds up the picture.

var _scroll := ScrollContainer.new()
var _text := VBoxContainer.new()
var _to_come := []  ## Pieces further down than anybody has read. They are laid out over the next frames.


func _init(ways: Control, safe: Vector2, pieces := []) -> void:
	color = CrabBook.PAGE  # As every other page that covers the world.
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var edge := MarginContainer.new()
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: Array in [["left", 18], ["right", 18], ["top", int(safe.x) + 16], ["bottom", int(safe.y) + 6]]:
		edge.add_theme_constant_override("margin_" + side[0], side[1])
	add_child(edge)
	var column := VBoxContainer.new()
	edge.add_child(column)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	column.add_child(ways)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_text.add_theme_constant_override("separation", 10)
	var edges := MarginContainer.new()  # Words need more room at the sides than buttons do.
	edges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edges.mouse_filter = Control.MOUSE_FILTER_PASS
	edges.add_theme_constant_override("margin_left", 8)
	edges.add_theme_constant_override("margin_right", 8)
	edges.add_child(_text)
	_scroll.add_child(edges)
	_to_come = pieces.duplicate() if not pieces.is_empty() else _pieces()
	_lay_out()


func _process(_dt: float) -> void:
	_lay_out()


func _lay_out() -> void:
	var letters := 0
	while letters < A_FRAME and not _to_come.is_empty():
		var piece: Array = _to_come.pop_front()
		if piece[0] is Callable:  # Licences, which are only read and cut up when their turn comes.
			var parts: Array = piece[0].call()
			parts.reverse()
			for part: Array in parts:
				_to_come.push_front(part)
			return
		_text.add_child(_words(piece[0], piece[1]))
		letters += piece[0].length()


func _words(what: String, size: int) -> Label:
	var l := Label.new()
	l.text = what
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	if size > 15:
		l.add_theme_font_override("font", Paper.font("Alegreya", 700))
	l.add_theme_font_size_override("font_size", Paper.pt(size))
	l.add_theme_color_override("font_color", THREAD if size > 15 else Color(CREAM, 0.9))
	return l


## Licence texts come with line ends for a wide screen. Only the gaps between paragraphs are kept.
static func _flow(text: String) -> String:
	var single := RegEx.create_from_string("(?<=\\S)[ \\t]*\\r?\\n[ \\t]*(?=\\S)")
	var ruled := RegEx.create_from_string("(?m)^[-=]{5,}[ \\t]*$").sub(text, "", true)
	return single.sub(ruled.strip_edges(), " ", true)


static func _pieces() -> Array:
	var all := [
		["Made with Godot", 26],
		[GameName.text() + " runs on Godot Engine, which is free and made by people all over the world. godotengine.org", 15],
		[func() -> Array: return _paragraphs(Engine.get_license_text().replace("(see AUTHORS.md).\n", "(see AUTHORS.md).\n\n")), 13],
		["Lettering", 22],
		["The words are set in Alegreya and Nunito. Cards also use Caveat, Patrick Hand and Gochi Hand. All are free to use.", 15],
	]
	for font: String in ["Alegreya", "Nunito", "Caveat", "PatrickHand", "GochiHand"]:
		all.append([_file.bind("res://fonts/%s-OFL.txt" % font), 13])
	all.append(["Sound", 22])
	all.append(["The music, the animals and many of the other sounds were made for this game. The rest began as sounds that people have given away freely.", 15])
	all.append(["Sounds by Leon Lin, from earshot (github.com/Leonxlnx/earshot), many of them made from public domain recordings by Joseph Sardin (BigSoundBank), Kenney, Andre_Desartistes, BenjaminNelan, CJspellsfish, dslrguide, KenRT, mhtaylor67, Mrguff, rombart, Stu5748, thatkellytrna, yossirafa100 and others.", 15])
	all.append([_file.bind("res://audio/earshot-LICENSE.txt"), 13])
	all.append([_file.bind("res://licences/instruments.txt"), 13])
	all.append(["The guitar, flute, strings, horn, reeds, celesta and double bass are from the MuseScore General soundfont.", 15])
	all.append([_file.bind("res://audio/soundfont-LICENSE.txt"), 13])
	all.append(["Public domain recordings by ahriik, amholma, conleec, Fission9, FlatHill, joseph.larralde, Kragnour, leonelmail, loopbasedmusic, Nox_Sound, PhilllChabbb, sengjinn and soundrecorder7, all from Freesound, and from the Versilian Community Sample Library. Public domain sounds by Wyzowl (SFX Kit).", 15])
	all.append(["Also inside Godot", 22])
	all.append([_others, 13])
	# Godot adds these to an iPhone app and leaves them out of its own list.
	all.append(["MoltenVK\n© 2015-2026 The Brenwill Workshop Ltd.\nLicence: Apache-2.0", 13])
	all.append(["SPIRV-Tools, inside MoltenVK\n© 2015-2016 The Khronos Group Inc.\n© 2016 Google Inc. and others\nLicence: Apache-2.0", 13])
	all.append(["cereal, inside MoltenVK", 13])
	all.append([_file.bind("res://licences/cereal.txt"), 13])
	all.append(["Light, rain and stars", 22])
	all.append([_file.bind("res://licences/shaders.txt"), 13])
	all.append(["The licences in full", 22])
	for id: String in Engine.get_license_info():
		all.append([id, 17])
		all.append([func() -> Array: return _paragraphs(Engine.get_license_info()[id]), 13])
	return all


static func _file(path: String) -> Array:
	return _paragraphs(FileAccess.get_file_as_string(path))


static func _paragraphs(text: String) -> Array:
	return Array(_flow(text).split("\n\n", false)).map(func(p: String) -> Array: return [p.strip_edges(), 13]).filter(func(p: Array) -> bool: return p[0] != "")


## Whose work is inside Godot itself.
static func _others() -> Array:
	var all := []
	for part: Dictionary in Engine.get_copyright_info():
		var lines: Array[String] = [part.name]
		for p: Dictionary in part.parts:
			for who: String in p.copyright:
				lines.append("© " + who)
			lines.append("Licence: " + p.license)
		all.append(["\n".join(lines), 13])
	return all
