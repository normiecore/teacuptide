class_name Regulars
extends RefCounted
## The animals with a place of their own, on the beaches and in the garden: the gull on its post, the frogs, the dragon on its
## stone and the rest. Whoever puts them out decides where they are and when they sleep. This moves them, and tells the book.

const IDS := {"gull": "gull", "honeyeater": "honeyeater", "penguin": "little_penguin", "tree_frog": "tree_frog", "pool_frogs": "tree_frog",
	"water_dragon": "water_dragon", "flying_fox": "flying_fox", "hawk_moths": "hawk_moth"}  ## What each is called where it stands, to its page in the book.
const NEAR := 5.5  ## Metres from which one is seen properly.
const TURN := 21.0  ## Seconds from one of its habits to the next.


## The island's people are small and round, and its animals are seen from a way off. So the smallest are drawn larger than
## life, and those as big as a swan as they are.
static func grown(id: String) -> float:
	return clampf(1.0 + (0.9 - float(Animal.code(id).ABOUT.size)) * 1.1, 1.0, 1.7)


static func make(look: Look, id: String, kind := 0) -> Animal:
	var a := Animal.make(look, id, kind)
	a.scale = Vector3.ONE * grown(id)
	a.play("rest")
	if float(a.about.size) < 0.3:  # Too small for a shadow that anyone would miss.
		a.set_meta("no_shadow", true)
		for part: GeometryInstance3D in a.find_children("*", "GeometryInstance3D", true, false):
			part.set_meta("no_shadow", true)
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		a.remove_meta("no_shadow")
	return a


## Two honeyeaters side by side, turned a little towards each other.
static func pair(look: Look) -> Node3D:
	var both := Node3D.new()
	for s: float in [-1.0, 1.0]:
		var bird := make(look, "honeyeater")
		bird.clock = 4.0 + s * 3.0
		both.add_child(bird)
		bird.position.x = s * 0.17
		bird.rotation.y = -s * 0.45
	return both


## Lets one live for a moment. `watcher` is where the player is, in the space that `a` is in.
static func live(a: Animal, dt: float, watcher: Vector3, awake := true, shy_of := 0.0) -> void:
	if a.posing:
		a.step(dt)
		return
	var off := watcher.distance_to(a.position)
	var at := fmod(a.clock, TURN)
	var what := "rest"
	if not awake:
		what = "sleep"
	elif a.glad > 0.0:
		a.glad -= dt
		what = "gentle"
	elif off < 2.4 and off > shy_of and at < 5.0:
		what = "gentle"
	elif at > 11.0 and at < 17.0:
		what = "habit"
	a.play(what)
	a.near = a.transform.affine_inverse() * (watcher + Vector3(0, 1.1, 0)) if off < 7.0 else Vector3.INF
	a.step(dt)


## A moth that is on the wing at night and sits like a piece of bark by day.
static func flutter(a: Animal, dt: float, flying: bool) -> void:
	a.play("fly" if flying else "rest")
	a.step(dt)
