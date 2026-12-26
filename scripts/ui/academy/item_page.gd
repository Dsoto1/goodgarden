extends "res://scripts/ui/academy/academy_page.gd"
## One planned thing: its words, when it is, and everything that can become of
## it. What is typed is kept as it is written. args: id.

var _typed := false


func build() -> void:
	if not plan.items.has(args.id):
		title = "Not in the plan any more"
		return
	var item: Dictionary = plan.items[args.id]
	var lesson := Registry.lesson(item.lesson)
	title = item.title
	icon = lesson_icon(lesson) if not lesson.is_empty() else "home"
	var now := card()
	var said := {"planned": tr("Planned for %s") % day_words(item.date) if not item.date.is_empty() else tr("In the open list, without a day"), "done": (tr("%s did it") % child.name if item.by == "child" else tr("Done")) + (", " + Dates.words(item.done_on) if not item.done_on.is_empty() else ""), "skipped": tr("Not this time")}
	head(now, said[item.state])
	var state := flow(now)
	if item.state == "planned":
		if child.open and not lesson.is_empty():
			tap(state, tr("Do it with %s now") % child.name, child.icon, func() -> void: desk.practise(item.lesson, item.level if not item.level.is_empty() else plan.level_for(lesson, child.level), true), true).name = "Practise"
		tap(state, "It’s done", "yes", _state.bind("done"), not child.open or lesson.is_empty()).name = "Done"
		tap(state, "Not this time", "leaf", _state.bind("skipped")).name = "Skip"
	else:
		tap(state, "Put it back in the plan", "restart", _state.bind("planned")).name = "Undo"
	if not lesson.is_empty():
		tap(state, "Look at the lesson", "book", func() -> void: desk.go("lesson", {"id": item.lesson, "level": item.level})).name = "Lesson"

	if item.state == "planned":
		var when := card()
		head(when, "Another day")
		var days := flow(when)
		var next: String = papers.rest.next(Dates.add(Dates.today(), 1))
		for d: String in [Dates.today(), next]:
			if d != item.date:
				tap(days, day_name(d), "next", _move.bind(d))
		tap(days, "Choose a day…", "calendar", func() -> void: ask_day("Which day?", _move, item.date)).name = "ChooseDay"
		if not item.date.is_empty():
			tap(days, "No day, leave it open", "box", _move.bind("")).name = "LeaveOpen"

	var says := card()
	head(says, "What to say to your child")
	words(says, "These words go into the letter exactly as you write them. Leave it empty for a plain invitation.", "SmallLabel")
	field(says, "", item.words, Plan.WORDS, _write.bind("words"), Letter.words(item.merged({"words": ""}, true))).name = "Words"
	var ways := flow(says)
	for h: String in ["suggested", "planned", "guided"]:
		chip(ways, HOW[h][0], h == item.how, _write_now.bind("how", h), HOW[h][1])
	tap(ways, "See the letter", "letter", func() -> void: desk.go("letter", {"id": item.id})).name = "Letter"

	var ours := card()
	head(ours, "Only for you")
	if item.has("skills"):
		words(ours, tr("For: %s") % ", ".join(Registry.skill_words(item.skills)), "SmallLabel")
	if item.lesson.is_empty():
		field(ours, "Name", item.title, Plan.TITLE, _write.bind("title"))
	field(ours, "Your notes", item.note, Plan.NOTE, _write.bind("note"))
	field(ours, "What you need", item.materials, Plan.NOTE, _write.bind("materials"))
	field(ours, "Theme", item.theme, Plan.TITLE, _write.bind("theme"))
	var time := flow(ours)
	words(time, tr("About %d min") % item.minutes).autowrap_mode = TextServer.AUTOWRAP_OFF
	tap(time, "5 less", "", _write_now.bind("minutes", maxi(mini(5, item.minutes), item.minutes - 5)))
	tap(time, "5 more", "", _write_now.bind("minutes", item.minutes + 5))
	chip(time, "Together", item.together, _write_now.bind("together", not item.together), "heart")
	if not lesson.is_empty() and not lesson.quiet and lesson.levels.size() > 1:
		var levels := flow(ours)
		var level: String = item.level if not item.level.is_empty() else plan.level_for(lesson, child.level)
		for l: String in lesson.levels:
			chip(levels, Registry.level_name(l), l == level, _write_now.bind("level", l))

	var more := card()
	head(more, "More")
	var do := flow(more)
	tap(do, "Swap for another lesson", "restart", _swap).name = "Swap"
	if not item.date.is_empty() and item.state == "planned":
		tap(do, "Repeat…", "calendar", func() -> void: desk.go("repeat", {"id": item.id})).name = "Repeat"
	tap(do, "Copy it to a day…", "journal", func() -> void: ask_day("Copy it to which day?", func(to: String) -> void:
		plan.add(item.merged({"series": ""}, true), to)
		desk.keep(plan, tr("Copied to %s.") % day_words(to)), item.date)).name = "Copy"
	if desk.children.size() > 1:
		tap(do, "For another child too…", "tree", func() -> void:
			var others: Array = desk.children.filter(func(c: Dictionary) -> bool: return c.key != child.key).map(func(c: Dictionary) -> String: return c.key)
			desk.go("assign", {"entry": item.duplicate(), "keys": others, "date": item.date, "how": item.how, "theme": item.theme})).name = "Others"
	tap(do, "Take it out", "", _remove).name = "Remove"


func _state(to: String) -> void:
	plan.set_state(args.id, to)
	desk.keep()
	desk.redraw()


func _move(to: String) -> void:
	plan.move(args.id, to)
	desk.keep(plan, tr("Moved to %s.") % day_words(to) if not to.is_empty() else tr("It waits in the open list."))
	desk.redraw()


func _write(said: String, what: String) -> void:
	plan.edit(args.id, {what: said})
	_typed = true
	desk.typed()


func _write_now(what: String, value: Variant) -> void:
	plan.edit(args.id, {what: value})
	desk.keep()
	desk.redraw()


func leaving() -> void:
	if _typed:
		_typed = false
		desk.keep()


func _swap() -> void:
	desk.wish = {"words": tr("Choose what to do instead of “%s”.") % plan.items[args.id].title, "button": tr("Do this instead"), "add": "This one", "then": func(entry: Dictionary) -> void:
		plan.replace(args.id, entry)
		desk.keep(plan, "Swapped.")
		desk.go("plan")}
	desk.go("lessons", {"find": {}, "deep": true})


func _remove() -> void:
	var item: Dictionary = plan.items[args.id]
	var later := plan.items.values().filter(func(i: Dictionary) -> bool: return not item.series.is_empty() and i.series == item.series and i.date > item.date and i.state == "planned").size()
	var gone := func(all: bool) -> void:
		plan.remove(args.id, all)
		desk.keep(plan, tr("“%s” is out of the plan.") % item.title)
		desk.back()
	if later == 0:
		gone.call(false)
		return
	ask("Take out which?", [["one", tr("Only this one")], ["all", tr("This and the %d after it") % later]], null, func(which: String) -> void: gone.call(which == "all"))
