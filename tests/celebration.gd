extends RefCounted
## Finishing a piece of work: the card names what the child did, shows the
## next job, leaves a stamp in the journal, never asks for a press, and keeps
## still with "Less motion". Runs on a throwaway garden (the suite's own save).


static func run(suite: Node) -> void:
	_words(suite)
	await _finishing(suite)
	await _card(suite)
	await _journal(suite)
	_sound_and_content(suite)
	suite.eq(GameState.mode(), GameState.Mode.TITLE, "the finishing checks leave the game as they found it")


static func _words(suite: Node) -> void:
	suite.eq(DoneSeal.first_sentence("I helped Mr. Tobias fill the baskets. Then I rested."), "I helped Mr. Tobias fill the baskets.", "a title's full stop does not end the sentence")
	suite.eq(DoneSeal.to_you("I wrote a letter to tell Miss Miriam I was coming home"), "You wrote a letter to tell Miss Miriam you were coming home", "the journal's voice is said back to the child")
	suite.eq(DoneSeal.to_you("Brother Elias showed me my map, and I’m glad"), "Brother Elias showed you your map, and you’re glad", "me, my and I'm turn too")
	suite.eq(DoneSeal.to_you("Mighty Imogen"), "Mighty Imogen", "words that only start with I are left alone")
	var beans := Content.get_activity("garden_bean_row")
	suite.eq(DoneSeal.achievement_for(beans), "Your beans are planted! Miss Miriam's row is ready to grow.", "the bean row names what was done")
	var bees := Content.get_activity("abbey_bee_house")
	suite.eq(DoneSeal.achievement_for(bees), "You built a house for wild bees at the monastery with Mr. Amos!", "work without its own line is told from its journal line")
	# The apple cake day uses a different board: its own words, not the eggs'.
	var eggs := Content.get_activity("home_eggs")
	var cake: ActivityDefinition = null
	for choice: Dictionary in eggs.variations:
		if choice.has("journal_line"):
			cake = eggs.with_variation(choice)
			break
	suite.check(cake != null and DoneSeal.achievement_for(cake) != DoneSeal.achievement_for(eggs), "a date's own board is named for its own work")
	suite.eq(eggs.at_level("older").achievement, eggs.achievement, "older children keep the same named work")
	for def: ActivityDefinition in Content.activities.values():
		var line := DoneSeal.achievement_for(def)
		if def.ends_quietly():
			continue
		if line.is_empty() or line.contains(" I ") or line.begins_with("I ") or line.contains(" my "):
			suite.check(false, "%s is named to the child: %s" % [def.id, line])
	suite.check(true, "every piece of work is named in the child's own terms")


static func _finishing(suite: Node) -> void:
	suite.eq(TodaysWork.next_in(TodaysWork.today()), {}, "before the letter is read there is no next job to show")
	Invitations.open("inv_day_001")
	var first := TodaysWork.next_in(TodaysWork.today())
	suite.check(not first.is_empty(), "the HUD holds the current job")
	suite.eq(DoneSeal.stamp_icon(Content.get_activity("home_set_table")), "table", "a job's stamp uses the letter's own picture, even when the job waits for a fact")
	suite.check(ActivityRunner.start("garden_bean_row"), "the bean row starts")
	await suite.frames(2)
	ActivityRunner.workspace.finished.emit({"space_holes": {"count": 4, "positions": [0.2, 0.4, 0.6, 0.8]}, "sow": {"per_slot": 3}})
	await suite.frames(2)
	suite.check(not ActivityRunner.is_running() and ActivityRunner.last_completed != null and ActivityRunner.last_completed.id == "garden_bean_row", "the runner remembers the work just finished")
	var entry := Journal.find_entry("work", "garden_bean_row", Days.current_day)
	var details: Variant = entry.get("details")
	suite.check(details is Dictionary and details.get("stamp") == "seedling" and details.get("new") == true, "the work leaves a new seedling stamp on today's page")
	var next := TodaysWork.next_in(TodaysWork.today())
	suite.check(next.text == "Set the table" and next.where == "at home", "the next job and its location stay on the HUD")
	suite.eq(next.get("icon"), "table", "with the job's picture")


static func _card(suite: Node) -> void:
	# Leave the setting as later tests expect it.
	var motion_was: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", true)
	var stage := Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	suite.add_child(stage)
	# Less motion (the suite's setting): a still card, no petals, no bounce.
	var old_name: Variant = WorldState.get_fact("player.name", null)
	WorldState.set_fact("player.name", "Anna")
	var seal := DoneSeal.show_for(stage, TranslationServer.translate("Planting the Bean Row"))
	await suite.frames(3)
	suite.eq(seal.achievement, "Your beans are planted! Miss Miriam's row is ready to grow.", "the card says what the child did")
	suite.check(seal.is_in_group("celebration"), "the HUD can tell a card is showing")
	suite.eq(seal.spoken(), "Your beans are planted! Miss Miriam's row is ready to grow.", "read aloud names just the work without the nickname")
	suite.eq(seal.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the card never catches a tap meant for the world")
	suite.eq(seal.find_children("*", "CPUParticles2D", true, false).size(), 0, "with Less motion there are no petals")
	suite.eq(seal.find_children("*", "Button", true, false).size(), 0, "there is nothing to press")
	var labels := seal.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	suite.check(labels == ["You did it, Anna!", seal.achievement], "the child's greeting and work have the moment to themselves")
	suite.check(seal._sticker.fresh and seal._sticker.kind == "seedling", "a golden ribbon matches the journal stamp")
	if old_name == null:
		WorldState.clear_fact("player.name")
	else:
		WorldState.set_fact("player.name", old_name)
	var card := seal.get_child(0) as Control
	var screen := stage.get_viewport_rect()
	suite.check(screen.encloses(card.get_global_rect()), "the card fits on the screen")
	# Any tap starts the fade; the press itself is not used up.
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	seal._t = 0.5
	seal._input(tap)
	suite.check(seal.is_leaving(), "any tap lets the card go")
	await suite.wait(DoneSeal.FADE_OUT + 0.15)
	suite.check(not is_instance_valid(seal), "and it is gone in a moment")
	# It also goes by itself.
	var quiet := DoneSeal.show_for(stage, "Planting the Bean Row")
	await suite.frames(2)
	quiet._t = DoneSeal.SHOW_SECONDS
	await suite.wait(DoneSeal.FADE_OUT + 0.2)
	suite.check(not is_instance_valid(quiet), "with no tap the card fades by itself")
	# A key or a controller button does the same.
	for event: InputEvent in [_key(), _pad()]:
		var c := DoneSeal.show_for(stage, "Planting the Bean Row")
		await suite.frames(1)
		c._t = 0.5
		c._input(event)
		suite.check(c.is_leaving(), "a %s lets the card go" % event.get_class())
		c.queue_free()
	# With motion: petals puff out around the stamp.
	Settings.set_value("reduced_motion", false)
	var lively := DoneSeal.show_for(stage, "Planting the Bean Row")
	await suite.frames(3)
	suite.check(lively.find_children("*", "CPUParticles2D", true, false).size() > 0, "with motion, petals greet the finished work")
	Settings.set_value("reduced_motion", true)
	lively.queue_free()
	# The finishing card waits while a menu or a new conversation takes the screen.
	var shy := DoneSeal.show_for(stage, "Planting the Bean Row")
	await suite.frames(1)
	shy._t = 0.6
	GameState.push_mode(GameState.Mode.MENU)
	await suite.frames(2)
	suite.check(shy.is_leaving() or not is_instance_valid(shy), "a menu opening sends the card away")
	GameState.pop_mode(GameState.Mode.MENU)
	Settings.set_value("reduced_motion", motion_was)
	stage.queue_free()
	await suite.frames(2)


static func _key() -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = KEY_SPACE
	k.pressed = true
	return k


static func _pad() -> InputEventJoypadButton:
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_A
	b.pressed = true
	return b


static func _journal(suite: Node) -> void:
	var panel := JournalPanel.new()
	suite.add_child(panel)
	panel.show_journal()
	await suite.frames(3)
	var stickers := panel.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is DoneSeal.Sticker)
	suite.eq(stickers.size(), 1, "today's page shows one stamp for the bean row")
	suite.check(stickers.size() == 1 and stickers[0].fresh and stickers[0].kind == "seedling", "a stamp new since the journal was last opened is golden")
	suite.check(panel._spoken_page().contains("A stamp for the work I finished."), "reading the page aloud mentions the stamp")
	panel.close()
	await suite.frames(2)
	var again := JournalPanel.new()
	suite.add_child(again)
	again.show_journal()
	await suite.frames(3)
	var later := again.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is DoneSeal.Sticker)
	suite.check(later.size() == 1 and not later[0].fresh, "next time it is simply part of the page")
	again.close()
	await suite.frames(2)
	# The stamp is kept with the garden.
	var saved := Journal.to_save()
	Journal.from_save(saved)
	var kept: Variant = Journal.find_entry("work", "garden_bean_row").get("details")
	suite.check(kept is Dictionary and kept.get("stamp") == "seedling", "the stamp is saved with the journal")


static func _sound_and_content(suite: Node) -> void:
	var sound: AudioStreamWAV = AudioService._synthesize("celebrate")
	var data := sound.data
	var peak := 0
	for i in range(0, data.size() - 1, 2):
		peak = maxi(peak, absi(data.decode_s16(i)))
	suite.check(sound.get_length() > 0.6 and sound.get_length() < 2.0, "the finishing chime is short")
	suite.check(peak > 2000 and peak < 30000, "and soft, never clipping (peak %d)" % peak)
	var wordy := ActivityDefinition.from_dict({"id": "wordy", "achievement": "x".repeat(140), "steps": []})
	var v := ContentValidator.new()
	v._check_activity(wordy, [])
	suite.check("\n".join(v.errors).contains("achievement is longer"), "the validator keeps achievement lines short")
