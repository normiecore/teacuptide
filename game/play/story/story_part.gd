class_name StoryPart
extends Node
## What only one part of the main story needs in code. Each part has its own script, play/story/part_N.gd, which play/story_play.gd
## makes if it is there. Nothing here runs while the story is off. Most of a part needs none of it: what is done by hand is a line
## in data/story/jobs_N.json. A job with "runs": "name" calls name() of its own part instead of showing `does`.

var game: Node


func _init(main: Node) -> void:
	game = main


## Each frame.
func step(_dt: float) -> void:
	pass


## The player has come somewhere: a place, or "home".
func arrives(_place: String) -> void:
	pass


## A job of the story was done for the last time, before anything is said about it.
func did(_job: String) -> void:
	pass


## What was said about a job has been heard to the end, if it was done with somebody.
func said(_job: String) -> void:
	pass


## Where something lies that has no place of its own, such as beside a fire at home, as a tile [x, y]. [] leaves it where its job says.
func where(_job: Dictionary, _i: int) -> Array:
	return []


## Somebody this part has standing somewhere itself, or null.
func node_of(_who: String) -> Node3D:
	return null


## How far a finger is from something of this part's own, or INF, and the touch on it. Ashore or at home.
func gap(_at: Vector2) -> float:
	return INF


func tap(_at: Vector2) -> void:
	pass
