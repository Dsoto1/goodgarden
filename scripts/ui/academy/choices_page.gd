extends "res://scripts/ui/academy/academy_page.gd"
## How this child learns, and which days the family keeps. Changing any of it
## loses nothing: plans and records stay.

const MODES := [["village", "Free play"], ["guided", "Guided"], ["homeschool", "Homeschool"]]
const ABOUT := {
	"village": "Your child chooses. You can still schedule lessons.",
	"guided": "Free play, with lessons suggested in your focus subjects.",
	"homeschool": "You schedule the lessons for each day.",
}


func build() -> void:
	title = "Learning"
	level_invitation()
	var who := list(child.name)
	choice(setting(who, "Planning", ABOUT[plan.mode]), MODES, plan.mode, func(mode: String) -> void:
		plan.mode = mode
		desk.keep(plan, "Saved.")
		desk.redraw()).name = "Mode"
	var line := setting(who, "Overall level", LearningRecord.LEVEL_NAMES.get(child.level, ["", ""])[1])
	var level := choice(line, Registry.LEVELS, child.level, func(to: String) -> void:
		Settings.set_value("work_level", to)
		desk.look_again()
		desk.redraw())
	level.name = "WorkLevel"
	if not child.open:
		level.disabled = true
		note(who, tr("To change the overall level, open %s’s garden.") % child.name)
	var levels := list("Level by subject", self, "Ages are a guide. Choose Overall to follow the garden’s level, or set a subject separately. Suggestions appear on Overview. Only you can change a level.")
	for s: Array in Registry.SUBJECTS:
		if s[0] != "bible": # a story has no level
			level_choice(setting(levels, s[1]), s[0])
	var likes := card("Focus subjects")
	small(likes, "Used for suggested lessons.")
	var strands := flow(likes)
	for s: String in Registry.STRANDS:
		chip(strands, Registry.strand_name(s), s in focus(), _toggle_focus.bind(s)).name = "Focus_" + s
	var days := card("Learning days")
	small(days, "For all children. Other days are days off.")
	var week := flow(days)
	for n in 7:
		var d := (n + papers.rest.first) % 7
		chip(week, Dates.WEEKDAYS[d], d in papers.rest.learning, func() -> void:
			papers.rest.set_weekday(d, not d in papers.rest.learning)
			desk.keep_papers()
			desk.redraw())
	choice(setting(list(), "Week starts on", "In the schedule."), [[0, "Monday"], [6, "Sunday"]], papers.rest.first, func(f: int) -> void:
		papers.rest.first = f
		desk.keep_papers()
		desk.redraw()).name = "First"


func _toggle_focus(strand: String) -> void:
	var now := focus().duplicate()
	if strand in now:
		now.erase(strand)
	else:
		now.append(strand)
	plan.priorities.assign(now)
	if child.open: # from now on only this list counts
		Interests.set_chosen(PackedStringArray())
	desk.keep()
	desk.redraw()
