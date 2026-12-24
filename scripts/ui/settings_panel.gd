class_name SettingsPanel
extends ModalPanel
## Comfort and accessibility settings the child or a grown-up can change.


func show_settings() -> void:
	painted_page(850, "desk")
	heading(tr("Settings"), "settings")
	_slider(tr("Text size"), "text_scale", 1.0, 1.6, 0.1)
	var read := _toggle(tr("Read words aloud"), "read_aloud")
	var note := UiStyle.label(_voice_note(read.button_pressed), "SmallLabel")
	content.add_child(note)
	read.toggled.connect(func(on: bool) -> void: note.text = _voice_note(on))
	_toggle(tr("Less motion"), "reduced_motion")
	content.add_child(UiStyle.toggle_row(tr("Easier dragging (pieces snap from farther away)"), Settings.get_value("snap_tolerance") > 60.0, func(on: bool) -> void: Settings.set_value("snap_tolerance", 90.0 if on else 56.0)))
	_choice(tr("Scenery"), "scenery_quality", [["auto", tr("Automatic")], ["high", tr("Full")], ["medium", tr("Balanced")], ["low", tr("Light (older tablets)")]])
	content.add_child(UiStyle.label(tr("Grass and trees change the next time the world loads."), "SmallLabel"))
	_slider(tr("All sound"), "volume_master", 0.0, 1.0, 0.05)
	_slider(tr("Nature sounds"), "volume_ambience", 0.0, 1.0, 0.05)
	_slider(tr("Music"), "volume_music", 0.0, 1.0, 0.05)
	_slider(tr("Piano & pads"), "volume_instruments", 0.0, 1.0, 0.05)
	_slider(tr("Little sounds"), "volume_effects", 0.0, 1.0, 0.05)
	_slider(tr("Reading voice"), "volume_voice", 0.0, 1.0, 0.05)
	var done := UiStyle.story_button(tr("Done"), true, "yes")
	done.pressed.connect(close)
	add_buttons([done])


func _voice_note(on: bool) -> String:
	if not on:
		return tr("This uses your device’s voice. Words stay on screen.")
	if not AudioService.has_voice():
		return tr("No English voice found on this device. You can still read along.")
	if preload("res://scripts/voice/voice_ranking.gd").could_be_softer(AudioService.voice_choices()):
		return tr("Hold a button to hear its words. A grown-up can find a softer voice in the Parent Garden.")
	return tr("Hold a button to hear its words.")


func _toggle(text: String, key: String) -> CheckButton:
	var row := UiStyle.toggle_row(text, Settings.get_value(key), func(on: bool) -> void: Settings.set_value(key, on))
	content.add_child(row)
	return row.get_child(1)


## A row of options for a setting with a few named values: [value, label] pairs.
func _choice(text: String, key: String, options: Array) -> void:
	var row := HBoxContainer.new()
	content.add_child(row)
	var l := UiStyle.label(text)
	l.custom_minimum_size.x = 220
	row.add_child(l)
	var pick := OptionButton.new()
	pick.custom_minimum_size.y = 64
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in options.size():
		pick.add_item(options[i][1], i)
		if options[i][0] == Settings.get_value(key):
			pick.select(i)
	pick.item_selected.connect(func(i: int) -> void: Settings.set_value(key, options[i][0]))
	row.add_child(pick)


func _slider(text: String, key: String, lo: float, hi: float, step: float) -> void:
	var row := HBoxContainer.new()
	content.add_child(row)
	var l := UiStyle.label(text)
	l.custom_minimum_size.x = 220
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = Settings.get_value(key)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size.y = 64
	# Only defer relayout while a pointer is dragging. Keys, the wheel and
	# controller buttons change the value without ever emitting drag_ended.
	s.drag_started.connect(func() -> void: s.set_meta("dragging", true))
	s.drag_ended.connect(func(_changed: bool) -> void:
		s.remove_meta("dragging")
		Settings.set_value(key, s.value))
	s.value_changed.connect(func(v: float) -> void:
		if key != "text_scale" or not s.has_meta("dragging"):
			Settings.set_value(key, v))
	row.add_child(s)
