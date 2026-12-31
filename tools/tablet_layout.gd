extends Node
## Exercise real font metrics and container layout without drawing the 3D world.
## Use a windowed display (or xvfb), as headless mode ignores the tablet aspect.
## godot --path . --resolution 1280x720 --fixed-fps 30 --disable-render-loop res://tools/tablet_layout.tscn
## `-- --level=oldest` looks at one level only, so the three can run side by side.

var _page: Control
var _screens := 0
var _lines := 0
var _errors := 0
var _mode := ""


func _ready() -> void:
	Settings.persist = false
	Settings.set_value("reduced_motion", true)
	SaveService.path = "user://tests/tablet_layout.json"
	SaveService.new_game()
	var layer := CanvasLayer.new()
	add_child(layer)
	_page = Control.new()
	layer.add_child(_page)
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--level="):
			only = a.substr(8)
	for level: String in LearningRecord.LEVELS:
		if not only in ["", level]:
			continue
		Settings.set_value("work_level", level)
		for factor: float in [1.0, UiStyle.MAX_TEXT]:
			Settings.set_value("text_scale", factor)
			_page.theme = UiStyle.build_theme(UiStyle.text_scale())
			_mode = "%s at %.2f" % [level, UiStyle.text_scale()]
			await _dialogue()
			for work: ActivityDefinition in Content.activities.values():
				await _activity(work.at_level(level), work.id)
				for i in work.variations.size():
					var variant := work.with_variation(work.variations[i])
					await _activity(variant.at_level(level), work.id + "-" + str(i))
	print("Tablet layout %s, %d screens, %d dialogue panels, %d errors" % [_page.size, _screens, _lines, _errors])
	get_tree().quit(1 if _errors or not _screens or not _lines else 0)


func _dialogue() -> void:
	var box := DialogueBox.new()
	_page.add_child(box)
	for speaker: String in Content.dialogue:
		var nodes: Dictionary = Content.dialogue[speaker].nodes
		for key: String in nodes:
			var line := Dialogue.opening(nodes, key)
			var choices := []
			var icons := []
			for reply: Dictionary in line.get("choices", []):
				icons.append(reply.get("icon", ""))
				choices.append("Hello! " + str(reply.text))
			box._on_line({"speaker": speaker, "name": Dialogue.character_name(speaker),
				"text": (str(line.get("text", "")) + " " + str(line.get("question", ""))).strip_edges(), "icons": icons, "choices": choices, "reply": Dialogue._reply_for(line, speaker)})
			await _settle()
			_lines += 1
			if not _page.get_global_rect().grow(1).encloses(box._panel.get_global_rect()):
				_fail(speaker + "/" + key, "reply panel extends beyond the screen")
	box.queue_free()
	await get_tree().process_frame


func _activity(work: ActivityDefinition, key: String) -> void:
	var workspace := ActivityWorkspace.new()
	_page.add_child(workspace)
	workspace.run(work)
	if not work.is_reflection() and (workspace.step_index != 0 or not workspace.step or workspace.prompt_text().is_empty()):
		_fail(key, "must open directly on the first instruction and board")
	var intro := 0
	while workspace.step_index < 0:
		if intro >= 20:
			_fail(key, "could not reach the first step")
			break
		await _inspect(workspace, key + "/intro" + str(intro))
		workspace.press_primary()
		intro += 1
	# Inspect the starting layout of each step. Gameplay assertions live in tests.
	for i in work.steps.size():
		if i > 0:
			workspace._next_step()
		if not workspace.step:
			_fail(key, "missing step " + str(i))
			break
		await _inspect(workspace, key + "/" + str(i))
	workspace.queue_free()
	await get_tree().process_frame


func _settle() -> void:
	for i in 4:
		await get_tree().process_frame


func _inspect(workspace: ActivityWorkspace, key: String) -> void:
	await _settle()
	_screens += 1
	var board := workspace._board
	for button: BaseButton in workspace.find_children("*", "BaseButton", true, false):
		if not button.is_visible_in_tree():
			continue
		var rect := button.get_global_rect()
		var bounds := board.get_global_rect() if board.is_ancestor_of(button) else _page.get_global_rect()
		if not bounds.grow(2).encloses(rect) or minf(rect.size.x, rect.size.y) < 55:
			_fail(key, "small or clipped button %s %s" % [button.name, rect])
	if not workspace.step:
		return
	var pieces: Array[DragPiece] = []
	for c in workspace.step.get_children():
		if c is DragPiece and c.draggable and c.is_visible_in_tree():
			pieces.append(c)
	for i in pieces.size():
		var p := pieces[i]
		if not Rect2(Vector2.ZERO, ActivityStep.BOARD_SIZE).has_point(p.center()):
			_fail(key, "piece outside the board " + p.kind)
		# Story figures have their own illustrated hit masks.
		if p.illustrated_hit.is_valid():
			continue
		for j in range(i + 1, pieces.size()):
			var neighbour := pieces[j]
			if not neighbour.illustrated_hit.is_valid() and neighbour._has_point(neighbour.get_transform().affine_inverse() * p.center()):
				_fail(key, "%s covers %s" % [neighbour.kind, p.kind])
				break


func _fail(key: String, reason: String) -> void:
	_errors += 1
	printerr("FAIL %s %s %s" % [_mode, key, reason])
