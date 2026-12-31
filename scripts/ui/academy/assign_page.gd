extends "res://scripts/ui/academy/academy_page.gd"
## Gives one thing, or a whole unit, to one child or several. Each child gets
## a copy of their own, at their own level, and may have another lesson
## swapped in later without anybody else's plan changing.
## args: entry or unit; keys, date, how, theme, again (kept while choosing).

func build() -> void:
	var unit := papers.find_unit(args.get("unit", ""))
	title = "Assign"
	var lesson := Registry.lesson(args.get("entry", {}).get("lesson", ""))
	own_words(card(), unit.get("title", lesson.get("title", args.get("entry", {}).get("title", ""))), "PromptLabel")
	var keys: Array = args.get_or_add("keys", [child.key])
	var date: String = args.get_or_add("date", papers.rest.next(Dates.today()))
	var chosen: Array = desk.children.filter(func(c: Dictionary) -> bool: return c.key in keys)
	var who := card("Assign to" if desk.children.size() > 1 else "")
	if desk.children.size() > 1:
		var names := flow(who)
		for one: Dictionary in desk.children:
			chip(names, one.name, one.key in keys, func() -> void:
				if one.key in keys and keys.size() > 1:
					keys.erase(one.key)
				elif not one.key in keys:
					keys.append(one.key)
				desk.redraw()).name = "For_%d" % one.slot
		if desk.children.size() > 2 and chosen.size() < desk.children.size():
			tap(names, "Everyone", _set_arg.bind("keys", desk.children.map(func(c: Dictionary) -> String: return c.key))).name = "Everyone"
		if keys.size() > 1:
			small(who, "Each child gets their own copy at their own level.")
	var some_have_it := false
	for one: Dictionary in chosen:
		var theirs: Plan = desk.plan_of(one)
		if not unit.is_empty():
			var so := Papers.unit_so_far(args.unit, theirs)
			if so.total > 0:
				some_have_it = true
				small(who, tr("%s already has this unit: %d of %d done.") % [one.name, so.done, so.total])
		elif not lesson.is_empty():
			var known := theirs.ahead()
			var said: String = one.name + ": " + (tr("same for every child") if lesson.quiet else Registry.level_short(args.entry.level if one.key == child.key and not str(args.entry.get("level", "")).is_empty() else theirs.level_for(lesson, one.level)))
			if known.has(lesson.id):
				said += "  ·  " + (tr("already scheduled for %s") % day_words(known[lesson.id]) if not known[lesson.id].is_empty() else tr("already in Unscheduled"))
			small(who, said)
	if some_have_it:
		var again := flow(who)
		chip(again, "Only what is missing", not args.get("again", false), _set_arg.bind("again", false)).name = "Rest"
		chip(again, "Everything again", args.get("again", false), _set_arg.bind("again", true)).name = "Again"
	if who.get_child_count() == 0:
		who.get_parent().hide()
	var when := card("Start on" if not unit.is_empty() else "Day")
	if not unit.is_empty() and Papers.PACES[unit.pace] == 0:
		small(when, "This unit has no pace, so its lessons are added to Unscheduled.")
	else:
		var days := flow(when)
		var next: String = papers.rest.next(Dates.add(Dates.today(), 1))
		var some := [Dates.today(), next]
		if not date in some and not date.is_empty():
			some.append(date)
		for d: String in some:
			chip(days, day_name(d), d == date, _set_arg.bind("date", d))
		chip(days, "Choose a day", false, func() -> void: ask_day("Which day?", func(d: String) -> void: args.date = d, date))
		if unit.is_empty():
			chip(days, "Unscheduled", date.is_empty(), _set_arg.bind("date", ""))
	if unit.is_empty():
		var how := card("For your child")
		var ways := flow(how)
		for h: String in ["suggested", "planned", "guided"]:
			chip(ways, HOW[h], h == args.get("how", "planned"), _set_arg.bind("how", h))
		field(how, "Theme (optional)", args.get("theme", ""), Plan.TITLE, func(t: String) -> void: args.theme = t)
	foot("Assign", _give, "Give")


func _set_arg(key: String, value: Variant) -> void:
	args[key] = value
	desk.redraw()


func _give() -> void:
	var made := 0
	var practice := args.has("practice_subject")
	if practice and (not is_inside_tree() or desk.page != self or args.practice_child != child.key):
		return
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
			if practice and theirs.ahead().has(entry.lesson):
				continue
			if not theirs.add(entry, args.date).is_empty():
				made += 1
				if practice and one.key == child.key:
					# Remember the decision with the assignment. Undo restores both.
					theirs.reviewed[args.practice_subject] = one.day
		if not desk.keep(theirs, "Assigned."):
			break
	if made == 0:
		desk.say(tr("Already assigned."))
	if practice and made > 0:
		desk.go("home")
	else:
		desk.back()
