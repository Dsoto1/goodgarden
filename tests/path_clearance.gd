extends RefCounted
## Keep the route itself open as scenery, crops and later jobs change.
## The broad Bellhaven market square is paved too, with stalls and a fountain.


# The headless renderer doesn't retain MultiMesh transforms. Check actual
# scatter positions before they're sent to the renderer.
class ScatterProbe extends GroundCover:
	var routes: Array[Dictionary]
	var total := 0
	var blocked := 0

	func _add_chunk(_mesh: Mesh, transforms: Array[Transform3D]) -> void:
		for t in transforms:
			total += 1
			if _cleared(Vector2(t.origin.x, t.origin.z), routes):
				blocked += 1


static func run(suite: Node, world: World) -> void:
	var paths := Roads.clearings()
	for region: Region in world.regions.values():
		for c in region.clearings:
			if c.has("a") and c.width < 10.0:
				paths.append(c)

	var space := world.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.23
	body.height = 1.2
	query.shape = body
	query.collision_mask = MeshKit.LAYER_OBSTACLE
	var blocked: Array[Vector2] = []
	for c in paths:
		var a: Vector2 = c.a
		var b: Vector2 = c.b
		var steps := maxi(1, ceili(a.distance_to(b) / 0.35))
		for i in steps + 1:
			var p := a.lerp(b, float(i) / steps)
			query.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, Terrain.height(p.x, p.y) + 0.65, p.y))
			if not space.intersect_shape(query, 1).is_empty():
				blocked.append(p)
				break
	suite.check(blocked.is_empty(), "paths pass scenery without hitting a solid object %s" % str(blocked))

	# A cutaway is for the camera. It mustn't open a route through a wall.
	query.collision_mask |= MeshKit.LAYER_INVISIBLE
	for id: String in ["home", "chapel"]:
		var origin: Vector3 = world.regions[id].global_position
		var front := 3.0 if id == "home" else 5.0
		for x: float in [-2.4, 0.0, 2.4]:
			query.transform = Transform3D(Basis.IDENTITY, origin + Vector3(x, 0.65, front))
			suite.check(space.intersect_shape(query, 1).is_empty() == (x == 0.0), "%s keeps the doorway open and walls solid at %s" % [id, x])
	for shop: String in ["village_bakery", "village_workshop"]:
		var door: Node3D = world.get_tree().get_first_node_in_group("room_door_" + shop)
		var back := world.anchor(shop + "_door").global_position
		var clear := true
		for i in 7:
			query.transform = Transform3D(Basis.IDENTITY, back.lerp(door.global_position, i / 6.0) + Vector3.UP * 0.65)
			clear = clear and space.intersect_shape(query, 1).is_empty()
		suite.check(clear, "clear approach from the return point to the %s door" % shop)

	# Include future days' props even when a job isn't on offer yet.
	var misplaced: Array[String] = []
	for job: Dictionary in Content.get_world("job_spots")["spots"]:
		if job.get("look", "crate") == "none":
			continue
		var region: Region = world.regions[job.region]
		var p := Vector2(region.position.x + job.at[0], region.position.z + job.at[2])
		if GroundCover._cleared(p, paths):
			misplaced.append(job.activity)
	suite.check(misplaced.is_empty(), "workstations stay beside the trail %s" % str(misplaced))
	for p: Vector2 in SeedGarden.PLOTS:
		suite.check(not GroundCover._cleared(p, paths), "seed bed %s is clear of the lane" % p)
	for seed: Node3D in world.get_node("SeedGarden").find_children("Seeds_*", "Node3D", false, false):
		var p := Vector2(seed.global_position.x, seed.global_position.z)
		suite.check(not GroundCover._cleared(p, paths), "seed pouch %s sits off the path" % seed.name)
	for p: Vector2 in Wildflowers.CLUMPS:
		suite.check(not GroundCover._cleared(p, paths), "pickable flowers %s stay off the path" % p)

	_garden_borders(suite, world)
	var probe := ScatterProbe.new()
	probe.routes = Roads.clearings()
	var trail: Array[Dictionary] = [{"a": Vector2(-32, 5), "b": Vector2(-24, 5), "width": 1.6}]
	probe.routes.append_array(trail)
	probe.build(Rect2(-44, 2, 20, 10), trail, 1.0, 2024)
	probe.fringe_paths(trail, 1.0, 2025)
	suite.check(probe.total > 0 and probe.blocked == 0, "grass and pebbles leave trails and roads clear")
	probe.free()


static func _garden_borders(suite: Node, world: World) -> void:
	var strips := Roads.clearings()
	for region: Region in world.regions.values():
		strips.append_array(region.clearings)
	strips.append_array(preload("res://scripts/world/story_discoveries.gd").clearings())
	var beds := 0
	var expected := 0
	var batched := true
	var clipped := []
	for kind: String in GroundCover.Plantings.BORDERS:
		expected += GroundCover.Plantings.BORDERS[kind].size()
		var mesh := GroundCover.border_mesh(kind)
		if mesh.get_surface_count() != 1 or mesh != GroundCover.border_mesh(kind):
			batched = false
		for t: Transform3D in GroundCover.Plantings.sites(kind, strips):
			beds += 1
			var p := Vector2(t.origin.x, t.origin.z)
			for c: Dictionary in strips:
				if c.has("a") and Geometry2D.get_closest_point_to_segment(p, c.a, c.b).distance_to(p) < c.width * .5 + .79 * t.basis.x.length():
					clipped.append(p)
	suite.check(beds == expected and beds > 0, "every chosen border has space (%d of %d)" % [beds, expected])
	suite.check(clipped.is_empty(), "planting edges stay off roads and paths %s" % [clipped])
	suite.check(batched, "every border of a kind shares one single-surface mesh")
