extends RefCounted
## Test the things a child sees. A drop on a leaf is far from the little
## hole at the roots. Send screen touches through the scaled board.
const Fingers := preload("res://tests/finger_pages.gd")


static func run(suite: Node) -> void:
	var window := suite.get_tree().root as Window
	var before := window.size
	window.size = Vector2i(1024, 768)
	await suite.frames()
	_water(suite)
	_measure(suite)
	window.size = before
	await suite.frames()


static func _tap(board: ActivityStep, point: Vector2) -> void:
	var at := board.get_global_transform_with_canvas() * point
	Fingers._touch(board, 0, at)
	Fingers._touch(board, 0, at, false)


static func _drag(board: ActivityStep, start: Vector2, end: Vector2) -> void:
	var frame := board.get_global_transform_with_canvas()
	Fingers._touch(board, 0, frame * start)
	Fingers._touch(board, 0, frame * end, true, true)
	Fingers._touch(board, 0, frame * end, false)


static func _water(suite: Node) -> void:
	var step: ActivityStep = suite._make_step("count_into_slots", Content.get_activity("garden_water").steps[0], {"activity_id": "garden_water"})
	step.scale = Vector2(.72, .72)
	step.snap_tolerance = Settings.get_value("snap_tolerance") / step.scale.x
	var first: DropSlot = step.holes[0]
	var leaf := first.center() + Vector2(20, -133)
	_tap(step, step.pieces[0].center())
	suite.check(step._picked == step.pieces[0], "one touch takes one drop from the tray")
	_tap(step, leaf)
	suite.check(first.contents == [step.pieces[0]] and not first.is_full(), "a tap on the thirsty leaves gives the first drink")
	_drag(step, step.pieces[1].center(), leaf)
	suite.check(first.is_full() and not step.is_done, "a drag to the leaves finishes just that plant")
	_tap(step, step.pieces[2].center())
	_tap(step, step.pieces[0].center())
	suite.check(first.contents.size() == 2 and step._picked == step.pieces[2], "a tap on a finished drop leaves the next drink in hand")
	for i in range(1, step.holes.size()):
		var place: DropSlot = step.holes[i]
		for j in 2:
			if not step._picked:
				_tap(step, step.pieces[i * 2 + j].center())
			_tap(step, place.center() + Vector2(20, -133))
	suite.check(step.is_done and step.holes.all(func(h: DropSlot) -> bool: return h.is_full()), "two drops each finish the whole row")
	suite.check(step.pieces.back().placed_in == null, "the extra drop stays in the tray")
	step.free()


static func _measure(suite: Node) -> void:
	var step: ActivityStep = suite._make_step("measure_with_units", Content.get_activity("abbey_sunflowers").steps[0], {"activity_id": "abbey_sunflowers"})
	step.scale = Vector2(.55, .55) # a finished stack must not intercept a nearby flower
	step.snap_tolerance = Settings.get_value("snap_tolerance") / step.scale.x
	var count := 0
	for i in step.columns.size():
		var col: DropSlot = step.columns[i]
		# The petals beside the stack are the easiest to obscure.
		var top := Vector2(col.position.x - 26, col.position.y + 12)
		for j in col.capacity:
			var block: DragPiece = step.blocks[count]
			if j == 0:
				_drag(step, block.center(), col.center())
			else:
				_tap(step, block.center())
				_tap(step, top)
			count += 1
		suite.check(col.is_full() and is_equal_approx(step.blocks[count - 1].position.y, col.position.y), "stack %d lines up with its sunflower" % i)
	suite.check(step.measured and not step.is_done, "after stacking there is still a comparison to make")
	var tallest: DropSlot = step.columns[step.heights.find(step.tallest_height())]
	_tap(step, Vector2(tallest.position.x - 26, tallest.position.y + 12))
	suite.check(step.is_done, "a tap on the tallest flower head answers the comparison")
	step.free()
