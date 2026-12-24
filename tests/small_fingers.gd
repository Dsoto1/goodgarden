extends RefCounted
## Small, hasty fingers on the activity boards: a piece is caught from beside
## it, a place between two others is the one the piece belongs in, and a tap
## that lands nowhere loses nothing (ActivityStep, DragPiece, DropSlot).


static func run(suite: Node) -> void:
	var was: bool = AudioService._pointer_is_mouse
	AudioService._pointer_is_mouse = false
	await _catching(suite)
	await _placing(suite)
	await _holding(suite)
	await _notes(suite)
	await _squares(suite)
	AudioService._pointer_is_mouse = was


static func _board(suite: Node, config: Dictionary) -> ActivityStep:
	var step := PrimitiveRegistry.create(config.primitive)
	suite.add_child(step)
	step.begin(config, {})
	return step


static func _bins(suite: Node) -> ActivityStep:
	return _board(suite, {"primitive": "sort_into_bins", "id": "sort",
		"bins": [{"kind": "apple", "pos": [200, 140]}, {"kind": "pear", "pos": [440, 140]}],
		"pieces": [{"kind": "apple", "count": 2}, {"kind": "pear", "count": 2}]})


static func _click(at: Vector2, down := true) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	return e


static func _catching(suite: Node) -> void:
	var step := _bins(suite)
	await suite.frames()
	var piece: DragPiece = step.pieces[0]
	var other: DragPiece = step.pieces[1]
	for p: DragPiece in step.pieces:
		p.stop_move()
		p.rotation = 0.0
		p.position = Vector2(800, 100 + 100 * step.pieces.find(p))
	piece.position = Vector2(400, 400)
	other.position = Vector2(400 + piece.size.x + 40.0, 400)
	var right := Vector2(piece.size.x, piece.size.y / 2.0)
	suite.check(piece._has_point(Vector2(-30, piece.size.y / 2.0)), "a finger just beside a loose piece catches it")
	suite.check(not piece._has_point(Vector2(-60, piece.size.y / 2.0)), "a finger well away from it doesn't")
	suite.check(piece._has_point(right + Vector2(15, 0)) and not piece._has_point(right + Vector2(25, 0)), "between two pieces it is the nearer one")
	AudioService._pointer_is_mouse = true
	suite.check(not piece._has_point(Vector2(-30, piece.size.y / 2.0)), "a mouse has to be on it")
	AudioService._pointer_is_mouse = false
	step._pick(other)
	suite.check(not piece._has_point(Vector2(-30, piece.size.y / 2.0)), "with something picked up, the table is for setting it down")
	step.clear_pick()
	# Dragged from beside: the piece comes under the finger.
	var start := piece.center() - Vector2(piece.size.x / 2.0 + 30.0, 0)
	piece._gui_input(_click(start))
	var move := InputEventMouseMotion.new()
	move.position = start + Vector2(0, -100)
	move.global_position = move.position
	piece._gui_input(move)
	suite.check(piece.center().distance_to(move.position) <= piece.size.length() / 2.0 + 0.1, "a piece caught from beside comes under the finger")
	piece._gui_input(_click(move.position, false))
	step.queue_free()
	await suite.frames()


static func _placing(suite: Node) -> void:
	var step := _bins(suite)
	await suite.frames()
	var apples: DropSlot = step.bins[0]
	var pears: DropSlot = step.bins[1]
	var apple: DragPiece = step.pieces.filter(func(p: DragPiece) -> bool: return p.kind == "apple")[0]
	var pear: DragPiece = step.pieces.filter(func(p: DragPiece) -> bool: return p.kind == "pear")[0]
	var between := Vector2((apples.position.x + apples.size.x + pears.position.x) / 2.0, apples.center().y)
	suite.check(step._meant(between, apple) == apples and step._meant(between, pear) == pears, "between two bins a piece goes where it belongs")
	suite.check(step._meant(between, apple, step.DROP_REACH) == apples and step._meant(between, pear, step.DROP_REACH) == pears, "let go there, too")
	suite.eq(step._meant(pears.center(), apple), pears, "the middle of a bin is that bin, right or wrong")
	suite.eq(step._meant(Vector2(700, 480), apple), null, "far from any bin is none")
	step._pick(apple)
	step._gui_input(_click(Vector2(700, 480)))
	suite.check(step._picked == apple and apple.selected, "a tap that lands nowhere keeps the piece picked up")
	step._gui_input(_click(between))
	suite.check(apple.placed_in == apples and step._picked == null, "and the next one sets it down")
	step._pick(pear)
	step._pick(pear)
	suite.check(step._picked == null and not pear.selected, "a second tap on a piece lets it go")
	var mistakes := [0]
	step.observed.connect(func(type: String, _data: Dictionary) -> void: mistakes[0] += int(type == "mismatch"))
	step._pick(pear)
	step._gui_input(_click(apples.center()))
	suite.check(mistakes[0] == 1 and pear.placed_in == null, "a pear among the apples still comes back")
	step.queue_free()
	await suite.frames()


## The place that lights up under a dragged piece is the one it lands in.
static func _holding(suite: Node) -> void:
	var step := _bins(suite)
	await suite.frames()
	var pear: DragPiece = step.pieces.filter(func(p: DragPiece) -> bool: return p.kind == "pear")[0]
	pear.stop_move()
	pear.dragging = true
	pear.set_center(Vector2((step.bins[0].position.x + step.bins[0].size.x + step.bins[1].position.x) / 2.0, step.bins[0].center().y))
	step._process(0.016)
	suite.check(step.bins[1].glow and not step.bins[0].glow, "one place lights up under a dragged piece")
	pear.dragging = false
	step._on_dropped(pear)
	suite.eq(pear.placed_in, step.bins[1], "and that is where it lands")
	step.queue_free()
	await suite.frames()


static func _notes(suite: Node) -> void:
	var orders := Content.get_activity("city_winter_stall").steps.filter(func(s: Dictionary) -> bool: return s.primitive == "fill_order")
	var step := _board(suite, orders[0])
	await suite.frames(2)
	var read := [""]
	step.prompt_changed.connect(func(text: String) -> void: read[0] = text)
	var piece: DragPiece = step.get_children().filter(func(c: Node) -> bool: return c is DragPiece and c.draggable)[0]
	var line: Rect2 = step._lines[0]
	piece.stop_move()
	piece.rotation = 0.0
	piece.position = Vector2(line.end.x - 4.0, line.get_center().y - piece.size.y / 2.0)
	var edge := piece.get_transform().affine_inverse()
	suite.check(not piece._has_point(edge * Vector2(line.end.x - 30.0, line.get_center().y)) and piece._has_point(edge * Vector2(line.end.x + 1.0, line.get_center().y)), "a piece beside the note leaves its lines alone")
	step._pick(piece)
	read[0] = ""
	step._gui_input(_click(step._lines[0].get_center()))
	suite.check(read[0] == step.line_text(0) and step._picked == piece, "a line is read aloud while the child holds something")
	step.queue_free()
	await suite.frames()


static func _squares(suite: Node) -> void:
	var step := _board(suite, {"primitive": "follow_directions", "id": "walk", "grid": [5, 4], "start": [0, 0],
		"steps": [{"dir": "east", "n": 2}, {"dir": "south", "n": 2}], "places": []})
	await suite.frames()
	var cell: float = step.CELL
	var edge: Vector2 = step.cell_center(Vector2i(2, 0)) + Vector2(cell * 0.6, 0)
	suite.eq(step.cell_at(edge), Vector2i(3, 0), "a finger lands just over the line")
	step._gui_input(_click(step.cell_center(Vector2i(4, 0))))
	suite.eq(step.step_index, 0, "a square too far is still too far")
	step.walker.stop_move()
	step._gui_input(_click(edge))
	suite.check(step.at == Vector2i(2, 0) and step.step_index == 1, "over the line of the right square is the right square")
	step.walker.stop_move()
	step.walker.set_center(step.cell_center(step.at))
	var corner: Vector2 = step.cell_center(step.at) + Vector2(-cell, cell) * 0.38
	step._gui_input(_click(corner))
	suite.check(step.walker.dragging and step.step_index == 1, "anywhere on their own square takes hold of the walker")
	var move := InputEventMouseMotion.new()
	move.position = step.cell_center(Vector2i(2, 2))
	move.global_position = move.position
	step._gui_input(move)
	step._gui_input(_click(move.position, false))
	suite.check(not step.walker.dragging and step.is_done, "and takes them along the way")
	step.queue_free()
	await suite.frames()
