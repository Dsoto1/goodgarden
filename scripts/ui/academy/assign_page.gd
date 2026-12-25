extends "res://scripts/ui/academy/academy_page.gd"
## Gives one thing, or a whole unit, to one child or several. Each child gets
## a copy of their own, at their own level, and may have another lesson
## swapped in later without anybody else's plan changing.
## args: entry or unit; keys, date, how, theme (kept while choosing).

func build() -> void:
	var unit := papers.find_unit(args.get("unit", ""))
	title = "Put it in the plan"
	icon = "calendar"
	var lesson := Registry.lesson(args.get("entry", {}).get("lesson", ""))
	words(self, unit.get("title", lesson.get("title", args.get("entry", {}).get("title", ""))), "HeadingLabel")
	var keys: Array = args.get_or_add("keys", [child.key])
	var date: String = args.get_or_add("date", papers.rest.next(Dates.today()))
	if desk.children.size() > 1:
		var who := card()
		head(who, "Who is it for?")
		var names := flow(who)
		for one: Dictionary in desk.children:
			chip(names, one.name, one.key in keys, func() -> void:
				if one.key in keys and keys.size() > 1:
					keys.erase(one.key)
				elif not one.key in keys:
					keys.append(one.key)
				desk.redraw(), one.icon).name = "For_%d" % one.slot
		if keys.size() > 1:
			words(who, "Everyone gets their own copy, at their own level. You can swap in another lesson for one child afterwards.", "SmallLabel")
	var when := card()
	head(when, "Beginning when?" if not unit.is_empty() else "When?")
	if not unit.is_empty() and Papers.PACES[unit.pace] == 0:
		words(when, "This unit has no days: everything waits in the open list.", "SmallLabel")
	else:
		var days := flow(when)
		var next: String = papers.rest.next(Dates.add(Dates.today(), 1))
		var some := [Dates.today(), next]
		if not date in some and not date.is_empty():
			some.append(date)
		for d: String in some:
			chip(days, day_name(d), d == date, _set_arg.bind("date", d))
		chip(days, "Another day…", false, func() -> void: ask_day("Which day?", func(d: String) -> void: args.date = d, date), "calendar")
		if unit.is_empty():
			chip(days, "No day yet", date.is_empty(), _set_arg.bind("date", ""), "box")
	if unit.is_empty():
		var how := card()
		head(how, "How should it come up?")
		var ways := flow(how)
		for h: String in ["suggested", "planned", "guided"]:
			chip(ways, HOW[h][0], h == args.get("how", "planned"), _set_arg.bind("how", h), HOW[h][1])
		field(how, "A theme, if several things belong together", args.get("theme", ""), Plan.TITLE, func(t: String) -> void: args.theme = t, "Bread, the sea, being brave…")
	tap(flow(), "Put it in the plan", "yes", _give, true).name = "Give"


func _set_arg(key: String, value: Variant) -> void:
	args[key] = value
	desk.redraw()


func _give() -> void:
	var saved := true
	for one: Dictionary in desk.children:
		if not one.key in args["keys"]:
			continue
		var theirs: Plan = desk.plan_of(one)
		if args.has("unit"):
			papers.give_unit(args.unit, theirs, args.date)
		else:
			var entry: Dictionary = args.entry.merged({"how": args.get("how", "planned"), "theme": args.get("theme", "")})
			var lesson := Registry.lesson(entry.get("lesson", ""))
			if one.key != child.key:
				entry.level = theirs.level_for(lesson, one.level)
			theirs.add(entry, args.date)
		saved = desk.keep(theirs) and saved
	desk.back()
	desk.say(tr("It’s in the plan.") if saved else tr("This couldn’t be saved on this device."))
