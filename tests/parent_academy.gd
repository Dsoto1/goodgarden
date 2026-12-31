extends RefCounted
## The Parent Academy: a real catalog, plans that survive, children kept
## apart, and gardens that never notice any of it.

const Children := preload("res://tests/academy_children.gd")
const Dates := preload("res://scripts/academy/academy_dates.gd")
const Family := preload("res://scripts/academy/academy_family.gd")
const HandBack := preload("res://scripts/ui/academy/hand_back.gd")
const Link := preload("res://scripts/academy/garden_link.gd")
const Letter := preload("res://scripts/academy/morning_invitation.gd")
const Papers := preload("res://scripts/academy/family_papers.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const Practice := preload("res://scripts/academy/practice_session.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")
const Report := preload("res://scripts/academy/learning_report.gd")
const Rest := preload("res://scripts/academy/rest_days.gd")


## Stands for a curriculum somebody else keeps (the Learning Orchard).
class Orchard:
	extends RefCounted

	func lessons() -> Array:
		return [
			{"id": "share_seeds", "skills": ["fair shares"], "needs": ["counting to 20"], "levels": ["younger", "someday"], "minutes": 9.0, "title": 5},
			{"id": "no_such_work", "title": "A lesson nobody built"}, "nonsense",
		]


class Evidence:
	extends RefCounted

	func for_child(_facts: Dictionary, _observations: Array, _record := {}) -> Dictionary:
		return {"mill_flour": {"again": true, "shown": "sorting", "states": ["reviewed", "applied"]}, "no_such_work": {"times": 9}}


static func run(suite: Node) -> void:
	Children.move_in()
	_dates(suite)
	_catalog(suite)
	_supplied(suite)
	_children(suite)
	_plans(suite)
	_damage(suite)
	_units(suite)
	_apart(suite)
	_letters(suite)
	_report(suite)
	await _practice(suite)
	await _pages(suite)
	await preload("res://tests/parent_academy_steps.gd").run(suite)
	Registry.use(null)
	Children.move_out()
	await _together(suite)


static func _dates(suite: Node) -> void:
	suite.eq(Dates.weekday("2026-09-14"), 0, "14 September 2026 is a Monday")
	suite.eq(Dates.add("2028-02-28", 1), "2028-02-29", "leap years have their day")
	suite.eq(Dates.add("2026-12-31", 1), "2027-01-01", "a new year begins")
	suite.eq(Dates.week_start("2026-09-13"), "2026-09-07", "a week from Monday")
	suite.eq(Dates.week_start("2026-09-14", 6), "2026-09-13", "a week from Sunday")
	suite.eq(Dates.add_months("2026-12-01", 1), "2027-01-01", "the month after December")
	suite.eq(Dates.add_months("2026-01-01", -1), "2025-12-01", "the month before January")
	for bad: Variant in ["2026-02-29", "2026-13-01", "20-1-1", "", null, 5.0, "2026-9-141"]:
		suite.check(not Dates.valid(bad), "%s is no date" % [bad])
	var rest := Rest.new()
	suite.eq(rest.next("2026-09-19"), "2026-09-21", "Saturday's work waits for Monday")
	rest.set_free("2026-09-21", true)
	suite.eq(rest.next("2026-09-19"), "2026-09-22", "a holiday is passed over")
	rest.learning = []
	suite.eq(rest.next("2026-09-19"), "2026-09-19", "a family without learning days still gets an answer")


static func _catalog(suite: Node) -> void:
	Registry.forget()
	suite.eq(Registry.all().size(), Content.activities.size(), "every activity is a lesson, and no lesson is anything else")
	suite.check(Registry.all().keys().all(func(id: String) -> bool: return Content.get_activity(id) != null), "every lesson is real work")
	suite.check(Registry.all().values().all(func(l: Dictionary) -> bool: return not l.subjects.is_empty() and not l.title.is_empty() and l.minutes > 0 and not l.levels.is_empty()), "each has a subject, a name, a length and a level")
	var subjects: Array = Registry.SUBJECTS.map(func(s: Array) -> String: return s[0])
	suite.check(Registry.STRANDS.values().all(func(s: String) -> bool: return s in subjects), "each strand belongs to a subject")
	for s: String in subjects:
		suite.check(not Registry.find({"subject": s}).is_empty(), "there is something in %s" % s)
	var some := Registry.find({"subject": "math", "level": "older", "minutes": 5})
	suite.check(not some.is_empty() and some.size() < Registry.all().size() and some.all(func(l: Dictionary) -> bool: return "math" in l.subjects and "older" in l.levels and l.minutes <= 5), "filters work together")
	suite.eq(Registry.find({"text": "samaritan"}).map(func(l: Dictionary) -> String: return l.id), ["good_samaritan"], "a word finds its lesson")
	suite.eq(Registry.find({"text": "zzz"}).size(), 0, "nonsense finds nothing")
	var story := Registry.lesson("mustard_seed")
	suite.check(story.story.book == "Mark" and story.story.chapter == 4 and story.quiet and story.skills.is_empty(), "a Bible story has its book and chapter, and no skill")
	suite.check(Registry.find({"book": "Mark", "chapter": 4}).any(func(l: Dictionary) -> bool: return l.id == "mustard_seed"), "found by book and chapter")
	for f: String in ["skill", "kind", "theme", "strand", "season", "place", "book"]:
		for v: Array in Registry.values_of(f).slice(0, 2):
			suite.eq(Registry.find({f: v[0]}).size() >= v[2], true, "%s: %s finds as many as it says" % [f, v[1]])
	var ben := Family.known(Family.children()[1])
	suite.check(Registry.find({"seen": "explored"}, ben.progress).size() == 4, "explored lessons can be found again")
	suite.check(Registry.find({"seen": "soon"}, {}, 1).all(func(l: Dictionary) -> bool: return l.days.any(func(d: int) -> bool: return d > 1 and d <= 15)), "coming soon follows the garden's own days")
	suite.check(Registry.related("mill_flour").all(func(l: Dictionary) -> bool: return l.id != "mill_flour" and not l.quiet), "lessons like it, without itself or a Bible story")


static func _supplied(suite: Node) -> void:
	Registry.use(Orchard.new())
	var one := Registry.lesson("share_seeds")
	suite.check(one.skills == ["fair shares"] and one.needs == ["counting to 20"] and one.minutes == 9, "a curriculum's own words replace what was derived")
	suite.check("someday" in one.levels and Registry.find({"level": "someday"}).size() == 1, "a level this page has never heard of still works")
	suite.eq(one.title, Content.get_activity("share_seeds").title, "a value of the wrong kind is left out")
	suite.check(Registry.lesson("no_such_work").is_empty() and "no_such_work" in Registry.refused, "a lesson that isn't in the game is refused")
	Registry.use(null)
	suite.check(Registry.lesson("share_seeds").skills != ["fair shares"], "and without it the derived ones are back")


static func _children(suite: Node) -> void:
	var all := Family.children()
	suite.eq(all.map(func(c: Dictionary) -> String: return c.name), ["Anna", "Ben", "Clara"], "every garden's child")
	suite.check(all[0].open and not all[1].open and all[1].level == "older" and all[1].day == 64, "whose garden is open, and how far each is")
	suite.check(not all[1].has("progress"), "nobody waits for the evidence of a child they aren't looking at")
	var ben: Dictionary = Family.known(all[1]).progress
	suite.check(ben.mill_flour.help == 1 and ben.mill_flour.alone == 0 and ben.mill_flour.again, "finished with help: worth another visit")
	suite.check(ben.harvest_flour.alone == 1 and not ben.harvest_flour.again, "finished alone")
	suite.check(ben.good_samaritan.help == 0 and ben.good_samaritan.alone == 0 and not ben.good_samaritan.again, "nothing about a Bible story but that it was chosen")
	for id: String in ben:
		var said := " ".join(Family.said(ben[id], Registry.lesson(id).quiet)).to_lower()
		for never in ["master", "fail", "score", "behind", "%"]:
			suite.check(not said.contains(never), "%s is told without “%s”" % [id, never])
	Family.evidence = Evidence.new()
	var more: Dictionary = Family.known(Family.children()[1]).progress
	suite.check(more.mill_flour.shown == "sorting" and more.mill_flour.times == 2 and not more.has("no_such_work"), "evidence from elsewhere is laid beside the garden's own")
	suite.check(" ".join(Family.said(more.mill_flour)).contains("other work"), "and told in plain words")
	suite.check(not " ".join(Family.said({"times": 5, "last_day": 3, "known": false})).contains("without asking") and " ".join(Family.said({"times": 5, "last_day": 3, "known": false})).contains("didn’t keep"), "what an older garden didn't keep is said to be unknown")
	Family.evidence = null


static func _titles(items: Array) -> Array:
	return items.map(func(i: Dictionary) -> String: return i.title)


static func _plans(suite: Node) -> void:
	var today := Children.TODAY
	var plan: Plan = Plan.open("9-x")
	var rest := Rest.new()
	suite.check(plan.status == "new" and plan.mode == "village", "a new plan begins as Village Life")
	suite.eq(plan.add({}, today), "", "nothing can't be planned")
	suite.eq(plan.add({"lesson": "no_such_work"}, today), "", "nor work the game doesn't have")
	var a := plan.add({"lesson": "mill_flour"}, today)
	var b := plan.add({"title": "Bake"}, today)
	var c := plan.add({"title": "Walk"}, today)
	suite.check(plan.shift(c, -1) and _titles(plan.on(today))[1] == "Walk", "one place earlier")
	suite.check(not plan.shift(a, -1), "the first one stays first")
	plan.move(b, "2026-09-16")
	suite.check(plan.on(today).size() == 2 and plan.on("2026-09-16").size() == 1, "moved to another day")
	plan.move(b, "")
	suite.eq(_titles(plan.waiting()), ["Bake"], "or to the open list")
	plan.move(b, "not a day")
	suite.eq(_titles(plan.waiting()), ["Bake"], "but never to a day that isn't one")
	plan.edit(a, {"words": "  Come find Mom when you're ready. ", "note": "n".repeat(900), "title": "Changed", "minutes": 12})
	suite.check(plan.items[a].words == "Come find Mom when you're ready." and plan.items[a].note.length() == Plan.NOTE and plan.items[a].title == "Flour from the Mill" and plan.items[a].minutes == 12, "words are kept, a lesson keeps its name")
	plan.set_state(c, "skipped")
	suite.eq(plan.minutes_on(today), 12, "what is skipped takes no time")
	rest.set_free("2026-09-28", true)
	suite.eq(plan.repeat(a, [0, 2], 2, rest), 3, "again on Mondays and Wednesdays, but not on a holiday")
	suite.check(not plan.on("2026-09-21").is_empty() and plan.on("2026-09-28").is_empty(), "on those days")
	plan.remove(a, true)
	suite.check(plan.on("2026-09-21").is_empty() and plan.on("2026-09-16").is_empty(), "taken out with those after it")
	var old := plan.add({"title": "Earlier"}, "2026-09-10")
	suite.eq(_titles(plan.left_over(today)), ["Earlier"], "unfinished work is found")
	plan.carry_on("2026-09-19", rest)
	suite.eq(plan.items[old].date, "2026-09-21", "and carried to the next learning day")
	plan.items[old].date = "2026-09-10"
	plan.leave_open(today)
	suite.check(plan.items[old].date.is_empty() and plan.left_over(today).is_empty(), "or left open")
	suite.check(not JSON.stringify(plan.items).contains("late") and not JSON.stringify(plan.items).contains("missed"), "and nothing says so")
	plan.replace(old, {"lesson": "share_seeds"})
	suite.eq(plan.items[old].lesson, "share_seeds", "swapped for a lesson")
	plan.add({"title": "Sing"}, "2026-09-15")
	suite.check(plan.copy_week(today, "2026-09-21") == 2 and _titles(plan.on("2026-09-22")) == ["Sing"], "a whole week copied")
	suite.check(plan.on("2026-09-21").all(func(i: Dictionary) -> bool: return i.state == "planned"), "and all of the copy is still ahead")
	plan.placement = {"math": "older"}
	suite.check(plan.level_for(Registry.lesson("share_seeds"), "younger") == "older" and plan.level_for(Registry.lesson("letter_to_mara_summer"), "younger") == "younger", "a level for one subject")
	var sums := plan.add({"lesson": "share_seeds"}, today)
	var easy := plan.add({"lesson": "share_seeds", "level": "younger"}, today)
	suite.check(plan.items[sums].level == "older" and plan.items[easy].level == "younger", "a lesson takes its level along, a chosen one stays")
	plan.place("math", "")
	suite.check(plan.items[sums].level == "" and plan.items[easy].level == "younger" and plan.placement.is_empty(), "and follows when the choice for the subject changes")
	plan.place("math", "older")
	plan.set_state(sums, "done")
	suite.check(plan.items[sums].by == "parent" and plan.items[sums].done_on == today, "a parent's tick says whose it is")
	plan.remove(sums)
	plan.remove(easy)
	plan.mode = "homeschool"
	plan.priorities = ["counting"]
	suite.check(plan.note_down("reading", "A book", "Loved it") and not plan.note_down("reading", "  ") and not plan.note_down("faith", "x"), "only records there is a place for")
	suite.check(plan.save(), "kept")
	var again: Plan = Plan.open("9-x")
	suite.eq(again.status, "ok", "and opened again")
	suite.eq(again.items, plan.items, "with every item as it was")
	suite.eq([again.mode, again.priorities, again.placement, again.records], [plan.mode, plan.priorities, plan.placement, plan.records], "and every choice and record")
	again.mode = "village"
	suite.eq(again.items.size(), plan.items.size(), "another way of learning loses nothing")
	suite.check(not again.items.has(again.add({"title": "New"}, today)) == false and again.items.size() == plan.items.size() + 1, "a new item never takes an old one's number")


static func _damage(suite: Node) -> void:
	var held: Object = Link.stand_in
	for odd: String in ["", "no", "[]", "{}", "{\"items\": 3}"]:
		held.plans["9-y"] = odd
		suite.check(Plan.open("9-y").items.is_empty(), "a damaged plan is an empty one: %s" % odd)
	held.plans["9-y"] = JSON.stringify({"format": 1, "mode": 7, "placement": "x", "items": [3, {"id": "i4", "title": "Kept", "date": "2026-02-31", "minutes": "long", "order": null, "by": 5}, {"id": "i4", "title": "Twice"}, {"id": "i5"}, {"id": "i6", "lesson": "from_a_later_game", "title": "Later"}], "records": {"a": 1}})
	var odd: Plan = Plan.open("9-y")
	suite.check(odd.mode == "village" and odd.items.size() == 2 and odd.items.i4.date.is_empty() and odd.items.i4.minutes == 15 and odd.items.i4.by == "", "odd values are left out one by one")
	odd.save()
	suite.eq(Plan.open("9-y").items.i6.lesson, "from_a_later_game", "a lesson this game doesn't have is kept as it is")
	held.plans["9-y"] = JSON.stringify({"format": 2, "title": "from tomorrow"})
	var newer: Plan = Plan.open("9-y")
	suite.check(newer.status == "newer" and not newer.save() and held.plans["9-y"].contains("tomorrow"), "a plan from a newer game is never written over")
	held.shared = {"format": 2, "title": "from tomorrow"}
	suite.check(not Papers.open().save() and held.shared.has("title"), "nor are the family's papers")
	var plan: Plan = Plan.open("9-w")
	plan.add({"title": "A"}, Children.TODAY)
	held.full = true
	suite.check(not plan.save(), "a plan that couldn't be kept says so")
	Children.clear()


static func _units(suite: Node) -> void:
	for entry: Dictionary in Papers.EXAMPLE.lessons:
		suite.check(entry.has("title") or Content.get_activity(entry.lesson) != null, "the example unit only uses real work: %s" % [entry.get("lesson", entry.get("title"))])
	var papers: Papers = Papers.open()
	suite.eq(papers.add_unit({"about": "x"}), "", "a unit needs a name")
	var id := papers.add_unit(Papers.EXAMPLE)
	var unit := papers.find_unit(id)
	suite.eq(unit.lessons.size(), Papers.EXAMPLE.lessons.size(), "the example unit is all there")
	suite.check(papers.shift_in_unit(id, 0, 1) and unit.lessons[1].lesson == "share_seeds" and not papers.shift_in_unit(id, 0, -1), "in the parent's own order")
	papers.shift_in_unit(id, 1, -1)
	papers.add_to_unit(id, {"title": "Visit a baker"})
	papers.edit_unit(id, {"title": "", "pace": "two"})
	suite.eq(unit.title, "Bread From Seed to Table", "a unit never loses its name")
	papers.rest.set_free("2026-09-15", true)
	var plan: Plan = Plan.open("9-z")
	suite.eq(papers.give_unit(id, plan, Children.TODAY), 11, "given to a child")
	suite.check(plan.on(Children.TODAY).size() == 2 and plan.on("2026-09-15").is_empty() and plan.on("2026-09-16").size() == 2 and plan.on("2026-09-19").is_empty(), "two a day, on learning days only")
	suite.check(plan.items.values().all(func(i: Dictionary) -> bool: return i.theme == unit.title and i.unit == id), "under one theme")
	var before := plan.items.size()
	papers.take_from_unit(id, 0)
	suite.eq(plan.items.size(), before, "changing the unit leaves the week alone")
	for item: Dictionary in plan.items.values():
		plan.set_state(item.id, "done" if item.order == 0 else "skipped")
	suite.check(Papers.unit_so_far(id, plan).over, "a unit can end with some things skipped")
	papers.edit_unit(id, {"pace": "own"})
	var open: Plan = Plan.open("9-w")
	papers.give_unit(id, open, Children.TODAY)
	suite.eq(open.waiting().size(), 10, "or wait without days")
	var kept := papers.keep_week("Ordinary", plan, Children.TODAY)
	suite.check(not kept.is_empty() and papers.keep_week("Empty", plan, "2027-01-04").is_empty(), "a week's shape is kept, an empty one isn't")
	var fresh: Plan = Plan.open("9-v")
	papers.use_week(kept, fresh, "2026-10-05")
	suite.check(fresh.on("2026-10-05").size() == 2 and fresh.on("2026-10-05").all(func(i: Dictionary) -> bool: return i.state == "planned"), "and used for another")
	papers.set_favourite("mill_flour", true)
	papers.set_favourite("no_such_work", true)
	papers.rest.first = 6
	suite.check(papers.save(), "the family's papers are kept")
	var again: Papers = Papers.open()
	suite.eq([again.units, again.templates, again.favourites, again.rest.free, again.rest.first, again.rest.learning], [papers.units, papers.templates, ["mill_flour"], ["2026-09-15"], 6, [0, 1, 2, 3, 4]], "and opened again as they were")
	Children.clear()


static func _apart(suite: Node) -> void:
	var garden := SaveService.snapshot()
	garden.erase("saved_at")
	var all := Family.children()
	for child in all:
		var plan: Plan = Plan.open(child.key)
		plan.add({"title": "For %s" % child.name}, Children.TODAY)
		plan.note_down("observation", "About %s" % child.name)
		plan.mode = "guided" if child.name == "Ben" else "homeschool"
		plan.save()
	for child in all:
		var plan: Plan = Plan.open(child.key)
		suite.check(_titles(plan.on(Children.TODAY)) == ["For %s" % child.name] and plan.records.size() == 1 and plan.records[0].title == "About %s" % child.name, "%s has their own plan and records" % child.name)
	suite.check(Plan.open(all[1].key).mode == "guided" and Plan.open(all[0].key).mode == "homeschool", "and their own way of learning")
	WorldState.set_fact("family.branch", "again")
	suite.check(Plan.open(Family.children()[0].key).items.is_empty(), "a garden begun anew never inherits a plan")
	WorldState.clear_fact("family.branch")
	var after := SaveService.snapshot()
	after.erase("saved_at")
	suite.eq(after, garden, "and no garden has changed")
	Children.clear()


static func _letters(suite: Node) -> void:
	var plan: Plan = Plan.open("9-l")
	var today := Children.TODAY
	const MOM := "Come find Mom when you're ready. Today we're going to bake bread together in our kitchen!"
	suite.check(Letter.next(plan, today).is_empty(), "nothing planned, nothing said")
	plan.add({"title": "Waiting"}, "")
	plan.add({"title": "Rhymes", "how": "suggested"}, today)
	suite.check(Letter.next(plan, today).is_empty(), "in Village Life an idea keeps quiet, and the open list always does")
	var bake := plan.add({"title": "Bake", "words": MOM, "how": "guided"}, today)
	for n in 5:
		plan.add({"title": "Extra %d" % n}, today)
	plan.add({"title": "Old one"}, "2026-09-10")
	suite.eq(Letter.words(Letter.next(plan, today)), MOM, "what a parent planned comes, letter for letter")
	plan.mode = "homeschool"
	suite.eq(Letter.next(plan, today).title, "Rhymes", "with ideas wanted, the parent's order counts")
	suite.eq(Letter.next(plan, today, [Letter.next(plan, today).id]).title, "Bake", "and what has been said today is passed over")
	for item in plan.on(today):
		plan.set_state(item.id, "skipped")
	suite.eq(Letter.next(plan, today).title, "Old one", "an empty day offers what still stands")
	suite.check(plan.items[bake].by == "", "skipping needs nobody's name")
	for how: String in Plan.HOW:
		for entry: Dictionary in [{"lesson": "mill_flour"}, {"lesson": "mustard_seed"}, {"title": "Bake"}]:
			var line := Letter.words(Plan.clean(entry.merged({"how": how})))
			suite.check(line.length() <= Plan.WORDS and not line.contains("%") and not line.to_lower().contains(" must "), "a plain invitation: %s" % line)
	for day in [1, 6, 100]:
		suite.check(Content.get_invitation(Letter.letter_from(day)).has("body"), "from day %d on there is a letter to look at" % day)
	Children.clear()


static func _report(suite: Node) -> void:
	var ben := Family.known(Family.children()[1])
	var plan: Plan = Plan.open(ben.key)
	var papers: Papers = Papers.open()
	plan.note_down("project", "A <boat> & sail", "\"Blue\"")
	plan.set_state(plan.add({"title": "Bake"}, Children.TODAY), "done")
	var report := Report.build(ben, plan, papers)
	suite.check(report.confirmed.size() == 1 and report.records.project.size() == 1 and report.letters == 1, "what was done, made and read")
	suite.check(report.subjects.any(func(s: Dictionary) -> bool: return s.id == "bible" and s.lessons[0].reference == "Luke 10:25-37"), "with the passage of a story")
	var page := Report.report_html(report)
	suite.check(page.contains("&lt;boat&gt; &amp; sail") and not page.contains("<boat>"), "a family's words can't break the page")
	suite.check(page.contains("not a grade") and not page.contains("Anna"), "it says what it isn't, and names nobody else")
	var sheet := Report.week_html(Report.week_sheet(ben, plan, papers.rest, Children.TODAY))
	suite.check(sheet.contains("Bake") and sheet.contains("Monday 14 September") and not sheet.contains("Saturday"), "a week to print, without its free days")
	Children.clear()


static func _practice(suite: Node) -> void:
	var before := SaveService.snapshot()
	before.erase("saved_at")
	var seen_before := Observations.entries().size()
	var mode := GameState.mode
	var host := Control.new()
	suite.add_child(host)
	for id: String in ["mill_flour", "good_samaritan"]:
		var session := Practice.new()
		session.begin(host, Practice.lesson(id, "younger"))
		await suite.frames(2)
		suite.check(ActivityRunner.workspace == null, "%s: practice stays out of the game's own work" % id)
		suite.check(session.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.text != "Pause" or not b.visible), "%s: no way into the game's menu" % id)
		if id == "good_samaritan":
			suite.check(session.step_index < 0, "a story still has its cover")
			session.press_primary()
		else:
			suite.check(session.step_index == 0, "a practical preview is playable at once")
		await suite.frames(1)
		WorldState.set_fact("guidance.gestures.drag", true)
		WorldState.set_fact("player.name", "Somebody")
		session.observed.emit("help_requested", {})
		session.work_completed.emit({})
		var told := []
		session.left.connect(func(s: Dictionary) -> void: told.append(s))
		session._leave()
		session._leave()
		suite.eq(told, [{"finished": true, "help": 0 if id == "good_samaritan" else 1, "fixed": 0}], "%s: told once, and a story isn't measured" % id)
		await suite.frames(2)
	host.queue_free()
	var after := SaveService.snapshot()
	after.erase("saved_at")
	suite.eq(after, before, "practice leaves the whole garden as it was")
	suite.eq(Observations.entries().size(), seen_before, "with nothing in its notebook")
	suite.eq(GameState.mode, mode, "and the game where it was")


## The menu shows the whole name of a child, also the longest there can be.
static func _names(suite: Node, desk: Control, text: float) -> void:
	var name_of: String = desk.child.name
	for one: String in ["Anna", "Maximilianette", "Wilhelmina-Mae"]:
		desk.child.name = one
		desk.redraw()
		await suite.frames(2)
		var who := desk.find_child("Child", true, false) as OptionButton
		var given := who.size.x
		who.clip_text = false
		suite.check(who.text == one and who.get_combined_minimum_size().x <= given, "%s stands whole in the menu at %.1f" % [one, text])
		if one == "Anna":
			suite.eq(who.get_theme_font_size("font_size"), desk.theme.get_font_size("font_size", "SideButton") if desk.theme.has_font_size("font_size", "SideButton") else desk.theme.default_font_size, "a short name keeps the size of the others")
	desk.child.name = name_of
	desk.redraw()
	await suite.frames(2)


## The pages themselves, opened from behind the real gate, tap by tap.
static func _pages(suite: Node) -> void:
	var garden := SaveService.snapshot()
	garden.erase("saved_at")
	var scale: float = Settings.get_value("text_scale")
	var intro: Variant = Settings.get_value("parents_intro_seen")
	Settings.set_value("parents_intro_seen", true)
	var parent := ParentPanel.new()
	suite.add_child(parent)
	parent.show_gate()
	suite.check(parent.academy == null and parent.find_child("Child", true, false) == null, "nothing of the Academy in front of the gate")
	parent._show_page()
	await suite.frames(2)
	var desk := parent.academy as Control
	suite.eq(desk.child.name, "Anna", "the open garden's child comes first")
	suite.check(_reads(desk.page, "Sample garden") and desk.page.find_child("AnyDay", true, false) != null and desk.page.find_child("Orchard", true, false) != null, "both previews are together on the overview, separate from the child's work")
	await _tap(suite, desk, "ViewProgress")
	suite.check(desk._at.id == "progress" and desk.page.find_child("Subjects", true, false) != null and desk.child.name == "Anna", "View progress opens the selected child's real summary")
	var counts: Dictionary = desk.page.journey({"mill_flour": {"times": 6}, "good_samaritan": {"times": 1}, "unused": {"times": 1}}, {"coast": 3, "village": 1})
	suite.check(counts.finished == 1 and counts.activities > 1 and counts.visited == 1 and counts.regions == 7, "one visit beyond the valley and one activity, excluding stories, unknown work and repeats")
	desk.go("plan")
	await _menu_child(suite, desk, "Ben")
	suite.check(desk.child.name == "Ben" and desk._at.id == "plan", "another child is one tap away, on the same page")
	desk.go("home")
	suite.check(_reads(desk.page, "Garden day 64 · Week 10"), "the overview uses the selected garden's day even while another is open")
	await _tap(suite, desk, "ViewProgress")
	suite.check(_reads(desk.page, "Garden day") and desk.page.find_child("Count_sun", true, false).text == "64 of %d" % int(Content.days.keys().max()) and _reads(desk.page, "Activities finished"), "Ben’s journey follows the selected child")
	desk.go("lessons")
	await _tap(suite, desk, "Subject_math")
	await _tap(suite, desk, "Filters")
	await _row(suite, desk, "Level")
	await _choose(suite, desk, Registry.level_name("older"))
	await _tap(suite, desk, "Show")
	suite.eq(desk.page.args.find, {"subject": "math", "level": "older"}, "filtered by subject and level")
	(desk.page.find_child("Search", true, false) as LineEdit).text_changed.emit("mill")
	await suite.frames(20)
	suite.eq(_rows(desk)[0], "Flour from the Mill", "and by a word, while it is being typed")
	await _row(suite, desk, "Flour from the Mill")
	await _tap(suite, desk, "Today")
	suite.eq(desk.plan.on(Children.TODAY).size(), 1, "planned for today")
	desk.go("plan")
	await _tap(suite, desk, "AddOwn")
	(desk.page.find_child("Name", true, false) as LineEdit).text_changed.emit("Bake bread")
	await _tap(suite, desk, "Add")
	suite.eq(_titles(desk.plan.on(Children.TODAY)), ["Flour from the Mill", "Bake bread"], "something of their own beside it")
	await _row(suite, desk, "Flour from the Mill")
	await _tap(suite, desk, "Down")
	desk.go("plan")
	suite.eq(_titles(desk.plan.on(Children.TODAY)), ["Bake bread", "Flour from the Mill"], "put in another order")
	await _row(suite, desk, "Bake bread")
	(desk.page.find_child("Words", true, false) as LineEdit).text_changed.emit("Come and bake!")
	await _tap(suite, desk, "ChooseDay")
	suite.eq(desk.plan.on(Children.TODAY)[0].words, "Come and bake!", "typed words are kept without a save button")
	for b: Button in desk.page.find_children("*", "Button", true, false):
		if b.get_meta(&"date", "") == "2026-09-17":
			b.pressed.emit()
	await suite.frames(2)
	suite.eq(_titles(desk.plan.on("2026-09-17")), ["Bake bread"], "moved to Thursday")
	desk.go("units")
	await _tap(suite, desk, "Ideas")
	await _row(suite, desk, Papers.EXAMPLE.title)
	await _tap(suite, desk, "Give")
	await _tap(suite, desk, "For_1")
	await _tap(suite, desk, "Give")
	suite.check(Plan.open(desk.children[0].key).items.size() == 10 and Plan.open(desk.children[1].key).items.size() == 12 and Plan.open(desk.children[2].key).items.is_empty(), "a unit for two children, and not for the third")
	desk.go("lessons")
	desk.go("lesson", {"id": "mill_flour"})
	var session: Control = desk.practise("mill_flour", "older", true)
	session.work_completed.emit({})
	session._leave()
	await suite.frames(2)
	suite.check(Link.stand_in.done.is_empty(), "a lesson is only remembered for the child whose garden is open")
	desk.use_child(desk.children[0])
	desk.go("lessons")
	desk.go("lesson", {"id": "mill_flour"})
	var planned: String = desk.plan.add({"lesson": "mill_flour"}, Children.TODAY)
	desk.keep()
	session = desk.practise("mill_flour", "older", true)
	suite.check(_reads(session, "Stop for now") and not _reads(session, "Back to the Academy"), "on the child's board nothing speaks of the grown-ups' pages")
	session.observed.emit("help_requested", {})
	session.work_completed.emit({})
	session._leave()
	await suite.frames(2)
	await _hand_back(suite, desk, true)
	suite.check(desk.child.progress.mill_flour.times == 1 and desk.child.progress.mill_flour.alone == 0, "practice with the child is remembered, with the help it had")
	suite.check(desk.plan.items[planned].state == "done" and desk.plan.items[planned].by == "child", "and the page reads the plan again")
	session = desk.practise("mill_flour", "older", false)
	suite.check(_reads(session, "Back to the Academy"), "a parent alone goes straight back")
	session.work_completed.emit({})
	session._leave()
	await suite.frames(2)
	suite.check(desk.find_children("*", "", true, false).all(func(n: Node) -> bool: return n.get_script() != HandBack), "with no page between")
	suite.eq(desk.child.progress.mill_flour.times, 1, "a parent's own look isn't")
	session = desk.practise("mill_flour", "older", true)
	session._leave()
	await suite.frames(2)
	await _hand_back(suite, desk, false)
	suite.eq(desk.child.progress.mill_flour.times, 1, "nor is a lesson that was set aside")
	session = desk.practise("mill_flour", "older", true)
	WorldState.set_fact("player.name", "Somebody")
	var back := InputEventAction.new()
	back.action = "pause"
	back.pressed = true
	suite.get_viewport().push_input(back)
	await suite.frames(2)
	suite.check(is_instance_valid(session) and desk.is_inside_tree() and desk.get_child(-1) is ConfirmCard, "Back asks before it stops a lesson")
	(desk.get_child(-1) as ConfirmCard).close()
	session.get_parent().remove_child(session)
	session.free()
	suite.check(WorldState.get_fact("player.name") == "Anna" and desk.child.progress.mill_flour.times == 1, "however a lesson ends, the garden is put back")
	desk.use_child(desk.children[1])
	var item: String = desk.plan.on("2026-09-17")[0].id
	for text: float in [1.0, 1.6]:
		Settings.set_value("text_scale", text)
		await suite.frames(2)
		suite.eq(desk.theme.default_font_size, desk.Look.points(20), "another text size is seen at once")
		await _names(suite, desk, text)
		for turn: Array in [["home", {}], ["lessons", {}], ["filters", {"find": {"book": "Mark"}}], ["lesson", {"id": "mill_flour"}], ["lesson", {"id": "good_samaritan"}], ["assign", {"entry": {"lesson": "mill_flour"}}], ["plan", {"view": "week"}], ["plan", {"view": "month"}], ["plan", {"view": "open"}], ["item", {"id": item}], ["letter", {"id": item}], ["repeat", {"id": item}], ["week", {}], ["own", {"then": Callable()}], ["units", {}], ["unit", {"id": desk.papers.units[0].id}], ["records", {}], ["note", {}], ["choices", {}], ["work", {}], ["letters", {}], ["family", {}], ["play", {}], ["sound", {}], ["device", {}], ["about", {}], ["ideas", {}], ["progress", {}], ["alone", {}], ["curriculum", {"shelf": "math"}], ["curriculum", {"shelf": "making"}], ["curriculum", {"shelf": "bible"}], ["strand", {"subject": "math", "strand": "number"}], ["skill", {"skill": "math.groups.fair_shares"}], ["ask", {"title": "Which one?", "about": "", "options": range(40).map(func(n: int) -> Array: return [n, "Number %d" % n]), "current": 0, "then": Callable()}], ["day", {"title": "Which day?", "month": "2026-09-01", "then": Callable()}]]:
			desk.go(turn[0], turn[1])
			await suite.frames(3)
			var name_of: String = "%s %s at %.1f" % [turn[0], turn[1].get("view", ""), text]
			suite.check(desk.page.get_child_count() > 0, "%s has something on it" % name_of)
			suite.check(not desk._title.text.is_empty(), "%s says what it is" % name_of)
			var room: float = desk.size.x - (desk.content.get_parent().get_parent().get_child(0) as Control).size.x - 48
			suite.check(desk.content.get_combined_minimum_size().x <= room, "%s fits beside the menu (%d)" % [name_of, desk.content.get_combined_minimum_size().x])
			var buttons: Array = desk.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree())
			suite.check(buttons.all(func(b: Button) -> bool: return b.size.y >= 55.0 and b.size.x >= 55.0), "%s has big buttons" % name_of)
			suite.check(desk.find_children("*", "Control", true, false).size() < 420, "%s builds only what it shows (%d)" % [name_of, desk.find_children("*", "Control", true, false).size()])
	Settings.set_value("text_scale", scale)
	Settings.set_value("parents_intro_seen", intro)
	await _tap(suite, desk, "Close")
	suite.check(not is_instance_valid(parent) and not is_instance_valid(desk), "Exit leaves all of it")
	Registry.forget()
	parent = ParentPanel.new()
	suite.add_child(parent)
	parent.show_gate()
	await suite.frames(60)
	suite.check(not Registry._lessons.is_empty() and Registry._map != null, "while the gate is in sight, the Academy is read ahead")
	parent.close()
	await suite.frames(2)
	suite.check(Registry._map == null and Registry._lessons.is_empty(), "and the catalog goes with the page")
	var after := SaveService.snapshot()
	after.erase("saved_at")
	suite.eq(after, garden, "all of that, and the garden is as it was")


## The same with the garden's own plan, record and letter, in two real
## (throwaway) garden files.
static func _together(suite: Node) -> void:
	var was: String = SaveService.path
	var shared: Dictionary = LearningPlan.family()
	var intro: Variant = Settings.get_value("parents_intro_seen")
	Settings.set_value("parents_intro_seen", true)
	Dates.today_override = Children.TODAY
	LearningPlan.date_override = Children.TODAY
	LearningPlan.keep_family({})
	for who: Array in [[5, "Ash"], [4, "Fern"]]:
		SaveService.path = SaveService.garden_path(who[0])
		SaveService.new_game()
		WorldState.set_fact("player.name", who[1])
		WorldState.set_fact("family.branch", "b%d" % who[0])
		SaveService.save_game()
	Settings.garden_active = true # Fern's garden stays open
	var parent := ParentPanel.new()
	suite.add_child(parent)
	parent.show_gate()
	parent._show_page()
	await suite.frames(2)
	var desk := parent.academy as Control
	suite.check(desk.child.name == "Fern" and desk.child.key == "4-b4", "real gardens: the open one's child comes first")
	var ash: Dictionary = desk.children.filter(func(c: Dictionary) -> bool: return c.name == "Ash")[0]
	var closed := FileAccess.get_file_as_string(SaveService.garden_path(5))
	var unit: String = desk.papers.add_unit(Papers.EXAMPLE)
	desk.keep_papers()
	desk.plan.mode = "homeschool"
	desk.go("assign", {"unit": unit, "keys": ["4-b4", "5-b5"], "date": Children.TODAY})
	await _tap(suite, desk, "Give")
	suite.check(Plan.open("4-b4").items.size() == 10 and Plan.open("5-b5").items.size() == 10, "real gardens: a unit for both children")
	suite.eq(FileAccess.get_file_as_string(SaveService.garden_path(5)), closed, "real gardens: the closed one's file isn't touched")
	suite.eq(LearningPlan.papers("4-b4").items.size(), 10, "real gardens: the open one has it")
	suite.check(SaveService.garden_data(4).world.has("learning.plan"), "real gardens: in its own save, so also in its backup")
	desk.plan.edit(desk.plan.on(Children.TODAY)[0].id, {"words": "Shall we share out seeds?"})
	desk.plan.add({"title": "An idea", "how": "suggested"}, "2026-09-12")
	desk.plan.add({"lesson": "mill_flour"}, "2026-09-11")
	desk.plan.add({"title": "Another"}, "2026-09-11")
	for mode_of: String in Plan.MODES:
		desk.plan.mode = mode_of
		desk.keep()
		for date: String in ["2026-09-10", "2026-09-11", "2026-09-12", Children.TODAY, "2026-09-15", "2026-09-19"]:
			suite.eq(Letter.next(desk.plan, date).get("id"), LearningPlan.next_for_letter(date).get("id"), "real letter: the page and the game choose the same thing in %s on %s" % [mode_of, date])
	desk.go("letter")
	var before := SaveService.snapshot()
	before.erase("saved_at")
	await _tap(suite, desk, "See")
	var letter := desk.get_child(-1) as InvitationCard
	suite.check(letter != null and letter.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Shall we share out seeds?"), "real letter: the parent's words stand in it")
	if letter:
		letter.close()
	await suite.frames(2)
	var after := SaveService.snapshot()
	after.erase("saved_at")
	suite.eq(after, before, "real letter: looking changes nothing")
	for one: Dictionary in [{"lesson": "mill_flour"}, {"title": "Bake"}]:
		for how: String in ["planned", "guided"]:
			var card := InvitationCard.new()
			suite.add_child(card)
			var item := Plan.clean(one.merged({"how": how}))
			card.show_preview(Letter.letter_from(1), item)
			suite.check(card.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == Letter.words(item)), "real letter: a plain line reads as the page says: %s" % Letter.words(item))
			card.close()
	await suite.frames(2)
	desk.go("lessons")
	desk.go("lesson", {"id": "share_seeds"})
	var journal: int = SaveService.snapshot().journal.size()
	for look: bool in [false, true]:
		var session: Control = desk.practise("share_seeds", "younger", look)
		session.work_completed.emit({})
		session._leave()
		await suite.frames(2)
		if look:
			await _hand_back(suite, desk, true)
		var times: int = desk.child.progress.get("share_seeds", {}).get("times", 0)
		suite.eq(times, 1 if look else 0, "real record: %s" % ("done together is remembered" if look else "a parent's own look isn't"))
	suite.check(desk.plan.on(Children.TODAY).any(func(i: Dictionary) -> bool: return i.lesson == "share_seeds" and i.state == "done" and i.by == "child"), "real record: and ticked in the plan the page shows")
	suite.check(not WorldState.has_fact("activity.share_seeds.completed") and SaveService.snapshot().journal.size() == journal, "real record: with no job done and no journal page")
	if Registry.judge():
		suite.check(Registry.refused.is_empty() and Registry.all().values().any(func(l: Dictionary) -> bool: return not l.needs.is_empty()) and Registry.values_of("area").size() > 6, "real curriculum: every lesson it names is in the game, with what comes first")
		suite.check(desk.child.progress.share_seeds.has("states"), "real curriculum: with its judgement beside the garden's evidence")
		suite.check(Registry.all().values().all(func(l: Dictionary) -> bool: return l.subjects.all(func(s: String) -> bool: return Registry.SUBJECTS.any(func(r: Array) -> bool: return r[0] == s))), "real curriculum: each of its subjects has a place on the shelf")
	# The child has the tablet, and goes back to the garden with one tap.
	desk.practise("share_seeds", "younger", true)._leave()
	await suite.frames(2)
	(desk.find_child("Play", true, false) as Button).pressed.emit()
	await suite.frames(2)
	suite.check(not is_instance_valid(desk) and not is_instance_valid(parent), "“Go and play” closes the Academy and the gate with it")
	# Ash comes back to the garden: the plan made meanwhile moves in.
	SaveService.path = SaveService.garden_path(5)
	SaveService.load_game()
	LearningPlan.settle()
	SaveService.save_game()
	suite.eq(SaveService.garden_data(5).world.has("learning.plan"), true, "real gardens: a closed child's plan moves in when it opens")
	suite.eq(Plan.open(ash.key).items.size(), 10, "real gardens: complete")
	Settings.garden_active = false
	for slot in [4, 5]:
		SaveService.path = SaveService.garden_path(slot)
		SaveService.delete_save()
	LearningPlan.keep_family(shared)
	LearningPlan.date_override = ""
	Dates.today_override = ""
	Settings.set_value("parents_intro_seen", intro)
	SaveService.path = was
	SaveService.new_game()
	Registry.forget() # looking at Ash's plan opened it once more


## After a lesson with the child: a page of their own, in front of the
## Academy, and only the family's gate leads back to it.
static func _hand_back(suite: Node, desk: Control, finished: bool) -> void:
	var card := desk.get_child(-1) as ModalPanel
	suite.check(card != null and card.get_script() == HandBack, "the tablet is handed back on a page for the child")
	if card == null:
		return
	var page: Control = desk.page
	suite.check(_reads(card, "is finished") == finished and card.size.is_equal_approx(desk.size) and (card.get_child(0) as ColorRect).color.a == 1.0, "it covers the Academy, and says how it went: %s" % finished)
	(card.find_child("GrownUps", true, false) as Button).pressed.emit()
	await suite.frames(2)
	var gate := card.get_child(-1) as ParentPanel
	suite.check(gate != null and gate._hold != null, "a grown-up passes the gate")
	gate.close()
	await suite.frames(2)
	suite.check(is_instance_valid(card), "without it the page stays")
	(card.find_child("GrownUps", true, false) as Button).pressed.emit()
	await suite.frames(2)
	(card.get_child(-1) as ParentPanel)._hold.held.emit()
	await suite.frames(2)
	suite.check(not is_instance_valid(card) and desk.page == page and page.is_visible_in_tree(), "and finds the Academy as it was")


static func _reads(page: Control, words: String) -> bool:
	return page.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return words in l.text) or page.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == words)


## Somebody else, from the menu at the side.
static func _menu_child(suite: Node, desk: Control, name_of: String) -> void:
	var who := desk.find_child("Child", true, false) as OptionButton
	for i in who.item_count:
		if who.get_item_text(i) == name_of:
			who.select(i)
			who.item_selected.emit(i)
	await suite.frames(3)


static func _tap(suite: Node, desk: Control, name_of: String) -> void:
	var b := desk.find_child(name_of, true, false) as Button
	suite.check(b != null and not b.disabled, "there is a %s button" % name_of)
	if b:
		b.pressed.emit()
	await suite.frames(2)


## One answer on a page that asks something.
static func _choose(suite: Node, desk: Control, words: String) -> void:
	for b: Button in desk.page.find_children("*", "Button", true, false):
		if b.text == words:
			b.pressed.emit()
			await suite.frames(2)
			return
	suite.check(false, "there is an answer “%s”" % words)


static func _rows(desk: Control) -> Array:
	return desk.page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.has_meta(&"row")).map(func(b: Button) -> String: return b.get_meta(&"row"))


static func _row(suite: Node, desk: Control, title: String) -> void:
	for b: Button in desk.page.find_children("*", "Button", true, false):
		if b.get_meta(&"row", "") == title:
			b.pressed.emit()
			await suite.frames(2)
			return
	suite.check(false, "there is a row for %s" % title)
