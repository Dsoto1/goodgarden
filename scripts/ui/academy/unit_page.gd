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
	var top := card()
	field(top, "Name", unit.title, Plan.TITLE, _write.bind("title")).name = "Name"
	field(top, "What it is about", unit.about, Plan.NOTE, _write.bind("about"))
	field(top, "Something to look forward to at the end, if you like", unit.goal, Plan.WORDS, _write.bind("goal"), "Bake a loaf and share it")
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
	tap(do, "Add a lesson", "book", func() -> void:
		var id: String = args.id
		desk.wish = {"words": tr("Choose a lesson for “%s”.") % unit.title, "button": tr("Put it in the unit"), "then": func(entry: Dictionary) -> void:
			papers.add_to_unit(id, entry)
			desk.keep_papers("Added.")
			desk.go("units")
			desk.go("unit", {"id": id})}
		desk.go("lessons", {"find": {}, "deep": true})).name = "AddLesson"
	tap(do, "Add something of our own", "home", func() -> void: desk.go("own", {"then": func(entry: Dictionary) -> void:
		papers.add_to_unit(args.id, entry)
		desk.keep_papers("Added.")})).name = "AddOwn"
	var last := flow()
	tap(last, "Give it to…", "calendar", func() -> void: desk.go("assign", {"unit": args.id}), true).disabled = unit.lessons.is_empty()
	last.get_child(0).name = "Give"
	tap(last, "Copy the unit", "journal", func() -> void:
		var id := papers.add_unit(unit.merged({"title": tr("%s, again") % unit.title}, true))
		desk.keep_papers("Copied.")
		desk.go("units")
		desk.go("unit", {"id": id}))
	tap(last, "Remove the unit", "", func() -> void: _confirm(tr("Remove “%s”? What is already in a plan stays there.") % unit.title, func() -> void:
		papers.remove_unit(args.id)
		desk.keep_papers("Removed.")
		desk.back()))


func _lesson(lessons: Array, n: int) -> void:
	var entry: Dictionary = lessons[n]
	var lesson := Registry.lesson(entry.lesson)
	var under := lesson_line(lesson) if not lesson.is_empty() else tr("at home, about %d min") % entry.minutes
	if not entry.materials.is_empty():
		under += "\n" + tr("You need: %s") % entry.materials
	var line := row(self, "%d.  %s" % [n + 1, entry.title], under, lesson_icon(lesson) if not lesson.is_empty() else "home", func() -> void:
		if not lesson.is_empty():
			desk.go("lesson", {"id": lesson.id})
		else:
			desk.go("own", {"entry": entry.duplicate(), "then": func(changed: Dictionary) -> void:
				papers.take_from_unit(args.id, n)
				papers.add_to_unit(args.id, changed)
				papers.shift_in_unit(args.id, lessons.size() - 1, n - lessons.size() + 1)
				desk.keep_papers("Changed.")}), CARD, true)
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
		desk.keep_papers("Taken out.")
		desk.redraw())
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _write(said: String, what: String) -> void:
	papers.edit_unit(args.id, {what: said})
	_typed = true


func leaving() -> void:
	if _typed:
		_typed = false
		desk.keep_papers()
