extends RefCounted

const Mail := preload("res://scripts/family_letters.gd")


static func run(suite: Node) -> void:
	var original := SaveService.path
	assert(SaveService.active_slot() == 0)
	var active := Settings.garden_active
	Settings.garden_active = true
	SaveService.path = original + ".fern"
	Days.start_day(1)
	WorldState.set_fact("player.name", "Fern")
	Settings.set_value("work_level", "older")
	suite.check(not Mail.write("   ") and not Mail.write("x".repeat(141)), "reject blank or overlong notes")
	suite.check(Mail.write("First draft") and Mail.write("Spare"), "queue family notes")
	Mail.remove(1)
	suite.check(Mail.write("  Find <3 leaves & tell me.  ", 0) and Mail.write("Second"), "edit queued note")
	suite.check(Mail.next_day(0) == 1 and SaveService.save_game(), "first unread day and save")
	SaveService.path = original + ".robin"
	SaveService.new_game()
	Days.start_day(1)
	suite.check(Mail.pending().is_empty() and Settings.get_value("work_level") == "younger", "sibling starts fresh")
	WorldState.set_fact("player.name", "Robin")
	for i in Mail.LIMIT:
		suite.check(Mail.write("Robin %d" % i), "fill queue")
	suite.check(not Mail.write("Too many") and SaveService.save_game(), "queue is bounded")
	SaveService.path = original + ".fern"
	suite.check(SaveService.load_game() and Settings.get_value("work_level") == "older", "first child's settings return")
	Settings.set_value("work_level", "oldest")
	suite.check(SaveService.save_game(), "the third level saves")
	SaveService.path = original + ".robin"
	suite.check(SaveService.load_game() and LearningRecord.level_for() == "younger", "one child's third level leaves the other alone")
	SaveService.path = original + ".fern"
	suite.check(SaveService.load_game() and LearningRecord.level_for() == "oldest", "and is still there afterwards")
	Settings.set_value("work_level", "a level from another version")
	suite.check(LearningRecord.level_for() == "younger", "a level the game doesn't know is the first")
	Settings.set_value("work_level", "older")
	var id := Invitations.pending_id
	Invitations.open(id)
	Invitations.open(id)
	var entry := Journal.find_entry("family", id)
	suite.check(entry.get("text") == "Find <3 leaves & tell me." and Mail.pending().size() == 1, "one literal note per open")
	suite.check(Journal.has_entry("invitation", id) and Invitations.latest_read() == id, "story invitation retained")
	if not entry.is_empty():
		var card := Mail.keepsake(entry)
		var toggle := card.find_children("*", "CheckButton", true, false)[0] as CheckButton
		toggle.button_pressed = true
		card.free()
		suite.check(SaveService.save_game() and SaveService.load_game() and Journal.find_entry("family", id).tried, "child's optional response persists")
	Days.start_day(6)
	suite.check(not Invitations.has_unread() and Mail.next_day(0) == 8, "skip free weekend")
	Days.start_day(7)
	Invitations.open(Invitations.pending_id)
	suite.check(Mail.pending().size() == 1, "Sunday chapel letter stays free of assignments")
	Days.start_day(8)
	Invitations.open(Invitations.pending_id)
	suite.check(Mail.pending().is_empty() and Journal.entries().back().text == "Second", "skipped days preserve notes")
	SaveService.delete_save()
	SaveService.path = original + ".robin"
	suite.check(SaveService.load_game() and Mail.pending().size() == 5 and Journal.entries().is_empty(), "other garden intact after reset")
	SaveService.delete_save()
	SaveService.path = original
	Settings.garden_active = active
