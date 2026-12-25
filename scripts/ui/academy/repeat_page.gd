extends "res://scripts/ui/academy/academy_page.gd"
## The same thing again on some weekdays. args: id, days, weeks.

func build() -> void:
	var item: Dictionary = plan.items[args.id]
	title = "Again and again"
	icon = "calendar"
	own_words(self, item.title, "HeadingLabel")
	var days: Array = args.get_or_add("days", [Dates.weekday(item.date)])
	var weeks: int = args.get_or_add("weeks", 4)
	head(self, "On which days?")
	var week := flow()
	for n in 7:
		var d := (n + papers.rest.first) % 7
		chip(week, Dates.WEEKDAYS[d], d in days, func() -> void:
			if d in days:
				days.erase(d)
			else:
				days.append(d)
			desk.redraw())
	head(self, "For how long?")
	var long := flow()
	for w: int in [1, 2, 4, 8, 12]:
		chip(long, tr("%d weeks") % w if w > 1 else tr("1 week"), w == weeks, func() -> void:
			args.weeks = w
			desk.redraw())
	words(self, "Each one can be moved or changed by itself. Days kept free are passed over.", "SmallLabel")
	tap(flow(), "Put them in the plan", "yes", func() -> void:
		var n := plan.repeat(args.id, days, weeks, papers.rest)
		desk.back()
		desk.keep(plan, tr("%d more in the plan.") % n), true).disabled = days.is_empty()
