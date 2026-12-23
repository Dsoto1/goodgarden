extends RefCounted
## Everywhere a child can walk is one piece of land with no way out of it, a
## tap finds its way to every place, and whatever stands on the way is walked
## round. Nobody stays stuck: not behind a box, not inside one, not in the hills.


static func run(suite: Node, world: World) -> void:
	var child := world.player
	var tree := child.get_tree()
	var roads := world.get_node("Roads") as Roads
	var space := child.get_world_3d().direct_space_state
	var map := child.get_world_3d().navigation_map

	# --- One piece of land, closed all round --------------------------------
	suite.eq(roads.land.size(), 1, "the valley, the roads and the places are one piece of land")
	var body := CapsuleShape3D.new()
	body.radius = 0.22
	body.height = 1.1
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_INVISIBLE
	var land := roads.land[0]
	var gaps := []
	var tried := 0
	for k in land.size():
		var from := land[k]
		var to := land[(k + 1) % land.size()]
		var along := (to - from).normalized()
		var out := along.orthogonal()
		if Geometry2D.is_point_in_polygon((from + to) / 2.0 + out * 0.2, land):
			out = -out
		for s in ceili(from.distance_to(to) / 0.4):
			var p := from + along * (s + 0.5) * 0.4 - out * 0.9
			var at := Vector3(p.x, 0, p.y)
			at.y = _ground(space, at)
			if is_nan(at.y) or not roads.within(at):
				continue
			for slant: float in [-1.0, 0.0, 1.0]:
				query.transform.origin = at + Vector3.UP * 0.7
				var step := (out + along * slant) * 1.8
				query.motion = Vector3(step.x, 0, step.y)
				# (A cast says nothing about what already touches the body.)
				if not space.intersect_shape(query, 1).is_empty():
					continue
				var end := p + (out + along * slant) * 1.8
				if Geometry2D.is_point_in_polygon(end, land):
					continue # round a corner, on the land again
				tried += 1
				if space.cast_motion(query)[0] >= 1.0:
					gaps.append(at.snappedf(0.1))
	suite.check(tried > 1500 and gaps.is_empty(), "no gap in its edge lets a child slip out (%d tries, %s)" % [tried, gaps.slice(0, 5)])

	# --- A tap finds every place --------------------------------------------
	var home := world.anchor("home_door").global_position
	for region: Region in world.regions.values():
		if not region is FarRegion or region.global_position.x > Roads.ROOMS_FROM:
			continue
		var arrive := world.anchor(region.region_id + "_arrive").global_position
		var way := NavigationServer3D.map_get_path(map, home, arrive, true)
		suite.check(way.size() > 1 and _flat(way[way.size() - 1] - arrive) < 0.6, "the walking map leads from the cottage all the way to %s" % region.region_id)
		way = NavigationServer3D.map_get_path(map, arrive, home, true)
		suite.check(way.size() > 1 and _flat(way[way.size() - 1] - home) < 0.6, "and back again from %s" % region.region_id)
	# Beside a road the nearest spot was once on a hedge or far behind the
	# verge, with a way there right round the valley.
	var far := []
	for i in Terrain.ROADS.size():
		var line := Roads.walk_line(i)
		for k in range(1, line.size()):
			var mid := (line[k - 1] + line[k]) / 2.0
			var side := (line[k] - line[k - 1]).normalized().orthogonal()
			for out: float in [-5.0, 5.0]:
				var tap := mid + side * out
				if roads.within(Vector3(tap.x, 0, tap.y)) or not roads.within(Vector3(mid.x, 0, mid.y)):
					continue
				child.global_position = Vector3(mid.x, Terrain.height(mid.x, mid.y), mid.y)
				var there := Vector3(tap.x, Terrain.height(tap.x, tap.y), tap.y)
				var way := child._navigation_path(there, true)
				if way.is_empty() or child._way_length(way) > 9.0 or _flat(way[way.size() - 1] - there) > 5.0:
					far.append(child.global_position.snappedf(0.1))
	suite.check(far.is_empty(), "a tap in the grass beside a road stays there, and doesn't send the child far away %s" % [far])

	# Nor does a tap on a fence with a gate in it mean a walk right round to
	# the other side, but one on the meadow beyond does.
	child.global_position = Vector3(14.5, 0, -3.0)
	var fence := child._navigation_path(Vector3(13.5, 0, -5.4), true)
	suite.check(fence.size() > 0 and child._way_length(fence) < 4.0, "a tap on a fence goes up to it (%.1f m)" % child._way_length(fence))
	var over := child._navigation_path(Vector3(11.5, 0, -8.0), true)
	suite.check(over.size() > 0 and _flat(over[over.size() - 1] - Vector3(11.5, 0, -8.0)) < 0.5, "a tap on the grass behind it goes there")

	# --- Round whatever the walking map doesn't show ------------------------
	var road: Vector3 = world.anchor("farmlands_arrive").global_position
	var start := road + Vector3(0, 0.1, 0.3)
	var goal := road + Vector3(0, 0.1, 5.0)
	var boxes: Array[Node3D] = []
	for b: Array in [[Vector3(1.6, 1.2, 0.5), Vector3(0.0, 0.6, 2.0), 0.3], [Vector3(0.4, 1.2, 1.4), Vector3(-0.9, 0.6, 1.5), 0.0], [Vector3(0.9, 1.2, 0.9), Vector3(1.1, 0.6, 3.4), 0.7]]:
		boxes.append(MeshKit.solid(world, b[0], road + b[1], b[2]))
	child.teleport(start, 0.0)
	await tree.physics_frame
	child.walk_to(goal)
	await _walked(child, 480)
	suite.check(_flat(child.global_position - goal) < 0.4, "boxes on the way are walked round (%.1f m short)" % _flat(child.global_position - goal))
	# Closed off all round: rest near the fence, don't push at it for ever.
	for k in 8:
		var turn := TAU * k / 8.0
		boxes.append(MeshKit.solid(world, Vector3(1.4, 1.2, 0.2), goal + Vector3(0, 0.6, -1.5).rotated(Vector3.UP, turn), turn))
	child.teleport(start, 0.0)
	await tree.physics_frame
	child.walk_to(goal)
	var seconds := await _walked(child, 900) / 60.0
	suite.check(child.walk_goal() == null and _flat(child.global_position - goal) < 2.2, "with no way in, the child comes as near as can be and rests (%.1f s)" % seconds)
	for b in boxes:
		b.free()

	# --- Back from where nobody can walk ------------------------------------
	var crate := MeshKit.solid(world, Vector3(1.2, 1.2, 1.2), road + Vector3(0, 0.6, 2.0))
	child.teleport(road + Vector3(0.1, 0.1, 2.0), 0.0)
	await tree.physics_frame
	child.walk_to(goal)
	await _walked(child, 480)
	suite.check(_flat(child.global_position - goal) < 0.4, "a child with something solid round them gets out of it and on")
	crate.free()
	var hills := Vector3(-60, 0, 0)
	hills.y = Terrain.height(hills.x, hills.z)
	var back := world.open_spot(hills)
	query.transform.origin = back + Vector3.UP * 0.7
	suite.check(not roads.within(hills) and roads.within(back) and space.intersect_shape(query, 1).is_empty(), "a garden saved out in the hills opens beside them, back on the land")
	suite.check(world.open_spot(home).is_equal_approx(home), "and one saved anywhere else opens right there")

	# --- Behind a painted door ----------------------------------------------
	await tree.physics_frame
	var maps := NavigationServer3D.map_get_iteration_id(map)
	world.visits.enter(1)
	var toy: Vector3 = world.visits.active.toy.global_position
	var aisle := child._navigation_path(Vector3(toy.x, 0, toy.z + 1.2))
	suite.check(aisle.size() > 0 and _flat(aisle[aisle.size() - 1] - toy) < 1.4, "one can walk about the room at once")
	await tree.physics_frame
	await tree.physics_frame
	suite.eq(NavigationServer3D.map_get_iteration_id(map), maps, "and the valley's walking map isn't put together again for it")
	world.move_player_to_anchor("outside_1")
	child.stop()


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## Waits for the child to come to rest; how many frames that took.
static func _walked(child: Player, most: int) -> int:
	for frame in most:
		await child.get_tree().physics_frame
		if child.walk_goal() == null:
			return frame
	return most


static func _ground(space: PhysicsDirectSpaceState3D, at: Vector3) -> float:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 60, at + Vector3.DOWN * 20, MeshKit.LAYER_GROUND))
	return NAN if hit.is_empty() else hit.position.y
