extends "res://scripts/ui/academy/academy_page.gd"
## One unit: its name, its pace and what is in it, in order. args: id.

const PACE := [["one", "One a day"], ["two", "Two a day"], ["three", "Three a day"], ["own", "No days, at our own pace"]]

var _typed := false


func build() -> void:
	var unit := papers.find_unit(args.id)
	title = "A unit"
	icon = "box"
	if unit.is_empty():
		words(self, "This unit has been removed.")
		return
	foot("Give it to…", "calendar", func() -> void: desk.go("assign", {"unit": args.id}), "Give").disabled = unit.lessons.is_empty()
	var top := card()
	field(top, "Name", unit.title, Plan.TITLE, _write.bind("title")).name = "Name"
	var so := Papers.unit_so_far(args.id, plan)
	if so.total > 0:
		words(top, tr("%s has finished it.") % child.name if so.over else tr("In %s’s plan: %d of %d done.") % [child.name, so.done, so.total], "SmallLabel")
	var pace := flow(top)
	for p: Array in PACE:
		chip(pace, p[1], p[0] == unit.pace, func() -> void:
			papers.edit_unit(args.id, {"pace": p[0]})
			desk.keep_papers()
			desk.redraw())
	var minutes: int = unit.lessons.reduce(func(sum: int, l: Dictionary) -> int: return sum + l.minutes, 0)
	head(self, tr("%d things, about %d min in all") % [unit.lessons.size(), minutes])
	for n in unit.lessons.size():
		_lesson(unit.lessons, n)
	var do := flow()
	tap(do, "Add lessons", "book", _add_lessons.bind(unit), unit.lessons.is_empty()).name = "AddLesson"
	tap(do, "Add something of our own", "home", func() -> void: desk.go("own", {"then": func(entry: Dictionary) -> void:
		papers.add_to_unit(args.id, entry)
		desk.keep_papers("Added.")})).name = "AddOwn"

	var about := card()
	field(about, "What it is about", unit.about, Plan.NOTE, _write.bind("about"))
	field(about, "Something to look forward to at the end, if you like", unit.goal, Plan.WORDS, _write.bind("goal"), "Bake a loaf and share it")
	field(about, "Keep it on a shelf with others like it", unit.shelf, Papers.SHELF, _write.bind("shelf"), "Spring, Bible, for the holidays…").name = "Shelf"
	var known := papers.shelves().filter(func(s: String) -> bool: return s != unit.shelf)
	if not known.is_empty():
		var pick := flow(about)
		for s: String in known.slice(0, 6):
			tap(pick, s, "", func() -> void:
				papers.edit_unit(args.id, {"shelf": s})
				desk.keep_papers()
				desk.redraw()).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var last := flow()
	tap(last, "Copy the unit", "journal", func() -> void:
		var id := papers.add_unit(unit.merged({"title": tr("%s, again") % unit.title}, true))
		desk.keep_papers("Copied.")
		desk.go("units")
		desk.go("unit", {"id": id})).name = "Copy"
	tap(last, "Remove the unit", "", func() -> void:
		papers.remove_unit(args.id)
		desk.keep_papers(tr("“%s” is gone. What is already in a plan stays there.") % unit.title)
		desk.back()).name = "Remove"


func _add_lessons(unit: Dictionary) -> void:
	var id: String = args.id
	desk.wish = {
		"words": tr("Choose what you like for “%s”. You can add more than one.") % unit.title, "button": "Put it in the unit",
		"more": true, "back": "Back to the unit",
		"holds": func(lesson: String) -> bool: return papers.find_unit(id).get("lessons", []).any(func(l: Dictionary) -> bool: return l.lesson == lesson),
		"then": func(entry: Dictionary) -> void:
			papers.add_to_unit(id, entry)
			desk.keep_papers(tr("“%s” is in the unit.") % Registry.lesson(entry.lesson).title),
	}
	desk.go("lessons", {"find": {}, "deep": true})


func _lesson(lessons: Array, n: int) -> void:
	var entry: Dictionary = lessons[n]
	var lesson := Registry.lesson(entry.lesson)
	var under := lesson_line(lesson) if not lesson.is_empty() else tr("at home, about %d min") % entry.minutes
	if not entry.materials.is_empty():
		under += "\n" + tr("You need: %s") % entry.materials
	var line := row(self, "%d.  %s" % [n + 1, entry.title], under, lesson_icon(lesson) if not lesson.is_empty() else "home", func() -> void:
		desk.go("own", {"change": true, "entry": entry.duplicate(true), "then": func(changed: Dictionary) -> void:
			papers.change_in_unit(args.id, n, changed)
			desk.keep_papers("Changed.")}), CARD, true)
	line.set_meta(&"part", n)
	for by: int in [-1, 1]:
		var b := tap(line, "", "", func() -> void:
			papers.shift_in_unit(args.id, n, by)
			desk.keep_papers()
			desk.redraw())
		b.add_child(Arrow.new(by > 0))
		b.custom_minimum_size = Vector2(62, 60)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.set_meta(&"spoken", tr("Earlier") if by < 0 else tr("Later"))
		b.name = "Up" if by < 0 else "Down"
		b.disabled = n + by < 0 or n + by >= lessons.size()
		b.modulate.a = 0.0 if b.disabled else 1.0
	var out := tap(line, "Take out", "", func() -> void:
		papers.take_from_unit(args.id, n)
		desk.keep_papers(tr("“%s” is out of the unit.") % entry.title)
		desk.redraw())
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _write(said: String, what: String) -> void:
	papers.edit_unit(args.id, {what: said})
	_typed = true
	desk.typed()


func leaving() -> void:
	if _typed:
		_typed = false
		desk.keep_papers()
