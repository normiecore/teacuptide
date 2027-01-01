class_name Passers
extends RefCounted
## Everybody on a beach who is not always there: whoever is passing, and in Washing Cove the people who have come home and
## the windows they have lit. Who it is today is in core/folk.gd. Shore calls these when it puts out who is there.

## Where a visitor stands on each beach, and which way they face.
const SPOT := {"long_sand": [Vector2i(8, 11), 0.5], "river_mouth": [Vector2i(1, 10), 0.3], "grass_shoulder": [Vector2i(7, 10), -0.2], "sounding_caves": [Vector2i(9, 11), 0.4]}
## And a second one, when two have come who have something to say to each other (Scenes.brings).
const BESIDE := {"long_sand": [Vector2i(11, 11), -0.9], "river_mouth": [Vector2i(3, 10), -0.6], "grass_shoulder": [Vector2i(5, 10), 0.7], "sounding_caves": [Vector2i(6, 11), 0.9]}
## And a third, for somebody who is always there (Chairs.here).
const THIRD := {"long_sand": [Vector2i(6, 10), 0.3], "grass_shoulder": [Vector2i(9, 11), -0.5]}
## And at the far end of Long Sand.
const FAR := {"choir_low": [FarSand.HUMS, 0.3], "holiday": [FarSand.CHAIR, -0.5]}
## In Washing Cove everybody has a place of their own, and nobody's is on the sand for drawing (play/pastimes/sand.gd).
const HOME := {"baker": [Vector2i(3, 7), 0.4], "choir_low": [Vector2i(4, 9), 0.5], "choir_high": [Vector2i(5, 10), 0.1], "gardener": [Vector2i(11, 7), -0.4],
	"postie": [Vector2i(13, 10), -0.2], "boat_child": [Vector2i(6, 12), 0.2], "bartle": [Vector2i(12, 9), -0.8]}
const HOUSES := [[Vector2i(2, 5), 0.35], [Vector2i(13, 6), -0.45], [Vector2i(14, 2), -0.3], [Vector2i(1, 1), 0.3]]  ## As Shore puts them down. The panes are where CoveModels.hut has them.


## Mr Dace sits on his deck, once he has one. He turns round to face the sea at one point in his story.
static func far(who: String, sim: Sim) -> Array:
	if who == "holiday" and Deck.is_up(sim):
		return [Deck.TILE, -0.25 if Favours.is_told(sim, "m_real_holiday") else -1.75]
	if who == Chairs.DRAWS:
		return [Deck.TILE + Vector2i(1, 0), 0.0]
	return FAR[who]


static func life(s: Shore, sim: Sim) -> void:
	for who: String in s.stands.keys():  # Whoever was here before this was called again.
		if Folk.is_aboard(sim, who):
			continue
		if is_instance_valid(s.people.get(who)):
			s.people[who].queue_free()
		s.people.erase(who)
		s.stands.erase(who)
	for who: String in Folk.guests_at(sim, s.place):
		var held := CoveStory.stand(sim, who, s.place)
		var at: Array = held if not held.is_empty() else HOME[who] if s.place == "washing_cove" else far(who, sim) if Folk.is_far(sim, who) else SPOT.get(s.place, [])
		if at.is_empty() or s.people.has(who):
			continue
		if s.stands.values().has(at[0]):
			at = BESIDE.get(s.place, at)
			if s.stands.values().has(at[0]):
				at = THIRD.get(s.place, at)
		var p := FolkModels.today(FolkModels.make(s._look, who), who, sim)
		s.add_child(p)
		s.stands[who] = at[0]
		s.people[who] = p
		p.position = s.at(at[0])
		p.rotation.y = at[1]
		if at[0] == Deck.TILE:
			RackView.sit(p, s.at(at[0]))
		elif at[0] == Deck.TILE + Vector2i(1, 0):
			RackView.sit_beside(p, s.at(Deck.TILE), sim)
		if s.place == CoveStory.PLACE:
			CoveStory.settle(s, sim, who)
	if s.place == "washing_cove":
		_windows(s, sim)
		if sim.content.places.has(Folk.TOWN):
			_town(s, sim)


## Those in the town up the hill belong to the landing too, as everybody does, and are drawn once the player is near.
static func _town(s: Shore, sim: Sim) -> void:
	for who: String in Folk.guests_at(sim, Folk.TOWN):
		if s.people.has(who):
			continue
		var at := Hill.stand(sim, who, float(sim.state.last_seen_utc))
		var p := FolkModels.today(FolkModels.make(s._look, who), who, sim)
		s.add_child(p)
		s.stands[who] = at[0]
		s.people[who] = p
		p.position = s.at(at[0])
		p.rotation.y = at[1]
		p.visible = false


static func _windows(s: Shore, sim: Sim) -> void:
	if s.extras.has("windows"):
		s.extras.windows.queue_free()
		s.extras.erase("windows")
	var lit := Folk.windows(sim)
	if lit.is_empty():
		return
	var m := MeshKit.new(93)
	m.glow = 1.0
	for i: int in lit:
		m.xf = Transform3D(Basis(Vector3.UP, HOUSES[i][1]), s.at(HOUSES[i][0]))
		for z: float in [1.18, -1.18]:
			m.box(Vector3(-0.58, 1.10, z), Vector3(0.485, 0.485, 0.05), Color("ffd98a"), Vector3.ZERO, 0.0)
		m.hangs_on(m.xf.origin)
	s.extras.windows = s._look.put(m, s, Vector3.ZERO, false)
	s.extras.windows.material_override = s._look.tall
