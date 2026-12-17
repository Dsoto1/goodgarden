extends RefCounted
## Exercise the real pause and exit paths while the playthrough has a garden
## open. Use a separate scratch slot so failure tests cannot touch its save.


static func run(t: Node, main: Main) -> void:
	var reminder: int = Settings.get_value("session_minutes")
	Settings.apply_stored(JSON.parse_string(JSON.stringify({"session_minutes": 30})))
	t.eq(Settings.get_value("session_minutes"), 30, "a rest reminder survives a JSON round trip")
	var elapsed := main._play_seconds
	var reminded := main._rest_reminded
	main._play_seconds = 1799.0
	main._rest_reminded = false
	GameState.push_mode(GameState.Mode.MENU)
	main._process(2.0)
	GameState.pop_mode(GameState.Mode.MENU)
	t.eq(main._play_seconds, 1799.0, "menu time is excluded from active play")
	GameState.push_mode(GameState.Mode.ACTIVITY)
	main._process(2.0)
	GameState.pop_mode(GameState.Mode.ACTIVITY)
	t.check(not main._rest_reminded and main._play_seconds >= 1800.0, "work counts toward a break without interrupting it")
	main._process(0.0)
	var card := main._overlay_root.get_child(-1) as ConfirmCard
	t.check(main._rest_reminded and card != null, "the reminder waits for free play")
	if card:
		card.close()
	main._play_seconds = elapsed
	main._rest_reminded = reminded
	Settings.set_value("session_minutes", reminder)
	await t.frames()

	var original_path := SaveService.path
	SaveService.path = original_path + ".review"
	SaveService.delete_save()
	main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	t.check(SaveService.has_save(), "putting the app to sleep saves an open garden")
	var before := FileAccess.get_file_as_bytes(SaveService.path)
	var saved: Dictionary = JSON.parse_string(before.get_string_from_utf8())
	t.eq(int(saved["days"]["current_day"]), Days.current_day, "the checkpoint has the current day")
	t.check(saved["player"].has("position"), "the checkpoint includes the child")

	# A directory in the temporary file's place blocks the write even on
	# systems where a test process can write to read-only files.
	var blocked := SaveService.path + ".tmp"
	var made := DirAccess.make_dir_absolute(blocked)
	t.check(made == OK, "created the test's blocked write")
	if made == OK:
		main.quit_to_title()
		await t.frames()
		t.check(main.world != null, "a failed save keeps the garden open")
		t.check(is_instance_valid(main._save_problem), "the player can retry a failed save")
		t.check(FileAccess.get_file_as_bytes(SaveService.path) == before, "a failed write preserves the last garden")
		DirAccess.remove_absolute(blocked)
		if is_instance_valid(main._save_problem):
			main._save_problem.close()
			await t.frames()
		t.check(SaveService.save_game(), "saving works again when space is available")
		t.check(not FileAccess.file_exists(blocked), "saving leaves just the garden file")

	var partial := FileAccess.open(SaveService.path, FileAccess.WRITE)
	partial.store_string(JSON.stringify({"schema_version": SaveService.SCHEMA_VERSION}))
	partial.close()
	var day := Days.current_day
	t.check(not SaveService.load_game(), "an incomplete garden is refused")
	t.eq(Days.current_day, day, "refusing a damaged garden keeps the current day")
	saved["player"]["position"] = [1, 2]
	t.check(SaveService.migrate(saved).is_empty(), "a broken position cannot reach the world")
	SaveService.delete_save()
	SaveService.path = original_path
