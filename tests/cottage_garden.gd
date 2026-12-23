extends RefCounted
## Test the screen tap and the child's approach, not just the planting callback.

static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var child := world.player
	var before := child.global_transform
	var previous := WorldState.to_save()
	var path := SaveService.path
	SaveService.path += ".planting"
	var patch := world.get_node("SeedGarden") as SeedGarden
	suite.check(patch._plots.size() == 8 and patch.yard.title.text == "My garden", "eight cottage beds welcome even a gardener without a name")
	WorldState.set_fact("player.name", "Fern")
	suite.check(patch.yard.title.text == "Fern’s Garden", "changing the nickname repaints the sign")
	var corner: Vector3 = patch.yard.SIGN
	suite.check(corner.x > SeedGarden.PLOTS[-1].x + 1.7 and patch.yard.crest.position.y < 1.0, "the sign is outside the seed beds and below the child's eyes")
	suite.check(HomeSurprises.COOP.x < SeedGarden.PLOTS[0].x - 4.5 and HomeSurprises.WORKBENCH.z < 5., "give the hens and the sign bench separate spaces away from the beds")
	var eye := corner + Vector3(0,3.5,6.5)
	suite.check(patch.yard._through_board(eye, corner + Vector3(0,.91,-1.2)), "the name and crest clear with the board when walking behind it")
	suite.check(not patch.yard._through_board(eye, corner + Vector3(0,.91,1.5)) and not patch.yard._through_board(eye, corner + Vector3(-5.,.91,-1.2)), "keep the lettering when in front or beside the sign")
	var lawn := patch._plots[0].global_position
	lawn.y = 0.0
	suite.check(world._open_spot(lawn).distance_to(lawn) > 0.5, "a child saved on the old lawn resumes clear of the planter")
	for plot in patch._plots:
		var target := plot.find_children("*", "Interactable", false, false)[0] as Interactable
		var reached := []
		var record := func() -> void: reached.append(true)
		target.triggered.connect(record)
		await _tap(suite, world, plot.global_position + Vector3.UP * 0.075)
		target.triggered.disconnect(record)
		var picker := suite._find(main, SeedPickerPanel) as SeedPickerPanel
		suite.check(picker != null and not reached.is_empty(), "one tap from the garden path reaches %s" % plot.name)
		if picker:
			if plot == patch._plots.back():
				var choices := suite._find(picker, GridContainer) as GridContainer
				suite.check(choices.get_child_count() == 2, "two home flowers are ready before finding any pouches")
				choices.get_child(0).pressed.emit()
			else:
				picker.close()
		child.stop()
		await suite.frames()
	await _tap(suite, world, patch.yard.title.global_position)
	var tile := main._overlay_root.find_child("butterfly", true, false) as Button
	suite.check(tile != null, "tapping the nameboard reaches its picture choices")
	if tile:
		tile.pressed.emit()
		await suite.frames()
	if WorldState.get_fact("garden.plot7.kind", "") == "daisy":
		patch._use(7)
		patch._use(7)
		WorldState.set_fact("garden.plot0.kind", "bean")
		WorldState.set_fact("garden.plot0.waters", 2)
		var saved := SaveService.snapshot()
		WorldState.from_save(saved.world)
		patch.sync()
		suite.check(patch.stage(0) == 2 and patch.stage(7) == 0 and saved.world["garden.plot7.waters"] == 1, "older plot keys coexist with new ones and watering once a day")
		suite.check(patch.yard._design() == "butterfly" and SeedGarden.found_kinds().is_empty(), "trim persists and home flowers leave pouch discoveries intact")
	else:
		suite.check(false, "plant a daisy on the first morning")
	WorldState.clear_fact("player.name")
	WorldState.clear_fact("garden.sign_design")
	WorldState.from_save(previous)
	patch.sync()
	child.teleport(before.origin, before.basis.get_euler().y)
	world.rig.snap()
	await suite.frames(4)
	SaveService.path = path


static func _tap(suite: Node, world: World, spot: Vector3) -> void:
	world.travel_to("my_garden")
	await suite.frames(4)
	world.rig.snap()
	world.player._pointer_at(world.player.camera.unproject_position(spot), true)
	for i in 150:
		if not GameState.is_exploring():
			break
		await suite.get_tree().physics_frame
	await suite.frames()
