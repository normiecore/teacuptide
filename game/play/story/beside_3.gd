extends StoryPart
## What only Norris's and Ines's stories need in code (data/story/beside_3.json): a queue of two, a scarf begun for the player, a flag that
## won't stay up, a hand of cards, and a book with no index. Where Norris is meanwhile: core/norris_way.gd.

const LOOKS_ON := 3.2  ## Seconds that he leaves the flag up before he can't any more.
const BEGUN := 5  ## Rows that are on the needles already.
const LOWERED := ["It came down. They do that. It's the damp.", "I don't think it suits the post."]
const LEFT_UP := ["~ Norris holds the rope for you.", "Well. It may not stop. It's never stopped."]
const SNORE := "ines:snore"
const PAGES := ["'Who's had my flour out?'", "'One, two. And you. Good.'", "'I commute.' That's the whole of page ninety."]

var _flag_for := 0.0
var _busy := false
var _ice_for := 0.0


func step(dt: float) -> void:
	_see_to_the_flag(dt)
	_is_that_a_cake(dt)
	_say_at_home()


func did(job: String) -> void:
	var sim: Sim = game.sim
	var now: float = game.clock.now()
	match job:
		"n3_wool":
			begin_scarf(sim, now)
		"n3_scarf":
			Named.do(sim, "norris", "pile", now)
			if not is_quiet(wool(sim)):
				Named.do(sim, "norris", "bright", now)
			if game.pastimes.named("knitting"):
				game.pastimes.named("knitting")._put_on()  # It may have been the one the crab had on.
		"n3_thursday":
			hand_on(sim)
		"n3_door_nell", "n3_chair":
			_has_told(sim, now)
	if job in ["n3_put_blanket", "n3_put_cake", "n3_table", "n3_cut", "n3_door_hetty", "n3_door_you", "n3_scarf"]:
		Whereabouts.ask_again = true


## It counts before the scene, so that whoever skips it has the same home.
func _has_told(sim: Sim, now: float) -> void:
	for c: Dictionary in Named.chapters("norris"):
		if c.id == "told" and not Named.is_told(sim, "norris", "told"):
			Named.tell(sim, "norris", now, "", c)
	game.save()


# --- The scarf ----------------------------------------------------------------------------------------------------------


## Nell's first rows, on the needles at home. Whoever has a scarf done already needs none of them.
static func begin_scarf(sim: Sim, now: float) -> void:
	Unfold.met_alone(sim, "knitting", now)
	var k := Knitted.part(sim)
	Knitted.ensure(k)
	if StoryJobs.short(sim, StoryJobs.by_id("n3_scarf")).is_empty() or not Scarves.begin_new(k, Scarves.FIRST):
		return
	k.runs = [[Knitted.NATURAL, BEGUN]]
	sim.dirty = true


## The wool there was most of in the one he was given, as its dye.
static func wool(sim: Sim) -> String:
	var look: Variant = StoryJobs.of(sim, "n3_scarf").get("look")
	return Knitted.dye_of(str(look.get("wool", Knitted.NATURAL))) if look is Dictionary else Knitted.NATURAL


static func is_quiet(dye: String) -> bool:
	return Wardrobe.likes_dye(dye, "named:norris", "")


## He takes it over to her. If she has something on already, she gets this one as well, and that one is back in the basket.
static func hand_on(sim: Sim) -> void:
	if StoryJobs.of(sim, "n3_scarf").is_empty():  # An older home, where nobody knitted him one.
		return
	var item := Wardrobe._add(sim, "scarf", 0.0)
	item.dye = wool(sim)
	Wardrobe.lend_to(sim, int(item.uid), "named:ingrid")


# --- A queue of two -----------------------------------------------------------------------------------------------------


func queue() -> void:
	var node: Node3D = game.story_play.node_of("norris")
	if node == null or game.shore == null:
		return
	var behind: Vector3 = node.global_position - node.global_basis.z.normalized() * 1.1
	var at: Vector3 = game.shore.to_local(behind)
	await _walk(Shore.tile_under(at.x, at.z))
	if is_instance_valid(node):
		game.person.look_at_point(node.global_position + Vector3(0, 0.3, 0), 2.0)
	await _pause(1.6)


## Goes as near as there is a way, and no longer than a few seconds.
func _walk(tile: Vector2i) -> void:
	var left := 4.0
	game.walker.go([tile] as Array[Vector2i], not game.shore.can_walk(tile))
	await get_tree().process_frame
	while game.walker.is_walking() and left > 0.0:
		left -= get_process_delta_time()
		await get_tree().process_frame


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# --- The wrong sort of flag ---------------------------------------------------------------------------------------------


## Once the presents are in one pile he can't have the ice come. Twice he takes the flag down when he thinks nobody will mind, and
## the third time he leaves it. He is the one who touches it, so he has to be there first.
func _see_to_the_flag(dt: float) -> void:
	var sim: Sim = game.sim
	if _busy or game.shore == null or not NorrisWay.is_at_flag(sim) or not Berg.calls(sim) or game.hud.is_open() or game.close.is_on():
		_flag_for = 0.0
		return
	var caves := _caves()
	var spots: NeighbourSpots = game.whereabouts.spots.get(NorrisWay.CAVES)
	if caves == null or not is_instance_valid(spots) or not spots.has("norris"):
		return
	_flag_for += dt
	var one: NeighbourSpots.One = spots.ones.norris
	if _flag_for < LOOKS_ON or one.is_busy() or not one.node.visible:
		return
	_flag_for = 0.0
	if Named.did(sim, "norris", "lowered") < NorrisWay.LOWERS:
		_takes_it_down(one)
	else:
		Named.do(sim, "norris", "flag", game.clock.now())
		Whereabouts.ask_again = true
		game.save()
		game.story_play.say_all([LEFT_UP[0], "norris: " + LEFT_UP[1]])


func _takes_it_down(one: NeighbourSpots.One) -> void:
	var sim: Sim = game.sim
	_busy = true
	one.node.rotation.y = lerp_angle(one.node.rotation.y, -1.2, 0.6)
	one.act = "check"
	await _pause(0.9)
	_busy = false
	if game.sim != sim or not Berg.calls(sim) or not NorrisWay.is_at_flag(sim):
		return
	var times := Named.did(sim, "norris", "lowered")
	Berg.ask(sim, false)
	Named.do(sim, "norris", "lowered", game.clock.now())
	game.sound.effect("wood", 0.9, 0.7)
	game.save()
	game.story_play.say_all(["norris: " + LOWERED[mini(times, LOWERED.size() - 1)]])


func _caves() -> Shore:
	for area: Shore in game.shore.parts() if game.shore else []:
		if area.place == NorrisWay.CAVES:
			return area
	return null


# --- On the ice ---------------------------------------------------------------------------------------------------------


## Whoever climbs up with the cake needn't touch anybody: she has seen it.
func _is_that_a_cake(dt: float) -> void:
	var sim: Sim = game.sim
	if game.shore == null or not sim.on_ice or game.hud.is_open() or game.close.is_on() or game.story_play._busy or Named.is_told(sim, "norris", "ice"):
		_ice_for = 0.0
		return
	_ice_for += dt
	if _ice_for < 0.8:
		return
	_ice_for = 0.0
	var node: Node3D = game.neighbours.node_of("norris")
	if node and Named.ready(sim, "norris", game.clock.now()).get("id", "") == "ice":
		game.neighbours.talk("norris", node)


## The player sits down on the ice beside the two of them for as long as a hand of cards takes.
func cards() -> void:
	var berg: Iceberg = game.chill.berg()
	if berg == null:
		return
	await _walk(Iceberg.BESIDE_INGRID)
	if game.chill.berg() == null or game.walker.tile != Iceberg.BESIDE_INGRID:
		return
	game.walker.take_seat(Transform3D(Basis(Vector3.UP, 2.8), Iceberg.at(Iceberg.BESIDE_INGRID) + Vector3(0, -0.26, 0)), "floor")
	for i in 4:
		await _pause(0.7)
		game.sound.effect("cloth", 1.5 + 0.1 * (i % 2), 0.4)


# --- Volume nine --------------------------------------------------------------------------------------------------------


## Three pages that aren't the one. Each is somebody.
func pages() -> void:
	var play: StoryPlay = game.story_play
	for line: String in PAGES:
		var node := play.node_of("ines")  # Each time: who is there may be drawn anew between two pages.
		if node == null or not is_instance_valid(node):
			return
		game.sound.effect("paper" if game.sound.has("paper") else "cloth", 1.2, 0.6)
		await play.tells("ines", node, [line])
		await play.chooses("That isn't it.", ["Turn the page"])


## Nipper wasn't there, and hears of it at home.
func _say_at_home() -> void:
	var sim: Sim = game.sim
	if game.mode != game.Mode.HOME or game.hud.is_open() or sim.seen(SNORE) or Named.did(sim, "ines", "pages") == 0 or not Favours.is_told(sim, "m_page"):
		return
	sim.mark_seen(SNORE)
	game.nipper.later("Forty pages? I'd have said thirty.")
