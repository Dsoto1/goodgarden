extends "res://scripts/ui/academy/academy_page.gd"
## Writes something into the records. args: kind, words, note, date, keys.

const Report := preload("res://scripts/academy/learning_report.gd")
const Records := preload("res://scripts/ui/academy/records_page.gd")
const HINTS := {"reading": "Which book, and how far?", "scripture": "Luke 15, the lost sheep", "offline": "A walk to the river", "observation": "Asked why bread rises", "project": "A paper boat"}


func build() -> void:
	title = "Write something down"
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
	tap(when, tr("Day: %s") % day_words(date), "calendar", func() -> void: ask_day("Which day was it?", func(d: String) -> void: args.date = d, date))
	if desk.children.size() > 1:
		words(self, "Who was there?", "SmallLabel")
		var names := flow()
		for one: Dictionary in desk.children:
			chip(names, one.name, one.key in keys, func() -> void:
				if one.key in keys and keys.size() > 1:
					keys.erase(one.key)
				elif not one.key in keys:
					keys.append(one.key)
				desk.redraw(), one.icon)
	tap(flow(), "Keep it", "yes", _keep, true).name = "Keep"


func _keep() -> void:
	if str(args.get("words", "")).strip_edges().is_empty():
		desk.say(tr("Write what it was first."))
		return
	var saved := true
	for one: Dictionary in desk.children:
		if one.key in args["keys"]:
			var theirs: Plan = desk.plan_of(one)
			theirs.note_down(args.kind, args.words, args.get("note", ""), args.date)
			saved = desk.keep(theirs) and saved
	desk.back()
	desk.say(tr("Written down.") if saved else tr("This couldn’t be saved on this device."))
