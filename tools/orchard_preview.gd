extends Control
## The Learning Orchard book by itself, with a made-up child in a
## throwaway garden. Not part of the game.
##   godot --path . res://tools/orchard_preview.tscn -- --who=grown
## to turn the pages (who: new, begun, grown; --level=older), or with pictures:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 \
##     res://tools/orchard_preview.tscn -- --who=begun --out=/abs/dir [--text=1.6] [--trees]
## --trees also opens a real activity in each subject and checks the return.

const Children := preload("res://tests/orchard_children.gd")
const Trial := preload("res://scripts/trial_garden.gd")
const Page := preload("res://scripts/ui/orchard/orchard_page.gd")

var out_dir := ""
var tag := ""
var page: Page
var walkthrough := false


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
	walkthrough = "--trees" in OS.get_cmdline_user_args()
	if not await _tour():
		push_error("Orchard touch tour stopped on " + page.front.screen + " at " + page.front._shelf)
		get_tree().quit(1)
		return
	print("ORCHARD book passed")
	get_tree().quit()


func _open() -> void:
	page = Page.new()
	add_child(page)
	page.show_orchard()
	page.closed.connect(func() -> void:
		if out_dir.is_empty():
			_open.call_deferred())


## Use the same controls a child sees. No hidden map, scrolling or shortcuts.
func _tour() -> bool:
	await page.planted
	var front := page.front
	await shot("book")
	for subject: String in ["math", "reading", "nature", "maps", "making", "bible"]:
		if not await _tap("Shelf_" + subject) or front.screen != "branch" or front._shelf != subject:
			return false
		await shot(subject)
		if subject != "bible":
			if not await _tap("Group0") or front.screen != "group" or not _reachable("Skill0"):
				return false
			if subject == "math" or walkthrough:
				await shot(subject + "_group")
			if not await _tap("Back") or front.screen != "branch" or front._shelf != subject:
				return false
			if subject == "math":
				if not await _tap("Sharing") or front.screen != "sharing":
					return false
				await shot("sharing")
				if not await _tap("Back") or front.screen != "branch":
					return false
		if walkthrough:
			if not await _tap("Story0" if subject == "bible" else "Try"):
				return false
			if not ActivityRunner.is_running() or page.visible:
				return false
			print("ORCHARD ", subject, " opened ", ActivityRunner.current.id)
			ActivityRunner.set_aside()
			for i in 4:
				await get_tree().process_frame
			if not page.is_visible_in_tree() or not page.at_front() or front.screen != "branch" or front._shelf != subject:
				return false
		if subject == "bible":
			if not await _tap("More") or front.screen != "branch" or front._shelf != subject:
				return false
			await shot("bible_more")
		if not await _tap("Back") or front.screen != "meadow":
			return false
	if not walkthrough:
		if not await _keepsakes():
			return false
	return page.at_front() and not page.has_method("show_wide")


func _reachable(key: String) -> Button:
	var button := page.front._mat.get_node_or_null(key) as Button
	if not button or not button.is_visible_in_tree() or button.disabled or not get_viewport_rect().grow(1).encloses(button.get_global_rect()):
		push_error("Missing or unreachable button " + key)
		return null
	return button


func _tap(key: String) -> bool:
	var button := _reachable(key)
	if not button:
		return false
	var at := get_viewport().get_final_transform() * button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = down
		Input.parse_input_event(event)
		for i in 4:
			await get_tree().process_frame
	return true


func _keepsakes() -> bool:
	# The six pieces of the trial garden's units, as if all were finished.
	for title: String in Trial.ORCHARD_UNITS:
		var lessons: Array = Trial.ORCHARD_UNITS[title]
		Journal.add(Milestones.KIND, title, Milestones.REF + title, {"title": title, "award": "stories" if lessons == ["five_thousand"] else Milestones.design_for(lessons)["id"], "lessons": lessons, "opened": true})
	if not await _tap("Keepsakes") or page.front.screen != "case":
		return false
	await shot("case")
	for n in [4, 5]:
		page.celebrate(Milestones.kept()[n])
		await shot("present_%d" % n)
		find_child("Celebration", true, false).close()
		await get_tree().process_frame
	return await _tap("Back") and page.front.screen == "meadow"


func shot(name_of: String) -> void:
	for n in (13 if walkthrough else 45):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(name_of + tag)
	var result := frame.save_jpg(path + ".jpg", 0.92) if walkthrough else frame.save_png(path + ".png")
	if result != OK:
		push_error("Could not save " + name_of)
		get_tree().quit(1)
