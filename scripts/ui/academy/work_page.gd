extends "res://scripts/ui/academy/academy_page.gd"
## Everything this child has finished in the garden, the newest first.
## args: subject, at.

const Report := preload("res://scripts/academy/learning_report.gd")
const Week := preload("res://scripts/academy/week_view.gd")
const EACH := 10


func build() -> void:
	title = "Completed work"
	if WeekSummary.can_save() and child.open:
		foot("Save week as picture", _picture, "Picture", false)
	foot("Print report", func() -> void:
		var where := Report.give(Report.report_html(Report.build(child, plan, papers)), "learning-record-%s" % child.name)
		desk.say(tr("Saved %s") % where if not where.is_empty() else tr("Couldn’t save on this device.")), "Print")
	var only: String = args.get("subject", "")
	var subjects := flow()
	chip(subjects, "All subjects", only.is_empty(), _only.bind(""))
	for s: Array in Registry.SUBJECTS:
		chip(subjects, s[3], s[0] == only, _only.bind(s[0])).name = "Subject_" + s[0]
	var done := Week.finished(child.progress).filter(func(id: String) -> bool: return only.is_empty() or only in Registry.lesson(id).get("subjects", []))
	var pages := ceili(done.size() / float(EACH))
	var at := clampi(int(args.get("at", 0)), 0, maxi(pages - 1, 0))
	var box := list(tr("%d lessons") % done.size() if done.size() != 1 else tr("1 lesson"))
	for id: String in done.slice(at * EACH, (at + 1) * EACH):
		var lesson := Registry.lesson(id)
		var known: Dictionary = child.progress[id]
		var parts := PackedStringArray([", ".join(lesson.subjects.slice(0, 1).map(Registry.subject_name)), (tr("heard %s") if lesson.quiet else tr("completed %s")) % Family.often(int(known.times)), tr("last on day %d") % int(known.last_day)])
		if not lesson.quiet and int(known.get("alone", 0)) > 0:
			parts.append(tr("%s without help") % Family.often(int(known.alone)))
		row(box, lesson.title, "  ·  ".join(parts), func() -> void: desk.go("lesson", {"id": id})).set_meta(&"lesson", id)
	if done.is_empty():
		note(box, "Nothing yet.")
	pager(self, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())
	if only.is_empty() and child.open:
		var all := card("Since the start")
		for line in ParentPanel.at_a_glance():
			small(all, line)


func _only(subject: String) -> void:
	args.subject = subject
	args.at = 0
	desk.redraw()


func _picture() -> void:
	var where: String = await WeekSummary.save(get_tree())
	if is_inside_tree():
		desk.say(tr("Saved %s") % where if not where.is_empty() else tr("Couldn’t save on this device."))
