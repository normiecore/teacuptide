class_name Faces
extends RefCounted
## A small round picture of whoever something is about, for the quest line and the list under it: a person, a neighbour, one of
## the little ones at home, an animal, or a thing. Who that is for a task is said in core/quests.gd (face), as "folk:nell",
## "named:sid", "nipper:nipper", "skin:quokka", "kin:12" or "thing:hammock". It is painted from the real model the first time it is wanted, and
## until then, or for what has no face, the round sign for its kind stands there.

const FROM := Vector3(0.9, 0.9, 6.0)  ## Nearly level. From higher up a hat hides the face under it.


static func key(who: String) -> String:
	return who.trim_prefix("thing:") if who.begins_with("thing:") else "face:" + who


static func picture(thumbs: Dictionary, who: String) -> Texture2D:
	return thumbs.get(key(who)) if who != "" else null


static func draw(on: CanvasItem, thumbs: Dictionary, who: String, kind: String, at: Vector2, r: float, clear := 1.0) -> void:
	var texture := picture(thumbs, who)
	if texture == null:
		Glyphs.button(on, kind, at, r, clear)
		return
	on.draw_circle(at + Vector2(0, r * 0.10), r + 0.5, Color(0.02, 0.06, 0.10, 0.30 * clear), true, -1.0, true)
	on.draw_circle(at, r, Color(Cloth.CREAM, clear), true, -1.0, true)
	on.draw_circle(at, r - 2.0, Color(Glyphs.GLAZE, clear), true, -1.0, true)
	var round := PackedVector2Array()
	var on_it := PackedVector2Array()
	for i in 40:
		var way := Vector2.from_angle(TAU * i / 40.0)
		round.append(at + way * (r - 2.4))
		on_it.append(Vector2(0.5, 0.5) + way * 0.5)
	on.draw_polygon(round, PackedColorArray([Color(1, 1, 1, clear)]), on_it, texture)
	on.draw_arc(at, r - 1.4, 0.0, TAU, 48, Color(Cloth.CREAM, clear), 2.2, true)


## Paints one that is wanted for the first time, and then has `on` drawn again.
static func paint(game: Node, who: String, on: CanvasItem) -> void:
	var into: Dictionary = game.hud.thumbs
	if who == "" or into.get(key(who)) != null or DisplayServer.get_name() == "headless":
		return
	if not into.has(key(who)):
		var job := _job(game, who)
		if job.is_empty():
			return
		await Thumbs.add(into, game.look, game, key(who), job, null)
	for i in 30:  # Somebody else may be painting it.
		if into.get(key(who)) != null or not is_instance_valid(on):
			break
		await game.get_tree().process_frame
	if is_instance_valid(on):
		on.queue_redraw()


static func _job(game: Node, who: String) -> Array:
	var id := who.get_slice(":", 1)
	var holder := Node3D.new()
	match who.get_slice(":", 0):
		"thing":
			holder.free()
			return Thumbs.thing_job(game.content, id) if game.content.objects.has(id) else []
		"folk":
			var p := FolkModels.make(game.look, id)
			holder.add_child(p)
			p.step(0.1, false)
			return [[], 1.0 * p._head * p.scale.y, Vector3(0, 0.97 * p._tall + 0.27 * p._head, 0) * p.scale.y, holder, FROM]
		"friend":  # Somebody at the same home, by Apple's ID, which may have a colon in it.
			var card: Dictionary = game.together._card(who.trim_prefix("friend:"))
			var p := PersonModel.new()
			p.looks = HeadModels.tidy(card.get("looks"))
			p.build(game.look)
			p.dress(card.worn, card.rosy)
			holder.add_child(p)
			p.step(0.1, false)
			return [[], 1.0 * p._head * p.scale.y, Vector3(0, 0.97 * p._tall + 0.27 * p._head, 0) * p.scale.y, holder, FROM]
		"nipper":
			var n := CreatureModels.nipper(game.look)
			holder.add_child(n)
			holder.rotation.y = 0.25
			return [[], 0.62, Vector3(0, 0.30, 0), holder, FROM]
		"kin":
			for c: Dictionary in Kin.mine(game.sim):
				if str(int(c.uid)) == id:
					return _of_animal(holder, Animal.make(game.look, c.id, Kin.colouring(c)))
		"named":
			if id in Residents.LINE:
				holder.add_child(CreatureModels.crablet(game.look, id))
				return [[], 0.52, Vector3(0, 0.20, 0), holder, FROM]
			var animal: String = id if Animal.exists(id) else Named.about(id).animal
			if Animal.exists(animal):
				return _of_animal(holder, Animal.make(game.look, animal))
		"skin":
			if Animal.exists(id):
				return _of_animal(holder, Animal.make(game.look, id))
	holder.free()
	return []


static func _of_animal(holder: Node3D, a: Animal) -> Array:
	a.clock = 1.0
	a.play("rest")
	a.step(0.6)
	holder.add_child(a)
	holder.rotation.y = 0.35
	var box := a.box_now()
	return [[], maxf(box.size.length() * 0.66, 0.05), holder.basis * box.get_center(), holder, FROM]
