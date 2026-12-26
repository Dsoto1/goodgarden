extends "res://scripts/ui/academy/academy_page.gd"
## One planned thing: its words, when it is, and everything that can become of
## it. What is typed is kept as it is written. args: id.

var _typed := false


func build() -> void:
	if not plan.items.has(args.id):
		title = "Not in the schedule"
		small(card(), "This has been removed.")
		return
	var item: Dictionary = plan.items[args.id]
	var lesson := Registry.lesson(item.lesson)
	title = item.title
	if item.state == "planned":
		foot("Mark done", _state.bind("done"), "Done")

	var now := card()
	fact(now, "Status", {"planned": tr("Scheduled for %s") % day_words(item.date) if not item.date.is_empty() else tr("Unscheduled"), "done": tr("Completed") + (", " + Dates.words(item.done_on) if not item.done_on.is_empty() else ""), "skipped": tr("Skipped")}[item.state])
	if not lesson.is_empty():
		fact(now, "Lesson", lesson_line(lesson))
	if item.has("skills"):
		fact(now, "Skills", ", ".join(Registry.skill_words(item.skills)))
	var state := flow(now)
	if item.state == "planned":
		if child.open and not lesson.is_empty():
			tap(state, tr("Start with %s") % child.name, func() -> void: desk.practise(item.lesson, item.level if not item.level.is_empty() else plan.level_for(lesson, child.level), true)).name = "Practise"
		tap(state, "Skip", _state.bind("skipped")).name = "Skip"
	else:
		tap(state, "Return to schedule", _state.bind("planned")).name = "Undo"
	if not lesson.is_empty():
		tap(state, "Lesson details", func() -> void: desk.go("lesson", {"id": item.lesson, "level": item.level})).name = "Lesson"

	if item.state == "planned":
		var when := card("Move to")
		var days := flow(when)
		for d: String in [Dates.today(), papers.rest.next(Dates.add(Dates.today(), 1))]:
			if d != item.date:
				tap(days, day_name(d), _move.bind(d))
		tap(days, "Choose a day", func() -> void: ask_day("Move to which day?", _move, item.date)).name = "ChooseDay"
		if not item.date.is_empty():
			tap(days, "Unscheduled", _move.bind("")).name = "LeaveOpen"
			var there := plan.on(item.date).map(func(i: Dictionary) -> String: return i.id)
			if there.size() > 1:
				small(when, tr("Number %d of %d that day") % [there.find(item.id) + 1, there.size()]).name = "Place"
				var order := flow(when)
				var up := tap(order, "Earlier that day", _shift.bind(-1))
				up.name = "Up"
				up.disabled = there[0] == item.id
				var down := tap(order, "Later that day", _shift.bind(1))
				down.name = "Down"
				down.disabled = there[-1] == item.id

	var says := card("For your child")
	var ways := flow(says)
	for h: String in ["suggested", "planned", "guided"]:
		chip(ways, HOW[h], h == item.how, _write_now.bind(h, "how")).name = "How_" + h
	small(says, {"suggested": "Offered as an idea they can leave.", "planned": "Asked for in the morning letter.", "guided": "The letter invites them to do it with you."}[item.how])
	field(says, "Message in the morning letter (optional)", item.words, Plan.WORDS, _write.bind("words"), Letter.words(item.merged({"words": ""}, true))).name = "Words"
	tap(flow(says), "Preview letter", func() -> void: desk.go("letter", {"id": item.id}), "QuietButton").name = "Letter"

	var ours := card("Your notes")
	if item.lesson.is_empty():
		field(ours, "Name", item.title, Plan.TITLE, _write.bind("title"))
	field(ours, "Notes", item.note, Plan.NOTE, _write.bind("note"))
	field(ours, "Materials", item.materials, Plan.NOTE, _write.bind("materials"))
	field(ours, "Theme", item.theme, Plan.TITLE, _write.bind("theme"))
	var details := list("Details")
	var lengths := [5, 10, 15, 20, 30, 45, 60, 90]
	if not int(item.minutes) in lengths:
		lengths.append(int(item.minutes))
		lengths.sort()
	choice(setting(details, "Length"), lengths.map(func(m: int) -> Array: return [m, tr("%d min") % m]), int(item.minutes), _write_now.bind("minutes")).name = "Minutes"
	if not lesson.is_empty() and not lesson.quiet and lesson.levels.size() > 1:
		choice(setting(details, "Level"), lesson.levels.map(func(l: String) -> Array: return [l, Registry.level_short(l)]), item.level if not item.level.is_empty() else plan.level_for(lesson, child.level), _write_now.bind("level")).name = "Level"
	toggle(details, "Needs an adult", item.together, _write_now.bind("together"))

	var do := flow()
	tap(do, "Swap lesson", _swap).name = "Swap"
	if not item.date.is_empty() and item.state == "planned":
		tap(do, "Repeat", func() -> void: desk.go("repeat", {"id": item.id})).name = "Repeat"
	tap(do, "Copy to a day", func() -> void: ask_day("Copy to which day?", func(to: String) -> void:
		plan.add(item.merged({"series": ""}, true), to)
		desk.keep(plan, tr("Copied to %s.") % day_words(to)), item.date)).name = "Copy"
	if desk.children.size() > 1:
		tap(do, "Assign to another child", func() -> void:
			var others: Array = desk.children.filter(func(c: Dictionary) -> bool: return c.key != child.key).map(func(c: Dictionary) -> String: return c.key)
			desk.go("assign", {"entry": item.duplicate(), "keys": others, "date": item.date, "how": item.how, "theme": item.theme})).name = "Others"
	tap(do, "Remove", _remove).name = "Remove"


func _state(to: String) -> void:
	plan.set_state(args.id, to)
	desk.keep()
	desk.redraw()


func _move(to: String) -> void:
	plan.move(args.id, to)
	desk.keep(plan, tr("Moved to %s.") % day_words(to) if not to.is_empty() else tr("Moved to Unscheduled."))
	desk.redraw()


func _shift(by: int) -> void:
	plan.shift(args.id, by)
	desk.keep()
	desk.redraw()


func _write(said: String, what: String) -> void:
	plan.edit(args.id, {what: said})
	_typed = true
	desk.typed()


func _write_now(value: Variant, what: String) -> void:
	plan.edit(args.id, {what: value})
	desk.keep()
	desk.redraw()


func leaving() -> void:
	if _typed:
		_typed = false
		desk.keep()


func _swap() -> void:
	desk.wish = {"words": tr("Replacing: %s") % plan.items[args.id].title, "button": tr("Use this lesson"), "add": "Use", "then": func(entry: Dictionary) -> void:
		plan.replace(args.id, entry)
		desk.keep(plan, "Swapped.")
		desk.go("plan")}
	desk.go("lessons", {"find": {}, "deep": true})


func _remove() -> void:
	var item: Dictionary = plan.items[args.id]
	var later := plan.items.values().filter(func(i: Dictionary) -> bool: return not item.series.is_empty() and i.series == item.series and i.date > item.date and i.state == "planned").size()
	var gone := func(all: bool) -> void:
		plan.remove(args.id, all)
		desk.keep(plan, tr("“%s” removed.") % item.title)
		desk.back()
	if later == 0:
		gone.call(false)
		return
	ask("Remove which?", [["one", tr("Only this one")], ["all", tr("This and the next %d") % later]], null, func(which: String) -> void: gone.call(which == "all"))
