extends "res://scripts/ui/academy/academy_page.gd"
## A child's records: what was explored, what was done from the plan, and what
## the family wrote down. Kept for remembering, never for marking.

const Report := preload("res://scripts/academy/learning_report.gd")
const EACH := 6
const ICONS := {"reading": "book", "scripture": "bible", "offline": "home", "observation": "lens", "project": "paint"}


func build() -> void:
	title = "Records"
	icon = "journal"
	var report := Report.build(child, plan, papers)
	var do := flow()
	tap(do, "Write something down", "letters", func() -> void: desk.go("note"), true).name = "Write"
	tap(do, "Save as a page to print", "letter", func() -> void:
		var where := Report.give(Report.report_html(report), "learning-record-%s" % child.name)
		desk.say(tr("Saved %s") % where if not where.is_empty() else tr("This couldn’t be saved on this device."))).name = "Print"
	var about := card()
	head(about, tr("%s so far") % child.name)
	words(about, tr("Garden day %d. Story letters read: %d. Done from the plan: %d.") % [report.garden_day, report.letters, report.confirmed.size()], "SmallLabel")
	for subject: Dictionary in report.subjects:
		row(about, subject.name, ", ".join(subject.lessons.slice(0, 3).map(func(l: Dictionary) -> String: return l.title)) + (" …" if subject.lessons.size() > 3 else ""), Registry.subject_icon(subject.id), func() -> void: desk.go("lessons", {"find": {"subject": subject.id, "seen": "explored"}, "deep": true}))
	if report.subjects.is_empty():
		words(about, "What your child does in the garden will show up here.", "SmallLabel")
	if not report.stars.is_empty():
		words(about, tr("Whole collections found: %s.") % ", ".join(report.stars), "SmallLabel")
	if not report.units.is_empty():
		words(about, tr("Units finished: %s.") % ", ".join(report.units), "SmallLabel")

	head(self, "Written down")
	var kinds := flow()
	var only: String = args.get("kind", "")
	chip(kinds, "All", only.is_empty(), _only.bind(""))
	for k: String in Report.KINDS:
		chip(kinds, Report.KINDS[k], only == k, _only.bind(k), ICONS[k])
	var mine: Array = plan.records.filter(func(r: Dictionary) -> bool: return only.is_empty() or r.kind == only)
	mine.reverse()
	var pages := ceili(mine.size() / float(EACH))
	var at := clampi(int(args.get("at", 0)), 0, maxi(pages - 1, 0))
	for r: Dictionary in mine.slice(at * EACH, (at + 1) * EACH):
		var line := row(self, r.title, Dates.short(r.date) + ("  ·  " + r.note if not r.note.is_empty() else ""), ICONS[r.kind], func() -> void: pass, CARD, true)
		tap(line, "Remove", "", func() -> void: _confirm(tr("Remove “%s”?") % r.title, func() -> void:
			plan.forget_record(r.id)
			desk.keep(plan, "Removed.")
			desk.redraw())).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if mine.is_empty():
		words(self, "Nothing yet. A book you read, a walk, something your child said.", "SmallLabel")
	pager(self, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())
	words(self, Report.NOTE, "SmallLabel")


func _only(kind: String) -> void:
	args.kind = kind
	args.at = 0
	desk.redraw()
