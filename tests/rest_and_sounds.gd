extends RefCounted
## Follow the child through actual zones. A seat should change only the
## visible pose and camera, leaving the walking position safe to save.


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var player := world.player
	var start := player.global_transform
	var before := SaveService.snapshot()
	var path := SaveService.path
	SaveService.path += ".rest"
	var still: bool = Settings.get_value("reduced_motion")
	var evening := world.evening
	Days.start_day(6)
	var bench := world.get_node("PrayerGarden") as Node3D
	player.teleport(bench.global_position + Vector3.BACK * 1.2, 0)
	await suite.frames(5)
	suite.check(world.sounds.place == "prayer_garden" and main.music._arriving.is_empty(), "the outdoor prayer bench has its own quiet area")
	world.set_evening(world.fireflies.DUSK - 0.01)
	suite.check(AudioService.current_ambience() == "boughs" and AudioService._cricket_level == -80.0, "the leaves are still audible before dusk")
	world.set_evening(world.fireflies.DUSK)
	suite.check(world.fireflies.is_processing() and AudioService._crickets.playing and AudioService._cricket_level == -6.0, "crickets rise with the first fireflies")
	world.set_mood("chapel")
	suite.check(AudioService.current_ambience() == "chapel" and AudioService._cricket_level == -80.0, "inside the chapel the crickets fade away")
	world.set_mood("outdoor")
	suite.check(AudioService._cricket_level == -6.0 and AudioService.current_ambience() == "wind", "turning at the door restores the garden before the fade ends")
	Days.start_day(17)
	world.set_evening(1.0)
	suite.check(AudioService.current_ambience() == "rain" and AudioService._cricket_level == -80.0, "rain keeps the crickets quiet")
	Days.start_day(6)
	world.set_evening(0.0)
	player.teleport(Vector3(10.3, 0, -3.8), 0)
	await suite.frames(5)
	suite.check(world.sounds.place == "garden" and main.music._arriving == "garden", "approaching the child's own flowers invites the garden tune")
	world.set_evening(1.0)
	suite.check(main.music._arriving == "fireflies" and AudioService._cricket_level == -10.0, "garden music and crickets change together")
	world.set_evening(0.0)

	Settings.set_value("reduced_motion", false)
	player.teleport(Vector3(0.48, 0.11, -0.51), 0)
	await suite.frames(6)
	var seat := Interaction.focused
	suite.check(seat and seat.prompt == "Sit at the table", "there is room to use the stool beside the supper task")
	if seat and seat.prompt == "Sit at the table":
		var pos: Array = SaveService.snapshot().player.position
		Interaction.interact_focused()
		player._settling.custom_step(0.46)
		suite.check(player.model._settle > 0.0 and player.model._settle < 1.0, "the child bends before settling onto the stool")
		player._settling.custom_step(0.5)
		suite.check(main.music.seated and player.model._settle == 1.0 and player.model.visible, "the seated child can listen at the table")
		suite.eq(SaveService.snapshot().player.position, pos, "closing the game while seated saves the spot on the floor")
		var key := InputEventAction.new()
		key.action = &"interact"
		key.pressed = true
		main._unhandled_input(key)
		player._settling.custom_step(0.8)
		suite.check(GameState.is_exploring() and not main.music.seated and player.model.position.is_zero_approx() and player.model._settle == 0.0, "the same key stands up and restores the walking pose")

	Settings.set_value("reduced_motion", true)
	var spots := suite.get_tree().get_nodes_in_group("nature_seats")
	suite.eq(spots.size(), 3, "three flower patches invite the child to sit")
	for spot: Interactable in spots:
		player.teleport(spot.global_position + Vector3.BACK * 0.89, 0)
		await suite.frames(4)
		suite.eq(Interaction.focused, spot, "a nearby flower patch can be chosen")
		Interaction.interact(spot)
		suite.check(player.model._on_ground and player.model._settle == 1.0, "Less motion settles directly on the grass")
		main._stand_button.pressed.emit()
		suite.check(GameState.is_exploring() and player.model.position.is_zero_approx(), "standing on the grass restores the walking model")
	Settings.set_value("reduced_motion", still)
	Days.start_day(before.days.current_day)
	Invitations.from_save(before.invitations)
	world.set_evening(evening)
	player.teleport(start.origin, start.basis.get_euler().y)
	main.hud._bubbles._process(15.0)
	await suite.frames(4)
	SaveService.delete_save()
	SaveService.path = path
