extends RefCounted
## Exercise the actual presentation and library controls, with type enlarged.
## The child can leave a passage exactly where they opened it.

const Leaf := preload("res://scripts/ui/scripture_leaf.gd")
const Cover := preload("res://scripts/activity/story_cover.gd")


static func run(suite: Node) -> void:
	var root := suite.get_tree().root
	var theme := root.theme
	var scale_before: float = Settings.get_value("text_scale")
	var voice_before: bool = Settings.get_value("read_aloud")
	Settings.set_value("text_scale", UiStyle.MAX_TEXT)
	Settings.set_value("read_aloud", false)
	root.theme = UiStyle.build_theme(UiStyle.text_scale())
	var validator := ContentValidator.new()
	var bible := Content.get_world("scripture")
	suite.check(bible.translation == "Christian Standard Bible (CSB)" and bible.license.contains("Holman Bible Publishers"), "CSB quotations carry the publisher credit")
	suite.check(bible.verses["Mark 4:39"].contains("Silence! Be still!") and bible.verses["Psalm 23:2"].contains("quiet waters"), "the story and library use CSB wording")
	validator._check_excerpt({"text": "Silence! Be still!", "reference": "Mark 4:41"}, "Silence! Be still!", "wrong verse")
	validator._check_excerpt({"text": "Silence! Be still!", "reference": "Mark 4:39"}, "Silence, be still!", "changed punctuation")
	suite.eq(validator.errors.size(), 2, "reject a misplaced quote and a paraphrase labelled as a quotation")

	for item: Dictionary in Content.get_world("atrium_shelf").items:
		var id := str(item.activity)
		var ws := ActivityWorkspace.new()
		suite.add_child(ws)
		ws.run(Content.get_activity(id))
		await suite.frames(3)
		suite.check(ws._cover is Cover and Cover.COVERS.has(id), id + " has an illuminated opening")
		ws.press_primary()
		var story := ws.current_step()
		var matches := true
		var fits := true
		var quotes := 0
		for segment: Dictionary in story.config.segments:
			await suite.frames(3)
			var excerpt: Dictionary = segment.get("scripture", {})
			var text := ws._prompt as RichTextLabel
			matches = matches and text.get_parsed_text() == segment.text and ws._verse.visible == not excerpt.is_empty()
			fits = fits and ws._leave_button.get_global_rect().end.x <= ws.size.x and ws.board_scale() >= 0.45
			if not excerpt.is_empty():
				quotes += 1
				matches = matches and ws._verse.text == excerpt.reference
				var reading := Leaf.reading_for(excerpt)
				matches = matches and reading.words.contains(excerpt.text)
			if id == "nativity":
				suite.check(ws._paintings.visible and ws._paintings.scene == segment.picture and not story.visible, "a painting accompanies " + segment.picture)
				if story._segment == 8:
					story._process(4.0)
					suite.check(story._sound.stream is AudioStreamOggVorbis, "the heavenly host has a pre-recorded response")
					ws._switch.pressed.emit()
					suite.check(story.visible and not ws._paintings.visible, "figures tell the same moment without restarting")
					ws._switch.pressed.emit()
					story._back()
					suite.check(ws._paintings.scene == story.config.segments[7].picture, "Back restores the preceding painting")
					ws.press_primary()
			if id == "noah" and story._segment == 8:
				suite.check(story.figures.dove.data.leaf, "the returning dove carries a leaf")
				story._back()
				suite.check(not story.figures.dove.data.leaf, "the first flight has no leaf")
				ws.press_primary()
			if id == "noah" and story._segment == 7:
				ws._verse.pressed.emit()
				await suite.frames(5)
				var page := ws.get_node("ScripturePage") as ModalPanel
				var scroll := page.content.get_node_or_null("FitScroll") as ScrollContainer
				if scroll:
					var down := InputEventAction.new()
					down.action = "ui_down"
					down.pressed = true
					ws.get_viewport().push_input(down)
				suite.check(not scroll or scroll.scroll_vertical > 0, "even the longest passage can be read using the keyboard")
				page.close()
				await suite.frames()
			if id == "calming_storm" and ws._verse.text == "Mark 4:39":
				await _storm(suite, ws)
			ws.press_primary()
		suite.check(matches and quotes > 0, id + " preserves the story and offers only the corresponding passages")
		suite.check(fits, id + " keeps the board and shelf in reach at maximum type")
		suite.check(not ws._verse.visible, id + " keeps the child's wondering separate from the reading")
		if id == "nativity":
			suite.check(not ws._switch.visible and story.visible, "the figures come back for wondering and retelling")
		if id == "calming_storm":
			story._back()
			suite.eq(ws._verse.text, "Mark 4:41", "Back from wondering returns to the final question")
			story._begin_retell()
			var boat: DragPiece = story.figures.boat
			boat.position = Vector2(115, 101)
			story._revisit(1)
			suite.check(ws._verse.text == "Mark 4:35" and boat.position == Vector2(115, 101), "retelling starts at part one without moving the child's boat")
		ws.queue_free()
		await suite.frames()
	await _library(suite)
	root.theme = theme
	Settings.set_value("text_scale", scale_before)
	Settings.set_value("read_aloud", voice_before)


static func _storm(suite: Node, ws: ActivityWorkspace) -> void:
	var story := ws.current_step()
	var boat: DragPiece = story.figures.boat
	suite.check(boat.illustrated_hit.is_valid() and story.figures.jesus.illustrated_hit.is_valid(), "the boat and its passengers share an illustration")
	boat.position = Vector2(137, 254)
	boat.set_lying(true)
	suite.check(not boat.illustrated_hit.is_valid(), "moving the boat returns the individual wooden pieces")
	var mode := GameState.mode()
	suite.check(story._water.playing and story._water.bus == "Ambience", "water plays on the child's ambience setting")
	var events := []
	ws.observed.connect(func(kind: String, _data: Dictionary) -> void: events.append(kind))
	ws.cursor.move_to(ws._verse.get_global_rect().get_center())
	ws.cursor.press()
	ws.cursor.release()
	await suite.frames(4)
	var page := ws.get_node_or_null("ScripturePage") as ModalPanel
	suite.check(page != null and not ws.press_primary(), "opening Mark pauses the presentation")
	if page:
		story._process(5.0)
		suite.eq(story._light, 1.0, "the storm waits while the child reads the passage")
		suite.check(story._water.stream_paused, "opening the Bible quiets the water")
		var text := page.find_children("*", "RichTextLabel", true, false).front() as RichTextLabel
		suite.eq(text.get_parsed_text(), Content.get_world("scripture").verses["Mark 4:39"], "Jesus' words appear in their whole verse")
		var back := ws.get_viewport().gui_get_focus_owner() as Button
		suite.check(page.is_ancestor_of(back), "a reader can close the Bible by keyboard")
		back.pressed.emit()
		await suite.frames()
		suite.check(ws._verse.has_focus() and GameState.mode() == mode, "focus and mode return to the same line")
	suite.check(events.is_empty() and ws._verse.text == "Mark 4:39", "reading is private and never advances the story")
	suite.check(not story._water.stream_paused, "the reader returns to the same soundscape")
	story._process(4.0)
	suite.check(story._light == 0.0 and ws._verse.text == "Mark 4:39", "the sea settles on the command without advancing")
	suite.check(story.figures.waves.position == story.figures.waves.home and boat.position == Vector2(137, 254), "only the storm piece goes home")
	ws.press_primary()
	suite.eq(story._light, 0.0, "the water settles after the command")
	boat.position = Vector2(15, 40)
	boat.set_lying(false)
	story._back()
	suite.check(boat.position == Vector2(137, 254) and boat.lying and story._light == 1.0, "Back restores the child's placement and the storm")
	suite.check(story.figures.waves.position != story.figures.waves.home, "the wave is back for another telling")


static func _library(suite: Node) -> void:
	var shelf := BookPanel.new()
	suite.add_child(shelf)
	shelf.show_shelf()
	for book: Dictionary in shelf._books:
		shelf.open_book(book)
		for index: String in book.get("scripture", {}):
			shelf.turn(int(index) - shelf.page())
			await suite.frames(3)
			var excerpt: Dictionary = book.scripture[index]
			var button: Button
			for b: Button in shelf.find_children("*", "Button", true, false):
				if b.text == excerpt.reference:
					button = b
			suite.check(button != null, "a reader can find " + str(excerpt.reference))
			if button:
				button.pressed.emit()
				await suite.frames(3)
				var page := shelf.get_node("ScripturePage") as ModalPanel
				page.close()
				await suite.frames()
				suite.check(button.has_focus() and shelf.page() == int(index), "the same book stays open at " + str(excerpt.reference))
	shelf.close()
	await suite.frames()
