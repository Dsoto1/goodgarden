extends RefCounted
## The boards for bigger numbers and more reading: bundles of ten, the clock,
## parts of a loaf, rows in a bed, measured timber, a letter that answers a
## question, a purse with an end to it. Each is played with a finger as a child
## would, goes wrong once, and comes right.

const Touch := preload("res://tests/child_touch.gd")
const Words := preload("res://scripts/activity/clock_words.gd")
const Fraction := preload("res://scripts/activity/fractions.gd")
const Examples := preload("res://scripts/activity/step_examples.gd")

static var notes: Array[String] = []
static var said := ""


static func board(suite: Node, primitive: String, config: Dictionary) -> ActivityStep:
	var cfg := config.duplicate(true)
	cfg.primitive = primitive
	cfg.id = "x"
	notes.clear()
	var step := PrimitiveRegistry.create(primitive)
	step.reduced_motion = true
	step.observed.connect(func(kind: String, _data: Dictionary) -> void: notes.append(kind))
	step.prompt_changed.connect(func(text: String) -> void: said = text)
	suite.add_child(step)
	step.begin(cfg, {})
	return step


static func drag(cursor: VirtualCursor, from: Vector2, to: Vector2) -> void:
	cursor.move_to(from)
	cursor.press()
	for i in range(1, 9):
		cursor.move_to(from.lerp(to, i / 8.0))
	cursor.release()


## Writes a number with the tiles, by touch.
static func write(cursor: VirtualCursor, step: ActivityStep, n: int) -> void:
	for digit in str(n):
		for tile: DragPiece in (step.sum.tiles if step.sum else step.tiles).tiles:
			if int(tile.data.value) == int(digit):
				Touch.tap(cursor, tile.center())
				break


static func run(suite: Node) -> void:
	var cursor := VirtualCursor.new()
	suite.add_child(cursor)
	_words(suite)
	await _bundles(suite, cursor)
	await _clock(suite, cursor)
	await _loaf(suite, cursor)
	await _rows(suite, cursor)
	await _timber(suite, cursor)
	await _reading(suite, cursor)
	await _purse(suite, cursor)
	await _asked(suite, cursor)
	await _came_back(suite)
	cursor.queue_free()


static func _words(suite: Node) -> void:
	for pair: Array in [["3:00", "three o'clock"], ["12:30", "half past twelve"], ["4:15", "quarter past four"], ["11:45", "quarter to twelve"], ["12:50", "ten to one"], ["7:05", "five past seven"]]:
		suite.check(Words.say(Words.read(pair[0])) == pair[1] and Words.figures(Words.read(pair[0])) == pair[0], "%s is %s" % pair)
	suite.check(Words.lasting(45) == "45 minutes" and Words.lasting(60) == "1 hour" and Words.lasting(135) == "2 hours and 15 minutes", "how long, in words")
	suite.check(Fraction.say(Vector2i(1, 2)) == "one half" and Fraction.say(Vector2i(3, 4)) == "three quarters" and Fraction.say(Vector2i(4, 4)) == "the whole", "parts in words")
	suite.check(Fraction.same(Vector2i(2, 4), Vector2i(1, 2)) and not Fraction.same(Vector2i(1, 3), Vector2i(1, 2)), "two quarters are one half")


static func _bundles(suite: Node, cursor: VirtualCursor) -> void:
	var s := board(suite, "tens_and_ones", {"mode": "count", "number": 14})
	suite.check(Examples.path(s).size() == 2, "the glove can show an ear going into the rack")
	for i in 10:
		var loose: Array = s.pieces.filter(func(p: DragPiece) -> bool: return p.placed_in == null)
		Touch.tap(cursor, loose[0].center())
	suite.check(s.ones.contents.size() == 10, "ten taps fill the rack (%d)" % s.ones.contents.size())
	Touch.tap(cursor, s.pieces.filter(func(p: DragPiece) -> bool: return p.placed_in == null)[0].center())
	suite.check(s.ones.contents.size() == 10 and s.pieces.size() == 14, "an eleventh has no place in it and isn't lost")
	s.tie()
	suite.check(s.tens.contents.size() == 1 and s.ones.contents.is_empty() and s.on_table() == 10, "ten are tied into one bundle")
	await suite.frames()
	while not s._writing:
		var left: Array = s.pieces.filter(func(p: DragPiece) -> bool: return p.placed_in == null)
		if left.is_empty():
			break
		drag(cursor, left[0].center(), s.ONES.get_center())
	suite.check(s._writing and s.on_table() == 14, "with the last one the paper asks how many")
	write(cursor, s, 41)
	suite.check(not s.is_done and s.tiles.value() == -1 and "miscount" in notes, "41 isn't 14: the places are empty again")
	write(cursor, s, 14)
	suite.check(s.is_done and "self_correction" in notes and said.begins_with("Fourteen!"), "14 is right, and noted as put right (%s)" % said)
	s.free()

	s = board(suite, "tens_and_ones", {"mode": "add", "number": 8, "by": 7})
	suite.check(s.on_table() == 8 and s.answer() == 15, "eight lie there, seven come")
	for i in 2:
		Touch.tap(cursor, s.pieces.filter(func(p: DragPiece) -> bool: return p.placed_in == null)[0].center())
	s.tie()
	await suite.frames()
	for i in 5:
		Touch.tap(cursor, s.pieces.filter(func(p: DragPiece) -> bool: return p.placed_in == null)[0].center())
	write(cursor, s, 15)
	suite.check(s.is_done and not "self_correction" in notes, "8 + 7 = 15, by way of ten, right at once")
	s.free()

	s = board(suite, "tens_and_ones", {"mode": "take", "number": 23, "by": 5})
	suite.check(s.tens.contents.size() == 2 and s.ones.contents.size() == 3, "23 is two bundles and three")
	s.check()
	suite.check(not s.is_done and not s._writing and "0" in said, "nothing given yet: the board says so")
	s.untie()
	suite.check(s.ones.contents.size() == 13 and s.on_table() == 23, "a bundle untied is still ten")
	for i in 5:
		Touch.tap(cursor, s.ones.contents.back().center())
	suite.check(s.given() == 5, "five go into the box (%d)" % s.given())
	s.check()
	write(cursor, s, 18)
	suite.check(s.is_done, "23 − 5 = 18")
	s.free()

	s = board(suite, "tens_and_ones", {"mode": "make", "number": 36, "words": true})
	for i in 3:
		Touch.tap(cursor, s.pieces.filter(func(p: DragPiece) -> bool: return p.placed_in == null and p.kind == "sheaf")[0].center())
	s.check()
	suite.check(not s.is_done and "30" in said, "three bundles are 30, not 36")
	for i in 6:
		Touch.tap(cursor, s.pieces.filter(func(p: DragPiece) -> bool: return p.placed_in == null and p.kind == "wheat_stalk")[0].center())
	s.reset_step()
	suite.check(s.on_table() == 0 and s.pieces.size() > 8, "start over lays everything back")
	s.free()


static func _on_rim(s: ActivityStep, minute: int, far := 0.8) -> Vector2:
	return s.MIDDLE + Vector2.UP.rotated(TAU * minute / 60.0) * s.FACE * far


static func _clock(suite: Node, cursor: VirtualCursor) -> void:
	var s := board(suite, "set_clock", {"time": "3:30", "step": 30})
	Touch.tap(cursor, _on_rim(s, 30))
	suite.check(s.now == 30, "a tap on the six sends the long hand there (%d)" % s.now)
	s.check()
	suite.check(not s.is_done and said.contains("short hand"), "half past twelve: the long hand is right, the short one isn't (%s)" % said)
	# Round the rim with a finger: three times round is three hours.
	cursor.move_to(_on_rim(s, 30))
	cursor.press()
	for i in 73:
		cursor.move_to(_on_rim(s, 30 + floori(i * 2.5)))
	cursor.release()
	suite.check(s.now == 210, "the short hand goes with the long one (%d)" % s.now)
	s.check()
	suite.check(s.is_done and "self_correction" in notes, "half past three")
	s.free()

	s = board(suite, "set_clock", {"mode": "later", "start": "2:15", "minutes": 45, "step": 15})
	drag(cursor, _on_rim(s, 15), _on_rim(s, 5))
	suite.check(s.now == 135, "time doesn't run back past the beginning")
	Touch.tap(cursor, _on_rim(s, 45))
	s.check()
	suite.check(not s.is_done, "a quarter to three is too early")
	Touch.tap(cursor, _on_rim(s, 0))
	s.check()
	suite.check(s.is_done and said.begins_with("Three o'clock"), "45 minutes after a quarter past two it is three (%s)" % said)
	s.free()

	s = board(suite, "set_clock", {"mode": "read", "time": "4:15", "choices": ["3:20", "4:15", "5:15"]})
	Touch.tap(cursor, s.cards[0].get_rect().get_center())
	suite.check(not s.is_done and said.contains("twenty past three"), "a wrong card is read out for what it says")
	Touch.tap(cursor, s.cards[1].get_rect().get_center())
	suite.check(s.is_done, "quarter past four")
	s.free()

	s = board(suite, "set_clock", {"mode": "long", "start": "10:30", "time": "12:15", "step": 15, "choices": [45, 105, 165]})
	Touch.tap(cursor, _on_rim(s, 30))
	suite.check(s.cards.size() == 3 and s.goal - s.began == 105, "from half past ten until a quarter past twelve")
	Touch.tap(cursor, s.cards[1].get_rect().get_center())
	suite.check(s.is_done, "1 hour and 45 minutes")
	s.free()


static func _loaf(suite: Node, cursor: VirtualCursor) -> void:
	var s := board(suite, "share_loaf", {"parts": 4, "orders": [{"part": "1/2"}]})
	Touch.tap(cursor, s.pieces[0].center())
	suite.check(s.on_plate(0) == Vector2i(1, 4), "one plate: a tap serves a slice")
	s.check()
	suite.check(not s.is_done and said.contains("one quarter"), "a quarter isn't a half (%s)" % said)
	Touch.tap(cursor, s.pieces[1].center())
	s.check()
	suite.check(s.is_done and "self_correction" in notes, "two quarters are")
	s.free()

	s = board(suite, "share_loaf", {"cuts": [2, 3, 4, 8], "orders": [{"part": "1/2", "name": "Ruth"}, {"part": "1/4", "name": "Sam"}], "left": ["1/2", "1/4", "1/8"]})
	Touch.tap(cursor, s.knives[1].get_rect().get_center())
	suite.check(s.parts == 3 and s.pieces.size() == 3, "the child cuts it into thirds")
	s.check()
	suite.check(said.contains("thirds"), "with thirds nobody gets a half (%s)" % said)
	Touch.tap(cursor, s.knives[2].get_rect().get_center())
	await suite.frames()
	for i in 2:
		var slice: DragPiece = s.pieces[i]
		drag(cursor, slice.center(), s.plates[0].center())
	suite.check(s.on_plate(0).x == 2, "slices are dragged to a plate (%d)" % s.on_plate(0).x)
	Touch.tap(cursor, s.pieces[2].center())
	Touch.tap(cursor, s.plates[1].center())
	suite.check(s.on_plate(1).x == 1, "or tapped there")
	s.check()
	suite.check(s._asking and s.left_over() == 1, "one quarter is left on the board")
	Touch.tap(cursor, s.answers[0].get_rect().get_center())
	suite.check(not s.is_done, "not a half")
	Touch.tap(cursor, s.answers[1].get_rect().get_center())
	suite.check(s.is_done, "a quarter")
	s.free()


static func _rows(suite: Node, cursor: VirtualCursor) -> void:
	var s := board(suite, "plant_rows", {"rows": 4, "each": 6, "many": "cabbages"})
	drag(cursor, s.handle(), s.BED.position + Vector2(5.5, 2.5) * s.CELL)
	suite.check(s.rows == 3 and s.each == 6, "the string is pulled round three rows of six (%d, %d)" % [s.rows, s.each])
	s.check()
	suite.check(not s.is_done and said.contains("three rows of six"), "the board says what is there (%s)" % said)
	Touch.tap(cursor, s.BED.position + Vector2(5.5, 3.5) * s.CELL)
	s.check()
	suite.check(s._writing, "four rows of six: how many altogether?")
	write(cursor, s, 20)
	suite.check(said.contains("6, 12, 18"), "it helps to count by sixes")
	write(cursor, s, 24)
	suite.check(s.is_done and said.begins_with("Four rows of six make twenty-four cabbages"), "24 (%s)" % said)
	s.free()

	s = board(suite, "plant_rows", {"total": 12, "ways": 2, "many": "carrots"})
	s._plant(5, 2)
	s.check()
	suite.check(s.found.is_empty() and said.contains("ten"), "five rows of two are ten")
	s._plant(3, 4)
	s.check()
	s.check()
	suite.check(s.found.size() == 1, "the same way doesn't count twice")
	s._plant(2, 6)
	s.check()
	suite.check(s.is_done, "two ways to plant twelve")
	s.free()


static func _timber(suite: Node, cursor: VirtualCursor) -> void:
	var s := board(suite, "cut_timber", {"length": 60, "cuts": [25, 20], "write": true})
	s.cut()
	suite.check(s.left == 60 and s.done.is_empty(), "no cut at the zero")
	drag(cursor, s.handle() + Vector2(4, 0), Vector2(s._x(30), s.handle().y))
	s.cut()
	suite.check(s.left == 60 and "measure_again" in notes, "30 isn't on the paper: nothing is cut (%d)" % s.at)
	drag(cursor, s.handle(), Vector2(s._x(25), s.handle().y))
	s.cut()
	suite.check(s.left == 35 and s.done == [25] and s.at == 0, "25 comes off, and the rest moves up")
	Touch.tap(cursor, Vector2(s._x(20), s.RULER.get_center().y))
	s.cut()
	suite.check(s._writing and s.left == 15, "20 more, and one asks what is left")
	write(cursor, s, 15)
	suite.check(s.is_done and "self_correction" in notes, "60 − 25 − 20 = 15")
	s.free()


static func _reading(suite: Node, cursor: VirtualCursor) -> void:
	var s := board(suite, "read_and_find", {"heading": "A letter", "lines": ["Dear Clara,", "the lambs play outside.", "I come on Friday.", "Bruno never barks at night."], "from": "Grandpa",
		"questions": [{"ask": "When does he come?", "line": 2}, {"ask": "Who is Bruno?", "choices": ["A lamb", "A dog"], "answer": 1, "line": 3}]})
	suite.check(said == "When does he come?", "the first question is the prompt")
	s.check()
	suite.check(said.contains("Tap the line"), "nothing is judged before a line is chosen")
	Touch.tap(cursor, s.lines[1].get_rect().get_center())
	s.check()
	suite.check(s.question == 0 and said.contains("the lambs play"), "a line that says something else is read out")
	Touch.tap(cursor, s.lines[2].get_rect().get_center())
	s.check()
	suite.check(s.question == 1 and s.cards.size() == 2, "found, and the next question has cards")
	Touch.tap(cursor, s.cards[0].get_rect().get_center())
	suite.check(not s.is_done, "a lamb doesn't bark")
	Touch.tap(cursor, s.cards[1].get_rect().get_center())
	suite.check(s.is_done and "self_correction" in notes, "a dog")
	s.free()
	s = board(suite, "read_and_find", {"rows": [["Boat", "Leaves"], ["Swallow", "8:15"], ["Annie", "4:45"]], "questions": [{"ask": "Which leaves last?", "line": 1}]})
	suite.check(s.lines.size() == 2 and s.lines[0].size.y >= 40.0, "a timetable has a row to each boat")
	Touch.tap(cursor, s.lines[1].get_rect().get_center())
	s.check()
	suite.check(s.is_done, "Annie leaves last")
	s.free()


static func _purse(suite: Node, cursor: VirtualCursor) -> void:
	var goods := [{"item": "bread_roll", "name": "rolls", "price": 12}, {"item": "cheese", "name": "cheese", "price": 18}, {"item": "apple", "name": "apples", "price": 9}, {"item": "cake", "name": "cake", "price": 25}]
	var s := board(suite, "spend_well", {"purse": 45, "goods": goods, "need": ["bread_roll", "cheese"], "at_least": 3})
	Touch.tap(cursor, s.pieces[0].center())
	s.check()
	suite.check(said.contains("cheese"), "the cheese is still missing")
	Touch.tap(cursor, s.pieces[1].center())
	s.check()
	suite.check(not s._writing, "there is room for one thing more")
	drag(cursor, s.pieces[3].center(), s.basket.center())
	s.check()
	suite.check(s.cost() == 55 and "over_budget" in notes and said.contains("55"), "55 is more than there is")
	Touch.tap(cursor, s.pieces[3].center())
	suite.check(s.cost() == 30, "the cake goes back")
	Touch.tap(cursor, s.pieces[2].center())
	s.check()
	write(cursor, s, 6)
	suite.check(s.is_done and "self_correction" in notes, "45 − 39 = 6")
	s.free()


## The boards that hand a piece back note it when it goes right afterwards.
static func _came_back(suite: Node) -> void:
	var s := board(suite, "build_word", {"words": ["hen"], "show_letters": false})
	var tile: DragPiece = s.tiles.filter(func(t: DragPiece) -> bool: return t.data.letter == "h")[0]
	suite._drop(tile, s.slots[1].center())
	suite.check(notes == ["mismatch"], "a letter comes back")
	suite._drop(tile, s.slots[0].center())
	suite.check(notes == ["mismatch", "self_correction"], "and is put right")
	s.free()
	s = board(suite, "continue_pattern", {"unit": ["leaf_oak", "leaf_maple"], "length": 6})
	var first: DropSlot = s.places.filter(func(p: DropSlot) -> bool: return p.contents.is_empty())[0]
	for wrong: DragPiece in s.pieces:
		if wrong.draggable and wrong.placed_in == null and not first.fits(wrong):
			suite._drop(wrong, first.center())
			break
	for right: DragPiece in s.pieces:
		if right.draggable and right.placed_in == null and first.fits(right):
			suite._drop(right, first.center())
			break
	suite.check(notes == ["mismatch"], "another piece that fits at once is no correction")
	s.free()
	await suite.frames()


## Counting and sharing jobs may ask what came out of it.
static func _asked(suite: Node, cursor: VirtualCursor) -> void:
	var s := board(suite, "count_into_slots", {"counts": [2, 3], "container": "basket", "ask": "sum", "feedback": {"all_good": "{Total} rolls."}})
	for hole: DropSlot in s.holes:
		while not hole.is_full():
			suite._drop(s.pieces.filter(func(p: DragPiece) -> bool: return p.placed_in == null)[0], hole.center())
	suite.check(not s.is_done and s.sum != null and s.sum._words[0][1] == "2 + 3 =", "2 + 3 stands on the paper")
	write(cursor, s, 6)
	suite.check(not s.is_done and said.contains("2…"), "six isn't right: count on from two (%s)" % said)
	write(cursor, s, 5)
	suite.check(s.is_done and said == "Five rolls." and "self_correction" in notes, "five is, and the board says so (%s)" % said)
	s.free()

	s = board(suite, "count_into_slots", {"slots": 3, "per_slot": 4, "ask": "times"})
	for hole: DropSlot in s.holes:
		while not hole.is_full():
			suite._drop(s.pieces.filter(func(p: DragPiece) -> bool: return p.placed_in == null)[0], hole.center())
	suite.check(s.sum._words[0][1] == "3 × 4 =", "three holes of four")
	s.reset_step()
	suite.check(s.sum == null and s.holes[0].contents.is_empty() and s.pieces.all(func(p: DragPiece) -> bool: return p.draggable and p.visible), "start over takes the sum away, too")
	s.free()

	s = board(suite, "share_equally", {"total": 11, "plates": 3, "leftover": true, "ask": true})
	for i in 11:
		suite._drop(s.pieces[i], (s.plates[i % 3] if i < 9 else s.leftover).center())
	s.check()
	suite.check(not s.is_done and s.sum._words[0][1] == "11 ÷ 3 =", "11 ÷ 3 stands on the paper")
	write(cursor, s, 32)
	suite.check(s.is_done, "three each, and two left over")
	s.free()
	await suite.frames()
