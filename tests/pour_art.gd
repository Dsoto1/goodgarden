extends RefCounted
## Test real lesson selections. An atlas picture may appear at any
## level without changing where the child has to pour.

const Paint := preload("res://scripts/activity/activity_art.gd")
const Art := preload("res://scripts/activity/pour_art.gd")


static func run(suite: Node) -> void:
	var seen := {}
	var sources := {}
	var problems := []
	for id: String in Content.activities:
		var lesson := Content.get_activity(id)
		for cfg: Dictionary in lesson.at_level("older").steps:
			if cfg.primitive != "pour_to_line":
				continue
			var step: ActivityStep = suite._make_step("pour_to_line", cfg, {"activity_id": id})
			var source: String = step.jug.data.painting
			sources[source] = true
			var glass: Art = step.glasses.front()
			seen[id] = [glass.vessel, glass.liquid]
			if not Paint.picture(source) or not Rect2(Vector2.ZERO, step.jug.size).has_point(Art.LIPS[source]):
				problems.append(id)
			for i in step.glasses.size():
				var cup: Art = step.glasses[i]
				if cup.mark != step.lines[i] or cup.words != suite.tr(cfg.labels[i]):
					problems.append(id)
				if cup.vessel in ["jug", "cup"] and not cup._has_point(Vector2(111, 63)):
					problems.append(id)
				if i > 0 and cup._has_point(step.glasses[i - 1].position + cup.size / 2.0 - cup.position):
					problems.append(id)
			step.free()
	suite.check(seen.size() == 11 and sources.size() == 6 and problems.is_empty(), "all pictured pitchers pour from their lip and keep each fraction and target separate %s" % [problems])
	suite.check(seen.abbey_honey == ["jar", "honey"] and seen.grove_bird_feeders == ["feeder", "grain"], "honey and birdseed look different even with the same original liquid key")
	suite.check(seen.sea_water_casks == ["cask", "water"] and seen.farm_milk == ["jug", "milk"] and seen.feast_milk == ["cup", "milk"], "casks, milk jugs and cups follow their story")
