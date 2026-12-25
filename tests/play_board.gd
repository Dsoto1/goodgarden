extends RefCounted
## Plays a board through to its end, the way a child who knows the answer would.
## For checking that the numbers in the content files really work out.

const Fraction := preload("res://scripts/activity/fractions.gd")


## False when this isn't a board it knows.
static func solve(suite: Node, step: ActivityStep) -> bool:
	match str(step.config.primitive):
		"count_into_slots":
			for hole: DropSlot in step.holes:
				while not hole.is_full():
					suite._drop(_loose(step)[0], hole.center())
			_sum(step)
		"share_equally":
			var each: int = step.pieces.size() / step.plates.size()
			for plate: DropSlot in step.plates:
				for i in each:
					suite._drop(_loose(step)[0], plate.center())
			for piece in _loose(step):
				suite._drop(piece, step.leftover.center())
			step.check()
			_sum(step)
		"tens_and_ones": await _tens(suite, step)
		"set_clock":
			if step.mode in ["read", "long"]:
				_tap(step.cards.filter(func(card: Control) -> bool: return step._worth(card) == (step.goal - step.began if step.mode == "long" else step.goal))[0], step._on_card)
			else:
				step._turn_to(step.goal, true)
				step.check()
		"share_loaf": _loaf(suite, step)
		"plant_rows":
			if step.total() == 0:
				step._plant(int(step.config.rows), int(step.config.each))
				step.check()
			else:
				for row in range(1, 11):
					if not step.is_done and step.total() % row == 0 and step.total() / row <= 10:
						step._plant(row, step.total() / row)
						step.check()
			_write(step, step.planted())
		"cut_timber":
			for cut: int in step._all.duplicate():
				step._move(step._x(cut))
				step.cut()
			_write(step, step.left)
		"read_and_find":
			for question: Dictionary in step.questions():
				if question.has("choices"):
					_tap(step.cards[int(question.answer)], step._on_card.bind(int(question.answer)))
				else:
					_tap(step.lines[int(question.line)], step._on_line.bind(int(question.line)))
					step.check()
		"spend_well":
			var goods: Array = step.pieces.duplicate()
			goods.sort_custom(func(a: DragPiece, b: DragPiece) -> bool: return step.price(a) < step.price(b))
			var need: Array = step.config.get("need", [])
			var free := int(step.config.get("at_least", need.size())) - need.size()
			for thing: DragPiece in goods:
				if thing.kind in need or free > 0:
					free -= 0 if thing.kind in need else 1
					step._on_tapped(thing)
			step.check()
			_write(step, step.answer())
		_: return false
	return true


static func _loose(step: ActivityStep) -> Array:
	return step.pieces.filter(func(p: DragPiece) -> bool: return p.placed_in == null)


static func _write(step: ActivityStep, n: int) -> void:
	if step.get("_writing") and not step.is_done:
		_digits(step.tiles, n)


static func _sum(step: ActivityStep) -> void:
	if step.sum:
		_digits(step.sum.tiles, step.sum._answer)


## Taps the number tiles, first digit first, until every place is filled.
static func _digits(tiles: RefCounted, n: int) -> void:
	for digit in str(n).lpad(tiles.places.size(), "0"):
		for tile: DragPiece in tiles.tiles:
			if int(tile.data.value) == int(digit):
				tile.tapped.emit(tile)
				break


static func _tap(card: Control, on: Callable) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = card.size / 2.0
		card.gui_input.emit(event)


static func _tens(suite: Node, step: ActivityStep) -> void:
	for turn in 60:
		if step._writing or step.is_done:
			break
		if step.mode == "take":
			var still: int = step.by - step.given()
			var bundles: Array = step.tens.contents
			if still >= 10 and bundles.size():
				step._on_tapped(bundles.back())
			elif still > step.ones.contents.size():
				step.untie()
				await suite.frames()
			elif still > 0:
				step._on_tapped(step.ones.contents.back())
			else:
				step.check()
			continue
		if step.ones.contents.size() == 10:
			step.tie()
			await suite.frames()
			continue
		var loose := _loose(step)
		if loose.is_empty():
			step.check()
			break
		step._on_tapped(loose[0])
	_write(step, step.answer())


static func _loaf(suite: Node, step: ActivityStep) -> void:
	var cuts: Array = step.config.get("cuts", [step.parts])
	for cut: Variant in cuts:
		if step.orders.any(func(order: Dictionary) -> bool: return int(cut) * Fraction.read(order.part).x % Fraction.read(order.part).y != 0):
			continue
		if step.parts != int(cut):
			step._cut(int(cut))
		break
	for i in step.plates.size():
		var part: Vector2i = step.asked(i)
		for n in step.parts * part.x / part.y:
			suite._drop(_loose(step)[0], step.plates[i].center())
	step.check()
	if step._asking:
		for card: Control in step.answers:
			if not step.is_done:
				_tap(card, Callable())
