extends "res://tools/village_walk.gd"
## Disposable save, low scenery and screen touches. Use a fresh XDG_DATA_HOME.
## godot --fixed-fps 30 --resolution 1024x768 res://tools/picture_walk.tscn -- --out=/tmp/pages [--large] [--still] [--orchard]
var main: Main


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--out="):
			out = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	Settings.persist = false
	Settings.set_value("read_aloud", false)
	Settings.set_value("reduced_motion", "--still" in args)
	Settings.set_value("scenery_quality", "low")
	if "--large" in args:
		Settings.set_value("text_scale", 1.6)
	SaveService.path = SaveService.DEFAULT_PATH
	if DirAccess.dir_exists_absolute("user://saves"):
		push_error("Use a fresh data directory")
		get_tree().quit(1)
		return
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(6)
	main.start_new_game()
	await _wait(130)
	world = main.world
	Days.start_day(6)
	await _wait(30)
	for c in main.find_children("*", "ModalPanel", true, false):
		c.close()
	await _wait(10)
	for id in ["home", "village", "chapel", "garden"]:
		Discovery.discover(id)
	await _stand(1, 5)
	await _saturday()
	await _books()
	if not "--pages" in args:
		await _map()
		await _parents()
	print("PICTURES ", "failed" if failed else "passed")
	get_tree().quit(1 if failed else 0)


func _map() -> void:
	Discovery.discover("coast")
	var bird := main.get_node("GuideBird") as GuideBird
	main.open_map()
	await _wait(12)
	var m := main._overlay_root.get_child(-1) as MapPanel
	await _shot("valley")
	var start := world.player.global_position
	for id: String in ["fish", "mill", "bridge", "sheep"]:
		await _press(m._badges[id])
		_check(m._selected == id and m._walk.visible and not m._path.prints.is_empty() and not m.content.has_node("FitScroll"), "See a way to %s" % id)
		if id in ["fish", "sheep"]:
			await _shot(id)
	_check(start == world.player.global_position and not bird.is_leading(), "Only look until asked")
	await _press(m._walk)
	await _wait(25)
	_check(bird.active_landmark() == "sheep", "Ask for a walk")
	await _shot("way")
	main.open_map()
	await _wait(9)
	m = main._overlay_root.get_child(-1) as MapPanel
	_check(m._selected == "sheep" and m._walk.visible, "Reopen to stop")
	await _press(m._walk)
	_check(bird.active_landmark().is_empty(), "Stop the walk")
	Settings.set_value("guide_bird", false)
	main.open_map()
	await _wait(9)
	m = main._overlay_root.get_child(-1) as MapPanel
	await _press(m._badges.fish)
	_check(m._selected == "fish" and not m._walk.visible, "Look without a guide")
	await _press(m._toggle)
	_check(m._wide and not m._walk.visible, "Visit the wider world")
	await _shot("wide")
	await _press(m._toggle)
	_check(not m._wide and m._selected == "", "Back to the valley")
	await _press(m.find_child("MyGarden", true, false))
	await _wait(36)
	_check(not is_instance_valid(m) and start.distance_to(world.player.global_position) > 1.0, "Travel to my garden")
	Settings.set_value("guide_bird", true)


func _parents() -> void:
	SaveService.save_game()
	main.open_parents()
	var parent := main._overlay_root.get_child(-1) as ParentPanel
	parent._show_page()
	await _wait(12)
	var desk := parent.academy as Control
	await _shot("parents")
	await _press(desk.find_child("ViewProgress", true, false))
	_check(desk._at.id == "progress", "Open the real report")
	await _shot("progress")
	desk.go("home")
	await _wait(8)
	if "--orchard" in OS.get_cmdline_user_args():
		await _press(desk.page.find_child("Orchard", true, false))
		await _opened_sample()
		var page := main._overlay_root.get_child(-1) as ModalPanel
		if not page or not page.has_method("at_front") or not page.at_front():
			_check(false, "Open the sample book")
			return
		var front: Control = page.front
		_check(front.screen == "meadow", "Open the sample book")
		await _shot("orchard")
		await _press(front._mat.get_node_or_null("Shelf_math"))
		_check(front.screen == "branch" and front._shelf == "math", "Open Math")
		await _shot("math")
		await _press(front._mat.get_node_or_null("Group0"))
		_check(front.screen == "group" and front._mat.has_node("Skill0"), "Find a skill in Math")
		await _shot("numbers")
		await _press(front._mat.get_node_or_null("Back"))
		_check(front.screen == "branch" and front._shelf == "math", "Back to Math")
		await _press(front._mat.get_node_or_null("Back"))
		_check(front.screen == "meadow" and not page.has_method("show_wide"), "Back to the book without a map")
		return
	await _press(desk.page.find_child("AnyDay", true, false))
	var sample := main._overlay_root.get_child(-1) as ModalPanel
	_check(sample and sample.has_method("show_chapters") and SaveService.active_slot() == 1, "Choose a chapter without changing gardens")
	await _shot("sample")
	if not sample or not sample.has_method("show_chapters"):
		return
	_fits(sample, "First nine chapters")
	await _press(sample.find_child("Later", true, false))
	_fits(sample, "Last nine chapters")
	await _shot("later")
	await _press(sample.find_child("Chapter239", true, false))
	_check(sample._day == 239, "Reach the final chapter")
	_fits(sample, "Final chapter")
	await _press(sample._button_rows[0].get_child(0))
	await _press(sample.find_child("Earlier", true, false))
	await _press(sample.find_child("Chapter99", true, false))
	_fits(sample, "Light in the Dark")
	await _shot("morning")
	_check(is_instance_valid(sample._open), "Choose morning or evening")
	await _press(sample._open)
	await _opened_sample()
	_check(Days.current_day == 99 and Invitations.has_unread(), "Try day 99 with a fresh letter")


func _fits(page: ModalPanel, title: String) -> void:
	_check(not page.content.has_node("FitScroll") and page.content.size.x <= 932, "%s fits (%s)" % [title, page.content.size])


func _opened_sample() -> void:
	for i in 1800:
		if not main._opening_garden:
			break
		await _wait(1)
	await _wait(60)
	var original := SaveService.garden_data(1)
	_check(SaveService.active_slot() == SaveService.TRIAL and int(original.days.current_day) == 6 and int(original.world.get("home.hens_fed_day", -1)) == 6, "Sample leaves the child's Saturday and work in place")


func _press(button: Control) -> void:
	if not button or not button.is_visible_in_tree():
		_check(false, "Missing button")
		return
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = get_viewport().get_final_transform() * button.get_global_rect().get_center()
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(2)
	await _wait(7)


func _saturday() -> void:
	main.open_saturday()
	await _wait(9)
	var plan := main._overlay_root.get_child(-1) as SaturdayPanel
	_check(plan != null, "Plan a free Saturday")
	if not plan:
		return
	var first := "home.hens_fed_day"
	var last := "play.fished_day"
	await _press(plan._cards[first])
	await _press(plan._cards[SaturdayPlan.MUSIC])
	await _press(plan._stops[1])
	await _press(plan._cards[last])
	_check(plan._picks == [first, last] and not plan.content.has_node("FitScroll"), "Change the second stop without scrolling")
	await _shot("plan")
	await _press(plan._roam)
	_check(SaturdayPlan.current().is_empty() and SaturdayPlan.picks() == [first, last], "Tap the butterfly to play freely")
	WorldState.set_fact(first, Days.current_day)
	main.open_saturday()
	await _wait(7)
	plan = main._overlay_root.get_child(-1) as SaturdayPanel
	if plan:
		await _shot("after")
		await _press(plan._go)
		_check(SaturdayPlan.current().get("fact") == last, "Continue with the fish")
		main.get_node("GuideBird").hide_now()
		SaturdayPlan.choose([], "")


func _books() -> void:
	var panel := BookPanel.new()
	main.add_overlay(panel)
	panel.show_shelf()
	await _wait(10)
	await _press(panel.find_child("Book_psalm_23", true, false))
	await _press(panel.find_child("Next", true, false))
	await _shot("plain")
	await _press(panel.find_child("Shelf", true, false))
	panel.close()
	await _wait(4)
	var thread := [0, 3, 4, 1, 5, 2]
	preload("res://scripts/ui/visit_pages.gd").remember(57, thread)
	panel = BookPanel.new()
	main.add_overlay(panel)
	panel.show_shelf()
	await _wait(10)
	await _shot("shelf")
	await _press(panel.find_child("Book_psalm_23", true, false))
	var tab := panel.find_child("Bookmark", true, false) as BookPanel.Bookmark
	_check(tab and tab.design == thread and panel.page() == 1, "Resume reading with the child's six colours")
	await _shot("reading")
	await _press(panel.find_child("StartOver", true, false))
	_check(panel.page() == 0, "Start over")
	await _press(panel.find_child("Shelf", true, false))
	await _press(panel.find_child("Book_creation", true, false))
	for i in panel.page_count():
		_check(not panel.content.has_node("FitScroll"), "Creation page %d fits" % (i+1))
		if i == 4 or i == panel.page_count() - 1:
			await _shot("creation%d" % i)
		await _press(panel.find_child("Next", true, false))
	_check(panel.find_child("Book_creation", true, false) != null and panel.find_child("Bookmark", true, false) == null, "Finish and put the book away")
	panel.close()
	await _wait(4)
