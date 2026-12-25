extends "res://scripts/ui/academy/academy_page.gd"
## How this child learns with the garden, and which days the family keeps.
## Changing any of it loses nothing: plans and records stay.

const MODES := [
	["village", "Village Life", "village", "The garden as it is. Your child chooses, and nothing is planned unless you want it."],
	["guided", "Guided Garden", "seedling", "You choose subjects that matter to you and get ideas for them, beside ordinary village life."],
	["homeschool", "Homeschool", "book", "You put lessons and units together for each day, as closely or as loosely as you like."],
]


func build() -> void:
	title = "Choices"
	icon = "settings"
	head(self, tr("How %s learns here") % child.name)
	for m: Array in MODES:
		row(self, m[1], tr(m[3]), m[2], func() -> void:
			plan.mode = m[0]
			desk.keep(plan, "Plans and records stay as they are.")
			desk.redraw(), CHOSEN if plan.mode == m[0] else CARD)
	var likes := card()
	head(likes, "What matters most to you now")
	words(likes, "This only steers the ideas on the first page.", "SmallLabel")
	var strands := flow(likes)
	for s: String in Registry.STRANDS:
		chip(strands, Registry.strand_name(s), s in plan.priorities, func() -> void:
			if s in plan.priorities:
				plan.priorities.erase(s)
			else:
				plan.priorities.append(s)
			desk.keep()
			desk.redraw())
	var levels := card()
	head(levels, "A level for each subject")
	words(levels, tr("%s plays at “%s”. Lessons you plan can be easier or harder in one subject. The garden itself keeps its own setting.") % [child.name, Registry.level_name(child.level)], "SmallLabel")
	for s: Array in Registry.SUBJECTS:
		if s[0] == "bible":
			continue # a story has no level
		var line := HBoxContainer.new()
		levels.add_child(line)
		var name_of := words(line, s[1])
		name_of.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_of.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var now: String = plan.placement.get(s[0], "")
		tap(line, "Like the garden" if now.is_empty() else Registry.level_name(now), s[2], func() -> void:
			ask(s[1], [["", "Like the garden"]] + Registry.LEVELS, now, func(level: String) -> void:
				if level.is_empty():
					plan.placement.erase(s[0])
				else:
					plan.placement[s[0]] = level
				desk.keep())).name = "Level_" + s[0]
	var days := card()
	head(days, "Days your family learns on")
	words(days, "For all your children. Other days stay free, and you can still plan something on them.", "SmallLabel")
	var week := flow(days)
	for n in 7:
		var d := (n + papers.rest.first) % 7
		chip(week, Dates.WEEKDAYS[d], d in papers.rest.learning, func() -> void:
			papers.rest.set_weekday(d, not d in papers.rest.learning)
			desk.keep_papers()
			desk.redraw())
	var first := flow(days)
	for f: Array in [[0, "Weeks begin on Monday"], [6, "Weeks begin on Sunday"]]:
		chip(first, f[1], papers.rest.first == f[0], func() -> void:
			papers.rest.first = f[0]
			desk.keep_papers()
			desk.redraw())
	words(self, "Plans and records are kept on this device, beside the gardens. They aren’t part of a garden’s backup yet, so save a page to print from Records if you want to keep them elsewhere.", "SmallLabel")
