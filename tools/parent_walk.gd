extends "res://tools/academy_preview.gd"
## Touch walk through the Parent Academy with the preview's fictional family.
## Use a fresh XDG_DATA_HOME. No child files are opened or written.
## godot --resolution 1024x768 res://tools/parent_walk.tscn -- --out=/tmp/parent [--large]

const Registry := preload("res://scripts/academy/curriculum_registry.gd")
var failed := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
	if out_dir.is_empty() or DirAccess.make_dir_recursive_absolute(out_dir) != OK:
		push_error("Give an output directory with --out=")
		get_tree().quit(1)
		return
	Settings.persist = false
	Settings.set_value("text_scale", 1.6 if "--large" in args else 1.0)
	Settings.set_value("parents_intro_seen", true)
	Settings.set_value("read_aloud", false)
	SaveService.path = "user://parent_walk/save.json"
	SaveService.new_game()
	Children.move_in()
	_garden()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiStyle.build_theme(UiStyle.text_scale())
	await _setup_level()
	parent = ParentPanel.new()
	add_child(parent)
	parent.show_gate()
	parent._show_page()
	desk = parent.academy
	_fill()
	desk.go("home")
	await _picture("overview")
	await _touch(desk.page.find_child("ReviewLevels", true, false))
	_check(desk._at.id == "level_review", "A parent can see why a subject is suggested")
	if desk._at.id == "level_review":
		await _picture("review")
		await _touch(desk.page.find_child("UseLevel", true, false))
		_check(desk.plan.placement.get("math") == "older", "Growing only with approval")
		await _touch(desk.find_child("TakeBack", true, false))
		_check(not desk.plan.placement.has("math"), "Parent can undo the level decision")
	await _touch(desk.page.find_child("OverviewLevel", true, false))
	_check(desk._at.id == "choices", "The dashboard level opens Learning")
	await _picture("learning")
	var work := desk.page.find_child("WorkLevel", true, false) as OptionButton
	_check(work and work.get_item_text(2) == "Reaching (9–10)", "Age ranges in the level menu")
	desk.go("home")
	await _frames(6)
	await _touch(desk.page.find_child("Details_sun", true, false))
	var detail := desk.page.find_child("Details", true, false) as Control
	_check(detail.visible and detail.get_child_count() == 2, "Current and next chapters")
	await _touch(desk.page.find_child("Details_map", true, false))
	_check(detail.visible and detail.get_child_count() == 2, "Visited and remaining regions")
	await _picture("regions")
	await _touch(desk.page.find_child("Details_map", true, false))
	_check(not detail.visible, "Close the list")
	await _touch(desk.page.find_child("Details_seedling", true, false))
	_check(desk._at.id == "work", "Read completed work")
	await _touch(desk.find_child("Back", true, false))
	_check(desk._at.id == "home", "Back to overview")
	await _touch(desk.find_child("ViewProgress", true, false))
	_check(desk._at.id == "progress", "Overview opens Progress")
	if desk._at.id == "progress":
		await _picture("progress")
		var seen: Dictionary = desk.page.so_far("math")
		print("MATH ", seen)
		_check(seen.alone > 0 and seen.alone < seen.met and seen.met < seen.all, "Mixed math progress")
		await _touch(_target("shelf", "math"))
		_check(desk._at.id == "curriculum" and desk.page.args.get("shelf") == "math", "Math opens Skills")
		if desk._at.id == "curriculum":
			await _picture("math")
			await _touch(_target("strand", "math.number"))
			_check(desk._at.id == "strand" and desk.page.args.get("strand") == "number", "Numbers opens its skills")
			if desk._at.id == "strand":
				await _picture("number")
	await _practice_ideas()
	Children.move_out()
	print("PARENT WALK ", "failed" if failed else "passed")
	get_tree().quit(1 if failed else 0)


func _practice_ideas() -> void:
	for id: String in ["share_rolls", "share_seeds"]:
		Days.current_day += 1
		Observations.record("activity_started", id)
		Observations.record("help_requested", id)
		Observations.record("activity_completed", id, {"level": "younger"})
	desk.look_again()
	desk.go("home")
	await _picture("practice-offer")
	await _touch(desk.page.find_child("ReviewLevels", true, false))
	await _picture("practice")
	var button := desk.page.find_child("Schedule_*", true, false) as Button
	_check(button and not desk.page.find_child("UseLevel", true, false), "Practice without a competing level suggestion")
	if not button:
		return
	var lesson := str(button.name).trim_prefix("Schedule_")
	await _touch(button)
	_check(desk._at.id == "assign" and not desk.plan.ahead().has(lesson), "Parent chooses the day before anything is assigned")
	await _picture("practice-day")
	await _touch(desk.find_child("Give", true, false))
	_check(desk.plan.ahead().has(lesson) and not desk.plan.placement.has("math"), "The chosen activity is scheduled at the same level")
	await _touch(desk.find_child("TakeBack", true, false))
	_check(not desk.plan.ahead().has(lesson) and desk.page.find_child("ReviewLevels", true, false), "Undo restores the practice invitation")


func _setup_level() -> void:
	var editor := preload("res://scripts/ui/character_creator.gd").new()
	add_child(editor)
	editor.open(true, 2)
	await _frames(10)
	await _capture("new-garden")
	var button := editor.find_child("LearningLevel", true, false) as Button
	_check(editor._scroll.get_global_rect().encloses(button.get_global_rect()), "Learning level visible on the first page")
	_check(editor._scroll.get_global_rect().encloses(editor._setup.get_global_rect()), "Family setup still fits below the level")
	await _press_at(button.get_global_rect().get_center())
	var gate := editor.get_child(-1) as ParentPanel
	_check(gate and gate._hold, "A grown-up chooses the level")
	if gate and gate._hold:
		gate._hold.held.emit()
		await _frames(10)
		await _capture("starting-level")
		var growing := editor.find_child("Choose_older", true, false) as Button
		_check(growing and get_viewport_rect().encloses(growing.get_global_rect()), "The level is in reach")
		if growing:
			await _press_at(growing.get_global_rect().get_center())
			_check(button.text.contains("Growing (7–8)"), "Choice returns to the same gardener")
	editor.close()
	await _frames(3)


## Anna has finished some of the early letters independently, others with
## help. Use the real calendar, record format and learner for all totals.
func _garden() -> void:
	var record := {}
	for lesson: Dictionary in Registry.all().values():
		if lesson.days.is_empty() or lesson.days[0] > 102:
			continue
		var id: String = lesson.id
		Days.current_day = lesson.days[0]
		var helped: bool = not lesson.quiet and record.size() % 3 == 1
		WorldState.set_fact("activity.%s.completed" % id, 1)
		WorldState.set_fact("activity.%s.last_day" % id, Days.current_day)
		Journal.add("invitation", "A letter came this morning.")
		Journal.add("work", lesson.title, id)
		Observations.record("activity_started", id)
		if helped:
			Observations.record("help_requested", id)
		Observations.record("activity_completed", id, {"heard": false})
		record[id] = {"times": 1, "alone": int(not helped), "level": "younger", "first": Days.current_day, "last": Days.current_day, "days": 1, "known": true}
	Link.stand_in.done["Anna"] = record
	Days.current_day = 98
	for id: String in ["garden_water", "garden_measure", "garden_flower_border", "bakery_baskets"]:
		Days.current_day += 1
		Observations.record("activity_started", id)
		Observations.record("activity_completed", id, {"level": "younger", "heard": false})
	Journal.add("found", "A blue feather by the pond.", "blue_feather")
	for place in ["home", "village", "garden", "wilderness", "farmlands", "lake"]:
		Discovery.discover(place)


func _target(key: String, value: String) -> Control:
	for c: Control in desk.page.find_children("*", "Control", true, false):
		if c.get_meta(key, "") == value:
			return c
	return null


func _touch(c: Control) -> void:
	if not c or not c.is_visible_in_tree():
		_check(false, "Missing tap target")
		return
	var scroll := desk.content.get_node("FitScroll") as ScrollContainer
	if scroll.is_ancestor_of(c):
		scroll.ensure_control_visible(c)
		await _frames(4)
	var point := c.get_global_rect().get_center()
	_check(get_viewport_rect().has_point(point) and (not scroll.is_ancestor_of(c) or scroll.get_global_rect().has_point(point)), "Target is on screen")
	await _press_at(point)


func _press_at(point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = get_viewport().get_final_transform() * point
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(8)


func _picture(label: String) -> void:
	await _frames(10)
	var scroll := desk.content.get_node("FitScroll") as ScrollContainer
	_check(desk.page.get_combined_minimum_size().x <= scroll.size.x and desk.page.get_global_rect().end.x <= scroll.get_global_rect().end.x + 1, "%s fits its column" % label)
	for b: Button in desk.find_children("*", "Button", true, false):
		if not b.is_visible_in_tree():
			continue
		var area := b.get_global_rect()
		var bounds := scroll.get_global_rect() if scroll.is_ancestor_of(b) else get_viewport_rect()
		if area.position.x < bounds.position.x - 1 or area.end.x > bounds.end.x + 1:
			_check(false, "%s clips %s at %s in %s" % [label, b.get_path(), area, bounds])
	await _capture(label)


func _capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	_check(get_viewport().get_texture().get_image().save_jpg(out_dir.path_join(label + ".jpg"), .93) == OK, label)


func _check(ok: bool, what: String) -> void:
	print("PARENT ", "ok " if ok else "FAIL ", what)
	if not ok:
		failed = true
