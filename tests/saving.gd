extends RefCounted
## Saving by itself, saying so, and taking a garden to another device
## (Main, Hud, scripts/ui/garden_safety.gd, scripts/kept_text.gd).

const Backup := preload("res://scripts/garden_backup.gd")
const Page := preload("res://scripts/ui/garden_safety.gd")


static func run(suite: Node, main: Main) -> void:
	_same_text(suite)
	_family_choices(suite)
	await _by_itself(suite, main)
	await _copies(suite, main)
	await _typing(suite, main)


## The quick way to write a save gives the very file the plain way gives.
static func _same_text(suite: Node) -> void:
	var journal := Journal.to_save()
	var notes := Observations.to_save()
	var same := func() -> bool: return SaveService.save_text() == JSON.stringify(SaveService.snapshot())
	var numbered := SaveService.snapshot()
	numbered["revision"] = 41
	suite.check(same.call() and SaveService.save_text(41) == JSON.stringify(numbered), "a save's text is the snapshot's, letter for letter")
	Journal.add("found", "Grün \"und\" 𝄞\nzwei", "test.text", {"flowers": 2})
	Observations.record("retold", "garden_bean_row", {"seconds": 5})
	suite.check(same.call() and "test.text" in SaveService.save_text(), "new pages are added")
	Journal.entries()[0]["text"] = "changed"
	suite.check(same.call(), "an old page that changed is written anew")
	for i in Observations.MAX_ENTRIES:
		Observations.record("activity_started", "bean %d" % i)
	suite.check(same.call() and Observations.entries().size() <= Observations.MAX_ENTRIES and Observations.entries().back().activity == "bean %d" % (Observations.MAX_ENTRIES - 1), "a full book of notes lets go of the oldest")
	Journal.from_save([])
	suite.check(same.call(), "and an empty journal is written as one")
	Journal.from_save(journal)
	Observations.from_save(notes)


## A choice in the settings is on the device before a page can close.
static func _family_choices(suite: Node) -> void:
	var newer := JSON.stringify({"format": Settings.FORMAT, "text_size": "large"})
	var older := JSON.stringify({"format": Settings.FORMAT, "text_size": "normal"})
	suite.eq(Settings.newest(newer, older).get("text_size"), "large", "the browser's quick copy of the settings counts")
	suite.eq(Settings.newest("", older).get("text_size"), "normal", "without one the file does")
	suite.eq(Settings.newest("{ cut off", older).get("text_size"), "normal", "and in place of a broken one")
	suite.check(Settings.newest("", "[1]").is_empty(), "nothing readable is a fresh start")
	suite.check("removeItem" in Settings.WEB, "a full browser drops the quick copy rather than keep an old one")


static func _by_itself(suite: Node, main: Main) -> void:
	var saves := [0]
	var count := func(_path: String) -> void: saves[0] += 1
	var hud := main.hud
	SaveService.autosave()
	SaveService.saved.connect(count)
	# A long walk, with nothing done on it.
	var player := main.world.player
	main._unsaved_walk = Main.WALK_SECONDS
	main._save_walk(0.1)
	suite.check(saves[0] == 0 and main._unsaved_walk == 0.0, "standing about writes nothing")
	main._saved_at = player.global_position + Vector3(9, 0, 0)
	main._save_walk(Main.WALK_SECONDS - 1.0)
	suite.eq(saves[0], 0, "a walk isn't saved at every step")
	player.velocity = Vector3(2, 0, 0)
	main._save_walk(2.0)
	suite.eq(saves[0], 0, "nor while the child is running")
	player.velocity = Vector3.ZERO
	main._save_walk(0.1)
	suite.check(saves[0] == 1 and main._saved_at.is_equal_approx(player.global_position), "it is saved when they stop")
	main._saved_at += Vector3(9, 0, 0)
	player.velocity = Vector3(2, 0, 0)
	main._save_walk(Main.WALK_SECONDS + 31.0)
	player.velocity = Vector3.ZERO
	suite.eq(saves[0], 2, "or after a while if they never do")
	# No room on the device: say so once, not at every step after it.
	var path := SaveService.path
	SaveService.path = "/proc/none/save.json"
	main._saved_at += Vector3(9, 0, 0)
	main._save_walk(Main.WALK_SECONDS + 1.0)
	suite.check(is_instance_valid(main._save_problem) and main._unsaved_walk == 0.0, "a save that fails says so, and is tried again a minute later")
	main._save_problem.close()
	SaveService.path = path
	await suite.frames(2)
	SaveService.autosave()
	saves[0] = 2
	# The page put away: another app, the lock screen, a closed tab.
	main._save_before_sleep()
	suite.eq(saves[0], 3, "putting the page away saves")
	main._opening_garden = true
	main._save_before_sleep()
	main._opening_garden = false
	suite.eq(saves[0], 3, "but not a garden that is still opening")
	# Work just finished: the view lingers on it a moment before the garden
	# is back. A child may close the page right then.
	var mode := GameState.mode()
	GameState.reset(GameState.Mode.TRANSITION)
	WorldState.set_fact("test.lingered", true)
	await suite.frames(2)
	suite.check(saves[0] == 4 and "test.lingered" in FileAccess.get_file_as_string(SaveService.path), "what changes while the view lingers is saved at once")
	GameState.reset(mode)
	WorldState.clear_fact("test.lingered")
	await suite.frames(2)
	# The sign.
	GameState.reset(GameState.Mode.EXPLORE)
	hud.refresh()
	hud._saved_wait = 0.0
	SaveService.autosave()
	suite.check(hud._saved.visible and hud._saved.get_global_rect().end.y <= hud._tiles.get_global_rect().position.y, "a small sign says the garden was saved, clear of the buttons")
	await suite.wait(2.4) # it stays a moment, then fades
	suite.check(not hud._saved.visible, "and goes away again")
	SaveService.autosave()
	suite.check(not hud._saved.visible, "it doesn't come back at every save")
	# The pause menu.
	saves[0] = 0
	main.open_pause()
	await suite.frames()
	var pause: PauseMenu = _open(main, PauseMenu)
	suite.check(saves[0] == 1 and _reads(pause, "Garden saved"), "pausing saves, and says so")
	(pause.find_child("Copy", true, false) as Button).pressed.emit()
	await suite.frames()
	var gate: ParentPanel = _open(main, ParentPanel)
	suite.check(gate != null and _open(main, Page) == null, "a copy is a grown-up's business")
	gate._hold.held.emit()
	await suite.frames()
	var page: Control = _open(main, Page)
	suite.check(page != null and _button(page, "Save a copy") != null and _button(page, "Bring in a garden") == null and _button(page, "Go to the main menu") != null, "in a garden the page saves copies, and shows the way to bring one in")
	page.close()
	await suite.frames()
	SaveService.saved.disconnect(count)


static func _copies(suite: Node, main: Main) -> void:
	# Real spots, in the tests' own folder: refuse to run over anything.
	for slot in range(1, SaveService.GARDENS + 1):
		if not SaveService.garden_info(slot).is_empty():
			suite.check(false, "the tests' garden spots are empty")
			return
	var path := SaveService.path
	var active := Settings.garden_active
	var name: Variant = WorldState.get_fact("player.name")
	for child: String in ["Fern", "Robin"]:
		SaveService.path = SaveService.garden_path(1 if child == "Fern" else 2)
		WorldState.set_fact("player.name", child)
		SaveService.save_game()
	Settings.garden_active = false # as in the main menu
	var page := Page.new()
	main.add_overlay(page)
	page.show_home()
	suite.check(_button(page, "Bring in a garden") != null and _button(page, "Save a copy") != null, "both are one tap away")
	page._choose_copy()
	suite.check(_button(page, "All of them") != null and _button(page, "Fern  ·  Day %d" % Days.current_day) != null, "with more gardens a grown-up chooses which go in")
	var both: Array = page._gardens()
	suite.eq(both.map(func(g: Dictionary) -> int: return g.slot), [1, 2], "every garden here can be copied")
	var broken := FileAccess.open(SaveService.garden_path(3), FileAccess.WRITE)
	broken.store_string("{ not a garden")
	broken.close()
	page._choose_copy()
	suite.check(page._gardens().size() == 2 and _reads(page, "could not be read, and are not in it: 1"), "a garden that can't be read is not left out in silence")
	page._handed_over("saved")
	suite.check(_reads(page, "Copy saved") and _reads(page, "not in it: 1"), "nor once the copy is made")
	DirAccess.remove_absolute(SaveService.garden_path(3))
	page._choose_copy()
	page._handed_over("cancelled")
	suite.check(_reads(page, "No copy was made."), "a cancelled share sheet is said")
	page._preview("not a garden")
	suite.check(_reads(page, "Nothing was changed") and SaveService.garden_info(3).is_empty(), "a wrong file changes nothing")
	page._preview(Backup.pack(both.map(func(g: Dictionary) -> Dictionary: return g.data)))
	suite.check(_button(page, "Robin  ·  Day %d" % Days.current_day) != null, "a file with two gardens asks which")
	var shared: Dictionary = LearningPlan.family()
	LearningPlan.keep_family({})
	var robin: Dictionary = both[1].data.duplicate(true)
	robin.world[LearningPlan.FACT] = JSON.stringify({"items": [{"id": "i1", "title": "Knead", "state": "planned", "unit": "u4", "theme": "Bread"}]})
	page._preview(Backup.pack([robin], {"units": [{"id": "u4", "title": "Bread", "lessons": [{"title": "Knead"}]}]}))
	_button(page, "Bring it in").pressed.emit()
	var info := SaveService.garden_info(3)
	var kept: Dictionary = LearningPlan.family()
	suite.check(kept.units.size() == 1 and kept.units[0].title == "Bread" and _reads(page, "in the Parent Academy"), "with the units its plan speaks of")
	suite.eq(JSON.parse_string(SaveService.garden_data(3).world[LearningPlan.FACT]).items[0].unit, kept.units[0].id, "under the name they have here")
	LearningPlan.keep_family(shared)
	suite.check(info.get("name") == "Robin" and page.restored and _reads(page, "is here now"), "a garden comes in, into an empty spot")
	suite.check(SaveService.garden_info(1).get("name") == "Fern" and SaveService.garden_info(2).get("name") == "Robin", "beside the ones that were here")
	var opened := []
	page.open_garden.connect(func(slot: int) -> void: opened.append(slot))
	_button(page, "Open this garden").pressed.emit()
	suite.eq(opened, [3], "and opens straight away")
	for slot: int in [1, 2, 3]:
		SaveService.path = SaveService.garden_path(slot)
		SaveService.delete_save()
	SaveService.path = path
	Settings.garden_active = active
	if name == null:
		WorldState.clear_fact("player.name")
	else:
		WorldState.set_fact("player.name", name)
	await suite.frames()


## Names, letters and the PIN on a tablet: a real text box lies over each of
## the game's fields (scripts/web_typing.gd; the box itself is the browser's).
static func _typing(suite: Node, main: Main) -> void:
	var typing := preload("res://scripts/web_typing.gd").new()
	main.add_child(typing)
	var page := Page.new()
	main.add_overlay(page)
	page._setup()
	await suite.frames(3)
	var fields := page.find_children("*", "LineEdit", true, false)
	var first: LineEdit = fields[0]
	var id := first.get_instance_id()
	var scale := first.get_viewport().get_screen_transform().get_scale().x
	suite.check(fields.size() == 2 and typing._fields.size() == 2 and typing.place_of(first).size.is_equal_approx(first.size * scale), "each field gets a box of its own size")
	var heard := []
	first.text_changed.connect(func(words: String) -> void: heard.append(words))
	first.text_submitted.connect(func(words: String) -> void: heard.append("enter " + words))
	typing.hear(id, "focus", "", 0)
	typing.hear(id, "text", "0135", 4)
	typing.hear(id, "enter", "", 0)
	suite.check(first.has_focus() and first.text == "0135" and first.caret_column == 4 and heard == ["0135", "enter 0135"], "what is typed in the box is typed in the game")
	var parent := first.get_parent()
	parent.remove_child(first)
	suite.check(not typing._fields.has(id), "a field that goes takes its box along")
	parent.add_child(first)
	await suite.frames(2)
	suite.check(typing._fields.has(id) and not typing._fields[id].is_empty(), "one that only moved gets it back")
	var above := ModalPanel.new()
	main.add_overlay(above)
	above.open()
	await suite.frames(2)
	suite.check(typing._fields[id].is_empty(), "nor may its box lie on top of another page")
	above.close()
	await suite.frames(2)
	suite.check(not typing._fields[id].is_empty(), "the box is back when that page closes")
	first.hide()
	await suite.frames(2)
	typing.hear(id, "text", "9", 1)
	suite.check(typing._fields[id].is_empty() and first.text == "0135", "a hidden field has no box to touch")
	page.close()
	typing.queue_free()
	await suite.frames(2)


static func _open(main: Main, kind: Script) -> Control:
	for c in main._overlay_root.get_children():
		if not c.is_queued_for_deletion() and is_instance_of(c, kind):
			return c
	return null


static func _button(page: Control, words: String) -> Button:
	for b: Button in page.find_children("*", "Button", true, false):
		if b.text == words and not b.is_queued_for_deletion():
			return b
	return null


static func _reads(page: Control, words: String) -> bool:
	return page.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return words in l.text and l.visible)
