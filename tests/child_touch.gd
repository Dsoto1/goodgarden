extends RefCounted
## Run actual presses and releases. Tests that call dropped directly would
## miss an overlapping neighbour, a blank catching the tap, or a stuck hold.


static func tap(cursor: VirtualCursor, point: Vector2) -> void:
	cursor.move_to(point)
	cursor.press()
	cursor.release()


static func run(suite: Node) -> void:
	var cursor := VirtualCursor.new()
	suite.add_child(cursor)
	var s: ActivityStep = suite._make_step("balance_scale", {"primitive": "balance_scale", "weight": 2})
	await suite.frames()
	tap(cursor, s.pieces[0].center())
	tap(cursor, s.pan.center())
	suite.check(s.load_weight() == 1, "a tap on the pan adds the selected scoop")
	tap(cursor, s.pieces[0].center())
	suite.check(s.load_weight() == 0, "a second tap on a placed scoop returns it")
	for i in 2:
		tap(cursor, s.pieces[i].center())
		tap(cursor, s.pan.center())
	suite.check(s.is_done, "a scale can be balanced with taps alone")
	s.free()

	s = suite._make_step("fill_order", {"primitive": "fill_order", "order": [{"item": "nail", "count": 2}], "spare": 0})
	for i in 2:
		tap(cursor, s.pieces[i].center())
		tap(cursor, s.basket.center())
	suite.check(s.count_in_basket("nail") == 2 and s.pieces[0].position != s.pieces[1].position, "two taps on the basket leave two visible items")
	tap(cursor, s.pieces[0].center())
	suite.check(s.count_in_basket("nail") == 1, "a child can take back just one item")
	s.free()

	s = suite._make_step("pay_with_coins", {"primitive": "pay_with_coins", "buy": [{"item": "bun", "price": 2}], "purse": [1, 5]})
	tap(cursor, s.coins[0].center())
	tap(cursor, s.dish.center())
	suite.check(s.dish.contents.has(s.coins[0]), "the chosen coin goes into the dish")
	tap(cursor, s.coins[0].center())
	suite.check(s.on_dish() == 0, "a mistaken payment can be retrieved")
	s.free()

	s = suite._make_step("give_change", {"primitive": "give_change", "sales": [{"item": "bun", "price": 4, "paid": [5]}]})
	tap(cursor, s.cash[0].center())
	tap(cursor, s.counter.center())
	suite.check(s.counter.contents.has(s.cash[0]), "the selected coin can be given as change")
	s.free()

	s = suite._make_step("compose_letter", {"primitive": "compose_letter", "lines": ["Dear {to},"], "choices": {"to": ["Sam", "Tom"]}})
	for card: DragPiece in s.cards:
		tap(cursor, card.center())
		tap(cursor, s.blanks[0].center())
		suite.check(s.blanks[0].contents == [card], "a word can fill or replace the greeting")
	s.free()

	s = suite._make_step("measure_with_units", {"primitive": "measure_with_units", "heights": [2, 3]})
	s.scale = Vector2(.72, .72)
	var block: DragPiece = s.blocks[0]
	tap(cursor, s.get_global_transform() * (block.center() + Vector2(7, -4)))
	suite.check(s._picked == block, "a small block wins over the enlarged touch area of its neighbour")
	tap(cursor, s._plants[0].get_global_rect().get_center())
	suite.check(s.columns[0].contents.has(block), "tapping a plant adds the block beside it")
	s.free()

	s = suite._make_step("space_along_line", {"primitive": "space_along_line", "markers": 3})
	tap(cursor, s.stick.center())
	suite.check(s._hint_ghost == s.required_positions()[0], "tapping the stick measures one space")
	tap(cursor, s.markers[0].center())
	tap(cursor, Vector2(s._hint_ghost, s._row_y))
	suite.check(s.markers[0].placed_in == "row", "a peg can be put at the mark")
	s.free()

	s = suite._make_step("fit_shapes", {"primitive": "fit_shapes", "shapes": [{"kind": "shape_rect", "pos": [430, 200]}]})
	tap(cursor, s.pieces[0].center())
	tap(cursor, s.outlines[0].center())
	suite.check(s.is_done, "turn a rectangle and tap its matching outline")
	s.free()

	s = suite._make_step("follow_directions", {"grid": [6, 4], "start": [0, 3], "steps": [{"dir": "east", "n": 2}]})
	tap(cursor, s.cell_center(Vector2i(1, 3)))
	suite.check(not s.is_done and s.at == Vector2i(0, 3), "a short move still needs another try")
	tap(cursor, s.cell_center(Vector2i(2, 3)))
	suite.check(s.is_done, "tapping the right square finishes the route")
	s.free()

	s = suite._make_step("look_closely", {})
	tap(cursor, Vector2(370, 220))
	suite.check(s.lens.position + Vector2(90, 90) == Vector2(370, 220), "the glass centres on the tapped ladybird")
	s.free()

	s = suite._make_step("pour_to_line", {"lines": [0.5], "rate": 0.5})
	tap(cursor, s.jug.center())
	cursor.move_to(s.glasses[0].get_global_rect().get_center())
	cursor.press()
	s._process(.4)
	s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	cursor.release()
	s._process(.4)
	suite.check(is_equal_approx(s.levels[0], .2), "switching apps stops a held pour")
	tap(cursor, s.jug.center())
	cursor.move_to(s.glasses[0].get_global_rect().get_center())
	cursor.press()
	s._process(.6)
	cursor.release()
	suite.check(s.is_done, "releasing a held glass at the line completes the pour")
	s.free()
	cursor.queue_free()
	await suite.frames()
