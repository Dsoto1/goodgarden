extends MeshInstance3D
## The bluebird and the painted line share one walking path. Bake the strip
## only when the route changes. Two distances reveal the bit between friends.

const INK := preload("res://shaders/guide_ribbon.gdshader")
const HALF_WIDTH := 0.19
var path := Curve3D.new()
var _ink := ShaderMaterial.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ink.shader = INK
	material_override = _ink
	path.up_vector_enabled = false
	path.bake_interval = 0.4
	hide()


func draw_between(start: float, end: float) -> void:
	visible = end > start
	_ink.set_shader_parameter("shown", Vector2(start, end))


## No straight fallback across a wall while the navmesh warms up, and no
## incomplete paths to a different indoor floor. Approach the cottage along
## the centre of the porch so the bird clears the open door and flowerpots.
func plan(from: Vector3, to: Vector3, reach: float) -> bool:
	hide()
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return false
	var stops := PackedVector3Array()
	var world := get_tree().get_first_node_in_group("world") as World
	if world and world.regions.has("home"):
		var home: Region = world.regions.home
		var inside := Rect2(-4, -3, 8, 6)
		var a := home.to_local(from)
		var b := home.to_local(to)
		var leaving := inside.has_point(Vector2(a.x, a.z))
		if leaving != inside.has_point(Vector2(b.x, b.z)):
			var outside := b if leaving else a
			if absf(outside.x) > 1.2 or outside.z < 3.0 or outside.z > 5.0:
				stops.append(world.anchor("home_door").global_position)
			# Turn where the dirt path forks, clear of the cottage flowers.
			if absf(outside.x) > 4.4:
				stops.append(home.to_global(Vector3(signf(outside.x) * 4.4, 0, 5.4)))
			if not leaving:
				stops.reverse()
	stops.append(to)
	var route := PackedVector3Array()
	for stop in stops:
		var leg := NavigationServer3D.map_get_path(map, from, stop, true)
		if leg.is_empty() or _gap(from, leg[0]) > 1.0 or _gap(stop, leg[-1]) > reach:
			return false
		route.append_array(leg)
		from = stop
	return _lay_path(route)


static func _gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Baked walking polygons float above the floor and cut across the peak
## of the bridge. Trace down to the actual ground, including sloping roads.
func _lay_path(route: PackedVector3Array) -> bool:
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = MeshKit.LAYER_GROUND
	path.clear_points()
	var previous := route[0]
	for point in route:
		var length := _gap(previous, point)
		if length < 0.01 and path.point_count > 0:
			continue
		var count := maxi(1, ceili(length / 0.5))
		for i in count:
			var p := previous.lerp(point, float(i + 1) / count)
			ray.from = p + Vector3.UP
			ray.to = p + Vector3.DOWN * 2.0
			var hit := space.intersect_ray(ray)
			if hit.is_empty():
				return false
			path.add_point(hit.position)
		previous = point
	if path.point_count < 2:
		return false
	_build_strip(path.get_baked_points())
	return true


func _build_strip(points: PackedVector3Array) -> void:
	var strip := ImmediateMesh.new()
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var distance := 0.0
	for i in points.size():
		var p := points[i]
		var next := points[mini(points.size() - 1, i + 1)]
		var prev := points[maxi(i - 1, 0)]
		var across := (next - prev).cross(Vector3.UP).normalized()
		distance += p.distance_to(prev)
		for side: float in [-1.0, 1.0]:
			strip.surface_set_uv(Vector2(distance, side))
			# Above rugs, the front step and path stones. Still depth-tested
			# so walls, the child and the bluebird can cover the line.
			strip.surface_add_vertex(p + Vector3.UP * 0.18 + across * side * HALF_WIDTH)
	strip.surface_end()
	mesh = strip
