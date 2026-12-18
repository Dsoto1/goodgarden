extends RefCounted
## Drive the story step and its clock directly. No voice service, screenshots
## or real-time waits are required for the responses to be testable.

const Story := preload("res://scripts/activity/primitives/story_figures.gd")


static func run(suite: Node) -> void:
	var voice: bool = Settings.get_value("read_aloud")
	Settings.set_value("read_aloud", false)
	_validate_moments(suite)
	var shelf: Array = Content.get_world("atrium_shelf").items
	suite.check(shelf.size() >= 16, "all sixteen illustrated stories are on the shelf")
	for item: Dictionary in shelf:
		var id: String = item.activity
		var story: Story = suite._make_step("story_figures", Content.get_activity(id).steps[0], {"activity_id": id})
		story.set_process(false)
		await _walk(suite, story, id)
		story.queue_free()
	await suite.frames()
	_normal_motion(suite)
	_touch_overlap(suite)
	await suite.frames()
	Settings.set_value("read_aloud", voice)


static func _touch_overlap(suite: Node) -> void:
	var stage := preload("res://scripts/activity/story_stage.gd").new()
	stage._hits = {"ark": Rect2(0, 0, 280, 140), "dove": Rect2(200, 20, 65, 65)}
	var tap := Vector2(223, 59)
	suite.check(stage._hit(tap, "dove") and not stage._hit(tap, "ark"), "a bird can be lifted in front of the ark")
	suite.check(stage._hit(Vector2(93, 70), "ark"), "the rest of the ark stays in reach")
	stage.free()


static func _walk(suite: Node, story: Story, id: String) -> void:
	var stage := story._stage
	var art: Node2D = stage if stage else story._boat
	if id == "calming_storm":
		suite.check(story._boat != null, "the storm has a working boat")
	else:
		suite.check(stage != null and stage.story == id and stage.reduced, id + " opens with reduced motion")
	if not art:
		return
	var revisited := false
	var parts := story._segments()
	for i in parts.size():
		if i > 0:
			story._next_segment()
		var part: Dictionary = parts[i]
		if not part.has("moment"):
			continue
		var cue: String = part.moment
		var label := "%s, %s" % [id, cue]
		story._process(1.0)
		var waiting := stage.progress(cue) == 0 if stage else story._light == 1
		suite.check(waiting and story._moment == cue, label + " waits for the words")
		if part.has("scripture") and not revisited:
			# Leave before the cue fires. Back must restore both the quotation
			# and the wait, even if the next page was the first wondering.
			story._next_segment()
			story._back()
			story._process(1.0)
			suite.check(story._segment == i and story.scripture == part.scripture and story._moment == cue, label + " can be heard again after Back")
			revisited = true
		story._process(4.0)
		var answered := stage.progress(cue) == 1 if stage else story._light == 0
		suite.check(answered and story._moment.is_empty() and story._segment == i, label + " responds in place without further motion")
	suite.check(revisited, id + " has an illustrated passage of Scripture")
	story._next_segment()
	await suite.frames()
	var pieces: Array = story.figures.values()
	suite.check(pieces.any(func(p: DragPiece) -> bool: return p.illustrated_hit.is_valid()), id + " connects the illustration to a movable figure")
	var piece: DragPiece = pieces[0]
	var chosen := Vector2(105, 212)
	piece.set_center(chosen)
	story._begin_retell()
	story._revisit(1)
	story._process(5.0)
	var released := pieces.all(func(p: DragPiece) -> bool: return p.visible and not p.illustrated_hit.is_valid())
	suite.check(released and piece.center() == chosen and not art.visible, id + " returns every piece to the child, even on replay")


static func _normal_motion(suite: Node) -> void:
	var story: Story = PrimitiveRegistry.create("story_figures")
	suite.add_child(story)
	story.set_process(false)
	story.begin(Content.get_activity("creation").steps[0], {"activity_id": "creation"})
	story._next_segment()
	var stage := story._stage
	GameState.push_mode(GameState.Mode.MENU)
	story._process(6.0)
	GameState.pop_mode(GameState.Mode.MENU)
	suite.check(story._moment == "first_light" and stage.age == 0, "an open reading pauses both the cue and the illustration")
	story._process(4.0)
	story._process(1.0)
	var halfway := stage.progress("first_light")
	suite.check(halfway > 0 and halfway < 1, "the first light spreads gradually")
	story._process(1.1)
	suite.eq(stage.progress("first_light"), 1.0, "the light settles without another page turn")
	story._back()
	suite.eq(stage.progress("first_light"), 0.0, "Back restores the darkness")
	story.queue_free()


static func _validate_moments(suite: Node) -> void:
	var validator := ContentValidator.new()
	var quoted := {"moment": "first_light", "scripture": {}}
	validator._check_moments("creation", [quoted, {"moment": "first_light"}])
	suite.eq(validator.errors.size(), 1, "reject a cue repeated within the same telling")
	validator.errors.clear()
	validator._check_moments("creation", [quoted, {"moment": "misspelled"}, {"moment": 123}])
	suite.eq(validator.errors.size(), 2, "reject unknown and malformed cue names")
	validator.errors.clear()
	validator._check_moments("creation", [{"moment": "first_light"}, {"scripture": {}}])
	suite.eq(validator.errors.size(), 1, "a cue on a different page does not illustrate the quotation")
