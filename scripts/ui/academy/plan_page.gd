extends "res://scripts/ui/academy/academy_page.gd"
## The schedule: a week with one day open, a month, or what has no day yet.
## Everything is a tap; nothing has to be dragged. args: view, month.

const VIEWS := [["week", "Week"], ["month", "Month"], ["open", "Unscheduled"]]


func build() -> void:
	title = "Schedule"
	var view: String = args.get_or_add("view", "week")
	var top := BoxContainer.new()
	top.vertical = Look.roomy()
	add_child(top)
	var views := flow(top)
	views.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for v: Array in VIEWS:
		chip(views, v[1] if v[0] != "open" else tr("Unscheduled (%d)") % plan.waiting().size(), v[0] == view, func() -> void:
			args.view = v[0]
			desk.redraw()).name = "View_" + v[0]
	match view:
		"week":
			var week := papers.rest.week_of(desk.day)
			turner(top, "%s – %s" % [Dates.short(week[0]), Dates.short(week[6])], _turn.bind(-7), _turn.bind(7), _today if not Dates.today() in week else Callable())
			_week(week)
			_one_day()
		"month":
			var first: String = args.get_or_add("month", Dates.month_start(desk.day))
			turner(top, Dates.month_words(first), turn_month.bind(-1), turn_month.bind(1))
			month(first, _month_marks, func(date: String) -> void:
				desk.day = date
				args.view = "week"
				desk.redraw(), desk.day)
			_ways(desk.day)
		"open":
			var box := list("No day set")
			for item in plan.waiting():
				item_row(box, item)
			if plan.waiting().is_empty():
				note(box, "Nothing here. Lessons you add without a day are kept in this list.")
			_ways("")


func _today() -> void:
	desk.day = Dates.today()
	desk.redraw()


func _turn(days: int) -> void:
	desk.day = Dates.add(desk.day, days)
	desk.redraw()


func _week(week: Array) -> void:
	var g := grid(7)
	for date: String in week:
		var there := plan.on(date).filter(func(i: Dictionary) -> bool: return i.state != "skipped")
		var done := there.filter(func(i: Dictionary) -> bool: return i.state == "done").size()
		var under := so_many(done, there.size()) if not there.is_empty() else tr("Off") if not papers.rest.is_learning(date) else "–"
		day_tile(g, date, "%s %d" % [Dates.WEEKDAYS[Dates.weekday(date)].left(3), int(date.right(2))], under, date == desk.day, func() -> void:
			desk.day = date
			desk.redraw())


func _month_marks(date: String) -> String:
	var n := plan.on(date).size()
	return so_many(0, n) if n > 0 else tr("Off") if date in papers.rest.free else " "


func _one_day() -> void:
	var date: String = desk.day
	var minutes := plan.minutes_on(date)
	var box := list(Dates.words(date), self, tr("About %d min") % minutes if minutes > 0 else "")
	box.name = "Day"
	var there := plan.on(date)
	for item in there:
		item_row(box, item)
	if there.is_empty():
		note(box, "Nothing scheduled." if papers.rest.is_learning(date) else "Day off.")
	_ways(date)


## Lessons are chosen in the library, one or several, and the way back leads
## here again.
func _ways(date: String) -> void:
	foot("Custom activity", func() -> void: desk.go("own", {"then": func(entry: Dictionary) -> void:
		plan.add(entry, date)
		desk.keep(plan, "Added.")}), "AddOwn", false)
	if not date.is_empty():
		foot("Move or copy", func() -> void: desk.go("week"), "WeekTools", false)
	foot("Add lesson", func() -> void:
		var day := day_words(date) if not date.is_empty() else tr("Unscheduled")
		desk.wish = {
			"words": tr("Adding to: %s") % (day_name(date) if not date.is_empty() else day),
			"button": tr("Add to %s") % day,
			"more": true, "back": "Done",
			"holds": func(id: String) -> bool: return plan.on(date).any(func(i: Dictionary) -> bool: return i.lesson == id) if not date.is_empty() else plan.waiting().any(func(i: Dictionary) -> bool: return i.lesson == id),
			"then": func(entry: Dictionary) -> void:
				plan.add(entry, date)
				desk.keep(plan, tr("“%s” added to %s.") % [Registry.lesson(entry.lesson).title, day]),
		}
		desk.go("lessons", {"find": {}, "deep": true}), "AddLesson")
