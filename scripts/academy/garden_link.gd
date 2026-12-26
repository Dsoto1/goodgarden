extends RefCounted
## The one door between the Parent Academy and what the garden keeps for it
## (docs/design/LEARNING_CONTRACT.md): the plan, the record of what was done,
## and practice. Everything else in the Academy asks here.

## For tests and the preview, which must never reach a family's gardens:
## something with the same calls (tests/academy_stand_in.gd).
static var stand_in: Object


static func _apart() -> bool:
	return is_instance_valid(stand_in)


## A copy of one child's plan, {} when there is none. `child` is Family.identity.
static func papers(child: String) -> Dictionary:
	return stand_in.call("papers", child) if _apart() else LearningPlan.papers(child)


static func keep(child: String, plan: Dictionary) -> bool:
	return stand_in.call("keep", child, plan) if _apart() else LearningPlan.keep(child, plan)


## What all the children share.
static func family() -> Dictionary:
	return stand_in.call("family") if _apart() else LearningPlan.family()


static func keep_family(shared: Dictionary) -> void:
	if _apart():
		stand_in.call("keep_family", shared)
	else:
		LearningPlan.keep_family(shared)


## What was finished, from a garden's facts: lesson -> {times, alone, level,
## first, last, days, known}.
static func record(facts: Dictionary) -> Dictionary:
	return stand_in.call("read", facts) if _apart() else LearningRecord.read(facts)


## A lesson was finished on an Academy page together with the child of the open
## garden. It is remembered like any other, and may tick a thing in the plan.
static func practised(lesson: String, helped: bool, level: String) -> bool:
	return stand_in.call("practised", lesson, helped, level) if _apart() else ActivityRunner.practised(lesson, helped, level)


## What a child has been told of today by a letter or a note, from a garden's
## facts: ids, the last one first. The others are things without a lesson.
static func told(facts: Dictionary) -> Array:
	return [] if _apart() else LearningPlan.told_today(facts)
