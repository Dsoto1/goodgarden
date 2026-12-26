extends "res://scripts/ui/academy/academy_page.gd"
## One unit: its name, its pace and what is in it, in order. args: id.

const PACE := [["one", "1 a day"], ["two", "2 a day"], ["three", "3 a day"], ["own", "No set pace"]]

var _typed := false


func build() -> void:
	var unit := papers.find_unit(args.id)
	title = unit.get("title", "Unit")
	if unit.is_empty():
		small(card(), "This unit has been deleted.")
		return
	foot("Assign…", func() -> void: desk.go("assign", {"unit": args.id}), "Give").disabled = unit.lessons.is_empty()
	var top := card()
	field(top, "Name", unit.title, Plan.TITLE, _write.bind("title")).name = "Name"
	var so := Papers.unit_so_far(args.id, plan)
	if so.total > 0:
		small(top, tr("%s: completed") % child.name if so.over else tr("%s: %d of %d done") % [child.name, so.done, so.total])
	small(top, "Pace")
	var pace := flow(top)
	for p: Array in PACE:
		chip(pace, p[1], p[0] == unit.pace, func() -> void:
			papers.edit_unit(args.id, {"pace": p[0]})
			desk.keep_papers()
			desk.redraw())
	var minutes: int = unit.lessons.reduce(func(sum: int, l: Dictionary) -> int: return sum + l.minutes, 0)
	var inside := list("Lessons", self, tr("%d lessons, about %d min") % [unit.lessons.size(), minutes])
	for n in unit.lessons.size():
		_lesson(inside, unit.lessons, n)
	var do := ending(inside)
	tap(do, "Add lessons", _add_lessons.bind(unit)).name = "AddLesson"
	tap(do, "Add custom activity", func() -> void: desk.go("own", {"then": func(entry: Dictionary) -> void:
		papers.add_to_unit(args.id, entry)
		desk.keep_papers("Added.")})).name = "AddOwn"

	var about := card("Details")
	field(about, "Description", unit.about, Plan.NOTE, _write.bind("about"))
	field(about, "Goal or closing activity (optional)", unit.goal, Plan.WORDS, _write.bind("goal"))
	field(about, "Category (optional)", unit.shelf, Papers.SHELF, _write.bind("shelf")).name = "Shelf"
	var known := papers.shelves().filter(func(s: String) -> bool: return s != unit.shelf)
	if not known.is_empty():
		var pick := flow(about)
		for s: String in known.slice(0, 6):
			tap(pick, s, func() -> void:
				papers.edit_unit(args.id, {"shelf": s})
				desk.keep_papers()
				desk.redraw()).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var last := flow()
	tap(last, "Duplicate unit", func() -> void:
		var id := papers.add_unit(unit.merged({"title": tr("%s (copy)") % unit.title}, true))
		desk.keep_papers("Copied.")
		desk.go("units")
		desk.go("unit", {"id": id})).name = "Copy"
	tap(last, "Delete unit", func() -> void:
		papers.remove_unit(args.id)
		desk.keep_papers(tr("“%s” deleted. Lessons already scheduled stay.") % unit.title)
		desk.back()).name = "Remove"


func _add_lessons(unit: Dictionary) -> void:
	var id: String = args.id
	desk.wish = {
		"words": tr("Adding to: %s") % unit.title, "button": "Add to unit",
		"more": true, "back": "Done",
		"holds": func(lesson: String) -> bool: return papers.find_unit(id).get("lessons", []).any(func(l: Dictionary) -> bool: return l.lesson == lesson),
		"then": func(entry: Dictionary) -> void:
			papers.add_to_unit(id, entry)
			desk.keep_papers(tr("“%s” added.") % Registry.lesson(entry.lesson).title),
	}
	desk.go("lessons", {"find": {}, "deep": true})


func _lesson(into: Control, lessons: Array, n: int) -> void:
	var entry: Dictionary = lessons[n]
	var lesson := Registry.lesson(entry.lesson)
	var under := lesson_line(lesson) if not lesson.is_empty() else tr("Custom activity  ·  %d min") % entry.minutes
	if not entry.materials.is_empty():
		under += "\n" + tr("Materials: %s") % entry.materials
	var line := row(into, "%d.  %s" % [n + 1, entry.title], under, func() -> void:
		desk.go("own", {"change": true, "entry": entry.duplicate(true), "then": func(changed: Dictionary) -> void:
			papers.change_in_unit(args.id, n, changed)
			desk.keep_papers("Saved.")}), true)
	line.set_meta(&"part", n)
	for by: int in [-1, 1]:
		var b := tap(line, "Up" if by < 0 else "Down", func() -> void:
			papers.shift_in_unit(args.id, n, by)
			desk.keep_papers()
			desk.redraw())
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.set_meta(&"spoken", tr("Earlier") if by < 0 else tr("Later"))
		b.name = "Up" if by < 0 else "Down"
		b.disabled = n + by < 0 or n + by >= lessons.size()
	var out := tap(line, "Remove", func() -> void:
		papers.take_from_unit(args.id, n)
		desk.keep_papers(tr("“%s” removed.") % entry.title)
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
