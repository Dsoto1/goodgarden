extends RefCounted
## The shutters stay closed until a correct answer, and open on the same
## frame as the result with Less motion. Neither the bird nor the printed
## invitation should catch taps meant for the face or a choice.
const Touch := preload("res://tests/child_touch.gd")


static func run(t: Node) -> void:
	var cursor := VirtualCursor.new()
	t.add_child(cursor)
	var clock: ActivityStep = t._make_step("set_clock", {"primitive": "set_clock", "mode": "set", "step": 60, "time": "10:00"}, {"activity_id": "lake_regatta"})
	var results := []
	clock.completed.connect(func(result: Dictionary) -> void: results.append(result))
	clock.check()
	t.check(clock.bird.progress == 0.0 and results.is_empty(), "a second try keeps the shutters closed")
	Touch.tap(cursor, clock.MIDDLE + Vector2.UP.rotated(-PI / 3) * 170)
	t.check(posmod(clock.now, 720) == 600 and clock.bird.progress == 0.0, "turning to ten still leaves the child in charge")
	clock.check()
	t.check(clock.is_done and clock.bird.progress == 1.0, "the bird is on its perch at once with Less motion")
	clock.check()
	t.check(results.size() == 1 and results[0].time == "10:00", "one correct time, one completion")
	clock.free()

	clock = t._make_step("set_clock", {"primitive": "set_clock", "mode": "long", "start": "9:15", "time": "11:45", "step": 15, "choices": [120, 150, 165]}, {"activity_id": "abbey_day"})
	Touch.tap(cursor, clock.cards[0].get_rect().get_center())
	t.check(clock.bird.progress == 0.0 and not clock.is_done, "a mistaken duration does not summon the bird")
	for card: Control in clock.cards:
		var rect := card.get_rect()
		t.check(clock.PAGE.encloses(rect) and rect.end.y <= clock.PAGE.end.y - 57, "the duration fits above the time already turned")
	Touch.tap(cursor, clock.cards[1].get_rect().get_center())
	t.check(clock.bird.progress == 1.0 and clock.is_done and clock._shown == clock.goal, "a duration solved without turning the hands shows the correct end time")
	clock.free()
	cursor.free()
