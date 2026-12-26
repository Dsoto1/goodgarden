extends "res://scripts/ui/academy/academy_page.gd"
## A child's records: what was explored, what was done from the plan, and what
## the family wrote down. Kept for remembering, never for marking.
## args: kind, at.

const Report := preload("res://scripts/academy/learning_report.gd")
const EACH := 6


func build() -> void:
	title = "Reading and notes"
	foot("Print report", func() -> void:
		var where := Report.give(Report.report_html(Report.build(child, plan, papers)), "learning-record-%s" % child.name)
		desk.say(tr("Saved %s") % where if not where.is_empty() else tr("Couldn’t save on this device.")), "Print", false)
	foot("Add note", func() -> void:
		var only: String = args.get("kind", "")
		desk.go("note", {"kind": only} if not only.is_empty() else {}), "Write")
	var kinds := flow()
	var only: String = args.get("kind", "")
	chip(kinds, "All", only.is_empty(), _only.bind(""))
	for k: String in Report.KINDS:
		chip(kinds, Report.KINDS[k], only == k, _only.bind(k)).name = "Kind_" + k
	var mine: Array = plan.records.filter(func(r: Dictionary) -> bool: return only.is_empty() or r.kind == only)
	# By the day it was, not the day somebody got round to writing it.
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.date > b.date if a.date != b.date else a.id.trim_prefix("r").to_int() > b.id.trim_prefix("r").to_int())
	var pages := ceili(mine.size() / float(EACH))
	var at := clampi(int(args.get("at", 0)), 0, maxi(pages - 1, 0))
	var box := list()
	for r: Dictionary in mine.slice(at * EACH, (at + 1) * EACH):
		var line := row(box, r.title, "%s  ·  %s" % [Dates.short(r.date), tr(Report.KINDS[r.kind])] + ("\n" + r.note if not r.note.is_empty() else ""), func() -> void: desk.go("note", {"id": r.id, "kind": r.kind, "words": r.title, "note": r.note, "date": r.date}), true)
		if r.kind in ["reading", "scripture"] and next_one(r.title) != r.title: # the next chapter
			var again := tap(line, "Next", func() -> void: desk.go("note", {"kind": r.kind, "words": next_one(r.title)}))
			again.name = "Again"
			again.set_meta(&"spoken", tr("Add %s") % next_one(r.title))
			again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if mine.is_empty():
		note(box, "Nothing yet. Record books, Bible reading, outings, projects or observations.")
	pager(self, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())
	if only == "scripture":
		tap(flow(), "Bible stories in the game", func() -> void: desk.go("curriculum", {"shelf": "bible"})).name = "Stories"


## "Heidi, chapter 1" is followed by "Heidi, chapter 2". Other words stay.
static func next_one(words: String) -> String:
	var last := words.get_slice(" ", words.get_slice_count(" ") - 1)
	return words.trim_suffix(last) + str(last.to_int() + 1) if last.length() < 4 and last.is_valid_int() and last != words else words


func _only(kind: String) -> void:
	args.kind = kind
	args.at = 0
	desk.redraw()
