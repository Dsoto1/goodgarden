extends RefCounted
## The Parent Academy, step by step as a parent takes them: finding a lesson,
## moving a sick day, taking something back, opening the curriculum. Runs from
## tests/parent_academy.gd, on made-up children.

const Children := preload("res://tests/academy_children.gd")
const Dates := preload("res://scripts/academy/academy_dates.gd")
const Family := preload("res://scripts/academy/academy_family.gd")
const Link := preload("res://scripts/academy/garden_link.gd")
const Papers := preload("res://scripts/academy/family_papers.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const Practice := preload("res://scripts/academy/practice_session.gd")
const Records := preload("res://scripts/ui/academy/records_page.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")
const Rest := preload("res://scripts/academy/rest_days.gd")
const SuggestionsTest := preload("res://tests/subject_suggestions.gd")
const WeekView := preload("res://scripts/academy/week_view.gd")
const MONDAY := Children.TODAY


static func run(suite: Node) -> void:
	Children.clear()
	_days(suite)
	_notes(suite)
	_shelves(suite)
	_search(suite)
	SuggestionsTest.run(suite)
	preload("res://tests/practice_suggestions.gd").run(suite)
	Children.clear()
	await _pages(suite)
	Children.clear()


static func _titles(items: Array) -> Array:
	return items.map(func(i: Dictionary) -> String: return i.title)


static func _days(suite: Node) -> void:
	var plan := Plan.open("a")
	var rest := Rest.new()
	for title: String in ["Read", "Bake", "Walk"]:
		plan.add({"title": title}, MONDAY)
	plan.set_state(plan.on(MONDAY)[1].id, "done")
	suite.eq(plan.move_day(MONDAY, "2026-09-16"), 2, "a day moves what is still ahead")
	suite.eq(_titles(plan.on("2026-09-16")), ["Read", "Walk"], "in the same order")
	suite.eq(_titles(plan.on(MONDAY)), ["Bake"], "and what is done stays where it was done")
	suite.eq(plan.move_day("2026-09-16", "2026-09-16"), 0, "moving a day onto itself is nothing")

	plan = Plan.open("b")
	var piano: String = plan.add({"title": "Piano"}, "2026-09-17")
	plan.repeat(piano, [3], 1, rest)
	plan.add({"title": "Thursday"}, "2026-09-17")
	plan.add({"title": "Friday"}, "2026-09-18")
	plan.add({"title": "Saturday"}, "2026-09-19")
	plan.add({"title": "Monday"}, "2026-09-21")
	plan.add({"title": "Before"}, "2026-09-16")
	plan.add({"title": "Someday"})
	suite.eq(plan.push_back("2026-09-17", rest), 4, "a day went differently: everything after it moves")
	suite.eq(_titles(plan.on("2026-09-18")), ["Thursday"], "Thursday's to Friday")
	suite.eq(_titles(plan.on("2026-09-21")), ["Friday", "Saturday"], "over the weekend, and two days that meet keep their order")
	suite.eq(_titles(plan.on("2026-09-22")), ["Monday"], "Monday's to Tuesday")
	suite.check(_titles(plan.on("2026-09-17")) == ["Piano"] and _titles(plan.on("2026-09-24")) == ["Piano"], "the weekly piano lesson stays on its Thursdays")
	suite.check(_titles(plan.on("2026-09-16")) == ["Before"] and _titles(plan.waiting()) == ["Someday"], "nothing before it moves, nor the open list")

	var older := Plan.open("c")
	plan.place("math", "older")
	older.place("math", "oldest")
	plan.add({"lesson": "mill_flour"}, "2026-09-16")
	suite.eq(plan.on("2026-09-16")[1].level, "older", "a lesson takes its subject's level along")
	suite.eq(plan.copy_day("2026-09-16", "2026-09-16", older), 2, "the same day for a sister")
	suite.eq(older.on("2026-09-16").map(func(i: Dictionary) -> String: return i.level), ["", "oldest"], "at a level of her own")
	suite.eq(plan.copy_week(MONDAY, MONDAY, older), 4, "or a whole week")
	suite.check(older.items.values().all(func(i: Dictionary) -> bool: return i.series.is_empty()), "and copies are no series")
	suite.eq(plan.ahead().get("mill_flour"), "2026-09-16", "which lessons are ahead, and when")

	var own: String = plan.add({"title": "Cut an apple in halves", "skills": ["math.fractions.fair_parts"]}, MONDAY)
	plan.add({"lesson": "mill_flour", "skills": ["math.fractions.fair_parts"]}, MONDAY)
	plan.save()
	var again := Plan.open("b")
	suite.eq(again.items[own].skills, ["math.fractions.fair_parts"], "something of their own remembers what it was for")
	suite.check(again.items.values().filter(func(i: Dictionary) -> bool: return i.has("skills")).size() == 1, "a lesson says that itself")
	again.replace(own, {"title": "Something else"})
	suite.check(not again.items[own].has("skills"), "and another thing in its place starts afresh")


static func _notes(suite: Node) -> void:
	var plan := Plan.open("n")
	plan.note_down("reading", "Heidi, chapter 1", "", "2026-09-10")
	var id: String = plan.records[0].id
	suite.check(plan.change_record(id, "reading", "Heidi, chapters 1 and 2", "Read it to the cat", "2026-09-11"), "a note can be changed")
	suite.check(not plan.change_record(id, "reading", "  ", "", ""), "but not into nothing")
	suite.check(not plan.change_record("r99", "reading", "Else", "", ""), "and only one there is")
	plan.save()
	var one: Dictionary = Plan.open("n").record_of(id)
	for next: Array in [["Heidi, chapter 9", "Heidi, chapter 10"], ["Luke 15", "Luke 16"], ["Luke 15, the lost sheep", "Luke 15, the lost sheep"], ["Genesis 1:1-2:3", "Genesis 1:1-2:3"], ["1984", "1984"], ["Our year 1984", "Our year 1984"]]:
		suite.eq(Records.next_one(next[0]), next[1], "after %s" % next[0])
	suite.eq([one.title, one.note, one.date], ["Heidi, chapters 1 and 2", "Read it to the cat", "2026-09-11"], "and is kept that way")


static func _shelves(suite: Node) -> void:
	var papers := Papers.open()
	var bread: String = papers.add_unit(Papers.EXAMPLE)
	var walk: String = papers.add_unit({"title": "The river", "shelf": "Spring"})
	papers.edit_unit(bread, {"shelf": " A very long name for a shelf indeed "})
	suite.eq(papers.shelves(), ["A very long name for a she", "Spring"].map(func(s: String) -> String: return s.left(Papers.SHELF)), "units stand on the family's own shelves")
	papers.edit_unit(bread, {"shelf": ""})
	papers.save()
	suite.eq(Papers.open().shelves(), ["Spring"], "a shelf goes with its last unit")
	papers.add_to_unit(walk, {"title": "Look for ducks", "minutes": 20})
	suite.check(papers.change_in_unit(walk, 0, {"title": "Look for ducks", "minutes": 45, "words": "Bring the bread!"}), "one thing in a unit can be changed")
	suite.eq(papers.find_unit(walk).lessons[0].minutes, 45, "without taking it out")
	suite.check(not papers.change_in_unit(walk, 5, {"title": "Else"}) and not papers.change_in_unit(walk, 0, {}), "and never into nothing")

	var plan := Plan.open("u")
	papers.give_unit(walk, plan, MONDAY)
	papers.add_to_unit(walk, {"lesson": "road_letter"})
	suite.eq(papers.give_unit(walk, plan, MONDAY, true), 1, "a unit that has grown brings only what is new")
	suite.eq(papers.give_unit(walk, plan, MONDAY), 2, "or all of it once more")

	for idea: Dictionary in Papers.ideas():
		var unit: Dictionary = Papers.begin(idea, {}, {})
		suite.check(unit.lessons.size() >= 3 and unit.lessons.all(func(l: Dictionary) -> bool: return not l.has("lesson") or Content.get_activity(l.lesson) != null), "“%s” is a unit to begin with (%d)" % [idea.title, unit.lessons.size()])


static func _found(filters: Dictionary) -> Array:
	return Registry.find(filters).map(func(l: Dictionary) -> String: return l.id)


static func _search(suite: Node) -> void:
	var first: Array = _found({"text": "sharing"}).slice(0, 6)
	suite.check(first.any(func(id: String) -> bool: return Registry.lesson(id).title.to_lower().contains("shar")), "“sharing” brings the lessons called that first (%s)" % ", ".join(first))
	suite.eq(_found({"text": "sharing"})[0] == "oven_bake", false, "and not a baking day")
	var bread := Registry.find({"text": "bread"})
	suite.check(bread[0].title.to_lower().contains("bread") and bread.size() > 5, "“bread” begins with bread in the name")
	suite.eq(_found({"text": "BREAD, "}), bread.map(func(l: Dictionary) -> String: return l.id), "capitals and commas don't matter")
	suite.check(_found({"text": "luke"}).has("good_samaritan"), "a book of the Bible finds its stories")
	suite.check(_found({"text": "clock"}).size() > 0 and _found({"text": "xylophone"}).is_empty(), "a school's word finds what the garden calls something else")
	suite.check(Registry.hears("Sharing equally", "share") and not Registry.hears("Sharing equally", "coins"), "a long list can be looked through")
	for topic: Array in Registry.values_of("topic"):
		suite.eq(_found({"topic": topic[0]}).size(), topic[2], "“%s” has as many lessons as it says" % topic[0])
	suite.check("mill_flour" in _found({"topic": "Bread"}), "the mill belongs to bread")


# --- The pages ---------------------------------------------------------------------------

static func _open(suite: Node) -> ParentPanel:
	Settings.set_value("parents_intro_seen", true)
	var parent := ParentPanel.new()
	suite.add_child(parent)
	parent.show_gate()
	parent._show_page()
	await suite.frames(2)
	return parent


static func _tap(suite: Node, desk: Control, name_of: String) -> void:
	var b := desk.find_child(name_of, true, false) as Button
	suite.check(b != null and not b.disabled and b.is_visible_in_tree(), "there is a %s button" % name_of)
	if b:
		b.pressed.emit()
	await suite.frames(2)


static func _type(suite: Node, desk: Control, name_of: String, words: String) -> void:
	(desk.page.find_child(name_of, true, false) as LineEdit).text_changed.emit(words)
	await suite.frames(20)


## The rows of a page, by what they carry.
static func _with(desk: Control, meta: StringName) -> Array:
	return desk.page.find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c.has_meta(meta))


static func _date(suite: Node, desk: Control, date: String) -> void:
	for b: Button in _with(desk, &"date"):
		if b.get_meta(&"date") == date:
			b.pressed.emit()
	await suite.frames(2)


static func _can_undo(desk: Control) -> bool:
	return (desk.find_child("TakeBack", true, false) as Button).is_visible_in_tree()


static func _pages(suite: Node) -> void:
	var intro: Variant = Settings.get_value("parents_intro_seen")
	var parent: ParentPanel = await _open(suite)
	var desk := parent.academy as Control
	var anna: String = desk.children[0].key
	var ben: String = desk.children[1].key

	# One tap on a row, and one tap back.
	desk.go("lessons")
	await _type(suite, desk, "Search", "flour")
	await _tap(suite, desk, "Add_mill_flour")
	suite.eq(_titles(desk.plan.on(MONDAY)), ["Flour from the Mill"], "a lesson is planned from its row")
	suite.check(desk._at.id == "lessons" and desk.page.args.find.text == "flour", "and the library stays as it was")
	suite.check(desk._said.text.contains("Flour from the Mill") and _can_undo(desk), "the page says so and offers to take it back")
	await _tap(suite, desk, "TakeBack")
	suite.check(desk.plan.items.is_empty() and Plan.open(anna).items.is_empty(), "taken back, on the paper too")
	suite.check(not _can_undo(desk), "once")

	# Several lessons for one day.
	desk.go("plan")
	await _date(suite, desk, "2026-09-16")
	await _tap(suite, desk, "AddLesson")
	for word: String in ["mill_flour", "share_rolls"]:
		await _type(suite, desk, "Search", Registry.lesson(word).title)
		await _tap(suite, desk, "Add_" + word)
	suite.eq(desk.plan.on("2026-09-16").size(), 2, "two lessons in one visit")
	await _tap(suite, desk, "Chosen")
	suite.check(desk._at.id == "plan" and desk.day == "2026-09-16", "and back on the day they are for")

	# Moving.
	await _tap(suite, desk, "WeekTools")
	await _tap(suite, desk, "MoveNext")
	suite.eq(desk.plan.on("2026-09-17").size(), 2, "a whole day moves to the next learning day")
	await _tap(suite, desk, "TakeBack")
	suite.eq(desk.plan.on("2026-09-16").size(), 2, "and back with Undo")
	await _date(suite, desk, "2026-09-16")
	await _tap(suite, desk, "WeekTools")
	await _tap(suite, desk, "PushBack")
	suite.check(desk.plan.on("2026-09-16").is_empty() and desk.plan.on("2026-09-17").size() == 2, "everything one day later")

	# For two children at once, and taken back for both.
	desk.go("lessons")
	desk.go("assign", {"entry": {"lesson": "good_samaritan"}, "keys": [anna, ben]})
	await _tap(suite, desk, "Give")
	suite.check(Plan.open(anna).on(MONDAY).size() == 1 and Plan.open(ben).on(MONDAY).size() == 1, "one lesson for two children")
	await _tap(suite, desk, "TakeBack")
	suite.check(Plan.open(anna).on(MONDAY).is_empty() and Plan.open(ben).on(MONDAY).is_empty(), "taken back for both")
	suite.eq(Plan.open(anna).on("2026-09-17").size(), 2, "with everything else as it was")

	# What was typed is never lost, not even by Undo.
	desk.go("plan")
	desk.go("item", {"id": desk.plan.on("2026-09-17")[0].id})
	await _type(suite, desk, "Words", "With the big sieve")
	await _tap(suite, desk, "LeaveOpen")
	suite.check(_can_undo(desk) and Plan.open(anna).waiting()[0].words == "With the big sieve", "words typed just before a tap are kept with it")
	await _tap(suite, desk, "TakeBack")
	suite.eq(Plan.open(anna).on("2026-09-17")[0].words, "With the big sieve", "and taking the tap back leaves them")
	await _tap(suite, desk, "LeaveOpen")
	await _type(suite, desk, "Words", "With the small sieve")
	suite.check(not _can_undo(desk), "nothing to take back once something is typed after it")
	desk.go("home")
	suite.eq(Plan.open(anna).waiting()[0].words, "With the small sieve", "typed words are kept when the page is left")

	# A unit taken out comes back whole.
	desk.go("units")
	var unit: String = desk.papers.add_unit(Papers.EXAMPLE)
	desk.keep_papers()
	desk.go("unit", {"id": unit})
	await _tap(suite, desk, "Remove")
	if desk.get_child(-1) is ConfirmCard:
		(desk.get_child(-1).find_children("*", "Button", true, false)[0] as Button).pressed.emit()
		await suite.frames(2)
	suite.check(Papers.open().find_unit(unit).is_empty(), "a unit can go")
	await _tap(suite, desk, "TakeBack")
	suite.eq(Papers.open().find_unit(unit).get("lessons", []).size(), Papers.EXAMPLE.lessons.size(), "and come back with all its lessons")

	# Notes.
	desk.go("records")
	await _tap(suite, desk, "Write")
	await _type(suite, desk, "What", "Heidi, chapter 1")
	await _tap(suite, desk, "Keep")
	suite.eq(desk.plan.records.size(), 1, "a book is written down")
	await _tap(suite, desk, "Again")
	suite.eq((desk.page.find_child("What", true, false) as LineEdit).text, "Heidi, chapter 2", "the next chapter is ready to be kept")
	await _tap(suite, desk, "Keep")
	suite.eq(desk.plan.records.size(), 2, "and is a note of its own")
	for b: Button in desk.page.find_children("*", "Button", true, false):
		if b.get_meta(&"row", "") == "Heidi, chapter 2":
			b.pressed.emit()
	await suite.frames(2)
	await _type(suite, desk, "Note", "Laughed out loud")
	await _tap(suite, desk, "Keep")
	suite.check(desk.plan.records.size() == 2 and desk.plan.records[1].note == "Laughed out loud", "a note can be opened and changed")

	await _curriculum(suite, desk)
	await _menu(suite, desk)
	await _overview(suite, desk)
	await _levels(suite, desk)
	await _review(suite, desk)

	# Escape turns one page back, and closes only from the front.
	desk.go("lessons")
	desk.go("lesson", {"id": "mill_flour"})
	var back := InputEventAction.new()
	back.action = "pause"
	back.pressed = true
	suite.get_viewport().push_input(back)
	await suite.frames(2)
	suite.check(is_instance_valid(desk) and desk.is_inside_tree() and desk._at.id == "lessons", "Escape goes one page back")
	desk.close()
	await suite.frames(2)
	Settings.set_value("parents_intro_seen", intro)


## The summary: explored, on their own, still there, coming up, and the units.
static func _summary(suite: Node, desk: Control, map: Curriculum) -> void:
	var page: Control = desk.page
	suite.eq(_with(desk, &"shelf").map(func(c: Control) -> String: return c.get_meta(&"shelf")), Registry.SUBJECTS.map(func(s: Array) -> String: return s[0]), "every subject has a line")
	for panel in _with(desk, &"shelf"):
		var shelf: String = panel.get_meta(&"shelf")
		var meter := panel.find_child("SkillFill", true, false) as Control
		if shelf == "bible":
			suite.check(meter == null, "stories always have a count and no skill bar")
			continue
		var evidence: Dictionary = page.so_far(shelf)
		var total := maxf(1, evidence.all)
		suite.check(meter and is_equal_approx(meter.strong, evidence.alone / total) and is_equal_approx(meter.part, evidence.met / total) and meter.strong <= meter.part, "%s counts independent skills within explored ones" % shelf)
	var so: Dictionary = page.so_far("math")
	suite.check(so.all == map.skills.keys().filter(func(id: String) -> bool: return map.status(id) == "existing" and Curriculum.SHELVES.get(map.skill(id).subject) == "math").size() and so.alone > 0 and so.met >= so.alone and so.met < so.all, "explored and done alone are told apart %s" % [so])
	suite.check(page.new_lessons().math == Registry.find({"subject": "math", "seen": "new"}, desk.child.progress, desk.child.day).size(), "the new lessons left are the ones the library finds")
	var alone := _with(desk, &"skill").map(func(c: Control) -> String: return c.get_meta(&"skill"))
	suite.check(not alone.is_empty() and alone.all(func(id: String) -> bool: return desk.learner().shown_alone(id)), "what the child does on their own is listed")
	var next: Array = page.coming(9)
	suite.check(next.size() == 9 and next.all(func(one: Dictionary) -> bool: return one.day >= desk.child.day and not one.lesson.place_name.is_empty()) and range(1, 9).all(func(n: int) -> bool: return next[n - 1].day <= next[n].day), "what comes by itself, with its day and place, the nearest first")
	suite.eq(_with(desk, &"lesson").size(), page.FEW, "a few of them are on the page")
	for shelf: String in ["math", "bible"]:
		desk.go("progress")
		await suite.frames(1)
		_with(desk, &"shelf").filter(func(c: Control) -> bool: return c.get_meta(&"shelf") == shelf)[0].find_children("*", "Button", true, false)[0].pressed.emit()
		await suite.frames(1)
		suite.check(desk._at.id == "curriculum" and desk._at.args.shelf == shelf, "a tap on %s opens its skills" % shelf)
	# Units, also from a garden that isn't open and one whose plan is gone.
	var facts: Dictionary = desk.child.facts
	desk.child.facts = facts.merged({LearningPlan.UNITS: {"gone": "2026-09-10", "u9": "2026-09-12"}, LearningPlan.FACT: LearningPlan._pack({"items": [{"id": "x1", "lesson": "mill_flour", "date": "2026-09-12", "state": "done", "unit": "u9", "theme": "Bread"}]})}, true)
	desk.go("progress")
	await suite.frames(1)
	var units: Array = desk.page.finished_units()
	suite.check(units.size() == 2 and units[0].title == "Bread" and units[0].under.contains("1 lesson") and not units[1].title.is_empty() and _with(desk, &"unit").size() == 2, "finished units stay, the newest first, even when a plan is gone")
	desk.child.facts = facts
	desk.go("alone")
	await suite.frames(1)
	suite.check(_with(desk, &"skill").size() >= alone.size(), "all of what is done alone is on a page of its own")
	desk.go("lesson", {"id": next[0].lesson.id})
	await suite.frames(1)
	suite.check(desk.page._when(next[0].lesson).contains(str(next[0].day)) and desk.page._when(Registry.all().values().filter(func(l: Dictionary) -> bool: return l.days.is_empty())[0]).length() > 3, "a lesson says when the garden brings it")
	desk.go("progress")


## The whole curriculum: nothing hidden, and every claim with its days.
static func _curriculum(suite: Node, desk: Control) -> void:
	var map := Registry.map() as Curriculum
	Link.stand_in.done["Anna"] = {"share_seeds": {"times": 2, "alone": 2, "level": "younger", "first": 3, "last": 12, "days": 2, "known": true}}
	desk.use_child(desk.children[0])
	desk.go("home")
	await _tap(suite, desk, "Nav_progress")
	suite.eq(desk._at.id, "progress", "Progress opens on a summary")
	await _summary(suite, desk, map)
	desk.go("curriculum")
	await suite.frames(1)
	var strands := _with(desk, &"strand").map(func(c: Control) -> String: return c.get_meta(&"strand"))
	suite.eq(strands.size(), map.subjects.math.strands.size(), "every strand of math is on the page")
	var seen := {}
	for subject: String in map.subjects:
		if subject == "scripture":
			continue
		for strand: Dictionary in map.extent(subject).strands:
			desk.go("home")
			desk.go("strand", {"subject": subject, "strand": strand.id})
			await suite.frames(1)
			for c: Control in _with(desk, &"skill"):
				seen[c.get_meta(&"skill")] = true
	suite.eq(seen.size(), map.skills.values().filter(func(s: Dictionary) -> bool: return s.subject != "scripture").size(), "every skill of the curriculum can be opened by a parent")
	desk.go("home")
	desk.go("skill", {"skill": "math.groups.fair_shares"})
	await suite.frames(2)
	var words := " ".join(desk.page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	suite.check((words.contains("day 12") or words.contains("Day 12")) and (words.contains("day 3") or words.contains("Day 3")), "a skill shows the days behind what it says")
	var added := _with(desk, &"lesson")
	suite.check(not added.is_empty(), "with work to plan for it")
	await _tap(suite, desk, "Own")
	await _type(suite, desk, "Name", "Share out the crackers")
	await _tap(suite, desk, "Add")
	var own: Array = desk.plan.items.values().filter(func(i: Dictionary) -> bool: return i.title == "Share out the crackers")
	suite.check(own.size() == 1 and own[0].get("skills") == ["math.groups.fair_shares"], "something of their own is planned for that skill")
	if not own.is_empty():
		desk.plan.set_state(own[0].id, "done")
		desk.keep()
		var home: Array = desk.learner().about("math.groups.fair_shares").home
		suite.check(home.size() == 1 and home[0].title == "Share out the crackers", "and stands beside what the garden saw once it is done")
	desk.go("home")
	desk.go("curriculum", {"shelf": "bible"})
	await suite.frames(2)
	suite.check(desk.page.find_child("Add_good_samaritan", true, false) == null, "Bible stories come seven to a page")
	await _tap(suite, desk, "Strand_parables")
	suite.check(desk.page.find_child("Add_good_samaritan", true, false) != null, "and a part of the Bible can be opened by itself")


## The menu at the side: always there, always right about where one is.
static func _menu(suite: Node, desk: Control) -> void:
	for section: Array in desk.SECTIONS:
		await _tap(suite, desk, "Nav_" + section[0])
		suite.eq(desk._at.id, section[0], "%s is one tap away" % section[1])
		suite.check(desk.find_child("Back", true, false) == null, "%s: nowhere to go back to from a page of the menu" % section[1])
		for tab: Array in section[3]:
			await _tap(suite, desk, "Tab_" + tab[0])
			suite.check(desk._at.id == tab[0] and (desk.find_child("Tab_" + tab[0], true, false) as Button).button_pressed and _lit(desk) == [section[0]], "%s: its %s tab" % [section[1], tab[1]])
	desk.go("lessons")
	desk.go("lesson", {"id": "mill_flour"})
	await suite.frames(2)
	suite.check(_lit(desk) == ["lessons"] and desk.find_child("Tabs", true, false) == null, "a page further in belongs to its section, and has Back in place of the tabs")
	await _tap(suite, desk, "Back")
	suite.eq(desk._at.id, "lessons", "Back leads to the page before")


static func _lit(desk: Control) -> Array:
	return desk.SECTIONS.map(func(s: Array) -> String: return s[0]).filter(func(id: String) -> bool: return (desk.find_child("Nav_" + id, true, false) as Button).button_pressed)


## The overview: what a parent wants to see first, for a closed garden too.
static func _overview(suite: Node, desk: Control) -> void:
	var entries := [
		{"kind": "invitation", "ref": "", "text": "", "day": 63}, {"kind": "work", "ref": "mill_flour", "text": "", "day": 61},
		{"kind": "work", "ref": "mill_flour", "text": "", "day": 64}, {"kind": "work", "ref": "good_samaritan", "text": "", "day": 64},
		{"kind": "found", "ref": "star_1", "text": "", "day": 64}, {"kind": "found", "ref": "old_coin", "text": "", "day": 64},
		{"kind": "work", "ref": "mill_flour", "text": "", "day": 55}, {"kind": "letter", "text": "a page from an odd save"},
	]
	var week := WeekView.stats(entries, 64)
	suite.eq([week.week, week.of_days], [10, 1], "day 64 is the first of its week")
	suite.eq([week.days, week.work, week.letters, week.found], [1, 1, 0, 1], "only this week counts, and a star or a story isn't work")
	suite.eq(Array(week.stories), ["The Good Samaritan"], "a story is named")
	week = WeekView.stats(entries, 63)
	suite.eq([week.days, week.work, week.letters, week.favourite], [2, 1, 1, "Flour from the Mill"], "and the week before had its own")
	suite.eq(WeekView.finished({"a": {"times": 1, "last_day": 3}, "b": {"times": 0, "last_day": 9}, "c": {"times": 2, "last_day": 8}}), ["c", "a"], "finished lessons, the last one first")
	desk.go("home")
	await suite.frames(2)
	for part: String in ["Today", "Week", "Talk", "Child_1", "Child_2", "Child_3"]:
		suite.check(desk.page.find_child(part, true, false) != null, "the overview has %s" % part)
	var tick: Button
	var id: String = desk.plan.add({"title": "Set the table"}, MONDAY)
	desk.keep()
	desk.redraw()
	await suite.frames(2)
	for line: Control in _with(desk, &"item"):
		if line.get_meta(&"item") == id:
			tick = line.find_child("Tick", true, false)
	var before: float = desk.page.find_child("DayFill", true, false).part
	tick.pressed.emit()
	await suite.frames(2)
	suite.eq(desk.plan.items[id].state, "done", "one tap says that something of today is done")
	suite.check(desk.page.find_child("DayFill", true, false).part > before, "ticking a planned lesson fills more of the day")
	for b: Button in desk.page.find_children("*", "Button", true, false):
		if b.get_meta(&"row", "") == "Ben":
			b.pressed.emit()
			break
	await suite.frames(3)
	suite.check(desk.child.name == "Ben" and desk._at.id == "home", "a child's line opens that child")
	var current := desk.page as Control
	suite.check(current.find_child("OverviewLevel", true, false).text.contains("Growing (7–8)"), "the level belongs to Ben even while Anna's garden is open")
	var totals: Dictionary = current.journey(desk.child.progress, desk.child.garden.get("discovery", {}))
	suite.check(is_equal_approx(current.find_child("Meter_sun", true, false).part, float(desk.child.day) / int(Content.days.keys().max())), "the calendar follows the child switch")
	suite.check(is_equal_approx(current.find_child("Meter_seedling", true, false).part, float(totals.finished) / totals.activities), "the activity fill uses the selected garden")
	suite.check(is_equal_approx(current.find_child("Meter_map", true, false).part, float(totals.visited) / totals.regions), "only visited regions in this garden fill its map")
	await _tap(suite, desk, "Details_sun")
	var more := current.find_child("Details", true, false) as Control
	suite.check(more.visible and more.get_child_count() == 2, "preview this chapter and the next")
	await _tap(suite, desk, "Details_map")
	suite.check(more.visible and more.get_child_count() > 0 and more.get_meta(&"showing") == "map", "places replace the chapters")
	await _tap(suite, desk, "Details_map")
	suite.check(not more.visible, "tap the same meter to put the list away")
	await _tap(suite, desk, "Details_seedling")
	suite.eq(desk._at.id, "work", "activity meter leads to completed work")
	await _tap(suite, desk, "Back")
	suite.check(desk._at.id == "home" and desk.child.name == "Ben", "Back remembers whose garden this is")
	desk.go("work")
	await suite.frames(2)
	suite.eq(_with(desk, &"lesson").size(), WeekView.finished(desk.child.progress).size(), "everything a child has finished, though the garden is closed")
	desk.go("play")
	await suite.frames(2)
	suite.check(desk.page.find_child("Elsewhere", true, false) != null and desk.page.find_child("Limit", true, false) == null, "what only an open garden can change isn't offered for a closed one")
	desk.use_child(desk.children[0])
	desk.go("play")
	await suite.frames(2)
	suite.check(desk.page.find_child("Limit", true, false) != null and desk.page.find_child("bedtime_prayer", true, false) != null, "and is there for the open one")
	# Right after the family's gate, for "who lives in the village".
	var house := ParentPanel.new()
	house.family_first = true
	suite.add_child(house)
	house.show_gate()
	house._show_page()
	await suite.frames(2)
	suite.eq(house.academy._at.id, "family", "a relative is asked for on the family's page")
	house.academy.close()
	await suite.frames(2)
	# Before the first garden there is only the overview.
	var roster := Family.roster
	Family.roster = func() -> Array: return []
	var empty := ParentPanel.new()
	suite.add_child(empty)
	empty.show_gate()
	empty._show_page()
	await suite.frames(2)
	empty.academy.go("plan")
	suite.check(empty.academy._at.id == "home" and empty.academy.page.get_child_count() > 0 and (empty.academy.find_child("Nav_plan", true, false) as Button).disabled, "without a garden the page says how to begin")
	empty.academy.close()
	await suite.frames(2)
	Family.roster = roster


## Anna can change her overall level and still do math at a level of its own.
static func _levels(suite: Node, desk: Control) -> void:
	var labels := ["First steps (5–6)", "Growing (7–8)", "Reaching (9–10)"]
	desk.go("home")
	await suite.frames(2)
	suite.check(desk.page.find_child("OverviewLevel", true, false).text.contains(labels[0]), "Anna's overview shows her starting range")
	await _tap(suite, desk, "OverviewLevel")
	suite.eq(desk._at.id, "choices", "the overview level opens Learning")
	var overall := desk.page.find_child("WorkLevel", true, false) as OptionButton
	var math := desk.page.find_child("Level_math", true, false) as OptionButton
	suite.check(overall.selected == 0 and not overall.disabled and math.selected == 0, "math begins at the open garden's level")
	for i in labels.size():
		suite.eq(overall.get_item_text(i), labels[i], "the overall choice includes the age range")
		suite.eq(math.get_item_text(i + 1), labels[i], "the same range is available for math")
	await _pick_level(suite, math, 2)
	var active := Settings.garden_active
	Settings.garden_active = true
	await _pick_level(suite, desk.page.find_child("WorkLevel", true, false), 2)
	math = desk.page.find_child("Level_math", true, false)
	suite.check(desk.child.level == "oldest" and math.selected == 2 and Plan.open(desk.child.key).placement.get("math") == "older", "Growing math stays chosen when the garden moves to Reaching")
	await _pick_level(suite, math, 0)
	suite.eq(desk.plan.level_for(Registry.lesson("share_seeds"), desk.child.level), "oldest", "choosing Overall makes math follow the garden again")
	desk.go("home")
	suite.check(desk.page.find_child("OverviewLevel", true, false).text.contains(labels[2]), "the updated level is visible on return")
	Settings.set_value("work_level", "younger")
	Settings.garden_active = active
	desk.look_again()


static func _pick_level(suite: Node, pick: OptionButton, index: int) -> void:
	pick.select(index)
	pick.item_selected.emit(index)
	await suite.frames(3)


static func _review(suite: Node, desk: Control) -> void:
	var before: Dictionary = desk.child.garden
	var day: int = desk.child.day
	var anna: String = desk.child.key
	var ben: String = desk.children[1].key
	var other: Dictionary = Link.papers(ben)
	desk.child.day = 20
	desk.child.garden = {"observations": SuggestionsTest._visits(SuggestionsTest.MATH, 17)}
	desk.plan.reviewed.clear()
	desk.plan.place("reading", "oldest")
	desk.keep()
	desk.go("home")
	await _tap(suite, desk, "ReviewLevels")
	suite.check(desk._at.id == "level_review" and not Plan.open(anna).placement.has("math"), "looking at evidence changes nothing")
	var prior := Link.papers(anna)
	await _tap(suite, desk, "PreviewLevel")
	var session := desk.get_child(-1) as Practice
	suite.check(session and not session._together and session.definition.steps == Content.get_activity("bakery_baskets").steps_at("older"), "preview opens the actual next version")
	if session:
		session.work_completed.emit({})
		session._leave()
		await suite.frames(2)
	suite.check(desk._at.id == "level_review" and Link.papers(anna) == prior, "preview returns without recording or deciding")
	await _tap(suite, desk, "Back")
	await _tap(suite, desk, "ReviewLevels")
	await _tap(suite, desk, "KeepLevel")
	var same := Plan.open(anna)
	suite.check(not same.placement.has("math") and same.reviewed.get("math") == 20, "keeping the current level remembers the decision")
	suite.check(desk.page.find_child("ReviewLevels", true, false) == null, "no repeated suggestion from the same lessons")
	await _tap(suite, desk, "TakeBack")
	desk.go("choices")
	await _tap(suite, desk, "ReviewLevels")
	await _tap(suite, desk, "UseLevel")
	suite.check(Plan.open(anna).placement.get("math") == "older" and desk.child.level == "younger", "the parent chose Growing just for math")
	suite.check(Plan.open(anna).placement.get("reading") == "oldest" and Link.papers(ben) == other, "reading and the sibling's plan stay put")
	await _tap(suite, desk, "TakeBack")
	suite.check(not Plan.open(anna).placement.has("math") and desk.page.find_child("ReviewLevels", true, false) != null, "undo returns both the level and suggestion")
	desk.child.garden.observations.append_array(SuggestionsTest._visits(SuggestionsTest.MAPS, 17))
	desk.go("home")
	await _tap(suite, desk, "ReviewLevels")
	await _tap(suite, desk, "Review_maps")
	await _tap(suite, desk, "UseLevel")
	suite.check(Plan.open(anna).placement.get("maps") == "older" and not desk.plan.placement.has("math"), "multiple offers let the parent choose just one")
	suite.check(desk.page.find_child("ReviewLevels", true, false) != null, "the Math offer remains")
	await _practice_review(suite, desk)
	desk.child.garden = before
	desk.child.day = day


static func _practice_review(suite: Node, desk: Control) -> void:
	var sample := preload("res://tests/practice_suggestions.gd")
	desk.child.garden = {"observations": sample._visit("share_rolls", 19) + sample._visit("share_seeds", 20)}
	var anna: String = desk.child.key
	var ben: String = desk.children[1].key
	var prior := Link.papers(anna)
	var sibling := Link.papers(ben)
	var levels: Dictionary = desk.plan.placement.duplicate()
	desk.go("home")
	await _tap(suite, desk, "ReviewLevels")
	suite.check(not desk.page.find_child("UseLevel", true, false), "no promotion control in practice ideas")
	await _tap(suite, desk, "SkipPractice")
	suite.check(Plan.open(anna).reviewed.get("math") == 20 and not desk.page.find_child("ReviewLevels", true, false), "wait for fresh work")
	await _tap(suite, desk, "TakeBack")
	await _tap(suite, desk, "ReviewLevels")
	var button: Node = desk.page.find_child("Preview_*", true, false)
	suite.check(button != null, "a specific activity to preview")
	if button == null:
		return
	var id := str(button.name).trim_prefix("Preview_")
	await _tap(suite, desk, "Preview_" + id)
	var session := desk.get_child(-1) as Practice
	suite.check(session and session.definition.id == id and not session._together, "preview the real activity")
	if session:
		session.work_completed.emit({})
		session._leave()
		await suite.frames(2)
	suite.eq(Link.papers(anna), prior, "preview did not assign, move or dismiss")
	await _tap(suite, desk, "Schedule_" + id)
	suite.check(desk._at.id == "assign" and not desk.plan.ahead().has(id), "choose the date first")
	await _tap(suite, desk, "Back")
	suite.eq(Link.papers(anna), prior, "leaving the choice alone changes nothing")
	await _tap(suite, desk, "Schedule_" + id)
	await _tap(suite, desk, "Give")
	var saved := Plan.open(anna)
	suite.check(saved.ahead().has(id) and saved.reviewed.get("math") == 20 and desk._at.id == "home", "one assignment and the suggestion is put away")
	suite.check(saved.placement == levels and Link.papers(ben) == sibling, "no placement or sibling changes")
	await _tap(suite, desk, "TakeBack")
	suite.check(Link.papers(anna) == prior and desk.page.find_child("ReviewLevels", true, false), "undo the assignment and the decision together")
