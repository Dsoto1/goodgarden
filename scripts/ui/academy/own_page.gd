extends "res://scripts/ui/academy/academy_page.gd"
## Something of the family's own: baking, a walk, a book on the sofa. It also
## changes one thing in a unit, which may be a lesson from the garden.
## args: then (gets the entry), entry (what has been written so far), change.

func build() -> void:
	var entry: Dictionary = args.get_or_add("entry", {"minutes": 30, "how": "guided", "together": true})
	var lesson := Registry.lesson(entry.get("lesson", ""))
	title = entry.title if args.has("change") else "Something of our own"
	icon = lesson_icon(lesson) if not lesson.is_empty() else "home"
	var set_words := func(said: String, what: String) -> void: entry[what] = said
	if lesson.is_empty():
		field(self, "What is it?", entry.get("title", ""), Plan.TITLE, set_words.bind("title"), "Bake bread at home").name = "Name"
	else:
		words(self, lesson_line(lesson), "SmallLabel")
		tap(flow(), "Look at the lesson", "book", func() -> void: desk.go("lesson", {"id": lesson.id})).name = "Lesson"
	var skills: Array = entry.get("skills", [])
	if not skills.is_empty():
		words(self, tr("For: %s. When you mark it as done, it stands beside what the garden saw.") % ", ".join(Registry.skill_words(skills)), "SmallLabel")
	field(self, "Words for your child, just as you’d say them", entry.get("words", ""), Plan.WORDS, set_words.bind("words"), "Come find me when you’re ready…").name = "Words"
	field(self, "What you need", entry.get("materials", ""), Plan.NOTE, set_words.bind("materials"), "Flour, water, yeast, a bowl" if lesson.is_empty() else "")
	field(self, "Your notes", entry.get("note", ""), Plan.NOTE, set_words.bind("note"))
	var time := flow()
	var lengths := [10, 20, 30, 45, 60]
	if not int(entry.minutes) in lengths:
		lengths.push_front(int(entry.minutes))
	for m: int in lengths:
		chip(time, tr("%d min") % m, m == entry.minutes, func() -> void:
			entry.minutes = m
			desk.redraw())
	chip(time, "Together", entry.together, func() -> void:
		entry.together = not entry.together
		entry.how = "guided" if entry.together else "planned"
		desk.redraw(), "heart")
	if not lesson.is_empty() and not lesson.quiet and lesson.levels.size() > 1:
		var levels := flow()
		for l: Array in [["", "Each child’s own level"]] + Registry.LEVELS.filter(func(one: Array) -> bool: return one[0] in lesson.levels):
			chip(levels, l[1], l[0] == entry.get("level", ""), func() -> void:
				entry.level = l[0]
				desk.redraw())
	foot("Keep it" if args.has("change") else "Add it", "yes", func() -> void:
		if str(entry.get("title", "")).strip_edges().is_empty():
			desk.say(tr("Give it a name first."))
			return
		desk.answer(args.then, entry), "Add")
