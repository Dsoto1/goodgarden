extends RefCounted
## A tablet takes a finger away for its own gestures (four fingers at once, a
## swipe from the edge). The page sends such a finger far to the side and
## then lifts it (TAKEN in tools/web_sound.gd). It must not press, play or
## send the child anywhere. A sound a child touches begins at once.

const Web := preload("res://tools/web_sound.gd")
const AWAY := -10000.0


static func run(suite: Node) -> void:
	_sounds(suite)
	await _button(suite)
	await _keys(suite)
	var piece := DragPiece.create("bread", Vector2(80, 80))
	var board := Control.new()
	board.size = Vector2(1000, 500)
	suite.add_child(board)
	board.add_child(piece)
	piece.position = Vector2(400, 200)
	var told: Array[String] = []
	piece.tapped.connect(func(_p: DragPiece) -> void: told.append("tapped"))
	await suite.frames(2)
	_take(suite.get_viewport(), piece.get_global_rect().get_center())
	suite.check(told.is_empty() and not piece.dragging, "a piece taken out of a hand is not tapped")
	suite.check(Rect2(Vector2.ZERO, board.size).has_point(piece.center()) or piece.center().x == 0.0, "and it stays within reach at the edge of the board (%s)" % piece.center())
	board.free()


static func _sounds(suite: Node) -> void:
	suite.check(Web.TAKEN.contains("clientX: %d" % AWAY) and Web.TAKEN.find("touch_cb(2") < Web.TAKEN.find("touch_cb(1"), "the page moves a taken finger aside before it lifts")
	for sound: String in AudioService.BREATH:
		var stream := load(AudioService.AUDIO_DIR + "freesound/" + sound + ".ogg") as AudioStream
		var from := AudioService.ready_at(stream)
		suite.check(from > 0.0 and from < stream.get_length() * 0.25, "'%s' skips its quiet start (%.2f s) and no more" % [sound, from])
	suite.eq(AudioService.ready_at(ToyPiano._note(60, "piano")), 0.0, "a piano key plays from its very start")
	suite.eq(AudioService.ready_at(null), 0.0, "no sound, nothing to skip")
	var page := FileAccess.get_file_as_string("res://html/shell.html")
	suite.check(page.find("window.AudioContext = class") < page.find("<script src=\"$GODOT_URL\">") and page.contains("sound.suspend()"), "the page looks after the sound before the game asks for it (tools/check_web_audio.py --away)")


static func _take(view: Viewport, at: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.device = InputEvent.DEVICE_ID_EMULATION
	press.pressed = true
	press.position = at
	press.global_position = at
	view.push_input(press, true)
	var aside := InputEventMouseMotion.new()
	aside.device = InputEvent.DEVICE_ID_EMULATION
	aside.button_mask = MOUSE_BUTTON_MASK_LEFT
	aside.position = Vector2(AWAY, at.y)
	aside.global_position = aside.position
	aside.relative = Vector2(AWAY - at.x, 0)
	view.push_input(aside, true)
	var lift := press.duplicate() as InputEventMouseButton
	lift.pressed = false
	lift.position = aside.position
	lift.global_position = aside.position
	view.push_input(lift, true)


static func _button(suite: Node) -> void:
	var help: Node = preload("res://scripts/ui/near_buttons.gd").new()
	suite.add_child(help)
	var page := ModalPanel.new()
	page.theme = UiStyle.build_theme(1.0)
	suite.add_child(page)
	page.open()
	var said: Array[String] = []
	var b := Button.new()
	b.text = "Rest"
	b.custom_minimum_size = Vector2(160, 90)
	b.pressed.connect(func() -> void: said.append("rest"))
	page.content.add_child(b)
	await suite.frames(3)
	var rect := b.get_global_rect()
	_take(page.get_viewport(), rect.get_center())
	_take(page.get_viewport(), Vector2(rect.get_center().x, rect.end.y + 10))
	suite.check(said.is_empty() and not b.is_pressed(), "a button under a taken finger is not pressed, nor one just beside it")
	page.close()
	help.free()
	await suite.frames(2)


static func _keys(suite: Node) -> void:
	var panel := preload("res://scripts/ui/toy_keyboard_panel.gd").new()
	panel.theme = UiStyle.build_theme(1.0)
	suite.add_child(panel)
	panel.show_keyboard()
	await suite.frames(3)
	var played: Array[int] = []
	for note: int in panel._keys:
		(panel._keys[note] as Button).button_down.connect(func() -> void: played.append(note))
	var at: Vector2 = panel._board.get_global_transform_with_canvas() * Vector2(12 + panel.KEY_W * 7.5, 39 + panel.KEY_H * 0.8)
	var down := InputEventScreenTouch.new()
	down.index = 4
	down.pressed = true
	down.position = at
	panel._input(down)
	var aside := InputEventScreenDrag.new()
	aside.index = 4
	aside.position = Vector2(AWAY * 0.5, at.y)
	panel._input(aside)
	suite.eq(played, [72] as Array[int], "a finger taken from the top key does not sweep down the keyboard")
	suite.check(panel._fingers.is_empty() and panel._held.is_empty(), "and leaves no key held down")
	panel.close()
	await suite.frames(2)
