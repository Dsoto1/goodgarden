extends "res://scripts/ui/academy/academy_page.gd"
## The same thing again on some weekdays. args: id, days, weeks.

func build() -> void:
	var item: Dictionary = plan.items[args.id]
	title = "Repeat"
	own_words(card(), item.title, "PromptLabel")
	var days: Array = args.get_or_add("days", [Dates.weekday(item.date)])
	var weeks: int = args.get_or_add("weeks", 4)
	var on := card("Days")
	var week := flow(on)
	for n in 7:
		var d := (n + papers.rest.first) % 7
		chip(week, Dates.WEEKDAYS[d], d in days, func() -> void:
			if d in days:
				days.erase(d)
			else:
				days.append(d)
			desk.redraw())
	var span := card("For")
	var long := flow(span)
	for w: int in [1, 2, 4, 8, 12]:
		chip(long, tr("%d weeks") % w if w > 1 else tr("1 week"), w == weeks, func() -> void:
			args.weeks = w
			desk.redraw())
	small(span, "Each one can be moved or changed on its own. Days off are skipped.")
	foot("Add to schedule", func() -> void:
		var n := plan.repeat(args.id, days, weeks, papers.rest)
		desk.keep(plan, tr("%d added.") % n)
		desk.back(), "Repeat").disabled = days.is_empty()
