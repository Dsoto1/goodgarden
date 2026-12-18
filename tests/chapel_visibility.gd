extends RefCounted
## Exercise the real cushion and the camera's cutaway endpoints. The dummy
## renderer can't read back shader pixels, so check the geometry of the shot.


static func run(suite: Node, main: Main) -> void:
	var world := main.world
	var chapel: Node3D = world.regions.chapel
	var player := world.player
	var rig := world.rig
	var before := player.global_transform
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", true)
	player.teleport(chapel.to_global(Vector3(0, 0.12, -1.6)), 0)
	await suite.frames(3)
	# A close shot aimed inside the altar used to cut through its front.
	player.model.hide()
	var front := chapel.to_global(Vector3(0, 1.02, -3.7))
	rig.focus_on(chapel.to_global(Vector3(0, 1.2, -4.3)), 3.2, 12.0)
	rig.snap()
	var camera := rig.camera
	suite.check(camera.to_local(rig.see_through_target).z > camera.to_local(front).z, "an automatic cutaway stops before the altar")
	# On the way to the cushion, the child can cross the line of sight.
	player.model.show()
	rig.snap()
	var shoulders := player.model.global_position + Vector3.UP * 0.85
	var sightline := rig.see_through_target - camera.global_position
	suite.check((shoulders - rig.see_through_target).dot(sightline) >= -0.001, "the cutaway stops at the approaching child")
	rig.release_focus()
	# A nearby wall shortens the camera arm until it's just above the
	# child. Even the top of their hair must stay past the shader's 90% cut.
	var overhead := shoulders + Vector3(0, 3.0, 1.35)
	rig._update_cutaway(overhead)
	var hair := shoulders + Vector3.UP * 0.55
	sightline = rig.see_through_target - overhead
	suite.check((hair - overhead).dot(sightline) > 0.9 * sightline.length_squared(), "an overhead cutaway leaves the child's hair intact")
	rig.snap()
	var cushion := Interaction.focused
	suite.check(cushion != null and cushion.prompt == "Sit quietly", "the child can use the cushion from the aisle")
	if cushion and cushion.prompt == "Sit quietly":
		Interaction.interact_focused()
		await suite.frames(2)
		rig.snap()
		var seat := chapel.to_global(Vector3(0, 0.28, -3.0))
		var head := player.model.global_position + Vector3.UP * 0.85
		var cross := chapel.to_global(Vector3(0, 3.05, -4.79))
		var stop := rig.see_through_target
		var ray := stop - camera.global_position
		suite.check(camera.is_position_in_frustum(cross) and camera.is_position_in_frustum(seat) and player.model.global_position.distance_to(seat) < 0.1, "the entire cross and the child on the cushion fit in the prayer view")
		suite.check(CameraRig.see_through_on and (head - stop).dot(ray) > 0 and (front - stop).dot(ray) > 0, "the child and altar are behind the cutaway")
		(main._overlay_root.get_child(-1) as Button).pressed.emit()
		await suite.frames(2)
		rig.snap()
		var follow := player.global_position + Vector3.UP * 0.85 - camera.global_position
		sightline = rig.see_through_target - camera.global_position
		suite.check(GameState.is_exploring() and sightline.normalized().dot(follow.normalized()) > 0.9999, "standing returns the cutaway to the child")
	player.global_transform = before
	Settings.set_value("reduced_motion", still)
	await suite.frames(3)
	rig.snap()
