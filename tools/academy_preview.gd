extends Control
## The Parent Academy by itself, in a real Parent Garden page, with made-up
## children and a stand-in for their gardens. Not part of the game.
##   godot --path . res://tools/academy_preview.tscn
## to click through it, or with pictures:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1024x768 \
##     res://tools/academy_preview.tscn -- --out=/abs/dir [--text=1.6]

const Children := preload("res://tests/academy_children.gd")
const Entry := preload("res://scripts/ui/academy/academy_entry.gd")
const Papers := preload("res://scripts/academy/family_papers.gd")
const Dates := preload("res://scripts/academy/academy_dates.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")

var out_dir := ""
var tag := ""
var parent: ParentPanel
var desk: Control


func _ready() -> void:
	Settings.persist = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
		if arg.begins_with("--text="):
			tag = "_text" + arg.substr(7)
			Settings.set_value("text_scale", float(arg.substr(7)))
	Settings.set_value("parents_intro_seen", true)
	SaveService.path = "user://academy_preview/save.json"
	SaveService.new_game()
	Children.move_in()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiStyle.build_theme(UiStyle.text_scale())
	parent = ParentPanel.new()
	add_child(parent)
	parent.show_gate()
	parent._show_page()
	Entry.mount(parent._body, parent)
	parent._body.move_child(parent._body.get_child(-1), 0)
	if out_dir.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _frames(8)
	await shot("00_parent_garden")
	(parent._body.find_child("OpenAcademy", true, false) as Button).pressed.emit()
	desk = parent.get_child(-1)
	_fill()
	desk.go("home")
	await shot("01_overview")
	await scrolled("01b_overview_more", 100000)
	desk.go("lessons")
	await shot("02_library")
	desk.go("lessons", {"find": {"subject": "math", "level": "older", "minutes": 5}})
	await shot("03_library_filtered")
	desk.go("filters", {"find": desk.page.args.find})
	await shot("04_filters")
	desk.go("lesson", {"id": "mill_flour"})
	await shot("05_lesson")
	await scrolled("05b_lesson_more", 420)
	desk.go("assign", {"entry": {"lesson": "mill_flour"}, "keys": [desk.children[0].key, desk.children[1].key]})
	await shot("06_assign")
	desk.go("plan")
	await shot("07_week")
	await scrolled("07b_week_more", 100000)
	desk.go("plan", {"view": "month"})
	await shot("08_month")
	desk.go("plan")
	desk.go("item", {"id": desk.plan.on(Dates.today())[0].id})
	await shot("09_item")
	await scrolled("09b_item_more", 100000)
	desk.go("letter")
	await shot("10_letter")
	(desk.page.find_child("See", true, false) as Button).pressed.emit()
	await _frames(4)
	var seen: Control = desk.get_child(-1)
	await shot("11_child_sees")
	seen.call("close")
	var asks := preload("res://scripts/ui/academy/day_plan_card.gd").new()
	desk.add_child(asks)
	asks.show_plan(preload("res://scripts/academy/morning_invitation.gd").today(desk.plan, Dates.today()), true)
	await shot("11b_child_asks")
	asks.close()
	desk.go("units")
	await shot("12_units")
	desk.go("unit", {"id": desk.papers.units[0].id})
	await shot("13_unit")
	await scrolled("13b_unit_more", 500)
	desk.go("records")
	await shot("14_records")
	desk.go("note")
	await shot("15_write_down")
	desk.go("choices")
	await shot("16_choices")
	await scrolled("16b_choices_more", 100000)
	desk.go("plan")
	desk.go("week")
	await shot("17_week_tools")
	desk.go("repeat", {"id": desk.plan.on(Dates.today())[0].id})
	await shot("18_repeat")
	desk.go("children")
	await shot("19_children")
	desk.go("lessons")
	desk.go("lesson", {"id": "mill_flour"})
	var session: Control = desk.practise("mill_flour", "younger", false)
	await _frames(40)
	session.press_primary()
	await _frames(20)
	await shot("20_practice")
	session._leave()
	Children.move_out()
	get_tree().quit()


func _fill() -> void:
	var plan: Plan = desk.plan
	var papers: Papers = desk.papers
	plan.mode = "homeschool"
	plan.priorities = ["counting", "nature"]
	papers.give_unit(papers.add_unit(Papers.EXAMPLE), plan, Dates.today())
	plan.edit(plan.on(Dates.today())[0].id, {"words": "Come find Mom when you're ready. Let's share out some seeds!"})
	plan.add({"title": "Read on the sofa", "words": "A chapter of our book, whenever you like.", "minutes": 20, "how": "suggested"}, Dates.today())
	plan.add({"lesson": "market_scales" if Content.get_activity("market_scales") else "share_rolls"}, Dates.add(Dates.today(), -3))
	plan.add({"title": "Visit Grandma"}, "")
	plan.set_state(plan.on(Dates.today())[1].id, "done")
	plan.note_down("reading", "The Little House, two chapters", "Laughed at the pig.")
	plan.note_down("offline", "Planted beans on the windowsill")
	desk.keep()
	desk.keep_papers()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func scrolled(name_of: String, to: int) -> void:
	(desk.content.get_node("FitScroll") as ScrollContainer).scroll_vertical = to
	await _frames(2)
	await shot(name_of)


func shot(name_of: String) -> void:
	await _frames(6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name_of + tag + ".png"))
