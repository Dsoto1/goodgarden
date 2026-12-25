extends RefCounted
## The whole year, for each of the three levels: every counting, sharing, money,
## clock, measuring and reading board can be played to its end, and the work of
## the oldest children really is their own.

const Play := preload("res://tests/play_board.gd")


static func run(suite: Node) -> void:
	_weeks(suite)
	for id: String in Content.activities:
		var work: ActivityDefinition = Content.activities[id]
		var versions: Array[ActivityDefinition] = [work]
		for choice: Dictionary in work.variations:
			versions.append(work.with_variation(choice))
		for version in versions:
			var seen := []
			for level: String in LearningRecord.LEVELS:
				for cfg: Dictionary in version.at_level(level).steps:
					if cfg in seen:
						continue
					seen.append(cfg)
					await _play(suite, "%s/%s (%s)" % [work.id, cfg.id, level], cfg)


static func _play(suite: Node, what: String, cfg: Dictionary) -> void:
	if not str(cfg.primitive) in ["count_into_slots", "share_equally", "tens_and_ones", "set_clock", "share_loaf", "plant_rows", "cut_timber", "read_and_find", "spend_well"] or cfg.has("slots_from") or cfg.get("pieces_from_previous", false):
		return
	var step := PrimitiveRegistry.create(str(cfg.primitive))
	step.reduced_motion = true
	suite.add_child(step)
	step.begin(cfg.duplicate(true), {})
	await Play.solve(suite, step)
	suite.check(step.is_done, "%s can be finished" % what)
	step.free()


## What each level's children meet, week by week.
static func _weeks(suite: Node) -> void:
	var own := 0
	var thin := []
	for week in range(1, 37):
		var here := 0
		for day in range(week * 7 - 6, week * 7 - 1):
			var work := Content.get_activity(str(Content.days[day].get("primary_activity", "")))
			if work:
				work = work.on_day(day)
				here += int(str(work.at_level("oldest").steps) != str(work.at_level("older").steps))
		own += here
		if here < 1:
			thin.append(week)
	suite.check(thin.is_empty(), "every week has something of its own for the oldest (not %s)" % str(thin))
	suite.check(own >= 72, "two such jobs a week on average (%d)" % own)
