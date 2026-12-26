extends "res://scripts/ui/academy/academy_page.gd"
## One lesson, for the parent to look into. What can be done with it comes
## first, and everything there is to know about it after that. args: id, level.

const BoardSkills := preload("res://scripts/learning/board_skills.gd")


func build() -> void:
	var lesson := Registry.lesson(args.id)
	title = lesson.title
	icon = lesson_icon(lesson)
	# "" until a parent picks one: the plan then follows the child's own level.
	var picked: String = args.get("level", "")
	var level: String = picked if not picked.is_empty() else plan.level_for(lesson, child.level)
	var entry := {"lesson": lesson.id, "level": picked}
	var ahead: Array = plan.items.values().filter(func(i: Dictionary) -> bool: return i.lesson == lesson.id and i.state == "planned")
	if not desk.wish.is_empty():
		foot(desk.wish.button, "yes", _grant.bind(entry), "Wish")
	elif not ahead.any(func(i: Dictionary) -> bool: return i.date == Dates.today()):
		foot("Add for today", "sun", func() -> void:
			plan.add(entry, Dates.today())
			desk.keep(plan, tr("Planned for %s today.") % child.name)
			desk.redraw(), "Today")
	var about := card()
	words(about, lesson_line(lesson), "SmallLabel")
	words(about, "“%s”" % lesson.about)
	if not lesson.skills.is_empty():
		_fact(about, "Practises", "  ·  ".join(lesson.skills))
	var do := flow(about)
	tap(do, "Another day…" if desk.children.size() < 2 else "Another day, or for others too…", "calendar", func() -> void: desk.go("assign", {"entry": entry})).name = "Plan"
	tap(do, "Put in a unit…", "box", _into_unit.bind(entry)).name = "Unit"
	var liked: bool = lesson.id in papers.favourites
	tap(do, "Not a favourite" if liked else "Favourite", "star", func() -> void:
		papers.set_favourite(lesson.id, not liked)
		desk.keep_papers()
		desk.redraw()).name = "Favourite"

	var use := card()
	head(use, tr("For %s") % child.name)
	ahead.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.date < b.date)
	for item: Dictionary in ahead.slice(0, 3):
		var line := HBoxContainer.new()
		use.add_child(line)
		var when := words(line, tr("In the plan for %s.") % day_words(item.date) if not item.date.is_empty() else tr("On the open list."))
		when.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		when.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tap(line, "Open it", "calendar", func() -> void: desk.go("item", {"id": item.id})).name = "Planned"
	var known: Dictionary = child.progress.get(lesson.id, {})
	var said := Family.said(known, lesson.quiet)
	words(use, " ".join(said) if not said.is_empty() else "Not explored yet.")
	if not lesson.quiet and not known.get("shows", []).is_empty():
		_fact(use, "Shown without help", "  ·  ".join(Registry.skill_words(known.shows)))
	if lesson.quiet:
		words(use, "A story is never marked. Only that it was chosen is written down.", "SmallLabel")
	elif lesson.levels.size() > 1:
		var pick := flow(use)
		for l: String in lesson.levels:
			chip(pick, Registry.level_name(l), l == level, func() -> void:
				args.level = l
				desk.redraw())
		var asks := BoardSkills.of(Content.get_activity(lesson.id).at_level(level).steps)
		if not asks.is_empty():
			_fact(use, "Here it asks for", "  ·  ".join(asks))

	var try := card()
	head(try, "Open it here")
	words(try, tr("Nothing is planted, given or told in the village. When %s does it with you, it is remembered as done, also in the plan.") % child.name if child.open else tr("Nothing in the garden changes. To do it together with %s and have it remembered, open their garden first.") % child.name, "SmallLabel")
	var open := flow(try)
	if child.open:
		tap(open, tr("Do it with %s") % child.name, child.icon, func() -> void: desk.practise(lesson.id, level, true)).name = "Practise"
	tap(open, "Only look at it myself", "lens", func() -> void: desk.practise(lesson.id, level, false)).name = "Preview"

	var more := card()
	_fact(more, "The hands are", ", ".join(lesson.kinds).to_lower())
	_fact(more, "Suits", tr("about %d to %d years") % lesson.ages + ("; " + (tr("better with somebody who reads") if lesson.together else tr("a child can do it alone"))))
	if not lesson.needs.is_empty():
		_fact(more, "Goes well after", "  ·  ".join(lesson.needs))
	if not lesson.days.is_empty():
		_fact(more, "In the story", tr("garden day %s (%s)") % [", ".join(lesson.days.slice(0, 4).map(str)), ", ".join(lesson.seasons)])
	if not lesson.after.is_empty():
		words(more, "It follows from:", "SmallLabel")
		for id: String in lesson.after:
			lesson_row(more, Registry.lesson(id))
	var close_by := Registry.related(lesson.id)
	if not close_by.is_empty():
		head(self, "Others like it")
		for other in close_by:
			lesson_to_add(self, other)


## What the parent came to the library for. If they may choose more than one,
## the library is where they left it.
func _grant(entry: Dictionary) -> void:
	var wish: Dictionary = desk.wish
	if not wish.get("more", false):
		desk.wish = {}
	wish.then.call(entry)
	if wish.get("more", false):
		desk.back()


func _fact(into: Control, name_words: String, value: String) -> void:
	words(into, "%s: %s" % [tr(name_words), value], "SmallLabel")


func _into_unit(entry: Dictionary) -> void:
	var options := papers.units.map(func(u: Dictionary) -> Array: return [u.id, u.title, "box"])
	options.append(["", "A new unit…", "seedling"])
	ask("Which unit?", options, null, func(id: String) -> void:
		if id.is_empty():
			id = papers.add_unit({"title": tr("New unit")})
		papers.add_to_unit(id, entry)
		desk.keep_papers("Added to the unit.")
		desk.go("unit", {"id": id}))
