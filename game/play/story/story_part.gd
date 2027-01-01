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


## Why a job can't be done on this spot of it, as a line that somebody says ("button: Not there."), or "" if it can. Nothing is used up.
func may(_job: Dictionary, _spot: int) -> String:
	return ""


## Somebody this part has standing somewhere itself, or null.
func node_of(_who: String) -> Node3D:
	return null


## The player has rung a note, in semitones above C, on the "stones" at the caves or a "marimba" at home. True if somebody here was listening for it.
func rang(_note: int, _on: String) -> bool:
	return false


## How far a finger is from something of this part's own, or INF, and the touch on it. Ashore.
func gap(_at: Vector2) -> float:
	return INF


func tap(_at: Vector2) -> void:
	pass
