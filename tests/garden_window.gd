extends RefCounted
## Go through a whole planting with one real plot. Peeking, sweeping and
## replaying never spend another day, water or harvest in the save.
const GardenView := preload("res://scripts/ui/garden_window.gd")


static func run(suite: Node, main: Main) -> void:
	var still: bool = Settings.get_value("reduced_motion")
	var before := Days.current_day
	var rose := Icon.stamp(SeedGarden.icon("rose"))
	suite.check(rose and rose != Icon.stamp("bouquet") and rose != Icon.stamp("water") and rose != Icon.stamp(SeedGarden.icon("daisy")), "a rose has its own picture instead of a watering can")
	var world := main.world
	world.travel_to("my_garden")
	await suite.frames(8)
	var garden := world.get_node("SeedGarden") as SeedGarden
	var plot := garden._plots[6]
	var it := plot.find_children("*", "Interactable", false, false)[0] as Interactable
	WorldState.set_fact("garden.plot6.kind", "daisy")
	garden.sync()
	for i in 3:
		Settings.set_value("reduced_motion", i == 1)
		suite.check(it.icon == "water" and garden.stage(6) == i, "thirsty on morning %d" % i)
		Interaction.interact(it)
		Interaction.interact(it)
		suite.check(plot.has_node("LittleRain") and it.icon == ["lens", "sun", "bee"][i] and GameState.is_exploring(), "a double tap pours once and changes the action")
		var save := SaveService.snapshot()
		suite.check(save.world["garden.plot6.waters"] == i + 1 and save.world["garden.plot6.watered_day"] == Days.current_day, "water is saved before the drops finish")
		plot.remove_meta(&"peek_after")
		Interaction.interact(it)
		await suite.frames(3)
		var view := main._overlay_root.get_node_or_null("GardenWindow") as GardenView
		suite.check(view and view._stage == i and view.field.still == (i == 1) and view.get_viewport().disable_3d, "look opens the right game and pauses 3D")
		if not view:
			break
		view.spots[2].pressed.emit()
		view._touch(2)
		suite.check(view._visited == 1 and not view.spots[2].visible, "a spot responds once")
		for j in [1,0]:
			var sweep := InputEventScreenDrag.new()
			sweep.position = view.field.get_global_transform_with_canvas() * view.field.target(j)
			view._input(sweep)
		suite.check(view._visited == 3 and view._again.visible and view._done.visible, "a sweep finishes all three, no second screen")
		view._again.pressed.emit()
		suite.check(view._visited == 0 and not view._again.visible and view.spots[1].visible, "replay is optional")
		view._done.pressed.emit()
		await suite.frames(3)
		suite.check(not main.get_viewport().disable_3d and GameState.is_exploring() and garden.stage(6) == i and WorldState.get_fact("garden.plot6.waters") == i + 1, "leave partway and keep the real plant")
		Days.current_day += 1
		garden.sync()
	Interaction.interact(it)
	suite.check(garden._planted(6) == "" and Gifts.count() == 3 and Journal.has_entry("found", "grew_daisy"), "a daisy bouquet after three watered nights")
	var supper := world.regions.home.get_node("Supper") as Node3D
	for kind in ["pumpkin", "strawberry", "bean"]:
		WorldState.set_fact("garden.plot6.kind", kind)
		WorldState.set_fact("garden.plot6.waters", 3)
		garden.sync()
		Interaction.interact(it)
		suite.check(supper.has_node("Harvest") and int(WorldState.get_fact("home.harvest." + garden.produce(kind), -1)) == Days.current_day, "food makes it to the table " + kind)
	var dish := supper.get_node_or_null("Harvest") as Node3D
	suite.check(dish and dish.visible and dish.get_meta("crops") == 7 and dish.get_child_count() == 1, "mixed harvest shares one baked bowl")
	Days.current_day = before
	world.regions.home.sync_with_world()
	suite.check(dish and not dish.visible, "tomorrow's table starts clear")
	Settings.set_value("reduced_motion", still)
