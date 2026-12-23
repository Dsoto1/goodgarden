extends RefCounted
## Pages and boards for small fingers: a tap just beside a button counts, and
## between two small pieces the nearer one is picked up.


static func run(suite: Node) -> void:
	await _buttons(suite)
	await _pieces(suite)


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
	step.free()
	await suite.frames()
