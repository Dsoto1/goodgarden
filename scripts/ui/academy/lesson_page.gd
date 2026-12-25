extends "res://scripts/ui/academy/academy_page.gd"
## One lesson, for the parent to look into. args: id, level.

const BoardSkills := preload("res://scripts/learning/board_skills.gd")


func build() -> void:
	var lesson := Registry.lesson(args.id)
	title = lesson.title
	icon = lesson_icon(lesson)
	# "" until a parent picks one: the plan then follows the child's own level.
	var picked: String = args.get("level", "")
	var level: String = picked if not picked.is_empty() else plan.level_for(lesson, child.level)
	if not desk.wish.is_empty():
		tap(flow(), desk.wish.button, "yes", func() -> void:
			var then: Callable = desk.wish.then
			desk.wish = {}
			then.call({"lesson": lesson.id, "level": picked}), true).name = "Wish"
	var about := card()
	words(about, lesson_line(lesson), "SmallLabel")
	words(about, "“%s”" % lesson.about)
	if not lesson.skills.is_empty():
		_fact(about, "Practises", "  ·  ".join(lesson.skills))
	_fact(about, "The hands are", ", ".join(lesson.kinds).to_lower())
	_fact(about, "Suits", tr("about %d to %d years") % lesson.ages + ("; " + (tr("better with somebody who reads") if lesson.together else tr("a child can do it alone"))))
	if not lesson.needs.is_empty():
		_fact(about, "Goes well after", "  ·  ".join(lesson.needs))
	if not lesson.days.is_empty():
		_fact(about, "In the story", tr("garden day %s (%s)") % [", ".join(lesson.days.slice(0, 4).map(str)), ", ".join(lesson.seasons)])
	if not lesson.after.is_empty():
		words(about, "It follows from:", "SmallLabel")
		for id: String in lesson.after:
			lesson_row(about, Registry.lesson(id))

	var use := card()
	head(use, tr("For %s") % child.name)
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
	var do := flow(use)
	var today := Dates.today()
	tap(do, "Add for today", "sun", func() -> void:
		plan.add({"lesson": lesson.id, "level": picked}, today)
		desk.keep(plan, tr("Planned for %s today.") % child.name)
		desk.redraw(), desk.wish.is_empty()).name = "Today"
	tap(do, "Plan it…", "calendar", func() -> void: desk.go("assign", {"entry": {"lesson": lesson.id, "level": picked}})).name = "Plan"
	tap(do, "Put in a unit…", "box", _into_unit.bind({"lesson": lesson.id, "level": picked})).name = "Unit"
	var liked: bool = lesson.id in papers.favourites
	tap(do, "Not a favourite" if liked else "Favourite", "star", func() -> void:
		papers.set_favourite(lesson.id, not liked)
		desk.keep_papers()
		desk.redraw()).name = "Favourite"

	var try := card()
	head(try, "Open it here")
	words(try, tr("Nothing is planted, given or told in the village. When %s does it with you, it is remembered as done, also in the plan.") % child.name if child.open else tr("Nothing in the garden changes. To do it together with %s and have it remembered, open their garden first.") % child.name, "SmallLabel")
	var open := flow(try)
	if child.open:
		tap(open, tr("Do it with %s") % child.name, child.icon, func() -> void: desk.practise(lesson.id, level, true)).name = "Practise"
	tap(open, "Only look at it myself", "lens", func() -> void: desk.practise(lesson.id, level, false)).name = "Preview"

	var close_by := Registry.related(lesson.id)
	if not close_by.is_empty():
		head(self, "Others like it")
		for other in close_by:
			lesson_row(self, other)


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
