extends RefCounted
## Keep trees out of the play camera's way. From where the camera follows a
## child standing at each job, animal and thing to tap outdoors, the line of
## sight to it must not pass through a tree's crown, and no trunk may stand
## on the straight walk in from the camera's side. Nor may a crown fill much
## of the screen from any point of the valley's paths. Placement data that
## regresses fails here, naming the tree and the spot.

const PITCH := 16.5
const DISTANCE := 8.35
const HEIGHT := 1.85
const FOV := 55.0
## The most of the screen one tree may cover while the child walks a path.
const CROWDED := 0.10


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
	_paths(suite, world, trees, crowns)
	_sky_bench(suite, world)
	# The rule the regions use to move trees agrees with the camera.
	suite.check(Region.hides_view(Vector3(0, 0, 6), Vector3.ZERO) and not Region.hides_view(Vector3(0, 0, -3), Vector3.ZERO), "a tree south of a spot hides it, one north of it does not")
	suite.check(Region.hides_view(Vector3(6, 0, 0), Vector3.ZERO, PI / 2.0) and not Region.hides_view(Vector3(0, 0, 6), Vector3.ZERO, PI / 2.0), "a turned camera turns the rule with it")


## From in front of the bench at the end of the village the camera keeps its
## distance. (The bread oven's chimney used to pull it in to two metres.)
static func _sky_bench(suite: Node, world: World) -> void:
	var bench: Vector3 = (world.regions["village"].get("overlook") as Interactable).global_position
	var pitch := deg_to_rad(11.0)
	var arm := Vector3(0, sin(pitch), cos(pitch)) * 8.8
	var space := world.get_world_3d().direct_space_state
	var stopped := 0
	for x: float in [-0.6, 0.0, 0.6, 1.2]:
		var look := bench + Vector3(x, 1.25, 1.1)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(look, look + arm, MeshKit.LAYER_OBSTACLE)).is_empty():
			stopped += 1
	suite.check(stopped == 0, "nothing pulls the camera in at the sky bench (%d)" % stopped)
	var behind := bench + Vector3(-4.5, 1.25, 0.6)
	suite.check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(behind, behind + arm, MeshKit.LAYER_OBSTACLE)).is_empty(), "while the bakery's wall still does")


## Walk every path in the valley a metre at a time and look for a tree in the
## way. (Far places turn the camera, and slide their own trees.)
static func _paths(suite: Node, world: World, trees: Array[Node3D], crowns: Dictionary) -> void:
	var near: Array = []
	for tree in trees:
		if ValleyRegion.BOUNDS.grow(16.0).has_point(Vector2(tree.global_position.x, tree.global_position.z)):
			var box: AABB = crowns[tree.get_meta(&"prop")]
			var own: float = (tree.get_child(0) as Node3D).scale.x / float(Props.catalog()["props"][str(tree.get_meta(&"prop"))].get("scale", 1.0))
			var wide := 0.44 * maxf(box.size.x, box.size.z) * own
			near.append([tree, tree.global_position + Vector3.UP * box.size.y * own * 0.64, Vector3(wide, 0.36 * box.size.y * own, wide)])
	var walked := 0
	var crowded := {}
	for id: String in ["valley", "home", "garden", "village", "chapel"]:
		for strip: Dictionary in (world.regions[id] as Region).clearings:
			if not strip.has("a"):
				continue
			var steps := maxi(1, int((strip["a"] as Vector2).distance_to(strip["b"])))
			for k in steps:
				var at: Vector2 = (strip["a"] as Vector2).lerp(strip["b"], float(k) / steps)
				walked += 1
				for t: Array in near:
					var share := _covers(Vector3(at.x, 0, at.y), t[1], t[2])
					var name := "%s at %s" % [t[0].get_meta(&"prop"), Vector2(t[0].global_position.x, t[0].global_position.z).snapped(Vector2.ONE * 0.1)]
					if share > maxf(CROWDED, crowded.get(name, [0.0])[0]):
						crowded[name] = [share, "%d%% from %s" % [roundi(share * 100.0), at.snapped(Vector2.ONE)]]
	suite.check(walked > 150, "the valley's paths are walked from end to end (%d m)" % walked)
	suite.check(crowded.is_empty(), "no tree fills the view from a path %s" % [crowded])


## The share of the screen a crown (an ellipsoid round `centre`) covers while
## the camera follows a child at `spot`.
static func _covers(spot: Vector3, centre: Vector3, reach: Vector3) -> float:
	var back := Vector3(0, sin(deg_to_rad(PITCH)), cos(deg_to_rad(PITCH)))
	var camera := spot + Vector3(0, HEIGHT, 0) + back * DISTANCE
	if centre.z + reach.z < spot.z or centre.z - reach.z > camera.z - 0.7 or absf(centre.x - spot.x) > 7.0 + reach.x:
		return 0.0
	var squash := Vector3.ONE / reach
	var from := (camera - centre) * squash
	var half := tan(deg_to_rad(FOV / 2.0))
	var up := Vector3.RIGHT.cross(-back)
	var hits := 0
	for ix in 16:
		for iy in 12:
			var ray := (-back + Vector3.RIGHT * lerpf(-1.333, 1.333, (ix + 0.5) / 16.0) * half + up * lerpf(-1.0, 1.0, (iy + 0.5) / 12.0) * half) * squash
			var a := ray.dot(ray)
			var b := 2.0 * from.dot(ray)
			var inside := b * b - 4.0 * a * (from.dot(from) - 1.0)
			# In front of the near plane, and nearer than the child.
			if inside > 0.0 and (-b + sqrt(inside)) / (2.0 * a) > 0.8 and (-b - sqrt(inside)) / (2.0 * a) < DISTANCE:
				hits += 1
	return hits / 192.0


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
