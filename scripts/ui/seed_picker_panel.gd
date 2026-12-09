class_name SeedPickerPanel
extends ModalPanel
## Choosing which seeds to plant in a bed of the home garden: one button for
## each kind the child has found.


func show_seeds(kinds: Array, on_pick: Callable) -> void:
	open(560)
	content.add_child(UiStyle.label(tr("Which seeds will you plant?"), "PromptLabel"))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 10)
	for kind: String in kinds:
		var b := UiStyle.button(tr(SeedGarden.KINDS[kind][0]).capitalize(), false, "seedling")
		b.pressed.connect(func() -> void:
			close()
			on_pick.call(kind))
		row.add_child(b)
	content.add_child(row)
	var back := UiStyle.button(tr("Not now"), false, "back")
	back.pressed.connect(close)
	add_buttons([back], 0)
	AudioService.narrate(tr("Which seeds will you plant?"))
