extends RefCounted
## A finished lesson says whether the voice read out words the child was asked
## to read: yes or no, and nothing where the board asks for no reading.


static func run(suite: Node) -> void:
	var level: String = Settings.get_value("work_level")
	var aloud: bool = Settings.get_value("read_aloud")
	var voice: String = AudioService._voice_id
	SaveService.new_game()
	Settings.garden_active = true
	ActivityRunner.host = null # an earlier test's garden may be gone

	# With a voice: a stand-in, so nothing is really spoken.
	Settings.set_value("read_aloud", true)
	AudioService._voice_id = "stand-in"
	suite.check(AudioService.can_narrate(), "there is a voice to listen for")
	suite.eq(await _done(suite, "market_list", "older"), {"level": "older", "practice": true, "heard": false}, "a list nobody read out, though the voice gave the instruction")
	suite.eq((await _done(suite, "market_list", "older", func(step: ActivityStep) -> void: step._read_line(0))).get("heard"), true, "a line of it was tapped")
	suite.eq((await _done(suite, "market_list", "older", func(step: ActivityStep) -> void: step._say_line("missing", "The note says {line}.", str(step.order[0].item), 0))).get("heard"), true, "the board read a line back")
	suite.check(not (await _done(suite, "market_list", "younger", func(step: ActivityStep) -> void: step._read_line(0))).has("heard"), "a list with pictures asks for no reading, so nothing is kept")
	suite.eq((await _done(suite, "cart_route", "older")).get("heard"), true, "the voice reads each direction by itself")
	suite.check(not (await _done(suite, "cart_route", "younger")).has("heard"), "directions with arrows keep nothing")
	suite.check(not (await _done(suite, "share_rolls", "older")).has("heard"), "nor does a sharing job")

	# Without one.
	Settings.set_value("read_aloud", false)
	suite.eq((await _done(suite, "cart_route", "older", func(step: ActivityStep) -> void: step._say_step(true))).get("heard"), false, "with the voice off the child read them")
	suite.check(ActivityRunner.practised("market_list", true, "older") and not Observations.entries().back()["data"].has("heard"), "a lesson done on another page doesn't say")
	Settings.set_value("read_aloud", true)

	# Word cards: hearing the picture's name isn't reading the card.
	var cards: ActivityStep = suite._make_step("label_pictures", {"id": "w", "items": ["bun", "jam", "egg"], "mode": "word"})
	var told := [0]
	cards.observed.connect(func(kind: String, _data: Dictionary) -> void: told[0] += int(kind == "words_heard"))
	suite.eq(cards.words_to_read().size(), 3, "three words to read")
	cards.was_spoken("Put each word under its picture. Bunting, jams and eggs.")
	suite.eq(told[0], 0, "a longer word isn't the word")
	var bun: DragPiece = cards.labels.filter(func(p: DragPiece) -> bool: return p.data["word"] == "bun")[0]
	suite._drop(bun, cards.places[0].center())
	suite.check(bun.placed_in != null and told[0] == 0, "the word said after it is laid gives nothing away")
	cards._say_label(cards.labels.filter(func(p: DragPiece) -> bool: return p.data["word"] == "jam")[0])
	suite.eq(told[0], 1, "sounding out a card does")
	cards.was_spoken("That card says egg. Which picture is that?")
	suite.eq(told[0], 2, "and so does saying what it says")
	cards.queue_free()
	var letters: ActivityStep = suite._make_step("label_pictures", {"id": "f", "items": ["bun", "jam"], "mode": "first_sound"})
	suite.check(letters.words_to_read().is_empty(), "first sounds are for listening")
	letters.queue_free()

	Settings.set_value("read_aloud", aloud)
	AudioService._voice_id = voice
	Settings.set_value("work_level", level)
	SaveService.new_game()


## The note a finished lesson leaves, after `during` on its reading board.
static func _done(suite: Node, id: String, level: String, during := Callable()) -> Dictionary:
	suite.check(ActivityRunner.practise(id, level), "%s opens" % id)
	var space := ActivityRunner.workspace
	for i in 40:
		if space.step != null and space.step.config.get("primitive") in ["fill_order", "follow_directions", "share_equally"]:
			break
		space.press_primary()
		await suite.frames(1)
	suite.check(space.step != null, "%s shows its board" % id)
	if during.is_valid():
		during.call(space.step)
	ActivityRunner._on_workspace_finished({}, space)
	await suite.frames(2)
	return Observations.entries().back()["data"]
