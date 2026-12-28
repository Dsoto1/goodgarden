extends "res://scripts/ui/academy/academy_page.gd"
## A child's progress on one page: what was explored in each subject, what they
## do on their own, what is still there to choose, which units are finished, and
## what comes next, when and where. Every line leads to the page that has the
## rest. Counts of things that happened: no score, no ranking, nothing is late.

const FEW := 5

var _map: Curriculum
var _learner: RefCounted


func build() -> void:
	title = "Progress"
	_map = Registry.map() as Curriculum
	_learner = desk.learner()
	foot("Add lesson", func() -> void: desk.go("lessons"), "AddLesson")
	_journey()
	_subjects()
	var both := halves(1.2)
	_coming(both[0])
	_alone(both[1])
	_units(both[1])


## Calendar position, different activities finished and places actually visited.
## Always read the selected garden, including when another child is playing.
func _journey() -> void:
	var total := int(Content.days.keys().max())
	var heading := tr("Garden day %d of %d") % [child.day, total] if child.day <= total else tr("Garden day %d") % child.day
	var chapter := str(Content.get_day(child.day).get("arc", ""))
	if not chapter.is_empty():
		heading += "  ·  " + tr(chapter)
	var stats := journey(child.progress, child.garden.get("discovery", {}))
	var text := tr("%d of %d activities finished") % [stats.finished, stats.activities]
	text += "  ·  " + tr("%d of %d regions visited beyond the valley") % [stats.visited, stats.regions]
	var line := row(list(), heading, text, func() -> void: desk.go("work"))
	line.name = "Journey"
	var part := line.get_child(0)
	part.add_child(Look.Bar.new(stats.finished / maxf(stats.activities, 1.0)))
	part.move_child(part.get_child(-1), 1)


## Repeat play and lessons shared between subjects count once. Bible stories
## and prayer have their own place and never contribute to this progress bar.
static func journey(progress: Dictionary, discovered: Dictionary) -> Dictionary:
	var out := {"finished": 0, "activities": 0, "visited": 0, "regions": 0}
	for lesson: Dictionary in Registry.all().values():
		if lesson.quiet:
			continue
		out.activities += 1
		out.finished += int(progress.get(lesson.id, {}).get("times", 0) > 0)
	for place: Dictionary in Content.get_world("regions").get("regions", []):
		if place.get("world_map", false) and place.get("reachable", true):
			out.regions += 1
			out.visited += int(discovered.has(place.id))
	return out


func _subjects() -> void:
	var box := list("Subjects", self, "Explored: met in any lesson. On their own: done without help at least once.")
	box.name = "Subjects"
	var left := new_lessons()
	for s: Array in Registry.SUBJECTS:
		var shelf: String = s[0]
		var open := func() -> void: desk.go("curriculum", {"shelf": shelf})
		var line: HBoxContainer
		if shelf == "bible":
			var heard: int = _learner.scripture().filter(func(p: Dictionary) -> bool: return p.heard > 0).size()
			line = row(box, tr(s[1]), (tr("1 story heard") if heard == 1 else tr("%d stories heard") % heard) + "  ·  " + tr("%d to choose from") % _map.passages.values().filter(func(p: Dictionary) -> bool: return p.get("materials", []).any(Curriculum.is_activity)).size(), open)
		else:
			var here := so_far(shelf)
			var new: int = left.get(shelf, 0)
			var said := PackedStringArray([tr("%d of %d skills explored") % [here.met, here.all]])
			if here.alone > 0:
				said.append(tr("%d on their own") % here.alone)
			said.append(tr("1 new lesson left") if new == 1 else tr("%d new lessons left") % new)
			line = row(box, tr(s[1]), "  ·  ".join(said), open)
			var part := line.get_child(0)
			var bar := Look.Bar.new(here.met / maxf(here.all, 1.0), here.alone / maxf(here.all, 1.0))
			part.add_child(bar)
			part.move_child(bar, 1)
		line.set_meta(&"shelf", shelf)


## Lessons this child hasn't finished yet, for each subject.
func new_lessons() -> Dictionary:
	var out := {}
	for lesson in Registry.find({"seen": "new"}, child.progress, child.day):
		for shelf: String in lesson.subjects:
			out[shelf] = out.get(shelf, 0) + 1
	return out


## Skills on a shelf the garden has work for: how many, met, and done alone.
func so_far(shelf: String) -> Dictionary:
	var out := {"all": 0, "met": 0, "alone": 0}
	for id: String in _map.skills:
		if Curriculum.SHELVES.get(_map.skill(id).subject) != shelf or _map.status(id) != "existing":
			continue
		out.all += 1
		out.met += int(_learner.has(id, "encountered") or _learner.worked_on(id))
		out.alone += int(_learner.shown_alone(id))
	return out


## Lessons the story brings by itself, with the day and the place, whether or
## not anything is planned.
func _coming(into: Control) -> void:
	var box := list("Coming up in the garden", into, "These come by themselves, in the child’s own time.")
	box.name = "Coming"
	for one in coming(FEW):
		var lesson: Dictionary = one.lesson
		var line := row(box, lesson.title, "%s  ·  %s  ·  %s" % [in_days(one.day), lesson.place_name, ", ".join(lesson.subjects.slice(0, 1).map(Registry.subject_name))], func() -> void: desk.go("lesson", {"id": lesson.id}))
		line.set_meta(&"lesson", lesson.id)
	if box.get_child_count() < 2:
		note(box, "Nothing new is on its way. Everything in the garden can be done again.")
	tap(ending(box), "Open schedule", func() -> void: desk.go("plan"), "QuietButton").name = "OpenPlan"


func coming(limit: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for lesson: Dictionary in Registry.all().values():
		for on: int in lesson.days:
			if on > child.day or (on == child.day and int(child.progress.get(lesson.id, {}).get("last_day", 0)) != on):
				out.append({"day": on, "lesson": lesson})
				break
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.day < b.day if a.day != b.day else a.lesson.id < b.lesson.id)
	return out.slice(0, limit)


func _alone(into: Control) -> void:
	var known: Array = _learner.skills_with("independent")
	var box := list("Does on their own", into)
	box.name = "Alone"
	for id: String in known.slice(0, FEW):
		row(box, _map.label(id), Registry.subject_name(Curriculum.SHELVES.get(_map.skill(id).subject, "")), func() -> void: desk.go("skill", {"skill": id})).set_meta(&"skill", id)
	if known.is_empty():
		note(box, "Nothing yet. A skill appears here after a lesson finished without help.")
	elif known.size() > FEW:
		tap(ending(box), tr("Show all %d") % known.size(), func() -> void: desk.go("alone"), "QuietButton").name = "AllAlone"


## Units are the milestones a family sets itself. One that is finished stays
## here, whatever becomes of the plan.
func _units(into: Control) -> void:
	var box := list("Units", into)
	box.name = "Units"
	var done := finished_units()
	for one in done.slice(0, FEW):
		var id: String = one.id
		var there := not papers.find_unit(id).is_empty()
		row(box, one.title, one.under, (func() -> void: desk.go("unit", {"id": id})) if there else (func() -> void: desk.go("units")), true).set_meta(&"unit", id)
	var under_way := papers.units.filter(func(u: Dictionary) -> bool:
		var so := Papers.unit_so_far(u.id, plan)
		return so.total > 0 and not so.over)
	for u: Dictionary in under_way.slice(0, 3):
		var so := Papers.unit_so_far(u.id, plan)
		row(box, u.title, tr("In progress: %d of %d done") % [so.done, so.total], func() -> void: desk.go("unit", {"id": u.id}), true).set_meta(&"under_way", u.id)
	if done.is_empty() and under_way.is_empty():
		note(box, "No units yet. A unit groups lessons and activities so you can assign them together.")
	tap(ending(box), "All units", func() -> void: desk.go("units"), "QuietButton").name = "AllUnits"


## [{id, title, under}], the newest first.
func finished_units() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var known := LearningPlan.units_done(child.facts) if not child.facts.is_empty() else {}
	for id: String in known:
		var about := LearningPlan.unit(id, child.facts)
		var name_of := str(about.title)
		if name_of.is_empty():
			name_of = str(papers.find_unit(id).get("title", ""))
		if name_of.is_empty():
			name_of = tr("A unit that was deleted")
		var on := str(known[id])
		var many: int = about.lessons.size()
		var parts := PackedStringArray([tr("Completed %s") % Dates.words(on) if Dates.valid(on) else tr("Completed")])
		if many > 0:
			parts.append(tr("%d lessons") % many if many != 1 else tr("1 lesson"))
		out.append({"id": id, "title": name_of, "under": "  ·  ".join(parts), "on": on})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.on > b.on if a.on != b.on else a.title < b.title)
	return out
