extends RefCounted
## Plan only when a child asks to play. A paw mark is a promise that the
## pet can reach the spot and the child can still see the game from here.
const WALL := MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_INVISIBLE
const SAMPLES := 7

class Lane:
	var run := PackedVector3Array()
	var toss := PackedVector3Array()
	var up := Vector3.UP
	var lift := .048
	var end: Vector3
	var distance: float

	func along(t: float, rolling := false) -> Vector3:
		var points := toss if rolling else run
		var f := clampf(t, 0.0, 1.0) * SAMPLES
		var i := mini(floori(f), SAMPLES - 1)
		return points[i].lerp(points[i + 1], f - i)


var _space: PhysicsDirectSpaceState3D
var _camera: Camera3D
var _nav: RID
var _query := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _patch := PhysicsShapeQueryParameters3D.new()


func places(world: World, pet: Vector3, kind: String, far: bool) -> Array[Lane]:
	var child := world.player.global_position
	_nav = world.walking_map(child)
	_camera = world.rig.camera
	_space = world.get_world_3d().direct_space_state
	var result: Array[Lane] = []
	if not _camera or not _nav.is_valid() or NavigationServer3D.map_get_iteration_id(_nav) == 0:
		return result
	var shape := SphereShape3D.new()
	shape.radius = .235
	_query.shape = shape
	_query.collision_mask = WALL
	var circle := SphereShape3D.new()
	circle.radius = .8
	_patch.shape = circle
	_patch.collide_with_areas = true
	_patch.collision_mask = MeshKit.LAYER_INTERACTABLE | MeshKit.LAYER_OBSTACLE
	var right := _camera.global_basis.x.slide(Vector3.UP).normalized()
	var front := Vector3.UP.cross(right)
	# Try the two sides first, then shorten a throw in a small yard.
	# Keep a generous gap between the targets even on a portrait screen.
	var first_side := 0.0
	var fallback: Lane
	var long := 4.85 if far else 4.2
	# One on either side is easiest to read. At the edge of a road, use
	# two well separated patches on its open side if necessary.
	for radius: float in [long, 2.85]:
		for angle: float in [.32, -.25, .9, -.68, 1.42, -1.2]:
			for side: float in [-1., 1.]:
				var same := side == first_side
				if same and (radius == long or fallback):
					continue
				var candidate := child + radius * (right * cos(angle) * side + front * sin(angle))
				if not result.is_empty() and result[0].end.distance_squared_to(candidate) < 4.84:
					continue
				var lane := _test(child, pet, candidate, kind)
				if lane:
					if same:
						fallback = lane
						continue
					result.append(lane)
					if result.size() == 2:
						return result
					first_side = side
	if fallback:
		result.append(fallback)
	return result


func _ground(at: Vector3) -> Dictionary:
	_ray.from = at + Vector3.UP * 1.65
	_ray.to = at - Vector3.UP * 1.65
	_ray.collision_mask = MeshKit.LAYER_GROUND
	return _space.intersect_ray(_ray)


func _clear(a: Vector3, b: Vector3) -> bool:
	_query.transform = Transform3D(Basis.IDENTITY, a + Vector3.UP * .32)
	_query.motion = b - a
	return _space.cast_motion(_query)[0] >= 1.0


func _test(child: Vector3, pet: Vector3, wish: Vector3, kind: String) -> Lane:
	var hit := _ground(wish)
	if hit.is_empty() or hit.normal.y < .91:
		return null
	var at: Vector3 = hit.position
	if at.distance_squared_to(pet) < 3.24 or _camera.is_position_behind(at):
		return null
	var size := _camera.get_viewport().get_visible_rect().size
	var point := _camera.unproject_position(at) / size
	if point.x < .085 or point.x > .915 or point.y < .24 or point.y > .79:
		return null
	if Terrain.river_bank_distance(at.x, at.z) < .55:
		return null
	var near := NavigationServer3D.map_get_closest_point(_nav, at)
	if near.distance_squared_to(at) > .30:
		return null
	var bird := kind == "bird"
	var start := child if bird else pet
	if not bird and Geometry2D.get_closest_point_to_segment(Vector2(child.x, child.z), Vector2(pet.x, pet.z),
		Vector2(at.x, at.z)).distance_to(Vector2(child.x, child.z)) < .45:
		return null
	if not _clear(child, at) or not _clear(start, at):
		return null
	# Signs, plants and other touchable scenery sometimes let the child
	# walk right through them. Leave the whole drawing clear of them.
	var patch := start.lerp(at, .70) if kind == "lamb" else at
	_patch.transform = Transform3D(Basis.IDENTITY, patch + Vector3.UP * .36)
	if not _space.intersect_shape(_patch, 1).is_empty():
		return null
	# Also check what sits between the camera and the child's choice.
	_ray.from = _camera.global_position
	_ray.to = patch + Vector3.UP * .16
	_ray.collide_with_areas = true
	_ray.collision_mask = MeshKit.LAYER_OBSTACLE | MeshKit.LAYER_ROOF | MeshKit.LAYER_INTERACTABLE | MeshKit.LAYER_FRONT | MeshKit.LAYER_LEAVES
	if not _space.intersect_ray(_ray).is_empty():
		return null
	var choice := Lane.new()
	choice.up = hit.normal
	choice.end = at
	choice.distance = start.distance_to(at)
	for i in SAMPLES + 1:
		var t := float(i) / SAMPLES
		for from_pet in [true, false]:
			var lane := choice.run if from_pet else choice.toss
			var sample := _ground((start if from_pet else child).lerp(at, t))
			if sample.is_empty() or sample.normal.y < .82:
				return null
			var ground: Vector3 = sample.position
			if i > 0 and (absf(ground.y - lane[-1].y) > .42 or Terrain.river_bank_distance(ground.x, ground.z) < .32):
				return null
			lane.append(ground)
	# At a crest the small normal under a paw can point downhill,
	# hiding half of the chalk under the road. Fit the whole rim once.
	var mark := choice.along(.70) if kind == "lamb" else at
	var rim: Array[Vector3] = []
	for offset: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
		var edge := _ground(mark + offset * .8)
		if edge.is_empty() or absf(edge.position.y - mark.y) > .42:
			return null
		rim.append(edge.position - mark)
	choice.up = (rim[1] - rim[3]).cross(rim[0] - rim[2]).normalized()
	for v in rim:
		choice.lift = maxf(choice.lift, v.dot(choice.up) + .042)
	return choice
