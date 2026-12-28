extends SceneTree
## Bubbles are no larger than their words need, words about something keep off the player's head, and a bubble holds still over
## a head that nods.

var failures := PackedStringArray()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _initialize() -> void:
	var room := Rect2(16, 70, 358, 740)
	var was := INF
	for size: float in [1.45, 1.02, 0.85, 0.74]:
		Paper.text = size
		var bubble := Bubble.new("Bottle crab")
		var head := Rect2(170, 420, 60, 60)
		bubble.at = func() -> Vector2: return Vector2(260, 500)
		bubble.keeps_off = func() -> Rect2: return head
		root.add_child(bubble)
		bubble.put(Sayings.TOLD + "Catches the light and puts it on the wall.")
		for i in 30:
			await process_frame
			bubble.lay(room, 0.05)
		var box := Rect2(bubble.position - Bubble.PAD, bubble.size + Bubble.PAD * 2.0)
		check(room.grow(1).encloses(box), "it is on the screen at %s: %s" % [size, box])
		check(not box.intersects(head), "it keeps off the player's head at %s: %s" % [size, box])
		check(box.get_area() < was, "smaller words have a smaller bubble at %s: %s" % [size, box])
		was = box.get_area()
		bubble.put("Hello there.")
		bubble.lay(room, 1.0)
		await process_frame
		bubble.lay(room, 1.0)
		check(bubble.said.get_line_count() == 1 and bubble.position.y + bubble.size.y > head.position.y, "what somebody says stays by them, on one line")
		bubble.queue_free()
	for high: float in [4.5, 5.5, 6.5, 12.0, 26.0]:  # The least there is when a head is nearly behind the bubble.
		for aside in range(-26, 27, 4):
			for lean: float in [-5.0, 5.0]:
				for grown: float in [0.0, 2.0, 5.5]:
					check(not Geometry2D.triangulate_polygon(Bubble.tail(100.0, 50.0, Vector2(100.0 + aside, 50.0 + high), lean, grown)).is_empty(), "a tail %s long, %d aside, can be drawn" % [high, aside])
	Paper.text = Paper.NORMAL
	for still: bool in [false, true]:
		await over_a_head(room, still)
	for f in failures:
		printerr("FAILED: " + f)
	print("Bubble size test %s" % ("passed" if failures.is_empty() else "failed"))
	quit(1 if failures.size() else 0)


## A head never keeps quite still while somebody talks. The bubble and its tail do, until the head goes somewhere.
func over_a_head(room: Rect2, still: bool) -> void:
	var head := [Vector2(195, 420)]
	var bubble := Bubble.new("Somebody")
	bubble.still = still
	bubble.at = func() -> Vector2: return head[0]
	root.add_child(bubble)
	bubble.put("I knew a rock once that was better company than some.")
	for i in 30:
		await process_frame
		bubble.lay(room, 0.05)
	var was := bubble.position
	var tip := bubble._head
	for i in 120:
		head[0] = Vector2(195 + 2.0 * sin(i * 0.7), 420 + 12.0 * sin(i * 0.31))
		bubble.lay(room, 1.0 / 60.0)
		check(bubble.position == was and bubble._head == tip, "it holds still over a head that nods (still %s, %d)" % [still, i])
	for i in 60:
		head[0] += Vector2(2, 0)
		bubble.lay(room, 1.0 / 60.0)
	check(bubble._head.distance_to(head[0]) < Bubble.NOD and bubble.position.x > was.x, "it goes with a head that moves off (still %s): %s" % [still, bubble._head - head[0]])
	bubble.queue_free()
	for wide: float in [120.0, 300.0]:
		var before := Bubble.lean_at(0.0, wide)
		for x in range(1, int(wide) + 1):
			var now := Bubble.lean_at(x, wide)
			check(absf(now - before) < 0.2, "the tail never jumps to the other side (%d of %d)" % [x, wide])
			before = now
