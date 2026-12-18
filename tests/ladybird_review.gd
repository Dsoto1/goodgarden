extends RefCounted
## Run in an open garden after the friendship checks.

const Ladybird := preload("res://scripts/world/ladybird.gd")


static func run(suite: Node, main: Main) -> void:
	var scene: Ladybird
	for child in main.world.get_children():
		if child is Ladybird:
			scene = child
			break
	if not scene:
		suite.check(false, "the garden has a ladybird discovery")
		return
	var today := Days.current_day
	Days.current_day = 110
	scene._morning(110)
	suite.check(not scene.visible and not scene.spot.is_available(), "the ladybirds shelter for winter")
	Days.current_day = today
	scene._morning(today)
	suite.check(scene.spot.is_available(), "the child can visit in warm weather")
	suite.check(scene._from_path.visible and not scene._sprig.visible and scene._from_path.get_child_count() == 1, "the distant leaf is a single small mesh")
	var still: bool = Settings.get_value("reduced_motion")
	var pending := Invitations.pending_id
	Settings.set_value("reduced_motion", true)
	Interaction.interact(scene.spot)
	await suite.frames(3)
	suite.check(GameState.mode() == GameState.Mode.REFLECTION and is_instance_valid(scene._overlay), "a close look opens")
	suite.check(scene._sprig.visible and not scene._from_path.visible, "the child sees the full leaf and insects only in close-up")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = main.world.rig.camera.unproject_position(scene._sprig.to_global(Ladybird.Art.DAISY))
	scene.get_viewport().push_input(tap, true)
	tap.pressed = false
	scene.get_viewport().push_input(tap, true)
	suite.check(scene._at_flower and scene._travel == 1.0 and not scene.is_processing(), "tapping the daisy works without movement")
	Settings.set_value("reduced_motion", false)
	scene._visit.pressed.emit()
	scene._process(0.4)
	suite.check(scene._travel > 0 and scene._travel < 1.0, "the beetle crawls back to the leaf")
	Settings.set_value("reduced_motion", true)
	suite.check(scene._travel == 0.0 and not scene.is_processing(), "Less motion completes the journey")
	scene._done.pressed.emit()
	await suite.frames()
	suite.check(GameState.is_exploring() and main.world.player.model.visible and main.world.rig._focus.is_empty(), "Done restores the child and camera")
	Interaction.interact(scene.spot)
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	scene.get_viewport().push_input(cancel, true)
	await suite.frames()
	suite.check(GameState.is_exploring() and not main.world.rig._zones.has(scene._lens) and not scene._sprig.visible and scene._from_path.visible, "Back restores the walking view and the small plant")
	var memories := Journal.entries().filter(func(e: Dictionary) -> bool: return e.kind == "found" and e.ref == Ladybird.MEMORY)
	suite.check(memories.size() == 1 and Invitations.pending_id == pending, "two visits leave one memory and the same letter")
	Settings.set_value("reduced_motion", still)
