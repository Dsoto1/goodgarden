extends RefCounted
## Every visitor waits for the last piece. Try the closest adjacent places
## on the wide rows at half scale with alternating taps and drags.
const Fingers := preload("res://tests/finger_pages.gd")


static func run(suite: Node) -> void:
	var window := suite.get_tree().root as Window
	var before := window.size
	window.size = Vector2i(1024, 768)
	await suite.frames()
	var boards := 0
	for id: String in Content.activities:
		for level in LearningRecord.LEVELS:
			for cfg: Dictionary in Content.get_activity(id).steps_at(level):
				if cfg.primitive == "continue_pattern":
					_try_row(suite, cfg, id, level)
					boards += 1
	suite.check(boards == 42, "all 14 patterns at three levels")
	var cfg: Dictionary = Content.get_activity("grove_stone_path").steps[0]
	var step: ActivityStep = suite._make_step("continue_pattern", cfg, {"activity_id": "grove_stone_path"})
	step.reduced_motion = false
	var saved := []
	step.completed.connect(func(result: Dictionary) -> void: saved.append(result.row))
	for slot: DropSlot in step.places:
		if not slot.is_full():
			suite._drop(_choice(step, slot), slot.center())
	suite.check(step.is_done and saved.size() == 1 and step.ending.progress < 0., "the child gets credit before the first hop")
	await suite.wait(step.result_hold() - .12)
	suite.check(step.ending.progress == 1. and saved.size() == 1, "rabbit arrives comfortably before the activity closes")
	step.free()
	window.size = before
	await suite.frames()


static func _choice(step: ActivityStep, slot: DropSlot) -> DragPiece:
	for piece: DragPiece in step.pieces:
		if piece.draggable and slot.fits(piece):
			return piece
	return null


static func _try_row(suite: Node, cfg: Dictionary, id: String, level: String) -> void:
	var label := "%s at %s" % [id, level]
	var step: ActivityStep = suite._make_step("continue_pattern", cfg, {"activity_id": id})
	step.scale = Vector2(.5, .5)
	step.snap_tolerance = Settings.get_value("snap_tolerance") / step.scale.x
	var frame := step.get_global_transform_with_canvas()
	var saved := []
	step.completed.connect(func(result: Dictionary) -> void: saved.append(result.row))
	var last := 0.
	var fits := true
	for piece: DragPiece in step.pieces:
		fits = fits and piece.position.x >= last and piece.position.y + piece.size.y <= step.size.y
		last = piece.position.x + piece.size.x
	suite.check(fits and last <= step.size.x, label + " has room for every choice")
	var row := []
	var early := false
	for slot: DropSlot in step.places:
		row.append(slot.accepts)
		if slot.is_full():
			continue
		early = early or not saved.is_empty() or step.ending.progress >= 0.
		var p := _choice(step, slot)
		if not p:
			break
		var start := frame * p.center()
		var at := frame * slot.center()
		Fingers._touch(step, 0, start)
		if row.size() % 2:
			Fingers._touch(step, 0, start, false)
			Fingers._touch(step, 0, at)
		else:
			Fingers._touch(step, 0, at, true, true)
		Fingers._touch(step, 0, at, false)
	suite.check(not early and saved == [row] and step.is_done, label + " preserves the whole row on the last touch")
	suite.check(step.ending.progress == 1. and step.pieces.all(func(p: DragPiece) -> bool:
		return (p.placed_in != null) == p.visible and p.get_index() < step.ending.get_index()), label + " shows the still ending in front and puts spares away")
	step.free()
