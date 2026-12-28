extends "res://scripts/ui/academy/academy_page.gd"
## The overview: every child in a line, then today and this week for the one
## chosen. Each part leads to the page that has the rest. Counts only: nothing
## here ranks children or says that one is behind.

const Week := preload("res://scripts/academy/week_view.gd")


func build() -> void:
	title = "Overview"
	if child.is_empty():
		words(card("No gardens yet"), "Start a garden from the main menu. Then this page shows what your child is doing.")
		_samples()
		return
	foot("View progress", func() -> void: desk.go("progress"), "ViewProgress", false)
	foot("Add lesson", func() -> void: desk.go("lessons"), "AddLesson")
	_notices()
	_samples()
	if desk.children.size() > 1:
		_children()
	var both := halves(1.45)
	_today(both[0])
	_left_over(both[0])
	_suggested(both[0])
	_week(both[1])
	_recent(both[1])
	_talk(both[1])


func _samples() -> void:
	var hint := tr("Each preview starts fresh with sample progress. Your children’s gardens stay the same.")
	var box := list()
	var line := setting(box, "Sample garden", "" if Look.roomy() else hint)
	tap(line, "Try a day", _leave_for.bind("open_trial")).name = "AnyDay"
	tap(line, "Preview Learning Orchard", _leave_for.bind("open_orchard_preview")).name = "Orchard"
	if Look.roomy():
		note(box, hint)


func _notices() -> void:
	if "newer" in [plan.status, papers.status]:
		words(card("", self, Look.NOTICE), "This plan was saved by a newer version of the game. It can be read here but not changed.")
	if not Settings.get_value("parents_intro_seen"):
		Settings.set_value("parents_intro_seen", true)
		var hello := card("Welcome", self, Look.TINT)
		words(hello, "Children play and learn freely by themselves. Here you can follow what they do, plan lessons if you wish, and change settings.")
		tap(flow(hello), "About the game", func() -> void: desk.go("about")).name = "About"


func _children() -> void:
	var all := list("Children")
	for one: Dictionary in desk.children:
		var week := Week.stats(one.journal, one.day)
		var due: Array = desk.plan_of(one).on(Dates.today()).filter(func(i: Dictionary) -> bool: return i.state != "skipped")
		var done := due.filter(func(i: Dictionary) -> bool: return i.state == "done").size()
		var under := "%s  ·  %s  ·  %s" % [tr("Day %d") % one.day, tr("%d of %d done today") % [done, due.size()] if not due.is_empty() else tr("nothing scheduled today"), tr("1 activity this week") if week.work == 1 else tr("%d activities this week") % week.work]
		var line := row(all, one.name, under, func() -> void: desk.switch_child(one), true)
		line.name = "Child_%d" % one.slot
		if one.key == child.key:
			line.get_parent().add_theme_stylebox_override("panel", _marked())


func _marked() -> StyleBox:
	var box := Look.line()
	box.bg_color = Look.TINT
	return box


func _today(into: Control) -> void:
	var today := Dates.today()
	var due := plan.on(today)
	var minutes := plan.minutes_on(today)
	var box := list(tr("Today, %s") % Dates.words(today), into, tr("About %d min") % minutes if minutes > 0 else "")
	box.name = "Today"
	for item in due.slice(0, 5):
		item_row(box, item)
	if due.is_empty():
		note(box, "Nothing scheduled." if papers.rest.is_learning(today) else "Day off.")
	tap(ending(box), "Open schedule" if due.size() <= 5 else tr("Open schedule (%d more)") % (due.size() - 5), func() -> void: desk.go("plan"), "QuietButton").name = "OpenPlan"


func _left_over(into: Control) -> void:
	var today := Dates.today()
	var old := plan.left_over(today)
	if old.is_empty():
		return
	var box := list("Unfinished from earlier days", into)
	for item in old.slice(0, 3):
		item_row(box, item)
	if old.size() > 3:
		note(box, tr("%d more") % (old.size() - 3))
	var do := ending(box)
	tap(do, tr("Move all to %s") % day_words(papers.rest.next(today)), func() -> void:
		plan.carry_on(today, papers.rest)
		desk.keep(plan, "Moved.")
		desk.redraw()).name = "CarryOn"
	tap(do, "Unschedule all", func() -> void:
		plan.leave_open(today)
		desk.keep(plan, "Moved to Unscheduled.")
		desk.redraw()).name = "LeaveOpen"


func _suggested(into: Control) -> void:
	var some := ideas() if plan.mode != "village" else ([] as Array[Dictionary])
	if some.is_empty():
		return
	var box := list("Suggested lessons", into)
	box.name = "Suggested"
	for lesson in some:
		lesson_to_add(box, lesson)


func _week(into: Control) -> void:
	var week := Week.stats(child.journal, child.day)
	var box := card(tr("Garden day %d · Week %d") % [child.day, week.week], into)
	box.name = "Week"
	fact(box, "Days played", tr("%d of %d") % [week.days, week.of_days])
	fact(box, "Activities", str(week.work))
	fact(box, "Letters read", str(week.letters))
	fact(box, "Things found", str(week.found))
	if not week.stories.is_empty():
		fact(box, "Bible stories", ", ".join(week.stories))


func _recent(into: Control) -> void:
	var box := list("Recently completed", into)
	var some := Week.finished(child.progress)
	for id: String in some.slice(0, 3):
		row(box, Registry.lesson(id).title, tr("Day %d") % int(child.progress[id].last_day), func() -> void: desk.go("lesson", {"id": id}))
	if some.is_empty():
		note(box, "Nothing yet.")
	else:
		tap(ending(box), "All completed work", func() -> void: desk.go("work"), "QuietButton").name = "AllWork"


func _talk(into: Control) -> void:
	var box := card("Ask about it", into)
	box.name = "Talk"
	for question in ParentPanel.talk_questions(2, child.journal, child.day):
		small(box, question)
