extends RefCounted
## A FIXTURE, not the game: the calls of LearningPlan, LearningRecord and
## ActivityRunner.practised that the Parent Academy uses, kept in memory. The
## Academy's tests and its preview run on it, so neither can reach a garden on
## this device. tests/parent_academy.gd also tries the real ones when the game
## has them.

const Dates := preload("res://scripts/academy/academy_dates.gd")

var plans := {} # child -> text, as the garden keeps it
var shared := {}
var done := {} # child's name -> {lesson: a row of the record}
var full := false # nothing more can be written


func papers(child: String) -> Dictionary:
	var json := JSON.new()
	return json.data if json.parse(plans.get(child, "{}")) == OK and json.data is Dictionary else {}


func keep(child: String, plan: Dictionary) -> bool:
	if full:
		return false
	var out := plan.duplicate()
	out.items = plan.get("items", []).map(func(one: Dictionary) -> Dictionary:
		var short := {}
		for key: String in one:
			if not (one[key] is String and one[key].is_empty()):
				short[key] = one[key]
		return short)
	plans[child] = JSON.stringify(out)
	return true


func family() -> Dictionary:
	return JSON.parse_string(JSON.stringify(shared))


func keep_family(papers_of_all: Dictionary) -> void:
	shared = papers_of_all.duplicate(true)


func read(facts: Dictionary) -> Dictionary:
	return done.get(facts.get("player.name"), {})


## For the open garden: a row in the record, and today's thing ticked.
func practised(lesson: String, helped: bool, level: String) -> bool:
	var rows: Dictionary = done.get_or_add(WorldState.get_fact("player.name"), {})
	var row: Dictionary = rows.get_or_add(lesson, {"times": 0, "alone": 0, "level": "", "first": 1, "last": 1, "days": 1, "known": true})
	row.times += 1
	if not helped:
		row.alone += 1
		row.level = level
	var me := preload("res://scripts/family.gd").identity(1, WorldState.to_save())
	var plan := papers(me)
	for one: Dictionary in plan.get("items", []):
		if one.get("lesson") == lesson and one.state == "planned" and one.get("date") == Dates.today():
			one.merge({"state": "done", "by": "child", "done_on": Dates.today()}, true)
			break
	return plan.is_empty() or keep(me, plan)
