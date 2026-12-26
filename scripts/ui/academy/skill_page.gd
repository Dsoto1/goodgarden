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
	icon = skill_icon(learner, id)
	var about := card()
	words(about, _map.tr(str(skill.get("can", ""))))
	if skill.has("look_for"):
		words(about, tr("You might see it when your child: %s") % _map.tr(str(skill.look_for)), "SmallLabel")
	var ages: Array = _map.level(skill.level).get("ages", [])
	words(about, "%s  ·  %s" % [Registry.subject_name(Curriculum.SHELVES.get(skill.subject, "")), tr("suits “%s”") % Registry.level_short(skill.level) + (tr(", about %d to %d years") % ages if ages.size() == 2 else "")], "SmallLabel")

	_evidence(learner.about(id), learner.words(id))
	_work(id)

	var around := card()
	head(around, "Around it")
	for side: Array in [["Usually comes after", _map.before(id)], ["Leads on to", _map.leads_to(id)]]:
		if side[1].is_empty():
			continue
		words(around, side[0], "SmallLabel")
		var some := flow(around)
		for other: String in side[1]:
			tap(some, _map.label(other), "", func() -> void: desk.go("skill", {"skill": other})).name = "Skill_" + other.replace(".", "_")
	if around.get_child_count() == 1:
		around.get_parent().hide()


## What happened, on which garden day, in which work. A parent can follow
## every word back to an occasion.
func _evidence(known: Dictionary, said: String) -> void:
	var box := card()
	head(box, tr("What %s’s garden shows") % child.name)
	words(box, said).name = "Said"
	var seen: Array = known.occasions.duplicate()
	seen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.day > b.day)
	for one: Dictionary in seen.slice(0, SEEN):
		words(box, tr("Garden day %d, “%s”: %s.") % [one.day, _map.label(one.lesson), tr(one.why)] if one.day > 0 else tr("“%s”: %s.") % [_map.label(one.lesson), tr(one.why)], "SmallLabel")
	for one: Dictionary in known.home.slice(-SEEN):
		own_words(box, tr("You, on %s: %s") % [Dates.words(one.date) if Dates.valid(one.date) else tr("another day"), one.title if not str(one.title).is_empty() else _map.label(one.lesson)] + (". " + one.note if not str(one.note).is_empty() else ""), "SmallLabel")
	if not known.unknown.is_empty():
		words(box, tr("Finished before the garden kept how: %s.") % ", ".join(known.unknown.slice(0, 3).map(_map.label)), "SmallLabel")


func _work(id: String) -> void:
	var box := card()
	head(box, "Work for it")
	var shelf: String = Curriculum.SHELVES.get(_map.skill(id).subject, "")
	var own: String = plan.placement.get(shelf, child.level)
	var offered := _map.offered_at(id)
	var level: String = args.get("level", own if own in offered or offered.is_empty() else offered[0])
	if offered.size() > 1:
		var pick := flow(box)
		for l in offered:
			chip(pick, Registry.level_short(l), l == level, func() -> void:
				args.level = l
				desk.redraw()).name = "Level_" + l
	var found := Lessons.practice(_map, id, garden().merged({"placement": {"": level}}, true))
	var lessons := found.filter(func(r: Dictionary) -> bool: return Curriculum.is_activity(r.material) and not _map.materials.get(r.material, {}).get("private", false))
	for r: Dictionary in lessons.slice(0, WORK):
		lesson_to_add(box, Registry.lesson(r.material), level if level != own else "")
	if lessons.size() > WORK:
		tap(flow(box), tr("All %d in the library") % lessons.size(), "book", func() -> void: desk.go("lessons", {"find": {"skill": _map.label(id), "level": level}, "deep": true})).name = "All"
	var others := found.filter(func(r: Dictionary) -> bool: return not Curriculum.is_activity(r.material))
	if not others.is_empty():
		words(box, tr("Also in the valley or for home: %s.") % ", ".join(others.slice(0, 5).map(func(r: Dictionary) -> String: return r.label)), "SmallLabel")
	if found.is_empty():
		words(box, "The garden has nothing for this yet.", "SmallLabel")
	tap(flow(box), "Plan something of our own for it", "home", func() -> void: desk.go("own", {
		"entry": {"minutes": 30, "how": "guided", "together": true, "skills": [id]},
		"then": func(entry: Dictionary) -> void:
			plan.add(entry, Dates.today())
			desk.keep(plan, tr("Planned for %s today.") % child.name)})).name = "Own"
