extends Control
## The Parent Academy by itself, behind its real gate, with made-up
## children and a stand-in for their gardens. Not part of the game.
##   godot --path . res://tools/academy_preview.tscn
## to click through it, or with pictures (of some pages only, with --only):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1024x768 \
##     res://tools/academy_preview.tscn -- --out=/abs/dir [--text=1.6] [--only=unit,week]

const Children := preload("res://tests/academy_children.gd")
const Link := preload("res://scripts/academy/garden_link.gd")
const Papers := preload("res://scripts/academy/family_papers.gd")
const Dates := preload("res://scripts/academy/academy_dates.gd")
const Plan := preload("res://scripts/academy/child_plan.gd")

var out_dir := ""
var tag := ""
var only := PackedStringArray()
var parent: ParentPanel
var desk: Control


func _ready() -> void:
	Settings.persist = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
		if arg.begins_with("--only="):
			only = arg.substr(7).split(",")
		if arg.begins_with("--text="):
			tag = "_text" + arg.substr(7)
			Settings.set_value("text_scale", float(arg.substr(7)))
	Settings.set_value("parents_intro_seen", true)
	SaveService.path = "user://academy_preview/save.json"
	SaveService.new_game()
	Children.move_in()
	for did: Array in [[15, "invitation", ""], [15, "work", "share_seeds"], [16, "work", "garden_bean_row"], [16, "found", "old_coin"], [17, "invitation", ""], [17, "work", "mill_flour"], [18, "work", "good_samaritan"], [19, "found", "blue_feather"], [19, "work", "share_seeds"]]:
		Days.current_day = did[0]
		Journal.add(did[1], "I shared out the seeds, the same for everyone.", did[2])
	Days.current_day = 20
	Link.stand_in.done["Anna"] = _done()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiStyle.build_theme(UiStyle.text_scale())
	parent = ParentPanel.new()
	add_child(parent)
	parent.show_gate()
	if not out_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(out_dir)
		await _frames(4)
		await shot("00_gate")
	parent._show_page()
	desk = parent.academy
	desk.children[1].journal = [{"kind": "work", "ref": "harvest_flour", "text": "", "day": 64}]
	desk.children[2].journal = [{"kind": "work", "ref": "share_seeds", "text": "", "day": 1}, {"kind": "work", "ref": "mill_flour", "text": "", "day": 2}]
	if out_dir.is_empty():
		return
	_fill()
	desk.go("home")
	await shot("01_overview")
	await scrolled("01b_overview_more", 100000)
	desk.go("lessons")
	await shot("02_library")
	desk.go("lessons", {"find": {"subject": "math", "text": "sharing"}})
	await shot("03_library_found")
	_press("Add_share_rolls")
	await shot("03b_library_added")
	desk.go("lessons", {"find": {"subject": "math", "level": "older", "minutes": 5}})
	desk.go("filters", {"find": desk.page.args.find})
	await shot("04_filters")
	desk.page.pick("theme", "Theme")
	await shot("04b_theme")
	desk.go("lessons")
	desk.go("lesson", {"id": "mill_flour"})
	await shot("05_lesson")
	await scrolled("05b_lesson_more", 420)
	desk.go("assign", {"entry": {"lesson": "mill_flour"}, "keys": [desk.children[0].key, desk.children[1].key]})
	await shot("06_assign")
	desk.go("plan")
	await shot("07_week")
	await scrolled("07b_week_more", 100000)
	_press("AddLesson")
	await _frames(2)
	await shot("07c_choosing_for_a_day")
	desk.go("plan", {"view": "month"})
	await shot("08_month")
	desk.go("plan")
	desk.go("item", {"id": desk.plan.on(Dates.today())[0].id})
	await shot("09_item")
	await scrolled("09b_item_more", 100000)
	desk.go("letter")
	await shot("10_letter")
	_press("See")
	await _frames(4)
	var seen: Control = desk.get_child(-1)
	await shot("11_child_sees")
	seen.call("close")
	var note: InvitationCard = desk.storybook(InvitationCard.new())
	desk.add_child(note)
	note.show_note(preload("res://scripts/academy/morning_invitation.gd").next(desk.plan, Dates.today()))
	await shot("11b_note_from_home")
	note.close()
	for finished: bool in [true, false]:
		var hand: ModalPanel = desk.storybook(preload("res://scripts/ui/academy/hand_back.gd").new())
		desk.add_child(hand)
		hand.call("show_card", Content.get_activity("mill_flour"), finished)
		await shot("11c_hand_back" if finished else "11d_hand_back_stopped")
		hand.close()
	desk.go("units")
	await shot("12_units")
	desk.go("ideas")
	await shot("12b_ideas")
	desk.go("units")
	desk.go("unit", {"id": desk.papers.units[0].id})
	await shot("13_unit")
	await scrolled("13b_unit_more", 100000)
	desk.go("own", {"change": true, "entry": desk.papers.units[0].lessons[0].duplicate(), "then": Callable()})
	await shot("13c_unit_change")
	desk.go("records")
	await shot("14_records")
	await scrolled("14b_records_more", 100000)
	desk.go("note")
	await shot("15_write_down")
	desk.go("choices")
	await shot("16_choices")
	await scrolled("16b_choices_more", 100000)
	desk.go("plan")
	desk.go("week")
	await shot("17_week_tools")
	await scrolled("17b_week_tools_more", 100000)
	desk.go("repeat", {"id": desk.plan.on(Dates.today())[0].id})
	await shot("18_repeat")
	for one: String in ["work", "letters", "family", "play", "sound", "device", "about"]:
		desk.go(one)
		await shot("30_" + one)
	desk.go("family", {"house": true})
	await shot("31_house")
	var copies: Control = load("res://scripts/ui/garden_safety.gd").new()
	add_child(copies)
	copies.show_home()
	await shot("32_backup")
	copies.free()
	desk.go("home")
	desk.go("progress")
	await shot("21a_progress")
	await scrolled("21a_progress_more", 100000)
	desk.go("alone")
	await shot("21a_alone")
	desk.go("curriculum", {"shelf": "math"})
	await shot("21_math")
	await scrolled("21b_math_more", 100000)
	desk.go("strand", {"subject": "math", "strand": "number"})
	await shot("22_number")
	desk.go("skill", {"skill": "math.groups.fair_shares"})
	await shot("23_skill")
	await scrolled("23b_skill_more", 100000)
	desk.go("curriculum", {"shelf": "making"})
	await shot("24_home_and_arts")
	desk.go("curriculum", {"shelf": "bible"})
	await shot("25_bible")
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


## What Anna's garden would have kept by day 20: {lesson: [times, alone, first, last, days]}.
func _done() -> Dictionary:
	var out := {}
	var rows := {"share_seeds": [2, 2, 3, 19, 2], "home_table": [3, 2, 1, 9, 3], "mill_flour": [1, 0, 17, 17, 1], "garden_bean_row": [2, 1, 4, 16, 2], "market_labels": [1, 1, 6, 6, 1], "good_samaritan": [2, 2, 7, 18, 2], "sower": [1, 1, 12, 12, 1]}
	for id: String in rows:
		if Content.get_activity(id):
			var r: Array = rows[id]
			out[id] = {"times": r[0], "alone": r[1], "level": "younger", "first": r[2], "last": r[3], "days": r[4], "known": true}
	return out


func _press(name_of: String) -> void:
	var b := desk.find_child(name_of, true, false) as Button
	if b:
		b.pressed.emit()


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
	plan.note_down("scripture", "The Good Samaritan (Luke 10:25-37)", "", Dates.add(Dates.today(), -6))
	plan.note_down("offline", "Planted beans on the windowsill")
	papers.add_unit({"title": "Our river walk", "shelf": "Spring", "lessons": [{"title": "Walk to the river"}, {"lesson": "road_letter"}]})
	desk.keep()
	desk.keep_papers()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func scrolled(name_of: String, to: int) -> void:
	await _frames(3) # a new page finds its height first
	(desk.content.get_node("FitScroll") as ScrollContainer).scroll_vertical = to
	await _frames(2)
	await shot(name_of)


func shot(name_of: String) -> void:
	if not only.is_empty() and not Array(only).any(func(o: String) -> bool: return name_of.contains(o)):
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name_of + tag + ".png"))
