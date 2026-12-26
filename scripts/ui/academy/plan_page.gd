extends "res://scripts/ui/academy/academy_page.gd"
## The planner: a week of days to tap, a whole month, or the open list for
## what has no day. Everything is a tap; nothing has to be dragged.
## args: view, month.

const VIEWS := [["day", "Day", "sun"], ["week", "Week", "journal"], ["month", "Month", "calendar"], ["open", "Open list", "box"]]


func build() -> void:
	title = "The plan"
	icon = "calendar"
	var view: String = args.get_or_add("view", "week")
	var top := grid(columns(4))
	for v: Array in VIEWS:
		var b := chip(top, v[1] if v[0] != "open" else tr("Open list (%d)") % plan.waiting().size(), v[0] == view, func() -> void:
			args.view = v[0]
			desk.redraw(), v[2])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.name = "View_" + v[0]
	match view:
		"day":
			_turner(day_name(desk.day), 1)
			_one_day()
		"week":
			_week()
			_one_day()
		"month":
			month(args.get("month", Dates.month_start(desk.day)), _month_marks, func(date: String) -> void:
				desk.day = date
				args.view = "week"
				desk.redraw(), desk.day)
			words(self, "A number is how many things are planned. Tap a day to open its week.", "SmallLabel")
		"open":
			words(self, "Things without a day. They wait here until somebody feels like one.", "SmallLabel")
			for item in plan.waiting():
				item_row(self, item)
			if plan.waiting().is_empty():
				words(self, "The open list is empty.")
			_ways("")


func _turner(said: String, days: int) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	add_child(line)
	tap(line, "Before", "back", _turn.bind(-days)).name = "Before"
	var middle := words(line, said)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if desk.day != Dates.today():
		tap(line, "Today", "sun", func() -> void:
			desk.day = Dates.today()
			desk.redraw()).name = "ToToday"
	tap(line, "After", "next", _turn.bind(days)).name = "After"


func _turn(days: int) -> void:
	desk.day = Dates.add(desk.day, days)
	desk.redraw()


func _week() -> void:
	var week := papers.rest.week_of(desk.day)
	_turner("%s – %s" % [Dates.short(week[0]), Dates.short(week[6])], 7)
	var g := grid(7)
	g.add_theme_constant_override("h_separation", 5)
	for date: String in week:
		var there := plan.on(date)
		var ahead := there.filter(func(i: Dictionary) -> bool: return i.state != "skipped").size()
		var under := tr("%d min") % plan.minutes_on(date) if ahead > 0 else (tr("free") if not papers.rest.is_learning(date) else " ")
		day_tile(g, date, "%s %d" % [Dates.WEEKDAYS[Dates.weekday(date)].left(3), int(date.right(2))], ("%d\n" % ahead if ahead > 0 else "–\n") + under, date == desk.day, func() -> void:
			desk.day = date
			desk.redraw())


func _month_marks(date: String) -> String:
	var n := plan.on(date).size()
	return str(n) if n > 0 else (tr("free") if date in papers.rest.free else " ")


func _one_day() -> void:
	var date: String = desk.day
	var box := card()
	var line := HBoxContainer.new()
	box.add_child(line)
	head(line, Dates.words(date)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var minutes := plan.minutes_on(date)
	if minutes > 0:
		var about := words(line, tr("about %d min in all") % minutes, "SmallLabel")
		about.autowrap_mode = TextServer.AUTOWRAP_OFF
	var there := plan.on(date)
	if there.is_empty():
		words(box, "Nothing planned. The valley is open as always." if papers.rest.is_learning(date) else "A day kept free. The valley is open as always.", "SmallLabel")
	for item in there:
		item_row(box, item)
	_ways(date, box)


## Lessons are chosen in the library, one or several, and the way back leads
## here again.
func _ways(date: String, into: Control = self) -> void:
	foot("Add a lesson", "book", func() -> void:
		var day := tr("for %s") % day_words(date) if not date.is_empty() else tr("on the open list")
		desk.wish = {
			"words": tr("Choose what you like %s. You can add more than one.") % day,
			"button": tr("Add for %s") % day_words(date) if not date.is_empty() else tr("Add to the open list"),
			"more": true, "back": "Back to the plan",
			"holds": func(id: String) -> bool: return plan.on(date).any(func(i: Dictionary) -> bool: return i.lesson == id),
			"then": func(entry: Dictionary) -> void:
				plan.add(entry, date)
				desk.keep(plan, tr("“%s” is in the plan %s.") % [Registry.lesson(entry.lesson).title, day]),
		}
		desk.go("lessons", {"find": {}, "deep": true}), "AddLesson")
	var do := flow(into)
	tap(do, "Something of our own", "home", func() -> void: desk.go("own", {"then": func(entry: Dictionary) -> void:
		plan.add(entry, date)
		desk.keep(plan, "Added.")})).name = "AddOwn"
	if not date.is_empty():
		tap(do, "Move or copy…", "restart", func() -> void: desk.go("week")).name = "WeekTools"
