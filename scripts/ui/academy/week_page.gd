extends "res://scripts/ui/academy/academy_page.gd"
## Everything that can be done with a whole day or week at once: move it, push
## it back, copy it, keep it free, print it, keep its shape. args: name.

const Report := preload("res://scripts/academy/learning_report.gd")


func build() -> void:
	title = "Move or copy a day or a week"
	icon = "calendar"
	var date: String = desk.day
	var one := card()
	head(one, Dates.words(date))
	var ahead := _ahead(date)
	var next: String = papers.rest.next(Dates.add(date, 1))
	var moves := flow(one)
	if not ahead.is_empty():
		tap(moves, tr("Move it all to %s") % day_words(next), "next", _move.bind(next)).name = "MoveNext"
		tap(moves, "Move it to another day…", "calendar", func() -> void: ask_day("Move it to which day?", _move, date)).name = "MoveDay"
	if not plan.on(date).is_empty():
		tap(moves, "Copy it to another day…", "journal", func() -> void: ask_day("Copy it to which day?", func(to: String) -> void:
			var n := plan.copy_day(date, to)
			desk.keep(plan, tr("%d things copied.") % n)
			_open(to), date)).name = "CopyDay"
		_for_another(moves, "The same day for %s", func(theirs: Plan) -> int: return plan.copy_day(date, date, theirs)).name = "DayFor"
	else:
		moves.hide()
	var free: bool = date in papers.rest.free
	one.add_child(UiStyle.toggle_row(tr("Keep this day free (a holiday, a birthday, a rest)"), free, _keep_free))
	var later := plan.items.values().filter(func(i: Dictionary) -> bool: return i.state == "planned" and i.date >= date and not i.date.is_empty() and i.series.is_empty())
	if not later.is_empty():
		var push := card()
		head(push, "A day went differently?")
		words(push, tr("Everything planned from %s on moves one learning day later. What repeats on its own weekday stays there.") % day_words(date), "SmallLabel")
		tap(flow(push), "Move everything one day later", "next", func() -> void:
			var n := plan.push_back(date, papers.rest)
			desk.keep(plan, tr("%d things moved.") % n)
			_open(date)).name = "PushBack"

	var start: String = Dates.week_start(date, papers.rest.first)
	var all := card()
	var empty := range(7).all(func(n: int) -> bool: return plan.on(Dates.add(start, n)).is_empty())
	head(all, tr("The week of %s") % Dates.words(start))
	var do := flow(all)
	tap(do, "Copy to the next week", "journal", func() -> void:
		var n := plan.copy_week(start, Dates.add(start, 7))
		desk.keep(plan, tr("%d things copied.") % n)
		_open(Dates.add(start, 7))).disabled = empty
	if not empty:
		_for_another(do, "The same week for %s", func(theirs: Plan) -> int: return plan.copy_week(start, start, theirs)).name = "WeekFor"
	tap(do, "Save the week as a page to print", "letter", func() -> void:
		var where := Report.give(Report.week_html(Report.week_sheet(child, plan, papers.rest, start)), "week-%s-%s" % [child.name, start])
		desk.say(tr("Saved %s") % where if not where.is_empty() else tr("This couldn’t be saved on this device."))).disabled = empty
	if not empty:
		field(all, "Keep the shape of this week to use again. What shall it be called?", args.get("name", ""), Plan.TITLE, func(t: String) -> void: args.name = t, "Our ordinary week")
		tap(flow(all), "Keep this week", "box", func() -> void:
			var id := papers.keep_week(args.get("name", ""), plan, start)
			if id.is_empty():
				desk.say(tr("Give it a name first."))
				return
			args.name = ""
			desk.keep_papers("Kept.")
			desk.redraw()).name = "KeepWeek"

	if papers.templates.is_empty():
		return
	head(self, "Weeks kept to use again")
	words(self, "Using one adds to what is already planned. Days kept free are passed over.", "SmallLabel")
	for t: Dictionary in papers.templates:
		var many: int = t.days.reduce(func(sum: int, d: Array) -> int: return sum + d.size(), 0)
		var line := row(self, t.title, tr("%d things") % many, "journal", _use.bind(t, start), CARD, true)
		tap(line, "Use", "yes", _use.bind(t, start))
		tap(line, "Remove", "", func() -> void:
			papers.remove_template(t.id)
			desk.keep_papers("Removed. Plans made from it stay.")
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
	desk.keep(plan, tr("%d things moved to %s.") % [n, day_words(to)])
	_open(to)


## A free day that still has something planned asks what shall become of it.
func _keep_free(on: bool) -> void:
	var date: String = desk.day
	papers.rest.set_free(date, on)
	desk.keep_papers("Kept.")
	var ahead := _ahead(date)
	if not on or ahead.is_empty():
		return
	var next: String = papers.rest.next(Dates.add(date, 1))
	_confirm(tr("Something is planned for that day. Move it to %s?") % day_words(next), func() -> void: _move(next), "Leave it there")


## Hands a day or a week to a brother or sister as well.
func _for_another(into: Control, said: String, copy: Callable) -> Button:
	var others: Array = desk.children.filter(func(c: Dictionary) -> bool: return c.key != child.key)
	var give := func(one: Dictionary) -> void:
		var theirs: Plan = desk.plan_of(one)
		var n: int = copy.call(theirs)
		desk.keep(theirs, tr("%d things are in %s’s plan too, at their own level.") % [n, one.name])
		desk.redraw()
	var b := tap(into, tr(said) % (others[0].name if others.size() == 1 else tr("another child…")), "tree", func() -> void:
		if others.size() == 1:
			give.call(others[0])
		else:
			ask("For whom?", others.map(func(c: Dictionary) -> Array: return [c, c.name, c.icon]), null, give))
	b.visible = not others.is_empty()
	return b


func _use(t: Dictionary, start: String) -> void:
	var n := papers.use_week(t.id, plan, start)
	desk.keep(plan, tr("%d things added.") % n)
	desk.go("plan")
