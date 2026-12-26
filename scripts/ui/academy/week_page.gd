extends "res://scripts/ui/academy/academy_page.gd"
## Everything that can be done with a whole day or week at once: move it, push
## it back, copy it, keep it free, print it, keep its shape. args: name.

const Report := preload("res://scripts/academy/learning_report.gd")


func build() -> void:
	title = "Move or copy"
	var date: String = desk.day
	var one := card(Dates.words(date))
	var ahead := _ahead(date)
	var next: String = papers.rest.next(Dates.add(date, 1))
	var moves := flow(one)
	if not ahead.is_empty():
		tap(moves, tr("Move all to %s") % day_words(next), _move.bind(next)).name = "MoveNext"
		tap(moves, "Move to a day", func() -> void: ask_day("Move to which day?", _move, date)).name = "MoveDay"
	if not plan.on(date).is_empty():
		tap(moves, "Copy to a day", func() -> void: ask_day("Copy to which day?", func(to: String) -> void:
			var n := plan.copy_day(date, to)
			desk.keep(plan, tr("%d copied.") % n)
			_open(to), date)).name = "CopyDay"
		_for_another(moves, "Copy day to %s", func(theirs: Plan) -> int: return plan.copy_day(date, date, theirs)).name = "DayFor"
	else:
		moves.hide()
	var free: bool = date in papers.rest.free
	toggle(list(), "Day off", free, _keep_free, "Nothing is scheduled automatically on a day off.").name = "Free"
	var later := plan.items.values().filter(func(i: Dictionary) -> bool: return i.state == "planned" and i.date >= date and not i.date.is_empty() and i.series.is_empty())
	if not later.is_empty():
		var push := card("Shift the schedule")
		small(push, tr("Everything from %s on moves one learning day later. Repeating activities keep their weekday.") % day_words(date))
		tap(flow(push), "Move everything a day later", func() -> void:
			var n := plan.push_back(date, papers.rest)
			desk.keep(plan, tr("%d moved.") % n)
			_open(date)).name = "PushBack"

	var start: String = Dates.week_start(date, papers.rest.first)
	var empty := range(7).all(func(n: int) -> bool: return plan.on(Dates.add(start, n)).is_empty())
	var all := card(tr("Week of %s") % Dates.words(start))
	var do := flow(all)
	tap(do, "Copy to next week", func() -> void:
		var n := plan.copy_week(start, Dates.add(start, 7))
		desk.keep(plan, tr("%d copied.") % n)
		_open(Dates.add(start, 7))).disabled = empty
	if not empty:
		_for_another(do, "Copy week to %s", func(theirs: Plan) -> int: return plan.copy_week(start, start, theirs)).name = "WeekFor"
	tap(do, "Print week", func() -> void:
		var where := Report.give(Report.week_html(Report.week_sheet(child, plan, papers.rest, start)), "week-%s-%s" % [child.name, start])
		desk.say(tr("Saved %s") % where if not where.is_empty() else tr("Couldn’t save on this device."))).disabled = empty
	if not empty:
		field(all, "Save as template", args.get("name", ""), Plan.TITLE, func(t: String) -> void: args.name = t, "Template name")
		tap(flow(all), "Save template", func() -> void:
			var id := papers.keep_week(args.get("name", ""), plan, start)
			if id.is_empty():
				desk.say(tr("Enter a name first."))
				return
			args.name = ""
			desk.keep_papers("Template saved.")
			desk.redraw()).name = "KeepWeek"

	if papers.templates.is_empty():
		return
	var kept := list("Week templates", self, "Applying one adds to this week and skips days off.")
	for t: Dictionary in papers.templates:
		var many: int = t.days.reduce(func(sum: int, d: Array) -> int: return sum + d.size(), 0)
		var line := row(kept, t.title, tr("%d activities") % many, _use.bind(t, start), true)
		tap(line, "Apply", _use.bind(t, start))
		tap(line, "Delete", func() -> void:
			papers.remove_template(t.id)
			desk.keep_papers("Template deleted.")
			desk.redraw())


func _ahead(date: String) -> Array:
	return plan.on(date).filter(func(i: Dictionary) -> bool: return i.state == "planned")


func _open(date: String) -> void:
	desk.day = date
	desk.go("plan")


func _move(to: String) -> void:
	if to == desk.day:
		return
	var n := plan.move_day(desk.day, to)
	desk.keep(plan, tr("%d moved to %s.") % [n, day_words(to)])
	_open(to)


## A free day that still has something planned asks what shall become of it.
func _keep_free(on: bool) -> void:
	var date: String = desk.day
	papers.rest.set_free(date, on)
	desk.keep_papers("Saved.")
	var ahead := _ahead(date)
	if not on or ahead.is_empty():
		return
	var next: String = papers.rest.next(Dates.add(date, 1))
	confirm(tr("This day has lessons scheduled. Move them to %s?") % day_words(next), "Move", "Leave", func() -> void: _move(next))


## Hands a day or a week to a brother or sister as well.
func _for_another(into: Control, said: String, copy: Callable) -> Button:
	var others: Array = desk.children.filter(func(c: Dictionary) -> bool: return c.key != child.key)
	var give := func(one: Dictionary) -> void:
		var theirs: Plan = desk.plan_of(one)
		var n: int = copy.call(theirs)
		desk.keep(theirs, tr("%d copied to %s.") % [n, one.name])
		desk.redraw()
	var b := tap(into, tr(said) % (others[0].name if others.size() == 1 else tr("another child")), func() -> void:
		if others.size() == 1:
			give.call(others[0])
		else:
			ask("Copy to which child?", others.map(func(c: Dictionary) -> Array: return [c, c.name]), null, give))
	b.visible = not others.is_empty()
	return b


func _use(t: Dictionary, start: String) -> void:
	var n := papers.use_week(t.id, plan, start)
	desk.keep(plan, tr("%d added.") % n)
	desk.go("plan")
