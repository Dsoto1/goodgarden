extends RefCounted
## Two requests for demonstrations on different garden days can suggest
## practicing a skill. The parent's plan and the child's record stay theirs.

const Suggestions := preload("res://scripts/academy/level_suggestions.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const PAIRS := [
	["math", "math.groups.fair_shares", "share_rolls", "share_seeds"],
	["reading", "reading.sounds.first", "book_labels", "village_pantry"],
	["maps", "geography.maps.arrows", "community_map", "find_lamb"],
	["nature", "nature.animals.homes", "pond_creatures", "lake_creatures"],
	["making", "practical.home.set_table", "home_set_table", "set_long_table"],
]


static func run(suite: Node) -> void:
	var map := Curriculum.open()
	for pair: Array in PAIRS:
		var notes := _visit(pair[2], 51) + _visit(pair[3], 52)
		var child := _child(notes)
		var before := child.duplicate(true)
		var plan := Plan.new()
		var offers := Suggestions.review(child, plan)
		var shelf: String = pair[0]
		var skill: String = pair[1]
		var offer: Dictionary = offers.get(shelf, {})
		suite.eq(offers.keys(), [shelf], "one suggestion for %s without duplicating generic skills" % shelf)
		suite.eq(offer.get("skill"), skill, "shared skill in %s" % shelf)
		suite.eq(offer.get("current"), "younger", "stay at the child's level in %s" % shelf)
		var examples: Array = offer.get("examples", [])
		suite.check(examples.any(func(e: Dictionary) -> bool: return e.id == pair[2] and e.day == 51) and examples.any(func(e: Dictionary) -> bool: return e.id == pair[3] and e.day == 52), "the reason points to both activities in %s" % shelf)
		var practice: Array = offer.get("practice", [])
		suite.check(practice.size() == 1 or (practice.size() == 2 and practice.front() != practice.back()), "one or two distinct lessons in %s" % shelf)
		suite.check(practice.all(func(id: String) -> bool: return _teaches(map, id, skill, "younger")), "ordinary practice boards really offer %s" % skill)
		suite.check(child == before and plan.items.is_empty() and plan.reviewed.is_empty() and plan.placement.is_empty(), "opening %s changes nothing" % shelf)
	_signals(suite)
	_placement(suite, map)
	_parts(suite)


static func _child(notes: Array, day := 52, level := "younger") -> Dictionary:
	return {"day": day, "level": level, "facts": {}, "garden": {"observations": notes}}


static func _visit(id: String, day: int, event := "help_requested", level := "younger") -> Array:
	var notes := [{"day": day, "kind": "activity_started", "activity": id, "data": {}}]
	if not event.is_empty():
		notes.append({"day": day, "kind": event, "activity": id, "data": {}})
	notes.append({"day": day, "kind": "activity_completed", "activity": id, "data": {"level": level, "heard": false}})
	return notes


static func _teaches(map: Curriculum, id: String, skill: String, level: String) -> bool:
	var board := Content.get_activity(id)
	if not board or board.ends_quietly() or board.is_reflection():
		return false
	return map.touches(id, level, 0).any(func(t: Dictionary) -> bool: return t.skill == skill and t.as != "met")


static func _quiet(notes: Array) -> bool:
	return Suggestions.review(_child(notes), Plan.new()).is_empty()


static func _signals(suite: Node) -> void:
	var first := _visit("share_rolls", 51)
	var second := _visit("share_seeds", 52)
	suite.check(_quiet(first), "one request isn't a pattern")
	suite.check(_quiet(first + first + _visit("share_seeds", 51)), "one busy garden day isn't a pattern")
	suite.check(_quiet(first + _visit("garden_water", 52)), "help with unrelated Math skills doesn't combine")
	suite.check(_quiet(first.slice(1) + second), "a cropped beginning is uncertain")
	suite.check(_quiet(first + second.slice(0, 2)), "unfinished work doesn't count")
	suite.check(_quiet(first + _visit("share_seeds", 52, "activity_set_aside")), "taking a break doesn't count")
	suite.check(_quiet(first + _visit("share_seeds", 52, "self_correction")), "correcting a piece isn't asking to be shown")
	var heard := _visit("book_labels", 51, "read_aloud_requested") + _visit("village_pantry", 52, "read_aloud_requested")
	heard[2].data.heard = true
	heard.back().data.heard = true
	suite.check(_quiet(heard), "listening to words isn't evidence of difficulty")
	var old := second.duplicate(true)
	old.back().data.clear()
	suite.check(_quiet(first + old), "the level must have been recorded")
	suite.check(_quiet(_visit("good_shepherd", 51) + _visit("good_shepherd", 52) + _visit("harvest_thanks", 51) + _visit("harvest_thanks", 52)), "stories and prayers are private")
	suite.check(_quiet(_visit("share_rolls", 24) + second), "a request 28 days ago is outside the window")
	suite.check(_quiet(first + _visit("share_seeds", 53)), "future notes can't count")
	suite.check(_quiet(_visit("share_rolls", 49) + _visit("share_seeds", 50) + _visit("share_rolls", 51, "")), "later independent work on the same skill clears the suggestion")


static func _placement(suite: Node, map: Curriculum) -> void:
	var child := _child(_visit("share_rolls", 51) + _visit("share_seeds", 52))
	var plan := Plan.new()
	var original: Array = Suggestions.review(child, plan).get("math", {}).get("practice", [])
	for id: String in original:
		plan.add({"lesson": id}, "2026-09-16")
	var remaining: Array = Suggestions.review(child, plan).get("math", {}).get("practice", [])
	suite.check(not original.is_empty() and remaining.all(func(id: String) -> bool: return not plan.ahead().has(id) and _teaches(map, id, "math.groups.fair_shares", "younger")), "don't offer scheduled work again or a special-day-only variant")
	plan = Plan.new()
	child.level = "older"
	suite.check(Suggestions.review(child, plan).is_empty(), "work at another level isn't evidence here")
	plan.place("math", "younger")
	suite.check(Suggestions.review(child, plan).has("math"), "the subject override takes priority")
	plan.reviewed.math = 51
	suite.check(Suggestions.review(child, plan).is_empty(), "a decision waits for fresh days of work")
	var top := _visit("book_labels", 51, "help_requested", "oldest") + _visit("village_pantry", 52, "help_requested", "oldest")
	top[2].data.practice = true
	top.back().data.practice = true
	suite.check(_quiet(top), "trying higher practice lessons doesn't change suggestions at First steps")
	top[2].data.erase("practice")
	top.back().data.erase("practice")
	var offer: Dictionary = Suggestions.review(_child(top, 52, "oldest"), Plan.new()).get("reading", {})
	suite.check(offer.get("current") == "oldest" and not offer.get("practice", []).is_empty(), "Reaching can still offer practice")


static func _parts(suite: Node) -> void:
	# Both ask for a sequence and a clock. Never infer which is hard from
	# ambiguous old records, or suggest reading from a request on the clock.
	var one := _visit("abbey_day", 51)
	var two := _visit("coast_set_sail", 52)
	suite.check(_quiet(one + two), "legacy notes with several parts are inconclusive")
	one[1].data.part = 2
	two[1].data.part = 1
	suite.check(_quiet(one + two), "two different boards need different practice")
	two[1].data.part = 2
	var got := Suggestions.review(_child(one + two), Plan.new())
	suite.check(got.keys() == ["math"] and got.math.skill == "math.time.clock_hours", "help with both clocks never labels reading")
	suite.check(got.get("math", {}).get("examples", []).size() == 2 and got.math.examples[0].part == 2, "parents can see which part was shown")
	two[1].data.part = 2.5
	suite.check(_quiet(one + two), "a malformed note in a closed garden cannot be rounded to a different part")
	two[1].data.part = 15
	suite.check(_quiet(one + two), "a missing part cannot establish difficulty")
	var notes := _visit("share_rolls", 49) + _visit("share_seeds", 50)
	var results := Suggestions.review(_child(notes), Plan.new())
	suite.check(results.get("math", {}).get("practice", []).all(func(id: String) -> bool: return id not in ["share_rolls", "share_seeds"]), "prefer a new context over repeating the two examples")
	var much := notes + _visit("garden_water", 51, "") + _visit("garden_measure", 51, "") + _visit("garden_flower_border", 52, "") + _visit("bakery_baskets", 53, "")
	var choice := Suggestions.review(_child(much, 53), Plan.new())
	suite.check(choice.get("math", {}).has("practice") and not choice.math.has("next"), "practice takes priority over a conflicting move up")
	var newer := Plan.new()
	newer.status = "newer"
	suite.check(Suggestions.review(_child(notes), newer).is_empty(), "no practice prompt for a read-only plan")
	var older := _visit("city_share_bread", 51, "help_requested", "older") + _visit("farm_feed", 52, "help_requested", "older")
	var leftover: Dictionary = Suggestions.review(_child(older, 52, "older"), Plan.new()).get("math", {})
	suite.eq(leftover.get("skill"), "math.groups.left_over", "practice the more specific skill when the work includes a remainder")
	var clocks := [{"primitive": "set_clock"}, {"primitive": "set_clock"}]
	var clock_skills := [{"board": "set_clock", "skill": "math.time.elapsed", "as": "checked"}]
	suite.check(Suggestions.Practice.shown(clocks, [1], clock_skills).is_empty(), "ambiguous steps of the same kind cannot identify a skill")
