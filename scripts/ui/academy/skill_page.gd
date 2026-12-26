extends "res://scripts/ui/academy/academy_page.gd"
## One skill: what it looks like in a child, what the garden saw and when,
## what comes before and after it, and work to plan for it.
## args: skill, level.

const Lessons := preload("res://scripts/learning/lessons.gd")
const SEEN := 5 # occasions shown
const WORK := 6

var _map: Curriculum


func build() -> void:
	_map = Registry.map() as Curriculum
	var id: String = args.skill
	var skill := _map.skill(id)
	var learner: RefCounted = desk.learner()
	title = _map.label(id)
	var about := card()
	words(about, _map.tr(str(skill.get("can", ""))))
	fact(about, "Subject", Registry.subject_name(Curriculum.SHELVES.get(skill.subject, "")))
	var ages: Array = _map.level(skill.level).get("ages", [])
	fact(about, "Level", Registry.level_short(skill.level) + (tr(", about ages %d to %d") % ages if ages.size() == 2 else ""))
	if skill.has("look_for"):
		fact(about, "What to look for", _map.tr(str(skill.look_for)))

	_evidence(learner.about(id), learner.words(id), skill_words(learner, id))
	_work(id)

	var around := card("Related skills")
	for side: Array in [["Builds on", _map.before(id)], ["Leads to", _map.leads_to(id)]]:
		if side[1].is_empty():
			continue
		small(around, side[0])
		var some := flow(around)
		for other: String in side[1]:
			tap(some, _map.label(other), func() -> void: desk.go("skill", {"skill": other})).name = "Skill_" + other.replace(".", "_")
	if around.get_child_count() == 1:
		around.get_parent().hide()


## What happened, on which garden day, in which work. A parent can follow
## every word back to an occasion.
func _evidence(known: Dictionary, said: String, state: String) -> void:
	var box := card(tr("%s: %s") % [child.name, tr(state)])
	words(box, said).name = "Said"
	var seen: Array = known.occasions.duplicate()
	seen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.day > b.day)
	for one: Dictionary in seen.slice(0, SEEN):
		small(box, tr("Day %d, %s: %s") % [one.day, _map.label(one.lesson), tr(one.why)] if one.day > 0 else tr("%s: %s") % [_map.label(one.lesson), tr(one.why)])
	for one: Dictionary in known.home.slice(-SEEN):
		own_words(box, tr("Your note, %s: %s") % [Dates.words(one.date) if Dates.valid(one.date) else tr("another day"), one.title if not str(one.title).is_empty() else _map.label(one.lesson)] + (". " + one.note if not str(one.note).is_empty() else ""), "SmallLabel")
	if not known.unknown.is_empty():
		small(box, tr("Completed earlier, details not recorded: %s.") % ", ".join(known.unknown.slice(0, 3).map(_map.label)))


func _work(id: String) -> void:
	var top := card("Lessons for this skill")
	var shelf: String = Curriculum.SHELVES.get(_map.skill(id).subject, "")
	var own: String = plan.placement.get(shelf, child.level)
	var offered := _map.offered_at(id)
	var level: String = args.get("level", own if own in offered or offered.is_empty() else offered[0])
	if offered.size() > 1:
		var pick := flow(top)
		for l in offered:
			chip(pick, Registry.level_short(l), l == level, func() -> void:
				args.level = l
				desk.redraw()).name = "Level_" + l
	var found := Lessons.practice(_map, id, garden().merged({"placement": {"": level}}, true))
	var lessons := found.filter(func(r: Dictionary) -> bool: return Curriculum.is_activity(r.material) and not _map.materials.get(r.material, {}).get("private", false))
	if offered.size() < 2:
		top.get_parent().hide()
	var box := list("Lessons for this skill" if offered.size() < 2 else "")
	for r: Dictionary in lessons.slice(0, WORK):
		lesson_to_add(box, Registry.lesson(r.material), level if level != own else "")
	if lessons.size() > WORK:
		tap(ending(box), tr("Show all %d") % lessons.size(), func() -> void: desk.go("lessons", {"find": {"skill": _map.label(id), "level": level}, "deep": true})).name = "All"
	var others := found.filter(func(r: Dictionary) -> bool: return not Curriculum.is_activity(r.material))
	if not others.is_empty():
		note(box, tr("Also: %s.") % ", ".join(others.slice(0, 5).map(func(r: Dictionary) -> String: return r.label)))
	if found.is_empty():
		note(box, "No lesson in the game yet.")
	tap(ending(box), "Add custom activity", func() -> void: desk.go("own", {
		"entry": {"minutes": 30, "how": "guided", "together": true, "skills": [id]},
		"then": func(entry: Dictionary) -> void:
			plan.add(entry, Dates.today())
			desk.keep(plan, tr("Added to today."))})).name = "Own"
