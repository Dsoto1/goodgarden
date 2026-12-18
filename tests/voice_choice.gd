extends RefCounted
## The opt-in lives with the device's other comfort settings. No TTS service
## or real preference file is needed to check the quiet path.


static func run(suite: Node) -> void:
	var preferences := preload("res://autoload/settings.gd").new()
	preferences.persist = false
	suite.check(not preferences.get_value("read_aloud"), "new installations start with captions only")
	preferences.apply_stored({"read_aloud": true, "text_scale": 1.4, "volume_music": 0.5})
	suite.check(not preferences.get_value("read_aloud") and preferences.get_value("text_scale") == 1.4 and preferences.get_value("volume_music") == 0.5, "older defaults leave the voice off and keep other comfort choices")
	preferences.apply_stored(JSON.parse_string(JSON.stringify({"format": Settings.FORMAT, "read_aloud": true})))
	suite.check(preferences.get_value("read_aloud"), "a deliberate opt-in survives a restart")
	preferences.free()

	var original := {}
	for key: String in ["read_aloud", "volume_voice", "volume_master"]:
		original[key] = Settings.get_value(key)
	Settings.set_value("read_aloud", false)
	Settings.set_value("volume_voice", 1.0)
	Settings.set_value("volume_master", 0.8)
	suite.eq(AudioServer.get_bus_name(0), "Master", "the speakers stay at the head of the mix")
	for channel: String in ["Ambience", "Effects", "Music"]:
		var idx := AudioServer.get_bus_index(channel)
		suite.check(idx > 0 and AudioServer.get_bus_send(idx) == "Master" and not AudioServer.is_bus_mute(idx), channel + " still feeds the speakers with narration off")
		if idx > 0:
			suite.check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(idx)), Settings.get_value("volume_" + channel.to_lower())), channel + " keeps its own volume")
	var hear := UiStyle.read_button("Hear it")
	var button := UiStyle.button("Keep going")
	suite.add_child(button)
	suite.add_child(hear)
	await suite.frames()
	var helper: SpokenButton = button.get_children(true).filter(func(n: Node) -> bool: return n is SpokenButton)[0]
	button.button_down.emit()
	suite.check(helper._held_since == -1 and not hear.visible, "quiet play leaves a hold alone and hides listening controls")
	button.button_up.emit()
	var warning := AudioService._told_no_voice
	suite.check(not AudioService.narrate("Welcome!") and not AudioService.narrate("A hint", true) and AudioService._told_no_voice == warning, "neither automatic nor requested speech bypasses the preference")
	Settings.set_value("read_aloud", true)
	suite.check(hear.visible and AudioService.reading_enabled(), "listening controls follow a change from Settings")
	Settings.set_value("volume_voice", 0.0)
	suite.check(not hear.visible and not AudioService.narrate("A hint", true), "zero voice volume keeps the system reader silent")
	Settings.set_value("read_aloud", false)
	Settings.set_value("volume_voice", 1.0)
	button.queue_free()
	hear.queue_free()

	for id: String in ["home_animal_signs", "market_labels"]:
		var workspace := ActivityWorkspace.new()
		suite.add_child(workspace)
		var activity := Content.get_activity(id)
		workspace.run(activity)
		for line in activity.intro:
			workspace.press_primary()
		var board := workspace.current_step()
		var picture: Control = board._picture if id == "home_animal_signs" else board._pictures[0]
		var word: String = board.current_word() if id == "home_animal_signs" else board.items[0]
		suite.check(workspace.prompt_text().contains("Tap the picture") or workspace.prompt_text().contains("Tap a picture"), id + " offers a visual clue")
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = true
		picture.gui_input.emit(tap)
		suite.eq(workspace.prompt_text(), word, id + " shows the name on request")
		board.show_hint()
		suite.check(workspace.prompt_text().contains(word) and not workspace.prompt_text().contains("Listen"), id + " offers the next letter without needing a voice")
		workspace.queue_free()
		await suite.frames()
	for key: String in original:
		Settings.set_value(key, original[key])
