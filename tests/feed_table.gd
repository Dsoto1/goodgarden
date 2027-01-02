extends RefCounted
## Touch the calf or the snowy roof, undo, deal a fair share and check
## the remainder. Work from the real lesson so the busiest board is covered.
const Fingers := preload("res://tests/finger_pages.gd")
const Play := preload("res://tests/play_board.gd")


static func run(suite: Node) -> void:
	var window := suite.get_tree().root as Window
	var before := window.size
	window.size = Vector2i(1024, 768)
	await suite.frames()
	_share(suite, "farm_feed", LearningRecord.LEVELS[0])
	_share(suite, "winter_flock", "older")
	_share(suite, "winter_hay", "oldest")
	window.size = before
	await suite.frames()


static func _tap(board: ActivityStep, at: Vector2) -> void:
	var point := board.get_global_transform_with_canvas() * at
	Fingers._touch(board, 0, point)
	Fingers._touch(board, 0, point, false)


static func _share(suite: Node, id: String, level: String) -> void:
	var lesson := Content.get_activity(id).at_level(level)
	var step: ActivityStep = suite._make_step("share_equally", lesson.steps[0], {"activity_id": id})
	step.scale = Vector2.ONE * .55
	step.snap_tolerance = Settings.get_value("snap_tolerance") / step.scale.x
	var first: DropSlot = step.plates[0]
	var second: DropSlot = step.plates[1]
	var piece: DragPiece = step.pieces[0]
	_tap(step, piece.center())
	_tap(step, Vector2(first.center().x, 79))
	suite.check(piece.placed_in == first, id + " accepts a tap on the picture above the trough")
	var frame := step.get_global_transform_with_canvas()
	var tag := frame * Vector2(second.center().x, second.position.y + second.size.y + 25)
	Fingers._touch(step, 0, frame * piece.center())
	Fingers._touch(step, 0, tag, true, true)
	Fingers._touch(step, 0, tag, false)
	suite.check(first.contents.is_empty() and second.contents == [piece], id + " moves a share onto a neighbour's name")
	step.reset_step()
	suite.check(step.left_in_pile() == step.pieces.size() and piece.position == piece.home and not step._picked, id + " restarts with an intact tray")
	var n: int = step.plates.size()
	var total: int = step.pieces.size()
	for i in total:
		var slot: DropSlot = step.plates[i % n] if i < total - total % n else step.leftover
		_tap(step, step.pieces[i].center())
		_tap(step, slot.center())
	var tidy := true
	for slot: DropSlot in step._all_places():
		var box := Rect2(slot.position, slot.size)
		for p in slot.contents:
			tidy = tidy and box.encloses(Rect2(p.position, p.size))
			for q in slot.contents:
				if p != q and Rect2(p.position, p.size).intersects(Rect2(q.position, q.size)):
					tidy = false
	suite.check(step.left_in_pile() == 0 and tidy, id + " keeps every share inside its own rim, separately countable")
	step.check()
	if step.sum:
		Play._sum(step)
	suite.check(step.is_done, id + " accepts fair shares and any spare")
	step.free()
