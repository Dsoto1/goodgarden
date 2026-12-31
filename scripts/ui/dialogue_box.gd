class_name DialogueBox
extends Control
## Conversation panel at the bottom of the screen. Shows who is speaking, the
## line, and either a Next button or the child's choices.

const Story := preload("res://scripts/ui/storybook.gd")
var _portrait: TextureRect
var _tab: PanelContainer
var _panel: PanelContainer
var _name: Label
var _text: Label
var _choices: BoxContainer
var _choice_words: Array = []
var _spoken_text := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 24
	_panel.offset_right = -24
	_panel.offset_bottom = -20
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.gui_input.connect(_on_panel_input)
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_panel.add_child(row)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.custom_minimum_size = Vector2(210, 210)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	_tab = PanelContainer.new()
	_name = UiStyle.label("", "HeadingLabel")
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_name.add_theme_color_override("font_color", Color("fff6d7"))
	_tab.add_child(_name)
	top.add_child(_tab)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var hear := UiStyle.read_button(tr("Hear it"))
	hear.focus_mode = Control.FOCUS_NONE
	hear.pressed.connect(func() -> void: AudioService.narrate(_spoken_line(), true))
	top.add_child(hear)
	_text = UiStyle.label("", "PromptLabel")
	col.add_child(_text)
	_choices = BoxContainer.new()
	_choices.alignment = BoxContainer.ALIGNMENT_END
	_choices.add_theme_constant_override("separation", 12)
	row.add_child(_choices)
	_choices.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	visible = false
	Dialogue.line_shown.connect(_on_line)
	Dialogue.conversation_ended.connect(func(_id: String) -> void:
		visible = false
		_portrait.texture = null
		AudioService.stop_narration())


func _paper(piece: String, horizontal: int, vertical: int) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = Story.art(piece)
	style.set_content_margin_all(horizontal)
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	return style


func _on_line(line: Dictionary) -> void:
	if not visible:
		_panel.add_theme_stylebox_override("panel", _paper("paper", 60, 43))
		_tab.add_theme_stylebox_override("panel", _paper("ribbon", 46, 12))
	visible = true
	var speaker := str(line.get("speaker", ""))
	_portrait.texture = Story.portrait(speaker) if UiStyle.text_scale() <= 1.3 else null
	_portrait.visible = _portrait.texture != null
	_tab.visible = not str(line.name).is_empty()
	_text.add_theme_font_size_override("font_size", roundi(36 * UiStyle.text_scale()))
	_name.text = line["name"]
	_spoken_text = line["text"]
	_text.text = preload("res://scripts/ui/greeting_words.gd").opening(_spoken_text) if line.get("greeting", false) else _spoken_text
	var choices: Array = line["choices"]
	_choice_words = choices.duplicate()
	AudioService.narrate(_spoken_line())
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()
	var simple := choices.is_empty() and str(line.get("reply", "")).is_empty()
	var holder := _portrait.get_parent() if simple else _text.get_parent()
	if _choices.get_parent() != holder:
		_choices.reparent(holder, false)
	_choices.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_choices.vertical = false
	if choices.is_empty():
		# The child's own words where there are any ("Hello, Miriam!").
		var reply := str(line.get("reply", ""))
		var next := Story.hit(tr("Next")) if simple else UiStyle.story_button(reply, true, "talk")
		if simple:
			next.custom_minimum_size = Vector2(142, 142)
			var arrow := TextureRect.new()
			arrow.texture = Story.art("arrow")
			arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			arrow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			Story.place(next, arrow, 0, 0, 1, 1)
		next.pressed.connect(Dialogue.advance)
		_choices.add_child(next)
		_focus.call_deferred(next)
	else:
		for i in choices.size():
			# Plain replies use yes and later. Work choices have their own pictures.
			var icon := "talk"
			if choices.size() == 2:
				icon = "yes" if i == 0 else "back"
			elif choices.size() > 2 and i == choices.size() - 1:
				icon = "back"
			var icons: Array = line.get("icons", [])
			if i < icons.size() and not icons[i].is_empty():
				icon = icons[i]
			var b := UiStyle.story_button(choices[i], i == 0, icon)
			b.pressed.connect(Dialogue.choose.bind(i))
			_choices.add_child(b)
			if i == 0:
				_focus.call_deferred(b)
	if not simple:
		# Leave both replies within reach, including the longer first
		# greeting of the day. Stack only when a single row would run off.
		var room := size.x - 48 - 120 - (228 if _portrait.visible else 0)
		var needed := 0.0
		for button: Button in _choices.get_children():
			var points := button.get_theme_font_size("font_size")
			while points > 22 and button.get_combined_minimum_size().x > room:
				points -= 1
				button.add_theme_font_size_override("font_size", points)
			needed += button.get_combined_minimum_size().x + 12
		_choices.vertical = needed - 12 > room


func _focus(button: Button) -> void:
	if is_instance_valid(button) and button.is_visible_in_tree():
		button.grab_focus()


## The line, followed by the answers the child can pick, so a child who can't
## read hears the choices as well as the question.
func _spoken_line() -> String:
	if _choice_words.is_empty():
		return _spoken_text
	return "%s  %s" % [_spoken_text, tr(" Or: ").join(_choice_words.map(func(c: Variant) -> String: return str(c)))]


func _on_panel_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Dialogue.advance()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("interact"):
		var f := get_viewport().gui_get_focus_owner()
		if f is Button and _choices.is_ancestor_of(f):
			(f as Button).pressed.emit()
		else:
			Dialogue.advance()
		get_viewport().set_input_as_handled()
