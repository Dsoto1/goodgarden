extends RefCounted
## A suggestion is a question for one parent about one subject. No garden
## or family settings are needed to read the evidence.

const Review := preload("res://scripts/academy/level_suggestions.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const MATH := ["garden_water", "garden_measure", "garden_flower_border", "bakery_baskets"]
const READING := ["book_labels", "market_list", "village_pantry", "plan_tables"]
const MAPS := ["cart_route", "community_map", "book_journey", "find_lamb"]


static func run(suite: Node) -> void:
	var plan := Plan.new()
	var child := _garden(_visits(MATH))
	var before := child.duplicate(true)
	var result := Review.review(child, plan)
	var math: Dictionary = result.get("math", {})
	suite.check(math.get("current") == "younger" and math.get("next") == "older", "four independent lessons can suggest Growing for Math")
	suite.check(math.get("days") == 4 and math.get("skills", []).size() >= 2, "the reason includes the days and different skills")
	var examples: Array = math.get("examples", [])
	suite.check(not examples.is_empty() and examples.all(func(e: Dictionary) -> bool:
		return e.id in MATH and e.day == MATH.find(e.id) + 1), "the examples point to the actual lesson and day")
	suite.eq(child, before, "the review leaves the child's own garden unchanged")
	suite.check(plan.placement.is_empty() and plan.reviewed.is_empty(), "opening the review neither moves the child nor answers for the parent")
	_breadth(suite)
	_support(suite)
	_levels(suite)
	_recent(suite)


static func _garden(notes: Array, today := 10, level := "younger") -> Dictionary:
	return {"day": today, "level": level, "garden": {"observations": notes}}


## Each board was opened and finished, on successive garden days unless
## the test specifies otherwise. Only a completion tells us its level.
static func _visits(ids: Array, first := 1, level := "younger") -> Array:
	var notes := []
	for i in ids.size():
		notes.append({"day": first + i, "activity": ids[i], "kind": "activity_started", "data": {}})
		notes.append({"day": first + i, "activity": ids[i], "kind": "activity_completed", "data": {"level": level}})
	return notes


static func _with_help(id: String, on: int, kind := "help_requested") -> Array:
	var notes := _visits([id], on)
	notes.insert(1, {"day": on, "activity": id, "kind": kind, "data": {}})
	return notes


static func _math(notes: Array, today := 10) -> bool:
	return Review.review(_garden(notes, today), Plan.new()).has("math")


static func _breadth(suite: Node) -> void:
	suite.check(Review.review(_garden([]), Plan.new()).is_empty(), "a fresh garden offers no move")
	var three := _visits(MATH.slice(0, 3))
	suite.check(not _math(three + _visits([MATH[2]], 3)), "a replay of the same lesson on the same day is still one occasion")
	suite.check(_math(three + _visits([MATH[0]], 3)), "three lessons and three days suffice with a fourth independent visit")
	suite.check(not _math(_visits(MATH.slice(0, 2)) + _visits(MATH.slice(2))), "a rush of different lessons on just two days is too soon")
	suite.check(not _math(_visits([MATH[0], MATH[1], MATH[0], MATH[1]])), "returning to just two lessons is too narrow")
	suite.check(not _math(_visits(["garden_water", "bakery_baskets", "home_eggs", "garden_water"])), "the same counting skill in different lessons is still one skill")
	suite.check(Review.review(_garden(_visits(MAPS)), Plan.new()).has("maps"), "different routes can show readiness to try directions without arrows")
	var nature := _visits(["orchard_plant", "abbey_seasons", "farm_seed_to_bread", "orchard_plant"])
	suite.check(Review.review(_garden(nature), Plan.new()).has("nature"), "plant life, the seasons and bread can suggest Growing in Nature")
	var making := _visits(["home_set_table", "plan_tables", "orchard_plant", "garden_bean_row"])
	suite.check(Review.review(_garden(making), Plan.new()).has("making"), "different practical skills can prompt Home and arts")
	var same := _visits(["community_map", "monastery_maps", "mountain_trail", "find_lamb"], 1, "older")
	suite.check(not Review.review(_garden(same, 10, "older"), Plan.new()).has("maps"), "unchanged routes alone give no reason to move on")


static func _support(suite: Node) -> void:
	var three := _visits(MATH.slice(0, 3))
	var fourth: String = MATH[3]
	suite.check(not _math(three + _with_help(fourth, 4)), "a demonstration doesn't count as doing the work independently")
	suite.check(not _math(three + _with_help(fourth, 4) + _visits([fourth], 4)), "an immediate replay doesn't hide that the child asked for help")
	suite.check(not _math(_visits(MATH) + _with_help(fourth, 4)), "a later request for help on the same board still counts")
	suite.check(not _math(three + _with_help(fourth, 4, "self_correction")), "the board returned a piece")
	suite.check(not _math(three + _visits([fourth], 4).slice(1)), "a trimmed observation without its start is uncertain")
	var left := _with_help(fourth, 4, "activity_set_aside")
	suite.check(not _math(three + left), "a stray completion after setting work aside is ignored")
	var legacy := _visits([fourth], 4)
	legacy.back().data.clear()
	suite.check(not _math(three + legacy), "a finish without a recorded level doesn't prove work at this level")
	suite.check(not _math(three + _visits(["good_shepherd", "harvest_thanks"], 4)), "stories and prayers are never evidence for a move")
	var one_help := _with_help(MATH[0], 1) + _visits(MATH, 2)
	suite.check(_math(one_help), "four independent finishes after asking for help leave room for a suggestion")
	suite.check(not _math(_visits(MATH) + _with_help(MATH[0], 5)), "wait when the latest lesson needed help")
	var recent := _with_help(MATH[0], 5) + _with_help(MATH[1], 6) + _visits(MATH.slice(0, 3), 7)
	suite.check(not _math(_visits(MATH) + recent), "older work cannot replace two supported finishes among the last five")
	var reading := _visits(READING)
	suite.check(Review.review(_garden(reading), Plan.new()).has("reading"), "a mix of first sounds, a picture list and a sequence can suggest Growing")
	reading[1].data.heard = true
	suite.check(not Review.review(_garden(reading), Plan.new()).has("reading"), "words read to a child are not evidence of independent reading")


static func _levels(suite: Node) -> void:
	var plan := Plan.new()
	var visits := _visits(MATH)
	var child := _garden(visits, 10, "older")
	suite.check(not Review.review(child, plan).has("math"), "First steps work doesn't suggest Reaching")
	plan.place("math", "younger")
	suite.check(Review.review(child, plan).get("math", {}).get("next") == "older", "the subject override decides which level to review")
	var practice := _visits(MATH, 1, "older")
	for event: Dictionary in practice:
		if event.kind == "activity_completed":
			event.data.practice = true
	suite.check(not Review.review(_garden(practice), plan).has("math"), "a different level chosen for practice cannot stand in for the subject's own work")
	plan.place("math", "oldest")
	suite.check(Review.review(_garden(_visits(MATH, 1, "oldest")), plan).is_empty(), "there is no move above Reaching")
	var growing := Review.review(_garden(_visits(MATH, 1, "older"), 10, "older"), Plan.new())
	suite.check(growing.get("math", {}).get("next") == "oldest", "independent work at Growing can suggest Reaching")


static func _recent(suite: Node) -> void:
	var notes := _visits(MATH)
	suite.check(_math(notes, 28) and not _math(notes, 29), "the 28 garden days include today and the previous 27")
	suite.check(not _math(notes, 3), "observations dated after the current day are ignored")
	var plan := Plan.new()
	plan.reviewed["math"] = 4
	var both := _garden(notes + _visits(MAPS, 5))
	var review := Review.review(both, plan)
	suite.check(not review.has("math") and review.has("maps"), "waiting on Math doesn't hide Maps")
	suite.check(Review.review(_garden(notes), Plan.new()).has("math"), "the same work in a sibling's garden has its own decision")
	suite.check(not Review.review(_garden(_visits(MATH, 4)), plan).has("math"), "work on the decision day isn't reused")
	suite.check(Review.review(_garden(_visits(MATH, 5)), plan).has("math"), "four fresh visits after a decision can prompt another look")
	plan.status = "newer"
	suite.check(Review.review(_garden(_visits(MATH, 5)), plan).is_empty(), "a read-only plan offers no changes")
