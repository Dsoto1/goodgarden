extends RefCounted
## The learning contract (docs/design/LEARNING_CONTRACT.md): the child's
## record, the parent's plan, practice, and the line in the morning letter.

const Registry := preload("res://scripts/academy/curriculum_registry.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")
const Lessons := preload("res://scripts/learning/lessons.gd")
const LESSON := "home_set_table"


static func run(suite: Node) -> void:
	_record(suite)
	_older_garden(suite)
	_letter(suite)
	_notes(suite)
	_finished(suite)
	_damaged(suite)
	_subjects(suite)
	_siblings(suite)
	_layers(suite)
	LearningPlan.date_override = ""


static func _record(suite: Node) -> void:
	SaveService.new_game()
	suite.eq(LearningRecord.of(LESSON), {"times": 0, "alone": 0, "level": "", "first": 0, "last": 0, "days": 0, "known": false}, "nothing done, nothing known")
	Days.current_day = 12
	LearningRecord.note(LESSON, false, "older")
	suite.eq(LearningRecord.of(LESSON), {"times": 1, "alone": 0, "level": "", "first": 12, "last": 12, "days": 1, "known": true}, "with help it is met, and no level is claimed")
	LearningRecord.note(LESSON, true, "older")
	Days.current_day = 20
	LearningRecord.note(LESSON, true, "younger")
	suite.eq(LearningRecord.of(LESSON), {"times": 3, "alone": 2, "level": "older", "first": 12, "last": 20, "days": 2, "known": true}, "the highest level done alone stays, days count once")
	suite.check(LearningRecord.all().has(LESSON) and LearningRecord.all().size() == 1, "a page can ask for everything")
	var kept: Dictionary = JSON.parse_string(SaveService.save_text())
	suite.eq(LearningRecord.read(kept.world)[LESSON], LearningRecord.of(LESSON), "and read the same from a saved garden")
	var size := 0
	for id: String in Content.activities:
		for k in 3:
			LearningRecord.note(id, true, "oldest")
	size = JSON.stringify(WorldState.get_fact(LearningRecord.FACT)).length()
	suite.check(size < 14000, "every lesson of the game takes little room (%d characters)" % size)
	suite.check(LearningRecord.level_for("math") == LearningRecord.level_for() and LearningRecord.level_of("share_seeds") == LearningRecord.level_for(), "without another choice one level counts for every subject")


static func _older_garden(suite: Node) -> void:
	SaveService.new_game()
	WorldState.set_fact(ActivityRunner.completion_fact(LESSON), 5)
	WorldState.set_fact("activity.%s.last_day" % LESSON, 30)
	var old := LearningRecord.of(LESSON)
	suite.check(old.times == 5 and old.last == 30 and not old.known and old.alone == 0 and old.first == 0, "an older garden knows how often, and says that it knows no more")
	suite.check(LearningPlan.offer(3).is_empty() and LearningPlan.finished(LESSON).is_empty() and not WorldState.has_fact(LearningPlan.FACT) and not WorldState.has_fact(LearningPlan.OFFER), "it has no plan, and looking doesn't make one")
	Days.current_day = 31
	LearningRecord.note(LESSON, true, "younger", 5)
	var now := LearningRecord.of(LESSON)
	suite.check(now.times == 6 and now.alone == 1 and now.first == 0 and now.last == 31 and now.days == 2 and now.known, "from then on it is kept, and the first day stays unknown")


## An item as the Parent Academy writes it (child_plan.gd).
static func _item(id: String, lesson: String, date := "", more := {}) -> Dictionary:
	return {"id": id, "lesson": lesson, "title": "", "words": "", "date": date, "order": 0, "state": "planned", "how": "planned", "unit": "", "level": "", "done_on": ""}.merged(more, true)


static func _put(items: Array, mode := "village") -> void:
	WorldState.set_fact(LearningPlan.FACT, JSON.stringify({"mode": mode, "items": items}))


static func _get_item(id: String) -> Dictionary:
	return _items(WorldState.get_fact(LearningPlan.FACT)).filter(func(i: Dictionary) -> bool: return i.id == id)[0]


static func _items(kept: String) -> Array:
	return JSON.parse_string(kept).items


static func _change(id: String, what: Dictionary) -> void:
	var plan: Dictionary = JSON.parse_string(WorldState.get_fact(LearningPlan.FACT))
	for one: Dictionary in plan.items:
		if one.id == id:
			one.merge(what, true)
	WorldState.set_fact(LearningPlan.FACT, JSON.stringify(plan))


static func _letter(suite: Node) -> void:
	SaveService.new_game()
	_put([_item("a", "home_eggs", "2026-12-21"), _item("b", "home_eggs", "2026-12-14", {"order": 5}), _item("c", LESSON, "2026-12-28", {"order": 2}), _item("d", "home_pour_water", "2026-12-28", {"order": 1}), _item("e", LESSON), _item("f", LESSON, "2026-12-29")])
	LearningPlan.date_override = "2026-12-28"
	suite.eq(LearningPlan.next_for_letter("2026-12-28").id, "d", "today's first, in the parent's order")
	suite.eq(LearningPlan.next_for_letter("2026-12-27").id, "b", "nothing for today: what still stands from before, the oldest first")
	suite.eq(LearningPlan.next_for_letter("2026-12-13"), {}, "nothing before its day, and nothing from the open list")
	suite.eq(LearningPlan.offer(5).id, "d", "a letter brings one")
	LearningPlan.finished("home_pour_water")
	suite.eq(LearningPlan.offer(5), {}, "the same letter brings no second one")
	suite.eq(LearningPlan.offer(6).id, "c", "the next garden morning may, on the same real day")
	suite.eq(LearningPlan.offer(6).id, "c", "read again, it says the same")
	_change("c", {"state": "skipped"})
	suite.eq(LearningPlan.offer(6), {}, "skipped in the meantime: the letter says nothing")
	_put([_item("a", "", "2026-12-28", {"how": "suggested", "title": "Bake bread"}), _item("b", "a_lesson_from_later", "2026-12-28"), _item("c", "", "2026-12-28")])
	suite.eq(LearningPlan.next_for_letter("2026-12-28"), {}, "an idea isn't pushed, a lesson this game doesn't have is kept and not offered, an empty line isn't shown")
	_put([_item("a", "", "2026-12-28", {"how": "suggested", "title": "Bake bread"})], "guided")
	suite.eq(LearningPlan.next_for_letter("2026-12-28").id, "a", "a family that wants ideas gets them, also for the kitchen table")


static func _news(day: int, free := false) -> String:
	return str(LearningPlan.news(day, free).get("id", ""))


## What comes after the letter has been read: planned later in the day, or the
## next of several things. One at a time, and never pushed.
static func _notes(suite: Node) -> void:
	SaveService.new_game()
	LearningPlan.date_override = "2026-12-28"
	suite.check(LearningPlan.news(3).is_empty() and not WorldState.has_fact(LearningPlan.OFFER), "without a plan there is no news, and asking writes nothing")
	_put([_item("open", LESSON)])
	suite.check(LearningPlan.offer(3).is_empty() and _news(3).is_empty(), "the letter is read, and nothing was planned for today")
	_put([_item("old", "home_eggs", "2026-12-21"), _item("a", LESSON, "2026-12-28", {"order": 1}), _item("b", "home_eggs", "2026-12-28", {"order": 2}), _item("bake", "", "2026-12-28", {"order": 3, "title": "Bake bread"}), _item("e", "home_pour_water", "2026-12-28", {"order": 4})])
	suite.eq(_news(3), "a", "planned after the letter was read: it comes all the same")
	suite.check(LearningPlan.news(3).id == "a" and not WorldState.has_fact(LearningPlan.OFFER), "looking whether there is news is not telling it")
	suite.eq(LearningPlan.offer(3).id, "a", "told")
	suite.check(_news(3).is_empty() and _news(3, true).is_empty(), "the next one doesn't come while the first still waits")
	LearningPlan.finished(LESSON)
	suite.check(_news(3).is_empty() and LearningPlan.offer(3).is_empty(), "nor while the day's own work isn't done")
	suite.eq(_news(3, true), "b", "after that it does")
	_put([_item("new", "home_pour_water", "2026-12-28", {"order": 0}), _item("b", "home_eggs", "2026-12-28", {"order": 2}), _item("bake", "", "2026-12-28", {"order": 3, "title": "Bake bread"})])
	suite.eq(_news(3), "new", "something planned just now comes at once")
	LearningPlan.offer(3)
	_change("new", {"date": "2026-12-30"})
	suite.eq(LearningPlan.offer(3), {}, "moved to another day: the letter stops saying it")
	suite.check(_news(3).is_empty() and _news(3, true) == "b", "and the rest of the day goes on")
	LearningPlan.offer(3, true)
	LearningPlan.finished("home_eggs")
	suite.eq(LearningPlan.offer(3, true).id, "bake", "one after the other")
	suite.eq(LearningPlan.offer(3, true).id, "bake", "“Come and bake with me” has been said, and stays in the letter")
	_put([_item("bake", "", "2026-12-28", {"order": 3, "title": "Bake bread"}), _item("e", "home_pour_water", "2026-12-28", {"order": 4}), _item("old", LESSON, "2026-12-21")])
	suite.eq(_news(3, true), "e", "it doesn't hold up what comes after it")
	LearningPlan.offer(3, true)
	LearningPlan.finished("home_pour_water")
	suite.check(_news(3).is_empty() and _news(3, true).is_empty(), "what still stands from last week never comes in a note")
	suite.eq(LearningPlan.offer(4).id, "old", "only in the next letter, and what was said today isn't said again")
	LearningPlan.date_override = "2026-12-29"
	suite.eq(LearningPlan.offer(5).id, "old", "tomorrow the oldest comes first, as always")
	_put([_item("bake", "", "2026-12-28", {"title": "Bake bread"})])
	suite.eq([LearningPlan.offer(6).get("id"), LearningPlan.offer(7).get("id")], ["bake", "bake"], "yesterday's stands until a grown-up says what became of it")
	# A garden saved by the game of before: [day, id].
	LearningPlan.date_override = "2026-12-28"
	_put([_item("a", LESSON, "2026-12-28"), _item("b", "home_eggs", "2026-12-28", {"order": 1})])
	WorldState.set_fact(LearningPlan.OFFER, [9.0, "a"])
	suite.check(_news(9, true).is_empty() and LearningPlan.offer(9).id == "a", "an older garden: what its letter said still counts")
	WorldState.set_fact(LearningPlan.OFFER, [9.0, ""])
	suite.eq(LearningPlan.offer(9).id, "a", "and where its letter had nothing, there is something now")
	suite.eq(LearningPlan.told_today(WorldState.to_save()), ["a"], "a grown-up's page knows what was told today")
	LearningPlan.date_override = "2026-12-29"
	suite.eq(LearningPlan.told_today(WorldState.to_save()), [], "today only")
	suite.eq(LearningPlan.told_today({}), [], "and nothing about a garden that never opened")


static func _finished(suite: Node) -> void:
	SaveService.new_game()
	LearningPlan.date_override = "2026-12-28"
	_put([_item("open", LESSON, "", {"unit": "u1"}), _item("old", LESSON, "2026-12-21"), _item("now", LESSON, "2026-12-28", {"unit": "u1"}), _item("next", LESSON, "2027-01-04"), _item("other", "home_eggs", "2026-12-28", {"unit": "u1"})])
	suite.eq(LearningPlan.finished(LESSON), "", "a unit with more ahead isn't finished")
	suite.check(_get_item("now").state == "done" and _get_item("now").by == "child" and _get_item("now").done_on == "2026-12-28", "today's is done, by the child")
	LearningPlan.finished(LESSON)
	suite.check(_get_item("old").state == "done" and _get_item("open").state == "planned", "then the older one")
	LearningPlan.finished(LESSON)
	LearningPlan.finished(LESSON)
	suite.check(_get_item("open").state == "done" and _get_item("next").state == "planned", "then the open list; next week's stays next week's")
	suite.eq(LearningPlan.finished("home_eggs"), "u1", "the last of a unit finishes it")
	_change("other", {"state": "planned"})
	suite.eq(LearningPlan.finished("home_eggs"), "", "once only, however often it is done")


static func _damaged(suite: Node) -> void:
	SaveService.new_game()
	for odd: Variant in [null, 7, "x", "{", "[]", "3", [], {"items": 3}, "{\"items\": 3}", JSON.stringify({"items": [1, {}, {"id": "a"}, {"id": 4, "lesson": 5, "date": 6, "state": "planned", "order": "x"}], "mode": 4})]:
		for fact: String in [LearningPlan.FACT, LearningPlan.OFFER, LearningPlan.UNITS, LearningRecord.FACT]:
			WorldState.set_fact(fact, odd)
		suite.check(LearningPlan.offer(4).is_empty() and LearningPlan.finished(LESSON).is_empty() and LearningRecord.of(LESSON).times == 0, "a damaged plan or record is an empty one (%s)" % [odd])
	_put([_item("a", LESSON, "2026-12-28", {"order": "first"}), _item("b", LESSON, "2026-12-28", {"order": 1.0})])
	suite.eq(LearningPlan.next_for_letter("2026-12-28").id, "a", "a damaged number doesn't hold up the letter")
	WorldState.set_fact(LearningRecord.FACT, {LESSON: [3.0, 9.0, 8.0, 1.0, 2.0, 2.0], "home_eggs": [1, -2, 0, 0, 0, 0], 5: []})
	var row := LearningRecord.of(LESSON)
	suite.check(row.times == 3 and row.alone == 3 and row.level == "oldest" and LearningRecord.of("home_eggs").times == 0, "numbers that can't be are put right or left out")


## A level for one subject, chosen in the Academy, counts wherever a lesson is
## opened. A garden without one is as it always was.
static func _subjects(suite: Node) -> void:
	var level: Variant = Settings.get_value("work_level")
	var was_open: bool = Settings.garden_active
	SaveService.new_game()
	Settings.garden_active = true
	Settings.set_value("work_level", "younger")
	var map := Curriculum.open()
	var other := Content.activities.keys().filter(func(id: String) -> bool: return map.shelves_of(id) != Registry.lesson(id).subjects and not Registry.lesson(id).quiet)
	suite.eq(other, [], "the village and the Academy see every lesson under the same subjects")
	WorldState.set_fact(LearningPlan.FACT, JSON.stringify({"mode": "village", "items": [], "placement": {"math": "older", "reading": "nonsense", "maps": 3}}))
	suite.eq(LearningPlan.placement(), {"math": "older"}, "only levels this game has are read")
	suite.check(LearningRecord.level_for("math") == "older" and LearningRecord.level_for("reading") == "younger" and LearningRecord.level_for("spelling") == "younger" and LearningRecord.level_for() == "younger", "math has its own, the rest follows the garden")
	var plan := Plan.new()
	plan.placement = {"math": "older"}
	var apart := Content.activities.keys().filter(func(id: String) -> bool: return LearningRecord.level_of(id) != plan.level_for(Registry.lesson(id), "younger") or Lessons.level_of(map, id, Lessons.garden())["played"] != LearningRecord.level_of(id))
	suite.eq(apart, [], "one answer for every lesson: in the village, in the plan and in the orchard")
	suite.check(LearningRecord.level_of("share_seeds") == "older" and LearningRecord.level_of("mustard_seed") == "younger", "sharing seeds is math; a story has no level of its own")
	ActivityRunner.practise("share_seeds")
	suite.eq(ActivityRunner._level, "older", "a lesson opened as practice")
	ActivityRunner.set_aside()
	suite.check(ActivityRunner.start("share_seeds") and ActivityRunner._level == "older" and str(ActivityRunner.current.steps) == str(Content.get_activity("share_seeds").on_day(Days.current_day).at_level("older").steps), "and the same job in the village")
	ActivityRunner.set_aside()
	ActivityRunner.practise("share_seeds", "oldest")
	suite.eq(ActivityRunner._level, "oldest", "a level chosen for one lesson still goes first")
	ActivityRunner.set_aside()
	var kept: Dictionary = JSON.parse_string(SaveService.save_text())
	suite.eq(Lessons.garden(kept)["placement"], {"math": "older"}, "a sibling's page reads it from their own garden")
	SaveService.new_game()
	suite.check(LearningPlan.placement().is_empty() and LearningRecord.level_of("share_seeds") == "younger", "a new garden has none")
	Settings.garden_active = was_open
	Settings.set_value("work_level", level)
	Registry.forget()


## Two gardens on one device, through their files.
static func _siblings(suite: Node) -> void:
	var was: String = SaveService.path
	var shared: Variant = Settings.device_value(LearningPlan.FAMILY)
	LearningPlan.date_override = "2026-12-28"
	for child: Array in [[4, "Fern"], [5, "Ash"]]:
		SaveService.path = SaveService.garden_path(child[0])
		SaveService.new_game()
		WorldState.set_fact("player.name", child[1])
		WorldState.set_fact("family.branch", "b%d" % child[0])
		SaveService.save_game()
	# Ash's garden is open, and a parent plans for both.
	Settings.garden_active = true
	var plan: Dictionary = JSON.parse_string(JSON.stringify({"mode": "homeschool", "items": [_item("i1", LESSON, "2026-12-28", {"level": "older"}), _item("i2", "home_eggs", "2026-12-28", {"order": 1})]}))
	for one: Dictionary in plan.items: # as it comes back: without the empty words
		for key: String in one.keys():
			if one[key] is String and one[key].is_empty():
				one.erase(key)
	var file := FileAccess.get_file_as_string(SaveService.garden_path(4))
	suite.check(LearningPlan.papers("5-b5") == {} and LearningPlan.keep("5-b5", plan) and LearningPlan.papers("5-b5") == plan, "the open child has a plan")
	suite.eq(_items(SaveService.garden_data(5).world[LearningPlan.FACT]).size(), 2, "in the garden's file at once")
	suite.check(LearningPlan.keep("4-b4", plan) and LearningPlan.papers("4-b4") == plan, "so has the child whose garden is closed")
	suite.eq(FileAccess.get_file_as_string(SaveService.garden_path(4)), file, "whose file wasn't touched")
	suite.check(not LearningPlan.keep("4-gone", plan) and LearningPlan.papers("4-gone") == {} and not LearningPlan.keep("9-x", plan) and not LearningPlan.keep("", plan), "a garden that isn't there has none")
	LearningPlan.finished(LESSON)
	suite.check(LearningPlan.papers("5-b5").items[0].state == "done" and LearningPlan.papers("4-b4").items[0].state == "planned", "what one child finishes changes nothing for the other")
	var mine := LearningPlan.papers("5-b5")
	mine.items.clear()
	suite.eq(LearningPlan.papers("5-b5").items.size(), 2, "a page works on a copy until it keeps it")
	const Backup := preload("res://scripts/garden_backup.gd")
	suite.eq(_items(Backup.unpack(Backup.pack([LearningPlan.with_waiting(4, SaveService.garden_data(4))]))[0].world[LearningPlan.FACT]).size(), 2, "a backup made now has the waiting plan in it")
	# Fern comes back. Meanwhile, elsewhere, the first lesson was finished.
	SaveService.save_game()
	SaveService.path = SaveService.garden_path(4)
	SaveService.load_game()
	_put([_item("i1", LESSON, "2026-12-28", {"state": "done", "by": "child", "done_on": "2026-12-27"})])
	LearningPlan.settle()
	suite.check(_get_item("i1").state == "done" and _get_item("i1").done_on == "2026-12-27" and _get_item("i2").state == "planned", "the plan moves in, and what is done stays done")
	suite.check(Settings.device_value(LearningPlan.WAITING).has("4-b4"), "it also waits on the device until the garden is saved")
	LearningRecord.note(LESSON, true, "older")
	SaveService.save_game()
	suite.check(Settings.device_value(LearningPlan.WAITING).is_empty() and _items(SaveService.garden_data(4).world[LearningPlan.FACT]).size() == 2, "and then no longer")
	# Restored somewhere else, under another identity.
	var brought: Array = Backup.unpack(Backup.pack([SaveService.snapshot()]))
	SaveService.new_game()
	SaveService.restore(brought[0])
	WorldState.set_fact("family.branch", "restored")
	suite.check(LearningPlan.papers("4-restored").items.size() == 2 and LearningRecord.of(LESSON).alone == 1, "a backup brings the plan and the record")
	suite.check(LearningRecord.read(SaveService.garden_data(5).world).get(LESSON, {}).is_empty() and LearningRecord.read(SaveService.garden_data(4).world)[LESSON].alone == 1, "a page may look into a sibling's garden, and nothing mixes")
	LearningPlan.keep_family({"units": [{"id": "u1", "title": "Bread"}]})
	SaveService.new_game()
	suite.check(LearningPlan.family().units[0].title == "Bread" and LearningPlan.papers(LearningPlan.Family.me()) == {}, "a new garden has no plan; units are the family's")
	# As big as a year of school at home.
	var big := {"mode": "homeschool", "items": range(900).map(func(n: int) -> Dictionary: return _item("i%d" % n, LESSON, "2026-12-28", {"order": n, "title": "Pouring Water for Supper"}))}
	WorldState.set_fact(LearningPlan.FACT, LearningPlan._pack(big))
	var t0 := Time.get_ticks_usec()
	SaveService.save_game()
	var t1 := Time.get_ticks_usec()
	WorldState.clear_fact(LearningPlan.FACT)
	SaveService.save_game()
	suite.check(LearningPlan._pack(big).length() < 160000, "a year of lessons at home stays small")
	print("a plan of 900: saving %.1f ms, without it %.1f ms, %d characters" % [(t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0, LearningPlan._pack(big).length()])
	Settings.garden_active = false
	for slot in [4, 5]:
		SaveService.path = SaveService.garden_path(slot)
		SaveService.delete_save()
	Settings.set_value(LearningPlan.FAMILY, shared)
	SaveService.path = was
	SaveService.new_game()


static func _layers(suite: Node) -> void:
	var def := ActivityDefinition.from_dict({"id": "x", "journal_line": "a", "older": {"journal_line": "b"}, "oldest": {"achievement": "c"}, "steps": [
		{"id": "one", "n": 5, "m": 1, "older": {"n": 10}, "oldest": {"m": 2}},
		{"id": "two", "levels": ["oldest"], "n": 1}]})
	var seen := {}
	for level: String in LearningRecord.LEVELS:
		var at := def.at_level(level)
		seen[level] = [at.steps.map(func(s: Dictionary) -> Array: return [s.id, s.n, s.get("m", 0)]), at.journal_line, at.achievement]
		suite.check(at.steps.all(func(s: Dictionary) -> bool: return not s.has("older") and not s.has("oldest") and not s.has("levels")), "%s: the board sees one version" % level)
	suite.eq(seen, {"younger": [[["one", 5, 1]], "a", ""], "older": [[["one", 10, 1]], "b", ""], "oldest": [[["one", 10, 2], ["two", 1, 0]], "b", "c"]}, "each level builds on the one before")
	suite.eq(def.steps.size(), 2, "and the lesson itself is unchanged")
	suite.check(not Settings.garden_active and not ActivityRunner.practise(LESSON) and not ActivityRunner.is_running(), "with no garden open there is no practice, and nothing is written")


## In a garden: practice leaves the village alone, the letter brings the line.
static func in_game(suite: Node, main: Main) -> void:
	var level: Variant = Settings.get_value("work_level")
	LearningPlan.date_override = "2026-12-28"
	var facts := WorldState.to_save()
	var pages := Journal.entries().size()
	var village := []
	var heard := func(_def: ActivityDefinition, _done := true) -> void: village.append(_def.id)
	ActivityRunner.activity_committed.connect(heard)
	ActivityRunner.activity_finished.connect(heard)
	var units := []
	var rang := func(id: String) -> void: units.append(id)
	ActivityRunner.unit_finished.connect(rang)
	# Something from far ahead that can't be started in the village yet.
	var far := ""
	for id: String in Content.activities:
		var def := Content.get_activity(id)
		if not def.world_effects.is_empty() and not ActivityRunner.can_start(id) and not def.ends_quietly():
			far = id
			break
	suite.check(not far.is_empty() and ActivityRunner.practise(far, "older") and ActivityRunner.practising, "a grown-up can open any lesson: %s" % far)
	suite.check(not ActivityRunner.practise(LESSON), "one at a time")
	ActivityRunner._on_observed("help_requested", {})
	ActivityRunner._on_workspace_finished({}, ActivityRunner.workspace)
	await suite.frames(2)
	suite.check(not ActivityRunner.is_running() and not ActivityRunner.practising and GameState.is_exploring(), "it closes like any other")
	var changed: Array = WorldState.to_save().keys().filter(func(k: String) -> bool: return not facts.has(k) or facts[k] != WorldState.get_fact(k))
	suite.eq(changed, [LearningRecord.FACT], "practice changes nothing but the record")
	suite.check(village.is_empty() and Journal.entries().size() == pages and not ActivityRunner.can_start(far), "no job, page or gift in the village")
	suite.check(LearningRecord.of(far).times == 1 and LearningRecord.of(far).alone == 0, "with help, so not alone")
	var cards := main.find_children("*", "DoneSeal", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	suite.eq(cards.size(), 1, "a card says it is done")
	for seal in cards:
		suite.check(not seal.in_journal and seal.achievement.contains(TranslationServer.translate(Content.get_activity(far).title)), "the card names the lesson and claims no work")
		suite.eq(seal.find_children("*", "Label", true, false).size(), 2, "a greeting and the lesson title, no journal claim")
		seal.queue_free()
	# Only the part number distinguishes help on a sequence from help with
	# the clock. No answer or step name travels in the garden.
	suite.check(ActivityRunner.practise("abbey_day", "younger"), "a multi-part activity")
	ActivityRunner.workspace.step_index = 1
	ActivityRunner._on_observed("help_requested", {"step": "hour", "word": "private"})
	suite.eq(Observations.entries().back().data, {"part": 2}, "the second demonstration saves only a number")
	suite.eq(Observations._kept_data("help_requested", {"part": 2.0, "letter": "a"}), {"part": 2}, "the JSON round trip keeps the part")
	suite.check(Observations._kept_data("help_requested", {"part": "2"}).is_empty() and Observations._kept_data("help_requested", {"part": -1}).is_empty(), "ignore malformed part numbers")
	ActivityRunner.set_aside()
	await suite.frames(2)
	# A chapel story is only met.
	var story: String = Content.activities.keys().filter(func(id: String) -> bool: return Content.get_activity(id).is_reflection())[0]
	ActivityRunner.practise(story)
	ActivityRunner._on_workspace_finished({}, ActivityRunner.workspace)
	await suite.frames(2)
	suite.check(LearningRecord.of(story).times == 1 and LearningRecord.of(story).alone == 0 and LearningRecord.of(story).level == "", "a story is met, never done alone")
	ActivityRunner.practise(far)
	ActivityRunner.set_aside()
	await suite.frames(2)
	suite.check(LearningRecord.of(far).times == 1 and not ActivityRunner.practising, "set aside is not finished")
	# The morning letter.
	_put([_item("i1", LESSON, "2026-12-28", {"unit": "u1", "level": "older"})])
	Days.start_day(2)
	await suite.frames(3)
	var today := str(Days.definition().get("invitation", ""))
	main.open_invitation(today)
	await suite.frames(2)
	var card: InvitationCard = main.find_children("*", "InvitationCard", true, false)[0]
	var line := card.find_child("Planned", true, false)
	suite.check(line != null and line.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains(TranslationServer.translate(Content.get_activity(LESSON).title))), "the letter offers the planned lesson")
	suite.check(TodaysWork.today().size() == TodaysWork.jobs(Content.get_invitation(today)).size(), "and it is no job of the day")
	var start := card.find_child("OpenPlanned", true, false) as Button
	suite.check(start.text == "Start" and start.is_visible_in_tree() and card._button_rows.has(line), "the letter keeps its task and Start in view")
	start.pressed.emit()
	await suite.frames(3)
	suite.check(ActivityRunner.is_running() and ActivityRunner.practising and ActivityRunner.current.id == LESSON, "a tap opens it")
	var first := ActivityRunner.workspace
	suite.check(first.step_index == 0 and first.step.pieces.size() > 0 and not first.prompt_text().is_empty(), "a tap puts the dishes and instruction in reach")
	suite.check(_get_item("i1").state != "done" and first.results.is_empty(), "opening alone never completes a lesson")
	ActivityRunner._on_workspace_finished({}, ActivityRunner.workspace)
	await suite.frames(2)
	suite.check(_get_item("i1").state == "done" and units == ["u1"] and int(LearningRecord.of(LESSON).alone) == 1 and LearningRecord.of(LESSON).level == "older", "done at the level the parent chose, and its unit with it, once")
	main.reread_invitation()
	await suite.frames(2)
	suite.check(main.find_child("Planned", true, false) == null, "the letter doesn't ask again")
	for again in main.find_children("*", "InvitationCard", true, false):
		again.close()
	# A grown-up looks at a letter with a lesson in it.
	var before := WorldState.to_save()
	var look := InvitationCard.new()
	main.add_child(look)
	look.show_preview(today, {"lesson": "home_eggs"})
	await suite.frames(2)
	var shown := look.find_child("OpenPlanned", true, false) as Button
	suite.check(shown != null and look.find_child("Planned", true, false).find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains(TranslationServer.translate(Content.get_activity("home_eggs").title))), "a preview shows the letter as it will be")
	shown.pressed.emit()
	await suite.frames(2)
	suite.check(is_instance_valid(look) and not ActivityRunner.is_running() and WorldState.to_save() == before, "and does nothing")
	look.close()
	# Words of the parent's own have nothing to open.
	_put([_item("i2", "", "2026-12-28", {"words": "Come find me, we're baking bread!"})])
	WorldState.clear_fact(LearningPlan.OFFER)
	main.open_invitation(today)
	await suite.frames(2)
	var own: Node = main.find_child("Planned", true, false)
	suite.check(own != null and own.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Come find me, we're baking bread!") and main.find_child("OpenPlanned", true, false) == null, "a family's own invitation is in the letter, word for word")
	for again in main.find_children("*", "InvitationCard", true, false):
		again.close()
	# Planned later in the day: a small heart in the corner, and a note.
	var hud: Hud = main.find_children("*", "Hud", true, false)[0]
	suite.check(GameState.is_exploring() and not hud._note.visible, "what the letter has said needs no note")
	_put([_item("i4", "home_pour_water", "2026-12-28", {"order": -1, "words": "Shall we pour the water?"}), _item("i2", "", "2026-12-28", {"words": "Come find me, we're baking bread!"})])
	await suite.frames(2)
	suite.check(hud._note.visible and hud._note.is_visible_in_tree() and hud._note.size.y >= 55.0, "a grown-up has planned something since: a heart in the corner")
	suite.check(hud.get_global_rect().encloses(hud._note.get_global_rect()) and hud._note.size.x >= (hud._note.get_child(0) as Control).get_combined_minimum_size().x, "whole, and not over the edge")
	suite.check(hud._invite.visible and hud._note.get_global_rect().position.y >= hud._invite.get_global_rect().end.y, "below the day's own note, which stays as it is")
	Invitations.pending_id = today
	hud.refresh()
	suite.check(not hud._note.visible, "while a letter waits, the letter brings it")
	Invitations.pending_id = ""
	hud.refresh()
	hud._note.pressed.emit()
	await suite.frames(2)
	var note: Node = main.find_child("Planned", true, false)
	suite.check(note != null and note.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Shall we pour the water?"), "a tap opens the note, with the parent's words")
	suite.eq((note.get_parent().find_child("Play", true, false) as Button).text, "Later", "the dismissal cannot be mistaken for play")
	(main.find_child("OpenPlanned", true, false) as Button).pressed.emit()
	await suite.frames(3)
	suite.check(ActivityRunner.practising and ActivityRunner.current.id == "home_pour_water", "and the lesson from there")
	suite.check(ActivityRunner.workspace.step_index == 0 and not ActivityRunner.workspace.step.is_done, "Start on the note goes straight to pouring")
	ActivityRunner._on_workspace_finished({}, ActivityRunner.workspace)
	await suite.frames(2)
	suite.check(_get_item("i4").state == "done" and GameState.is_exploring() and not hud._note.visible, "done, and the corner is as it was")
	# On another page, with the child beside the parent.
	suite.check(ActivityRunner.practised("home_eggs", true, "older") and LearningRecord.of("home_eggs").times == 1 and LearningRecord.of("home_eggs").alone == 0, "a lesson done together elsewhere is remembered the same way")
	suite.eq(Observations.entries().back()["data"], {"level": "older", "practice": true}, "and noted as practice, at its level")
	# The village job of the same day fulfils a plan just as well.
	_put([_item("i3", LESSON)])
	if ActivityRunner.can_start(LESSON):
		ActivityRunner.start(LESSON)
		ActivityRunner._on_workspace_finished({}, ActivityRunner.workspace)
		await suite.frames(2)
		suite.check(_get_item("i3").state == "done" and village.count(LESSON) == 2 and LearningRecord.of(LESSON).times == 2, "done in the village is done")
	# The actual Done button used to remove its own receiver mid-touch and
	# show two closing pages about a week the child had never played.
	_put([_item("i4", "city_share_bread")])
	suite.check(ActivityRunner.practise("city_share_bread", "younger"), "a planned bread lesson can start on any day")
	var bread := ActivityRunner.workspace
	await suite.frames(3)
	var board := bread.current_step()
	var done := bread._prompt_buttons.get_child(-1) as Button
	done.pressed.emit()
	suite.check(not board.is_done and done.is_visible_in_tree() and _get_item("i4").state == "planned", "pressing Done early lets the child keep sharing")
	for i in board.pieces.size():
		suite._drop(board.pieces[i], board.plates[i % board.plates.size()].center())
	suite.check(not board.is_done and _get_item("i4").state == "planned", "the child chooses when to check a fair share")
	done.pressed.emit()
	suite.check(done.is_inside_tree() and done.is_queued_for_deletion() and not done.visible, "a spent button stays attached through its touch")
	suite.check(board.is_done and not bread.press_primary() and _get_item("i4").state == "done", "the last action commits the plan without another tap")
	await suite.wait(1.7)
	suite.check(not ActivityRunner.is_running() and GameState.is_exploring(), "practice returns without an out-of-season closing conversation")
	suite.check(not WorldState.has_fact("season2.city_share_bread_day") and LearningRecord.of("city_share_bread").times == 1, "one lesson without an early Bellhaven visit")
	for seal in main.find_children("*", "DoneSeal", true, false):
		seal.queue_free()
	ActivityRunner.activity_committed.disconnect(heard)
	ActivityRunner.activity_finished.disconnect(heard)
	ActivityRunner.unit_finished.disconnect(rang)
	Settings.set_value("work_level", level)
	LearningPlan.date_override = ""
	await suite.frames(2)
