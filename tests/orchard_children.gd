extends RefCounted
## Made-up children for the orchard's tests and its preview, played into a
## throwaway garden through the same calls the game uses. Nobody's garden is
## read. "new" has done nothing, "begun" a few things, "grown" a good deal.

const BEGUN := [["garden_bean_row", 2, true], ["home_eggs", 3, true], ["share_seeds", 4, false], ["home_pour_water", 5, true], ["sower", 6, true]]
const LATER := [["farm_egg_boxes", 9, true], ["share_rolls", 10, true], ["supper_list", 12, true], ["farm_feed", 16, true], ["market_count_coins", 17, true],
	["winter_apples", 23, true], ["share_pies", 24, false], ["pick_apples", 25, true], ["farm_milk", 27, true], ["abbey_sow_pots", 30, true], ["share_work", 31, true],
	["share_pies", 33, true], ["calming_storm", 34, true], ["jesus_and_children", 37, true]]


static func move_in(who: String, level := "younger") -> void:
	Settings.persist = false
	Settings.set_value("work_level", level)
	Settings.garden_active = true
	for done: Array in {"new": [], "begun": BEGUN, "grown": BEGUN + LATER}[who]:
		Days.current_day = done[1]
		var def := Content.get_activity(done[0])
		var before := int(WorldState.get_fact(ActivityRunner.completion_fact(def.id), 0))
		Observations.record("activity_started", def.id)
		if not done[2]:
			Observations.record("help_requested", def.id)
		WorldState.increment(ActivityRunner.completion_fact(def.id))
		WorldState.set_fact("activity.%s.last_day" % def.id, Days.current_day)
		Observations.record("activity_completed", def.id, {} if def.ends_quietly() else {"level": level, "practice": false, "heard": null})
		LearningRecord.note(def.id, done[2] and not def.ends_quietly(), level, before)
	Days.current_day += 1
