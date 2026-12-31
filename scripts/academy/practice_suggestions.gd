extends RefCounted
## Advice for a parent. A demonstration is a choice, never a failed attempt.
## Use the same per-day rows as level reviews. Nothing runs during play.

const Lessons := preload("res://scripts/learning/lessons.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")

## Prefer the particular task to a generic skill on the same board. Following
## a map can involve reading too, and sorting habitats involves sorting.
const FOCUS := {
	"match_to_outline": "practical.home.", "sort_into_bins": "nature.",
	"look_closely": "nature.", "follow_directions": "geography.",
	"share_equally": "math.groups.left_over",
	"set_clock": "math.time.", "balance_scale": "science.",
	"fill_order": "reading.use.", "sequence_cards": "nature.",
}


## One skill per requested demonstration. Older notes don't identify which
## part of a long lesson was shown, so only use those on single boards.
static func shown(steps: Array, parts: Array, touches: Array) -> Dictionary:
	var out := {}
	for part: int in parts:
		if part == 0 and steps.size() != 1:
			continue
		var index := maxi(0, part - 1)
		if index >= steps.size():
			continue
		var board := str(steps[index].get("primitive", ""))
		# Curriculum merges identical board types across a lesson. Without
		# a unique match the skill might belong to a different part.
		if steps.size() > 1 and steps.filter(func(step: Dictionary) -> bool: return step.get("primitive") == board).size() != 1:
			continue
		var chosen := ""
		for t: Dictionary in touches:
			if t.board != board or t.as not in ["checked", "guided"]:
				continue
			if chosen.is_empty():
				chosen = t.skill
			if FOCUS.has(board) and str(t.skill).begins_with(FOCUS[board]):
				chosen = t.skill
				break
		if not chosen.is_empty():
			out[chosen] = part
	return out


## Newest first. An independent finish closes a run of requests. A second
## tap or another board on the same garden day is still only one day.
static func review(rows: Dictionary, child: Dictionary, plan: Plan, map: Curriculum) -> Dictionary:
	var visits := rows.values()
	visits.reverse()
	var resolved := {}
	var by_skill := {}
	for visit: Dictionary in visits:
		if visit.alone:
			for skill: String in visit.skills:
				resolved[skill] = true
		for skill: String in visit.shown:
			if resolved.has(skill):
				continue
			var examples: Dictionary = by_skill.get_or_add(skill, {})
			if not examples.has(visit.day):
				examples[visit.day] = {"id": visit.id, "day": visit.day, "part": visit.shown[skill]}
			if examples.size() == 2:
				var picks := _lessons(map, skill, visit.level, examples.values(), child, plan)
				if not picks.is_empty():
					return {"current": visit.level, "skill": skill, "practice": picks, "examples": examples.values()}
				resolved[skill] = true
	return {}


## Practice always opens the ordinary board. Some jobs teach the skill only
## on a special day. A mixed lesson may follow a different subject's level.
static func _lessons(map: Curriculum, skill: String, level: String, examples: Array, child: Dictionary, plan: Plan) -> Array[String]:
	var where := {"day": child.day, "facts": child.get("facts", {}), "placement": {"": child.level}.merged(plan.placement, true)}
	var ahead := plan.ahead()
	var fresh: Array[String] = []
	var familiar: Array[String] = []
	for match_of: Dictionary in Lessons.practice(map, skill, where):
		var id: String = match_of.material
		if not match_of.practise or ahead.has(id) or not Curriculum.is_activity(id):
			continue
		var lesson := Registry.lesson(id)
		if lesson.is_empty() or lesson.quiet or plan.level_for(lesson, child.level) != level:
			continue
		if not map.touches(id, level, 0).any(func(t: Dictionary) -> bool: return t.skill == skill and t.as in ["checked", "guided"]):
			continue
		if id in fresh or id in familiar:
			continue
		if id == examples[0].id or id == examples[1].id:
			familiar.append(id)
		else:
			fresh.append(id)
		if fresh.size() == 2:
			break
	fresh.append_array(familiar)
	return fresh.slice(0, 2)
