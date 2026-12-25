extends RefCounted
## A child's learning record for a parent to read, keep or print. It says what
## was explored and what the parent wrote down. It gives no marks, compares
## nobody, never calls anything mastered, and says of a Bible story only that
## it was chosen.
##
## `build` returns plain data (the shape is in docs/design/PARENT_ACADEMY.md)
## so that a later printed portfolio can lay it out in its own way.

const Dates := preload("res://scripts/academy/academy_dates.gd")
const Family := preload("res://scripts/academy/academy_family.gd")
const Papers := preload("res://scripts/academy/family_papers.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")
const Rest := preload("res://scripts/academy/rest_days.gd")

const KINDS := {"reading": "Reading", "scripture": "Scripture together", "offline": "Learning away from the game", "observation": "What we noticed", "project": "Things made"}
const NOTE := "A family’s own record from The Good Garden. It lists what was explored; it is not a grade, a certificate or proof of meeting any school requirement."


static func build(child: Dictionary, plan: Plan, papers: Papers) -> Dictionary:
	var progress: Dictionary = child.progress
	var subjects := []
	for s: Array in Registry.SUBJECTS:
		var lessons := []
		for id: String in progress:
			var known: Dictionary = progress[id]
			var lesson := Registry.lesson(id)
			if s[0] in lesson.get("subjects", []) and int(known.get("times", 0)) > 0:
				lessons.append({"id": id, "title": lesson.title, "reference": lesson.story.get("reference", ""), "said": Array(Family.said(known, lesson.quiet)), "skills": lesson.skills, "shown": Registry.skill_words(known.get("shows", []))})
		lessons.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.title < b.title)
		if not lessons.is_empty():
			subjects.append({"id": s[0], "name": s[1], "lessons": lessons})
	var done := plan.items.values().filter(func(i: Dictionary) -> bool: return i.state == "done")
	done.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.done_on < b.done_on)
	var records := {}
	for kind: String in KINDS:
		var mine := plan.records.filter(func(r: Dictionary) -> bool: return r.kind == kind)
		mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.date < b.date)
		records[kind] = mine
	return {
		"name": child.name, "made": Dates.today(), "garden_day": child.day, "subjects": subjects,
		"confirmed": done.map(func(i: Dictionary) -> Dictionary: return {"date": i.done_on, "title": i.title, "note": i.note, "together": i.together, "theme": i.theme}),
		"records": records, "letters": letters(child).size(), "stars": stars(child),
		"units": papers.units.filter(func(u: Dictionary) -> bool: return Papers.unit_so_far(u.id, plan).over).map(func(u: Dictionary) -> String: return u.title),
		"note": NOTE,
	}


## The story letters this child has opened, by garden day.
static func letters(child: Dictionary) -> Array:
	return child.journal.filter(func(e: Variant) -> bool: return e is Dictionary and e.get("kind") == "invitation")


## Whole pages of the child's own finds ("Fish I've caught").
static func stars(child: Dictionary) -> Array:
	return child.facts.keys().filter(func(k: String) -> bool: return k.begins_with("stars.")).map(func(k: String) -> String: return k.trim_prefix("stars.").capitalize())


## One page of a week, ready for a printer.
static func week_sheet(child: Dictionary, plan: Plan, rest: Rest, start: String) -> Dictionary:
	var days := []
	for n in 7:
		var date := Dates.add(start, n)
		days.append({"date": date, "free": not rest.is_learning(date), "minutes": plan.minutes_on(date),
			"items": plan.on(date).filter(func(i: Dictionary) -> bool: return i.state != "skipped").map(func(i: Dictionary) -> Dictionary:
				return {"title": i.title, "words": i.words, "note": i.note, "materials": i.materials, "minutes": i.minutes, "together": i.together, "done": i.state == "done"})})
	return {"name": child.name, "start": start, "days": days}


# --- As a page that any browser prints ------------------------------------------------

static func _page(title: String, body: String) -> String:
	return "<!DOCTYPE html><html lang=\"en\"><head><meta charset=\"utf-8\"><title>%s</title><style>body{font:16px/1.5 Georgia,serif;max-width:46em;margin:2em auto;padding:0 1em;color:#3b2a1e}h1,h2{color:#134e46}h2{margin-top:1.6em}li{margin:.3em 0}small{color:#6b5847}section{break-inside:avoid}</style></head><body><h1>%s</h1>%s</body></html>" % [title.xml_escape(), title.xml_escape(), body]


static func week_html(sheet: Dictionary) -> String:
	var body := ""
	for day: Dictionary in sheet.days:
		if day.items.is_empty() and day.free:
			continue
		body += "<section><h2>%s</h2>" % Dates.words(day.date)
		body += "<ul>" if not day.items.is_empty() else "<p><small>Nothing planned.</small></p>"
		for item: Dictionary in day.items:
			body += "<li>&#9744; %s <small>(about %d min%s)</small>" % [item.title.xml_escape(), item.minutes, ", together" if item.together else ""]
			for field: Array in [["materials", "You need: "], ["note", ""]]:
				if not item[field[0]].is_empty():
					body += "<br><small>%s%s</small>" % [field[1], item[field[0]].xml_escape()]
			body += "</li>"
		body += "</ul>" if not day.items.is_empty() else ""
		body += "</section>"
	return _page("%s: week of %s" % [sheet.name, Dates.words(sheet.start)], body)


static func report_html(report: Dictionary) -> String:
	var body := "<p>%s. Garden day %d. Story letters read: %d.</p>" % [Dates.words(report.made), report.garden_day, report.letters]
	for subject: Dictionary in report.subjects:
		body += "<section><h2>%s</h2><ul>" % subject.name.xml_escape()
		for lesson: Dictionary in subject.lessons:
			body += "<li>%s%s<br><small>%s</small></li>" % [lesson.title.xml_escape(), " (%s)" % lesson.reference.xml_escape() if not lesson.reference.is_empty() else "", (" ".join(lesson.said) + (" Shown without help: %s." % "; ".join(lesson.shown) if not lesson.shown.is_empty() else "")).xml_escape()]
		body += "</ul></section>"
	if not report.confirmed.is_empty():
		body += "<section><h2>Done from the plan</h2><ul>"
		for one: Dictionary in report.confirmed:
			body += "<li>%s: %s%s</li>" % [Dates.short(one.date) if not one.date.is_empty() else "", one.title.xml_escape(), "<br><small>%s</small>" % one.note.xml_escape() if not one.note.is_empty() else ""]
		body += "</ul></section>"
	if not report.units.is_empty():
		body += "<section><h2>Units finished</h2><p>%s</p></section>" % ", ".join(report.units).xml_escape()
	for kind: String in KINDS:
		if not report.records[kind].is_empty():
			body += "<section><h2>%s</h2><ul>" % KINDS[kind]
			for r: Dictionary in report.records[kind]:
				body += "<li>%s: %s%s</li>" % [Dates.short(r.date), r.title.xml_escape(), "<br><small>%s</small>" % r.note.xml_escape() if not r.note.is_empty() else ""]
			body += "</ul></section>"
	return _page("%s’s learning record" % report.name, body + "<p><small>%s</small></p>" % report.note)


## Hands a page to the family: a download in a browser, a file elsewhere.
## Returns where it went, or "" when it could not be written.
static func give(html: String, name: String) -> String:
	name = name.validate_filename().replace(" ", "-") + ".html"
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(html.to_utf8_buffer(), name, "text/html")
		return "as a download: %s" % name
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if dir.is_empty() or not DirAccess.dir_exists_absolute(dir):
		dir = ProjectSettings.globalize_path("user://")
	var file := FileAccess.open(dir.path_join(name), FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(html)
	return "in %s: %s" % [dir.trim_suffix("/").get_file(), name]
