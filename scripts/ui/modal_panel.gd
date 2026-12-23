class_name ModalPanel
extends Control
## Base for full-screen cards (letter, journal, map, menus). Pushes the MENU
## mode while open so the avatar and camera wait, and closes on Pause/Back.

signal closed

var content: VBoxContainer
var _mode_pushed := false
var _desk := false
var _button_rows: Array[Control] = []


func open_surface() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.push_mode(GameState.Mode.MENU)
	_mode_pushed = true
	AudioService.play("page")


func open(width := 680.0, fill := UiStyle.PAPER) -> VBoxContainer:
	open_surface()
	content = UiStyle.modal(self, width, fill)
	_fit_to_screen.call_deferred()
	return content


## Replace the dim layer with a painted backdrop. The live controls,
## scroll area and focus order stay the same as on any other card.
func painted_page(width: float, piece: String, fill := UiStyle.PAPER) -> void:
	open(width, fill)
	# Keep opaque paper behind the artwork, even during a texture reload.
	# With the 3D view asleep, a transparent dimmer shows the grey clear colour.
	var paper := get_child(0) as ColorRect
	if paper:
		paper.color = Color("fff1d4")
	var story := preload("res://scripts/ui/storybook.gd")
	var backdrop := story.Board.new()
	backdrop.texture = story.art(piece)
	story.place(self, backdrop, 0, 0, 1, 1)
	move_child(backdrop, 1)
	_desk = piece == "desk"
	if _desk or piece == "letter":
		var border := StyleBoxEmpty.new()
		border.set_content_margin_all(12)
		content.get_parent().add_theme_stylebox_override("panel", border)


## Combine a heading and its painted stamp in a single centered line.
func heading(words: String, kind: String) -> Label:
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 12)
	line.add_child(Icon.Glyph.new(kind, 48))
	var title := UiStyle.label(words, "HeadingLabel")
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("134e46"))
	line.add_child(title)
	content.add_child(line)
	return title


## Call after replacing a card's contents (the grown-ups' page after its gate),
## so the new contents are fitted to the screen too.
func refit() -> void:
	_fit_to_screen.call_deferred()


## With large text a card can be taller than the screen. Then everything but
## its buttons scrolls, so "Keep it", "Close" and the like stay in view.
func _fit_to_screen() -> void:
	if not is_inside_tree() or content == null:
		return
	# Wrapped labels report a tall height until they have been laid out at
	# their real width, so measure once the card has had a frame to settle.
	await get_tree().process_frame
	if not is_inside_tree() or content == null:
		return
	_button_rows = _button_rows.filter(func(r: Control) -> bool: return is_instance_valid(r) and not r.is_queued_for_deletion())
	var card := content.get_parent() as Control
	var room := get_viewport_rect().size.y * 0.85 if _desk else get_viewport_rect().size.y - 24.0
	if card.get_combined_minimum_size().y <= room or content.has_node("FitScroll"):
		return
	var scroll := ScrollContainer.new()
	scroll.name = "FitScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	if _desk:
		var rail := scroll.get_v_scroll_bar()
		for state in ["scroll","scroll_focus","grabber","grabber_highlight","grabber_pressed"]:
			var paint := StyleBoxFlat.new()
			paint.bg_color = Color("eed8b3") if state.begins_with("scroll") else Color("aa692f")
			paint.set_corner_radius_all(6)
			paint.set_content_margin_all(6)
			rail.add_theme_stylebox_override(state,paint)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", content.get_theme_constant("separation"))
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Room on the right so words never run under the scroll bar.
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 18)
	pad.add_child(inner)
	scroll.add_child(pad)
	for c in content.get_children():
		if c.is_queued_for_deletion():
			continue
		if not c in _button_rows:
			content.remove_child(c)
			inner.add_child(c)
	content.add_child(scroll)
	content.move_child(scroll, 0)
	# Only as tall as what it holds, so a card that just overflows doesn't
	# grow a stretch of empty paper above its buttons.
	var spare := room - card.get_combined_minimum_size().y
	scroll.custom_minimum_size.y = maxf(minf(spare, inner.get_combined_minimum_size().y), 120.0)


func close() -> void:
	if _mode_pushed:
		_mode_pushed = false
		GameState.pop_mode(GameState.Mode.MENU)
	AudioService.stop_narration()
	closed.emit()
	queue_free()


## Adds a row of buttons; the one at `focus_index` (default: the last) starts selected.
func add_buttons(buttons: Array, focus_index := -1) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	content.add_child(row)
	_button_rows.append(row)
	for b: Button in buttons:
		row.add_child(b)
	if buttons.size() > 0:
		_focus_button.call_deferred(buttons[focus_index])
	return row


func _focus_button(button: Button) -> void:
	# The reader may already have turned the page before layout finishes.
	if is_instance_valid(button) and button.is_visible_in_tree() and not button.is_queued_for_deletion():
		button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
