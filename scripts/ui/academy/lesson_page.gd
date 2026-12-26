extends "res://scripts/ui/academy/academy_page.gd"
## One lesson: what it is, where this child stands with it, and what can be
## done with it. args: id, level.

const Lessons := preload("res://scripts/learning/lessons.gd")
const BoardSkills := preload("res://scripts/learning/board_skills.gd")


func build() -> void:
	var lesson := Registry.lesson(args.id)
	title = lesson.title
	# "" until a parent picks one: the plan then follows the child's own level.
	var picked: String = args.get("level", "")
	var level: String = picked if not picked.is_empty() else plan.level_for(lesson, child.level)
	var entry := {"lesson": lesson.id, "level": picked}
	var ahead: Array = plan.items.values().filter(func(i: Dictionary) -> bool: return i.lesson == lesson.id and i.state == "planned")
	if not desk.wish.is_empty():
		foot(desk.wish.button, _grant.bind(entry), "Wish")
	else:
		foot("Assign…", func() -> void: desk.go("assign", {"entry": entry}), "Plan", false)
		if not ahead.any(func(i: Dictionary) -> bool: return i.date == Dates.today()):
			foot("Add to today", func() -> void:
				plan.add(entry, Dates.today())
				desk.keep(plan, tr("Added to today."))
				desk.redraw(), "Today")

	var about := card()
	words(about, "“%s”" % lesson.about)
	fact(about, "Subject", ", ".join(lesson.subjects.map(Registry.subject_name)))
	if not lesson.story.is_empty():
		fact(about, "Passage", lesson.story.reference)
	if not lesson.skills.is_empty():
		fact(about, "Practices", ", ".join(lesson.skills))
	fact(about, "Length", tr("About %d min") % lesson.minutes)
	fact(about, "Ages", (tr("%d to %d") % lesson.ages) + "  ·  " + (tr("best with an adult or reader") if lesson.together else tr("child can do it alone")))
	fact(about, "Where", lesson.place_name)
	fact(about, "When", _when(lesson))
	if not lesson.needs.is_empty():
		fact(about, "Goes well after", ", ".join(lesson.needs))
	var do := flow(about)
	if child.open:
		tap(do, tr("Start with %s") % child.name, func() -> void: desk.practise(lesson.id, level, true)).name = "Practise"
	tap(do, "Preview", func() -> void: desk.practise(lesson.id, level, false)).name = "Preview"
	tap(do, "Add to unit", _into_unit.bind(entry)).name = "Unit"
	var liked: bool = lesson.id in papers.favourites
	tap(do, "Remove favorite" if liked else "Add to favorites", func() -> void:
		papers.set_favourite(lesson.id, not liked)
		desk.keep_papers()
		desk.redraw()).name = "Favourite"
	small(about, tr("Preview changes nothing. Started with %s, it is recorded as completed.") % child.name if child.open else tr("Preview changes nothing. To record it for %s, open their garden first.") % child.name)

	var use := card(child.name)
	var known: Dictionary = child.progress.get(lesson.id, {})
	var said := Family.said(known, lesson.quiet)
	words(use, " ".join(said) if not said.is_empty() else "Not started.").name = "Said"
	if not lesson.quiet and not known.get("shows", []).is_empty():
		fact(use, "Done without help", ", ".join(Registry.skill_words(known.shows)))
	if not lesson.quiet and lesson.levels.size() > 1:
		var pick := flow(use)
		for l: String in lesson.levels:
			chip(pick, Registry.level_short(l), l == level, func() -> void:
				args.level = l
				desk.redraw()).name = "Level_" + l
		var asks := BoardSkills.of(Content.get_activity(lesson.id).steps_at(level))
		if not asks.is_empty():
			fact(use, "At this level", ", ".join(asks))
	ahead.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.date < b.date)
	if not ahead.is_empty():
		var dated := list("Scheduled")
		for item: Dictionary in ahead.slice(0, 3):
			row(dated, day_name(item.date) if not item.date.is_empty() else "Unscheduled", tr(HOW[item.how]), func() -> void: desk.go("item", {"id": item.id})).name = "Planned"

	if not lesson.after.is_empty():
		var before := list("Follows on from")
		for id: String in lesson.after:
			lesson_row(before, Registry.lesson(id))
	var close_by := Registry.related(lesson.id)
	if not close_by.is_empty():
		var alike := list("Similar lessons")
		for other in close_by:
			lesson_to_add(alike, other)


## When the garden brings it by itself. A lesson started or assigned from here
## doesn't wait for that.
func _when(lesson: Dictionary) -> String:
	var next: Array = lesson.days.filter(func(d: int) -> bool: return d >= child.day)
	if lesson.days.is_empty():
		var there := Lessons.now(Registry.map() as Curriculum, lesson.id, garden())
		match there["is"]:
			"now", "today":
				return tr("Any day")
			"later":
				return tr("From garden day %d on") % there["at"]["from_day"]
			"needs":
				return tr("After other work in the garden")
			"season":
				return tr("In another season")
			"done":
				return tr("Once, and it is done")
		return tr("Not by itself. Start or assign it.")
	if next.is_empty():
		return tr("Came on garden day %d. You can still start or assign it.") % lesson.days.back()
	return in_days(next[0]) + (tr(", and %d more times") % (next.size() - 1) if next.size() > 2 else tr(", and again on day %d") % next[1] if next.size() == 2 else "")


## What the parent came to the library for. If they may choose more than one,
## the library is where they left it.
func _grant(entry: Dictionary) -> void:
	var wish: Dictionary = desk.wish
	if not wish.get("more", false):
		desk.wish = {}
	wish.then.call(entry)
	if wish.get("more", false):
		desk.back()


func _into_unit(entry: Dictionary) -> void:
	var options := papers.units.map(func(u: Dictionary) -> Array: return [u.id, u.title])
	options.append(["", "New unit"])
	ask("Add to which unit?", options, null, func(id: String) -> void:
		if id.is_empty():
			id = papers.add_unit({"title": tr("New unit")})
		papers.add_to_unit(id, entry)
		desk.keep_papers("Added to the unit.")
		desk.go("unit", {"id": id}))
