extends ActivityStep
## The clock with blue and red hands on an ivory face. The long hand takes the short
## one with it, as in a real clock, so a child sees that half past three is
## half way from three to four.
##
## The long hand follows a finger round the rim, and so does the short hand
## nearer the middle. A tap on a number sends the long hand there (or the hour,
## when only full hours are asked for).
##
## Control of error: the clock says aloud what it shows, and a time that isn't
## the one asked for is named, never crossed out.
##
## Config:
##   mode: "set"    put the clock to `time`
##         "later"  `start`, and something takes `minutes`: turn on to its end
##         "read"   the clock stands at `time`: which of the `choices` is it?
##         "long"   from `start` until `time`: which of the `choices` (minutes)
##                  is how long? The hands may be turned to find out.
##   time, start: "3:30"
##   minutes: int
##   step: 60 | 30 | 15 | 5   the long hand rests at these minutes (default 30)
##   from: "9:00"             "set": where the hands are at first (default 12:00)
##   asks: "words" | "figures" | "both"    how the time is written (default "both")
##   about: String            what happens then, over the time ("The ferry leaves")
##   choices: [String | int]  "read": times; "long": minutes
##   show_passed: bool        "later"/"long": say how long has passed (default true)
## Feedback keys: "wrong", "wrong_hour", "all_good"; "{time}" is the time in
## words, "{long}" how long.
## Result: {"time": "3:30", "minutes": int}

const Words := preload("res://scripts/activity/clock_words.gd")
const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")
const Cuckoo := preload("res://scripts/activity/cuckoo_clock.gd")
const MIDDLE := Vector2(275, 313)
const FACE := 214.0
const LONG_HAND := 150.0
const SHORT_HAND := 96.0
const INNER := 118.0 # nearer the middle than this a finger means the hours
const PAGE := Rect2(544, 28, 428, 504)
const CARD := Vector2(360, 72)

var mode := "set"
var now := 0 # minutes that the hands have been turned to, never wrapped
var began := 0
var goal := 0
var tick := 30
var cards: Array[Control] = []
var _turning := "" # which hand a finger is on
var _shown := 0.0 # where the hands are drawn while they glide
var _moved := false
var _last_angle := 0.0
var _loose := 0.0 # what a finger has turned since the last rest
var _was_wrong := false
var _glide: Tween
var _hands: Node2D
var bird: Cuckoo


func _build() -> void:
	mode = str(config.get("mode", "set"))
	tick = int(config.get("step", 30))
	var time := Words.read(str(config.get("time", "3:00")))
	match mode:
		"later":
			began = Words.read(str(config.get("start", "2:00")))
			goal = began + int(config.get("minutes", 60))
		"long":
			began = Words.read(str(config.get("start", "2:00")))
			goal = began + posmod(time - began, Words.ROUND)
		"read":
			began = time
			goal = time
		_:
			began = Words.read(str(config.get("from", "12:00")))
			goal = time
	now = began
	_shown = now
	mouse_filter = Control.MOUSE_FILTER_STOP
	_hands = Node2D.new()
	_hands.draw.connect(_draw_hands)
	add_child(_hands)
	bird = Cuckoo.new()
	bird.position = MIDDLE
	add_child(bird)
	if mode in ["read", "long"]:
		_lay_cards()
	_offer()
	queue_redraw()


func _offer() -> void:
	if mode in ["set", "later"]:
		actions_changed.emit([{"label": tr("Done"), "primary": true, "icon": "yes", "callback": check}])
	else:
		actions_changed.emit([])


func _lay_cards() -> void:
	var choices: Array = config.get("choices", [])
	var high := CARD.y + 10.0
	var top := PAGE.get_center().y + 61.0 - high * choices.size() / 2.0
	for i in choices.size():
		var card := Control.new()
		card.size = CARD
		card.position = Vector2(PAGE.get_center().x - CARD.x / 2.0, top + i * high)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.set_meta(&"choice", choices[i])
		card.draw.connect(_draw_card.bind(card))
		card.gui_input.connect(_on_card.bind(card))
		add_child(card)
		cards.append(card)


func _worth(card: Control) -> int:
	var choice: Variant = card.get_meta(&"choice")
	return Words.read(choice) if choice is String else int(choice)


func _card_words(card: Control) -> String:
	if mode == "long":
		return Words.lasting(_worth(card))
	return Words.figures(_worth(card)) if config.get("asks", "both") == "figures" else Words.say(_worth(card))


func _draw_card(card: Control) -> void:
	var face := LiteracyArt.bevel(card, Rect2(Vector2(2, 2), CARD - Vector2(4, 4)), LiteracyArt.MAPLE, 4, 9)
	var text := _card_words(card)
	var print_size := 32
	var font := UiStyle.font()
	while print_size > 18 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, print_size).x > CARD.x - 30:
		print_size -= 1
	card.draw_string(font, Vector2(8, face.get_center().y + print_size * 0.33), text, HORIZONTAL_ALIGNMENT_CENTER, CARD.x - 16, print_size, PieceArt.INK)


func _on_card(event: InputEvent, card: Control) -> void:
	if is_done or not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	accept_event()
	AudioService.play("place")
	var right := _worth(card) == (goal - began if mode == "long" else posmod(goal, Words.ROUND))
	if right:
		for other in cards:
			other.modulate.a = 1.0 if other == card else 0.35
		_finish()
		return
	_slip()
	card.modulate.a = 0.5
	if mode == "read":
		say_time("wrong", "That would be {time}. Look at the long hand first, then at the short one.", _worth(card))
	else:
		say_time("wrong", "Turn the long hand from {start} to {end} and see how much passes.", goal)
	AudioService.play("return")


func _slip() -> void:
	observed.emit("misread", {"step": config.get("id", "")})
	_was_wrong = true


## A line of feedback with the time in it.
func say_time(key: String, fallback: String, at: int) -> void:
	var text := tr(str(config.get("feedback", {}).get(key, fallback))) \
		.replace("{time}", Words.say(at)).replace("{long}", Words.lasting(goal - began)) \
		.replace("{start}", Words.say(began)).replace("{end}", Words.say(goal))
	prompt_changed.emit(_initial_capital(text))


# --- Turning the hands ----------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if is_done or mode == "read":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var from: Vector2 = event.position - MIDDLE
			if from.length() > FACE + 26 or from.length() < 14:
				return
			_turning = "short" if tick < 60 and from.length() < INNER or tick >= 60 else "long"
			_moved = false
			_loose = 0.0
			_last_angle = _angle(from)
		elif not _turning.is_empty():
			if not _moved:
				_go_to(_last_angle)
			_turning = ""
			AudioService.narrate(Words.say(now))
			_hands.queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and not _turning.is_empty():
		var angle := _angle(event.position - MIDDLE)
		_loose += angle_difference(_last_angle, angle)
		_last_angle = angle
		if absf(_loose) > 0.05:
			_moved = true
		if _moved:
			_follow()
		accept_event()


## Clockwise from twelve.
static func _angle(from: Vector2) -> float:
	return atan2(from.x, -from.y)


## The hand rests at every tick, and the finger pulls it on to the next.
func _follow() -> void:
	var rest := TAU * (tick if _turning == "long" else 60) / (60.0 if _turning == "long" else 720.0)
	while absf(_loose) > rest * 0.5:
		var on := signi(int(signf(_loose)))
		_loose -= on * rest
		_turn_to(now + on * (tick if _turning == "long" else 60), true)


## A tap: the hand goes to the number there, the long one always onwards.
func _go_to(angle: float) -> void:
	if _turning == "short":
		var hour := posmod(roundi(angle / TAU * 12.0), 12)
		var h := posmod(now, Words.ROUND) / 60
		if tick < 60: # between two numbers the short hand belongs to the one before
			hour = posmod(floori(posmod(int(angle / TAU * 720.0), 720) / 60.0), 12)
		var ahead := posmod(hour - h, 12)
		_turn_to(now + (ahead if ahead <= 6 or mode != "set" else ahead - 12) * 60)
		return
	var minute := posmod(roundi(angle / TAU * 60.0 / tick) * tick, 60)
	_turn_to(now + posmod(minute - posmod(now, 60), 60))


func _turn_to(minutes: int, at_once := false) -> void:
	if minutes == now:
		return
	if mode != "set": # time doesn't run backwards past the beginning
		minutes = clampi(minutes, began, began + Words.ROUND - tick)
	now = minutes
	AudioService.play("foot_wood")
	if _glide:
		_glide.kill()
	if at_once or reduced_motion:
		_shown = now
	else:
		_glide = create_tween()
		_glide.tween_method(_draw_at, _shown, float(now), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hands.queue_redraw()


func _draw_at(minutes: float) -> void:
	_shown = minutes
	_hands.queue_redraw()


## The Done button.
func check() -> void:
	if is_done:
		return
	var right := now == goal if mode == "later" else posmod(now - goal, Words.ROUND) == 0
	if right:
		_finish()
		return
	_slip()
	AudioService.play("return")
	if mode == "later":
		say_time("wrong", "That is {time}. Count the minutes on from {start}.", now)
	elif posmod(now, 60) == posmod(goal, 60):
		say_time("wrong_hour", "The long hand is right. The clock says {time}: look at the short hand.", now)
	else:
		say_time("wrong", "The clock says {time}. What does the paper say?", now)


func _finish() -> void:
	# Children can work out a duration without turning the hands. Show the
	# same end time and elapsed ribbon when they do, even after a guess.
	if mode == "long":
		if _glide:
			_glide.kill()
		now = goal
		_draw_at(now)
	if _was_wrong:
		observed.emit("self_correction", {"step": config.get("id", "")})
	say_time("all_good", {"later": "{time}. That is {long} later.", "long": "{long}, from {start} until {end}."}.get(mode, "Yes, {time}."), goal)
	AudioService.play("step")
	AudioService.narrate(Words.say(goal))
	bird.greet(reduced_motion)
	actions_changed.emit([])
	finish({"time": Words.figures(goal), "minutes": goal - began})


func reset_step() -> void:
	_turn_to(began)
	now = began
	for card in cards:
		card.modulate.a = 1.0
	prompt_changed.emit(_initial_prompt())
	_hands.queue_redraw()


func supports_hint() -> bool:
	return true


func show_hint() -> void:
	match mode:
		"read", "set":
			var m := posmod(goal, 60)
			var h := posmod(goal, Words.ROUND) / 60
			var hour := 12 if h == 0 else h
			if m == 0:
				prompt_changed.emit(tr("At a full hour the long hand points straight up, and the short hand at the %d.") % hour)
			else:
				prompt_changed.emit(tr("The long hand counts minutes: at the %d it is %d. The short hand is past the %d.") % [m / 5, m, hour])
		"later":
			var left := goal - now
			prompt_changed.emit(tr("%s still to go. Turn the long hand on.") % Words.lasting(left) if left > 0 else tr("Tap Done to check."))
		_:
			prompt_changed.emit(tr("Turn the long hand on until the clock says %s.") % Words.say(goal))


# --- Drawing ---------------------------------------------------------------------------------

func _draw() -> void:
	# The printed face and painted case stay cached while a child turns
	# the hands. No new drawing or tween is needed while the clock rests.
	Cuckoo.casework(self, MIDDLE, FACE)
	_draw_page()
	var font := UiStyle.font()
	for i in 60:
		var way := Vector2.UP.rotated(TAU * i / 60.0)
		var five := i % 5 == 0
		if five or tick <= 5:
			draw_line(MIDDLE + way * (FACE - (16 if five else 8)), MIDDLE + way * (FACE - 1), Color("6b4a2c"), 4.0 if five else 2.0, true)
	for h in range(1, 13):
		var at := MIDDLE + Vector2.UP.rotated(TAU * h / 12.0) * (FACE - 44)
		draw_string(font, at + Vector2(-30, 15), str(h), HORIZONTAL_ALIGNMENT_CENTER, 60, 42, Color("3f2a1c"))


func _draw_hands() -> void:
	if mode in ["later", "long"] and now > began:
		if config.get("show_passed", true):
			_hands.draw_string(UiStyle.font(), Vector2(PAGE.position.x + 14, PAGE.end.y - 37), tr("So far: %s") % Words.lasting(now - began), HORIZONTAL_ALIGNMENT_CENTER, PAGE.size.x - 28, 25, Color("285c39"))
		var passed := int(_shown) - began
		if passed > 0:
			_draw_passed(passed)
	_draw_hand(TAU * _shown / 720.0, SHORT_HAND, 21.0, Color("bf3728"))
	_draw_hand(TAU * fposmod(_shown, 60.0) / 60.0, LONG_HAND, 12.0, Color("12657a"))
	_hands.draw_circle(MIDDLE + Vector2(1, 2), 15, Color(0, 0, 0, .2), true, -1, true)
	_hands.draw_circle(MIDDLE, 14, Color("704417"), true, -1, true)
	_hands.draw_circle(MIDDLE - Vector2(1, 1), 10, Color("f9bc51"), true, -1, true)
	_hands.draw_circle(MIDDLE - Vector2(3, 3), 5, Color("fff1bd"), true, -1, true)


## What has gone by lies inside the numbers so a second turn never obscures a digit.
func _draw_passed(minutes: int) -> void:
	var from := TAU * began / 60.0 - PI / 2.0
	for turn in ceili(minutes / 60.0):
		var part := minf(60.0, minutes - turn * 60.0) / 60.0
		_hands.draw_arc(MIDDLE, FACE - 82.0 - turn * 10.0, from, from + TAU * part, maxi(6, int(60 * part)), Color("7fae6a") if turn % 2 == 0 else Color("6fa3c4"), 8.0, true)


func _draw_hand(angle: float, long: float, wide: float, color: Color) -> void:
	var way := Vector2.UP.rotated(angle)
	var side := way.orthogonal()
	var pts := PackedVector2Array([-way * 26 + side * wide * .35, way * long * .62 + side * wide * .5, way * long * .8 + side * wide * .95, way * long, way * long * .8 - side * wide * .95, way * long * .62 - side * wide * .5, -way * 26 - side * wide * .35])
	var shade := PackedVector2Array()
	var hand := PackedVector2Array()
	for p in pts:
		shade.append(MIDDLE + p + Vector2(3, 6))
		hand.append(MIDDLE + p)
	_hands.draw_colored_polygon(shade, Color(0, 0, 0, .17))
	_hands.draw_colored_polygon(hand, color)
	_hands.draw_polyline(hand + PackedVector2Array([hand[0]]), color.darkened(.45), 2.0, true)
	_hands.draw_line(MIDDLE - way * 20, MIDDLE + way * long * .76, color.lightened(.45), 2.5, true)


## The paper beside the clock: what is asked, or what has been asked about.
func _draw_page() -> void:
	Cuckoo.invitation(self, PAGE, str(context.get("activity_id", "")), not cards.is_empty())
	var font := UiStyle.font()
	var ink := PieceArt.INK
	var x := PAGE.position.x + 14
	var wide := PAGE.size.x - 28
	var y := PAGE.position.y + (109.0 if mode in ["read", "long"] else 206.0)
	var about := tr(str(config.get("about", "")))
	if not about.is_empty():
		var high := font.get_multiline_string_size(about, HORIZONTAL_ALIGNMENT_CENTER, wide, 29).y
		draw_multiline_string(font, Vector2(x, y - high + 26), about, HORIZONTAL_ALIGNMENT_CENTER, wide, 29, 4, Color(ink, .85))
	match mode:
		"set":
			_draw_time(goal, y + 90)
		"later":
			_draw_time(began, y + 74, 44)
			draw_string(font, Vector2(x, y + 176), "+ " + Words.lasting(goal - began), HORIZONTAL_ALIGNMENT_CENTER, wide, 36, Color("2c6442"))
		"long":
			draw_string(font, Vector2(x, y + 50), "%s – %s" % [Words.figures(began), Words.figures(goal)], HORIZONTAL_ALIGNMENT_CENTER, wide, 44, ink)


func _draw_time(at: int, y: float, big := 62) -> void:
	var font := UiStyle.font()
	var asks := str(config.get("asks", "both"))
	var x := PAGE.position.x + 12
	var wide := PAGE.size.x - 24
	var words := Words.say(at)
	if asks == "words":
		draw_multiline_string(font, Vector2(x, y), words, HORIZONTAL_ALIGNMENT_CENTER, wide, int(big * .74), 2, PieceArt.INK)
		return
	draw_string(font, Vector2(x, y), Words.figures(at), HORIZONTAL_ALIGNMENT_CENTER, wide, big, PieceArt.INK)
	if asks == "both":
		draw_string(font, Vector2(x, y + big * .72), words, HORIZONTAL_ALIGNMENT_CENTER, wide, int(big * .5), Color(PieceArt.INK, .8))
