class_name PartBuilt
extends RefCounted
## Things built in stages (core/stages.gd). The model file draws them with `static func _ID_up(m: MeshKit, n: int, of: int)`,
## which adds what stage `n` brings to a thing that has `of` of them. Where something stands only for a time, such as a
## scaffold or the roof before there is a floor above, it is left out by going by `of`. Each stage marks its parts with
## part(), as any drawing does, and they go up one after another as the stage is paid for.
##
## A thing with two of its stages is drawn as "ID~2", and what the second one adds to it is "ID~+2". Whole, it is "ID", unless
## the file has a drawing `_ID` of its own: then that is the first stage, as it was before it had any others.

static var many := {}  ## How many stages each has. Filled by Stages.prepare.


static func script_for(id: String) -> Variant:
	var file: Variant = FurnitureModels.script_for(id)
	return file if file != null else BuildModels if BuildModels.has(id) else null


static func has(id: String) -> bool:
	return many.has(id) and script_for(id) != null and script_for(id).has_method("_%s_up" % id)


static func _has_own(id: String) -> bool:
	return script_for(id).has_method("_" + id)


## What to draw for a thing with so many stages.
static func shown(id: String, built: int) -> String:
	if not has(id):
		return id
	return id if built == (1 if _has_own(id) else many[id]) else "%s~%d" % [id, clampi(built, 1, many[id])]


static func drawn(thing: Dictionary) -> String:
	return shown(thing.id, Stages.built(thing))


## Whether this drawing is made here.
static func draws(drawn_as: String) -> bool:
	var id := drawn_as.get_slice("~", 0)
	return has(id) and ("~" in drawn_as or not _has_own(id))


## A part that moves (FurnitureModels.MOVES) on a thing with so many stages. If the file has `static func _ID_up__PART(m, n)`
## it is drawn by that, with `n` stages done, or else by `_ID__PART` as on anything.
static func part(thing_id: String, built_: int, name: String) -> String:
	if has(thing_id) and script_for(thing_id).has_method("_%s_up__%s" % [thing_id, name]):
		return "%s~%d__%s" % [thing_id, clampi(built_, 1, many[thing_id]), name]
	return thing_id + "__" + name


## The same for a drawing: "ID", which is whole or the first stage alone, or "ID~2".
static func part_of(drawn_as: String, name: String) -> String:
	var id := drawn_as.get_slice("~", 0)
	return part(id, drawn_as.get_slice("~", 1).to_int() if "~" in drawn_as else 1 if _has_own(id) else many[id], name) if has(id) else drawn_as + "__" + name


static func drawing(drawn_as: String) -> Callable:
	if "__" in drawn_as:
		var of := drawn_as.get_slice("__", 0)
		var moving := Callable(script_for(of.get_slice("~", 0)), "_%s_up__%s" % [of.get_slice("~", 0), drawn_as.get_slice("__", 1)])
		return func(m: MeshKit) -> void: moving.call(m, of.get_slice("~", 1).to_int())
	var id := drawn_as.get_slice("~", 0)
	var which := drawn_as.get_slice("~", 1) if "~" in drawn_as else str(many[id])
	var up := Callable(script_for(id), "_%s_up" % id)
	if which.begins_with("+"):
		return func(m: MeshKit) -> void:
			m.rng.seed = hash(id) + which.to_int()
			up.call(m, which.to_int(), which.to_int())
	return func(m: MeshKit) -> void:
		for n in range(1, which.to_int() + 1):
			m.first = (n - 1) * 100  # The parts of one stage come after those of the one before.
			m.rng.seed = hash(id) + n  # And look the same whatever is there beside them.
			up.call(m, n, which.to_int())
		m.first = 0


static var _so_far := {}


## What is up already of the next stage, by how much has been put in, as one drawing, or null. The last piece goes on when it
## is finished. It may stand like that for days, so it costs no more to draw than anything else.
static func up_so_far(content: Content, thing: Dictionary) -> Mesh:
	var share := Stages.share(content, thing)
	if share <= 0.0 or not has(thing.id):
		return null
	var adds := "%s~+%d" % [thing.id, Stages.built(thing) + 1]
	var skin := FurnitureModels.dye_of(thing) if Coat.is_one(thing.get("skin")) else ""
	var all := ObjectModels.pieces(adds) if skin == "" else CoatModels.pieces(adds, skin)
	var many_up := clampi(floori(share * all.size() + 0.35), 0, all.size() - 1)
	if many_up == 0:
		return null
	var key := "%s:%d%s" % [adds, many_up, skin]
	if not _so_far.has(key):
		_so_far[key] = ClothesModels.joined(all.slice(0, many_up).map(func(piece: Dictionary) -> Mesh: return piece.mesh))
	return _so_far[key]


## Everything there is to draw, for tools/bake.py.
static func make_all() -> void:
	for id: String in many:
		if has(id):
			for n in range(1, many[id] + 1):
				ObjectModels.get_mesh(shown(id, n))
				ObjectModels.get_mesh("%s~+%d" % [id, n])
				for name: String in FurnitureModels.moves(id):
					ObjectModels.get_mesh(part(id, n, name))
