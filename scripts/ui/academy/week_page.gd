extends "res://scripts/ui/academy/academy_page.gd"
## What can be done with a whole day or week at once.

const Report := preload("res://scripts/academy/learning_report.gd")


func build() -> void:
	title = "This day and this week"
	icon = "settings"
	var date: String = desk.day
	var start: String = Dates.week_start(date, papers.rest.first)
	var one := card()
	head(one, Dates.words(date))
	var free: bool = date in papers.rest.free
	one.add_child(UiStyle.toggle_row(tr("Keep this day free (a holiday, a birthday, a rest)"), free, func(on: bool) -> void:
		papers.rest.set_free(date, on)
		desk.keep_papers("Kept.")))
	var day_do := flow(one)
	tap(day_do, "Copy this day to…", "journal", func() -> void: ask_day("Copy it to which day?", func(to: String) -> void:
		var n := plan.copy_day(date, to)
		desk.day = to
		desk.keep(plan, tr("%d things copied.") % n)
		desk.go("plan"), date)).disabled = plan.on(date).is_empty()

	var all := card()
	var empty := range(7).all(func(n: int) -> bool: return plan.on(Dates.add(start, n)).is_empty())
	head(all, tr("The week of %s") % Dates.words(start))
	var do := flow(all)
	tap(do, "Copy to the next week", "next", func() -> void:
		var n := plan.copy_week(start, Dates.add(start, 7))
		desk.day = Dates.add(start, 7)
		desk.keep(plan, tr("%d things copied.") % n)
		desk.go("plan")).disabled = empty
	tap(do, "Save the week as a page to print", "letter", func() -> void:
		var where := Report.give(Report.week_html(Report.week_sheet(child, plan, papers.rest, start)), "week-%s-%s" % [child.name, start])
		desk.say(tr("Saved %s") % where if not where.is_empty() else tr("This couldn’t be saved on this device."))).disabled = empty
	field(all, "Keep the shape of this week to use again. What shall it be called?", args.get("name", ""), Plan.TITLE, func(t: String) -> void: args.name = t, "Our ordinary week")
	tap(flow(all), "Keep this week", "box", func() -> void:
		var id := papers.keep_week(args.get("name", ""), plan, start)
		if id.is_empty():
			desk.say(tr("Give it a name first."))
			return
		args.name = ""
		desk.keep_papers("Kept.")
		desk.redraw()).disabled = empty

	if papers.templates.is_empty():
		return
	head(self, "Weeks kept to use again")
	words(self, "Using one adds to what is already planned. Days kept free are passed over.", "SmallLabel")
	for t: Dictionary in papers.templates:
		var many: int = t.days.reduce(func(sum: int, d: Array) -> int: return sum + d.size(), 0)
		var line := row(self, t.title, tr("%d things") % many, "journal", _use.bind(t, start), CARD, true)
		tap(line, "Use", "yes", _use.bind(t, start))
		tap(line, "Remove", "", func() -> void: _confirm(tr("Let go of “%s”? Plans made from it stay.") % t.title, func() -> void:
			papers.remove_template(t.id)
			desk.keep_papers("Removed.")
			desk.redraw()))


func _use(t: Dictionary, start: String) -> void:
	var n := papers.use_week(t.id, plan, start)
	desk.keep(plan, tr("%d things added.") % n)
	desk.go("plan")
