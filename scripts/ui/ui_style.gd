class_name UiStyle
extends RefCounted
## Storybook UI theme, built in code so text size follows the accessibility
## setting everywhere. Buttons are large (generous touch targets) with a clear
## focus ring for keyboard and gamepad.

const INK := Color("3b2a1e")
const PAPER := Color("f7ecd3")
const PAPER_EDGE := Color("c9a675")
const FONT_PATH := "res://assets/third_party/fonts/eb_garamond/EBGaramond-wght.ttf"
## The few signs it doesn't have: a star, a tick, a sharp (tools/make_marks_font.py).
const MARKS_PATH := "res://assets/fonts/marks.ttf"

static var _font: Font


## EB Garamond (OFL) at a sturdy weight, like the mockup's storybook lettering.
static func font() -> Font:
	if _font == null:
		var base: FontFile = load(FONT_PATH)
		var v := FontVariation.new()
		v.base_font = base
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
		v.fallbacks = [load(MARKS_PATH) as Font]
		_font = v
	return _font
const LEAF := Color("6f9a52")
const LEAF_DARK := Color("4f7a3a")


## How much larger than the base sizes text is drawn: the grown-up's "Text
## size" setting, starting a little larger at the younger work level (about
## 5-7, beginning readers), and never more than the largest setting.
const YOUNGER_TEXT := 1.12
const MAX_TEXT := 1.6


static func text_scale() -> float:
	var level := YOUNGER_TEXT if Settings.get_value("work_level") == "younger" else 1.0
	return minf(float(Settings.get_value("text_scale")) * level, MAX_TEXT)


static func build_theme(factor: float) -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = roundi(26 * factor)
	t.set_constant("plain", "Button", 0) # pictures on buttons, also inside the grown-ups' plain pages
	t.set_color("font_color", "Label", INK)
	_variation(t, "PromptLabel", "Label", roundi(30 * factor))
	_variation(t, "SmallLabel", "Label", roundi(23 * factor))
	_variation(t, "TitleLabel", "Label", roundi(56 * factor))
	_variation(t, "HeadingLabel", "Label", roundi(32 * factor))
	_variation(t, "LetterLabel", "Label", roundi(28 * factor))

	t.set_stylebox("normal", "Button", _button_box(PAPER, PAPER_EDGE))
	t.set_stylebox("hover", "Button", _button_box(Color("fffaf0"), Color("c9a86e")))
	t.set_stylebox("pressed", "Button", _button_box(Color("efe3c6"), Color("b08d58")))
	t.set_stylebox("disabled", "Button", _button_box(Color("e9e4da"), Color("d6d0c4")))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(4)
	focus.border_color = Color("f1cf55")
	focus.set_corner_radius_all(14)
	focus.set_expand_margin_all(3)
	t.set_stylebox("focus", "Button", focus)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(state, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.69))

	t.set_type_variation("PrimaryButton", "Button")
	# The same small stitched patches can stretch to a long answer.
	t.set_type_variation("StoryButton", "Button")
	for kind in ["StoryButton", "PrimaryButton"]:
		var canvas := preload("res://scripts/ui/storybook.gd").art("teal" if kind == "PrimaryButton" else "cream")
		t.set_stylebox("normal", kind, _stitched(canvas, Color.WHITE))
		t.set_stylebox("hover", kind, _stitched(canvas, Color(1.1, 1.08, 1.02)))
		t.set_stylebox("pressed", kind, _stitched(canvas, Color(0.85, 0.82, 0.74)))
		t.set_stylebox("hover_pressed", kind, t.get_stylebox("pressed", kind))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(state, "PrimaryButton", Color.WHITE)

	# Shared stationery for names, private PIN fields and family letters:
	# lighter than the card, with a button's gold ring while somebody writes.
	var field := _button_box(Color("fffcf2"), Color("b78858"))
	field.shadow_size = 0
	field.content_margin_left = 16
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("read_only", "LineEdit", t.get_stylebox("disabled", "Button"))
	t.set_stylebox("focus", "LineEdit", focus)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color("765f4d"))
	t.set_color("caret_color", "LineEdit", Color("134e46"))
	t.set_constant("caret_width", "LineEdit", 2)
	t.set_color("selection_color", "LineEdit", Color("abd9ce"))
	t.set_color("font_selected_color", "LineEdit", INK)
	t.set_stylebox("panel", "PanelContainer", card(PAPER, 18))
	t.set_stylebox("panel", "Panel", card(PAPER, 18))
	t.set_color("font_color", "CheckBox", INK)
	t.set_color("font_color", "CheckButton", INK)
	t.set_color("font_hover_color", "CheckButton", INK)
	t.set_color("font_pressed_color", "CheckButton", INK)
	t.set_color("font_focus_color", "CheckButton", INK)
	t.set_color("font_hover_pressed_color", "CheckButton", INK)
	t.set_stylebox("focus", "CheckButton", focus)
	t.set_stylebox("focus", "HSlider", focus)
	return t


static func _variation(t: Theme, name: String, base: String, font_size: int) -> void:
	t.set_type_variation(name, base)
	t.set_font_size("font_size", name, font_size)


static func _stitched(canvas: Texture2D, tint: Color) -> StyleBoxTexture:
	var patch := StyleBoxTexture.new()
	patch.texture = canvas
	patch.modulate_color = tint
	patch.set_texture_margin_all(12)
	patch.texture_margin_left = 22
	patch.texture_margin_right = 22
	patch.set_content_margin_all(14)
	patch.content_margin_left = 24
	patch.content_margin_right = 24
	return patch


static func _button_box(fill: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(14)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.shadow_color = Color(0, 0, 0, 0.15)
	s.shadow_size = 3
	s.shadow_offset = Vector2(0, 2)
	return s


static func card(fill: Color, radius := 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = fill.darkened(0.18)
	s.set_border_width_all(3)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(20)
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 4)
	return s


## A button; `icon_kind` (see Icon.draw) adds a picture beside the words.
static func button(text: String, primary := false, icon_kind := "") -> Button:
	var b: Button = Button.new() if icon_kind.is_empty() else Icon.IconButton.new(icon_kind, text)
	b.text = text
	b.custom_minimum_size = Vector2(64, 60)
	if primary:
		b.theme_type_variation = "PrimaryButton"
	return b


static func story_button(words: String, primary := false, icon_kind := "") -> Button:
	var b := button(words, primary, icon_kind)
	if not primary:
		b.theme_type_variation = "StoryButton"
	return b


## Keep listen-only controls out of the way during silent play. Dialogue
## boxes can outlive a change to the reading preference in the pause menu.
static func read_button(text: String) -> Button:
	var b := story_button(text, false, "speaker")
	b.visible = AudioService.reading_enabled()
	AudioService.reading_changed.connect(b.set_visible)
	return b


## An on/off switch with its words beside it. The words wrap, so a long
## setting stays inside its card at any text size (a switch's own text
## can't wrap). The switch is the row's first child after the words.
static func toggle_row(text: String, on: bool, on_toggled: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var words := label(text)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(words)
	var c := CheckButton.new()
	c.custom_minimum_size = Vector2(80, 64)
	c.button_pressed = on
	c.set_meta(&"spoken", text)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.toggled.connect(on_toggled)
	row.add_child(c)
	# Let the scroll container cancel a swipe before changing a setting.
	# The switch remains the single keyboard focus target for this row.
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tap := Button.new()
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	tap.mouse_filter = Control.MOUSE_FILTER_PASS
	tap.pressed.connect(func() -> void: c.button_pressed = not c.button_pressed)
	words.add_child(tap)
	tap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return row


static func label(text: String, variation := "") -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not variation.is_empty():
		l.theme_type_variation = variation
	return l


## A centered modal card on a soft dimmed backdrop. Returns the content VBox.
static func modal(parent: Control, width := 640.0, fill := PAPER) -> VBoxContainer:
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.08, 0.06, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var card_panel := PanelContainer.new()
	card_panel.add_theme_stylebox_override("panel", card(fill, 22))
	card_panel.custom_minimum_size.x = width
	center.add_child(card_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card_panel.add_child(box)
	return box
