extends ModalPanel
## Distinct pictures let siblings recognise their garden before they can read.
signal choose(slot: int)
signal add_gardener(slot: int)
signal restart
signal any_day

const MARKS := ["seedling", "flower", "bird", "sun", "sheep", "fish"]


func show_gardens() -> void:
	painted_page(804, "desk")
	heading(tr("Whose garden is it?"), "tree")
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
		var button := UiStyle.story_button("%s   ·   %s" % [label, day], here, MARKS[slot - 1])
		button.disabled = info.has("unavailable")
		button.pressed.connect(func() -> void:
			close()
			choose.emit(slot))
		content.add_child(button)
	if vacant:
		var add := UiStyle.story_button(tr("Add a gardener"), false, "heart")
		add.pressed.connect(func() -> void:
			close()
			add_gardener.emit(vacant))
		content.add_child(add)
	else:
		content.add_child(UiStyle.label(tr("All six gardens are in use.")))
	# A grown-up's trial garden (scripts/trial_garden.gd) comes after the
	# children's own, once there is one.
	var trial := SaveService.garden_info(SaveService.TRIAL)
	if trial.has("day"):
		var visit := UiStyle.story_button(tr("Trial garden   ·   Day %d") % trial.day, false, "calendar")
		visit.name = "Trial"
		visit.pressed.connect(func() -> void:
			close()
			choose.emit(SaveService.TRIAL))
		content.add_child(visit)
	if not active.is_empty():
		var reset := UiStyle.story_button(tr("Restart %s’s garden…") % active, false, "lock")
		reset.pressed.connect(func() -> void:
			close()
			restart.emit())
		content.add_child(reset)
	var back := UiStyle.story_button(tr("Back"), false, "back")
	back.pressed.connect(close)
	var other := UiStyle.story_button(tr("Try any day…"), false, "lock")
	other.name = "AnyDay"
	other.pressed.connect(func() -> void:
		close()
		any_day.emit())
	add_buttons([other, back])
