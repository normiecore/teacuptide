class_name Introduces
extends Node
## The first time somebody of the main story is met: the view goes to them for some six seconds, they do the one thing that only
## they would do, and their name comes up with where they are. Then the talk begins in the same view. A touch goes on at once.
##   game.story_play.introduces.first("marram", node, func() -> void: ...)
## It happens once for each and only with the story on. Whoever isn't in SHOWS, or can't be seen from here, just talks.
## What is shown is the one who stands there, so nothing has to be made for it and nothing is left behind.

const SHOWS := {"pim": "", "little_one": "", "marram": "count", "nettle": "tumble", "nell": "fold", "olive": "fold", "button": "gentle", "walter": "soak",
	"pearl": "sing", "sid": "strut", "doris": "dig", "bartle": "watch"}  ## What they do meanwhile, of what their model can, or "" for what they are at already.
const FOUR := ["pim", "bo", "dilly", "tuck"]  ## Met as one.
const SEEN := "story:met_"
const LASTS := 6.0
const NAMED := 2.6  ## Seconds after which the name comes up.
const COMES := 0.5
const ASIDE := 0.25  ## Radians.
const DEAF := 0.8  ## The touch that began it isn't one to end it.

var game: Node
var _who := ""
var _node: Node3D
var _then := Callable()
var _t := 0.0
var _act_was := ""
var _plate: NamePlate


func _init(main: Node) -> void:
	game = main


func is_on() -> bool:
	return _who != ""


## Shows them if this is the first time, and then does `then`. Otherwise `then` at once.
func first(who: String, node: Node3D, then: Callable) -> void:
	var as_one: String = "pim" if who in FOUR else who
	if not Story.on or is_on() or not SHOWS.has(as_one) or game.sim.seen(SEEN + as_one) or not is_instance_valid(node) or game.together.away.on():
		then.call()
		return
	game.sim.mark_seen(SEEN + as_one)
	game.save()
	_who = who
	_node = node
	_then = then
	_t = 0.0
	game.hud.hush()
	game.close.stay_with(node, CloseUp.LOW, func() -> bool: return is_on(), true)
	if not game.close.has_view():  # Too far off, or something else has the view.
		_end()
		return
	_does(SHOWS[as_one])
	_plate = NamePlate.new(_name(), _place())
	_plate.touched.connect(func() -> void:
		if _t > DEAF:
			_end())
	game.add_child(_plate)
	game.hud.visible = false


func _name() -> String:
	if _who in FOUR:
		return str(StoryJobs.words().four)
	if _who == "little_one":
		return Kin.data.characters.little_one.name
	return Folk.name_of(_who, game.sim) if Folk.people().has(_who) else str(Named.about(_who).name)


func _place() -> String:
	return str(game.sim.content.places[game.ashore.part().place].name) if game.shore and game.mode == game.Mode.SHORE else str(StoryJobs.words().at_home)


## Whoever has the one that stands there is asked to let it, so that its day goes on afterwards as if nothing had been.
func _does(what: String) -> void:
	if what == "":
		return
	if _node is FolkPerson:
		_node.minds.shows = what
	elif _node.get_parent() is NeighbourSpots and _node.get_parent().ones.has(_who):
		var one: NeighbourSpots.One = _node.get_parent().ones[_who]
		_act_was = one.act
		one.act = what


func _lets_be(what: String) -> void:
	if not is_instance_valid(_node) or what == "":
		return
	if _node is FolkPerson:
		_node.minds.erase("shows")
		_node.habit = ""
	elif _node.get_parent() is NeighbourSpots and _node.get_parent().ones.has(_who) and _node.get_parent().ones[_who].act == what:
		_node.get_parent().ones[_who].act = _act_was


func _process(dt: float) -> void:
	if not is_on():
		return
	if not is_instance_valid(_node) or not game.close.has_view() or game.close.node != _node:  # Called away.
		_end()
		return
	if _node is FolkPerson and _node.action == "":  # Nearly to us, and busy with what they have in their hands. An animal is turned by whoever has it.
		var to: float = game.close.faces(_node.get_parent_node_3d()) + ASIDE
		_node.rotation.y = to if _t == 0.0 else lerp_angle(_node.rotation.y, to, 1.0 - exp(-dt * 4.0))
	if game.view.is_leaving():
		return
	_t += dt
	_plate.show_up(smoothstep(0.0, 1.0, clampf((_t - NAMED) / COMES, 0.0, 1.0)))
	if _t > LASTS:
		_end()


func _end() -> void:
	if not is_on():
		return
	_lets_be(SHOWS["pim" if _who in FOUR else _who])
	_who = ""
	if is_instance_valid(_plate):
		_plate.queue_free()
	_plate = null
	game.hud.visible = true
	var then := _then
	_then = Callable()
	_node = null
	if then.is_valid():
		then.call()
