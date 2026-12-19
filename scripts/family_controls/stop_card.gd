extends ModalPanel
## "That's all the playtime for today." Shown at a calm moment once the
## garden is saved. Back and Pause don't close it: resting, or a grown-up
## adding time, are the only ways on.

signal rest
signal grown_up


func show_stop() -> void:
	open(560)
	var sun := Icon.Glyph.new("moon", 64)
	sun.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(sun)
	var message := tr("That's all the playtime for today. Your garden is saved and will be waiting for you.")
	content.add_child(UiStyle.label(message, "PromptLabel"))
	var grown := UiStyle.button(tr("A grown-up can add time"), false, "lock")
	grown.pressed.connect(func() -> void: grown_up.emit())
	var yes := UiStyle.button(tr("Rest now"), true, "yes")
	yes.pressed.connect(func() -> void:
		close()
		rest.emit())
	add_buttons([grown, yes], 1)
	AudioService.narrate(message)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
