class_name PhotoModels
extends RefCounted
## Pictures as they hang in a frame: the real picture on a pale mount, on one flat sheet. The thing keeps only which one: `card`
## in its look is the uid of one out of the album (core/album.gd), and `photo` the id of a picture or a card of the player's
## own (play/pictures.gd). When there is no such picture on this phone, the frame shows its own painting instead, so nothing
## ever hangs broken.

const TALL := 512  ## Pixels, which is about as large as a frame gets on the screen.
const MOUNT := Color("fbf4e4")
const ROOM := 0.90  ## How much of a frame the picture takes, the rest being mount.
const MOST := 40  ## So many sheets are kept. Those that hang somewhere stay as long as they hang.

static var photo_of := Callable()  ## Takes a card and gives its picture, or null. play/home/show.gd sets it.
static var _there := {}  ## Which cards have a picture, once that has been asked.
static var _photos := {}  ## Read, and not on a sheet yet.
static var _made := {}
static var _turn := {}  ## How often one of the player's own has been changed since the game was opened.
static var _lamps := PackedVector4Array()


## The card a thing shows, or {} if it shows none, or one that has been taken off its page. For one of the player's own
## pictures it is {photo: its id}.
static func card_of(sim: Sim, thing: Dictionary) -> Dictionary:
	var photo: Variant = HomeSet.own(thing, "photo")
	if photo is String and photo != "":
		return {"photo": photo}
	var uid: Variant = HomeSet.own(thing, "card")
	return Album.by_uid(sim, int(uid)) if Mend.is_number(uid) else {}


static func _key(card: Dictionary) -> String:
	return card.photo if card.has("photo") else "%d %d" % [int(card.uid), int(card.t)]


## One of the player's own has been changed, deleted or put back, so it is looked for again.
static func forget(photo: String) -> void:
	_there.erase(photo)
	_photos.erase(photo)
	for key: String in _made.keys():
		if key.begins_with(photo + " "):
			_made.erase(key)
	_turn[photo] = int(_turn.get(photo, 0)) + 1


## Whether the picture of a card is there. Read once: a frame asks this whenever the home is looked over.
static func has(card: Dictionary) -> bool:
	if not _there.has(_key(card)):
		keep(card, photo_of.call(card) if photo_of.is_valid() else null)
	return _there[_key(card)]


## This is the picture of a card, or there is none for now.
static func keep(card: Dictionary, picture: Texture2D) -> void:
	var image: Image = picture.get_image() if picture else null
	_there[_key(card)] = image != null
	if image == null:
		return
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGB8)
	image.resize(roundi(TALL * float(image.get_width()) / image.get_height()), TALL, Image.INTERPOLATE_LANCZOS)
	_photos[_key(card)] = image


## Changes when a frame has to be drawn again.
static func state(thing: Dictionary, sim: Sim) -> String:
	var card := card_of(sim, thing)
	return " photo %s %d" % [_key(card), _turn.get(_key(card), 0)] if not card.is_empty() and has(card) else ""


## Facing +z about its middle, or null if there is nothing to show.
static func mesh(sim: Sim, thing: Dictionary, room: Vector2) -> ArrayMesh:
	var card := card_of(sim, thing)
	if card.is_empty() or not has(card):
		return null
	var key := "%s %.2f" % [_key(card), room.x]
	if not _made.has(key):
		if not _photos.has(_key(card)):  # It was let go after the last time.
			keep(card, photo_of.call(card) if photo_of.is_valid() else null)
			if not has(card):
				return null
		if _made.size() >= MOST:
			_made.clear()
		_made[key] = _sheet(mounted(_photos[_key(card)], Vector2i(roundi(TALL * room.x / room.y), TALL), ROOM, true), room)
		_photos.erase(_key(card))
	return _made[key]


## A picture in the middle of a mount, whole, with a fine line round it.
static func mounted(picture: Image, size: Vector2i, room := ROOM, deep := false) -> Image:
	var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	out.fill(MOUNT)
	var by := minf(size.x * room / picture.get_width(), size.y * room / picture.get_height())
	var small := picture.duplicate() as Image
	small.convert(Image.FORMAT_RGB8)
	small.resize(roundi(picture.get_width() * by), roundi(picture.get_height() * by), Image.INTERPOLATE_LANCZOS)
	if deep:  # It was lit by the sun once already, and hanging in the sun it would come out pale.
		small.adjust_bcs(0.80, 1.10, 1.0)
	var at := (size - small.get_size()) / 2
	var rim := maxi(1, size.y / 170)
	out.fill_rect(Rect2i(at, small.get_size()).grow(rim), Color("c9b48c"))
	out.blit_rect(small, Rect2i(Vector2i.ZERO, small.get_size()), at)
	return out


static func _sheet(image: Image, room: Vector2) -> ArrayMesh:
	image.generate_mipmaps()
	var half := room * 0.5
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	a[Mesh.ARRAY_COLOR] = PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/plate.gdshader")
	paint.set_shader_parameter("picture", ImageTexture.create_from_image(image))
	paint.set_shader_parameter("brush", load("res://look/tex/glaze.png"))
	paint.set_shader_parameter("matt", 1.0)
	if not _lamps.is_empty():
		paint.set_shader_parameter("lamps", _lamps)
	out.set_meta("paint", paint)
	return out


## The lamps that light everything else light these as well.
static func light_up(lamps: PackedVector4Array) -> void:
	_lamps = lamps
	for each: ArrayMesh in _made.values():
		(each.get_meta("paint") as ShaderMaterial).set_shader_parameter("lamps", lamps)
