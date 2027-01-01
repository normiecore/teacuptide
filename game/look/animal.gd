class_name Animal
extends Figure
## An animal: a Figure that knows what it is doing. How each kind looks and moves is in look/models/animals/<id>.gd, which has
##   const KINDS   the colourings it comes in, commonest first: {"id", "name", and its colours}
##   const ABOUT   how big it is and how it gets about
##   static func build(a: Animal, kind: int)              draws it
##   static func act(a: Animal, what: String, t: float)   poses it, `t` seconds into doing `what`
## Somebody with a name has a file too, such as animals/monty.gd, and is made in the same way: Animal.make(look, "monty"). It
## may draw on a kind's file, and lists those in const FROM := ["bowerbird"], so that it is stored again when they change.
## ABOUT.acts are the things only this one does. See can().
## act() only says where the joints are at that moment. Going from one thing to the next is blended here, so it never jumps.

const FOLDER := "res://look/models/animals/"
const BLEND := 0.32  ## Seconds from one pose to the next.
const MOST_WITH_FACE := 24  ## Joints in one with a face. The others have Figure.MOST.

const UNSEEN := 0.2  ## Seconds between two poses of one that is not in the picture.
const CALM := 0.08  ## The same for one that only stands there.

static var _eye: Camera3D
static var _looked := -1
static var _sides: Array[Plane] = []
var _owed := 0.0  ## Time since its last pose.
var id := ""
var kind := 0
var about := {}
var doing := "rest"
var since := 0.0  ## Seconds it has been doing it.
var clock := 0.0  ## Its own time, so that two of a kind are never in step.
var way := 0.0  ## Metres gone, so that feet keep up with the ground.
var pace := 0.0  ## Metres a second just now.
var climb := 0.0  ## Metres a second upwards, for wings.
var near := Vector3.INF  ## What it is looking at, in its own space, or INF for nothing.
var holds_out := 0.0  ## One paw held out to the side, as if somebody had hold of it. Only a quokka does.
var gaze := Vector3.INF  ## A point in the world that it looks at whatever else is near, while it talks to whoever holds the phone.
var neck := 2.0  ## How far its head turns at most, in radians. Less for somebody close beside another: the eyes do the rest.
var lids := 0.0  ## How far they are down, 0 to 1. For act() to set, for those with a face.
var shut := false  ## Eyes closed. Set by act() while it sleeps.
var young := 0.0  ## 1 is very small: a large head on a small body, and ears to grow into.
var glad := 0.0  ## Seconds it will go on making something of somebody it knows. See Regulars.live().
var mood := ""  ## One of Face.MOODS, for those with a face. "" is its usual self. It may be left on.
var nature := ""  ## One of Face.NATURES: what this one is like, whatever its mood. "" is neither one thing nor another.
var talking := 0.0  ## Seconds it will go on saying something.
var raised := Vector2.ZERO  ## How high the left and right claws are held, 0 to 1, for small crabs who copy a big one.
var posing := false  ## Its picture is being taken, so it goes on with what it is doing (play/album.gd).
var table: AtTable = null  ## Set while it is at a table with a cup. See sit_at_table().
var paint: Material  ## What things of its own are drawn with.
var ease_ := 0.0  ## 0 is wary and 1 is quite at home with whoever is watching.
var _code: GDScript
var _part_way := 1.0
var _blink := 2.0
var _shown := {}
var _face := PackedFloat32Array()  ## Where the face has got to, in the order of Face.PARTS. Empty for those without one.
var _look := Vector2.ZERO  ## Where the eyes look, across and up.
var _to_turn := PackedVector3Array()  ## Where act() wants the joints.
var _to_shift := PackedVector3Array()
var _to_size := PackedVector3Array()
var _at_turn := PackedVector3Array()  ## Where they are.
var _at_shift := PackedVector3Array()
var _at_size := PackedVector3Array()
var _from_turn := PackedVector3Array()  ## Where the last change of pose began.
var _from_shift := PackedVector3Array()
var _from_size := PackedVector3Array()
static var _codes := {}


static func code(id_: String) -> GDScript:
	if not _codes.has(id_):
		var path := FOLDER + id_ + ".gd"
		_codes[id_] = load(path) if ResourceLoader.exists(path) else null
	return _codes[id_]


## Whether code() answers at once. The first time, it reads a file, which takes a good part of a frame.
static func is_read(id_: String) -> bool:
	return _codes.has(id_)


## Whether there is such an animal, without reading it.
static func exists(id_: String) -> bool:
	return _codes.get(id_) != null or ResourceLoader.exists(FOLDER + id_ + ".gd")


static func kinds(id_: String) -> Array:
	return code(id_).KINDS


## `fresh` draws it anew instead of taking the stored one.
static func make(look: Look, id_: String, kind_ := 0, fresh := false) -> Animal:
	var a := Animal.new(hash(id_) % 1000)
	a.id = id_
	a._code = code(id_)
	a.kind = clampi(kind_, 0, a._code.KINDS.size() - 1)
	a.about = a._code.ABOUT
	a.paint = look.paint
	a.name = id_
	var reach: float = a.about.get("reach", 0.5)
	var stored := {} if fresh else Skins.of(id_)
	if a.kind < stored.get("kinds", []).size():
		for each: Array in stored.shapes[stored.kinds[a.kind].shape].joints:
			if each[0] != "all":
				a.joint_at(each[0], each[1], each[2])
		a.material_override = look.folk
		a.put_on(Skins.mesh(id_, a.kind), reach)
	else:
		var clay: Figure.Clay = a.kit
		clay.coat = a.about.get("coat", "")
		clay.bare = 0.045 * float(a.about.get("size", 0.5))
		a.fine = clampi(roundi(0.45 / float(a.about.get("size", 0.5))), 1, 5)
		a._code.build(a, a.kind)
		a.done(look, reach)
	a.clock = randf() * 50.0
	a._blink = randf_range(1.0, 4.0)
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if a.about.get("shadow", false) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if a.about.get("shadow", false):
		a.lighten_shadow()
	else:
		a.set_meta("no_shadow", true)  # Or Shore.set_far would give it one.
	for list: PackedVector3Array in [a._to_turn, a._to_shift, a._to_size, a._at_turn, a._at_shift, a._at_size, a._from_turn, a._from_shift, a._from_size]:
		list.resize(a._parent.size())
	if a.names.has("lid_l"):
		a._face = Face.aims("", a.about.get("face", {}))
	a._from_size.fill(Vector3.ONE)
	a._at_size.fill(Vector3.ONE)
	a.step(0.0)
	return a


## Its shadow is thrown by its simplest copy: see Look.lighten_shadow().
func lighten_shadow() -> void:
	if _shade or kind >= Skins.of(id).get("kinds", []).size():
		return
	Skins.mesh(id, kind).set_meta("rough", Skins.shade(id, kind))
	super()
	_shade.custom_aabb = custom_aabb


## Starts something else. Asking for what it is already doing changes nothing, unless `again`.
func play(what: String, again := false) -> void:
	if what == doing and not again:
		return
	_begin_change()
	doing = what
	since = 0.0


## The next pose is blended in from the one it has now.
func _begin_change() -> void:
	for i in _at_turn.size():
		_from_turn[i] = _at_turn[i]
		_from_shift[i] = _at_shift[i]
		_from_size[i] = _at_size[i]
	_part_way = 0.0


## At a table with a cup of its own, or up from it again. Whoever brings it there puts it on the chair: see AtTable.
func sit_at_table(on: bool) -> void:
	if on == (table != null):
		return
	_begin_change()
	if on:
		table = AtTable.new(self)
	else:
		table.leave()
		table = null


## A quiet drink from the cup. It ends as it began, and nothing happens with less movement on.
func sip() -> void:
	if table:
		table.sip()


## Gives it a nature that goes with a number that stays the same, such as who it is at home.
func be_somebody(uid: int) -> void:
	nature = Face.nature_for("%s %d" % [id, uid])


## Whether it knows how to do this. Every one can rest, go, sleep and be wary.
func can(what: String) -> bool:
	return what in ["rest", "go", "sleep", "wary"] or what in about.get("acts", [])


## Whether it is still on its way from one pose to the next.
func is_changing() -> bool:
	return _part_way < 1.0


## Only breathing and looking about, with nobody close by. Those are slow, so a dozen poses a second are plenty.
func _is_calm() -> bool:
	return (doing in ["rest", "sleep"] or table) and not (table and table.is_sipping()) and raised == Vector2.ZERO and not is_changing() and talking <= 0.0 and glad <= 0.0 and mood == "" and (near == Vector3.INF or near.length() * scale.x > 3.0)


## Whether any of it, or the shadow beside it, may be in the picture. The sides of the picture are worked out once a frame.
func _is_in_view() -> bool:
	if not is_inside_tree():
		return true  # Being made, or posed for a picture of its own.
	if not is_visible_in_tree():
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return true
	if camera != _eye or Engine.get_process_frames() != _looked:
		_eye = camera
		_looked = Engine.get_process_frames()
		_sides = camera.get_frustum()
	var at := global_position
	var wide := 1.0 + 2.0 * float(about.get("size", 0.5)) * scale.x
	for side in _sides:
		if side.distance_to(at) > wide:
			return false
	return true


## Call every frame that it can be seen. `gone` is how far it has moved since the last one. Out of the picture it only
## strikes a new pose now and then, because with a whole island of animals that is most of what a phone has to work out.
func step(dt: float, gone := 0.0) -> void:
	since += dt
	clock += dt * float(Face.NATURES.get(nature, {}).get("tempo", 1.0))
	way += gone
	if dt > 0.0:
		pace = lerpf(pace, gone / dt, 1.0 - exp(-dt * 8.0))
		_owed += dt
		if _owed < (UNSEEN if not _is_in_view() else CALM if gone <= 0.0 and _is_calm() else 0.0):
			return
		dt = _owed
	_owed = 0.0
	if gaze != Vector3.INF:
		near = global_transform.affine_inverse() * gaze
	_part_way = minf(1.0, _part_way + dt / BLEND)
	shut = false
	lids = 0.0
	_to_turn.fill(Vector3.ZERO)
	_to_shift.fill(Vector3.ZERO)
	_to_size.fill(Vector3.ONE)
	_shown.clear()
	_code.act(self, table.base if table else doing, since)
	if table:
		table.pose(dt)
	for part: String in about.get("hidden", []):
		swell(part, Vector3.ONE * float(_shown.get(part, 0.001)))
	if names.has("eyes") or not _face.is_empty():
		_blink -= dt
		if _blink < 0.0:
			_blink = 4.4 + 2.0 * chance(clock)  # Not from the shared dice: how often one is drawn would change what everybody else does.
		if shut or _blink < 0.13:
			swell("eyes", Vector3(1.0, 0.10, 1.0))
	if young > 0.0:
		swell("head", Vector3.ONE * (1.0 + 0.24 * young))
		for ear: String in ["ear_l", "ear_r"]:
			swell(ear, Vector3.ONE * (1.0 + 0.16 * young))
	if not _face.is_empty():
		_feel(dt)
	var k := smoothstep(0.0, 1.0, _part_way)
	for i in _to_turn.size():
		_at_turn[i] = _to_turn[i] if k >= 1.0 else _from_turn[i].lerp(_to_turn[i], k)
		_at_shift[i] = _to_shift[i] if k >= 1.0 else _from_shift[i].lerp(_to_shift[i], k)
		_at_size[i] = _to_size[i] if k >= 1.0 else _from_size[i].lerp(_to_size[i], k)
		turn(i, _at_turn[i])
		shift(i, _at_shift[i])
		stretch(i, _at_size[i])
	if not _face.is_empty():
		_look_out(dt)
	show_pose()
	if table:
		table.carry()


## One with a face has more joints than Figure allows for.
func put_on(ready: Mesh, reach := 0.5) -> void:
	assert(_parent.size() <= (Figure.MOST if not names.has("lid_l") else MOST_WITH_FACE))
	mesh = ready
	custom_aabb = mesh.get_aabb().grow(reach) if mesh.get_surface_count() > 0 else AABB()
	if _shade:
		_shade.mesh = Look.shade_mesh(mesh)
		_shade.custom_aabb = custom_aabb
		_bend_shade()
	RenderingServer.skeleton_allocate_data(_bones, _parent.size())
	if is_inside_tree():
		RenderingServer.instance_attach_skeleton(get_instance(), _bones)
	_stirred = true
	show_pose()


# --- The face, for those who have one: see Face -------------------------------------------------------------------


func _feel(dt: float) -> void:
	talking = maxf(0.0, talking - dt)
	var to := Face.aims("glad" if glad > 0.0 else mood if mood != "" else Face.DOING.get(doing, ""), about.get("face", {}), Face.NATURES.get(nature, {}))
	var ease_to := 1.0 - exp(-dt * 6.0)
	for i in to.size():
		_face[i] = lerpf(_face[i], to[i], ease_to)
	# Words come in bursts, no two alike.
	var say := 0.0
	if talking > 0.0:
		say = absf(sin(clock * 11.0)) * (0.55 + 0.45 * chance(floorf(clock * 3.4))) * smoothstep(0.0, 0.15, talking)
	if talking > 0.0 or mood != "":  # Whoever it is with has all of its attention, whatever it was doing.
		watch("head", 0.55 * clampf(_face[Face.LOOK], 0.0, 1.0))
	Face.hold(self, _face, say if not shut else 0.0)


## The eyes go first and the head follows. With nobody to look at they look ahead, and now and then somewhere else.
func _look_out(dt: float) -> void:
	var beat := floorf(clock * 0.7)
	var to := Vector2(chance(beat), 0.5 * chance(beat + 0.5)) * 0.3
	if near != Vector3.INF:
		var i: int = names.head
		var on := Transform3D.IDENTITY
		var up := i
		while up >= 0:
			on = bent(up) * on
			up = _parent[up]
		var way := on.affine_inverse() * near - _hinge[names.low]
		var at := Vector2(atan2(way.x, way.z), atan2(way.y, Vector2(way.x, way.z).length()))
		if absf(at.x) < 1.3:
			to = to.lerp(at.clamp(Vector2(-0.8, -Face.REACH.y), Vector2(0.8, Face.REACH.y)), clampf(_face[Face.LOOK], 0.0, 1.0))
	_look = _look.lerp(to, 1.0 - exp(-dt * 14.0))
	Face.pose(self, _face, _look, 1.0 if shut else maxf(lids, smoothstep(0.0, 0.05, 0.16 - _blink)))


# --- For act(): where the joints are at this moment. Whatever is not mentioned is at rest, and joints that a creature
# does not have are passed over. Turns add up, so a glance can go on top of a nod. ----------------------------------


## Turns a joint: x nods it down, y turns it towards +x, z leans it towards -x.
func tilt(called: String, by: Vector3) -> void:
	if names.has(called):
		_to_turn[names[called]] += by


func slide(called: String, by: Vector3) -> void:
	if names.has(called):
		_to_shift[names[called]] += by


func swell(called: String, by: Vector3) -> void:
	if names.has(called):
		_to_size[names[called]] *= by


## Something that is only there at times, such as a leaf it eats, on a joint of its own listed in ABOUT.hidden. It is out of
## sight unless act() calls this.
func show_part(called: String, k := 1.0) -> void:
	_shown[called] = maxf(k, 0.001)


## The same turn shared out over a row of joints made by bend().
func curl(row: String, by: Vector3) -> void:
	var n := 0
	while names.has("%s_%d" % [row, n + 1]):
		n += 1
	for i in n:
		_to_turn[names["%s_%d" % [row, i + 1]]] += by / n


## A wave that runs down a row of joints: tails, necks, fish.
func ripple(row: String, much: float, rate: float, lag := 0.9, up := false, grow := 0.35) -> void:
	var i := 1
	while names.has("%s_%d" % [row, i]):
		var a := much * (1.0 + grow * (i - 1)) * sin(clock * TAU * rate - i * lag)
		_to_turn[names["%s_%d" % [row, i]]] += Vector3(a, 0, 0) if up else Vector3(0, a, 0)
		i += 1


## Slow breathing: the part fills out a little.
func breathe(called := "body", much := 0.018, rate := 0.35) -> void:
	var k := much * sin(clock * TAU * rate)
	swell(called, Vector3(1.0 + k, 1.0 + k, 1.0 + k * 0.4))


## Looks one way, waits, then another, as real animals do, instead of swinging to and fro.
func glance(called := "head", much := 0.7, every := 2.6, nod := 0.12) -> void:
	var beat := clock / every
	var n := floorf(beat)
	var to := Vector2(chance(n), chance(n + 0.5)).lerp(Vector2(chance(n + 1.0), chance(n + 1.5)), smoothstep(0.0, 0.14, beat - n))
	tilt(called, Vector3(to.y * nod, to.x * much, 0))


## A steady number from -1 to 1 for any place on a line. The same place always gives the same number.
func chance(n: float) -> float:
	var x := sin(n * 91.7 + float(kind) * 3.1 + hash(id) % 97) * 43758.5453
	return (x - floorf(x)) * 2.0 - 1.0


## Turns the head towards whatever it is looking at, as far as a neck goes. `much` is 0 to 1.
func watch(called := "head", much := 1.0, most := 1.1) -> void:
	if near == Vector3.INF or not names.has(called):
		return
	var to := near - _hinge[names[called]]
	var yaw := clampf(atan2(to.x, to.z), -minf(most, neck), minf(most, neck))
	var pitch := clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.6)
	var i: int = names[called]
	_to_turn[i] = _to_turn[i].lerp(Vector3(pitch, yaw, _to_turn[i].z), much)


const FOUR := {"leg_bl": 0.0, "leg_fl": 0.25, "leg_br": 0.5, "leg_fr": 0.75}  ## A walk: one side after the other.
const TROT := {"leg_bl": 0.0, "leg_fr": 0.0, "leg_br": 0.5, "leg_fl": 0.5}  ## Corner to corner, as lizards and quick feet do.
const TWO := {"leg_l": 0.0, "leg_r": 0.5}


## Legs that swing in turn as the ground goes by. `order` is each leg's share of a stride, such as FOUR. `lift` raises the
## foot as it comes forward. With a joint called shin_<leg> the knee bends too.
func legs(order: Dictionary, stride: float, swing: float, lift := 0.03) -> void:
	var much := clampf(pace * 2.5, 0.0, 1.0)
	for leg: String in order:
		var k := fposmod(way / stride + float(order[leg]), 1.0)
		var on_ground := k < 0.6
		var angle: float = lerpf(swing, -swing, k / 0.6) if on_ground else lerpf(-swing, swing, smoothstep(0.0, 1.0, (k - 0.6) / 0.4))
		var up := 0.0 if on_ground else sin((k - 0.6) / 0.4 * PI)
		tilt(leg, Vector3(-angle * much, 0, 0))
		slide(leg, Vector3(0, up * lift * much, 0))
		tilt("shin_" + leg, Vector3(up * 0.9 * much, 0, 0))


## Spread wings beating: joints wing_l and wing_r, and tip_l and tip_r if the wing bends. `rate` is beats a second, `high`
## and `low` how far they go up and down, and `glide` 1 holds them still. Folded wings are hidden meanwhile.
func flap(rate: float, high := 0.9, low := 0.55, glide := 0.0) -> void:
	open_wings(1.0)
	var t := clock * rate * TAU
	var a := lerpf(lerpf(-low, high, sin(t) * 0.5 + 0.5), 0.10, glide)
	var b := lerpf(sin(t - 1.1) * 0.55, 0.06, glide)
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		tilt("wing_" + side, Vector3(0, 0, s * a))
		tilt("tip_" + side, Vector3(0, 0, s * b))
	slide("body", Vector3(0, -0.05 * sin(t) * (1.0 - glide) * float(about.get("size", 0.4)), 0))


## 0 is folded and 1 is open. The two are separate drawings, on joints wing_l and wing_r and on "folded" (or folded_l and
## folded_r), and the one that isn't in use shrinks to nothing. Call it, or flap(), in every act of anything with wings.
func open_wings(k: float) -> void:
	for part: String in ["wing_l", "wing_r"]:
		swell(part, Vector3.ONE * maxf(k, 0.001))
	for part: String in ["folded", "folded_l", "folded_r"]:
		swell(part, Vector3.ONE * maxf(1.0 - k, 0.001))


# --- What most kinds do. A kind's own act() deals with what is its own and hands the rest to usual(). ------------------


## Rest, go, run, fly, swim, climb, sleep and wary, by ABOUT.gait:
##   walk trot crawl   four legs: leg_fl leg_fr leg_bl leg_br. A crawler also winds its tail and body from side to side.
##   strut waddle      two legs, leg_l and leg_r, one after the other. ABOUT.bob makes the head jerk along as a hen's does.
##   hop skip          both feet together: a wallaby's bound (ABOUT.leap high), or a small bird's hops.
##   swim              a row of joints called spine_1, spine_2... from the head back. ABOUT.wave, ABOUT.beat, ABOUT.up_down.
## Wings beat by ABOUT.flap: {rate, high, low, glide}, where glide is the share of the time that they are held still.
func usual(what: String, t: float) -> void:
	var gait: String = about.get("gait", "walk")
	var stride: float = about.get("stride", float(about.size) * 0.8)
	if what != "fly":
		open_wings(0.0)
	match what:
		"go", "run":
			var hard := 1.35 if what == "run" else 1.0
			var k := fposmod(way / stride, 1.0)
			match gait:
				"walk", "trot", "crawl":
					legs(FOUR if gait == "walk" else TROT, stride, 0.42 * hard, stride * 0.10)
					var side := sin(k * TAU)
					tilt("body", Vector3(0, 0.05 * side, 0.03 * side) * (2.4 if gait == "crawl" else 1.0))
					tilt("head", Vector3(0.05 * sin(k * TAU * 2.0), -0.05 * side * (2.4 if gait == "crawl" else 1.0), 0))
					if gait == "crawl":
						ripple("tail", 0.22, 0.0)
						for i in range(1, 5):
							tilt("tail_%d" % i, Vector3(0, 0.20 * sin(k * TAU - i * 0.9), 0))
				"strut", "waddle":
					legs(TWO, stride, 0.52 * hard, stride * 0.10)
					var side := sin(k * TAU)
					tilt("all", Vector3(0, 0, 0.13 * side if gait == "waddle" else 0.02 * side))
					slide("all", Vector3(0, absf(side) * stride * 0.03, 0))
					var bob: float = about.get("bob", 0.0)
					if bob > 0.0:  # The head stays where it is while the body goes by, then catches up.
						var b := fposmod(way / stride * 2.0, 1.0)
						slide("head", Vector3(0, 0, bob * (0.5 - b if b < 0.72 else lerpf(-0.22, 0.5, (b - 0.72) / 0.28))))
				"hop", "skip":
					var up := arc(clampf(k / 0.72, 0.0, 1.0))
					slide("all", Vector3(0, float(about.get("leap", 0.10 if gait == "hop" else 0.045)) * hard * up, 0))
					tilt("body", Vector3(0.08 - 0.22 * sin(k * TAU), 0, 0))
					tilt("head", Vector3(-0.06 + 0.16 * sin(k * TAU), 0, 0))
					for leg: String in ["leg_l", "leg_r"]:
						tilt(leg, Vector3(0.6 * up, 0, 0))
					curl("tail", Vector3(-0.7 * up, 0, 0))
				"swim":
					usual("swim", t)
		"fly":
			var f: Dictionary = about.get("flap", {})
			var beat := fposmod(clock * float(f.get("rhythm", 0.35)) + float(hash(id) % 7) * 0.1, 1.0)
			var share: float = f.get("glide", 0.4)
			flap(f.get("rate", 3.0), f.get("high", 0.8), f.get("low", 0.5), during(beat, 0.0, share, 0.06) if share > 0.0 else 0.0)
			for leg: String in ["leg_l", "leg_r"]:
				tilt(leg, Vector3(1.25, 0, 0))  # Feet tucked back.
			tilt("body", Vector3(clampf(-climb * 0.35, -0.5, 0.4), 0, 0))
		"swim":
			ripple("spine", about.get("wave", 0.13), float(about.get("beat", 0.9)) * (0.6 + 0.4 * clampf(pace / maxf(float(about.get("speed", 0.5)), 0.01), 0.0, 1.5)), 0.85, about.get("up_down", false))
			for fin: String in ["fin_l", "fin_r"]:
				tilt(fin, Vector3(0, 0, (0.16 + 0.14 * sin(clock * 2.6)) * (1.0 if fin.ends_with("r") else -1.0)))
		"sleep":
			shut = true
			breathe("body", 0.03, 0.22)
			if about.get("tucks", false):  # A bird asleep, with its beak along its back.
				tilt("head", Vector3(0.15, 2.5, 0))
				slide("head", Vector3(0, -0.06, -0.05) * float(about.size))
			else:
				tilt("head", Vector3(0.45, 0, 0.10))
		"wary":  # Very still, and looking straight at you.
			tilt("head", Vector3(-0.10, 0, 0))
			watch("head", 0.9)
		_:
			if gait == "swim":
				usual("swim", t)
				return
			breathe()
			glance("head", 0.65, 2.5)
			watch("head", 0.6 * ease_)


## Up and over: 0 at the start and end of a hop, 1 at the top.
static func arc(k: float) -> float:
	return 4.0 * k * (1.0 - k)


## 0 before `from`, 1 between the two in the middle, 0 after `to`, with `soft` seconds in and out.
static func during(t: float, from: float, to: float, soft := 0.35) -> float:
	return smoothstep(from, from + soft, t) * smoothstep(to, to - soft, t)
