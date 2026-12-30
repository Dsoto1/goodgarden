extends "res://scripts/ui/academy/academy_page.gd"
## Behind the parent gate. The decision belongs to this child and this subject.

const BoardSkills := preload("res://scripts/learning/board_skills.gd")


func build() -> void:
	title = "Level suggestions"
	var offers := Suggestions.review(child, plan)
	if offers.is_empty():
		words(card(), "There are no new suggestions right now.")
		return
	var shelf: String = args.get("shelf", "")
	if not offers.has(shelf):
		shelf = offers.keys()[0]
	if offers.size() > 1:
		var tabs := flow()
		for s: Array in Registry.SUBJECTS:
			if offers.has(s[0]):
				chip(tabs, s[3], shelf == s[0], func() -> void:
					args.shelf = s[0]
					desk.redraw()).name = "Review_" + s[0]
	var offer: Dictionary = offers[shelf]
	var name_of := tr(Registry.subject_name(shelf))
	var level := tr(Registry.level_short(offer.current))
	var next := tr(Registry.level_short(offer.next))
	var panel := card("", self, Look.TINT)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	panel.add_child(line)
	subject_tree(line, shelf, 112)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(info)
	words(info, tr("Try %s for %s?") % [tr(Registry.level_name(offer.next)), name_of], "PromptLabel")
	own_words(info, tr("%s finished %d activities at %s without in-game hints across %d garden days.") % [child.name, offer.examples.size(), level, offer.days])
	small(panel, tr("Only the %s setting would change. You can switch back at any time.") % name_of)
	var actions := flow(panel)
	tap(actions, tr("Keep %s") % level, _decide.bind(false, child.key, shelf, offer.current, offer.next)).name = "KeepLevel"
	tap(actions, tr("Use %s") % next, _decide.bind(true, child.key, shelf, offer.current, offer.next), "PrimaryButton").name = "UseLevel"
	var board := Content.get_activity(offer.changed)
	var here := BoardSkills.of(board.steps_at(offer.current))
	var ahead := BoardSkills.of(board.steps_at(offer.next))
	var description := tr("Try the %s version without recording progress.") % next
	for task: String in ahead:
		if task not in here:
			description = tr("%s adds %s. Preview won’t record progress.") % [next, task]
			break
	var sample := setting(list(), Registry.lesson(offer.changed).title, description)
	tap(sample, "Preview", func() -> void: desk.practise(offer.changed, offer.next, false)).name = "PreviewLevel"
	var seen := list("What the garden noticed", self, "  ·  ".join(Registry.skill_words(offer.skills)))
	for example: Dictionary in offer.examples:
		var id: String = example.id
		var lesson := Registry.lesson(id)
		row(seen, lesson.title, tr("Garden day %d") % example.day, func() -> void: desk.go("lesson", {"id": id}))
	small(self, "The garden can’t tell if someone helped off screen. If you keep this level, the next suggestion will use fresh work.")


func _decide(move_up: bool, key: String, shelf: String, current: String, next: String) -> void:
	# Taps are deferred. A second tap or a child switch must never place a sibling.
	if not is_inside_tree() or desk.page != self or child.key != key or plan.status == "newer" or plan.placement.get(shelf, child.level) != current:
		return
	plan.reviewed[shelf] = child.day
	if move_up:
		plan.place(shelf, next)
	var message := tr("%s now uses %s.") if move_up else tr("%s stays at %s.")
	desk.keep(plan, message % [tr(Registry.subject_name(shelf)), tr(Registry.level_short(next if move_up else current))])
	desk.back()
