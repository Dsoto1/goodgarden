extends "res://scripts/ui/academy/academy_page.gd"
## Writes something into the records, or changes what is written there.
## args: kind, words, note, date, keys; id (the record to change).

const Report := preload("res://scripts/academy/learning_report.gd")
const Records := preload("res://scripts/ui/academy/records_page.gd")
const HINTS := {"reading": "Which book, and how far?", "scripture": "Luke 15, the lost sheep", "offline": "A walk to the river", "observation": "Asked why bread rises", "project": "A paper boat"}


func build() -> void:
	var changing: bool = args.has("id")
	title = "Change what you wrote" if changing else "Write something down"
	icon = "letters"
	var kind: String = args.get_or_add("kind", "reading")
	var date: String = args.get_or_add("date", Dates.today())
	var keys: Array = args.get_or_add("keys", [child.key])
	var kinds := flow()
	for k: String in Report.KINDS:
		chip(kinds, Report.KINDS[k], k == kind, func() -> void:
			args.kind = k
			desk.redraw(), Records.ICONS[k])
	field(self, "What was it?", args.get("words", ""), 120, func(t: String) -> void: args.words = t, HINTS[kind]).name = "What"
	field(self, "Anything to remember", args.get("note", ""), Plan.NOTE, func(t: String) -> void: args.note = t).name = "Note"
	if kind == "scripture":
		words(self, "Only what you read together. Nothing here measures anybody’s faith.", "SmallLabel")
	var when := flow()
	for d: String in [Dates.today(), Dates.add(Dates.today(), -1)]:
		chip(when, "Today" if d == Dates.today() else "Yesterday", d == date, _day.bind(d))
	var other: bool = Dates.between(date, Dates.today()) > 1 or date > Dates.today()
	chip(when, Dates.words(date) if other else "Another day…", other, func() -> void: ask_day("Which day was it?", func(d: String) -> void: args.date = d, date), "calendar").name = "When"
	if changing:
		tap(flow(), "Take it out of the records", "", func() -> void:
			plan.forget_record(args.id)
			desk.keep(plan, "Taken out.")
			desk.back()).name = "Remove"
	elif desk.children.size() > 1:
		words(self, "Who was there?", "SmallLabel")
		var names := flow()
		for one: Dictionary in desk.children:
			chip(names, one.name, one.key in keys, func() -> void:
				if one.key in keys and keys.size() > 1:
					keys.erase(one.key)
				elif not one.key in keys:
					keys.append(one.key)
				desk.redraw(), one.icon)
	foot("Keep it", "yes", _keep, "Keep")


func _day(date: String) -> void:
	args.date = date
	desk.redraw()


func _keep() -> void:
	if str(args.get("words", "")).strip_edges().is_empty():
		desk.say(tr("Write what it was first."))
		return
	if args.has("id"):
		plan.change_record(args.id, args.kind, args.words, args.get("note", ""), args.date)
		desk.keep(plan, "Changed.")
	else:
		for one: Dictionary in desk.children:
			if one.key in args["keys"]:
				var theirs: Plan = desk.plan_of(one)
				theirs.note_down(args.kind, args.words, args.get("note", ""), args.date)
				if not desk.keep(theirs, "Written down."):
					break
	desk.back()
