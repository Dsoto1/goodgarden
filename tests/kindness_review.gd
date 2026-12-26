extends RefCounted
## Exercise the same morning index on rest and Continue, including a card
## handed to Mrs. Ruth a day after the child made it.

const Words := preload("res://scripts/world/kindness_words.gd")
const MIRIAM := "Miss Miriam"
const TOBIAS := "Mr. Tobias"
const RUTH := "Mrs. Ruth"
const HEARD := "friendship.heard.miss_miriam"


static func run(suite: Node, main: Main) -> void:
	var friends := main.world.friendships
	var path := SaveService.path
	var before := SaveService.snapshot()
	var start := main.world.player.global_transform
	SaveService.path += ".kindness"
	Journal.reset()
	for key: String in [HEARD, "npc.ruth.card_day", "friendship.heard.mrs_ruth", "friendship.heard.mr_tobias", Gifts.FACT]:
		WorldState.clear_fact(key)
	suite.check(Words.AGAIN.has_all(Gifts.THANKS.keys()), "every flower recipient has a second recollection")
	var valid := true
	for ref: String in Words.WORK:
		if not Gifts.THANKS.has(Words.WORK[ref][0]) or (not ref.begins_with("errand_") and not Content.get_activity(ref)):
			valid = false
	suite.check(valid, "memories match the recipients and real activities")

	Days.start_day(260)
	Journal.add("work", "A card.", "thank_you_card")
	WorldState.set_fact("npc.ruth.card", "made")
	Days.end_day()
	suite.eq(friends._topic(RUTH), "", "a card still in the child's pocket is a surprise")
	Dialogue.start("ruth")
	Dialogue.advance()
	Dialogue.end()
	suite.eq(WorldState.get_fact("npc.ruth.card_day"), 261, "Ruth remembers when she actually received her card")
	Journal.add("work", "Beans.", "garden_bean_row")
	Journal.add("work", "Bread.", "bakery_baskets")
	suite.eq(friends._topic(MIRIAM), "", "no reply before morning")
	Days.end_day()
	suite.eq(friends._topic(RUTH), "npc.ruth.card_day", "a first morning with the card by Ruth's window")
	suite.eq(friends._topic(TOBIAS), "bakery_baskets", "the baker remembers the baskets")
	suite.eq(friends._topic(MIRIAM), "garden_bean_row", "only Miriam remembers the shared planting")
	var miriam := main.world.npcs.miriam as NPC
	Interaction.clear_focus()
	main.world.player.teleport(miriam.global_position + Vector3(0, 0, -0.85), PI)
	main.world.rig.snap()
	main.hud._bubbles._process(15.0)
	main.hud._caption.hide()
	await suite.wait(1.2)
	suite.check(Interaction.focused == miriam.talk and GameState.is_exploring() and main.hud.caption_text().contains("green hook"), "Miriam notices a sprout without taking over the controls")
	suite.check(SaveService.save_game(), "the quiet greeting is saved")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveService.path))
	WorldState.clear_fact(HEARD)
	WorldState.set_fact(HEARD, data.world.get(HEARD))
	Journal.from_save(data.journal)
	friends._morning(Days.current_day)
	suite.check(friends._topic(MIRIAM).is_empty() and not friends._topic(TOBIAS).is_empty(), "reloading a morning keeps the greeting heard for only that friend")
	Interaction.clear_focus()
	WorldState.set_fact("kindness.figs_day", 262)
	WorldState.set_fact("home.guest_day", 262)
	Days.end_day()
	suite.eq(friends._topic(MIRIAM), "kindness.figs_day", "the gardener notices the visiting fig bird")
	suite.eq(friends._topic(HomeSurprises.guest_name(262)), "supper", "only the supper guest remembers the place at the table")
	WorldState.set_fact("kindness.cutting_day", 263)
	Days.end_day()
	suite.eq(friends._topic(MIRIAM), "kindness.cutting_day", "a shared stem is remembered the day the leaf appears")
	WorldState.set_fact("village.loaf_helper_day", 264)
	Days.end_day()
	suite.eq(friends._topic(MIRIAM), "village.loaf_helper_day", "Miriam remembers bread the child helped deliver")
	WorldState.clear_fact(HEARD)
	WorldState.set_fact(HEARD, true)
	Journal.add("work", "Another flower.", Gifts.journal_key(MIRIAM) + "_265")
	Days.end_day()
	suite.eq(friends._topic(MIRIAM), "again", "an old garden with an earlier flower reply can receive another")
	# (Something of his own that this garden's flour gave him to say is new,
	# and said once: see tests/village_soul.gd.)
	var baker := friends._topic(TOBIAS)
	suite.check(baker.is_empty() or baker.begins_with("story."), "the baker does not repeat a stale story (got %s)" % baker)

	for key: String in WorldState.to_save():
		if not before.world.has(key):
			WorldState.clear_fact(key)
	for key: String in before.world:
		if key == HEARD:
			WorldState.clear_fact(key)
		WorldState.set_fact(key, before.world[key])
	Journal.from_save(before.journal)
	Days.start_day(before.days.current_day)
	Invitations.from_save(before.invitations)
	main.world.player.teleport(start.origin, start.basis.get_euler().y)
	main.hud._bubbles._process(15.0)
	SaveService.delete_save()
	await suite.frames()
	SaveService.path = path
