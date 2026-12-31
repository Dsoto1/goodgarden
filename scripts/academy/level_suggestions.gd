extends RefCounted
## A reason for the parent to look, never a score or an automatic change.
## Only the Academy asks. Totals (including the highest level ever reached)
## cannot tell us which work was independent at the child's current level.

const Plan := preload("res://scripts/academy/child_plan.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")
const Practice := preload("res://scripts/academy/practice_suggestions.gd")
const WINDOW := 28 # garden days, so a holiday away doesn't matter
const SAMPLE := 5


static func review(child: Dictionary, plan: Plan) -> Dictionary:
	var entries: Array = child.garden.get("observations", [])
	if plan.status == "newer" or entries.is_empty():
		return {}
	var judge := Registry.judge()
	if not judge:
		return {}
	var recent := {}
	var start := ""
	var on := 0
	var helped := false
	var parts := []
	# A cropped log can begin halfway through a lesson. Parent previews and
	# work done together also lack a matching start in the child's notebook.
	for entry: Variant in entries:
		if not entry is Dictionary:
			continue
		var day := int(entry.get("day", 0))
		if day < 1 or day > child.day or day <= child.day - WINDOW:
			continue
		var id := str(entry.get("activity", ""))
		var kind := str(entry.get("kind", ""))
		if kind == "activity_started":
			start = id
			on = day
			helped = false
			parts.clear()
		elif not id.is_empty() and id == start and day == on:
			match kind:
				"self_correction": helped = true
				"help_requested":
					helped = true
					var data: Variant = entry.get("data")
					var part := int(data.get("part", 0)) if data is Dictionary else 0
					if part not in parts:
						parts.append(part)
				"activity_set_aside": start = ""
				"activity_completed":
					if entry.get("data") is Dictionary:
						_finish(recent, judge, child.level, plan, id, day, helped, parts, entry.data)
					start = ""
	var out := {}
	for s: Array in Registry.SUBJECTS:
		var shelf: String = s[0]
		if recent.has(shelf):
			# One invitation per subject. Don't offer a higher level and
			# extra practice on the same evidence.
			var offer := Practice.review(recent[shelf], child, plan, judge.curriculum)
			if offer.is_empty():
				offer = _consider(recent[shelf], shelf, plan)
			if not offer.is_empty():
				out[shelf] = offer
	return out


static func _finish(recent: Dictionary, judge: Object, overall: String, plan: Plan, id: String, day: int, helped: bool, parts: Array, data: Dictionary) -> void:
	var level := str(data.get("level", ""))
	if level not in LearningRecord.LEVELS:
		return
	var def := Content.get_activity(id)
	if not def or def.ends_quietly() or def.is_reflection():
		return
	var map: Curriculum = judge.curriculum
	var date := 0 if data.get("practice", false) else day
	var touches := map.touches(id, level, date)
	var shown := {} if parts.is_empty() else Practice.shown(def.on_day(date).steps_at(level), parts, touches)
	for touch: Dictionary in touches:
		if touch.as not in ["guided", "checked"]:
			continue
		var shelf: String = Curriculum.SHELVES.get(map.skill(touch.skill).subject, "")
		if shelf in ["", "bible"] or plan.placement.get(shelf, overall) != level or day <= plan.reviewed.get(shelf, 0):
			continue
		if touch.as == "guided" and touch.board not in map.notes_put_backs:
			continue # no way to know whether the board helped
		# One opportunity per lesson per day. Replaying after a hint cannot
		# turn the same day's work into independent evidence.
		var rows: Dictionary = recent.get_or_add(shelf, {})
		var key := "%d/%s" % [day, id]
		var row: Dictionary = rows.get(key, {"id": id, "day": day, "level": level, "alone": true, "skills": [], "shown": {}})
		rows.erase(key) # a repeat is still the most recent attempt
		rows[key] = row
		if shown.has(touch.skill):
			row.shown[touch.skill] = shown[touch.skill]
		if helped or (shelf == "reading" and data.get("heard") == true) or not judge.doubt_for(touch, 0, data.get("heard")).is_empty():
			row.alone = false
		if touch.skill not in row.skills:
			row.skills.append(touch.skill)


static func _consider(rows: Dictionary, shelf: String, plan: Plan) -> Dictionary:
	var last := rows.values().slice(-SAMPLE)
	if not last.back().alone or last.back().level == LearningRecord.LEVELS.back():
		return {}
	var current: String = last.back().level
	var next: String = LearningRecord.LEVELS[LearningRecord.LEVELS.find(current) + 1]
	var examples := []
	var days := {}
	var different := {}
	var skills := {}
	last.reverse()
	for row: Dictionary in last:
		if not row.alone:
			continue
		examples.append({"id": row.id, "day": row.day})
		days[row.day] = true
		different[row.id] = true
		for skill: String in row.skills:
			skills[skill] = true
	# Maps has one skill per level, demonstrated on different routes.
	if examples.size() < 4 or days.size() < 3 or different.size() < 3 or (skills.size() < 2 and shelf != "maps"):
		return {}
	for row: Dictionary in last:
		if row.alone and _changes(row, shelf, next, plan):
			return {"current": current, "next": next, "days": days.size(), "examples": examples, "skills": skills.keys(), "changed": row.id}
	return {}


## Some activities stay the same at the next level. And a mixed lesson
## can already be following another subject's explicit level.
static func _changes(row: Dictionary, shelf: String, next: String, plan: Plan) -> bool:
	for other: String in Registry.lesson(row.id).subjects:
		if other == shelf:
			var board := Content.get_activity(row.id)
			return board.steps_at(row.level) != board.steps_at(next)
		if plan.placement.has(other):
			break
	return false
