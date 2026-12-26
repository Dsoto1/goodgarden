extends "res://scripts/ui/academy/academy_page.gd"
## A child's records: what was explored, what was done from the plan, and what
## the family wrote down. Kept for remembering, never for marking.
## args: kind, at.

const Report := preload("res://scripts/academy/learning_report.gd")
const EACH := 6
const ICONS := {"reading": "book", "scripture": "bible", "offline": "home", "observation": "lens", "project": "paint"}


func build() -> void:
	title = "Records"
	icon = "journal"
	foot("Write something down", "letters", func() -> void:
		var only: String = args.get("kind", "")
		desk.go("note", {"kind": only} if not only.is_empty() else {}), "Write")
	var report := Report.build(child, plan, papers)
	var about := card()
	head(about, tr("%s so far") % child.name)
	words(about, tr("Garden day %d. Story letters read: %d. Done from the plan: %d.") % [report.garden_day, report.letters, report.confirmed.size()], "SmallLabel")
	if not report.stars.is_empty():
		words(about, tr("Whole collections found: %s.") % ", ".join(report.stars), "SmallLabel")
	if not report.units.is_empty():
		words(about, tr("Units finished: %s.") % ", ".join(report.units), "SmallLabel")
	var do := flow(about)
	tap(do, "What each subject holds", "tree", func() -> void: desk.go("curriculum")).name = "Curriculum"
	tap(do, "Save as a page to print", "letter", func() -> void:
		var where := Report.give(Report.report_html(report), "learning-record-%s" % child.name)
		desk.say(tr("Saved %s") % where if not where.is_empty() else tr("This couldn’t be saved on this device."))).name = "Print"

	head(self, "Written down")
	var kinds := flow()
	var only: String = args.get("kind", "")
	chip(kinds, "All", only.is_empty(), _only.bind(""))
	for k: String in Report.KINDS:
		chip(kinds, Report.KINDS[k], only == k, _only.bind(k), ICONS[k]).name = "Kind_" + k
	var mine: Array = plan.records.filter(func(r: Dictionary) -> bool: return only.is_empty() or r.kind == only)
	# By the day it was, not the day somebody got round to writing it.
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.date > b.date if a.date != b.date else a.id.trim_prefix("r").to_int() > b.id.trim_prefix("r").to_int())
	var pages := ceili(mine.size() / float(EACH))
	var at := clampi(int(args.get("at", 0)), 0, maxi(pages - 1, 0))
	for r: Dictionary in mine.slice(at * EACH, (at + 1) * EACH):
		var line := row(self, r.title, Dates.short(r.date) + ("  ·  " + r.note if not r.note.is_empty() else ""), ICONS[r.kind], func() -> void: desk.go("note", {"id": r.id, "kind": r.kind, "words": r.title, "note": r.note, "date": r.date}), CARD, true)
		if r.kind in ["reading", "scripture"]: # the next chapter
			var again := tap(line, "Again…", "restart", func() -> void: desk.go("note", {"kind": r.kind, "words": next_one(r.title)}))
			again.name = "Again"
			again.set_meta(&"spoken", tr("%s, once more") % r.title)
			again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if mine.is_empty():
		words(self, "Nothing yet. A book you read, a walk, something your child said.", "SmallLabel")
	pager(self, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())
	if only == "scripture":
		tap(flow(), "Bible stories in the chapel, by book", "bible", func() -> void: desk.go("curriculum", {"shelf": "bible"})).name = "Stories"

	if not report.subjects.is_empty():
		var explored := card()
		head(explored, "Explored in the garden")
		for subject: Dictionary in report.subjects:
			row(explored, subject.name, ", ".join(subject.lessons.slice(0, 3).map(func(l: Dictionary) -> String: return l.title)) + (" …" if subject.lessons.size() > 3 else ""), Registry.subject_icon(subject.id), func() -> void: desk.go("lessons", {"find": {"subject": subject.id, "seen": "explored"}, "deep": true}))
	words(self, Report.NOTE, "SmallLabel")


## "Heidi, chapter 1" is followed by "Heidi, chapter 2". Other words stay.
static func next_one(words: String) -> String:
	var last := words.get_slice(" ", words.get_slice_count(" ") - 1)
	return words.trim_suffix(last) + str(last.to_int() + 1) if last.length() < 4 and last.is_valid_int() and last != words else words


func _only(kind: String) -> void:
	args.kind = kind
	args.at = 0
	desk.redraw()
