extends MeshInstance3D
## The way to the next job: a soft trail of light along the ground, and a few
## seeds of light drifting along it the way the child should go. No arrows and
## no hard edges. The bluebird flies along the same route. When the way
## changes, the old trail melts away while the new one comes up.

const LIGHT := preload("res://shaders/guide_ribbon.gdshader")
const SEED := preload("res://shaders/guide_seeds.gdshader")
const HALF_WIDTH := 0.5
## Above rugs, the front step and path stones. Still depth-tested, so walls,
## the child and the bluebird cover it.
const LIFT := 0.13
const STEP := 0.3 # metres between the points of the route
const ROUND := 0.3 # how far a bend may be rounded off
const ROOM := 0.95 # metres it looks to either side for a wall or a post
const COME := 0.9 # seconds to come up
const GO := 0.7 # seconds to melt away
const SEEDS := 18
const DRIFT := 0.62 # metres a second

var path := Curve3D.new()
var strength := 0.0
var _wanted := 0.0
var _light := ShaderMaterial.new()
var _old := MeshInstance3D.new() # the trail before this one, melting away
var _old_light := ShaderMaterial.new()
var _old_strength := 0.0
var _seeds := MultiMeshInstance3D.new()
var _lights: Array[SeedLight] = []
var _from := 0.0
var _to := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_light.shader = LIGHT
	_old_light.shader = LIGHT
	material_override = _light
	_old.name = "Fading"
	_old.material_override = _old_light
	add_child(_old)
	path.up_vector_enabled = false
	path.bake_interval = STEP
	for piece: GeometryInstance3D in [self, _old, _seeds]:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rng.seed = 5
	_seeds.name = "Seeds"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = SEED
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = SEEDS
	_seeds.multimesh = mm
	_seeds.extra_cull_margin = 1.0
	add_child(_seeds)
	add_to_group(DrawAhead.GROUP)
	_seeds.add_to_group(DrawAhead.GROUP)
	for i in SEEDS:
		_lights.append(SeedLight.new())
	clear()


## Lights the way from `start` to `end` (metres along it). `tip` is how much
## of the far end thins out to nothing. The first steps bend over to `feet`,
## so the light always begins where the child stands.
func show_between(start: float, end: float, tip: float, feet: Vector3, delta: float) -> void:
	_wanted = 1.0
	_from = start
	_to = end
	visible = true
	_light.set_shader_parameter("shown", Vector2(start, end))
	_light.set_shader_parameter("tip", maxf(tip, 0.2))
	var lean := feet - path.sample_baked(start)
	_light.set_shader_parameter("lean", Vector2(lean.x, lean.z).limit_length(2.0))
	_step(delta)


## Every frame the trail comes up or melts away. Stands still with Less motion.
func _step(delta: float) -> void:
	var still: bool = Settings.get_value("reduced_motion")
	strength = _wanted if still else move_toward(strength, _wanted, delta / (COME if _wanted > strength else GO))
	_old_strength = 0.0 if still else move_toward(_old_strength, 0.0, delta / GO)
	_light.set_shader_parameter("strength", smoothstep(0.0, 1.0, strength))
	_light.set_shader_parameter("still", 1.0 if still else 0.0)
	_old_light.set_shader_parameter("strength", smoothstep(0.0, 1.0, _old_strength))
	_old.visible = _old_strength > 0.0
	_seeds.visible = not still and strength > 0.0
	if _seeds.visible:
		_drift(delta)
	if strength == 0.0 and _wanted == 0.0 and _old_strength == 0.0:
		visible = false


## Lets the light melt away by itself. Call each frame until it is gone.
func melt(delta: float) -> void:
	_wanted = 0.0
	_step(delta)


## Gone at once (a menu, a door, the end of the day).
func clear() -> void:
	strength = 0.0
	_wanted = 0.0
	_old_strength = 0.0
	_old.visible = false
	_seeds.visible = false
	visible = false


# --- Seeds of light --------------------------------------------------------------

## One light on its way along the route.
class SeedLight:
	var s := 0.0 # metres along the way
	var age := 1.0
	var life := 0.0
	var side := 0.0
	var high := 0.0
	var size := 0.1
	var hue := 0.0
	var slip := Vector3.ZERO # what is left of a change of course


func _drift(delta: float) -> void:
	var length := path.get_baked_length()
	var far := minf(_to, length)
	for i in SEEDS:
		var it := _lights[i]
		it.age += delta
		it.s += DRIFT * delta * (0.75 + 0.5 * it.hue)
		it.slip *= exp(-2.2 * delta)
		if it.age >= it.life or it.s < _from - 0.2 or it.s > far + 0.3:
			_sow(it, far)
		var part := it.age / it.life
		var glow := smoothstep(0.0, 0.25, part) * (1.0 - smoothstep(0.6, 1.0, part))
		glow *= smoothstep(_from, _from + 0.8, it.s) * (1.0 - smoothstep(far - 0.6, far + 0.2, it.s))
		var ahead := path.sample_baked(minf(it.s + 0.3, length)) - path.sample_baked(maxf(it.s - 0.3, 0.0))
		var across := Vector3(-ahead.z, 0, ahead.x).normalized()
		var at := path.sample_baked(clampf(it.s, 0.0, length)) + it.slip
		at += across * (it.side + 0.12 * sin(it.age * 1.3 + it.hue * 9.0))
		at += Vector3.UP * (it.high + 0.28 * part + 0.05 * sin(it.age * 2.1 + i))
		_seeds.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * it.size), at))
		_seeds.multimesh.set_instance_custom_data(i, Color(it.hue, glow * smoothstep(0.0, 1.0, strength), 0, 0))


func _sow(it: SeedLight, far: float) -> void:
	it.life = _rng.randf_range(2.4, 4.2)
	it.age = 0.0
	it.s = _rng.randf_range(_from + 0.3, maxf(_from + 0.6, far - 1.0))
	it.side = _rng.randf_range(-0.42, 0.42)
	it.high = _rng.randf_range(0.16, 0.62)
	it.size = _rng.randf_range(0.13, 0.24)
	it.hue = _rng.randf()
	it.slip = Vector3.ZERO


# --- The route -------------------------------------------------------------------

## No straight fallback across a wall while the navmesh warms up, and no
## incomplete paths to a different indoor floor. Approach the cottage along
## the centre of the porch so the bird clears the open door and flowerpots.
func plan(from: Vector3, to: Vector3, reach: float) -> bool:
	var world := get_tree().get_first_node_in_group("world") as World
	var map := world.walking_map(from) if world else get_world_3d().navigation_map
	var route := walking_route(world, map, from, to, reach)
	return not route.is_empty() and _lay_path(route)


## The flat map borrows the same walk, without building any 3D trail,
## casting rays or changing the bird's current destination.
static func walking_route(world: World, map: RID, from: Vector3, to: Vector3, reach: float) -> PackedVector3Array:
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return PackedVector3Array()
	var stops := PackedVector3Array()
	if world and world.regions.has("home"):
		var home: Region = world.regions.home
		var inside := Rect2(-4, -3, 8, 6)
		var a := home.to_local(from)
		var b := home.to_local(to)
		var leaving := inside.has_point(Vector2(a.x, a.z))
		if leaving != inside.has_point(Vector2(b.x, b.z)):
			var outside := b if leaving else a
			var within := a if leaving else b
			# Straight through the middle of the doorway.
			if within.z < 1.8 or absf(within.x) > 0.7:
				stops.append(home.to_global(Vector3(0, 0, 2.2)))
			if absf(outside.x) > 1.2 or outside.z < 3.0 or outside.z > 5.0:
				stops.append(world.anchor("home_door").global_position)
			# Turn where the dirt path forks, clear of the cottage flowers.
			if absf(outside.x) > 4.4:
				stops.append(home.to_global(Vector3(signf(outside.x) * 4.4, 0, 5.4)))
			# The shortest route from the porch to Miriam can skim the
			# south gatepost. Lead through the opening in either direction.
			var garden := world.regions.get("garden") as GardenRegion
			if garden:
				var local := garden.to_local(home.to_global(outside))
				if local.x > GardenRegion.GATE_X and local.x < GardenRegion.EAST and local.z > GardenRegion.NORTH and local.z < GardenRegion.SOUTH:
					stops.append(garden.to_global(Vector3(GardenRegion.GATE_X, 0, 0)))
			if not leaving:
				stops.reverse()
	stops.append(to)
	var route := PackedVector3Array()
	for stop in stops:
		var leg := NavigationServer3D.map_get_path(map, from, stop, true)
		if leg.is_empty() or _gap(from, leg[0]) > 1.0 or _gap(stop, leg[-1]) > reach:
			return PackedVector3Array()
		route.append_array(leg)
		from = stop
	return route


static func _gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## The walking map gives straight legs with sharp corners, brushes past every
## post, floats above the floor and cuts across the peak of the bridge. Keep
## to the middle, round the corners off, then trace down to the actual
## ground, including sloping roads.
func _lay_path(route: PackedVector3Array) -> bool:
	var points := _rounded(_in_the_open(_even(route)))
	if points.size() < 2:
		return false
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = MeshKit.LAYER_GROUND
	for i in points.size():
		ray.from = points[i] + Vector3.UP
		ray.to = points[i] + Vector3.DOWN * 2.0
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			return false
		points[i] = hit.position
	_keep_old()
	path.clear_points()
	for p in points:
		path.add_point(p)
	_build_strip(path.get_baked_points())
	return true


## The route at even steps.
static func _even(route: PackedVector3Array) -> PackedVector3Array:
	var even := PackedVector3Array()
	if route.is_empty():
		return even
	even.append(route[0])
	var previous := route[0]
	for point in route:
		var length := _gap(previous, point)
		if length < 0.01:
			continue
		var count := maxi(1, ceili(length / STEP))
		for i in count:
			even.append(previous.lerp(point, float(i + 1) / count))
		previous = point
	return even


## Through the middle of gates, and a wingspan away from walls and posts. The
## child's own place and the goal stay where they are.
func _in_the_open(points: PackedVector3Array) -> PackedVector3Array:
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = MeshKit.LAYER_OBSTACLE
	var push := PackedVector3Array()
	push.resize(points.size())
	for i in range(1, points.size() - 1):
		var ahead := points[i + 1] - points[i - 1]
		var across := Vector3(-ahead.z, 0, ahead.x).normalized()
		var room := Vector2(ROOM, ROOM)
		# (The walking map lies up to half a metre above the ground.)
		ray.from = points[i] + Vector3.UP * 0.2
		for k in 2:
			ray.to = ray.from + across * (ROOM if k == 0 else -ROOM)
			var hit := space.intersect_ray(ray)
			if not hit.is_empty():
				room[k] = ray.from.distance_to(hit.position)
		push[i] = across * (room.x - room.y) * 0.5
	# Begin to swing out a little before the post, and come back after it.
	var out := points.duplicate()
	for i in range(1, points.size() - 1):
		var most := push[i]
		for k in range(maxi(1, i - 2), mini(points.size() - 1, i + 3)):
			if push[k].length_squared() > most.length_squared():
				most = push[k]
		out[i] = points[i] + most
	return out


## Corners become easy bends.
static func _rounded(even: PackedVector3Array) -> PackedVector3Array:
	var soft := even.duplicate()
	for turn in 8:
		var last := soft[0] if not soft.is_empty() else Vector3.ZERO
		for i in range(1, soft.size() - 1):
			var here := soft[i]
			var p := last * 0.25 + here * 0.5 + soft[i + 1] * 0.25
			last = here
			var shift := Vector2(p.x - even[i].x, p.z - even[i].z).limit_length(ROUND)
			soft[i] = Vector3(even[i].x + shift.x, p.y, even[i].z + shift.y)
	return soft


## The trail seen until now stays where it is and melts away.
func _keep_old() -> void:
	if mesh == null or strength <= _old_strength:
		return
	var was := PackedVector3Array()
	for it in _lights:
		was.append(path.sample_baked(it.s) + it.slip)
	_old.mesh = mesh
	for key: String in ["shown", "tip", "lean"]:
		_old_light.set_shader_parameter(key, _light.get_shader_parameter(key))
	_old_strength = strength
	strength = 0.0
	# The seeds float over to the new way instead of starting again.
	(func() -> void:
		for i in SEEDS:
			_lights[i].s = path.get_closest_offset(was[i])
			_lights[i].slip = was[i] - path.sample_baked(_lights[i].s)).call_deferred()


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
			strip.surface_add_vertex(p + Vector3.UP * LIFT + across * side * HALF_WIDTH)
	strip.surface_end()
	mesh = strip
