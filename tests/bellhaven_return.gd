extends RefCounted


static func run(suite: Node, world: World) -> void:
	var child := world.player
	var screen := child.get_viewport().get_visible_rect().size
	for x: float in [4.45, 6.1, 7.98]:
		child.teleport(Vector3(x, 0.05, -48.54 + (x - 6.0) * 0.088), 0)
		child.walk_to(Vector3(x, 0, -53))
		for i in 54:
			await child.get_tree().physics_frame
		suite.check(child.global_position.z > -48.9, "the locked Bellhaven gate still blocks travel")
		child.stop()
		world.rig.snap()
		var from := child.global_position
		child._pointer_at(screen * Vector2(0.49, 0.94), true)
		for i in 50:
			await child.get_tree().physics_frame
		suite.check(child.global_position.z > from.z + 1.5, "one ground tap retreats from Bellhaven at x=%s" % x)
	child.teleport(Vector3(1, 0.05, -43.55), 0)
	for i in 6:
		await child.get_tree().physics_frame
	world.rig.snap()
	suite.check(child.camera.unproject_position(child.global_position).y < screen.y * 0.85, "a building behind the overlook leaves room to tap")
	var labels := (world.regions.village as Node).find_children("*", "Label3D", true, false)
	var found := false
	for label: Label3D in labels:
		if label.text == "Bellhaven":
			found = label.font == UiStyle.font() and label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size <= 1.84
	suite.check(found, "Bellhaven fits its painted sign")
