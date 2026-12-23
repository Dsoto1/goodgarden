extends RefCounted
## Regression checks that use the board's real pointer path. Directly emitting
## grabbed/dropped would miss the distinction between a tap and a drag.


static func run(suite: Node) -> void:
	await preload("res://tests/child_touch.gd").run(suite)
	await preload("res://tests/gesture_guide.gd").run(suite)
	for h: float in [60.0, 68.0]:
		var strip := BoardArt._round_rect(Rect2(8, 6, 800, h * 0.35), 12)
		suite.check(not Geometry2D.triangulate_polygon(strip).is_empty(), "narrow soil highlight can be drawn")

	var step: ActivityStep = suite._make_step("count_into_slots", {"slots": 2, "per_slot": 1, "spare": 0})
	var cursor := VirtualCursor.new()
	suite.add_child(cursor)
	await suite.frames()
	var hole: DropSlot = step.holes[0]
	cursor.move_to(step.pieces.back().center())
	cursor.press()
	cursor.move_to(hole.center())
	cursor.release()
	suite.check(hole.is_full(), "a pointer drag plants a seed")
	if hole.is_full():
		var seed := hole.contents[0]
		cursor.press()
		cursor.move_to(hole.center() + Vector2(5, 4))
		cursor.release()
		suite.check(seed.placed_in == hole and hole.contents.has(seed), "a wobbly tap keeps the seed counted")
		cursor.press()
		cursor.move_to(step.holes[1].center())
		cursor.release()
		suite.check(hole.contents.is_empty() and seed.placed_in == step.holes[1], "dragging again transfers the seed exactly once")
	step.queue_free()
	cursor.queue_free()
	await suite.frames()

	var shop: ActivityStep = suite._make_step("pay_with_coins", {"buy": [{"item": "bun", "price": 1}, {"item": "egg", "price": 2}]})
	suite._drop(shop.coins[0], shop.dish.center())
	shop.pay()
	suite._drop(shop.coins[0], shop.dish.center())
	shop.pay()
	suite.check(shop.spent == 1 and shop.bought.size() == 1, "another press during the reply cannot buy the first item again")

	var purchase: ActivityStep = suite._make_step("pay_with_coins", {"buy": [{"item": "bun", "price": 4}], "purse": [5], "mistaken_change": true})
	suite._drop(purchase.coins[0], purchase.dish.center())
	purchase.pay()
	purchase.reset_step()
	suite.check(purchase.on_dish() == 2 and purchase.dish.contents.size() == 2, "the child can count the two returned ones separately")
	purchase._check_change(false)
	purchase._check_change(true)
	suite.check(not purchase.honest and purchase.on_dish() == 0, "the first answer settles the change just once")
	suite.check(purchase.coins.size() == 1 and purchase.coins[0].kind == "coin:1", "the purse gets the correct change even after a miscount")

	var mistake: ActivityStep = suite._make_step("give_change", {"sales": [{"item": "bun", "price": 4, "paid": [5]}], "mistaken_pay": true})
	mistake._check_paid(false)
	mistake._check_paid(true)
	suite.check(not mistake.honest and mistake.paid() == 5, "a repeated answer cannot remove the customer's actual payment")
	var sale: ActivityStep = suite._make_step("give_change", {"sales": [{"item": "bun", "price": 4, "paid": [5]}]})
	suite._drop(sale.cash[0], sale.counter.center())
	sale.give_change()
	suite.check(not sale.supports_hint(), "the completed sale cannot offer a negative change hint during the reply")
	# Let the four market replies finish before freeing the boards.
	await suite.wait(2.6)
	shop.queue_free()
	purchase.queue_free()
	mistake.queue_free()
	sale.queue_free()

	var row: ActivityStep = suite._make_step("space_along_line", {"markers": 4, "stick_length": 170})
	suite._drop(row.stick, Vector2(195, 300))
	suite.check(row._hint_ghost == row.required_positions()[0], "measuring from the stone shows where the first peg goes")
	suite._drop(row.markers[0], Vector2(row._hint_ghost, 300))
	suite.check(row._hint_ghost < 0.0, "placing the peg clears the measuring guide")
	row.queue_free()

	var measure: ActivityStep = suite._make_step("measure_with_units", {"heights": [3, 5, 4, 6]})
	var board := Rect2(Vector2.ZERO, ActivityStep.BOARD_SIZE)
	suite.check(measure.blocks.all(func(block: DragPiece) -> bool: return board.encloses(Rect2(block.home, block.size))), "all twenty blocks start on the board")
	measure.queue_free()
	await suite.frames()
