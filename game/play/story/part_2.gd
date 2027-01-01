extends StoryPart
## What only the second part of the main story needs (core/story.gd): Button out with the player, one beach further than he has ever
## been, Olive once round the island, towels that mustn't get wet, and a side for the giant crab that the neighbours lift.
## Everything else in it is a job in data/story/jobs_2.json.

const ON_HEAD := Vector3(0.0, 1.50, -0.02)
const IN_SATCHEL := Vector3(-0.33, 0.60, 0.0)
const ROUND := ["long_sand", "grass_shoulder", "sounding_caves", "washing_cove"]  ## Where she can be asked whether she'd like to get off.
const LIFTERS := ["story:lifts_monty", "story:lifts_nettle", "story:lifts_marram", "story:lifts_pim"]
const LIFTED := "story:lifted"
const OLIVE_TELLS := ["~ Everybody takes a corner. Monty says when.", "olive: There. That's your spare room. You'll want a roof on it."]

var _button: Animal
var _look_in := 0.0
var _begins := false  ## The side is there, and the scene is about to be.


func step(dt: float) -> void:
	_carry_button(dt)
	_look_in -= dt
	if _look_in > 0.0:
		return
	_look_in = 0.5
	_goes_round()
	_is_lifted()


# --- One beach further ----------------------------------------------------------------------------------------------------


func node_of(who: String) -> Node3D:
	return _button if who == "button" and is_instance_valid(_button) and _button.is_visible_in_tree() else null


## He goes wherever the player goes, until he is back for his supper.
func _carry_button(dt: float) -> void:
	if not PoolDays.is_out(game.sim):
		if is_instance_valid(_button):
			_button.queue_free()
			_button = null
		return
	if not is_instance_valid(_button) or _button.get_parent() != game.person:
		if is_instance_valid(_button):
			_button.queue_free()
		_button = Regulars.make(game.look, "possum", 0)
		_button.scale *= 0.62
		game.person.add_child(_button)
		var tucked := StoryJobs.chose(game.sim, "one_further") == "satchel"
		_button.position = IN_SATCHEL if tucked else ON_HEAD
		_button.rotation.y = 0.0
	_button.mood = "tired" if StoryJobs.is_done(game.sim, "big_case") else "glad"
	Regulars.live(_button, dt, Vector3.INF, false)


# --- The frogs and the towels -----------------------------------------------------------------------------------------------


## Olive won't have the water turned on while her towels are out.
func stops(what: String) -> bool:
	var sim: Sim = game.sim
	if what != "frogs" or Story.part(sim) != 2 or StoryJobs.is_done(sim, "towels_in") or not Folk.is_known(sim, "olive"):
		return false
	sim.mark_seen("story:towels_stop")
	game.sound.play("tap")
	if int(StoryJobs.of(sim, "towels_off").get("n", 0)) > 0:
		game.hud.say("The towels aren't anywhere dry yet.", 4.0)
	elif game.hud.toast_text() == "":
		game.story_play.say_all(["olive: Not with them on the rail! I've kept them dry for years."])
	game.save()
	return true


# --- Once round the island -------------------------------------------------------------------------------------------------


## What she says is a talk, and then she comes along.
func said(job: String) -> void:
	if job == "washed":
		var line: int = game.sim.state.home.items.find_custom(func(i: Dictionary) -> bool: return Sizes.kind(i.id) == "washing_line")
		if line >= 0 and game.home.crablets() and game.home.crablets().come_to(Sim.tile_of(game.sim.state.home.items[line]) + Vector2i(1, 1)):
			game.story_play.say_all(["~ Four small crabs go and line up underneath, to be dripped on."])
	if job == "asked" and not Folk.is_aboard(game.sim, "olive") and not Favours.is_told(game.sim, "r_olive"):
		game.islanders._come_aboard("olive", "r_olive", [])


func _goes_round() -> void:
	var sim: Sim = game.sim
	if Story.part(sim) != 2 or not Folk.is_aboard(sim, "olive") or sim.is_walking() or sim.state.crab.place not in ROUND:
		return
	var step_seen: String = "story:round_" + str(sim.state.crab.place)
	if not sim.seen(step_seen):
		sim.mark_seen(step_seen)
		game.save()


# --- A spare room -----------------------------------------------------------------------------------------------------------


## The crab grows its new side as it does any (play/growth_play.gd). Here it is only seen that it has, and then the neighbours have lifted it.
func _is_lifted() -> void:
	var sim: Sim = game.sim
	if _begins or Story.part(sim) != 2 or sim.seen(LIFTED) or game.mode != game.Mode.HOME or game.together.away.on() or game.hud.is_open() or game.close.is_on():
		return
	if LIFTERS.filter(func(s: String) -> bool: return sim.seen(s)).size() < 3:
		return
	if not Growths.has_come(sim, Growths.SIDE):
		return
	sim.mark_seen(LIFTED)
	game.save()
	if not SceneView.may_show("neighbours_lift") or Growths.has_come(sim, Growths.SHELL):  # play/ledge_play.gd begins it as the side is chosen, and a later shell has none to choose.
		game.story_play.say_all(OLIVE_TELLS)
