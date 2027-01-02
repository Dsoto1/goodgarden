extends RefCounted
## Solve the construction boards with screen touches. Several outlines occupy
## the same square, and rectangles in one puzzle can come in two sizes.
const Fingers := preload("res://tests/finger_pages.gd")
const BOARDS := [
	"road_footbridge", "patch_roof", "workshop_birdhouse", "abbey_bee_house",
	"abbey_floor", "arrange_tables", "city_lantern_panes", "winter_window", "workshop_window",
]


static func run(suite: Node) -> void:
	var window := suite.get_tree().root as Window
	var before := window.size
	window.size = Vector2i(1024, 768)
	await suite.frames()
	for id: String in BOARDS:
		for level: String in LearningRecord.LEVELS:
			for cfg: Dictionary in Content.get_activity(id).at_level(level).steps:
				if cfg.primitive == "fit_shapes":
					_build(suite, id, level, cfg)
	_benches(suite)
	await _crossing(suite)
	window.size = before
	await suite.frames()


static func _tap(step: ActivityStep, at: Vector2) -> void:
	var pos := step.get_global_transform_with_canvas() * at
	Fingers._touch(step, 0, pos)
	Fingers._touch(step, 0, pos, false)


static func _build(suite: Node, id: String, level: String, cfg: Dictionary) -> void:
	var step: ActivityStep = suite._make_step("fit_shapes", cfg, {"activity_id": id})
	step.scale = Vector2(.55, .55)
	step.snap_tolerance = Settings.get_value("snap_tolerance") / step.scale.x
	var clear := true
	var right := 0.0
	for p: DragPiece in step.pieces:
		# The long side must have room to lie flat and stand up.
		var half := maxf(p.size.x, p.size.y) / 2
		clear = clear and p.center().x - half >= right and p.center().y + half <= step.size.y
		right = p.center().x + half
	suite.check(clear and right <= step.size.x, "%s %s pieces fit in the tray after turning" % [id, level])
	for i in step.outlines.size():
		var slot: DropSlot = step.outlines[i]
		var p: DragPiece = step.pieces[i]
		for j in 4:
			_tap(step, p.center())
			if step.matches(p, slot):
				break
		var at := slot.center()
		# Try a rotated plank near its tip.
		if p.kind == "shape_rect" and int(slot.data.turn) % 2 == 1:
			at.y += slot.size.x * .42
		_tap(step, at)
		if p.placed_in != slot:
			break
	suite.check(step.is_done, "%s %s can be built by tapping and turning, including paired triangles" % [id, level])
	suite.check(step.pieces.all(func(piece: DragPiece) -> bool: return piece.get_index() < step.visitor.get_index() and piece.z_index == 0), "%s %s visitor stays above every touched piece" % [id, level])
	step.free()


static func _drag(step: ActivityStep, p: DragPiece, end: Vector2) -> void:
	var frame := step.get_global_transform_with_canvas()
	Fingers._touch(step, 0, frame * p.center())
	Fingers._touch(step, 0, frame * end, true, true)
	Fingers._touch(step, 0, frame * end, false)


static func _benches(suite: Node) -> void:
	var step: ActivityStep = suite._make_step("fit_shapes", Content.get_activity("arrange_tables").steps[0], {"activity_id": "arrange_tables"})
	step.scale = Vector2(.72, .72)
	var bench: DragPiece = step.pieces[2]
	var slot: DropSlot = step.outlines[2]
	# A horizontal bench and a horizontal table look similar until measured.
	_drag(step, bench, step.outlines[0].center())
	suite.check(bench.placed_in == null and bench.position == bench.home, "a short bench cannot fill a long table outline")
	_tap(step, bench.center())
	_drag(step, bench, slot.center() + Vector2(0, 48))
	suite.check(bench.placed_in == slot, "a turn and drag to the end of the upright bench settles it")
	step.reset_step()
	_drag(step, bench, slot.center())
	suite.check(bench.placed_in == slot, "starting over restores touch to fitted pieces")
	step.free()


static func _crossing(suite: Node) -> void:
	var lesson := Content.get_activity("road_footbridge").at_level("older")
	suite.check(ActivityWorkspace.Board.for_lesson(lesson) == "wood_table" and ActivityWorkspace.Board.for_lesson(lesson, 1) == "brook_crossing", "the brook follows the measuring bench")
	for reduced in [true, false]:
		var step: ActivityStep = suite._make_step("fit_shapes", lesson.steps[1], {"activity_id": lesson.id})
		step.reduced_motion = reduced
		var saved := []
		step.completed.connect(func(result: Dictionary) -> void: saved.append(result.shapes))
		for i in step.outlines.size():
			var piece: DragPiece = step.pieces[i]
			var slot: DropSlot = step.outlines[i]
			if i + 1 == step.outlines.size():
				suite.check(step.visitor.progress < 0. and saved.is_empty(), "the hedgehog waits for every gap")
			for j in 4:
				if step.matches(piece, slot):
					break
				step.turn(piece)
			suite._drop(piece, slot.center())
		suite.check(saved == [6] and step.is_done, "the sixth plank reports the work immediately")
		if reduced:
			suite.check(step.visitor.progress == 1.0 and step.result_hold() == 1.4, "reduced motion shows the far bank without a wait")
		else:
			suite.check(step.visitor.progress < 0. and step.result_hold() > step.visitor.CROSS_TIME, "time to see the crossing after completing the lesson")
		step.free()
