extends ModalPanel
## Distinct pictures let siblings recognise their garden before they can read.
signal choose(slot: int)
signal add_gardener(slot: int)
signal restart

const MARKS := ["seedling", "flower", "bird", "sun", "sheep", "fish"]


func show_gardens() -> void:
	open(740, Color("fff9ea"))
	content.add_child(UiStyle.label(tr("Whose garden is it?"), "HeadingLabel"))
	var vacant := 0
	var active := ""
	for slot in range(1, SaveService.GARDENS + 1):
		var info := SaveService.garden_info(slot)
		if info.is_empty():
			if vacant == 0:
				vacant = slot
			continue
		var label := tr("Garden %d") % slot
		if not str(info.get("name", "")).is_empty():
			label = info.name
		var here := slot == SaveService.active_slot()
		if here and not info.has("unavailable"):
			active = label
		var day := tr("Day %d") % info.day if info.has("day") else tr("Unable to open")
		var button := UiStyle.button("%s   ·   %s" % [label, day], here, MARKS[slot - 1])
		button.disabled = info.has("unavailable")
		button.pressed.connect(func() -> void:
			close()
			choose.emit(slot))
		content.add_child(button)
	if vacant:
		var add := UiStyle.button(tr("Add a gardener"), false, "heart")
		add.pressed.connect(func() -> void:
			close()
			add_gardener.emit(vacant))
		content.add_child(add)
	else:
		content.add_child(UiStyle.label(tr("All six gardens are in use.")))
	if not active.is_empty():
		var reset := UiStyle.button(tr("Restart %s’s garden…") % active, false, "lock")
		reset.pressed.connect(func() -> void:
			close()
			restart.emit())
		content.add_child(reset)
	var back := UiStyle.button(tr("Back"), false, "back")
	back.pressed.connect(close)
	add_buttons([back])
