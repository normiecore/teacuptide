class_name Ties
extends RefCounted
## What everybody on the island thinks of each other, and of the player. None of it is a score, and none of it is saved: it
## follows from what has happened, so it can't be lost, and a home from before any of this has the ties it has earned.
## Both kinds only ever go on to the next stage. A falling-out is a stage too, and so is making up.
##
## How somebody sees the player is their `views` in data/neighbours.json: [{id, after, keeps}], from the first impression on.
## `keeps` is how it shows, in steps they stay away; everything else that shows it is up to whoever draws them.
## What two of them are to each other is in `ties` there: {id: {between: [who, who], stages: [{id, after}]}}. Either can be
## one of the people in data/folk.json.
##
## What waits for one says so in the language of core/deeds.gd: {"view": "bo:easy"} and {"tie": "bo_pim:speaking"} hold
## from that stage on. {"heard": "bo:wave"} holds once a chapter, or a moment of the people's, was told,
## because news takes a night to get round.


static func views(who: String) -> Array:
	return Named.about(who).get("views", [])


static func all() -> Dictionary:
	return Named._data.get("ties", {})


## The stage somebody's view of the player has come to, or {} if they have none.
static func view(sim: Sim, who: String) -> Dictionary:
	return _stage(sim, views(who))


## The stage two of them have come to, or {}.
static func tie(sim: Sim, id: String) -> Dictionary:
	return _stage(sim, all().get(id, {}).get("stages", []))


## Everybody they have something to do with: {who: the tie between them}.
static func circle(who: String) -> Dictionary:
	var out := {}
	for id: String in all():
		var two: Array = all()[id].between
		if who in two:
			out[two[1 - two.find(who)]] = id
	return out


## The furthest whose wants hold. One that was skipped on the way counts as passed.
static func _stage(sim: Sim, stages: Array) -> Dictionary:
	for i in range(stages.size() - 1, -1, -1):
		if Deeds.met(sim, stages[i].get("after", [])):
			return stages[i]
	return {}


## Whether "who:stage" has been reached. `kind` is "view" or "tie".
static func has_come(sim: Sim, kind: String, which: String) -> bool:
	var stages := _stages(kind, which)
	var now := stages.find(_stage(sim, stages))
	return now >= 0 and now >= _place(stages, which.get_slice(":", 1))


static func _stages(kind: String, which: String) -> Array:
	var id := which.get_slice(":", 0)
	return views(id) if kind == "view" else all().get(id, {}).get("stages", [])


static func _place(stages: Array, id: String) -> int:
	for i in stages.size():
		if stages[i].id == id:
			return i
	return stages.size()


static func is_known(kind: String, which: String) -> bool:
	return _place(_stages(kind, which), which.get_slice(":", 1)) < _stages(kind, which).size()


## What is wrong with the data, or "". A stage may only wait for things that stay true, or somebody could think less of the
## player for putting a chair away, and never for another stage, or two could wait for each other.
static func fault(content: Content) -> String:
	var groups := {}
	for who: String in Named.all():
		groups[who] = views(who)
	for id: String in all():
		groups[id + " (a tie)"] = all()[id].get("stages", [])
		if all()[id].between.size() != 2 or not all()[id].between.all(func(w: String) -> bool: return Named.all().has(w) or content.people.has(w)):
			return "%s isn't between two we know" % id
	for of: String in groups:
		var seen := []
		for s: Dictionary in groups[of]:
			if s.id in seen:
				return "%s comes to '%s' twice" % [of, s.id]
			seen.append(s.id)
			var wrong := Deeds.fault(content, s.get("after", []))
			if wrong != "":
				return "%s: %s" % [of, wrong]
			if not Deeds.is_lasting(s.get("after", [])):
				return "%s: '%s' waits for something that can stop being so" % [of, s.id]
		if not groups[of].is_empty() and groups[of][0].has("after"):
			return "%s has no first stage" % of
	return ""
