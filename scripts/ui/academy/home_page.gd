extends "res://scripts/ui/academy/academy_page.gd"
## The selected garden, today and this week, then the other children.
## Each part leads to the page that has the rest. No ranks or deadlines.

const Week := preload("res://scripts/academy/week_view.gd")


func build() -> void:
	title = "Overview"
	if child.is_empty():
		words(card("No gardens yet"), "Start a garden from the main menu. Then this page shows what your child is doing.")
		_samples()
		return
	foot("View progress", func() -> void: desk.go("progress"), "ViewProgress", false)
	foot("Add lesson", func() -> void: desk.go("lessons"), "AddLesson")
	_landscape()
	level_invitation()
	journey_meters()
	_samples()
	_notices()
	var both := halves(1.45)
	_today(both[0])
	_left_over(both[0])
	_suggested(both[0])
	_week(both[1])
	_recent(both[1])
	_talk(both[1])
	if desk.children.size() > 1:
		_children()


func _landscape() -> void:
	var today := Content.get_day(child.day)
	var season := str(today.get("season", "Spring"))
	var panel := Look.Landscape.new(season)
	add_child(panel)
	var row := HBoxContainer.new()
	panel.add_child(row)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = 1.18
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(column)
	var heading := tr("Garden %d") % child.slot if child.name == "Garden %d" % child.slot else tr("%s’s garden") % child.name
	var title_line := own_words(column, heading, "TitleLabel")
	title_line.add_theme_font_size_override("font_size", Look.points(42))
	var arc := str(today.get("arc", ""))
	var chapter := tr(season) if arc.is_empty() else tr(season) + "  ·  " + tr(arc)
	var note_line := words(column, chapter)
	note_line.add_theme_color_override("font_color", Color("784115"))
	var level := tap(column, tr("Level · %s") % tr(Registry.level_name(child.level)), func() -> void: desk.go("choices"))
	level.name = "OverviewLevel"
	level.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(space)


func _samples() -> void:
	var hint := tr("Each preview starts fresh with sample progress. Your children’s gardens stay the same.")
	var box := list()
	var line := setting(box, "Sample garden", "" if Look.roomy() else hint)
	var mark := Icon.Glyph.new("butterfly", 42)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(mark)
	line.move_child(mark, 0)
	tap(line, "Try a day", _leave_for.bind("open_trial")).name = "AnyDay"
	tap(line, "Preview learning book", _leave_for.bind("open_orchard_preview")).name = "Orchard"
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
	var planned := due.filter(func(item: Dictionary) -> bool: return item.state != "skipped")
	if not planned.is_empty():
		var done := planned.filter(func(item: Dictionary) -> bool: return item.state == "done").size()
		var line := setting(box, tr("%d of %d done today") % [done, planned.size()])
		var fill := Look.Bar.new(float(done) / planned.size(), 1, Look.PLUM)
		fill.name = "DayFill"
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(fill)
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
	for stat in [["calendar", "Days played", tr("%d of %d") % [week.days, week.of_days]], ["apple", "Activities", str(week.work)], ["letter", "Letters read", str(week.letters)], ["lens", "Things found", str(week.found)]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		row.add_child(Icon.Glyph.new(stat[0], 35))
		var key := words(row, stat[1])
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var number := words(row, stat[2], "PromptLabel")
		number.autowrap_mode = TextServer.AUTOWRAP_OFF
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
