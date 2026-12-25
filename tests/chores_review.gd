extends RefCounted
## The same three kitchen jobs still satisfy existing letters and saves. Check
## the real calendar, then play each distinct board at both work levels.

const JOBS := ["home_set_table", "home_pour_water", "home_eggs"]


static func run(suite: Node) -> void:
	var previous := {}
	var count := 0
	for day in range(169, 253):
		var letter := Content.get_invitation(str(Content.get_day(day).get("invitation", "")))
		for job: Dictionary in letter.get("tasks", []):
			var id := str(job.get("activity", ""))
			if id not in JOBS:
				continue
			count += 1
			var base := Content.get_activity(id)
			var board := base.on_day(day)
			suite.check(board != base and board.steps != previous.get(id), "%s changes on day %d" % [id, day])
			suite.check(board.journal_line != base.journal_line and board.world_effects == base.world_effects, "%s records today's work on day %d" % [id, day])
			previous[id] = board.steps
	suite.eq(count, 60, "all summer chore dates checked")
	for id in JOBS:
		var base := Content.get_activity(id)
		suite.check(base.on_day(1) == base and base.on_day(168) == base, "earlier seasons keep the original " + id)
		for choice: Dictionary in base.variations:
			var day := int(choice.days.front())
			for level in LearningRecord.LEVELS:
				var board := base.on_day(day).at_level(level)
				_play(suite, board.steps[0], "%s day %d %s" % [id, day, level])

	# An earlier completion mustn't hide today's job. A restart mustn't
	# change the glasses or bypass the daily limit once the job is done.
	var old_host := ActivityRunner.host
	ActivityRunner.host = suite
	Days.current_day = 179
	WorldState.set_fact("home.poured_day", 176)
	suite.check(ActivityRunner.start("home_pour_water"), "pour on a later day")
	var chosen := ActivityRunner.current
	suite.check(chosen.steps[0].starts[0] > chosen.steps[0].lines[0], "the runner selects today's overfull glass")
	ActivityRunner.set_aside()
	ActivityRunner.start("home_pour_water")
	suite.eq(ActivityRunner.current.steps, chosen.steps, "setting aside keeps the same challenge")
	ActivityRunner.workspace.finished.emit({})
	ActivityRunner.host = old_host if is_instance_valid(old_host) else null
	suite.check(Journal.has_entry("work", chosen.id, 179) and not ActivityRunner.can_start(chosen.id), "completion still journals once and closes the jug")
	suite.eq(WorldState.get_fact("activity.home_pour_water.last_day"), 179, "the letter still gets a tick")
	_check_supper(suite)


static func _play(suite: Node, cfg: Dictionary, label: String) -> void:
	var step: ActivityStep = suite._make_step(cfg.primitive, cfg)
	suite.check(step.supports_hint(), label + " offers Show me")
	match cfg.primitive:
		"match_to_outline", "sort_into_bins":
			var places: Array = step.slots if cfg.primitive == "match_to_outline" else step.bins
			for p: DragPiece in step.pieces:
				for slot: DropSlot in places:
					if p.kind == slot.accepts and not slot.is_full():
						suite._drop(p, slot.center())
						break
		"share_equally":
			var n: int = step.plates.size()
			var total: int = step.pieces.size()
			for i in total:
				var place: DropSlot = step.plates[i % n] if i < total - total % n else step.leftover
				suite._drop(step.pieces[i], place.center())
			step.check()
		"count_into_slots":
			var i := 0
			for slot: DropSlot in step.holes:
				for j in slot.capacity:
					suite._drop(step.pieces[i], slot.center())
					i += 1
		"fill_order":
			for line: Dictionary in step.order:
				for p: DragPiece in step.pieces:
					if p.kind == line.item and step.count_in_basket(p.kind) < line.count:
						suite._drop(p, step.basket.center())
			step.check()
		"pour_to_line":
			var start: Array = step.levels.duplicate()
			step.levels.fill(1.0)
			step.reset_step()
			suite.eq(step.levels, start, label + " restores the initial water levels")
			for i in step.glasses.size():
				if step.is_right(i):
					continue
				if step.levels[i] > step.lines[i]:
					step.pour_back(i)
				step.jug.dragging = true
				step.jug.position = step.glasses[i].position + Vector2(10, -60)
				step._process((step.lines[i] - step.levels[i]) / cfg.rate)
				step.jug.dragging = false
				step.jug.dropped.emit(step.jug)
	suite.check(step.is_done, label + " can be finished")
	step.free()


static func _check_supper(suite: Node) -> void:
	var supper := preload("res://scripts/world/regions/supper.gd").new()
	var level: String = Settings.get_value("work_level")
	Settings.set_value("work_level", "younger")
	for pair in [[170, "soup"], [172, "rolls"], [184, "daisy"], [178, "apple_cake"]]:
		Days.current_day = pair[0]
		var eggs: bool = pair[1] == "apple_cake"
		supper.sync(eggs, not eggs)
		suite.check(not supper.has_node(pair[1]), "only the matching job brings " + pair[1])
		supper.sync(true, true)
		var dish := supper.get_node_or_null(pair[1]) as Node3D
		suite.check(dish and dish.visible and dish.get_child_count() > 0, "the table shows " + pair[1])
		Days.current_day += 1
		supper.sync(false, false)
		suite.check(dish and not dish.visible, "clear " + pair[1] + " in the morning")
	Days.current_day = 172
	var rolls := Content.get_activity("home_set_table").on_day(172).at_level("older")
	suite.eq(rolls.steps[0].supper, "three_rolls", "the older sharing board records three rolls")
	WorldState.set_fact("home.three_rolls_day", 172)
	supper.sync(true, false)
	suite.check(supper.has_node("three_rolls") and not supper.get_node("rolls").visible, "the three rolls on each plate survive a change in work level")
	Settings.set_value("work_level", level)
	supper.free()
