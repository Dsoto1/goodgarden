extends "res://scripts/ui/academy/academy_page.gd"
## A child's progress on one page: what was explored in each subject, what they
## do on their own, what is still there to choose, which units are finished, and
## what comes next, when and where. Every line leads to the page that has the
## rest. Counts of things that happened: no score, no ranking, nothing is late.

const FEW := 5
const Portraits := preload("res://scripts/ui/orchard/orchard_portraits.gd")
const TREES := {"math": "math", "reading": "reading", "nature": "nature", "maps": "geography", "making": "art", "bible": "scripture"}

var _map: Curriculum
var _learner: RefCounted


func build() -> void:
	title = "Progress"
	_map = Registry.map() as Curriculum
	_learner = desk.learner()
	foot("Add lesson", func() -> void: desk.go("lessons"), "AddLesson")
	journey_meters()
	_subjects()
	var both := halves(1.2)
	_coming(both[0])
	_alone(both[1])
	_units(both[1])


func _subjects() -> void:
	var title_row := HFlowContainer.new()
	title_row.add_theme_constant_override("h_separation", 24)
	add_child(title_row)
	words(title_row, "Subjects", "PromptLabel").autowrap_mode = TextServer.AUTOWRAP_OFF
	skill_key(title_row)
	var box := grid(1 if Look.roomy() else 2)
	box.name = "Subjects"
	box.add_theme_constant_override("h_separation", 14)
	box.add_theme_constant_override("v_separation", 12)
	var left := new_lessons()
	for s: Array in Registry.SUBJECTS:
		var shelf: String = s[0]
		var panel := PanelContainer.new()
		panel.set_meta(&"shelf", shelf)
		panel.add_theme_stylebox_override("panel", Look.page(Look.PAPER, 14, 10))
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(panel)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 13)
		panel.add_child(line)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(90, 90)
		icon.texture = Portraits.tree(TREES[shelf])
		line.add_child(icon)
		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(details)
		var name_line := HBoxContainer.new()
		details.add_child(name_line)
		var heading := words(name_line, s[1], "PromptLabel")
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var arrow := words(name_line, "›", "PromptLabel")
		arrow.autowrap_mode = TextServer.AUTOWRAP_OFF
		var record: String
		if shelf == "bible":
			var heard: int = _learner.scripture().filter(func(p: Dictionary) -> bool: return p.heard > 0).size()
			record = tr("1 story heard") if heard == 1 else tr("%d stories heard") % heard
			small(details, record)
			var many := _map.passages.values().filter(func(p: Dictionary) -> bool: return p.get("materials", []).any(Curriculum.is_activity)).size()
			small(details, tr("%d stories to choose from") % many)
		else:
			var here := so_far(shelf)
			var fresh: int = left.get(shelf, 0)
			var total := maxf(1, here.all)
			var meter := Look.Bar.new(here.met / total, here.alone / total)
			meter.name = "SkillFill"
			details.add_child(meter)
			record = tr("%d of %d explored") % [here.met, here.all] + "  ·  " + tr("%d on their own") % here.alone
			var counts := small(details, record)
			counts.add_theme_color_override("font_color", Look.INK)
			small(details, tr("1 new lesson left") if fresh == 1 else tr("%d new lessons left") % fresh)
		var open := tap(panel, "", func() -> void: desk.go("curriculum", {"shelf": shelf}), "RowButton")
		open.name = "Open_" + shelf
		open.size_flags_vertical = Control.SIZE_EXPAND_FILL
		open.set_meta(&"spoken", tr(s[1]) + ". " + record)
		open.set_meta(&"row", s[1])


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
