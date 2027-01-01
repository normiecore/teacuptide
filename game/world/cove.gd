class_name Cove
extends RefCounted
## What is in Washing Cove beside its houses: Nell, her only boat and who has moved into it, the gull and the socks.
## Shore calls these when it puts out who is there, and every frame.

const JETTY_NEST := Vector3(-1.55, 0.10, 5.1)  ## In the dry, beside the first posts of the jetty.
const JETTY_END := Vector2i(8, 15)
const SOCKS := [Color("d9694a"), Color("e9b44c"), Color("6fa0a8"), Color("b98fc4"), Color("7fa35a"), Color("f7f1e4")]


## Whether the rest of the island has been heard out, and Nell has not.
static func is_waiting(sim: Sim) -> bool:
	if Story.on:
		return not sim.seen("told:cup") and Story.is_time_for_the_cup(sim)
	return not sim.seen("told:cup") and Guide.OTHERS.all(func(what: String) -> bool: return sim.seen(what))


## Whether she is at the end of the jetty, to be brought what was in her cupboard.
static func is_at_the_end(sim: Sim) -> bool:
	return is_waiting(sim) and sim.seen("cup_found")


## Whether she has something to do at home today: at the end of the jetty, or to say hello to Bartle or to Hetty when they get
## off the crab. Whoever has just been said hello to finds her there for the rest of the visit.
static func is_needed(sim: Sim) -> bool:
	var told: Dictionary = Favours.of(sim).told
	return is_at_the_end(sim) or Story.is_about(sim, "nell") or Folk.is_aboard(sim, "bartle") or told.has("r_hetty") and not told.has("m_home_hetty") \
			or ["r_bartle", "m_home_hetty"].any(func(id: String) -> bool: return float(told.get(id, 0.0)) > float(sim.state.visit.started_utc))


## Where Nell is today. If the boat is a nursery she walks, and is found on Long Sand every third visit.
static func nell_place(sim: Sim) -> String:
	if Folk.caller(sim) == "nell":  # Up at the table, with a cup of tea.
		return ""
	if is_needed(sim):
		return "washing_cove"
	if sim.state.choices.get("c_boat", "") == "leave" and int(sim.state.visit.number) % 3 == 1 and not sim.has_just_chosen("c_boat"):
		return "long_sand"
	return "washing_cove"


static func life(s: Shore, sim: Sim) -> void:
	if not sim.content.people.has("nell"):
		return
	if nell_place(sim) == s.place:
		stand_nell(s, sim)
	if s.place != "washing_cove":
		return
	s._add_animal("gull", Regulars.make(s._look, "gull"))
	s.animals.gull.scale *= 1.2  # He has things to say.
	s.animals.gull.position = Vector3(0.95, 1.11, 5.5)
	_nest(s, sim)
	_socks(s, sim)


## Where she pegs out, or at the end of the jetty with her back to it all, looking up at the crab.
static func stand_nell(s: Shore, sim: Sim) -> void:
	s.moved.erase("nell")
	if s.place == "washing_cove" and is_at_the_end(sim):
		s.moved.nell = JETTY_END
	if not is_instance_valid(s.people.get("nell")) and nell_place(sim) == s.place:  # Home from wherever she had walked to.
		s.people.nell = FolkModels.nell(s._look)
		s.add_child(s.people.nell)
	if is_instance_valid(s.people.get("nell")):
		s.people.nell.position = s.at(s.spot("nell"))
		s.people.nell.rotation.y = 0.25 if s.moved.has("nell") else PI - 0.5


static func _nest(s: Shore, sim: Sim) -> void:
	if s.extras.has("nest"):
		s.extras.nest.queue_free()
	var nest := Node3D.new()
	s.add_child(nest)
	s.extras.nest = nest
	var chosen: String = sim.state.choices.get("c_boat", "")
	var under := chosen == "move"
	nest.position = JETTY_NEST if under else s.at(Vector2i(13, 12)) + Vector3(0.2, 0.46, 0)
	nest.rotation.y = 0.4 if under else 0.7
	var m := MeshKit.new(51)
	for i in 34:
		var a := i * 2.4
		var r := 0.26 + 0.05 * sin(i * 1.7)
		var p := Vector3(cos(a) * r, 0.05 + 0.02 * (i % 4), sin(a) * r)
		m.stick(p + Vector3(-sin(a), 0.1, cos(a)) * 0.16, p + Vector3(sin(a), 0.0, -cos(a)) * 0.16, 0.014, m.vary(Color("bfa878"), 0.07), 4)
	m.ball(Vector3(0, 0.03, 0), Vector3(0.27, 0.05, 0.27), Color("8f7d56"), 12, 5)
	if chosen == "":
		for x: float in [-0.17, 0.0]:
			m.ball(Vector3(x, 0.09, 0.19), Vector3(0.05, 0.06, 0.05), Color("f6efe0"), 9, 7)
	s._look.put(m, nest)
	var mother := Regulars.make(s._look, "little_penguin")
	nest.add_child(mother)
	mother.name = "mother"
	mother.position = Vector3(0.02, 0.05, -0.10)
	if chosen != "":
		for i in 2:
			var chick := Regulars.make(s._look, "little_penguin", 2)
			nest.add_child(chick)
			chick.name = "chick_%d" % i
			chick.scale *= 0.62
			chick.position = Vector3(-0.19 + 0.36 * i, 0.05, 0.20)
			chick.rotation.y = 0.5 - 0.9 * i


## One more each time you come.
static func sock_count(sim: Sim) -> int:
	return clampi(int(sim.state.places.get("washing_cove", {}).get("visits", 0)), 1, 6)


## Where each of them hangs from now, in the space of the beach.
static func sock_places(s: Shore, sim: Sim) -> Array[Vector3]:
	var a := s.at(Vector2i(4, 8)) + Vector3(0, 1.8, 0)
	var b := s.at(Vector2i(8, 8)) + Vector3(0, 2.0, 0)
	var out: Array[Vector3] = []
	for i in sock_count(sim) - int(Tales.of(sim).sock != ""):
		var t: float = [0.20, 0.40, 0.60, 0.80, 0.985, 0.012][i]
		out.append(a.lerp(b, t) - Vector3(0, 0.8 * t * (1.0 - t), 0))
	return out


static func _socks(s: Shore, sim: Sim) -> void:
	if s.extras.has("socks"):
		s.extras.socks.queue_free()
	var m := MeshKit.new(52)
	var taken := int(Tales.of(sim).sock != "")
	var at := sock_places(s, sim)
	for i in at.size():
		sock(m, at[i], SOCKS[(i + taken) % SOCKS.size()])
	s.extras.socks = s._look.put(m, s)


## A striped sock hanging by its toe from `p`.
static func sock(m: MeshKit, p: Vector3, c: Color, size := 1.0) -> void:
	m.tube([p + Vector3(0.0, 0.01, 0), p + Vector3(0.0, -0.10, 0) * size, p + Vector3(0.0, -0.20, 0.01) * size, p + Vector3(0.0, -0.27, 0.05) * size, p + Vector3(0.0, -0.30, 0.13) * size],
		[0.050 * size, 0.054 * size, 0.052 * size, 0.055 * size, 0.040 * size], func(_u: float, v: float, _p: Vector3) -> Color:
			return c if sin(v * 26.0) > -0.2 else Color("f7f1e4"), 9, 14)
	m.box(p + Vector3(0, 0.02, 0), Vector3(0.025, 0.09, 0.035), Color("e8cf9c"))


static func animate(s: Shore, time: float, dt: float, watcher: Vector3) -> void:
	if s.animals.has("gull"):
		var gull: Node3D = s.animals.gull
		Regulars.live(gull, dt, watcher, s._look.night < 0.5)
		gull.rotation.y = lerp_angle(gull.rotation.y, atan2(watcher.x - gull.position.x, watcher.z - gull.position.z) if watcher.distance_to(gull.position) < 5.0 else 0.6, 0.05)
	if s.extras.has("nest"):
		for bird: Node3D in s.extras.nest.get_children():
			if bird is Animal:
				var chick := bird.name.begins_with("chick")
				Regulars.live(bird, dt, s.extras.nest.transform.affine_inverse() * watcher, chick or s._look.night > 0.3)
				if chick:
					bird.position.y = 0.05 + 0.03 * maxf(0.0, sin(time * 5.0 + bird.get_index() * 2.0)) * float(sin(time * 0.7) > 0.3)
