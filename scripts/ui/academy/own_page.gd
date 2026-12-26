extends "res://scripts/ui/academy/academy_page.gd"
## Something of the family's own: baking, a walk, a book on the sofa. It also
## changes one thing in a unit, which may be a lesson from the garden.
## args: then (gets the entry), entry (what has been written so far), change.

func build() -> void:
	var entry: Dictionary = args.get_or_add("entry", {"minutes": 30, "how": "guided", "together": true})
	var lesson := Registry.lesson(entry.get("lesson", ""))
	title = entry.title if args.has("change") else "Custom activity"
	var box := card()
	var set_words := func(said: String, what: String) -> void: entry[what] = said
	if lesson.is_empty():
		field(box, "Name", entry.get("title", ""), Plan.TITLE, set_words.bind("title"), "Bake bread at home").name = "Name"
	else:
		small(box, lesson_line(lesson))
		tap(flow(box), "Lesson details", func() -> void: desk.go("lesson", {"id": lesson.id})).name = "Lesson"
	var skills: Array = entry.get("skills", [])
	if not skills.is_empty():
		fact(box, "Skills", ", ".join(Registry.skill_words(skills)))
	field(box, "Message to your child (optional)", entry.get("words", ""), Plan.WORDS, set_words.bind("words")).name = "Words"
	field(box, "Materials (optional)", entry.get("materials", ""), Plan.NOTE, set_words.bind("materials"))
	field(box, "Notes (optional)", entry.get("note", ""), Plan.NOTE, set_words.bind("note"))
	small(box, "Length")
	var time := flow(box)
	var lengths := [10, 20, 30, 45, 60]
	if not int(entry.minutes) in lengths:
		lengths.push_front(int(entry.minutes))
	for m: int in lengths:
		chip(time, tr("%d min") % m, m == entry.minutes, func() -> void:
			entry.minutes = m
			desk.redraw())
	chip(flow(box), "Needs an adult", entry.together, func() -> void:
		entry.together = not entry.together
		entry.how = "guided" if entry.together else "planned"
		desk.redraw()).name = "Together"
	if not lesson.is_empty() and not lesson.quiet and lesson.levels.size() > 1:
		small(box, "Level")
		var levels := flow(box)
		for l: Array in [["", "Child’s own level"]] + Registry.LEVELS.filter(func(one: Array) -> bool: return one[0] in lesson.levels):
			chip(levels, l[1], l[0] == entry.get("level", ""), func() -> void:
				entry.level = l[0]
				desk.redraw())
	foot("Save" if args.has("change") else "Add", func() -> void:
		if str(entry.get("title", "")).strip_edges().is_empty():
			desk.say(tr("Enter a name first."))
			return
		desk.answer(args.then, entry), "Add")
