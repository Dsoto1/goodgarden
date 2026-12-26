extends "res://tests/test_runner.gd"
## One of the groups that walk about in a garden (tests/<name>.gd with
## `run(suite, main)`), on its own, in seconds. The whole suite is still what
## counts.
##   godot --headless --fixed-fps 60 --path . res://tests/one_group.tscn -- animal_lives --day=20

const Trial := preload("res://scripts/trial_garden.gd")


func _ready() -> void:
	OS.low_processor_usage_mode_sleep_usec = 1
	Settings.persist = false
	Settings.set_value("reduced_motion", true)
	Settings.set_value("bedtime_prayer", false)
	SaveService.path = "user://one_group/garden.json"
	SaveService.delete_save()
	var day := 20
	var groups := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--day="):
			day = int(arg.substr(6))
		else:
			groups.append(arg)
	var main: Main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(5)
	SaveService.new_game()
	Trial.grow(day, false, {"player.name": "Fern"})
	SaveService.save_game()
	main.continue_game()
	await frames(20)
	for panel in get_tree().root.find_children("*", "ModalPanel", true, false):
		(panel as ModalPanel).close()
	await frames(5)
	for name in groups:
		_current = name
		var before := _checks
		await load("res://tests/%s.gd" % name).run(self, main)
		print("%s: %d checks" % [name, _checks - before])
	print("\n%d checks, %d failure(s)" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)
