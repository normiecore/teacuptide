class_name StoryThings
extends RefCounted
## What stands where the player has something to do for the main story, before and after (data/story_jobs.json, "shows"; play/story_play.gd
## puts it out). All of a place is one drawing, so each is made of as little as it can be.


static func draw(m: MeshKit, what: String, at: Transform3D) -> void:
	m.xf = at
	match what:
		"grass_bed": _grass_bed(m)
	m.xf = Transform3D.IDENTITY


## A round nest of long grass, as wide as somebody small lying curled up.
static func _grass_bed(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.02, 0), Vector3(0.34, 0.035, 0.31), Color("b9b06a"), 16, 4)
	for i in 34:
		var a := i * 2.399963
		var r := 0.24 + 0.05 * sin(i * 3.1)
		var from := Vector3(cos(a) * r, 0.02, sin(a) * r)
		var to := Vector3(cos(a + 0.9) * (r + 0.05), 0.07 + 0.03 * sin(i * 1.7), sin(a + 0.9) * (r + 0.05))
		m.blade(from, to, 0.035, Color("8f9a4e"), Color("d6cb83"), 0.5)
