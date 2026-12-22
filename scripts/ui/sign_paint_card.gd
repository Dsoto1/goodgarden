class_name SignPaintCard
extends ModalPanel
## Paint a mended pen sign: one tap on a colour paints it at once, and "All
## done" keeps it; then the sign itself, out from behind the card, gives a
## small pop. As simple as the colours on a pet's card.

var sign: PenSign
var _board: PanelContainer
var _word: Label


func show_sign(target: PenSign) -> void:
	sign = target
	painted_page(740, "desk")
	content.add_child(UiStyle.label(tr("What colour will your sign be?"), "PromptLabel"))
	# The sign itself, painted as she taps (the world sign can be behind the card).
	var small := VBoxContainer.new()
	small.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	small.add_theme_constant_override("separation", -4)
	content.add_child(small)
	var animal := Icon.Glyph.new("sign_" + sign.shape, 96)
	animal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	small.add_child(animal)
	_board = PanelContainer.new()
	_board.custom_minimum_size = Vector2(260, 84)
	_board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_word = Label.new()
	_word.text = sign.shown_word()
	_word.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_word.add_theme_font_size_override("font_size", 44)
	_board.add_child(_word)
	small.add_child(_board)
	_show(sign.paint())
	WorldState.fact_changed.connect(_on_fact)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 12)
	var group := ButtonGroup.new()
	for c: Array in PenSign.COLORS:
		var b := UiStyle.story_button(tr(c[1]), false, "swatch_" + str(c[0]))
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(150, 72)
		var colour := str(c[0])
		b.pressed.connect(func() -> void:
			WorldState.set_fact("pens.%s.sign_color" % sign.pen_id, colour)
			Celebrate.pop(small, 1.1)
			AudioService.play("place")
			AudioService.narrate(tr(c[1])))
		row.add_child(b)
	content.add_child(row)
	var done := UiStyle.story_button(tr("All done"), true, "yes")
	done.pressed.connect(close)
	add_buttons([done], 0)
	closed.connect(func() -> void:
		if is_instance_valid(sign) and not sign.paint().is_empty():
			sign.show_fresh_paint())
	AudioService.narrate(tr("What colour will your sign be? Tap a colour."))


## Paints the little sign on the card like the one in the world.
func _show(colour: String) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.color(colour if not colour.is_empty() else "wood_light")
	box.set_corner_radius_all(6)
	box.set_border_width_all(4)
	box.border_color = Palette.color("wood_dark")
	_board.add_theme_stylebox_override("panel", box)
	_word.add_theme_color_override("font_color", PenSign.ink_on(colour))


func _on_fact(key: String, _value: Variant) -> void:
	if is_instance_valid(sign) and key == "pens.%s.sign_color" % sign.pen_id:
		_show(sign.paint())
