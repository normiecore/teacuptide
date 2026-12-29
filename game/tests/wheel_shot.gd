extends "res://tests/home_base.gd"
## The potter's wheel as somebody sees it who has used a few lumps, and as a practised potter does, for looking at. As the
## other pictures: a folder after `--` and a real display.


func page() -> Potting:
	return main.furniture.sets.craft.potting


func play() -> void:
	main.light_override = OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day"
	Paper.text = float(OS.get_environment("TEXT")) if OS.has_environment("TEXT") else 1.0
	main.hud.resize_words()
	sim.mark_seen("potted")
	var little: Dictionary = Kin.USUAL.duplicate(true)
	little.merge({"uid": 1, "met": true, "made": {"bowl": {}, "nest": {}}}, true)
	sim.state.kin.mine = [little]
	put("potters_wheel", Vector2i(2, 2))
	await sit(3)
	await large("few_shapes")
	await tap_at(page().make_box(4).get_center())
	await wait(0.4)
	await large("few_locked")
	await tap_at(page().make_box(3).get_center())
	await wait(1.5)
	page().choose("japan")
	await wait(2.5)
	await large("few_nest")
	page().choose("")
	await tap_at(page().pick_middle(page().kinds.size()))
	await wait(1.0)
	await large("few_mixing")
	await tap_at(page().keep_box().get_center())
	await wait(4.0)
	for kind: Dictionary in Wares.kinds():
		if kind.has("piece"):
			Tides.of(sim).seen_utc[kind.piece] = 1.0
	sim.mark_seen("made:bricks")
	sim.mark_seen(Firing.READY)
	Unfold.met_alone(sim, Firing.PART, main.clock.now())
	put("fire_ring", Vector2i(5, 2))
	await sit(120)
	await large("many_shapes")
	await tap_at(page().make_box(1).get_center())
	await wait(1.5)
	page().choose("china")
	await wait(2.5)
	await large("many_bowl")
	page().choose(Potting.FIRE + "ring")
	for m: String in ["bark", "copper"]:
		page().mix(m)
	await wait(2.0)
	await large("many_mixed")


func sit(lumps: int) -> void:
	sim.state.pottery.lumps = lumps
	await tap_thing("potters_wheel", Vector3(-0.66, 0.4, 0))
	await until(func() -> bool: return page() != null and main.person.action == "sit", "sitting at the wheel")
	await wait(4.0)


## Drawn twice as fine, as on a phone.
func large(called: String) -> void:
	root.size = Vector2i(780, 1688)
	await wait(0.5)
	await picture(called)
	root.size = Vector2i(390, 844)
	await wait(0.5)
