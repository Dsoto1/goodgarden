extends Control
## The Learning Orchard prototype by itself, with a made-up child in a
## throwaway garden. Not part of the game.
##   godot --path . res://tools/orchard_preview.tscn -- --who=grown
## to wander round in it (who: new, begun, grown; --level=older), or with pictures:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 \
##     res://tools/orchard_preview.tscn -- --who=begun --out=/abs/dir [--text=1.6] [--trees] [--labels]

const Children := preload("res://tests/orchard_children.gd")
const Trial := preload("res://scripts/trial_garden.gd")
const Page := preload("res://scripts/ui/orchard/orchard_page.gd")

var out_dir := ""
var tag := ""
var page: Page


func _ready() -> void:
	var who := "begun"
	var level := "younger"
	Settings.persist = false
	SaveService.path = SaveService.garden_path(SaveService.TRIAL) # its gate is open there
	SaveService.new_game()
	Settings.garden_active = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
		elif arg.begins_with("--who="):
			who = arg.substr(6)
		elif arg.begins_with("--level="):
			level = arg.substr(8)
		elif arg.begins_with("--text="):
			tag = "_text" + arg.substr(7)
			Settings.set_value("text_scale", float(arg.substr(7)))
	Children.move_in(who, level)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiStyle.build_theme(UiStyle.text_scale())
	var host := Control.new()
	host.theme = theme
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(host)
	ActivityRunner.host = host
	_open()
	if out_dir.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	tag = "_" + who + tag
	if "--trees" in OS.get_cmdline_user_args():
		if not await _trees():
			push_error("Orchard touch tour stopped on " + page.front.screen + " at " + page.front._subject)
			get_tree().quit(1)
			return
	else:
		await _pictures(who)
	get_tree().quit()


func _open() -> void:
	page = Page.new()
	add_child(page)
	page.show_orchard()
	page.closed.connect(func() -> void:
		if out_dir.is_empty():
			_open.call_deferred())


## Follow the same trail as a child, with actual touch events in window pixels.
func _trees() -> bool:
	await page.planted
	var front := page.front
	var prefix := "" if "--labels" in OS.get_cmdline_user_args() else "Tree"
	for i in front.CLEARINGS.size():
		if front._clearing != i or not page.at_front():
			return false
		await shot(front.CLEARINGS[i])
		for subject: String in front.TREES[i]:
			await _tap(prefix + front._key(subject))
			if subject == "scripture":
				if page.at_front() or not page.ground or page.ground.id != subject:
					return false
				await shot(subject)
				page._step_back()
				await get_tree().process_frame
				continue
			if front.screen != "branch" or front._subject != subject or not front._mat.has_node("Try"):
				return false
			await shot(subject)
			await _tap("Try")
			if not ActivityRunner.is_running() or page.visible:
				return false
			print("ORCHARD ", subject, " skills ", front._skills.size(), " opened ", ActivityRunner.current.id)
			ActivityRunner.set_aside()
			await get_tree().process_frame
			if not page.visible or front.screen != "branch" or front._subject != subject:
				return false
			await _tap("Back")
		await _tap("NextTrees")
	await _tap("Trees")
	await shot("map")
	return not page.at_front() and page.ground == page.meadow


func _tap(key: String) -> void:
	var button := page.front._mat.get_node_or_null(key) as Button
	if not button:
		push_error("No button named " + key)
		return
	var at := get_viewport().get_final_transform() * button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = down
		Input.parse_input_event(event)
		for i in 4:
			await get_tree().process_frame


func _pictures(who: String) -> void:
	await page.planted
	await shot("0_painted_meadow")
	page.front._visit("math")
	await shot("0_painted_branch")
	page.front._open("sharing")
	await shot("0_painted_sharing")
	# The six pieces of the trial garden's units, as if all were finished.
	for title: String in Trial.ORCHARD_UNITS:
		var lessons: Array = Trial.ORCHARD_UNITS[title]
		Journal.add(Milestones.KIND, title, Milestones.REF + title, {"title": title, "award": "stories" if lessons == ["five_thousand"] else Milestones.design_for(lessons)["id"], "lessons": lessons, "opened": true})
	page.front._open("case")
	await shot("0_painted_case")
	for n in [4, 5]:
		page.celebrate(Milestones.kept()[n])
		await shot("0_present_%d" % n)
		find_child("Celebration", true, false).close()
		await get_tree().process_frame
	page.show_wide()
	await shot("1_all_the_trees")
	page.enter("math", "math.groups.fair_shares")
	await shot("2_math")
	page.show_whole(true)
	await shot("3_math_whole")
	page.visit("math.groups.fair_shares")
	await shot("4_sharing")
	var first := page.card.body.find_children("Lesson_*", "Button", true, false)
	if not first.is_empty():
		(first[0] as Button).pressed.emit()
		await shot("5_lesson")
	page.visit("math.fractions.compare")
	await shot("6_further")
	page.enter("nature")
	await shot("7_nature")
	page.visit("sower")
	await shot("8_story")
	page._away_with_card()
	page.show_whole(true)
	await shot("9_bible")
	if who == "begun":
		return
	page.step_out()
	await shot("10_meadow_again")


func shot(name_of: String) -> void:
	for n in (13 if "--trees" in OS.get_cmdline_user_args() else 45):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	if "--trees" in OS.get_cmdline_user_args():
		if frame.save_jpg(out_dir.path_join(name_of + tag + ".jpg"), 0.92) != OK:
			push_error("Could not save " + name_of)
			get_tree().quit(1)
	else:
		frame.save_png(out_dir.path_join(name_of + tag + ".png"))
