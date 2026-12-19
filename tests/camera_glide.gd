extends RefCounted
## The camera's spring arm: it looks past trunks and posts, pulls in for a
## wall, and glides there instead of jumping. Reduced motion still cuts.


static func run(suite: Node) -> void:
	var room := Node3D.new()
	room.position = Vector3(0, 400, 0) # well clear of anything else in the suite
	suite.add_child(room)
	var child := Node3D.new()
	room.add_child(child)
	var rig := CameraRig.new()
	rig.target = child
	room.add_child(rig)
	rig.set_process(false)
	for i in 3:
		await suite.get_tree().physics_frame
	rig.snap()
	var open_reach := rig.camera.global_position.distance_to(child.global_position)
	# The arm runs up and back (+z) from the child. Stand things across it.
	var post := MeshKit.solid(room, Vector3(0.3, 6.0, 0.3), Vector3(0, 3.0, 2.0))
	for i in 3:
		await suite.get_tree().physics_frame
	rig.snap()
	suite.check(is_equal_approx(rig.camera.global_position.distance_to(child.global_position), open_reach), "the camera looks past a post or trunk")
	post.free()
	var wall := MeshKit.solid(room, Vector3(8.0, 6.0, 0.2), Vector3(0, 3.0, 2.6))
	for i in 3:
		await suite.get_tree().physics_frame
	var before := rig.camera.global_position
	rig._update(1.0 / 60.0, false)
	var first := rig.camera.global_position.distance_to(before)
	suite.check(first > 0.0 and first < 0.5, "a wall starts a glide, not a jump (%.2f m in one frame)" % first)
	var largest := first
	for i in 90:
		var last := rig.camera.global_position
		rig._update(1.0 / 60.0, false)
		largest = maxf(largest, rig.camera.global_position.distance_to(last))
	var close := rig.camera.global_position
	suite.check(largest < 0.5 and close.z < room.position.z + 2.6, "within 1.5 s the camera is inside the wall (largest step %.2f m)" % largest)
	wall.free()
	for i in 3:
		await suite.get_tree().physics_frame
	rig._update(1.0 / 60.0, false)
	suite.check(rig.camera.global_position.distance_to(close) < 0.5, "and it eases back out")
	for i in 240:
		rig._update(1.0 / 60.0, false)
	suite.check(absf(rig.camera.global_position.distance_to(child.global_position) - open_reach) < 0.05, "to its full distance")
	wall = MeshKit.solid(room, Vector3(8.0, 6.0, 0.2), Vector3(0, 3.0, 2.6))
	for i in 3:
		await suite.get_tree().physics_frame
	rig._update(1.0 / 60.0, true)
	suite.check(rig.camera.global_position.z < room.position.z + 2.6, "Less motion cuts straight there")
	room.free()
