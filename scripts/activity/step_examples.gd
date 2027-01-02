extends RefCounted
## One example per physical gesture, shared by activities in this garden.
## All coordinates are local to the live board. Never synthesize an input or
## call the step's answer, hint or drop code while demonstrating a motion.

const Guide := preload("res://scripts/ui/gesture_guide.gd")


static func skill(step: ActivityStep) -> String:
	match step.config.get("primitive", ""):
		"space_along_line": return "stick"
		"fit_shapes": return "turn"
		"pour_to_line": return "pour"
		"look_closely": return "look"
		"follow_directions": return "square"
		"plant_rows", "cut_timber", "set_clock": return "pull"
		"tens_and_ones", "spend_well": return "place"
	return "place" if step.config.get("primitive", "") in ActivityStep.TAP_BOARDS else ""


static func offer(step: ActivityStep, requested := false) -> void:
	if step.is_done:
		return
	var board: String = step.config.primitive
	# Authored hints on these boards already move the piece or lens.
	if board == "sequence_cards" or (requested and board in ["look_closely", "match_to_outline", "fit_shapes", "share_equally"]):
		return
	# Leave answers and word choices to the child unless they ask.
	if not requested and board in ["build_word", "label_pictures", "continue_pattern", "compose_letter", "follow_directions", "give_change", "pay_with_coins", "share_loaf", "spend_well"]:
		return
	if board == "space_along_line" and not requested:
		step.stick.tapped.connect(_after_stick.bind(step), CONNECT_ONE_SHOT)
	Guide.offer(step, skill(step), path.bind(step), requested)


static func _after_stick(_stick: DragPiece, step: ActivityStep) -> void:
	# The real stick has just moved. Give the child a chance to place
	# the first peg unaided before offering a second, different gesture.
	if not step.is_done:
		Guide.learned("stick")
		Guide.offer(step, "place", path.bind(step))


static func complete(step: ActivityStep) -> void:
	Guide.cancel(step)
	Guide.learned(skill(step))


static func path(step: ActivityStep) -> PackedVector2Array:
	if step.is_done or step._picked:
		return []
	match step.config.primitive:
		"space_along_line":
			if step._hint_ghost > 0:
				for peg: DragPiece in step.markers:
					if peg.placed_in == null:
						return [peg.center(), Vector2(step._hint_ghost, step._row_y)]
				return []
			return [step.stick.center()]
		"look_closely":
			if step.question_index < step.questions.size():
				var ant: bool = step.questions[step.question_index].get("about") == "legs"
				return [step.PICTURE.position + (step.ANT if ant else step.LADYBIRD)]
		"fit_shapes":
			# Squares and circles look the same after turning.
			for shape: DragPiece in step.pieces:
				if shape.placed_in == null and shape.kind not in ["shape_square", "shape_circle"]:
					for frame: DropSlot in step.outlines:
						if step._same_shape(shape, frame) and not frame.is_full() and not step.matches(shape, frame):
							return [shape.center()]
		"pour_to_line":
			for i in step.glasses.size():
				if step.is_right(i):
					continue
				var glass: Control = step.glasses[i]
				var at := glass.get_rect().get_center()
				# Too much already? Tap this one to pour back first.
				if step.levels[i] > step.lines[i]:
					return [at]
				return [step.jug.center(), at]
		"follow_directions":
			return [step.cell_center(step.target())]
		"tens_and_ones":
			if not step._writing and not step._tying and step.mode != "take":
				return _place(step.pieces.filter(func(p: DragPiece) -> bool: return p.kind == step._item.one), [step.ones])
		"plant_rows": # how the string is pulled, not how far
			if not step._writing:
				return [step.handle(), step.handle() + Vector2(90, 45)]
		"cut_timber":
			if not step._writing:
				return [step.handle(), step.handle() + Vector2(120, 0)]
		"set_clock":
			if step.mode != "read":
				var tip: Vector2 = step.MIDDLE + Vector2.UP.rotated(TAU * posmod(step.now, 60) / 60.0) * step.LONG_HAND
				return [tip, step.MIDDLE + (tip - step.MIDDLE).rotated(.6)]
		"share_loaf":
			if step.parts > 1 and not step._asking:
				for i in step.plates.size():
					var want: Vector2i = step.asked(i)
					if want.x * step.parts % want.y == 0 and step.plates[i].contents.size() < want.x * step.parts / want.y:
						return _place(step.pieces, [step.plates[i]])
		"spend_well":
			for piece: DragPiece in step.pieces:
				if piece.placed_in == null and piece.kind in step.config.get("need", []):
					return [piece.center(), step.basket.center()]
		"build_word":
			return _match(step.tiles, step.slots)
		"label_pictures":
			return _match(step.labels, step.places)
		"continue_pattern":
			return _match(step.pieces, step.places)
		"compose_letter":
			for blank: DropSlot in step.blanks:
				if not blank.is_full():
					for card: DragPiece in step.cards:
						if card.placed_in == null and card.data.key == blank.accepts:
							return [card.center(), blank.center()]
		"fill_order":
			for line: Dictionary in step.order:
				if step.count_in_basket(line.item) < int(line.count):
					for item: DragPiece in step.pieces:
						if item.placed_in == null and item.kind == line.item:
							return [item.center(), step.basket.center()]
		"give_change":
			if step._counting_change and step.on_counter() < step.change_due():
				return _coin(step.cash, step.counter)
		"pay_with_coins":
			if not step._awaiting_honesty and step.bought.size() <= step.buy_index and step.on_dish() < step.price():
				return _coin(step.coins, step.dish)
		"balance_scale":
			if step.load_weight() < step._weight:
				for scoop: DragPiece in step.pieces:
					if scoop.placed_in == null and step.load_weight() + int(scoop.get_meta("weight")) <= step._weight:
						return [scoop.center(), step.pan.center()]
		"count_into_slots":
			return _place(step.pieces, step.holes)
		"measure_with_units":
			if not step.measured:
				return _place(step.blocks, step.columns)
		"share_equally":
			return _place(step.pieces, step.plates)
		"match_to_outline":
			return _match(step.pieces, step.slots)
		"sort_into_bins":
			for item: DragPiece in step.pieces:
				if item.placed_in == null:
					for bin: DropSlot in step.bins:
						if step.belongs_in(item) == bin.accepts:
							return [item.center(), bin.center()]
	return []


static func _coin(coins: Array, target: DropSlot) -> PackedVector2Array:
	for coin: DragPiece in coins:
		if coin.draggable and coin.placed_in == null and int(coin.data.value) == 1:
			return [coin.center(), target.center()]
	return []


static func _match(pieces: Array, slots: Array) -> PackedVector2Array:
	for slot: DropSlot in slots:
		if not slot.is_full():
			for piece: DragPiece in pieces:
				if piece.draggable and piece.placed_in == null and slot.fits(piece):
					return [piece.center(), slot.center()]
	return []


static func _place(pieces: Array, slots: Array) -> PackedVector2Array:
	for slot: DropSlot in slots:
		if slot.is_full():
			continue
		for piece: DragPiece in pieces:
			if piece.draggable and piece.placed_in == null:
				return [piece.center(), slot.center()]
	return []
