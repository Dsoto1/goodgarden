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
	var farthest := 0.0
	for i in 340:
		if not bird.is_leading():
			break
		if i > 80:
			player.global_position = line.path.sample_baked((i - 80) * 2.8 * dt)
		var was := bird.global_position
		bird._process(dt)
		var p := bird.global_position
		farthest = maxf(farthest, was.distance_to(p))
		if absf(p.z - 3.0) < 0.13 and absf(p.x) < 4.0:
			door = true
			clear = clear and absf(p.x) < 0.2 and p.y < 1.48
		if absf(p.x - 8.0) < 0.13:
			gate = true
			clear = clear and absf(p.z - 3.0) < 0.85 # a wing's width inside the posts, 1.1 m either side
		if i == 5:
			suite.check(line.visible and line.strength > 0.0 and line.strength < 0.5 and bird._flight > 0.1 and bird._flight < 1.5, "the bird sets off gently and the light comes up under it")
		if i == 79:
			var back := player.global_position - p
			back.y = 0.0
			suite.check(line.strength == 1.0 and bird._flight > 2.0 and bird._flight <= bird.AHEAD and absf(bird._pace) < 1.0, "the bird waits a few steps ahead of a child who stands still")
			suite.check((-bird.global_basis.z).dot(back.normalized()) > 0.3, "and looks round at them")
	suite.check(door and gate and clear, "both bird and light travel through the cottage door and garden gate")
	suite.check(farthest < 0.25, "the bird never jumps on the way (at most %.2f m in a thirtieth of a second)" % farthest)
	suite.check(not bird.is_leading() and line.strength > 0.0, "the light melts away when the child reaches Miriam")
	for i in 32:
		bird._process(dt)
	suite.check(not bird.visible and not line.visible, "a second later the bird and its light are gone")
	_strays(suite, main, bird, player)
	# Just over two metres in a straight line, but the gate is on the west.
	bird.hide_now()
	player.teleport(Vector3(14.5, 0, 10.85), 0)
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
	_tap_light(suite, player)
	player.teleport(home, yaw)
	Settings.set_value("reduced_motion", still)
	bird.show_way()


## A tap on the ground is answered by a small soft light there: at once, on
## the ground's own height, and it melts away instead of popping.
static func _tap_light(suite: Node, player: Player) -> void:
	Settings.set_value("reduced_motion", false)
	player.teleport(Vector3(5.5, 0, -9), 0)
	var arch := Vector3(5.5, 0.92, -14.1)
	player.walk_to(arch)
	var light := player._spots[0]
	light._process(0.05)
	var early := light.strength
	light._process(0.1)
	suite.check(light.visible and early > 0.0 and early < 1.0 and light.strength == 1.0 and light._opened < 0.5 and light.global_position.distance_to(arch) < 0.05, "a tap on the bridge lights up there, on top of its arch")
	player.walk_to(Vector3(5.5, 0, -18))
	light._process(0.1)
	suite.check(player._spots[0] != light and player._spots[0].visible and light.visible and light.strength < 1.0, "the next tap has its own light while the last one melts")
	Settings.set_value("reduced_motion", true)
	player.walk_to(Vector3(5.5, 0, -8))
	suite.check(player._spots[0]._opened == 1.0, "no ring opens with Less motion")
	player.stop()
	for spot in player._spots:
		spot._process(0.5)
	suite.check(not player._spots[0].visible and not player._spots[1].visible, "and the lights are gone when the child stops")


## A child never keeps to a line. A step or two aside changes nothing, and
## when the bird does need another way it glides over to it.
static func _strays(suite: Node, main: Main, bird: GuideBird, player: Player) -> void:
	var dt := 1.0 / 30.0
	var line := bird._ribbon
	bird.hide_now()
	player.teleport(Vector3(-3.0, 0, SeedGarden.PATCH.y), 0) # aisle between the new beds
	suite.check(bird.show_way(true), "the bird leads from the front garden")
	for i in 45:
		bird._process(dt)
	var way := line.mesh
	var aside := line.path.sample_baked(1.0)
	var ahead := bird._ahead(1.0)
	var across := Vector3(-ahead.z, 0, ahead.x)
	for i in 30:
		player.global_position = aside + across * 1.1 * sin(i * 0.2)
		bird._process(dt)
	suite.check(line.mesh == way, "a step to the side keeps the same way")
	var farthest := 0.0
	var turned := 0.0
	var fresh := -1
	var melting := false
	player.global_position = main.world.open_spot(aside + across * 3.0) # beside the bed, not in it
	for i in 60:
		var was := bird.global_position
		var facing := bird.rotation.y
		bird._process(dt)
		farthest = maxf(farthest, was.distance_to(bird.global_position))
		turned = maxf(turned, absf(wrapf(bird.rotation.y - facing, -PI, PI)))
		# At once when the child is far off, after half a second when nearer.
		if fresh < 0 and line.mesh != way:
			fresh = i
			melting = line._old.visible and line._old_strength > 0.8
	suite.check(fresh >= 0 and fresh < 20 and melting, "somewhere else, a new way comes up while the old one melts away (after %d frames)" % fresh)
	suite.check(farthest < 0.3 and turned < 0.2, "and the bird glides over to it without a jump (%.2f m, %.0f degrees)" % [farthest, rad_to_deg(turned)])
	suite.check(line.path.sample_baked(0.0).distance_to(player.global_position) < 0.5 and not line._old.visible, "the new way starts at the child")
	bird.hide_now()
