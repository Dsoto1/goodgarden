extends RefCounted
## What a child is told of a plan, for a parent to see.
##
## The letter, its jobs and the garden's own days stay as they are. Below its
## own words it carries at most one planned thing, and what is planned later in
## the day comes as a little note. The game chooses and brings it (LearningPlan.
## offer, news); nothing here delivers. `next` keeps the same rules for a child
## whose garden is closed, and tests/parent_academy.gd holds the two together:
##  - the first thing planned for that date, in the parent's order;
##  - without one, what still stands on an earlier date, the oldest first. The
##    letter doesn't say that it was meant for another day;
##  - never the open list, and a mere idea only in Guided Garden and Homeschool.

const Plan := preload("res://scripts/academy/child_plan.gd")


## `passed`: the ids of things that need no telling again (Link.told).
static func next(plan: Plan, date: String, passed := []) -> Dictionary:
	for ahead: Array in [plan.on(date), plan.left_over(date)]:
		for item: Dictionary in ahead:
			if _offered(item, plan.mode) and not item.id in passed:
				return item
	return {}


static func _offered(item: Dictionary, mode: String) -> bool:
	return item.state == "planned" and (item.how != "suggested" or mode != "village") and (item.lesson.is_empty() or Content.get_activity(item.lesson) != null)


## Exactly what the parent wrote, or the letter's own plain line.
static func words(item: Dictionary) -> String:
	if not item.words.is_empty():
		return item.words
	var tr_line := TranslationServer.translate("Come find me when you’re ready: %s" if item.how == "guided" else "If you’d like to: %s")
	return str(tr_line) % (TranslationServer.translate(item.title) if Content.get_activity(item.lesson) else item.title)


## The letter this child opens on that garden day, or the next one to come.
static func letter_from(day: int) -> String:
	for d in range(day, Content.days.keys().max() + 1):
		var id := str(Content.get_day(d).get("invitation", ""))
		if not id.is_empty():
			return id
	return ""
