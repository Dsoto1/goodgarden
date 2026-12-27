extends Control
## The Learning Orchard prototype by itself, with a made-up child in a
## throwaway garden. Not part of the game.
##   godot --path . res://tools/orchard_preview.tscn -- --who=grown
## to wander round in it (who: new, begun, grown; --level=older), or with pictures:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 \
##     res://tools/orchard_preview.tscn -- --who=begun --out=/abs/dir [--text=1.6]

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
	await _pictures(who)
	get_tree().quit()


func _open() -> void:
	page = Page.new()
	add_child(page)
	page.show_orchard()
	page.closed.connect(func() -> void:
		if out_dir.is_empty():
			_open.call_deferred())


func _pictures(who: String) -> void:
	await page.planted
	for screen: String in ["meadow", "branch", "sharing"]:
		page.front._open(screen)
		await shot("0_painted_" + screen)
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
	for n in 45:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name_of + tag + ".png"))
