extends RefCounted
## Inspect the actual garden file in the same call that places the final
## item, before the board's feedback timer, closing words or a focus change.


static func run(suite: Node) -> void:
	var host := ActivityRunner.host
	ActivityRunner.host = suite
	var old_path := SaveService.path
	SaveService.path += ".early"
	SaveService.delete_save()
	Days.current_day = 2 # An older build brought a visitor on this day.
	var home := Node3D.new()
	suite.add_child(home)
	var guests := HomeSurprises.new()
	home.add_child(guests)
	guests.build(home, null)
	var saves := []
	var count_save := func(path: String) -> void: saves.append(path)
	SaveService.saved.connect(count_save)
	suite.check(ActivityRunner.start("home_set_table"), "a supper can be started")
	var ws := ActivityRunner.workspace
	await suite._play_intro(ws)
	var board := ws.current_step()
	for p: DragPiece in board.pieces:
		for slot: DropSlot in board.slots:
			if slot.fits(p) and slot.contents.is_empty():
				if p == board.pieces.back():
					suite.check(saves.is_empty() and not WorldState.has_fact("home.table_set_day"), "an incomplete board earns no completion")
				suite._drop(p, slot.center())
				break
	suite.check(ActivityRunner.is_running() and board.is_done and not ws._leave_button.visible, "the completed board stays briefly without a misleading Finish later choice")
	suite.check(not ws.press_primary(), "no more buttons after the last piece")
	suite.eq(saves.size(), 1, "the final piece immediately saves supper")
	var snapshot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveService.path))
	suite.check(snapshot.world.get("home.table_set_day") == 2 and not snapshot.world.has("home.guest_day"), "the table saves immediately without inviting a visitor")
	suite.check(snapshot.journal.any(func(e: Dictionary) -> bool: return e.ref == "home_set_table" and e.kind == "work"), "the child keeps the journal page on immediate close")
	await suite.wait(1.6)
	suite.check(not ActivityRunner.is_running() and saves.size() == 1, "closing the board does not save again")
	suite.eq(WorldState.get_fact("activity.home_set_table.completed"), 1, "the child receives credit once")
	SaveService.saved.disconnect(count_save)
	# Use the real notebook. Neither Miriam's closing words nor a second
	# tap on the same row should start the counting over.
	Days.current_day = 6
	WorldState.set_fact("garden.bed_1", "beans")
	var leaves := "garden_look_closely"
	suite.check(ActivityRunner.start(leaves), "a planted row opens the ladybird notebook")
	ActivityRunner.set_aside()
	suite.check(ActivityRunner.start(leaves), "an unfinished notebook can be picked straight back up")
	ws = ActivityRunner.workspace
	await suite._play_intro(ws)
	board = ws.current_step()
	for question: Dictionary in board.questions:
		board.choose(board.answer_of(question.about))
		if not board.is_done:
			await suite.wait(1.8)
	snapshot = JSON.parse_string(FileAccess.get_file_as_string(SaveService.path))
	suite.check(snapshot.world.get("garden.looked_closely_day") == 6, "the last count reaches the garden file before returning to the village")
	await suite.wait(1.6)
	suite.check(not ActivityRunner.is_running() and not ActivityRunner.can_start(leaves), "the visit is over for today")
	Days.current_day += 1
	suite.check(ActivityRunner.can_start(leaves), "the notebook comes back the next day")
	home.queue_free()
	SaveService.delete_save()
	SaveService.path = old_path
	ActivityRunner.host = host if is_instance_valid(host) else null
	await suite.frames()
