extends RefCounted
## The one door between the Parent Academy and what the lead keeps in the
## garden (docs/design/LEARNING_CONTRACT.md): the plan, the record of what was
## done, practice, and the preview of a letter.
##
## Those parts are looked up by path, because they come from another branch.
## Without them nothing can be kept, and `keep` says so. Once everything is on
## main, the look-ups can become plain calls to LearningPlan and LearningRecord.

const PLAN := "res://scripts/learning/learning_plan.gd"
const RECORD := "res://scripts/learning/learning_record.gd"

## For tests and the preview, which must never reach a family's gardens:
## something with the same calls (tests/academy_stand_in.gd).
static var stand_in: Object


## Whether the garden's own parts are in this game.
static func here() -> bool:
	return ResourceLoader.exists(PLAN) and ResourceLoader.exists(RECORD)


static func _plan() -> Object:
	return stand_in if is_instance_valid(stand_in) else (load(PLAN) as Object if here() else null)


## A copy of one child's plan, {} when there is none. `child` is Family.identity.
static func papers(child: String) -> Dictionary:
	var plan := _plan()
	return plan.call("papers", child) if plan else {}


static func keep(child: String, plan: Dictionary) -> bool:
	var keeper := _plan()
	return keeper != null and bool(keeper.call("keep", child, plan))


## What all the children share.
static func family() -> Dictionary:
	var plan := _plan()
	return plan.call("family") if plan else {}


static func keep_family(shared: Dictionary) -> bool:
	var plan := _plan()
	if plan:
		plan.call("keep_family", shared)
	return plan != null


## What was finished, from a garden's facts: lesson -> {times, alone, level,
## first, last, days, known}.
static func record(facts: Dictionary) -> Dictionary:
	if is_instance_valid(stand_in):
		return stand_in.call("read", facts)
	return (load(RECORD) as Object).call("read", facts) if here() else {}


## A lesson was finished on an Academy page together with the child of the open
## garden. It is remembered like any other, and may tick a thing in the plan.
static func practised(lesson: String, helped: bool, level: String) -> bool:
	if is_instance_valid(stand_in):
		return stand_in.call("practised", lesson, helped, level)
	return ActivityRunner.has_method("practised") and bool(ActivityRunner.call("practised", lesson, helped, level))
