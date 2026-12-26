extends "res://scripts/ui/academy/academy_page.gd"
## Writes something into the records, or changes what is written there.
## args: kind, words, note, date, keys; id (the record to change).

const Report := preload("res://scripts/academy/learning_report.gd")
const HINTS := {"reading": "Which book, and how far?", "scripture": "Luke 15, the lost sheep", "offline": "A walk to the river", "observation": "Asked why bread rises", "project": "A paper boat"}


func build() -> void:
	var changing: bool = args.has("id")
	title = "Edit note" if changing else "Add note"
	var kind: String = args.get_or_add("kind", "reading")
	var date: String = args.get_or_add("date", Dates.today())
	var keys: Array = args.get_or_add("keys", [child.key])
	var box := card()
	var kinds := flow(box)
	for k: String in Report.KINDS:
		chip(kinds, Report.KINDS[k], k == kind, func() -> void:
			args.kind = k
			desk.redraw())
	field(box, "Title", args.get("words", ""), 120, func(t: String) -> void: args.words = t, HINTS[kind]).name = "What"
	field(box, "Note (optional)", args.get("note", ""), Plan.NOTE, func(t: String) -> void: args.note = t).name = "Note"
	if kind == "scripture":
		small(box, "Records what was read. Faith is never measured.")
	small(box, "Date")
	var when := flow(box)
	for d: String in [Dates.today(), Dates.add(Dates.today(), -1)]:
		chip(when, "Today" if d == Dates.today() else "Yesterday", d == date, _day.bind(d))
	var other: bool = Dates.between(date, Dates.today()) > 1 or date > Dates.today()
	chip(when, Dates.words(date) if other else "Choose a day", other, func() -> void: ask_day("Which day was it?", func(d: String) -> void: args.date = d, date)).name = "When"
	if changing:
		tap(flow(), "Delete note", func() -> void:
			plan.forget_record(args.id)
			desk.keep(plan, "Note deleted.")
			desk.back()).name = "Remove"
	elif desk.children.size() > 1:
		small(box, "For")
		var names := flow(box)
		for one: Dictionary in desk.children:
			chip(names, one.name, one.key in keys, func() -> void:
				if one.key in keys and keys.size() > 1:
					keys.erase(one.key)
				elif not one.key in keys:
					keys.append(one.key)
				desk.redraw())
	foot("Save", _keep, "Keep")


func _day(date: String) -> void:
	args.date = date
	desk.redraw()


func _keep() -> void:
	if str(args.get("words", "")).strip_edges().is_empty():
		desk.say(tr("Enter a title first."))
		return
	if args.has("id"):
		plan.change_record(args.id, args.kind, args.words, args.get("note", ""), args.date)
		desk.keep(plan, "Saved.")
	else:
		for one: Dictionary in desk.children:
			if one.key in args["keys"]:
				var theirs: Plan = desk.plan_of(one)
				theirs.note_down(args.kind, args.words, args.get("note", ""), args.date)
				if not desk.keep(theirs, "Saved."):
					break
	desk.back()
