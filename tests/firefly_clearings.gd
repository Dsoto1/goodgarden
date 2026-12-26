extends RefCounted
## Check the points used to build the batch. The dummy renderer does not
## store per-instance custom data for readback. Then visit each spot.
## No scene timer or renderer is needed to test the moment of discovery.

const DayLight := preload("res://scripts/world/day_light.gd")


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var lights := world.fireflies
	var player := world.player
	var before := player.global_transform
	var day := Days.current_day
	var entries := Journal.to_save()
	var mood := world.mood
	var still: bool = Settings.get_value("reduced_motion")
	var path := SaveService.path
	SaveService.path += ".fireflies"
	world.set_mood("outdoor")
	Settings.set_value("reduced_motion", false)
	suite.check(not lights.visible and not lights.is_processing(), "no daytime firefly processing")
	suite.check(lights.multimesh.instance_count == 90 and lights.get_child_count() == 0, "the three clearings share one batch")
	var column := 0
	var left := 0
	var right := 0
	for i in lights.DOTS:
		var dot := lights._point(2, i)
		if is_zero_approx(dot.x):
			column += 1
		elif is_equal_approx(dot.y, 0.455):
			if dot.x < 0.0:
				left += 1
			else:
				right += 1
	suite.check(column == 18 and left == 6 and right == 6, "a cross with a high crossbar over the prayer garden")
	world.set_evening(1.0)
	player.teleport(Vector3(29, 0, 9), 0)
	lights._process(0.2)
	suite.check(lights.is_processing() and not lights.visible, "a distant evening view draws no pictures")
	for site in 3:
		player.teleport(lights.CENTRES[site] * Vector3(1, 0, 1) + Vector3.BACK, 0)
		lights._process(0.3)
		player.position.x += 0.6
		lights._process(0.8)
		suite.check(lights.visible and lights._shapes[site] == 0.0 and not Journal.has_entry("found", lights.MEMORIES[site]), "walking through clearing %d does not claim a discovery" % site)
		if site == 2:
			var prayer := world.get_node("PrayerGarden")
			prayer._visit()
			prayer._sit(main._overlay_root.get_node("PrayerGardenPanel"))
			for step in 30:
				lights._process(0.1)
			suite.check(lights.at_bench and lights._shapes.z == 1.0 and not Journal.has_entry("found", lights.MEMORIES[2]), "the seated cross is visible and quiet time stays private")
			main._overlay_root.get_child(-1).pressed.emit()
			lights._process(0.1)
			suite.check(not Journal.has_entry("found", lights.MEMORIES[2]), "standing up never logs a quiet visit")
			player.position.x += 6.0
			lights._process(1.0)
			player.position.x -= 6.0
			suite.check(not lights.at_bench and player.model.visible and GameState.is_exploring(), "standing up restores the child and exploration")
		for step in 30:
			lights._process(0.1)
		suite.check(lights._shapes[site] == 1.0 and Journal.has_entry("found", lights.MEMORIES[site]), "pausing reveals and records picture %d" % site)
	world.set_mood("chapel")
	suite.check(not lights.visible and not lights.is_processing(), "the lights stay outside the chapel")
	world.set_mood("outdoor")
	Settings.set_value("reduced_motion", true)
	lights._process(0.6)
	suite.check(lights._shapes.z == 1.0 and lights._ink.get_shader_parameter("still") and Journal.entries().size() == entries.size() + 3, "a steady cross is available without repeating the memory")
	for date in [7, 110]:
		Days.current_day = date
		world._start_morning(date)
		world.set_evening(1.0)
		suite.check(not lights.is_processing(), "no fireflies on wet or wintry nights")
	Days.current_day = 6
	world._start_morning(6)
	var free := DayLight.daylight(true)
	suite.check(world.free_play == 0.0, "a Saturday without work is free from the morning on")
	GameState.push_mode(GameState.Mode.MENU)
	world._process(free)
	GameState.pop_mode(GameState.Mode.MENU)
	suite.check(world.free_play == 0.0, "menus do not spend a free afternoon")
	var garden := world.get_node("PrayerGarden") as Node3D
	player.teleport(garden.global_position + Vector3.BACK, 0)
	garden._visit()
	garden._sit(main._overlay_root.get_child(-1) as ModalPanel)
	world._process(free + DayLight.SUNSET)
	suite.check(world.evening == 1.0 and DayLight.kept(6) == free + DayLight.SUNSET and lights.at_bench, "Saturday gets a sunset even while the child sits")
	world.set_evening(1.0)
	lights._process(1.1)
	suite.check(lights._shapes.z == 1.0 and AudioService._cricket_level == -6.0, "crickets and a cross come to the child who sat down in daylight")
	main._stand_button.pressed.emit()
	world._start_morning(6)
	suite.check(world.evening == 1.0 and lights.is_processing(), "a returning child still has the free evening")
	WorldState.clear_fact(DayLight.PLAYED)
	Days.current_day = day
	Journal.from_save(entries)
	player.global_transform = before
	world.set_mood(mood)
	Settings.set_value("reduced_motion", still)
	world._start_morning(day)
	suite.check(world.evening == 0.0 and not lights.is_processing(), "new day ends the light show")
	SaveService.path = path
