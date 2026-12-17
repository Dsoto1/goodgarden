extends Control
## A short note to read with the real flowers or loaf still in view.

signal accepted
signal closed

var _from: Label
var _words: Label
var _later: Button
var _action: Icon.IconButton
var _hear: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var card := PanelContainer.new()
	add_child(card)
	card.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	card.anchor_left = 0.085
	card.anchor_right = 0.915
	card.offset_bottom = -22
	card.grow_vertical = GROW_DIRECTION_BEGIN
	var paper := UiStyle.card(Color("fff5dc"), 24)
	paper.border_color = Color("bf8c50")
	paper.content_margin_top = 12
	paper.content_margin_left = 30
	paper.content_margin_right = 30
	card.add_theme_stylebox_override("panel", paper)
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_theme_constant_override("separation", 8)
	var top := HBoxContainer.new()
	col.add_child(top)
	top.add_theme_constant_override("separation", 14)
	top.add_child(Seal.new())
	_from = UiStyle.label("", "HeadingLabel")
	_from.add_theme_color_override("font_color", Color("794028"))
	_from.size_flags_horizontal = SIZE_EXPAND_FILL
	_from.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_from)
	_hear = UiStyle.button(tr("Hear it"), false, "speaker")
	_hear.pressed.connect(func() -> void: AudioService.narrate(_spoken(), true))
	top.add_child(_hear)
	_words = UiStyle.label("", "PromptLabel")
	col.add_child(_words)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 16)
	col.add_child(buttons)
	_later = UiStyle.button(tr("Later"), false, "back")
	_later.pressed.connect(_close)
	buttons.add_child(_later)
	_action = UiStyle.button("", true, "yes") as Icon.IconButton
	buttons.add_child(_action)
	_action.pressed.connect(_use)


func read(sender: String, words: String, action := "", picture := "yes") -> void:
	_from.text = sender
	_words.text = words
	_later.visible = not action.is_empty()
	_action.kind = picture
	_action.text = action if _later.visible else tr("Done")
	_action.queue_redraw()
	_action.call_deferred("grab_focus")
	AudioService.narrate(_spoken())


func _spoken() -> String:
	var words := "%s. %s" % [_from.text, _words.text]
	if _later.visible:
		words += " " + (tr("%s or %s?") % [_action.text, _later.text])
	return words


func _use() -> void:
	if not _later.visible:
		_close()
	elif GameState.mode() == GameState.Mode.REFLECTION:
		accepted.emit()


func _close() -> void:
	if is_queued_for_deletion() or GameState.mode() != GameState.Mode.REFLECTION:
		return
	AudioService.stop_narration()
	queue_free()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if GameState.mode() != GameState.Mode.REFLECTION or is_queued_for_deletion():
		return
	if event.is_action_pressed("ui_cancel"):
		_close()
	elif event.is_action_pressed("interact"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused is Button and is_ancestor_of(focused):
			focused.pressed.emit()
		else:
			_use()
	else:
		return
	get_viewport().set_input_as_handled()


## Echo the little daisy stamped into the wax on the basket.
class Seal:
	extends Control

	func _init() -> void:
		custom_minimum_size = Vector2(62, 62)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		for i in 10:
			var p := c + Vector2.from_angle(i * TAU / 10) * 19
			draw_circle(p + Vector2(0, 3), 10, Color("8b3c32"), true, -1, true)
			draw_circle(p, 10, Color("cd543e"), true, -1, true)
		draw_circle(c, 23, Color("a53730"))
		draw_arc(c, 22, 0, TAU, 48, Color("f99869"), 1.6, true)
		for i in 6:
			var d := Vector2.from_angle(i * TAU / 6 + 0.2)
			draw_circle(c + d * 10, 5.8, Color("fff4d2"), true, -1, true)
		draw_circle(c, 6.5, Color("f9b536"), true, -1, true)
