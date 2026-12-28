extends "res://tools/village_walk.gd"
## A throwaway book. Exercise the same tablet controls with several memories
## from a single day, plus enough older entries to turn the page.
## godot --fixed-fps 30 --resolution 1024x768 res://tools/scrapbook_walk.tscn -- --out=/tmp/book
var book: JournalPanel


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--out="):
			out = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	Settings.persist = false
	Settings.set_value("reduced_motion", "--still" in args)
	if "--large" in args:
		Settings.set_value("text_scale", 1.4)
	SaveService.path = "user://scrapbook_walk/garden.json"
	await _wait(4)
	Days.start_day(1)
	Journal.add("invitation", "Dear friend, shall we plant a garden?", "first_letter")
	Journal.add("found", "I met the little lamb.", "pet_lamb")
	Days.current_day = 2
	Journal.add("work", "I gave Miss Miriam flowers.", Gifts.journal_key("Miss Miriam") + "_2", {"flowers":3,"blooms":["sunflower","poppy","sweetpea"]})
	Journal.add("work", "I told the story of the storm.", "calming_storm")
	Journal.add("found", "I saw a bluebird at its nest.", "bluebird_eggs")
	Journal.add("work", "I led the parade.", "parade_2")
	Journal.add("work", "I found all three friends in the village!", "hide_seek_2")
	Journal.add("work", "I used the hammer to make a little house.", "workshop_birdhouse", {"stamp":"hammer"})
	book = JournalPanel.new()
	book.theme = UiStyle.build_theme(UiStyle.text_scale())
	add_child(book)
	book.show_journal(false, {}, true)
	await _wait(10)
	await _shot("shelf")
	var grid := book._page.get_child(0)
	_check(grid.get_child_count() == 6, "six recent pictures")
	await _press(grid.get_child(0))
	await _shot("work")
	_check(book._album and not book._shelf and book._index == 7, "Open exact picture")
	await _press(book._next)
	_check(book._index == 6, "Right reads the next picture")
	await _press(book._prev)
	_check(book._index == 7 and not book._prev.has_focus(), "Left returns to the birdhouse")
	await _press(book._found_button)
	await _press(book._page.get_child(0).get_child(4))
	await _shot("story")
	_check(book._spoken_page().contains("storm"), "Open the storm")
	await _press(book._found_button)
	_check(book._choose_title.size.y < 90 and not book._scroll.get_v_scroll_bar().visible, "The heading and six choices fit")
	await _press(book._next)
	_check(book._page.get_child(0).get_child_count() == 2 and book._next.disabled and not book._next.has_focus(), "Right reaches two earlier pictures")
	await _shot("second")
	await _press(book._page.get_child(0).get_child(1))
	await _press(book._found_button)
	_check(book._page.get_child(0).get_child_count() == 2, "Back to the short last sheet")
	await _press(book._prev)
	_check(book._page.get_child(0).get_child_count() == 6, "Newest pictures again")
	await _press(book._tabs.get_node("Section_friends"))
	await _shot("friends")
	_check(book._section == "friends" and book._pages().size() == 4, "Find animals, play and gifts together")
	await _press(book._page.get_child(0).get_child(0))
	await _shot("peek")
	_check(book._spoken_page().contains("three friends"), "Open hide-and-seek")
	await _press(book._found_button)
	_check(book._shelf and book._section == "friends" and book._tabs.get_node("Section_friends").button_pressed, "Back to the same group")
	await _press(book._tabs.get_node("Section_stories"))
	_check(book._pages().size() == 2 and book._section == "stories", "Find the storm and a letter")
	await _press(book._album_button)
	_check(not book._album and Journal.entries().size() == 8, "Journal intact")
	var postcard := book._page.find_child("OpenMemory", true, false) as Button
	if postcard:
		await _press(postcard)
		_check(book._album and not book._shelf and book._index == 2, "The first postcard opens the gift for Miss Miriam")
		await _press(book._album_button)
	else:
		_check(false, "Missing the daily journal postcard")
	await _press(book._print_button)
	_check(book._album and not book._shelf and book._index == 7, "The print opens the birdhouse")
	await _press(book._album_button)
	await _press(book._album_button)
	_check(book._shelf and book._tabs.visible and book._prev.disabled, "My scrapbook opens at the picture groups")
	Days.current_day = 3
	Journal.add("work", "I led the parade again.", "parade_3")
	await _press(book._tabs.get_node("Section_friends"))
	var again := book._page.get_child(0)
	var recent: Label = again.get_child(0).get_node("Day")
	var older: Label = again.get_child(2).get_node("Day")
	_check(recent.text == "Day 3" and older.text == "Day 2" and recent.get_visible_line_count() == 1 and older.get_visible_line_count() == 1, "Tell two visits apart on the same page")
	await _shot("return")
	print("BOOK ", "failed" if failed else "passed")
	get_tree().quit(1 if failed else 0)


func _press(button: Control) -> void:
	if not button.is_visible_in_tree():
		_check(false, "Missing " + button.name)
		return
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = get_viewport().get_final_transform() * button.get_global_rect().get_center()
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(2)
	await _wait(7)
