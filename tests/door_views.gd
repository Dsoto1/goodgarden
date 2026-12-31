extends RefCounted
## Through a door, by map or to bed, the view is at the new place in the same
## moment: it never flies there. Outside a door that stands behind its house the
## child has room round them and comes round to the place's own view by walking.
## And a finger that is held leads on, even where a place turns the view.


static func run(suite: Node, world: World) -> void:
	var child := world.player
	var rig := world.rig
	var tree := child.get_tree()
	var was := child.global_transform
	var calm: bool = Settings.get_value("reduced_motion")
	var known := Discovery.to_save() # this walk past every door finds every place
	GameState.reset(GameState.Mode.EXPLORE)
	Settings.set_value("reduced_motion", false)

	# --- In and out ---------------------------------------------------------
	world.visits.enter(1)
	var zones := rig._zones.size()
	suite.check(rig.indoors() and world.mood == "home" and Discovery.current == "visit_1", "the room's view, light and name are there with the first step inside")
	var at := rig.camera.global_transform
	await suite.frames(8)
	suite.check(rig._zones.size() == zones and Discovery._inside.count("visit_1") == 1 and rig.camera.global_transform.origin.distance_to(at.origin) < 0.3, "and nothing comes twice when the engine notices too")
	var wrong: Array[String] = []
	for number: int in world.visits.doors:
		world.move_player_to_anchor("outside_%d" % number)
		var door: Interactable = world.visits.doors[number]
		var camera := rig.camera
		var there := camera.global_transform
		var away := there.origin.distance_to(child.global_position)
		var spot := camera.unproject_position(door.global_position + Vector3.UP) / camera.get_viewport().get_visible_rect().size
		if rig.indoors() or away < 5.5 or away > 10.0 or rig._clear < 0.7 or camera.is_position_behind(door.global_position) or not Rect2(0.2, 0.2, 0.6, 0.6).has_point(spot):
			wrong.append("%d: %.1f m, %s" % [number, away, spot.snappedf(0.01)])
		await suite.frames(4)
		if camera.global_position.distance_to(there.origin) > 0.5 or there.basis.get_rotation_quaternion().angle_to(camera.global_basis.get_rotation_quaternion()) > 0.05:
			wrong.append("%d moves on" % number)
	suite.check(wrong.is_empty() and world.mood == "outdoor", "outside every one of the %d doors the view stands still at once, with room round the child and the door in it %s" % [world.visits.doors.size(), wrong])

	# --- Walking away from a door with a view of its own ---------------------
	for still: bool in [false, true]:
		Settings.set_value("reduced_motion", still)
		for number: int in world.visits.VIEWS:
			world.move_player_to_anchor("outside_%d" % number)
			await suite.frames(4)
			var place := rad_to_deg((world.visits.doors[number].get_parent() as FarRegion).view_yaw)
			var from := child.global_position
			var fastest := 0.0
			var cuts := 0
			_hold(child, Vector3(1, 0, 1).normalized())
			for frame in 240:
				var yaw := rig.camera.global_rotation.y
				await tree.process_frame
				var turned := absf(rad_to_deg(wrapf(rig.camera.global_rotation.y - yaw, -PI, PI)))
				fastest = maxf(fastest, turned)
				cuts += int(turned > 5.0)
			_let_go(child)
			var far := _flat(child.global_position - from)
			suite.check(far > 8.5 and not rig._step.is_finite() and absf(wrapf(rad_to_deg(rig.camera.global_rotation.y) - place, -180.0, 180.0)) < 2.0, "%.0f m from door %d the view is the place's own again" % [far, number])
			suite.check(cuts == 1 if still else fastest < 1.2, "it got there %s (%d cuts, %.0f° a second)" % ["with one cut" if still else "gently", cuts, fastest * 60.0])
	rig._params["yaw"] = -120.0
	rig.push_zone({"yaw": 180.0})
	rig._update(1.0 / 60.0, false)
	suite.check(rig._params["yaw"] > 180.0 and rig._params["yaw"] < 240.0, "and the view always turns the short way round")
	rig.pop_zone({"yaw": 180.0})

	# --- A held finger ------------------------------------------------------
	Discovery.discover("farmlands")
	for road: int in [1, 3]:
		var place := "farmlands" if road == 1 else "coast"
		var line: Array = Terrain.ROADS[road]
		var gate: Vector2 = (line[-2] as Vector2).move_toward(line[-3], 3.0)
		var inside := world.anchor(place + "_arrive").global_position
		var outside := Vector3(gate.x, Terrain.height(gate.x, gate.y) + 0.1, gate.y)
		for still: bool in [false, true]:
			Settings.set_value("reduced_motion", still)
			for inward: bool in [true, false]:
				var from := outside if inward else inside
				var way := (inside - outside) * Vector3(1, 0, 1) * (1.0 if inward else -1.0)
				child.teleport(from, 0.0)
				await suite.frames(6)
				rig.snap()
				var view := rig.heading
				var back := await _lead(child, way.normalized(), way.length())
				var change := absf(wrapf(rig.heading - view, -180., 180.))
				# Farm Road has already come round to face the barn. The coast
				# still turns at the threshold and exercises the held direction.
				var expected := change < 6. and absf(view - 180.) < 6. if road == 1 else change > 80.
				suite.check(back < .3 and expected, "a held finger leads %s the %s without turning back (%.1f m back, %.1f degrees)" % ["into" if inward else "out of", place, back, change])
	Settings.set_value("reduced_motion", false)
	# The same with the arrow keys, and what a new push means.
	child.teleport(Vector3(-18.7, Terrain.height(-18.7, 62.0) + 0.1, 62.0), 0.0)
	await suite.frames(6)
	rig.snap()
	Input.action_press("move_up")
	for frame in 180:
		await tree.physics_frame
	suite.check(child.global_position.z > 70.0 and child.velocity.z > 3.0, "so does an arrow key (z %.1f)" % child.global_position.z)
	Input.action_release("move_up")
	Input.action_press("move_down")
	Input.action_press("move_right")
	for frame in 30:
		await tree.physics_frame
	suite.check(child.velocity.z < -1.5 and child.velocity.x < -1.5, "pressing another way goes by what the child sees now")
	Input.action_release("move_right")
	Input.action_release("move_down")
	for frame in 20:
		await tree.physics_frame
	Input.action_press("move_up")
	for frame in 30:
		await tree.physics_frame
	suite.check(child.velocity.z > 3.0, "and so does the next push")
	Input.action_release("move_up")
	child.stop()
	child.global_transform = was
	child.velocity = Vector3.ZERO
	Settings.set_value("reduced_motion", calm)
	Discovery.from_save(known)
	(world.get_node("Roads") as Roads).sync()
	for region: Region in world.regions.values():
		region.sync_with_world()
	await suite.frames(6)
	rig.arrive()


## Holds a finger down so that the child sets out this way.
static func _hold(child: Player, way: Vector3) -> void:
	var seen := way.rotated(Vector3.UP, -deg_to_rad((child.camera.get_parent() as CameraRig).heading))
	child._steering = true
	child._stick = Vector2(seen.x, seen.z)


static func _let_go(child: Player) -> void:
	child._steering = false
	child._stick = Vector2.ZERO


## Leads the child that far with one held push, and says how far they came
## back on the way.
static func _lead(child: Player, way: Vector3, far: float) -> float:
	var from := child.global_position
	var furthest := 0.0
	var back := 0.0
	_hold(child, way)
	for frame in ceili(far / Player.SPEED * 60.0) + 60:
		await child.get_tree().physics_frame
		var on := (child.global_position - from).dot(way)
		furthest = maxf(furthest, on)
		back = maxf(back, furthest - on)
	_let_go(child)
	return back if furthest > far * 0.9 else INF


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## A player approaching on foot gets the ordinary regional view. Project
## the visible panel, not the navigation landing (up to two metres away).
static func approaches(suite: Node, world: World) -> void:
	var child := world.player
	var rig := world.rig
	var camera := rig.camera
	var visits := world.visits
	var calm: bool = Settings.get_value("reduced_motion")
	var paths := {
		12: Vector3(-14.9,0,-21.9), 13: Vector3(7.9,0,-22.3), 14: Vector3(16.1,0,-22.35),
		23: Vector3(-17.3,0,.18), 27: Vector3(-15.5,0,-9.4), 39: Vector3(17.74,0,-11.6),
	}
	for still in [false, true]:
		Settings.set_value("reduced_motion", still)
		for n: int in paths:
			var door: Interactable = visits.doors[n]
			var site := door.get_parent() as Region
			var panel := site.to_global(visits.Fronts.panel(n))
			var start := site.to_global(paths[n])
			var outside := world.anchor("outside_%d" % n).global_position
			var label := "%d, less motion %s" % [n,still]
			child.teleport(start+Vector3.UP*.06,0.)
			await suite.frames(6)
			rig.arrive()
			await suite.frames(2)
			var at := camera.unproject_position(panel)
			var visible := camera.is_position_in_frustum(panel) and child._thing_at(at)==door
			suite.check(visible and rig._clear>.86, "a clear approach to the painted door " + label)
			var heading := rig.heading
			var steady := true
			child._pointer_at(at)
			for frame in 180:
				await child.get_tree().physics_frame
				if rig.indoors() or child.walk_goal()==null:
					break
				steady = steady and camera.global_position.distance_to(child.global_position)>5.5 and absf(wrapf(rig.heading-heading,-180,180))<1.
			var entered: bool = rig.indoors() and visits.active != null and visits.active.number==n
			suite.check(steady and entered, "walk to the matching room with no swing or close-up " + label)
			if not entered:
				world.move_player_to_anchor("outside_%d" % n)
				continue
			await suite.frames(7)
			var exit_at: Vector3 = visits.active.way_out.global_position+Vector3.UP*.31
			child._pointer_at(camera.unproject_position(exit_at))
			await suite.frames(6)
			suite.check(child.global_position.distance_to(outside)<.64 and camera.is_position_in_frustum(panel) and child._thing_at(camera.unproject_position(panel))==door, "the same painted door answers on return " + label)
			var away := camera.unproject_position(outside.move_toward(start,1.95))
			child._pointer_at(away)
			for frame in 130:
				await child.get_tree().physics_frame
				if child.walk_goal()==null:
					break
			suite.check(not rig.indoors() and child.global_position.distance_to(outside)>1.15, "a ground tap walks away " + label)
	Settings.set_value("reduced_motion", calm)
