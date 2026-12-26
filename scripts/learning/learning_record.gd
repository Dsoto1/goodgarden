class_name LearningRecord
extends RefCounted
## What this child has done, kept in their own garden (docs/design/
## LEARNING_CONTRACT.md). Only ActivityRunner writes it. The notes of
## Observations are richer but drop their oldest entries after a year or so;
## this stays, in a few numbers for each lesson.
##
## Not kept, on purpose: mistakes, clock times, how long something took, and
## anything about how a story or a prayer was "done".

const FACT := "learning.record"
## First steps, Growing, Reaching: the stored words, easiest first.
const LEVELS := ["younger", "older", "oldest"]
## What the parents read: the name, about how old, and what it asks.
const LEVEL_NAMES := {
	"younger": ["First steps (about 5 to 6)", "Counting what is there, first words and full hours, with dots and pictures to help."],
	"older": ["Growing (about 7 to 8)", "Bigger numbers with fewer helps, a sum to write after the work, and half hours on the clock."],
	"oldest": ["Reaching (about 9 to 10)", "Fractions, times tables, elapsed time, careful spending, measuring and letters to read closely. Work without a harder part of its own stays as it is in Growing."],
}
## A row in the garden: [times, alone, level, first, last, days]. `level`
## counts from 1, 0 for none; `first` is 0 when it was before the record.
const SIZE := 6


## The lesson as a page may show it. "known" is false for an older garden,
## where only the times and the last day are real.
static func of(lesson: String) -> Dictionary:
	return _show(_rows(WorldState.get_fact(FACT)).get(lesson, []), _whole(WorldState.get_fact(ActivityRunner.completion_fact(lesson), 0)), _whole(WorldState.get_fact("activity.%s.last_day" % lesson, 0)))


## Every lesson of the open garden.
static func all() -> Dictionary:
	return read(WorldState.to_save())


## The same from the saved garden of a sibling: SaveService.garden_data(slot).world
static func read(facts: Dictionary) -> Dictionary:
	var out := {}
	var rows := _rows(facts.get(FACT))
	for key: Variant in facts:
		if key is String and key.begins_with("activity.") and key.ends_with(".completed"):
			var lesson: String = key.trim_prefix("activity.").trim_suffix(".completed")
			out[lesson] = _show(rows.get(lesson, []), _whole(facts[key]), _whole(facts.get("activity.%s.last_day" % lesson, 0)))
	for lesson: String in rows:
		if not out.has(lesson):
			out[lesson] = _show(rows[lesson], 0, 0)
	return out


## The level the parents chose for this garden, or for one subject when they
## chose another there. A subject of the orchard ("spelling") or a shelf of the
## parents ("reading").
static func level_for(subject := "") -> String:
	var chosen := str(LearningPlan.placement().get(Curriculum.SHELVES.get(subject, subject), Settings.get_value("work_level")) if not subject.is_empty() else Settings.get_value("work_level"))
	return chosen if chosen in LEVELS else LEVELS[0]


## The level one lesson is laid out at, in the village and on every page. The
## map is only looked at when a subject has a level of its own.
static func level_of(lesson: String) -> String:
	var placement := LearningPlan.placement()
	return level_for() if placement.is_empty() else str(load("res://scripts/learning/lessons.gd").level_of(Curriculum.open(), lesson, {"placement": placement})["played"])


## Finished once more. `before`: how often the garden says it was finished
## before there was a record. Only ActivityRunner calls this.
static func note(lesson: String, alone: bool, level: String, before := 0) -> void:
	var rows := _rows(WorldState.get_fact(FACT))
	var today := Days.current_day
	var row: Array = rows.get(lesson, [before, 0, 0, 0 if before else today, 0, 1 if before else 0]).duplicate()
	row[0] += 1
	if alone:
		row[1] += 1
		row[2] = maxi(row[2], LEVELS.find(level) + 1)
	if row[4] != today:
		row[5] += 1
	row[4] = today
	rows[lesson] = row
	# In a new dictionary, so that a snapshot taken for saving stays as it was.
	WorldState.note_fact(FACT, rows)


static func _show(row: Array, times: int, last: int) -> Dictionary:
	if row.is_empty():
		return {"times": times, "alone": 0, "level": "", "first": 0, "last": last, "days": 0, "known": false}
	return {"times": row[0], "alone": row[1], "level": LEVELS[row[2] - 1] if row[2] > 0 else "", "first": row[3], "last": row[4], "days": row[5], "known": true}


## Only whole, sensible rows: a damaged backup loses a line, not the garden.
static func _rows(kept: Variant) -> Dictionary:
	var out := {}
	if kept is Dictionary:
		for lesson: Variant in kept:
			var row: Variant = kept[lesson]
			if lesson is String and row is Array and row.size() == SIZE and row.all(func(n: Variant) -> bool: return (n is int or n is float) and is_finite(n) and n >= 0):
				var whole := (row as Array).map(func(n: Variant) -> int: return int(n))
				whole[1] = mini(whole[1], whole[0])
				whole[2] = mini(whole[2], LEVELS.size())
				out[lesson] = whole
	return out


static func _whole(n: Variant) -> int:
	return maxi(0, int(n)) if n is int or n is float else 0
