class_name StoryBook
extends NeighbourBook
## The story so far: under each part's question what has happened in it, a picture and two sentences for each scene, and then the
## people it is about, with one line each on how things stand. It is for whoever comes back and has lost the thread, so it reads
## from the start, and nothing on it says how much is still to come. What there is comes from core/story.gd. A scene that took the
## view can be watched again from its page, and the book opens again where it was.

const WIDE := 92.0  ## Of a scene's picture.

static var _was_at := 0  ## How far down it had been read when a scene was watched again.


func _said() -> Dictionary:
	return play.game.words.known.merged(play.game.words.story, true)


func show_kinds() -> void:
	_clear()
	var list := _scroll()
	if play.game.satchel.shelf().size() < 2:
		list.add_child(_words(_said().title, 28))
	var sim: Sim = play.game.sim
	var told := Story.so_far(sim)
	var jobs := []
	for part: Dictionary in told:
		jobs.append_array(part.pages.filter(func(p: Dictionary) -> bool: return p.has("shows")).map(func(p: Dictionary) -> Dictionary: return p.shows))
		jobs.append_array(part.people.map(_job_of))
	var pictures := _paint(jobs)
	for part: Dictionary in told:
		if list.get_child_count() > 0:
			list.add_child(_gap(14))
		list.add_child(_words(part.question, 20, THREAD, false))
		for page: Dictionary in part.pages:
			list.add_child(_page(page, pictures.pop_front() if page.has("shows") else null))
		for one: Dictionary in part.people:
			list.add_child(_stands(one, pictures.pop_front()))
	_foot("story")
	if _was_at > 0:
		_slides.get_v_scroll_bar().changed.connect(_back_there, CONNECT_ONE_SHOT | CONNECT_DEFERRED)


func _back_there() -> void:
	_slides.scroll_vertical = _was_at
	_was_at = 0


func _page(page: Dictionary, texture: Texture2D) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 14)
	if texture:
		var p := _picture(texture, WIDE)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(p)
	var said := _words(page.says, 18, CREAM, false)
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var scene: String = page.get("scene", "")
	if scene == "" or not SceneView.may_show(scene) or not play.game.scene_view.can_begin(scene):
		row.add_child(said)
		return row
	var both := VBoxContainer.new()
	both.mouse_filter = Control.MOUSE_FILTER_PASS
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.add_theme_constant_override("separation", 6)
	both.add_child(said)
	var b := _answer(_said().again, _watch.bind(scene), 16)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.set_meta("scene", scene)
	both.add_child(b)
	row.add_child(both)
	return row


func _watch(scene: String) -> void:
	_was_at = _slides.scroll_vertical
	var game: Node = play.game
	game.crabs.close_book()
	game.scene_view.begin(scene, func() -> void: game.satchel.open_shelf("story"), true)


## Somebody the part is about. A touch opens their own page in Who's who, which comes back here.
func _stands(one: Dictionary, texture: Texture2D) -> Control:
	var whole := MarginContainer.new()
	whole.mouse_filter = Control.MOUSE_FILTER_PASS
	var b := _answer("", _who_is.bind(one))
	b.set_meta("says", one.name)
	whole.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	whole.add_child(row)
	var p := _picture(texture, SIDE)
	row.add_child(p)
	var both := VBoxContainer.new()
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.add_theme_constant_override("separation", -2)
	both.add_child(_words(one.name, 20, CREAM, false))
	both.add_child(_words(one.stands, 16, Cloth.SOFT, false))
	row.add_child(both)
	for c: Control in [p, both] + both.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return whole


func _who_is(one: Dictionary) -> void:
	for each: Dictionary in Known.all(play.game.sim, play.game.words):
		if each.id == one.id:
			show_one(each)


func _set_out(holder: Node3D, job: Variant) -> void:
	if not job is Dictionary or job.kind != "thing":
		super(holder, job)
		return
	var mesh: ArrayMesh = _thing(job.id)
	var it: Node3D = _look.put_mesh(mesh, holder)
	_fit(it, mesh.get_aabb())


static func _thing(id: String) -> ArrayMesh:
	var m := MeshKit.new()
	match id:
		"cup":
			CupboardModels.cup(m, 0.24)
		"teapot":
			Thumbs.teapot(m)
	return m.mesh()
