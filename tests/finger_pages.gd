extends RefCounted
## Pages and boards for small fingers: a tap just beside a button counts,
## between two small pieces the nearer one is picked up, and the toy piano
## plays for every finger.


static func run(suite: Node) -> void:
	await _buttons(suite)
	await _swipes(suite)
	await _pieces(suite)
	await _piano(suite)


static func _finger(at: Vector2, pressed: bool, device := InputEvent.DEVICE_ID_EMULATION) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.device = device
	event.position = at
	event.global_position = at
	return event


static func _buttons(suite: Node) -> void:
	var help: Node = preload("res://scripts/ui/near_buttons.gd").new()
	suite.add_child(help)
	var page := ModalPanel.new()
	page.theme = UiStyle.build_theme(1.0)
	suite.add_child(page)
	page.open()
	var said: Array[String] = []
	var row := page.add_buttons([])
	row.add_theme_constant_override("separation", 30)
	for word: String in ["First", "Second"]:
		var b := Button.new()
		b.text = word
		b.custom_minimum_size = Vector2(120, 80)
		b.pressed.connect(func() -> void: said.append(word))
		row.add_child(b)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(200, 40)
	page.content.add_child(slider)
	await suite.frames(3)
	var view := page.get_viewport()
	var first := (row.get_child(0) as Control).get_global_rect()
	var tap := func(at: Vector2, device := InputEvent.DEVICE_ID_EMULATION) -> void:
		view.push_input(_finger(at, true, device), true)
		view.push_input(_finger(at, false, device), true)
	tap.call(Vector2(first.end.x + 11, first.get_center().y))
	tap.call(Vector2(first.end.x + 19, first.get_center().y))
	suite.eq(said, ["First", "Second"], "a tap between two buttons goes to the nearer one")
	tap.call(Vector2(first.get_center().x, first.position.y - 18))
	tap.call(Vector2(first.get_center().x, first.position.y - 40))
	suite.eq(said.size(), 3, "and one just above a button, but not one well away")
	tap.call(Vector2(first.end.x + 11, first.get_center().y), 0)
	suite.eq(said.size(), 3, "a mouse needs no help")
	var beside := Vector2(first.position.x - 10, first.get_center().y)
	view.push_input(_finger(beside, true), true)
	suite.check((row.get_child(0) as Button).button_pressed or (row.get_child(0) as Button).is_pressed(), "the button looks pressed at once")
	var wobble := InputEventMouseMotion.new()
	wobble.device = InputEvent.DEVICE_ID_EMULATION
	wobble.position = beside + Vector2(-3, 4)
	wobble.global_position = wobble.position
	view.push_input(wobble, true)
	view.push_input(_finger(wobble.position, false), true)
	suite.eq(said.size(), 4, "though the finger wobbles")
	var line := slider.get_global_rect()
	var was := slider.value
	tap.call(line.get_center())
	suite.check(slider.value != was and said.size() == 4, "a slider beside them keeps its own taps")
	(row.get_child(0) as Button).disabled = true
	tap.call(Vector2(first.position.x - 10, first.get_center().y))
	suite.eq(said.size(), 4, "a button that is resting stays so")
	page.close()
	help.free()
	await suite.frames()


## A long page moves wherever the swipe begins, and a swipe presses nothing.
static func _swipes(suite: Node) -> void:
	var was := Input.emulate_touch_from_mouse
	Input.emulate_touch_from_mouse = true # headless has no touch screen
	var page: ScrollContainer = preload("res://scripts/ui/page_scroll.gd").new()
	page.position = Vector2(20, 20)
	page.size = Vector2(500, 300)
	suite.add_child(page)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(col)
	var card := PanelContainer.new()
	var button := Button.new()
	var slider := HSlider.new()
	for thing: Control in [card, button, slider, Control.new()]:
		thing.custom_minimum_size = Vector2(300, 90 if thing != slider else 60)
		col.add_child(thing)
	(col.get_child(3) as Control).custom_minimum_size.y = 900
	var pressed := [0]
	button.pressed.connect(func() -> void: pressed[0] += 1)
	await suite.frames(3)
	var view := page.get_viewport()
	var swipe := func(thing: Control, by: float) -> int:
		page.scroll_vertical = 0
		await suite.frames(1)
		var at := thing.get_global_rect().get_center()
		var look := InputEventMouseMotion.new()
		look.device = InputEvent.DEVICE_ID_EMULATION
		look.position = at
		look.global_position = at
		view.push_input(look, true)
		view.push_input(_finger(at, true), true)
		for i in 6:
			var move := InputEventMouseMotion.new()
			move.device = InputEvent.DEVICE_ID_EMULATION
			move.button_mask = MOUSE_BUTTON_MASK_LEFT
			move.relative = Vector2(0, -by / 6)
			at += move.relative
			move.position = at
			move.global_position = at
			view.push_input(move, true)
		var moved := page.scroll_vertical
		view.push_input(_finger(at, false), true)
		await suite.frames(1)
		return moved
	suite.check(await swipe.call(card, 90.0) > 40, "a swipe that begins on a card moves the page")
	suite.check(await swipe.call(button, 90.0) > 40 and pressed[0] == 0, "one that begins on a button too, and doesn't press it")
	suite.check(await swipe.call(button, 15.0) == 0 and pressed[0] == 1, "a press that wobbles is still a press")
	suite.check(await swipe.call(slider, 90.0) == 0, "a slider keeps its finger")
	page.free()
	Input.emulate_touch_from_mouse = was


static func _pieces(suite: Node) -> void:
	var step := ActivityStep.new()
	suite.add_child(step)
	var pieces: Array[DragPiece] = []
	for i in 3:
		var p := DragPiece.create("seed", Vector2(36, 36))
		p.position = Vector2(200 + i * 44, 200)
		step.add_child(p)
		pieces.append(p)
	await suite.frames()
	var touched: Array[int] = []
	for i in 3:
		pieces[i].tapped.connect(func(_p: DragPiece) -> void: touched.append(i))
	var right := true
	for i in 3:
		for off: Vector2 in [Vector2(-3, 18), Vector2(39, 18), Vector2(18, -12), Vector2(18, 48)]:
			touched.clear()
			var at := step.get_global_transform_with_canvas() * (Vector2(200 + i * 44, 200) + off)
			step.get_viewport().push_input(_finger(at, true), true)
			step.get_viewport().push_input(_finger(at, false), true)
			right = right and touched == [i]
	suite.check(right, "of seeds that lie close together the one under the finger is picked up")
	# A loose one half over one that is fixed in its place.
	pieces[0].draggable = false
	pieces[1].position = pieces[0].position + Vector2(18, 0)
	pieces[2].position = Vector2(500, 200)
	touched.clear()
	var overlap := step.get_global_transform_with_canvas() * (pieces[0].position + Vector2(20, 18))
	step.get_viewport().push_input(_finger(overlap, true), true)
	step.get_viewport().push_input(_finger(overlap, false), true)
	suite.check(touched == [1], "a loose piece can be picked up off one that is in its place")
	step.free()
	await suite.frames()


## Fingers on the glass, passed on by the engine the way a tablet's are: it
## makes a mouse of the first one only.
static func _touch(suite: Node, finger: int, at: Vector2, down := true, slide := false) -> void:
	var event: InputEvent = InputEventScreenDrag.new() if slide else InputEventScreenTouch.new()
	event.index = finger
	event.position = suite.get_viewport().get_screen_transform() * at
	if not slide:
		event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


static func _piano(suite: Node) -> void:
	# In the tiny window of a run without a screen the letters come out too tall.
	var root := suite.get_tree().root
	var was := root.size
	root.size = Vector2i(1180, 820)
	var page := ToyKeyboardPanel.new()
	page.theme = UiStyle.build_theme(1.0)
	suite.add_child(page)
	page.show_keyboard()
	await suite.frames(3)
	page._free_play()
	var middle := func(note: int) -> Vector2:
		var key: Button = page._keys[note]
		return key.get_global_transform_with_canvas() * Vector2(key.size.x / 2.0, key.size.y * 0.8)
	# What has sounded since the last look: the players take turns.
	var last := [ToyPiano._next]
	var heard := func() -> Array:
		var out := []
		while last[0] != ToyPiano._next:
			out.append(ToyPiano._players[last[0]].stream)
			last[0] = (last[0] + 1) % ToyPiano.VOICES
		return out
	var notes := func(list: Array) -> Array: return list.map(func(n: int) -> AudioStream: return ToyPiano._note(n, "piano"))
	_touch(suite, 0, middle.call(60))
	suite.eq(heard.call(), notes.call([60]), "a finger on a key plays it at once, and once only")
	_touch(suite, 1, middle.call(64))
	_touch(suite, 2, middle.call(67))
	suite.eq(heard.call(), notes.call([64, 67]), "other fingers play while the first one rests on its key")
	suite.check(page._keys[64].button_pressed and not page._keys[62].button_pressed, "and each key looks pressed")
	_touch(suite, 1, middle.call(64), false)
	_touch(suite, 1, middle.call(64))
	suite.eq(heard.call(), notes.call([64]), "again and again")
	for finger in 3:
		_touch(suite, finger, middle.call([60, 64, 67][finger]), false)
	suite.check(page._keys.values().all(func(b: Button) -> bool: return not b.button_pressed) and heard.call().is_empty(), "and no key when the fingers are gone")
	_touch(suite, 0, middle.call(60))
	for k in 21:
		_touch(suite, 0, middle.call(60).lerp(middle.call(67), k / 20.0), true, true)
	_touch(suite, 0, middle.call(67), false)
	suite.eq(heard.call(), notes.call([60, 62, 64, 65, 67]), "a finger that slides along plays each key once")
	var black: Button = page._keys[61]
	_touch(suite, 0, black.get_global_transform_with_canvas() * (black.size / 2.0))
	_touch(suite, 0, Vector2.ZERO, false)
	suite.eq(heard.call(), notes.call([61]), "the black keys lie on top of the white ones")
	var wood: Vector2 = page._keys[72].get_global_transform_with_canvas() * Vector2(60, -9)
	_touch(suite, 0, wood)
	_touch(suite, 0, wood, false)
	suite.eq(heard.call(), notes.call([72]), "the wood just above a key counts as the key")
	var mouse := _finger(middle.call(65), true, 0)
	page.get_viewport().push_input(mouse, true)
	page.get_viewport().push_input(_finger(middle.call(65), false, 0), true)
	suite.eq(heard.call(), notes.call([65]), "a mouse plays too")
	var tiles := page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b is Icon.Tile and b.caption == "Drum")
	suite.check(tiles.size() == 1, "there is a drum")
	var drum: Vector2 = tiles[0].get_global_transform_with_canvas() * (tiles[0].size / 2.0)
	for finger in 2:
		_touch(suite, finger, drum)
	suite.eq(heard.call(), [ToyPiano._fun("drum"), ToyPiano._fun("drum")], "the drum sounds when it is touched, not when the finger lifts, and with two fingers")
	for finger in 2:
		_touch(suite, finger, drum, false)
	suite.check(heard.call().is_empty(), "and once for each touch")
	page.close()
	root.size = was
	await suite.frames(2)
