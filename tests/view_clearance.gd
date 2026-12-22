extends RefCounted
## Keep trees out of the play camera's way. From where the camera follows a
## child standing at each job, animal and thing to tap outdoors, the line of
## sight to it must not pass through a tree's crown, and no trunk may stand
## on the straight walk in from the camera's side. Placement data that
## regresses fails here, naming the tree and the spot.

const PITCH := 16.5
const DISTANCE := 8.35
const HEIGHT := 1.85


static func run(suite: Node, world: World) -> void:
	# Each kind's size, from its model alone (as Props.place scales it).
	var crowns := {}
	for id: String in Region.TREES:
		var model := (load(Props.scene_path(id)) as PackedScene).instantiate() as Node3D
		var holder := Node3D.new()
		holder.add_child(model)
		model.scale = Vector3.ONE * float(Props.catalog()["props"][id].get("scale", 1.0))
		crowns[id] = Props.bounds(holder)
		holder.free()
	var trees: Array[Node3D] = []
	for n in world.find_children("*", "Node3D", true, false):
		if str(n.get_meta(&"prop", "")) in Region.TREES:
			trees.append(n)
	suite.check(trees.size() > 150, "the world's trees are marked for the sightline check (%d)" % trees.size())
	var rooms: Array[AABB] = []
	for region: Region in world.regions.values():
		for zone in region.interiors:
			for shape in zone.get_children():
				if shape is CollisionShape3D and shape.shape is BoxShape3D:
					var size: Vector3 = (shape.shape as BoxShape3D).size
					rooms.append(AABB(shape.global_position - size / 2.0, size).grow(0.5))
	var checked := 0
	var hidden: Array[String] = []
	var blocked: Array[String] = []
	for it: Interactable in world.find_children("*", "Interactable", true, false):
		var holder: Node3D = it.get_parent() if it.get_parent() is Wanderer else it
		var spot: Vector3 = holder.get_parent().to_global((holder as Wanderer).home) if holder is Wanderer else it.global_position
		if rooms.any(func(r: AABB) -> bool: return r.has_point(spot + Vector3.UP * 0.5)):
			continue
		checked += 1
		var region := _region_of(it)
		var yaw := (region as FarRegion).view_yaw if region is FarRegion else 0.0
		var look := spot + Vector3(0, HEIGHT, 0)
		var camera := look + (Vector3(0, sin(deg_to_rad(PITCH)), cos(deg_to_rad(PITCH))) * DISTANCE).rotated(Vector3.UP, yaw)
		var ends := [spot + Vector3.UP * 0.5, spot + Vector3.UP * 0.9]
		for tree in trees:
			var box: AABB = crowns[tree.get_meta(&"prop")]
			var s := tree.global_basis.get_scale().x
			var centre := tree.global_transform * box.get_center()
			var radius := 0.42 * maxf(box.size.x, box.size.z) * s
			var low := tree.global_position.y + box.size.y * s * 0.35
			var high := tree.global_position.y + box.size.y * s
			var name := "%s %s at %s" % [it.prompt, tree.get_meta(&"prop"), Vector2(tree.global_position.x, tree.global_position.z).snapped(Vector2.ONE * 0.1)]
			if _through_crown(camera, ends, centre, radius, low, high):
				hidden.append(name)
			var trunk := Vector2(tree.global_position.x, tree.global_position.z)
			var at := Vector2(spot.x, spot.z)
			var toward := Vector2(camera.x - spot.x, camera.z - spot.z).normalized() * 4.0
			if Geometry2D.get_closest_point_to_segment(trunk, at, at + toward).distance_to(trunk) < 0.6:
				blocked.append(name)
	suite.check(checked > 200, "every outdoor spot is checked for a clear view (%d)" % checked)
	suite.check(hidden.is_empty(), "no tree crown hides a job, animal or thing to tap from the play camera %s" % str(hidden))
	suite.check(blocked.is_empty(), "no tree trunk stands on the walk in from the camera's side %s" % str(blocked))
	# The rule the regions use to move trees agrees with the camera.
	suite.check(Region.hides_view(Vector3(0, 0, 6), Vector3.ZERO) and not Region.hides_view(Vector3(0, 0, -3), Vector3.ZERO), "a tree south of a spot hides it, one north of it does not")
	suite.check(Region.hides_view(Vector3(6, 0, 0), Vector3.ZERO, PI / 2.0) and not Region.hides_view(Vector3(0, 0, 6), Vector3.ZERO, PI / 2.0), "a turned camera turns the rule with it")


static func _through_crown(camera: Vector3, ends: Array, centre: Vector3, radius: float, low: float, high: float) -> bool:
	for end: Vector3 in ends:
		for k in 48:
			var p := camera.lerp(end, k / 48.0)
			if p.y > low and p.y < high and Vector2(p.x - centre.x, p.z - centre.z).length() < radius:
				return true
	return false


static func _region_of(n: Node) -> Region:
	while n and not n is Region:
		n = n.get_parent()
	return n as Region
