extends RefCounted
## After the first letter closes, follow the bird in the actual world.
## Step it directly so these checks never advance other village routines.


static func run(suite: Node, main: Main) -> void:
	var bird := main.get_node("GuideBird") as GuideBird
	var player := main.world.player
	var home := player.global_position
	var yaw := player.rotation.y
	var still: bool = Settings.get_value("reduced_motion")
	Settings.set_value("reduced_motion", false)
	bird.hide_now()
	# From this side the old direct flight to the first waypoint clipped
	# through the solid front wall before reaching the porch.
	player.teleport(Vector3(2.75, 0, 1.2), 0)
	suite.check(bird.show_way(), "the bird comes even on the far side of the cottage")
	suite.eq(bird.target, main.world.npcs.miriam.talk, "the first letter leads to the neighbour holding the seeds")
	var line := bird._ribbon
	var door := false
	var gate := false
	var clear := true
	var dt := 1.0 / 30.0
	for i in 290:
		if not bird.is_leading():
			break
		if i > 30:
			player.global_position = line.path.sample_baked((i - 30) * 2.8 * dt)
		bird._process(dt)
		var p := bird.global_position
		if absf(p.z - 3.0) < 0.13 and absf(p.x) < 4.0:
			door = true
			clear = clear and absf(p.x) < 0.41 and p.y < 1.48
		if absf(p.x - 8.0) < 0.13:
			gate = true
			clear = clear and absf(p.z - 3.0) < 1.05 # between the posts, 1.1 m either side
		if i == 5:
			suite.check(line.visible and bird._flight > 0.1 and bird._flight < bird.AHEAD, "the thread grows behind the flying bird")
		if i == 29:
			suite.check(line.visible and is_equal_approx(bird._flight, bird.AHEAD), "the bird waits for the child at a bend")
	suite.check(door and gate and clear, "both bird and thread travel through the cottage door and garden gate")
	suite.check(not bird.is_leading() and not line.visible, "the thread clears when the child reaches Miriam")
	# Just over two metres in a straight line, but the gate is on the west.
	bird.hide_now()
	player.teleport(Vector3(14.5, 0, 9.45), 0)
	Settings.set_value("reduced_motion", true)
	suite.check(bird.show_way() and bird.global_position.x < 12.0, "outside the fence the guide still shows the way to the gate")
	var waiting := bird.global_position
	bird._process(0.1)
	suite.check(line.visible and not bird._trail.emitting and waiting.is_equal_approx(bird.global_position), "Less motion keeps a still route without flutter or sparks")
	player.teleport(Vector3(3, 0, 0.6), 0)
	bird._process(0.1)
	suite.check(bird.is_leading() and bird.global_position.distance_to(player.global_position) < 4.0, "the guide replans from the child after a detour")
	Settings.set_value("guide_bird", false)
	bird._process(dt)
	suite.check(not bird.visible and not line.visible, "turning guidance off clears both bird and thread")
	Settings.set_value("guide_bird", true)
	var across := line.plan(Vector3(5.5, 0, -9), Vector3(5.5, 0, -19), 1.0)
	suite.check(across and line.path.sample_baked(5.1).y > 0.91, "the line follows the arch of the bridge")
	suite.check(not line.plan(home, main.world.regions.ship_cabin.global_position, 1.0), "there is no imaginary shortcut to an isolated floor")
	player.teleport(home, yaw)
	Settings.set_value("reduced_motion", still)
	bird.show_way()
