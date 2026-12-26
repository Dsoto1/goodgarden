extends "res://scripts/ui/academy/academy_page.gd"
## Gives one thing, or a whole unit, to one child or several. Each child gets
## a copy of their own, at their own level, and may have another lesson
## swapped in later without anybody else's plan changing.
## args: entry or unit; keys, date, how, theme, again (kept while choosing).

func build() -> void:
	var unit := papers.find_unit(args.get("unit", ""))
	title = "Put it in the plan"
	icon = "calendar"
	var lesson := Registry.lesson(args.get("entry", {}).get("lesson", ""))
	words(self, unit.get("title", lesson.get("title", args.get("entry", {}).get("title", ""))), "HeadingLabel")
	var keys: Array = args.get_or_add("keys", [child.key])
	var date: String = args.get_or_add("date", papers.rest.next(Dates.today()))
	var chosen: Array = desk.children.filter(func(c: Dictionary) -> bool: return c.key in keys)
	var who := card()
	if desk.children.size() > 1:
		head(who, "Who is it for?")
		var names := flow(who)
		for one: Dictionary in desk.children:
			chip(names, one.name, one.key in keys, func() -> void:
				if one.key in keys and keys.size() > 1:
					keys.erase(one.key)
				elif not one.key in keys:
					keys.append(one.key)
				desk.redraw(), one.icon).name = "For_%d" % one.slot
		if desk.children.size() > 2 and chosen.size() < desk.children.size():
			tap(names, "Everyone", "tree", _set_arg.bind("keys", desk.children.map(func(c: Dictionary) -> String: return c.key))).name = "Everyone"
		if keys.size() > 1:
			words(who, "Everyone gets their own copy, at their own level. You can swap in another lesson for one child afterwards.", "SmallLabel")
	var some_have_it := false
	for one: Dictionary in chosen:
		var theirs: Plan = desk.plan_of(one)
		if not unit.is_empty():
			var so := Papers.unit_so_far(args.unit, theirs)
			if so.total > 0:
				some_have_it = true
				words(who, tr("%s has this unit already: %d of %d done.") % [one.name, so.done, so.total], "SmallLabel")
		elif not lesson.is_empty():
			var known := theirs.ahead()
			var said: String = one.name + ": " + (tr("a story, the same for everyone") if lesson.quiet else Registry.level_short(args.entry.level if one.key == child.key and not str(args.entry.get("level", "")).is_empty() else theirs.level_for(lesson, one.level)))
			if known.has(lesson.id):
				said += "  ·  " + (tr("already in the plan for %s") % day_words(known[lesson.id]) if not known[lesson.id].is_empty() else tr("already on the open list"))
			words(who, said, "SmallLabel")
	if some_have_it:
		var again := flow(who)
		chip(again, "Only what they don’t have yet", not args.get("again", false), _set_arg.bind("again", false), "seedling").name = "Rest"
		chip(again, "All of it once more", args.get("again", false), _set_arg.bind("again", true), "restart").name = "Again"
	if who.get_child_count() == 0:
		who.get_parent().hide()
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
	foot("Put it in the plan", "yes", _give, "Give")


func _set_arg(key: String, value: Variant) -> void:
	args[key] = value
	desk.redraw()


func _give() -> void:
	var made := 0
	for one: Dictionary in desk.children:
		if not one.key in args["keys"]:
			continue
		var theirs: Plan = desk.plan_of(one)
		if args.has("unit"):
			made += papers.give_unit(args.unit, theirs, args.date, not args.get("again", false))
		else:
			var entry: Dictionary = args.entry.merged({"how": args.get("how", "planned"), "theme": args.get("theme", "")})
			if one.key != child.key:
				entry.level = "" # their own
			made += 0 if theirs.add(entry, args.date).is_empty() else 1
		if not desk.keep(theirs, "It’s in the plan."):
			break
	if made == 0:
		desk.say(tr("They have all of it already."))
	desk.back()
