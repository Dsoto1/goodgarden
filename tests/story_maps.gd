extends RefCounted
## Follow every assigned route, including the versions with different destinations.
const Touch := preload("res://tests/child_touch.gd")


static func run(t: Node) -> void:
	var visitor := []
	var wrong_route := []
	var silent := []
	var routes := 0
	for id: String in Content.activities:
		for level in LearningRecord.LEVELS:
			for cfg: Dictionary in Content.get_activity(id).steps_at(level):
				if cfg.primitive != "follow_directions":
					continue
				routes += 1
				var step: ActivityStep = t._make_step(cfg.primitive, cfg, {"activity_id": id})
				var completed := []
				step.completed.connect(func(result: Dictionary) -> void: completed.append(result))
				if step.words_to_read().is_empty() != cfg.get("arrows", true):
					silent.append([id, level])
				for direction in step.steps:
					if step.arrival.progress > 0. or not completed.is_empty():
						visitor.append([id, level, "early"])
					var goal: Vector2i = step.target()
					t._drop(step.walker, step.cell_center(goal))
					if step.at != goal or step.walker.position != step.walker.home:
						wrong_route.append([id, level, goal])
				if completed != [{"steps": step.steps.size(), "end": [step.at.x, step.at.y]}] or step.place_at(step.at).is_empty():
					wrong_route.append([id, level])
				if not step.is_done or step.walker.draggable or step.arrival.progress != 1. or step.arrival.position != step.cell_center(step.at):
					visitor.append([id, level, "arrival"])
				step.free()
	t.check(routes == 51, "all 17 maps at three levels (%d)" % routes)
	t.check(silent.is_empty(), "the word-only maps still assess independent reading %s" % [silent])
	t.check(wrong_route.is_empty(), "each map settles in the correct place exactly once %s" % [wrong_route])
	t.check(visitor.is_empty(), "Less motion reveals the welcome only at the destination %s" % [visitor])

	var cursor := VirtualCursor.new()
	t.add_child(cursor)
	var lamb: ActivityStep = t._make_step("follow_directions", Content.get_activity("find_lamb").steps[0], {"activity_id": "find_lamb"})
	Touch.tap(cursor, lamb.cell_center(Vector2i(5, 2)))
	t.check(lamb.step_index == 0 and lamb.arrival.welcome.is_empty(), "looking in the wrong square does not reveal the lamb")
	Touch.tap(cursor, lamb.cell_center(lamb.target()))
	var start: Vector2 = lamb.walker.position
	cursor.move_to(lamb.walker.center())
	cursor.press()
	cursor.move_to(lamb.cell_center(Vector2i.ZERO))
	lamb.walker.cancel_drag()
	cursor.release()
	t.check(lamb.walker.position == start and lamb.step_index == 1, "an interrupted drag returns to the last square reached")
	for i in 2:
		Touch.tap(cursor, lamb.cell_center(lamb.target()))
	t.check(lamb.arrival.welcome == "pen_lamb" and lamb.arrival.get_index() > lamb.walker.get_index(), "the lamb bounds to the child in the top left after a tap")
	lamb.free()
	cursor.free()
