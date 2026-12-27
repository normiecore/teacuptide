class_name ArrivalsAtHome
extends RefCounted
## Which animals and wonders come to the home, and what each waits for. Asked through Sim, which has a short way to each.


static func creature_step(sim: Sim, id: String) -> String:
	return sim.state.creatures.get(id, {}).get("step", "")


static func needs_met(sim: Sim, id: String) -> bool:
	for need: Dictionary in sim.content.creatures[id].needs:
		var count := 0
		for plant: Dictionary in sim.state.home.plants:
			if sim.is_grown(plant) and (plant.id == need.get("plant") or need.get("tag") in sim.content.plants.get(plant.id, {}).get("tags", [])):
				count += 1
		for item: Dictionary in sim.state.home.items:
			if need.get("tag") in sim.content.objects.get(item.id, {}).get("tags", []):
				count += 1
		if count < need.count:
			return false
	return true


## The four crablets come all together, once there is a pigface in flower and the player is home to see it.
static func _bring_crablets(sim: Sim, now: float) -> void:
	var id := Residents.CRABLETS
	if sim.ashore or creature_step(sim, id) == "settled" or creature_step(sim, id) == "" and not needs_met(sim, id):
		return
	sim.state.creatures[id] = {"step": "settled", "since_utc": sim.state.creatures.get(id, {}).get("since_utc", now), "home_uid": null}
	sim.state.visit.creature_stepped = true  # They are enough company for one visit.
	sim._event("creature_settled", id, now)
	sim.dirty = true
	sim.happened.emit("creature", id)


static func _check_creatures(sim: Sim, now: float) -> void:
	_bring_crablets(sim, now)
	if sim.state.visit.creature_stepped:
		return
	var steps: Array = sim.content.rules.creature_steps
	# The one that has waited longest goes first, so nobody is crowded out.
	var ids: Array = sim.content.creatures.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		return sim.state.creatures.get(a, {}).get("since_utc", 0.0) < sim.state.creatures.get(b, {}).get("since_utc", 0.0))
	for id: String in ids:
		if id == Residents.CRABLETS:
			continue
		var step := steps.find(creature_step(sim, id))
		if step == steps.size() - 1 or step < 0 and not needs_met(sim, id):  # Whoever is on the way comes, even if what they like is packed for a while.
			continue
		if step >= 0 and now - sim.state.creatures[id].since_utc < sim.content.rules.creature_step_min_hours * Sim.HOUR:
			continue
		sim.state.creatures[id] = {"step": steps[step + 1], "since_utc": now, "home_uid": null}
		sim.state.visit.creature_stepped = true
		sim._event("creature_" + steps[step + 1], id, now)
		sim.happened.emit("creature", id)
		return


## The whale comes for certain two days in, once there is washing for its shadow to cross. Later, now and then.
static func _check_wonders(sim: Sim, now: float) -> void:
	if sim.ashore or now - sim.state.visit.started_utc < 20.0 or sim.state.visit.get("wonder_rolled", false):
		return
	var line := {}
	for item: Dictionary in sim.state.home.items:
		if Sizes.kind(item.id) == "washing_line":
			line = item
	if line.is_empty() or now - sim.state.created_utc < 2 * Sim.DAY:
		return
	sim.state.visit.wonder_rolled = true
	var first: bool = not sim.state.wonders.has("whale_over")
	if not first and sim.rng.randf() > 0.15:
		return
	sim.crabs.saw("whale_over")
	if first:
		sim.state.wonders["whale_over"] = now
		line.memory = "first_whale"
		sim._event("wonder", "whale_over", now)
	sim.dirty = true
	sim.happened.emit("wonder", "whale_over")
