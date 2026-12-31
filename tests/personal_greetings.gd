extends RefCounted
## Names belong on the child's screen, never in narration or family reports.

const Words := preload("res://scripts/ui/greeting_words.gd")
const CHILD := "Léa-Rose"


static func run(suite: Node) -> void:
	var root := Control.new()
	suite.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := DialogueBox.new()
	root.add_child(box)
	var story := preload("res://scripts/ui/storybook.gd")
	var seen := []
	for id: String in Content.dialogue:
		var portrait := story.portrait(Content.dialogue[id].speaker)
		var key: Rect2 = portrait.region if portrait is AtlasTexture else Rect2()
		suite.check(portrait != null and key not in seen, "distinct illustrated portrait for " + id)
		seen.append(key)
	suite.check(story.portrait("narrator") == null, "narration never borrows a face")
	var original: String = Content.get_invitation("inv_day_001").body
	suite.eq(Words.opening(original), original, "a letter needs no nickname")
	WorldState.set_fact("player.name", CHILD)
	var bad_letters: Array[String] = []
	for letter: Dictionary in Content.invitations.values():
		var body: String = letter.body
		var named := Words.opening(body)
		var greeting := named.get_slice("\n", 0)
		var unchanged := named.trim_prefix(greeting) == body.trim_prefix(body.get_slice("\n", 0))
		if greeting.count(CHILD) != 1 or not greeting.left(-1).ends_with(CHILD) or not unchanged:
			bad_letters.append(letter.id)
	suite.check(bad_letters.is_empty(), "only the salutation changes in every letter: %s" % str(bad_letters))
	Dialogue.start("miriam")
	suite.check(box._text.text.begins_with("Oh! Good morning, " + CHILD + "!"), "Miriam greets an early visitor before the letter is read")
	var narration := Dialogue._line_for({"speaker": "narrator", "text": "Good morning!"})
	suite.check(not narration.greeting, "the narrator never addresses the child by nickname")
	Dialogue.end()
	var card := InvitationCard.new()
	root.add_child(card)
	card.show_invitation("inv_day_001")
	var label := card.content.get_child(0) as Label
	suite.check(label.text.begins_with("Good morning, " + CHILD + "!"), "Miriam addresses her first letter to the child")
	suite.eq(Journal.entries().back().text, original, "the saved letter keeps the author's words")
	card.close()
	Dialogue.start("miriam")
	suite.check(box._text.text.begins_with("Good morning, " + CHILD + "!"), "Miriam greets the child by name")
	suite.check(box._spoken_line().begins_with(Dialogue.current_line().text) and not box._spoken_line().contains(CHILD), "automatic speech and Hear it use the original line")
	suite.check(box._spoken_line().contains("Not yet") and Dialogue.current_line().choices.size() == 2, "the greeting already includes the invitation and both choices")
	Dialogue.choose(1)
	suite.check(Dialogue.is_active() and not ActivityRunner.is_running(), "Later keeps the neighbour's gentle reply and starts no job")
	Dialogue.advance()
	Dialogue.start("miriam")
	suite.eq(box._text.text, Dialogue.current_line().text, "a second conversation the same day skips the named greeting")
	Dialogue.end()
	var hud := Hud.new()
	root.add_child(hud)
	var friend := Interactable.new()
	friend.gift_name = "Miss Miriam"
	root.add_child(friend)
	Gifts.pick(suite.get_tree())
	Gifts.give(friend)
	suite.check(hud.caption_text().contains("Thank you, " + CHILD + "!"), "a flower earns a personal thank you")
	hud.show_neighbour("Miss Miriam", "I planted your flowers just inside the garden gate. Come and see!")
	suite.check(hud.caption_text().contains(CHILD + ", I planted"), "a friend remembers the gift")
	var journal := JournalPanel.new()
	root.add_child(journal)
	journal.show_journal()
	suite.check(journal._heading.text.contains(CHILD) and not journal._spoken_page().contains(CHILD), "only the visible journal page uses the nickname")
	var report := [Journal.to_save(), ParentPanel.week_stats(), ParentPanel.week_postcards(), ParentPanel.talk_questions()]
	suite.check(not JSON.stringify(report).contains(CHILD), "neither the stored journal nor the family summary contains the nickname")
	WorldState.clear_fact("player.name")
	journal._render()
	await suite.frames()
	suite.check(not journal._heading.text.contains(CHILD) and journal._page.get_child(1).text == original, "clearing the name restores the original journal and letters")
	journal.close()
	root.queue_free()
	await suite.frames()
