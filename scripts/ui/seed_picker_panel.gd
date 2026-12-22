class_name SeedPickerPanel
extends ModalPanel
## Every seed pouch has its own picture, including on the first visit.


func show_seeds(kinds: Array, on_pick: Callable) -> void:
	painted_page(906, "desk")
	heading(tr("Which seeds will you plant?"), "seedling")
	var row := GridContainer.new()
	row.columns = mini(4, maxi(1, kinds.size()))
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 12)
	for kind: String in kinds:
		var words := tr(SeedGarden.KINDS[kind][0]).capitalize()
		var b := Icon.Tile.new(kind, words)
		b.set_meta(&"spoken", words)
		b.custom_minimum_size = Vector2(208, 176)
		b.pressed.connect(func() -> void:
			close()
			on_pick.call(kind))
		row.add_child(b)
	content.add_child(row)
	var back := UiStyle.story_button(tr("Not now"), false, "back")
	back.pressed.connect(close)
	add_buttons([back], 0).alignment = BoxContainer.ALIGNMENT_CENTER
	AudioService.narrate(tr("Which seeds will you plant?"))
